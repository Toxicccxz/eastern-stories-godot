extends "res://tests/runtime/snow_passersby_test.gd"

## Check the painted lanes before anyone yields. Even a currently empty marker
## can be a story encounter, an arrival from a shop or a counter in another hour.
const ARRIVALS: Dictionary[StringName, StringName] = {
	&"city.bridge": &"city.bridge.vendor.1",
	&"choyin.s_street1": &"choyin.s_street1.dough.1",
	&"cloud.nwroad3": &"cloud.nwroad3.garrison.1",
	SQUARE: &"snow.square.inn_entry",
	&"guanbei.gate": &"guanbei.gate.gorge_arrival",
	&"guanbei.market": &"guanbei.market.street_arrival",
	&"fanfang.bazaar_west": &"fanfang.bazaar_west.dock_arrival",
}


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	var session := await _session(tree, SEED)
	session.wait_until_phase([&"morning"])
	for zone: StringName in ARRIVALS:
		var map := await _enter(tree, session, zone, ARRIVALS[zone])
		_check(map != null and map.traffic.book != null and not map.traffic.book.routes.is_empty(), "street timetable at " + zone)
		if map != null and map.traffic.book != null:
			_lanes(map)
			_local_hours(map, zone)
	session.free()
	await tree.process_frame
	TestDay.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _lanes(map: WorldMapController) -> void:
	var markers := PackedVector2Array()
	for node: Node in map.find_children("*", "Marker2D", true, false):
		if node is WorldSpawnMarker2D or node is WorldServicePoint:
			markers.append((node as Marker2D).global_position)
	var passages: Array[Rect2] = []
	for passage: WorldPassageArea2D in map.static_nodes().passages:
		passages.append(passage.global_rect())
	_check(not markers.is_empty() and not passages.is_empty(), "arrival and doorway coverage at " + map.map_id())
	for route: StreetSchedule.Route in map.traffic.book.routes:
		var walk := StreetSchedule.Walker.new()
		walk.route = route
		var carrying := false
		var offsets := PackedVector2Array([Vector2.ZERO])
		for role: StreetSchedule.Role in route.roles:
			carrying = carrying or not role.load_kind.is_empty()
			if role.bodies > 1:
				offsets.append(role.offset_px())
				offsets.append(-role.offset_px())
		var problem := ""
		for step: int in range(0, ceili(route.length) + 8, 8):
			walk.place(minf(step, route.length))
			var angle := -atan2(walk.facing.x, walk.facing.y)
			if carrying:
				for side: float in [-1.0, 1.0]:
					var basket := StreetSchedule.Role.BASKET * Vector2(1.0, side)
					if not map.traffic._open(walk.at + basket.rotated(angle)):
						problem = "basket off the street at %s" % walk.at
						break
				if not problem.is_empty():
					break
			for offset: Vector2 in offsets:
				var at := walk.at + offset.rotated(angle)
				problem = _obstruction(map, at, markers, passages)
				if not problem.is_empty():
					break
			if not problem.is_empty():
				break
		_check(problem.is_empty(), "%s/%s: %s" % [map.map_id(), route.key, problem])


func _obstruction(map: WorldMapController, at: Vector2, markers: PackedVector2Array, passages: Array[Rect2]) -> String:
	if not map.traffic._open(at):
		return "body off the street at %s" % at
	var size := MapPlacementValidator.CHARACTER_FOOTPRINT.x
	for rect: Rect2 in passages:
		if at.distance_squared_to(at.clamp(rect.position, rect.end)) < size * size:
			return "%s crowds passage %s" % [at, rect]
	for point: Vector2 in markers:
		if at.distance_squared_to(point) < size * size:
			return "%s crowds marker %s" % [at, point]
	return ""


