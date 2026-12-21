extends MultiMeshInstance3D

## Open iron furnace with a bed of five pills. Each strike heats the
## nearest pill first. The tablet items on the ground belong to the map.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const PILLS := [Vector3(-0.41, 0, -0.36), Vector3(0.31, 0, -0.4), Vector3.ZERO, Vector3(0.47, 0, 0.28), Vector3(-0.3, 0, 0.38)]

var _air: VoxelAmbience
var _struck := PackedFloat32Array()
var _red: Color
var _cold := Color("261913").srgb_to_linear()


static func build(s: Shapes, root: Node3D, air: VoxelAmbience, look: Dictionary, width: float) -> void:
	var body := Node3D.new()
	root.add_child(body)
	body.scale = Vector3(width / 3.0, float(look["height"]) / 2.6, width / 3.0)
	var metal: Array = look["colors"]
	var lit := bool(look["lit"])
	_vessel(s, body, metal, lit)
	_mouth(s, body, look, air)
	var bed := new()
	bed.name = "Pills"
	body.add_child(bed)
	bed.position.y = 1.974
	bed._fill(air if lit else null, Color(look["flame"]))


## Four lion feet, corner ribs, pierced handles, brass wire inlaid in the iron.
static func _vessel(s: Shapes, body: Node3D, metal: Array, lit: bool) -> void:
	var shell: String = metal[0]
	var patina: String = metal[1]
	var dark: String = metal[2]
	var brass: String = metal[3]
	var foot := s.frame
	s.box(body, Vector3(0, 0.06, 0), Vector3(2.82, 0.132, 2.82), "302c31")
	s.box(body, Vector3(0, 0.44, 0), Vector3(1.79, 0.28, 1.79), dark)
	s.box(body, Vector3(0, 0.59, 0), Vector3(2.00, 0.131, 2.00), brass)
	s.box(body, Vector3(0, 1.11, 0), Vector3(2.08, 0.94, 2.08), shell)
	s.box(body, Vector3(0, 1.56, 0), Vector3(2.18, 0.12, 2.18), patina)
	s.box(body, Vector3(0, 1.68, 0), Vector3(2.26, 0.14, 2.26), dark)
	s.box(body, Vector3(0, 1.80, 0), Vector3(2.42, 0.12, 2.42), brass)
	s.box(body, Vector3(0, 1.87, 0), Vector3(2.19, 0.062, 2.19), "241d22")
	for side: int in 4:
		s.frame = foot.rotated_local(Vector3.UP, side * PI / 2)
		s.box(body, Vector3(0.89, 0.39, 0.89), Vector3(0.25, 0.41, 0.25), shell)
		s.box(body, Vector3(0.98, 0.223, 0.98), Vector3(0.37, 0.19, 0.37), patina)
		for i: int in 3:
			s.box(body, Vector3(0.855 + i * 0.123, 0.19, 1.185), Vector3(0.108, 0.131, 0.135), brass)
		s.box(body, Vector3(1, 1.095, 1), Vector3(0.201, 0.941, 0.201), patina)
		s.box(body, Vector3(1, 1.24, 1), Vector3(0.25, 0.13, 0.25), brass)
		s.box(body, Vector3(0, 1.934, 1), Vector3(1.831, 0.153, 0.226), patina)
		s.box(body, Vector3(-0.95, 1.952, 0.95), Vector3(0.316, 0.19, 0.321), shell)
		s.box(body, Vector3(-0.95, 2.083, 0.95), Vector3(0.144, 0.096, 0.145), brass)
		for i: int in 7:
			s.box(body, Vector3((i - 3) * 0.28, 1.677, 1.138), Vector3(0.131, 0.085, 0.061), brass)
		if side == 0:
			continue
		s.box(body, Vector3(0, 1.1, 1.04), Vector3(1.42, 0.667, 0.063), dark)
		for i: int in 5:
			var x := (i - 2) * 0.249
			s.box(body, Vector3(x, 1.1, 1.07), Vector3(0.09, 0.39, 0.023), "ad3314:glow" if lit else "16191b")
			for sign_y: int in [-1, 1]:
				s.box(body, Vector3(x, 1.1 + sign_y * 0.269, 1.076), Vector3(0.16, 0.053, 0.052), brass)
		if side == 2:
			continue
		for sign_x: int in [-1, 1]:
			s.box(body, Vector3(0.42 * sign_x, 2.18, 1.035), Vector3(0.15, 0.57, 0.163), shell)
			s.box(body, Vector3(0.42 * sign_x, 2.2, 1.035), Vector3(0.189, 0.085, 0.196), brass)
			s.box(body, Vector3(0.51 * sign_x, 2.522, 1.035), Vector3(0.221, 0.172, 0.235), brass)
		s.box(body, Vector3(0, 2.447, 1.035), Vector3(1.012, 0.143, 0.21), patina)
	s.frame = foot
	var rng := Shapes.spot_rng(body.get_parent_node_3d().position, 453)
	for i: int in 34:
		var at := Vector3(rng.randf_range(-0.814, 0.814), 1.902, rng.randf_range(-0.814, 0.814))
		s.box(body, at, Vector3(0.178, 0.023, 0.106), "8e3825:glow" if lit and i % 3 == 0 else "523a31")


