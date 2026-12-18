extends RefCounted

## 《一炷香》. Test-only placement, clock and apprenticeship; use the real inquiry, burner,
## paged choices, quest log, portrait resolver and save contract from there.
const MapPlaces := preload("res://tests/support/map_places.gd")
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const ZONE: StringName = &"sanyen.back_temple"
const HALL: StringName = &"sanyen.temple"
const MASTER_POINT: StringName = &"sanyen.temple.master.1"
const MASTER: StringName = &"common.npc.bonze.master"
const BURNER: StringName = &"sanyen.back_temple.incense"
const QUEST: StringName = &"region.sanyen_incense"
const DAY: String = "native.npc.xuanzhao"
const PRAYER: String = DAY + ".prayer"
const NIGHT: String = DAY + ".night"
const SENT: String = "玄照让你问守灯"
const LAMPS: String = "玄智说了七盏灯"
const SHELTERED: String = "替玄照挡了风"
const INVITED: String = "玄照留了一炷香"
const LISTENED: String = "第九环没响"
const GIVEN: String = "玄照赠了青玉数珠"
const BEAD: StringName = &"native:sanyen/jade_bead"

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	TestFeel.use()
	for stay: bool in [false, true]:
		var session: WorldSessionController = await _session(tree)
		await _walk(tree, session, stay)
		session.free()
		await tree.process_frame
	TestFeel.restore()
	TestDay.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _walk(tree: SceneTree, session: WorldSessionController, stay: bool) -> void:
	if not await _at_altar(tree, session):
		return
	var map: WorldMapController = session.active_map() as WorldMapController
	var nun: NpcRuntimeState = MapPlaces.npc_at(session, &"sanyen.back_temple.xuanzhao.1")
	var altar: ActService = map.service(BURNER) as ActService
	_check(nun != null and altar != null, "both in the rear hall")
	if nun == null or altar == null:
		return
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var catalog: ContentCatalog = GameContent.catalog()
	var quest: StoryQuestDefinition = catalog.story_quest(QUEST)
	var staff: SkillDefinition = catalog.skill(&"cloudstaff")
	_set_phase(session, &"night")
	await _settle(tree)
	state.progression.combat_experience = 12000
	state.skills.set_raw_level(&"staff", 40)
	state.skills.set_raw_level(&"cloudstaff", 40)
	_ask(map, nun)
	_ask(map, nun, "流云杖法")
	_check(not state.marks.has(SENT) and not state.marks.has(INVITED) and PersonPortraits.npc_id(nun, session) == DAY, "even a trained outsider sees the public face")
	if not stay:
		_check(map.select_npc(nun.character_id), "can select the guardian of the lamp")
		map.attack_selected()
		_check(ui.message_log.log_lines().has("佛前不动手。") and not session.combat_encounter_coordinator().has_active_encounter(), "no fight before the Buddha")
	state.family = FamilyState.new(&"family.sanyen", 27)
	state.apprenticeship.master_teacher_id = MASTER
	state.apprenticeship.legacy_master_name = "玄智和尚"
	state.affiliation.class_id = &"bonze"
	state.affiliation.has_family_rank = true
	state.affiliation.family_title = "弟子"
	state.affiliation.entry_time_status = CharacterAffiliationState.EntryTime.RECORDED
	state.progression.combat_experience = 11999
	_ask(map, nun)
	_ask(map, nun, "流云杖法")
	_check(not state.marks.has(SENT) and not state.marks.has(INVITED), "under age")
	state.progression.combat_experience = 12000
	state.skills.set_raw_level(&"cloudstaff", 39)
	_ask(map, nun)
	_ask(map, nun, "流云杖法")
	_check(not state.marks.has(SENT) and not state.marks.has(INVITED), "one level short")
	state.skills.set_raw_level(&"cloudstaff", 40)
	_set_phase(session, &"noon")
	_check(_ask(map, nun).is_empty() and not map.ask_topics_selected().has("一炷香") and map.ask_topics_selected().has("流云杖法"), "even a qualified disciple cannot ask for the incense first")
	session.record_journal()
	_check(not state.marks.has(SENT) and not state.marks.has(INVITED) and not StoryQuestLog.is_started(state, quest), "no shortcut into the quest")
	_ask(map, nun, "流云杖法")
	session.record_journal()
	_check(state.marks.has(SENT) and StoryQuestLog.is_started(state, quest) and not map.ask_topics_selected().has("一炷香"), "the staff starts the quest but the invitation is still hidden")
	_check(StoryQuestLog.current_step(state, quest).step_id == &"lamp", "the journal sends the player to 玄智")
	var hall: WorldMapController = MapPlaces.enter(session, HALL, &"sanyen.temple.corridor_entry")
	await _settle(tree)
	var master: NpcRuntimeState = MapPlaces.npc_at(session, MASTER_POINT)
	_check(hall != null and master != null and NpcDefinition.unnamed_id(master.definition().definition_id) == MASTER, "玄智 in the main hall")
	if hall == null or master == null:
		return
	_check(_ask(hall, master, "守灯").contains("七回") and state.marks.has(LAMPS) and not state.marks.has(INVITED), "玄智 tells of the seven lamps")
	session.record_journal()
	_check(StoryQuestLog.current_step(state, quest).step_id == &"wind", "back to the burner")
	if not await _at_altar(tree, session):
		return
	_check(_ask(map, nun).is_empty() and not state.marks.has(INVITED), "knowing the story still does not earn the incense")
	for choice: String in ["合上殿门", "退到廊下"]:
		altar.interact()
		await _settle(tree)
		TestFeel.read_pages(ui.dialogue_box)
		if not _choose(ui, choice):
			return
		await _settle(tree)
		TestFeel.read_pages(ui.dialogue_box)
		await _settle(tree)
		_check(state.marks.has(SHELTERED) == (choice == "退到廊下") and not state.marks.has(INVITED), "shelter the lamp: " + choice)
		session.record_journal()
		_check(StoryQuestLog.current_step(state, quest).step_id == (&"invite" if choice == "退到廊下" else &"wind"), "the journal follows the choice: " + choice)
	_check(map.select_npc(nun.character_id) and map.ask_topics_selected().has("一炷香"), "she offers the topic once the wind is blocked")
	_ask(map, nun)
	session.record_journal()
	_check(state.marks.has(INVITED) and PersonPortraits.npc_id(nun, session) == DAY, "invited in daylight")
	if not state.marks.has(INVITED):
		return
	_check(StoryQuestLog.current_step(state, quest).step_id == &"listen", "journal points to the burner")
	altar.interact()
	await _settle(tree)
	_check(ui.is_asking() and ui.confirm_prompt.message.text.contains("等到入夜"), "ask before advancing the clock")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	_check(session.day_phase_id() == &"night" and PersonPortraits.npc_id(nun, session) == PRAYER, "night prayer")
	if not stay:
		state.progression.combat_experience = 11999
		_check(_ask(map, nun).contains("年满十八") and PersonPortraits.npc_id(nun, session) == DAY, "a lost qualification pauses the invitation")
		altar.interact()
		await _settle(tree)
		TestFeel.read_pages(ui.dialogue_box)
		_check(not ui.is_asking() and state.marks.has(INVITED), "no trial or lost progress below the threshold")
		state.progression.combat_experience = 12000
		_check(PersonPortraits.npc_id(nun, session) == PRAYER, "can resume with no new invitation")
	_check(PersonPortraits.full(PRAYER) != null and PersonPortraits.bust(PRAYER) != null, "kneeling pictures")
	altar.interact()
	await _settle(tree)
	_check(ui.dialogue_box.bust_texture(false) == PersonPortraits.bust(PRAYER), "the reading face on the page")
	TestFeel.read_pages(ui.dialogue_box)
	if not _choose(ui, "攥紧"):
		return
	await _settle(tree)
	TestFeel.read_pages(ui.dialogue_box)
	await _settle(tree)
	_check(not state.marks.has(LISTENED) and not staff.performs(&"rest_cloud", state), "wrong answer is retryable and teaches nothing")
	altar.interact()
	await _settle(tree)
	TestFeel.read_pages(ui.dialogue_box)
	if not _choose(ui, "松指"):
		return
	await _settle(tree)
	_check(ui.dialogue_box.bust_texture(false) == PersonPortraits.bust(NIGHT), "she stands as the last ring falls silent")
	TestFeel.read_pages(ui.dialogue_box)
	await _settle(tree)
	session.record_journal()
	_check(state.marks.has(LISTENED) and StoryQuestLog.current_step(state, quest).step_id == &"answer", "half a stick left")
	_check(PersonPortraits.npc_id(nun, session) == NIGHT and PersonPortraits.full(NIGHT) != null, "standing by the altar")
	altar.interact()
	await _settle(tree)
	TestFeel.read_pages(ui.dialogue_box)
	ui.confirm_prompt.cancel_button.pressed.emit()
	await _settle(tree)
	_check(not staff.performs(&"rest_cloud", state) and not staff.performs(&"linger_cloud", state), "cancelling leaves the answer open")
	if not stay:
		await _round_trip(tree, session, "between the two halves")
	_set_phase(session, &"midnight")
	altar.interact()
	await _settle(tree)
	TestFeel.read_pages(ui.dialogue_box)
	if not _choose(ui, "轻唤" if stay else "合掌"):
		return
	await _settle(tree)
	_check(ui.is_asking() and ui.confirm_prompt.message.text.contains("同效"), "confirm without a power incentive")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	var faces: Dictionary[String, Texture2D] = {}
	var pages: Array[String] = TestFeel.read_pages(ui.dialogue_box, faces)
	var teacher: Texture2D = PersonPortraits.bust(String(MASTER))
	_check(teacher != null and pages.any(func(line: String) -> bool: return line.contains("师姐") and faces.get(line) == teacher), "玄智 calls to his elder sister in the same dialogue")
	var reply: String = "师弟，你若要问戒，问我。" if stay else "师弟。那七回，我都知道。"
	_check(PersonPortraits.bust(DAY) != null and faces.get(reply) == PersonPortraits.bust(DAY), "玄照 answers in her robes")
	_check(PersonPortraits.bust(NIGHT) != null and faces.values().has(PersonPortraits.bust(NIGHT)), "the lesson at night is in the same dialogue")
	_check(pages.has("在。") == stay, "the private answer is heard only behind the bolted door")
	_check(pages.has("先把你师伯的手放开。") == stay and pages.has("这一收，为师也得向你讨教。") != stay, "only the chosen morning is told")
	await _settle(tree)
	_check(session.day_phase_id() == &"dawn" and session.player_runtime().world_location().zone_id == ZONE, "the night passes in the rear hall")
	_check(master.exists_in_map and master.world_location().zone_id == HALL and hall.resident_npcs().has(master), "玄智 is back at his post")
	session.record_journal()
	var option: String = "stay" if stay else "leave"
	_check(state.quests.has("%s/answer/%s" % [QUEST, option]) and state.quests.has("%s#done" % QUEST), "the right ending in the journal")
	_check(staff.performs(&"linger_cloud", state) == stay and staff.performs(&"rest_cloud", state) != stay, "only one name unlocked")
	_check(PersonPortraits.npc_id(nun, session) == DAY and PersonPortraits.full(DAY) != null, "ceremonial clothes at dawn")
	_check(_ask(map, nun).contains("人前" if stay else "灯芯"), "the answer remembered")
	altar.interact()
	await _settle(tree)
	TestFeel.read_pages(ui.dialogue_box)
	if stay:
		_check(ui.is_asking() and ui.confirm_prompt.message.text.contains("等到入夜"), "ask before waiting for the second night")
		ui.confirm_prompt.cancel_button.pressed.emit()
		await _settle(tree)
	_check(not ui.is_asking() and not state.marks.has(GIVEN) and _beads(session) == 0, "no second choice or gift at dawn")
	if stay:
		state.progression.combat_experience = 11999
		_check(_ask(map, nun).contains("年满十八"), "an unfinished second visit still explains the gate")
		ui.message_log.clear()
		altar.interact()
		await _settle(tree)
		_check("".join(ui.message_log.log_lines()).contains("年满十八") and _beads(session) == 0, "the burner explains it too")
		state.progression.combat_experience = 12000
	await _round_trip(tree, session, option)
	for visit: int in 2:
		_check(MapPlaces.enter(session, HALL, &"sanyen.temple.corridor_entry") == hall, "return to the main hall")
		await _settle(tree)
		_check(_ask(hall, master, "守灯").contains("妄语" if stay else "你比为师强"), "玄智 remembers in the main hall")
		_set_phase(session, &"night")
		if not await _at_altar(tree, session):
			return
		_check(PersonPortraits.npc_id(nun, session) == (NIGHT if stay else DAY), "her appearance on a later night: " + option)
		altar.interact()
		await _settle(tree)
		var visit_pages: Array[String] = TestFeel.read_pages(ui.dialogue_box)
		await _settle(tree)
		_check(visit_pages.has("在。") == (stay and visit == 0), "her answer at the open door comes only once")
		_check(not ui.is_asking() and state.marks.has(GIVEN) == stay and _beads(session) == int(stay), "%s, night visit %d: one bead only for the one who stayed" % [option, visit + 1])
		_set_phase(session, &"dawn")
	if stay:
		_check(_ask(map, nun).contains("字得藏好"), "she remembers the gift")
		await _round_trip(tree, session, "with the jade bead")


