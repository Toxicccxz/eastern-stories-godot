extends Node3D

## Sunlit banks of cloud above the title hills. Each bank is a single relief
## of overlapping billows. Only the whole bank moves, recycling beyond the view.
const HALF_SKY := 216.0
var _banks: Array[MultiMeshInstance3D] = []
var _origins := PackedFloat32Array()
var _cube := ArrayMesh.new()
var _light := StandardMaterial3D.new()


func build() -> void:
	_light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_light.vertex_color_use_as_albedo = true
	_sky()
	# A touch of blue under each ledge gives the clouds depth as they pass.
	var faces := BoxMesh.new().get_mesh_arrays()
	var tint := PackedColorArray()
	for normal: Vector3 in faces[Mesh.ARRAY_NORMAL]:
		tint.append(Color(0.87, 0.91, 0.99) if normal.y < 0.0 or normal.x > 0.0 else Color.WHITE)
	faces[Mesh.ARRAY_COLOR] = tint
	_cube.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, faces)
	var rng := RandomNumberGenerator.new()
	rng.seed = 461
	for at: Vector3 in [
			Vector3(-129, 26, -157), Vector3(-64, 29, -172), Vector3(0, 26, -161),
			Vector3(62, 23, -154), Vector3(123, 31, -168), Vector3(184, 25, -164)]:
		var size := 1.0 if at.x == 0.0 else rng.randf_range(0.51, 0.78)
		_cloud(rng, at, Vector3(1.09, 0.89, 0.42) * size)
	# Higher, wind-sheared streaks travel more slowly in the distance.
	for at: Vector3 in [
			Vector3(-131, 48, -192), Vector3(-40, 49, -185),
			Vector3(54, 49, -191), Vector3(145, 54, -184)]:
		var wisp: Dictionary[Vector2i, float] = {}
		_billow(wisp, Vector2i(1, 2), Vector2i(12, 3), 4.0)
		_billow(wisp, Vector2i(4, 5), Vector2i(6, 5), 6.0)
		_billow(wisp, Vector2i(11, 4), Vector2i(5, 2), 4.0)
		_billow(wisp, Vector2i(-12, 1), Vector2i(7, 2), 3.0)
		_billow(wisp, Vector2i(-21, 0), Vector2i(3, 1), 2.0)
		_bank(at, Vector3(0.66, 0.42, 0.23), wisp)


func _sky() -> void:
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var heights: Array[float] = [100.0, 77.0, 43.0, 24.0, 5.0, -110.0]
	var hues: Array[String] = ["1261c0", "2684e3", "66bcf8", "acddfb", "fff2d2", "ffe6c7"]
	for i: int in heights.size():
		sheet.set_color(Color(hues[i]).srgb_to_linear())
		sheet.add_vertex(Vector3(-222.0, heights[i], -209.0))
		sheet.add_vertex(Vector3(222.0, heights[i], -209.0))
	var sky := MeshInstance3D.new()
	sky.mesh = sheet.commit()
	sky.material_override = _light
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)


func _cloud(rng: RandomNumberGenerator, at: Vector3, unit: Vector3) -> void:
	var face: Dictionary[Vector2i, float] = {}
	var peak := 4 if at.x == 0.0 else rng.randi_range(-12, 9)
	_billow(face, Vector2i(peak, 17), Vector2i(10, 12), 8.0)
	_billow(face, Vector2i(peak - 4, 25), Vector2i(5, 6), 9.0)
	_billow(face, Vector2i(peak + 4, 23), Vector2i(6, 5), 8.0)
	# A tall sunlit tower with a train of uneven billows on either side.
	for i: int in range(-6, 7):
		var x := i * 5 + rng.randi_range(-1, 1)
		var height := clampi(13 - floori(absi(x - peak) / 2.8) + rng.randi_range(-3, 1), 2, 11)
		_billow(face, Vector2i(x, height), Vector2i(rng.randi_range(6, 9), height + 1), 9.0)
		# Smaller puffs break up the contours in front of the high crowns.
		for j: int in 3:
			var top := height * 2 + 3
			var y := rng.randi_range(1, top)
			var radius := rng.randi_range(3, 6)
			var centre := Vector2i(x + rng.randi_range(-3, 3), y)
			_billow(face, centre, Vector2i(radius + 1, mini(radius, y + 2)), 12.0 + j * 2.5)
	_bank(at, unit, face)


func _bank(at: Vector3, unit: Vector3, face: Dictionary[Vector2i, float]) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = _cube
	batch.instance_count = face.size()
	var index := 0
	for p: Vector2i in face:
		var reach := face[p]
		var offset := Vector3(p.x, p.y, reach * 0.5) * unit
		# Let the fronts lap slightly so subpixel gaps cannot open on a pan.
		var size := unit * Vector3(1.01, 1.01, reach)
		batch.set_instance_transform(index, Transform3D(Basis.from_scale(size), offset))
		# The broad upper-left contours catch the light. Lower lobes sit
		# under the crown and pick up a cool reflection from the sky.
		var lee: float = face.get(p + Vector2i(-2, 2), 0.0)
		var sun := smoothstep(-2.2, 2.8, reach - lee)
		var height := smoothstep(-3.0, 18.0, p.y)
		var cool := Color("a4c9f2").lerp(Color("d5e4fa"), height)
		var warm := Color("eaf7ff").lerp(Color("fffbea"), height)
		var haze := 0.76 * (1.0 - smoothstep(-2.0, 8.0, p.y))
		var tone := cool.lerp(warm, sun).lerp(Color("7dc6fb"), haze)
		batch.set_instance_color(index, tone.srgb_to_linear())
		index += 1
	var bank := MultiMeshInstance3D.new()
	bank.multimesh = batch
	bank.material_override = _light
	bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bank.position = at
	add_child(bank)
	_banks.append(bank)
	_origins.append(at.x)


static func _billow(face: Dictionary[Vector2i, float], centre: Vector2i, radii: Vector2i, depth: float) -> void:
	for x: int in range(-radii.x, radii.x + 1):
		for y: int in range(-radii.y, radii.y + 1):
			var distance := (Vector2(x, y) / Vector2(radii)).length_squared()
			if distance < 1.0:
				var p := centre + Vector2i(x, y)
				face[p] = maxf(face.get(p, 0.0), depth * sqrt(1.0 - distance))


func drift(seconds: float) -> void:
	for i: int in _banks.size():
		var speed := 0.76 if _banks[i].position.z > -180.0 else 0.42
		_banks[i].position.x = wrapf(_origins[i] + speed * seconds, -HALF_SKY, HALF_SKY)
