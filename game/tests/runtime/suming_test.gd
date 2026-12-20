extends RefCounted

## 《俗名》: learn, retry, save at the bell, answer at dawn and visit again.
const MapPlaces := preload("res://tests/support/map_places.gd")
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const QUEST: StringName = &"region.suming"
const BELL: StringName = &"fanfang.temple_yard.bell"
const LAMA: StringName = &"fanfang.temple_yard.lama_master.1"
const SHRINE: StringName = &"fanfang.shrine"
const ROOM: StringName = &"fanfang.temple_yard"
const POINT: StringName = &"fanfang.temple_yard.jilian.1"
const MATS: StringName = &"fanfang.shrine.mat"
const MASTER: StringName = &"fanfang.npc.lama_master"
const DAY: String = "native.npc.jilian"
const NIGHT: String = DAY + ".night"
const BACK: String = DAY + ".bell"
const INVITE: String = "龙若提了寂莲"
const VISIT: String = "唤过阿梨"
const LEARN: String = "学了寂识止念"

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
	_session.configure_source_entry("听钟", CharacterState.GENDER_MALE)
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


func _spot(room: StringName, id: StringName) -> void:
	var map := _session.active_map() as WorldMapController
	_check(map.place_player(room, MapPlaces.service_spot(map, id)), "place beside " + String(id))
	await _settle()


func _play() -> void:
	var catalog := GameContent.catalog()
	var map := MapPlaces.enter(_session, ROOM, &"fanfang.temple_yard.slope_arrival")
	await _settle()
	if not _check(map != null and map.service(BELL) is ActService and map.service(MATS) is ActService, "temple"):
		return
	var master := catalog.npc(MASTER)
	var family := catalog.family(&"family.ritola_temple")
	var request := NpcApprenticeship.new()
	var lama := MapPlaces.npc_at(_session, LAMA)
	_check(map.place_player(ROOM, map.runtime_body_for_character(lama.character_id).global_position + Vector2(-60, 0)), "at banyan")
	await _settle()
	_state.progression.combat_experience = 20000
	_state.skills.set_raw_level(&"magic", 60)
	_state.skills.set_raw_level(&"buddhism", 60)
	_state.skills.set_raw_level(&"essencemagic", 45)
	_state.skills.map_skill(&"magic", &"essencemagic")
	_ask()
	_check(not _has(INVITE), "outsider")
	_state.affiliation.class_id = &"bonze"
	request.request(_state, master, family, 1, "大师")
	request.answer(_state, master, family, 2, "大师")
	_state.apprenticeship.master_teacher_id = MASTER
	_check(_state.family.family_id == &"family.ritola_temple", "disciple")
	_state.skills.set_raw_level(&"buddhism", 59)
	_ask()
	_check(not _has(INVITE), "buddhism short")
	_state.skills.set_raw_level(&"buddhism", 60)
	_state.skills.set_raw_level(&"essencemagic", 44)
	_ask()
	_check(not _has(INVITE), "magic short")
	_state.skills.set_raw_level(&"essencemagic", 45)
	_state.progression.combat_experience = 11999
	_ask()
	_check(not _has(INVITE), "adult gate")
	_state.progression.combat_experience = 20000
	_ask()
	if not _check(_has(INVITE), "invited"):
		return
	_step(&"bell")
	_check(_look(DAY), "day")
	var change := StoryQuestLog.family_change(_state, &"family.huazi", catalog.story_quests(), _session.quest_condition_test())
	_check(change.retained_lessons.has(_quest) and not change.ends.has(_quest), "changing school retains the lesson")
	var school := _state.family
	_state.family = FamilyState.new(&"family.huazi", 1)
	_session.record_journal()
	_check(StoryQuestLog.is_active(_state, _quest) and not _session.quest_condition_test().call(_quest.lesson_access), "the lesson survives leaving without granting access")
	_check(StoryQuestLog.checked_rows(_quest.checklist, _session.quest_condition_test()).size() == 1, "the journal explains how to return")
	_check(_ask().contains("重归本寺"), "the teacher invites a return instead of closing the lesson")
	_state.family = school
	_session.record_journal()
	_check(_session.quest_condition_test().call(_quest.lesson_access), "the lesson opens again on return")
	await _spot(ROOM, BELL)
	await _use(BELL)
	if not await _choose("按住"):
		return
	_step(&"senses")
	await _spot(SHRINE, MATS)
	if not await _wait(MATS):
		return
	var faces: Dictionary[String, Texture2D] = {}
	await _use(MATS, faces)
	_check(_look(NIGHT) and faces.values().has(PersonPortraits.bust(NIGHT)), "first night in shrine")
	for option: String in ["睁眼", "在我", "循声", "睁眼", "任这"]:
		if not await _choose(option):
			return
		if option != "任这":
			_check(not _has("寂莲解了念珠"), "retry without advancing")
			await _use(MATS)
	_check(_has("看见寂莲移珠") and _session.day_phase_id() == &"dawn", "first night complete")
	_step(&"name")
	await _spot(ROOM, BELL)
	if not await _wait(BELL):
		return
	faces.clear()
	await _use(BELL, faces)
	_check(_look(BACK) and faces.values().has(PersonPortraits.bust(BACK)), "bell portrait")
	_ui.confirm_prompt.cancel_button.pressed.emit()
	await _settle()
	var saved := Work.capture(_session)
	if not _check(saved != null, "save before answer"):
		return
	var encoded := GameSaveJsonCodec.encode(saved)
	var decoded := GameSaveJsonCodec.decode(encoded.text)
	if not _check(encoded.succeeded() and decoded.succeeded(), "decode"):
		return
	for answer: String in ["弟子谨记", "闭目", "阿梨"]:
		var restored := OldPineWorldRestoreService.build_candidate(decoded.snapshot, _tree.root)
		if not _check(restored.succeeded(), "restore " + restored.path):
			return
		_session.free()
		_session = restored.candidate
		if not _check(_session.activate_restore_candidate(), "continue"):
			return
		_bind_player()
		await _settle()
		var again := Work.capture(_session)
		_check(again != null and GameSaveJsonCodec.encode(again).text == encoded.text, "exact round trip")
		await _finish(answer)


