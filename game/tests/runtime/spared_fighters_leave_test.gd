extends RefCounted

## DECISIONS「被放过的打手退场」: the fighters a scene calls out to fight the player — 关北 工地's six 白衣武官,
## the two 守夜武官 the fourth 枷 wakes, 铁盾会's four 浪人, 庾家's three 打手 on the 福林大街 and the steward
## whose word calls them, the two 汉子 贺平 brings to the 碎石小路, the 黑冠道士 of the 冰龙厅 — are gone with
## the fight once they were spared (their cards' `spared: {leave: true}`). The place's mark is written as before, nobody lies
## there to come to, and walking back in starts no fight. Before, each spared one got up a hundred
## seconds later and fell on the player the next time they came by, the riders and swordsmen long gone;
## the 枷锁 still spoke of their corpses lying in the gate.
##
## The suites run at 直接了结 (run_suite.gd); this one asks, as the shipped game does, and takes 放过
## for every one of them.
##
## The data rule beside it (ContentCatalogBuilder._check_spawns()): a summoned spawn with no `until`
## whose fall clears the place (`cleared_mark`) or whose NPC falls on whoever comes by
## (`aggressive_on_player_presence`) has an NPC whose `spared` says `leave`, true or false.

const MapPlaces := preload("res://tests/support/map_places.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")

const GATE: StringName = &"guanbei.fence_gate"
const SHEDS: StringName = &"guanbei.sheds"
const YARD: StringName = &"fanfang.shield_yard"
const OFFICERS: StringName = &"guanbei.fence_gate.officers_fighting"
const NIGHT_WATCH: StringName = &"guanbei.sheds.night_watch_fighting"
const RONIN: StringName = &"fanfang.shield_yard.ronin_fighting"
const HENCHMEN: StringName = &"native.s_street2.yu_henchmen"
const ROBBERS: StringName = &"native.road.robbers"
const STREET: StringName = &"choyin.s_street2"
const NEXT_STREET: StringName = &"choyin.s_street3"
## The only ones called out to be beaten that stay where they fell when they are spared: the four
## forms of 侮天鬼, whose fall is the story's last stroke (钉下去 or 留下 comes next, at the 封坛), and
## the five 喽罗 of 聚义厅's gate trap, a room's trap that springs again as ES2's does (keep2.c
## valid_leave() makes five anew each time): gone for good, the trap would bring nobody.
const STAYS: Array[StringName] = [
	&"native.seal_altar.wutian_gui", &"native.seal_altar.wutian_gui_blazing",
	&"native.seal_altar.wutian_gui_grown", &"native.seal_altar.wutian_gui_grown_blazing",
	&"oldpine.outdoor.keep2.trap_guards",
]

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_cards()
	_test_rule()
	var before: int = BattlePace.after_knockout
	BattlePace.after_knockout = BattlePace.AfterKnockout.ASK
	var street: Callable = _test_gang.bind(&"choyin.s_street2", &"choyin.s_street2.yu_henchman.1", HENCHMEN, 3, "福林大街")
	var road: Callable = _test_gang.bind(&"canyon.road", &"canyon.road.robber.1", ROBBERS, 2, "碎石小路")
	for part: Callable in [_test_site, _test_night_watch, _test_shield_yard, street, road, _test_steward]:
		var session: WorldSessionController = await _session(tree)
		await part.call(tree, session)
		_fight_out(session)
		session.free()
		await tree.process_frame
	BattlePace.after_knockout = before
	return {"assertions": _count, "failures": _failures.duplicate()}


