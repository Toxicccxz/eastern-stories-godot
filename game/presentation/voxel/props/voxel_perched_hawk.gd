extends Node3D

## A solitary raptor keeps watch on a high rock. Its flight is in the
## rock's own frame: "flight" points to the centre of the rising air.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const LAUNCH := 1.21
const LANDING := 1.54
const LAP := 5.15
var flying := false
var _air: VoxelAmbience
var _rock: Node3D
var _perch: Vector3
var _rim: Vector3
var _across: Vector3
var _outward: Vector3
var _radius: float
var _phase: float
var _launch := -30.0
var _return := INF
var _landed := -30.0
var _body := Node3D.new()
var _head := Node3D.new()
var _tail := Node3D.new()
var _feet := Node3D.new()
var _wings: Array[Node3D] = []
var _tips: Array[Node3D] = []


static func mount(s: Shapes, rock: Node3D, air: VoxelAmbience, data: Dictionary, top: float) -> void:
	if air == null:
		return
	var route: Array = data.get("flight", [2.8, 5.9])
	var lift := Vector3(route[0], 0, route[1])
	var hawk := new()
	hawk.name = "PerchedHawk"
	hawk._air = air
	hawk._rock = rock
	hawk._perch = Vector3.UP * top
	hawk._phase = Shapes.spot_rng(rock.position, 758).randf_range(0.0, TAU)
	hawk._outward = lift.normalized() if lift.length() > 0.1 else Vector3.BACK
	hawk._across = Vector3.UP.cross(hawk._outward)
	hawk._radius = clampf(lift.length() * 0.41, 1.7, 3.6)
	hawk._rim = hawk._outward * maxf(3.1, lift.length() - hawk._radius) - Vector3.UP * 0.72
	rock.add_child(hawk)
	hawk._build(s)
	hawk.pose(air.clock, Vector2.INF, air.night > 0.63)


func _process(_delta: float) -> void:
	if not is_instance_valid(_air) or not is_visible_in_tree():
		return
	if not flying and _air._watching and not _air._seen(_air.to_local(global_position), 1.8):
		return
	var walker := Vector2.INF
	if _air.observer.is_finite():
		var local := _rock.to_local(_air.to_global(VoxelMapGeometry.point(_air.observer)))
		walker = Vector2(local.x, local.z)
	pose(_air.clock, walker, _air.night > 0.63)


## Wait until clear of the perch for a while, then finish the current
## turn before coming back. A step into the quiet band cannot recall it.
func pose(now: float, walker: Vector2, dark: bool) -> void:
	var distance := walker.length()
	if not flying and not dark and distance < 2.7 and now > _landed + 1.1:
		flying = true
		# Bend the first stroke away from the approaching traveller.
		if walker.dot(Vector2(_across.x, _across.z)) < 0.0:
			_across = -_across
		_launch = now + 0.19
		_return = INF
	if flying and now < _return:
		if not dark and distance < 4.25:
			_return = INF
		elif is_inf(_return):
			var laps := maxf(1.0, ceilf((now + 1.9 - _launch - LAUNCH) / LAP))
			_return = _launch + LAUNCH + LAP * laps
	if flying and now >= _return + LANDING:
		flying = false
		_landed = _return + LANDING
	position = _perch
	var yaw := atan2(_outward.x, _outward.z)
	var bank := 0.0
	var t := now - _launch
	var remaining := _return + LANDING - now
	var spread := 0.0
	var beat := 0.0
	var crouch := 1.0 - smoothstep(0.0, 0.28, now - _landed)
	if flying:
		spread = smoothstep(-0.12, 0.17, t) * smoothstep(0.0, 0.38, remaining)
		crouch = smoothstep(-0.19, -0.06, t) * (1.0 - smoothstep(-0.06, 0.07, t))
		var here := _flight(now)
		position += here
		var approach := (here - _flight(now - 0.025)).normalized()
		var beyond := (_flight(now + 0.025) - here).normalized()
		var heading := approach + beyond
		if heading.length_squared() > 0.001:
			yaw = atan2(heading.x, heading.z)
		bank = clampf(-6.1 * approach.cross(beyond).y, -0.56, 0.56)
		var effort := 1.0 - smoothstep(0.55, 1.37, minf(t, remaining))
		beat = lerpf(0.10, 0.88, effort) * sin(16.8 * t + 0.92)
	else:
		yaw -= PI * (1.0 - smoothstep(0.1, 0.96, now - _landed))
	rotation = Vector3(0, yaw, bank)
	var tick := now + _phase
	var nap := 1.0 if dark and not flying else 0.0
	var look := 1.0 - smoothstep(3.7, 5.8, distance)
	var scan := 0.63 * tanh(3.4 * sin(tick * 1.53)) + 0.25 * sin(tick * 2.17)
	var preen := pow(maxf(0.0, sin(tick * 0.59)), 16.0) * (1.0 - look)
	var gaze := scan
	if look > 0.0:
		gaze = lerpf(scan, clampf(angle_difference(yaw, atan2(walker.x, walker.y)), -1.78, 1.78), look)
	_body.position.y = 0.402 - 0.08 * crouch - 0.054 * nap + 0.009 * sin(tick * 3.4)
	_body.rotation.x = lerpf(-0.52 + 0.34 * crouch, 0.03 + 0.071 * beat, spread)
	_feet.rotation.x = spread * 1.27
	_tail.rotation.x = 0.14 + 0.093 * sin(2.2 * tick) + 0.24 * (1.0 - spread)
	_head.position = Vector3(0, 0.096 - 0.046 * nap, 0.234 - 0.063 * nap)
	_head.rotation = Vector3(0.56 + 0.21 * look + 0.85 * preen, lerpf(gaze, 2.3, maxf(nap, preen)), 0.0) * (1.0 - spread)
	for i: int in 2:
		var side := float(i * 2 - 1)
		_wings[i].rotation = Vector3(-1.42 * (1.0 - spread), side * lerpf(1.38, 0.1, spread), side * spread * (beat + 0.09))
		_wings[i].scale.x = lerpf(0.52, 1.0, spread)
		_tips[i].rotation.z = -side * spread * (0.16 + 0.29 * beat)


