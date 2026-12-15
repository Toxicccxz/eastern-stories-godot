extends "res://tests/runtime/city_doors_test.gd"

## 乔阴市集. Use the same real session, walking, shop and save helpers as 京师·门.
const TOWN: StringName = &"choyin.town"
const SQUARE: StringName = &"choyin.s_street1"
const MARKET: StringName = &"choyin.s_street3"


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	var seed: int = 1
	while RoadHappenings.draw(seed, TOWN, 1, 0, 3) != 0:
		seed += 1
	for test: Callable in [_doors, _square, _fair, _pass_by]:
		var session: WorldSessionController = await _session(tree, seed)
		session.wait_until_phase([&"morning"])
		await test.call(tree, session)
		session.free()
		await tree.process_frame
	TestDay.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _doors(tree: SceneTree, session: WorldSessionController) -> void:
	var map: WorldMapController = await _enter(tree, session, &"choyin.n_gate", &"choyin.n_gate.road_arrival")
	Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.COIN, 100, &"000-market")
	# feature/finance.c can_afford requires a silver stack even for a purchase in copper.
	Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.SILVER, 1, &"000-market-silver")
	var counters: int = 0
	var houses: int = 0
	for entry: ServiceDefinition in GameContent.catalog().services_for_map(TOWN):
		if entry.kind != &"knock":
			continue
		var door: KnockService = map.service(entry.service_id) as KnockService
		if entry.keeper_spawn_id.is_empty():
			houses += 1
			continue
		counters += 1
		var shop: VendorService = _vendor(map, door.keeper())
		_check(shop != null and shop.npc_present(), "open " + entry.service_id)
		if shop == null:
			continue
		var at: Vector2 = map.runtime_body_for_character(shop.npc.character_id).global_position
		var spot: Vector2 = MapPlaces.spot(map, entry.zone_id, at, 60.0)
		_check(spot.is_finite() and map.place_player(entry.zone_id, spot) and shop.in_reach() and not door.in_reach(), "day " + entry.service_id)
		_check(shop.sellable_keys() == GameContent.catalog().vendor(shop.vendor_id()).goods_keys(), "all advertised goods for sale " + entry.service_id)
		if entry.service_id in [&"choyin.door.rice", &"choyin.door.pots"]:
			var rice: bool = entry.service_id == &"choyin.door.rice"
			var before: int = _value(session)
			var sale: VendorPurchaseResult = shop.request_purchase("荷叶饭" if rice else "粗陶水壶")
			_check(sale.delivered and before - _value(session) == (15 if rice else 30), "bought %s before %d after %d outcome %d price %d" % [entry.service_id, before, _value(session), sale.outcome, sale.price])
	_check(counters == 12 and houses == 10, "all the shut doors, no knock over 福林楼 or the yamen")
	session.wait_until_phase([&"night"])
	map.npc_idle.judge_night()
	await _settle(tree)
	for entry: ServiceDefinition in GameContent.catalog().services_for_map(TOWN):
		if entry.kind != &"knock":
			continue
		var door: KnockService = map.service(entry.service_id) as KnockService
		var spot: Vector2 = MapPlaces.spot(map, entry.zone_id, door.anchor(), entry.reach)
		_check(spot.is_finite() and map.place_player(entry.zone_id, spot) and door.in_reach(), "night " + entry.service_id)
		door.interact()
		_check(not door.last_line.is_empty(), "answer " + entry.service_id)
	_check(_first(session, SQUARE, &"native.npc.choyin_dough") == null, "the stall packed up")
	await _round_trip(tree, session, "night in 乔阴")


