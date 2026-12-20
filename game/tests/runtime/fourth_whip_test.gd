extends RefCounted

## 晚月庄《第四鞭》. TEST-ONLY travel, Chapter 4 and initial skills. Use the
## tea table in the east room, then answer both ways from the same night save.
const MapPlaces := preload("res://tests/support/map_places.gd")
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const QUEST: StringName = &"region.fourth_whip"
const ROOM: StringName = &"latemoon.room.eastroom"
const ELON: StringName = &"latemoon.room.eastroom.elon.1"
const MAID: StringName = &"latemoon.room.eastroom.servant.1"
const TEA: StringName = &"latemoon.room.eastroom.tea"
const DAY: String = "latemoon.npc.room.elon"
const NIGHT: String = DAY + ".night"
const TURN: String = DAY + ".turn"
const INVITED: String = "瑷伦约了第四鞭"
const CAUGHT: String = "接住了蓝绢"
const SNOW: String = "学了收雪"
const SILK: String = "学了牵丝"

var _count: int = 0
var _failures: Array[String] = []
var _tree: SceneTree
var _session: WorldSessionController
var _state: CharacterState
var _map: WorldMapController
var _ui: SharedGameplayUI
var _quest: StoryQuestDefinition


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	TestFeel.use()
	_tree = tree
	_quest = GameContent.catalog().story_quest(QUEST)
	if _check(_quest != null, "in the catalog"):
		if await _start(false) and _disciple() and await _lesson():
			await _both_answers()
		_session.free()
		await tree.process_frame
		if await _start(true):
			await _guardian()
		_session.free()
		await tree.process_frame
		if await _start(true):
			StoryFixtures.latemoon_robe_settled(_session)
			_state.skills.set_raw_level(&"snowwhip", 20)
			_ask()
			if await _lesson():
				await _both_answers()
		_session.free()
		await tree.process_frame
	TestFeel.restore()
	TestDay.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _start(guardian: bool) -> bool:
	_session = (load("res://scenes/world/oldpine/oldpine_world_session.tscn") as PackedScene).instantiate()
	_session.configure_source_entry("听鞭", CharacterState.GENDER_MALE if guardian else CharacterState.GENDER_FEMALE)
	_session.deterministic_combat_seed = true
	_session.deterministic_npc_seed = true
	_session.deterministic_world_interaction_seed = true
	_tree.root.add_child(_session)
	await _settle()
	_bind()
	if guardian:
		StoryFixtures.chapter4_taken(_session)
		StoryFixtures.latemoon_guardian(_session)
	else:
		StoryFixtures.chapter4_kept(_session)
	_state.skills.set_raw_level(&"whip", 40)
	_state.skills.set_raw_level(&"snowwhip", 40)
	_state.skills.map_skill(&"whip", &"snowwhip")
	_map = MapPlaces.enter(_session, &"latemoon.latemoon1", &"latemoon.latemoon1.dance_arrival")
	await _settle()
	if not _check(_map != null and _map.service(TEA) is ActService, "tea table in the manor"):
		return false
	if not _check(_map.place_player(ROOM, MapPlaces.service_spot(_map, TEA)), "stand by the tea table"):
		return false
	await _settle()
	_state.progression.combat_experience = 12000
	return _check(_looks(DAY, true), "ordinary east room before the invitation")


func _bind() -> void:
	_session.set_process(false)
	_session.configure_npc_ambience_random_source(SouthRoad.Still.new())
	_state = _session.player_runtime().state
	_ui = _session.shared_ui()
	_map = _session.active_map() as WorldMapController


