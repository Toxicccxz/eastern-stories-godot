extends RefCounted

## 新手提示 A (owner, 2026-12-01; DECISIONS「新手提示」): tips.json loads and names real input
## actions; the settings file's sixteenth version keeps 新手提示 and what this machine learned;
## in the world each tip shows at its moment, one at a time, and goes once done (walk, E, close,
## ask, the menu and its pages), the read-only one after its time; learned tips stay learned and
## are kept at once; off shows none; the 百科 lists what was learned.

const ShellTests := preload("res://tests/application/application_shell_test.gd")

const WAITER_SPAWN: StringName = &"snow.inn.waiter"

var _count: int = 0
var _failures: Array[String] = []
var _kept: int = 0


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var feel: FeelDefinition = GameContent.catalog().pacing().feel
	var learned: PackedStringArray = NewcomerTips.learned
	var keep: Callable = NewcomerTips.keep_learned
	var shown: bool = NewcomerTips.shown
	_test_data()
	_test_definition()
	_test_settings()
	NewcomerTips.learned = PackedStringArray()
	NewcomerTips.keep_learned = func() -> void: _kept += 1
	GameContent.catalog().pacing().feel = FeelDefinition.new().but({"tip_ms": 3000, "dialogue_char_ms": 12})
	await _test_in_the_world(tree)
	GameContent.catalog().pacing().feel = feel
	NewcomerTips.learned = learned
	NewcomerTips.keep_learned = keep
	NewcomerTips.shown = shown
	return {"assertions": _count, "failures": _failures.duplicate()}


## Every tip reads; each `{action}` is an input action; `after` names a tip before it.
func _test_data() -> void:
	var tips: Array[TipDefinition] = GameContent.catalog().tips()
	_check(tips.size() >= 8, "the first tips load: %d" % tips.size())
	var seen: Array[StringName] = []
	for tip: TipDefinition in tips:
		for action: StringName in TipDefinition.actions_in(tip.hint):
			_check(InputMap.has_action(action), "%s names the action %s" % [tip.tip_id, action])
		_check(tip.after.is_empty() or seen.has(tip.after), "%s comes after an earlier tip" % tip.tip_id)
		seen.append(tip.tip_id)
		# 引导步: a guide says what passes while it holds the game, each a real action.
		_check(not tip.guided() or not tip.allows.is_empty(), "%s, a guide, says what passes" % tip.tip_id)
		for action: StringName in tip.allows:
			_check(InputMap.has_action(action), "%s lets the action %s pass" % [tip.tip_id, action])
		_check(not tip.allows.has(TipCoach.SKIP_ACTION), "%s keeps the skip's key for the skip" % tip.tip_id)
	_check(GameContent.catalog().tip(&"move") != null and GameContent.catalog().tip(&"move").learned_by == &"moved", "the walking tip")
	var move: TipDefinition = GameContent.catalog().tip(&"move")
	_check(move.guided() and move.target == &"player" and move.allows == [&"move_up", &"move_left", &"move_down", &"move_right"], "walking is a guide on the player that lets walking pass: %s" % [move.allows])
	_check(not GameContent.catalog().tip(&"objective").guided() and GameContent.catalog().tip(&"objective").target == &"objective", "the 目标 rows' tip stays a board, its rows framed")
	_check(TestFeel.production.guide_skip_seconds > 0.3 and is_zero_approx(TestFeel.production.tip_seconds), "the skip is a hold, not a tap (%.2f s); the suites' feel has no tips" % TestFeel.production.guide_skip_seconds)


