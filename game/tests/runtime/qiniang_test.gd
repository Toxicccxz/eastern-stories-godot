extends RefCounted

## 师娘彩蛋 花紫会 H2 (计划 build/plans/师娘彩蛋_花紫会_计划.md §3, owner 2026-12-05; DECISIONS「七娘与
## 解缆」): 七娘, who ties 花紫会's knots — by day at the 南门广场's well, by night on her 乌篷船 on
## 翠柳湖's south shore (a map of its own off the 西南 road). To one grown, of 花紫会, 油流麻香手 at 40
## she calls out; 「结」 reads their hands (none, five, nine — her own count, not the 会's title, and
## the same on either side of the 福林大街 split); 「讨三拍」 on her boat only: three hands won by
## 讨 before half the blood is gone, six rounds at most; failed, not again until the next night;
## passed, the 船缆 by her is 「解缆」. She reads and writes no mark of the 花紫会 line.
## TEST-ONLY fixtures, each marked where used: the player's family, skills, experience and kee,
## the ambience source, where the player stands, the call started as an arrival starts it.

const MapPlaces := preload("res://tests/support/map_places.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const QINIANG: StringName = &"native.npc.qiniang"
const SPICY: StringName = &"spicyclaw"
const QUEST: StringName = &"region.lake_boat"
const MOORING: StringName = &"choyin.wupeng_boat.mooring"
const WELL: StringName = &"choyin.s_street1"
const BOAT: StringName = &"choyin.wupeng_boat"
const SEEN: String = "七娘看过你"
const ASKED: String = "七娘要讨三手"
const PASSED: String = "七娘点了头"
const FAILED: String = "今夜没讨满"
const TAUGHT: String = "学了解缆"
## The marks her record may read or write: her own, none of the 花紫会 line's (H3's night on the lake too).
const HERS: Array[String] = [SEEN, ASKED, PASSED, FAILED, TAUGHT, "七娘约了湖心", "学了系缆", "湖心留下了", "湖心告辞了"]

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var manual_before: bool = BattlePace.manual_turns
	_test_data()
	var session: WorldSessionController = await _session(tree)
	await _test_line(tree, session)
	BattlePace.manual_turns = manual_before
	session.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures.duplicate()}


