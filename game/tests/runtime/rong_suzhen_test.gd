extends RefCounted

## 茅山《莫回头》. TEST-ONLY apprentice, initial skills and travel to the halls.
## Walk out of the actual rear door to the well. Continue there with 容素真
## standing beside the player, and take the other answer from the same save.
const MapPlaces := preload("res://tests/support/map_places.gd")
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const QUEST: StringName = &"region.temple_bell"
const HALL: StringName = &"temple.temple1"
const REAR: StringName = &"temple.temple2"
const YARD: StringName = &"temple.inneryard"
const DOOR: StringName = &"temple.corridor5.door"
const MASTER: StringName = &"temple.temple1.taolord.1"
const AUNT: StringName = &"temple.temple2.rong_suzhen.1"
const SWORD: StringName = &"temple.temple2.sword"
const WELL: StringName = &"temple.inneryard.well"
const DAY: String = "native.npc.rong_suzhen"
const NIGHT: String = DAY + ".night"
const LOOKING: String = DAY + ".well"
const SENT: String = "林忌指点收眼"
const ASKED: String = "容素真约了头一夜"
const KNOCKED: String = "叩了祖师剑"
const PASSED: String = "过了三声唤"
const ALONE: String = "独走回廊"
const LEARNED: String = "学了收眼诀"
const TOGETHER: String = "与容素真同照井"
const BOWED: String = "在井边叫了师叔"
const TURNED: String = "在井边回了头"
const BELL: String = "听了第三夜的铃"
const REPORTED: String = "林忌问过几夜"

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
	_session.configure_source_entry("听铃", CharacterState.GENDER_MALE)
	_session.deterministic_combat_seed = true
	_session.deterministic_npc_seed = true
	_session.deterministic_world_interaction_seed = true
	tree.root.add_child(_session)
	await _settle()
	_bind_player()
	if _check(_quest != null, "quest in the catalog") and await _first_night() and await _second_night():
		await _both_answers()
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


func _first_night() -> bool:
	# TEST-ONLY: enough mana, and the spell actually enabled for 基本咒文.
	_state.skills.set_raw_level(&"spells", 20)
	_state.skills.set_raw_level(&"necromancy", 30)
	_state.skills.map_skill(&"spells", &"necromancy")
	_state.recovery.mana = CharacterInternalResourceState.new(300, 300)
	_state.progression.combat_experience = 12000
	Work.login_maxima(_session) # The higher max mana raises max 神 at Continue.
	if not await _enter(HALL):
		return false
	_ask(MASTER)
	_check(not _has(SENT), "no referral outside the school")
	StoryFixtures.maoshan_joined(_session)
	_state.progression.combat_experience = 11999
	_ask(MASTER)
	_check(not _has(SENT), "one experience point short")
	_state.progression.combat_experience = 12000
	_state.skills.set_raw_level(&"necromancy", 29)
	_ask(MASTER)
	_check(not _has(SENT), "one 茅山道术 level short")
	_state.skills.set_raw_level(&"necromancy", 30)
	_check(not StoryQuestLog.is_started(_state, _quest), "no premature journal entry")
	_check(_ask(MASTER).contains("莫回头") and _has(SENT), "at the exact threshold 林忌 sends the player to his sister")
	_step(&"aunt")
	if not await _enter(REAR):
		return false
	_check(_look(REAR, DAY), "the guardian in her robes")
	_ask(AUNT)
	_check(_has(ASKED) and not _has(KNOCKED), "an invitation alone does not start the first walk")
	_step(&"sword")
	await _use(SWORD)
	if not _check(_ui.is_asking(), "daylight: ask to wait at the sword"):
		return false
	_ui.confirm_prompt.cancel_button.pressed.emit()
	await _settle()
	_check(not _has(KNOCKED) and _session.day_phase_id() != &"night", "cancel did not pass time")
	if not await _walk_to_well(KNOCKED):
		return false
	_step(&"voices")
	await _use(WELL)
	_check(not _ui.is_asking() and not _has(PASSED), "need the real 阴阳眼")
	_ui.cast_self(&"astral_vision")
	_check(_state.sees_ghosts(), "first night opens the eyes")
	await _use(WELL)
	if not await _choose("回头行礼"):
		return false
	_check(not _has(PASSED) and not _has(LEARNED), "answering the voice teaches nothing")
	_step(&"voices")
	await _use(WELL)
	for voice: String in ["照旧往前走", "不应声", "只看井水"]:
		if not await _choose(voice):
			return false
	return _check(_has(PASSED) and not _has(ALONE) and not _state.sees_ghosts() and _session.day_phase_id() == &"dawn", "all three voices passed: dawn, the spell has expired")