## The iron doors fold against the cheeks. Pine resin, root fibres and
## flakes of yam on a projecting scoop dry out when the fire goes out.
static func _mouth(s: Shapes, body: Node3D, look: Dictionary, air: VoxelAmbience) -> void:
	var lit := bool(look["lit"])
	var metal: Array = look["colors"]
	s.box(body, Vector3(0, 1.059, 1.035), Vector3(1.08, 0.816, 0.054), "181215")
	s.box(body, Vector3(0, 1.464, 1.066), Vector3(1.29, 0.083, 0.124), metal[3])
	for side: int in [-1, 1]:
		s.box(body, Vector3(side * 0.52, 1.063, 1.132), Vector3(0.087, 0.801, 0.142), metal[3])
		var door := Vector3(0.74 * side, 1.06, 1.255)
		var turn := Vector3(0, -side * 0.63, 0)
		s.tilted_box(body, door, Vector3(0.5, 0.72, 0.08), metal[1], turn)
		for band: int in [-1, 1]:
			s.tilted_box(body, door + Vector3.UP * band * 0.25, Vector3(0.511, 0.051, 0.107), metal[3], turn)
	s.box(body, Vector3(0, 0.648, 1.237), Vector3(1.108, 0.071, 0.513), metal[2])
	s.box(body, Vector3(0, 0.679, 1.468), Vector3(1.106, 0.091, 0.048), metal[3])
	var resin: Array = ["ae7543", "d7ae79", "a88b53", "784524"] if lit else ["716253", "948579", "867057", "665450"]
	for i: int in 18:
		var at := Vector3((i % 6 - 2.5) * 0.154, 0.717 + (i % 4) * 0.016, 1.163 + floori(i / 6.0) * 0.114)
		s.tilted_box(body, at, Vector3(0.156, 0.074, 0.094), resin[i % 4], Vector3(0, sin(i) * 0.5, i * 0.11))
	if not lit:
		return
	var fire := String(look["flame"])
	for i: int in 4:
		var flame := Node3D.new()
		flame.position = Vector3((i - 1.5) * 0.203, 0.761, 1.123)
		body.add_child(flame)
		var h := 0.213 + (i % 3) * 0.072
		s.box(flame, Vector3(0, h * 0.5, 0), Vector3(0.197, h, 0.105), fire + ":glow")
		s.box(flame, Vector3(0, h, 0), Vector3(0.093, 0.112, 0.068), fire + ":glow")
		s.box(flame, Vector3(0, h * 0.33, 0.061), Vector3(0.092, h * 0.67, 0.048), String(look["flame_tip"]) + ":glow")
		if air != null:
			air.flame(flame)
	var lamp := OmniLight3D.new()
	body.add_child(lamp)
	lamp.position = Vector3(0, 1.021, 1.61)
	lamp.light_color = Color(fire).lightened(0.13)
	lamp.omni_range = float(look["range"])
	lamp.set_meta("day_energy", 1.86)
	lamp.set_meta("night_energy", 2.14)
	lamp.set_meta("flicker", 0.15)


func _fill(air: VoxelAmbience, tint: Color) -> void:
	_air = air
	_red = tint.srgb_to_linear()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.emission_enabled = true
	material.emission = Color.WHITE
	material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	material.emission_energy_multiplier = 0.68
	material_override = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = BoxMesh.new()
	multimesh.instance_count = PILLS.size()
	for i: int in PILLS.size():
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.165), PILLS[i]))
		_struck.append(-0.9 - i * 0.96 if air != null else -INF)
	set_process(air != null)
	_heat(0)


func _process(_delta: float) -> void:
	if not is_instance_valid(_air) or not is_visible_in_tree():
		return
	for storm: Dictionary in _air._bolts:
		var bolt := storm["bolt"] as Node3D
		if not bolt.visible:
			continue
		var at := to_local(bolt.global_position)
		at.y = 0.0
		var closest := 0.29
		var hit := -1
		for i: int in PILLS.size():
			var gap := at.distance_squared_to(PILLS[i])
			if gap < closest:
				closest = gap
				hit = i
		if hit >= 0:
			_struck[hit] = _air.clock
	_heat(_air.clock)


func _heat(now: float) -> void:
	for i: int in PILLS.size():
		var elapsed := now - _struck[i]
		var hot := smoothstep(0.0, 0.69, elapsed) * (1.0 - smoothstep(1.53, 5.0, elapsed))
		multimesh.set_instance_color(i, _cold.lerp(_red, hot))
