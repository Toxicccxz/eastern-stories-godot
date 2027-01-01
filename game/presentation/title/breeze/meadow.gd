extends Node3D

## Clumps use road-relative coordinates. The shader wraps their roots behind
## the camera, then brings them back into sight over the far bank.
const Trail := preload("res://presentation/title/breeze/trail.gd")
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


func plant() -> void:
	_wind.shader = WIND
	_wind.set_shader_parameter("eye", EYE)
	_wind.set_shader_parameter("focal_length", FOCAL)
	var rng := RandomNumberGenerator.new()
	rng.seed = 581
	_scatter(rng, _blades(), 15400)
	var plumes := SurfaceTool.new()
	plumes.begin(Mesh.PRIMITIVE_TRIANGLES)
	SWARD.plumes(plumes, ["506623", "889b26", "bbcb39", "ead572"])
	plumes.index()
	_scatter(rng, plumes.commit(), 192)
	_scatter(rng, _flowers(), 380, true)


func sway(seconds: float, gust: float, trail: Trail) -> void:
	trail.bind(_wind)
	_wind.set_shader_parameter("seconds", seconds)
	_wind.set_shader_parameter("gust", gust)


func _scatter(rng: RandomNumberGenerator, mesh: ArrayMesh, count: int, bloom: bool = false) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = mesh
	batch.instance_count = count
	for i: int in count:
		var side := 1.0 if i % 2 else -1.0
		var bank := rng.randf_range(-0.14, 5.8 if bloom else 12.0)
		var along := rng.randf_range(0.0, Trail.LENGTH)
		var patch := sin(bank * 1.9 + along) * sin(1.54 * along - bank)
		var reach := (0.65 + patch * 0.24) * rng.randf_range(0.63, 1.25)
		reach *= lerpf(0.34, 1.0, smoothstep(-0.14, 0.45, bank))
		var yaw := rng.randf_range(-0.65, 0.65) if bloom else rng.randf() * TAU
		var basis_at := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * reach)
		var at := Vector3(side * (bank + 1.0), 0, along)
		batch.set_instance_transform(i, Transform3D(basis_at, at))
		batch.set_instance_custom_data(i, Color(0.76 + 0.11 * patch, rng.randf(), float(bloom)))
	var field := MultiMeshInstance3D.new()
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	field.custom_aabb = AABB(Vector3(-24, -1, -22), Vector3(48, 4, 25))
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
