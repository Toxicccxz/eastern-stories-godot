extends RefCounted

## 《孤亭剑泣》: real service choices across both maps and the same save.
const MapPlaces := preload("res://tests/support/map_places.gd")
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const QUEST: StringName = &"region.sword_echo"
const HALL: StringName = &"waterfog.guildhall"
const TOMB: StringName = &"waterfog.swordtomb"
const AUNT: StringName = &"waterfog.guildhall.pei_lingyi.1"
const DAY: String = "native.npc.pei_lingyi"
const NIGHT: String = DAY + ".night"
const ECHO: String = DAY + ".echo"
const WIND: StringName = &"waterfog.swordtomb.wind"
const BOOK: StringName = &"waterfog.guildhall.register"
const INVITE: String = "裴令仪约了听风"
const PASS: String = "听清孤亭剑泣"
const LEARN: String = "学了束啸"

var _count: int = 0
var _failures: Array[String] = []
var _tree: SceneTree
var _session: WorldSessionController
var _state: CharacterState
var _ui: SharedGameplayUI
var _quest: StoryQuestDefinition


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	TestFeel.use()
	_tree = tree
	_quest = GameContent.catalog().story_quest(QUEST)
	_session = (load("res://scenes/world/oldpine/oldpine_world_session.tscn") as PackedScene).instantiate()
	_session.configure_source_entry("听风", CharacterState.GENDER_MALE)
	_session.deterministic_combat_seed = true
	_session.deterministic_npc_seed = true
	_session.deterministic_world_interaction_seed = true
	tree.root.add_child(_session)
	await _settle()
	_bind_player()
	if _check(_quest != null, "quest in the catalog"):
		await _play()
	_session.free()
	await tree.process_frame
	TestFeel.restore()
	TestDay.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _bind_player() -> void:
	_session.set_process(false)
	_session.configure_npc_ambience_random_source(SouthRoad.Still.new())
	_state = _session.player_runtime().state
	_ui = _session.shared_ui()


func _play() -> void:
	# TEST-ONLY: use the existing completed 山门 watch and place the player beside each real service.
	StoryFixtures.celestial_watched(_session)
	_state.skills.set_raw_level(&"force", 40)
	_state.skills.set_raw_level(&"celestial", 40)
	_state.skills.map_skill(&"force", &"celestial")
	if not await _enter(false):
		return
	_state.progression.combat_experience = 11999
	_ask()
	_check(not _has(INVITE), "not grown")
	_state.progression.combat_experience = 12000
	_state.skills.set_raw_level(&"celestial", 39)
	_ask()
	_check(not _has(INVITE), "one level short")
	_state.skills.set_raw_level(&"celestial", 40)
	_state.marks.erase("值守回了话")
	_ask()
	_check(not _has(INVITE), "must report to Pan")
	_state.marks["值守回了话"] = 1
	_ask()
	if not _check(_has(INVITE), "eligible at exact threshold"):
		return
	_step(&"wind")
	var change := StoryQuestLog.family_change(_state, &"family.huazi", GameContent.catalog().story_quests(), _session.quest_condition_test())
	_check(change.retained_lessons.has(_quest) and not change.ends.has(_quest), "changing school retains the lesson")
	var school := _state.family
	_state.family = FamilyState.new(&"family.huazi", 1)
	_session.record_journal()
	_check(StoryQuestLog.is_active(_state, _quest) and not _session.quest_condition_test().call(_quest.lesson_access), "the lesson survives leaving without granting access")
	_check(StoryQuestLog.checked_rows(_quest.checklist, _session.quest_condition_test()).size() == 1, "the journal explains how to return")
	_check(_ask().contains("回了天邪"), "the teacher invites a return instead of closing the lesson")
	_state.family = school
	_session.record_journal()
	_check(_session.quest_condition_test().call(_quest.lesson_access), "the lesson opens again on return")
	if not await _enter(true) or not await _wait():
		return
	_check(_look(TOMB, NIGHT), "first night full figure at railing")
	var faces: Dictionary[String, Texture2D] = {}
	await _use(WIND, faces)
	_check(faces.values().has(PersonPortraits.bust(NIGHT)) and faces.values().has(PersonPortraits.bust(ECHO)), "both night portraits")
	if not await _choose("借风"):
		return
	_check(not _has(PASS) and _session.day_phase_id() == &"night", "mistake can be retried tonight")
	await _use(WIND)
	_check(_look(TOMB, NIGHT), "she returns after the wind carries the wrong note")
	await _use(WIND)
	if not await _choose("待风"):
		return
	_check(_has(PASS) and _session.day_phase_id() == &"dawn", "first lesson until dawn")
	_step(&"whisper")
	if not await _wait():
		return
	_session.record_journal()
	var saved: GameSaveSnapshot = Work.capture(_session)
	if not _check(saved != null, "save before the second lesson"):
		return
	var encoded := GameSaveJsonCodec.encode(saved)
	var decoded := GameSaveJsonCodec.decode(encoded.text)
	if not _check(encoded.succeeded() and decoded.succeeded(), "decode lesson"):
		return
	await _finish("弟子只想", "弟子谨遵")
	for named: bool in [false, true]:
		var restored := OldPineWorldRestoreService.build_candidate(decoded.snapshot, _tree.root)
		if not _check(restored.succeeded(), "restore " + restored.path):
			return
		_session.free()
		_session = restored.candidate
		if not _check(_session.activate_restore_candidate(), "Continue at the railing"):
			return
		_bind_player()
		await _settle()
		var again := Work.capture(_session)
		_check(again != null and GameSaveJsonCodec.encode(again).text == encoded.text, "exact round trip")
		await _finish("令仪" if named else "师叔今晚", "令仪" if named else "来。")


