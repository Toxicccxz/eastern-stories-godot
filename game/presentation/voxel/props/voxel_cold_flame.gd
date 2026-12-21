extends MultiMeshInstance3D

## Stone altar. A few tongues of black fire rise against a low violet rim.
## Their silhouette changes slowly as the dark centre shifts under the tips.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const TONGUES := 9
const STEPS := 15
const CINDERS := 9
var _air: VoxelAmbience


static func build(s: Shapes, root: Node3D, look: Dictionary, w: float, d: float, air: VoxelAmbience) -> void:
	var stones: Array = look.get("colors", ["322e38", "23212c", "15121c", "494351"])
	var rim := String(look.get("censer", "79634a"))
	var plinth := Node3D.new()
	root.add_child(plinth)
	plinth.scale = Vector3(w / 3.0, 1, d / 3.0)
	_blocks(s, plinth, stones, rim)
	if look.get("cold", false):
		_scorch(s, plinth)
		return
	var tongues := new()
	tongues.name = "ColdFlame"
	plinth.add_child(tongues)
	tongues.position.y = 1.387
	tongues._kindle(air, Color(String(look.get("flame", "160d24"))), Color(String(look.get("tip", "9c74c3"))))
	var light := OmniLight3D.new()
	plinth.add_child(light)
	light.position = Vector3(0, 2.022, 0)
	light.light_color = Color(String(look.get("glow", "9670d2")))
	light.omni_range = float(look.get("range", 5.7))
	var energy := float(look.get("energy", 1.4))
	light.set_meta("day_energy", energy)
	light.set_meta("night_energy", energy * 1.13)
	light.set_meta("flicker", 0.067)


static func _blocks(s: Shapes, body: Node3D, stones: Array, metal: String) -> void:
	# Four courses with recessed stonework and a worn cap.
	s.box(body, Vector3(0, 0.137, 0), Vector3(2.93, 0.283, 2.93), stones[2])
	s.box(body, Vector3(0, 0.335, 0), Vector3(2.88, 0.122, 2.88), stones[3])
	s.box(body, Vector3(0, 0.442, 0), Vector3(2.68, 0.101, 2.68), stones[0])
	s.box(body, Vector3(0, 0.732, 0), Vector3(2.361, 0.511, 2.361), stones[2])
	s.box(body, Vector3(0, 1.01, 0), Vector3(2.61, 0.103, 2.61), stones[0])
	s.box(body, Vector3(0, 1.111, 0), Vector3(2.764, 0.107, 2.764), stones[1])
	s.box(body, Vector3(0, 1.206, 0), Vector3(2.65, 0.089, 2.65), stones[3])
	s.box(body, Vector3(0, 1.261, 0), Vector3(2.54, 0.043, 2.54), stones[0])
	s.box(body, Vector3(0, 1.314, 0), Vector3(1.512, 0.089, 1.512), stones[2])
	s.box(body, Vector3(0, 1.365, 0), Vector3(1.62, 0.051, 1.62), metal)
	s.box(body, Vector3(0, 1.394, 0), Vector3(1.53, 0.022, 1.53), "191324")
	var before := s.frame
	var rng := Shapes.spot_rng(body.get_parent_node_3d().position, 98)
	for face: int in 4:
		s.frame = before.rotated_local(Vector3.UP, face * PI * 0.5)
		for i: int in 5:
			s.box(body, Vector3((i - 2) * 0.587, 0.139, 1.461), Vector3(0.559, 0.249, 0.074), stones[(i + face) % 2])
		for i: int in 7:
			var inset := Vector3((i - 3) * 0.313, 0.72, 1.208)
			s.box(body, inset, Vector3(0.226, 0.418, 0.117), stones[1])
			s.box(body, inset + Vector3.BACK * 0.06, Vector3(0.21, 0.176, 0.073), stones[0])
			if i % 2 == 1:
				s.box(body, inset + Vector3.BACK * 0.093, Vector3(0.088, 0.09, 0.04), metal)
		for i: int in 3:
			var p := Vector3(1.068 - i * 0.072, 1.283, 1.082)
			s.box(body, p, Vector3(0.046, 0.021, 0.362 - i * 0.092), metal)
			s.box(body, Vector3(p.z, p.y, p.x), Vector3(0.347 - i * 0.092, 0.021, 0.046), metal)
		# Small bones caught in the gaps, flush with the edge of the base.
		for i: int in 4:
			var p := Vector3(rng.randi_range(-2, 1) * 0.587 + 0.294, 0.031 + i * 0.027, 1.49)
			var axis := Vector3(0, 0, rng.randf_range(-0.43, 0.43))
			s.tilted_box(body, p, Vector3(0.157, 0.036, 0.052), "ac9d88", axis)
			s.box(body, p + Vector3.RIGHT.rotated(Vector3.BACK, axis.z) * 0.07, Vector3(0.05, 0.068, 0.059), "d0c3ae")
	s.frame = before


