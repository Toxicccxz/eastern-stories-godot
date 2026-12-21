extends RefCounted

## A stationary, unrotated parent marks the talons' grip. The view supplies
## world positions in voxel units. Only horizontal distance startles the bird.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const OUT := 1.42
const HOME := 1.64
var bird := Node3D.new()
var flying := false
var _body := Node3D.new()
var _head := Node3D.new()
var _feet := Node3D.new()
var _tail := Node3D.new()
var _wings: Array[Node3D] = []
var _tips: Array[Node3D] = []
var _rng: RandomNumberGenerator
var _perch: Vector3
var _radius: float
var _yaw: float
var _phase: float
var _rim: Vector3
var _side: float
var _lap: float
var _clock := 0.0
var _launch := INF
var _return := INF
var _landed := -10.0
var _start := Vector3.ZERO
var _push: Vector3
var _kick: Vector3


func _init(s: Shapes, parent: Node3D, look: Dictionary) -> void:
	_perch = parent.global_position if parent.is_inside_tree() else parent.position
	_rng = Shapes.spot_rng(_perch, 371)
	_phase = _rng.randf_range(0.0, TAU)
	_yaw = PI * 0.5 - deg_to_rad(float(look.get("heading", 0.0)))
	_radius = float(look.get("flight_radius", 5.0))
	# High perches need a longer glide to clear the ground below.
	var high := clampf(_perch.y, 0.0, 4.3)
	_rim = Vector3(3.12 + high * 1.32, 0.65 - high * 0.28, 1.45 * cos(_yaw))
	_push = Vector3(sin(_yaw) * 2.08, 2.22, cos(_yaw) * 2.08)
	bird.name = "PerchingCrow"
	parent.add_child(bird)
	_build(s)
	advance(0.0, Vector3.INF)


func advance(delta: float, player: Vector3) -> void:
	var gap := Vector2(player.x - _perch.x, player.z - _perch.z)
	var distance := gap.length()
	if not flying and is_inf(_launch) and distance < _radius:
		_launch = maxf(_clock + _rng.randf_range(0.14, 0.57), _landed + 0.85)
		_side = -1.0 if gap.y > 0.0 else 1.0
		_lap = _rng.randf_range(3.8, 5.1)
		_kick = _push
	if not is_inf(_launch):
		if distance < _radius + 1.25:
			if _clock >= _return:
				# Interrupted on final approach. Rise into a fresh turn from
				# the current position instead of snapping back to the orbit.
				_start = bird.position
				_kick = bird.basis.z * 1.12 + Vector3.UP * 2.1
				_launch = _clock
			_return = INF
		elif is_inf(_return):
			var laps := maxf(1.0, ceilf((_clock + 1.25 - _launch - OUT) / _lap))
			_return = _launch + OUT + laps * _lap
	_clock += delta
	flying = _clock >= _launch
	if _clock >= _return + HOME:
		_landed = _return + HOME
		flying = false
		_launch = INF
		_return = INF
		_start = Vector3.ZERO
	_pose(gap, distance)


## Join and leave the updraft tangentially. Dip on the eastern arc and
## climb back up the near side. The strength of the lift varies each lap.
func _path(t: float) -> Vector3:
	var elapsed := t - _launch
	var tangent := Vector3.BACK * (_side * 2.78 * TAU / _lap)
	if elapsed < OUT:
		return _start.bezier_interpolate(_start + _kick, _rim - tangent * OUT / 3.0, _rim, maxf(0.0, elapsed / OUT))
	if t >= _return:
		return _rim.bezier_interpolate(_rim + tangent * HOME / 3.0, _push, Vector3.ZERO, minf(1.0, (t - _return) / HOME))
	var angle := (elapsed - OUT) * TAU / _lap
	var lift := -0.59 + 0.41 * sin(t * 1.86 + _phase)
	var across := 1.79 + 0.27 * sin(t * 0.93 + _phase)
	return _rim + Vector3(across, lift, 0) * (1.0 - cos(angle)) + Vector3.BACK * (_side * 2.78 * sin(angle))


