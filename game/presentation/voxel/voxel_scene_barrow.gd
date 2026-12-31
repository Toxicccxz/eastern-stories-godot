extends Node3D

## The bar across the road is a blade. The driver needs both hands to
## swing his load clear before he can answer it. Then two men spring past
## the speakers at a different target.
const Person = preload("res://presentation/voxel/actors/voxel_person.gd")
const Pose = preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const BAR: float = 1.48
const PUSH: float = 0.44
const STOP: float = 1.5
const DRAW: float = 1.83
const LEAP: float = 0.36
const STAGGER: float = 0.32
const LAND: float = 1.28
const UP := Vector3.UP
const BANK := Vector3(-3.62, 0, -0.55)
const RIDGE := Vector3(0.03, 0, -2.15)
const BLOCK := Vector3(-1.87, 0, -1.04)
const DRIVER := Vector3(1.94, 0, -1.04)

var pose: Callable
var focus := Vector3.INF
var size: float = 0.0
var impact: float = 0.0
var cart: Node3D
var mask: Node3D
var _wheel: Node3D
var _flag: Node3D
var _stones: Node3D
var _occlusion: VoxelOcclusion
var _show: Dictionary
var _cast: Array[Node3D] = []
var _last: WorldMapStaging.Run
var _rush: Array[WorldMapStaging.Run] = []
var _ground: Vector2


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	impact = 0.0
	var held := stage.roadblock if live else null
	# Bridge the alert, unless the player has already moved away.
	if not live and _last != null and not view.staged and not view.placing() and stage.fight_nears() and view.map.player_body.global_position == _ground:
		held = _last
	if held == null or not view.actors.has(held.id) or not view.actors.has(held.other_id) or not view.actors.has(view.map.player_body.character_id):
		if _occlusion != null:
			_release()
		return
	var player := view.map.player_body.character_id
	var cast: Array[Node3D] = [view.actors[held.id], view.actors[held.other_id], view.actors[player]]
	var shove := -1.0
	var address := 0.0
	if live:
		_rush.clear()
		for run: WorldMapStaging.Run in stage.takes():
			if run.act == &"spring_out" and run.other_id == player:
				_rush.append(run)
			elif run.act == &"shove_barrow" and run.id == held.other_id:
				shove = run.elapsed
			elif run.act == &"face" and run.id == held.id:
				address = smoothstep(0.0, 1.0, run.progress())
		_last = held if not _rush.is_empty() else null
		_ground = view.map.player_body.global_position
	for run: WorldMapStaging.Run in _rush:
		if view.actors.has(run.id):
			cast.append(view.actors[run.id])
	_prepare(view, held, cast)
	var attack := _rush[0].elapsed if not _rush.is_empty() else -1.0
	var parked := attack >= 0.0 or stage.pose(held.other_id) == WorldMapStaging.POSE_GUARD
	var turn := SceneStage.seconds(&"shove_barrow") if shove < 0.0 and parked else shove
	var man := _bar(held, stage, turn, attack, address)
	var driver := _push(held.other_id, stage, turn)
	var target := _brace(player, man, turn, attack)
	for run: WorldMapStaging.Run in _rush:
		_spring(run, stage, target)
	if attack >= 0.0:
		var close := smoothstep(0.85, LAND + STAGGER + 0.14, attack)
		impact = smoothstep(LAND - 0.08, LAND, attack) - smoothstep(LAND, LAND + 0.26, attack)
		focus = transform * Vector3(-0.32, 1.38 - 0.43 * close - 0.06 * impact, -0.39 + 1.17 * close)
		size = 7.78 - 2.33 * close - 0.15 * impact
	elif shove >= 0.0:
		var follow := smoothstep(PUSH, STOP, shove)
		var answer := smoothstep(STOP, DRAW + 0.53, shove)
		var load := driver + Vector3(0.98 * follow, 0.89, 0.77 + 0.38 * follow)
		focus = transform * load.lerp(Vector3(0.39, 1.16, -0.56), answer)
		size = 3.61 + 0.51 * follow + 0.12 * answer
	elif stage.takes().has(held):
		var rise := smoothstep(0.21, BAR + 0.13, held.elapsed)
		focus = transform * (man + Vector3(0.54 - 0.94 * rise, 0.76 + 0.18 * rise, 0.36 - 0.3 * rise))
		size = 4.2 - 0.6 * rise
	elif parked and stage.shot_frame() == &"near":
		focus = transform * (man + Vector3(-0.59, 1.19, -0.43))
		size = WorldVoxelView.MIN_SIZE
	else:
		focus = transform * Vector3(0, 0.89, 0.03)
		size = 4.91