func _at_altar(tree: SceneTree, session: WorldSessionController) -> bool:
	var map: WorldMapController = MapPlaces.enter(session, ZONE, &"sanyen.back_temple.corridor_entry")
	await _settle(tree)
	# One spot on the accessible side of the altar serves both interactions.
	var placed: bool = map != null and map.place_player(ZONE, Vector2(-152, 24))
	_check(placed, "can stand between 玄照 and the burner")
	await _settle(tree)
	return placed


func _beads(session: WorldSessionController) -> int:
	var holder := ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, session.player_runtime().character_id)
	var count: int = 0
	for item_id: StringName in session.inventory_state().direct_children(holder):
		var item: ItemInstance = session.item_instance_index().resolve(item_id)
		if item != null and item.item_definition_id == BEAD:
			count += 1
	return count


func _round_trip(tree: SceneTree, session: WorldSessionController, label: String) -> void:
	var walker := Work.new()
	await walker.round_trip(tree, session, Work.capture(session), label)
	_check(walker._failures.is_empty(), label + str(walker._failures))


func _choose(ui: SharedGameplayUI, prefix: String) -> bool:
	for button: Button in ui.confirm_prompt.choice_buttons:
		if button.visible and button.text.begins_with(prefix):
			button.pressed.emit()
			return true
	_check(false, "missing choice " + prefix)
	return false


