extends Node3D

## A feeding place on the path and cover in the verge. Each animal watches
## its own patch and waits for the way back to clear before coming out.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
var centre: Vector3
var reach: float
var _bird: bool
var _food: Vector3
var _cover: Vector3
var _rng: RandomNumberGenerator
var _phase: float
var _alarm: float
var _dusk: float
var _rest_yaw: float
var _body := Node3D.new()
var _head := Node3D.new()
var _wings: Array[Node3D] = []
var _ears: Array[Node3D] = []
var _hocks: Node3D
var _hiding := false
var _wait: float
var _from: Vector3
var _to: Vector3
var _elapsed := 0.0
var _duration := 0.0
var _bounds := 1
var _flight := false
var _lift: float
var _drift: Vector3


func _init(s: Shapes, patch: Dictionary, bird: bool) -> void:
	_bird = bird
	name = "Oriole" if bird else "Hare"
	var at: Array = patch["at"]
	var refuge: Array = patch["cover"]
	_food = VoxelMapGeometry.point(Vector2(at[0], at[1]), 0.047)
	_cover = VoxelMapGeometry.point(Vector2(refuge[0], refuge[1]), 0.047)
	centre = (_food + _cover) * 0.5
	reach = centre.distance_to(_food) + (3.5 if bird else 1.6)
	_rng = Shapes.spot_rng(_food, 172 if bird else 171)
	_phase = _rng.randf_range(0.0, TAU)
	_alarm = _rng.randf_range(2.25, 2.88)
	_dusk = (0.65 if bird else 0.92) + 0.06 * sin(_phase)
	_wait = _rng.randf_range(0.9, 3.1)
	position = _food
	_rest_yaw = -1.04 if _food.x < _cover.x else 1.04
	rotation.y = _rest_yaw
	scale = Vector3.ONE * float(patch.get("size", 1.0))
	add_child(_body)
	_body.add_child(_head)
	if bird:
		_oriole(s)
	else:
		_hare(s)
	_pose(0.0, 0.0, 0.0, Vector2.INF)


func advance(delta: float, clock: float, walker: Vector2, wind: Vector2, night: float) -> void:
	var dark := night > _dusk
	var visitor := walker - Vector2(position.x, position.z)
	if _elapsed >= _duration:
		_wait -= delta
		if _hiding:
			# Stay tucked in even if the walker is just beyond the
			# feeding spot but still standing between it and the verge.
			if dark or _path_occupied(walker):
				_wait = maxf(1.8 + 0.6 * sin(_phase), _wait)
			elif _wait <= 0.0:
				_hiding = false
				_move(_food, wind, true)
		elif visitor.length() < _alarm or dark:
			_hiding = true
			_move(_cover, wind, true)
		elif _wait <= 0.0:
			var angle := _rng.randf_range(-PI, PI)
			var offset := Vector3(sin(angle), 0, cos(angle)) * _rng.randf_range(0.23, 0.5)
			_move(_food + offset, wind, false)
	var arc := 0.0
	var pitch := 0.0
	if _elapsed < _duration:
		_elapsed = minf(_elapsed + delta, _duration)
		var t := _elapsed / _duration
		var step := fposmod(t * _bounds, 1.0)
		arc = 4.0 * step * (1.0 - step)
		pitch = (step - 0.5) * 2.0 * arc
		var stride := smoothstep(0.0, 1.0, t) if _flight else t
		position = _from.lerp(_to, stride) + (_drift + Vector3.UP * _lift) * arc
		var along := _to - _from
		rotation.y = rotate_toward(rotation.y, atan2(along.x, along.z), 18.0 * delta)
	else:
		rotation.y = rotate_toward(rotation.y, _rest_yaw, 4.4 * delta)
	_pose(clock, arc, pitch, visitor)


func _path_occupied(walker: Vector2) -> bool:
	if not walker.is_finite():
		return false
	var nearest := Geometry2D.get_closest_point_to_segment(walker,
		Vector2(_food.x, _food.z), Vector2(_cover.x, _cover.z))
	return walker.distance_to(nearest) < _alarm + 0.88


