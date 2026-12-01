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
	_check(GameContent.catalog().tip(&"move") != null and GameContent.catalog().tip(&"move").learned_by == &"moved", "the walking tip")


func _test_definition() -> void:
	var errors: Array[String] = []
	TipDefinition.from_record(ContentRecordReader.new({"id": "t", "source": "test", "shows_on": "somewhere", "learned_by": "moved", "hint": "甲"}, "test", errors))
	_check(not errors.is_empty(), "an unknown moment is refused")
	errors.clear()
	TipDefinition.from_record(ContentRecordReader.new({"id": "t", "source": "test", "shows_on": "start", "learned_by": "slept", "hint": "甲"}, "test", errors))
	_check(not errors.is_empty(), "an unknown deed is refused")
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
	# The walking tip waits its moment (1.2 s), then shows; a walk is a walk.
	await _frames(tree, 30)
	_check(coach.shown_tip() == &"", "not at once: %s" % coach.shown_tip())
	await _until(tree, func() -> bool: return coach.shown_tip() == &"move", 200)
	_check(coach.shown_tip() == &"move" and coach.shown_text().contains("【W】") and coach.shown_text().contains("走动"), "the walking tip, its keys written: %s" % coach.shown_text())
	await _frames(tree, 3)
	_check(Rect2(Vector2.ZERO, ui.get_viewport().get_visible_rect().size).encloses(coach.card_rect()) and coach.card_rect().size.y > 20.0, "on the screen at the bottom right: %s" % coach.card_rect())
	var body: WorldCharacterBody2D = session.active_map().runtime_player_body()
	body.global_position += Vector2(60, 0)
	await _frames(tree, 2)
	_check(coach.shown_tip() != &"move" and NewcomerTips.is_learned(&"move") and _kept == 1, "walked: learned and kept at once (%d)" % _kept)
	# The objective tip is read: it goes by itself after its time, learned (talk held back for it:
	# whoever stands in reach comes first, as listed).
	NewcomerTips.learned.append("talk")
	session.record_journal()
	ui.refresh_exploration()
	await _until(tree, func() -> bool: return coach.shown_tip() == &"objective", 200)
	_check(coach.shown_tip() == &"objective", "the 目标 row's tip: %s" % coach.shown_tip())
	await _until(tree, func() -> bool: return coach.shown_tip() != &"objective", 260)
	_check(NewcomerTips.is_learned(&"objective"), "read through: learned")
	NewcomerTips.learned.remove_at(NewcomerTips.learned.find("talk"))
	# Beside the waiter: E to talk; the popup's tip; closing it.
	await _stand_at(tree, session, WAITER_SPAWN)
	body = session.active_map().runtime_player_body()
	var map: WorldMapController = session.active_map() as WorldMapController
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
	_check(coach.shown_tip() == &"talk" and coach.shown_text().contains("【E】"), "someone under E: %s / %s" % [coach.shown_tip(), coach.shown_text()])
	_check(ui.interact(), "E opens the popup")
	await _frames(tree, 2)
	_check(NewcomerTips.is_learned(&"talk"), "the popup opened: talk learned")
	await _until(tree, func() -> bool: return coach.shown_tip() == &"popup", 120)
	_check(coach.shown_tip() == &"popup" and coach.shown_text().contains("【Esc】"), "the popup's tip: %s" % coach.shown_text())
	# Shut by something else (a fight, walking out of reach): nothing pressed, nothing learned.
	ui._presentation_layout.close_frame()
	await _frames(tree, 2)
	_check(not NewcomerTips.is_learned(&"popup") and coach.shown_tip() == &"", "shut without a press: not learned")
	_check(ui.interact(), "E opens it again")
	await _until(tree, func() -> bool: return coach.shown_tip() == &"popup", 120)
	_check(coach.shown_tip() == &"popup", "its tip again")
	coach._input(_press())
	ui._presentation_layout.close_frame()
	await _frames(tree, 2)
	_check(NewcomerTips.is_learned(&"popup") and coach.shown_tip() == &"", "closed by the player: learned")
	# 打听 in the dialogue box: the topics' tip; an answer teaches it.
	map.select_npc(waiter_id)
	ui.open_ask()
	await _frames(tree, 2)
	await _until(tree, func() -> bool: return coach.shown_tip() == &"ask", 120)
	_check(coach.shown_tip() == &"ask" and ui.dialogue_box.hosting(), "the topics' tip: %s" % coach.shown_tip())
	await _frames(tree, 3)
	var screen := Rect2(Vector2.ZERO, ui.get_viewport().get_visible_rect().size)
	_check(screen.encloses(coach.card_rect()) and coach.card_rect().end.y <= ui.dialogue_box.right_top(), "on the screen, over the box and the speaker: %s (box %s)" % [coach.card_rect(), ui.dialogue_box.right_top()])
	var topic: Button = ui.dialogue_box.hosted().find_child("Topic", true, false) as Button
	_check(topic != null, "a topic to ask")
	if topic != null:
		# A line that changes with nothing pressed (as one going on by itself) teaches nothing.
		topic.pressed.emit()
		await _frames(tree, 3)
		_check(not NewcomerTips.is_learned(&"ask") and coach.shown_tip() == &"ask", "the line changed by itself: still up")
		await _until(tree, func() -> bool: return not ui.dialogue_box.typing(), 300)
		# Another topic (same-named buttons are renamed under one parent).
		for button: Node in ui.dialogue_box.hosted().find_children("*", "Button", true, false):
			if (button as Button).text != topic.text and (button as Button).text in ["官爷", "老鼠"]:
				topic = button as Button
				break
		coach._input(_press())
		topic.pressed.emit()
		await _frames(tree, 3)
	_check(NewcomerTips.is_learned(&"ask") and coach.shown_tip() == &"", "asked: learned")
	ui.dialogue_box.close()
	await _frames(tree, 2)
	# The menu: its tip after a while of walking, then its pages' tip inside it.
	GameContent.catalog().pacing().feel = GameContent.catalog().pacing().feel.but({"tip_ms": 3000})
	var menu_tip: TipDefinition = GameContent.catalog().tip(&"menu")
	var wait: float = menu_tip.wait_seconds
	menu_tip.wait_seconds = 0.2
	await _until(tree, func() -> bool: return coach.shown_tip() == &"menu", 120)
	menu_tip.wait_seconds = wait
	_check(coach.shown_tip() == &"menu" and coach.shown_text().contains("【M】"), "the menu's tip: %s" % coach.shown_text())
	ui.open_menu()
	await _frames(tree, 2)
	_check(NewcomerTips.is_learned(&"menu"), "opened: learned")
	await _until(tree, func() -> bool: return coach.shown_tip() == &"menu_pages", 120)
	_check(coach.shown_tip() == &"menu_pages" and coach.visible, "the pages' tip over the menu")
	ui.menu.step_tab(1)
	await _frames(tree, 2)
	_check(NewcomerTips.is_learned(&"menu_pages") and coach.shown_tip() == &"", "another page: learned")
	ui.close_menu()
	await _frames(tree, 2)
	# Learned stays learned; the 百科 lists them.
	var review: CodexContent.Entry = null
	for entry: CodexContent.Entry in CodexContent.entries(CodexContent.Section.LORE, session.player_runtime().state, GameContent.catalog()):
		if entry.key == "tips.review":
			review = entry
	_check(review != null and review.group == "入门" and review.paragraphs.size() == NewcomerTips.learned.size(), "提示回顾 lists the learned tips")
	# Off: none shows, even one whose moment comes.
	NewcomerTips.learned = PackedStringArray()
	NewcomerTips.shown = false
	await _frames(tree, 100)
	_check(coach.shown_tip() == &"", "off: no tip")
	NewcomerTips.shown = true
	await _until(tree, func() -> bool: return coach.shown_tip() != &"", 200)
	_check(coach.shown_tip() != &"", "on, forgotten: they show again: %s" % coach.shown_tip())
	session.free()
	await tree.process_frame


## A press of the player's (the coach only needs to know one came).
func _press() -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = KEY_E
	key.pressed = true
	return key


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
