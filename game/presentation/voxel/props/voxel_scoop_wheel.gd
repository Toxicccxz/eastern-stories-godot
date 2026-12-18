extends Node3D

## 筒车. The race runs along -X. Each open end leads its bamboo tube up the
## left rim, then tips into a header on the +Z bank. The flume drains onto
## the field. Both wheel and water sample the same clock, even after culling.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const TUBES := 12
const PITCH := TAU / TUBES
const AXLE := 1.43
const HEAD := 1.94
const FALL := 1.36
const TIMBER := ["492c21", "86502c", "b7783a", "d7a956", "55774a"]
var air: VoxelAmbience
var rotor := Node3D.new()
var _spray := MultiMesh.new()
var _centre: Vector3
var _reach: float
var _speed: float
var _phase: float
var _outlet: float
var _field: float
var _lips := PackedVector3Array()
var _last := -1.0


static func _cell(at: Vector3) -> Vector2i:
	return Vector2i((Vector2(at.x, at.z) * VoxelMapGeometry.UNIT / 16.0).floor()) * 16 + Vector2i(8, 8)


static func draw(s: Shapes, root: Node3D, sky: VoxelAmbience, water: VoxelWater, data: Dictionary, w: float, d: float) -> void:
	if water == null or w <= 0.0:
		return
	var at := root.position
	var cell := _cell(at)
	if not water.levels.has(cell):
		return
	var wheel := new()
	wheel.name = "ScoopWheel"
	root.add_child(wheel)
	wheel.air = sky
	wheel.position.y = water.levels[cell] - at.y
	wheel._centre = at + Vector3.UP * wheel.position.y
	wheel._reach = maxf(w, d)
	wheel.scale = Vector3.ONE * w / 3.5
	wheel._outlet = maxf(1.68, d * 0.5 / wheel.scale.x - 0.53)
	var field := _cell(root.transform * wheel.transform * Vector3(0.53, 0, wheel._outlet + 0.38))
	wheel._field = (float(water.levels.get(field, 0.0)) - water.levels[cell]) / wheel.scale.x
	wheel._speed = clampf(float(data.get("speed", 0.39)), 0.15, 0.65)
	wheel._phase = fposmod(at.x * 1.3 + at.z, PITCH)
	var colors: Array = data.get("colors", TIMBER)
	if colors.size() < TIMBER.size():
		colors = TIMBER
	wheel._build(s, colors)
	wheel._turn(sky.clock if sky != null else 0.0)
	wheel.set_process(sky != null)


