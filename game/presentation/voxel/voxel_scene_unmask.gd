extends Node3D

## The man who gives the order never raises his sword. The gate opens up
## between the two who obey it, just before they spring past the censer.
const Pose := preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const UP := Vector3.UP
const TURN: float = 0.66
const LUNGE: float = 6.65
const LAND: float = 7.33
const STAGGER: float = 0.32

var pose: Callable
var focus := Vector3.INF
var size: float = 0.0
var impact: float = 0.0
var _last: WorldMapStaging.Run
var _rush: WorldMapStaging.Run
var _ground: Vector2


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	impact = 0.0
	var order := stage.order if live else null
	# Stay on the closing ring through the alert, until battle takes the cast.
	if not live and _last != null and not view.staged and not view.placing() and stage.fight_nears() and view.map.player_body.global_position == _ground:
		order = _last
	if order == null or not view.actors.has(order.id) or not view.actors.has(view.map.player_body.character_id):
		_last = null
		_rush = null
		return
	var beat := _rush
	if live:
		beat = null
		for run: WorldMapStaging.Run in stage.takes():
			if run.id == order.id and run.act in [&"wheel_round", &"press_in"]:
				beat = run
		_rush = beat if beat != null and beat.act == &"press_in" else null
		_last = order if _rush != null else null
		_ground = view.map.player_body.global_position
	var room := view.map.physical_zone(order.room)
	if room == null:
		return
	var actor: Node3D = view.actors[order.id]
	var middle := VoxelMapGeometry.point(room.global_rect().get_center(), actor.position.y)
	var outward := actor.position.direction_to(middle)
	if outward.is_zero_approx():
		return
	transform = Transform3D(Basis(UP.cross(outward), UP, outward), middle)
	var chief := Vector3.FORWARD * actor.position.distance_to(middle)
	var attack := _rush.elapsed if _rush != null else -1.0
	var wheel := -1.0
	var count := 0
	if beat != null:
		wheel = beat.elapsed if _rush == null else SceneStage.seconds(&"wheel_round")
		count = beat.guards.size()
	_watch(order, stage, chief, view.camera.basis.x.dot(outward) > 0.0)
	var target := _recoil(view.map.player_body.character_id, chief, wheel, attack, count)
	# Only the guards actually left standing in the yard can answer.
	for i: int in count:
		var id := beat.guards[i]
		if view.actors.has(id):
			_guard(id, stage, i, chief, target, wheel, attack)
	_frame(order, stage, chief, wheel, attack, count)


func _watch(order: WorldMapStaging.Run, stage: WorldMapStaging, at: Vector3, far_hand: bool) -> void:
	var down := 0.0
	var glance := 0.0
	if order.act == &"hold_sword":
		if order.action.look == &"look_up":
			down = 0.62 * (1.0 - smoothstep(0.34, 1.46, order.elapsed))
	else:
		glance = smoothstep(0.31, 0.54, order.elapsed) - smoothstep(1.01, 1.46, order.elapsed)
	var body := Pose.named(&"rest").copy()
	body.head = Vector2(down - 0.11 * glance, 0.58 * glance)
	body.off = Vector3(-0.24, -0.75, -0.56)
	# On the far side trail the point past the hip to keep it clear of the robe.
	body.lead = Vector3(-0.29, -0.86, -0.35 if far_hand else 0.12)
	body.blade = Pose.along(Vector3(-0.56, -0.57, -0.75) if far_hand else Vector3(-0.89, -0.53, 0.12), UP)
	pose.call(order.id, transform * at, -basis.z, body, stage.weapon_of(order.id))


## The hand goes to the useless crown, then falls as the eyes find the gate.
func _recoil(id: StringName, chief: Vector3, wheel: float, t: float, count: int) -> Vector3:
	var touch := smoothstep(1.76, 2.68, wheel) - smoothstep(0.46, 1.34, t)
	var search := smoothstep(1.32, 2.31, t) - smoothstep(5.61, LUNGE, t)
	var back := smoothstep(LUNGE + 0.15, LAND + 0.12, t)
	var look := smoothstep(LUNGE - 0.32, LAND, t) - smoothstep(LAND, LAND + 0.52, t) if count > 0 else 0.0
	var turn := smoothstep(LAND + 0.24, LAND + 0.85, t) - smoothstep(LAND + 1.12, LAND + 2.02, t) if count > 1 else 0.0
	var at := chief + Vector3(-0.15, 0, -1.7 - 0.63 * back)
	var body := Pose.mix(Pose.named(&"rest"), Pose.named(&"guard"), back).copy()
	body.head = Vector2(0.24 * touch - 0.13 * search, -0.65 * search - 0.78 * look + 0.76 * turn)
	body.turn -= 0.32 * search + 0.27 * look - 0.26 * turn
	body.lean -= 0.32 * sin(PI * back)
	body.foot_lead.y += 0.19 * sin(PI * back)
	body.lead = body.lead.lerp(Vector3(0.14, 0.89, 0.2), touch)
	pose.call(id, transform * at, basis.z, body)
	return at