func _prepare(view: WorldVoxelView, held: WorldMapStaging.Run, cast: Array[Node3D]) -> void:
	var right := view.camera.basis.x.normalized()
	var zone := view.map.physical_zone(held.room)
	var centre := zone.global_rect().get_center() if zone != null else view.map.player_body.global_position
	var road := Transform3D(Basis(right, UP, right.cross(UP)), VoxelMapGeometry.point(centre, 0.02))
	if _cast == cast and transform.is_equal_approx(road):
		return
	transform = road
	_cast = cast
	_occlusion = view.occlusion
	_occlusion.hold_show(global_transform, Rect2(-4.4, -3.2, 8.7, 5.9), 0.25, 3.0, cast)
	_occlusion.lend_figure(view.geometry.ambience)
	_occlusion.lend(12.0)
	_show = _occlusion.show
	if _stones != null:
		return
	var shapes := Shapes.new()
	_stones = Node3D.new()
	add_child(_stones)
	# Two lines of cover. Leave a lane around the first for the step out.
	for at: Vector3 in [BANK, RIDGE]:
		var side := -1.0 if at == BANK else 1.0
		shapes.shard(_stones, at + UP * 0.59, Vector3(1.28, 1.34, 0.88), "885241", 1, -0.35 * side)
		shapes.shard(_stones, at + Vector3(0.67 * side, 0.38, 0.24), Vector3(0.84, 0.87, 0.8), "734535", 3, 0.74 * side)
		shapes.shard(_stones, at + Vector3(-0.21 * side, 0.21, 0.46), Vector3(0.81, 0.54, 0.62), "a66949", 5, 0.16 * side)
		shapes.shard(_stones, at + Vector3(-0.57 * side, 0.07, 0.38), Vector3(0.53, 0.28, 0.33), "a7653e", 6, -0.39)
		for i: int in 6:
			var chip := Vector3(sin(i * 2.2) * 0.96, 0.028, 0.89 + 0.18 * cos(i * 1.51))
			shapes.shard(_stones, at + chip, Vector3(0.24, 0.14, 0.18) * (1.0 - 0.09 * i), "92563b", i, i * 0.7)
	var leader := cast[0].get_child(0) as Person if cast[0].get_child_count() > 0 else null
	if leader != null:
		mask = Node3D.new()
		leader.neck.add_child(mask)
		mask.position = leader.head_point(Vector3(0, 1.33, 0.2))
		mask.scale = Vector3.ONE * leader.head_scale()
		shapes.box(mask, Vector3.ZERO, Vector3(0.47, 0.15, 0.15), "1a1920")
		shapes.box(mask, Vector3(0, 0.035, 0.08), Vector3(0.25, 0.092, 0.06), "302f39")
		shapes.box(mask, Vector3(0, -0.092, 0.02), Vector3(0.34, 0.08, 0.15), "23222a")
		shapes.box(mask, Vector3(0, 0.03, -0.16), Vector3(0.48, 0.09, 0.16), "1a1920")
	shapes.flush()
	var escort := cast[1].get_child(0) as Person if cast[1].get_child_count() > 0 else null
	if escort != null:
		cart = escort.copy_barrow()
	if cart != null:
		add_child(cart)
		cart.show()
		_wheel = cart.get_node("Wheel") as Node3D
		_flag = cart.get_node("Pennant") as Node3D


func _release() -> void:
	if _occlusion != null and is_same(_occlusion.show, _show):
		_occlusion.clear_show()
	_occlusion = null
	for node: Node3D in [mask, cart, _stones]:
		if is_instance_valid(node):
			node.hide()
			node.queue_free()
	mask = null
	cart = null
	_stones = null
	_cast.clear()
	_rush.clear()
	_last = null


func _exit_tree() -> void:
	_release()


