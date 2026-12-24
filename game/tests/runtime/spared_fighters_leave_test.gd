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
##
## And those the story stands on a map to be beaten (owner 2026-12-24「也退场」; `run_staged`, the suite
## staged_fighters_leave_test): the 鬼卒 of the village's nights, of the 树王坟, the tree hollow, the caves
## and 逆灵宫's altar, the three 卜风道士, the three who come after one found out, the two 白衣武官 in the
## inn. No scene calls them: the stage puts them
## there (`present` / `until`) and takes them off only as the player next comes onto the map, so one
## spared lay where it fell, came to and fell on the player again on the same visit, its mark saying
## it had 退了. Their cards say `leave` now too (the one who keeps the 卜风签 lets it fall first), and
## the rule asks it of every spawn the story stands there (not a room's own people, whom a reset makes
## anew) whose fall writes a mark and whose NPC falls on whoever comes by.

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

## The story's own fights, one of each card and each kind of stage: where, which spawns, the stage
## (marks, a ledger `fixture`, the `night`), the marks their fall writes; `away`, a zone of the same
## map to walk into and back from; `joined`, how many of the place's own people fall on the player with
## them (野羊山's three 土匪爪牙 and their 首领 at the turn: 进门一起上).
const STAGED: Array[Dictionary] = [
	{"label": "树王坟", "zone": &"choyin.tree_tomb", "spawns": [&"native.tree_tomb.herb_ghoul"], "marks": ["玄智开了方子"], "cleared": ["树王坟的鬼卒倒了"], "away": &"choyin.s_street3"},
	{"label": "树洞", "zone": &"choyin.tomb3", "spawns": [&"native.tomb3.hell_runners"], "fixture": "chapter5", "cleared": ["树洞的鬼卒倒了"]},
	{"label": "湖畔的夜", "zone": &"village.lakeside", "spawns": [&"native.lakeside.hell_runners"], "marks": ["拔了穿灵"], "night": true, "cleared": ["湖畔的鬼卒退了"]},
	{"label": "决战夜的湖畔", "zone": &"village.lakeside", "spawns": [&"native.lakeside.finale_runners"], "marks": ["下了决战"], "night": true, "cleared": ["湖畔的鬼卒又退了"]},
	{"label": "树王坟的夜", "zone": &"choyin.tree_tomb", "spawns": [&"native.tree_tomb.night_ghouls"], "marks": ["挖开了土层"], "night": true, "cleared": ["树王坟夜里的鬼卒倒了"]},
	{"label": "卜风坛", "zone": &"lancheng.diviner_altar", "spawns": [&"lancheng.diviner_altar.diviners", &"lancheng.diviner_altar.head"], "marks": ["皇城一章"], "cleared": ["卜风坛的道士倒了", "卜风坛的领头倒了"], "slip": true},
	{"label": "追来的道士", "zone": &"goathill.mroad4", "spawns": [&"native.mroad4.niling_pursuers"], "marks": ["被识破"], "cleared": ["甩掉了追杀的道士"], "joined": 4},
	{"label": "客栈", "zone": &"snow.inn.main_floor", "spawns": [&"native.inn.raiders"], "fixture": "inn", "cleared": ["客栈的白衣人退了"]},
	{"label": "祭坛", "zone": &"niling.altar", "spawns": [&"niling.altar.hell_runners"], "marks": ["见过唤首"], "cleared": ["祭坛的鬼卒倒了"]},
]
## Every card of theirs, and whom the rule finds on a stage that stays where it fell: 玄冥子 on the cliff
## path (spared, he owes and lets the 残卷 fall) and the two 喽啰 of the 柴税 (ES2's bandit, the card of
## every bandit of the 老松林: once the two are down they let the player be, the card's `ignores_when`).
## 逆灵宫's two at the gate are the palace's own (`resident`), as every other 道士 of its halls: not asked.
const STAGED_CARDS: Array[StringName] = [
	&"native.npc.hell_runner", &"native.npc.hell_runner_finale", &"native.npc.hell_runner_tomb", &"native.npc.tomb_night_ghoul",
	&"native.npc.niling_wind_diviner", &"native.npc.niling_wind_diviner_head", &"native.npc.niling_pursuer", &"native.npc.inn_raider",
]
const STAGED_STAYS: Array[StringName] = [&"native.south_slope.toll_bandits", &"niling.cliff_path.xuan_mingzi"]
const SLIP: StringName = &"native:lancheng/diviner_slip"
const KEEPER: StringName = &"native.npc.niling_wind_diviner_head"
const ALTAR: StringName = &"lancheng.diviner_altar"
const TOLL_PINES: StringName = &"oldpine.south_slope.pines"
const TOLL_AWAY: StringName = &"oldpine.south_slope.terraces"

