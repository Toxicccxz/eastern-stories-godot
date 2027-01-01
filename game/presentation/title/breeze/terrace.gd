extends TextureRect

## A single viewport for the traveling shots and close-ups from the world.
## Menu focus cuts directly between them without restarting the walk.
const CloseUp := preload("res://presentation/title/breeze/close_up.gd")
const Trail := preload("res://presentation/title/breeze/trail.gd")
const Wayside := preload("res://presentation/title/breeze/wayside.gd")
const Meadow := preload("res://presentation/title/breeze/meadow.gd")
const Traveler := preload("res://presentation/title/breeze/traveler.gd")
const Air := preload("res://presentation/title/breeze/air.gd")
const Hamlet := preload("res://presentation/title/breeze/hamlet.gd")
const Skyline := preload("res://presentation/title/breeze/skyline.gd")
const Valley := preload("res://presentation/title/breeze/valley.gd")
const LIGHT := preload("res://presentation/title/breeze/sunlight.gdshader")
const EYE := Meadow.EYE
const ASPECT := 16.0 / 9.0

var _definition: TitleScreenDefinition
var _day := Node3D.new()
var _close_ups: Dictionary[StringName, CloseUp] = {}
var _outdoor := Environment.new()
var _sun := DirectionalLight3D.new()
var scene: StringName = &"trail"
var _view := SubViewport.new()
var _camera := Camera3D.new()
var _hills := ShaderMaterial.new()
var _meadow := Meadow.new()
var trail := Trail.new()
var _hero := Traveler.new()
var _heroine := Traveler.new(true)
var _posts: Array[Node3D] = []
var _addresses: Array[Vector2] = []
var _air := Air.new()
var _skyline := Skyline.new()
var _valley := Valley.new()
var _passage := ShaderMaterial.new()
var _crop_height := 1.0
var _close_up_scale := 1.0
var _seconds := 0.0
var departure := 0.0


func _init(definition: TitleScreenDefinition) -> void:
	_definition = definition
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
	_camera.environment = _outdoor
	_camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_camera.far = 230.0
	_view.add_child(_camera)
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 14.0
	_sun.shadow_normal_bias = 0.35
	_sun.shadow_bias = 0.025
	_view.add_child(_sun)
	_view.add_child(_day)
	_landscape()
	_day.add_child(_meadow)
	_meadow.plant()
	_verges()
	_view.add_child(_hero)
	_heroine.visible = false
	_view.add_child(_heroine)
	cut_to(&"trail", false)


func _ready() -> void:
	for place: StringName in _definition.close_ups:
		var detail := CloseUp.new()
		detail.hide()
		_view.add_child(detail)
		detail.build(_definition.close_ups[place])
		_close_ups[place] = detail
	visibility_changed.connect(_sync_cast)
	resized.connect(_fit)
	get_viewport().size_changed.connect(_fit)
	_fit()
	_sync_cast()


func _sync_cast() -> void:
	for detail: CloseUp in _close_ups.values():
		detail.process_mode = Node.PROCESS_MODE_INHERIT if is_visible_in_tree() and detail.visible else Node.PROCESS_MODE_DISABLED


func _fit() -> void:
	var aspect := size.x / maxf(1.0, size.y)
	_crop_height = minf(1.0, ASPECT / maxf(aspect, 0.1))
	var crop := Vector2(minf(aspect / ASPECT, 1.0), _crop_height)
	_passage.set_shader_parameter("crop", crop)
	# The paper and the horizontal crop both take space from a narrow
	# window. Leave half the lost width as breathing room at the edges.
	var width := crop.x * lerpf(0.5, 1.0, crop.x)
	_close_up_scale = 1.0 / maxf(0.5, minf(width, crop.y))
	var screen := Vector2(get_tree().root.size)
	var height := clampi(roundi(maxf(screen.y, screen.x / ASPECT)), 360, 1080)
	_view.size = Vector2i(roundi(ASPECT * height), height)


func _landscape() -> void:
	_day.add_child(_skyline)
	_skyline.build()
	_day.add_child(_valley)
	_valley.build()
	var town := Hamlet.new()
	_day.add_child(town)
	town.position = Trail.GATE
	town.build()
	_day.add_child(_air)
	_air.build(town.position + town.banner, town.position + town.chimney)
	var cap := PlaneMesh.new()
	cap.size = Vector2(50.0, 36.0)
	cap.subdivide_width = 124
	cap.subdivide_depth = 95
	var hillside := MeshInstance3D.new()
	hillside.mesh = cap
	hillside.position.z = -18.0
	hillside.custom_aabb = AABB(Vector3(-25, -13, -18), Vector3(50, 14, 36))
	hillside.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hills.shader = LIGHT
	_hills.set_shader_parameter("eye", EYE)
	_hills.set_shader_parameter("focal_length", Meadow.FOCAL)
	hillside.material_override = _hills
	_day.add_child(hillside)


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
	_day.add_child(post)
	_posts.append(post)
	_addresses.append(Vector2(at, bank))
	return post