func _build(s: Shapes, wood: Array) -> void:
	# Stone shoes, two trestles with a pegged bearing on either bank.
	s.compact[self] = true
	var bed := minf(_field, 0.0) - 0.32
	for side: float in [-1.0, 1.0]:
		var z := side * 0.84
		for foot: float in [-1.0, 1.0]:
			s.box(self, Vector3(foot * 0.84, (0.33 + bed) * 0.5, z), Vector3(0.54, 0.33 - bed, 0.49), "726753")
			s.box(self, Vector3(foot * 0.87, 0.33, z), Vector3(0.48, 0.12, 0.4), "90856a")
			s.box(self, Vector3(foot * 0.76, 0.12, z + side * 0.23), Vector3(0.24, 0.14, 0.088), "545637")
			s.box(self, Vector3(foot * 0.65, 0.18, z + side * 0.25), Vector3(0.14, 0.083, 0.074), wood[4])
			s.tilted_box(self, Vector3(foot * 0.48, 0.90, z), Vector3(0.17, 1.47, 0.17), wood[1], Vector3(0, 0, foot * 0.59))
			s.box(self, Vector3(foot * 0.72, 0.55, z + side * 0.05), Vector3(0.08, 0.08, 0.26), wood[0])
		s.box(self, Vector3(0, 0.55, z + side * 0.09), Vector3(1.99, 0.13, 0.10), wood[2])
		s.box(self, Vector3(0, AXLE - 0.17, z), Vector3(0.83, 0.21, 0.24), wood[0])
		for x: float in [-0.26, 0.26]:
			s.box(self, Vector3(x, AXLE - 0.17, z), Vector3(0.08, 0.225, 0.25), wood[3])
	rotor.name = "Wheel"
	add_child(rotor)
	rotor.position.y = AXLE
	s.compact[rotor] = true
	s.box(rotor, Vector3.ZERO, Vector3(0.21, 0.21, 2.25), wood[0])
	s.box(rotor, Vector3.ZERO, Vector3(0.43, 0.43, 0.53), wood[1])
	for side: float in [-1.0, 1.0]:
		s.box(rotor, Vector3(0, 0, side * 0.30), Vector3(0.38, 0.38, 0.085), wood[2])
		s.box(rotor, Vector3(0, 0, side * 1.04), Vector3(0.33, 0.33, 0.09), wood[1])
		s.box(rotor, Vector3(0, 0, side * 1.15), Vector3(0.10, 0.49, 0.075), wood[3])
	var saved := s.frame
	for i: int in TUBES:
		var spoke := saved * Transform3D(Basis(Vector3.FORWARD, i * PITCH), Vector3.ZERO)
		s.frame = spoke
		s.box(rotor, Vector3(0, 0.80, 0), Vector3(0.11, 1.27, 0.12), wood[2] if i % 3 else wood[1])
		s.box(rotor, Vector3(0.117, 1.397, -0.16), Vector3(0.22, 0.10, 0.09), wood[0])
		s.box(rotor, Vector3(0, 1.53, 0), Vector3(0.09, 0.38, 0.42), wood[1])
		s.box(rotor, Vector3(0, 1.68, 0), Vector3(0.095, 0.09, 0.423), wood[0])
		for side: float in [-1.0, 1.0]:
			for span: float in [-1.0, 1.0]:
				s.tilted_box(rotor, Vector3(0.164 * span, 1.254, side * 0.17), Vector3(0.36, 0.115, 0.086), wood[1], Vector3(0, 0, -PITCH * 0.25 * span))
			s.box(rotor, Vector3(0, 1.267, side * 0.18), Vector3(0.147, 0.20, 0.139), wood[2])
			s.box(rotor, Vector3(0, 1.267, side * 0.25), Vector3(0.071, 0.076, 0.04), wood[0])
		# The tubes are cut at slightly different lengths. Keep the actual
		# lip of each one to release the drops from that point on the rim.
		var tube := Transform3D(Basis(Vector3.UP, 0.52 + 0.06 * sin(i * 2.7)), Vector3(0.28, 1.41, 0.066))
		var length := 0.89 + 0.06 * sin(i * 4.1)
		s.frame = spoke * tube
		s.box(rotor, Vector3.ZERO, Vector3(0.182, 0.185, length), wood[3] if i % 3 else wood[4])
		for band: float in [-0.30, 0.22]:
			s.box(rotor, Vector3(0, 0, band), Vector3(0.20, 0.20, 0.065), wood[1])
		s.box(rotor, Vector3(0, 0, length * 0.5), Vector3(0.21, 0.21, 0.075), wood[3])
		s.box(rotor, Vector3(0, 0, length * 0.5 + 0.039), Vector3(0.14, 0.14, 0.018), wood[0])
		_lips.append(tube * Vector3(0, -0.056, length * 0.5 + 0.054))
	s.frame = saved
	_flume(s, wood, bed)
	# One batch for all moving drops and glints, no per-frame allocation.
	var stream := MultiMeshInstance3D.new()
	stream.name = "Splashes"
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.23
	stream.material_override = material
	_spray.transform_format = MultiMesh.TRANSFORM_3D
	_spray.use_colors = true
	_spray.mesh = s.cube
	_spray.instance_count = 32
	for i: int in _spray.instance_count:
		_spray.set_instance_color(i, Color("abded9" if i % 3 else "e2f6ea").srgb_to_linear())
	stream.multimesh = _spray
	add_child(stream)


