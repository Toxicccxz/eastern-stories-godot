class_name MapPage
extends Control

const Desk := preload("res://ui/common/desk_art.gd")

## The menu's 地图 page (现代基线 B; DECISIONS「总图」): the 沙盘, voxel land under drifting cloud,
## every place reached standing on it as its own miniature (AtlasPictures), the roads walked
## worn into the land, a stub fading out towards a 「？」, and a card beside it with what the
## chosen place holds. A line on the card sets 指路: the world's marker walks the player there,
## and the road there lights up here. What the player knows comes from MapAtlas.
##
## Each place is a button: direction keys and the D-pad walk between them, the view follows,
## confirm goes to the card, left or back (B, Esc) comes back. Mouse: drag to move, wheel to
## zoom. A pad (owner 2026-11-22: stepping place to place alone was clumsy): the left stick
## moves the view freely and the place nearest its middle (the reticle) is chosen, the triggers
## zoom, X goes back to where the player stands, Y is 全图 / 近看; the keys = - H F the same.
##
## Opened at a 车马行's cart (DECISIONS「车马行」) the page offers its rides: a cart stands by each
## place one goes to, the card names the fare and the time on the road and has 坐车去这里, the road
## there lights up, and once the player has said yes the cart rolls along it before the ride.

## The zoom the page opens at, and from which the chosen place's pins show.
const CLOSE_ZOOM: float = 0.62
const PIN_ZOOM: float = 0.4
const MAX_ZOOM: float = 1.2
const CARD_WIDTH: float = 290.0
const MOVE_SECONDS: float = 0.22
## The left stick: how far the view moves a second at full tilt (screen pixels), the tilt it
## ignores, and how near the view's middle a place is chosen (screen pixels).
const PAN_SPEED: float = 720.0
const STICK_DEADZONE: float = 0.24
const PICK_RADIUS: float = 64.0
## The triggers (or = and -) held: the zoom doubles in this many seconds.
const ZOOM_DOUBLING_SECONDS: float = 0.7
const PIN_COLOURS: Dictionary[StringName, Color] = {
	MapAtlas.TARGET: Color("c8351f"), MapAtlas.MASTER: Color("c98a2e"), MapAtlas.SHOP: Color("8f5f39"), MapAtlas.BANK: Color("b8862e"),
	MapAtlas.HOCKSHOP: Color("8a6a9a"), MapAtlas.BOUNTY: Color("b0432e"), MapAtlas.ERRAND: Color("3f6a9a"),
	MapAtlas.CORPSE: Color("4a4038"), MapAtlas.FOLLOWER: Color("8a4a5a"),
}
const GROUND: Color = Color("6c8294")
const CLOUD_DRIFT: float = 70.0
const CLOUD_SECONDS: float = 240.0
## The light that runs along the way: how many, how far apart, how fast, on the 沙盘.
const GLOWS: int = 5
const GLOW_GAP: float = 260.0
const GLOW_SPEED: float = 170.0
const GLOW_SIZE: float = 86.0
## A step of the way longer than this crosses from one road to the next: the light jumps it.
const GLOW_JUMP: float = 120.0
const WAY_COLOUR: Color = Color(1.0, 0.72, 0.34, 0.85)
## The 车马行's cart (cart.png, baked like the arrow): its height on the 沙盘 while it rolls, and
## beside a place a ride goes to.
const CART_SIZE: float = 64.0
const CART_MARK_SIZE: float = 30.0
const MINI_LIGHT: Color = Color(1.2, 1.16, 1.1)
const GRADE: String = """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(l), c, 1.1);
	c = (c - 0.5) * 1.12 + 0.56;
	COLOR = vec4(c, 1.0);
}
"""

## Asks the menu to refit after the card changed its rows.
var rows_changed: Callable
var sand: Control
var stage: Node2D
var overlay: Control
var card: PanelContainer
var rows: VBoxContainer
var status: Label
var zoom_button: Button
## The places shown, by map ID.
var cell_buttons: Dictionary[StringName, Button] = {}
## The card's lines that set 指路.
var row_buttons: Array[Button] = []
var arrow: TextureRect
var _pictures: AtlasPictures
var _pins: Array[Control] = []
var _state: CharacterState
var _here_map: StringName
var _here_zone: StringName
var _selected: StringName
var _marks: Array[MapAtlas.Mark] = []
var _zoom: float = CLOSE_ZOOM
## A trigger held to run or glide zooms only after a release and a fresh press.
var _held_from_run: bool = false
var _held_from_glide: bool = false
var _centre: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _move: Tween
## The stage sprites by map ID.
var _sprites: Dictionary[StringName, Sprite2D] = {}
var _land: Sprite2D
var _relief: Node2D
var _road_layer: Node2D
var _shade: Sprite2D
var _mist: Sprite2D
var _mini_layer: Node2D
var _clouds: Sprite2D
var _clock: float = 0.0
## The way to the goal on the 沙盘, and the lights running along it.
var _way_layer: Node2D
var _way: PackedVector2Array
var _way_length: float = 0.0
var _glows: Array[Sprite2D] = []
## The rides offered from the 车马行 the menu was opened at, by the place each goes to; what
## takes the one picked (it answers why not, "" when it goes on). Not callable: no cart here.
var _rides: Dictionary[StringName, CoachLines.Ride] = {}
var _choose_ride: Callable
## The carts standing by the places a ride goes to, and the one rolling along the road.
var _cart_marks: Array[TextureRect] = []
## Native (DECISIONS「尸体和走散的同伴」): the player's corpses with things in them and the followers
## apart (WorldLeftBehind.marks()), set before fill(): a pin by each place's name on the 沙盘, and a
## row and a pin in its card.
var left_behind: Array[MapAtlas.Mark] = []
## The follower apart the arrow points to (WorldLeftBehind.follower_goal()), set before fill().
var follower_goal: MapAtlas.Goal
## The player as who asks the way (WorldMapActs.walker()), set before fill(): the road that lights
## up is the one the marker in the world leads along.
var walker: WorldRoute.Walker
var _left_marks: Array[Label] = []
var _cart: Sprite2D
var _riding: Tween
## The view's middle while a pad steers the 沙盘; the pad's hints at its foot.
var reticle: Control
var hints: InputHintRow
## A place chosen by the stick (the view stays where the stick left it).
var _picking: bool = false
## Where the stick's tilt is read (tests give their own).
var tilt_source: Callable = MapPage.stick
## The place the player stands in (its button: the map they are on folds into it).
var _home: StringName = &""