## The launch and the flared approach both join the near edge of the
## thermal tangentially. Wind lifts the bird differently on each turn.
func _flight(now: float) -> Vector3:
	var elapsed := now - _launch
	if elapsed <= 0.0:
		return Vector3.ZERO
	var tangent := _across * (_radius * TAU / LAP / 3.0)
	var push := _outward * 1.22 + Vector3.UP * 1.29
	if elapsed < LAUNCH:
		return Vector3.ZERO.bezier_interpolate(push, _rim - tangent * LAUNCH, _rim, elapsed / LAUNCH)
	if now >= _return:
		return _rim.bezier_interpolate(_rim + tangent * LANDING, push, Vector3.ZERO, minf(1.0, (now - _return) / LANDING))
	var angle := (elapsed - LAUNCH) * TAU / LAP
	var lift := 0.78 + 0.39 * sin(now * 1.64 + _phase) + 0.24 * _air.wind_blow
	var stretch := _radius + 0.35 * sin(now * 0.81 + _phase)
	return _rim + (_outward * stretch + Vector3.UP * lift) * (1.0 - cos(angle)) + _across * _radius * sin(angle)


func _build(s: Shapes) -> void:
	add_child(_body)
	add_child(_feet)
	_body.add_child(_head)
	_body.add_child(_tail)
	for joint: Node3D in [_body, _head, _tail, _feet]:
		s.compact[joint] = true
	s.box(_body, Vector3(0, 0.024, -0.019), Vector3(0.352, 0.296, 0.525), "64402e")
	s.box(_body, Vector3(0, -0.079, 0.11), Vector3(0.319, 0.224, 0.36), "ecd4a3")
	s.box(_body, Vector3(0, -0.051, 0.261), Vector3(0.234, 0.183, 0.117), "fff0ce")
	_tail.position = Vector3(0, 0.017, -0.242)
	for plume: int in range(-2, 3):
		var tip := Vector3(0.066 * plume, 0.005 * absi(plume), -0.391 + 0.039 * absi(plume))
		s.box(_tail, tip * 0.5, Vector3(0.072, 0.059, -tip.z), "9f5731")
		s.box(_tail, tip, Vector3(0.072, 0.062, 0.093), "382732")
		s.box(_tail, tip - Vector3.BACK * 0.051, Vector3(0.068, 0.052, 0.034), "efcc8f")
	# Pale brow, dark cheek stripe and a stepped, downturned bill.
	s.box(_head, Vector3.ZERO, Vector3(0.285, 0.229, 0.262), "e9c790")
	s.box(_head, Vector3(0, 0.065, -0.042), Vector3(0.302, 0.159, 0.253), "77462d")
	s.box(_head, Vector3(0, 0.144, -0.051), Vector3(0.197, 0.044, 0.173), "9b552a")
	s.box(_head, Vector3(0, 0.013, 0.148), Vector3(0.133, 0.093, 0.115), "ffc639")
	s.box(_head, Vector3(0, -0.004, 0.218), Vector3(0.092, 0.077, 0.058), "e79018")
	s.box(_head, Vector3(0, -0.053, 0.231), Vector3(0.063, 0.055, 0.045), "322427")
	_feet.position.y = 0.231
	for side: int in [-1, 1]:
		# Eyes wrap the front corners to catch both the sidelong and head-on view.
		s.box(_head, Vector3(side * 0.138, 0.013, 0.061), Vector3(0.058, 0.094, 0.19), "402625")
		s.box(_head, Vector3(side * 0.135, 0.078, 0.079), Vector3(0.071, 0.044, 0.16), "fff1bd")
		s.box(_head, Vector3(side * 0.133, 0.02, 0.145), Vector3(0.082, 0.076, 0.08), "ffb934")
		s.box(_head, Vector3(side * 0.147, 0.021, 0.166), Vector3(0.061, 0.051, 0.05), "191421")
		s.box(_body, Vector3(side * 0.087, 0.174, -0.092), Vector3(0.049, 0.024, 0.182), "9b552a")
		for i: int in 3:
			s.box(_body, Vector3(side * (0.037 + 0.048 * i), -0.106, 0.317 - 0.018 * i), Vector3(0.034, 0.078 - 0.012 * i, 0.032), "9b552a")
		s.box(_feet, Vector3(side * 0.087, -0.031, -0.008), Vector3(0.113, 0.164, 0.122), "ce9555")
		s.box(_feet, Vector3(side * 0.087, -0.15, 0), Vector3(0.047, 0.12, 0.051), "eba22c")
		for toe: int in [-1, 1]:
			var claw := Vector3(side * 0.087 + toe * 0.032, -0.211, 0.032)
			s.box(_feet, claw, Vector3(0.04, 0.038, 0.15), "e5a831")
			s.box(_feet, claw + Vector3.BACK * 0.079, Vector3(0.033, 0.04, 0.047), "36242a")
		_wing(s, side)


