extends RefCounted

## 新手提示 A (owner, 2026-12-01; DECISIONS「新手提示」): tips.json loads and names real input
## actions; the settings file's sixteenth version keeps 新手提示 and what this machine learned;
## in the world each tip shows at its moment, one at a time, and goes once done (walk, E, close,
## ask, the menu and its pages), the read-only one after its time; learned tips stay learned and
## are kept at once; off shows none; the 百科 lists what was learned.
## 新手提示 B: the first fight's coach — at the first move choice the fight's steps come in turn
## (手, 对手, 选一招; at the next choice 克制, 你), then its boards (姿态, 气低, 了结 / 放过).
## 新手提示 C: 拜师's step over its question (read before the choice, the choice not made by it);
## boards on the popup's rows and pages (切磋, 购买, 请教 — learned by a lesson), on the 武学 page
## (下一步, 练习, 打坐) and for what the player's own state brings (实战经验, worn, 食物 and 饮水,
## a ghost, 已自动存档).
## A guide's step and a growth scroll take turns: neither is read under the other's dim.

const ShellTests := preload("res://tests/application/application_shell_test.gd")

const WAITER_SPAWN: StringName = &"snow.inn.waiter"
const RATS_SPAWN: StringName = &"snow.inn_upstairs.inn_2f.rats"
const RAT: StringName = &"snow.npc.rat"
const MASTER_SPAWN: StringName = &"snow.school_compound.schoolhall.master"
const MASTER: StringName = &"common.npc.swordsman.master"
const WAITER: StringName = &"snow.npc.waiter"
## 新手提示 C's tips.
## What a hint calls by name (「请师父安排」) is there to be seen while the hint shows (DECISIONS「新手提示」):
## these alone are not, and why.
const NAMED_ELSEWHERE: Dictionary[StringName, Array] = {
	&"objective": ["指路"], # on the 任务 page, as the hint says
	&"worn": ["歇到回满"], # on the 武学 page, as the hint says
}
const GROWTH: Array[StringName] = [&"apprentice", &"learn", &"spar", &"shop", &"arts", &"arts_detail", &"practice", &"exercise", &"gained", &"worn", &"supplies", &"ghost", &"autosaved"]

var _count: int = 0
var _failures: Array[String] = []
var _kept: int = 0
var _coach: TipCoach
## The tips whose names were looked for on the screen, and the frames the one up now has stood.
var _named: Dictionary[StringName, bool] = {}
var _stood: int = 0


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var feel: FeelDefinition = GameContent.catalog().pacing().feel
	var learned: PackedStringArray = NewcomerTips.learned
	var keep: Callable = NewcomerTips.keep_learned
	var shown: bool = NewcomerTips.shown
	# (_test_settings() applies a settings snapshot: the fights of the suites after this one keep
	# the opening the runner gave them.)
	var opening: int = BattlePace.opening
	_test_data()
	_test_definition()
	_test_settings()
	NewcomerTips.learned = PackedStringArray()
	NewcomerTips.keep_learned = func() -> void: _kept += 1
	GameContent.catalog().pacing().feel = FeelDefinition.new().but({"tip_ms": 3000, "dialogue_char_ms": 12})
	tree.process_frame.connect(_names_on_screen)
	await _test_in_the_world(tree)
	NewcomerTips.learned = PackedStringArray()
	await _test_in_a_fight(tree)
	await _test_growth(tree)
	await _test_scrolls_first(tree)
	tree.process_frame.disconnect(_names_on_screen)
	for tip: TipDefinition in GameContent.catalog().tips():
		_check(_names_in(tip.hint).is_empty() or _named.has(tip.tip_id), "%s: shown here, its names looked for" % tip.tip_id)
	GameContent.catalog().pacing().feel = feel
	NewcomerTips.learned = learned
	NewcomerTips.keep_learned = keep
	NewcomerTips.shown = shown
	BattlePace.opening = opening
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
	_check(move.guided() and move.target == &"player" and move.allows == [&"move_up", &"move_left", &"move_down", &"move_right", &"run", &"glide"], "the guide accepts walking, running and gliding: %s" % [move.allows])
	# 新手提示 B: the fight's steps in their order; E is the fight's 换目标, so the confirm alone chooses.
	var chain: Array[StringName] = []
	for tip: TipDefinition in tips:
		if tip.in_fight() and tip.guided() and tip.tip_id != &"fight_exert":
			chain.append(tip.tip_id)
			_check(tip.shows_on == &"fight_turn" and String(tip.target).begins_with("fight_"), "%s waits for the move choice, on the battle panel" % tip.tip_id)
	_check(chain == [&"fight_hands", &"fight_foe", &"fight_move", &"fight_ring", &"fight_self", &"fight_flow"], "the first fight's steps: %s" % [chain])
	var choose: TipDefinition = GameContent.catalog().tip(&"fight_move")
	_check(choose != null and choose.learned_by == &"fight_move" and choose.keeps_focus and choose.allows.has(&"ui_accept") and not choose.allows.has(&"interact"), "选一招 is done by choosing one, with the confirm")
	_check(not GameContent.catalog().tip(&"objective").guided() and GameContent.catalog().tip(&"objective").target == &"objective", "the 目标 rows' tip stays a board, its rows framed")
	# 新手提示 C: one step (拜师's, over its question, read), the rest boards.
	for id: StringName in GROWTH:
		var tip: TipDefinition = GameContent.catalog().tip(id)
		_check(tip != null and tip.guided() == (id == &"apprentice") and not tip.in_fight(), "%s: C's, a board but for 拜师's step" % id)
	var apprentice: TipDefinition = GameContent.catalog().tip(&"apprentice")
	_check(apprentice.shows_on == &"page_asks" and apprentice.page_of == "拜师" and apprentice.learned_by == &"read" and apprentice.target == &"page", "拜师's step is read on its confirm page")
	_check(GameContent.catalog().tip(&"learn").learned_by == &"taught" and GameContent.catalog().tip(&"learn").page_of == "请教", "请教's board is learned by a lesson")
	_check(TestFeel.production.guide_skip_seconds > 0.3 and is_zero_approx(TestFeel.production.tip_seconds), "the skip is a hold, not a tap (%.2f s); the suites' feel has no tips" % TestFeel.production.guide_skip_seconds)


