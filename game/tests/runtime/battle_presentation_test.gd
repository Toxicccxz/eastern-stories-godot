extends RefCounted

const ShellScene: PackedScene = preload("res://scenes/application/application_shell.tscn")
const Fixtures = preload("res://tests/application/application_shell_phase10c1c_test.gd")
const FakeSafe = preload("res://tests/presentation/fake_safe_area_capability.gd")
const SessionScene := preload("res://scenes/world/oldpine/oldpine_world_session.tscn")
const Setup := preload("res://tests/support/cxr6_session_fixture.gd")
const Deck := preload("res://tests/support/battle_deck.gd")
const Code := CombatTacticalResult.Code
const Queue := CombatQueuedAction.Status

var _assertions: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	# 战斗拍数 A: this suite pins ES2's busy count-down and one opportunity a participant a
	# round; the round at ES2's one beat (the modern beats are DECISIONS「战斗拍数」's).
	var production_pacing: PacingDefinition = GameContent.catalog().pacing()
	GameContent.catalog().set_pacing(production_pacing.copy().with_beats(CombatBeatRules.classic()))
	await _test_projection_and_intent(tree)
	await _test_shell_battle(tree)
	await _test_restored_session_battle(tree)
	GameContent.catalog().set_pacing(production_pacing)
	return {"assertions": _assertions, "failures": _failures.duplicate()}


func _check(value: bool, label: String) -> void:
	_assertions += 1
	if not value:
		_failures.append(label)


func _settle(tree: SceneTree, frames: int = 12) -> void:
	for frame: int in frames:
		await tree.process_frame