func _pose(gap: Vector2, distance: float) -> void:
	var elapsed := _clock - _launch
	var left := _return + HOME - _clock
	var settled := _clock - _landed
	var spread := smoothstep(-0.08, 0.19, elapsed) if _start == Vector3.ZERO else 1.0
	spread *= smoothstep(0.0, 0.31, left)
	var yaw := _yaw + _side * PI * (1.0 - smoothstep(0.12, 0.79, settled))
	var bank := 0.0
	var pitch := 0.0
	var t := _clock + _phase
	var effort := 0.0
	bird.position = _path(_clock) if flying else Vector3.ZERO
	if flying:
		var incoming := (bird.position - _path(_clock - 0.025)).normalized()
		var outgoing := (_path(_clock + 0.025) - bird.position).normalized()
		var course := (incoming + outgoing).normalized()
		yaw = atan2(course.x, course.z)
		bank = clampf(-5.6 * incoming.cross(outgoing).y, -0.59, 0.59)
		pitch = -0.68 * asin(clampf(course.y, -1.0, 1.0)) * spread
		var glide := smoothstep(0.42, 1.23, minf(left, elapsed))
		effort = 1.0 - glide * (0.94 - 0.51 * smoothstep(0.44, 0.91, sin(t * 2.13)))
	bird.rotation = Vector3(pitch, yaw, bank)
	# Quick sidelong glances. In quiet spells turn the bill back into
	# the coverts and make a few short grooming strokes.
	var alert := 1.0 - smoothstep(_radius, _radius + 1.8, distance)
	var glance := 0.96 * tanh(4.7 * sin(t * 1.34)) + 0.23 * sin(t * 2.97)
	if alert > 0.0:
		var aim := angle_difference(yaw, atan2(gap.x, gap.y))
		glance = lerpf(glance, clampf(aim, -1.72, 1.72), alert)
	var groom := smoothstep(0.7, 0.96, sin(t * 0.78)) * (1.0 - alert)
	var gaze := lerpf(glance, 2.48 * signf(cos(t * 0.39)), groom)
	var nod := 0.38 + 0.32 * alert + groom * (0.26 + 0.18 * sin(t * 16.0))
	var dip := smoothstep(-0.14, -0.04, elapsed) * (1.0 - smoothstep(-0.04, 0.13, elapsed))
	dip += 1.0 - smoothstep(0.0, 0.22, settled)
	_body.position.y = 0.298 - 0.043 * dip + 0.008 * sin(t * 3.62)
	_body.rotation.x = lerpf(-0.36 + 0.16 * dip, 0.0, spread)
	_head.rotation = Vector3(nod, gaze, 0.16 * sin(t * 3.7)) * (1.0 - spread)
	_head.position = Vector3(0, 0.102 - 0.058 * spread, 0.17 + 0.061 * spread)
	_feet.rotation.x = 1.31 * spread
	_tail.rotation.x = 0.21 * (1.0 - spread) + 0.082 * sin(t * 2.3) - bank * 0.12
	_tail.scale.x = 1.0 + 0.42 * spread
	# The outer primaries lag the shoulder through the recovery stroke.
	var beat := 20.1 * t + 0.84 * sin(t * 2.09)
	var stroke := (0.11 + 0.93 * effort * sin(beat)) * spread
	var flex := (-0.19 + 0.51 * effort * sin(beat - 1.38)) * spread
	for i: int in 2:
		var side := i * 2 - 1
		_wings[i].rotation = Vector3(-1.33 * (1.0 - spread), side * lerpf(1.54, 0.06, spread), side * stroke)
		_wings[i].scale.x = lerpf(0.64, 1.0, spread)
		_tips[i].rotation.z = side * flex


