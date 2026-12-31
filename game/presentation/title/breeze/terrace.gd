extends TextureRect

## The camera follows the traveler along a continuous 3D track. Far beyond
## the visible stretch of road the hill meets the painted bend below the gate.
const Trail := preload("res://presentation/title/breeze/trail.gd")
const Wayside := preload("res://presentation/title/breeze/wayside.gd")
const Meadow := preload("res://presentation/title/breeze/meadow.gd")
const Traveler := preload("res://presentation/title/breeze/traveler.gd")
const Air := preload("res://presentation/title/breeze/air.gd")
const LAND := preload("res://assets/textures/title/snow_terrace.png")
const LIGHT := preload("res://presentation/title/breeze/sunlight.gdshader")
const EYE := Meadow.EYE
const ASPECT := 16.0 / 9.0
## Camera position in metres and vertical field of view in degrees. Each angle
## keeps the feet in the same band of the frame, even on a wide cropped screen.
const SHOTS: Dictionary[StringName, Vector4] = {
	&"trail": Vector4(0.0, EYE.y, -0.17, 39.0),
	&"low": Vector4(-0.86, 1.53, -1.42, 32.0),
	&"high": Vector4(0.76, 2.76, -0.70, 34.0),
	&"near": Vector4(0.60, 1.55, -2.46, 32.0),
}
const CUT_SECONDS := 0.32

var _view := SubViewport.new()
var _camera := Camera3D.new()
var _hills := ShaderMaterial.new()
var _meadow := Meadow.new()
var trail := Trail.new()
var _hero := Traveler.new()
var _heroine := Traveler.new(true)
var _shot: Vector4 = SHOTS[&"trail"]
var _from := _shot
var _target := _shot
var _elapsed := CUT_SECONDS
var _show_heroine := false
var _posts: Array[Node3D] = []
var _addresses: Array[Vector2] = []
var _air := Air.new()
var _passage := ShaderMaterial.new()
var _crop_height := 1.0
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
	# A running session enables interpolation for the whole tree. Here the
	# camera, feet and scenery already move together on the render frame.
	_view.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_view.msaa_3d = Viewport.MSAA_2X
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_view)
	texture = _view.get_texture()
	_camera.environment = Environment.new()
	_camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_camera.environment.ambient_light_color = Color("fff9f5")
	_camera.environment.ambient_light_energy = 0.78
	_camera.far = 130.0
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
	_meadow.plant()
	_verges()
	_view.add_child(_hero)
	_heroine.visible = false
	_view.add_child(_heroine)
	_view.add_child(_air)
	_air.build(EYE, Vector2(ASPECT, 1.0) / Meadow.FOCAL)
	_process(0.0)


func _ready() -> void:
	resized.connect(_fit)
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var aspect := size.x / maxf(1.0, size.y)
	_crop_height = minf(1.0, ASPECT / maxf(aspect, 0.1))
	_passage.set_shader_parameter("crop", Vector2(minf(1.0, aspect / ASPECT), _crop_height))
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
	# Extend past the frame so the near ground still fills the shot when
	# the camera drops behind the traveler at the end of character creation.
	for row: int in range(-2, 116):
		for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
			var uv := Vector2(lerpf(-0.10, 1.10, corner.x), (row + corner.y) / 100.0)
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


func _verges() -> void:
	_place(&"sign", 7.4, -0.66)
	_place(&"flowers", 7.1, -0.92)
	_place(&"fence", 5.4, 0.64)
	_place(&"fence", 3.46, 0.65)
	_place(&"fence", 18.2, -0.68)
	_place(&"fence", 20.2, -0.68)
	_place(&"sign", 24.5, 1.56)
	_place(&"flowers", 24.1, 1.27)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2901
	for i: int in 32:
		var side := -1.0 if i % 2 == 0 else 1.0
		var bank := side * rng.randf_range(0.68, 4.9)
		var rock := _place(&"flowers" if i % 3 == 0 else &"rocks", i + rng.randf(), bank)
		rock.scale *= rng.randf_range(0.52, 1.28)


