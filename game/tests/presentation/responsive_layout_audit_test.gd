extends "res://tests/presentation/responsive_layout_test.gd"

var _metric_emissions: int = 0


class CountingSafe extends SafeAreaCapability:
	var calls: int = 0
	func measure(viewport: Viewport) -> SafeAreaMetrics:
		calls += 1
		return super.measure(viewport)


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_adversarial_metrics()
	await _test_sampler(tree)
	await _test_reflow_lifetime(tree)
	return {"assertions": _assertions, "failures": _failures}


func _test_adversarial_metrics() -> void:
	for dimensions: Vector2 in [Vector2(1099.999, 640), Vector2(1100, 639.999), Vector2(1100, 640)]:
		var rect: Rect2 = Rect2(Vector2.ZERO, dimensions)
		_check(_metrics(rect, rect).is_compact() == (dimensions != Vector2(1100, 640)), "fractional compact threshold")
	var extreme_rects: Array[Rect2] = [
		Rect2(2.0e38, 0, 2.0e38, 540), Rect2(-2.0e38, 0, 2.0e38, 540),
		Rect2(1.0e30, 0, 1, 540), Rect2(0, 0, 1.0e30, 1.0e30),
		Rect2(0, 0, -1, 540), Rect2(INF, 0, 960, 540), Rect2(0, NAN, 960, 540),
	]
	for rect: Rect2 in extreme_rects:
		_assert_bounded_metrics(_metrics(rect, rect), "adversarial viewport")
	var viewport: Rect2 = Rect2(0, 0, 960, 540)
	var metrics: SafeAreaMetrics = _metrics(viewport, viewport)
	var consumer_rect: Rect2 = metrics.safe_rect()
	consumer_rect.size = Vector2.ONE
	_check(metrics.safe_rect() == viewport, "Rect2 accessor is a defensive value copy")
	_check(ProjectSettings.get_setting_with_override("display/window/size/viewport_width") == 1280, "native desktop resolution is 1280 wide")
	_assert_bounded_metrics(SafeAreaMetrics.new(Rect2(), Rect2(INF, 0, 10, 10)), "direct construction is defensive")


func _test_sampler(tree: SceneTree) -> void:
	var original_size: Vector2i = tree.root.size
	var capability := CountingSafe.new()
	var presenter: SafeAreaPresenter = SafeAreaPresenter.new()
	presenter.set_capability(capability)
	tree.root.add_child(presenter)
	_check(capability.calls == 1, "presenter measures immediately on entry")
	presenter.set_process(false)
	presenter._process(0.249)
	_check(capability.calls == 1, "sampler does not measure before interval")
	presenter._process(0.002)
	_check(capability.calls == 2, "sampler measures after 0.25 seconds without Timer")
	var count: int = capability.calls
	tree.root.size += Vector2i(8, 8)
	_check(capability.calls > count, "viewport resize immediately measures without polling delay")
	tree.root.remove_child(presenter)
	count = capability.calls
	tree.root.size = original_size
	await _settle(tree)
	_check(capability.calls == count, "detached standalone presenter has no viewport subscription")
	tree.root.add_child(presenter)
	_check(capability.calls == count + 1, "reattached presenter measures afresh once")
	presenter.free()
	await _settle(tree)


func _assert_bounded_metrics(metrics: SafeAreaMetrics, label: String) -> void:
	var viewport: Rect2 = metrics.viewport_rect()
	for rect: Rect2 in [viewport, metrics.safe_rect(), metrics.content_rect()]:
		_check(rect.position.is_finite() and rect.size.is_finite() and rect.end.is_finite(), label + " finite position/size/end")
		_check(rect.size.x > 0 and rect.size.y > 0 and viewport.encloses(rect), label + " positive bounded geometry")


