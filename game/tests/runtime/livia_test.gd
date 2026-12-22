extends RefCounted

## 师娘彩蛋 番坊 T2 (计划 build/plans/师娘彩蛋_番坊_计划.md §3, owner 2026-12-07「都照推荐」; DECISIONS「盾娘与
## 展翼」): 莉维娅, 铁盾会's shieldsmith, in the 盾坊 off the yard's west end (there while 安敦 is,
## until 「大秦人被清走」). To one grown, of 铁盾会, 铁盾剑法 at 40 she calls out; 「盾」 reads the marks
## on their shield (by how much they have fought); 「喂招」 in her 盾坊 only: she plays only heavy
## moves, and within three rounds the player must hurt her once with the hand their shield won
## (挡); failed, no loss, not again until the next day; passed, the bench by her teaches 「展翼」.
## She reads and writes no mark of chapter 7 (the spawn's `until`, as 安敦's, is the place's).
## TEST-ONLY fixtures, each marked where used: the player's family, skills, experience, kee and
## force, the ambience source, where the player stands, the call started as an arrival starts it,
## the moves the trial's player orders.

const MapPlaces := preload("res://tests/support/map_places.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const Beats := preload("res://tests/runtime/combat_beats_test.gd")
const LIVIA: StringName = &"native.npc.livia"
const ANDUN: StringName = &"native.npc.andun"
const SHIELD: StringName = &"shield-sword"
const QUEST: StringName = &"region.shield_workshop"
const BENCH: StringName = &"fanfang.shield_workshop.bench"
const WORKSHOP: StringName = &"fanfang.shield_workshop"
const YARD: StringName = &"fanfang.shield_yard"
const SEEN: String = "莉维娅看过你"
const ASKED: String = "莉维娅要喂招"
const PASSED: String = "莉维娅点了头"
const FAILED: String = "今天没喂成"
const TAUGHT: String = "学了展翼"
## The marks her record, her bench and her trial may read or write: her own, none of chapter 7's
## (T3's night on the 海崖 too, and 安敦's one line after it; cliff_night_test).
const HERS: Array[String] = [SEEN, ASKED, PASSED, FAILED, TAUGHT, "莉维娅有话说", "答应了莉维娅", "盾扔下崖了", "崖上留下了", "崖上告辞了", "学了敛翼", "安敦说过鹰的话"]

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var manual_before: bool = BattlePace.manual_turns
	var stance_before: CombatStance.Value = BattlePace.stance
	_test_data()
	var session: WorldSessionController = await _session(tree)
	await _test_line(tree, session)
	BattlePace.manual_turns = manual_before
	BattlePace.stance = stance_before
	session.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures.duplicate()}