func _test_definition() -> void:
	var errors: Array[String] = []
	TipDefinition.from_record(ContentRecordReader.new({"id": "t", "source": "test", "shows_on": "somewhere", "learned_by": "moved", "hint": "甲"}, "test", errors))
	_check(not errors.is_empty(), "an unknown moment is refused")
	errors.clear()
	TipDefinition.from_record(ContentRecordReader.new({"id": "t", "source": "test", "shows_on": "start", "learned_by": "slept", "hint": "甲"}, "test", errors))
	_check(not errors.is_empty(), "an unknown deed is refused")
	for wrong: Dictionary in [{"style": "banner"}, {"points_at": "moon"}, {"points_at": "fight_ring"}, {"shows_on": "fight_turn", "points_at": "player"}, {"allows": ["interact"]}, {"keeps_focus": true}, {"points_at": "popup_row"}, {"points_at": "player", "points_at_row": "打听"}, {"style": "guide", "learned_by": "read", "allows": ["interact"]}, {"shows_on": "page"}, {"shows_on": "page_asks"}, {"page_of": "请教"}]:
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
		if not line.begins_with("newcomer_tips") and not line.begins_with("tips_learned") and not line.begins_with("music_volume") and not line.begins_with("effects_volume") and not line.begins_with("ambience_volume"):
			lines.append(line.replace("schema_version=%d" % ApplicationSettingsSnapshot.SCHEMA_VERSION, "schema_version=15"))
	var v15: String = "\n".join(lines)
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = v15.to_utf8_buffer()
	var old: ApplicationSettingsResult = repository.load()
	_check(old.succeeded() and old.snapshot().newcomer_tips() and old.snapshot().tips_learned().is_empty() and not old.snapshot().dialogue_auto() and old.snapshot().master_volume() == 60, "a version 15 file: tips on, none learned, the rest kept (%s)" % old.outcome())
	if not old.succeeded():
		return
	var written: ApplicationSettingsResult = repository.write(old.snapshot().with_newcomer_tips(false).with_tips_learned(PackedStringArray(["move", "talk"])))
	var back: ApplicationSettingsResult = repository.load()
	_check(written.succeeded() and back.succeeded() and back.snapshot().version() == ApplicationSettingsSnapshot.SCHEMA_VERSION and not back.snapshot().newcomer_tips() and back.snapshot().tips_learned() == PackedStringArray(["move", "talk"]), "written and read back")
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
	_coach = coach
	var light: TipSpotlight = coach.spotlight()
	var screen := Rect2(Vector2.ZERO, ui.get_viewport().get_visible_rect().size)
	# 引导步: the walking step waits its moment (1.2 s), then holds the game: world time stands,
	# the screen dims but for the player, the line beside them, the skip's plate up.
	await _frames(tree, 30)
	_check(coach.shown_tip() == &"" and not session.world_time_held(), "not at once: %s" % coach.shown_tip())
	await _until(tree, func() -> bool: return coach.shown_tip() == &"move", 200)
	_check(coach.shown_tip() == &"move" and coach.guiding() and coach.shown_text().contains("【W】") and coach.shown_text().contains("【Shift】") and coach.shown_text().contains("【Space】"), "all three movement keys on the first step: %s" % coach.shown_text())
	await _frames(tree, 3)
	var map: WorldMapController = session.active_map() as WorldMapController
	var body: WorldCharacterBody2D = map.runtime_player_body()
	_check(session.world_time_held(), "the world stands still for it")
	_check(light.dims() and light.hole().has_point(map.screen_position(body.global_position, 40.0)), "the screen dims but for the player: %s" % light.hole())
	_check(screen.encloses(coach.card_rect()) and coach.card_rect().size.y > 20.0 and not coach.card_rect().intersects(light.hole()), "the line on a banner clear of the player, on the screen: %s" % coach.card_rect())
	_check(absf(coach.card_rect().get_center().x - screen.get_center().x) < 2.0 and coach.card_rect().position.y > screen.size.y * 0.6, "the banner across the lower middle: %s" % coach.card_rect())
	_check(coach.skip_chip().visible and coach.skip_chip().shown_text().contains("【Esc】") and screen.encloses(coach.skip_chip().get_global_rect()), "按住 Esc 跳过: %s" % coach.skip_chip().shown_text())
	# Only walking passes: the menu's key does nothing, and the frame shakes.
	_act(tree, &"menu_open")
	await _frames(tree, 2)
	_check(not ui.menu.is_presented() and light.nudged(), "another key waits, the frame shakes")
	# A click away from the player waits too.
	await _until(tree, func() -> bool: return not light.nudged(), 60)
	_click(tree, Vector2(8, screen.size.y - 8))
	_check(light.nudged(), "a click on the dimmed screen waits, the frame shakes")
	_click(tree, Vector2(8, screen.size.y - 8), false)
	# A pad's button that waits still turns the keys drawn into the pad's.
	var devices: InputDevices = InputDevices.shared()
	var kind: int = devices.kind
	devices.set_kind(InputDevices.Kind.KEYBOARD_MOUSE)
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_X
	button.pressed = true
	tree.root.push_input(button)
	_check(devices.is_gamepad() and tree.root.is_input_handled() and not coach.shown_text().contains("【W】"), "a pad's button waits, and the step shows the pad's stick: %s" % coach.shown_text())
	# The pause stays in reach. A pad's Back is the shell's, not stopped here.
	var back: InputEvent = _bound(&"pause_game", false)
	tree.root.push_input(back)
	_check(back != null and not back.is_action(&"ui_cancel") and not tree.root.is_input_handled(), "a pad's Back passes to the shell")
	devices.set_kind(kind)
	# Esc is the skip held and the pause tapped: 系统 opens, the step waits behind it unlearned.
	var esc: InputEvent = _bound(&"pause_game", true)
	_check(esc != null and esc.is_action(&"ui_cancel"), "Esc is the cancel and the pause")
	tree.root.push_input(esc)
	await _frames(tree, 3)
	_check(not ui.menu.is_presented() and coach.skip_chip().progress() > 0.0, "Esc down: nothing yet, the bar fills")
	tree.root.push_input(_bound(&"pause_game", true, false))
	await _frames(tree, 2)
	_check(ui.menu.is_presented() and ui.menu.current_tab() == GameMenu.Tab.SYSTEM and coach.shown_tip() == &"" and not NewcomerTips.is_learned(&"move"), "Esc tapped: 系统, the step away unlearned")
	_check(not session.world_time_held_besides([SharedGameplayUI.MENU_TIME_HOLD]), "the step's hold is let go behind the menu")
	ui.menu.show_tab(GameMenu.Tab.CHARACTER)
	ui.close_menu()
	await _until(tree, func() -> bool: return coach.shown_tip() == &"move", 200)
	_check(coach.shown_tip() == &"move" and session.world_time_held(), "the menu closed: the step is back")
	await _frames(tree, 3)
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
	tree.root.push_input(_bound(&"glide", true))
	tree.root.push_input(_bound(&"glide", true, false))
	_check(not ui.interaction_open(), "Space while steering does not address the waiter")
	Input.action_release(&"move_left")
	_check(body.global_position.distance_to(from) < 1.0, "the player stands while it shows: %.1f" % body.global_position.distance_to(from))
	await _frames(tree, 2)
	tree.root.push_input(_bound(&"glide", true))
	Input.action_press(&"move_left")
	await _frames(tree, 2)
	Input.action_release(&"move_left")
	tree.root.push_input(_bound(&"glide", true, false))
	_check(not ui.interaction_open(), "Space first, direction second and released first: still no talk")
	tree.root.push_input(_bound(&"glide", true))
	await _frames(tree, 20)
	tree.root.push_input(_bound(&"glide", true, false))
	_check(not ui.interaction_open(), "holding Space while stationary is not a tap")
	tree.root.push_input(_bound(&"glide", true))
	_check(not ui.interaction_open(), "Space waits for release")
	tree.root.push_input(_bound(&"glide", true, false))
	await _frames(tree, 2)
	_check(ui.interaction_open() and NewcomerTips.is_learned(&"talk"), "a stationary tap of Space opens the popup: talk learned")
	# The popup's step: 打听 lit and focused; other rows and Esc wait.
	await _until(tree, func() -> bool: return coach.shown_tip() == &"popup", 120)
	await _frames(tree, 3)
	var ask_row: Button = ui.interaction_panel.button_of("打听")
	_check(coach.shown_tip() == &"popup" and ask_row != null and light.hole().encloses(ask_row.get_global_rect()), "the popup's step lights 打听: %s" % coach.shown_text())
	_check(ask_row != null and ask_row.has_focus(), "the focus is on 打听")
	await _until(tree, func() -> bool: return not light.nudged(), 60)
	# A stick still held from the walk repeats as actions (PadSupport): stopped, no shake for each.
	_act(tree, &"ui_down")
	await _frames(tree, 2)
	_check(ask_row.has_focus() and not light.nudged(), "a held stick's repeats go nowhere, quietly")
	tree.root.push_input(_bound(&"ui_down", true))
	await _frames(tree, 2)
	_check(ask_row.has_focus() and light.nudged(), "another row cannot be gone to")
	tree.root.push_input(_bound(&"ui_down", true, false))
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
	_check(ui.ask.shown_panel() != null and ui.interaction_open() and ui.interaction_panel.current() == "打听" and NewcomerTips.is_learned(&"popup"), "the confirm on 打听: the topics come up on the paper, learned")
	# The topics' step: the topics lit, Esc does not leave, a topic asked teaches it.
	await _until(tree, func() -> bool: return coach.shown_tip() == &"ask", 120)
	await _frames(tree, 3)
	var topics: Control = ui.ask.shown_panel().find_child("Topics", true, false) as Control
	_check(coach.shown_tip() == &"ask" and coach.guiding() and light.hole().encloses(topics.get_global_rect()), "the topics' step lights them: %s" % light.hole())
	var box: Rect2 = topics.get_global_rect()
	_check(screen.encloses(coach.card_rect()) and not coach.card_rect().intersects(box) and not coach.skip_chip().get_global_rect().intersects(box), "its line and the plate clear of the topics: %s, %s" % [coach.card_rect(), coach.skip_chip().get_global_rect()])
	var focused: Control = ui.get_viewport().gui_get_focus_owner()
	_check(focused != null and topics.is_ancestor_of(focused), "the focus is on a topic")
	_act(tree, &"ui_cancel")
	_act(tree, &"ui_cancel", false)
	await _frames(tree, 2)
	_check(ui.ask.shown_panel() != null and ui.interaction_panel.current() == "打听" and coach.shown_tip() == &"ask", "a short Esc does not leave the conversation")
	for topic: Button in topics.get_children():
		if topic.get_meta("topic") == "官爷":
			topic.grab_focus()
	var pace: FeelDefinition = GameContent.catalog().pacing().feel
	GameContent.catalog().pacing().feel = pace.but({"growth_moment_ms": 1100})
	ui.growth_moments.take_in()
	ui.growth_moments.look_now()
	var line: String = ui.ask_answer_text()
	_act(tree, &"ui_accept")
	_act(tree, &"ui_accept", false)
	await _frames(tree, 3)
	_check(ui.ask_answer_text() != line and ui.interaction_open() and NewcomerTips.is_learned(&"ask") and coach.shown_tip() == &"", "a topic asked: answered on the paper, learned (%s)" % ui.ask_answer_text())
	await _test_paper_answer(tree, ui)
	GameContent.catalog().pacing().feel = pace
	# TEST-ONLY: a fast reader reached the topics and asked before either delay ran out.
	for id: String in ["popup", "ask"]:
		NewcomerTips.learned.remove_at(NewcomerTips.learned.find(id))
	ui.ask._ask_topic("老鼠")
	var reply: String = ui.ask_answer_text()
	ui.ask._ask_topic("楼上")
	await _frames(tree, 45)
	_check(not reply.is_empty() and reply == ui.ask_answer_text() and NewcomerTips.is_learned(&"popup") and NewcomerTips.is_learned(&"ask") and not coach.guiding(), "identical answers reached before the guides: the reader is free")
	ui.dismiss_current_panel()
	ui.dismiss_current_panel()
	await _frames(tree, 2)
	await _test_key_word(tree, ui)
	# The menu: its step after a while of walking lights the 菜单 button; M opens it; its pages'
	# step lights the tabs, and a page turned teaches it.
	# Under the shell 系统 is the pause (Host stands for it), and the menu was left on it.
	var host := Host.new()
	host.menu = ui.menu
	tree.root.add_child(host)
	ui.menu.open(GameMenu.Tab.SYSTEM)
	ui.close_menu()
	await _frames(tree, 2)
	_check(not ui.menu.is_presented() and ui.menu.current_tab() == GameMenu.Tab.SYSTEM, "paused once: the menu's last page is 系统")
	var menu_tip: TipDefinition = GameContent.catalog().tip(&"menu")
	var wait: float = menu_tip.wait_seconds
	menu_tip.wait_seconds = 0.2
	await _until(tree, func() -> bool: return coach.shown_tip() == &"menu", 120)
	menu_tip.wait_seconds = wait
	await _frames(tree, 3)
	_check(coach.shown_tip() == &"menu" and coach.shown_text().contains("【M】") and light.hole().encloses(ui.menu_button().get_global_rect()), "the menu's step lights its button: %s" % coach.shown_text())
	_act(tree, &"interact")
	await _frames(tree, 2)
	_check(not ui.interaction_open() and not ui.menu.is_presented(), "E waits")
	# A click on the lit button does it too. The menu opens on the page it was left on: 系统,
	# which is the shell's pause, and the step is done all the same.
	var button_at: Vector2 = ui.menu_button().get_global_rect().get_center()
	_click(tree, button_at)
	_click(tree, button_at, false)
	await _frames(tree, 3)
	_check(ui.menu.in_pause_view() and NewcomerTips.is_learned(&"menu") and coach.shown_tip() == &"", "the lit button clicked, the menu on 系统: learned")
	ui.menu.show_tab(GameMenu.Tab.CHARACTER)
	ui.close_menu()
	NewcomerTips.learned.remove_at(NewcomerTips.learned.find("menu"))
	menu_tip.wait_seconds = 0.2
	await _until(tree, func() -> bool: return coach.shown_tip() == &"menu", 120)
	menu_tip.wait_seconds = wait
	await _frames(tree, 3)
	# The pause opened from the step (a pad's Back) is not the menu opened.
	ui.menu.open(GameMenu.Tab.SYSTEM)
	await _frames(tree, 2)
	_check(ui.menu.in_pause_view() and coach.shown_tip() == &"" and not NewcomerTips.is_learned(&"menu"), "the pause is not the step done")
	ui.menu.show_tab(GameMenu.Tab.CHARACTER)
	ui.close_menu()
	menu_tip.wait_seconds = 0.2
	await _until(tree, func() -> bool: return coach.shown_tip() == &"menu", 120)
	menu_tip.wait_seconds = wait
	await _frames(tree, 3)
	tree.root.push_input(_bound(&"menu_open", true))
	tree.root.push_input(_bound(&"menu_open", true, false))
	await _frames(tree, 2)
	_check(ui.menu.is_presented() and not ui.menu.in_pause_view() and NewcomerTips.is_learned(&"menu"), "M opens it: learned")
	await _until(tree, func() -> bool: return coach.shown_tip() == &"menu_pages", 120)
	await _frames(tree, 3)
	_check(coach.shown_tip() == &"menu_pages" and coach.guiding() and light.hole().intersects(ui.menu.tab_row().get_global_rect()), "the pages' step lights the tabs")
	# The plate held with the mouse skips the step (a mouse has no other skip).
	var plate: Vector2 = coach.skip_chip().get_global_rect().get_center()
	_click(tree, plate)
	await _until(tree, func() -> bool: return NewcomerTips.is_learned(&"menu_pages"), 80)
	_click(tree, plate, false)
	_check(NewcomerTips.is_learned(&"menu_pages") and ui.menu.is_presented() and ui.menu.current_tab() == GameMenu.Tab.CHARACTER, "the plate held: this step skipped, the menu as it was")
	NewcomerTips.learned.remove_at(NewcomerTips.learned.find("menu_pages"))
	await _until(tree, func() -> bool: return coach.shown_tip() == &"menu_pages", 120)
	await _frames(tree, 3)
	# The page before the first is 系统, the pause: turned to, it is a page turned.
	_act(tree, &"menu_tab_previous")
	await _frames(tree, 2)
	_check(ui.menu.in_pause_view() and NewcomerTips.is_learned(&"menu_pages") and coach.shown_tip() == &"", "Q from the first page, to 系统: learned")
	ui.menu.show_tab(GameMenu.Tab.CHARACTER)
	NewcomerTips.learned.remove_at(NewcomerTips.learned.find("menu_pages"))
	await _until(tree, func() -> bool: return coach.shown_tip() == &"menu_pages", 120)
	await _frames(tree, 3)
	_act(tree, &"menu_open")
	await _frames(tree, 2)
	_check(ui.menu.is_presented(), "M does not close it now")
	var tab: int = ui.menu.current_tab()
	_act(tree, &"menu_tab_next")
	await _frames(tree, 2)
	_check(ui.menu.current_tab() != tab and NewcomerTips.is_learned(&"menu_pages") and coach.shown_tip() == &"", "another page: learned")
	ui.close_menu()
	await _frames(tree, 2)
	await _test_waypoint(tree, ui)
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
	# A click or a tap anywhere goes on too.
	NewcomerTips.learned.remove_at(NewcomerTips.learned.find("test_read"))
	await _until(tree, func() -> bool: return coach.shown_tip() == &"test_read", 120)
	_click(tree, Vector2(8, 8))
	_click(tree, Vector2(8, 8), false)
	await _frames(tree, 2)
	_check(NewcomerTips.is_learned(&"test_read") and coach.shown_tip() == &"", "a click anywhere goes on")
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
	# Nothing over a held picture (the view's fade, the loading screen, a staged action).
	session.hold_presentation(&"test", true)
	await _frames(tree, 120)
	_check(coach.shown_tip() == &"" and not light.dims(), "the picture held: no step over it")
	session.hold_presentation(&"test", false)
	await _until(tree, func() -> bool: return coach.shown_tip() != &"", 200)
	_check(coach.shown_tip() == &"move" and coach.guiding() and session.world_time_held(), "on, forgotten: they show again, the world held from the first frame: %s" % coach.shown_tip())
	# The window left under a step (the focus pause): the coach hears nothing, so 继续 is
	# clicked through the GUI; a skip key down as the window went is not held on behind it.
	await _frames(tree, 3)
	await _until(tree, func() -> bool: return not light.nudged(), 60)
	_act(tree, &"ui_cancel")
	await _frames(tree, 3)
	host.held = true
	tree.paused = true
	await _frames(tree, 3)
	_click(tree, Vector2(8, screen.size.y - 8))
	_click(tree, Vector2(8, screen.size.y - 8), false)
	_check(ui.focus_paused() and not light.nudged(), "under the focus pause a click is not the coach's: %s %s %s" % [ui.focus_paused(), light.nudged(), tree.root.is_input_handled()])
	host.held = false
	tree.paused = false
	await _frames(tree, 70)
	_check(coach.shown_tip() == &"move" and not NewcomerTips.is_learned(&"move") and coach.skip_chip().progress() == 0.0, "back: the key down before does not skip")
	_act(tree, &"ui_cancel", false)
	NewcomerTips.shown = false
	await _frames(tree, 2)
	_check(coach.shown_tip() == &"" and not session.world_time_held(), "switched off under a step: the world goes on")
	host.free()
	NewcomerTips.shown = true
	session.free()
	await tree.process_frame