func _test_definition() -> void:
	var errors: Array[String] = []
	TipDefinition.from_record(ContentRecordReader.new({"id": "t", "source": "test", "shows_on": "somewhere", "learned_by": "moved", "hint": "甲"}, "test", errors))
	_check(not errors.is_empty(), "an unknown moment is refused")
	errors.clear()
	TipDefinition.from_record(ContentRecordReader.new({"id": "t", "source": "test", "shows_on": "start", "learned_by": "slept", "hint": "甲"}, "test", errors))
	_check(not errors.is_empty(), "an unknown deed is refused")
	for wrong: Dictionary in [{"style": "banner"}, {"points_at": "moon"}, {"allows": ["interact"]}, {"keeps_focus": true}, {"points_at": "popup_row"}, {"points_at": "player", "points_at_row": "打听"}, {"style": "guide", "learned_by": "read", "allows": ["interact"]}]:
		errors.clear()
		var record: Dictionary = {"id": "t", "source": "test", "shows_on": "start", "learned_by": "moved", "hint": "甲"}
		record.merge(wrong, true)
		TipDefinition.from_record(ContentRecordReader.new(record, "test", errors))
		_check(not errors.is_empty(), "refused: %s" % [wrong])
	errors.clear()
	var guide := TipDefinition.from_record(ContentRecordReader.new({"id": "t", "source": "test", "shows_on": "popup", "learned_by": "asking", "hint": "甲", "style": "guide", "points_at": "popup_row", "points_at_row": "打听", "allows": ["move", "interact"], "keeps_focus": true}, "test", errors))
	_check(errors.is_empty() and guide.guided() and guide.allows.size() == 5 and guide.keeps_focus, "a guide reads: %s %s" % [errors, guide.allows])
	_check(TipDefinition.token_split("按 {interact} 说话{x") == ["按 ", "{interact}", " 说话{x"], "tokens split: %s" % [TipDefinition.token_split("按 {interact} 说话{x")])
	_check(TipDefinition.actions_in("{move}，{ui_cancel}") == [&"move_up", &"move_left", &"move_down", &"move_right", &"ui_cancel"], "{move} is four actions")
	var devices: InputDevices = InputDevices.shared()
	var kind: int = devices.kind
	devices.set_kind(InputDevices.Kind.KEYBOARD_MOUSE)
	_check(TipText.glyphs_of("move").size() == 4 and TipText.written("{interact}") == "【E】", "keys: four for walking, E: %s" % TipText.written("{move}{interact}"))
	devices.set_kind(InputDevices.Kind.GAMEPAD)
	_check(TipText.glyphs_of("move").size() == 1 and TipText.glyphs_of("interact").size() == 1, "a pad: the stick once, a button: %s" % TipText.written("{move}{interact}"))
	devices.set_kind(InputDevices.Kind.TOUCH)
	_check(TipText.written("{interact} 交谈") == " 交谈", "touch: no button drawn")
	devices.set_kind(kind)


## Version 15 reads as on, none learned; 16 keeps both; a 16 without them is refused.
func _test_settings() -> void:
	var files := ShellTests.MemoryFiles.new()
	var repository := ApplicationSettingsRepository.new(files)
	repository.write(ApplicationSettingsSnapshot.defaults().with_master_volume(60).with_dialogue_auto(false))
	var lines: PackedStringArray = []
	for line: String in files.files[ApplicationSettingsRepository.SETTINGS_PATH].get_string_from_utf8().split("\n"):
		if not line.begins_with("newcomer_tips") and not line.begins_with("tips_learned"):
			lines.append(line.replace("schema_version=16", "schema_version=15"))
	var v15: String = "\n".join(lines)
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = v15.to_utf8_buffer()
	var old: ApplicationSettingsResult = repository.load()
	_check(old.succeeded() and old.snapshot().newcomer_tips() and old.snapshot().tips_learned().is_empty() and not old.snapshot().dialogue_auto() and old.snapshot().master_volume() == 60, "a version 15 file: tips on, none learned, the rest kept (%s)" % old.outcome())
	if not old.succeeded():
		return
	var written: ApplicationSettingsResult = repository.write(old.snapshot().with_newcomer_tips(false).with_tips_learned(PackedStringArray(["move", "talk"])))
	var back: ApplicationSettingsResult = repository.load()
	_check(written.succeeded() and back.succeeded() and back.snapshot().version() == 16 and not back.snapshot().newcomer_tips() and back.snapshot().tips_learned() == PackedStringArray(["move", "talk"]), "written and read back")
	_check(back.snapshot().with_battle(BattlePace.Speed.SLOW, true, BattlePace.AfterKnockout.ASK).tips_learned().size() == 2, "another setting keeps what was learned")
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = v15.replace("schema_version=15", "schema_version=16").to_utf8_buffer()
	_check(repository.load().outcome() == ApplicationSettingsResult.Outcome.INVALID_SETTINGS, "a version 16 file without them is refused")
	ApplicationSettingsService._apply_battle(back.snapshot())
	_check(not NewcomerTips.shown and NewcomerTips.is_learned(&"talk"), "applied")
	ApplicationSettingsService._apply_battle(ApplicationSettingsSnapshot.defaults())
	_check(NewcomerTips.shown and NewcomerTips.learned.is_empty(), "on by default, nothing learned")