func _second_night() -> bool:
	_step(&"alone")
	if not await _enter(REAR) or not await _walk_to_well(ALONE):
		return false
	_step(&"spell")
	await _use(WELL)
	_check(not _has(LEARNED), "must cast again on the second night")
	_ui.cast_self(&"astral_vision")
	await _use(WELL)
	if not _check(_has(LEARNED) and _state.sees_ghosts() and not _has(TOGETHER), "taught while seeing the ghost"):
		return false
	_step(&"clear")
	await _use(WELL)
	_check(not _has(TOGETHER), "cannot see her yet with the spell running")
	var mana: int = _state.recovery.mana.current
	_ui.cast_self(&"astral_vision")
	_check(not _state.sees_ghosts() and _state.recovery.mana.current == mana, "收眼诀 ends the running effect without a second cost")
	var faces: Dictionary[String, Texture2D] = {}
	await _use(WELL, faces)
	if not _check(_has(TOGETHER) and _look(YARD, LOOKING), "the same 容素真 is now at the well"):
		return false
	_check(faces.values().has(PersonPortraits.bust(LOOKING)), "窥井 on the dialogue page")
	_step(&"answer")
	_state.progression.combat_experience = 11999
	await _use(WELL)
	_check(not _ui.is_asking() and _look(YARD, DAY), "lost qualification hides the private answer and pose")
	_state.progression.combat_experience = 12000
	_check(_look(YARD, LOOKING), "resumes without repeating the lesson")
	await _use(WELL)
	if not _check(_ui.is_asking(), "asked at the well"):
		return false
	_ui.confirm_prompt.cancel_button.pressed.emit()
	await _settle()
	return _check(not _has(BOWED) and not _has(TURNED) and _has(LEARNED), "cancelling leaves both choices open and the skill learned")


func _both_answers() -> void:
	_session.record_journal()
	var saved: GameSaveSnapshot = Work.capture(_session)
	if not _check(saved != null, "can save at the well"):
		return
	var encoded: GameSaveResult = GameSaveJsonCodec.encode(saved)
	var decoded: GameSaveResult = GameSaveJsonCodec.decode(encoded.text)
	if not _check(encoded.succeeded() and decoded.succeeded(), "the well save encodes and decodes"):
		return
	await _answer(false)
	var restored: OldPineWorldRestoreResult = OldPineWorldRestoreService.build_candidate(decoded.snapshot, _tree.root)
	if not _check(restored.succeeded(), "restore at the well: " + restored.path):
		return
	_session.free()
	_session = restored.candidate
	if not _check(_session.activate_restore_candidate(), "Continue at the well"):
		return
	_bind_player()
	await _settle()
	var again: GameSaveSnapshot = Work.capture(_session)
	_check(again != null and GameSaveJsonCodec.encode(again).text == encoded.text, "exact round trip with the teacher away from home")
	_check(_look(YARD, LOOKING) and _has(LEARNED) and not _has(BOWED), "Continue has both the teacher and her lesson")
	await _answer(true)


