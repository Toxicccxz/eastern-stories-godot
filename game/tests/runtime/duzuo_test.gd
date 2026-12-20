extends RefCounted

## 《独坐》: learn, retry, save at the mats, answer at dawn and visit again.
const MapPlaces := preload("res://tests/support/map_places.gd")
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const QUEST: StringName = &"region.duzuo"
const ROOM: StringName = &"green.stoneroom"
const POINT: StringName = &"green.stoneroom.xie_zhaowei.1"
const MATS: StringName = &"green.stoneroom.mats"
const MASTER: StringName = &"common.npc.juechen.master"
const DAY: String = "native.npc.xie_zhaowei"
const NIGHT: String = DAY + ".night"
const ARRAY_LOOK: String = DAY + ".array"
const INVITE: String = "谢照微约了试阵"
const VISIT: String = "与谢照微约了独坐"
const LEARN: String = "学了留形"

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
	_session.configure_source_entry("听影", CharacterState.GENDER_MALE)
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


func _enter() -> bool:
	var catalog := GameContent.catalog()
	_state.attributes.spirituality = 24
	_state.progression.combat_experience = 20000
	var request := NpcApprenticeship.new()
	if not _check(request.request(_state, catalog.npc(MASTER), catalog.family(&"family.juechen"), 1, "兄弟") == NpcApprenticeship.Outcome.RECRUITED, "disciple"):
		return false
	_state.apprenticeship.master_teacher_id = MASTER
	_state.skills.set_raw_level(&"spells", 80)
	_state.skills.set_raw_level(&"tao-mystery", 60)
	_state.skills.set_raw_level(&"magic-array", 45)
	_state.skills.map_skill(&"spells", &"magic-array")
	var map := MapPlaces.enter(_session, ROOM, &"green.stoneroom.maze_arrival")
	await _settle()
	if not _check(map != null and map.service(MATS) is ActService, "east room and mats"):
		return false
	var placed := map.place_player(ROOM, MapPlaces.service_spot(map, MATS))
	await _settle()
	return _check(placed, "beside both mats")


func _play() -> void:
	if not await _enter():
		return
	_check(_look(DAY), "day portrait")
	_ask()
	_check(not _has(INVITE), "must leave the maze")
	_state.marks["走出了八卦阵"] = 1
	_state.skills.set_raw_level(&"magic-array", 44)
	_ask()
	_check(not _has(INVITE), "one short")
	_state.skills.set_raw_level(&"magic-array", 45)
	_state.progression.combat_experience = 11999
	_ask()
	_check(not _has(INVITE), "adult gate")
	_state.progression.combat_experience = 20000
	_ask()
	if not _check(_has(INVITE), "invited at 45"):
		return
	_step(&"stream")
	await _use(MATS)
	if not _check(_choices() == 3, "opening riddle") or not await _choose("气息"):
		return
	_check(_has("答过藏影之问"), "answered")
	var change := StoryQuestLog.family_change(_state, &"family.huazi", GameContent.catalog().story_quests(), _session.quest_condition_test())
	_check(change.retained_lessons.has(_quest) and not change.ends.has(_quest), "changing school retains the lesson")
	var school := _state.family
	_state.family = FamilyState.new(&"family.huazi", 1)
	_session.record_journal()
	_check(StoryQuestLog.is_active(_state, _quest) and not _session.quest_condition_test().call(_quest.lesson_access), "the lesson survives leaving without granting access")
	_check(StoryQuestLog.checked_rows(_quest.checklist, _session.quest_condition_test()).size() == 1, "the journal explains how to return")
	_check(_ask().contains("重入绝尘"), "the teacher invites a return instead of closing the lesson")
	_state.family = school
	_session.record_journal()
	_check(_session.quest_condition_test().call(_quest.lesson_access), "the lesson opens again on return")
	if not await _wait():
		return
	_check(_look(NIGHT), "stream full")
	var faces: Dictionary[String, Texture2D] = {}
	await _use(MATS, faces)
	_check(faces.values().has(PersonPortraits.bust(NIGHT)), "stream dialogue")
	if not await _choose("推门"):
		return
	_check(_has("循水声迎过谢照微") and _session.day_phase_id() == &"dawn", "first night until dawn")
	_step(&"moon")
	if not await _wait():
		return
	_check_mats(true, true)
	_check(_look(ARRAY_LOOK), "array full")
	faces.clear()
	await _use(MATS, faces)
	_check(faces.values().has(PersonPortraits.bust(ARRAY_LOOK)), "array dialogue")
	if not await _choose("西边"):
		return
	_step(&"moon")
	await _use(MATS)
	if not await _choose("南边"):
		return
	_step(&"seats")
	_check_mats(true, false)
	await _use(MATS)
	if not await _choose("两个"):
		return
	_step(&"seats")
	await _use(MATS)
	if not await _choose("一西"):
		return
	_step(&"answer")
	_check_mats(false, false)
	_check(_session.day_phase_id() == &"night" and not _has(LEARN), "retry without losing the night")
	_state.marks.erase("循水声迎过谢照微")
	await _use(MATS)
	_check(_choices() == 2, "no hidden answer without the first move")
	_ui.confirm_prompt.cancel_button.pressed.emit()
	await _settle()
	_state.marks["循水声迎过谢照微"] = 1
	_session.record_journal()
	var saved := Work.capture(_session)
	if not _check(saved != null, "save the solved puzzle"):
		return
	var encoded := GameSaveJsonCodec.encode(saved)
	var decoded := GameSaveJsonCodec.decode(encoded.text)
	if not _check(encoded.succeeded() and decoded.succeeded(), "decode"):
		return
	await _finish("多谢", "")
	for answer: String in ["起身", "屏息", "替她"]:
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
		await _finish("师姐原本" if answer == "替她" else "若是", answer)


