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
##
## DECISIONS「退场的话」 (owner 2026-12-24「都照推荐」): nobody goes without a word. Every card that leaves
## tells a `line`, and one that stands somewhere as several a `line_many`; as the fight ends each kind
## of those who go is told once, in the form for one or for several (every fight here looks:
## _told_once()). `run_parting` (the suite spared_parting_test): the 尚书府's 信使 and the 地牢's day
## jailer let their own letter and key fall when spared and go; the card of one lying there says
## 放过后会离开.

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
## Those who let their own thing fall as they are spared and go (`run_parting`): where they stand, the
## marks of their stage, what falls, the mark their fall writes either way, a way out of their room
## (`bars`: one the jailer barred as long as he stood there), the mood in which 放过 leaves them as
## they were (`not_in_mood`).
const COURIER: Dictionary = {
	"label": "信使", "zone": &"city.shangshu.xiaowu", "point": &"city.shangshu.xiaowu.courier.1", "marks": ["湖底一章"],
	"card": &"native.npc.niling_courier", "item": &"native:city/courier_letter", "mark": "小屋的信使倒了",
}
const WARD: Dictionary = {
	"label": "白天的狱卒", "zone": &"niling.corridor", "point": &"niling.corridor.ward.1", "marks": ["林忌说了地牢"], "undercover": true,
	"card": &"native.npc.niling_jailer_ward", "item": &"native:niling/cell_key", "bars": &"niling.cell_huo", "not_in_mood": "drunk",
}

## Longer than any part lasts: the pause before one's next stroll (`_run`).
const NO_STROLL_MS: int = 1_000_000_000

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