func _init() -> void:
	name = "MapPage"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(0, 320)
	sand = Control.new()
	sand.name = "Sand"
	sand.clip_contents = true
	sand.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sand.mouse_filter = Control.MOUSE_FILTER_STOP
	sand.gui_input.connect(_sand_input)
	sand.resized.connect(_apply_view)
	add_child(sand)
	var ground := ColorRect.new()
	ground.name = "Ground"
	ground.color = GROUND
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sand.add_child(ground)
	stage = Node2D.new()
	stage.name = "Stage"
	stage.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sand.add_child(stage)
	_land = _stage_sprite("Land")
	_road_layer = _stage_layer("Roads")
	_relief = _stage_layer("Relief")
	_way_layer = _stage_layer("Way")
	_shade = _stage_sprite("CloudShade")
	_mist = _stage_sprite("Mist")
	_mini_layer = _stage_layer("Miniatures")
	_clouds = _stage_sprite("Clouds")
	_clouds.modulate = Color(1.3, 1.22, 1.14)
	_shade.modulate = Color(0.08, 0.08, 0.2)
	sand.add_child(_haze(Color("ffc088", 0.24), Color("ffc088", 0.0), Vector2(0.0, 0.05), Vector2(0.6, 0.65), false))
	sand.add_child(_haze(Color("1c1a30", 0.0), Color("1c1a30", 0.44), Vector2(0.5, 0.5), Vector2(1.1, 0.5), true))
	var grade := ColorRect.new()
	grade.name = "Grade"
	grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = GRADE
	var material := ShaderMaterial.new()
	material.shader = shader
	grade.material = material
	sand.add_child(grade)
	overlay = Control.new()
	overlay.name = "Overlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sand.add_child(overlay)
	arrow = TextureRect.new()
	arrow.name = "Arrow"
	arrow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.size = Vector2(26, 42)
	arrow.hide()
	overlay.add_child(arrow)
	reticle = Control.new()
	reticle.name = "Reticle"
	reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reticle.size = Vector2(30, 30)
	reticle.draw.connect(_draw_reticle)
	reticle.hide()
	overlay.add_child(reticle)
	hints = InputHintRow.new()
	hints.name = "MapHints"
	hints.draw.connect(_draw_hint_band)
	sand.add_child(hints)
	_show_hints()
	_build_card()