func _test_reflow_lifetime(tree: SceneTree) -> void:
	var original_size: Vector2i = tree.root.size
	var original_scale: Vector2i = tree.root.content_scale_size
	tree.root.content_scale_size = Vector2i.ZERO
	tree.root.size = Vector2i(1280, 720)
	var files := SettingsFixtures.MemoryFiles.new()
	var settings_files := SettingsFixtures.MemoryFiles.new()
	var profile: GameSaveStorageProfile = GameSaveStorageProfile.isolated_test("phase10c2a-audit")
	files.files[profile.backup_path()] = await RecoveryFixtures.new()._valid_save_bytes(tree)
	var shell: ApplicationShellController = ShellScene.instantiate()
	var window := SettingsFixtures.FakeWindowCapability.new()
	window.editable = true
	shell.configure_before_start(profile, files, null, settings_files, window)
	var presenter: SafeAreaPresenter = shell.get_node("SafeAreaPresentation") as SafeAreaPresenter
	var capability := FakeSafe.new()
	capability.metrics = _window(Rect2(0, 0, 1280, 720))
	presenter.set_capability(capability)
	presenter.metrics_changed.connect(_on_metrics_changed)
	tree.root.add_child(shell)
	await _settle(tree)
	var host_id: int = shell.runtime_host().get_instance_id()
	var menu_connections: int = presenter.metrics_changed.get_connections().size()
	await _cycle_surface(tree, shell, shell.main_menu_panel, capability, presenter)
	shell.request_settings_from_main_menu()
	await _settle(tree)
	await _cycle_surface(tree, shell, shell.settings_panel, capability, presenter)
	shell.cancel_settings()
	shell.request_recovery_choice_from_menu()
	await _settle(tree)
	await _cycle_surface(tree, shell, shell.recovery_panel, capability, presenter)
	shell.cancel_recovery_choice()
	shell.request_new_game_from_menu()
	await _settle(tree)
	await _cycle_surface(tree, shell, shell.result_overlay, capability, presenter)
	shell.confirm_current_result()
	await _settle(tree)
	await _cycle_surface(tree, shell, shell.new_game_setup_panel, capability, presenter)
	TechnicalShellFixture.start(shell) # Existing Old Pine HUD/cave geometry subject.
	await _settle(tree)
	var session: WorldSessionController = shell.runtime_host().current_session()
	var hud: SharedGameplayUI = session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).session.shared_ui()
	var live_connections: int = presenter.metrics_changed.get_connections().size()
	var battle: BattlePresentationController = session.get_node("BattlePresentationLayer/BattleSurface")
	_check(live_connections == menu_connections + 3 and presenter.metrics_changed.is_connected(battle._apply_metrics) and presenter.metrics_changed.is_connected(hud.menu._reflow), "one current HUD, its menu window and one CXR6 Session-owned Battle consumer added")
	var actions: Array[Button] = [hud.inspect_button, hud.attack_button, hud.portal_button, hud.open_loot_button, hud._presentation_layout.menu_button]
	var signal_counts: Array[int] = []
	for action: Button in actions:
		signal_counts.append(action.pressed.get_connections().size())
	await _cycle_surface(tree, shell, hud.get_node("Overlay") as Control, capability, presenter)
	for index: int in actions.size():
		_check(actions[index].pressed.get_connections().size() == signal_counts[index], "HUD reflow preserves exact action object/signal")
		_check(hud.is_ancestor_of(actions[index]), "reparent retains unique-name identity")
	for control: Control in [hud.player_vitality, hud.player_vitality_text, hud.selected_target_label, hud.target_vitality, hud.target_vitality_text, hud.inspection_text, hud.combat_log]:
		_check(hud.is_ancestor_of(control), "reparent preserves authored information identity")
	# A phone (owner, 2026-11-21): the movement pad's corner is kept clear only while the pad is
	# on the screen; with a gamepad connected the toasts stand at the bottom left, as on a desktop.
	var phone := Rect2(0, 0, 1200, 540)
	var hud_layout: SharedGameplayLayout = hud.get_node("PresentationLayout") as SharedGameplayLayout
	for pad_shown: bool in [true, false]:
		# The 8T's 2400×1080: drawn at 2 over the base's 1.5 stretch, 4/3 of content scale.
		capability.metrics = SafeAreaMetrics.new(phone, phone, false, true, 4.0 / 3.0, pad_shown)
		presenter.refresh()
		await _settle(tree)
		var toasts_x: float = capability.metrics.future_movement_rect().end.x + 8.0 if pad_shown else capability.metrics.content_rect().position.x
		_check(is_equal_approx(hud_layout.toasts.position.x, toasts_x), "a phone %s: the toasts from x %.0f (at %.0f)" % ["with the pad" if pad_shown else "with a gamepad", toasts_x, hud_layout.toasts.position.x])
		# Touch-sized buttons only when played by touch (owner, 2026-11-21: too thick with a gamepad).
		var tall: float = 64.0 if pad_shown else SharedGameplayLayout.HUD_CHIP_HEIGHT
		var toggle: Control = hud_layout.menu_button.get_parent().get_node("ViewSide") as Control
		_check(capability.metrics.touch_sized() == pad_shown and is_equal_approx(hud_layout.menu_button.custom_minimum_size.y, tall) and is_equal_approx(toggle.custom_minimum_size.y, tall), "a phone %s: 菜单 and the view side %.0f tall" % ["with the pad" if pad_shown else "with a gamepad", tall])
	capability.metrics = _window(Rect2(0, 0, 1280.0 / 1.5, 480), 1.5)
	presenter.refresh()
	# The interaction popup (DECISIONS「说话和交互」): each landmark's action label, as its
	# row shows it, fits a 1280x720 window at 150%.
	var layout: SharedGameplayLayout = hud.get_node("PresentationLayout") as SharedGameplayLayout
	# TEST-ONLY: the live refresh would close the popup on nothing in reach.
	hud.set_process(false)
	for landmark: WorldLandmarkDefinition in GameContent.catalog().landmarks_for_map(OldPineWorldDefinitions.OUTDOOR_MAP_ID):
		if landmark.action_label.is_empty():
			continue
		var options: Array[InteractionOption] = [InteractionOption.new(landmark.action_label, Callable()), InteractionOption.new("查看", Callable())]
		hud.interaction_panel.show_thing([], [], options)
		layout.open_panel(landmark.display_name, hud.interaction_panel)
		await _settle(tree)
		var button: Button = hud.interaction_panel.button_of(landmark.action_label)
		_check(button != null and capability.metrics.content_rect().encloses(button.get_global_rect()), "current authored traversal label fits the popup at 150%")
		_upright_text(layout.frame, "%s's popup at 150%%" % landmark.display_name)
		layout.close_panel()
	hud.set_process(true)
	hud.set_selected_target(null)
	await _dynamic_rows(tree, shell, hud, capability, presenter)
	shell.request_pause()
	await _settle(tree)
	await _cycle_surface(tree, shell, shell.pause_panel, capability, presenter)
	shell.request_settings_from_pause()
	await _settle(tree)
	await _cycle_surface(tree, shell, shell.settings_panel, capability, presenter)
	# A phone (the OnePlus 8T: 1200x540 logical at 2x), played by touch and with a gamepad: no
	# text stands on end there either (owner, 2026-11-21: 总音量's "80%" did, on the desktop too).
	var desk_metrics: SafeAreaMetrics = capability.metrics
	var desk_size: Vector2i = tree.root.size
	tree.root.size = Vector2i(1200, 540)
	for pad_shown: bool in [true, false]:
		capability.metrics = SafeAreaMetrics.new(phone, phone, false, true, 4.0 / 3.0, pad_shown)
		presenter.refresh()
		await _settle(tree)
		_upright_text(shell.settings_panel, "设置 on a phone %s" % ("by touch" if pad_shown else "with a gamepad"))
	tree.root.size = desk_size
	capability.metrics = desk_metrics
	presenter.refresh()
	await _settle(tree)
	_check(tree.paused and not session.can_process(), "sampler/reflow during paused Settings never advances gameplay")
	shell.cancel_settings()
	shell.request_return_to_main_menu()
	await _settle(tree)
	await _cycle_surface(tree, shell, shell.result_overlay, capability, presenter)
	shell.dismiss_current_result()
	shell.request_resume()
	for cycle: int in 3:
		var to_cave: OldPineMapHandoffResult = session.handoff_to(OldPineWorldDefinitions.CAVE_MAP_ID, OldPineWorldDefinitions.WATERFALL_PASSAGE_ZONE_ID, OldPineWorldDefinitions.WATERFALL_PASSAGE_ZONE_ID, &"oldpine.cave.waterfall_passage.vine_landing")
		_check(to_cave.succeeded(), "typed handoff fixture enters Cave")
		await _settle(tree)
		_check(presenter.metrics_changed.get_connections().size() == live_connections and presenter.metrics_changed.is_connected(battle._apply_metrics), "shared HUD and Battle retain their Session subscriptions in Cave")
		_check(session.shared_ui() == hud and hud.visible, "Cave uses the same Session UI")
		capability.metrics = _window(Rect2(0, 0, 1024, 576), 1.25)
		presenter.refresh()
		await _settle(tree)
		var back: OldPineMapHandoffResult = session.handoff_to(OldPineWorldDefinitions.OUTDOOR_MAP_ID, OldPineWorldDefinitions.CENTRAL_CLEARING_ZONE_ID, OldPineWorldDefinitions.CENTRAL_CLEARING_ZONE_ID, &"oldpine.outdoor.central_clearing.player_start")
		_check(back.succeeded(), "typed handoff fixture returns Outdoor")
		await _settle(tree)
		_check(presenter.metrics_changed.get_connections().size() == live_connections, "reattached HUD has exactly one subscription")
		_check(capability.metrics.content_rect().grow(0.5).encloses(hud.get_node("Overlay/ExplorationHUD").get_global_rect()), "returning resident consumes latest metrics")
		_check(session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).session.shared_ui() == hud, "resident HUD identity preserved")
	_check(files.files.size() == 1 and settings_files.files.is_empty(), "metric changes perform zero Save/settings writes")
	_check(shell.runtime_host().get_instance_id() == host_id, "one persistent Host survives all presentation paths")
	shell.request_pause()
	shell.request_return_to_main_menu()
	shell.confirm_current_result()
	await _settle(tree)
	_check(presenter.metrics_changed.get_connections().size() == menu_connections, "Session teardown removes HUD and Battle subscriptions")
	_check(shell.runtime_host().current_session() == null, "Return to Menu leaves no hidden Session")
	presenter.refresh()
	shell.free()
	await _settle(tree)
	tree.root.size = original_size
	tree.root.content_scale_size = original_scale