func _check_mats(north: bool, moon: bool) -> void:
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/green/voxel/stone_house.json"))
	var seats: Array[Vector2] = []
	var lit: bool = false
	for prop: Dictionary in layout["props"]:
		var staged: bool = WorldStoryPresence.is_staged_look(prop)
		if staged and not WorldStoryPresence.look_on_stage(prop, _session.player_runtime(), {}, {}, _session.day_phase_id()):
			continue
		if prop["kind"] == "prayer_cushion":
			seats.append(Vector2(prop["at"][0], prop["at"][1]))
		if prop["kind"] == "glow" and staged:
			lit = true
	_check(seats.size() == 2 and (seats[0].x == seats[1].x if north else seats[0].y == seats[1].y), "two mats along the right axis")
	_check(lit == moon, "moonlight follows the coin")


func _choices() -> int:
	var total: int = 0
	for button: Button in _ui.confirm_prompt.choice_buttons:
		if button.visible:
			total += 1
	return total


func _finish(reply: String, morning: String) -> void:
	await _use(MATS)
	if not _check(_choices() == 3, "three replies") or not await _choose(reply):
		return
	_ui.confirm_prompt.confirm_button.pressed.emit()
	await _read()
	_check(_session.day_phase_id() == &"dawn", "dawn")
	if not morning.is_empty():
		_check(not _has(LEARN) and _has("识破了谢照微的心意") == (reply == "师姐原本"), "dawn answer pending")
		await _use(MATS)
		if not await _choose(morning):
			return
	_session.record_journal()
	_check(StoryQuestLog.is_done(_state, _quest) and _has(LEARN), "all endings teach")
	_check(CastService.offered(_state, GameContent.catalog()).has(&"afterimage"), "combat button")
	var invited: bool = morning in ["屏息", "替她"]
	_check(_has(VISIT) == invited and _look(DAY), "day dress, visit by choice")
	if invited and await _wait():
		await _use(MATS)
		if await _choose("也放"):
			_check(_session.day_phase_id() == &"dawn" and not _has("谢照微留了阵钱"), "a later night")


func _wait() -> bool:
	await _use(MATS)
	if not _check(_ui.is_asking(), "wait for night"):
		return false
	_ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle()
	return _check(_session.day_phase_id() == &"night", "night by the mats")


func _has(mark: String) -> bool:
	return _state.marks.has(mark)


func _step(expected: StringName) -> void:
	_session.record_journal()
	var step: StoryQuestDefinition.Step = StoryQuestLog.current_step(_state, _quest)
	_check(StoryQuestLog.is_active(_state, _quest) and step != null and step.step_id == expected, "journal points to " + String(expected))


func _look(outfit: String) -> bool:
	var npc: NpcRuntimeState = MapPlaces.npc_at(_session, POINT)
	return (
		npc != null and npc.exists_in_map and npc.world_location().zone_id == ROOM
		and PersonPortraits.npc_id(npc, _session) == outfit
		and PersonPortraits.full(outfit) != null and PersonPortraits.bust(outfit) != null
	)


func _ask() -> String:
	var map: WorldMapController = _session.active_map() as WorldMapController
	var npc: NpcRuntimeState = MapPlaces.npc_at(_session, POINT)
	if not _check(npc != null and map.select_npc(npc.character_id), "select " + String(POINT)):
		return ""
	var reply: Array[String] = map.ask_selected("阵眼")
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
		_failures.append("独坐 " + message)
	return condition
