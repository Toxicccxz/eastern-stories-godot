extends RefCounted

## The live panel drives a real encounter. Opening a log, changing the preferred
## tactics, and switching control modes must never themselves order an attack.
var _assertions: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	var turns: bool = BattlePace.manual_turns
	var pace: int = BattlePace.speed
	var opening: int = BattlePace.opening
	BattlePace.manual_turns = true
	BattlePace.opening = BattlePace.Opening.OFF
	var lab := BattleLabFight.new(tree)
	var spec: Dictionary = {
		"player": {"family": "family.fonxan", "level": 32},
		"foes": [{"family": "family.celestial", "level": 23, "count": 5}],
		"allies": [{"family": "family.fonxan_north", "level": 22, "count": 2}],
		"seed": 17, "place": "choyin.taolin",
	}
	var started: bool = await lab.setup(spec) and lab.start_live()
	_check(started, lab.error)
	if started:
		var ui: BattlePresentationController = lab.session.get_node("BattlePresentationLayer/BattleSurface")
		await _exercise(tree, ui)
	await lab.close()
	_check(BattlePace.speed == pace, "the temporary speed ended with this fight")
	BattlePace.manual_turns = turns
	BattlePace.opening = opening
	BattlePace.speed = pace
	return {"assertions": _assertions, "failures": _failures}


func _exercise(tree: SceneTree, ui: BattlePresentationController) -> void:
	for frame: int in 180:
		if ui.awaits_move():
			break
		await tree.process_frame
	var panel: BattleActionPanel = ui.action_panel
	var bar: BattleFlowBar = ui.flow_bar
	_check(ui.awaits_move() and bar.visible and panel.flow_button.visible, "the opening waits for input")
	await _translated_layout(tree, ui)
	_check(bar._picks.size() == 8 and bar._ids[0] == ui.current_projection().player_id, "the real eight-fighter order, player first")
	var initial: StringName = ui.current_projection().focused_target_id
	for i: int in bar._picks.size():
		if not bar._picks[i].disabled and bar._ids[i] != initial:
			bar._picks[i].pressed.emit()
			break
	ui.refresh_projection()
	_check(ui.current_projection().focused_target_id != initial, "an enemy portrait changes the target")
	var stance: int = ui.current_projection().stance
	var left: int = ui.current_projection().player_beats.remaining
	bar._strategies[CombatStance.Value.EVADE].pressed.emit()
	ui._speed_button.pressed.emit()
	_check(ui._flow.strategy == CombatStance.Value.EVADE and ui.current_projection().stance == stance and ui.current_projection().player_beats.remaining == left, "tactics are free and independent of stance")
	panel.flow_button.pressed.emit()
	_check(ui._flow.running and BattlePace.manual_turns, "the scheduler still requires a legal player order")
	ui.log_button.pressed.emit()
	for frame: int in 6:
		await tree.process_frame
	_check(ui.log_panel.visible and ui.current_projection().waiting and ui.current_projection().player_beats.remaining == left, "the log holds play")
	ui.log_panel.close_log()
	if panel.exert_menu.is_visible_in_tree():
		var popup: PopupMenu = panel.exert_menu.get_popup()
		popup.popup()
		ui._follow_flow()
		_check(ui._flow.waiting and not ui.awaits_move(), "an open exertion menu holds an automatic order")
		popup.hide()
	for frame: int in 90:
		await tree.process_frame
		if not ui._flow.waiting:
			break
	_check(not ui._flow.waiting and ui._flow.running, "a normal order was accepted")
	panel.flow_button.pressed.emit()
	for frame: int in 360:
		await tree.process_frame
		if ui.awaits_move() and not ui._flow.running:
			break
	_check(ui.awaits_move() and not ui._flow.running and not ui._flow.takeover, "takeover at the next legal beat")
	ui._mode_button.pressed.emit()
	_check(ui._flow.manual and not ui._flow.running, "manual mode remains stopped")
	var key := InputEventKey.new()
	key.keycode = KEY_1
	key.pressed = true
	ui._unhandled_input(key)
	_check(not ui._flow.waiting and not ui._flow.running, "a numbered command orders exactly one move")
	for frame: int in 360:
		await tree.process_frame
		if ui.awaits_move():
			break
	_check(ui.awaits_move() and not ui._flow.running and ui._flow.manual, "step mode asks again")


## 720p and 1080p with large UI both leave a 960 x 540 logical canvas.
func _translated_layout(tree: SceneTree, ui: BattlePresentationController) -> void:
	var language := LocalizationService.new()
	var previous: SafeAreaCapability = ui._safe._capability
	var screen := preload("res://tests/presentation/fake_safe_area_capability.gd").new()
	var ring: BattleCounterRing = ui.action_panel.ring
	var buttons: Array[Button] = [ui._mode_button, ui._speed_button, ui.action_panel.flow_button]
	buttons.append_array(ui.flow_bar._strategies)
	for locale: String in ["zh_CN", "en", "ru"]:
		language.apply(locale)
		_check(language.active_code() == locale, locale + " loaded")
		for view: Rect2 in [Rect2(0, 0, 960, 540), Rect2(0, 0, 1440, 810)]:
			screen.metrics = SafeAreaMetrics.new(view, view)
			ui._safe.set_capability(screen)
			ui.refresh_projection()
			for i: int in 4:
				await tree.process_frame
			var room: Rect2 = screen.metrics.content_rect().grow(1)
			for button: Button in buttons:
				var font: Font = button.get_theme_font("font")
				var px: int = button.get_theme_font_size("font_size")
				var ink: float = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
				var pad: float = button.get_theme_stylebox("normal").get_minimum_size().x
				_check(button.is_visible_in_tree() and ink + pad <= button.size.x and room.encloses(button.get_global_rect()), "%s: %s fits with its rims on %s" % [locale, button.text, view.size])
			_check(room.encloses(ring.get_global_rect()) and ring._small_width(TranslationServer.translate("守势")) <= ring._seal_width, locale + " guard stance fits the counter seal")
			for tag: StringName in CombatMoveTags.ALL:
				_check(ring._small_width(CombatMoveTags.label(tag)) <= ring._seal_width, "%s: full %s tag" % [locale, tag])
			var foe: BattleParticipantCard = ui._panel_card(1)
			var mine: BattleParticipantCard = ui._panel_card(0)
			for label: Label in [mine._title, mine._secondary, mine._powers, foe._title, foe._intent]:
				_check(label.size.y >= label.get_line_height() * label.get_line_count(), "%s: banner has room for every line of %s on %s" % [locale, label.text, view.size])
			var edge: float = foe.stamps.position.x + foe.stamps.first_rect().end.x
			_check(edge < foe._content.position.x, "enemy seals clear the resource and intent rows")
			var orders: Control = ui.action_panel._orders.get_parent()
			for button: Button in [ui.action_panel.yield_button, ui.action_panel.manual_button]:
				_check(not orders.is_ancestor_of(button) or orders.get_global_rect().grow(1).encloses(button.get_global_rect()), "%s: %s fits the order row on %s" % [locale, button.text, view.size])
	language.release()
	ui._safe.set_capability(previous)
	ui.refresh_projection()


func _check(ok: bool, message: String) -> void:
	_assertions += 1
	if not ok:
		_failures.append(message)
