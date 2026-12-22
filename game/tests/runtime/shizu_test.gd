extends RefCounted

## 师娘彩蛋 番坊 G2 (计划 build/plans/师娘彩蛋_番坊_计划.md §4, owner 2026-12-07; DECISIONS「静与待潮」):
## 静 (早川静), 鬼笠馆's 研师, in the 研刀房 behind the 板地 day and night. To one grown, of 鬼笠馆,
## 鬼笠刀法 at 40 she looks up; at her 研石 she hones the 倭刀 早川 gave them, reads its edge and asks
## them to a 喂招 where whoever strikes first loses: within three rounds, hold the blade, wait for
## her to move first, then answer with the held hand. Failed, nothing is lost but the day (again at
## dawn); passed, by her at the 研石, 鬼笠刀法's 「待潮」. She reads and writes no mark of chapter 7.
## TEST-ONLY fixtures, each marked where used: the player's family, skills, experience and kee, the
## 倭刀 given and wielded, the ambience source, where the player stands, the call started as an
## arrival starts it.

const MapPlaces := preload("res://tests/support/map_places.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const SHIZU: StringName = &"native.npc.shizu"
const GHOST: StringName = &"ghost-hat-sword"
const FAMILY: StringName = &"family.ghost_hat_ronin"
const QUEST: StringName = &"region.whetstone_room"
const ROOM: StringName = &"fanfang.whetstone_room"
const DOJO: StringName = &"fanfang.dojo"
const STONE: StringName = &"fanfang.whetstone_room.whetstone"
const SPOT: StringName = &"fanfang.whetstone_room.shizu.1"
const KATANA: StringName = &"native:fanfang/katana"
const BOKKEN: StringName = &"native:fanfang/bokken"
const SEEN: String = "静看过你"
const ASKED: String = "静要喂招"
const PASSED: String = "静点了头"
const FAILED: String = "今天没等到"
const TAUGHT: String = "学了待潮"
## The marks her record, her 研石, her 喂招 and her line may read or write: her own, none of chapter 7's
## (G3's typhoon night too, and 早川's one line after it; typhoon_night_test).
const HERS: Array[String] = [SEEN, ASKED, PASSED, FAILED, TAUGHT, "静有话说", "答应了静", "船没来", "船屋留下了", "船屋告辞了", "学了待月", "早川说过静的话"]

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
	var welcome: JournalEntryDefinition = catalog.conditions().get("ronin.shizu_welcome")
	_check(welcome != null and welcome.when == JournalEntryDefinition.When.ALL and welcome.parts.size() == 3, "ronin.shizu_welcome: three things asked")
	_check(welcome.parts[1].when == JournalEntryDefinition.When.FAMILY and welcome.parts[2].when == JournalEntryDefinition.When.SKILL_AT_LEAST and welcome.parts[2].key == String(GHOST) and welcome.parts[2].amount == 40, "grown, of 鬼笠馆, 鬼笠刀法 at 40")
	var shizu: NpcDefinition = catalog.npc(SHIZU)
	_check(shizu != null and shizu.display_name == "静" and shizu.hooks().always_kept and shizu.beats == 2 and shizu.skill_map().get(&"sword", &"") == GHOST, "静, kept, two hands, 鬼笠刀法")
	_check(shizu.age >= 18, "an adult (%d)" % shizu.age)
	var spawn: NpcSpawnDefinition = catalog.spawn(&"native.whetstone_room.shizu")
	_check(spawn != null and spawn.map_id == &"fanfang.ronin_hall" and spawn.zone_id == ROOM, "in the 研刀房 of 鬼笠馆")
	var room: RoomDefinition = catalog.room(&"native:fanfang/whetstone_room")
	var dojo: RoomDefinition = catalog.room(&"native:fanfang/dojo")
	_check(room != null and room.exits().get("north", &"") == "native:fanfang/dojo" and dojo != null and dojo.exits().get("south", &"") == "native:fanfang/whetstone_room", "the 研刀房 behind the 板地, and back")
	var looks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/common/item_looks.json"))
	_check(catalog.item(BOKKEN) != null and JSON.stringify(looks).contains(String(BOKKEN)), "her 木刀, with its look")
	# Her record, her 研石, her 喂招, her line: only her own marks, nothing of chapter 7.
	var named: Array[String] = []
	_marks_in(_record("res://data/fanfang/npcs.json", "npcs", String(SHIZU)), named)
	_marks_in(_record("res://data/fanfang/world.json", "services", String(STONE)), named)
	_marks_in(_record("res://data/story/region_whetstone_room.json", "quests", String(QUEST)), named)
	var guide: FamilyDefinition.SchoolGuide = catalog.guide_of_npc(SHIZU)
	_marks_in(_guide_record(), named)
	_check(named.size() >= 10 and named.all(func(mark: String) -> bool: return HERS.has(mark)), "her marks are her own: %s" % [named])
	var conds: Array[String] = []
	_conds_in(_record("res://data/fanfang/npcs.json", "npcs", String(SHIZU)), conds)
	_conds_in(_record("res://data/fanfang/world.json", "services", String(STONE)), conds)
	_check(conds.all(func(cond: String) -> bool: return cond == "ronin.shizu_welcome"), "she asks no condition but her own: %s" % [conds])
	# Every line of 早川 as it was (G2 writes none of his; G3 adds one call after the typhoon night, typhoon_night_test).
	var master: NpcDefinition = catalog.npc(&"fanfang.npc.ronin_master")
	var his: Dictionary = _record("res://data/fanfang/npcs.json", "npcs", "fanfang.npc.ronin_master")
	his["calls"] = (his.get("calls", []) as Array).filter(func(call: Dictionary) -> bool: return call.get("not_mark") != "早川说过静的话")
	_check(master != null and not JSON.stringify(his).contains("静"), "早川's record names no 静 but G3's one line")
	# The 喂招.
	_check(guide != null and catalog.family(FAMILY).guides.has(guide) and guide.skill_id == GHOST and guide.when != null and catalog.guide_for(GHOST) != guide and guide.teach_topic == "喂招", "her 喂招: 鬼笠馆's second guide, behind her mark, asked as 喂招; 老岛 still the school's own")
	_check(guide.has_goal() and guide.goal_waits and guide.goal_earned == 1 and guide.goal_rounds == 3 and guide.kee_floor_percent == 50 and guide.lesson_rounds(3) == 3, "a goal of waiting, three rounds, before half the blood")
	_check(guide.pass_mark == PASSED and guide.fail_mark == FAILED and guide.retry_at == &"dawn" and catalog.marks_lapsing().get(FAILED, &"") == &"dawn", "passed 「%s」; failed 「%s」, gone at dawn" % [PASSED, FAILED])
	_check(not guide.struck_first.is_empty() and not guide.refuse_again.is_empty() and guide.row == "喂招" and guide.done_mark.is_empty() and guide.at_zone == ROOM and not guide.refuse_elsewhere.is_empty(), "a line for striking first and for today again; only in the 研刀房 (G3: she is on the jetty one night)")
	var state := CharacterState.new()
	_check(not guide.offered_to(state), "not offered before she asked")
	state.marks[ASKED] = 1 # TEST-ONLY
	_check(guide.offered_to(state), "offered once she asked")
	for said: String in [guide.accept, guide.earned, guide.not_earned, guide.player_earned, guide.refuse_hurt, guide.refuse_again, guide.struck_first, guide.row_hint] + guide.rounds + guide.teach:
		_check(not said.contains("一手") and not said.contains("两手") and not said.contains("骨架") and not said.contains("标签"), "no system word: " + said)
	# 「待潮」 and the line.
	var skill: SkillDefinition = catalog.skill(GHOST)
	var learned := CharacterState.new()
	_check(skill.perform_functions.has(&"wait_tide") and not skill.performs(&"wait_tide", learned), "鬼笠刀法 lists 「待潮」; not without her")
	var quest: StoryQuestDefinition = catalog.story_quest(QUEST)
	_check(quest != null and quest.line == StoryQuestDefinition.LINE_REGION, "鬼笠馆的研刀房: a 地区 line")
	var ids: Array = [] if quest == null else quest.steps.map(func(step: StoryQuestDefinition.Step) -> StringName: return step.step_id)
	_check(ids == [&"ask", &"trial", &"learn"], "ask, trial, learn: %s" % [ids])
	var stone: String = JSON.stringify(_record("res://data/fanfang/world.json", "services", String(STONE)))
	_check(not stone.is_empty() and not stone.contains("carries") and not stone.contains("\"item\""), "the 研石 reads no item: the 倭刀 早川 gives once may be sold, and nobody is stuck")


func _test_line(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var catalog: ContentCatalog = GameContent.catalog()
	if [&"night", &"midnight"].has(session.day_phase_id()):
		session.wait_until_phase([&"morning"])
	var hall: WorldMapController = MapPlaces.enter(session, &"fanfang.gate_yard", &"fanfang.gate_yard.temple_arrival")
	await _settle(tree)
	_check(hall != null and hall.map_id() == &"fanfang.ronin_hall", "in 鬼笠馆's gate yard")
	if hall == null:
		return
	_check(await MapPlaces.drive_through(tree, hall, [DOJO, ROOM]), "across the 板地 into the 研刀房")
	var shizu: NpcRuntimeState = MapPlaces.npc_at(session, SPOT)
	_check(shizu != null and shizu.world_location().zone_id == ROOM, "she kneels at her 研石")
	if shizu == null:
		return
	await _greet(tree, hall, shizu)
	_check(not state.marks.has(SEEN), "a new character: she does not look up")
	_check(_said(_ask(hall, shizu, "刀"), "都是我磨的") and not _said(_ask(hall, shizu, "喂招"), "谁先出手谁输"), "to a stranger: the racks are hers; no 喂招")
	await _use_stone(tree, hall)
	_check(_said(_recent(ui, 4), "青灰的研石") and not state.marks.has(ASKED), "the 研石 to a stranger: a wet stone")
	# One thing short at a time: nobody called.
	state.family = FamilyState.new(FAMILY, 2) # TEST-ONLY: of 鬼笠馆
	state.progression.combat_experience = 12000 # TEST-ONLY: grown
	state.skills.set_raw_level(&"sword", 40) # TEST-ONLY
	state.skills.set_raw_level(GHOST, 39) # TEST-ONLY
	state.skills.map_skill(&"sword", GHOST)
	state.skills.map_skill(&"parry", GHOST)
	await _greet(tree, hall, shizu)
	_check(not state.marks.has(SEEN), "鬼笠刀法 at 39: nothing")
	state.skills.set_raw_level(GHOST, 40) # TEST-ONLY
	state.progression.combat_experience = 11999 # TEST-ONLY
	await _greet(tree, hall, shizu)
	_check(not state.marks.has(SEEN), "a point short of grown: nothing")
	state.progression.combat_experience = 12000 # TEST-ONLY
	var family: FamilyState = state.family
	state.family = FamilyState.new() # TEST-ONLY: of no family
	await _greet(tree, hall, shizu)
	_check(not state.marks.has(SEEN), "not of 鬼笠馆: nothing")
	state.family = family
	await _greet(tree, hall, shizu)
	_check(state.marks.get(SEEN, 0) == 1 and _said(_recent(ui, 12), "刀拿来，我看看"), "all three: she looks up and asks for their blade")
	session.record_journal()
	_check(StoryQuestLog.current_step(state, catalog.story_quest(QUEST)).step_id == &"ask", "the line begins: show her the blade")
	_check(_said(_ask(hall, shizu, "刀"), "放到研石上"), "「刀」 now: put it on the stone")
	# The 倭刀 早川 gave them, in hand (TEST-ONLY).
	StoryFixtures._give(session, KATANA)
	_check(_wield(hall, KATANA), "TEST-ONLY: the 倭刀 in hand")
	await _use_stone(tree, hall)
	_check(state.marks.get(ASKED, 0) == 1 and _said(_recent(ui, 14), "谁先出手谁输") and _said(_recent(ui, 14), "砍出来的口子"), "their blade on the stone: she hones it, reads its edge, asks for the 喂招")
	_check(_said(_ask(hall, shizu, "喂招"), "谁先出手谁输") and _said(_ask(hall, shizu, "喂招"), "等我先出手"), "「喂招」 now: her own words on it — hold the blade, wait for her")
	session.record_journal()
	_check(StoryQuestLog.current_step(state, catalog.story_quest(QUEST)).step_id == &"trial", "next: the 喂招")
	await _use_stone(tree, hall)
	_check(_said(_recent(ui, 6), "先喂完招") and not state.marks.has(TAUGHT), "the 研石 again before the 喂招: nothing taught")
	# Her row.
	var guide: FamilyDefinition.SchoolGuide = catalog.guide_of_npc(SHIZU)
	await _stand_by(tree, hall, session.player_runtime(), shizu)
	_check(hall.select_npc(shizu.character_id) and hall.selection.selected_guide() == guide, "her 喂招, by her")
	ui.refresh_exploration()
	_check(ui.nearby.actions_of(shizu.short_name()).has("喂招"), "her row: 喂招 (%s)" % [ui.nearby.actions_of(shizu.short_name())])
	state.vitality = CharacterResourceState.new(100, 200, 200) # TEST-ONLY: hurt
	_check(hall.selection.lesson_refusal(shizu, guide) == guide.refuse_hurt, "hurt: she waits")
	# Struck first: lost at once, nothing else lost.
	state.vitality = CharacterResourceState.new(3000, 3000, 3000) # TEST-ONLY
	_check(hall.selection.lesson_refusal(shizu, guide).is_empty(), "whole: she takes them on")
	var outcome: Array = await _feed(tree, session, hall, false)
	_check(outcome[0] and state.marks.get(FAILED, 0) == 1 and not state.marks.has(PASSED), "struck before her: lost (%d steps)" % outcome[1])
	_check(_said(_recent(ui, 20), "你先动了"), "her line for striking first: %s" % [_recent(ui, 6)])
	_check(state.vitality.current > 0 and session.player_runtime().life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and session.player_held_item_ids().get(KATANA, false), "lost, still standing, the 倭刀 still theirs")
	_check(hall.selection.lesson_refusal(shizu, guide) == guide.refuse_again, "today again: 「%s」" % guide.refuse_again)
	_check(session.wait_until_phase([&"dawn"]) and not state.marks.has(FAILED), "dawn: the day's loss gone")
	await _settle(tree)
	shizu = MapPlaces.npc_at(session, SPOT)
	_check(shizu != null and shizu.world_location().zone_id == ROOM, "by dawn she is at her 研石 still")
	if shizu == null:
		return
	# Waited for her, then answered: passed.
	await _stand_by(tree, hall, session.player_runtime(), shizu)
	state.vitality = CharacterResourceState.new(3000, 3000, 3000) # TEST-ONLY
	outcome = await _feed(tree, session, hall, true)
	_check(outcome[0] and state.marks.get(PASSED, 0) == 1 and not state.marks.has(FAILED), "held, waited for her, answered: passed (%d steps, kee %d/%d)" % [outcome[1], state.vitality.current, state.vitality.maximum])
	_check(_said(_recent(ui, 20), "等到了"), "her nod said: %s" % [_recent(ui, 6)])
	_check(CombatInsights.lesson_verdict(state, GHOST) == 0, "老岛's lesson not written by hers")
	session.record_journal()
	_check(StoryQuestLog.current_step(state, catalog.story_quest(QUEST)).step_id == &"learn", "next: back to the 研石")
	_check(_said(_ask(hall, shizu, "刀"), "到研石这边来"), "「刀」 now: to the stone")
	# At the 研石, by her: 「待潮」.
	await _use_stone(tree, hall)
	_check(state.marks.get(TAUGHT, 0) == 1 and catalog.skill(GHOST).performs(&"wait_tide", state) and _said(_recent(ui, 16), "这一下叫「待潮」"), "by her at the stone: 「待潮」 theirs: %s" % [_recent(ui, 6)])
	shizu = MapPlaces.npc_at(session, SPOT)
	_check(_said(_ask(hall, shizu, "待潮"), "一回合只按一次") and _said(_ask(hall, shizu, "刀"), "收得回来了"), "「待潮」 and 「刀」 now")
	await _use_stone(tree, hall)
	_check(_said(_recent(ui, 4), "粗石开刃"), "the 研石 after: their own honing")
	session.record_journal()
	_check(state.quests.has("%s#done" % QUEST), "the line is done")
	_check(session.wait_until_phase([&"night"]) and session.wait_until_phase([&"dawn"]) and state.marks.get(PASSED, 0) == 1, "her nod does not lapse")


## Her 喂招 played by hand (战斗拍数 manual turns): `waits` — 按刀 (or 收势) until she has struck
## and a held hand has come, then strike; else strike at once. [over, steps, struck_first].
func _feed(tree: SceneTree, session: WorldSessionController, map: WorldMapController, waits: bool) -> Array:
	var shizu: NpcRuntimeState = MapPlaces.npc_at(session, SPOT)
	_check(shizu != null and map.select_npc(shizu.character_id), "静 chosen")
	BattlePace.manual_turns = true
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	var started: CombatSliceInitiationResult = map.selection.lesson_selected()
	var began: bool = started.outcome == CombatSliceInitiationResult.Outcome.COMPLETED and coordinator.has_active_encounter()
	_check(began, "the 喂招 began")
	var steps: int = 0
	var struck_first: bool = false
	while coordinator.has_active_encounter() and steps < 80:
		var scheduler: CombatEncounterScheduler = coordinator.active_scheduler()
		if scheduler != null and coordinator.waiting_for_player():
			struck_first = scheduler.lesson_struck_first()
			var quick: StringName = _quick(coordinator)
			if not waits:
				coordinator.choose_attack(quick)
			elif scheduler._lesson_guide_struck and scheduler.held_hand_round(session.player_runtime().character_id) == scheduler.rounds_completed() and scheduler.round_running(): # TEST-ONLY: read what the player sees in the log
				coordinator.choose_attack(quick)
			elif not coordinator.hold_blade():
				coordinator.yield_round()
		coordinator.advance_scheduler(1.0)
		steps += 1
		if coordinator.active_scheduler() != null:
			struck_first = coordinator.active_scheduler().lesson_struck_first()
	await _settle(tree)
	map.hud().dismiss_current_panel()
	await _settle(tree)
	return [began and not coordinator.has_active_encounter(), steps, struck_first]


func _quick(coordinator: CombatEncounterCoordinator) -> StringName:
	var scheduler: CombatEncounterScheduler = coordinator.active_scheduler()
	var bindings: Array[CombatSliceCharacterBinding] = coordinator._session.encounter_combat_bindings(coordinator._active_encounter) # TEST-ONLY
	for move: CombatActionDefinition in scheduler.player_moves(bindings):
		if move.tag == CombatMoveTags.QUICK:
			return move.action_id
	return scheduler.player_moves(bindings)[0].action_id


## `definition_id`, carried, put in the player's hand (TEST-ONLY: as the 装备 page wields it).
func _wield(map: WorldMapController, definition_id: StringName) -> bool:
	var player: WorldPlayerRuntimeState = map.session.player_runtime()
	var carried := ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, player.character_id)
	for item_id: StringName in map.inventory_state().direct_children(carried):
		var item: ItemInstance = map.item_instance_index().resolve(item_id)
		if item != null and item.item_definition_id == definition_id:
			var adapter := OldPineEquipmentInteractionAdapter.new()
			var held: EquippedWeaponRef = player.state.equipment.primary_weapon()
			if held != null:
				adapter.unwield(player, held.instance_id, map.inventory_state())
			adapter.wield(player, item_id, map.inventory_state(), map.item_instance_index())
			var primary: EquippedWeaponRef = player.state.equipment.primary_weapon()
			return primary != null and primary.instance_id == item_id
	return false


## The 研石 used (TEST-ONLY: the player set at it).
func _use_stone(tree: SceneTree, map: WorldMapController) -> void:
	var act: ActService = map.service(STONE) as ActService
	_check(act != null and map.place_player(ROOM, MapPlaces.service_spot(map, STONE)), "TEST-ONLY: at the 研石")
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


## The record whose id is `id` in `path`'s `key` list.
func _record(path: String, key: String, id: String) -> Dictionary:
	for record: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(path))[key]:
		if record.get("id") == id:
			return record
	return {}


