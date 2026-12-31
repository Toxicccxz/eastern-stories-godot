extends Node3D

## Cart and escort share the line's clock. Between the approach and the departure
## the driver keeps the rein, the cart stays put and only the conversation moves.
const Wagon = preload("res://presentation/voxel/props/voxel_oilcloth_cart.gd")
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Person = preload("res://presentation/voxel/actors/voxel_person.gd")
const Pose = preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const UP := Vector3.UP
const COUGH: float = 4.2
const STOP: float = 3.75
const APPROACH: float = 5.1
const TURN: float = 0.95
const RADIUS: float = 2.7
const LAST_SIZE: float = 3.48

var pose: Callable
var focus := Vector3.INF
var size: float = 0.0
var cart: Node3D
var _wagon: Wagon
var _rein: Array[Node3D] = []
var _forward: Vector3
var _south: Vector3
var _stop: Vector3
var _pastures: Dictionary[VoxelMapGeometry.Critter, Array] = {}


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	var current: WorldMapStaging.Run
	if live:
		for run: WorldMapStaging.Run in stage.takes():
			if run.act in [&"cart_in", &"cart_out"] and run.elapsed >= 0.0:
				current = run
	var convoy := current if current != null else stage.parked
	var leaving := current != null and current.act == &"cart_out"
	if not live or convoy == null or stage.unseen(convoy.id):
		if leaving:
			focus = _empty_road()
			size = LAST_SIZE
		if cart != null:
			_clear()
		return
	if not is_instance_valid(cart):
		_prepare(view, stage.parked.action.look if stage.parked != null else &"")
	var time := convoy.elapsed
	var out := convoy.progress() if leaving else 0.0
	var approach := 1.0 if leaving else clampf(time / STOP, 0.0, 1.0)
	var breath := -1.0 if leaving else time - COUGH
	var pulse := _cough(breath)
	var speed := smoothstep(0.02, 0.18, out) if leaving else 1.0 - smoothstep(0.72, 1.0, approach)
	var distance := -APPROACH * (1.0 - approach) * (1.0 - 0.5 * approach * approach * (1.0 + approach))
	if leaving:
		# Accelerate into the turn, then hold the pace to the edge of the shot.
		var start := clampf((out - 0.02) / 0.16, 0.0, 1.0)
		distance = 12.6 * (0.16 * start * start * (1.0 - start * 0.5) + maxf(0.0, out - 0.18))
	var straighten := TURN + RADIUS * 0.5 * PI
	var steer := smoothstep(TURN - 0.45, TURN + 0.67, distance) - smoothstep(straighten - 0.74, straighten + 0.47, distance)
	_move(distance, speed, breath, steer)
	var driver := cart.transform * Vector3(2.42, 0.0, -0.99)
	var guard := cart.transform * Vector3(-2.84, 0.0, -0.29)
	var wait := _stop + _forward * 5.04 + _south * 1.57
	var start_at := VoxelMapGeometry.point(view.map.player_body.global_position, 0.02)
	# Coming from the east, the player walks on ahead until the mule catches
	# up. From the far end, the cut finds the player already on the verge.
	if start_at.distance_to(wait) > 8.0 or (wait - start_at).dot(_forward) < 0.5:
		start_at = wait
	var yield_step := smoothstep(0.0, 0.24, out)
	var witness := wait.lerp(start_at, maxf(0.0, -distance / APPROACH))
	witness += (_forward * 0.53 - _south * 2.04) * yield_step
	var address := (1.0 - smoothstep(0.0, 0.13, out)) * smoothstep(0.85, 1.0, approach)
	# The driver rounds the corner ahead of the axle. The man at the tail
	# follows it around instead of stepping sideways with the turning bed.
	var direction := (cart.basis.x - cart.basis.z * 0.94 * steer).normalized()
	var face := direction.lerp((witness - driver).normalized(), address)
	var following := cart.basis.x + cart.basis.z * 0.51 * steer
	var warning := 0.0
	if current == null:
		for run: WorldMapStaging.Run in stage.takes():
			if run.id == convoy.id and run.act == &"face":
				warning = smoothstep(0.0, 0.89, run.progress())
	_escort(view, convoy.id, driver, face, distance, speed, pulse, true, warning)
	_escort(view, convoy.other_id, guard, following, distance, speed, pulse, false)
	_watch(view, witness, driver, yield_step, wait - start_at, 0.0 if leaving else speed, distance)
	_shot(current != null, witness, driver, time, out, leaving)


