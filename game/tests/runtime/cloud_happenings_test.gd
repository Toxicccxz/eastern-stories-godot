extends "res://tests/runtime/city_doors_test.gd"

## 绮云's two street happenings, both endings. Cross the street on foot for the draw,
## then let a different phase pass at the scene and finally return after going away.
const TOWN: StringName = &"cloud.outdoor"
const TEA: StringName = &"es2:u/cloud/obj/npc/worker/tea_leaf"


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	var table: RoadHappeningTable = GameContent.catalog().road_table_for_map(TOWN)
	_check(table != null and table.by_street() and table.happenings.size() == 2 and table.one_in == 3, "two street happenings, one in three")
	var seed: int = 1
	while RoadHappenings.draw(seed, TOWN, 1, 0, 3) != 0:
		seed += 1
	for tea: bool in [true, false]:
		for help: bool in [true, false]:
			var session: WorldSessionController = await _session(tree, seed)
			await _visit(tree, session, tea, help)
			session.free()
			await tree.process_frame
	TestDay.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _visit(tree: SceneTree, session: WorldSessionController, tea: bool, help: bool) -> void:
	var start: StringName = &"cloud.entrance" if tea else &"cloud.nroad2"
	var street: StringName = &"cloud.nwroad1" if tea else &"cloud.cross"
	var scene: StringName = &"cloud.nwroad3" if tea else &"cloud.dukou"
	var who: StringName = &"native.npc.cloud_sorter" if tea else &"native.npc.cloud_porter"
	var key: String = "cloud.outdoor/petals" if tea else "cloud.outdoor/cargo"
	var action: StringName = &"cloud.nwroad3.sorter" if tea else &"cloud.dukou.porter"
	var state: CharacterState = session.player_runtime().state
	session.wait_until_phase([&"night"])
	var map: WorldMapController = await _enter(tree, session, start, &"cloud.entrance.coach_arrival" if tea else &"cloud.nroad2.zaihuoy_return")
	_check(map != null and session.active_map_id() == TOWN, "on the street for " + key)
	if map == null:
		return
	var act: ActService = map.service(action) as ActService
	var later: ActService = map.service(StringName(String(action) + "_after")) as ActService
	_check(act != null and later != null, "both service points for " + key)
	if act == null or later == null:
		return
	var edge: Vector2 = MapPlaces.doorway(map, start, street)
	_check(map.place_player(start, edge + Vector2.UP * 32), "just before " + street)
	await _settle(tree)
	_check(session.walk_into_street(street) == null and not state.roads.has("cloud.outdoor#rolls"), "no night draw for " + key)
	_check(_first(session, scene, who) == null and not later.offers_player(), "no cast or aftermath at night")
	session.wait_until_phase([&"morning"])
	await _settle(tree)
	_check(await MapPlaces.drive(tree, map, edge + Vector2.DOWN * 32), "walk into " + street)
	_check(RoadHappenings.is_on(state, key) and _first(session, scene, who) != null, "seeded draw on approach " + key)
	_check(session.walk_into_street(street) == null and not later.offers_player(), "no second draw or early aftermath")
	if help:
		_check(await MapPlaces.drive(tree, map, MapPlaces.service_spot(map, action)), "reach " + action)
		await _settle(tree)
		_check(act.in_reach() and not act.context_title().is_empty(), "can help " + who)
		if tea:
			await _round_trip(tree, session, "under the eaves with the tea sorter")
		act.interact()
		await _settle(tree)
		_close_box(session.shared_ui())
		_check(not act.offers_player() and not later.offers_player(), "cannot repeat or see the aftermath before leaving")
		if tea:
			var leaves: int = 0
			for row: PlayerInventoryRowProjection in session.player_inventory_rows():
				if row.item_definition_id == TEA:
					leaves += row.amount
			_check(leaves == 10, "one handful of leaves as in tea_leaf.c")
		else:
			_check(_said(_recent(session.shared_ui()), "给船夫两文") and _first(session, scene, &"cloud.npc.boater") != null, "the porter knows the fare, the ferryman stays")
	else:
		_check(map.place_player(scene, MapPlaces.service_spot(map, action)), "see and pass by " + who)
		await _settle(tree)
		_check(act.offers_player(), "help was possible")
	session.wait_until_phase([&"noon"])
	_check(session.walk_into_street(street) == null and RoadHappenings.is_on(state, key), "the nearby cast is protected across the phase")
	_check(map.place_player(street, edge + Vector2.DOWN * 32), "away from " + who)
	session.walk_into_street(street)
	_check(RoadHappenings.is_over(state, key) and _first(session, scene, who) == null, "the scene has ended " + key)
	_check(state.marks.has("帮绮云拣了花瓣" if tea else "帮泓水脚夫垫了茶篓") == help, "only helping is credited")
	if not help:
		_check(_carried(session, TEA).is_empty(), "no gift for walking away")
	await _use(tree, map, later.service_id(), scene)
	var helped: String = "楼上传来争论声" if tea else "正是你垫的"
	var passed: String = "晾着一方白布" if tea else "一圈湿印"
	_check(_said(_recent(session.shared_ui()), helped if help else passed) and not later.offers_player(), "each ending has its own one-time response " + key)