## DECISIONS「退场的话」 (spared_parting_test runs it): what the cards and the loader say of parting words;
## the 信使 and the day jailer, each spared (their own thing falls, they go and it is told), spared and
## dead after all (no second one), the 信使 finished as before; the day jailer dead drunk, whom 放过
## leaves as he was; of two 汉子 one finished and one spared (told of one), with the card of the one
## lying there.
func run_parting(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_parting_cards()
	_test_parting_rule()
	return await _run(tree, [
		_test_lets_fall.bind(COURIER, "spared"), _test_lets_fall.bind(COURIER, "dies"), _test_lets_fall.bind(COURIER, "finished"),
		_test_lets_fall.bind(WARD, "spared"), _test_lets_fall.bind(WARD, "dies"), _test_drunk_stays,
		_test_one_of_two,
	])


## Each part in a world of its own, asked 了结 / 放过 as the shipped game asks. Nobody strolls
## (DECISIONS「街上的人会动」): the parts pass world time by hand and stop it for their walks, and one
## stopped half-way through a stroll can stand across the only way there is (the 老农 in the five
## cells between 老松岭南坡's road and its terraces). The rest of what people do is as shipped.
func _run(tree: SceneTree, parts: Array[Callable]) -> Dictionary[String, Variant]:
	var before: int = BattlePace.after_knockout
	BattlePace.after_knockout = BattlePace.AfterKnockout.ASK
	var idle: NpcIdleTuning = GameContent.catalog().pacing().npc_idle
	var pauses: Vector2i = Vector2i(idle.pause_min_ms, idle.pause_max_ms)
	idle.pause_min_ms = NO_STROLL_MS # TEST-ONLY, put back below
	idle.pause_max_ms = NO_STROLL_MS
	for part: Callable in parts:
		var session: WorldSessionController = await _session(tree)
		await part.call(tree, session)
		_fight_out(session)
		session.free()
		await tree.process_frame
	idle.pause_min_ms = pauses.x
	idle.pause_max_ms = pauses.y
	BattlePace.after_knockout = before
	return {"assertions": _count, "failures": _failures.duplicate()}


## The seven cards say it, each with what is told as it goes (庾家's steward is no summoned one: he stands on
## the street with the three his word calls); every other one called out to be beaten says where it goes.
func _test_cards() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	for id: StringName in [
		&"native.npc.site_officer_fighting", &"native.npc.night_watch_fighting", &"native.npc.ronin_fighting",
		&"native.npc.yu_henchman", &"native.npc.yu_steward", &"native.npc.road_robber", &"native.npc.niling_taoist_lake",
	]:
		var hooks: NpcHooks = catalog.npc(id).hooks()
		_check(hooks != null and hooks.spared_leave and not hooks.spared_line.is_empty() and hooks.spared_mark.is_empty() and hooks.spared_mood.is_empty() and hooks.spared_drop.is_empty(), "%s: spared, gone with the fight and a word of it, nothing else" % id)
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
	for spared: Variant in [null, {"mark": "武官被放过"}, {"leave": true, "line": "武官走了。"}, {"leave": false}]:
		said.append(_refused({"summoned": true, "cleared_mark": "武官倒了"}, spared))
	_check(said == [true, true, false, false], "summoned, a cleared_mark, no until: `spared.leave` said or refused: %s" % [said])
	_check(not _refused({"cleared_mark": "武官倒了"}, null), "one who stands there from the start (a resident) need not say")
	_check(not _refused({"summoned": true}, null), "one called in who clears nothing and falls on nobody (one to stand beside the player) need not say")
	# No mark of their own, and they fall on whoever comes by (福林大街's 打手, the road's 汉子): the same.
	said.clear()
	for spared: Variant in [null, {"mark": "打手被放过"}, {"leave": true, "line": "打手走了。"}, {"leave": false}]:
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


func _refused(spawn_fields: Dictionary, spared: Variant, falls_on_player: bool = false, said: String = "is called out to be beaten", card: Dictionary = {}) -> bool:
	var npc: Dictionary = {"id": "t.officer", "legacy_source": "t/officer.c", "name": "武官", "aliases": ["officer"]}
	npc.merge(card)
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


## The eight cards of the story's own fights say it, each with what is told as it goes; only the one who
## keeps the 卜风签 lets something fall. And every spawn the story stands there whose fall writes a mark and
## whose NPC falls on whoever comes by says where it goes: two stay where they fell.
func _test_staged_cards() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	for id: StringName in STAGED_CARDS:
		var hooks: NpcHooks = catalog.npc(id).hooks()
		var keeper: bool = id == &"native.npc.niling_wind_diviner_head"
		_check(hooks != null and hooks.spared_leave and hooks.spared_mark.is_empty() and hooks.spared_mood.is_empty(), "%s: spared, gone with the fight" % id)
		_check(hooks != null and not hooks.spared_line.is_empty() and (hooks.spared_drop == SLIP if keeper else hooks.spared_drop.is_empty()), "%s: %s" % [id, "the 卜风签 falls, and it is told" if keeper else "a word of its going, nothing let fall"])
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
	for spared: Variant in [null, {"mark": "鬼卒被放过"}, {"leave": true, "line": "鬼卒退了。"}, {"leave": false}]:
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
	_beside_told_once(session, &"native.npc.huaiyang_rider", riders.size(), "工地")
	_beside_came_once(session, &"native.npc.huaiyang_rider", riders.size(), "工地")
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
	_check(hall.npcs.standing_of(&"fanfang.shield_yard.swordsmen_beside").is_empty(), "铁盾会: the three who stood beside the player are gone home")
	_beside_told_once(session, &"native.npc.shield_swordsman", 3, "铁盾会")
	_beside_came_once(session, &"native.npc.shield_swordsman", 3, "铁盾会")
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
	_check(hooks != null and hooks.spared_leave and not hooks.spared_line.is_empty() and hooks.spared_line_many.is_empty(), "管事: his card says he leaves when spared, and tells it of the one of him")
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


## Every card that leaves when spared tells it, and one that stands somewhere as several tells it of
## several; the four 鬼卒 cards tell the same, so 鬼卒 of two cards going together are told once.
func _test_parting_cards() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var leaving: int = 0
	for npc: NpcDefinition in catalog.npcs():
		var hooks: NpcHooks = npc.hooks()
		if hooks == null or not hooks.spared_leave:
			continue
		leaving += 1
	_check(leaving >= 32, "the cards that leave when spared (each with its line: the loader asks): %d" % leaving)
	var several: Dictionary[StringName, bool] = {}
	for spawn: NpcSpawnDefinition in catalog.spawns():
		var hooks: NpcHooks = catalog.npc(spawn.npc_definition_id).hooks()
		if spawn.quantity < 2 or hooks == null or not hooks.spared_leave:
			continue
		several[spawn.npc_definition_id] = true
		_check(not hooks.spared_line_many.is_empty() and hooks.spared_line_many != hooks.spared_line, "%s (%d of %s): told of several in its own words" % [spawn.spawn_id, spawn.quantity, spawn.npc_definition_id])
	_check(several.size() >= 15 and several.has(&"native.npc.slope_digger") and not several.has(&"native.npc.yu_steward"), "the cards that stand as several: %s" % [several.keys()])
	var ghoul: NpcHooks = catalog.npc(&"native.npc.hell_runner").hooks()
	for id: StringName in [&"native.npc.hell_runner_finale", &"native.npc.hell_runner_tomb", &"native.npc.tomb_night_ghoul"]:
		var hooks: NpcHooks = catalog.npc(id).hooks()
		_check(hooks.spared_line == ghoul.spared_line and hooks.spared_line_many == ghoul.spared_line_many, "%s tells what every 鬼卒 tells" % id)
	for who: Dictionary in [COURIER, WARD]:
		var hooks: NpcHooks = catalog.npc(who["card"]).hooks()
		_check(hooks != null and hooks.spared_leave and hooks.spared_drop == who["item"] and hooks.spared_mark == String(who.get("mark", "")) and not hooks.spared_line.is_empty(), "%s: spared, its thing falls and it goes, told" % who["label"])
		_check(hooks != null and hooks.die_item_id.is_empty(), "%s: it is the one it carries that falls (no die_carries)" % who["label"])
		_check(hooks != null and hooks.spared_not_in_mood == String(who.get("not_in_mood", "")), "%s: the mood in which 放过 leaves him as he was: 「%s」" % [who["label"], "" if hooks == null else hooks.spared_not_in_mood])


## The reader and the loader ask for the words.
func _test_parting_rule() -> void:
	var errors: Array[String] = []
	NpcHooks.from_record(ContentRecordReader.new({"spared": {"leave": true}}, "t", errors))
	_check(errors.size() == 1 and errors[0].contains("leave tells a line"), "`leave` with no `line` is refused: %s" % [errors])
	errors.clear()
	NpcHooks.from_record(ContentRecordReader.new({"spared": {"mark": "m", "line_many": "都走了。"}}, "t", errors))
	_check(errors.size() == 1 and errors[0].contains("line_many goes with line"), "`line_many` with no `line` is refused: %s" % [errors])
	errors.clear()
	var one: NpcHooks = NpcHooks.from_record(ContentRecordReader.new({"spared": {"leave": true, "line": "走了。"}}, "t", errors))
	var both: NpcHooks = NpcHooks.from_record(ContentRecordReader.new({"spared": {"leave": true, "line": "走了。", "line_many": "都走了。"}}, "t", errors))
	_check(errors.is_empty() and one != null and both != null, "a line, and a line of several, read: %s" % [errors])
	if one != null and both != null:
		_check(both.parting_line(1) == "走了。" and both.parting_line(2) == "都走了。" and both.parting_line(6) == "都走了。", "of one the line, of two or more the line of several")
		_check(one.parting_line(1) == "走了。" and one.parting_line(3) == "走了。", "a card with no line of several tells its line once")
	errors.clear()
	var moody: Dictionary = {"moods": {"drunk": {"title": "醉倒在地"}}}
	NpcHooks.from_record(ContentRecordReader.new(moody.merged({"spared": {"leave": true, "line": "走了。", "not_in_mood": "asleep"}}), "t", errors))
	_check(errors.size() == 1 and errors[0].contains("not_in_mood 'asleep' is none of its moods"), "`not_in_mood` of a mood it has not is refused: %s" % [errors])
	errors.clear()
	NpcHooks.from_record(ContentRecordReader.new(moody.merged({"spared": {"mark": "m", "only_in_mood": "drunk", "not_in_mood": "drunk"}}), "t", errors))
	_check(errors.size() == 1 and errors[0].contains("name the same mood"), "only in and not in the same mood is refused: %s" % [errors])
	errors.clear()
	var sober: NpcHooks = NpcHooks.from_record(ContentRecordReader.new(moody.merged({"spared": {"leave": true, "line": "走了。", "not_in_mood": "drunk"}}), "t", errors))
	_check(errors.is_empty() and sober != null and sober.spared_not_in_mood == "drunk", "`not_in_mood` of one of its moods is read: %s" % [errors])
	# Those who fight beside the player: the same of their going home.
	errors.clear()
	NpcHooks.from_record(ContentRecordReader.new({"fights_beside_player": true, "fights_beside_leaves_many": "都回去了。"}, "t", errors))
	_check(errors.size() == 1 and errors[0].contains("goes with fights_beside_leaves"), "a helper's line of several with no line is refused: %s" % [errors])
	errors.clear()
	NpcHooks.from_record(ContentRecordReader.new({"fights_beside_leaves_many": "都回去了。"}, "t", errors))
	_check(errors.size() == 1 and errors[0].contains("only one that fights beside the player"), "... and on one who does not fight beside the player: %s" % [errors])
	errors.clear()
	var plain: NpcHooks = NpcHooks.from_record(ContentRecordReader.new({"fights_beside_player": true}, "t", errors))
	var rider: NpcHooks = NpcHooks.from_record(ContentRecordReader.new({"fights_beside_player": true, "fights_beside_leaves": "{npc}回去了。"}, "t", errors))
	var riders: NpcHooks = NpcHooks.from_record(ContentRecordReader.new({"fights_beside_player": true, "fights_beside_leaves": "{npc}回去了。", "fights_beside_leaves_many": "都回去了。"}, "t", errors))
	_check(errors.is_empty() and plain != null and rider != null and riders != null, "a helper with no line, a line, a line of several: read: %s" % [errors])
	if plain != null and rider != null and riders != null:
		_check(riders.beside_parting_line(1) == "{npc}回去了。" and riders.beside_parting_line(2) == "都回去了。" and riders.beside_parting_line(6) == "都回去了。", "helpers: of one the line, of two or more the line of several")
		_check(rider.beside_parting_line(1) == "{npc}回去了。" and rider.beside_parting_line(3) == "{npc}回去了。" and plain.beside_parting_line(1).is_empty() and plain.beside_parting_line(3).is_empty(), "helpers: with no line of several the line; with none, the plain words")
	var called: String = "is called here as several and fights beside the player"
	var beside: Dictionary = {"fights_beside_player": true, "fights_beside_leaves": "{npc}回去了。"}
	var both_lines: Dictionary = beside.merged({"fights_beside_leaves_many": "都回去了。"})
	var two_called: Dictionary = {"points": ["p", "q"], "legacy_quantity": 2, "summoned": true}
	_check(_refused(two_called, null, false, called, beside) and _refused(two_called, null, false, called, {"fights_beside_player": true}), "two called to the player's side with no line of several: refused")
	_check(not _refused(two_called, null, false, called, both_lines), "... with one: read")
	_check(not _refused({"summoned": true}, null, false, called, beside) and not _refused({"points": ["p", "q"], "legacy_quantity": 2}, null, false, called, beside), "one called alone, or two who stand there uncalled, need none")
	var asked: String = "stands here as several and leaves when spared"
	var two: Dictionary = {"points": ["p", "q"], "legacy_quantity": 2}
	_check(_refused(two, {"leave": true, "line": "走了。"}, false, asked), "two of a card that leaves with no line of several: refused")
	_check(not _refused(two, {"leave": true, "line": "走了。", "line_many": "都走了。"}, false, asked), "... with one: read")
	_check(not _refused({}, {"leave": true, "line": "走了。"}, false, asked), "one of them alone needs none")
	_check(not _refused(two, {"leave": false}, false, asked) and not _refused(two, {"mark": "m"}, false, asked) and not _refused(two, null, false, asked), "nor two who stay where they fell")


## One who carries a thing the story needs (WHO: the 尚书府's 信使 and his 密信, the 地牢's day jailer and
## his key) falls on the player and is knocked down. `fate`:
## - "spared": the thing he carries lies at his feet as the choice is made (his own: none is left on
##   him), the mark is written; with the fight he is gone for good and it is told, once; a hundred and
##   fifty seconds on nobody has got up; the way he barred is free; the thing is picked up.
## - "dies": spared, then struck again as he lies there: dead, and still one on the ground.
## - "finished": 了结 — as before this package (the 信使 goes up in smoke, his letter on the floor).
## Before, spared, he kept it, lay there, came to and fell on the player again: only killing him gave it.
func _test_lets_fall(tree: SceneTree, session: WorldSessionController, who: Dictionary, fate: String) -> void:
	var label: String = "%s（%s）" % [who["label"], fate]
	var item: StringName = who["item"]
	var zone_id: StringName = who["zone"]
	var state: CharacterState = session.player_runtime().state
	var found: Array = await _on_stage(tree, session, who, label)
	if found.is_empty():
		return
	var map: WorldMapController = found[0]
	var npc: NpcRuntimeState = found[1]
	var in_world: int = _in_world(session, item)
	var bars: StringName = who.get("bars", &"")
	if not bars.is_empty():
		_check(map._exit_refusal(zone_id, bars) != null, "%s: on his feet he bars the way into %s" % [label, bars])
	if not await _knocked_down(tree, session, map, npc, label):
		return
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	var hooks: NpcHooks = npc.definition().hooks()
	if fate == "finished":
		_check(coordinator.finish_downed(npc.character_id), "%s: 了结" % label)
	else:
		_check(coordinator.spare_downed(npc.character_id), "%s: 放过" % label)
		_check(_lying(session, map, item) == 1 and _carried_by(session, map, npc, item) == 0, "%s: his own %s lies at his feet, none left on him (%d on the ground, %d on him)" % [label, item, _lying(session, map, item), _carried_by(session, map, npc, item)])
		if who.has("mark"):
			_check(state.marks.get(who["mark"], 0) == 1, "%s: 「%s」 is written as he is spared" % [label, who["mark"]])
		if fate == "dies":
			npc.character_state.vitality.current = -1 # TEST-ONLY: struck again as he lies there
			coordinator.advance_scheduler(0.0)
	var rounds: int = 0
	while coordinator.has_active_encounter() and rounds < 40:
		coordinator.advance_scheduler(1.0)
		rounds += 1
	session.shared_ui().dismiss_current_panel()
	await _settle(tree)
	session.record_journal()
	_check(not coordinator.has_active_encounter(), "%s: the fight is over (%d rounds)" % [label, rounds])
	var lines: Array[String] = session.shared_ui().log_lines()
	if fate == "spared":
		_check(not npc.exists_in_map and npc.has_flag(NpcDefinition.FLAG_GONE), "%s: gone with the fight, for good: %s" % [label, _states([npc])])
		_check(_times(lines, hooks.spared_line) == 1, "%s: his going is told once: %s" % [label, lines.slice(-4)])
	else:
		_check(npc.life_status == CharacterRuntimeLifeStatus.Value.DEAD and not npc.has_flag(NpcDefinition.FLAG_GONE), "%s: he is dead, he did not walk off: %s" % [label, _states([npc])])
		_check(_times(lines, hooks.spared_line) == 0, "%s: nothing is told of his going" % label)
		if who.has("mark"):
			_check(state.marks.get(who["mark"], 0) == 1, "%s: 「%s」 is written" % [label, who["mark"]])
	# His own, whatever became of him: on the ground (one 了结 who leaves a corpse keeps it on his body),
	# and none made — as many in the whole world as before the fight.
	var on_ground: int = _lying(session, map, item)
	_check(on_ground == (1 if fate != "finished" or hooks.vanishes else 0), "%s: one %s on the ground: %d" % [label, item, on_ground])
	_check(_in_world(session, item) == in_world, "%s: no %s was made: %d in the world, %d before the fight" % [label, item, _in_world(session, item), in_world])
	if not bars.is_empty():
		_check(map._exit_refusal(zone_id, bars) == null, "%s: the way into %s is free" % [label, bars])
	if fate != "spared":
		return
	await _pass(tree, session, 150)
	_check(not coordinator.has_active_encounter() and not npc.exists_in_map, "%s: 150 s on, nobody has got up" % label)
	var lying: StringName = map.floor_item_of(item, zone_id)
	var view: WorldFloorItemView = null if lying.is_empty() else map.floor_items.floor_item_view(lying)
	var beside: bool = view != null and map.place_player(zone_id, MapPlaces.spot(map, zone_id, view.global_position, 48.0))
	await tree.physics_frame
	await tree.physics_frame
	_check(beside and map.select_floor_item(lying) and map.take_selected_floor_item() == FloorItemPickup.Outcome.TAKEN, "%s: the %s picked up" % [label, item])
	_check(session.player_held_item_ids().get(item, false) == true and _lying(session, map, item) == 0, "%s: in the player's hands, none left on the ground" % label)
	MapPlaces.enter(session, &"snow.square", &"snow.square.inn_entry") # TEST-ONLY: away
	await _settle(tree)
	map = MapPlaces.enter(session, zone_id, who["point"]) # TEST-ONLY: and back onto his stage
	await _settle(tree)
	_check(not await _fight_comes(tree, session, map) and (MapPlaces.npc_at(session, who["point"]) == null or not MapPlaces.npc_at(session, who["point"]).exists_in_map), "%s: back from another map, he is not there" % label)


## The day jailer dead drunk (the wine, or the 蒙汗药 in his jar: mood `drunk`) is as he was before this
## package: the story has the key off his belt already, and he scrambles nowhere (`spared.not_in_mood`).
## Knocked down, his card says when he comes to; spared, nothing falls, he keeps what he carries,
## nothing is told and he lies where he fell.
func _test_drunk_stays(tree: SceneTree, session: WorldSessionController) -> void:
	var label: String = "醉倒的狱卒"
	var item: StringName = WARD["item"]
	var found: Array = await _on_stage(tree, session, WARD, label)
	if found.is_empty():
		return
	var map: WorldMapController = found[0]
	var npc: NpcRuntimeState = found[1]
	var hooks: NpcHooks = npc.definition().hooks()
	_check(npc.spared_hooks() == hooks, "%s: sober, 放过 would change him" % label)
	npc.put_in_mood(hooks.moods["drunk"]) # TEST-ONLY: as the wine leaves him
	session.player_runtime().state.marks["灌醉了狱卒"] = 1 # TEST-ONLY
	_check(npc.has_flag(&"mood/drunk") and npc.spared_hooks() == null, "%s: drunk, 放过 changes nothing of him" % label)
	var in_world: int = _in_world(session, item)
	if not await _knocked_down(tree, session, map, npc, label):
		return
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	var ui: BattlePresentationController = session.get_node("BattlePresentationLayer/BattleSurface")
	ui.refresh_projection()
	await tree.process_frame
	var hud: BattleHud = ui.hud
	var asked: bool = hud.asks_downed() and hud.theirs.who != null and hud.theirs.who.participant_id == npc.character_id
	var shown: String = hud.downed_note.text if asked else ""
	_check(shown.begins_with("约 ") and shown.ends_with(" 秒后醒来"), "%s: under 了结 / 放过, when he comes to: %s" % [label, shown])
	if asked:
		_check(not hud.spare_button.tooltip_text.contains("就走"), "%s: 放过 does not say he goes: %s" % [label, hud.spare_button.tooltip_text])
	_check(coordinator.spare_downed(npc.character_id), "%s: 放过" % label)
	_check(_lying(session, map, item) == 0 and _carried_by(session, map, npc, item) == 1, "%s: nothing falls, his %s stays on him (%d on the ground, %d on him)" % [label, item, _lying(session, map, item), _carried_by(session, map, npc, item)])
	_check(not npc.has_flag(NpcDefinition.FLAG_LEAVES_WHEN_FREE) and not npc.has_flag(NpcDefinition.FLAG_DROPPED_WHEN_SPARED), "%s: neither marked to go nor as having dropped it" % label)
	var rounds: int = 0
	while coordinator.has_active_encounter() and rounds < 40:
		coordinator.advance_scheduler(1.0)
		rounds += 1
	session.shared_ui().dismiss_current_panel()
	await _settle(tree)
	_check(not coordinator.has_active_encounter(), "%s: the fight is over (%d rounds)" % [label, rounds])
	_check(npc.exists_in_map and not npc.has_flag(NpcDefinition.FLAG_GONE) and npc.life_status == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS, "%s: he lies where he fell: %s" % [label, _states([npc])])
	_check(_times(session.shared_ui().log_lines(), hooks.spared_line) == 0, "%s: nothing is told of his going" % label)
	_check(_lying(session, map, item) == 0 and _in_world(session, item) == in_world, "%s: no %s lies there, none was made" % [label, item])


## `who` on his stage, none of his thing in the player's hands: [map, npc], or nothing when he is not there.
func _on_stage(tree: SceneTree, session: WorldSessionController, who: Dictionary, label: String) -> Array:
	var item: StringName = who["item"]
	var state: CharacterState = session.player_runtime().state
	if who.get("undercover", false):
		# TEST-ONLY: 卧底 A delivered (第三章's jailers are off the passage), 第三章's own key set aside.
		StoryFixtures.niling_delivered(session, "night")
		(session.active_map() as WorldMapController).acts.take_from_player(item)
	for mark: String in who["marks"]:
		state.marks[mark] = 1 # TEST-ONLY: his stage (the spawn's `present`)
	session.record_journal()
	_check(session.player_held_item_ids().get(item, false) != true, "%s: the player holds no %s" % [label, item])
	var map: WorldMapController = MapPlaces.enter(session, who["zone"], who["point"]) # TEST-ONLY
	await _settle(tree)
	var npc: NpcRuntimeState = MapPlaces.npc_at(session, who["point"])
	_check(map != null and npc != null and npc.exists_in_map and npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and npc.definition().definition_id == who["card"], "%s: he is there" % label)
	if map == null or npc == null or not npc.exists_in_map:
		return []
	_check(_carried_by(session, map, npc, item) == 1 and _lying(session, map, item) == 0, "%s: he carries one %s, none lies there" % [label, item])
	return [map, npc]


## `npc` falls on the player and is knocked down: whether 了结 / 放过 is asked of him.
func _knocked_down(tree: SceneTree, session: WorldSessionController, map: WorldMapController, npc: NpcRuntimeState, label: String) -> bool:
	var player: WorldPlayerRuntimeState = session.player_runtime()
	player.state.vitality = CharacterResourceState.new(1000000, 1000000, 1000000) # TEST-ONLY
	player.state.essence = CharacterResourceState.new(1000000, 1000000, 1000000) # TEST-ONLY
	player.state.progression.combat_experience = 10000000 # TEST-ONLY
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	_check(await _fight_comes(tree, session, map), "%s: he falls on the player" % label)
	if not coordinator.has_active_encounter():
		return false
	coordinator.set_manual_turns(false) # TEST-ONLY
	npc.character_state.vitality.current = -1 # TEST-ONLY: down at the next look
	coordinator.advance_scheduler(0.0)
	var asked: bool = coordinator.held_victims().has(npc.character_id)
	_check(asked, "%s: he falls, 了结 / 放过 is asked" % label)
	return asked


## Two of a kind (the 碎石小路's 汉子), one finished and one spared: the one who goes is told of one.
## And the card of one lying there who will go says so, where another's says when they come to.
func _test_one_of_two(tree: SceneTree, session: WorldSessionController) -> void:
	var map: WorldMapController = MapPlaces.enter(session, &"canyon.road", &"canyon.road.robber.1") # TEST-ONLY
	await _settle(tree)
	var foes: Array[NpcRuntimeState] = map.summon(ROBBERS)
	_check(foes.size() == 2, "两个汉子: called in")
	if foes.size() != 2:
		return
	var player: WorldPlayerRuntimeState = session.player_runtime()
	player.state.vitality = CharacterResourceState.new(1000000, 1000000, 1000000) # TEST-ONLY
	player.state.essence = CharacterResourceState.new(1000000, 1000000, 1000000) # TEST-ONLY
	player.state.progression.combat_experience = 10000000 # TEST-ONLY
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	_check(await _fight_comes(tree, session, map), "两个汉子: they fall on the player")
	if not coordinator.has_active_encounter():
		return
	coordinator.set_manual_turns(false) # TEST-ONLY
	for foe: NpcRuntimeState in foes:
		foe.character_state.vitality.current = -1 # TEST-ONLY: down at the next look
		coordinator.advance_scheduler(0.0)
	_check(foes.all(func(foe: NpcRuntimeState) -> bool: return coordinator.held_victims().has(foe.character_id)), "两个汉子: both down, both asked")
	# The plate of one who goes when spared (picked: two lie there).
	var ui: BattlePresentationController = session.get_node("BattlePresentationLayer/BattleSurface")
	ui.refresh_projection()
	await tree.process_frame
	ui._pick(foes[0].character_id)
	var hud: BattleHud = ui.hud
	var asked: bool = hud.asks_downed() and hud.theirs.who != null and hud.theirs.who.participant_id == foes[0].character_id
	_check(asked and hud.downed.is_visible_in_tree(), "两个汉子: the plate asks")
	if asked:
		_check(hud.downed_note.text == "放过后会离开", "under the two buttons of one who goes: 放过后会离开: " + hud.downed_note.text)
		_check(hud.spare_button.tooltip_text.begins_with("放") and hud.spare_button.tooltip_text.ends_with("劫道的汉子就走，不再回来。") and hud.spare_button.tooltip_text.contains("一条生路：你这一方不再出手，打完这一仗"), "放过 says he goes: " + hud.spare_button.tooltip_text)
		_check(hud.spare_button.text == "放过" and hud.finish_button.text == "了结", "the buttons as ever")
	_check(coordinator.finish_downed(foes[0].character_id), "两个汉子: the first 了结")
	var blows: int = 0
	while foes[0].life_status != CharacterRuntimeLifeStatus.Value.DEAD and coordinator.has_active_encounter() and blows < 20:
		coordinator.advance_scheduler(1.0)
		blows += 1
	_check(foes[0].life_status == CharacterRuntimeLifeStatus.Value.DEAD and coordinator.held_victims().has(foes[1].character_id), "两个汉子: the first dead (%d rounds), the second still lies there" % blows)
	_check(coordinator.spare_downed(foes[1].character_id), "两个汉子: the second 放过")
	var rounds: int = 0
	while coordinator.has_active_encounter() and rounds < 30:
		coordinator.advance_scheduler(1.0)
		rounds += 1
	session.shared_ui().dismiss_current_panel()
	await _settle(tree)
	var hooks: NpcHooks = foes[1].definition().hooks()
	var lines: Array[String] = session.shared_ui().log_lines()
	_check(not coordinator.has_active_encounter() and not foes[1].exists_in_map and foes[1].has_flag(NpcDefinition.FLAG_GONE), "两个汉子: the fight over, the second gone")
	_check(_times(lines, hooks.spared_line) == 1 and _times(lines, hooks.spared_line_many) == 0, "两个汉子: told of the one who went, not of several: %s" % [lines.slice(-4)])


## How many of `definition_id` `npc` carries.
func _carried_by(session: WorldSessionController, map: WorldMapController, npc: NpcRuntimeState, definition_id: StringName) -> int:
	var count: int = 0
	for item_id: StringName in map.inventory_state().direct_children(ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, npc.character_id)):
		var item: ItemInstance = session.item_instance_index().resolve(item_id)
		if item != null and item.item_definition_id == definition_id:
			count += 1
	return count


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
	_told_once(session, foes + joined, label)
	return joined