func _key(tree: SceneTree, key: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key # As the OS sends it: the letter keys are bound by position.
	event.pressed = pressed
	Input.parse_input_event(event)
	await _settle(tree)


## A key tapped down and up: Esc is the shared pause, Backspace the battle's 返回 (battle_back).
func _press(tree: SceneTree, key: Key) -> void:
	await _key(tree, key, true)
	await _key(tree, key, false)


## A left mouse click on the control's centre, through the real viewport.
func _click(tree: SceneTree, control: Control) -> void:
	var click := InputEventMouseButton.new()
	click.position = control.get_global_rect().get_center()
	click.global_position = click.position
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	tree.root.push_input(click, true)
	click = click.duplicate() as InputEventMouseButton
	click.pressed = false
	tree.root.push_input(click, true)
	await _settle(tree)


## A desktop window: its 1280-wide logical screen at a 界面缩放 (100 / 125 / 150%), no insets.
## With canvas_items / expand a desktop screen is never below 1280x720 logical, so this is
## always the wide, mouse-sized layout (the compact one is the phone's).
func _window(screen: Vector2 = Vector2(1280, 720), scale: float = 1.0) -> SafeAreaMetrics:
	var rect := Rect2(Vector2.ZERO, screen / scale)
	return SafeAreaMetrics.new(rect, rect, false, false, scale)


## The desktop windows the battle must fit: 16:9 at each 界面缩放, the Steam Deck's 16:10 at 100 / 150%.
const WINDOWS: Array[Array] = [[Vector2(1280, 720), 1.0], [Vector2(1280, 720), 1.25], [Vector2(1280, 720), 1.5], [Vector2(1280, 800), 1.0], [Vector2(1280, 800), 1.5]]


func _test_projection_and_intent(tree: SceneTree) -> void:
	var session: WorldSessionController = SessionScene.instantiate()
	tree.root.add_child(session)
	session.set_process(false) # Deterministic unit boundary, not live proof.
	var ui: BattlePresentationController = session.get_node("BattlePresentationLayer/BattleSurface")
	ui.set_process(false)
	var random := Setup.CountingRandom.new()
	session.configure_combat_random_source(random)
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	_check(not BattleProjectionBuilder.build(session).active, "inactive projection")
	_check(coordinator.action_infos().size() == 2 and coordinator.action_infos()[0].category == CombatTacticalRequest.Category.FLEE and coordinator.action_infos()[1].action_id == CombatSurrenderTacticalPolicy.ACTION_ID, "production Flee and 投降 registered, unsupported in SCRIPTED fixture")
	_check(Setup.start(session, &"cxr6.empty").succeeded(), "production-empty controlled encounter")
	var empty: BattlePresentationProjection = BattleProjectionBuilder.build(session)
	_check(empty.active and empty.actions().is_empty(), "active production has zero actions")
	ui.refresh_projection()
	_check(ui.hud.deck.action_buttons.is_empty() and ui.hud.deck.first_action_button() == null and ui.hud.deck.more_button == null, "honest empty state: no order's tile, no 「…」 with nothing in it")
	_check(empty.queue_status == Queue.EMPTY and empty.queued_action() == null, "empty queue projection")
	_check(Setup.complete(session), "empty encounter same-world completion")
	ui.refresh_projection()
	Setup.register_probes(session)
	_check(Setup.start(session, &"cxr6.typed", true).succeeded(), "three participant fixture")
	var encounter: CombatEncounter = coordinator.active_encounter()
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var enemy: NpcRuntimeState = session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).npc_runtimes()[0]
	var third: NpcRuntimeState = session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).npc_runtimes()[1]
	encounter.set_current_target(player.character_id, enemy.character_id)
	var intent := BattleIntentAdapter.new(coordinator, player.character_id)
	var force_before: int = player.state.recovery.inner_force.current
	var rng_before: int = random.calls
	var projection: BattlePresentationProjection = BattleProjectionBuilder.build(session)
	_check(projection.participants().size() == 3, "collection not hardcoded pair")
	_check(projection.actions().size() == 2, "only explicit QA registrations visible")
	var people: Array[BattleParticipantProjection] = projection.participants()
	_check(people[0].vitality.current == player.state.vitality.current, "exact current vitality")
	_check(people[0].vitality.effective == player.state.vitality.effective, "exact effective vitality")
	_check(people[0].vitality.maximum == player.state.vitality.maximum, "exact maximum vitality")
	_check(people[0].essence.current == player.state.essence.current and people[0].spirit.current == player.state.spirit.current, "gin/sen from exact CharacterState")
	_check(people[0].force.current == force_before, "exact internal resource")
	player.state.skills.set_raw_level(SkillIds.SPELLS, 1) # TEST-ONLY: 基本咒文.
	_check(BattleProjectionBuilder.build(session).participants()[0].show_mana, "法力 by the numbers' rule (stats_display.json)")
	player.state.skills.remove_skill(SkillIds.SPELLS)
	_check(people[1].hostile_to_player and people[1].side_id == &"hostile", "directed side projection")
	_check(people[0].display_name == "Player" and people[1].display_name == enemy.definition().display_name, "content names, not Node IDs")
	people.clear()
	var infos: Array[CombatTacticalActionInfo] = projection.actions()
	infos.clear()
	_check(projection.participants().size() == 3 and projection.actions().size() == 2, "defensive collection snapshots")
	_check(random.calls == rng_before and player.state.recovery.inner_force.current == force_before, "projection no mutation/RNG")
	_check(intent.submit(&"metadata.only").code == Code.UNKNOWN_ACTION, "metadata cannot enable action")
	_check(intent.submit(&"qa.probe", third.character_id).accepted(), "typed adapter submit")
	var a: CombatQueuedAction = encounter.queued_player_action()
	_check(a.request.actor_id == player.character_id and a.request.encounter_id == encounter.encounter_id, "exact request actor/encounter")
	_check(a.request.action_id == &"qa.probe" and a.request.category == CombatTacticalRequest.Category.MARTIAL_SPECIAL, "source action metadata")
	_check(a.resolved_target_id == third.character_id, "declared explicit target")
	_check(a.request.request_id.ends_with(":1"), "deterministic correlation, not tactical sequence/RNG")
	_check(player.state.recovery.inner_force.current == force_before and random.calls == rng_before, "receipt zero resource/RNG and no execution")
	projection = BattleProjectionBuilder.build(session)
	_check(projection.queue_status == Queue.READY, "READY projection")
	_check(projection.current_target_id == enemy.character_id and projection.queued_action().resolved_target_id == third.character_id, "current and queued targets distinct")
	encounter.set_current_target(player.character_id, third.character_id)
	encounter.set_current_target(player.character_id, enemy.character_id)
	_check(encounter.queued_player_action().resolved_target_id == third.character_id, "target changes never retarget accepted snapshot")
	player.busy.start_busy(2)
	_check(BattleProjectionBuilder.build(session).queue_status == Queue.WAITING_FOR_BUSY, "busy-derived wait status")
	_check(BattleProjectionBuilder.build(session).participants()[0].busy_value == 2, "exact busy value")
	_check(intent.submit(&"qa.second", enemy.character_id).accepted(), "valid busy replacement")
	var b: CombatQueuedAction = encounter.queued_player_action()
	_check(b.sequence > a.sequence and b.request.request_id != a.request.request_id, "replacement monotonic IDs")
	_check(intent.cancel(a.request.request_id).code == Code.STALE_CANCEL, "stale cancel rejected")
	_check(encounter.queued_player_action().request.request_id == b.request.request_id, "stale cancel preserves authoritative queue")
	player.state.recovery.inner_force.current = 0
	_check(intent.submit(&"qa.probe", third.character_id).code == Code.PREREQUISITE_FAILED, "invalid replacement fails closed")
	_check(encounter.queued_player_action().request.request_id == b.request.request_id, "invalid replacement preserves slot")
	player.state.recovery.inner_force.current = force_before
	_check(intent.cancel(b.request.request_id).code == Code.CANCELLED, "exact cancel")
	_check(BattleProjectionBuilder.build(session).queue_status == Queue.EMPTY, "cancel projection EMPTY")
	_check(intent.submit(&"qa.probe", third.character_id).accepted(), "queue for paused boundary")
	var queued_id: StringName = encounter.queued_player_action().request.request_id
	var reader := BattleFeedbackReader.new()
	var first: Array[BattleFeedbackProjection] = reader.read_new(coordinator, BattleProjectionBuilder.build(session))
	_check(not first.is_empty(), "read tactical events")
	_check(reader.read_new(coordinator, BattleProjectionBuilder.build(session)).is_empty(), "cursor never duplicates history")
	tree.paused = true
	var calls: int = random.calls
	coordinator.advance_scheduler(100)
	_check(encounter.queued_player_action().request.request_id == queued_id and random.calls == calls, "pause keeps queue/RNG, no catch-up")
	_check(BattleProjectionBuilder.build(session).queued_action().request.request_id == queued_id, "paused projection retains slot")
	tree.paused = false
	coordinator.advance_scheduler(1)
	_check(player.busy.busy_value == 1, "ordinary busy 2->1 unchanged")
	coordinator.advance_scheduler(1)
	_check(player.busy.busy_value == 0 and encounter.queued_player_action() != null, "1->0 opportunity does not execute slot")
	var before_execute: int = player.state.recovery.inner_force.current
	var before_atman: int = third.character_state.recovery.atman.current
	coordinator.advance_scheduler(0)
	_check(encounter.queued_player_action() == null, "next boundary consumes slot")
	_check(player.state.recovery.inner_force.current == before_execute - 1 and third.character_state.recovery.atman.current == before_atman + 1, "QA-only exact effect occurs at boundary")
	var after_execute: int = random.calls
	coordinator.advance_scheduler(0)
	_check(random.calls == after_execute, "no double execution")
	var mixed: Array[BattleFeedbackProjection] = reader.read_new(coordinator, BattleProjectionBuilder.build(session))
	var last_order: int = first[-1].progression_order
	for entry: BattleFeedbackProjection in mixed:
		_check(entry.progression_order > last_order, "ordinary+tactical sorted by semantic order")
		last_order = entry.progression_order
	_check(reader.recent().size() <= BattleFeedbackReader.RECENT_LINES and reader.recent()[-1].text == mixed[-1].lines()[-1].text, "latest lines, newest last")
	_check(reader.read_new(coordinator, BattleProjectionBuilder.build(session)).is_empty(), "incremental read remains empty without events")
	_check(coordinator.active_scheduler().events_after(last_order).is_empty(), "ordinary suffix accessor")
	_check(coordinator.active_scheduler().player_tactics().events_after(last_order).is_empty(), "tactical suffix accessor")
	_check(intent.submit(&"qa.probe", third.character_id).accepted(), "execution rejection fixture")
	player.state.recovery.inner_force.current = 0
	calls = random.calls
	coordinator.advance_scheduler(0)
	_check(encounter.queued_player_action() == null and random.calls == calls, "execution rejection clears without RNG")
	var rejected: Array[BattleFeedbackProjection] = reader.read_new(coordinator, BattleProjectionBuilder.build(session))
	_check(rejected[-1].text == "你无法qa.probe：条件不足。", "one refusal line; the follow-up cancel is not told twice: %s" % rejected[-1].text)
	_check(Setup.complete(session), "typed completion fixture")
	ui.refresh_projection()
	_check(not ui.visible and session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).session.shared_ui().visible, "completion restores HUD")
	var completed_order: int = reader.last_consumed_order
	_check(reader.read_new(coordinator, BattleProjectionBuilder.build(session)).is_empty() and reader.last_consumed_order == completed_order, "inactive retains completed cursor; next encounter resets it")
	_check(intent.submit(&"qa.probe").code == Code.INACTIVE, "post-completion adapter inert")
	session.free()
	await _settle(tree, 2)