func _prepare(view: WorldVoxelView, look: StringName) -> void:
	# The road runs from the eastern passage to the western one. Frame this
	# encounter inside the road even if the player just crossed either portal.
	var east := Vector2.INF
	var west := Vector2.INF
	for key: String in view.layout.get("exit_trails", {}):
		var at := view.map.passage_position(StringName(key))
		if not at.is_finite():
			continue
		if not east.is_finite() or at.x > east.x:
			east = at
		if not west.is_finite() or at.x < west.x:
			west = at
	_forward = VoxelMapGeometry.point(west - east).normalized() if east != west else Vector3.LEFT
	_south = UP.cross(_forward)
	if east.is_finite():
		_stop = VoxelMapGeometry.point(east, 0.02) + _forward * 3.65 + _south * 0.42
	else:
		_stop = VoxelMapGeometry.point(view.map.player_body.global_position, 0.02) - _forward * 5.04
	# The flock has time to step clear while the escorts speak. Reserve the
	# southbound stretch only, well beyond the bend.
	var lane := _stop + _forward * (TURN + RADIUS + Wagon.BED.x)
	for animal: VoxelMapGeometry.Critter in view.geometry.critters:
		var offset := animal.position - lane
		if animal.neighbours.is_empty() or offset.dot(_south) < RADIUS or offset.dot(_south) > 12.0:
			continue
		var pasture := animal.cells
		if animal.yield_lane(lane, _forward, 2.05):
			_pastures[animal] = pasture
	cart = Node3D.new()
	cart.name = "Cart"
	add_child(cart)
	var shapes := Shapes.new()
	_wagon = Wagon.new()
	_wagon.build(shapes, cart, SceneStage.look_of("cart_in", look), 4.0, 2.5, null, true)
	for i: int in 5:
		var strand := Node3D.new()
		strand.name = "Rein%d" % i
		strand.hide()
		cart.add_child(strand)
		shapes.box(strand, Vector3.ZERO, Vector3.ONE, "c7965b")
		_rein.append(strand)
	shapes.flush()


func _clear() -> void:
	for animal: VoxelMapGeometry.Critter in _pastures:
		if is_instance_valid(animal):
			animal.cells = _pastures[animal]
	_pastures.clear()
	if is_instance_valid(cart):
		cart.hide()
		cart.queue_free()
	cart = null
	_wagon = null
	_rein.clear()


func _exit_tree() -> void:
	_clear()


## Integrate the path of the axle, not the animal. In the bend the inside
## wheel travels a shorter arc and the shafts sweep out ahead of the bed.
func _move(distance: float, speed: float, breath: float, steer: float) -> void:
	var bend := clampf((distance - TURN) / RADIUS, 0.0, PI * 0.5)
	var onward := maxf(0.0, distance - TURN - RADIUS * PI * 0.5)
	var base := Basis(Vector3.UP, atan2(-_forward.z, _forward.x))
	var axle := _stop + base * Wagon.BED
	axle += _forward * (minf(distance, TURN) + RADIUS * sin(bend))
	axle += _south * (RADIUS * (1.0 - cos(bend)) + onward)
	cart.basis = Basis(UP, bend) * base
	cart.position = axle - cart.basis * Wagon.BED
	for wheel: Node3D in _wagon.wheels:
		wheel.rotation.z = -(distance + bend * (wheel.position.z - Wagon.BED.z)) / wheel.position.y
	var mule := _wagon.team
	var stride := distance * TAU / 1.28
	mule.pose(distance * 0.51, Vector2.INF)
	mule.rotation.y = PI * 0.5 + 0.23 * steer
	mule.neck.rotation = Vector3(0.46 + 0.08 * sin(stride * 2.0) * speed, 0.22 * steer, 0.0)
	mule.head.rotation = Vector3(0.34 - 0.036 * sin(stride * 2.0) * speed, 0, 0)
	mule.jaw.rotation.x = 0.0
	for i: int in mule.hips.size():
		var beat := stride + (PI if i % 2 else 0.0) + (0.0 if i < 2 else PI * 0.62)
		var fold := (0.95 if i < 2 else -0.86) * maxf(0.0, cos(beat))
		mule.hips[i].rotation.x = (-0.52 * sin(beat) - 0.58 * fold) * speed
		mule.knees[i].rotation.x = fold * speed
	# The loose cloth lifts under the patch, pulling its neighbours up a beat
	# later. Keep the hem below the rail and both lashings taut.
	for i: int in _wagon.folds.size():
		var fold: Node3D = _wagon.folds[i]
		var pulse := _cough(breath - absi(i - 2) * 0.037)
		var weight := 1.0 - 0.20 * (i - 2) * (i - 2)
		var lift := weight * (0.27 * pulse + 0.019 * speed * sin(4.0 * distance + i * 0.43))
		fold.scale.y = 1.0 + lift
		fold.position.y = -lift
		fold.position.z = -0.068 * weight * pulse


