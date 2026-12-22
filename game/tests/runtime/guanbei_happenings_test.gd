extends "res://tests/runtime/city_doors_test.gd"

## 关北: coming in from the gate, or doubling back from the palace. A visit to
## the single-zone horse market never draws, even when a story ends up there.
const TOWN: StringName = &"guanbei.town"
const GATE: StringName = &"guanbei.gate"
const STREET: StringName = &"guanbei.street"
const FRONT: StringName = &"guanbei.palace_front"
const MUTTON: StringName = &"native:guanbei/mutton"
const GIRL: StringName = &"native.npc.guanbei_saddle_girl"


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	var table: RoadHappeningTable = GameContent.catalog().road_table_for_map(TOWN)
	_check(table != null and table.by_street() and table.one_in == 3 and table.happenings.size() == 2, "two street happenings, one in three")
	_check(GameContent.catalog().road_table_for_map(&"guanbei.horse_market") == null, "no draw at the market's doors")
	var seed: int = 1
	while RoadHappenings.draw(seed, TOWN, 1, 0, 3) != 0:
		seed += 1
	for hides: bool in [true, false]:
		for help: bool in [true, false]:
			var session: WorldSessionController = await _session(tree, seed)
			await _visit(tree, session, hides, help)
			session.free()
			await tree.process_frame
	TestDay.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _visit(tree: SceneTree, session: WorldSessionController, hides: bool, help: bool) -> void:
	var state: CharacterState = session.player_runtime().state
	var key: String = "guanbei.town/hides" if hides else "guanbei.town/girth"
	var start: StringName = GATE if hides else STREET
	var street: StringName = STREET if hides else FRONT
	var action: StringName = &"guanbei.street.hides" if hides else &"guanbei.street.girth"
	session.wait_until_phase([&"night"])
	var map: WorldMapController = await _enter(tree, session, start, &"guanbei.gate.gorge_arrival" if hides else &"guanbei.street.market_return")
	_check(map != null and session.active_map_id() == TOWN, "in town for " + key)
	if map == null:
		return
	var act: ActService = map.service(action) as ActService
	_check(act != null and not act.offers_player(), "the street is quiet at night")
	if act == null:
		return
	_check(session.walk_into_street(street) == null, "no night draw")
	session.wait_until_phase([&"morning"])
	await _settle(tree)
	# TEST-ONLY: either expedition to the worksite takes precedence.
	for plan: String in ["借了兵", "约好了潜入"]:
		state.marks[plan] = 1
		_check(session.walk_into_street(street) == null, "no distractions on the way to the worksite: " + plan)
		state.marks.erase(plan)
	_check(not state.roads.has("guanbei.town#rolls"), "arrival, night and story spent no roll")
	_check(await MapPlaces.drive_to_zone(tree, map, street), "walk into " + street)
	_check(RoadHappenings.is_on(state, key) and session.walk_into_street(street) == null, "one seeded draw " + key)
	_check((_first(session, STREET, GIRL) != null) == (not hides), "only the saddle needs a new hand")
	_check(_count_in(session, GATE, &"native.npc.camel_driver") == 2 and _count_in(session, FRONT, &"native.npc.palace_gate_guard") == 2, "the caravan and guards stay")
	_check(await MapPlaces.drive(tree, map, MapPlaces.service_spot(map, action)), "can walk up to " + action)
	await _settle(tree)
	_check(act.in_reach() and not act.context_title().is_empty(), "help is offered " + key)
	if help:
		if not hides:
			await _round_trip(tree, session, "the girl at the saddler's")
		act.interact()
		await _settle(tree)
		_close_box(session.shared_ui())
		_check(not act.offers_player() and _said(_recent(session.shared_ui()), "三天脚钱" if hides else "挠挠耳根"), "a single thank-you or tip")
	_check(not _carried(session, MUTTON).is_empty() == (hides and help), "only the driver gives meat, once")
	_check(state.marks.has("踩住了驼队的羊皮" if hides else "理顺了白马的鞍带") == help, "only helping is credited")
	if not help:
		session.wait_until_phase([&"noon"])
		if not hides:
			_check(session.walk_into_street(FRONT) == null and RoadHappenings.is_on(state, key), "the girl stays while close")
		_check(await MapPlaces.drive_to_zone(tree, map, FRONT), "walk away to the palace")
		_check(RoadHappenings.is_over(state, key) and _first(session, STREET, GIRL) == null, "the next distant crossing retires the scene")
	_check(await MapPlaces.take_passage(tree, map, &"guanbei.street.east"), "walk through the market gate")
	await _settle(tree)
	map = session.active_map() as WorldMapController
	_check(session.active_map_id() == &"guanbei.horse_market" and RoadHappenings.is_over(state, key), "settled on leaving " + key)
	_check(state.roads.get("guanbei.town#rolls") == 1 and not state.roads.has("guanbei.horse_market#rolls"), "no extra draw at the passage")
	if hides:
		_check(await MapPlaces.take_passage(tree, map, &"guanbei.market.west"), "back to the furrier")
		await _settle(tree)
		map = session.active_map() as WorldMapController
	var followup: StringName = &"guanbei.street.hides_after" if hides else &"guanbei.market.girth_after"
	var later: ActService = map.service(followup) as ActService
	_check(later != null and later.offers_player(), "aftermath available " + key)
	if later == null:
		return
	_check(await MapPlaces.drive(tree, map, MapPlaces.service_spot(map, followup)), "reach " + followup)
	await _settle(tree)
	later.interact()
	await _settle(tree)
	var helped: String = "你的鞋底" if hides else "你肩上"
	var passed: String = "裁手套" if hides else "牙印"
	_check(_said(_recent(session.shared_ui()), helped if help else passed) and not later.offers_player(), "one distinct response " + key)
