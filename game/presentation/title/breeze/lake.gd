extends "res://presentation/title/breeze/vista.gd"

## 翠柳湖. The scholar's manor and the peach grove stand beyond the winding
## bridge in d/choyin/bridge3.c and entrance.c.
const Trail := preload("res://presentation/title/breeze/trail.gd")
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const Lilies := preload("res://presentation/title/breeze/lilies.gd")
const PAINTING := preload("res://assets/textures/title/willow_lake.png")
const WATER := preload("res://presentation/title/breeze/ripples.gdshader")
const SPAN := 2.0
const COUNT := 26
const CURVE := TAU / 26.0
var _spans: Array[Node3D] = []
var _edges := PackedVector2Array()
var _lilies := Lilies.new()
var _petals := MultiMesh.new()
var _petal_seeds: Array[Vector3] = []
var foot_x := 0.64
var heading := 0.0


func _init() -> void:
	build(PAINTING, WATER, Lilies.WATER)
	_edges.resize(COUNT)
	floor_material.set_shader_parameter("span", SPAN)
	add_child(_lilies)
	var s := Shapes.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 533
	for i: int in COUNT:
		var span := Node3D.new()
		_spans.append(span)
		add_child(span)
		_deck(s, span, rng)
	s.pool_plain_colours()
	s.flush()
	_blossoms(rng)


static func _deck(s: Shapes, parent: Node3D, rng: RandomNumberGenerator) -> void:
	s.box(parent, Vector3(0, -0.17, 0), Vector3(3.2, 0.24, SPAN), "735040")
	for i: int in 8:
		var z := 0.875 - 0.25 * i
		var tint: String = ["b48867", "c89670", "c6986f", "ac8063"][rng.randi_range(0, 3)]
		s.box(parent, Vector3(0, -0.034, z), Vector3(3.13, 0.068, 0.243), tint)
		for j: int in 4:
			var at := Vector3(rng.randf_range(-1.19, 1.19), 0.001, z + rng.randf_range(-0.1, 0.1))
			s.box(parent, at, Vector3(rng.randf_range(0.13, 0.59), 0.004, 0.01), "ab7657" if j % 2 else "deb28a")
		if rng.randf() < 0.56:
			var at := Vector3(rng.randf_range(-1.25, 1.25), 0.007, z)
			s.tilted_box(parent, at, Vector3(0.054, 0.008, 0.028), "ffc0c9", Vector3(0, rng.randf() * TAU, 0))
	for side: float in [-1.0, 1.0]:
		var x := side * 1.48
		s.box(parent, Vector3(x, -0.46, 0), Vector3(0.29, 0.94, 0.31), "615054")
		s.box(parent, Vector3(x, 0.34, 0), Vector3(0.15, 0.72, 0.15), "9b3728")
		s.box(parent, Vector3(x, 0.075, 0), Vector3(0.225, 0.15, 0.225), "534048")
		s.box(parent, Vector3(x, 0.67, 0), Vector3(0.204, 0.064, 0.204), "693438")
		s.box(parent, Vector3(x, 0.707, 0), Vector3(0.164, 0.026, 0.164), "ffbd65")
		s.box(parent, Vector3(x, 0.76, 0), Vector3(0.112, 0.081, 0.112), "894231")
		s.box(parent, Vector3(x, 0.82, 0), Vector3(0.056, 0.044, 0.056), "e79548")
		for y: float in [0.19, 0.54]:
			s.box(parent, Vector3(x, y, 0), Vector3(0.088, 0.074, SPAN), "a83e2b")
		s.box(parent, Vector3(x, 0.589, 0), Vector3(0.107, 0.031, SPAN), "de7150")
		for z: float in [-0.53, 0.53]:
			s.box(parent, Vector3(x, 0.36, z), Vector3(0.048, 0.32, 0.048), "843832")
			s.tilted_box(parent, Vector3(x, 0.36, z), Vector3(0.059, 0.112, 0.112), "cc7542", Vector3(PI / 4, 0, 0))


func _blossoms(rng: RandomNumberGenerator) -> void:
	var shape := BoxMesh.new()
	shape.size = Vector3(0.066, 0.015, 0.041)
	_petals.transform_format = MultiMesh.TRANSFORM_3D
	_petals.mesh = shape
	_petals.instance_count = 128
	for i: int in _petals.instance_count:
		_petal_seeds.append(Vector3(rng.randf_range(-10.0, 10.0), rng.randf_range(0.0, 9.0), rng.randf_range(0.0, 25.0)))
	var petals := MultiMeshInstance3D.new()
	var tint := StandardMaterial3D.new()
	tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tint.albedo_color = Color("ffa9bb")
	petals.material_override = tint
	petals.multimesh = _petals
	petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(petals)


func _edge(at: float, distance: float) -> float:
	var ahead := at + Trail.FOOT_Z
	var turn := maxf(0.0, ahead - 5.0)
	return foot_x + 0.88 * (sin(CURVE * (ahead + distance)) - sin(CURVE * distance)) + 0.052 * turn * turn


func drift(seconds: float, distance: float) -> void:
	foot_x = 0.64 + 0.22 * sin(distance * CURVE)
	heading = -atan(0.88 * CURVE * cos(distance * CURVE))
	floor_material.set_shader_parameter("seconds", seconds)
	floor_material.set_shader_parameter("travel", distance)
	_lilies.drift(seconds, distance)
	# Both ends of a bay meet the same cross sections as its neighbours.
	# Move a whole bay from behind the camera to beyond the right edge.
	for i: int in COUNT:
		var at := fposmod(SPAN * i - distance, SPAN * COUNT)
		var a := _edge(at, distance)
		var b := _edge(at + SPAN, distance)
		_edges[i] = Vector2(a, b)
		var axes := Basis(Vector3.RIGHT, Vector3.UP, Vector3((a - b) / SPAN, 0.0, 1.0))
		_spans[i].transform = Transform3D(axes, Vector3((a + b) * 0.5, 0, -at - SPAN * 0.5))
	floor_material.set_shader_parameter("edges", _edges)
	for i: int in _petal_seeds.size():
		var p := _petal_seeds[i]
		var age := seconds + p.x
		var at := Vector3(fposmod(p.x + seconds * 0.48, 20.0) - 10.0 + 0.47 * sin(age), fposmod(p.y - seconds * 0.39, 9.0) - 0.7, -fposmod(p.z - distance, 25.0))
		var size := smoothstep(1.4, 5.0, -at.z) * (1.0 - smoothstep(18.0, 25.0, -at.z))
		var turn := Basis.from_euler(Vector3(age, p.y, 3.4 * age))
		_petals.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * size), at))