## The actual first answer, including the letter, on the interaction window's paper.
func _test_paper_answer(tree: SceneTree, ui: SharedGameplayUI) -> void:
	var answer: DialogueText = ui.ask._ask_answer
	var scroll: ScrollContainer = ui.ask._ask_answer_scroll.scroll
	var coach: TipCoach = ui.tips
	var line: String = answer.text
	var square: int = line.find("广场")
	_check(square >= 0 and answer.lit(square) and answer.lit(square + 1), "官爷 lights 广场 on the paper: %s / %s" % [line, answer.spans])
	_check(not ui.ask.lit_rect().has_area() and not ui.dialogue_box.is_open(), "the answer is still being written")
	await _frames(tree, 100)
	var growth: GrowthMoments = ui.growth_moments
	_check(growth.waiting() > 0 and not growth.has_screen(), "the letter and quest scrolls wait while the clue is being read")
	# A long reply may have its first key below the fold. Only a visible key can hold input.
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	for row: int in answer.line_count():
		if ui.ask.lit_rect().has_area() or scroll.scroll_vertical >= bar.max_value - bar.page - 1:
			break
		scroll.scroll_vertical += 18
		await _frames(tree, 2)
	await _until(tree, func() -> bool: return coach.shown_tip() == &"key_word", 120)
	await _frames(tree, 4)
	var word: Rect2 = ui.ask.lit_rect()
	_check(coach.shown_tip() == &"key_word" and word.has_area() and scroll.get_global_rect().encloses(word) and coach.spotlight().hole().encloses(word), "the answer's first visible key is lit: %s / %s" % [word, coach.shown_tip()])
	_check(not coach.card_rect().intersects(scroll.get_global_rect()) and not coach.skip_chip().get_global_rect().intersects(scroll.get_global_rect()), "the entire answer stays readable")
	_act(tree, &"interact")
	_act(tree, &"interact", false)
	await _frames(tree, 3)
	_check(NewcomerTips.is_learned(&"key_word") and ui.ask.shown_panel() != null and answer.text == line, "continuing the lesson does not ask again or close the answer")
	await _until(tree, func() -> bool: return growth.has_screen(), 90)
	_check(growth.has_screen(), "the queued news comes back as soon as the clue is learned")


func _test_waypoint(tree: SceneTree, ui: SharedGameplayUI) -> void:
	var coach: TipCoach = ui.tips
	NewcomerTips.learned.remove_at(NewcomerTips.learned.find("menu"))
	ui.menu.open(GameMenu.Tab.JOURNAL)
	ui.quest_page.choose("quest:main.prologue")
	await _frames(tree, 50)
	_check(NewcomerTips.is_learned(&"menu") and coach.shown_tip() == &"", "opened early: never force the menu again, no button for the current route")
	ui.quest_page.choose("chain:snow.newcomer")
	await _until(tree, func() -> bool: return coach.shown_tip() == &"waypoint", 120)
	await _frames(tree, 4)
	var way := ui.quest_page.detail.find_child("PointTheWay", true, false) as Button
	_check(way != null and coach.shown_tip() == &"waypoint" and not coach.guiding() and coach.spotlight().hole().encloses(way.get_global_rect()), "the errand's 指路 button is framed")
	if way != null:
		way.pressed.emit()
		await _frames(tree, 4)
		_check(NewcomerTips.is_learned(&"waypoint") and ui.quest_page.chosen_way_set() and coach.shown_tip() == &"", "指路 learned, no tip over 取消指路")
	ui.close_menu()
	await _frames(tree, 2)