func _test_in_the_world(tree: SceneTree) -> void:
	var session: WorldSessionController = (load("res://scenes/world/oldpine/oldpine_world_session.tscn") as PackedScene).instantiate()
	session.configure_source_entry("提示", CharacterState.GENDER_MALE)
	session.deterministic_combat_seed = true
	session.deterministic_npc_seed = true
	session.deterministic_world_interaction_seed = true
	tree.root.add_child(session)
	await _frames(tree, 4)
	var ui: SharedGameplayUI = session.shared_ui()
	var coach: TipCoach = ui.tips
	var light: TipSpotlight = coach.spotlight()
	var screen := Rect2(Vector2.ZERO, ui.get_viewport().get_visible_rect().size)
	# 引导步: the walking step waits its moment (1.2 s), then holds the game: world time stands,
	# the screen dims but for the player, the line beside them, the skip's plate up.
	await _frames(tree, 30)
	_check(coach.shown_tip() == &"" and not session.world_time_held(), "not at once: %s" % coach.shown_tip())
	await _until(tree, func() -> bool: return coach.shown_tip() == &"move", 200)
	_check(coach.shown_tip() == &"move" and coach.guiding() and coach.shown_text().contains("【W】"), "the walking step, its keys written: %s" % coach.shown_text())
	await _frames(tree, 3)
	var map: WorldMapController = session.active_map() as WorldMapController
	var body: WorldCharacterBody2D = map.runtime_player_body()
	_check(session.world_time_held(), "the world stands still for it")
	_check(light.dims() and light.hole().has_point(map.screen_position(body.global_position, 40.0)), "the screen dims but for the player: %s" % light.hole())
	_check(screen.encloses(coach.card_rect()) and coach.card_rect().size.y > 20.0 and not coach.card_rect().intersects(light.hole()), "the line beside the player, on the screen: %s" % coach.card_rect())
	_check(coach.skip_chip().visible and coach.skip_chip().shown_text().contains("【Esc】") and screen.encloses(coach.skip_chip().get_global_rect()), "按住 Esc 跳过: %s" % coach.skip_chip().shown_text())
	# Only walking passes: the menu's key does nothing, and the frame shakes.
	_act(tree, &"menu_open")
	await _frames(tree, 2)
	_check(not ui.menu.is_presented() and light.nudged(), "another key waits, the frame shakes")
	# A click away from the player waits too.
	_click(tree, Vector2(8, screen.size.y - 8))
	_check(tree.root.is_input_handled(), "a click on the dimmed screen goes nowhere")
	# A pad's button that waits still turns the keys drawn into the pad's.
	var devices: InputDevices = InputDevices.shared()
	var kind: int = devices.kind
	devices.set_kind(InputDevices.Kind.KEYBOARD_MOUSE)
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_X
	button.pressed = true
	tree.root.push_input(button)
	_check(devices.is_gamepad() and tree.root.is_input_handled() and not coach.shown_text().contains("【W】"), "a pad's button waits, and the step shows the pad's stick: %s" % coach.shown_text())
	devices.set_kind(kind)
	# It has no time limit.
	await _frames(tree, 220)
	_check(coach.shown_tip() == &"move", "it waits as long as it takes")
	# Walking (the keys held, as a player's are): learned, and the world goes on.
	var from: Vector2 = body.global_position
	Input.action_press(&"move_right")
	for frame: int in 40:
		await tree.physics_frame
		if NewcomerTips.is_learned(&"move"):
			break
	Input.action_release(&"move_right")
	await _frames(tree, 2)
	_check(body.global_position.distance_to(from) >= TipCoach.MOVED_DISTANCE and NewcomerTips.is_learned(&"move") and _kept == 1, "walked under the hold: learned and kept at once (%d, %.0f)" % [_kept, body.global_position.distance_to(from)])
	_check(coach.shown_tip() == &"" and not session.world_time_held() and not light.dims() and not coach.skip_chip().visible, "the world goes on, the dim and the plate gone")
	# The objective tip is a board: read, it goes by itself after its time, learned; the rows it
	# speaks of framed, nothing dimmed, the world running (talk held back for it: whoever stands
	# in reach comes first, as listed).
	NewcomerTips.learned.append("talk")
	session.record_journal()
	ui.refresh_exploration()
	await _until(tree, func() -> bool: return coach.shown_tip() == &"objective", 200)
	await _frames(tree, 3)
	_check(coach.shown_tip() == &"objective" and not coach.guiding() and not session.world_time_held(), "the 目标 row's board, the world running: %s" % coach.shown_tip())
	_check(light.hole().has_area() and not light.dims() and light.hole().intersects(ui.player_objective.get_global_rect()), "the rows framed, nothing dimmed: %s" % light.hole())
	_check(coach.card_rect().end.x > screen.size.x - 40.0 and coach.card_rect().end.y > screen.size.y - 40.0, "a board at the bottom right: %s" % coach.card_rect())
	await _until(tree, func() -> bool: return coach.shown_tip() != &"objective", 260)
	_check(NewcomerTips.is_learned(&"objective"), "read through: learned")
	NewcomerTips.learned.remove_at(NewcomerTips.learned.find("talk"))
	# Beside the waiter: the step lights him, the player stands, only E passes.
	await _stand_at(tree, session, WAITER_SPAWN)
	map = session.active_map() as WorldMapController
	body = map.runtime_player_body()
	var waiter: WorldCharacterBody2D = null
	var waiter_id: StringName = &""
	for npc: NpcRuntimeState in map.npc_runtimes():
		if npc.definition().definition_id == &"snow.npc.waiter":
			waiter_id = npc.character_id
			waiter = map.runtime_body_for_character(npc.character_id)
	_check(waiter != null, "the waiter is here")
	if waiter == null:
		session.free()
		return
	body.global_position = waiter.global_position + Vector2(0, 30)
	await _until(tree, func() -> bool: return coach.shown_tip() == &"talk", 120)
	await _frames(tree, 3)
	_check(coach.shown_tip() == &"talk" and coach.guiding() and coach.shown_text().contains("【E】"), "someone under E: %s / %s" % [coach.shown_tip(), coach.shown_text()])
	_check(light.dims() and light.hole().has_point(map.screen_position(waiter.global_position, 40.0)), "the waiter lit: %s" % light.hole())
	from = body.global_position
	Input.action_press(&"move_left")
	for frame: int in 20:
		await tree.physics_frame
	Input.action_release(&"move_left")
	_check(body.global_position.distance_to(from) < 1.0, "the player stands while it shows: %.1f" % body.global_position.distance_to(from))
	await _frames(tree, 2)
	_act(tree, &"interact")
	await _frames(tree, 2)
	_check(ui.interaction_open() and NewcomerTips.is_learned(&"talk"), "E opens the popup: talk learned")
	# The popup's step: 打听 lit and focused; other rows and Esc wait.
	await _until(tree, func() -> bool: return coach.shown_tip() == &"popup", 120)
	await _frames(tree, 3)
	var ask_row: Button = ui.interaction_panel.button_of("打听")
	_check(coach.shown_tip() == &"popup" and ask_row != null and light.hole().encloses(ask_row.get_global_rect()), "the popup's step lights 打听: %s" % coach.shown_text())
	_check(ask_row != null and ask_row.has_focus(), "the focus is on 打听")
	_act(tree, &"ui_down")
	await _frames(tree, 2)
	_check(ask_row.has_focus() and light.nudged(), "another row cannot be gone to")
	# 长按跳过: a short press of Esc does nothing (the popup stays); held, the plate's bar fills;
	# held its whole time, this one step is skipped and counts as learned.
	_act(tree, &"ui_cancel")
	await _frames(tree, 6)
	_check(coach.skip_chip().progress() > 0.0 and coach.skip_chip().progress() < 1.0, "the bar fills while held: %.2f" % coach.skip_chip().progress())
	_act(tree, &"ui_cancel", false)
	await _frames(tree, 2)
	_check(ui.interaction_open() and coach.shown_tip() == &"popup" and coach.skip_chip().progress() == 0.0, "let go early: nothing skipped, nothing closed")
	_act(tree, &"ui_cancel")
	await _until(tree, func() -> bool: return NewcomerTips.is_learned(&"popup"), 60)
	_check(NewcomerTips.is_learned(&"popup") and coach.shown_tip() == &"" and not session.world_time_held_besides([SharedGameplayUI.INTERACTION_TIME_HOLD]), "held: the step is skipped and learned")
	# The key still down closes nothing (its repeats); let go and pressed anew it is Esc again.
	_act(tree, &"ui_cancel", true, true)
	_check(tree.root.is_input_handled(), "the held key's repeats are nobody's")
	await _frames(tree, 2)
	_check(ui.interaction_open() and coach._skip_spent, "the held key does not close the popup")
	_act(tree, &"ui_cancel", false)
	_check(not coach._skip_spent, "let go, the key is the game's again")
	_check(not NewcomerTips.is_learned(&"ask"), "one step skipped, not the next")
	# Again, done as it asks: the confirm on 打听 brings the topics up.
	NewcomerTips.learned.remove_at(NewcomerTips.learned.find("popup"))
	await _until(tree, func() -> bool: return coach.shown_tip() == &"popup", 120)
	await _frames(tree, 3)
	_act(tree, &"ui_accept")
	_act(tree, &"ui_accept", false)
	await _frames(tree, 3)
	_check(ui.dialogue_box.hosting() and NewcomerTips.is_learned(&"popup"), "the confirm on 打听: the topics come up, learned")
	# The topics' step: the topics lit, Esc does not leave, a topic asked teaches it.
	await _until(tree, func() -> bool: return coach.shown_tip() == &"ask", 120)
	await _frames(tree, 3)
	var topics: Control = ui.dialogue_box.hosted().find_child("Topics", true, false) as Control
	_check(coach.shown_tip() == &"ask" and coach.guiding() and light.hole().encloses(topics.get_global_rect()), "the topics' step lights them: %s" % light.hole())
	var box: Rect2 = ui.dialogue_box.panel().get_global_rect()
	_check(screen.encloses(coach.card_rect()) and not coach.card_rect().intersects(box) and not coach.skip_chip().get_global_rect().intersects(box), "its line and the plate clear of the dialogue box: %s, %s" % [coach.card_rect(), coach.skip_chip().get_global_rect()])
	var focused: Control = ui.get_viewport().gui_get_focus_owner()
	_check(focused != null and topics.is_ancestor_of(focused), "the focus is on a topic")
	_act(tree, &"ui_cancel")
	_act(tree, &"ui_cancel", false)
	await _frames(tree, 2)
	_check(ui.dialogue_box.hosting() and coach.shown_tip() == &"ask", "a short Esc does not leave the conversation")
	var line: String = ui.dialogue_box.line()
	_act(tree, &"ui_accept")
	_act(tree, &"ui_accept", false)
	await _frames(tree, 3)
	_check(ui.dialogue_box.line() != line and NewcomerTips.is_learned(&"ask") and coach.shown_tip() == &"", "a topic asked: learned (%s)" % ui.dialogue_box.line())
	await _until(tree, func() -> bool: return not ui.dialogue_box.typing(), 300)
	ui.dialogue_box.close()
	await _frames(tree, 2)
	# The menu: its step after a while of walking lights the 菜单 button; M opens it; its pages'
	# step lights the tabs, and a page turned teaches it.
	var menu_tip: TipDefinition = GameContent.catalog().tip(&"menu")
	var wait: float = menu_tip.wait_seconds
	menu_tip.wait_seconds = 0.2
	await _until(tree, func() -> bool: return coach.shown_tip() == &"menu", 120)
	menu_tip.wait_seconds = wait
	await _frames(tree, 3)
	_check(coach.shown_tip() == &"menu" and coach.shown_text().contains("【M】") and light.hole().encloses(ui._presentation_layout.menu_button.get_global_rect()), "the menu's step lights its button: %s" % coach.shown_text())
	_act(tree, &"interact")
	await _frames(tree, 2)
	_check(not ui.interaction_open() and not ui.menu.is_presented(), "E waits")
	_act(tree, &"menu_open")
	await _frames(tree, 2)
	_check(ui.menu.is_presented() and NewcomerTips.is_learned(&"menu"), "M opens it: learned")
	await _until(tree, func() -> bool: return coach.shown_tip() == &"menu_pages", 120)
	await _frames(tree, 3)
	_check(coach.shown_tip() == &"menu_pages" and coach.guiding() and light.hole().intersects(ui.menu.tab_row().get_global_rect()), "the pages' step lights the tabs")
	_act(tree, &"menu_open")
	await _frames(tree, 2)
	_check(ui.menu.is_presented(), "M does not close it now")
	var tab: int = ui.menu.current_tab()
	_act(tree, &"menu_tab_next")
	await _frames(tree, 2)
	_check(ui.menu.current_tab() != tab and NewcomerTips.is_learned(&"menu_pages") and coach.shown_tip() == &"", "another page: learned")
	ui.close_menu()
	await _frames(tree, 2)
	# A step with nothing to do but read (a fight's 节拍条): the confirm goes on, and is nothing
	# else's.
	var read := TipDefinition.from_record(ContentRecordReader.new({"id": "test_read", "source": "test", "shows_on": "start", "learned_by": "read", "style": "guide", "points_at": "player", "hint": "看这里。{interact} 继续。"}, "test", []))
	GameContent.catalog().tips().append(read)
	await _until(tree, func() -> bool: return coach.shown_tip() == &"test_read", 120)
	_check(coach.shown_tip() == &"test_read" and read.allows == [&"interact", &"ui_accept"], "a step that is read")
	await _frames(tree, 200)
	_check(coach.shown_tip() == &"test_read", "it does not go by itself")
	_act(tree, &"interact")
	await _frames(tree, 2)
	_check(NewcomerTips.is_learned(&"test_read") and coach.shown_tip() == &"" and not ui.interaction_open(), "the confirm goes on, and opens nothing")
	GameContent.catalog().tips().erase(read)
	# Learned stays learned; the 百科 lists them.
	var review: CodexContent.Entry = null
	for entry: CodexContent.Entry in CodexContent.entries(CodexContent.Section.LORE, session.player_runtime().state, GameContent.catalog()):
		if entry.key == "tips.review":
			review = entry
	_check(review != null and review.group == "入门" and review.paragraphs.size() == NewcomerTips.learned.size() - 1, "提示回顾 lists the learned tips")
	# Off: none shows, even one whose moment comes; switched off under a step, the game is let go.
	NewcomerTips.learned = PackedStringArray()
	NewcomerTips.shown = false
	await _frames(tree, 100)
	_check(coach.shown_tip() == &"", "off: no tip")
	NewcomerTips.shown = true
	await _until(tree, func() -> bool: return coach.shown_tip() != &"", 200)
	_check(coach.shown_tip() == &"move" and coach.guiding() and session.world_time_held(), "on, forgotten: they show again, the world held from the first frame: %s" % coach.shown_tip())
	NewcomerTips.shown = false
	await _frames(tree, 2)
	_check(coach.shown_tip() == &"" and not session.world_time_held(), "switched off under a step: the world goes on")
	NewcomerTips.shown = true
	session.free()
	await tree.process_frame