func _ask(map: WorldMapController, npc: NpcRuntimeState, topic: String = "一炷香") -> String:
	if not map.select_npc(npc.character_id):
		_check(false, "cannot select " + String(npc.character_id))
		return ""
	var lines: Array[String] = map.ask_selected(topic)
	if map.hud().dialogue_box.is_open():
		map.hud().dialogue_box.close()
	return "".join(lines)


func _set_phase(session: WorldSessionController, phase_id: StringName) -> void:
	var clock: DayClock = session.day_clock()
	clock.set_day_seconds(clock.day_seconds() + clock.seconds_until_phase([phase_id]) + 60)


func _session(tree: SceneTree) -> WorldSessionController:
	var session: WorldSessionController = (load("res://scenes/world/oldpine/oldpine_world_session.tscn") as PackedScene).instantiate()
	session.configure_source_entry("听杖", CharacterState.GENDER_MALE)
	session.deterministic_combat_seed = true
	session.deterministic_npc_seed = true
	session.deterministic_world_interaction_seed = true
	tree.root.add_child(session)
	await _settle(tree)
	session.set_process(false)
	session.configure_npc_ambience_random_source(SouthRoad.Still.new())
	return session


func _settle(tree: SceneTree) -> void:
	for frame: int in 4:
		await tree.physics_frame
	await tree.process_frame


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append("玄照 " + message)
