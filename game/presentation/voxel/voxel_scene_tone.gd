class_name VoxelSceneTone
extends CanvasLayer

## The air and paper sit below the HUD. Clear rooms and the atlas have no sheet.
const FULL := preload("res://presentation/voxel/shaders/ink_wash.gdshader")
const LIGHT := preload("res://presentation/voxel/shaders/ink_wash_low.gdshader")

var _paint := ShaderMaterial.new()
var _finish: VoxelMapFinish
var _interior: bool
var _haze: float


func _init(finish: VoxelMapFinish, interior: bool, haze: float) -> void:
	hide()
	layer = -1
	_finish = finish
	_interior = interior
	_haze = haze
	var sheet := ColorRect.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.material = _paint


func sync(light: VoxelLighting, camera: Camera3D, stage: float) -> void:
	var shader: Shader = FULL if light.halo else LIGHT
	if _paint.shader != shader:
		_paint.shader = shader
		_finish.apply(_paint)
		_paint.set_shader_parameter("haze_scale", _haze)
		_paint.set_shader_parameter("ink_strength", _finish.ink_strength)
	_paint.set_shader_parameter("night", light.amount)
	_paint.set_shader_parameter("dawn", light.weights["dawn"])
	var air := (0.44 if _interior else 1.0) * (1.0 - 0.38 * light.cloud)
	_paint.set_shader_parameter("air_scale", air * lerpf(0.9, 1.0, light.amount))
	# Do not let a fleck turn into a black spot in a close-up battle shot.
	_paint.set_shader_parameter("grain_weight", 1.0 - stage)
	if not _finish.has_local_style() or not camera.is_inside_tree():
		return
	# Orthographic rays are parallel. Project three corners to the floor once,
	# including during camera rotation. Both districts can be in shot together.
	var size := camera.get_viewport().get_visible_rect().size
	var origin := _ground(camera, Vector2.ZERO)
	_paint.set_shader_parameter("ground_origin", origin)
	_paint.set_shader_parameter("ground_x", _ground(camera, Vector2(size.x, 0.0)) - origin)
	_paint.set_shader_parameter("ground_y", _ground(camera, Vector2(0.0, size.y)) - origin)


static func _ground(camera: Camera3D, at: Vector2) -> Vector2:
	var ray := camera.project_ray_normal(at)
	var point := camera.project_ray_origin(at)
	if not is_zero_approx(ray.y):
		point -= ray * (point.y / ray.y)
	return Vector2(point.x, point.z)