func _disciple() -> bool:
	_check(_ask().contains("蓝止萍") and not _state.marks.has(INVITED), "the outsider hears how to become a guardian")
	StoryFixtures.latemoon_joined(_session)
	for mark: String in ["接下了瑷伦三鞭", "宝衣一章"]:
		_state.marks.erase(mark)
		_check(_ask().is_empty() and not _map.ask_topics_selected().has("第四鞭"), "hidden without " + mark)
		_state.marks[mark] = 1
	_state.progression.combat_experience = 11999
	_ask()
	_check(not _state.marks.has(INVITED), "one experience short of grown")
	_state.progression.combat_experience = 12000
	_state.skills.set_raw_level(&"snowwhip", 39)
	_state.marks["晚月庄护法"] = 1 # TEST-ONLY: a Protector who subsequently joined the school.
	_check(_ask().contains("四十级"), "a current disciple needs forty even with the old Protector mark")
	_state.marks.erase("晚月庄护法")
	_check(not _state.marks.has(INVITED) and not StoryQuestLog.is_started(_state, _quest), "one level short of the disciple threshold")
	_state.skills.set_raw_level(&"snowwhip", 40)
	_ask()
	if not _check(_state.marks.has(INVITED) and _step(&"silk") and _looks(DAY, true), "disciple at the exact threshold, still daylight"):
		return false
	var change := StoryQuestLog.family_change(_state, &"family.huazi", GameContent.catalog().story_quests(), _session.quest_condition_test())
	_check(change.retained_lessons.has(_quest) and not change.ends.has(_quest), "changing school retains the lesson")
	var school := _state.family
	_state.family = FamilyState.new(&"family.huazi", 1)
	_session.record_journal()
	_check(StoryQuestLog.is_active(_state, _quest) and not _session.quest_condition_test().call(_quest.lesson_access), "the lesson survives leaving without granting access")
	_check(StoryQuestLog.checked_rows(_quest.checklist, _session.quest_condition_test()).size() == 1, "the journal explains how to return")
	_state.family = school
	_session.record_journal()
	_check(_session.quest_condition_test().call(_quest.lesson_access), "the lesson opens again on return")
	return _check(_step(&"silk") and _ask().contains("梅花几"), "the invitation survives a broken faction line")