func _square(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	state.roads["choyin.town/child"] = 1 # TEST-ONLY: a broken lion
	var map: WorldMapController = await _enter(tree, session, SQUARE, &"choyin.s_street1.dough.1")
	var book: StreetSchedule = map.traffic.book
	_check(book != null and book.show.skill == &"liuh-ken", "the public 柳家拳")
	if book == null:
		return
	for route: StreetSchedule.Route in book.routes:
		for role: StreetSchedule.Role in route.roles:
			_check(not PersonLooks.card(role.card).is_empty(), role.card)
		for step: int in range(0, ceili(route.length), 8):
			var at: Vector2 = route.point(step)
			if not map.static_nodes().walkable_tile(at) or map._zone_at(at) == null:
				_check(false, "%s blocked at %s" % [route.key, at])
				break
	_check(book.walkers(&"morning", 0, 11).size() > book.walkers(&"night", 0, 11).size() and book.walkers(&"midnight", 0, 11).is_empty(), "busy market, quiet night")
	_check(map.place_player(SQUARE, MapPlaces.service_spot(map, &"choyin.s_street1.child")), "stand beside the child")
	await _settle(tree)
	var vendor: VendorService = _vendor(map, _first(session, SQUARE, &"native.npc.choyin_dough"))
	Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.COIN, 20, &"000-dough")
	Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.SILVER, 1, &"000-dough-silver")
	var before: int = _value(session)
	_check(vendor != null, "the dough stall is open")
	if vendor == null:
		return
	var pos_dough: Vector2 = map.runtime_body_for_character(vendor.npc.character_id).global_position
	_check(map.place_player(SQUARE, MapPlaces.spot(map, SQUARE, pos_dough)), "beside the sculptor")
	_check(vendor.request_purchase("面狮子").delivered and before - _value(session) == 6, "a lion for six wen %d %d %d" % [before, _value(session), vendor.last_purchase.outcome])
	await _round_trip(tree, session, "child at the stall")
	await _use(tree, map, &"choyin.s_street1.child", SQUARE)
	_check(state.marks.has("补了面狮子"), "mended the lion")
	var artist: NpcRuntimeState = map.npcs.npc_at_point(book.show.point)
	var pos: Vector2 = map.runtime_body_for_character(artist.character_id).global_position
	_check(map.place_player(SQUARE, MapPlaces.spot(map, SQUARE, pos)), "by the rug")
	for watch: int in 2:
		map.traffic.watch(artist)
		map.traffic.advance(map.traffic.duration + 0.2)
	for action: CombatActionDefinition in GameContent.catalog().skill(book.show.skill).action_set().actions():
		_check(MoveRecognition.times_seen(state, action.action_id) == 1, "only one observation")


func _fair(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var map: WorldMapController = await _enter(tree, session, &"choyin.n_street1", &"choyin.n_street1.cake_vendor.1")
	_check(map.place_player(&"choyin.n_street1", Vector2(1688, 608)), "north of the cloth shop")
	await _settle(tree)
	_check(await MapPlaces.drive(tree, map, Vector2(1688, 686)), "walk into n_street2")
	_check(state.roads.has("choyin.town/farmer") and session.walk_into_street(&"choyin.n_street1") == null, "seeded draw, once per phase")
	await _use(tree, map, &"choyin.s_street3.farmer", MARKET)
	_check(state.marks.has("拾回山药蛋") and not _carried(session, &"es2:d/choyin/npc/obj/tomatoo").is_empty(), "one potato")
	_check(not (map.service(&"choyin.s_street3.farmer") as ActService).offers_player(), "no second reward")


func _pass_by(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	state.roads["choyin.town/farmer"] = 1 # TEST-ONLY: left it to the farmer
	await _enter(tree, session, &"choyin.n_gate", &"choyin.n_gate.road_arrival")
	session.walk_into_street(&"choyin.n_street1")
	_check(RoadHappenings.is_over(state, "choyin.town/farmer") and state.marks.has("山药蛋收完了"), "passed by")
	var map: WorldMapController = session.active_map() as WorldMapController
	await _use(tree, map, &"choyin.s_street3.farmer_after", MARKET)
	_check(_said(_recent(session.shared_ui()), "空筐"), "only an empty basket remains")
	_check(_first(session, MARKET, &"native.npc.choyin_farmer") == null and not state.marks.has("拾回山药蛋"), "no farmer, no reward")