func _test_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var welcome: JournalEntryDefinition = catalog.conditions().get("huazi.qiniang_welcome")
	_check(welcome != null and welcome.when == JournalEntryDefinition.When.ALL and welcome.parts.size() == 3, "huazi.qiniang_welcome: three things asked")
	_check(welcome.parts[1].when == JournalEntryDefinition.When.FAMILY and welcome.parts[2].when == JournalEntryDefinition.When.SKILL_AT_LEAST and welcome.parts[2].key == "spicyclaw" and welcome.parts[2].amount == 40, "grown, of 花紫会, 油流麻香手 at 40")
	var qiniang: NpcDefinition = catalog.npc(QINIANG)
	_check(qiniang != null and qiniang.display_name == "七娘" and qiniang.hooks().always_kept and qiniang.beats == 2, "七娘, kept, two hands")
	var day: NpcSpawnDefinition = catalog.spawn(&"native.s_street1.qiniang")
	var night: NpcSpawnDefinition = catalog.spawn(&"native.wupeng_boat.qiniang")
	_check(day != null and day.map_id == &"choyin.town" and day.zone_id == WELL and night != null and night.map_id == &"choyin.wupeng" and night.zone_id == BOAT, "by the well by day, on her boat by night")
	var style: CombatStyle = catalog.combat_styles().style_of(qiniang)
	_check(style != null and style.style_id == &"picks_heavy" and not style.specials and style.tag_weights.get(CombatMoveTags.HEAVY, 0) > style.tag_weights.get(CombatMoveTags.QUICK, 0) and style.tag_weights.get(CombatMoveTags.GUARD, -1) == 0, "she picks heavy moves and never guards")
	# Her record reads and writes only her own marks: nothing of the 花紫会 line (认了二十三个结 / 认了管事的陆得财 / 散了).
	var record: Dictionary = {}
	for npc: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/native/npcs.json"))["npcs"]:
		if npc.get("id") == String(QINIANG):
			record = npc
	var named: Array[String] = []
	_marks_in(record, named)
	_check(not named.is_empty() and named.all(func(mark: String) -> bool: return HERS.has(mark)), "her marks are her own: %s" % [named])
	# The trial.
	var guide: FamilyDefinition.SchoolGuide = catalog.guide_of_npc(QINIANG)
	_check(guide != null and catalog.family(&"family.huazi").guides.has(guide) and guide.skill_id == SPICY and guide.when != null and catalog.guide_for(SPICY) != guide, "her trial: 花紫会's second guide, behind her mark; 瓢儿张 still the school's own")
	_check(guide.has_goal() and guide.goal_earned == 3 and guide.goal_rounds == 6 and guide.kee_floor_percent == 50 and guide.lesson_rounds(3) == 6, "three hands by 讨, six rounds at most, before half the blood")
	_check(guide.pass_mark == PASSED and guide.fail_mark == FAILED and guide.retry_at == &"dawn" and catalog.marks_lapsing().get(FAILED, &"") == &"dawn", "passed 「%s」; failed 「%s」, gone at dawn" % [PASSED, FAILED])
	_check(guide.at_zone == BOAT and not guide.refuse_elsewhere.is_empty() and not guide.refuse_again.is_empty() and guide.row == "讨三拍", "on her boat only; a line for elsewhere and for tonight again")
	_check(guide.done_mark.is_empty(), "no done mark: pass and fail say what happened")
	var state := CharacterState.new()
	_check(guide.row_hint.contains("六回合") and guide.row_hint.contains("不能掉到一半") and guide.rounds[2].contains("讨到手就算"), "her terms: six rounds, over half the blood remaining, a hand won counts at once")
	state.vitality = CharacterResourceState.new(100, 200, 200)
	_check(CombatEncounterCoordinator.lesson_kee_spent(guide, state), "exactly half the blood fails")
	state.vitality = CharacterResourceState.new(101, 200, 200)
	_check(not CombatEncounterCoordinator.lesson_kee_spent(guide, state), "one point above half is enough")
	_check(not guide.offered_to(state), "not offered before she asked")
	state.marks[ASKED] = 1 # TEST-ONLY
	_check(guide.offered_to(state), "offered once she asked")
	for said: String in [guide.accept, guide.earned, guide.not_earned, guide.player_earned, guide.refuse_hurt, guide.refuse_elsewhere, guide.refuse_again] + guide.rounds + guide.teach:
		_check(not said.contains("一手") and not said.contains("两手") and not said.contains("骨架") and not said.contains("标签"), "no system word: " + said)
	# 「解缆」.
	var skill: SkillDefinition = catalog.skill(SPICY)
	var learned := CharacterState.new()
	_check(skill.perform_functions.has(&"untie") and not skill.performs(&"untie", learned), "油流麻香手 lists 「解缆」; not without her mark")
	learned.marks[TAUGHT] = 1 # TEST-ONLY
	_check(skill.performs(&"untie", learned) and skill.perform_number(&"untie", "force") == 15 and catalog.pacing().beat_rules().cost_of_action(&"perform/untie") == 1, "taught: 「解缆」, 15 force, one hand")
	# The line and the way there.
	var quest: StoryQuestDefinition = catalog.story_quest(QUEST)
	_check(quest != null and quest.line == StoryQuestDefinition.LINE_REGION, "湖南岸的乌篷船: a 地区 line")
	var ids: Array = [] if quest == null else quest.steps.map(func(step: StoryQuestDefinition.Step) -> StringName: return step.step_id)
	_check(ids == [&"ask", &"trial", &"learn"], "ask, trial, learn: %s" % [ids])
	var south: PortalDefinition = catalog.portal(&"choyin.sw_road1.south")
	var north: PortalDefinition = catalog.portal(&"choyin.south_shore.north")
	_check(south != null and north != null and south.source_zone_id == &"choyin.sw_road1" and north.source_zone_id == &"choyin.south_shore", "the 西南 road's way south to the shore, and back")