func _cough(seconds: float) -> float:
	var jolt := smoothstep(-0.12, 0.04, seconds) - smoothstep(0.04, 0.34, seconds)
	var settle := smoothstep(0.23, 0.36, seconds) - smoothstep(0.36, 0.73, seconds)
	return jolt + settle * 0.26


func _walk(beat: float, speed: float) -> Pose:
	var step := sin(beat) * speed
	var body := Pose.named(&"rest").copy()
	body.foot_lead = Vector3(-0.14, maxf(0.0, cos(beat)) * 0.14 * speed, 0.31 * step)
	body.foot_off = Vector3(0.14, maxf(0.0, -cos(beat)) * 0.14 * speed, -0.31 * step)
	body.hip.y = -0.055 * absf(step)
	body.turn = 0.12 * step
	body.lean = 0.105 * speed
	body.lead = Vector3(-0.13, -0.88, -0.4 * step)
	body.off = Vector3(0.19, -0.86, 0.37 * step)
	return body


func _escort(view: WorldVoxelView, id: StringName, at: Vector3, face: Vector3, distance: float, speed: float, pulse: float, driver: bool, warning: float = 0.0) -> void:
	var actor: Node3D = view.actors.get(id)
	if not is_instance_valid(actor) or actor.get_child_count() == 0:
		return
	var person := actor.get_child(0) as Person
	if person == null:
		return
	person.at_ease = false
	var beat := TAU * distance / 1.44 + (0.0 if driver else 1.88)
	var body := _walk(beat, speed)
	if driver:
		body.lead = Vector3(-0.22, -0.25, -0.52)
		body.off = body.off.lerp(Vector3(0.41, -0.02, 0.88), warning)
		body.turn -= warning * 0.21
	else:
		body.lean += 0.17 * pulse
	body.head = Vector2(0.08 + 0.1 * pulse, -0.58 * pulse if driver else 0.23 * pulse)
	pose.call(id, at, face, body)
	if driver:
		var nose := cart.to_local(_wagon.team.head.to_global(Vector3(0.16, -0.06, 0.2)))
		var hand := cart.to_local(person.limb(&"hand")[1])
		var last := nose
		for i: int in _rein.size():
			var t := (i + 1.0) / _rein.size()
			var point := nose.lerp(hand, t) - UP * sin(t * PI) * (0.17 + 0.16 * (1.0 - speed))
			var line := point - last
			var length := maxf(0.001, line.length())
			var strand := _rein[i]
			strand.show()
			strand.position = (point + last) * 0.5
			strand.rotation = Vector3(-asin(clampf(line.y / length, -1.0, 1.0)), atan2(line.x, line.z), 0)
			strand.scale = Vector3(0.032, 0.032, length + 0.016)
			last = point


func _watch(view: WorldVoxelView, at: Vector3, driver: Vector3, share: float, path: Vector3, speed: float, distance: float) -> void:
	var aside := sin(PI * share)
	var body := _walk(TAU * distance / APPROACH * path.length() / 1.44, speed if not path.is_zero_approx() else 0.0)
	body.foot_lead.z += aside * 0.24
	body.foot_off.z -= aside * 0.23
	body.hip.y -= aside * 0.09
	body.lean -= 0.1 * aside
	var toward := (driver - at).normalized().lerp(_south, share)
	if not path.is_zero_approx() and speed > 0.0:
		var yaw := lerp_angle(atan2(toward.x, toward.z), atan2(path.x, path.z), speed)
		toward = Vector3(sin(yaw), 0, cos(yaw))
	pose.call(view.map.player_body.character_id, at, toward, body)


func _empty_road() -> Vector3:
	return _stop + _forward * 1.25 + _south * 2.0 + UP * 0.75


func _shot(current: bool, witness: Vector3, driver: Vector3, time: float, out: float, leaving: bool) -> void:
	var pair := witness.lerp(driver, 0.58) + UP * 0.94
	if leaving:
		var follow := smoothstep(0.0, 0.35, out)
		var gone := smoothstep(0.52, 0.96, out)
		focus = pair.lerp(cart.position + UP, follow).lerp(_empty_road(), gone)
		size = lerpf(4.75 + 1.92 * follow, LAST_SIZE, gone)
	elif current:
		var near := smoothstep(2.35, 3.86, time)
		var return_to_pair := smoothstep(4.79, 5.56, time)
		var load_at := cart.transform * (Wagon.BED + UP * 1.49)
		focus = (cart.position + UP * 0.98).lerp(load_at, near).lerp(pair, return_to_pair)
		size = 6.65 - 3.12 * near + 1.22 * return_to_pair
	else:
		focus = pair
		size = 4.75