func _pass_verges() -> void:
	for i: int in _posts.size():
		var address := _addresses[i]
		var ahead := trail.offset(address.x)
		var prop := _posts[i]
		var path := trail.section(ahead)
		var bank := signf(address.y) * path.y + address.y
		prop.position = Trail.ground(path.x + bank, ahead)
		prop.quaternion = (Trail.tangent(prop.position) * Basis(Vector3.UP, trail.heading(ahead))).get_rotation_quaternion()


func cut_to(place: StringName, heroine: bool) -> void:
	scene = place
	_day.visible = place == &"trail"
	_passage.set_shader_parameter("anchor", Vector2(0.43, 0.91) if _day.visible else Vector2(0.22, 0.5))
	_sun.visible = _day.visible
	_heroine.visible = _day.visible and heroine
	_hero.visible = _day.visible and not heroine
	for key: StringName in _close_ups:
		_close_ups[key].visible = key == place
	_sync_cast()
	if not _day.visible:
		_pose()
		return
	_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	_camera.environment = _outdoor
	_light("fff9f5", 0.78, "ffedcb", 2.25, Vector3(0.8, -1.0, 0.38))
	# Focus can arrive after this node's process callback. Present the
	# correct pose, lights and scenery together even on that first frame.
	_pose()


func _light(ambient: String, energy: float, source: String, strength: float, direction: Vector3) -> void:
	_camera.environment.ambient_light_color = Color(ambient)
	_camera.environment.ambient_light_energy = energy
	_sun.light_color = Color(source)
	_sun.light_energy = strength
	_sun.basis = Basis.looking_at(direction)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_seconds += delta
	# A little variation over several strides. The feet and the landscape
	# still cover exactly the same distance, including across a menu cut.
	var pace := 1.0 + 0.04 * sin(0.81 * _seconds) + 0.024 * sin(1.37 * _seconds)
	trail.advance(delta * pace, departure)
	_pose(delta)


func _pose(delta: float = 0.0) -> void:
	if _close_ups.has(scene):
		var detail: CloseUp = _close_ups[scene]
		detail.frame(_camera, _close_up_scale)
		detail.advance(delta, _camera)
		return
	var wind := 0.52 + 0.32 * sin(1.43 * _seconds) + 0.16 * sin(2.61 * _seconds)
	trail.bind(_hills)
	_pass_verges()
	_hills.set_shader_parameter("seconds", _seconds)
	_meadow.sway(_seconds, wind, trail)
	_air.drift(_seconds, wind)
	_skyline.drift(_seconds)
	_valley.drift(_seconds)
	var heading := trail.heading(0.0)
	var look_ahead := trail.heading(2.5) - heading
	var x := trail.section(0.0).x
	var pan := 0.32 * sin(trail.progress * Trail.FREQUENCY - 0.7)
	var walker := _heroine if _heroine.visible else _hero
	walker.position = Trail.ground(x, 0.0)
	var turn := Basis(Vector3.UP, heading)
	walker.basis = Trail.tangent(walker.position) * turn
	walker.pose(_seconds, wind, trail.distance, look_ahead, departure, walker.basis.transposed() * turn)
	var lead := smoothstep(0.0, 2.8, departure)
	var arc := 0.09 * sin(0.47 * _seconds)
	var lift := 0.052 * sin(0.61 * _seconds)
	# Pull back on wide screens to hold the silhouette of the roofs above
	# the hat. Preserve the height of the planted foot after vertical cropping.
	var wide := clampf(1.0 / _crop_height - 1.0, 0.0, 1.0)
	var depth := -0.17 - Trail.FOOT_Z + 3.35 * wide
	var half_span := tan(deg_to_rad(39.0 * 0.5)) * (1.0 + 0.32 * wide)
	var pitch := atan((0.82 - 0.06 * _crop_height) * half_span) - atan2(EYE.y, depth)
	_camera.position = Vector3(pan + arc - 0.14, EYE.y + lift, Trail.FOOT_Z + depth + 1.15 * lead)
	_camera.rotation = Vector3(pitch, heading * 0.027, 0.0)
	_camera.fov = rad_to_deg(2.0 * atan(half_span)) + sin(_seconds * 0.27) * 0.39 - lead