func _finish(answer: String) -> void:
	await _use(BELL)
	if not await _choose(answer):
		return
	_ui.confirm_prompt.confirm_button.pressed.emit()
	await _read()
	_check(_session.day_phase_id() == &"dawn" and not _has(LEARN), "morning pending")
	_step(&"dawn")
	await _use(BELL)
	if not await _choose("弟子愚钝"):
		return
	_session.record_journal()
	_check(_has(LEARN) and _has("龙若许了再来"), "morning lesson " + answer)
	_check(ConjureService.offered(_state, GameContent.catalog()).has(&"silent_sense"), "止念 offered")
	_check(_has(VISIT) == (answer == "阿梨"), "only her name unlocks the return")
	_check(_look(DAY), "day again")
	if answer == "阿梨":
		if not await _wait(BELL):
			return
		await _use(BELL)
		if not await _choose("唤她"):
			return
		var last_visit := "阿梨听了第二声"
		_check(_has(last_visit) and _session.day_phase_id() == &"dawn", "a later night")
		var counter := ScriptedAct.NIGHT_PREFIX + last_visit
		_check(_state.counters.get(counter, 0) == 2, "waiting until dawn counted exactly one midnight")
		var saved := GameSaveJsonCodec.encode(Work.capture(_session))
		_check(saved.succeeded() and saved.text.contains(counter), "return time kept on save")
		var later := ScriptedAct.new()
		later.mark = last_visit
		later.after_nights = 7
		var facts := ScriptedAct.Facts.new()
		facts.marks = _state.marks
		facts.counters = _state.counters
		ScriptedAct.pass_nights(_state.counters, 5)
		_check(not later.applies_to(_state.gender, &"bonze", facts), "six nights")
		ScriptedAct.pass_nights(_state.counters, 1)
		_check(later.applies_to(_state.gender, &"bonze", facts), "seven nights")


func _wait(id: StringName) -> bool:
	await _use(id)
	if not _check(_ui.is_asking(), "wait for night"):
		return false
	_ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle()
	return _check(_session.day_phase_id() == &"night", "wait for night")


func _has(mark: String) -> bool:
	return _state.marks.has(mark)


func _step(expected: StringName) -> void:
	_session.record_journal()
	var step: StoryQuestDefinition.Step = StoryQuestLog.current_step(_state, _quest)
	_check(StoryQuestLog.is_active(_state, _quest) and step != null and step.step_id == expected, "journal points to " + String(expected))


func _look(outfit: String) -> bool:
	var npc: NpcRuntimeState = MapPlaces.npc_at(_session, POINT)
	return (
		npc != null and npc.exists_in_map and npc.world_location().zone_id == _session.player_runtime().world_location().zone_id
		and PersonPortraits.npc_id(npc, _session) == outfit
		and PersonPortraits.full(outfit) != null and PersonPortraits.bust(outfit) != null
	)


func _ask() -> String:
	var map: WorldMapController = _session.active_map() as WorldMapController
	var npc: NpcRuntimeState = MapPlaces.npc_at(_session, LAMA)
	if not _check(npc != null and map.select_npc(npc.character_id), "select " + String(LAMA)):
		return ""
	var reply: Array[String] = map.ask_selected("寂识")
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
		_failures.append("俗名 " + message)
	return condition
