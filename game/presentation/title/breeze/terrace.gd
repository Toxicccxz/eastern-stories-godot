extends TextureRect

## A camera on the path outside the town. The illustration covers a sloping
## backdrop that meets the walker's ground. Its UVs are the projection from
## the resting camera, so the grass, the walker and their shadows share a floor.
const Meadow := preload("res://presentation/title/breeze/meadow.gd")
const Traveler := preload("res://presentation/title/breeze/traveler.gd")
const Air := preload("res://presentation/title/breeze/air.gd")
const LAND := preload("res://assets/textures/title/snow_terrace.png")
const LIGHT := preload("res://presentation/title/breeze/sunlight.gdshader")
const FOOT := Vector2(0.54, 0.85)
const EYE := Meadow.EYE
const ASPECT := 16.0 / 9.0

var _view := SubViewport.new()
var _camera := Camera3D.new()
var _hills := ShaderMaterial.new()
var _meadow := Meadow.new()
var _walker := Traveler.new()
var _air := Air.new()
var _passage := ShaderMaterial.new()
var _seconds := 0.0
var departure := 0.0


func _init() -> void:
	name = "Terrace"
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	expand_mode = EXPAND_IGNORE_SIZE
	texture_filter = TEXTURE_FILTER_LINEAR
	_passage.shader = preload("res://presentation/title/breeze/passage.gdshader")
	material = _passage
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_2X
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_view)
	texture = _view.get_texture()
	_camera.environment = Environment.new()
	_camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_camera.environment.ambient_light_color = Color("fff9f5")
	_camera.environment.ambient_light_energy = 0.78
	_camera.far = 130.0
	_camera.fov = 40.5
	_view.add_child(_camera)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffedcb")
	sun.light_energy = 2.25
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 14.0
	sun.shadow_normal_bias = 0.35
	sun.shadow_bias = 0.025
	sun.basis = Basis.looking_at(Vector3(0.8, -1.0, 0.38))
	_view.add_child(sun)
	_landscape()
	_view.add_child(_meadow)
	var paint := LAND.get_image()
	if paint != null:
		if paint.is_compressed():
			paint.decompress()
		_meadow.plant(paint)
	_view.add_child(_walker)
	_view.add_child(_air)
	_air.build(EYE, Vector2(ASPECT, 1.0) / Meadow.FOCAL)
	_process(0.0)


func _ready() -> void:
	resized.connect(_fit)
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var aspect := size.x / maxf(1.0, size.y)
	_passage.set_shader_parameter("crop", Vector2(minf(1.0, aspect / ASPECT), minf(1.0, ASPECT / maxf(aspect, 0.1))))
	var screen := Vector2(get_tree().root.size)
	var height := clampi(roundi(maxf(screen.y, screen.x / ASPECT)), 360, 1080)
	_view.size = Vector2i(roundi(ASPECT * height), height)


static func _on_hill(uv: Vector2) -> Vector3:
	if uv.y >= 0.64:
		return Meadow.ground(uv)
	var depth := lerpf(68.0, -Meadow.ground(Vector2(0.5, 0.64)).z, smoothstep(0.28, 0.64, uv.y))
	var span := depth / Meadow.FOCAL
	return EYE + Vector3((uv.x - 0.5) * ASPECT * span, (0.5 - uv.y) * span, -depth)


func _landscape() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in 100:
		for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
			var uv := Vector2(corner.x, (row + corner.y) / 100.0)
			surface.set_normal(Vector3.UP)
			surface.add_vertex(_on_hill(uv))
	var hillside := MeshInstance3D.new()
	hillside.mesh = surface.commit()
	hillside.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hills.shader = LIGHT
	_hills.set_shader_parameter("hills", LAND)
	_hills.set_shader_parameter("eye", EYE)
	_hills.set_shader_parameter("focal_length", Meadow.FOCAL)
	hillside.material_override = _hills
	_view.add_child(hillside)


func _process(delta: float) -> void:
	if not is_visible_in_tree() and delta > 0.0:
		return
	_seconds += delta
	var wind := 0.52 + 0.32 * sin(1.43 * _seconds) + 0.16 * sin(2.61 * _seconds)
	_hills.set_shader_parameter("seconds", _seconds)
	_meadow.sway(_seconds, wind)
	_air.drift(_seconds, wind)
	var stride := maxf(departure - 0.18, 0.0) * 1.24
	var turn := -0.88 * smoothstep(0.0, 0.37, departure)
	_walker.rotation.y = turn
	_walker.position = Meadow.ground(FOOT) + Vector3.FORWARD.rotated(Vector3.UP, turn) * stride
	_walker.pose(_seconds, wind, stride)
	var pan := sin(_seconds * 0.31)
	var push := smoothstep(0.0, 4.2, _seconds)
	_camera.position = EYE + Vector3(-0.105 + pan * 0.084 + 0.18 * stride,
			0.06 * (1.0 - push) + 0.014 * sin(_seconds * 0.59), -0.29 * push - stride * 0.64)
	_camera.fov = 39.6 + sin(0.27 * _seconds) * 0.24 - 1.1 * stride