func _bar(held: WorldMapStaging.Run, stage: WorldMapStaging, shove: float, attack: float, address: float) -> Vector3:
	var t := held.elapsed
	var rise := smoothstep(0.19, 0.93, t)
	var stride := smoothstep(0.59, BAR, t)
	var plant := sin(PI * stride)
	var draw := smoothstep(BAR - 0.34, BAR, t)
	var settle := smoothstep(BAR + 0.08, BAR + 0.76, t)
	var at := (BANK - Vector3(0, 0, 0.85)).lerp(BLOCK, stride)
	var body := Pose.named(&"rest").copy()
	body.hip.y = -0.45 + 0.37 * rise - 0.04 * plant
	body.lean = 0.68 - 0.62 * rise + 0.16 * plant
	body.head = Vector2(-0.42 * (1.0 - rise) - 0.14 * address, -0.23 * draw + 0.35 * smoothstep(0.14, 0.84, attack))
	body.turn = 0.36 * rise - 0.64 * draw
	body.foot_lead = Vector3(-0.2, 0.22 * plant, 0.32 * stride)
	body.foot_off = Vector3(0.2, 0.13 * sin(PI * smoothstep(1.09, 1.57, t)), -0.21 * stride)
	body.lead = Vector3(0.68, -0.51, 0.58).lerp(Vector3(-0.04, -0.07 - 0.17 * settle + 0.11 * address, 0.94), draw)
	body.off = Vector3(-0.24, -0.71, 0.49).lerp(Vector3(0.32, -0.68, -0.51), draw)
	body.blade = Pose.along(Vector3(-0.55, 0.9, 0.2), UP).slerp(Pose.along(Vector3(-0.08, 0.13 - 0.12 * settle, 1), UP), draw)
	var trail := smoothstep(PUSH, STOP, shove) - smoothstep(STOP, DRAW + 0.39, shove)
	var face := Vector3(1, 0, 0.45 + 0.32 * trail)
	pose.call(held.id, transform * at, basis * face, body, stage.weapon_of(held.id) if t >= BAR - 0.26 else "")
	return at


## Swing the shafts first, step through the shove, release the handles.
## The wheel runs on alone and the pole rocks as the two feet touch down.
func _push(id: StringName, stage: WorldMapStaging, t: float) -> Vector3:
	var gather := smoothstep(0.0, PUSH, t)
	var swing := smoothstep(PUSH - 0.1, PUSH + 0.52, t)
	var roll := smoothstep(PUSH + 0.23, STOP, t)
	var open := smoothstep(0.86, 1.11, t)
	var back := smoothstep(1.05, DRAW, t)
	var pull := smoothstep(DRAW - 0.09, DRAW + 0.33, t)
	var dir := Basis(UP, -0.34 + 1.19 * swing)
	var steer := DRIVER + (Basis(UP, -0.34).z - dir.z) * 0.48
	var at := steer + dir.z * (0.38 * swing - 0.08 * (gather - swing))
	if cart != null:
		var stop := maxf(0.0, t - STOP)
		var kick := sin(23.0 * stop) * exp(-7.6 * stop)
		var axle := _wheel.position
		var tilt := Basis(Vector3.RIGHT, 0.17 + 0.043 * gather - 0.267 * roll + 0.056 * kick)
		var grip := steer + dir.z * (1.54 * roll - 0.08 * (gather - swing))
		cart.transform = Transform3D(dir * tilt, grip + dir * (axle - tilt * axle))
		_wheel.rotation.x = 1.54 * roll / axle.y
		_flag.rotation.z = 0.26 * sin(PI * swing) - 0.11 * sin(PI * roll)
		_flag.rotation.x = -0.29 * sin(PI * roll) + 0.39 * kick
	at = at.lerp(DRIVER, back)
	var face := dir.z.slerp(Vector3(-1, 0, 0.27).normalized(), back)
	var body := Pose.named(&"rest").copy()
	body.hip.y = -0.11 - 0.08 * (gather - swing) + 0.04 * back
	body.lean = 0.25 + 0.28 * (swing - open) - 0.18 * back
	body.head = Vector2(0.16 * (gather - open), -0.76 * (1.0 - gather) - 0.55 * (open - back))
	body.foot_lead = Vector3(-0.17, 0.16 * sin(PI * swing), 0.13 + 0.23 * swing - 0.06 * back)
	body.foot_off = Vector3(0.18, 0.19 * sin(PI * back), -0.14 - 0.19 * swing + 0.11 * back)
	body.lead = Vector3(0.38, -0.54 + 0.22 * (gather - swing), 0.62 + 0.22 * swing)
	body.off = body.lead * Vector3(-1, 1, 1)
	body.lead = body.lead.lerp(Vector3(0.66, -0.66, 0.43), open)
	body.off = body.off.lerp(Vector3(-0.23, -0.71, 0.41), open)
	body.lead = body.lead.lerp(Vector3(-0.32, 0.23, 0.87), pull)
	body.off = body.off.lerp(Vector3(0.31, -0.45, -0.59), pull)
	body.turn = 0.38 * back - 0.76 * pull
	body.blade = Pose.along(Vector3(0.1, -0.89, 0.48), Vector3.RIGHT).slerp(Pose.along(Vector3(-0.45, 0.81, 0.26), Vector3.RIGHT), pull)
	body = Pose.mix(body, Pose.named(&"guard_blade"), smoothstep(DRAW + 0.31, DRAW + 0.64, t))
	pose.call(id, transform * at, basis * face, body, stage.weapon_of(id) if t >= DRAW else "")
	return at


