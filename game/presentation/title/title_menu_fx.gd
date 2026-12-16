class_name TitleMenuFx
extends Control

## A seal and an underline follow the shell's own focused button. Only the ink
## slides in: the hit targets and directional navigation stay still.

signal chosen(button: Button)

const SWASH: Shader = preload("res://presentation/title/shaders/title_swash.gdshader")
const SPLASH: Shader = preload("res://presentation/title/shaders/title_splash.gdshader")
## The meta a decorated button carries: no arrow beside it (the stroke shows the choice).
const NO_ARROW: StringName = &"no_focus_arrow"

## The menu's letters and strokes appear as the clouds part (0 → 1).
var menu_alpha: float = 1.0
var paper_margin: float = 0.30
var _buttons: Array[Button] = []
var _widest: float = 0.0
var _seals: Dictionary[Button, Control] = {}
var _faces: Dictionary[Button, Label] = {}
var _swashes: Dictionary[Button, ShaderMaterial] = {}
## Reversing direction partway through a stroke or slide resumes from its current position.
var _strokes: Dictionary[Button, Tween] = {}
var _slides: Dictionary[Button, Tween] = {}
var _offsets: Dictionary[Button, float] = {}
var _weather: Dictionary[StringName, CPUParticles2D] = {}
var _spurt: CPUParticles2D
var _splash: ColorRect
var _splash_mat: ShaderMaterial


func _init() -> void:
	name = "TitleMenuFx"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for kind: StringName in TitleScreenDefinition.WEATHERS:
		var emitter: CPUParticles2D = _emitter(kind)
		_weather[kind] = emitter
		add_child(emitter)
	_spurt = CPUParticles2D.new()
	_spurt.name = "Spurt"
	_spurt.one_shot = true
	_spurt.explosiveness = 0.85
	_spurt.amount = 26
	_spurt.lifetime = 2.2
	_spurt.emitting = false
	_spurt.local_coords = false
	_spurt.direction = Vector2(1, -0.15)
	_spurt.spread = 28
	_spurt.initial_velocity_min = 90
	_spurt.initial_velocity_max = 230
	_spurt.damping_min = 40
	_spurt.damping_max = 80
	_spurt.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_spurt.emission_rect_extents = Vector2(90, 14)
	_spurt.color_ramp = _fade_ramp()
	add_child(_spurt)
	_splash_mat = ShaderMaterial.new()
	_splash_mat.shader = SPLASH
	_splash = ColorRect.new()
	_splash.name = "Splash"
	_splash.material = _splash_mat
	_splash.size = Vector2(340, 340)
	_splash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splash.visible = false
	add_child(_splash)


## The decorations ignore the mouse, including during the entrance.
func decorate(button: Button) -> void:
	if _buttons.has(button):
		return
	_buttons.append(button)
	button.theme_type_variation = &"TitleMenuItem"
	button.set_meta(NO_ARROW, true)
	var swash := ColorRect.new()
	swash.name = "Swash"
	swash.show_behind_parent = true
	swash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = SWASH
	mat.set_shader_parameter("ink", Color("b6371b"))
	mat.set_shader_parameter("seed", float(_buttons.size()) * 7.3)
	swash.material = mat
	button.add_child(swash)
	_swashes[button] = mat
	var face := Label.new()
	face.name = "Letters"
	face.text = button.text
	face.theme_type_variation = &"TitleMenuLetters"
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	button.add_child(face)
	_faces[button] = face
	var seal := Control.new()
	seal.name = "Seal"
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(seal)
	seal.draw.connect(_draw_seal.bind(seal))
	_seals[button] = seal
	_offsets[button] = 0.0
	button.focus_entered.connect(_on_chosen.bind(button))
	button.pressed.connect(press.bind(button))
	button.focus_exited.connect(_on_left.bind(button))
	button.mouse_entered.connect(func() -> void:
		if not button.disabled and button.is_visible_in_tree():
			button.grab_focus())


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		fit_letters.call_deferred()


## Use natural spacing for longer strings across the entire column. Resetting
## the labels also clears the previous language's width from the underline.
func fit_letters() -> void:
	var spaced: Font = get_theme_font("font", &"TitleMenuLetters")
	var font: Font = spaced
	for button: Button in _buttons:
		if spaced.get_string_size(button.tr(button.text), HORIZONTAL_ALIGNMENT_LEFT, -1, GameTheme.PIXEL_SIZE).x > 300:
			font = GameTheme.text_font()
			break
	_widest = 0.0
	for label: Label in _faces.values():
		label.add_theme_font_override("font", font)
		label.reset_size()
		_widest = maxf(_widest, label.size.x)


func buttons() -> Array[Button]:
	return _buttons