func _test_shell_battle(tree: SceneTree) -> void:
	var original_size: Vector2i = tree.root.size
	var original_scale: Vector2i = tree.root.content_scale_size
	tree.root.content_scale_size = Vector2i.ZERO
	tree.root.size = Vector2i(1280, 720)
	var shell: ApplicationShellController = ShellScene.instantiate()
	shell.configure_before_start(GameSaveStorageProfile.isolated_test("cxr6"), Fixtures.MemoryFiles.new(), null, Fixtures.MemoryFiles.new(), Fixtures.FakeWindowCapability.new())
	var safe := FakeSafe.new()
	safe.metrics = _window()
	var presenter: SafeAreaPresenter = shell.get_node("SafeAreaPresentation")
	presenter.set_capability(safe)
	tree.root.add_child(shell)
	await _settle(tree)
	await _click(tree, shell.new_game_button)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.NEW_GAME_SETUP, "real New Game opens character setup")
	preload("res://tests/support/technical_shell_fixture.gd").start(shell)
	await _settle(tree, 25)
	var session: WorldSessionController = shell.runtime_host().current_session()
	_check(session != null and session.is_initialized(), "explicit technical Battle fixture initialized")
	if session == null:
		shell.free()
		tree.root.size = original_size
		tree.root.content_scale_size = original_scale
		return
	session.set_process(false)
	var ui: BattlePresentationController = session.get_node("BattlePresentationLayer/BattleSurface")
	_check(not ui.visible and session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).session.shared_ui().visible, "no encounter leaves world UI unchanged")
	_check(Setup.start(session, &"cxr6.shell").succeeded(), "Shell encounter start")
	await _settle(tree)
	_check(ui.visible and not session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).session.shared_ui().visible, "Session overlay active, exploration HUD yielded")
	_check(Deck.outside(ui, safe.metrics.viewport_rect()).is_empty(), "first-population layout converges without a window change: " + Deck.outside(ui, safe.metrics.viewport_rect()))
	await _click(tree, ui.hud.deck.log_button)
	_check(ui.log_panel.visible, "a click reaches the Battle Log")
	_check(session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).selected_interaction_target() == null, "a Battle Log click does not reach world picking")
	await _press(tree, KEY_BACKSPACE)
	_check(not ui.log_panel.visible and ui.visible and not tree.paused, "返回 (Backspace) closes the log, not the Battle")
	await _press(tree, KEY_ESCAPE)
	_check(shell.pause_visible() and tree.paused and ui.visible, "Esc opens the shared Pause over the Battle")
	await _click(tree, shell.resume_button)
	_check(not tree.paused and ui.visible, "Resume returns same Battle")
	for window: Array in WINDOWS:
		safe.metrics = _window(window[0], window[1])
		# (The interface fills the window itself: the window is really this size.)
		tree.root.size = Vector2i(safe.metrics.viewport_rect().size.ceil())
		var rect := Rect2(Vector2.ZERO, Vector2(tree.root.size))
		presenter.refresh()
		await _settle(tree)
		# (The interface is drawn on its 1280×720 canvas and scaled as one: the plates at the
		# top corners, the deck at the foot.)
		_check(Deck.outside(ui, rect).is_empty(), "the battle's plates, deck and buttons fit a %s window: %s" % [rect.size, Deck.outside(ui, rect)])
		_check(ui.hud.deck.log_button.is_visible_in_tree() and rect.encloses(ui.hud.deck.log_button.get_global_rect()), "log button inside the window")
	safe.metrics = _window()
	tree.root.size = Vector2i(1280, 720)
	presenter.refresh()
	await _settle(tree)
	_check(Setup.complete(session), "same Session completes")
	await _settle(tree)
	_check(not ui.visible and session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).session.shared_ui().visible, "world UI restored")
	_check(not Input.is_action_pressed("move_right"), "no stale movement replay")
	_check(shell.runtime_host().current_session() == session, "same Session identity")
	# Same production UI, explicitly test-injected policies; no production actions.
	Setup.register_probes(session)
	var random := Setup.CountingRandom.new()
	session.configure_combat_random_source(random)
	_check(Setup.start(session, &"cxr6.shell.qa", true).succeeded(), "QA-only UI composition")
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	var encounter: CombatEncounter = coordinator.active_encounter()
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var enemy: NpcRuntimeState = session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).npc_runtimes()[0]
	var third: NpcRuntimeState = session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).npc_runtimes()[1]
	encounter.set_current_target(player.character_id, enemy.character_id)
	await _settle(tree)
	var force_before: int = player.state.recovery.inner_force.current
	# (The fixture's orders are neither 绝招 nor 运功: they stand in the 「…」 list.)
	var probes: Array[StringName] = []
	for info: CombatTacticalActionInfo in ui.current_projection().actions():
		probes.append(info.action_id)
	await _click(tree, ui.hud.deck.more_button)
	await _click(tree, ui.hud.deck.action_buttons[probes[0]])
	_check(encounter.queued_player_action() != null, "an actual click queues the action")
	_check(Deck.outside(ui, safe.metrics.viewport_rect()).is_empty(), "first QA button/queue reflow stays in the window: " + Deck.outside(ui, safe.metrics.viewport_rect()))
	_check(player.state.recovery.inner_force.current == force_before and random.calls == 0, "UI click receipt no resource/RNG/execution")
	_check(ui.current_projection().queue_status == Queue.READY, "UI displays READY")
	var first_id: StringName = encounter.queued_player_action().request.request_id
	player.busy.start_busy(2)
	await _settle(tree)
	_check(ui.current_projection().queue_status == Queue.WAITING_FOR_BUSY, "UI displays WAITING_FOR_BUSY")
	await _click(tree, ui.hud.deck.more_button)
	await _click(tree, ui.hud.deck.action_buttons[probes[1]])
	var replacement_id: StringName = encounter.queued_player_action().request.request_id
	_check(replacement_id != first_id, "an actual click replaces the busy slot")
	player.state.recovery.inner_force.current = 0
	await _click(tree, ui.hud.deck.more_button)
	await _click(tree, ui.hud.deck.action_buttons[probes[0]])
	_check(encounter.queued_player_action().request.request_id == replacement_id, "invalid UI replacement preserves queue")
	_check(ui.current_projection().queued_action().request.request_id == replacement_id, "invalid UI replacement preserves displayed authoritative queue")
	player.state.recovery.inner_force.current = force_before
	encounter.set_current_target(player.character_id, third.character_id) # Unit setup, not a UI selector.
	await _settle(tree)
	_check(ui.current_projection().current_target_id == third.character_id and ui.current_projection().queued_action().resolved_target_id == enemy.character_id, "UI current/queued target distinction")
	_check(ui.hud.deck.cancel_button != null and ui.hud.deck.cancel_button.tooltip_text.contains(" · 目标："), "queued target visibly labeled separately (on 取消's medal): " + ("" if ui.hud.deck.cancel_button == null else ui.hud.deck.cancel_button.tooltip_text))
	await _press(tree, KEY_ESCAPE)
	_check(tree.paused and encounter.queued_player_action().request.request_id == replacement_id, "shared Pause keeps exact pending request")
	var busy_before: int = player.busy.busy_value
	await _settle(tree, 20)
	_check(random.calls == 0 and player.busy.busy_value == busy_before, "paused UI advances neither RNG nor busy")
	await _click(tree, shell.resume_button)
	_check(ui.current_projection().queued_action().request.request_id == replacement_id, "Resume reprojects, never resubmits")
	_check(ui.is_ancestor_of(tree.root.gui_get_focus_owner()), "Resume focus returns to Battle, not hidden world")
	await _click(tree, ui.hud.deck.cancel_button)
	_check(encounter.queued_player_action() == null and ui.current_projection().queue_status == Queue.EMPTY, "an actual Cancel click reflects authoritative EMPTY")
	# Reflow with real registered buttons AND a queued target, the densest CXR6 view.
	await _click(tree, ui.hud.deck.more_button)
	await _click(tree, ui.hud.deck.action_buttons[probes[0]])
	for window: Array in WINDOWS:
		safe.metrics = _window(window[0], window[1])
		# (The interface fills the window itself: the window is really this size.)
		tree.root.size = Vector2i(safe.metrics.viewport_rect().size.ceil())
		var rect := Rect2(Vector2.ZERO, Vector2(tree.root.size))
		presenter.refresh()
		await _settle(tree)
		_check(Deck.outside(ui, rect).is_empty(), "queued QA content fits a %s window: %s" % [rect.size, Deck.outside(ui, rect)])
		_check(ui.hud.deck.cancel_button != null and rect.encloses(ui.hud.deck.cancel_button.get_global_rect()), "cancel button remains inside the window")
		_check(ui.hud.report.get_line_count() <= 1, "the report is one line: it never wraps over the fight")
	_check(Setup.complete(session), "QA encounter completion")
	await _settle(tree)
	shell.free()
	await _settle(tree, 2)
	tree.root.size = original_size
	tree.root.content_scale_size = original_scale