func _brace(id: StringName, man: Vector3, shove: float, attack: float) -> Vector3:
	var brace := smoothstep(LEAP + 0.13, LAND, attack)
	var glance := smoothstep(0.11, 0.88, shove) - smoothstep(DRAW + 0.53, DRAW + 1.16, shove)
	var at := Vector3(-0.21, 0, 1.52 + 0.3 * brace)
	var body := Pose.mix(Pose.named(&"rest"), Pose.named(&"guard"), brace).copy()
	body.lean -= 0.24 * sin(PI * brace)
	body.head.y = 0.59 * (smoothstep(LEAP, 0.77, attack) - smoothstep(0.95, LAND + STAGGER, attack)) - 0.57 * glance
	body.foot_off.y += 0.18 * sin(PI * brace)
	var face := (man.lerp(DRIVER, 0.59 * glance) - at).normalized().lerp(Vector3(-0.32, 0, -1), brace)
	pose.call(id, transform * at, basis * face, body)
	return at


func _spring(run: WorldMapStaging.Run, stage: WorldMapStaging, target: Vector3) -> void:
	var first := run.index == 0
	var start := (BANK if first else RIDGE) - Vector3(0, 0, 0.85)
	var end := Vector3(-2.02, 0, 1.82) if first else Vector3(1.31, 0, 1.41)
	var t := run.elapsed - STAGGER * run.index
	var flight := clampf((t - LEAP) / (LAND - LEAP), 0.0, 1.0)
	var vault := 4.0 * flight * (1.0 - flight)
	var spring := smoothstep(LEAP - 0.17, LEAP + 0.08, t)
	var land := smoothstep(LAND - 0.09, LAND + 0.05, t)
	var sink := land - smoothstep(LAND + 0.07, LAND + 0.39, t)
	var ready := smoothstep(0.49, 0.94, flight)
	var at := start.lerp(end, flight) + Vector3(-0.62 if first else -0.42, 1.44 if first else 1.65, 0) * vault
	var way := (end - start).normalized().lerp((target - end).normalized(), ready)
	var body := Pose.named(&"guard_blade").copy()
	body.hip.y -= 0.37 * (1.0 - spring) + 0.21 * sink
	body.lean += 0.62 * (1.0 - spring) + 0.29 * vault + 0.24 * sink
	body.turn += 0.31 * vault
	body.foot_lead += Vector3(0, 0.31, 0.15) * vault
	body.foot_off += Vector3(0, 0.26, -0.24) * vault
	body.off += Vector3(0.37, 0.51, -0.77) * vault
	body.lead = body.lead.lerp(Vector3(-0.47, 0.65 if first else 0.23, 0.24), vault)
	body.blade = Pose.along(Vector3(0.19, 0.36, 1), Vector3.RIGHT).slerp(Pose.along(Vector3(-0.88, 0.35, 0.21), UP), vault)
	pose.call(run.id, transform * at, basis * way, body, stage.weapon_of(run.id))