func _local_hours(map: WorldMapController, zone: StringName) -> void:
	var book := map.traffic.book
	var centre := MapPlaces.zone_centre(map, zone)
	var noon := _density(book, centre, &"noon")
	var opening := _density(book, centre, &"sunrise")
	print("%s visible walkers at sunrise / noon: %.2f / %.2f" % [zone, opening, noon])
	_check(noon > 0.0, "there is foot traffic at " + zone)
	match zone:
		&"city.bridge":
			_check(_density(book, MapPlaces.zone_centre(map, &"city.nroad1"), &"noon") > 4.0, "busy post road")
			var brush := map.resolve_spawn_marker(&"city.street17.brush_keeper.1").global_position
			var near_brush := INF
			for route: StreetSchedule.Route in book.routes:
				if route.key == "student_day":
					for point: Vector2 in route.points:
						near_brush = minf(near_brush, brush.distance_to(point))
			_check(not _visited(map, &"night").has(&"city.street13"), "the night market stays away from the gaol")
			_check(near_brush <= WorldMapSelection.NEARBY_REACH, "examinees pass the brush shop")
		&"choyin.s_street1":
			_west_street_turns(map)
			_check(opening > noon and noon > _density(book, centre, &"evening"), "morning fair, thinning by dusk")
			var delivery := false
			for route: StreetSchedule.Route in book.routes:
				if route.key == "loom_busy":
					delivery = map.physical_zone(&"choyin.w_street2").contains_center(route.points[0]) and map.physical_zone(&"choyin.n_street2").contains_center(route.points[-1])
			_check(delivery, "dyed cloth travels from the dye works to 老姚布庄")
		&"cloud.nwroad3":
			_check(opening > noon and noon > _density(book, centre, &"evening"), "tea arrives early, last walkers leave for the ferry")
		SQUARE:
			_return_spot(map, &"snow.mstreet4.postoffice_return", &"snow.mstreet4.carter.1")
		&"fanfang.bazaar_west":
			_return_spot(map, &"fanfang.bazaar_north.hall_return", &"fanfang.bazaar_north.luca.1")
			var market := _visited(map)
			_check(market.has(zone) and market.has(&"fanfang.bazaar_east"), "walkers at both ends of the market")
			_check(not market.has(&"fanfang.bazaar_north") and not market.has(&"fanfang.bazaar_slope"), "quiet north lane and temple approach")


## A story NPC can be absent on the first visit. Check the same door
## with the character in place, before their first step.
func _return_spot(map: WorldMapController, arrival: StringName, person: StringName) -> void:
	var at := map.resolve_spawn_marker(arrival).global_position
	var home := map.resolve_spawn_marker(person).global_position
	var distance := at.distance_to(home)
	_check(distance >= MapPlacementValidator.CHARACTER_FOOTPRINT.x and distance <= WorldMapSelection.NEARBY_REACH, "room to leave and talk to %s at %s" % [person, arrival])


## One diagonal step used to skip both connecting rooms. The player reached
## the cloth shop still registered in the west street.
func _west_street_turns(map: WorldMapController) -> void:
	var width := MapPlacementValidator.CHARACTER_FOOTPRINT.x
	var leg := width * 5.0
	for street: StringName in [&"choyin.w_street2", &"choyin.w_street3"]:
		var rect := map.physical_zone(street).global_rect()
		var corner := Vector2(rect.end.x, rect.position.y)
		var start := Transform2D(0.0, corner + Vector2(-0.5, 0.5) * leg)
		var across := Vector2.RIGHT * leg
		var up := Vector2.UP * leg
		_check(not map.traffic._open(corner), "cannot skip the corner at " + street)
		var blocked := map.player_body.test_move(start, across) or map.player_body.test_move(start.translated(across), up)
		_check(not blocked, "room to turn into the next street at " + street)
	# Someone who knocked at night must be able to leave when the dyer returns.
	var door := map.service(&"choyin.door.dye")
	var sill := MapPlaces.spot(map, door.definition.zone_id, door.anchor(), door.definition.reach)
	_check(sill.is_finite() and not map.player_body.test_move(Transform2D(0.0, sill), Vector2.UP * width * 3.0), "clear way out past the dye rack at opening time")


func _visited(map: WorldMapController, phase: StringName = &"") -> Dictionary[StringName, bool]:
	var visited: Dictionary[StringName, bool] = {}
	for route: StreetSchedule.Route in map.traffic.book.routes:
		if not phase.is_empty() and not route.phases.has(phase):
			continue
		for step: int in range(0, ceili(route.length) + 8, 8):
			var section := map._zone_at(route.point(step))
			if section != null:
				visited[section.zone_id] = true
	return visited