func _move(target: Vector3, wind: Vector2, crossing: bool) -> void:
	_from = position
	_to = target
	_elapsed = 0.0
	_wait = _rng.randf_range(2.8, 5.0) if _hiding else _rng.randf_range(1.2, 3.8)
	_rest_yaw = signf(_food.x - _cover.x) * _rng.randf_range(0.58, 1.49)
	_bounds = 1
	_drift = Vector3.ZERO
	var distance := _to.distance_to(_from)
	_flight = _bird and crossing
	if _flight:
		_lift = _rng.randf_range(1.7, 2.25)
		_duration = 0.54 + 0.12 * distance
		_drift = Vector3(wind.x, 0, wind.y) * 0.54
	elif crossing:
		_bounds = maxi(2, roundi(distance / 0.93))
		_lift = _rng.randf_range(0.25, 0.36)
		_duration = _bounds * (0.23 if _hiding else 0.31)
	else:
		_lift = _rng.randf_range(0.09, 0.17)
		_duration = 0.18 + distance * 0.11


func _pose(clock: float, arc: float, pitch: float, visitor: Vector2) -> void:
	var pulse := clock * (2.46 + 0.25 * sin(_phase)) + _phase
	# Break off feeding and turn to listen before taking flight.
	var watch := 0.0
	var glance := sin(pulse * 0.91) * 0.62
	if visitor.is_finite() and _elapsed >= _duration:
		watch = 1.0 - smoothstep(_alarm, _alarm + 1.4, visitor.length())
		var turn := angle_difference(rotation.y, atan2(visitor.x, visitor.y))
		glance = lerpf(glance, clampf(turn, -1.16, 1.16), watch)
	var peck := 0.0
	if not _hiding and _elapsed >= _duration:
		peck = pow(maxf(0.0, sin(pulse * 4.2)), 3.0) * smoothstep(-0.25, 0.6, sin(pulse * 0.83)) * (1.0 - watch)
	glance *= (1.0 - peck) * (1.0 - arc)
	var breath := sin(pulse * 1.3) * 0.008
	if _bird:
		_body.position.y = 0.205 + breath - 0.032 * peck
		_body.rotation.x = 0.46 * peck + 0.95 * pitch
		_head.rotation = Vector3(0.8 * peck - 0.17, glance, 0)
		var spread := smoothstep(0.0, 0.42, arc) if _flight else 0.0
		var beat := sin(_elapsed * 37.0 + _phase) * 1.1
		for i: int in 2:
			var side := float(2 * i - 1)
			_wings[i].rotation = Vector3(0, side * 1.39 * (1.0 - spread), side * lerpf(-0.2, beat, spread))
	else:
		_body.position.y = 0.26 + breath - 0.026 * peck
		_body.rotation.x = 0.29 * peck + 0.7 * pitch
		_head.rotation = Vector3(0.68 * peck, glance * 0.77, 0)
		_hocks.rotation.x = 1.22 * arc
		for i: int in 2:
			var flick := pow(maxf(0.0, cos(pulse * 1.5 + 2.1 * i)), 12.0)
			_ears[i].rotation.x = (-0.31 - 0.38 * flick) * (1.0 - watch) - 0.87 * arc - 0.57 * peck