func _guardian() -> void:
	_check(_ask().contains("宝衣") and not _state.marks.has(INVITED), "the robe is still away")
	for ending: String in ["宝衣留在了身上", "宝衣给了安妮儿", "宝衣烧了"]:
		_state.marks[ending] = 1
		_check(_ask().contains("已经过去了") and not _state.marks.has(INVITED), "no hint to return an unavailable robe: " + ending)
		_state.marks.erase(ending)
	StoryFixtures.latemoon_robe_settled(_session)
	_state.skills.set_raw_level(&"snowwhip", 19)
	_ask()
	_check(not _state.marks.has(INVITED), "one level short of the guardian threshold")
	_state.marks["令牌还了神教"] = 1
	_check(_ask().contains("不肯拿鞭谱") and not _state.marks.has(INVITED), "no book errand after returning the token to the Order")
	_state.marks.erase("令牌还了神教")
	_check(_session.wait_until_phase([&"night"]) and _looks(DAY, true), "no private visit before the invitation")
	_state.skills.set_raw_level(&"snowwhip", 20)
	_ask()
	_check(_state.marks.has(INVITED) and _step(&"silk") and _looks(NIGHT, false), "at the book's twenty levels the guardian is invited immediately")
	_state.marks["岚城一章"] = 1 # TEST-ONLY: the summons is now available.
	# The call pauses lessons and tea. Only staying in the ice ends them.
	var elon: NpcRuntimeState = MapPlaces.npc_at(_session, ELON)
	var talk: NpcTalk = elon.definition().talk()
	var warned: Array[String] = talk.confirm_warnings("湖底", _session.quest_condition_test())
	_check(warned.size() == 1 and warned[0].contains("第四鞭") and warned[0].contains("回庄") and warned[0].contains("冰里"), "the lesson unfinished: both outcomes (%s)" % [warned])
	_state.marks[SILK] = 1 # TEST-ONLY: her hair tied
	warned = talk.confirm_warnings("湖底", _session.quest_condition_test())
	_check(warned.size() == 1 and warned[0].contains("茶") and warned[0].contains("回庄") and warned[0].contains("冰里"), "her hair tied: both outcomes (%s)" % [warned])
	_state.marks.erase(SILK)
	_state.marks[SNOW] = 1 # TEST-ONLY: the lesson finished, the silk let go
	_check(talk.confirm_warnings("湖底", _session.quest_condition_test()).is_empty(), "the lesson finished and let go: nothing to lose, nothing said")
	_state.marks.erase(SNOW)
	_state.marks.erase("晚月庄护法") # TEST-ONLY: neither disciple nor 护法 yet
	warned = talk.confirm_warnings("湖底", _session.quest_condition_test())
	_check(warned.size() == 1 and warned[0].contains("第四鞭"), "not a 护法 yet: 蓝止萍 would still make one, so the call still suspends access (%s)" % [warned])
	_state.marks["晚月庄护法"] = 1
	_state.marks["晚月庄的线断了"] = 1
	_check(talk.confirm_warnings("湖底", _session.quest_condition_test()) == warned, "the faction cannot cancel a lesson")
	_state.marks[SILK] = 1
	warned = talk.confirm_warnings("湖底", _session.quest_condition_test())
	_check(warned.size() == 1 and warned[0].contains("茶"), "tea is independent of the faction")
	_state.marks.erase(SILK)
	_state.marks.erase("晚月庄的线断了")
	_check(_map.select_npc(elon.character_id), "select 瑷伦")
	_ui.open_ask()
	await _settle()
	_ui.dialogue_box.finish_typing() # the panel's prompt still writes itself out: the first press only ends that
	_ui.ask._ask_topic("湖底")
	await _settle()
	_check(_ui.is_asking() and _ui.confirm_prompt.message.text.contains("下湖") and _ui.confirm_prompt.message.text.contains("第四鞭"), "asked on the panel: the question and what it costs (%s)" % _ui.confirm_prompt.message.text)
	_ui.confirm_prompt.confirm_button.pressed.emit()
	await _read()
	_ui.dismiss_current_panel()
	if _ui.dialogue_box.is_open():
		_ui.dialogue_box.close()
	await _settle()
	_session.record_journal()
	_check(_state.marks.has("叫来了瑷伦") and _step(&"silk"), "the call keeps the unfinished lesson")
	var pending := StoryQuestLog.checked_rows(_quest.checklist, _session.quest_condition_test())
	_check(pending.size() == 1 and pending[0].row.label.contains("宣诏"), "the journal says when to return")
	await _tea()
	_check(not _ui.is_asking() and not elon.exists_in_map and not _state.marks.has(CAUGHT), "no teacher or private lesson while she is at the lake")
	# TEST-ONLY: the robe burned in the victory. The summons remains in the ledger.
	_state.marks["宝衣烧了"] = 1
	_state.marks["终章"] = 1
	WorldStoryPresence.stage(_session, _map)
	await _settle()
	_check(_looks(NIGHT, false) and _ask().contains("梅花几") and _step(&"silk"), "the teacher and lesson return even after the robe burns")
	_check(StoryQuestLog.checked_rows(_quest.checklist, _session.quest_condition_test()).is_empty(), "the journal clears the note after her return")
	_check(_ask("湖底").contains("已经了了"), "no repeat summons")
	await _tea()
	if await _choose("松开两指"):
		_check(_step(&"answer"), "the resumed lesson advances")
	# Alternate outcome from the same invitation, now with the silk caught.
	_state.marks.erase("宝衣烧了")
	_state.marks["瑷伦留在了冰里"] = 1
	WorldStoryPresence.stage(_session, _map)
	_session.record_journal()
	_check(StoryQuestLog.is_lapsed(_state, _quest) and _state.marks.has("错过了第四鞭") and not elon.exists_in_map, "only the ice ends an unfinished lesson")