## DECISIONS「退场的话」: of `spared`, each kind that goes is told once as the fight ends — of several
## what its card tells of several, of one what it tells of one — and whoever stays is told nothing.
func _told_once(session: WorldSessionController, spared: Array[NpcRuntimeState], label: String) -> void:
	var lines: Array[String] = session.shared_ui().log_lines()
	var kinds: Dictionary[String, Array] = {}
	for npc: NpcRuntimeState in spared:
		var hooks: NpcHooks = npc.definition().hooks()
		if hooks == null or not hooks.spared_leave:
			continue
		var kind: String = hooks.spared_line + "|" + hooks.spared_line_many
		if not kinds.has(kind):
			kinds[kind] = [hooks, 0]
		kinds[kind][1] += 1
	for told: Array in kinds.values():
		var hooks: NpcHooks = told[0]
		var count: int = told[1]
		_check(count == 1 or not hooks.spared_line_many.is_empty(), "%s: %d of a kind went, their card tells it of several: %s" % [label, count, hooks.spared_line])
		var expected: String = hooks.parting_line(count)
		var other: String = hooks.spared_line if count > 1 else hooks.spared_line_many
		_check(_times(lines, expected) == 1, "%s: told once as %d of them go (%d times): %s" % [label, count, _times(lines, expected), expected])
		_check(other.is_empty() or other == expected or _times(lines, other) == 0, "%s: and not in the form for %s: %s" % [label, "one" if count > 1 else "several", other])


