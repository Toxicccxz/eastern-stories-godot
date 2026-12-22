extends "res://tests/runtime/city_doors_test.gd"

## 雪亭广场. Approach the inn from the smithy, the school from the south turn.
## Each walk brings just one of the two stories into range of the street draw.
const TOWN: StringName = &"snow.outdoor"
const SQUARE: StringName = &"snow.square"
const SCHOOL: StringName = &"snow.school1"
const BUN: StringName = &"es2:obj/example/dumpling"


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	var table: RoadHappeningTable = GameContent.catalog().road_table_for_map(TOWN)
	_check(table != null and table.by_street() and table.happenings.size() == 2 and table.one_in == 3, "two street happenings, one in three")
	var seed: int = 1
	while RoadHappenings.draw(seed, TOWN, 1, 0, 3) != 0:
		seed += 1
	var opening: WorldSessionController = await _session(tree, seed)
	await _story(tree, opening)
	opening.free()
	await tree.process_frame
	for bench: bool in [true, false]:
		for help: bool in [true, false]:
			var session: WorldSessionController = await _session(tree, seed)
			await _visit(tree, session, bench, help)
			session.free()
			await tree.process_frame
	TestDay.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _heard_news(state: CharacterState, option: String) -> void:
	# TEST-ONLY: the same step is complete whichever way we heard of the pass.
	for key: String in ["main.prologue#started", "main.prologue/waiter", "main.prologue/square/" + option]:
		if not state.quests.has(key):
			state.quests[key] = state.quests.size() + 1


func _story(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	session.wait_until_phase([&"morning"])
	await _enter(tree, session, &"snow.sroad1", &"snow.sroad1.cloud_return")
	_check(_first(session, SQUARE, &"native.npc.feng_ce") != null and session.walk_into_street(SQUARE) == null, "no draw during 寻剑令 at the square")
	_heard_news(state, "official")
	state.marks["终章上了岸"] = 1 # TEST-ONLY: on the way to the proclamation
	_check(session.walk_into_street(SQUARE) == null and not state.roads.has("snow.outdoor#rolls"), "no draw on the herald's approach")
	state.marks["宣过诏"] = 1
	session.walk_into_street(SQUARE)
	_check(_first(session, SCHOOL, &"native.npc.snow_boxer") != null, "the street comes back after the proclamation")


func _visit(tree: SceneTree, session: WorldSessionController, bench: bool, help: bool) -> void:
	var start: StringName = &"snow.mstreet2" if bench else &"snow.sroad1"
	var street: StringName = &"snow.mstreet1" if bench else SQUARE
	var toward: Vector2 = Vector2.DOWN if bench else Vector2.UP
	var scene: StringName = SQUARE if bench else SCHOOL
	var who: StringName = &"native.npc.snow_cook" if bench else &"native.npc.snow_boxer"
	var key: String = "snow.outdoor/bench" if bench else "snow.outdoor/rhythm"
	var action: StringName = &"snow.square.bench" if bench else &"snow.school1.rhythm"
	var state: CharacterState = session.player_runtime().state
	_heard_news(state, "crowd" if bench else "official")
	session.wait_until_phase([&"night"])
	var map: WorldMapController = await _enter(tree, session, start, &"snow.mstreet2.smithy_return" if bench else &"snow.sroad1.cloud_return")
	_check(map != null and session.active_map_id() == TOWN, "on the street for " + key)
	if map == null:
		return
	var act: ActService = map.service(action) as ActService
	var later: ActService = map.service(StringName(String(action) + "_after")) as ActService
	_check(act != null and later != null, "both service points for " + key)
	if act == null or later == null:
		return
	var edge: Vector2 = MapPlaces.doorway(map, start, street)
	_check(map.place_player(start, edge - toward * 32), "just before " + street)
	await _settle(tree)
	_check(session.walk_into_street(street) == null and not state.roads.has("snow.outdoor#rolls"), "no night draw for " + key)
	session.wait_until_phase([&"morning"])
	await _settle(tree)
	_check(await MapPlaces.drive(tree, map, edge + toward * 32), "walk into " + street)
	_check(RoadHappenings.is_on(state, key) and _first(session, scene, who) != null, "seeded draw on approach " + key)
	_check(_count_in(session, SQUARE, &"snow.npc.trav_blade") == 3 and _first(session, SCHOOL, &"snow.npc.guard") != null, "the three travellers and gatekeeper stay")
	_check(session.walk_into_street(street) == null and not later.offers_player(), "no second draw or early aftermath")
	_check(await MapPlaces.drive(tree, map, MapPlaces.service_spot(map, action)), "reach " + action)
	await _settle(tree)
	_check(act.in_reach() and not act.context_title().is_empty(), "can help " + who)
	if help:
		if bench:
			await _round_trip(tree, session, "the cook at the inn bench")
		act.interact()
		await _settle(tree)
		_close_box(session.shared_ui())
		_check(not act.offers_player() and not later.offers_player(), "cannot repeat or see the aftermath before leaving")
		if not bench:
			_check(_said(_recent(session.shared_ui()), "教练场那木人"), "the boy's tip about the returning blow")
	_check(not _carried(session, BUN).is_empty() == (bench and help), "only the cook gives a bun, only for helping")
	session.wait_until_phase([&"noon"])
	_check(session.walk_into_street(street) == null and RoadHappenings.is_on(state, key), "the nearby cast is protected across the phase")
	_check(map.place_player(street, edge + toward * 32), "away from " + who)
	session.walk_into_street(street)
	_check(RoadHappenings.is_over(state, key) and _first(session, scene, who) == null, "the scene has ended " + key)
	_check(state.marks.has("垫稳了饮风客栈的长凳" if bench else "给学拳少年打过拍子") == help, "only helping is credited")
	await _use(tree, map, later.service_id(), scene)
	var helped: String = "你捡的那片碎瓦" if bench else "换我给你打拍子"
	var passed: String = "酒客们都挤在" if bench else "蹭掉了一半"
	_check(_said(_recent(session.shared_ui()), helped if help else passed) and not later.offers_player(), "each ending has its own one-time response " + key)