func _lesson() -> bool:
	var before: int = _session.day_clock().day_seconds()
	await _tea()
	if not _check(_ui.is_asking(), "asked before waiting"):
		return false
	_ui.confirm_prompt.cancel_button.pressed.emit()
	await _settle()
	_check(_session.day_clock().day_seconds() == before and _looks(DAY, true), "cancel leaves the clock and room alone")
	await _tea()
	if not _check(_ui.is_asking(), "can ask again"):
		return false
	_ui.confirm_prompt.confirm_button.pressed.emit()
	await _read()
	_check(_session.day_phase_id() == &"night" and _looks(NIGHT, false), "the maid withdraws for the first night portrait")
	for choice: String in ["攥紧绢带", "翻掌托住", "松开两指"]:
		var faces: Dictionary[String, Texture2D] = {}
		await _tea(faces)
		_check(faces.values().has(PersonPortraits.bust(NIGHT)), "the ribbon portrait on the dialogue page")
		if not await _choose(choice):
			return false
		if choice != "松开两指":
			_check(not _state.marks.has(CAUGHT) and _step(&"silk") and _looks(NIGHT, false), "a wrong answer can be retried: " + choice)
	_check(_state.marks.has(CAUGHT) and _step(&"answer") and _looks(TURN, false), "the ribbon caught, she looks back")
	_state.progression.combat_experience = 11999
	await _tea()
	_check(not _ui.is_asking() and PersonPortraits.npc_id(MapPlaces.npc_at(_session, ELON), _session) == DAY, "losing qualification pauses the choice and hides the night portrait")
	_state.progression.combat_experience = 12000
	return _check(_looks(TURN, false) and _step(&"answer"), "can resume at the choice")


func _both_answers() -> void:
	var saved: GameSaveSnapshot = Work.capture(_session)
	if not _check(saved != null, "can save while the maid is away"):
		return
	var encoded: GameSaveResult = GameSaveJsonCodec.encode(saved)
	var decoded: GameSaveResult = GameSaveJsonCodec.decode(encoded.text)
	if not _check(encoded.succeeded() and decoded.succeeded(), "the night save encodes and decodes"):
		return
	await _answer(false)
	var restored: OldPineWorldRestoreResult = OldPineWorldRestoreService.build_candidate(decoded.snapshot, _tree.root)
	if not _check(restored.succeeded(), "restore at the tea table: " + restored.path):
		return
	_session.free()
	_session = restored.candidate
	if not _check(_session.activate_restore_candidate(), "Continue in the east room"):
		return
	_bind()
	await _settle()
	var again: GameSaveSnapshot = Work.capture(_session)
	_check(again != null and GameSaveJsonCodec.encode(again).text == encoded.text, "exact round trip mid-lesson")
	_check(_step(&"answer") and _looks(TURN, false), "Continue with the same night portrait and the maid still away")
	await _answer(true)


