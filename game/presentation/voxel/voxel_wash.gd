class_name VoxelWash
extends CanvasLayer

## 暖旧淡彩. Between the 3D world and the first 2D canvas. Keep this out of the world
## itself: the atlas photographs that world in a viewport of its own.
const FULL := preload("res://presentation/voxel/shaders/ink_wash.gdshader")
const LIGHT := preload("res://presentation/voxel/shaders/ink_wash_low.gdshader")
const DAY_FOG: float = 0.90

var _paint := ShaderMaterial.new()
var _night: float = -1.0
var _outdoor: bool
var _air_day: Color
var _air_night: Color
var _veil: Vector2
var _chroma: Vector2

func build(profile: Dictionary, indoor: bool) -> void:
	hide()
	layer = -1
	_outdoor = not indoor
	if _outdoor:
		_air_day = Color(profile["air"][0])
		_air_night = Color(profile["air"][1])
		_veil = Vector2(profile["veil"][0], profile["veil"][1])
		_chroma = Vector2(profile["chroma"][0], profile["chroma"][1])
	set_quality(GraphicsQuality.night_halo())
	var sheet := ColorRect.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.material = _paint
	add_child(sheet)

func set_quality(halo: bool) -> void:
	var shader: Shader = FULL if halo else LIGHT
	if _paint.shader == shader:
		return
	_paint.shader = shader
	_paint.set_shader_parameter("outdoor", _outdoor)
	var current := _night
	_night = -1.0
	set_night(maxf(current, 0.0))

## Follow the sky's existing interpolation, including a held hour and local lighting.
func set_night(value: float) -> void:
	if is_equal_approx(_night, value):
		return
	_night = value
	_paint.set_shader_parameter("night", value)
	if _outdoor:
		var air := _air_day.lerp(_air_night, value)
		_paint.set_shader_parameter("air", Vector3(air.r, air.g, air.b))
		_paint.set_shader_parameter("veil", lerpf(_veil.x, _veil.y, value))
		_paint.set_shader_parameter("chroma", lerpf(_chroma.x, _chroma.y, value))
		_paint.set_shader_parameter("paper_fog", lerpf(DAY_FOG, 1.0, value))
