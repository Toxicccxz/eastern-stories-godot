extends "res://tests/runtime/city_doors_test.gd"

## 王府大街. The two new counters use the existing hide rack and saddle boards.
## The smith still sells at all hours and the 王府 keeps its own gate action.
const TOWN: StringName = &"guanbei.town"
const STREET: StringName = &"guanbei.street"
const FURRIER: StringName = &"guanbei.door.furrier"
const SADDLER: StringName = &"guanbei.door.saddler"


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	var session: WorldSessionController = await _session(tree)
	session.wait_until_phase([&"morning"])
	var map: WorldMapController = await _enter(tree, session, STREET, &"guanbei.street.market_return")
	_check(map != null and map.map_id() == TOWN, "back from 马市")
	if map != null:
		await _street(tree, session, map)
	session.free()
	await tree.process_frame
	TestDay.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _street(tree: SceneTree, session: WorldSessionController, map: WorldMapController) -> void:
	var doors: Array[KnockService] = []
	for entry: ServiceDefinition in GameContent.catalog().services_for_map(TOWN):
		if entry.kind != &"knock":
			continue
		var door: KnockService = map.service(entry.service_id) as KnockService
		_check(entry.service_id in [FURRIER, SADDLER] and entry.zone_id == STREET and door != null, "a street door " + entry.service_id)
		if door != null:
			doors.append(door)
	_check(doors.size() == 2 and map.service(&"guanbei.palace_front.knock") is ActService, "two shop doors, 王府 still scripted")
	Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.COIN, 20, &"000-guanbei-coins")
	Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.SILVER, 12, &"000-guanbei-silver")
	for phase: StringName in [&"morning", &"evening", &"night", &"midnight", &"dawn"]:
		# Leave both thresholds clear so the keepers can come back at dawn.
		_check(map.place_player(STREET, MapPlaces.zone_spot(map, STREET)), "in the middle of the street")
		if phase != session.day_phase_id():
			_check(session.wait_until_phase([phase]), "wait until " + phase)
		map.npc_idle.judge_night()
		await _settle(tree)
		var smith: VendorService = _vendor(map, _first(session, STREET, &"native.npc.guanbei_smith"))
		_check(smith != null and smith.npc_present() and smith.sellable_keys() == ["saber"], "the smith and his 马刀 at " + phase)
		for door: KnockService in doors:
			var shop: VendorService = _vendor(map, door.keeper())
			_check(shop != null, "the keeper sells at " + door.service_id())
			if shop == null:
				continue
			if phase in [&"night", &"midnight"]:
				await _shut(tree, map, door, shop, phase)
			else:
				_check(shop.npc_present() and not door.keeper_allows(), "open at " + phase)
				if phase == &"morning":
					await _buy(tree, session, map, door, shop)
		if phase == &"night":
			await _round_trip(tree, session, "王府大街 after closing")


func _buy(tree: SceneTree, session: WorldSessionController, map: WorldMapController, door: KnockService, shop: VendorService) -> void:
	var furrier: bool = door.service_id() == FURRIER
	var beside: Vector2 = MapPlaces.spot(map, STREET, shop.anchor() + Vector2(48 if furrier else -48, 0), 24.0)
	_check(await MapPlaces.drive(tree, map, beside) and shop.in_reach() and not door.in_reach(), "walk up to " + shop.display_name())
	var goods: Dictionary = {"皮衣": 200, "牛皮靴": 300} if furrier else {"麻绳": 10, "皮鞭": 500}
	_check(shop.sellable_keys() == goods.keys(), "stock at " + shop.display_name())
	for key: String in goods:
		var before: int = _value(session)
		var sale: VendorPurchaseResult = shop.request_purchase(key)
		_check(sale.delivered and before - _value(session) == goods[key] and not _carried(session, sale.item_definition_id).is_empty(), "bought " + key)


func _shut(tree: SceneTree, map: WorldMapController, door: KnockService, shop: VendorService, phase: StringName) -> void:
	_check(not door.in_reach() and not shop.npc_present(), "closed, too far to knock at " + door.display_name())
	var near: Vector2 = MapPlaces.spot(map, STREET, door.anchor(), door.definition.reach)
	_check(await MapPlaces.drive(tree, map, near) and door.in_reach(), "walk up to " + door.display_name())
	if not near.is_finite():
		return
	_check(not MapPlaces.first_blocked(map, near, door.anchor()).is_finite(), "no rack between player and door")
	door.interact()
	var clue: String = "打烊" if phase == &"night" else ("刮风" if door.service_id() == FURRIER else "鼾声")
	_check(door.last_line.contains(clue) and not shop.in_reach(), "answer, no trade: " + door.last_line)
	door.interact()
	_check(door.last_line == "你又叩了两下。里头没有人再应。", "no second answer at " + door.display_name())