## The weather that drifts over the screen ("" stops it); a spurt of it from `button`.
func weather(kind: StringName, button: Button = null) -> void:
	for name: StringName in _weather:
		_weather[name].emitting = name == kind
	if button == null or not _weather.has(kind):
		return
	var model: CPUParticles2D = _weather[kind]
	_spurt.texture = model.texture
	_spurt.gravity = model.gravity * 0.6
	_spurt.angular_velocity_min = model.angular_velocity_min
	_spurt.angular_velocity_max = model.angular_velocity_max
	_spurt.angle_max = model.angle_max
	_spurt.scale_amount_min = model.scale_amount_min
	_spurt.scale_amount_max = model.scale_amount_max * 1.2
	_spurt.position = button.get_global_rect().get_center() - global_position
	_spurt.restart()


## Ink splashes at the pressed button and its letters recoil.
func press(button: Button) -> void:
	_splash.visible = true
	_splash.position = button.get_global_rect().get_center() - global_position - _splash.size / 2.0
	var t := create_tween()
	t.tween_method(func(v: float) -> void: _splash_mat.set_shader_parameter("t", v), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void: _splash.visible = false)
	if _swashes.has(button):
		var mat: ShaderMaterial = _swashes[button]
		create_tween().tween_method(func(v: float) -> void: mat.set_shader_parameter("flash", v), 0.8, 0.0, 0.45)
	if _faces.has(button) and button.has_focus():
		_slide(button, 0.6)
		_slides[button].tween_method(_set_offset.bind(button), 0.6, 1.0, 0.18)


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or _buttons.is_empty() or not _buttons[0].is_visible_in_tree():
		return
	# Pick one pixel step for the whole column, including rows that are disabled.
	var first: Button = _buttons[0]
	var unit: float = 0.5 if first.size.y < 48.0 or _widest + 70.0 > first.size.x else 1.0
	var right: float = first.global_position.x + (70.0 + _widest) * unit * first.get_global_transform().get_scale().x
	paper_margin = maxf(0.30, right / maxf(1.0, TitleLogo.title_box(size).x) + 0.09)
	for i: int in _buttons.size():
		var button: Button = _buttons[i]
		if not button.is_visible_in_tree():
			continue
		var face: Label = _faces[button]
		var seal: Control = _seals[button]
		var stroke: ColorRect = button.get_node("Swash") as ColorRect
		var progress: float = smoothstep(i * 0.09, 0.55 + i * 0.09, menu_alpha)
		button.modulate.a = progress
		var mid: float = roundf(button.size.y / 2.0)
		var x: float = roundf((52.0 + 18.0 * _offsets[button] - 30.0 * (1.0 - progress)) * unit)
		face.scale = Vector2.ONE * unit
		face.position = Vector2(x, mid - roundf(face.size.y * unit * 0.5))
		var color := Color("9c2b1c") if button.has_focus() else Color("183936")
		if button.disabled:
			color = Color("897555")
		if face.get_theme_color("font_color") != color:
			face.add_theme_color_override("font_color", color)
		seal.position = Vector2(x - 42.0 * unit, mid)
		seal.scale = Vector2.ONE * unit
		seal.modulate.a = smoothstep(0.05, 0.58, stroke_reveal(button)) if not button.disabled else 0.0
		stroke.position = Vector2(36.0 * unit, mid + minf(28.0 * unit, mid - 7.0 * unit))
		stroke.size = Vector2((face.size.x + 92.0) * unit, 8.0 * unit)
		stroke.modulate.a = smoothstep(0.5, 1.0, progress) if not button.disabled else 0.0


func _on_chosen(button: Button) -> void:
	_sweep(button, 1.0, 0.36, Tween.TRANS_CUBIC)
	_slide(button, 1.0)
	chosen.emit(button)


func _on_left(button: Button) -> void:
	_sweep(button, 0.0, 0.18, Tween.TRANS_LINEAR)
	_slide(button, 0.0)


## How far `button`'s stroke is drawn out (0 none, 1 whole).
func stroke_reveal(button: Button) -> float:
	var reveal: Variant = _swashes[button].get_shader_parameter("reveal")
	return 0.0 if reveal == null else float(reveal)


## The stroke sweeps in (1) or out (0) from where it stands.
func _sweep(button: Button, to: float, seconds: float, trans: Tween.TransitionType) -> void:
	var mat: ShaderMaterial = _swashes[button]
	var t: Tween = _restart(_strokes, button)
	t.tween_method(func(v: float) -> void: mat.set_shader_parameter("reveal", v), stroke_reveal(button), to, seconds).set_trans(trans).set_ease(Tween.EASE_OUT)