func _test_restored_session_battle(tree: SceneTree) -> void:
	var original_size: Vector2i = tree.root.size
	var original_scale: Vector2i = tree.root.content_scale_size
	tree.root.content_scale_size = Vector2i.ZERO
	tree.root.size = Vector2i(1280, 720)
	var bytes: PackedByteArray = await preload("res://tests/application/application_shell_phase10c1b_test.gd").new()._valid_save_bytes(tree)
	var profile := GameSaveStorageProfile.isolated_test("cxr6-restore")
	var files := Fixtures.MemoryFiles.new()
	files.files[profile.canonical_path()] = bytes
	var shell: ApplicationShellController = ShellScene.instantiate()
	_check(shell.configure_before_start(profile, files, null, Fixtures.MemoryFiles.new(), Fixtures.FakeWindowCapability.new()), "restore fixture configures isolated storage")
	var safe := FakeSafe.new()
	safe.metrics = _window()
	var presenter: SafeAreaPresenter = shell.get_node("SafeAreaPresentation")
	presenter.set_capability(safe)
	tree.root.add_child(shell)
	await _settle(tree)
	await _click(tree, shell.continue_button)
	await _settle(tree, 25)
	var session: WorldSessionController = shell.runtime_host().current_session()
	_check(session != null and session.is_initialized(), "real Continue restores and commits Session through staging reparent")
	if session == null:
		shell.free()
		tree.root.size = original_size
		tree.root.content_scale_size = original_scale
		return
	session.set_process(false)
	var ui: BattlePresentationController = session.get_node("BattlePresentationLayer/BattleSurface")
	_check(presenter.metrics_changed.is_connected(ui._apply_metrics), "restored Battle reconnects the shared layout metrics after reparent")
	_check(Setup.start(session, &"cxr6.restored").succeeded(), "restored Session can establish controlled encounter")
	await _settle(tree)
	_check(ExplorationPresentationBlocker.is_blocked(tree), "restored Battle blocks exploration after reentry")
	safe.metrics = _window(Vector2(1280, 800), 1.5)
	tree.root.size = Vector2i(safe.metrics.viewport_rect().size.ceil())
	presenter.refresh()
	await _settle(tree)
	_check(is_equal_approx(ui.hud.k, minf(1.0, minf(ui.hud.size.x / 1280.0, ui.hud.size.y / 720.0))) and Deck.outside(ui, Rect2(Vector2.ZERO, ui.hud.size)).is_empty(), "restored Battle follows a later 界面缩放 change: k %.3f in %s" % [ui.hud.k, ui.hud.size])
	_check(Setup.complete(session), "restored controlled encounter completes")
	await _settle(tree)
	_check(not ExplorationPresentationBlocker.is_blocked(tree) and session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).session.shared_ui().visible, "restored completion releases presentation context")
	shell.free()
	await _settle(tree, 2)
	tree.root.size = original_size
	tree.root.content_scale_size = original_scale
