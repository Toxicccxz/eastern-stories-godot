extends "res://presentation/title/breeze/vista.gd"

## 翠柳湖. The scholar's manor and the peach grove stand beyond the winding
## bridge in d/choyin/bridge3.c and entrance.c.
const Trail := preload("res://presentation/title/breeze/trail.gd")
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const Lilies := preload("res://presentation/title/breeze/lilies.gd")
const PAINTING := preload("res://assets/textures/title/willow_lake.png")
const WATER := preload("res://presentation/title/breeze/ripples.gdshader")
# The bridge is a rigid ring. Each bay, post and lily has one permanent
# place on it. The bend hides the far side even on an ultrawide screen.
const SPAN := 2.0
const COUNT := 80
const TURN := TAU / COUNT
const RADIUS := SPAN / TURN
const HEADING := 0.135
const FOOT_X := 0.64
const CENTRE := Vector3(FOOT_X + RADIUS * cos(HEADING), 0, Trail.FOOT_Z - RADIUS * sin(HEADING))
var _ring := Node3D.new()
var _lilies := Lilies.new(RADIUS)
var _petals := MultiMesh.new()
var _petal_seeds: Array[Vector3] = []


func _init() -> void:
	build(PAINTING, WATER, Lilies.WATER)
	_ring.position = CENTRE
	add_child(_ring)
	floor_material.set_shader_parameter("centre", Vector2(CENTRE.x, CENTRE.z))
	floor_material.set_shader_parameter("radius", RADIUS)
	floor_material.set_shader_parameter("span", SPAN)
	var s := Shapes.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 533
	for i: int in COUNT:
		var span := Node3D.new()
		span.rotation.y = -i * TURN
		span.position = span.basis.x * -RADIUS
		_ring.add_child(span)
		_deck(s, span, rng, i)
	_ring.add_child(_lilies)
	s.pool_plain_colours()
	s.flush()
	_blossoms(rng)


static func _deck(s: Shapes, parent: Node3D, rng: RandomNumberGenerator, bay: int) -> void:
	# Mitre the two rails at their own radii. The dark beams underneath
	# overlap slightly at the inside of the bend, below the radial planks.
	var joint := 2.0 * tan(TURN * 0.5)
	var beam_length := (RADIUS + 1.60) * joint
	s.box(parent, Vector3(0, -0.17 - 0.004 * (bay % 2), 0), Vector3(3.2, 0.24, beam_length), "735040")
	for i: int in 8:
		var axes := Basis(Vector3.UP, (3.5 - i) * TURN / 8.0)
		s.frame = Transform3D(axes, (Vector3.RIGHT - axes.x) * RADIUS)
		var tint: String = ["b48867", "c89670", "c6986f", "ac8063"][rng.randi_range(0, 3)]
		s.box(parent, Vector3(0, -0.034, 0), Vector3(3.13, 0.068, 0.233), tint)
		for j: int in 4:
			var at := Vector3(rng.randf_range(-1.19, 1.19), 0.001, rng.randf_range(-0.1, 0.1))
			s.box(parent, at, Vector3(rng.randf_range(0.13, 0.59), 0.004, 0.01), "ab7657" if j % 2 else "deb28a")
		if rng.randf() < 0.56:
			var at := Vector3(rng.randf_range(-1.25, 1.25), 0.007, 0)
			s.tilted_box(parent, at, Vector3(0.054, 0.008, 0.028), "ffc0c9", Vector3(0, rng.randf() * TAU, 0))
	s.frame = Transform3D.IDENTITY
	for side: float in [-1.0, 1.0]:
		var x := side * 1.48
		var rail_length := (RADIUS - x) * joint
		s.box(parent, Vector3(x, -0.46, 0), Vector3(0.29, 0.94, 0.31), "615054")
		s.box(parent, Vector3(x, 0.34, 0), Vector3(0.15, 0.72, 0.15), "9b3728")
		s.box(parent, Vector3(x, 0.075, 0), Vector3(0.225, 0.15, 0.225), "534048")
		s.box(parent, Vector3(x, 0.67, 0), Vector3(0.204, 0.064, 0.204), "693438")
		s.box(parent, Vector3(x, 0.707, 0), Vector3(0.164, 0.026, 0.164), "ffbd65")
		s.box(parent, Vector3(x, 0.76, 0), Vector3(0.112, 0.081, 0.112), "894231")
		s.box(parent, Vector3(x, 0.82, 0), Vector3(0.056, 0.044, 0.056), "e79548")
		for y: float in [0.19, 0.54]:
			s.box(parent, Vector3(x, y, 0), Vector3(0.088, 0.074, rail_length), "a83e2b")
		s.box(parent, Vector3(x, 0.589, 0), Vector3(0.107, 0.031, rail_length), "de7150")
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


func drift(seconds: float, distance: float) -> void:
	var angle := fposmod(HEADING + distance / RADIUS, TAU)
	_ring.rotation.y = angle
	_lilies.drift(seconds)
	floor_material.set_shader_parameter("seconds", seconds)
	floor_material.set_shader_parameter("turn", Vector2(cos(angle), sin(angle)))
	for i: int in _petal_seeds.size():
		var p := _petal_seeds[i]
		var age := seconds + p.x
		var at := Vector3(fposmod(p.x + seconds * 0.48, 20.0) - 10.0 + 0.47 * sin(age), fposmod(p.y - seconds * 0.39, 9.0) - 0.7, -fposmod(p.z - distance, 25.0))
		var size := smoothstep(1.4, 5.0, -at.z) * (1.0 - smoothstep(18.0, 25.0, -at.z))
		# The wind and height cycles also wrap within an ultrawide frustum.
		size *= (1.0 - smoothstep(8.0, 9.5, absf(at.x))) * (1.0 - smoothstep(7.0, 8.3, at.y))
		size *= smoothstep(-0.70, -0.40, at.y)
		var turn := Basis.from_euler(Vector3(age, p.y, 3.4 * age))
		_petals.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * size), at))