func _stage_sprite(node_name: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = node_name
	sprite.centered = false
	stage.add_child(sprite)
	return sprite


func _stage_layer(node_name: String) -> Node2D:
	var layer := Node2D.new()
	layer.name = node_name
	stage.add_child(layer)
	return layer


func _haze(from_colour: Color, to_colour: Color, from: Vector2, to: Vector2, radial: bool) -> TextureRect:
	var gradient := Gradient.new()
	gradient.set_color(0, from_colour)
	gradient.set_color(1, to_colour)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 256
	texture.height = 160
	texture.fill = GradientTexture2D.FILL_RADIAL if radial else GradientTexture2D.FILL_LINEAR
	texture.fill_from = from
	texture.fill_to = to
	var rect := TextureRect.new()
	rect.name = "Haze"
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return rect


## The pad and key hints at the foot of the 沙盘, in the shown language.
func _show_hints() -> void:
	# TRANSLATORS: the 地图 page's pad and key hints at the foot of the 沙盘.
	hints.set_hints([[&"map_pan", tr("移动")], [[&"map_zoom_out", &"map_zoom_in"], tr("缩放")], [&"map_here", tr("回到所在")], [&"map_overview", tr("全图")], [&"ui_accept", tr("查看")]])


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and hints != null:
		_show_hints()
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		set_process(is_visible_in_tree())
		if is_visible_in_tree():
			_held_from_run = Input.is_action_pressed(&"run") and Input.is_action_pressed(&"map_zoom_in")
			_held_from_glide = Input.is_action_pressed(&"glide") and Input.is_action_pressed(&"map_zoom_out")
		# Another tab, the pause: the cart on the road stops and the ride with it.
		if not is_visible_in_tree() and riding():
			_cancel_ride()


## The clouds drift, the light runs along the way.
func _process(delta: float) -> void:
	_clock += delta
	var drift: float = sin(_clock / CLOUD_SECONDS * TAU) * CLOUD_DRIFT
	_clouds.position.x = drift
	_shade.position = Vector2(60.0 + drift, 250.0)
	for index: int in _glows.size():
		_glows[index].position = _along_way(fposmod(_clock * GLOW_SPEED + index * GLOW_GAP, maxf(_way_length, 1.0)))
	_steer(delta)


## The stick and the triggers (or = and -) while a place on the 沙盘 has the focus.
func _steer(delta: float) -> void:
	if _held_from_run and not Input.is_action_pressed(&"map_zoom_in"):
		_held_from_run = false
	if _held_from_glide and not Input.is_action_pressed(&"map_zoom_out"):
		_held_from_glide = false
	var on_sand: bool = _pictures != null and not riding() and _focused_place() != null
	reticle.visible = on_sand and InputDevices.shared().is_gamepad()
	# A window without focus takes no pad (DECISIONS「切出窗口」); a headless run has no window to ask.
	if not on_sand or (DisplayServer.get_name() != "headless" and not get_window().has_focus()):
		return
	var zoom_in: float = 0.0 if _held_from_run else Input.get_action_strength(&"map_zoom_in")
	var zoom_out: float = 0.0 if _held_from_glide else Input.get_action_strength(&"map_zoom_out")
	var zoom: float = zoom_in - zoom_out
	if not is_zero_approx(zoom):
		_set_zoom(_zoom * pow(2.0, zoom * delta / ZOOM_DOUBLING_SECONDS), _free_view() / 2.0)
	var tilt: Vector2 = tilt_source.call()
	if tilt == Vector2.ZERO:
		return
	if _move != null and _move.is_valid():
		_move.kill()
	_centre += tilt * PAN_SPEED * delta / _zoom
	_apply_view()
	_pick_near_middle()


## The left stick's tilt past STICK_DEADZONE, rescaled from it (zero when it rests).
static func stick() -> Vector2:
	for device: int in Input.get_connected_joypads():
		var tilt := Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
		if tilt.length() > STICK_DEADZONE:
			return tilt.normalized() * minf(inverse_lerp(STICK_DEADZONE, 1.0, tilt.length()), 1.0)
	return Vector2.ZERO


## The place button with the focus, or null.
func _focused_place() -> Button:
	if not is_visible_in_tree():
		return null
	var focused: Button = get_viewport().gui_get_focus_owner() as Button
	return focused if focused != null and cell_buttons.values().has(focused) else null


## The place nearest the view's middle, within PICK_RADIUS, takes the focus (the view stays).
func _pick_near_middle() -> void:
	var best: StringName = &""
	var nearest: float = PICK_RADIUS / _zoom
	for map_id: StringName in cell_buttons:
		var gap: float = (_middle(map_id) - _centre).length()
		if gap < nearest:
			nearest = gap
			best = map_id
	if best.is_empty() or best == _selected:
		return
	_picking = true
	cell_buttons[best].grab_focus()
	_picking = false


## X / H: back to the place the player stands in.
func _go_here() -> void:
	var here: Button = cell_buttons.get(_home)
	if here == null:
		return
	if here.has_focus():
		_move_to(_middle(_home))
	else:
		FocusNav.give(here)


## A place's own input: the stick moves the view (_steer), not the focus from place to place.
func _cell_input(event: InputEvent) -> void:
	var motion := event as InputEventJoypadMotion
	if motion != null and motion.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		get_viewport().set_input_as_handled()
		return
	# PadSupport's repeat of a held direction: the stick's is the view's.
	var repeat := event as InputEventAction
	if repeat != null and repeat.action in PadSupport.DIRECTIONS and tilt_source.call() != Vector2.ZERO:
		get_viewport().set_input_as_handled()


## A line of the card: back (B, Esc) goes to its place on the 沙盘 (the next one closes the menu,
## or goes back to 任务 after its 在地图上看: GameMenu.COMES_BACK).
func _card_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and not event.is_echo() and not riding():
		var place: Button = cell_buttons.get(_selected)
		if place != null:
			get_viewport().set_input_as_handled()
			FocusNav.give(place)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or riding() or _pictures == null or event.is_echo() or not event.is_pressed():
		return
	if event.is_action_pressed(&"map_here"):
		get_viewport().set_input_as_handled()
		_go_here()
	elif event.is_action_pressed(&"map_overview"):
		get_viewport().set_input_as_handled()
		_toggle_zoom()


func _draw_reticle() -> void:
	var middle: Vector2 = reticle.size / 2.0
	for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var from: Vector2 = middle + way * 6.0
		var to: Vector2 = middle + way * 13.0
		reticle.draw_line(from, to, UiPalette.OUTLINE, 5.0)
		reticle.draw_line(from, to, UiPalette.LANTERN, 2.0)


func _along_way(distance: float) -> Vector2:
	var left: float = distance
	for index: int in range(1, _way.size()):
		var step: float = _way[index - 1].distance_to(_way[index])
		if step > GLOW_JUMP:
			continue
		if left <= step and step > 0.0:
			return _way[index - 1].lerp(_way[index], left / step)
		left -= step
	return Vector2.ZERO if _way.is_empty() else _way[-1]


## Keep the key captions readable over both the pale relief and the darker water.
func _draw_hint_band() -> void:
	hints.draw_rect(Rect2(Vector2.ZERO, hints.size).grow(6), Color("1a1711d9"))


## Stamp the compass in the blank paper below the last destination, never under the text.
func _draw_survey(scroll: ScrollContainer) -> void:
	Desk.leaf(card, Rect2(Vector2.ZERO, card.size))
	var blank := scroll.size.y - rows.get_combined_minimum_size().y
	var radius := minf(card.size.x * 0.28, blank * 0.5 - 8.0)
	if radius < 22.0:
		return
	var middle := scroll.global_position - card.global_position + scroll.size - Vector2(radius + 6, radius + 8)
	var tint := Color(Desk.TEA, 0.13)
	for r: float in [radius, radius * 0.93, radius * 0.55]:
		card.draw_arc(middle, r, 0, TAU, 56, tint)
	for i: int in 8:
		var span := radius if i % 2 == 0 else radius * 0.64
		var ray := Vector2.UP.rotated(i * PI / 4.0)
		var side := ray.orthogonal() * radius * 0.105
		var tip := middle + ray * span
		card.draw_colored_polygon(PackedVector2Array([middle, middle + side, tip]), tint)
		card.draw_line(middle - side, tip, tint)
	Desk.Ink.diamond(card, middle, 5, Color(UiPalette.LACQUER, 0.24))


func _build_card() -> void:
	card = PanelContainer.new()
	card.name = "Card"
	card.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	card.offset_left = -CARD_WIDTH
	var margin := StyleBoxEmpty.new()
	margin.set_content_margin_all(15)
	card.add_theme_stylebox_override("panel", margin)
	add_child(card)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override("separation", 8)
	card.add_child(column)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	GameTheme.tint_scroll(scroll, Color(Desk.BRASS, 0.22), UiPalette.LACQUER)
	column.add_child(scroll)
	rows = VBoxContainer.new()
	rows.name = "Rows"
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 5)
	scroll.add_child(rows)
	card.draw.connect(_draw_survey.bind(scroll))
	rows.minimum_size_changed.connect(card.queue_redraw)
	scroll.resized.connect(card.queue_redraw)
	status = _text(column, "", Desk.BROWN)
	status.name = "Status"
	status.hide()
	zoom_button = Button.new()
	zoom_button.name = "Zoom"
	zoom_button.pressed.connect(_toggle_zoom)
	zoom_button.gui_input.connect(_card_input)
	Desk.action(zoom_button)
	column.add_child(zoom_button)
	InputGlyphs.decorate(zoom_button, &"map_overview")


## Shows the world as `state` knows it, the view on the player, who stands in `map_id`.
func fill(state: CharacterState, map_id: StringName, zone_id: StringName) -> void:
	if state == null:
		return
	if riding():
		_cancel_ride()
	if _pictures == null:
		_pictures = AtlasPictures.read()
		_dress_stage()
	_state = state
	_here_map = map_id
	_here_zone = zone_id
	_clear_cells()
	var catalog: ContentCatalog = GameContent.catalog()
	var shown: Array[AtlasCell] = catalog.atlas().cells()
	shown.sort_custom(func(a: AtlasCell, b: AtlasCell) -> bool: return a.at.x + a.at.y < b.at.x + b.at.y)
	for cell: AtlasCell in shown:
		var seen: MapAtlas.Seen = MapAtlas.seen(catalog, state, cell.map_id)
		if seen == MapAtlas.Seen.REACHED and _pictures.has_picture(cell.map_id):
			_show_picture(cell)
		if seen != MapAtlas.Seen.UNSEEN:
			_add_cell_button(cell, seen)
	_link_cells()
	_show_roads()
	var home: StringName = catalog.atlas().home_of(catalog, map_id)
	if not cell_buttons.has(home) and not cell_buttons.is_empty():
		home = cell_buttons.keys()[0]
	_home = home
	_zoom = clampf(_zoom, _fit_zoom(), MAX_ZOOM)
	if cell_buttons.has(home):
		_centre = _middle(home)
		_select(home)
	_show_goal()
	_show_cart_marks()
	_show_left_marks()
	_apply_view()