func _guard(id: StringName, stage: WorldMapStaging, index: int, chief: Vector3, target: Vector3, wheel: float, attack: float) -> void:
	var side := -1.0 if index == 0 else 1.0
	var w := wheel - STAGGER * index
	var t := attack - STAGGER * index
	var turn := smoothstep(TURN - 0.19, TURN + 0.39, w)
	var draw := smoothstep(TURN + 0.52, TURN + 1.12, w)
	var step := smoothstep(2.08, 3.03, w)
	var advance := smoothstep(2.2, 5.28, t)
	var gather := smoothstep(LUNGE - 0.54, LUNGE, t)
	var flight := clampf((t - LUNGE) / (LAND - LUNGE), 0.0, 1.0)
	var lift := 4.0 * flight * (1.0 - flight)
	var land := smoothstep(LAND - 0.13, LAND + 0.03, t)
	var sink := land - smoothstep(LAND + 0.04, LAND + 0.46, t)
	var close := smoothstep(LAND + 0.77, LAND + 1.76, t)
	var start := Vector3(side * (1.96 + 0.63 * advance), 0, 4.92 - 0.75 * step - 2.78 * advance)
	var end := chief + Vector3(side * (2.31 - 0.31 * close), 0, -2.19)
	var at := start.lerp(end, flight) + UP * 0.81 * lift
	var face := Vector3.BACK.rotated(UP, -side * PI * turn)
	face = face.lerp(end.direction_to(target), smoothstep(0.4, 1.0, flight))
	var body := Pose.named(&"rest").copy()
	body.lead = Vector3(0.3, -0.76, -0.52).lerp(Vector3(0.45, -0.65, 0.34), turn)
	body.off = Vector3(-0.34, -0.78, -0.49)
	body.blade = Pose.along(Vector3(-0.89, 0.12, -0.43), UP)
	body = Pose.mix(body, Pose.named(&"guard"), draw)
	body = Pose.mix(body, Pose.named(&"thrust_wind"), gather - land).copy()
	body.head.y = -side * 0.71 * (smoothstep(0.09, TURN, w) - turn)
	body.turn -= side * 0.48 * sin(PI * turn)
	body.lean += 0.45 * lift + 0.34 * sink
	body.hip.y -= 0.19 * (gather - land) + 0.18 * sink
	body.foot_lead.y += 0.17 * (sin(PI * turn) + sin(PI * step)) + 0.28 * lift
	body.foot_off.y += 0.22 * lift + 0.12 * sin(PI * close)
	var stride := TAU * 2.0 * advance
	var reach := 0.33 * (1.0 - cos(stride))
	body.foot_lead += Vector3(0, 0.14 * maxf(sin(stride), 0.0), reach)
	body.foot_off += Vector3(0, 0.14 * maxf(-sin(stride), 0.0), -reach)
	pose.call(id, transform * at, basis * face, body, stage.weapon_of(id) if w >= TURN + 0.52 else "")


func _frame(order: WorldMapStaging.Run, stage: WorldMapStaging, chief: Vector3, wheel: float, t: float, count: int) -> void:
	if t >= 0.0:
		# Follow the glance out between the blades, then race them back.
		var open := smoothstep(1.36, 4.34, t)
		var follow := smoothstep(LUNGE - 0.03, LAND + 0.14, t)
		var close := smoothstep(LUNGE + 0.14, LAND + STAGGER, t)
		if count > 0:
			impact = smoothstep(LAND - 0.08, LAND, t) - smoothstep(LAND, LAND + 0.24, t)
		else:
			follow = smoothstep(6.15, 8.51, t)
			close = follow
		var centre := (chief + Vector3(0, 0, -0.47)).lerp(Vector3(0, 0, -0.36), open)
		centre = centre.lerp(chief + Vector3(0, 0, -1.4), follow)
		focus = transform * centre + UP * (1.01 + 0.16 * follow - 0.08 * impact)
		size = 3.99 + 6.15 * open - 4.69 * close - 0.19 * impact
	elif wheel >= 0.0 and count > 0:
		var step := smoothstep(2.08, 3.35, wheel)
		focus = transform * Vector3(-0.46 if count == 1 else 0.0, 0.9, 4.92 - 0.75 * step)
		size = 5.32 - 0.31 * smoothstep(TURN, 2.14, wheel)
	elif stage.takes().has(order):
		focus = transform * (chief + Vector3(0.0, 1.04, -0.32))
		size = 4.32 - 0.5 * smoothstep(0.1, 1.12, order.elapsed)
	else:
		focus = transform * (chief + Vector3(0.0, 0.87, -0.85))
		size = 4.74