func _build(s: Shapes) -> void:
	bird.add_child(_body)
	bird.add_child(_feet)
	_body.add_child(_head)
	_body.add_child(_tail)
	for joint: Node3D in [_body, _head, _feet, _tail]:
		s.compact[joint] = true
	s.box(_body, Vector3.ZERO, Vector3(0.28, 0.23, 0.407), "171828")
	s.box(_body, Vector3(0, 0.079, -0.06), Vector3(0.253, 0.129, 0.373), "2d3955")
	s.box(_body, Vector3(0, -0.034, 0.154), Vector3(0.242, 0.209, 0.179), "11121e")
	s.box(_body, Vector3(0, 0.049, 0.204), Vector3(0.187, 0.17, 0.131), "202638")
	_tail.position = Vector3(0, 0.026, -0.19)
	for plume: int in range(-2, 3):
		var length := 0.324 - 0.027 * absi(plume)
		var at := Vector3(plume * 0.044, -0.009 * absi(plume), -length * 0.5)
		s.box(_tail, at, Vector3(0.049, 0.042, length), "202940" if plume % 2 else "111423")
	# A stepped, heavy bill, a sky-blue sheen on the crown and ragged throat feathers.
	s.box(_head, Vector3(0, 0.025, 0.018), Vector3(0.216, 0.192, 0.226), "121526")
	s.box(_head, Vector3(0, 0.101, -0.004), Vector3(0.188, 0.071, 0.197), "273854")
	s.box(_head, Vector3(0, 0.136, -0.023), Vector3(0.124, 0.021, 0.109), "465677")
	s.box(_head, Vector3(0, 0.024, 0.165), Vector3(0.103, 0.091, 0.117), "282934")
	s.box(_head, Vector3(0, 0.006, 0.24), Vector3(0.069, 0.061, 0.085), "0d101b")
	s.box(_head, Vector3(0, 0.049, 0.204), Vector3(0.054, 0.026, 0.086), "525567")
	_feet.position.y = 0.192
	for side: int in [-1, 1]:
		s.box(_head, Vector3(side * 0.102, 0.044, 0.078), Vector3(0.042, 0.057, 0.064), "070915")
		s.box(_head, Vector3(side * 0.121, 0.059, 0.089), Vector3(0.012, 0.025, 0.026), "f2cb8b")
		s.box(_body, Vector3(side * 0.062, -0.055, 0.239), Vector3(0.051, 0.136, 0.049), "1c2237")
		s.box(_feet, Vector3(side * 0.063, -0.078, 0), Vector3(0.035, 0.204, 0.036), "35313a")
		for toe: int in [-1, 1]:
			var claw := Vector3(side * 0.063 + 0.018 * toe, -0.18, 0.015)
			s.tilted_box(_feet, claw, Vector3(0.021, 0.024, 0.129), "241d25", Vector3(0, toe * 0.25, 0))
		_wing(s, side)


func _wing(s: Shapes, side: int) -> void:
	var wing := Node3D.new()
	var tips := Node3D.new()
	_body.add_child(wing)
	wing.add_child(tips)
	_wings.append(wing)
	_tips.append(tips)
	s.compact[wing] = true
	s.compact[tips] = true
	wing.position = Vector3(side * 0.144, 0.086, 0.099)
	s.box(wing, Vector3(side * 0.138, 0, -0.051), Vector3(0.332, 0.091, 0.246), "26344f")
	for i: int in 4:
		var at := Vector3(side * (0.043 + i * 0.079), -0.019, -0.174 + 0.017 * i)
		s.box(wing, at, Vector3(0.084, 0.054, 0.189), "13162a" if i % 2 else "1c2640")
		s.box(wing, at + Vector3(0, 0.059, 0.109), Vector3(0.066, 0.031, 0.129), "354d73" if i % 2 else "445d80")
	tips.position.x = side * 0.287
	s.box(tips, Vector3(side * 0.095, 0, -0.029), Vector3(0.245, 0.068, 0.24), "242d48")
	for j: int in 5:
		var span := 0.388 - 0.051 * absf(j - 1.7)
		var angle := side * (j * 0.144 - 0.17)
		var root := Vector3(side * 0.11, -0.006 * j, 0.079 - 0.047 * j)
		var mid := root + Vector3.RIGHT.rotated(Vector3.UP, angle) * (span * side * 0.5)
		s.tilted_box(tips, mid, Vector3(span, 0.036, 0.061), "1c2740" if j % 2 else "0f1221", Vector3(0, angle, 0))