## 新手提示 B (owner 2026-12-01: 真打老鼠时停住逐步教): a rat upstairs, 死斗, 手动. Nothing over
## the opening; at the first move choice 手 (the strip lit, read), 对手 (his panel, read), 选一招
## (the moves lit, the focus kept there, done by choosing one); at the next choice 克制 and 你;
## then the fight is the player's, with boards over the panel's foot: 姿态, 气低, 了结 / 放过.
## The world's tips do not show in a fight. Esc held skips one step, tapped pauses.
func _test_in_a_fight(tree: SceneTree) -> void:
	var manual: bool = BattlePace.manual_turns
	var knockout: int = BattlePace.after_knockout
	BattlePace.manual_turns = true
	BattlePace.after_knockout = BattlePace.AfterKnockout.ASK
	var session: WorldSessionController = (load("res://scenes/world/oldpine/oldpine_world_session.tscn") as PackedScene).instantiate()
	session.configure_source_entry("提示", CharacterState.GENDER_MALE)
	session.deterministic_combat_seed = true
	session.deterministic_npc_seed = true
	session.deterministic_world_interaction_seed = true
	tree.root.add_child(session)
	await _frames(tree, 4)
	var ui: SharedGameplayUI = session.shared_ui()
	var coach: TipCoach = ui.tips
	_coach = coach
	var light: TipSpotlight = coach.spotlight()
	var host := Host.new()
	host.menu = ui.menu
	tree.root.add_child(host)
	# The world's tips learned but 下一句's board.
	for tip: TipDefinition in GameContent.catalog().tips():
		if not tip.in_fight() and tip.tip_id != &"told":
			NewcomerTips.learned.append(String(tip.tip_id))
	await _stand_at(tree, session, RATS_SPAWN)
	var map: WorldMapController = session.active_map() as WorldMapController
	var rat: NpcRuntimeState = null
	for npc: NpcRuntimeState in map.npc_runtimes():
		if rat == null and npc.definition().definition_id == RAT:
			rat = npc
	_check(rat != null, "a rat upstairs")
	if rat == null:
		host.free()
		session.free()
		return
	rat.character_state.vitality = CharacterResourceState.new(100000, 100000, 100000) # TEST-ONLY: it outlives the lesson
	map.runtime_player_body().global_position = map.runtime_body_for_character(rat.character_id).global_position + Vector2(0, 30)
	await _frames(tree, 4)
	# A board of the world's is up, a key pressed under it, as the fight begins and shuts what
	# it spoke of: put away, not learned (the fight shut the box, not the player).
	ui.dialogue_box.say("店小二", ["楼上有老鼠。", "客官当心。"])
	await _until(tree, func() -> bool: return coach.shown_tip() == &"told", 200)
	_check(coach.shown_tip() == &"told", "下一句's board on a told line")
	_act(tree, &"menu_tab_next")
	_act(tree, &"menu_tab_next", false)
	_check(map.select_npc(rat.character_id) and map.attack_selected().outcome == CombatSliceInitiationResult.Outcome.COMPLETED, "the player attacks the rat")
	ui.dialogue_box.close()
	await _until(tree, func() -> bool: return session.battle_panel_shown(), 60)
	await _frames(tree, 3)
	_check(coach.shown_tip() == &"" and not NewcomerTips.is_learned(&"told"), "the fight shut the box: the board away, not learned: %s" % coach.shown_tip())
	# The walking step forgotten: it must not come up over the fight either.
	NewcomerTips.learn(&"told")
	NewcomerTips.learned.remove_at(NewcomerTips.learned.find("move"))
	var battle := session.battle_panel() as BattlePresentationController
	var hud: BattleHud = battle.hud
	var panel: BattleHudDeck = hud.deck
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	var screen := Rect2(Vector2.ZERO, ui.get_viewport().get_visible_rect().size)
	# The opening: nothing over it, and not the world's walking step either.
	await _until(tree, func() -> bool: return session.battle_panel_shown(), 60)
	var over_opening: Array[StringName] = []
	for frame: int in 600:
		if coach.shown_tip() == &"fight_hands":
			break
		if coach.shown_tip() != &"" and not over_opening.has(coach.shown_tip()):
			over_opening.append(coach.shown_tip())
		if (battle.opening.running() or battle.versus.showing()) and coach.shown_tip() != &"":
			over_opening.append(&"over the opening")
		await tree.process_frame
	_check(over_opening.is_empty(), "nothing over the opening, no world tip in the fight: %s" % [over_opening])
	# 手: the player's beats lit under the dim, the banner off them and off the deck, read.
	_check(coach.shown_tip() == &"fight_hands" and coach.guiding() and battle.awaits_move(), "手 at the first move choice: %s" % coach.shown_tip())
	await _frames(tree, 3)
	var foot: Rect2 = panel.foot_rect()
	var moves: Rect2 = panel.rect_of(panel.move_buttons.values())
	var hands: Rect2 = hud.tip_part(&"fight_hands")[0]
	_check(light.dims() and hands.has_area() and light.hole().encloses(hands) and not light.hole().intersects(moves.grow(-8.0)), "the player's beats lit: %s" % light.hole())
	_check(screen.encloses(coach.card_rect()) and not coach.card_rect().intersects(foot) and not coach.card_rect().intersects(hands), "the banner off the deck and off what it speaks of: %s" % coach.card_rect())
	_check(coach.skip_chip().visible and not coach.skip_chip().get_global_rect().intersects(foot) and not coach.skip_chip().get_global_rect().intersects(coach.card_rect()), "the plate off the deck and the banner")
	_check(coach.shown_text().contains("【Enter】"), "it names the fight's confirm: %s" % coach.shown_text())
	# Another key waits: the log stays shut, the target is not changed.
	_act(tree, &"battle_log")
	_act(tree, &"battle_target_next")
	await _frames(tree, 2)
	_check(not battle.log_panel.visible and light.nudged(), "the log's key waits")
	# The confirm goes on, and chooses no move though the focus is on one.
	var left: int = battle.current_projection().player_beats.remaining
	_act(tree, &"ui_accept")
	_act(tree, &"ui_accept", false)
	await _frames(tree, 3)
	_check(NewcomerTips.is_learned(&"fight_hands") and coach.shown_tip() == &"fight_foe" and battle.current_projection().player_beats.remaining == left and battle.awaits_move(), "the confirm goes on to 对手, no move chosen: %s" % coach.shown_tip())
	_check(light.dims() and light.hole().intersects(hud.tip_part(&"fight_foe")[0]) and not light.hole().intersects(foot), "his plate lit: %s" % light.hole())
	var intent: Rect2 = hud.tip_reads(&"fight_foe")
	_check(intent.has_area() and light.reading_hole().encloses(intent) and not coach.card_rect().intersects(intent), "the seal above his head stays lit beside his plate: %s" % intent)
	# Esc held skips this one step.
	_act(tree, &"ui_cancel")
	await _frames(tree, 70)
	_check(NewcomerTips.is_learned(&"fight_foe") and coach.shown_tip() == &"fight_move" and coordinator.has_active_encounter(), "the skip passes 对手 alone: %s" % coach.shown_tip())
	_act(tree, &"ui_cancel", false)
	await _frames(tree, 3)
	# 选一招: the moves lit, the focus kept on them; a click elsewhere waits.
	var focus: Control = tree.root.gui_get_focus_owner()
	_check(light.hole().encloses(moves) and not light.reading_hole().has_area() and focus != null and panel.move_buttons.values().has(focus), "only the moves lit, the focus on one: %s" % focus)
	_act(tree, &"ui_left")
	_act(tree, &"ui_left", false)
	await _frames(tree, 3)
	focus = tree.root.gui_get_focus_owner()
	_check(focus != null and panel.move_buttons.values().has(focus), "the focus does not leave the moves: %s" % focus)
	# Walked to another move, a press out of the row brings the focus back there, not to the first.
	var walked: Button = null
	for button: Button in panel.move_buttons.values():
		if button != panel.first_move_button() and FocusNav.can_focus(button):
			walked = button
	_check(walked != null, "a move past the first to walk to")
	if walked != null:
		# TEST-ONLY: every tile greyed, then only a later one playable.
		var playable: Array[Button] = []
		for tile: Button in panel.move_buttons.values():
			if not tile.disabled:
				playable.append(tile)
				tile.disabled = true
		_check(not coach._fight.rect_of(&"fight_moves").has_area(), "no way to play a move: no forced press")
		walked.disabled = false
		_check(coach._fight.control_of(&"fight_moves") == walked, "a playable move gets the focus even with the first locked")
		for tile: Button in playable:
			tile.disabled = false
		walked.grab_focus()
		await _frames(tree, 2)
		_act(tree, &"ui_down")
		_act(tree, &"ui_down", false)
		await _frames(tree, 3)
		_check(tree.root.gui_get_focus_owner() == walked, "down out of the moves: back on the move walked to: %s" % tree.root.gui_get_focus_owner())
		focus.grab_focus()
		await _frames(tree, 2)
	await _until(tree, func() -> bool: return not light.nudged(), 60)
	# (逃跑 stands behind 「…」: a click on it opens nothing while the step waits.)
	var flee: Vector2 = panel.more_button.get_global_rect().get_center()
	_click(tree, flee)
	_click(tree, flee, false)
	await _frames(tree, 2)
	_check(coordinator.has_active_encounter() and light.nudged() and coach.shown_tip() == &"fight_move" and not panel.menu_open(), "a click on 「…」 (逃跑's) waits")
	_act(tree, &"ui_accept")
	_act(tree, &"ui_accept", false)
	await _frames(tree, 3)
	_check(NewcomerTips.is_learned(&"fight_move") and coach.shown_tip() == &"" and not light.dims(), "a move chosen with the confirm: done, the fight goes on")
	# The blow is told with nothing over it; at the next move choice 克制.
	var over_blow: bool = false
	for frame: int in 900:
		if coach.shown_tip() == &"fight_ring":
			break
		over_blow = over_blow or (coach.shown_tip() != &"" and not battle.awaits_move())
		await tree.process_frame
	_check(coach.shown_tip() == &"fight_ring" and not over_blow and battle.awaits_move(), "克制 at the next move choice, nothing over the blow: %s" % coach.shown_tip())
	await _frames(tree, 3)
	_check(light.hole().encloses(hud.tip_part(&"fight_ring")[0]), "the tiles, under their four seals, lit: %s" % light.hole())
	# The step speaks of the seal over the foe's head: its words stand beside the seal, wherever
	# the foe's head is on the screen.
	var seal: Rect2 = hud.tip_reads(&"fight_ring")
	_check(seal.has_area() and light.reading_hole().encloses(seal) and not coach.card_rect().intersects(seal), "克制's words keep off the lit seal they speak of: %s / %s" % [coach.card_rect(), seal])
	var room := Rect2(16, 16, 1248, 688)
	var card := Vector2(360, 120)
	_check(TipCoach.beside(Vector2(460, 88), card, Rect2(800, 150, 48, 48), room) == Vector2(800 - TipCoach.CARD_GAP - 360, 88), "a seal under the words' right end: they stand to its left")
	_check(TipCoach.beside(Vector2(460, 88), card, Rect2(470, 150, 48, 48), room) == Vector2(518 + TipCoach.CARD_GAP, 88), "under their left end: to its right")
	_check(TipCoach.beside(Vector2(460, 88), card, Rect2(900, 150, 48, 48), room) == Vector2(460, 88) and TipCoach.beside(Vector2(460, 88), card, Rect2(), room) == Vector2(460, 88), "a seal clear of them, or none: they stay")
	_check(TipCoach.beside(Vector2(460, 88), card, Rect2(300, 150, 700, 48), room) == Vector2(460, 88), "no room on either side: they stay")
	# (On the screen: a seal put under the words, and they are beside it the next frame.)
	var real: TipFight = coach._fight
	var put := SealUnder.new(ui)
	put.seal = Rect2(coach.card_rect().end - Vector2(60, 40), Vector2(48, 48))
	coach._fight = put
	await _frames(tree, 3)
	_check(coach.shown_tip() == &"fight_ring" and not coach.card_rect().intersects(put.seal) and room.encloses(coach.card_rect()), "a seal under the words on the screen: they step aside: %s / %s" % [coach.card_rect(), put.seal])
	coach._fight = real
	# Esc tapped: the shell's pause; the step is back after it, unlearned.
	tree.root.push_input(_bound(&"pause_game", true))
	await _frames(tree, 2)
	tree.root.push_input(_bound(&"pause_game", true, false))
	await _frames(tree, 2)
	_check(ui.menu.in_pause_view() and coach.shown_tip() == &"" and not NewcomerTips.is_learned(&"fight_ring"), "Esc tapped: the pause, the step away unlearned")
	host.request_resume()
	await _until(tree, func() -> bool: return coach.shown_tip() == &"fight_ring", 120)
	_check(coach.shown_tip() == &"fight_ring" and coordinator.has_active_encounter(), "back after the pause")
	await _frames(tree, 3)
	_act(tree, &"interact")
	_act(tree, &"interact", false)
	await _frames(tree, 3)
	_check(coach.shown_tip() == &"fight_self" and light.hole().intersects(hud.tip_part(&"fight_self")[0]) and light.reading_hole().encloses(panel.more_button.get_global_rect()), "你: the player's plate and the way to 逃跑 lit: %s" % coach.shown_tip())
	_click(tree, Vector2(8, 8))
	_click(tree, Vector2(8, 8), false)
	await _frames(tree, 2)
	# 开战 / 接管 / 继续: the big button lit; the confirm puts the words away and presses nothing.
	_check(NewcomerTips.is_learned(&"fight_self") and coach.shown_tip() == &"fight_flow" and coach.guiding(), "a click goes on to the big button: %s" % coach.shown_tip())
	await _frames(tree, 3)
	var flow: Button = panel.flow_button
	_check(flow.is_visible_in_tree() and light.hole().encloses(flow.get_global_rect()) and flow.tooltip_text == "继续" and coach.shown_text().contains("最大的圆章") and not coach.shown_text().contains("「"), "「战」 lit, told by where it stands (it has no word on it): %s, %s" % [flow.tooltip_text, coach.shown_text()])
	_check(screen.encloses(coach.card_rect()) and not coach.card_rect().intersects(foot), "its banner off the panel: %s" % coach.card_rect())
	_act(tree, &"ui_accept")
	_act(tree, &"ui_accept", false)
	await _frames(tree, 3)
	_check(NewcomerTips.is_learned(&"fight_flow") and coordinator.has_active_encounter() and battle.awaits_move() and flow.tooltip_text == "继续", "read: the lesson is over, the fight not sent on: %s" % flow.tooltip_text)
	# 运功's step waits for a fight that offers one (nobody has an inner force yet).
	_check(panel.exert_button == null and not NewcomerTips.is_learned(&"fight_exert"), "no 运功 yet: its step waits")
	# TEST-ONLY: 封山派内功 known, enabled and filled in the midst of it: at the next move choice 运功's step.
	var learner: CharacterState = session.player_runtime().state
	learner.skills.set_raw_level(&"force", 10)
	learner.skills.set_raw_level(&"fonxanforce", 10)
	learner.skills.map_skill(&"force", &"fonxanforce")
	learner.recovery.inner_force.maximum = 100
	learner.recovery.inner_force.current = 100
	await _until(tree, func() -> bool: return coach.shown_tip() == &"fight_exert", 300)
	await _frames(tree, 4)
	_check(coach.shown_tip() == &"fight_exert" and coach.guiding() and panel.exert_button != null and panel.exert_button.is_visible_in_tree() and light.hole().encloses(panel.exert_button.get_global_rect()), "运功's step once there is an inner force, its button lit: %s, %s" % [coach.shown_tip(), light.hole()])
	_act(tree, &"ui_accept")
	_act(tree, &"ui_accept", false)
	await _frames(tree, 3)
	_check(NewcomerTips.is_learned(&"fight_exert") and coordinator.has_active_encounter() and battle.awaits_move(), "read: nothing used by it")
	# The boards: 姿态 off the deck's foot, the three medals framed, nothing dimmed or held.
	await _until(tree, func() -> bool: return coach.shown_tip() == &"fight_stance", 200)
	await _frames(tree, 3)
	_check(coach.shown_tip() == &"fight_stance" and not coach.guiding() and not light.dims() and light.hole().intersects(panel.rect_of(panel.stance_buttons.values())), "姿态 is a board, the three medals framed: %s" % coach.shown_tip())
	_check(screen.encloses(coach.card_rect()) and not coach.card_rect().intersects(panel.rect_of(panel.stance_buttons.values())) and not coach.card_rect().intersects(moves), "the board off the stances and the tiles: %s" % coach.card_rect())
	await _frames(tree, 200)
	_check(NewcomerTips.is_learned(&"fight_stance") and coach.shown_tip() == &"", "read its time: learned")
	# 气低: the player's 气 at three tenths.
	session.player_runtime().state.vitality = CharacterResourceState.new(30, 100, 100) # TEST-ONLY: hurt
	await _until(tree, func() -> bool: return coach.shown_tip() == &"fight_low", 200)
	await _frames(tree, 3)
	_check(coach.shown_tip() == &"fight_low" and not coach.guiding() and light.hole().intersects(panel.more_button.get_global_rect()), "气低: a board, 「…」 (逃跑's) framed: %s" % coach.shown_tip())
	session.player_runtime().state.vitality = CharacterResourceState.new(100, 100, 100) # TEST-ONLY: well again
	await _frames(tree, 4)
	_check(coach.shown_tip() == &"" and not NewcomerTips.is_learned(&"fight_low"), "well again: the board goes, to come back another time")
	NewcomerTips.learn(&"fight_low")
	# 了结 / 放过: the rat falls with the stance board still up. The choice must not wait
	# for that board's timeout, and the interrupted board was not read.
	var feel: FeelDefinition = GameContent.catalog().pacing().feel
	GameContent.catalog().pacing().feel = feel.but({"tip_ms": 60000})
	await _only(tree, coach, [&"fight_stance", &"fight_spare"])
	await _until(tree, func() -> bool: return coach.shown_tip() == &"fight_stance", 180)
	_check(coach.shown_tip() == &"fight_stance", "the stance board is up as the player attacks")
	rat.character_state.vitality = CharacterResourceState.new(25, 100000, 100000) # TEST-ONLY: the next blow fells it, none kills it
	for frame: int in 1800:
		if coordinator.held_victims().has(rat.character_id) or not coordinator.has_active_encounter():
			break
		if battle.awaits_move() and frame % 30 == 0:
			(panel.move_buttons.values()[0] as Button).pressed.emit()
		await tree.process_frame
	_check(coordinator.held_victims().has(rat.character_id), "the rat falls, and waits on the choice")
	await _until(tree, func() -> bool: return hud.asks_downed(), 600)
	await _until(tree, func() -> bool: return coach.shown_tip() == &"fight_spare", 60)
	await _frames(tree, 3)
	_check(coach.shown_tip() == &"fight_spare" and not coach.guiding() and hud.asks_downed() and light.hole().intersects(hud.downed.get_global_rect()), "了结 / 放过: a board, the two buttons framed: %s" % coach.shown_tip())
	_check(not NewcomerTips.is_learned(&"fight_stance") and coach._shows.get(&"fight_stance", 0) == 0, "姿态 made way for the choice without spending a showing")
	# TEST-ONLY: changing targets hides the choice without asking for either outcome.
	hud.downed.hide()
	coach._acted = true
	_check(not coach._learned_now(GameContent.catalog().tip(&"fight_spare")), "taking a standing target is neither 了结 nor 放过")
	hud.downed.show()
	GameContent.catalog().pacing().feel = feel
	if hud.asks_downed():
		var spare: Vector2 = hud.spare_button.get_global_rect().get_center()
		_click(tree, spare)
		_click(tree, spare, false)
	await _until(tree, func() -> bool: return NewcomerTips.is_learned(&"fight_spare"), 120)
	_check(NewcomerTips.is_learned(&"fight_spare") and not coordinator.held_victims().has(rat.character_id), "chosen: done")
	# The fight over: the HUD back, nothing shown.
	await _until(tree, func() -> bool: return ui.visible and not session.battle_panel_shown(), 900)
	NewcomerTips.learn(&"move")
	await _frames(tree, 30)
	_check(ui.visible and coach.shown_tip() == &"" and not light.dims() and not session.world_time_held(), "back in the room: nothing shown, the world goes on")
	host.free()
	session.free()
	await tree.process_frame
	BattlePace.manual_turns = manual
	BattlePace.after_knockout = knockout