## The black band runs right across the nape, the wing bars continue
## into a line of yellow tips visible from above even when folded.
func _oriole(s: Shapes) -> void:
	s.box(_body, Vector3(0, -0.018, 0.028), Vector3(0.246, 0.188, 0.34), "ffcb25")
	s.box(_body, Vector3(0, 0.057, -0.052), Vector3(0.238, 0.127, 0.293), "f6ab10")
	s.box(_body, Vector3(0, -0.062, 0.095), Vector3(0.185, 0.128, 0.197), "fff396")
	s.box(_body, Vector3(0, 0.103, -0.031), Vector3(0.165, 0.069, 0.219), "ffdb1d")
	_head.position = Vector3(0, 0.097, 0.147)
	s.box(_head, Vector3.ZERO, Vector3(0.219, 0.195, 0.217), "ffda1d")
	s.box(_head, Vector3(0, 0.095, 0.013), Vector3(0.175, 0.048, 0.16), "fff058")
	s.box(_head, Vector3(0, 0.065, -0.087), Vector3(0.22, 0.086, 0.066), "251c29")
	s.box(_head, Vector3(0, 0.006, 0.141), Vector3(0.081, 0.061, 0.098), "ed7643")
	s.box(_head, Vector3(0, -0.004, 0.206), Vector3(0.048, 0.037, 0.057), "c04726")
	for side: float in [-1.0, 1.0]:
		s.box(_head, Vector3(side * 0.108, 0.034, 0.006), Vector3(0.024, 0.057, 0.189), "251c29")
		s.box(_head, Vector3(side * 0.119, 0.035, 0.062), Vector3(0.022, 0.052, 0.052), "0b0a19")
		s.box(_head, Vector3(side * 0.131, 0.049, 0.071), Vector3(0.011, 0.019, 0.018), "fff7c8")
		s.box(_body, Vector3(side * 0.053, -0.143, 0), Vector3(0.023, 0.122, 0.022), "714738")
		s.box(_body, Vector3(side * 0.053, -0.193, 0.029), Vector3(0.036, 0.026, 0.113), "925d34")
		s.box(_body, Vector3(side * 0.055, 0.073, -0.285), Vector3(0.094, 0.05, 0.218), "2a2231")
		s.box(_body, Vector3(side * 0.055, 0.074, -0.408), Vector3(0.096, 0.053, 0.062), "ffce20")
		var wing := Node3D.new()
		_body.add_child(wing)
		_wings.append(wing)
		wing.position = Vector3(side * 0.094, 0.068, 0.098)
		s.box(wing, Vector3(side * 0.115, 0, 0), Vector3(0.242, 0.102, 0.181), "2d2934")
		s.box(wing, Vector3(side * 0.079, 0.042, 0), Vector3(0.149, 0.045, 0.143), "f5a918")
		s.box(wing, Vector3(side * 0.216, 0.036, 0), Vector3(0.039, 0.051, 0.186), "ffdf45")
		for j: int in 4:
			var tip := Vector3(side * (0.259 + 0.063 * j), 0, -0.04 - 0.036 * j)
			s.box(wing, tip, Vector3(0.068, 0.048, 0.224 - 0.027 * j), "181624" if j % 2 else "353043")


## A russet saddle, a flash of white tail and dark ear-tips show where
## the hare goes as the long hind feet kick out behind it.
func _hare(s: Shapes) -> void:
	s.box(_body, Vector3(0, 0, -0.048), Vector3(0.378, 0.327, 0.54), "b67242")
	s.box(_body, Vector3(0, 0.135, -0.075), Vector3(0.294, 0.136, 0.399), "d69250")
	s.box(_body, Vector3(0, -0.051, 0.111), Vector3(0.304, 0.243, 0.304), "fff0ca")
	s.box(_body, Vector3(0, 0.042, -0.337), Vector3(0.162, 0.148, 0.148), "fff8df")
	_head.position = Vector3(0, 0.111, 0.199)
	s.box(_head, Vector3.ZERO, Vector3(0.307, 0.268, 0.278), "df9557")
	s.box(_head, Vector3(0, 0.123, -0.015), Vector3(0.25, 0.075, 0.206), "f3b772")
	s.box(_head, Vector3(0, -0.053, 0.13), Vector3(0.227, 0.141, 0.156), "fff2d4")
	s.box(_head, Vector3(0, -0.016, 0.215), Vector3(0.066, 0.049, 0.036), "743838")
	_hocks = Node3D.new()
	_hocks.position.z = -0.17
	_body.add_child(_hocks)
	for side: float in [-1.0, 1.0]:
		s.box(_head, Vector3(side * 0.151, 0.043, 0.081), Vector3(0.031, 0.069, 0.062), "211522")
		s.box(_head, Vector3(side * 0.168, 0.061, 0.096), Vector3(0.012, 0.021, 0.02), "fffee5")
		s.box(_body, Vector3(side * 0.099, -0.181, 0.198), Vector3(0.099, 0.144, 0.121), "f3d3a3")
		s.box(_hocks, Vector3(side * 0.155, -0.049, 0), Vector3(0.142, 0.281, 0.267), "ce8449")
		s.box(_hocks, Vector3(side * 0.151, -0.202, 0.041), Vector3(0.113, 0.112, 0.274), "f4c989")
		var ear := Node3D.new()
		_head.add_child(ear)
		_ears.append(ear)
		ear.position = Vector3(side * 0.072, 0.104, -0.057)
		ear.rotation.z = -side * 0.29
		s.box(ear, Vector3(0, 0.178, 0), Vector3(0.106, 0.356, 0.079), "f0b169")
		s.box(ear, Vector3(0, 0.195, 0.04), Vector3(0.062, 0.263, 0.021), "e57c67")
		s.box(ear, Vector3(0, 0.356, 0), Vector3(0.087, 0.081, 0.067), "684335")