## A burned ring in the grey ash after the fire dies.
static func _scorch(s: Shapes, body: Node3D) -> void:
	s.box(body, Vector3(0, 1.41, 0), Vector3(1.51, 0.02, 1.51), "605556")
	for x: int in range(-8, 9):
		for z: int in range(-8, 9):
			var radius := x*x + z*z
			var grain := Shapes.place_seed(x, z, 369)
			if absi(radius - 36) < 10 + grain % 9:
				s.box(body, Vector3(x * 0.088, 1.42, z * 0.088), Vector3(0.088, 0.03, 0.088), "130e15" if grain % 3 else "271c21")
			elif grain % 7 == 0:
				s.box(body, Vector3(x * 0.088, 1.426, z * 0.088), Vector3(0.058, 0.023, 0.056), "8c8176")


func _kindle(air: VoxelAmbience, dark: Color, tip: Color) -> void:
	_air = air
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = BoxMesh.new()
	multimesh.use_colors = true
	multimesh.instance_count = TONGUES * STEPS + CINDERS
	for i: int in TONGUES:
		for j: int in STEPS:
			var lift := smoothstep(7.0, 15.0, j)
			var edge := 0.26 + 0.118 * sin(2.94 * i) + 0.23 * (1.0 - smoothstep(0.0, 4.0, j)) if i > 0 else 0.0
			multimesh.set_instance_color(i * STEPS + j, dark.lerp(tip, lerpf(edge, 0.84, lift)).srgb_to_linear())
	for i: int in CINDERS:
		multimesh.set_instance_color(TONGUES * STEPS + i, tip.srgb_to_linear())
	set_process(air != null)
	_pose(0.0)


func _process(_delta: float) -> void:
	if is_visible_in_tree() and is_instance_valid(_air):
		_pose(_air.clock)


func _pose(t: float) -> void:
	for i: int in TONGUES:
		var angle := i * TAU / (TONGUES - 1)
		var radial := Vector3(cos(angle), 0, sin(angle))
		var phase := t * (2.65 + 0.22 * sin(i)) + i * 5.69
		var height := (1.61 if i == 0 else 0.953 + 0.282 * cos(i * 3.41)) + 0.123 * sin(phase)
		var width := 0.728 if i == 0 else 0.432
		for j: int in STEPS:
			var lift := float(j) / STEPS
			var radius := 0.0 if i == 0 else 0.401 + 0.105 * sin(lift * PI * 1.4)
			var p := Vector3.UP * (j + 0.53) * height / STEPS + radial * radius
			p += radial * (0.124 * lift * sin(phase - lift * 6.1))
			p.x += 0.275 * lift * sin(t * 2.01 - lift * 5.9)
			p.z += 0.117 * lift * cos(t * 2.24 - lift * 7.45)
			var span := width * (1.0 - 0.906 * smoothstep(0.0, 1.0, lift))
			multimesh.set_instance_transform(i * STEPS + j, Transform3D(Basis.from_scale(Vector3(span, height / STEPS * 1.16, span)), p))
	for i: int in CINDERS:
		var age := fposmod(t * (0.49 + 0.12 * sin(i)) + i * 0.38, 1.0)
		var a := i * 2.4 + age * 0.84
		var speck := Vector3(cos(a) * 0.58, age * 1.74, sin(a) * 0.58)
		var size := 0.012 + 0.032 * sin(age * PI)
		multimesh.set_instance_transform(TONGUES * STEPS + i, Transform3D(Basis.from_scale(Vector3.ONE * size), speck))