var _count: int = 0
var _failures: Array[String] = []


## Those a scene calls out.
func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_cards()
	_test_rule()
	var street: Callable = _test_gang.bind(&"choyin.s_street2", &"choyin.s_street2.yu_henchman.1", HENCHMEN, 3, "福林大街")
	var road: Callable = _test_gang.bind(&"canyon.road", &"canyon.road.robber.1", ROBBERS, 2, "碎石小路")
	return await _run(tree, [_test_site, _test_night_watch, _test_shield_yard, street, road, _test_steward])


## Those the story stands on a map (staged_fighters_leave_test runs it: a suite of its own, so the two
## halves run side by side).
func run_staged(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_staged_cards()
	_test_staged_rule()
	var parts: Array[Callable] = []
	for fight: Dictionary in STAGED:
		parts.append(_test_staged.bind(fight))
	parts.append(_test_toll_stays)
	parts.append(_test_slip_once.bind(false))
	parts.append(_test_slip_once.bind(true))
	return await _run(tree, parts)


## Each part in a world of its own, asked 了结 / 放过 as the shipped game asks.
func _run(tree: SceneTree, parts: Array[Callable]) -> Dictionary[String, Variant]:
	var before: int = BattlePace.after_knockout
	BattlePace.after_knockout = BattlePace.AfterKnockout.ASK
	for part: Callable in parts:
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


func _refused(spawn_fields: Dictionary, spared: Variant, falls_on_player: bool = false, said: String = "is called out to be beaten") -> bool:
	var npc: Dictionary = {"id": "t.officer", "legacy_source": "t/officer.c", "name": "武官", "aliases": ["officer"]}
	if falls_on_player:
		npc["capabilities"] = [String(NpcDefinition.CAPABILITY_AGGRESSIVE_ON_PLAYER_PRESENCE)]
	if spared != null:
		npc["spared"] = spared
	var spawn: Dictionary = {"id": "t.called", "npc": "t.officer", "map": "m", "zone": "z", "points": ["p"], "legacy_room": "t/r.c", "legacy_quantity": 1}
	spawn.merge(spawn_fields, true)
	var builder: ContentCatalogBuilder = ContentCatalogBuilder.new()
	builder.add_document({"npcs": [npc], "spawns": [spawn]}, "t")
	builder.build()
	return builder.errors().any(func(error: String) -> bool: return error.begins_with("t.spawns[0].npc: 't.officer' %s" % said))


## The eight cards of the story's own fights say it; none tells a line but the one who keeps the 卜风签, who
## lets it fall as he goes. And every spawn the story stands there whose fall writes a mark and whose NPC
## falls on whoever comes by says where it goes: two stay where they fell.
func _test_staged_cards() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	for id: StringName in STAGED_CARDS:
		var hooks: NpcHooks = catalog.npc(id).hooks()
		var keeper: bool = id == &"native.npc.niling_wind_diviner_head"
		_check(hooks != null and hooks.spared_leave and hooks.spared_mark.is_empty() and hooks.spared_mood.is_empty(), "%s: spared, gone with the fight" % id)
		_check(hooks != null and hooks.spared_line.is_empty() != keeper and (hooks.spared_drop == SLIP if keeper else hooks.spared_drop.is_empty()), "%s: %s" % [id, "the 卜风签 falls, and it is told" if keeper else "no line, nothing let fall"])
	var staged: Array[StringName] = []
	var stays: Array[StringName] = []
	for spawn: NpcSpawnDefinition in catalog.spawns():
		if not spawn.staged or spawn.resident or spawn.cleared_mark.is_empty() or not catalog.npc(spawn.npc_definition_id).has_capability(NpcDefinition.CAPABILITY_AGGRESSIVE_ON_PLAYER_PRESENCE):
			continue
		staged.append(spawn.spawn_id)
		var hooks: NpcHooks = catalog.npc(spawn.npc_definition_id).hooks()
		_check(hooks != null and hooks.spared_leave_said, "%s: its NPC says what becomes of it when spared" % spawn.spawn_id)
		if hooks != null and not hooks.spared_leave:
			stays.append(spawn.spawn_id)
	var fought: Array[StringName] = []
	for fight: Dictionary in STAGED:
		fought.append_array(fight["spawns"])
	_check(fought.all(func(id: StringName) -> bool: return staged.has(id)) and staged.size() >= 26, "the story's own fights are looked at (%d): %s" % [staged.size(), staged])
	_check(stays.size() == STAGED_STAYS.size() and STAGED_STAYS.all(func(id: StringName) -> bool: return stays.has(id)), "only 玄冥子 and the 柴税's two stay where they fell: %s" % [stays])
	var gate: NpcSpawnDefinition = catalog.spawn(&"niling.yard.gate_guards")
	_check(gate != null and gate.resident and not gate.cleared_mark.is_empty() and not staged.has(gate.spawn_id), "逆灵宫's two at the gate are the palace's own people: not asked")
	for id: StringName in STAGED_CARDS:
		_check(catalog.spawns().any(func(spawn: NpcSpawnDefinition) -> bool: return spawn.npc_definition_id == id and staged.has(spawn.spawn_id)), "%s stands on a stage of the story's" % id)


## The loader asks it of one the story stands there to be beaten, as of one a scene calls out.
func _test_staged_rule() -> void:
	var asked: String = "stands on the story's stage to be beaten"
	var room: String = "native: t" # the story's own spawn; an ES2 room's is a resident once it is staged
	var stage: Dictionary = {"legacy_room": room, "cleared_mark": "鬼卒退了", "present": {"mark": "来了"}, "until": {"mark": "鬼卒退了"}}
	var said: Array[bool] = []
	for spared: Variant in [null, {"mark": "鬼卒被放过"}, {"leave": true}, {"leave": false}]:
		said.append(_refused(stage, spared, true, asked))
	_check(said == [true, true, false, false], "on the stage, a cleared_mark, falls on the player: `spared.leave` said or refused: %s" % [said])
	for fields: Dictionary in [
		{"legacy_room": room, "cleared_mark": "鬼卒退了", "present": {"mark": "来了"}},
		{"legacy_room": room, "cleared_mark": "鬼卒退了", "until": {"mark": "鬼卒退了"}},
		{"legacy_room": room, "summoned": true, "cleared_mark": "鬼卒退了", "present": {"mark": "来了"}, "until": {"mark": "鬼卒退了"}},
	]:
		_check(_refused(fields, null, true, asked), "... with `present` alone, `until` alone, or called onto it: %s" % [fields.keys()])
	_check(not _refused(stage, null, false, asked), "one on the stage who falls on nobody (the fight is a scene's or a mood's) need not say")
	_check(not _refused({"legacy_room": room, "present": {"mark": "来了"}, "until": {"mark": "走了"}}, null, true, asked), "one on the stage whose fall writes no mark (a hostile house's guard) need not say")
	_check(not _refused({"legacy_room": room, "cleared_mark": "鬼卒退了"}, null, true, asked), "nor one on no stage")
	# A room's own people on the stage (an ES2 room's, or a native one's that says `resident`): a reset makes
	# them anew, they keep their post as every other of their house.
	_check(not _refused({"cleared_mark": "道士倒了", "until": {"mark": "散了"}}, null, true, asked), "an ES2 room's own people the story takes off one day need not say")
	_check(not _refused({"legacy_room": room, "resident": true, "cleared_mark": "道士倒了", "until": {"mark": "散了"}}, null, true, asked), "nor a native room's own (`resident`)")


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


## One of the story's own fights (STAGED): its people stand on their stage, fall on the player, each is
## spared; they are gone with the fight, the marks written; a hundred and fifty seconds on nobody has
## got up; out of the zone and back with the map never left (`away`), nobody falls on the player.
func _test_staged(tree: SceneTree, session: WorldSessionController, fight: Dictionary) -> void:
	var label: String = fight["label"]
	var zone_id: StringName = fight["zone"]
	var catalog: ContentCatalog = GameContent.catalog()
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	match String(fight.get("fixture", "")):
		"chapter5":
			# TEST-ONLY: the fifth chapter under way, the hollow not yet seen to.
			StoryFixtures.chapter4_kept(session)
			state.quests["main.chapter5#started"] = state.quests.size() + 1
		"inn":
			# TEST-ONLY: the fifth chapter done, the 海捕文书 out.
			StoryFixtures.chapter5_escorted(session)
	for mark: String in fight.get("marks", []):
		state.marks[mark] = 1 # TEST-ONLY: their stage (the spawns' `present`)
	session.record_journal()
	var points: Array[StringName] = []
	for spawn_id: StringName in fight["spawns"]:
		points.append_array(catalog.spawn(spawn_id).spawn_point_ids())
	# TEST-ONLY: onto their map from another one (the stage is judged as the player comes onto a map),
	# set down where the first of them stands.
	if MapPlaces.map_of(zone_id) == (session.active_map() as WorldMapController).map_id():
		MapPlaces.enter(session, &"snow.square", &"snow.square.inn_entry")
		await _settle(tree)
	var map: WorldMapController = MapPlaces.enter(session, zone_id, points[0])
	await _settle(tree)
	_check(map != null, "%s: there" % label)
	if map == null:
		return
	if fight.get("night", false):
		_check(points.all(func(point_id: StringName) -> bool: return MapPlaces.npc_at(session, point_id) == null or not MapPlaces.npc_at(session, point_id).exists_in_map), "%s: nobody by day" % label)
		_check(session.wait_until_phase([&"night"]), "%s: night falls" % label)
		await _settle(tree)
	var foes: Array[NpcRuntimeState] = []
	for point_id: StringName in points:
		var npc: NpcRuntimeState = MapPlaces.npc_at(session, point_id)
		if npc != null and npc.exists_in_map and npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE:
			foes.append(npc)
	_check(foes.size() == points.size(), "%s: all %d of them on their feet: %s" % [label, points.size(), _states(foes)])
	if foes.is_empty():
		return
	var joined: Array[NpcRuntimeState] = await _spare_all(tree, session, map, foes, label)
	for mark: String in fight["cleared"]:
		_check(state.marks.get(mark, 0) == 1, "%s: 「%s」 is written" % [label, mark])
	_check(foes.all(func(npc: NpcRuntimeState) -> bool: return not npc.exists_in_map and npc.has_flag(NpcDefinition.FLAG_GONE)), "%s: gone with the fight: %s" % [label, _states(foes)])
	# The place's own people who fell on the player with them, spared as well: they lie where they fell
	# (their cards say nothing of leaving), only the story's own are gone.
	_check(joined.size() == int(fight.get("joined", 0)), "%s: %d of the place's own fought beside them: %s" % [label, int(fight.get("joined", 0)), joined.map(func(npc: NpcRuntimeState) -> StringName: return npc.definition().definition_id)])
	_check(joined.all(func(npc: NpcRuntimeState) -> bool: return npc.exists_in_map and not npc.has_flag(NpcDefinition.FLAG_GONE) and npc.life_status == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS), "%s: the place's own lie where they fell: %s" % [label, _states(joined)])
	if fight.get("slip", false):
		# The one who keeps the 卜风签 lets it fall as he goes, and it is told. One lies there.
		var keeper: NpcHooks = catalog.npc(&"native.npc.niling_wind_diviner_head").hooks()
		_check(_lying(session, map, SLIP) == 1, "%s: one 卜风签 lies by the altar: %d" % [label, _lying(session, map, SLIP)])
		_check(not keeper.spared_line.is_empty() and ui.log_lines().any(func(line: String) -> bool: return line.contains(keeper.spared_line.left(12))), "%s: his going is told: %s" % [label, ui.log_lines().slice(-4)])
	await _pass(tree, session, 150)
	_check(not session.combat_encounter_coordinator().has_active_encounter() and foes.all(func(npc: NpcRuntimeState) -> bool: return not npc.exists_in_map), "%s: 150 s on, nobody has got up: %s" % [label, _states(foes)])
	_check(joined.all(func(npc: NpcRuntimeState) -> bool: return npc.exists_in_map and npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE), "%s: the place's own are on their feet again, as ever: %s" % [label, _states(joined)])
	if fight.get("slip", false):
		# And the player walks over and picks it up, as anything on the ground.
		var slip: StringName = map.floor_item_of(SLIP, zone_id)
		var view: WorldFloorItemView = null if slip.is_empty() else map.floor_items.floor_item_view(slip)
		var beside: bool = view != null and map.place_player(zone_id, MapPlaces.spot(map, zone_id, view.global_position, 48.0))
		await tree.physics_frame
		await tree.physics_frame
		_check(beside and map.select_floor_item(slip) and map.take_selected_floor_item() == FloorItemPickup.Outcome.TAKEN, "%s: the 卜风签 picked up" % label)
		_check(session.player_held_item_ids().get(SLIP, false) == true and _lying(session, map, SLIP) == 0, "%s: in the player's hands, none left on the ground" % label)
	var away_zone_id: StringName = fight.get("away", &"")
	if away_zone_id.is_empty():
		return
	_check(await MapPlaces.drive_to_zone(tree, map, away_zone_id) and await MapPlaces.drive_to_zone(tree, map, zone_id) and session.active_map() == map, "%s: out into %s and back, the map never left" % [label, away_zone_id])
	MapPlaces.release()
	_check(not await _fight_comes(tree, session, map), "%s: back there, nobody falls on the player" % label)


## One whose card says it stays (`leave: false`): the 柴税's two on the 老松岭's south slope, ES2's bandit.
## The player's word starts the fight, each is spared, the bend's mark is written; they lie where they
## fell, are up again within a hundred and fifty seconds — and let the player be (the card's
## `ignores_when` in those pines once 柴税的喽啰倒了 holds). The stage takes them off as the player next
## comes onto the slope.
func _test_toll_stays(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	state.roads["oldpine.south_slope/toll"] = 1 # TEST-ONLY: what the road has today
	state.marks["跟柴税的喽啰动了手"] = 1 # TEST-ONLY: as the word 「把手从他身上拿开。」 writes it
	session.record_journal()
	var slope: WorldMapController = MapPlaces.enter(session, TOLL_PINES, &"oldpine.south_slope.pines.bandit.1")
	await _settle(tree)
	var foes: Array[NpcRuntimeState] = []
	for point_id: StringName in GameContent.catalog().spawn(&"native.south_slope.toll_bandits").spawn_point_ids():
		var npc: NpcRuntimeState = MapPlaces.npc_at(session, point_id)
		if npc != null and npc.exists_in_map and npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE:
			foes.append(npc)
	_check(slope != null and foes.size() == 2, "柴税: the two at the bend: %s" % [_states(foes)])
	if slope == null or foes.size() != 2:
		return
	await _spare_all(tree, session, slope, foes, "柴税")
	_check(state.marks.get("柴税的喽啰倒了", 0) == 1, "柴税: the bend's mark is written")
	_check(foes.all(func(npc: NpcRuntimeState) -> bool: return npc.exists_in_map and not npc.has_flag(NpcDefinition.FLAG_GONE) and npc.life_status == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS), "柴税: they lie where they fell: %s" % [_states(foes)])
	await _pass(tree, session, 150)
	_check(foes.all(func(npc: NpcRuntimeState) -> bool: return npc.exists_in_map and npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE), "柴税: 150 s on they are up again: %s" % [_states(foes)])
	# Down to the terraces and back beside them: whoever fought may start again once the player has left
	# their zone (WorldMapHostilities.forget_spent(), ES2's init() on coming into the room) — so what
	# keeps these two off the player now is their card alone.
	_check(await MapPlaces.drive_to_zone(tree, slope, TOLL_AWAY) and await MapPlaces.drive_to_zone(tree, slope, TOLL_PINES) and session.active_map() == slope, "柴税: down to the terraces and back, the slope never left")
	MapPlaces.release()
	var first: WorldCharacterBody2D = slope.npcs.runtime_body_for_character(foes[0].character_id)
	_check(first != null and slope.place_player(TOLL_PINES, MapPlaces.spot(slope, TOLL_PINES, first.global_position, 96.0)), "柴税: beside them again") # TEST-ONLY: the last steps up the road
	await _settle(tree)
	_check(foes.all(func(npc: NpcRuntimeState) -> bool: return not slope.hostilities.spent.has(npc.character_id)), "柴税: they are free to start a fight again: %s" % [slope.hostilities.spent.keys()])
	_check(foes.all(func(npc: NpcRuntimeState) -> bool: return slope.hostilities._ignored(npc)), "柴税: and their card lets the player be in these pines")
	_check(not await _fight_comes(tree, session, slope), "柴税: nobody falls on the player")
	MapPlaces.enter(session, &"snow.square", &"snow.square.inn_entry") # TEST-ONLY: off the slope
	await _settle(tree)
	slope = MapPlaces.enter(session, TOLL_PINES, &"oldpine.south_slope.pines.north_entry") # TEST-ONLY: and back
	await _settle(tree)
	_check(slope != null and foes.all(func(npc: NpcRuntimeState) -> bool: return not npc.exists_in_map) and not await _fight_comes(tree, session, slope), "柴税: the next time on the slope they are gone: %s" % [_states(foes)])


## The 卜风签 falls once, whatever becomes of the one who keeps it: finished (了结), he goes up in smoke and
## it lies by the altar; spared, it falls as the choice is made — and should he die after all before the
## fight is over (`dies`: a blow from elsewhere as he lies there), no second one falls. His two men are
## spared; the marks are written either way.
func _test_slip_once(tree: SceneTree, session: WorldSessionController, dies: bool) -> void:
	var label: String = "卜风签，放过后又死" if dies else "卜风签，了结"
	var state: CharacterState = session.player_runtime().state
	state.marks["皇城一章"] = 1 # TEST-ONLY: their stage
	session.record_journal()
	var points: Array[StringName] = []
	for spawn_id: StringName in [&"lancheng.diviner_altar.diviners", &"lancheng.diviner_altar.head"]:
		points.append_array(GameContent.catalog().spawn(spawn_id).spawn_point_ids())
	var map: WorldMapController = MapPlaces.enter(session, ALTAR, points[0])
	await _settle(tree)
	var keeper: NpcRuntimeState = null
	var men: Array[NpcRuntimeState] = []
	for point_id: StringName in points:
		var npc: NpcRuntimeState = MapPlaces.npc_at(session, point_id)
		if npc == null or not npc.exists_in_map:
			continue
		if npc.definition().definition_id == KEEPER:
			keeper = npc
		else:
			men.append(npc)
	_check(map != null and keeper != null and men.size() == 2 and _lying(session, map, SLIP) == 0, "%s: the three at the altar, no 卜风签 on the ground" % label)
	if map == null or keeper == null:
		return
	var player: WorldPlayerRuntimeState = session.player_runtime()
	player.state.vitality = CharacterResourceState.new(1000000, 1000000, 1000000) # TEST-ONLY
	player.state.essence = CharacterResourceState.new(1000000, 1000000, 1000000) # TEST-ONLY
	player.state.progression.combat_experience = 10000000 # TEST-ONLY
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	_check(await _fight_comes(tree, session, map), "%s: they fall on the player" % label)
	if not coordinator.has_active_encounter():
		return
	coordinator.set_manual_turns(false) # TEST-ONLY
	keeper.character_state.vitality.current = -1 # TEST-ONLY: down at the next look
	coordinator.advance_scheduler(0.0)
	_check(coordinator.held_victims().has(keeper.character_id), "%s: he falls, 了结 / 放过 is asked" % label)
	if dies:
		_check(coordinator.spare_downed(keeper.character_id) and _lying(session, map, SLIP) == 1, "%s: spared, the 卜风签 falls: %d" % [label, _lying(session, map, SLIP)])
		keeper.character_state.vitality.current = -1 # TEST-ONLY: struck again as he lies there
		coordinator.advance_scheduler(0.0)
	else:
		_check(coordinator.finish_downed(keeper.character_id), "%s: 了结" % label)
		# The player's own blows end him (the fight goes on round by round; whoever of his men falls
		# meanwhile waits for the choice below).
		var blows: int = 0
		while keeper.life_status != CharacterRuntimeLifeStatus.Value.DEAD and coordinator.has_active_encounter() and blows < 30:
			coordinator.advance_scheduler(1.0)
			blows += 1
	_check(keeper.life_status == CharacterRuntimeLifeStatus.Value.DEAD and not keeper.exists_in_map, "%s: he is dead, up in smoke: %s" % [label, _states([keeper])])
	_check(_lying(session, map, SLIP) == 1, "%s: one 卜风签 lies by the altar: %d" % [label, _lying(session, map, SLIP)])
	for man: NpcRuntimeState in men:
		man.character_state.vitality.current = -1 # TEST-ONLY: down at the next look
		coordinator.advance_scheduler(0.0)
		coordinator.spare_downed(man.character_id)
	var rounds: int = 0
	while coordinator.has_active_encounter() and rounds < 30:
		coordinator.advance_scheduler(1.0)
		rounds += 1
	session.shared_ui().dismiss_current_panel()
	await _settle(tree)
	session.record_journal()
	_check(not coordinator.has_active_encounter() and men.all(func(npc: NpcRuntimeState) -> bool: return not npc.exists_in_map and npc.has_flag(NpcDefinition.FLAG_GONE)), "%s: the fight over, his two men gone with it: %s" % [label, _states(men)])
	_check(_lying(session, map, SLIP) == 1, "%s: still one 卜风签 on the ground: %d" % [label, _lying(session, map, SLIP)])
	_check(state.marks.get("卜风坛的领头倒了", 0) == 1 and state.marks.get("卜风坛的道士倒了", 0) == 1, "%s: both marks are written" % label)


## The fight opens; each foe falls, the card asks, 放过 is taken; the fight ends with the last. Whoever
## else of the place fell on the player in the same fight (进门一起上) falls and is spared the same way:
## those are returned.
func _spare_all(tree: SceneTree, session: WorldSessionController, map: WorldMapController, foes: Array[NpcRuntimeState], label: String) -> Array[NpcRuntimeState]:
	var player: WorldPlayerRuntimeState = session.player_runtime()
	player.state.vitality = CharacterResourceState.new(1000000, 1000000, 1000000) # TEST-ONLY
	player.state.essence = CharacterResourceState.new(1000000, 1000000, 1000000) # TEST-ONLY
	player.state.progression.combat_experience = 10000000 # TEST-ONLY
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	var joined: Array[NpcRuntimeState] = []
	_check(await _fight_comes(tree, session, map), "%s: they fall on the player" % label)
	if not coordinator.has_active_encounter():
		return joined
	coordinator.set_manual_turns(false) # TEST-ONLY
	for participant: CombatParticipant in coordinator.active_encounter().participants():
		var other: NpcRuntimeState = map.npcs.find_resident_npc(participant.participant_id)
		if other != null and not foes.has(other) and other.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and other.definition().has_capability(NpcDefinition.CAPABILITY_AGGRESSIVE_ON_PLAYER_PRESENCE):
			joined.append(other)
	var asked: int = 0
	var spared: int = 0
	for foe: NpcRuntimeState in foes + joined:
		foe.character_state.vitality.current = -1 # TEST-ONLY: down at the next look
		coordinator.advance_scheduler(0.0)
		if foe.life_status == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS and coordinator.held_victims().has(foe.character_id):
			asked += 1
		if coordinator.spare_downed(foe.character_id):
			spared += 1
	_check(asked == foes.size() + joined.size() and spared == asked, "%s: each falls, 了结 / 放过 is asked (%d) and 放过 taken (%d) of %d" % [label, asked, spared, foes.size() + joined.size()])
	var rounds: int = 0
	while coordinator.has_active_encounter() and rounds < 30:
		coordinator.advance_scheduler(1.0)
		rounds += 1
	session.shared_ui().dismiss_current_panel()
	await _settle(tree)
	session.record_journal()
	_check(not coordinator.has_active_encounter(), "%s: the fight is over with the last of them (%d rounds)" % [label, rounds])
	return joined


## Off the map for good (WorldMapNpcs.leave_for_good()), none of their spawn left standing or lying.
func _gone(map: WorldMapController, foes: Array[NpcRuntimeState], spawn_id: StringName) -> bool:
	return not foes.is_empty() and map.npcs.standing_of(spawn_id).is_empty() and foes.all(func(npc: NpcRuntimeState) -> bool:
		return not npc.exists_in_map and npc.has_flag(NpcDefinition.FLAG_GONE))


## How many of `definition_id` lie on the map's ground.
func _lying(session: WorldSessionController, map: WorldMapController, definition_id: StringName) -> int:
	var count: int = 0
	for item_id: StringName in map.floor_item_ids():
		var item: ItemInstance = session.item_instance_index().resolve(item_id)
		if item != null and item.item_definition_id == definition_id:
			count += 1
	return count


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