func _test_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var welcome: JournalEntryDefinition = catalog.conditions().get("shield.livia_welcome")
	_check(welcome != null and welcome.when == JournalEntryDefinition.When.ALL and welcome.parts.size() == 3, "shield.livia_welcome: three things asked")
	_check(welcome.parts[0].when == JournalEntryDefinition.When.ANY and welcome.parts[0].parts[0].amount == 12000 and welcome.parts[1].when == JournalEntryDefinition.When.FAMILY and welcome.parts[1].key == "family.shield_guild" and welcome.parts[2].when == JournalEntryDefinition.When.SKILL_AT_LEAST and welcome.parts[2].key == String(SHIELD) and welcome.parts[2].amount == 40, "grown (shiniang.grown, linked: 12000), of 铁盾会, 铁盾剑法 at 40")
	var livia: NpcDefinition = catalog.npc(LIVIA)
	_check(livia != null and livia.display_name == "莉维娅" and livia.hooks().always_kept and livia.beats == 2 and livia.skill_map().get(&"sword", &"") == SHIELD, "莉维娅, kept, two hands, 铁盾剑法")
	# There as long as 安敦 is: the same `until`.
	var spawn: NpcSpawnDefinition = catalog.spawn(&"fanfang.shield_workshop.livia")
	var andun: NpcSpawnDefinition = null
	for each: NpcSpawnDefinition in catalog.spawns():
		if each.npc_definition_id == ANDUN and each.map_id == &"fanfang.shield_hall":
			andun = each
	# (T3: her `until` is 安敦's or one of the nights she is up on the 海崖; cliff_night_test.)
	_check(spawn != null and spawn.map_id == &"fanfang.shield_hall" and spawn.zone_id == WORKSHOP and spawn.until != null and spawn.until.when == JournalEntryDefinition.When.ANY and andun != null and andun.until != null and spawn.until.parts[0].key == andun.until.key, "in the 盾坊 while 安敦 is in his hall (until %s)" % ("-" if spawn == null or spawn.until == null or spawn.until.parts.is_empty() else spawn.until.parts[0].key))
	# Out by day and by night at her bench: no 「night: home」 (a guide stays where she is asked).
	var life: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/native/npc_life.json"))
	var hers: Variant = (life.get("people", life) as Dictionary).get(String(LIVIA))
	_check(hers is Dictionary and not (hers as Dictionary).has("night"), "her life: at work, no night at home (%s)" % [hers])
	# Her record, her bench and her trial read and write only her own marks: nothing of chapter 7.
	var named: Array[String] = []
	for npc: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/fanfang/npcs.json"))["npcs"]:
		if npc.get("id") == String(LIVIA):
			_marks_in(npc, named)
	for service: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/fanfang/world.json"))["services"]:
		if service.get("id") == String(BENCH):
			_marks_in(service, named)
	var guide: FamilyDefinition.SchoolGuide = catalog.guide_of_npc(LIVIA)
	named.append_array([guide.pass_mark, guide.fail_mark])
	_check(not named.is_empty() and named.all(func(mark: String) -> bool: return HERS.has(mark)), "her marks are her own: %s" % [named])
	# The trial.
	_check(guide != null and catalog.family(&"family.shield_guild").guides.has(guide) and guide.skill_id == SHIELD and guide.when != null and catalog.guide_for(SHIELD) != guide and guide.master_id == ANDUN, "her 喂招: 铁盾会's second guide, behind her mark; 老塞维 still the school's own")
	_check(guide.has_goal() and guide.goal_earned_blows == 1 and guide.goal_earned == 0 and guide.goal_rounds == 3 and guide.kee_floor_percent == 50 and guide.lesson_rounds(3) == 3, "one blow landed with the hand the shield won, three rounds at most, before half the blood")
	_check(guide.guide_tag == CombatMoveTags.HEAVY and guide.player_bleeds_guide() and guide.takes_blows, "she plays only heavy moves, neither dodges nor parries (a 喂招), and the player's blows draw her kee")
	var rudis: ItemContentDefinition = catalog.item(&"native:fanfang/rudis")
	_check(rudis != null and rudis.weapon_definition() != null and rudis.weapon_definition().skill_type == &"sword" and livia.loadout_entries().any(func(entry: NpcLoadoutEntry) -> bool: return entry.item_definition_id == &"native:fanfang/rudis"), "her sword is a wooden one (木剑)")
	_check(guide.pass_mark == PASSED and guide.fail_mark == FAILED and guide.retry_at == &"dawn" and catalog.marks_lapsing().get(FAILED, &"") == &"dawn", "passed 「%s」; failed 「%s」, gone at dawn" % [PASSED, FAILED])
	_check(guide.at_zone == WORKSHOP and not guide.refuse_elsewhere.is_empty() and not guide.refuse_again.is_empty() and guide.row == "喂招", "in her 盾坊 only; a line for elsewhere and for today again")
	var state := CharacterState.new()
	_check(not guide.offered_to(state), "not offered before she asked")
	state.marks[ASKED] = 1 # TEST-ONLY
	_check(guide.offered_to(state), "offered once she asked")
	for said: String in [guide.accept, guide.earned, guide.not_earned, guide.player_earned, guide.refuse_hurt, guide.refuse_elsewhere, guide.refuse_again, guide.refuse_family] + guide.rounds + guide.teach:
		_check(not said.contains("一手") and not said.contains("两手") and not said.contains("骨架") and not said.contains("标签"), "no system word: " + said)
	# The line.
	var quest: StoryQuestDefinition = catalog.story_quest(QUEST)
	_check(quest != null and quest.line == StoryQuestDefinition.LINE_REGION, "铁盾会的盾坊: a 地区 line")
	var ids: Array = [] if quest == null else quest.steps.map(func(step: StoryQuestDefinition.Step) -> StringName: return step.step_id)
	_check(ids == [&"ask", &"trial", &"learn"], "ask, trial, learn: %s" % [ids])


