extends "res://tests/runtime/city_doors_test.gd"

enum Turn { NONE, CORNER, REVERSE, STOP, START }

## The same encounter sampled at different frame rates. Use the real West Street
## road and a single walker, with the timetable and player input controlled here.
func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	var session: WorldSessionController = await _session(tree, 11293)
	var map := await _enter(tree, session, &"city.southdoor", &"city.southdoor.guard.1")
	var post := map.npcs.npc_at_point(&"city.southdoor.guard.1")
	var guard := map.runtime_body_for_character(post.character_id)
	var station := guard.global_position
	map.player_body.global_position = station + Vector2.RIGHT * 40.0
	map.player_body.placed()
	await tree.physics_frame
	session.set_process(true)
	for tick: int in 95:
		MapRoute.press_action(map.player_body, &"move_left")
		await tree.physics_frame
	MapPlaces.release()
	session.set_process(false)
	_check(guard.global_position == station and map.player_body.global_position.distance_to(station) < 35.0, "the guard cannot be shoved off his post")
	var keeper := map.service(&"city.street12.tea").keeper()
	_check(keeper != null and not map.npc_life.step_aside(map.runtime_body_for_character(keeper.character_id)), "the tea seller stays by her crock")
	map.traffic.leave()
	var covered := false
	for route: StreetSchedule.Route in map.traffic.book.routes:
		if route.key == "west_day":
			covered = true
			for fps: int in [30, 60, 120]:
				_meet(map, route, fps, Vector2.LEFT, 0)
				_meet(map, route, fps, Vector2.DOWN, 0)
				_meet(map, route, fps, Vector2.LEFT, 28)
				_meet(map, route, fps, Vector2.RIGHT, 0)
			# Approach diagonally, then turn to walk alongside the lane.
			_meet(map, route, 24, Vector2.LEFT, -34, Turn.CORNER)
			# Stop briefly after passing, then turn back and overtake.
			_meet(map, route, 30, Vector2.LEFT, 2, Turn.REVERSE)
			# Overtake and stop in front of the person just passed.
			_meet(map, route, 60, Vector2.RIGHT, 0, Turn.STOP)
			# Start diagonally just as the walker brushes past.
			_meet(map, route, 60, Vector2.ONE.normalized(), 0, Turn.START)
			# TEST-ONLY: side of the north gate. The near shoulder has
			# no room against the wall, so take the other side.
			var narrow := StreetSchedule.Route.new()
			narrow.points = [Vector2(1208, 1200), Vector2(1208, 912)]
			narrow.length = narrow.points[0].distance_to(narrow.points[1])
			narrow.distances.append(narrow.length)
			narrow.speed = route.speed
			narrow.roles = route.roles
			_meet(map, narrow, 60, Vector2.LEFT, 0)
	_check(covered, "walk the west street")
	await _yard(tree, session)
	session.free()
	await tree.process_frame
	TestDay.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _meet(map: WorldMapController, route: StreetSchedule.Route, fps: int, direction: Vector2, offset: float, turn: Turn = Turn.NONE) -> void:
	var foot := WorldMapTraffic.Foot.new()
	foot.body = Node2D.new()
	map.add_child(foot.body)
	var here := route.distances[1] / 2.0
	var forward := route.points[0].direction_to(route.points[1])
	var player := map.player_body
	var peak := 0.0
	var drift := 0.0
	var gap := INF
	var backwards := 0.0
	var turned := 0.0
	var yaw := 0.0
	var launch := Vector2(4.95, -4.95)
	var clear := true
	for tick: int in range(-fps * 2, fps * 2 + 1):
		var t := float(tick) / fps
		var walk := StreetSchedule.Walker.new()
		walk.route = route
		walk.role = route.roles[0]
		walk.place(here + route.speed * t)
		var limit := 88.0 if direction == Vector2.DOWN else 270.0
		var along := clampf(player.movement_speed * t, -limit, limit)
		player.global_position = route.point(here) + (direction * along + Vector2.DOWN * offset).rotated(forward.angle())
		player.velocity = direction.rotated(forward.angle()) * player.movement_speed if absf(along) < limit else Vector2.ZERO
		if turn == Turn.CORNER and t < -0.32:
			var knee := Vector2(player.movement_speed * 0.32, offset)
			var approach := Vector2(-1, 1).normalized() * player.movement_speed
			player.global_position = route.point(here) + (knee + approach * maxf(-0.45, t + 0.32)).rotated(forward.angle())
			player.velocity = approach.rotated(forward.angle()) if t > -0.77 else Vector2.ZERO
		if turn == Turn.REVERSE and t > 0.10:
			var back := clampf(t - 0.23, 0, 1.25)
			var pos := Vector2((back - 0.10) * player.movement_speed, offset)
			player.global_position = route.point(here) + pos.rotated(forward.angle())
			player.velocity = forward * player.movement_speed if back > 0 and back < 1.25 else Vector2.ZERO
		if turn == Turn.STOP:
			var stop := clampf(player.movement_speed * (t + 0.2), -limit, 0.0)
			player.global_position = route.point(here) + forward * stop
			player.velocity = forward * player.movement_speed if stop > -limit and stop < 0 else Vector2.ZERO
		if turn == Turn.START:
			var speed := player.movement_speed * clampf((t - 16.0 / 60) / 0.08, 0, 1)
			launch += direction * speed / fps
			player.global_position = route.point(here) + launch.rotated(forward.angle())
			player.velocity = direction.rotated(forward.angle()) * speed
		var before := foot.body.global_position
		map.traffic._move(foot, walk)
		var at := foot.body.global_position
		if tick == 0 and direction == Vector2.DOWN and fps == 60:
			_projection(map, foot)
		var step := at - before
		if tick > -fps * 2:
			peak = maxf(peak, step.length() * fps)
			backwards += maxf(0.0, -step.dot(forward))
			var facing := Vector2(sin(foot.turned), cos(foot.turned))
			if step.length() > 0.01:
				yaw = maxf(yaw, absf(step.angle_to(facing)))
			if absf(t) < 0.8:
				turned = maxf(turned, absf(forward.angle_to(facing)))
		clear = clear and map.traffic._open(at)
		gap = minf(gap, at.distance_to(player.global_position))
		drift = maxf(drift, at.distance_to(walk.at))
	var rest := foot.body.global_position.distance_to(foot.walker.at)
	var note := "fps=%d %s offset=%.0f speed=%.2f drift=%.2f gap=%.2f wrong way=%.2f turn=%.2f yaw=%.2f end=%.2f" % [fps, direction, offset, peak, drift, gap, backwards, turned, yaw, rest]
	var pace := 1.251 if turn == Turn.START else 0.8
	_check(clear and peak <= player.movement_speed * pace and drift <= 48 and backwards < 2, note)
	_check(gap >= 34 and turned > 0.05 and yaw < PI / 6 and rest < 1.0, note)
	foot.body.free()