## Her 喂招's record in families.json.
func _guide_record() -> Dictionary:
	for family: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/common/families.json"))["families"]:
		if family.get("id") == String(FAMILY):
			for guide: Dictionary in family.get("guides", []):
				if guide.get("npc") == String(SHIZU):
					return guide
	return {}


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


## Every condition named under "cond", anywhere in `node`.
func _conds_in(node: Variant, into: Array[String]) -> void:
	if node is Dictionary:
		for key: Variant in node:
			if key == "cond" and node[key] is String:
				into.append(node[key])
			_conds_in(node[key], into)
	elif node is Array:
		for value: Variant in node:
			_conds_in(value, into)


## The player stands beside `npc` (as a visitor walks up to them).
func _stand_by(tree: SceneTree, map: WorldMapController, player: WorldPlayerRuntimeState, npc: NpcRuntimeState) -> void:
	var body: Node2D = map.runtime_body_for_character(npc.character_id)
	var placed: bool = body != null
	if placed:
		placed = false
		for offset: Vector2 in [Vector2(40, 0), Vector2(-40, 0), Vector2(0, 40), Vector2(0, -40), Vector2(32, 32), Vector2(-32, 32)]:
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


func _session(tree: SceneTree) -> WorldSessionController:
	var session: WorldSessionController = (load("res://scenes/world/oldpine/oldpine_world_session.tscn") as PackedScene).instantiate()
	session.configure_source_entry("研刀房", CharacterState.GENDER_FEMALE)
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
		_failures.append("shizu: " + message)