func _test_line(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var catalog: ContentCatalog = GameContent.catalog()
	if [&"night", &"midnight", &"dusk"].has(session.day_phase_id()):
		session.wait_until_phase([&"morning"])
	var hall: WorldMapController = MapPlaces.enter(session, YARD, &"fanfang.shield_yard.gate_arrival")
	await _settle(tree)
	_check(hall != null, "in 铁盾会's yard")
	if hall == null:
		return
	var livia: NpcRuntimeState = _first(session, WORKSHOP, LIVIA)
	_check(livia != null, "she is at work in the 盾坊")
	if livia == null:
		return
	_check(await MapPlaces.drive_to_zone(tree, hall, WORKSHOP), "west off the yard, through the curtain, into the 盾坊")
	await _bench(tree, hall)
	_check(_said(_recent(ui, 6), "描了一半"), "the bench before anything: an eagle half painted (%s)" % [_recent(ui, 4)])
	await _greet(tree, hall, livia)
	_check(not state.marks.has(SEEN), "a new character: she does not look up")
	_check(_said(_ask(hall, livia, "盾"), "过两天来拿") and not state.marks.has(ASKED), "「盾」 from a stranger: a shield to mend")
	# One thing short at a time: nobody called.
	state.family = FamilyState.new(&"family.shield_guild", 5) # TEST-ONLY: of 铁盾会
	state.progression.combat_experience = 12000 # TEST-ONLY: grown
	state.skills.set_raw_level(&"sword", 60) # TEST-ONLY
	state.skills.set_raw_level(&"parry", 60) # TEST-ONLY
	state.skills.set_raw_level(SHIELD, 39) # TEST-ONLY
	state.skills.map_skill(&"sword", SHIELD)
	state.skills.map_skill(&"parry", SHIELD)
	var sword: StringName = hall.floor_items.give_new_item_to_player(&"es2:obj/longsword") # TEST-ONLY
	_check(OldPineTestMap.wield(hall, sword).succeeded, "TEST-ONLY: a sword in hand")
	await _greet(tree, hall, livia)
	_check(not state.marks.has(SEEN), "铁盾剑法 at 39: nothing")
	state.skills.set_raw_level(SHIELD, 40) # TEST-ONLY
	state.progression.combat_experience = 11999 # TEST-ONLY
	await _greet(tree, hall, livia)
	_check(not state.marks.has(SEEN), "a point short of grown: nothing")
	state.progression.combat_experience = 12000 # TEST-ONLY
	var family: FamilyState = state.family
	state.family = FamilyState.new() # TEST-ONLY: of no family
	await _greet(tree, hall, livia)
	_check(not state.marks.has(SEEN), "not of 铁盾会: nothing")
	state.family = family
	await _greet(tree, hall, livia)
	_check(state.marks.get(SEEN, 0) == 1 and _said(_recent(ui, 12), "把盾解下来"), "all three: she asks for their shield")
	session.record_journal()
	_check(StoryQuestLog.current_step(state, catalog.story_quest(QUEST)).step_id == &"ask", "the line begins: ask her")
	# 「盾」: the marks on their shield, read by how much they have fought.
	var few: Array[String] = _ask(hall, livia, "盾")
	_check(_said(few, "白印不多") and _said(few, "三回合里") and state.marks.get(ASKED, 0) == 1, "few marks: she offers the 喂招")
	_check(_said(_ask(hall, livia, "盾"), "要喂招，就来"), "asked again: come for the 喂招")
	state.marks.erase(ASKED) # TEST-ONLY: asked anew
	state.progression.combat_experience = 50000 # TEST-ONLY
	_check(_said(_ask(hall, livia, "盾"), "挨过真刀真枪"), "a shield that has been in fights")
	state.marks.erase(ASKED) # TEST-ONLY
	state.progression.combat_experience = 200000 # TEST-ONLY
	_check(_said(_ask(hall, livia, "盾"), "比会里一半的剑手都多"), "more marks than half the guild's")
	state.progression.combat_experience = 12000 # TEST-ONLY
	session.record_journal()
	_check(StoryQuestLog.current_step(state, catalog.story_quest(QUEST)).step_id == &"trial", "next: the 喂招")
	_check(_said(_ask(hall, livia, "西边"), "西边没有了") and _said(_ask(hall, livia, "安敦"), "盾不倒，人不倒"), "west, and 安敦: a line each")
	# The trial.
	var guide: FamilyDefinition.SchoolGuide = catalog.guide_of_npc(LIVIA)
	await _stand_by(tree, hall, session.player_runtime(), livia)
	_check(hall.select_npc(livia.character_id) and hall.selection.selected_guide() == guide, "her 喂招, in the 盾坊")
	ui.refresh_exploration()
	_check(ui.nearby.actions_of(livia.short_name()).has("喂招"), "her row: 喂招 (%s)" % [ui.nearby.actions_of(livia.short_name())])
	state.vitality = CharacterResourceState.new(100, 400, 400) # TEST-ONLY: hurt
	_check(hall.selection.lesson_refusal(livia, guide) == guide.refuse_hurt, "hurt: she waits")
	state.vitality = CharacterResourceState.new(3000, 3000, 3000) # TEST-ONLY
	state.recovery.inner_force = CharacterInternalResourceState.new(300, 300) # TEST-ONLY
	_check(hall.selection.lesson_refusal(livia, guide).is_empty(), "whole: she takes them on")
	# Failed: the shield never raised, nothing won, three rounds out.
	var outcome: Array = await _trial(tree, session, hall, false)
	_check(outcome[0] and state.marks.get(FAILED, 0) == 1 and not state.marks.has(PASSED), "the shield never raised: three rounds, nothing won, failed today (%d steps, %d rounds)" % [outcome[1], outcome[2]])
	_check(outcome[2] <= 3, "no more than three rounds (%d)" % outcome[2])
	_check(state.vitality.current > 0 and session.player_runtime().life_status == CharacterRuntimeLifeStatus.Value.ACTIVE, "failed, still standing: no fall (kee %d)" % state.vitality.current)
	state.vitality = CharacterResourceState.new(3000, 3000, 3000) # TEST-ONLY: whole again
	livia = _first(session, WORKSHOP, LIVIA)
	_check(livia != null and hall.select_npc(livia.character_id) and hall.selection.lesson_refusal(livia, guide) == guide.refuse_again, "today again: 「%s」" % guide.refuse_again)
	_check(session.wait_until_phase([&"dawn"]) and not state.marks.has(FAILED), "dawn: the day's failure gone")
	if not [&"morning", &"noon", &"afternoon"].has(session.day_phase_id()):
		session.wait_until_phase([&"morning"])
	await _settle(tree)
	livia = _first(session, WORKSHOP, LIVIA)
	_check(livia != null, "she is at her bench again")
	if livia == null:
		return
	await _stand_by(tree, hall, session.player_runtime(), livia)
	state.vitality = CharacterResourceState.new(3000, 3000, 3000) # TEST-ONLY
	outcome = await _trial(tree, session, hall, true)
	_check(outcome[0] and state.marks.get(PASSED, 0) == 1 and not state.marks.has(FAILED), "the shield raised, the hand it won landed: passed (%d steps, %d rounds)" % [outcome[1], outcome[2]])
	_check(CombatInsights.lesson_verdict(state, SHIELD) == 0, "老塞维's lesson not written by hers")
	session.record_journal()
	_check(StoryQuestLog.current_step(state, catalog.story_quest(QUEST)).step_id == &"learn", "next: the bench")
	_check(_said(_ask(hall, livia, "盾"), "到漆盾的案子前头来"), "「盾」 now: to the bench")
	# The bench by her: 「展翼」.
	await _bench(tree, hall)
	_check(state.marks.get(TAUGHT, 0) == 1 and catalog.skill(SHIELD).performs(&"spread", state), "by her, the eagle painted: 「展翼」 theirs: %s" % [_recent(ui, 10)])
	_check(_said(_recent(ui, 24), "这一剑，叫「展翼」"), "she names it")
	await _bench(tree, hall)
	_check(_said(_recent(ui, 4), "两边翅膀都张着"), "the bench after: the eagle dried")
	session.record_journal()
	_check(state.quests.has("%s#done" % QUEST), "the line is done")
	_check(session.wait_until_phase([&"dawn"]) and state.marks.get(PASSED, 0) == 1, "her nod does not lapse")


## Her 喂招 fought out, the player's moves ordered (TEST-ONLY): `guard`, each round opened with
## 盾墙 and the rest 侧刺 (the hand the shield won among them); else 侧刺 alone. [over, steps, rounds].
func _trial(tree: SceneTree, session: WorldSessionController, map: WorldMapController, guard: bool) -> Array:
	var livia: NpcRuntimeState = _first(session, WORKSHOP, LIVIA)
	_check(livia != null and map.select_npc(livia.character_id), "莉维娅 chosen")
	BattlePace.manual_turns = true
	BattlePace.stance = CombatStance.Value.ATTACK
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	var started: CombatSliceInitiationResult = map.selection.lesson_selected()
	var began: bool = started.outcome == CombatSliceInitiationResult.Outcome.COMPLETED and coordinator.has_active_encounter()
	_check(began, "the 喂招 began")
	var steps: int = 0
	var rounds: int = 0
	var was_running: bool = false
	var hers: Dictionary[StringName, bool] = {}
	var kee_before: int = livia.character_state.vitality.current if livia != null else 0
	while coordinator.has_active_encounter() and steps < 120:
		var her_beats: CombatRoundBeats = coordinator.round_beats_of(livia.character_id) if livia != null else null
		if her_beats != null:
			for key: StringName in her_beats.spent:
				hers[key] = true
		if coordinator.waiting_for_player():
			var beats: CombatRoundBeats = coordinator.beats_now(session.player_runtime().character_id)
			var opening: bool = beats == null or beats.spent.is_empty()
			coordinator.choose_attack(Beats._shield("dun-qiang" if guard and opening else "ce-ci"))
		coordinator.advance_scheduler(1.0)
		var running: bool = coordinator.round_running()
		if was_running and not running:
			rounds += 1
		was_running = running
		steps += 1
	await _settle(tree)
	map.hud().dismiss_current_panel()
	await _settle(tree)
	# Only heavy moves of hers (a beat lost to a stagger is 忙, a beat with nobody to strike 等).
	var kinds: Array[StringName] = hers.keys()
	kinds.erase(&"busy")
	kinds.erase(&"wait")
	_check(kinds == [CombatMoveTags.HEAVY], "she threw only heavy moves: %s" % [hers.keys()])
	if not guard and livia != null:
		_check(livia.character_state.vitality.current == kee_before, "the shield never raised: none of the player's blows drew her kee (%d of %d)" % [livia.character_state.vitality.current, kee_before])
	return [began and not coordinator.has_active_encounter(), steps, rounds]


## The bench used (TEST-ONLY: the player set at it).
func _bench(tree: SceneTree, map: WorldMapController) -> void:
	var act: ActService = map.service(BENCH) as ActService
	_check(act != null and map.place_player(WORKSHOP, MapPlaces.service_spot(map, BENCH)), "TEST-ONLY: at the bench")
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
	session.configure_source_entry("盾坊", CharacterState.GENDER_FEMALE)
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
		_failures.append("livia: " + message)