## The seven cards say it, with no line (庾家's steward is no summoned one: he stands on the street with the
## three his word calls); every other one called out to be beaten says where it goes.
func _test_cards() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	for id: StringName in [
		&"native.npc.site_officer_fighting", &"native.npc.night_watch_fighting", &"native.npc.ronin_fighting",
		&"native.npc.yu_henchman", &"native.npc.yu_steward", &"native.npc.road_robber", &"native.npc.niling_taoist_lake",
	]:
		var hooks: NpcHooks = catalog.npc(id).hooks()
		_check(hooks != null and hooks.spared_leave and hooks.spared_line.is_empty() and hooks.spared_mark.is_empty() and hooks.spared_mood.is_empty(), "%s: spared, gone with the fight, nothing else" % id)
	var called: Array[StringName] = []
	var stays: Array[StringName] = []
	for spawn: NpcSpawnDefinition in catalog.spawns():
		if not spawn.summoned or spawn.until != null:
			continue
		if spawn.cleared_mark.is_empty() and not catalog.npc(spawn.npc_definition_id).has_capability(NpcDefinition.CAPABILITY_AGGRESSIVE_ON_PLAYER_PRESENCE):
			continue
		called.append(spawn.spawn_id)
		var hooks: NpcHooks = catalog.npc(spawn.npc_definition_id).hooks()
		_check(hooks != null and hooks.spared_leave_said, "%s: its NPC says what becomes of it when spared" % spawn.spawn_id)
		if hooks != null and not hooks.spared_leave:
			stays.append(spawn.spawn_id)
			_check(not hooks.has_spared(), "%s: `leave: false` alone changes nothing of it" % spawn.spawn_id)
	var named: Array[StringName] = [OFFICERS, NIGHT_WATCH, RONIN, HENCHMEN, ROBBERS, &"native.lakebottom2.niling_finale", &"native.lakebottom2.niling_finale_two"]
	_check(named.all(func(id: StringName) -> bool: return called.has(id)) and called.size() >= 14, "the scenes' fighters are looked at, with a mark of their own or none: %s" % [called])
	stays.sort()
	var expected: Array[StringName] = STAYS.duplicate()
	expected.sort()
	_check(stays == expected, "only 侮天鬼's four forms and the keep's gate trap stay where they fell: %s" % [stays])


## The loader refuses a card that says nothing (as it refuses any other wrong record).
func _test_rule() -> void:
	var said: Array[bool] = []
	for spared: Variant in [null, {"mark": "武官被放过"}, {"leave": true}, {"leave": false}]:
		said.append(_refused({"summoned": true, "cleared_mark": "武官倒了"}, spared))
	_check(said == [true, true, false, false], "summoned, a cleared_mark, no until: `spared.leave` said or refused: %s" % [said])
	_check(not _refused({"cleared_mark": "武官倒了"}, null), "one who stands there from the start (a resident) need not say")
	_check(not _refused({"summoned": true}, null), "one called in who clears nothing and falls on nobody (one to stand beside the player) need not say")
	# No mark of their own, and they fall on whoever comes by (福林大街's 打手, the road's 汉子): the same.
	said.clear()
	for spared: Variant in [null, {"mark": "打手被放过"}, {"leave": true}, {"leave": false}]:
		said.append(_refused({"summoned": true}, spared, true))
	_check(said == [true, true, false, false], "summoned, falls on the player, no until: `spared.leave` said or refused: %s" % [said])
	_check(not _refused({}, null, true), "one who falls on the player from where they always stand (a resident) need not say")
	_check(not _refused({"summoned": true, "present": {"mark": "来了"}, "until": {"mark": "走了"}}, null, true), "... nor one the story takes off its stage")
	_check(not _refused({"summoned": true, "cleared_mark": "武官倒了", "present": {"mark": "来了"}, "until": {"mark": "走了"}}, null), "one the story takes off its stage (`until`) need not say")
	var errors: Array[String] = []
	var stays: NpcHooks = NpcHooks.from_record(ContentRecordReader.new({"spared": {"leave": false}}, "t", errors))
	_check(errors.is_empty() and stays != null and stays.spared_leave_said and not stays.spared_leave and not stays.has_spared(), "`leave: false` reads: said, and nothing changes: %s" % [errors])
	var leaves: NpcHooks = NpcHooks.from_record(ContentRecordReader.new({"spared": {"mark": "m"}}, "t", errors))
	_check(errors.is_empty() and leaves != null and not leaves.spared_leave_said, "a mark alone says nothing of leaving")