func _test_line(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var catalog: ContentCatalog = GameContent.catalog()
	if [&"night", &"midnight"].has(session.day_phase_id()):
		session.wait_until_phase([&"morning"])
	var town: WorldMapController = MapPlaces.enter(session, &"choyin.sw_road1", &"choyin.sw_road1.shore_return")
	await _settle(tree)
	_check(town != null, "in 乔阴, on the 西南 road")
	if town == null:
		return
	var qiniang: NpcRuntimeState = _first(session, WELL, QINIANG)
	_check(qiniang != null, "by day she sits at the well")
	if qiniang == null:
		return
	_check(await MapPlaces.drive_to_zone(tree, town, WELL), "to the well")
	await _greet(tree, town, qiniang)
	_check(not state.marks.has(SEEN), "a new character: she does not look up")
	_check(_said(_ask(town, qiniang, "结"), "我打络子的") and not state.marks.has(ASKED), "「结」 to a stranger: she sells knots")
	# One thing short at a time: nobody called.
	StoryFixtures.huazi_joined(session)
	state.progression.combat_experience = 12000 # TEST-ONLY: grown
	state.skills.set_raw_level(SPICY, 39) # TEST-ONLY
	state.skills.set_raw_level(&"unarmed", 40) # TEST-ONLY: fighting with it, bare-handed
	state.skills.map_skill(&"unarmed", SPICY)
	var held: EquippedWeaponRef = state.equipment.primary_weapon()
	if held != null:
		state.equipment.unwield(held.instance_id)
	await _greet(tree, town, qiniang)
	_check(not state.marks.has(SEEN), "油流麻香手 at 39: nothing")
	state.skills.set_raw_level(SPICY, 40) # TEST-ONLY
	state.progression.combat_experience = 11999 # TEST-ONLY
	await _greet(tree, town, qiniang)
	_check(not state.marks.has(SEEN), "a point short of grown: nothing")
	state.progression.combat_experience = 12000 # TEST-ONLY
	var family: FamilyState = state.family
	state.family = FamilyState.new() # TEST-ONLY: of no family
	await _greet(tree, town, qiniang)
	_check(not state.marks.has(SEEN), "not of 花紫会: nothing")
	state.family = family
	await _greet(tree, town, qiniang)
	_check(state.marks.get(SEEN, 0) == 1 and _said(_recent(ui, 12), "让我看看你的结"), "all three: she calls them over")
	session.record_journal()
	_check(StoryQuestLog.current_step(state, catalog.story_quest(QUEST)).step_id == &"ask", "the line begins: ask her")
	# 「结」: her own count by the hands she sees.
	_check(_said(_ask(town, qiniang, "结"), "我一个也不给") and state.marks.get(ASKED, 0) == 1, "few hands: no knot from her; she asks them to the boat")
	_check(_said(_ask(town, qiniang, "结"), "夜里，湖南岸，乌篷船"), "asked again: tonight, the boat")
	state.marks.erase(ASKED) # TEST-ONLY: asked anew
	state.progression.combat_experience = 50000 # TEST-ONLY
	_check(_said(_ask(town, qiniang, "结"), "我给五个"), "five knots' hands")
	state.marks.erase(ASKED) # TEST-ONLY
	state.progression.combat_experience = 200000 # TEST-ONLY
	var nine: Array[String] = _ask(town, qiniang, "结")
	_check(_said(nine, "我给九个"), "nine knots' hands")
	# Either side of the 福林大街 split: the same words.
	for knots: bool in [true, false]:
		state.marks.erase(ASKED) # TEST-ONLY
		StoryFixtures.huazi_letter(session)
		StoryFixtures.huazi_found(session)
		StoryFixtures.huazi_rescued(session)
		StoryFixtures.huazi_settled(session, knots)
		_check(_ask(town, qiniang, "结") == nine, "after 「%s」: the same answer" % ("认了二十三个结" if knots else "认了管事的陆得财"))
		for mark: String in ["认了二十三个结", "花紫会的票随了真龙头", "认了管事的陆得财", "花紫会的票随了陆得财"]:
			state.marks.erase(mark) # TEST-ONLY: the other side next
	session.record_journal()
	_check(StoryQuestLog.current_step(state, catalog.story_quest(QUEST)).step_id == &"trial", "next: the three hands")
	# At the well she will not.
	var guide: FamilyDefinition.SchoolGuide = catalog.guide_of_npc(QINIANG)
	await _stand_by(tree, town, session.player_runtime(), qiniang)
	ui.refresh_exploration()
	_check(ui.nearby.actions_of(qiniang.short_name()).has("请教打法") and not ui.nearby.actions_of(qiniang.short_name()).has("讨三拍"), "at the well her 讨三手 is greyed (%s)" % [ui.nearby.actions_of(qiniang.short_name())])
	_check(town.select_npc(qiniang.character_id) and town.selection.selected_guide() == guide and town.selection.lesson_refusal(qiniang, guide) == guide.refuse_elsewhere, "at the well: 「%s」" % guide.refuse_elsewhere)
	# Night: off to the boat.
	_check(session.wait_until_phase([&"night"]), "night")
	await _settle(tree)
	_check(_first(session, WELL, QINIANG) == null, "by night the well is empty")
	_check(await MapPlaces.drive_to_zone(tree, town, &"choyin.sw_road1") and await MapPlaces.take_passage(tree, town, &"choyin.sw_road1.south"), "south off the 西南 road")
	await MapPlaces.until_built(tree, session)
	var boat: WorldMapController = session.active_map() as WorldMapController
	_check(boat != null and boat.map_id() == &"choyin.wupeng" and session.player_runtime().world_location().zone_id == &"choyin.south_shore", "on the south shore")
	if boat == null or boat.map_id() != &"choyin.wupeng":
		return
	qiniang = _first(session, BOAT, QINIANG)
	_check(qiniang != null, "she is on her boat")
	if qiniang == null:
		return
	await _moor(tree, boat)
	_check(not state.marks.has(TAUGHT), "the 船缆 before the trial: nothing taught")
	await _stand_by(tree, boat, session.player_runtime(), qiniang)
	# TEST-ONLY: replay the arrival as a disciple who reached the boat before meeting her at the well.
	state.marks.erase(SEEN)
	state.marks.erase(ASKED)
	await _greet(tree, boat, qiniang)
	_check(not state.marks.has(SEEN) and _said(_ask(boat, qiniang, "结"), "我打络子的") and not state.marks.has(ASKED), "no invitation to the well or to the boat when already aboard")
	state.marks[SEEN] = 1
	state.marks[ASKED] = 1
	_check(boat.select_npc(qiniang.character_id) and boat.selection.selected_guide() == guide, "her trial, on the boat")
	ui.refresh_exploration()
	_check(ui.nearby.actions_of(qiniang.short_name()).has("讨三拍"), "her row on the boat: 讨三手 (%s)" % [ui.nearby.actions_of(qiniang.short_name())])
	state.vitality = CharacterResourceState.new(100, 200, 200) # TEST-ONLY: hurt
	_check(boat.selection.lesson_refusal(qiniang, guide) == guide.refuse_hurt, "hurt: she waits")
	# Failed: a thin body loses half its blood before three hands.
	state.vitality = CharacterResourceState.new(120, 120, 120) # TEST-ONLY
	_check(boat.selection.lesson_refusal(qiniang, guide).is_empty(), "whole: she takes them on")
	var outcome: Array = await _trial(tree, session, boat)
	_check(outcome[0] and state.marks.get(FAILED, 0) == 1 and not state.marks.has(PASSED), "a thin body: failed tonight (%d steps, kee %d/%d)" % [outcome[1], state.vitality.current, state.vitality.maximum])
	_check(state.vitality.current > 0 and session.player_runtime().life_status == CharacterRuntimeLifeStatus.Value.ACTIVE, "failed, still standing: no wound, no fall (kee %d, life %d)" % [state.vitality.current, session.player_runtime().life_status])
	_check(_said(_recent(ui, 20), guide.earned.left(6)), "her line for the blood spent: %s" % [_recent(ui, 6)])
	state.vitality = CharacterResourceState.new(120, 120, 120) # TEST-ONLY: whole again
	_check(boat.selection.lesson_refusal(qiniang, guide) == guide.refuse_again, "tonight again: 「%s」" % guide.refuse_again)
	_check(session.wait_until_phase([&"dawn"]) and not state.marks.has(FAILED), "dawn: the night's failure gone")
	await _settle(tree)
	_check(_first(session, BOAT, QINIANG) == null, "by day the boat is empty")
	# The next night, a body that can take it.
	_check(session.wait_until_phase([&"night"]), "the next night")
	await _settle(tree)
	qiniang = _first(session, BOAT, QINIANG)
	_check(qiniang != null, "she is back on her boat")
	if qiniang == null:
		return
	await _stand_by(tree, boat, session.player_runtime(), qiniang)
	state.vitality = CharacterResourceState.new(3000, 3000, 3000) # TEST-ONLY
	outcome = await _trial(tree, session, boat)
	_check(outcome[0] and state.marks.get(PASSED, 0) == 1 and not state.marks.has(FAILED), "three hands begged before half the blood: passed (%d steps, kee %d/%d)" % [outcome[1], state.vitality.current, state.vitality.maximum])
	_check(_said(_recent(ui, 20), "讨满了"), "her nod said: %s" % [_recent(ui, 6)])
	_check(CombatInsights.lesson_verdict(state, SPICY) == 0, "瓢儿张's lesson not written by hers")
	session.record_journal()
	_check(StoryQuestLog.current_step(state, catalog.story_quest(QUEST)).step_id == &"learn", "next: the 船缆")
	# The 船缆 without her (dawn): her knot, not theirs to touch.
	_check(session.wait_until_phase([&"dawn"]), "dawn")
	await _settle(tree)
	await _moor(tree, boat)
	_check(not state.marks.has(TAUGHT) and _said(_recent(ui, 8), "她不在"), "she is away: the 缆 stays tied")
	# The night after, by her: 「解缆」.
	_check(session.wait_until_phase([&"night"]), "night again")
	await _settle(tree)
	_check(_first(session, BOAT, QINIANG) != null, "she is back")
	await _moor(tree, boat)
	_check(state.marks.get(TAUGHT, 0) == 1 and catalog.skill(SPICY).performs(&"untie", state), "by her, the 缆 untied: 「解缆」 theirs: %s" % [_recent(ui, 10)])
	qiniang = _first(session, BOAT, QINIANG)
	_check(_said(_ask(boat, qiniang, "结"), "解得开的结"), "「结」 now: a knot that can be untied")
	session.record_journal()
	_check(state.quests.has("%s#done" % QUEST), "the line is done")
	_check(session.wait_until_phase([&"dawn"]) and state.marks.get(PASSED, 0) == 1, "her nod does not lapse")


## Her trial run out (自动): [over, steps].
func _trial(tree: SceneTree, session: WorldSessionController, map: WorldMapController) -> Array:
	var qiniang: NpcRuntimeState = _first(session, BOAT, QINIANG)
	_check(qiniang != null and map.select_npc(qiniang.character_id), "七娘 chosen")
	BattlePace.manual_turns = false
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	var started: CombatSliceInitiationResult = map.selection.lesson_selected()
	var began: bool = started.outcome == CombatSliceInitiationResult.Outcome.COMPLETED and coordinator.has_active_encounter()
	_check(began, "the trial began")
	var steps: int = 0
	while coordinator.has_active_encounter() and steps < 40:
		coordinator.advance_scheduler(1.0)
		steps += 1
	await _settle(tree)
	BattlePace.manual_turns = true
	map.hud().dismiss_current_panel()
	await _settle(tree)
	return [began and not coordinator.has_active_encounter(), steps]


## The 船缆 used (TEST-ONLY: the player set at it).
func _moor(tree: SceneTree, map: WorldMapController) -> void:
	var act: ActService = map.service(MOORING) as ActService
	_check(act != null and map.place_player(BOAT, MapPlaces.service_spot(map, MOORING)), "TEST-ONLY: at the 船缆")
	await _settle(tree)
	if act != null:
		act.interact()
	await _settle(tree)
	_close_box(map.hud())


## Her call as an arrival in her place starts it (TEST-ONLY), its beat let run.
func _greet(tree: SceneTree, map: WorldMapController, npc: NpcRuntimeState) -> void:
	map.npc_life._start_own_calls(npc) # TEST-ONLY
	for seconds: float in [0.0, 1.0, 1.0, 1.0]:
		map.npc_life._advance_ambience(seconds) # TEST-ONLY
	await _settle(tree)
	_close_box(map.hud())


## Every mark named under a key with "mark" in it, anywhere in `node`.
func _marks_in(node: Variant, into: Array[String]) -> void:
	if node is Dictionary:
		for key: Variant in node:
			var value: Variant = node[key]
			if str(key).contains("mark"):
				if value is String:
					into.append(value)
				elif value is Array:
					for mark: Variant in value:
						if mark is String:
							into.append(mark)
			_marks_in(value, into)
	elif node is Array:
		for value: Variant in node:
			_marks_in(value, into)


## The player stands beside `npc` (as a visitor walks up to them).
func _stand_by(tree: SceneTree, map: WorldMapController, player: WorldPlayerRuntimeState, npc: NpcRuntimeState) -> void:
	var body: Node2D = map.runtime_body_for_character(npc.character_id)
	var placed: bool = body != null
	if placed:
		placed = false
		for offset: Vector2 in [Vector2(0, 40), Vector2(40, 0), Vector2(-40, 0), Vector2(0, -40), Vector2(32, 32), Vector2(-32, 32)]:
			if map.place_player(npc.world_location().zone_id, body.global_position + offset):
				placed = true
				break
	_check(placed, "standing beside %s" % npc.definition().display_name)
	await tree.physics_frame
	await tree.process_frame
	player.set_world_location(map.location_for_zone(npc.world_location().zone_id))


## The dialogue box read to its end and shut (the scene's lines).
func _close_box(ui: SharedGameplayUI) -> void:
	for page: int in 40:
		if not ui.dialogue_box.is_open():
			return
		ui.dialogue_box.finish_typing()
		if not ui.dialogue_box.advance():
			ui.dialogue_box.close()


func _ask(map: WorldMapController, npc: NpcRuntimeState, topic: String) -> Array[String]:
	if map == null or npc == null or not map.select_npc(npc.character_id):
		return []
	var lines: Array[String] = map.ask_selected(topic)
	var ui: SharedGameplayUI = map.hud()
	if ui != null and ui.dialogue_box.is_open():
		ui.dialogue_box.close()
	return lines


func _recent(ui: SharedGameplayUI, count: int = 8) -> Array[String]:
	var lines: Array[String] = ui.log_lines()
	return lines.slice(maxi(0, lines.size() - count))


func _said(lines: Array, part: String) -> bool:
	return lines.any(func(line: String) -> bool: return line.contains(part))


func _first(session: WorldSessionController, zone_id: StringName, definition_id: StringName) -> NpcRuntimeState:
	var map: WorldMapController = session.world_map_of(MapPlaces.map_of(zone_id))
	if map == null:
		return null
	for npc: NpcRuntimeState in map.resident_npcs():
		if npc.exists_in_map and npc.world_location().zone_id == zone_id and NpcDefinition.unnamed_id(npc.definition().definition_id) == definition_id:
			return npc
	return null


func _session(tree: SceneTree) -> WorldSessionController:
	var session: WorldSessionController = (load("res://scenes/world/oldpine/oldpine_world_session.tscn") as PackedScene).instantiate()
	session.configure_source_entry("乌篷船", CharacterState.GENDER_FEMALE)
	session.deterministic_combat_seed = true
	session.deterministic_npc_seed = true
	session.deterministic_world_interaction_seed = true
	tree.root.add_child(session)
	for frame: int in 4:
		await tree.process_frame
	session.set_process(false)
	session.configure_npc_ambience_random_source(SouthRoad.Still.new()) # TEST-ONLY: nobody chats or wanders
	return session


func _settle(tree: SceneTree) -> void:
	for frame: int in 4:
		await tree.physics_frame
	await tree.process_frame


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append("qiniang: " + message)