## The menu was opened at a 车马行's cart: its rides until clear_rides(). `choose` takes the ride
## picked and returns why it cannot go, "" when it goes on (to ask first).
func offer_rides(rides: Array[CoachLines.Ride], choose: Callable) -> void:
	_rides.clear()
	for ride: CoachLines.Ride in rides:
		_rides[ride.cell] = ride
	_choose_ride = choose


## The menu closed: no cart here any more, and a cart on the road stops where it is.
func clear_rides() -> void:
	_rides.clear()
	_choose_ride = Callable()
	_cancel_ride()
	_show_cart_marks()


## Whether the page offers a 车马行's rides now.
func offers_rides() -> bool:
	return _choose_ride.is_valid()


## The rides offered, by the place each goes to (tests).
func rides() -> Dictionary[StringName, CoachLines.Ride]:
	return _rides


## The player said yes to `ride`: the cart rolls along the lit road on the 沙盘 for the feel's
## coach_ride_ms, the view following it, then `done` is called (at once without the picture).
## The card stands still meanwhile; the menu closing stops it (done is not called then).
func play_ride(ride: CoachLines.Ride, done: Callable) -> void:
	if _pictures == null:
		done.call()
		return
	_light_route(ride.route)
	var seconds: float = GameContent.catalog().pacing().feel.coach_ride_seconds
	var texture: Texture2D = _cart_texture()
	if seconds <= 0.0 or _way.size() < 2 or _way_length <= 0.0 or texture == null:
		done.call()
		return
	# The card's lines grey while the cart rolls; the places stand as they are and take no keys.
	for button: Button in row_buttons:
		button.disabled = true
	# TRANSLATORS: the 地图 page while the 车马行's cart is on the road.
	_set_status(tr("车马行的车上路了……"))
	_cart = Sprite2D.new()
	_cart.name = "Cart"
	_cart.texture = texture
	_cart.offset = Vector2(0.0, -texture.get_size().y * 0.42)
	_cart.scale = Vector2.ONE * CART_SIZE / maxf(texture.get_size().y, 1.0)
	_cart.position = _along_way(0.0)
	_way_layer.add_child(_cart)
	_riding = create_tween()
	# The menu runs through the pause; the cart does not.
	_riding.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	_riding.tween_method(_roll_cart, 0.0, _way_length, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_riding.tween_callback(func() -> void:
		_riding = null
		done.call())


## Whether the cart is on the road on the 沙盘 now.
func riding() -> bool:
	return _riding != null and _riding.is_valid()


func _roll_cart(distance: float) -> void:
	if _cart == null:
		return
	var at: Vector2 = _along_way(distance)
	if not is_equal_approx(at.x, _cart.position.x):
		_cart.flip_h = at.x < _cart.position.x
	_cart.position = at
	_centre = at
	_apply_view()


## The ride stops where the cart is: nothing is paid, nobody goes.
func _cancel_ride() -> void:
	if _riding != null and _riding.is_valid():
		_riding.kill()
	_riding = null
	_end_ride()
	_set_status("")


func _end_ride() -> void:
	if _cart != null:
		_cart.queue_free()
		_cart = null
	for button: Button in row_buttons:
		button.disabled = false


func _cart_texture() -> Texture2D:
	var path: String = AtlasPictures.DIRECTORY + "cart.png"
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## A cart by each place a ride goes to.
func _show_cart_marks() -> void:
	for mark: TextureRect in _cart_marks:
		overlay.remove_child(mark)
		mark.queue_free()
	_cart_marks.clear()
	var texture: Texture2D = _cart_texture()
	if texture == null:
		return
	for cell: StringName in _rides:
		if not cell_buttons.has(cell):
			continue
		var mark := TextureRect.new()
		mark.name = "CartMark"
		mark.texture = texture
		mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.size = Vector2(CART_MARK_SIZE * texture.get_size().x / maxf(texture.get_size().y, 1.0), CART_MARK_SIZE)
		mark.set_meta("cell", cell)
		overlay.add_child(mark)
		_cart_marks.append(mark)
	_place_overlays()


## A pin by the name of each place where the player left something on the road (left_behind):
## seen from afar, not only in the place's card.
func _show_left_marks() -> void:
	for mark: Label in _left_marks:
		overlay.remove_child(mark)
		mark.queue_free()
	_left_marks.clear()
	var catalog: ContentCatalog = GameContent.catalog()
	var shown: Dictionary[String, bool] = {}
	var by_cell: Dictionary[StringName, int] = {}
	for mark: MapAtlas.Mark in left_behind:
		var cell: StringName = catalog.atlas().home_of(catalog, mark.map_id)
		var key: String = "%s/%s" % [cell, mark.kind]
		if not cell_buttons.has(cell) or shown.has(key):
			continue
		shown[key] = true
		var pin: Label = _pin_label(mark)
		pin.name = "LeftMark"
		pin.set_meta("cell", cell)
		pin.set_meta("index", by_cell.get(cell, 0))
		by_cell[cell] = by_cell.get(cell, 0) + 1
		overlay.add_child(pin)
		_left_marks.append(pin)
	_place_overlays()


## The layers the bake left that do not change: the land, the cloud's shadow, the mist, the clouds.
func _dress_stage() -> void:
	var whole: Vector2 = _pictures.stage_size()
	for layer: Array in [[_land, "land"], [_shade, "shade"], [_mist, "mist"], [_clouds, "clouds"]]:
		var sprite: Sprite2D = layer[0]
		sprite.texture = _pictures.layer(layer[1])
		sprite.scale = whole / sprite.texture.get_size()


## Every road with both ends reached; from a place reached, a stub towards a ？.
func _show_roads() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	for child: Node in _road_layer.get_children():
		_road_layer.remove_child(child)
		child.queue_free()
	for road: AtlasPictures.Road in _pictures.roads:
		var a: MapAtlas.Seen = MapAtlas.seen(catalog, _state, road.a)
		var b: MapAtlas.Seen = MapAtlas.seen(catalog, _state, road.b)
		if a == MapAtlas.Seen.REACHED and b == MapAtlas.Seen.REACHED:
			# Places touching each other can have a road with no picture.
			if road.at != Vector2.INF:
				_road_sprite(_road_layer, road.file, road.at)
		elif a == MapAtlas.Seen.REACHED and b == MapAtlas.Seen.ROAD and road.stub_a != Vector2.INF:
			_road_sprite(_road_layer, road.file + "_a", road.stub_a)
		elif b == MapAtlas.Seen.REACHED and a == MapAtlas.Seen.ROAD and road.stub_b != Vector2.INF:
			_road_sprite(_road_layer, road.file + "_b", road.stub_b)


func _road_sprite(parent: Node2D, file: String, at: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = _pictures.layer(file)
	sprite.centered = false
	sprite.position = at
	parent.add_child(sprite)
	return sprite


## Keys and pad start on the chosen place (GameMenu.focus_page()).
func focus_target() -> Control:
	return cell_buttons.get(_selected)


func _clear_cells() -> void:
	for button: Button in cell_buttons.values():
		overlay.remove_child(button)
		button.queue_free()
	cell_buttons.clear()
	for sprite: Sprite2D in _sprites.values():
		sprite.hide()


func _show_picture(cell: AtlasCell) -> void:
	var sprite: Sprite2D = _sprites.get(cell.map_id)
	if sprite == null:
		sprite = Sprite2D.new()
		sprite.name = String(cell.map_id).replace(".", "_")
		sprite.texture = _pictures.texture(cell.map_id)
		sprite.centered = false
		sprite.position = _pictures.corner(cell.map_id, cell.at)
		_sprites[cell.map_id] = sprite
		if _pictures.on_terrain(cell.map_id):
			_relief.add_child(sprite)
		else:
			sprite.modulate = MINI_LIGHT
			_mini_layer.add_child(sprite)
	sprite.show()
	sprite.get_parent().move_child(sprite, -1)


func _add_cell_button(cell: AtlasCell, seen: MapAtlas.Seen) -> void:
	var button := Button.new()
	button.name = "Cell_" + String(cell.map_id).replace(".", "_")
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.text = "？" if seen == MapAtlas.Seen.ROAD else tr(cell.name)
	button.add_theme_font_size_override("font_size", GameTheme.text_size(13))
	_dress_cell(button)
	button.focus_entered.connect(_select.bind(cell.map_id))
	button.pressed.connect(_enter_card.bind(cell.map_id))
	button.gui_input.connect(_cell_input)
	overlay.add_child(button)
	cell_buttons[cell.map_id] = button


## A place's name on the 沙盘: a stroke of ink, darker under the pointer, a line under the one
## that has the focus.
static func _dress_cell(button: Button) -> void:
	for state: String in BrushLook.STATES:
		var ink: Color = UiPalette.STROKE_INK if state == "normal" else UiPalette.LACQUER_SIDE
		var box: BrushBox = BrushBox.make(BrushBox.Mark.STROKE, Color(ink, 0.86), Color("ffe6a8"), Vector4(9, 1, 9, 2))
		box.tail = 10.0
		button.add_theme_stylebox_override(state, box)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


## The neighbours of each place on the 沙盘: the nearest one within a quarter turn of the way
## pressed, none when none lies that way.
func _link_cells() -> void:
	var ways: Dictionary[StringName, Vector2] = {&"focus_neighbor_left": Vector2.LEFT, &"focus_neighbor_right": Vector2.RIGHT, &"focus_neighbor_top": Vector2.UP, &"focus_neighbor_bottom": Vector2.DOWN}
	for map_id: StringName in cell_buttons:
		var button: Button = cell_buttons[map_id]
		for property: StringName in ways:
			var best: StringName = map_id
			var nearest: float = INF
			for other: StringName in cell_buttons:
				var gap: Vector2 = _middle(other) - _middle(map_id)
				if other == map_id or gap.normalized().dot(ways[property]) < 0.6:
					continue
				var cost: float = gap.length() * (2.0 - gap.normalized().dot(ways[property]))
				if cost < nearest:
					nearest = cost
					best = other
			button.set(property, button.get_path_to(cell_buttons[best]))


func _cell(map_id: StringName) -> AtlasCell:
	return GameContent.catalog().atlas().cell(map_id)


## The middle of a place on the 沙盘.
func _middle(map_id: StringName) -> Vector2:
	return _pictures.middle(map_id, _cell(map_id).at)


## The page on the place `map_id` belongs to (the 任务 page's 在地图上看); a place the 沙盘 does
## not show yet, on the last place known on the way there (where a goal's arrow would stand).
func show_place(map_id: StringName) -> void:
	if _state == null:
		return
	var home: StringName = _arrow_cell(map_id)
	if cell_buttons.has(home):
		_select(home)


func _arrow_cell(goal_map: StringName) -> StringName:
	return MapAtlas.arrow_cell(GameContent.catalog(), _state, _here_map, goal_map, _here_zone, walker)


func _select(map_id: StringName) -> void:
	if riding():
		return
	_selected = map_id
	_set_status("")
	_fill_card()
	_show_pins()
	if offers_rides():
		_light_route(_ride_route(map_id))
	if not _picking:
		_move_to(_middle(map_id))


func _move_to(place: Vector2) -> void:
	if _move != null and _move.is_valid():
		_move.kill()
	_move = create_tween()
	_move.tween_method(func(at: Vector2) -> void:
		_centre = at
		_apply_view(), _centre, place, MOVE_SECONDS)


func _enter_card(map_id: StringName) -> void:
	if riding():
		return
	if _selected != map_id:
		_select(map_id)
	if not row_buttons.is_empty():
		FocusNav.give(row_buttons[0])


# --- the card ---


func _fill_card() -> void:
	for child: Node in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	row_buttons.clear()
	_marks.clear()
	var catalog: ContentCatalog = GameContent.catalog()
	var seen: MapAtlas.Seen = MapAtlas.seen(catalog, _state, _selected)
	if seen == MapAtlas.Seen.ROAD:
		# TRANSLATORS: the 地图 page's card for a place a road leads to that the player has not reached.
		_text(rows, tr("这条路通向哪里，走了才知道。"), Desk.TEA)
		_finish_rows()
		return
	var cell: AtlasCell = _cell(_selected)
	var title: Label = _text(rows, tr(cell.name), Desk.BROWN)
	title.name = "Title"
	title.add_theme_font_override("font", GameTheme.text_font())
	title.add_theme_font_size_override("font_size", GameTheme.title_size(title.text, CARD_WIDTH - 40.0))
	title.draw.connect(func() -> void: title.draw_line(Vector2(0, title.size.y + 1), Vector2(title.size.x, title.size.y + 1), Desk.BRASS))
	var region: RegionDefinition = catalog.region(catalog.map(_selected).region_id)
	if region != null and region.recommended_exp > 0:
		# TRANSLATORS: the 地图 page's card: the combat experience the place is meant for.
		_text(rows, tr("适合经验 {exp} 上下").format({"exp": region.recommended_exp}), Desk.TEA)
	if offers_rides():
		_ride_lines()
	# TRANSLATORS: the 地图 page's card: shows the way to this place.
	_row(tr("指路到这里"), _point.bind(_selected, &"", tr(cell.name)), BrushLook.Role.MAIN)
	_marks = MapAtlas.marks(catalog, _state, _selected)
	var known: Array[StringName] = MapAtlas.known_maps(catalog, _state, _selected)
	var ahead: Array[MapAtlas.Mark] = []
	for mark: MapAtlas.Mark in left_behind:
		if known.has(mark.map_id):
			ahead.append(mark)
	if not ahead.is_empty():
		# What the player left on the road comes first after the quest's target.
		var target: Array[MapAtlas.Mark] = _marks.filter(func(mark: MapAtlas.Mark) -> bool: return mark.kind == MapAtlas.TARGET)
		var rest: Array[MapAtlas.Mark] = _marks.filter(func(mark: MapAtlas.Mark) -> bool: return mark.kind != MapAtlas.TARGET)
		_marks = target + ahead + rest
	for mark: MapAtlas.Mark in _marks:
		var place: String = tr(catalog.zone(mark.zone_id).display_name)
		if mark.kind == MapAtlas.TARGET:
			_objective_line(tr(mark.who))
			_row("%s  %s" % [_pin_word(mark.kind), place], _point.bind(mark.map_id, mark.zone_id, place))
		elif tr(mark.who) == place:
			_row("%s  %s" % [_pin_word(mark.kind), place], _point.bind(mark.map_id, mark.zone_id, place))
		else:
			# TRANSLATORS: a line on the 地图 page's card: {word} the mark, {who} the person, {place} the room they are in.
			_row(ShownText.of(tr("{word}  {who} · {place}").format({"word": _pin_word(mark.kind), "who": tr(mark.who), "place": place})), _point.bind(mark.map_id, mark.zone_id, place))
	for map_id: StringName in MapAtlas.known_maps(catalog, _state, _selected):
		if map_id != _selected and _state.visited_maps.has(String(map_id)):
			var place: String = tr(_map_name(catalog, map_id))
			_row("· " + place, _point.bind(map_id, &"", place))
	var goal: MapAtlas.Goal = MapAtlas.goal(catalog, _state, follower_goal)
	if goal != null and not goal.waypoint and goal != follower_goal and _arrow_cell(goal.map_id) == _selected and not _has_target_mark():
		_objective_line(tr(StoryQuestLog.objective(_state, catalog.story_quests())))
	if not _state.waypoint_map.is_empty():
		# TRANSLATORS: the 地图 page's card: takes back the 指路 the player set.
		_row(tr("取消指路"), _clear_waypoint, BrushLook.Role.QUIET)
	var left: int = MapAtlas.unvisited(catalog, _state, _selected)
	if left > 0:
		# TRANSLATORS: the 地图 page's card: {count} buildings or places here the player has not been in.
		_text(rows, tr("还有 {count} 处没进去过").format({"count": left}), Desk.TEA)
	_finish_rows()


## Opened at a 车马行: the ride to the chosen place, or why there is none.
func _ride_lines() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var ride: CoachLines.Ride = _rides.get(_selected)
	if ride != null:
		# TRANSLATORS: the 地图 page's card at a 车马行: {fare} what the ride costs, {time} how long the road takes.
		_text(rows, tr("车钱 {fare}　路上约{time}").format({"fare": CoachLines.price_text(catalog, ride), "time": CoachLines.duration_text(ride.minutes)}), Desk.BROWN)
		# TRANSLATORS: the 地图 page's card at a 车马行: takes the cart to this place.
		_row(tr("坐车去这里"), _ride.bind(ride), BrushLook.Role.SIDE)
	elif catalog.atlas().home_of(catalog, _here_map) == _selected:
		# TRANSLATORS: the 地图 page's card at a 车马行, on the place the player stands in.
		_text(rows, tr("车马行的车就停在这里。"), Desk.TEA)
	else:
		# TRANSLATORS: the 地图 page's card at a 车马行, on a place no ride goes to.
		_text(rows, tr("车马行的车不到这里。"), Desk.TEA)


## The road of the ride to `cell`; none when no ride goes there.
func _ride_route(cell: StringName) -> Array[WorldRoute.Step]:
	var ride: CoachLines.Ride = _rides.get(cell)
	var steps: Array[WorldRoute.Step] = []
	if ride != null:
		steps = ride.route
	return steps


func _ride(ride: CoachLines.Ride) -> void:
	if not offers_rides():
		return
	var why: String = _choose_ride.call(ride)
	if not why.is_empty():
		_set_status(ShownText.of(why))


func _objective_line(objective: String) -> void:
	# TRANSLATORS: the 地图 page's card: {objective} the tracked quest's next step.
	_text(rows, tr("目标  {objective}").format({"objective": objective}), UiPalette.LACQUER)


func _has_target_mark() -> bool:
	for mark: MapAtlas.Mark in _marks:
		if mark.kind == MapAtlas.TARGET:
			return true
	return false


## A map has no name of its own: the room the way in leads to names it.
func _map_name(catalog: ContentCatalog, map_id: StringName) -> String:
	var zones: Array[ZoneDefinition] = catalog.zones_for_map(map_id)
	return "" if zones.is_empty() else zones[0].display_name


func _set_status(message: String) -> void:
	status.text = message
	status.visible = not message.is_empty()


func _finish_rows() -> void:
	# Left comes back to the place; up and down stay on the card; nothing lies to its right.
	var place: Button = cell_buttons.get(_selected)
	var column: Array[Button] = row_buttons.duplicate()
	column.append(zoom_button)
	for index: int in column.size():
		var row: Button = column[index]
		if place != null:
			row.focus_neighbor_left = row.get_path_to(place)
		row.focus_neighbor_right = row.get_path_to(row)
		row.focus_neighbor_top = row.get_path_to(column[maxi(index - 1, 0)])
		row.focus_neighbor_bottom = row.get_path_to(column[mini(index + 1, column.size() - 1)])
	if rows_changed.is_valid():
		rows_changed.call()
	_show_zoom_label()


func _row(text: String, pressed: Callable, role: BrushLook.Role = BrushLook.Role.ROW) -> Button:
	var button := Button.new()
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.tooltip_text = text
	button.theme_type_variation = &"RowButton" if role == BrushLook.Role.ROW else &"ChipButton"
	if role == BrushLook.Role.ROW:
		BrushLook.dress_ruled(button, true, Vector4(10, 4, 10, 5))
	else:
		Desk.action(button, role)
	button.pressed.connect(pressed)
	button.gui_input.connect(_card_input)
	rows.add_child(button)
	row_buttons.append(button)
	return button


func _text(parent: Node, text: String, color: Color) -> Label:
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = text
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


## The way to a place: the player's choice stands until they get there or take it back.
func _point(map_id: StringName, zone_id: StringName, place: String) -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	if _here_map == map_id and (zone_id.is_empty() or zone_id == _here_zone):
		# TRANSLATORS: 指路 to where the player already stands.
		_set_status(tr("你就在这里。"))
		return
	if not MapAtlas.can_walk(catalog, _state, _here_map, map_id):
		# TRANSLATORS: 指路 to a place the roads the player has walked do not join to where they stand.
		_set_status(tr("从这里认不得路。"))
		return
	MapAtlas.point_to(_state, map_id, zone_id)
	_show_goal()
	_refill_card()
	# TRANSLATORS: 指路 set: {place} where the marker in the world now leads.
	_set_status(tr("已指路：{place}").format({"place": place}))


func _clear_waypoint() -> void:
	MapAtlas.point_to(_state, &"")
	_show_goal()
	_refill_card()
	# TRANSLATORS: 指路 taken back.
	_set_status(tr("已取消指路。"))


## The card again, the focus kept on its place in the list.
func _refill_card() -> void:
	var at: int = row_buttons.find(get_viewport().gui_get_focus_owner() as Button)
	_fill_card()
	if at >= 0 and not row_buttons.is_empty():
		FocusNav.give(row_buttons[mini(at, row_buttons.size() - 1)])


## The one-word mark of a kind.
func _pin_word(kind: StringName) -> String:
	match kind:
		MapAtlas.TARGET:
			# TRANSLATORS: one-word mark on the 地图 page: the tracked quest's place.
			return tr("标")
		MapAtlas.MASTER:
			# TRANSLATORS: one-word mark on the 地图 page: someone who teaches.
			return tr("师")
		MapAtlas.SHOP:
			# TRANSLATORS: one-word mark on the 地图 page: someone who sells.
			return tr("店")
		MapAtlas.BANK:
			# 钱 without a context is the coin's name (items.json), so the mark has its own.
			# TRANSLATORS: one-word mark on the 地图 page: a bank. Not the coin's name.
			return tr("钱", "map")
		MapAtlas.HOCKSHOP:
			# TRANSLATORS: one-word mark on the 地图 page: a pawn shop.
			return tr("当")
		MapAtlas.BOUNTY:
			# TRANSLATORS: one-word mark on the 地图 page: the bounty board.
			return tr("榜")
		MapAtlas.CORPSE:
			# TRANSLATORS: one-word mark on the 地图 page: the player's own corpse, their things still on it.
			return tr("尸")
		MapAtlas.FOLLOWER:
			# TRANSLATORS: one-word mark on the 地图 page: someone who follows the player and waits apart from them.
			return tr("伴")
	# TRANSLATORS: one-word mark on the 地图 page: someone who gives errands.
	return tr("差")


# --- on the 沙盘 ---


func _show_pins() -> void:
	for pin: Control in _pins:
		overlay.remove_child(pin)
		pin.queue_free()
	_pins.clear()
	if _zoom < PIN_ZOOM or _selected.is_empty() or not _pictures.has_picture(_selected):
		return
	var catalog: ContentCatalog = GameContent.catalog()
	# Marks in the same room stand side by side, not on top of each other.
	var at_key: Dictionary[String, int] = {}
	for mark: MapAtlas.Mark in _marks:
		var key: String = "zone:%s" % mark.zone_id
		if mark.map_id != _selected:
			var step: WorldRoute.Step = WorldRoute.next_step(catalog, _selected, mark.map_id)
			if step == null:
				continue
			key = "door:%s" % step.to_map
		var inside: Vector2 = _pictures.pin(_selected, key)
		if inside != Vector2.INF:
			var beside: int = at_key.get(key, 0)
			at_key[key] = beside + 1
			_add_pin(mark, _pictures.corner(_selected, _cell(_selected).at) + inside, beside)
	_place_overlays()


func _add_pin(mark: MapAtlas.Mark, at: Vector2, beside: int = 0) -> void:
	var pin: Label = _pin_label(mark)
	pin.set_meta("at", at)
	pin.set_meta("beside", beside)
	overlay.add_child(pin)
	_pins.append(pin)


## A pin stays a round 24 px mark: the menu's responsive layout (ResponsivePanelLayout) wraps every
## label it finds and lets go of its width, which squeezes one made before it ran to a sliver.
static func _keep_round(pin: Label) -> void:
	if pin == null:
		return
	pin.autowrap_mode = TextServer.AUTOWRAP_OFF
	pin.custom_minimum_size = Vector2(24, 24)
	pin.reset_size()


func _pin_label(mark: MapAtlas.Mark) -> Label:
	var pin := Label.new()
	pin.name = "Pin"
	pin.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	pin.text = _pin_word(mark.kind)
	pin.tooltip_text = tr(mark.who)
	pin.mouse_filter = Control.MOUSE_FILTER_PASS
	pin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pin.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pin.custom_minimum_size = Vector2(24, 24)
	pin.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	pin.add_theme_font_size_override("font_size", GameTheme.text_size(13))
	pin.add_theme_color_override("font_color", Color("fff6e6"))
	var style := StyleBoxFlat.new()
	style.bg_color = PIN_COLOURS[mark.kind]
	style.border_color = Color("fff0d0")
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	pin.add_theme_stylebox_override("normal", style)
	return pin


func _show_goal() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var goal: MapAtlas.Goal = MapAtlas.goal(catalog, _state, follower_goal)
	var cell: StringName = &"" if goal == null else _arrow_cell(goal.map_id)
	arrow.visible = cell_buttons.has(cell)
	if arrow.visible:
		if arrow.texture == null:
			arrow.texture = load(AtlasPictures.DIRECTORY + "arrow.png") as Texture2D
		arrow.set_meta("cell", cell)
		_place_overlays()
	if offers_rides():
		# At a 车马行 the road that lights up is the chosen ride's.
		_light_route(_ride_route(_selected))
	else:
		_light_way(goal)


## The road to the goal lights up, as far as the player has walked it, and light runs along it.
func _light_way(goal: MapAtlas.Goal) -> void:
	var steps: Array[WorldRoute.Step] = []
	if goal != null:
		steps = MapAtlas.way_to(GameContent.catalog(), _state, goal, _here_map, _here_zone, walker)
	_light_route(steps)


## The road of `steps` from where the player stands lights up, and light runs along it.
func _light_route(steps: Array[WorldRoute.Step]) -> void:
	for child: Node in _way_layer.get_children():
		if child == _cart:
			continue
		_way_layer.remove_child(child)
		child.queue_free()
	_glows.clear()
	_way = PackedVector2Array()
	_way_length = 0.0
	if steps.is_empty():
		return
	var catalog: ContentCatalog = GameContent.catalog()
	var table: AtlasTable = catalog.atlas()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var from: StringName = table.home_of(catalog, _here_map)
	for step: WorldRoute.Step in steps:
		var to: StringName = table.home_of(catalog, step.to_map)
		if to == from:
			continue
		var road: AtlasPictures.Road = _pictures.road_between(from, to)
		if road != null and MapAtlas.seen(catalog, _state, from) == MapAtlas.Seen.REACHED and MapAtlas.seen(catalog, _state, to) == MapAtlas.Seen.REACHED:
			if road.at != Vector2.INF:
				var lit: Sprite2D = _road_sprite(_way_layer, road.file, road.at)
				lit.modulate = WAY_COLOUR
				lit.material = add
			var line: PackedVector2Array = road.line
			if road.a != from:
				line = line.duplicate()
				line.reverse()
			_way.append_array(line)
		from = to
	for index: int in range(1, _way.size()):
		var step: float = _way[index - 1].distance_to(_way[index])
		_way_length += 0.0 if step > GLOW_JUMP else step
	if _way.is_empty():
		return
	var gradient := Gradient.new()
	gradient.set_color(0, Color("ffd080", 0.75))
	gradient.set_color(1, Color("ff8a30", 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	for index: int in mini(GLOWS, ceili(_way_length / GLOW_GAP)):
		var glow := Sprite2D.new()
		glow.texture = texture
		glow.material = add
		glow.scale = Vector2.ONE * GLOW_SIZE / 64.0
		_way_layer.add_child(glow)
		_glows.append(glow)


## The part of the 沙盘's view the card leaves free: the view centres in it.
func _free_view() -> Vector2:
	return Vector2(maxf(sand.size.x - CARD_WIDTH, 1.0), sand.size.y)


func _apply_view() -> void:
	if _pictures == null:
		return
	var view: Vector2 = _free_view()
	var half: Vector2 = view / 2.0 / _zoom
	var whole: Vector2 = _pictures.stage_size()
	var room: Vector2 = (whole / 2.0 - half).max(Vector2.ZERO)
	_centre = _centre.clamp(whole / 2.0 - room, whole / 2.0 + room)
	stage.scale = Vector2(_zoom, _zoom)
	stage.position = view / 2.0 - _centre * _zoom
	# Close to the land the cloud parts.
	var clear: float = smoothstep(0.3, 0.6, _zoom)
	_clouds.modulate.a = lerpf(0.84, 0.0, clear)
	_shade.modulate.a = lerpf(0.2, 0.08, clear)
	_mist.modulate.a = lerpf(0.74, 0.3, clear)
	_place_overlays()


func _to_view(at: Vector2) -> Vector2:
	return stage.position + at * _zoom


func _place_overlays() -> void:
	for map_id: StringName in cell_buttons:
		var button: Button = cell_buttons[map_id]
		var under: float = 0.0
		if _pictures.has_picture(map_id) and button.text != "？":
			under = _pictures.below(map_id) * _zoom + 12.0
		button.reset_size()
		button.position = _to_view(_middle(map_id)) + Vector2(-button.size.x / 2.0, under - button.size.y / 2.0)
	for pin: Control in _pins:
		_keep_round(pin as Label)
		pin.position = _to_view(pin.get_meta("at")) - Vector2(pin.size.x / 2.0, pin.size.y + 8.0) + Vector2((pin.size.x + 2.0) * int(pin.get_meta("beside", 0)), 0.0)
	if arrow.visible:
		arrow.position = _to_view(_middle(arrow.get_meta("cell"))) - Vector2(arrow.size.x / 2.0, arrow.size.y + 26.0)
	reticle.position = (_free_view() / 2.0 - reticle.size / 2.0).round()
	hints.size = Vector2(_free_view().x - 24.0, 0.0)
	hints.position = Vector2(12.0, sand.size.y - hints.get_combined_minimum_size().y - 10.0)
	for mark: TextureRect in _cart_marks:
		var button: Button = cell_buttons.get(mark.get_meta("cell"))
		if button != null:
			mark.position = button.position + Vector2(-mark.size.x - 2.0, (button.size.y - mark.size.y) / 2.0)
	for mark: Label in _left_marks:
		var button: Button = cell_buttons.get(mark.get_meta("cell"))
		if button != null:
			_keep_round(mark)
			mark.position = button.position + Vector2(button.size.x + 2.0 + int(mark.get_meta("index")) * (mark.size.x + 2.0), (button.size.y - mark.size.y) / 2.0)


## The 沙盘 just covers the view; what the card hides is a drag or a step away.
func _fit_zoom() -> float:
	var whole: Vector2 = _pictures.stage_size()
	var view: Vector2 = _free_view()
	if whole.x <= 0.0 or whole.y <= 0.0 or view.y <= 0.0:
		return CLOSE_ZOOM
	return minf(maxf(view.x / whole.x, view.y / whole.y), CLOSE_ZOOM)


func _toggle_zoom() -> void:
	_set_zoom(CLOSE_ZOOM if _zoom <= _fit_zoom() else _fit_zoom(), _to_view(_middle(_selected)))
	_centre = _middle(_selected)
	_apply_view()


func _set_zoom(zoom: float, around: Vector2) -> void:
	var fixed: Vector2 = (around - stage.position) / _zoom
	var was: bool = _zoom >= PIN_ZOOM
	_zoom = clampf(zoom, _fit_zoom(), MAX_ZOOM)
	_centre = fixed - (around - _free_view() / 2.0) / _zoom
	_apply_view()
	if was != (_zoom >= PIN_ZOOM):
		_show_pins()
	_show_zoom_label()


func _show_zoom_label() -> void:
	# TRANSLATORS: the 地图 page's button: the whole 沙盘, or back close to the chosen place.
	zoom_button.text = tr("近看") if _pictures != null and _zoom <= _fit_zoom() else tr("全图")


func _sand_input(event: InputEvent) -> void:
	if riding():
		return
	var button := event as InputEventMouseButton
	if button != null:
		if button.button_index == MOUSE_BUTTON_LEFT:
			_dragging = button.pressed
		elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(_zoom * 1.15, button.position)
		elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(_zoom / 1.15, button.position)
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _dragging and motion.button_mask & MOUSE_BUTTON_MASK_LEFT != 0:
		_centre -= motion.relative / _zoom
		_apply_view()


## Every text the page shows on its card, one per line (tests).
func shown_text() -> String:
	var lines: Array[String] = []
	for node: Node in rows.get_children():
		if node is Label:
			lines.append((node as Label).text)
		elif node is Button:
			lines.append((node as Button).text)
	if not status.text.is_empty():
		lines.append(status.text)
	return "\n".join(lines)