func _finish(whisper: String, reply: String) -> void:
	var named: bool = whisper == "令仪"
	var private_reply: bool = reply != "弟子谨遵"
	_check(_look(TOMB, ECHO), "second night full figure")
	await _use(WIND)
	if not await _choose(whisper):
		return
	_check(_has("亭中唤了令仪") == named and _session.day_phase_id() == &"dawn", "second night")
	_step(&"seal")
	if not await _enter(false):
		return
	_check(_look(HALL, DAY), "teacher home and dressed")
	await _use(BOOK)
	if not _check(_ui.is_asking(), "public test"):
		return
	var count: int = 0
	for button: Button in _ui.confirm_prompt.choice_buttons:
		if button.visible:
			count += 1
	_check(count == (3 if named else 2), "only a prior first name allows the intimate reply")
	_ui.confirm_prompt.cancel_button.pressed.emit()
	await _settle()
	_check(not _has(LEARN), "no skill on cancellation")
	await _use(BOOK)
	if not await _choose(reply):
		return
	_ui.confirm_prompt.confirm_button.pressed.emit()
	await _read()
	_session.record_journal()
	_check(StoryQuestLog.is_done(_state, _quest) and _has(LEARN), "completed lesson")
	_check(_has("与裴令仪有约") == private_reply, "only private answer permits a return")
	_check(ExertService.offered(_state, GameContent.catalog(), true).has(&"focused_roar"), "earned combat action")
	if await _enter(true):
		if private_reply:
			if not await _wait():
				return
		else:
			_session.wait_until_phase([&"night"])
			await _settle()
		var faces: Dictionary[String, Texture2D] = {}
		await _use(WIND, faces)
		_check(faces.values().has(PersonPortraits.bust(NIGHT)) == private_reply, "only the private route has another visit")


func _wait() -> bool:
	await _use(WIND)
	if not _check(_ui.is_asking(), "wait for night"):
		return false
	_ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle()
	return _check(_session.day_phase_id() == &"night", "night by the stele")


func _enter(outside: bool) -> bool:
	var map: WorldMapController = MapPlaces.enter(_session, &"waterfog.sroad1" if outside else &"waterfog.entrance", &"waterfog.sroad1.snow_entry" if outside else &"waterfog.entrance.yard_arrival")
	await _settle()
	var site: StringName = WIND if outside else BOOK
	if not _check(map != null and map.service(site) is ActService, "service " + String(site)):
		return false
	var placed := map.place_player(TOMB if outside else HALL, MapPlaces.service_spot(map, site))
	await _settle()
	return _check(placed, "stand at " + String(site))


func _has(mark: String) -> bool:
	return _state.marks.has(mark)


func _step(expected: StringName) -> void:
	_session.record_journal()
	var step: StoryQuestDefinition.Step = StoryQuestLog.current_step(_state, _quest)
	_check(StoryQuestLog.is_active(_state, _quest) and step != null and step.step_id == expected, "journal points to " + String(expected))


func _look(zone: StringName, outfit: String) -> bool:
	var npc: NpcRuntimeState = MapPlaces.npc_at(_session, AUNT)
	return (
		npc != null and npc.exists_in_map and npc.world_location().zone_id == zone
		and PersonPortraits.npc_id(npc, _session) == outfit
		and PersonPortraits.full(outfit) != null and PersonPortraits.bust(outfit) != null
	)


func _ask() -> String:
	var map: WorldMapController = _session.active_map() as WorldMapController
	var npc: NpcRuntimeState = MapPlaces.npc_at(_session, AUNT)
	if not _check(npc != null and map.select_npc(npc.character_id), "select " + String(AUNT)):
		return ""
	var reply: Array[String] = map.ask_selected("孤亭剑泣")
	if _ui.dialogue_box.is_open():
		_ui.dialogue_box.close()
	return "".join(reply)


func _use(id: StringName, faces: Dictionary[String, Texture2D] = {}) -> void:
	var map: WorldMapController = _session.active_map() as WorldMapController
	var service: ActService = map.service(id) as ActService
	if not _check(service != null and service.in_reach(), "in reach of " + String(id)):
		return
	service.interact()
	await _read(faces)


func _choose(prefix: String) -> bool:
	for button: Button in _ui.confirm_prompt.choice_buttons:
		if button.visible and button.text.begins_with(prefix):
			button.pressed.emit()
			await _read()
			return true
	return _check(false, "missing choice " + prefix)


func _read(faces: Dictionary[String, Texture2D] = {}) -> void:
	await _settle()
	TestFeel.read_pages(_ui.dialogue_box, faces)
	await _settle()


func _settle() -> void:
	for frame: int in 4:
		await _tree.physics_frame
	await _tree.process_frame


func _check(condition: bool, message: String) -> bool:
	_count += 1
	if not condition:
		_failures.append("孤亭剑泣 " + message)
	return condition
