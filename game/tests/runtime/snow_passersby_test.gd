extends "res://tests/runtime/city_doors_test.gd"

## 雪亭镇. The square gets the foot traffic, not the post road (mstreet1/4.c).
const SQUARE: StringName = &"snow.square"
const SEED: int = 11293


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	var session: WorldSessionController = await _session(tree, SEED)
	session.wait_until_phase([&"morning"])
	var city: WorldMapController = await _enter(tree, session, &"city.bridge", &"city.bridge.vendor.1")
	var map: WorldMapController = await _enter(tree, session, SQUARE, &"snow.square.inn_entry")
	_check(map != null and map.traffic.book != null, "the painted town has a timetable")
	if map != null and map.traffic.book != null:
		_paths(map)
		_hours(map, city)
		await _street(tree, map)
	session.free()
	await tree.process_frame
	TestDay.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _paths(map: WorldMapController) -> void:
	var occupied := PackedVector2Array()
	for spawn: NpcSpawnDefinition in GameContent.catalog().spawns_for_map(map.map_id()):
		for point: StringName in spawn.spawn_point_ids():
			occupied.append(map.resolve_spawn_marker(point).global_position)
	for route: StreetSchedule.Route in map.traffic.book.routes:
		for role: StreetSchedule.Role in route.roles:
			_check(not PersonLooks.card(role.card).is_empty() and not role.lines.is_empty(), role.card)
		var nearest := INF
		for step: int in range(0, ceili(route.length) + 8, 8):
			var at := route.point(step)
			if not map.traffic._open(at):
				_check(false, "%s blocked at %s" % [route.key, at])
				break
			for other: Vector2 in occupied:
				nearest = minf(nearest, at.distance_to(other))
		_check(nearest >= MapPlacementValidator.CHARACTER_FOOTPRINT.x, "%s leaves the residents and story cast room (%.1f)" % [route.key, nearest])
		var bend := 0.0
		var sharpest := 0.0
		for i: int in range(1, route.points.size() - 1):
			var incoming := route.points[i] - route.points[i - 1]
			var outgoing := route.points[i + 1] - route.points[i]
			_check(not incoming.is_zero_approx() and not outgoing.is_zero_approx(), "distinct points: " + route.key)
			var turn := absf(incoming.angle_to(outgoing))
			if turn > sharpest:
				sharpest = turn
				bend = route.distances[i]
		_pass(map, route, bend)


## Put the player in the sharpest bend and follow the actual detour one pixel at a time.
func _pass(map: WorldMapController, route: StreetSchedule.Route, bend: float) -> void:
	var original := map.player_body.global_position
	map.player_body.global_position = route.point(bend)
	var foot := WorldMapTraffic.Foot.new()
	foot.body = Node2D.new()
	map.add_child(foot.body)
	var closest := INF
	var longest := 0.0
	for offset: int in range(-130, 131):
		var walker := StreetSchedule.Walker.new()
		walker.route = route
		walker.role = route.roles[0]
		walker.place(bend + offset)
		var before := foot.body.global_position
		map.traffic._move(foot, walker)
		var at := foot.body.global_position
		closest = minf(closest, at.distance_to(map.player_body.global_position))
		if offset > -130:
			longest = maxf(longest, at.distance_to(before))
		if not map.traffic._open(at):
			_check(false, "%s leaves the street passing at %s" % [route.key, at])
			break
	_check(closest >= MapPlacementValidator.CHARACTER_FOOTPRINT.x and longest < 8.0 and foot.body.global_position.distance_to(route.point(bend + 130)) < 1.0, "%s passes smoothly, gap %.1f, step %.1f" % [route.key, closest, longest])
	foot.body.free()
	map.player_body.global_position = original


## The same two-minute, fixed-angle view as city_people_test.gd at 天桥.
func _density(book: StreetSchedule, centre: Vector2, phase: StringName) -> float:
	var count := 0
	for second: int in 120:
		for walk: StreetSchedule.Walker in book.walkers(phase, second, SEED):
			var gap := walk.at - centre
			if absf(gap.x - gap.y) < 965 and absf(gap.x + gap.y) < 830:
				count += walk.role.bodies
	return count / 120.0


func _hours(map: WorldMapController, city: WorldMapController) -> void:
	var book := map.traffic.book
	var capital := city.traffic.book
	_check(book.limit * 2 < capital.limit, "less than half the capital's on-screen cap")
	var square := MapPlaces.zone_centre(map, SQUARE)
	var bridge := MapPlaces.zone_centre(city, &"city.bridge")
	for phase: StringName in [&"dawn", &"sunrise", &"morning", &"noon", &"afternoon", &"evening"]:
		var local := _density(book, square, phase)
		var comparison := _density(capital, bridge, phase)
		print("snow square / city bridge at %s: %.2f / %.2f" % [phase, local, comparison])
		_check(local > 0 and local * 2 < comparison, "lively but small at " + phase)
		var visits: Dictionary[StringName, int] = {}
		for second: int in 60:
			for walk: StreetSchedule.Walker in book.walkers(phase, second, SEED):
				var zone := map._zone_at(walk.at)
				if zone != null:
					visits[zone.zone_id] = visits.get(zone.zone_id, 0) + 1
		_check(visits.has(SQUARE) and visits.has(&"snow.school1") and not visits.has(&"snow.mstreet4"), "the square and the school, quiet at the post: " + phase)
	for phase: StringName in [&"night", &"midnight"]:
		_check(book.walkers(phase, 0, SEED).is_empty() and book.routes.all(func(route: StreetSchedule.Route) -> bool: return not route.phases.has(phase)), "quiet at " + phase)


func _street(tree: SceneTree, map: WorldMapController) -> void:
	var traffic := map.traffic
	_check(_count_in(map.session, SQUARE, &"snow.npc.trav_blade") == 3, "three original travellers")
	_check(await MapPlaces.drive_to_zone(tree, map, &"snow.mstreet1"), "walk from the inn past the wooden frame")
	_check(_said(_recent(map.hud()), "两把刀"), "hear the square and the school")
	var lines := map.hud().log_lines().size()
	traffic.advance(3.0)
	_check(map.hud().log_lines().size() == lines, "only once per phase")
	_check(not traffic.feet.is_empty() and traffic.feet.size() <= traffic.book.limit, "passers on screen")
	for id: StringName in traffic.feet:
		_check(map.npcs.find_resident_npc(id) == null, "not a resident: " + id)
	map.session.hold_scene(true)
	traffic.advance(0.0)
	_check(traffic.feet.is_empty(), "clear the stage")
	map.session.hold_scene(false)
	traffic.advance(0.0)
	_check(not traffic.feet.is_empty(), "return after the scene")
	var pair: StreetSchedule.Exchange = traffic.book.exchanges[0]
	var near := map.resolve_spawn_marker(pair.first).global_position.lerp(map.resolve_spawn_marker(pair.second).global_position, 0.5)
	_check(map.place_player(SQUARE, near), "between the two travellers")
	traffic.advance(6.0)
	_check(traffic._heard.has(0), "within earshot of both travellers")
	var npc := map.npcs.npc_at_point(pair.first)
	_check(map.relocate_player(SQUARE, pair.first) and map.select_npc(npc.character_id), "the traveller is still selectable")
	map.attack_selected()
	_check(map.session.combat_encounter_coordinator().has_active_encounter(), "fight on the square")
	for tick: int in 60:
		traffic.advance(0.1)
	_check(traffic.feet.is_empty(), "the bystanders scatter")