func _cycle_surface(tree: SceneTree, shell: ApplicationShellController, surface: Control, capability: FakeSafe, presenter: SafeAreaPresenter) -> void:
	var state: ApplicationShellState = shell.shell_state()
	var session: WorldSessionController = shell.runtime_host().current_session()
	var focus: Control = tree.root.gui_get_focus_owner()
	var scroll_count: int = shell.find_children("*", "ScrollContainer", true, false).size()
	var node_count: int = shell.find_children("*", "", true, false).size()
	# Screens and 界面缩放 in turn, the Steam Deck's 1280x800 among them, back to the start.
	for screen: Array in SCREENS + [SCREENS[0]]:
		var scale: float = screen[1]
		var rect := Rect2(Vector2.ZERO, (screen[0] as Vector2) / scale)
		tree.root.size = Vector2i(rect.size)
		await _settle(tree)
		var before: int = _metric_emissions
		var next: SafeAreaMetrics = _window(rect, scale)
		var changed: bool = not next.equivalent(presenter.current_metrics())
		capability.metrics = next
		presenter.refresh()
		await _settle(tree)
		_check(_metric_emissions == before + int(changed), "one emission per meaningful sample")
		before = _metric_emissions
		for repeat: int in 5:
			presenter.refresh()
		await _settle(tree)
		_check(_metric_emissions == before, "equivalent metrics do not repeat reflow")
		_check(shell.shell_state() == state and shell.runtime_host().current_session() == session, "reflow preserves typed state/origin and Session")
		_check(tree.root.gui_get_focus_owner() == focus, "reflow never chooses a different focus owner")
		_check(shell.find_children("*", "ScrollContainer", true, false).size() == scroll_count, "resize does not accumulate scroll wrappers")
		_check(shell.find_children("*", "", true, false).size() == node_count, "resize does not duplicate presentation nodes: %s before%d after%d" % [surface.name, node_count, shell.find_children("*", "", true, false).size()])
		for panel: Node in surface.find_children("*", "PanelContainer", true, false):
			if (panel as Control).is_visible_in_tree():
				_check(next.content_rect().grow(0.5).encloses((panel as Control).get_global_rect()), "reflow visible panel stays inside the window: %s %s at %s: %s" % [surface.name, (panel as Control).name, screen, (panel as Control).get_global_rect()])
		# The 背包 lays its own parts out (no panel among them): each stays on its cloth, and the
		# cloth inside the window's width.
		if surface is PlayerInventoryPanel:
			var cloth: BagCloth = (surface as PlayerInventoryPanel).cloth
			var window: Rect2 = next.content_rect().grow(0.5)
			_check(cloth.get_global_rect().position.x >= window.position.x and cloth.get_global_rect().end.x <= window.end.x, "reflow: the 背包's cloth inside the window's width at %s: %s" % [screen, cloth.get_global_rect()])
			for part: Control in [cloth.rail, cloth.list_scroll, cloth.purse, cloth.burden_note, cloth.tag, cloth.figure]:
				if part.is_visible_in_tree():
					_check(cloth.get_global_rect().grow(0.5).encloses(part.get_global_rect()), "reflow: the 背包's %s stays on its cloth at %s: %s in %s" % [part.name, screen, part.get_global_rect(), cloth.get_global_rect()])
			_check(cloth.figure.visible != cloth.burden_note.visible, "reflow: the 负重 is shown once at %s, at the body's foot or on the 钱袋's row" % [screen])
		_upright_text(surface, "%s at %s" % [surface.name, screen])


