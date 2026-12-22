class_name NewGameSetup
extends ColorRect

## 江湖初见. The shell keeps the draft and validates it. The two busts share the moon
## until a choice is made. Reuse all three views even when the player changes rapidly.
const Ink := preload("res://ui/common/new_game_ink.gd")
const Art := preload("res://ui/common/settings_book_art.gd")
const MOON := Vector2(650, 84)
const SEPIA := Color("6a4427")
const TILE := Color("e4ca97")
const HINT := "请输入名称（1–24个字符），并选择性别。"

@onready var _stage: Control = $Stage
@onready var _form: Control = $Stage/Form
@onready var _heading: Label = $Stage/Form/Title
@onready var _field: LineEdit = %PlayerNameEdit
@onready var _random: Button = %RandomNameButton
@onready var _note: Label = %SetupMessage
@onready var _count: Label = $Stage/Form/Count

var _moon: Control
var _pair: Control
var _male: Control
var _female: Control
var _shown: Control
var _leaves: Control
var _die: Control
var _clouds: Control
var _stroke: Control
var _signature: Label
var _seal: Control
var _elapsed: float = 0.0
var _written: String = ""
var _form_left: float
var _arrival: Tween
var _turn: Tween
var _toss: Tween
var _write: Tween
var _limit: int = NewPlayerNamePolicy.default_rules().maximum_length


func _ready() -> void:
	_form_left = _form.position.x
	draw.connect(Ink.backdrop.bind(self))
	resized.connect(queue_redraw)
	_stage.draw.connect(Ink.paper.bind(_stage))
	_frame()
	_style()
	visibility_changed.connect(_visibility)
	get_viewport().size_changed.connect(_resize, CONNECT_DEFERRED)
	set_process(false)


## The layout presenter can deliver its first sample before this sibling is ready.
func fit(safe: Rect2) -> void:
	var stage: Control = $Stage
	var ratio: float = minf(safe.size.x / stage.size.x, safe.size.y / stage.size.y)
	stage.scale = Vector2.ONE * ratio
	stage.position = (safe.get_center() - stage.size * 0.5 * ratio).round()
	if is_node_ready():
		_resize()


## The words for the screen they are on now; a warning stays up and the signature as it is.
func _resize() -> void:
	if not is_visible_in_tree():
		return
	Art.sharpen(_stage)
	_language()
	_size_name()


func _visibility() -> void:
	set_process(is_visible_in_tree())
	if is_visible_in_tree():
		# The parts under this one are not showing yet while it says so.
		_resize.call_deferred()
	else:
		for animation: Tween in [_arrival, _turn, _toss, _write]:
			if animation != null:
				animation.kill()


func _process(delta: float) -> void:
	# LineEdit doesn't emit text_changed for programmatic edits or assignments.
	if _written != _field.text:
		_name_changed(_field.text)
	_elapsed += delta
	_leaves.queue_redraw()


func begin() -> void:
	_language()
	_elapsed = 0.0
	_shown = _pair
	_pair.position = Vector2.ZERO
	_pair.modulate.a = 1.0
	_pair.show()
	_male.hide()
	_female.hide()
	_die.rotation = -0.16
	_name_changed("")
	_arrival = create_tween().set_parallel()
	_arrival.tween_property(self, "modulate:a", 1.0, 0.28).from(0.0)
	_slide(_arrival, _form, -72.0, 0.58, 0.08)
	_slide(_arrival, _moon, 94.0, 0.72)


func show_gender(gender: StringName) -> void:
	var next: Control = _female if gender == CharacterState.GENDER_FEMALE else _male
	if next == _shown:
		return
	if _turn != null:
		_turn.kill()
	for face: Control in [_pair, _male, _female]:
		face.visible = face == _shown or face == next
	var direction: float = 1.0 if next == _female else -1.0
	_turn = create_tween().set_parallel()
	_turn.tween_property(_shown, "position:x", -84.0 * direction, 0.21)
	_turn.tween_property(_shown, "modulate:a", 0.0, 0.18)
	_turn.tween_callback(_shown.hide).set_delay(0.21)
	_shown = next
	_slide(_turn, next, 105.0 * direction, 0.39, 0.08)
	_prompt()


func _slide(tween: Tween, item: Control, distance: float, seconds: float, delay: float = 0.0) -> void:
	var rest: float = MOON.x if item == _moon else (_form_left if item == _form else 0.0)
	item.position.x = rest + distance
	item.modulate.a = 0.0
	tween.tween_property(item, "position:x", rest, seconds).set_delay(delay).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_property(item, "modulate:a", 1.0, seconds * 0.7).set_delay(delay)


