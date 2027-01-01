class_name TitleScreen
extends CanvasLayer

## The title (DECISIONS「风起雪亭」) alternates between a traveler and close-ups
## from the maps. Each choice cuts to a landscape without breaking stride. Starting a
## journey lifts the lettering off as smoke and lets the traveler pull ahead.
## It only shows things: the shell's state decides, and a start goes ahead at once whatever
## the title is still playing (it plays over the world as it is built, then fades).

signal entered

## Below the shell's dialogs; above them while a journey starts (it covers the busy note).
const LAYER: int = 99
const ENTERING_LAYER: int = 101
const PAPER: Shader = preload("res://presentation/title/shaders/title_paper.gdshader")
const Terrace := preload("res://presentation/title/breeze/terrace.gd")
const LOGO_FROM_SECONDS: float = 0.9
const MENU_UP_SECONDS: float = 1.91
## How long the white holds before the voxel animation comes onto it.
const LOADER_AFTER_SECONDS: float = 0.0
## `write` once the title is written, its line up and its seal stamped.
const LOGO_STANDS: float = 1.0
## Starting a journey: when the ink lifts off as smoke, and when the clouds and the white close in.
const DUST_FROM: float = 0.8
const WHITE_FROM: float = DUST_FROM + 0.95

var definition: TitleScreenDefinition
var terrace: Terrace
var sky: TitleSky
var logo: TitleLogo
var menu_fx: TitleMenuFx
var paper: ColorRect
var _wash: ShaderMaterial
var _motes := Control.new()
var _sparks := PackedVector3Array()
var whiteout: ColorRect
## On the white while a journey is still being set up (the voxel animation every wait shows).
var loader: VoxelLoader
var _shell: ApplicationShellController
var _root: Control
var _intro_tween: Tween
var _glint: Tween
## The chosen option's weather, held until the menu is up.
var _weather_wait: Tween
var _entering: bool = false
var _shown_once: bool = false
var _next_view: int = 0
var _selected: Button
var _selected_scene: StringName = &"trail"
var _preview: Button
var _leave: Tween
## Seconds until the opening brings the menu up (0 once it has).
var _menu_up_in: float = 0.0


func _init() -> void:
	name = "TitleScreen"
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	definition = GameContent.catalog().title_screen()
	if definition == null:
		definition = TitleScreenDefinition.new()
	_root = Control.new()
	_root.name = "Root"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = GameTheme.shared()
	add_child(_root)
	terrace = Terrace.new(definition)
	_root.add_child(terrace)
	sky = TitleSky.new()
	sky.sun = Vector2(definition.sun_percent[0], definition.sun_percent[1]) / 100.0
	_root.add_child(sky)
	paper = ColorRect.new()
	paper.name = "Paper"
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wash = ShaderMaterial.new()
	_wash.shader = PAPER
	paper.material = _wash
	_root.add_child(paper)
	var rng := RandomNumberGenerator.new()
	rng.seed = 37
	for i: int in 84:
		_sparks.append(Vector3(rng.randf(), rng.randf(), rng.randf_range(0.5, 1.55)))
	_motes.name = "Motes"
	_motes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_motes.draw.connect(_draw_motes)
	paper.add_child(_motes)
	logo = TitleLogo.new()
	logo.at = Vector2(definition.logo_percent[0], definition.logo_percent[1]) / 100.0
	logo.width_px = definition.logo_width_px
	_root.add_child(logo)
	sky.set_logo_texture(logo.texture())
	_root.add_child(sky.front())
	menu_fx = TitleMenuFx.new()
	menu_fx.chosen.connect(_on_chosen)
	_root.add_child(menu_fx)
	whiteout = ColorRect.new()
	whiteout.name = "Whiteout"
	whiteout.color = Color(1.0, 0.96, 0.88, 0.0)
	whiteout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	whiteout.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(whiteout)
	loader = VoxelLoader.new()
	loader.modulate.a = 0.0
	_root.add_child(loader)
	loader.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	visible = false


