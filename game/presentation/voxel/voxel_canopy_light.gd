extends MeshInstance3D

## Slanting light through gaps in a canopy. Each opening [x, y, radius, strength]
## is a patch of light on the ground in map pixels. The shaft above follows the sun.
const LIMIT := 12
var _shade := ShaderMaterial.new()
var _rays := ShaderMaterial.new()


func build(settings: Dictionary, wash: bool = false) -> void:
	name = "CanopyLight"
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	mesh = quad
	extra_cull_margin = 16384.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shade.shader = preload("res://presentation/voxel/shaders/canopy_shade.gdshader")
	_rays.shader = preload("res://presentation/voxel/shaders/canopy_rays.gdshader")
	_shade.render_priority = VoxelBackdrop.OVER_BACKDROP - 5
	_rays.render_priority = _shade.render_priority + 1
	# In a clearing already shaded by sunbreaks, add only the shafts.
	if settings.has("cover"):
		_shade.set_shader_parameter("shade", Color(String(settings["shade"])))
		_shade.set_shader_parameter("cover", float(settings["cover"]))
		_shade.next_pass = _rays
		material_override = _shade
	else:
		material_override = _rays
	var openings := PackedVector4Array()
	for gap: Array in settings["openings"]:
		openings.append(Vector4(gap[0], gap[1], gap[2], 0.0) / VoxelMapGeometry.UNIT + Vector4(0, 0, 0, gap[3]))
	var count: int = openings.size()
	assert(count <= LIMIT)
	openings.resize(LIMIT)
	for layer: ShaderMaterial in [_shade, _rays]:
		layer.set_shader_parameter("wash", wash)
		layer.set_shader_parameter("count", count)
		layer.set_shader_parameter("openings", openings)
		layer.set_shader_parameter("height", float(settings.get("height", 10.0)))
	_rays.set_shader_parameter("mist", Color(String(settings["mist"])))
	_rays.set_shader_parameter("haze", float(settings["haze"]))


func update_light(light: VoxelLighting, wind: VoxelWind, staged: bool) -> void:
	visible = not staged and GraphicsQuality.level != GraphicsQuality.Value.LOW
	if not visible:
		return
	var sunward := light.sun.basis.z
	var slope := Vector2(sunward.x, sunward.z) / maxf(0.42, sunward.y)
	for layer: ShaderMaterial in [_shade, _rays]:
		layer.set_shader_parameter("slope", slope)
		layer.set_shader_parameter("clock", wind.clock)
		layer.set_shader_parameter("night", light.amount)
		layer.set_shader_parameter("cloud", light.cloud)
	_rays.set_shader_parameter("gold", light.sun.light_color)
