extends Node3D

## Plant directly on the green paint of the terrace. The plate is sampled only once,
## at the resting camera. The feet of the grass stay put when the camera moves.
const EYE_HEIGHT := 2.22
const FOV := 42.0
const EYE := Vector3(0.0, EYE_HEIGHT, 0.0)
const FOCAL := 0.5 / tan(deg_to_rad(FOV * 0.5))
const WIND := preload("res://presentation/title/breeze/meadow.gdshader")
const SWARD := preload("res://presentation/voxel/terrain/voxel_sward.gd")
var _wind := ShaderMaterial.new()


static func ground(uv: Vector2) -> Vector3:
	var span := EYE_HEIGHT / (uv.y - 0.5)
	return Vector3((uv.x - 0.5) * span * 16.0 / 9.0, 0.0, -span * FOCAL)


func plant(bed: Image) -> void:
	_wind.shader = WIND
	_wind.set_shader_parameter("eye", EYE)
	_wind.set_shader_parameter("focal_length", FOCAL)
	var rng := RandomNumberGenerator.new()
	rng.seed = 581
	_scatter(bed, rng, _blades(), 4350)
	var plumes := SurfaceTool.new()
	plumes.begin(Mesh.PRIMITIVE_TRIANGLES)
	SWARD.plumes(plumes, ["506623", "889b26", "bbcb39", "ead572"])
	plumes.index()
	_scatter(bed, rng, plumes.commit(), 62)
	_scatter(bed, rng, _flowers(), 83, true)


func sway(seconds: float, gust: float) -> void:
	_wind.set_shader_parameter("seconds", seconds)
	_wind.set_shader_parameter("gust", gust)


## Test either side of the root and just above it. In small cracks near
## the foot of a boulder only let short blades break the silhouette.
static func _green(color: Color) -> bool:
	return color.g > 0.21 and color.g > color.r * 0.96 and color.b < color.g * 0.68


func _scatter(bed: Image, rng: RandomNumberGenerator, mesh: ArrayMesh, count: int, bloom: bool = false) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = mesh
	batch.instance_count = count
	var planted := 0
	var last := Vector2(bed.get_size() - Vector2i.ONE)
	for i: int in count:
		var uv := Vector2(rng.randf_range(-0.01, 1.01), rng.randf_range(0.70, 1.065))
		# Keep the little weeds in the middle of the trail below the walker's feet.
		if uv.y > 0.856 and uv.x > 0.47 and uv.x < 0.64:
			continue
		var pixel := Vector2i(uv.clamp(Vector2.ZERO, Vector2.ONE) * last)
		var shade := bed.get_pixelv(pixel)
		if not _green(shade):
			continue
		var green := 0
		for offset: Vector2 in [Vector2(-0.009, 0.0), Vector2(0.012, 0.0), Vector2(0.011, -0.032)]:
			var sample_at := (uv + offset).clamp(Vector2.ZERO, Vector2.ONE)
			green += int(_green(bed.get_pixelv(Vector2i(sample_at * last))))
		if green == 0 or (bloom and green < 2):
			continue
		var at := ground(uv)
		var growth := smoothstep(0.70, 0.87, uv.y)
		var patch := sin(at.x * 2.3 + at.z) * sin(at.z * 3.4 - at.x)
		var reach := (0.19 + growth * 0.34 + patch * 0.11) * rng.randf_range(0.68, 1.26)
		reach *= 1.18 if bloom else 0.32 + 0.23 * green
		var yaw := rng.randf_range(-0.65, 0.65) if bloom else rng.randf() * TAU
		var basis_at := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * reach)
		batch.set_instance_transform(planted, Transform3D(basis_at, at))
		batch.set_instance_custom_data(planted, Color(shade.g, rng.randf(), float(bloom)))
		planted += 1
	batch.visible_instance_count = planted
	var field := MultiMeshInstance3D.new()
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	field.extra_cull_margin = 0.6
	field.multimesh = batch
	field.material_override = _wind
	add_child(field)


## Tapered blades. Alternate lit faces and darker ones so the tips catch the sun
## without losing the deep green that shows through at the foot of a clump.
static func _blades() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 8:
		var out := Vector3(sin(i * 2.40), 0.0, cos(i * 2.40))
		var edge := out.cross(Vector3.UP) * (0.025 + 0.006 * (i % 3))
		var foot := out * (0.035 + 0.025 * (i % 4))
		var high := 0.31 + 0.034 * ((i * 3) % 8)
		var tip := foot + Vector3.UP * high + out * (0.055 + 0.031 * (i % 4))
		var knee := foot.lerp(tip, 0.53) - out * 0.038
		var middle := Color("9db526" if i % 2 else "768c1a").srgb_to_linear()
		var lit := Color("e8e852" if i % 3 else "bbcf3a").srgb_to_linear()
		_strip(mesh, foot, knee, edge, edge * 0.84, Color("425c23").srgb_to_linear(), middle)
		_strip(mesh, knee, tip, edge * 0.84, edge * 0.03, middle, lit)
	mesh.index()
	return mesh.commit()


## Two slightly cupped daisies, facing up and towards the camera.
static func _flowers() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 2:
		var head := Vector3(-0.06 + i * 0.14, 0.62 - i * 0.10, i * 0.055)
		var edge := Vector3.RIGHT * 0.006
		_strip(mesh, Vector3.ZERO, head, edge, edge, Color("465d21").srgb_to_linear(), Color("b9bc4b").srgb_to_linear())
		var facing := Vector3(-0.2 + i * 0.44, 0.56 + i * 0.39, 0.83).normalized()
		for petal: int in 5:
			var out := facing.cross(Vector3.UP).normalized().rotated(facing, TAU * petal / 5.0 + i)
			var wing := out.cross(facing)
			_strip(mesh, head, head + out * 0.063 + facing * 0.017, wing * 0.009, wing * 0.022, Color("ffe6c8").srgb_to_linear(), Color.WHITE)
		var gold := head + facing * 0.014
		var crosswise := facing.cross(Vector3.UP).normalized() * 0.017
		var axis := crosswise.cross(facing)
		_strip(mesh, gold - axis, gold + axis, crosswise, crosswise, Color("d87715").srgb_to_linear(), Color("ffcb38").srgb_to_linear())
	mesh.index()
	return mesh.commit()


static func _strip(mesh: SurfaceTool, a: Vector3, b: Vector3, lower: Vector3, upper: Vector3, base: Color, top: Color) -> void:
	var corners := [a - lower, a + lower, b + upper, b - upper]
	for index: int in [0, 1, 2, 0, 2, 3]:
		mesh.set_color(base if index < 2 else top)
		mesh.add_vertex(corners[index])