func _answer(stay: bool) -> void:
	var faces: Dictionary[String, Texture2D] = {}
	await _tea(faces)
	_check(faces.values().has(PersonPortraits.bust(TURN)), "the turning portrait on the dialogue page")
	for attempt: int in 2:
		if not await _choose("替她系发" if stay else "松开绢带"):
			return
		if not _check(_ui.is_asking() and _ui.confirm_prompt.confirm_button.visible and not _state.marks.has(SILK) and not _state.marks.has(SNOW), "confirm before committing to either answer"):
			return
		if attempt == 0:
			_ui.confirm_prompt.cancel_button.pressed.emit()
			await _settle()
			_check(_ui.is_asking() and _step(&"answer"), "cancelling returns to the choice")
	_ui.confirm_prompt.confirm_button.pressed.emit()
	faces.clear()
	await _read(faces)
	_check(faces.values().has(PersonPortraits.bust(DAY)) and faces.values().has(PersonPortraits.bust(NIGHT)), "the morning pages change her back into blue")
	_session.record_journal()
	var whip: SkillDefinition = GameContent.catalog().skill(&"snowwhip")
	_check(_state.marks.has(SILK) == stay and _state.marks.has(SNOW) != stay and StoryQuestLog.is_done(_state, _quest), "one answer, quest complete")
	_check(StoryQuestLog.took(_state, _quest, &"tie") == stay and StoryQuestLog.took(_state, _quest, &"release") != stay, "only the chosen ending in the journal")
	var guardian: bool = _state.family.family_id != &"family.latemoon"
	_check(whip.performs(&"retract", _state) == guardian, "only a guardian learns 收劲")
	_check(whip.performs(&"draw_silk", _state) == (stay and not guardian) and whip.performs(&"gather_snow", _state) == (not stay and not guardian), "only a disciple gets the chosen whip move")
	_check(_session.day_phase_id() == &"dawn" and _looks(DAY, true), "maid and daytime portrait back at dawn")
	_check(_ask().contains("梳歪" if stay else "盏里的月亮"), "the teacher remembers the answer")
	var walker := Work.new()
	await walker.round_trip(_tree, _session, Work.capture(_session), SILK if stay else SNOW)
	_check(walker._failures.is_empty(), "completed branch restores: " + str(walker._failures))
	_check(_session.wait_until_phase([&"night"]), "wait for the next night")
	await _settle()
	_check(_looks(NIGHT if stay else DAY, not stay), "only the private answer opens the east room again")
	faces.clear()
	await _tea(faces)
	_check(faces.values().has(PersonPortraits.bust(TURN)) == stay, "only the second night together gets the glance")
	_check(not _ui.is_asking() and _state.marks.has(SILK) == stay and _state.marks.has(SNOW) != stay, "no second choice")
	if stay:
		_state.marks["叫来了瑷伦"] = 1
		WorldStoryPresence.stage(_session, _map)
		_check(not MapPlaces.npc_at(_session, ELON).exists_in_map and StoryQuestLog.is_done(_state, _quest), "a summons pauses tea and keeps the art")
		_state.marks["终章"] = 1
		WorldStoryPresence.stage(_session, _map)
		await _settle()
		faces.clear()
		await _tea(faces)
		_check(faces.values().has(PersonPortraits.bust(TURN)) and _ask().contains("梳歪"), "the tea and ribbon return after the finale")
		_state.marks["瑷伦留在了冰里"] = 1
		WorldStoryPresence.stage(_session, _map)
		_session.record_journal()
		_check(not MapPlaces.npc_at(_session, ELON).exists_in_map and StoryQuestLog.is_done(_state, _quest) and _state.marks.has(SILK), "the ice ends tea but keeps the finished lesson")


func _step(expected: StringName) -> bool:
	_session.record_journal()
	var step: StoryQuestDefinition.Step = StoryQuestLog.current_step(_state, _quest)
	return StoryQuestLog.is_active(_state, _quest) and step != null and step.step_id == expected


func _looks(outfit: String, with_maid: bool) -> bool:
	var npc: NpcRuntimeState = MapPlaces.npc_at(_session, ELON)
	var maid: NpcRuntimeState = MapPlaces.npc_at(_session, MAID)
	return (
		npc != null and npc.exists_in_map and npc.world_location().zone_id == ROOM
		and PersonPortraits.npc_id(npc, _session) == outfit
		and PersonPortraits.full(outfit) != null and PersonPortraits.bust(outfit) != null
		and maid != null and maid.exists_in_map == with_maid
	)


func _ask(topic: String = "第四鞭") -> String:
	var npc: NpcRuntimeState = MapPlaces.npc_at(_session, ELON)
	if not _check(npc != null and _map.select_npc(npc.character_id), "select 瑷伦"):
		return ""
	var lines: Array[String] = _map.ask_selected(topic)
	if _ui.dialogue_box.is_open():
		_ui.dialogue_box.close()
	return "".join(lines)


func _tea(faces: Dictionary[String, Texture2D] = {}) -> void:
	var service: ActService = _map.service(TEA) as ActService
	if not _check(service != null and service.in_reach(), "the tea table is in reach"):
		return
	service.interact()
	await _read(faces)


func _choose(prefix: String) -> bool:
	for button: Button in _ui.confirm_prompt.choice_buttons:
		if button.visible and not button.disabled and button.text.begins_with(prefix):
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
		_failures.append("第四鞭 " + message)
	return condition