func _slide(button: Button, target: float) -> void:
	var t: Tween = _restart(_slides, button)
	t.tween_method(_set_offset.bind(button), _offsets[button], target, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _set_offset(value: float, button: Button) -> void:
	_offsets[button] = value


## A new tween in `running`'s slot for `button`; the one there stops where it is.
func _restart(running: Dictionary[Button, Tween], button: Button) -> Tween:
	var old: Tween = running.get(button)
	if old != null:
		old.kill()
	var t := create_tween()
	running[button] = t
	return t


static func _draw_seal(seal: Control) -> void:
	var points := PackedVector2Array()
	for i: int in 60:
		var angle: float = TAU * i / 60.0
		var radius: float = 15.4 + 0.8 * sin(angle * 7.0) + sin(angle * 4.0)
		var point := Vector2.from_angle(angle) * radius
		points.append(point)
		if i < 50:
			seal.draw_line(point * 1.35, point.rotated(0.12) * 1.34, Color("ad3421b0"), 2.2)
	seal.draw_colored_polygon(points, Color("aa3221"))
	seal.draw_colored_polygon(PackedVector2Array([Vector2(0, -6.5), Vector2(6.5, 0), Vector2(0, 6.5), Vector2(-6.5, 0)]), Color("ffefc8"))
	seal.draw_circle(Vector2(-18, 12), 2.6, Color("aa3221df"))
	seal.draw_circle(Vector2(14, -22), 1.7, Color("aa32219c"))


func _emitter(kind: StringName) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = "Weather_%s" % kind
	p.texture = _shape(kind)
	p.amount = 110 if kind == &"dust" else 70
	p.emitting = false
	p.local_coords = false
	p.color_ramp = _fade_ramp()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	# Weather comes from the top, the bottom (mist rises) or the left (wind-blown dust).
	match kind:
		&"snow":
			_motion(p, 9.0, Vector2(0.3, 1), 20, Vector2(6, 22), 20, 50, 0, 0, 0.5, 1.4)
		&"petal":
			_motion(p, 9.0, Vector2(1, 0.4), 25, Vector2(10, 14), 30, 70, 120, 360, 0.8, 1.5)
		&"mote":
			_motion(p, 8.0, Vector2(0.4, -1), 40, Vector2(4, -6), 8, 26, 0, 0, 0.5, 1.6)
		&"needle":
			_motion(p, 8.0, Vector2(0.6, 1), 30, Vector2(14, 26), 25, 60, 200, 360, 0.9, 1.5)
		&"dust":
			_motion(p, 5.0, Vector2(1, -0.1), 12, Vector2(30, 4), 120, 260, 0, 0, 0.6, 1.8)
	if kind == &"mote":
		p.position = Vector2(700, 760)
		p.emission_rect_extents = Vector2(700, 20)
	elif kind == &"dust":
		p.position = Vector2(-20, 420)
		p.emission_rect_extents = Vector2(20, 320)
	else:
		p.position = Vector2(560, -20)
		p.emission_rect_extents = Vector2(760, 20)
	return p


static func _motion(p: CPUParticles2D, lifetime: float, direction: Vector2, spread: float, gravity: Vector2, speed_min: float, speed_max: float, spin: float, angle: float, scale_min: float, scale_max: float) -> void:
	p.lifetime = lifetime
	p.direction = direction
	p.spread = spread
	p.gravity = gravity
	p.initial_velocity_min = speed_min
	p.initial_velocity_max = speed_max
	p.angular_velocity_min = -spin
	p.angular_velocity_max = spin
	p.angle_max = angle
	p.scale_amount_min = scale_min
	p.scale_amount_max = scale_max


static func _fade_ramp() -> Gradient:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.12, 0.8, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	return fade


static func _shape(kind: StringName) -> ImageTexture:
	match kind:
		&"snow":
			return TitleSand._soft_dot(10, Color(1, 1, 1))
		&"mote":
			return TitleSand._soft_dot(14, Color(0.8, 0.95, 1.0))
		&"dust":
			return TitleSand._soft_dot(6, Color(0.95, 0.8, 0.55))
	var image := Image.create_empty(12, 12, false, Image.FORMAT_RGBA8)
	for y: int in 12:
		for x: int in 12:
			var p := Vector2(x + 0.5 - 6.0, y + 0.5 - 6.0)
			if kind == &"petal":
				var on: float = 1.0 - Vector2(p.x / 5.5, p.y / 3.2).length()
				image.set_pixel(x, y, Color(Color("f4b6c2").lerp(Color("fff0f2"), clampf(on, 0, 1)), clampf(on * 3.0, 0, 1)))
			else:
				var line: float = (1.0 - absf(p.x - p.y * 0.25) / 0.9) if absf(p.y) < 5.5 else 0.0
				image.set_pixel(x, y, Color(Color("4f5e33"), clampf(line, 0, 1)))
	return ImageTexture.create_from_image(image)