## 新手提示 C (owner 2026-12-10「开 C」): each of C's tips at its moment, and none when it is not.
func _test_growth(tree: SceneTree) -> void:
	var manual: bool = BattlePace.manual_turns
	BattlePace.manual_turns = false
	var session: WorldSessionController = (load("res://scenes/world/oldpine/oldpine_world_session.tscn") as PackedScene).instantiate()
	session.configure_source_entry("提示", CharacterState.GENDER_MALE)
	session.deterministic_combat_seed = true
	session.deterministic_npc_seed = true
	session.deterministic_world_interaction_seed = true
	tree.root.add_child(session)
	await _frames(tree, 4)
	var ui: SharedGameplayUI = session.shared_ui()
	var coach: TipCoach = ui.tips
	_coach = coach
	var light: TipSpotlight = coach.spotlight()
	var state: CharacterState = session.player_runtime().state
	var screen := Rect2(Vector2.ZERO, ui.get_viewport().get_visible_rect().size)
	# A new player with everything before C learned: none of C's comes by itself.
	await _only(tree, coach, GROWTH)
	await _frames(tree, 200)
	_check(coach.shown_tip() == &"", "a new player walking about: none of C's yet (%s)" % coach.shown_tip())
	# Before meeting a teacher the text has no link. Keep the board for a step that can be clicked.
	ui.open_martial_arts()
	await _frames(tree, 90)
	var page: MartialArtsPage = ui.martial_arts_page()
	_check(page.steps_box.is_visible_in_tree() and not page.has_step_link() and coach.shown_tip() == &"" and not NewcomerTips.is_learned(&"arts"), "no skill to select: no 下一步 tip over the plain line (%s)" % page.steps_text.text)
	ui.close_menu()
	await _frames(tree, 5)

	# The waiter's popup: 切磋 and 攻击; his goods.
	await _only(tree, coach, [&"spar", &"shop"])
	_check(await _beside(tree, session, WAITER_SPAWN, WAITER), "the waiter's popup")
	await _until(tree, func() -> bool: return coach.shown_tip() == &"spar", 120)
	await _frames(tree, 3)
	var spar_row: Button = ui.interaction_panel.button_of("切磋")
	_check(coach.shown_tip() == &"spar" and not coach.guiding() and not light.dims() and spar_row != null and light.hole().encloses(spar_row.get_global_rect()), "切磋's board, the row framed: %s" % light.hole())
	_check(not session.world_time_held() or ui.interaction_open(), "a board holds nothing itself")
	ui.interaction_panel.press(tr("购买"))
	await _frames(tree, 3)
	_check(coach.shown_tip() != &"spar" and not NewcomerTips.is_learned(&"spar"), "the popup turned to a page: the row's board away, not learned")
	await _until(tree, func() -> bool: return coach.shown_tip() == &"shop", 120)
	await _frames(tree, 3)
	_check(coach.shown_tip() == &"shop" and light.hole().has_area() and not coach.card_rect().intersects(light.hole()), "购买's board, the goods framed, the board off them: %s / %s" % [coach.shown_tip(), light.hole()])
	await _until(tree, func() -> bool: return coach.shown_tip() != &"shop", 260)
	_check(NewcomerTips.is_learned(&"shop"), "read through: learned")
	# Back from the page to the rows, then out.
	ui.dismiss_current_panel()
	await _until(tree, func() -> bool: return coach.shown_tip() == &"spar", 120)
	_check(ui.interaction_open() and coach.shown_tip() == &"spar", "back on the rows: 切磋's board again")
	ui.dismiss_current_panel()
	await _frames(tree, 5)
	_check(not ui.interaction_open() and coach.shown_tip() == &"" and not light.hole().has_area(), "the popup shut: nothing shown, nothing framed (%s, open %s)" % [coach.shown_tip(), ui.interaction_open()])

	# 拜师: the step over the question; it makes no choice.
	await _only(tree, coach, [&"apprentice", &"learn"])
	_check(await _beside(tree, session, MASTER_SPAWN, MASTER), "the master's popup")
	await _frames(tree, 90)
	_check(coach.shown_tip() == &"", "the popup's rows: nothing of 拜师's yet")
	# 请教 before 拜师: the page says he teaches only his own; its board waits for a page that
	# has something to press (TeacherPage.page_tip_due()).
	ui.interaction_panel.press(tr("请教"))
	await _frames(tree, 90)
	var stranger_to := (session.active_map() as WorldMapController).service(MASTER_SPAWN) as TeacherService
	_check(stranger_to != null and stranger_to.ui.panel.visible and stranger_to.ui.board != null and stranger_to.ui.board.refused, "a stranger's 请教 page: he teaches only his own")
	_check(coach.shown_tip() == &"" and not light.hole().has_area() and not NewcomerTips.is_learned(&"learn"), "no board over a page with nothing to press: %s" % coach.shown_tip())
	ui.dismiss_current_panel()
	await _frames(tree, 5)
	_check(ui.interaction_open() and coach.shown_tip() == &"", "back on the rows: still nothing")
	ui.interaction_panel.press("拜师")
	await _until(tree, func() -> bool: return coach.shown_tip() == &"apprentice", 120)
	await _frames(tree, 3)
	_check(coach.shown_tip() == &"apprentice" and coach.guiding() and light.dims() and ui.is_asking(), "拜师's step over its question: %s" % coach.shown_tip())
	_check(light.hole().has_area() and ui.frame_rect().encloses(light.hole().grow(-TipTargets.CONTROL_PAD)) and not coach.card_rect().intersects(light.hole()), "the page lit, the banner off it: %s / %s" % [light.hole(), coach.card_rect()])
	_check(screen.encloses(coach.card_rect()) and screen.encloses(coach.skip_chip().get_global_rect()) and not coach.skip_chip().get_global_rect().intersects(light.hole()), "the banner and the plate on the screen, the plate off the page")
	_act(tree, &"menu_tab_next")
	_act(tree, &"menu_tab_next", false)
	await _frames(tree, 2)
	_check(coach.shown_tip() == &"apprentice" and light.nudged(), "another key waits: the frame shakes")
	_act(tree, &"ui_accept")
	_act(tree, &"ui_accept", false)
	await _frames(tree, 3)
	_check(coach.shown_tip() == &"" and NewcomerTips.is_learned(&"apprentice") and ui.is_asking() and not state.family.has_family(), "the confirm goes on: the step away, the question still asked, nobody's apprentice")
	await _frames(tree, 60)
	_check(coach.shown_tip() == &"", "nothing else over the question")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _until(tree, func() -> bool: return ui.life_overlay.card_shown(), 240)
	_check(state.family.has_family() and coach.shown_tip() == &"", "apprenticed: nothing over the card")
	# 请教: learned by a lesson.
	for press: int in 4:
		if not ui.life_overlay.card_shown():
			break
		_act(tree, &"ui_accept")
		_act(tree, &"ui_accept", false)
		await _frames(tree, 30)
	if not ui.interaction_open():
		ui.interact()
		await _frames(tree, 10)
	# As the player gets the page (DECISIONS「快结算」「请教一页」): what the board names is there.
	TestSettle.use()
	ui.interaction_panel.press(tr("请教"))
	await _until(tree, func() -> bool: return coach.shown_tip() == &"learn", 120)
	await _frames(tree, 6)
	_check(coach.shown_tip() == &"learn" and _named.has(&"learn"), "请教's board over the page: %s" % coach.shown_tip())
	TestSettle.restore()
	ui.dismiss_current_panel()
	await _frames(tree, 5)
	ui.interaction_panel.press(tr("请教"))
	await _until(tree, func() -> bool: return coach.shown_tip() == &"learn", 120)
	await _frames(tree, 3)
	_check(coach.shown_tip() == &"learn" and not coach.guiding() and light.hole().has_area() and not coach.card_rect().intersects(light.hole()), "请教's board, the page framed: %s" % coach.shown_tip())
	var master := (session.active_map() as WorldMapController).service(MASTER_SPAWN) as TeacherService
	var teach: TeacherPanel = null if master == null else master.ui
	var plate: TeachPlate = null if teach == null else teach.big_plate
	_check(plate != null and plate.is_visible_in_tree() and not plate.disabled and plate.word == "请师父安排", "「请师父安排」 is there to be pressed, as the board says")
	var spent: int = state.progression.potential_spent
	_check(teach != null and TestTeachPage.learn_level(teach, &"sword"), "基本剑法 pointed at: a lesson can be pressed")
	await _frames(tree, 20)
	_check(state.progression.potential_spent > spent and NewcomerTips.is_learned(&"learn") and coach.shown_tip() == &"", "a lesson taken: learned (%d spent)" % state.progression.potential_spent)
	ui.dismiss_current_panel()
	await _frames(tree, 5)

	# The 武学 page: 下一步, then 练习 and 打坐 once there is something to practise.
	await _only(tree, coach, [&"arts", &"arts_detail", &"practice", &"exercise"])
	ui.open_martial_arts()
	await _until(tree, func() -> bool: return coach.shown_tip() == &"arts", 120)
	await _frames(tree, 3)
	_check(page.has_step_link() and coach.shown_tip() == &"arts" and light.hole().encloses(page.steps_box.get_global_rect()) and not coach.card_rect().intersects(light.hole()), "下一步's board over a link on the 武学 page: %s" % coach.shown_tip())
	await _until(tree, func() -> bool: return coach.shown_tip() != &"arts", 260)
	await _frames(tree, 120)
	_check(NewcomerTips.is_learned(&"arts") and coach.shown_tip() == &"", "read; nothing to practise yet: no 练习, no 打坐 (%s)" % coach.shown_tip())
	ui.close_menu()
	await _frames(tree, 5)
	# TEST-ONLY: 封山剑法 and its 内功 known and enabled, and the 内力 its practice asks, its 历练
	# given before (nothing is gained here).
	state.recovery.inner_force.maximum = 50
	for amount: int in GameContent.catalog().progression().force_milestones:
		state.milestones[MilestoneRewards.key_of(ProgressionRules.Kind.FORCE, StringName(str(amount)))] = 1
	state.skills.set_raw_level(&"sword", 10)
	state.skills.set_raw_level(&"fonxansword", 5)
	state.skills.set_raw_level(&"force", 10)
	state.skills.set_raw_level(&"fonxanforce", 10)
	_check(TestArts.arm(session), "a 竹剑 in the hand: 封山剑法 is practised with one")
	_check(SkillEnableService.enable(state, GameContent.catalog().skill(&"fonxansword"), &"sword").applied and SkillEnableService.enable(state, GameContent.catalog().skill(&"fonxanforce"), &"force").applied, "封山剑法 and 封山派内功 enabled")
	# TEST-ONLY: enabling an inner art empties the 内力; practice asks for some (its plate is dark
	# without, and a dark plate has no board).
	state.recovery.inner_force.current = 50
	# Use the game's short canvas so the whole menu (including the chart) reflows together.
	var window: Vector2i = tree.root.size
	var scale: float = tree.root.content_scale_factor
	tree.root.size = Vector2i(1280, 720)
	tree.root.content_scale_factor = 4.0 / 3.0
	await _frames(tree, 4)
	ui.open_martial_arts()
	await _frames(tree, 10)
	_check(page.compact(), "960×540 shows the tree before the sheet")
	page._choose("skill:fonxansword")
	await _frames(tree, 60)
	_check(page.detail_button.is_visible_in_tree() and not page.practice.plate.is_visible_in_tree() and coach.shown_tip() == &"arts_detail" and light.hole().encloses(page.detail_button.get_global_rect()) and not NewcomerTips.is_learned(&"practice"), "first, teach how to reach the sheet")
	page.detail_button.pressed.emit()
	await _until(tree, func() -> bool: return coach.shown_tip() == &"practice", 120)
	_check(NewcomerTips.is_learned(&"arts_detail"), "opening 详情 teaches that step alone")
	await _frames(tree, 3)
	_check(coach.shown_tip() == &"practice" and TestArts.lit(page.practice) and light.hole().encloses(page.practice.plate.get_global_rect()) and not coach.card_rect().intersects(light.hole()), "练习's board, its plate framed: %s / %s" % [coach.shown_tip(), light.hole()])
	_check(screen.encloses(coach.card_rect()), "the board on the screen: %s" % coach.card_rect())
	# Let the button scroll out of view without changing the chosen art.
	page.practice.custom_minimum_size.y = page.card_scroll.size.y * 2.0
	await _frames(tree, 4)
	page.card_scroll.scroll_vertical = int(page.card_scroll.size.y)
	await _frames(tree, 4)
	_check(not page.card_scroll.get_global_rect().intersects(page.practice.plate.get_global_rect()) and coach.shown_tip() == &"" and not NewcomerTips.is_learned(&"practice"), "练习 outside the scroll: board away, not learned")
	page.practice.custom_minimum_size.y = 0.0
	page.card_scroll.scroll_vertical = 0
	await _until(tree, func() -> bool: return coach.shown_tip() == &"practice", 120)
	_check(coach.shown_tip() == &"practice", "back in view: the board returns")
	page.step_back()
	page._choose("cap:%s" % MartialChart.FORCE_CAP)
	await _frames(tree, 60)
	_check(page.detail_button.is_visible_in_tree() and coach.shown_tip() == &"" and not NewcomerTips.is_learned(&"practice"), "another card chosen: no 练习 or 打坐 over 详情")
	page.detail_button.pressed.emit()
	await _until(tree, func() -> bool: return coach.shown_tip() == &"exercise", 120)
	await _frames(tree, 3)
	var sitting: MartialPlate = page.sittings[TrainingRun.Kind.EXERCISE]
	_check(coach.shown_tip() == &"exercise" and TestArts.lit(sitting) and light.hole().encloses(sitting.plate.get_global_rect()) and (not sitting.time.visible or light.hole().encloses(sitting.time.get_global_rect())) and not coach.card_rect().intersects(light.hole()), "打坐's board, its plate framed: %s / %s" % [coach.shown_tip(), light.hole()])
	ui.close_menu()
	tree.root.content_scale_factor = scale
	tree.root.size = window
	await _frames(tree, 5)
	_check(coach.shown_tip() == &"", "the menu shut: nothing shown")

	# What the player's own state brings.
	await _only(tree, coach, [&"gained", &"worn", &"supplies", &"autosaved"])
	state.essence = CharacterResourceState.new(state.essence.maximum, state.essence.maximum, state.essence.maximum)
	await _frames(tree, 200)
	_check(coach.shown_tip() == &"", "hale, fed, nothing gained: nothing (%s)" % coach.shown_tip())
	state.progression.combat_experience += 12
	await _until(tree, func() -> bool: return coach.shown_tip() == &"gained", 200)
	_check(coach.shown_tip() == &"gained" and light.hole().intersects(ui.menu_button().get_global_rect()), "实战经验 rose: its board, the 菜单 button framed")
	await _until(tree, func() -> bool: return coach.shown_tip() != &"gained", 260)
	_check(NewcomerTips.is_learned(&"gained"), "read: learned")
	# Hold the samples steady while the coach counts its wait. A random heal_up()
	# can otherwise restore 气 or consume supplies before the board is due.
	session.set_process(false)
	state.vitality = CharacterResourceState.new(int(state.vitality.maximum * TipWorld.WORN_SHARE) + 1, state.vitality.maximum, state.vitality.maximum)
	await _frames(tree, 200)
	_check(coach.shown_tip() == &"", "气 just over the share: not worn")
	state.vitality = CharacterResourceState.new(int(state.vitality.maximum * TipWorld.WORN_SHARE), state.vitality.maximum, state.vitality.maximum)
	await _until(tree, func() -> bool: return coach.shown_tip() == &"worn", 200)
	await _frames(tree, 4)
	_check(coach.shown_tip() == &"worn" and light.hole().encloses(ui.player_vitality.get_global_rect()) and not coach.card_rect().intersects(light.hole()), "气 at the share: the worn board, the bars framed")
	state.vitality = CharacterResourceState.new(state.vitality.maximum, state.vitality.maximum, state.vitality.maximum)
	await _frames(tree, 3)
	_check(coach.shown_tip() == &"" and not NewcomerTips.is_learned(&"worn"), "well again: the board away, not learned")
	NewcomerTips.learn(&"worn")
	var holds: int = CharacterRecovery.maximum_food_capacity(session.player_runtime().body_facts.body_weight)
	state.recovery.food = int(holds * TipWorld.LOW_SUPPLIES_SHARE) + 1
	state.recovery.water = holds
	await _frames(tree, 120)
	_check(coach.shown_tip() == &"", "食物 just over the share: nothing")
	state.recovery.food = holds
	state.recovery.water = int(holds * TipWorld.LOW_SUPPLIES_SHARE)
	await _until(tree, func() -> bool: return coach.shown_tip() == &"supplies", 120)
	_check(coach.shown_tip() == &"supplies", "饮水 at the share: its board")
	state.recovery.water = holds
	await _frames(tree, 3)
	NewcomerTips.learn(&"supplies")
	_check(coach.shown_tip() == &"", "drunk: the board away")
	session.set_process(true)
	ui.toasts().push(tr("自动存档失败，原因已记入日志"))
	await _frames(tree, 90)
	_check(coach.shown_tip() == &"", "a failed autosave's line: nothing")
	ui.toasts().clear()
	ui.toasts().push(tr(AutosaveNotice.SAVED_LINE))
	await _until(tree, func() -> bool: return coach.shown_tip() == &"autosaved", 120)
	_check(coach.shown_tip() == &"autosaved", "已自动存档 shows: its board")
	# The line goes in a few seconds; the board stays to be read.
	ui.toasts().clear()
	await _frames(tree, 60)
	_check(coach.shown_tip() == &"autosaved" and not NewcomerTips.is_learned(&"autosaved"), "the line gone: the board still up")
	await _until(tree, func() -> bool: return coach.shown_tip() != &"autosaved", 260)
	_check(NewcomerTips.is_learned(&"autosaved"), "read through: learned")

	# Killed: nothing over the death card; the ghost's board at 鬼门关.
	await _only(tree, coach, [&"ghost"])
	var map: WorldMapController = session.active_map() as WorldMapController
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	for npc: NpcRuntimeState in map.npc_runtimes():
		if npc.definition().definition_id == MASTER:
			map.select_npc(npc.character_id)
			map.attack_selected()
	state.vitality = CharacterResourceState.new(1, 1, state.vitality.maximum)
	var steps: int = 0
	while coordinator.has_active_encounter() and steps < 600:
		coordinator.advance_scheduler(1.0)
		steps += 1
	await tree.physics_frame
	var flow: PlayerLifeFlow = session.player_life_flow()
	_check(flow.phase == PlayerLifeFlow.Phase.DEATH_SEQUENCE, "killed by the master")
	await _frames(tree, 120)
	_check(coach.shown_tip() == &"", "dead: nothing over the death card (%s)" % coach.shown_tip())
	session.continue_after_death()
	await _until(tree, func() -> bool: return coach.shown_tip() == &"ghost", 900)
	_check(state.ghost and coach.shown_tip() == &"ghost" and not coach.guiding(), "a ghost at 鬼门关: its board")
	await _until(tree, func() -> bool: return coach.shown_tip() != &"ghost", 260)
	_check(NewcomerTips.is_learned(&"ghost"), "read: learned")
	session.free()
	await tree.process_frame
	BattlePace.manual_turns = manual