func _place(kind: StringName, at: float, bank: float) -> Node3D:
	var post := Wayside.make(kind, _posts.size() + 11)
	_view.add_child(post)
	_posts.append(post)
	_addresses.append(Vector2(at, bank))
	return post


func _pass_verges() -> void:
	for i: int in _posts.size():
		var address := _addresses[i]
		var ahead := trail.offset(address.x)
		var prop := _posts[i]
		prop.visible = ahead > -6.5 and ahead < 11.9
		if not prop.visible:
			continue
		var path := trail.section(ahead)
		var bank := signf(address.y) * path.y + address.y
		var rise := -2.0 * smoothstep(8.3, 11.9, ahead)
		prop.position = Vector3(path.x + bank, rise, Trail.FOOT_Z - ahead)
		prop.rotation.y = trail.heading(ahead)


## Keep the road and gait running. A new focus interrupts the current move
## at the angle actually on screen, even if the last hero hasn't appeared yet.
func frame_traveler(shot: StringName, heroine: bool, immediate: bool = false) -> void:
	var target: Vector4 = SHOTS[shot]
	if not immediate and target == _target and heroine == _show_heroine:
		return
	_from = _shot
	_target = target
	_show_heroine = heroine
	_elapsed = CUT_SECONDS if immediate else 0.0
	if immediate:
		_reframe(0.0)


func _reframe(delta: float) -> void:
	_elapsed = minf(CUT_SECONDS, _elapsed + delta)
	var t := _elapsed / CUT_SECONDS
	_shot = _from.lerp(_target, smoothstep(0.0, 1.0, t))
	# Match the stride at the fastest point of the camera move.
	if t >= 0.5:
		_heroine.visible = _show_heroine
		_hero.visible = not _show_heroine
	_passage.set_shader_parameter("sweep", 1.0 - smoothstep(0.0, 0.42, absf(t - 0.5)))


func _process(delta: float) -> void:
	if not is_visible_in_tree() and delta > 0.0:
		return
	_seconds += delta
	trail.advance(delta, departure)
	trail.bind(_hills)
	_pass_verges()
	var wind := 0.52 + 0.32 * sin(1.43 * _seconds) + 0.16 * sin(2.61 * _seconds)
	_hills.set_shader_parameter("seconds", _seconds)
	_meadow.sway(_seconds, wind, trail)
	_air.drift(_seconds, wind)
	if _elapsed < CUT_SECONDS:
		_reframe(delta)
	var heading := trail.heading(0.0)
	var walker := _heroine if _heroine.visible else _hero
	walker.rotation.y = heading
	walker.position = Vector3(trail.section(0.0).x, 0.0, Trail.FOOT_Z)
	walker.pose(_seconds, wind, trail.distance)
	# Keep the center of interest steady as the camera circles the traveler.
	# Let the traveler pull ahead during departure.
	var lead := smoothstep(0.0, 2.8, departure)
	var pan := 0.32 * sin(trail.progress * Trail.FREQUENCY - 0.7)
	var arc := 0.09 * sin(0.47 * _seconds)
	var lift := 0.052 * sin(0.61 * _seconds)
	# On ultrawide displays back out of the close-up to keep the whole
	# traveler in view (at least 2.45 m vertically at the narrowest FOV).
	var depth := maxf(_shot.z - Trail.FOOT_Z, 4.3 / _crop_height)
	var pitch := atan(0.76 * tan(deg_to_rad(_shot.w * 0.5))) - atan2(_shot.y, depth)
	_camera.position = Vector3(_shot.x + pan + arc - 0.14, _shot.y + lift, Trail.FOOT_Z + depth + 1.15 * lead)
	_camera.rotation = Vector3(pitch, atan2(_shot.x, depth) + heading * 0.027, 0.0)
	_camera.fov = _shot.w + sin(0.27 * _seconds) * 0.39 - lead