func show_roll() -> void:
	_name_changed(_field.text)
	if _toss != null:
		_toss.kill()
	_toss = create_tween()
	_toss.tween_property(_die, "rotation", TAU - 0.16, 0.42).from(-0.16).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)


func warn(message: String) -> void:
	if _written != _field.text:
		_name_changed(_field.text)
	_clouds.hide()
	_note.text = message
	_note.add_theme_color_override("font_color", UiPalette.INK_WORSE)
	_note.size.y = 94
	Art.size_text(_note)
	_note.show()


func _prompt() -> void:
	_note.text = HINT
	_note.add_theme_color_override("font_color", SEPIA)
	_note.size.y = 94
	Art.size_text(_note)
	_clouds.visible = _shown != _pair and _stroke.visible
	_note.visible = not _clouds.visible


func _name_changed(value: String) -> void:
	_written = value
	_count.text = "%d / %d" % [value.length(), _limit]
	var fits: bool = value.length() <= _limit
	_count.add_theme_color_override("font_color", SEPIA if fits else UiPalette.INK_WORSE)
	_stroke.visible = fits and not value.is_empty()
	_prompt()
	if _write != null:
		_write.kill()
	_seal.hide()
	var append: bool = value.begins_with(_signature.text) and value.length() == _signature.text.length() + 1
	_signature.text = value if _stroke.visible else ""
	_size_name()
	if not _stroke.visible:
		return
	_signature.visible_ratio = 1.0 if append else 0.0
	_write = create_tween()
	_write.tween_property(_signature, "visible_ratio", 1.0, 0.29)
	_write.tween_callback(_seal.show)
	_write.tween_property(_seal, "scale", Vector2.ONE, 0.23).from(Vector2.ONE * 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_write.parallel().tween_property(_seal, "modulate:a", 1.0, 0.13).from(0.0)


## The name in its field and as the signature, the seal after it.
func _size_name() -> void:
	var per_unit: float = Art.grain(_field)
	var title: int = Art.whole(GameTheme.PIXEL_SIZE, per_unit)
	var large: bool = _stroke.visible and _field.get_theme_font("font").get_string_size(_written, HORIZONTAL_ALIGNMENT_LEFT, -1, title).x <= _field.size.x - 26
	_field.add_theme_font_size_override("font_size", title if large else Art.whole(GameTheme.BODY_SIZE, per_unit))
	if _stroke.visible:
		_seal.position.x = 310 + _fit_text(_signature, GameTheme.text_font(), GameTheme.BODY_SIZE * 3, 426) * 0.5


func _fit_text(label: Label, font: Font, px: int, room: float) -> float:
	var words: String = label.text if label == _signature else label.tr(label.text)
	if font != GameTheme.brush_font() or not GameTheme.brush_hand:
		px = Art.crisp(words, room, px, Art.grain(label))
	var width: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if width > room:
		px = maxi(12, floori(px * room / width))
		width = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", px)
	return minf(room, width)


func _language() -> void:
	var chinese: bool = TranslationServer.get_locale().begins_with("zh")
	_fit_text(_heading, GameTheme.brush_font(), 74 if chinese and GameTheme.brush_hand else 42, _heading.size.x)
	for button: Button in [%MaleButton, %FemaleButton, %JourneyStartButton, %SetupCancelButton, _random]:
		button.set_meta(Art.ASKED, 24 if chinese else GameTheme.BODY_SIZE)
		button.set_meta(Art.TAKEN, 48 if button == _random else 16)
	Art.set_text(_form)


func _layer(parent: Control, at: Vector2, paint: Callable = Callable()) -> Control:
	var part := Control.new()
	part.position = at
	part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(part)
	if paint.is_valid():
		part.draw.connect(paint.bind(part))
	return part


func _frame() -> void:
	_moon = _layer(_stage, MOON, Ink.frame)
	# Keep the window, its shadow and the signature inside the ruled paper.
	_moon.scale = Vector2.ONE * (548.0 / 580.0)
	var window := _layer(_moon, Vector2.ZERO, Ink.mask)
	window.size = Vector2(580, 580)
	window.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	_layer(window, Vector2.ZERO, Ink.landscape)
	_pair = _layer(window, Vector2.ZERO)
	_male = _layer(window, Vector2.ZERO)
	_female = _layer(window, Vector2.ZERO)
	var man: Texture2D = PersonPortraits.bust(PersonPortraits.player_id(CharacterState.GENDER_MALE))
	var woman: Texture2D = PersonPortraits.bust(PersonPortraits.player_id(CharacterState.GENDER_FEMALE))
	_portrait(_pair, man, Vector2(-71, 184), 3)
	_portrait(_pair, woman, Vector2(221, 193), 3)
	_portrait(_male, man, Vector2(30, 60), 4)
	_portrait(_female, woman, Vector2(30, 60), 4)
	_leaves = _layer(_moon, Vector2.ZERO)
	_leaves.draw.connect(func() -> void: Ink.drift(_leaves, _elapsed))
	_stroke = _layer(_moon, Vector2(0, 458), Ink.swash)
	_signature = Label.new()
	_signature.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_signature.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_signature.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_signature.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_signature.clip_text = true
	_signature.size = Vector2(580, 108)
	_signature.add_theme_color_override("font_color", UiPalette.LIGHT_TEXT)
	_stroke.add_child(_signature)
	_seal = _layer(_stroke, Vector2(0, 34), Ink.chop)
	_seal.pivot_offset = Vector2(20, 20)


func _portrait(parent: Control, picture: Texture2D, at: Vector2, factor: int) -> void:
	var bust := TextureRect.new()
	bust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bust.texture = picture
	bust.position = at
	bust.size = Vector2(PersonPortraits.BUST_SIZE) * factor
	parent.add_child(bust)


func _style() -> void:
	_heading.add_theme_color_override("font_color", UiPalette.INK)
	for label: Label in [$Stage/Form/GenderLabel, $Stage/Form/NameLabel]:
		label.add_theme_color_override("font_color", SEPIA)
		label.set_meta(Art.ASKED, 24)
	for label: Label in [_note, _count]:
		label.set_meta(Art.ASKED, GameTheme.BODY_SIZE)
	# Else the label grows with its words and never looks too full.
	_note.clip_text = true
	_clouds = _layer(_form, Vector2(0, 436), Ink.clouds)
	_die = _layer(_random, Vector2(18, 10), Ink.dice)
	_die.pivot_offset = Vector2(13, 13)
	for state: String in ["normal", "focus", "read_only"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("fff5db")
		box.border_color = UiPalette.LACQUER if state == "focus" else Ink.BRASS
		box.border_width_bottom = 3
		box.content_margin_left = 10
		box.content_margin_right = 10
		_field.add_theme_stylebox_override(state, box)
	for key: String in ["font_color", "font_uneditable_color", "font_selected_color", "caret_color"]:
		_field.add_theme_color_override(key, UiPalette.INK)
	_field.add_theme_color_override("font_placeholder_color", UiPalette.SEPIA)
	_field.add_theme_color_override("selection_color", Color("bc8546a3"))
	_button(%MaleButton, TILE)
	_button(%FemaleButton, TILE)
	_button(_random, TILE)
	_button(%SetupCancelButton, UiPalette.WOOD_SIDE)
	_button(%JourneyStartButton, UiPalette.LACQUER)


func _button(button: Button, fill: Color) -> void:
	button.set_meta(TitleMenuFx.NO_ARROW, true)
	var text: Color = UiPalette.INK if fill == TILE else UiPalette.LIGHT_TEXT
	for key: String in ["font_color", "font_hover_color", "font_focus_color", "font_disabled_color"]:
		button.add_theme_color_override(key, text)
	for key: String in ["font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(key, UiPalette.LIGHT_TEXT)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var down: bool = state.contains("pressed")
		var box := StyleBoxFlat.new()
		var tone: Color = UiPalette.LACQUER if down else fill
		if down and fill == UiPalette.LACQUER:
			tone = UiPalette.LACQUER_SIDE
		box.bg_color = tone.lightened(0.10) if state.contains("hover") else tone
		box.border_color = UiPalette.LACQUER_SIDE if down else Ink.BRASS
		box.set_border_width_all(2 if down else 1)
		box.shadow_color = Color("4b29153f")
		box.shadow_size = 0 if down else 2
		box.shadow_offset = Vector2(0, 2)
		if button == _random:
			box.content_margin_left = 40
		button.add_theme_stylebox_override(state, box)
	var rim := StyleBoxFlat.new()
	rim.draw_center = false
	rim.set_expand_margin_all(4)
	rim.set_border_width_all(2)
	rim.border_color = UiPalette.LACQUER
	button.add_theme_stylebox_override("focus", rim)