## DECISIONS「引导步和卷轴轮着来」: as a journey begins the scroll of its first quest (任务开启 寻剑令) unrolls:
## the walking step, which dims the whole screen, comes once it has rolled up. What is gained while a
## step is up is told after the step.
func _test_scrolls_first(tree: SceneTree) -> void:
	NewcomerTips.learned = PackedStringArray()
	GameContent.catalog().pacing().feel = FeelDefinition.new().but({"tip_ms": 3000, "dialogue_char_ms": 12, "growth_moment_ms": 1100})
	var session: WorldSessionController = (load("res://scenes/world/oldpine/oldpine_world_session.tscn") as PackedScene).instantiate()
	session.configure_source_entry("提示", CharacterState.GENDER_MALE)
	session.deterministic_combat_seed = true
	session.deterministic_npc_seed = true
	session.deterministic_world_interaction_seed = true
	tree.root.add_child(session)
	await _frames(tree, 2)
	var ui: SharedGameplayUI = session.shared_ui()
	var coach: TipCoach = ui.tips
	_coach = coach
	var growth: GrowthMoments = ui.growth_moments
	session.record_journal()
	await _until(tree, func() -> bool: return growth.quest_banner.visible or coach.guiding(), 200)
	_check(growth.quest_banner.visible and not coach.guiding() and growth.has_screen(), "the quest's scroll first: %s, %s" % [growth.shown, coach.shown_tip()])
	var read: int = 0
	while growth.quest_banner.visible and not coach.guiding() and read < 900:
		await tree.process_frame
		read += 1
	_check(read > 150 and not coach.guiding() and not coach.spotlight().dims(), "the scroll is read through in the light: %d frames, %s" % [read, coach.shown_tip()])
	var rest: int = 0
	while not coach.guiding() and rest < 200:
		await tree.process_frame
		rest += 1
	_check(coach.shown_tip() == &"move" and absf(rest / 60.0 - TipCoach.AFTER_SCROLL) < 0.2, "the walking step comes right after it: %s, %d frames" % [coach.shown_tip(), rest])
	# The other way round: a level gained under the step waits for it.
	var state: CharacterState = session.player_runtime().state
	var told: int = growth.shown.size()
	state.skills.set_raw_level(&"unarmed", state.skills.raw_level(&"unarmed") + 1)
	await _frames(tree, 60)
	_check(coach.guiding() and growth.waiting() == 1 and growth.shown.size() == told and not growth.has_screen(), "gained under a step: it waits: %s" % [growth.shown.slice(told)])
	coach._skip()
	await _until(tree, func() -> bool: return growth.shown.size() > told, 120)
	_check(growth.shown.size() == told + 1 and growth.shown.back()[0] in [GrowthWatch.SKILL_LEVEL, GrowthWatch.SKILL_LEARNED] and not coach.spotlight().dims(), "the step done: it is told: %s" % [growth.shown.slice(told)])
	session.free()
	await tree.process_frame


