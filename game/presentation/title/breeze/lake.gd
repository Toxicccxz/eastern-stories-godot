extends "res://presentation/title/breeze/vista.gd"

## 翠柳湖. The scholar's manor and the peach grove stand beyond the winding
## bridge in d/choyin/bridge3.c and entrance.c.
const Trail := preload("res://presentation/title/breeze/trail.gd")
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const Lilies := preload("res://presentation/title/breeze/lilies.gd")
const PAINTING := preload("res://assets/textures/title/willow_lake.png")
const DUSK := preload("res://presentation/title/breeze/lake_dusk.gdshader")
const WATER := preload("res://presentation/title/breeze/ripples.gdshader")
# A shallow arc leads to the stone landing of 曼雩台 in the painting.
# Only the part between the eye and the landing shows. Every pier,
# plank and lily keeps its place on the same rigid ring.
const SPAN := 2.0
const VARIANTS := 20
const COUNT := VARIANTS * Lilies.SECTORS
const SHORE := 0.88
const LAMP := Vector3(2.55, 2.81, -0.57)
const TURN := TAU / COUNT
const RADIUS := SPAN / TURN
const HEADING := 0.16
const FOOT_X := 0.64
const CENTRE := Vector3(FOOT_X + RADIUS * cos(HEADING), 0, Trail.FOOT_Z - RADIUS * sin(HEADING))
var _ring := Node3D.new()
var _spans: Array[Node3D] = []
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
	for i: int in VARIANTS:
		var span := Node3D.new()
		_spans.append(span)
		_deck(s, span, rng, i)
	var bank := _bank(s, rng)
	s.pool_plain_colours()
	s.flush()
	var dusk := ShaderMaterial.new()
	dusk.shader = DUSK
	for item: Node3D in _spans + [bank]:
		for node: GeometryInstance3D in item.get_children():
			if (node.material_override as BaseMaterial3D).vertex_color_use_as_albedo:
				node.material_override = dusk
	for i: int in COUNT:
		if i >= VARIANTS:
			_spans.append(_spans[i % VARIANTS].duplicate() as Node3D)
		var span := _spans[i]
		span.rotation.y = -i * TURN
		span.position = span.basis.x * -RADIUS
		_ring.add_child(span)
	_ring.add_child(_lilies)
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


func _bank(s: Shapes, rng: RandomNumberGenerator) -> Node3D:
	var bank := Node3D.new()
	bank.rotation.y = -SHORE
	bank.position = CENTRE - RADIUS * bank.basis.x
	bank.set_meta("no_shadow", true)
	add_child(bank)
	floor_material.set_shader_parameter("landing", Vector2(bank.position.x, bank.position.z))
	floor_material.set_shader_parameter("lamp", LAMP)
	# The stairs climb high enough to cover the rails, then the bridge
	# disappears under the platform. No new rail is ever built in sight.
	s.box(bank, Vector3(0, -0.12, -5.3), Vector3(14, 1.82, 10.2), "78605d")
	s.box(bank, Vector3(0, 0.91, -5.3), Vector3(14.2, 0.27, 10.3), "cab299")
	for i: int in 7:
		var at := Vector3(0, 0.15 * i, 2.45 - i * 0.42)
		s.box(bank, at + Vector3.DOWN * 0.45, Vector3(3.51, 1.17, 0.45), "ad9180")
		s.box(bank, at + Vector3.UP * 0.14, Vector3(3.53, 0.05, 0.51), "f5d6af")
	for side: float in [-1.0, 1.0]:
		var pier := Vector3(side * 1.60, 0.11, 2.75)
		s.box(bank, pier, Vector3(0.57, 1.87, 0.59), "aa9387")
		s.box(bank, pier + Vector3.UP * 0.86, Vector3(0.64, 0.23, 0.68), "dfb791")
		s.box(bank, pier + Vector3.UP * 1.12, Vector3(0.41, 0.34, 0.44), "eed2ab")
		s.box(bank, Vector3(side * 1.62, 0.19, 1.1), Vector3(0.48, 1.57, 2.86), "847877")
		s.tilted_box(bank, Vector3(side * 1.62, 1.16, 1.11), Vector3(0.51, 0.48, 3.05), "d8b79c", Vector3(0.24, 0, 0))
		_pillars(s, bank, side)
	# Let the planted shore rise to meet the peach grove in the painting.
	for i: int in 6:
		var height := 0.09 + 0.164 * i
		var shelf := Vector3(0, 1.02 + height * 0.5, -1.46 - i * 1.20)
		s.box(bank, shelf, Vector3(13.8, height, 1.23), "839962")
		var path := shelf + Vector3(-0.47 * i, height * 0.5, 0)
		s.box(bank, path, Vector3(3.42, 0.058, 1.23), "d9b894")
	_grove(s, bank, rng)
	return bank


