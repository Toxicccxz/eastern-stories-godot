extends RefCounted

## 《一炷香》. Test-only placement, clock and apprenticeship; use the real inquiry, burner,
## paged choices, quest log, portrait resolver and save contract from there.
const MapPlaces := preload("res://tests/support/map_places.gd")
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const ZONE: StringName = &"sanyen.back_temple"
const BURNER: StringName = &"sanyen.back_temple.incense"
const QUEST: StringName = &"region.sanyen_incense"
const DAY: String = "native.npc.xuanzhao"
const PRAYER: String = DAY + ".prayer"
const NIGHT: String = DAY + ".night"
const INVITED: String = "玄照留了一炷香"
const LISTENED: String = "第九环没响"

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestFeel.use()
	for stay: bool in [false, true]:
		var session: WorldSessionController = await _session(tree)
		await _walk(tree, session, stay)
		session.free()
		await tree.process_frame
	TestFeel.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _walk(tree: SceneTree, session: WorldSessionController, stay: bool) -> void:
	var map: WorldMapController = MapPlaces.enter(session, ZONE, &"sanyen.back_temple.corridor_entry")
	await _settle(tree)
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
	# One spot on the accessible side of the altar serves both interactions.
	_check(map.place_player(ZONE, Vector2(-152, 24)), "can stand between them")
	_set_phase(session, &"night")
	await _settle(tree)
	state.progression.combat_experience = 12000
	state.skills.set_raw_level(&"staff", 40)
	state.skills.set_raw_level(&"cloudstaff", 40)
	_ask(map, nun)
	_check(not state.marks.has(INVITED) and PersonPortraits.npc_id(nun, session) == DAY, "even a trained outsider sees the public face")
	if not stay:
		_check(map.select_npc(nun.character_id), "can select the guardian of the lamp")
		map.attack_selected()
		_check(ui.message_log.log_lines().has("佛前不动手。") and not session.combat_encounter_coordinator().has_active_encounter(), "no fight before the Buddha")
	state.family = FamilyState.new(&"family.sanyen", 27)
	state.apprenticeship.master_teacher_id = &"common.npc.bonze.master"
	state.apprenticeship.legacy_master_name = "玄智和尚"
	state.affiliation.class_id = &"bonze"
	state.affiliation.has_family_rank = true
	state.affiliation.family_title = "弟子"
	state.affiliation.entry_time_status = CharacterAffiliationState.EntryTime.RECORDED
	state.progression.combat_experience = 11999
	_ask(map, nun)
	_check(not state.marks.has(INVITED), "under age")
	state.progression.combat_experience = 12000
	state.skills.set_raw_level(&"cloudstaff", 39)
	_ask(map, nun)
	_check(not state.marks.has(INVITED), "one level short")
	state.skills.set_raw_level(&"cloudstaff", 40)
	_set_phase(session, &"noon")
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
		_check(_ask(map, nun).contains("一万二") and PersonPortraits.npc_id(nun, session) == DAY, "a lost qualification pauses the invitation")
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
	TestFeel.read_pages(ui.dialogue_box)
	await _settle(tree)
	session.record_journal()
	var option: String = "stay" if stay else "leave"
	_check(state.quests.has("%s/answer/%s" % [QUEST, option]) and state.quests.has("%s#done" % QUEST), "the right ending in the journal")
	_check(staff.performs(&"linger_cloud", state) == stay and staff.performs(&"rest_cloud", state) != stay, "only one name unlocked")
	altar.interact()
	await _settle(tree)
	TestFeel.read_pages(ui.dialogue_box)
	_check(not ui.is_asking() and PersonPortraits.npc_id(nun, session) == NIGHT, "no second choice")
	_set_phase(session, &"dawn")
	_check(PersonPortraits.npc_id(nun, session) == DAY and PersonPortraits.full(DAY) != null, "ceremonial clothes at dawn")
	_check(_ask(map, nun).contains("人前" if stay else "灯芯"), "the answer remembered")
	await _round_trip(tree, session, option)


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


func _ask(map: WorldMapController, npc: NpcRuntimeState) -> String:
	if not map.select_npc(npc.character_id):
		_check(false, "cannot select 玄照")
		return ""
	var lines: Array[String] = map.ask_selected("一炷香")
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