## Each frame: what the hint now up calls by name is on the screen with it (請教's told of a button that
## had been folded away).
func _names_on_screen() -> void:
	if not is_instance_valid(_coach) or not _coach.is_inside_tree() or _coach.shown_tip() == &"":
		_stood = 0
		return
	var id: StringName = _coach.shown_tip()
	if _named.has(id):
		return
	_stood += 1
	if _stood < 3:
		return # laid out by now
	_named[id] = true
	_stood = 0
	var names: Array[String] = _names_in(GameContent.catalog().tip(id).hint)
	if names.is_empty():
		return
	var seen: PackedStringArray = _words_on_screen(_coach.get_tree().root)
	var elsewhere: Array = NAMED_ELSEWHERE.get(id, [])
	var rows: InteractionPanel = _coach._ui.interaction_panel
	for name: String in names:
		if elsewhere.has(name):
			continue
		var row: Button = rows.button_of(name)
		var found: bool = row != null and row.is_visible_in_tree()
		for words: String in seen:
			found = found or words.contains(name)
		_check(found, "%s calls 「%s」 by name: it is on the screen" % [id, name])


## The names a hint quotes, as authored.
func _names_in(hint: String) -> Array[String]:
	var out: Array[String] = []
	for part: String in hint.split("「").slice(1):
		out.append(part.get_slice("」", 0))
	return out