func _flume(s: Shapes, wood: Array, bed: float) -> void:
	# Wide catch box, open on the low side to a narrow pitched trough.
	s.box(self, Vector3(0.53, HEAD - 0.12, 0.90), Vector3(1.46, 0.12, 0.58), wood[0])
	s.box(self, Vector3(0.53, HEAD - 0.04, 0.90), Vector3(1.32, 0.08, 0.48), "55979a:gloss")
	s.box(self, Vector3(0.53, HEAD, 0.65), Vector3(1.39, 0.18, 0.072), wood[1])
	for side: float in [-1.0, 1.0]:
		s.box(self, Vector3(0.53 + side * 0.68, HEAD, 0.9), Vector3(0.093, 0.21, 0.59), wood[2])
		s.box(self, Vector3(0.53 + side * 0.44, HEAD, 1.15), Vector3(0.49, 0.19, 0.084), wood[1])
		var x := 0.53 + side * 0.72
		s.box(self, Vector3(x, (1.89 + bed) * 0.5, 0.96), Vector3(0.12, 1.89 - bed, 0.12), wood[1])
		s.box(self, Vector3(x, HEAD, 0.90), Vector3(0.093, 0.235, 0.088), wood[0])
	var run := _outlet - 1.12
	var drop := HEAD - FALL
	var pitch := Vector3(atan2(drop, run), 0, 0)
	var middle := Vector3(0.53, (HEAD + FALL) * 0.5, 1.12 + run * 0.5)
	var span := Vector2(run, drop).length()
	s.tilted_box(self, middle + Vector3.DOWN * 0.13, Vector3(0.47, 0.11, span), wood[0], pitch)
	s.tilted_box(self, middle + Vector3.DOWN * 0.044, Vector3(0.32, 0.075, span), "68aab0:gloss", pitch)
	for side: float in [-1.0, 1.0]:
		var rail := middle + Vector3.RIGHT * side * 0.20
		s.tilted_box(self, rail, Vector3(0.09, 0.22, span), wood[2], pitch)
		s.tilted_box(self, rail + Vector3(side * 0.046, -0.041, 0), Vector3(0.014, 0.046, span * 0.62), wood[1], pitch)
		var x := 0.53 + side * 0.19
		s.box(self, Vector3(x, (1.36 + bed) * 0.5, _outlet - 0.23), Vector3(0.11, 1.36 - bed, 0.11), wood[1])
		s.box(self, Vector3(x, _field, _outlet - 0.23), Vector3(0.119, 0.43, 0.119), wood[0])
		for band: float in [0.09, 0.16]:
			s.tilted_box(self, rail + Vector3.BACK.rotated(Vector3.RIGHT, pitch.x) * (span * 0.5 - band), Vector3(0.113, 0.24, 0.042), wood[0], pitch)
	s.box(self, Vector3(0.53, FALL - 0.12, _outlet - 0.23), Vector3(0.76, 0.10, 0.16), wood[3])


func _process(_delta: float) -> void:
	if not is_instance_valid(air) or air.clock == _last or not is_visible_in_tree():
		return
	if air.camera != null and not air._seen(_centre, _reach):
		return
	_turn(air.clock)


func _turn(now: float) -> void:
	_last = now
	var angle := fposmod(now * _speed + _phase, TAU)
	rotor.rotation.z = -angle
	# Each parcel was shed when a different point of the rim was overhead.
	# Resolve its launch pose at that instant so the stream curves behind it.
	for i: int in 9:
		var age := (i + fposmod(now * 23.0, 1.0)) / 23.0
		var release := angle - _speed * age
		var nearest := roundi(release / PITCH)
		var tilt := release - nearest * PITCH
		var tip := _lips[posmod(-nearest, TUBES)].rotated(Vector3.FORWARD, tilt)
		var flow := smoothstep(-0.25, -0.12, tilt) * (1.0 - smoothstep(0.052, 0.21, tilt))
		var velocity := Vector3(0.43 + _speed * tip.y, -_speed * tip.x, 1.04)
		var at := rotor.position + tip + age * velocity + Vector3.DOWN * 6.5 * age * age
		if at.y < HEAD:
			flow = 0.0
		_drop(i, at, Vector3(0.086, 0.083 + age * 0.26, 0.078) * flow)
	# Flow down the trough, pour over its lip and break apart on the paddy.
	var pulse := cos((angle - 1.4 * _speed) * TUBES)
	for i: int in 4:
		var t := fposmod(now * 0.94 + i * 0.25, 1.0)
		var p := Vector3(0.53 + 0.075 * sin(i * 5.4), lerpf(HEAD, FALL, t), lerpf(1.12, _outlet, t))
		_drop(9 + i, p, Vector3(0.086, 0.038, 0.14 + 0.04 * pulse))
	for i: int in 8:
		var t := (i + fposmod(now * 18.0, 1.0)) / 8.0
		var y := lerpf(FALL, _field, t * (0.18 + 0.82 * t))
		var at := Vector3(0.53 + t * 0.037 * sin(i + now * 8.0), y, _outlet + 0.38 * t)
		_drop(13 + i, at, Vector3(0.105 + pulse * 0.035, 0.086 + t * 0.14, 0.106))
	for i: int in 11:
		var t := fposmod(now * 2.48 + i * 0.38, 1.0)
		var fan := Vector3(cos(3.83 * i), 0, sin(3.83 * i))
		var field := i < 6
		var at := Vector3(0.53, _field, _outlet + 0.38) if field else Vector3(-0.84, 0, 0)
		at += fan * t * 0.28 + Vector3.UP * t * (1.0 - t) * (0.58 + 0.46 * absf(fan.z))
		var size := 0.066 * (1.0 - t * t)
		if not field:
			size *= smoothstep(-0.34, 0.43, cos((angle - t * 0.13) * TUBES))
		_drop(21 + i, at, Vector3.ONE * size)


func _drop(index: int, at: Vector3, size: Vector3) -> void:
	_spray.set_instance_transform(index, Transform3D(Basis.from_scale(size), at))