func _refused(spawn_fields: Dictionary, spared: Variant, falls_on_player: bool = false) -> bool:
	var npc: Dictionary = {"id": "t.officer", "legacy_source": "t/officer.c", "name": "武官", "aliases": ["officer"]}
	if falls_on_player:
		npc["capabilities"] = [String(NpcDefinition.CAPABILITY_AGGRESSIVE_ON_PLAYER_PRESENCE)]
	if spared != null:
		npc["spared"] = spared
	var spawn: Dictionary = {"id": "t.called", "npc": "t.officer", "map": "m", "zone": "z", "points": ["p"], "legacy_room": "t/r.c", "legacy_quantity": 1}
	spawn.merge(spawn_fields)
	var builder: ContentCatalogBuilder = ContentCatalogBuilder.new()
	builder.add_document({"npcs": [npc], "spawns": [spawn]}, "t")
	builder.build()
	return builder.errors().any(func(error: String) -> bool: return error.begins_with("t.spawns[0].npc: 't.officer' is called out to be beaten"))


## 关北 工地 (第六章 踏平): the six with the 王府's riders beside the player, every one spared.
func _test_site(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	for mark: String in ["借了兵", "工地动过手", "裴照倒了", "吕隼倒了"]:
		state.marks[mark] = 1 # TEST-ONLY: the raid as 吕隼's scene leaves it, his six about to draw
	var map: WorldMapController = MapPlaces.enter(session, GATE, &"guanbei.fence_gate.officer_fighting.1") # TEST-ONLY
	await _settle(tree)
	var riders: Array[NpcRuntimeState] = map.summon(&"guanbei.fence_gate.riders")
	var foes: Array[NpcRuntimeState] = map.summon(OFFICERS)
	_check(foes.size() == 6 and riders.size() == 6, "工地: six officers, six riders")
	await _spare_all(tree, session, map, foes, "工地")
	_check(state.marks.get("工地的武官倒了", 0) == 1, "工地: the gate's mark is written all the same")
	_check(_gone(map, foes, OFFICERS), "工地: the six are gone with the fight: %s" % [_states(foes)])
	_check(riders.all(func(npc: NpcRuntimeState) -> bool: return not npc.exists_in_map), "工地: the riders ride home as before")
	# The 枷锁: its words say neither that they died nor that they lie there.
	var act: ActService = map.service(&"guanbei.sheds.shackles") as ActService
	if not await MapPlaces.drive_to_zone(tree, map, SHEDS):
		MapPlaces.enter(session, SHEDS, &"guanbei.sheds.night_watch_fighting.1") # TEST-ONLY
		await _settle(tree)
	_check(act != null and await MapPlaces.drive(tree, map, MapPlaces.service_spot(map, &"guanbei.sheds.shackles")) and act.in_reach(), "工地: at the 枷锁")
	act.interact()
	await _settle(tree)
	var said: Array[String] = ui.log_lines()
	_check(state.marks.get("踏平了工地", 0) == 1 and said.any(func(line: String) -> bool: return line.contains("丢了一地的剑")), "工地: the 枷 opened, the gate told as it is: %s" % [said.slice(-6)])
	_check(not said.any(func(line: String) -> bool: return line.contains("尸首")), "工地: no corpses are spoken of")
	# A hundred seconds is when one spared came to; then away and back, on this map and from another.
	await _pass(tree, session, 150)
	_check(_gone(map, foes, OFFICERS) and not session.combat_encounter_coordinator().has_active_encounter(), "工地: 150 s on, nobody got up")
	map = MapPlaces.enter(session, GATE, &"guanbei.fence_gate.steppe_arrival") # TEST-ONLY: back at the only way out
	await _settle(tree)
	_check(not await _fight_comes(tree, session, map), "工地: back at the gate, no fight")
	MapPlaces.enter(session, &"snow.nyard", &"snow.nyard.girl.1") # TEST-ONLY
	await _settle(tree)
	map = MapPlaces.enter(session, GATE, &"guanbei.fence_gate.steppe_arrival") # TEST-ONLY
	await _settle(tree)
	_check(not await _fight_comes(tree, session, map) and map.npcs.standing_of(OFFICERS).is_empty(), "工地: back from another map, the gate is clear")


## 关北 工地 by night (潜入): the two the fourth 枷 wakes, both spared.
func _test_night_watch(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var map: WorldMapController = MapPlaces.enter(session, SHEDS, &"guanbei.sheds.night_watch_fighting.1") # TEST-ONLY
	await _settle(tree)
	var foes: Array[NpcRuntimeState] = map.summon(NIGHT_WATCH)
	_check(foes.size() == 2, "守夜: the two on their feet")
	await _spare_all(tree, session, map, foes, "守夜")
	_check(state.marks.get("守夜的武官倒了", 0) == 1 and _gone(map, foes, NIGHT_WATCH), "守夜: the mark written, the two gone: %s" % [_states(foes)])
	await _pass(tree, session, 150)
	map = MapPlaces.enter(session, GATE, &"guanbei.fence_gate.steppe_arrival") # TEST-ONLY: out of the sheds
	await _settle(tree)
	map = MapPlaces.enter(session, SHEDS, &"guanbei.sheds.night_watch_fighting.1") # TEST-ONLY: and back
	await _settle(tree)
	_check(not await _fight_comes(tree, session, map) and map.npcs.standing_of(NIGHT_WATCH).is_empty(), "守夜: back in the sheds, no fight")


## 番坊 铁盾会 (第七章 站大秦人): the clerk's 动手, the four spared; 冯禄 then looks at what is left of them.
func _test_shield_yard(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	StoryFixtures.chapter7_sided(session, true, true)
	if not state.quests.has("main.chapter7/rome"):
		state.quests["main.chapter7/rome"] = state.quests.size() + 1
	for mark: String in ["火前说了真话", "铜牒到手"]:
		state.marks[mark] = 1
	state.marks.erase("学过印色")
	session.record_journal()
	MapPlaces.enter(session, &"fanfang.bazaar_north", &"fanfang.bazaar_north.hall_return") # TEST-ONLY
	await _settle(tree)
	var hall: WorldMapController = await MapPlaces.go_to(tree, session, YARD)
	_check(hall != null, "铁盾会: into the yard")
	if hall == null:
		return
	for second: int in 9:
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
	var papers: ActService = hall.service(&"fanfang.shield_yard.papers") as ActService
	_check(papers != null and await MapPlaces.drive(tree, hall, MapPlaces.service_spot(hall, &"fanfang.shield_yard.papers")) and papers.in_reach(), "铁盾会: at the papers")
	papers.interact()
	await _settle(tree)
	_check(ui.is_asking() and ui.confirm_prompt.confirm_button.text == "动手", "铁盾会: 动手 asked")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	var foes: Array[NpcRuntimeState] = []
	for second: int in 8:
		foes = hall.npcs.standing_of(RONIN)
		if not foes.is_empty():
			break
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
	_check(foes.size() == 4, "铁盾会: the four with their swords out")
	await _spare_all(tree, session, hall, foes, "铁盾会")
	_check(state.marks.get("冯禄的浪人倒了", 0) == 1 and _gone(hall, foes, RONIN), "铁盾会: the mark written, the four gone: %s" % [_states(foes)])
	_check(await MapPlaces.drive(tree, hall, MapPlaces.service_spot(hall, &"fanfang.shield_yard.papers")) and papers.in_reach(), "铁盾会: at the papers again")
	papers.interact()
	await _settle(tree)
	var said: Array[String] = ui.log_lines()
	_check(state.marks.get("争地过了", 0) == 1 and said.any(func(line: String) -> bool: return line.contains("一个也指望不上了")), "铁盾会: 冯禄 looks round the yard and gives way: %s" % [said.slice(-6)])
	_check(not said.any(func(line: String) -> bool: return line.contains("地上的四个人")), "铁盾会: nobody is said to lie on the ground")
	await _pass(tree, session, 150)
	await MapPlaces.go_to(tree, session, &"fanfang.bazaar_north")
	hall = await MapPlaces.go_to(tree, session, YARD)
	_check(hall != null and not await _fight_comes(tree, session, hall) and hall.npcs.standing_of(RONIN).is_empty(), "铁盾会: out and back in, no fight")


## A gang with no mark of its own (庾家's three 打手 the steward's 动手 calls onto the 福林大街, the two 汉子
## 贺平 brings to the 碎石小路): every one spared, they are gone with the fight; a hundred and fifty
## seconds on and back from another map, nobody is there to fall on the player.
func _test_gang(tree: SceneTree, session: WorldSessionController, zone_id: StringName, point_id: StringName, spawn_id: StringName, count: int, label: String) -> void:
	var map: WorldMapController = MapPlaces.enter(session, zone_id, point_id) # TEST-ONLY
	await _settle(tree)
	var foes: Array[NpcRuntimeState] = map.summon(spawn_id)
	_check(foes.size() == count, "%s: the %d called in" % [label, count])
	await _spare_all(tree, session, map, foes, label)
	_check(_gone(map, foes, spawn_id), "%s: gone with the fight: %s" % [label, _states(foes)])
	await _pass(tree, session, 150)
	_check(_gone(map, foes, spawn_id) and not session.combat_encounter_coordinator().has_active_encounter(), "%s: 150 s on, nobody got up" % label)
	MapPlaces.enter(session, &"snow.nyard", &"snow.nyard.girl.1") # TEST-ONLY
	await _settle(tree)
	map = MapPlaces.enter(session, zone_id, point_id) # TEST-ONLY
	await _settle(tree)
	_check(not await _fight_comes(tree, session, map) and map.npcs.standing_of(spawn_id).is_empty(), "%s: back from another map, no fight" % label)


## 福林大街 as the fifth chapter stages it: 庾家's steward stands there (no summoned one: the story's stage puts
## him on the street and takes him off as the player next comes onto the map), his 动手 calls the three and
## puts him in his mood. All four spared, he is gone with his men and the street's mark is written; a
## hundred and fifty seconds on, out of the street into the next one and back with the town never left,
## nobody has got up and nobody falls on the player. Before, the three gone, he alone lay there, came to
## with his blade still out and fell on the player the next time they walked into the street.
func _test_steward(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	state.marks["陈显祖跟你走了"] = 1 # TEST-ONLY: his stage (the spawn's `present`)
	session.record_journal()
	var town: WorldMapController = MapPlaces.enter(session, STREET, &"choyin.s_street2.yu_henchman.1") # TEST-ONLY
	await _settle(tree)
	var steward: NpcRuntimeState = MapPlaces.npc_at(session, &"choyin.s_street2.yu_steward.1")
	_check(town != null and steward != null and steward.exists_in_map and steward.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE, "管事: he stands on the 福林大街")
	if town == null or steward == null:
		return
	var hooks: NpcHooks = steward.definition().hooks()
	_check(hooks != null and hooks.spared_leave and hooks.spared_line.is_empty(), "管事: his card says he leaves when spared, with no line")
	# TEST-ONLY: what his 动手 does (the scene's last call asks for 陈显祖 beside the player): the three called
	# in, his mood.
	var foes: Array[NpcRuntimeState] = town.summon(HENCHMEN)
	steward.put_in_mood(hooks.moods["fighting"])
	_check(foes.size() == 3 and steward.has_flag(NpcDefinition.FLAG_AGGRESSIVE), "管事: the three called in, his blade out")
	foes.append(steward)
	await _spare_all(tree, session, town, foes, "管事和三个打手")
	_check(state.marks.get("福林大街的庾家人倒了", 0) == 1, "管事: the street's mark is written")
	_check(foes.all(func(npc: NpcRuntimeState) -> bool: return not npc.exists_in_map and npc.has_flag(NpcDefinition.FLAG_GONE)), "管事: gone with his men: %s" % [_states(foes)])
	await _pass(tree, session, 150)
	_check(not session.combat_encounter_coordinator().has_active_encounter() and not steward.exists_in_map, "管事: 150 s on, he has not got up: %s" % [_states(foes)])
	_check(await MapPlaces.drive_to_zone(tree, town, NEXT_STREET) and await MapPlaces.drive_to_zone(tree, town, STREET) and session.active_map() == town, "管事: out of the street into the next one and back, the town never left")
	MapPlaces.release()
	_check(not await _fight_comes(tree, session, town), "管事: back in the street, nobody falls on the player")


## The fight opens; each foe falls, the card asks, 放过 is taken; the fight ends with the last.
func _spare_all(tree: SceneTree, session: WorldSessionController, map: WorldMapController, foes: Array[NpcRuntimeState], label: String) -> void:
	var player: WorldPlayerRuntimeState = session.player_runtime()
	player.state.vitality = CharacterResourceState.new(1000000, 1000000, 1000000) # TEST-ONLY
	player.state.essence = CharacterResourceState.new(1000000, 1000000, 1000000) # TEST-ONLY
	player.state.progression.combat_experience = 10000000 # TEST-ONLY
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	_check(await _fight_comes(tree, session, map), "%s: they fall on the player" % label)
	if not coordinator.has_active_encounter():
		return
	coordinator.set_manual_turns(false) # TEST-ONLY
	var asked: int = 0
	var spared: int = 0
	for foe: NpcRuntimeState in foes:
		foe.character_state.vitality.current = -1 # TEST-ONLY: down at the next look
		coordinator.advance_scheduler(0.0)
		if foe.life_status == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS and coordinator.held_victims().has(foe.character_id):
			asked += 1
		if coordinator.spare_downed(foe.character_id):
			spared += 1
	_check(asked == foes.size() and spared == foes.size(), "%s: each falls, 了结 / 放过 is asked (%d) and 放过 taken (%d) of %d" % [label, asked, spared, foes.size()])
	var rounds: int = 0
	while coordinator.has_active_encounter() and rounds < 30:
		coordinator.advance_scheduler(1.0)
		rounds += 1
	session.shared_ui().dismiss_current_panel()
	await _settle(tree)
	session.record_journal()
	_check(not coordinator.has_active_encounter(), "%s: the fight is over with the last of them (%d rounds)" % [label, rounds])


## Off the map for good (WorldMapNpcs.leave_for_good()), none of their spawn left standing or lying.
func _gone(map: WorldMapController, foes: Array[NpcRuntimeState], spawn_id: StringName) -> bool:
	return not foes.is_empty() and map.npcs.standing_of(spawn_id).is_empty() and foes.all(func(npc: NpcRuntimeState) -> bool:
		return not npc.exists_in_map and npc.has_flag(NpcDefinition.FLAG_GONE))


func _states(npcs: Array[NpcRuntimeState]) -> Array[String]:
	var out: Array[String] = []
	for npc: NpcRuntimeState in npcs:
		out.append("%s%s%s" % [CharacterRuntimeLifeStatus.Value.find_key(npc.life_status), "" if npc.exists_in_map else " off", " gone" if npc.has_flag(NpcDefinition.FLAG_GONE) else ""])
	return out


## World time passes where the player stands (one spared comes to in about a hundred seconds).
func _pass(tree: SceneTree, session: WorldSessionController, seconds: int) -> void:
	for second: int in seconds:
		if session.combat_encounter_coordinator().has_active_encounter():
			break
		session._process(1.0)
		if second % 20 == 19:
			await _settle(tree)
	await _settle(tree)


## Whether anyone falls on the player within forty heart beats.
func _fight_comes(tree: SceneTree, session: WorldSessionController, map: WorldMapController) -> bool:
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	for second: int in 40:
		if coordinator.has_active_encounter():
			break
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
		map.hostilities.process_pending_aggression()
	return coordinator.has_active_encounter()


## Before a session is freed: no fight left running (a failed check's leftovers).
func _fight_out(session: WorldSessionController) -> void:
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	if coordinator == null or not coordinator.has_active_encounter():
		return
	BattlePace.after_knockout = BattlePace.AfterKnockout.FINISH
	coordinator.set_manual_turns(false) # TEST-ONLY
	var rounds: int = 0
	while coordinator.has_active_encounter() and rounds < 3000:
		coordinator.advance_scheduler(1.0)
		rounds += 1
	session.shared_ui().dismiss_current_panel()
	BattlePace.after_knockout = BattlePace.AfterKnockout.ASK


func _session(tree: SceneTree) -> WorldSessionController:
	var session: WorldSessionController = (load("res://scenes/world/oldpine/oldpine_world_session.tscn") as PackedScene).instantiate()
	session.configure_source_entry("放过", CharacterState.GENDER_MALE)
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
		_failures.append("spared fighters leave: " + message)
