extends "res://tests/runtime/city_doors_test.gd"

## 绮云早市. Test the bends with the real pole on the painted street.
const MARKETS: Array[StringName] = [&"cloud.nwroad1", &"cloud.nwroad2", &"cloud.nwroad3", &"cloud.nroad1", &"cloud.nroad2"]


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	var session: WorldSessionController = await _session(tree, 503)
	session.wait_until_phase([&"morning"])
	var map: WorldMapController = await _enter(tree, session, &"cloud.nwroad3", &"cloud.nwroad3.garrison.1")
	_check(map != null and map.traffic.book != null, "the town's painted walks")
	if map != null and map.traffic.book != null:
		_paths(map)
		_hours(map)
		_clear_street(map)
	session.free()
	await tree.process_frame
	TestDay.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _paths(map: WorldMapController) -> void:
	var book: StreetSchedule = map.traffic.book
	var turns: int = 0
	for route: StreetSchedule.Route in book.routes:
		var carrier: StreetSchedule.Role
		for role: StreetSchedule.Role in route.roles:
			_check(not PersonLooks.card(role.card).is_empty() and not role.lines.is_empty(), role.card)
			if not role.load_kind.is_empty():
				carrier = role
		var walker := StreetSchedule.Walker.new()
		walker.route = route
		for step: int in range(0, ceili(route.length) + 8, 8):
			walker.place(step)
			if not map.traffic._open(walker.at):
				_check(false, "%s blocked at %s" % [route.key, walker.at])
				break
			if carrier != null:
				var angle := atan2(walker.facing.x, walker.facing.y)
				for side: float in [-1.0, 1.0]:
					var basket := walker.at + (StreetSchedule.Role.BASKET * Vector2(1.0, side)).rotated(-angle)
					if not map.traffic._open(basket):
						_check(false, "%s basket blocked at %s" % [route.key, basket])
		if route.key in ["cargo", "home"] and carrier == null:
			_check(false, "missing carrier on " + route.key)
			continue
		if route.key == "cargo":
			for zone: StringName in [&"cloud.nroad1", &"cloud.nwroad2"]:
				var centre := MapPlaces.zone_centre(map, zone)
				var bend := 0
				for i: int in route.points.size():
					if route.points[i].distance_to(centre) < route.points[bend].distance_to(centre):
						bend = i
				_pass(map, route, carrier, route.distances[bend])
				turns += 1
		if route.key in ["cargo", "home"]:
			# Coming from the ferry, the basket can swing into the tea stall.
			# On the way back, keep it clear of the tea house wall as well.
			var inside := Vector2(1018, 1642) if route.key == "cargo" else Vector2(1088, 1536)
			var nearest: int = 0
			for step: int in range(0, ceili(route.length), 4):
				if route.point(step).distance_squared_to(inside) < route.point(nearest).distance_squared_to(inside):
					nearest = step
			_pass(map, route, carrier, nearest, inside)
	_check(turns == 2, "both bends on the way from the ferry")


func _pass(map: WorldMapController, route: StreetSchedule.Route, carrier: StreetSchedule.Role, bend: float, player: Vector2 = Vector2.INF) -> void:
	var foot := WorldMapTraffic.Foot.new()
	foot.body = Node2D.new()
	map.add_child(foot.body)
	var before := map.player_body.global_position
	if not player.is_finite():
		player = route.point(bend)
	map.player_body.global_position = player
	var closest := INF
	for step: int in range(-160, 161):
		var walk := StreetSchedule.Walker.new()
		walk.route = route
		walk.role = carrier
		walk.place(bend + step)
		map.traffic._move(foot, walk)
		for side: float in [-1.0, 1.0]:
			var basket := foot.body.global_position + (StreetSchedule.Role.BASKET * Vector2(1.0, side)).rotated(-foot.turned)
			closest = minf(closest, basket.distance_to(player))
			if not map.traffic._open(basket):
				_check(false, "passed into a stall at %s" % basket)
	_check(closest >= 20.0, "both baskets clear the player at %s (%.1f)" % [player, closest])
	map.player_body.global_position = before
	foot.body.free()


func _hours(map: WorldMapController) -> void:
	var book: StreetSchedule = map.traffic.book
	for phase: StringName in [&"dawn", &"sunrise", &"morning", &"noon", &"afternoon", &"evening"]:
		var visits: Dictionary[StringName, int] = {}
		for second: int in 40:
			for walk: StreetSchedule.Walker in book.walkers(phase, second, 503):
				var zone := map._zone_at(walk.at)
				if zone != null:
					visits[zone.zone_id] = visits.get(zone.zone_id, 0) + 1
				if phase == &"evening":
					_check(map.physical_zone(&"cloud.dukou").contains_center(walk.route.points[-1]), "heading to the ferry")
		for street: StringName in MARKETS:
			_check(visits.has(street), "%s has traffic at %s" % [street, phase])
		if phase in [&"morning", &"noon", &"afternoon"]:
			_check(visits[MARKETS[0]] + visits[MARKETS[2]] > visits[MARKETS[3]] + visits[MARKETS[4]], "busier by both doors of 香茗坊")
	for phase: StringName in [&"night", &"midnight"]:
		_check(book.walkers(phase, 0, 503).is_empty(), "the market sleeps at %s" % phase)


func _clear_street(map: WorldMapController) -> void:
	var traffic := map.traffic
	_check(not traffic.feet.is_empty(), "the market is open")
	map.session.hold_scene(true)
	traffic.advance(0.0)
	_check(traffic.feet.is_empty(), "clear the stage")
	map.session.hold_scene(false)
	traffic.advance(0.0)
	_check(not traffic.feet.is_empty(), "return after the scene")
	var guard: NpcRuntimeState = map.npcs.npc_at_point(&"cloud.nwroad3.garrison.1")
	_check(guard != null and guard.definition_id == traffic.book.guard and map.select_npc(guard.character_id), "one of the two original guards")
	map.attack_selected()
	_check(map.session.combat_encounter_coordinator().has_active_encounter(), "fight at the tea house")
	for tick: int in 40:
		traffic.advance(0.1)
	_check(traffic.feet.is_empty(), "the street clears and nobody joins the fight")