func _answer(turn: bool) -> void:
	await _use(WELL)
	if not await _choose("转过身去" if turn else "垂目行礼"):
		return
	if not _check(_ui.is_asking() and not _has(TURNED) and not _has(BOWED), "answer waits for confirmation"):
		return
	_ui.confirm_prompt.cancel_button.pressed.emit()
	await _settle()
	_check(_ui.is_asking() and not _has(TURNED) and not _has(BOWED), "back from confirmation, neither answer has been recorded")
	if not await _choose("转过身去" if turn else "垂目行礼"):
		return
	_ui.confirm_prompt.confirm_button.pressed.emit()
	await _read()
	_check(_has(BOWED) != turn and _has(TURNED) == turn and _has(LEARNED), "one answer and the same skill either way")
	_check(_session.day_phase_id() == &"dawn" and _look(REAR, DAY), "teacher back in the rear hall at dawn")
	_check(not _has(BELL) and not _has(REPORTED), "neither branch skips the reckoning")
	if turn:
		_step(&"promise")
		await _use(WELL)
		if not _check(_ui.is_asking(), "wait at the well for the extra night"):
			return
		_ui.confirm_prompt.confirm_button.pressed.emit()
		await _settle()
		_check(_session.day_phase_id() == &"night" and _look(YARD, NIGHT), "third night, the bell portrait at the well")
		var faces: Dictionary[String, Texture2D] = {}
		await _use(WELL, faces)
		_check(faces.values().has(PersonPortraits.bust(NIGHT)) and _has(BELL), "the third lesson, in person")
		_check(_session.day_phase_id() == &"dawn" and _look(REAR, DAY), "she goes home again")
	else:
		await _use(WELL)
		_check(not _ui.is_asking() and not _has(BELL), "no third invitation after bowing")
	_step(&"report_third" if turn else &"report")
	_check(StoryQuestLog.step_done(_state, _quest, _quest.step(&"promise")) == turn, "the third night is recorded only for the invitation")
	if not await _enter(HALL):
		return
	var answer: String = _ask(MASTER)
	_check(answer.contains("只有两夜。") == turn and answer.contains("沉得住气") != turn, "林忌 knows which answer was given")
	_session.record_journal()
	_check(_has(REPORTED) and StoryQuestLog.is_done(_state, _quest), "林忌 closes the quest")
	_check(StoryQuestLog.took(_state, _quest, &"look") == turn and StoryQuestLog.took(_state, _quest, &"bow") != turn, "only the chosen ending in the journal")
	_check(_ask(MASTER).contains("没了舌头" if turn else "自己作主"), "later inquiries remember the answer")
	var walker := Work.new()
	await walker.round_trip(_tree, _session, Work.capture(_session), "third night" if turn else "two nights")
	_check(walker._failures.is_empty(), "completed branch restores: " + str(walker._failures))


func _enter(zone: StringName) -> bool:
	var point: StringName = &"temple.temple1.square_entry" if zone == HALL else &"temple.temple2.corridor5_entry"
	var map: WorldMapController = MapPlaces.enter(_session, zone, point)
	await _settle()
	return _check(map != null and (zone == HALL or map.place_player(REAR, Vector2(56, -136))), "can reach " + String(zone))


func _walk_to_well(mark: String) -> bool:
	await _use(SWORD)
	if not _check(_ui.is_asking(), "wait until the night of " + mark):
		return false
	_ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle()
	_check(_session.day_phase_id() == &"night" and not _has(mark), "waiting is not knocking")
	await _use(SWORD)
	if not _check(_has(mark), "knocked: " + mark):
		return false
	var rear: WorldMapController = _session.active_map() as WorldMapController
	if not rear.door(DOOR).is_open():
		if not _check(await MapPlaces.drive(_tree, rear, MapPlaces.door_spot(rear, DOOR, REAR)) and rear.open_door(DOOR), "open the red door"):
			return false
	if not _check(await MapPlaces.take_passage(_tree, rear, &"temple.temple2.south"), "out to the corridor"):
		return false
	await _settle()
	var grounds: WorldMapController = _session.active_map() as WorldMapController
	return _check(await MapPlaces.drive(_tree, grounds, Vector2(608, 1352)) and _session.player_runtime().world_location().zone_id == YARD, "walk to the south lip of the well")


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


func _ask(point: StringName) -> String:
	var map: WorldMapController = _session.active_map() as WorldMapController
	var npc: NpcRuntimeState = MapPlaces.npc_at(_session, point)
	if not _check(npc != null and map.select_npc(npc.character_id), "select " + String(point)):
		return ""
	var lines: Array[String] = map.ask_selected("阴阳眼" if point == MASTER else "莫回头")
	if _ui.dialogue_box.is_open():
		_ui.dialogue_box.close()
	return "".join(lines)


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
		_failures.append("莫回头 " + message)
	return condition