## Every word a visible button, label or list shows, the hint's own card left out.
func _words_on_screen(root: Node) -> PackedStringArray:
	var out := PackedStringArray()
	for node: Node in root.find_children("*", "Control", true, false):
		var control := node as Control
		if not control.is_visible_in_tree() or _coach.is_ancestor_of(control):
			continue
		if control is OptionButton:
			for index: int in (control as OptionButton).item_count:
				out.append((control as OptionButton).get_item_text(index))
		elif control is LedgerRow:
			var row := control as LedgerRow
			out.append(" ".join([row.title, row.figure, row.note, row.act if row.ledger and row.read() else ""]))
		elif control.has_meta(&"brush_words"):
			# Words a brush box draws (BrushBox.words_of(): a plate of the 请教 page, a plaque).
			out.append(String(control.get_meta(&"brush_words")))
		elif control is QuestPage.MapButton:
			out.append((control as QuestPage.MapButton).caption)
		elif control is Button:
			out.append((control as Button).text)
		elif control is Label:
			out.append((control as Label).text)
		elif control is RichTextLabel:
			out.append((control as RichTextLabel).get_parsed_text())
	return out


## Only `ids` are left to learn; a board still up from before is let go.
func _only(tree: SceneTree, coach: TipCoach, ids: Array[StringName]) -> void:
	var learned := PackedStringArray()
	for tip: TipDefinition in GameContent.catalog().tips():
		if not ids.has(tip.tip_id):
			learned.append(String(tip.tip_id))
	NewcomerTips.learned = learned
	await _until(tree, func() -> bool: return coach.shown_tip() == &"" or ids.has(coach.shown_tip()), 300)


## The player beside the first `npc_id` of `spawn_id`'s zone, the popup open on them.
func _beside(tree: SceneTree, session: WorldSessionController, spawn_id: StringName, npc_id: StringName) -> bool:
	await _stand_at(tree, session, spawn_id)
	var map: WorldMapController = session.active_map() as WorldMapController
	for npc: NpcRuntimeState in map.npc_runtimes():
		if npc.definition().definition_id != npc_id:
			continue
		map.runtime_player_body().global_position = map.runtime_body_for_character(npc.character_id).global_position + Vector2(0, 30)
		for frame: int in 20:
			await tree.physics_frame
		session.shared_ui().interact()
		await _frames(tree, 10)
		return session.shared_ui().interaction_open()
	return false


## 关键词 (owner 2026-12-03「对话里面第一次出现关键词，也要做出同样的提醒」): the first line with
## a lit word, once typed out, is a step — the screen dimmed but for the word, the line held
## (it does not go on by itself under it), the confirm or a click going on and turning no page.
## It takes the place of a board that shows; the board comes back after it.
func _test_key_word(tree: SceneTree, ui: SharedGameplayUI) -> void:
	var coach: TipCoach = ui.tips
	_coach = coach
	var light: TipSpotlight = coach.spotlight()
	var box: WorldDialogueBox = ui.dialogue_box
	var screen := Rect2(Vector2.ZERO, ui.get_viewport().get_visible_rect().size)
	var feel: FeelDefinition = GameContent.catalog().pacing().feel
	# Told lines go on by themselves after 0.6 s.
	GameContent.catalog().pacing().feel = feel.but({"dialogue_auto_ms": 600, "dialogue_auto_char_ms": 0, "dialogue_auto_min_ms": 600, "dialogue_auto_max_ms": 600, "dialogue_press_guard_ms": 100})
	var auto: bool = DialogueAuto.on
	DialogueAuto.on = true
	var key: TipDefinition = GameContent.catalog().tip(&"key_word")
	_check(key != null and key.guided() and key.target == &"key_word" and key.learned_by == &"read" and key.allows == [&"interact", &"ui_accept"], "the lit word's tip is a step that is read")
	_check(key.hint.begins_with("闪亮的词"), "the moving light on paper and in subtitles")
	for id: String in ["told", "key_word"]:
		if NewcomerTips.learned.has(id):
			NewcomerTips.learned.remove_at(NewcomerTips.learned.find(id))
	var first: String = "一句没有要紧词的话。"
	var lit: String = "布条是在老松岭的山道上捡的。"
	box.say("店小二", [first, lit, "第三句话。"], &"", null, [[], ["老松岭"], []])
	await _frames(tree, 30)
	_check(box.line() == first and coach.shown_tip() == &"", "a line with nothing lit: no step")
	box.advance()
	_check(box.line() == lit and box.typing() and not box.lit_rect().has_area(), "the line with the word types out first")
	await _until(tree, func() -> bool: return coach.shown_tip() == &"key_word", 200)
	await _frames(tree, 3)
	var word: Rect2 = light.hole()
	var panel: Rect2 = box.panel().get_global_rect()
	_check(coach.shown_tip() == &"key_word" and coach.guiding() and not box.typing() and box.lit_words() == ["老松岭"], "typed out, the lit word's step: %s %s" % [coach.shown_tip(), box.lit_words()])
	_check(light.dims() and word.has_area() and panel.encloses(word) and word.size.x < 120.0 and word.size.y < 60.0, "the screen dims but for the word: %s in %s" % [word, panel])
	_check(screen.encloses(coach.card_rect()) and not coach.card_rect().intersects(panel) and not coach.skip_chip().get_global_rect().intersects(panel), "its banner and the plate clear of the dialogue box")
	# 1.5 s, the reading time long over: the line stands under the step.
	await _frames(tree, 90)
	_check(box.line() == lit and coach.shown_tip() == &"key_word", "the line does not go on by itself under the step")
	_act(tree, &"menu_open")
	await _frames(tree, 2)
	_check(not ui.menu.is_presented() and light.nudged(), "another key waits")
	_act(tree, &"interact")
	_act(tree, &"interact", false)
	await _frames(tree, 2)
	_check(NewcomerTips.is_learned(&"key_word") and coach.shown_tip() == &"" and box.line() == lit, "the confirm goes on: learned, the page not turned")
	await _until(tree, func() -> bool: return box.line() != lit, 120)
	_check(box.line() == "第三句话。", "then the line goes on by itself as ever: %s" % box.line())
	box.close()
	await _frames(tree, 2)
	# A step goes before a board: 下一句's board is up as the lit line comes; the step takes its
	# place, and the board is back after it, that showing not counted against it.
	DialogueAuto.on = false
	NewcomerTips.learned.remove_at(NewcomerTips.learned.find("key_word"))
	box.say("店小二", [first, lit], &"", null, [[], ["老松岭"]])
	await _until(tree, func() -> bool: return coach.shown_tip() == &"told", 200)
	_check(coach.shown_tip() == &"told" and not coach.guiding(), "the 下一句 board on a told line")
	box.advance()
	await _until(tree, func() -> bool: return coach.shown_tip() == &"key_word", 200)
	_check(coach.shown_tip() == &"key_word" and coach.guiding() and not NewcomerTips.is_learned(&"told") and coach._shows.get(&"told", 0) == 0, "the step takes the board's place: %s" % coach.shown_tip())
	await _frames(tree, 3)
	_click(tree, Vector2(8, 8))
	_click(tree, Vector2(8, 8), false)
	await _frames(tree, 2)
	_check(NewcomerTips.is_learned(&"key_word") and box.line() == lit, "a click goes on too, the page not turned")
	await _until(tree, func() -> bool: return coach.shown_tip() == &"told", 200)
	_check(coach.shown_tip() == &"told", "the board is back after the step")
	box.close()
	await _frames(tree, 2)
	NewcomerTips.learn(&"told")
	DialogueAuto.on = auto
	GameContent.catalog().pacing().feel = feel


## A fight whose foe's seal stands where the test puts it.
class SealUnder extends TipFight:
	var seal := Rect2()

	func reads(_target: StringName) -> Rect2:
		return seal


## The shell's part the menu asks of its host (GameMenu.HOST_GROUP): 系统 is the pause.
class Host:
	extends Node

	var menu: GameMenu
	var held: bool = false

	func _init() -> void:
		add_to_group(GameMenu.HOST_GROUP)

	func request_menu(tab: int) -> bool:
		if tab == GameMenu.Tab.SYSTEM:
			menu.begin_pause_view(false)
		return tab == GameMenu.Tab.SYSTEM

	func request_resume() -> bool:
		menu.end_pause_view()
		return true

	func focus_held() -> bool:
		return held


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


## The key (or the pad's button) `action` is bound to, as pressed or let go.
func _bound(action: StringName, key: bool, pressed: bool = true) -> InputEvent:
	for bound: InputEvent in InputMap.action_get_events(action):
		if (bound is InputEventKey) == key and (key or bound is InputEventJoypadButton):
			var event: InputEvent = bound.duplicate()
			event.set(&"pressed", pressed)
			return event
	return null


func _click(tree: SceneTree, at: Vector2, pressed: bool = true) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = pressed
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
