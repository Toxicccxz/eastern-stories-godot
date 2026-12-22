extends "res://tests/runtime/snow_passersby_test.gd"

## 槐阳城 and the horse market share one timetable. Follow their actual street
## connection and check the local calls, cast and traffic on either side.
const GATE: StringName = &"guanbei.gate"
const STREET: StringName = &"guanbei.street"
const MARKET: StringName = &"guanbei.market"


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	var session: WorldSessionController = await _session(tree, SEED)
	session.wait_until_phase([&"morning"])
	var town: WorldMapController = await _enter(tree, session, GATE, &"guanbei.gate.gorge_arrival")
	_check(town != null and town.traffic.book != null, "traffic at the town gate")
	if town != null and town.traffic.book != null:
		_timetable(town, 4, 4)
		_listen(town, GATE, "拆开茶包验货")
		_check(await MapPlaces.drive_to_zone(tree, town, STREET), "walk up from the carts past the three counters")
		town.traffic.advance(0.1)
		_check(_said(_recent(town.hud()), "吹得啪啪响"), "hear the street")
		_check(await MapPlaces.take_passage(tree, town, &"guanbei.street.east"), "walk east to the horse market")
		await _settle(tree)
		var market := session.active_map() as WorldMapController
		_check(town.traffic.feet.is_empty(), "leave the town walkers behind")
		_check(market != null and market.map_id() == &"guanbei.horse_market" and market.traffic.book != null, "the market has its own traffic")
		if market != null and market.map_id() == &"guanbei.horse_market" and market.traffic.book != null:
			_timetable(market, 6, 3)
			_listen(market, MARKET, "打了个响鼻")
			_market_fight(market)
	session.free()
	await tree.process_frame
	TestDay.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _timetable(map: WorldMapController, shifts: int, calls: int) -> void:
	var book := map.traffic.book
	var id := map.map_id()
	_check(book.routes.size() == shifts and book.calls.size() == calls and book.exchanges.size() == 1, "only local shifts and voices on " + id)
	_paths(map) # As at 雪亭: clear of every resident, pass the player smoothly at each route's sharpest bend.
	var portals: Array[Rect2] = []
	for passage: WorldPassageArea2D in map.static_nodes().passages:
		portals.append(passage.global_rect())
	var space := INF
	for route: StreetSchedule.Route in book.routes:
		for step: int in range(0, ceili(route.length) + 8, 8):
			var at := route.point(step)
			for rect: Rect2 in portals:
				space = minf(space, at.distance_to(at.clamp(rect.position, rect.end)))
	_check(space >= MapPlacementValidator.CHARACTER_FOOTPRINT.x, "portal clearance on %s: %.1f" % [id, space])
	var total: Dictionary[StringName, int] = {}
	var peak := 0
	for phase: StringName in [&"dawn", &"sunrise", &"morning", &"noon", &"afternoon", &"evening", &"night", &"midnight"]:
		total[phase] = 0
		for second: int in 120:
			var walkers := book.walkers(phase, second, SEED)
			peak = maxi(peak, walkers.size())
			total[phase] += walkers.size()
		if phase in [&"night", &"midnight"]:
			_check(total[phase] == 0 and book.calls.all(func(c: StreetSchedule.Call) -> bool: return not c.phases.has(phase)) and not book.exchanges[0].phases.has(phase), "no walkers or calls at %s on %s" % [phase, id])
		else:
			_check(total[phase] > 0, "foot traffic at %s on %s" % [phase, id])
	_check(total[&"evening"] < total[&"dawn"] and peak <= book.limit and book.limit <= 16, "quieter at dusk and within the cap on " + id)
	if id == &"guanbei.horse_market":
		_check(total[&"dawn"] < total[&"noon"] and total[&"noon"] >= 4 * 120, "buyers crowd the pen after feeding time")
	print("%s walkers at dawn/noon/dusk, peak: " % id, [total[&"dawn"]/120.0, total[&"noon"]/120.0, total[&"evening"]/120.0, peak])
	_check(not map.traffic.feet.is_empty() and map.traffic.feet.size() <= book.limit, "on-screen cap on " + id)
	for who: StringName in map.traffic.feet:
		_check(map.npcs.find_resident_npc(who) == null, "passing through: " + who)
	map.session.hold_scene(true)
	map.traffic.advance(0.0)
	_check(map.traffic.feet.is_empty(), "clear the stage on " + id)
	map.session.hold_scene(false)
	map.traffic.advance(0.0)
	_check(not map.traffic.feet.is_empty(), "return after the scene on " + id)


func _listen(map: WorldMapController, zone: StringName, cue: String) -> void:
	var traffic := map.traffic
	traffic.advance(0.1)
	_check(_said(_recent(map.hud()), cue), "arrival call at " + zone)
	var lines := map.hud().log_lines().size()
	var pair: StreetSchedule.Exchange = traffic.book.exchanges[0]
	var near := map.resolve_spawn_marker(pair.first).global_position.lerp(map.resolve_spawn_marker(pair.second).global_position, 0.5)
	# Both drovers stand in the corner behind the cart and notice board.
	var yard := near.move_toward(MapPlaces.zone_centre(map, zone), 128.0)
	_check(map.place_player(zone, MapPlaces.spot(map, zone, yard)), "within earshot from the yard at " + zone)
	traffic.advance(6.0)
	_check(traffic._heard.has(0), "hear a local exchange at " + zone)
	traffic.advance(2.0)
	_check(map.hud().log_lines().size() == lines, "no repeated street call at " + zone)


func _market_fight(map: WorldMapController) -> void:
	var herdsman := map.npcs.npc_at_point(&"guanbei.market.herdsman.1")
	_check(map.relocate_player(MARKET, herdsman.spawn_point_id) and map.select_npc(herdsman.character_id), "the seated herdsman is still selectable")
	map.attack_selected()
	_check(map.session.combat_encounter_coordinator().has_active_encounter(), "fight by the horse pen")
	for tick: int in 60:
		map.traffic.advance(0.1)
	_check(map.traffic.feet.is_empty(), "everyone scatters even on the single-zone market map")