func _dynamic_rows(tree: SceneTree, shell: ApplicationShellController, hud: SharedGameplayUI, capability: FakeSafe, presenter: SafeAreaPresenter) -> void:
	var stale_row_ids: Array[int] = []
	for cycle: int in 3:
		var rows: Array[PlayerInventoryRowProjection] = []
		for index: int in 12:
			rows.append(PlayerInventoryRowProjection.new(StringName("audit:%d" % index), &"audit", "Long item name ".repeat(index + 1), "Description ".repeat(30), 1, &"weapon", PlayerInventoryRowProjection.EquipmentSlot.NONE, &"sword", 25, 0, true))
		hud.show_inventory(rows)
		await _settle(tree)
		await _cycle_surface(tree, shell, hud.inventory_panel, capability, presenter)
		_check(hud.inventory_panel.row_container.get_child_count() == rows.size(), "one node per item identity after repeated open/update")
		for row: Node in hud.inventory_panel.row_container.get_children():
			stale_row_ids.append(row.get_instance_id())
			_check((row as Button).pressed.get_connections().size() == 1, "each current row has one handler")
		for chip: Node in hud.inventory_panel.action_rows.find_children("*", "Button", true, false):
			stale_row_ids.append(chip.get_instance_id())
			_check((chip as Button).pressed.get_connections().size() == 1, "each current action has one handler")
		var focused: BaseButton = hud.inventory_panel.row_container.get_child(11) as BaseButton
		focused.grab_focus()
		hud.close_inventory()
		await _settle(tree)
		for id: int in stale_row_ids:
			_check(not is_instance_id_valid(id), "closed dynamic row is freed")
		var layout: ResponsivePanelLayout = hud.get_node("PresentationLayout").get("_frame_layout") as ResponsivePanelLayout
		var cache_clean: bool = true
		for key: Variant in layout.get("_minimums").keys():
			cache_clean = cache_clean and is_instance_valid(key)
		_check(cache_clean, "closed inventory has no cached freed Control keys")
		var loot: Array[WorldItemRowProjection] = []
		for index: int in 12:
			loot.append(WorldItemRowProjection.new(StringName("loot:%d" % index), &"audit", "Loot name ".repeat(index + 1), "Inline description ".repeat(30), 1, &"item", true))
		hud.show_loot("Corpse", loot)
		await _settle(tree)
		await _cycle_surface(tree, shell, hud.loot_panel, capability, presenter)
		loot.remove_at(0)
		hud.show_loot("Corpse", loot)
		await _settle(tree)
		_check(hud.loot_panel.row_container.get_child_count() == 11, "Take refresh removes exactly the represented row")
		hud.close_loot()
		await _settle(tree)


func _on_metrics_changed(_metrics: SafeAreaMetrics) -> void:
	_metric_emissions += 1