## The player's input, through the window as a key's would go (TipCoach._input first).
func _act(tree: SceneTree, action: StringName, pressed: bool = true, echo: bool = false) -> void:
	var event: InputEvent
	if echo:
		# Only a key repeats: the key the action is bound to.
		for bound: InputEvent in InputMap.action_get_events(action):
			if bound is InputEventKey:
				var key: InputEventKey = bound.duplicate()
				key.pressed = true
				key.echo = true
				event = key
				break
	if event == null:
		var act := InputEventAction.new()
		act.action = action
		act.pressed = pressed
		event = act
	tree.root.push_input(event)


func _click(tree: SceneTree, at: Vector2) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = at
	click.global_position = at
	tree.root.push_input(click, true)


func _stand_at(tree: SceneTree, session: WorldSessionController, spawn_id: StringName) -> void:
	var spawn: NpcSpawnDefinition = GameContent.catalog().spawn(spawn_id)
	session.handoff_to(spawn.map_id, spawn.zone_id, spawn.zone_id, spawn.spawn_point_ids()[0])
	for frame: int in 4:
		await tree.physics_frame
	await tree.process_frame


func _until(tree: SceneTree, done: Callable, frames: int) -> void:
	for frame: int in frames:
		if done.call():
			return
		await tree.process_frame


func _frames(tree: SceneTree, count: int) -> void:
	for index: int in count:
		await tree.process_frame


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append(label)