## DECISIONS「退场的话」: `count` of the card `card_id` who fought beside the player went home as the fight was
## won — told once, of several in what their card tells of several, and not once each.
func _beside_told_once(session: WorldSessionController, card_id: StringName, count: int, label: String) -> void:
	var definition: NpcDefinition = GameContent.catalog().npc(card_id)
	var hooks: NpcHooks = definition.hooks()
	var lines: Array[String] = session.shared_ui().log_lines()
	var fill: Dictionary = {"npc": definition.display_name}
	var expected: String = hooks.beside_parting_line(count).format(fill)
	var other: String = (hooks.fights_beside_leaves if count > 1 else hooks.fights_beside_leaves_many).format(fill)
	_check(not expected.is_empty() and _times(lines, expected) == 1, "%s: the %d of %s who fought beside the player go home, told once (%d times): %s" % [label, count, card_id, _times(lines, expected), expected])
	_check(not other.is_empty() and other != expected and _times(lines, other) == 0, "%s: and not in the words for %s (%d times): %s" % [label, "one" if count > 1 else "several", _times(lines, other), other])


## DECISIONS「帮手进场合一行」: `count` of the card `card_id` came into the fight beside the player —
## told once, their count after the name, and not once each; armed or bare-handed, nobody "draws a 刀".
func _beside_came_once(session: WorldSessionController, card_id: StringName, count: int, label: String) -> void:
	var shown: String = GameContent.catalog().npc(card_id).display_name
	var lines: Array[String] = session.shared_ui().log_lines()
	var expected: String = WorldMapHostilities.arrival_line(shown, count)
	var came: Array[String] = lines.filter(func(line: String) -> bool: return line.contains(shown) and line.contains("并肩而立"))
	_check(count > 1 and expected.contains("%s（×%d）" % [shown, count]), "%s: the line for %d of %s carries their count: %s" % [label, count, card_id, expected])
	_check(came.size() == 1 and came[0].contains(expected), "%s: the %d of %s come in beside the player, told once: %s" % [label, count, card_id, came])
	_check(WorldMapHostilities.arrival_line(shown) == "%s抢上前来，和你并肩而立！" % shown and not lines.any(func(line: String) -> bool: return line.contains("拔刀上前")), "%s: one of them alone is told without a count, and nobody 拔刀" % label)


## How often `text` (its first line) stands in the log.
static func _times(lines: Array[String], text: String) -> int:
	var first: String = text.split("\n")[0]
	return lines.filter(func(line: String) -> bool: return line.contains(first)).size()


## Off the map for good (WorldMapNpcs.leave_for_good()), none of their spawn left standing or lying.
func _gone(map: WorldMapController, foes: Array[NpcRuntimeState], spawn_id: StringName) -> bool:
	return not foes.is_empty() and map.npcs.standing_of(spawn_id).is_empty() and foes.all(func(npc: NpcRuntimeState) -> bool:
		return not npc.exists_in_map and npc.has_flag(NpcDefinition.FLAG_GONE))


## How many of `definition_id` there are in the whole world: on anyone, in anything, on any ground.
func _in_world(session: WorldSessionController, definition_id: StringName) -> int:
	var count: int = 0
	for item_id: StringName in session.item_instance_index().snapshot_ids():
		var item: ItemInstance = session.item_instance_index().resolve(item_id)
		if item != null and item.item_definition_id == definition_id:
			count += 1
	return count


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