## Rotate the shoulder back to fold the entire wing against the mantle.
## The dark, splayed primaries bend at the wrist on each downstroke.
func _wing(s: Shapes, side: int) -> void:
	var wing := Node3D.new()
	var tips := Node3D.new()
	_wings.append(wing)
	_tips.append(tips)
	_body.add_child(wing)
	wing.add_child(tips)
	s.compact[wing] = true
	s.compact[tips] = true
	wing.position = Vector3(side * 0.172, 0.103, 0.128)
	s.box(wing, Vector3(side * 0.203, 0, -0.056), Vector3(0.478, 0.116, 0.303), "794329")
	s.box(wing, Vector3(side * 0.23, 0.034, 0.054), Vector3(0.332, 0.097, 0.136), "b77237")
	for i: int in 5:
		var at := Vector3(side * (0.06 + 0.085 * i), -0.014, -0.226 + 0.021 * i)
		s.box(wing, at, Vector3(0.093, 0.074, 0.287), "543831" if i % 2 == 0 else "69412f")
		s.box(wing, at + Vector3(0, 0.051, 0.057 + 0.024 * (i % 2)), Vector3(0.084, 0.056, 0.087), "ebc37f")
	tips.position = Vector3(side * 0.409, 0, 0)
	s.box(tips, Vector3(side * 0.136, 0, -0.029), Vector3(0.368, 0.09, 0.269), "633f33")
	for j: int in 5:
		var span := 0.449 - absf(j - 2.7) * 0.064
		var mid := Vector3(side * (0.18 + span * 0.5), -0.005 * j, 0.105 - 0.086 * j)
		var angle := Vector3(0, side * (0.21 * j - 0.17), 0)
		s.tilted_box(tips, mid, Vector3(span, 0.061, 0.086), "29222c" if j % 2 == 0 else "3e2d31", angle)
		var bar := Vector3(side * span * 0.12, 0.031, 0).rotated(Vector3.UP, angle.y)
		s.tilted_box(tips, mid + bar, Vector3(span * 0.19, 0.02, 0.083), "e4c897", angle)