func _ready() -> void:
	var shell: ApplicationShellController = get_parent() as ApplicationShellController
	if shell == null:
		return
	var buttons: Array[Button] = []
	for button_name: String in ["NewGameButton", "ContinueButton", "LoadButton", "RecoveryButton", "MenuSettingsButton", "QuitButton"]:
		var button: Button = shell.get_node_or_null("%" + button_name) as Button
		if button != null:
			buttons.append(button)
	bind(shell, buttons)


## Follows `shell`: dresses its main-menu buttons and shows, enters or hides with its state.
func bind(shell: ApplicationShellController, buttons: Array[Button]) -> void:
	_shell = shell
	for button: Button in buttons:
		menu_fx.decorate(button)
		button.mouse_entered.connect(_preview_disabled.bind(button))
		button.mouse_exited.connect(_leave_preview.bind(button))
	menu_fx.fit_letters()
	_build_logo()
	shell.state_changed.connect(_on_state)


func entering() -> bool:
	return _entering


func _build_logo() -> void:
	var language: String = TranslationServer.get_locale()
	logo.build(definition.logo_for(language), definition.seal_for(language), definition.line_for(language), true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _shell != null and not _entering:
		_build_logo()


func _process(delta: float) -> void:
	_menu_up_in = maxf(0.0, _menu_up_in - delta)
	if not visible:
		return
	sky.set_weight(sky.cover)
	if _entering:
		terrace.departure = minf(3.0, terrace.departure + delta)
	_shell.status_label.modulate.a = menu_fx.menu_alpha
	if not _shell.version_marks.is_empty():
		_shell.version_marks[0].modulate.a = menu_fx.menu_alpha
	if paper.visible:
		_wash.set_shader_parameter("margin", menu_fx.paper_margin)
		var detail := definition.close_ups.get(terrace.scene) as TitleScreenDefinition.CloseUp
		_wash.set_shader_parameter("night", detail != null and detail.frame == "night")
		_wash.set_shader_parameter("age", sky.clock)
		_wash.set_shader_parameter("width_ratio", _root.size.x / maxf(1.0, TitleLogo.title_box(_root.size).x))
		_motes.queue_redraw()


func _draw_motes() -> void:
	for dot: Vector3 in _sparks:
		var x: float = dot.x * paper.size.x + sin(dot.x * 960.0 + sky.clock * 0.31) * 14.0
		var y: float = fposmod(dot.y * paper.size.y - sky.clock * 3.25 * dot.z, maxf(1.0, paper.size.y))
		var alpha: float = smoothstep(0.12, 0.88, sin(sky.clock * 0.79 + dot.y * 540.0)) * 0.58
		_motes.draw_circle(Vector2(x, y), dot.z, Color("ffdda1", alpha))
		_motes.draw_circle(Vector2(x, y), dot.z * 2.4, Color("ffeac1", alpha * 0.17))


func _on_state(state: ApplicationShellState) -> void:
	var mode: int = state.mode()
	if _preview != null and mode != ApplicationShellState.Mode.MAIN_MENU:
		_end_preview(_preview)
	# The moon window keeps the moving landscape, with its own heading and portrait.
	var lettering: bool = mode != ApplicationShellState.Mode.NEW_GAME_SETUP
	paper.visible = lettering
	logo.visible = lettering
	var starting: bool = mode == ApplicationShellState.Mode.STARTING_SESSION and state.operation() in [
		ApplicationShellState.Operation.NEW_GAME, ApplicationShellState.Operation.CONTINUE,
		ApplicationShellState.Operation.LOAD, ApplicationShellState.Operation.RECOVER,
	]
	if starting and visible and not _entering:
		if state.operation() == ApplicationShellState.Operation.NEW_GAME:
			terrace.cut_to(&"trail", _shell.female_button.button_pressed)
		_enter()
		return
	if _entering:
		return
	var wanted: bool = not _shell.session_running() and mode != ApplicationShellState.Mode.PLAYING
	if wanted and not visible:
		_show()
	elif not wanted and visible:
		_hide()


## 云开见镇: the ink stays dark on the paper while the clouds part over the town.
func _show() -> void:
	visible = true
	layer = LAYER
	_reset()
	var quick: bool = _shown_once
	_shown_once = true
	var pace: float = 0.6 if quick else 1.0
	if _intro_tween != null:
		_intro_tween.kill()
	var t := create_tween().set_parallel()
	_intro_tween = t
	t.tween_method(_open_paper, 0.0, 1.0, 1.15 * pace).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(sky, "dawn", 0.9, 1.0 * pace).set_trans(Tween.TRANS_SINE)
	t.tween_property(sky, "glow", 0.44, 1.2 * pace).set_delay(0.6 * pace)
	t.tween_property(sky, "cover", 0.0, 2.2 * pace).set_delay(0.7 * pace).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(sky, "open_r", 2.0, 2.8 * pace).set_delay(0.7 * pace).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_property(sky, "push", 0.6, 3.0 * pace).set_delay(0.7 * pace).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(sky, "residual", 0.65, 1.6 * pace).set_delay(2.0 * pace)
	t.tween_property(sky, "dawn", 0.0, 1.6 * pace).set_delay(1.6 * pace)
	t.tween_property(sky, "rays", 0.81, 1.0 * pace).set_delay(1.1 * pace).set_trans(Tween.TRANS_SINE)
	t.tween_property(sky, "rays", 0.85, 2.0 * pace).set_delay(2.3 * pace)
	t.tween_property(logo, "write", LOGO_STANDS, TitleLogo.ARRIVAL_SECONDS * LOGO_STANDS * pace).set_delay(LOGO_FROM_SECONDS * pace)
	# The menu is usable at once; its letters come up as the clouds part.
	menu_fx.menu_alpha = 0.0
	_menu_up_in = MENU_UP_SECONDS * pace
	t.tween_property(menu_fx, "menu_alpha", 1.0, 0.96 * pace).set_delay(MENU_UP_SECONDS * pace)
	var focused: Control = _root.get_viewport().gui_get_focus_owner()
	if focused is Button and menu_fx.buttons().has(focused):
		_on_chosen(focused as Button)


func _open_paper(amount: float) -> void:
	_wash.set_shader_parameter("opening", amount)


func _hide() -> void:
	visible = false
	sky.set_weight(0.0)
	terrace.visible = false
	_shell.ambience.title_scene = &""
	layer = LAYER
	if _weather_wait != null:
		_weather_wait.kill()
	menu_fx.weather(&"")


func _reset() -> void:
	_selected = null
	_selected_scene = &"trail"
	_preview = null
	_next_view = 0
	terrace.visible = true
	terrace.cut_to(&"trail", false)
	terrace.departure = 0.0
	_shell.ambience.title_scene = &"trail"
	sky.cover = 1.0
	sky.open_r = 0.0
	sky.push = 0.0
	sky.residual = 0.0
	sky.dawn = 0.25
	sky.rays = 0.0
	sky.glow = 0.3
	sky.flare = 0.0
	sky.wisp_close = 0.0
	logo.write = 0.0
	logo.lit = 0.0
	logo.burn = -0.2
	logo.charge = 0.0
	whiteout.color.a = 0.0
	_open_paper(0.0)
	menu_fx.modulate.a = 0.31


## Even on the first run the pointer can see the views behind the grey
## save choices. Never focus, stamp or enable a disabled command.
func _preview_disabled(button: Button) -> void:
	if button.disabled and visible and not _entering and _shell.shell_state().mode() == ApplicationShellState.Mode.MAIN_MENU:
		if _leave != null:
			_leave.kill()
		if _preview == button:
			return
		_preview = button
		_show_scene(_advance_view())


## Cross the small gap between buttons without flashing back to the path.
func _leave_preview(button: Button) -> void:
	if _preview == button:
		_leave = create_tween()
		_leave.tween_interval(0.09)
		_leave.tween_callback(_end_preview.bind(button))


func _end_preview(button: Button) -> void:
	if button != _preview:
		return
	_preview = null
	_show_scene(_selected_scene)


## Both directions take the next view. Restoring focus after a dialog or
## leaving a disabled preview must not consume another entry.
func _advance_view() -> StringName:
	if definition.rotation.is_empty():
		return &"trail"
	var scene := definition.rotation[_next_view]
	_next_view = (_next_view + 1) % definition.rotation.size()
	return scene


func _show_scene(scene: StringName, button: Button = null) -> void:
	terrace.cut_to(scene, false)
	_shell.ambience.title_scene = scene
	var weather := definition.trail_weather if scene == &"trail" else definition.close_ups[scene].weather
	# Wait until the gilding clears before the wind brings the first petals.
	if _weather_wait != null:
		_weather_wait.kill()
	_weather_wait = create_tween()
	_weather_wait.tween_interval(_menu_up_in)
	_weather_wait.tween_callback(menu_fx.weather.bind(weather, button))


func _on_chosen(button: Button) -> void:
	if _entering or not visible:
		return
	_preview = null
	if _selected != button:
		_selected = button
		_selected_scene = &"trail" if button == _shell.new_game_button else _advance_view()
	_show_scene(_selected_scene, button)
	if _glint != null:
		_glint.kill()
	logo.glint = logo.glint_at(-0.1)
	_glint = create_tween()
	_glint.tween_property(logo, "glint", logo.glint_at(1.1), 1.1).set_trans(Tween.TRANS_SINE)


## The ink burns away under a subdued sun. Hold white until the world is ready.
func _enter() -> void:
	_entering = true
	_shell.ambience.title_scene = &""
	layer = ENTERING_LAYER
	if _weather_wait != null:
		_weather_wait.kill()
	menu_fx.weather(&"")
	if _glint != null:
		_glint.kill()
	if _intro_tween != null:
		_intro_tween.kill()
	sky.cover = minf(sky.cover, 0.0)
	logo.write = LOGO_STANDS
	_open_paper(1.0)
	logo.burn = 0.0
	logo.glint = logo.glint_at(-0.1)
	var t := create_tween().set_parallel()
	t.tween_property(logo, "glint", logo.glint_at(1.1), 0.45).set_trans(Tween.TRANS_SINE)
	# The sun held down while the smoke plays (its glow would white it out).
	t.tween_property(sky, "rays", 0.6, 0.5)
	t.tween_property(sky, "glow", 0.56, 0.5)
	t.tween_property(logo, "lit", 1.0, 0.6)
	t.tween_method(_open_paper, 1.0, 0.0, 0.85)
	t.tween_property(logo, "charge", 1.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(menu_fx, "modulate:a", 0.0, 0.4)
	t.tween_property(logo, "burn", 1.15, 1.15 * TitleLogo.LEAVING_SECONDS).set_delay(DUST_FROM)
	t.tween_property(logo, "charge", 0.0, 0.5).set_delay(DUST_FROM + 0.1)
	t.tween_property(sky, "wisp_close", 1.0, 0.0).set_delay(0.45)
	t.tween_property(sky, "cover", 1.0, 0.9).set_delay(WHITE_FROM).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_property(sky, "push", -0.5, 0.9).set_delay(WHITE_FROM).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_property(sky, "flare", 2.6, 0.6).set_delay(WHITE_FROM + 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(whiteout, "color:a", 1.0, 0.3).set_delay(DUST_FROM + 1.15 * TitleLogo.LEAVING_SECONDS + 0.3)
	t.chain().tween_callback(_entered)


func _entered() -> void:
	entered.emit()
	_finish_when_ready()


## Held white until the journey has begun (or failed), then faded away from over the world.
## A hold longer than LOADER_AFTER_SECONDS shows the voxel animation on the white.
func _finish_when_ready() -> void:
	var tree: SceneTree = get_tree()
	var held_from: int = Time.get_ticks_msec()
	var loader_up: bool = false
	while tree != null and _shell != null and _shell.shell_state().mode() == ApplicationShellState.Mode.STARTING_SESSION:
		if not loader_up and Time.get_ticks_msec() - held_from >= int(LOADER_AFTER_SECONDS * 1000.0):
			loader_up = true
			loader.restart()
			create_tween().tween_property(loader, "modulate:a", 1.0, 0.2)
		await tree.process_frame
	var t := create_tween()
	t.tween_property(_root, "modulate:a", 0.0, 0.6)
	await t.finished
	_entering = false
	_root.modulate.a = 1.0
	loader.modulate.a = 0.0
	_hide()
	_on_state(_shell.shell_state())