static func _grove(s: Shapes, bank: Node3D, rng: RandomNumberGenerator) -> void:
	var trees := VoxelTree.new()
	trees.palettes["peach"] = ["b86075", "da8395", "f4aaaf", "f0c1bf"]
	trees.palettes["willow"] = ["61855d", "87a965", "adc979", "e6d687"]
	trees.palettes["willow_strands"] = ["537954", "86a45b", "b4b362"]
	for side: float in [-1.0, 1.0]:
		for i: int in 9:
			var x := side * rng.randf_range(4.69, 6.48)
			var at := Vector3(x, 1.03 + 0.068 * i, -0.3 - i * 1.07)
			trees.build(bank, s, "shrub", i % 2, Transform3D(Basis(Vector3.UP, x), at))
		_rocks(s, bank, trees, rng, side)
	# Positions are in the frame of the stairs, with y giving the scale of each tree.
	for p: Vector3 in [Vector3(-6.37, 1.16, -1.35), Vector3(-6.44, 0.96, -5.36), Vector3(4.33, 1.11, -3.67), Vector3(5.86, 1.21, -8.14)]:
		var matrix := Basis(Vector3.UP, p.x).scaled(Vector3.ONE * p.y)
		trees.build(bank, s, "peach", 1, Transform3D(matrix, Vector3(p.x, 1.32, p.z)))
	var willow := Basis(Vector3.UP, 0.5).scaled(Vector3(1.21, 1.24, 1.21))
	trees.build(bank, s, "willow", 1, Transform3D(willow, Vector3(6.4, 1.03, -1.67)))


static func _rocks(s: Shapes, bank: Node3D, trees: VoxelTree, rng: RandomNumberGenerator, side: float) -> void:
	for j: int in 96:
		var edge := j > 38
		var x := side * (rng.randf_range(6.69, 8.12) if edge else rng.randf_range(2.33, 7.1))
		var z := rng.randf_range(-10.5, 0.0) if edge else rng.randf_range(-0.64, 1.19)
		var size := rng.randf_range(0.56, 1.07)
		var at := Vector3(x, rng.randf_range(-0.23, 0.55), z)
		var tint := "766f63" if j % 2 else "545861"
		s.shard(bank, at, Vector3(size, size * 1.52, size), tint, j, x)
		var crown := at + Vector3.UP * size * 0.76
		s.box(bank, crown, Vector3(size, 0.18, size * 0.86), "94ae68" if j % 2 else "558153")
		for n: int in 3:
			var moss := crown + Vector3(rng.randf_range(-0.48, 0.48), 0.15, rng.randf_range(-0.48, 0.48)) * size
			s.box(bank, moss, Vector3(0.25, rng.randf_range(0.15, 0.49), 0.34), "a2ba65" if n == 1 else "457c47")
		var skirt := at + (Vector3.RIGHT * side if edge else Vector3.BACK) * rng.randf_range(0.41, 1.65)
		s.shard(bank, Vector3(skirt.x, rng.randf_range(-0.75, -0.15), skirt.z), Vector3(0.78, size, 0.77), tint, j, x)
		if j % 8 == 0:
			trees.build(bank, s, "shrub", j % 3, Transform3D(Basis(Vector3.UP, x).scaled(Vector3.ONE * 0.58), crown))


# At the head of the stairs, the scholars pin poems to the vermilion posts.
static func _pillars(s: Shapes, bank: Node3D, side: float) -> void:
	for i: int in 3:
		var foot := Vector3(side * (LAMP.x + i * 1.8), 1.04, LAMP.z)
		s.box(bank, foot + Vector3.UP * 0.15, Vector3(0.48, 0.3, 0.5), "73605d")
		s.box(bank, foot + Vector3.UP * 0.80, Vector3(0.24, 1.31, 0.23), "913527")
		s.box(bank, foot + Vector3(0, 0.87, 0.13), Vector3(0.19, 0.71, 0.04), "fed8ae")
		s.box(bank, foot + Vector3.UP * 1.48, Vector3(0.43, 0.16, 0.44), "654043")
		if i == 0:
			s.box(bank, Vector3(foot.x, LAMP.y, foot.z), Vector3(0.27, 0.42, 0.27), "ffab51:glow")
			s.box(bank, foot + Vector3.UP * 2.03, Vector3(0.49, 0.10, 0.49), "594856")
			s.box(bank, foot + Vector3.UP * 2.12, Vector3(0.29, 0.10, 0.29), "454050")
		if i < 2:
			for y: float in [0.44, 1.32]:
				s.box(bank, foot + Vector3(side * 0.9, y, 0), Vector3(1.84, 0.11, 0.14), "8c3a2d")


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
	# The near cutoff is behind the camera, the far one two spans
	# inside the raised stone terrace, including on very wide displays.
	for i: int in _spans.size():
		var ahead := wrapf(i * TURN - angle, -PI, PI)
		_spans[i].visible = ahead > -0.45 and ahead < SHORE + 2.0 * TURN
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
