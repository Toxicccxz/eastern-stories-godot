extends Node3D

## Distant details in the same perspective as the hillside. Attachment points
## are in the illustration, before the camera starts to move.
const BANNER := preload("res://presentation/title/breeze/pennant.gdshader")
const POLE := Vector2(0.784, 0.348)
const CHIMNEY := Vector2(0.847, 0.329)
const FLOCK: Array[Vector2] = [Vector2.ZERO, Vector2(-0.031, 0.019), Vector2(-0.054, 0.012), Vector2(-0.09, 0.033)]
var _wind := ShaderMaterial.new()
var _wings := ImmediateMesh.new()
var _span: Vector2
var _eye: Vector3
var _mist := ShaderMaterial.new()


func build(eye: Vector3, span: Vector2) -> void:
	_eye = eye
	_span = span
	# Sit just in front of the painted town. The pole anchors the left edge.
	var cloth := PlaneMesh.new()
	cloth.orientation = PlaneMesh.FACE_Z
	cloth.size = Vector2(2.12, 1.64)
	cloth.subdivide_width = 22
	cloth.subdivide_depth = 7
	_wind.shader = BANNER
	var flag := _add(cloth, _wind)
	flag.position = _point(POLE, 46.0) + Vector3.RIGHT * cloth.size.x * 0.5
	var smoke := QuadMesh.new()
	smoke.size = Vector2(5.8, 4.5)
	_mist.shader = preload("res://presentation/title/breeze/smoke.gdshader")
	var plume := _add(smoke, _mist)
	plume.position = _point(CHIMNEY, 45.0) + Vector3(1.74, 2.22, 0.0)
	var feather := StandardMaterial3D.new()
	feather.cull_mode = BaseMaterial3D.CULL_DISABLED
	feather.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	feather.albedo_color = Color("324256")
	_add(_wings, feather)


func _add(shape: Mesh, surface: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = shape
	item.material_override = surface
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(item)
	return item


func _point(uv: Vector2, depth: float) -> Vector3:
	return _eye + depth * Vector3((uv.x - 0.5) * _span.x, (0.5 - uv.y) * _span.y, -1.0)


func drift(seconds: float, gust: float) -> void:
	for cloth: ShaderMaterial in [_wind, _mist]:
		cloth.set_shader_parameter("seconds", seconds)
		cloth.set_shader_parameter("gust", gust)
	# Each bird alternates short beats with a longer glide.
	var x := fposmod(0.69 + 0.031 * seconds, 1.42) - 0.07
	_wings.clear_surfaces()
	if x > 1.13 or x < 0.0:
		return
	_wings.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in FLOCK.size():
		var t := seconds + i * 0.57
		var at := Vector2(x, 0.143 + 0.026 * sin(t * 0.59)) + FLOCK[i]
		var body := _point(at, 51.0 + i * 3.0)
		var beat := smoothstep(-0.2, 0.78, sin(t * 1.62)) * sin(t * 11.2)
		var bank := sin(t * 1.1) * 0.44
		for side: float in [-1.0, 1.0]:
			var arm := Vector3(0.84 * side, 0.23 + beat * 0.72 + side * bank, 0.28 * side)
			var elbow := body + 0.27 * arm + Vector3(0.022, 0.065, 0)
			var tip := body + 0.53 * arm - Vector3(0.0, 0.046, 0)
			var tail := body - Vector3(0.078, 0.085, 0)
			for point: Vector3 in [tail, body + Vector3.RIGHT * 0.098, elbow, body, elbow, tip]:
				_wings.surface_add_vertex(point)
	_wings.surface_end()