## The display follows the 2D anchor through the pass. It never needs
## a second avoidance offset, and the anchor is not a resident of the map.
func _projection(map: WorldMapController, foot: WorldMapTraffic.Foot) -> void:
	var id := &"street/test"
	foot.walker.id = id
	map.traffic.feet[id] = foot
	var view := VoxelTraffic.new()
	var world := Node3D.new()
	map.add_child(world)
	view.sync(world, map)
	var model := view.models[id]
	_check(model.position.is_equal_approx(VoxelMapGeometry.point(foot.body.global_position, 0.02)) and is_zero_approx(angle_difference(model.rotation.y, foot.turned)), "no second displacement in the voxel view")
	_check(map.find_resident_npc(id) == null, "the passer remains outside the roster")
	map.traffic.feet.erase(id)
	world.free()


func _yard(tree: SceneTree, session: WorldSessionController) -> void:
	var map := await _enter(tree, session, &"snow.school2", &"snow.school2.trainee.1")
	var npc := map.npcs.npc_at_point(&"snow.school2.trainee.1")
	var body := map.runtime_body_for_character(npc.character_id)
	var player := map.player_body
	var home := body.global_position
	player.global_position = home + Vector2.DOWN * 40.0
	player.placed()
	await tree.physics_frame
	session.set_process(true)
	var gap := INF
	var stayed := true
	var walked := false
	var walker := map.npc_walker()
	for tick: int in 110:
		MapRoute.press_action(player, &"move_up")
		await tree.physics_frame
		gap = minf(gap, body.global_position.distance_to(player.global_position))
		if tick < 54:
			stayed = stayed and body.global_position == home
		if walker.is_strolling(npc.character_id):
			walked = true
	MapPlaces.release()
	session.set_process(false)
	_check(stayed and walked and gap > 33.8, "the trainee yields after a full push, both bodies stay solid")
	_check(body.global_position.distance_to(home) <= 48.0 and player.global_position.y < home.y, "the way is clear, the trainee is still at his station")
	# Lean again at the new spot. His reach still starts at the marker.
	player.global_position = body.global_position + Vector2.DOWN * 35.0
	player.placed()
	await tree.physics_frame
	_check(map.npc_life.step_aside(body), "one more short step is available")
	var target := walker.rest_position(npc.character_id, body)
	_check(target.distance_to(home) <= 48.0, "the second step cannot carry him away")
	walker.advance(0.06)
	var mid_step := body.global_position
	player.global_position = target
	walker.advance(0.3)
	_check(not walker.is_walking(npc.character_id) and body.global_position == mid_step and mid_step.distance_to(target) >= 34.0, "stepping into the path of a moving resident stops him, without a snap")
	_check(MapPlacementValidator.is_valid_character_position(map, &"snow.school2", mid_step) and Work.capture(session) != null, "a save accepts the stopped body")
