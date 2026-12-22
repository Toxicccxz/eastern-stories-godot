extends Node3D

## A bead gathers on a joint overhead. Only a few damp strokes stay on
## the masonry between drops. One shadowless batch, including the spray.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const GATHER := 0.37
const SPREAD := 0.48
const GLINT := 0.72
const GRAVITY := 9.8
const STREAKS := 6

var _water := MultiMesh.new()
var _rng: RandomNumberGenerator
var _tint: Color
var _span: Vector3
var _height: float
var _interval: float
var _impact: float
var _period: float
var _age := 0.0
var _foot: Vector3
var _spray := PackedVector3Array()
var _grain: Array[Rect2] = []
var _count := 0


func build(s: Shapes, data: Dictionary, w: float, d: float) -> void:
	name = "Seep"
	_rng = Shapes.spot_rng((get_parent() as Node3D).position, int(data.get("seed", 37)))
	_tint = s.color(String(data.get("color", "a5d3df")))
	_span = Vector3(w, 1.0, d)
	_height = maxf(0.2, float(data.get("height", 2.6)))
	_interval = float(data.get("interval", 2.75))
	_impact = GATHER + sqrt(2.0 * (_height - 0.1) / GRAVITY)
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	finish.roughness = 0.27
	finish.emission_enabled = true
	finish.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	finish.emission = Color.WHITE
	finish.emission_energy_multiplier = 0.34
	_water.transform_format = MultiMesh.TRANSFORM_3D
	_water.use_colors = true
	_water.mesh = s.cube
	_water.instance_count = 2 * STREAKS + 4 + 3 # Damp strokes, their glints, four edges and the spray.
	_water.custom_aabb = AABB(Vector3(-w * 0.5, 0, -d * 0.5), Vector3(w, _height, d)).grow(0.1)
	var drops := MultiMeshInstance3D.new()
	drops.multimesh = _water
	drops.material_override = finish
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drops)
	# Broken lines along the grain. The stone and its joints show through.
	for i: int in STREAKS:
		var z := (i - 2.5) * 0.064
		var at := Vector3(_rng.randf_range(-0.12, 0.12), 0.05, z)
		var size := Vector2(_rng.randf_range(0.31, 0.51) - absf(z), 0.052)
		_grain.append(Rect2(Vector2(at.x, z) - size * 0.5, size))
		_box(at * _span, Vector3(size.x, 0.006, size.y) * _span, Color("14202a"), 0.38 - absf(z))
	_next()
	_process(_rng.randf() * _period)


func _next() -> void:
	# Vary the pause, never the acceleration or the time it takes to splash.
	var rest := maxf(0.14, _interval - _impact - GLINT)
	_period = _impact + GLINT + rest * _rng.randf_range(0.34, 1.66)
	_foot = Vector3(_rng.randf_range(-0.08, 0.08), 0.061, _rng.randf_range(-0.06, 0.06))
	_spray.resize(_rng.randi_range(2, 3))
	var angle := _rng.randf() * TAU
	for i: int in _spray.size():
		var a := angle + i * TAU / _spray.size() + _rng.randf_range(-0.35, 0.35)
		var speed := _rng.randf_range(0.7, 1.07)
		_spray[i] = Vector3(cos(a) * speed, _rng.randf_range(1.14, 1.82), sin(a) * speed) * _span


func _process(delta: float) -> void:
	if _period <= 0.0:
		return
	_age += delta
	while _age >= _period:
		_age -= _period
		_next()
	if _age >= _impact + GLINT and _water.visible_instance_count == STREAKS:
		return
	_count = STREAKS
	if _age < _impact:
		_fall()
	elif _age < _impact + GLINT:
		if _age < _impact + SPREAD:
			_splash(_age - _impact)
		_glints(_age - _impact)
	if _water.visible_instance_count != _count:
		_water.visible_instance_count = _count


func _fall() -> void:
	var growth := smoothstep(0.0, GATHER, _age)
	var flight := maxf(0.0, _age - GATHER)
	var y := _height - 0.1 * growth - 0.5 * GRAVITY * flight * flight
	var tip := _foot * _span + Vector3.UP * y
	var tail := 0.055 * growth + 0.12 * flight
	_box(tip + Vector3.UP * (0.04 + tail * 0.5), Vector3(0.031, tail, 0.031), _tint, 0.55 * growth)
	_box(tip + Vector3.UP * 0.033, Vector3(0.061, 0.069, 0.061) * growth, _tint, 0.87 * growth)
	_box(tip + Vector3(-0.016, 0.049, 0.027), Vector3(0.025, 0.034, 0.02) * growth, _tint.lightened(0.78), growth)


func _splash(t: float) -> void:
	var u := t / SPREAD
	var radius := 0.046 + 0.29 * (1.0 - (1.0 - u) * (1.0 - u))
	# Separate catches of light on a spreading square, fading at different rates.
	for i: int in 4:
		var side := 1.0 if i < 2 else -1.0
		var shift := radius * (0.31 if i % 2 else -0.42)
		var offset := Vector3(side * radius, 0, shift) if i % 2 else Vector3(shift, 0, side * radius)
		var length := minf(radius, 0.105 + 0.04 * sin(i * 1.67))
		var size := Vector3(0.024, 0.009, length) if i % 2 else Vector3(length, 0.009, 0.024)
		_box((_foot + offset) * _span, size * _span, _tint, maxf(0.0, 0.79 - u * (0.79 + i * 0.12)))
	for v: Vector3 in _spray:
		var at := t * (v - Vector3.UP * (0.5 * GRAVITY * t))
		if at.y > 0.0:
			_box(_foot * _span + at, Vector3.ONE * (0.046 - t * 0.052), _tint.lightened(0.35), 0.91 - u * 0.61)


## The light travels along the wet grain after the spray has fallen.
## Only part of each damp stroke catches it, nearest the impact first.
func _glints(t: float) -> void:
	for strip: Rect2 in _grain:
		var center := strip.get_center()
		var distance := absf(center.y - _foot.z)
		var age := t - distance * 1.8
		if age <= 0.0 or age >= 0.32:
			continue
		var flash := smoothstep(0.0, 0.075, age) * (1.0 - smoothstep(0.075, 0.32, age))
		var length := strip.size.x * (0.21 + 0.41 * flash)
		var x := clampf(_foot.x, strip.position.x + length / 2, strip.end.x - length / 2)
		var at := Vector3(x, 0.055, center.y) * _span
		var size := Vector3(length, 0.003, strip.size.y * 0.76) * _span
		_box(at, size, _tint.lightened(0.32), flash * (0.58 - distance))


func _box(at: Vector3, size: Vector3, tone: Color, alpha: float) -> void:
	if alpha < 0.01:
		return
	_water.set_instance_transform(_count, Transform3D(Basis.from_scale(size), at))
	_water.set_instance_color(_count, Color(tone, alpha).srgb_to_linear())
	_count += 1
