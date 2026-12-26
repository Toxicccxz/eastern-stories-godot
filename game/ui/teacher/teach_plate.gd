class_name TeachPlate
extends Button

## Native (请教一页 二; DECISIONS「请教一页」): a plate of a master's 请教 page — one brush stroke
## (一笔: vermilion for the thing to do first, tea for the other) with its word and, where it costs
## potential, a gold diamond and the number after it. Pressed, it does the whole of what it says:
## no slip, no question.

const HEIGHT: float = 34.0
const PAD: float = 14.0
const GAP: float = 7.0
const DIAMOND: float = 6.0

## The word on it, in the shown language.
var word: String = "":
	set(value):
		if word != value:
			word = value
			set_meta(&"brush_words", value)
			_resize()
## What it costs in potential (0: nothing is shown).
var price: int = 0:
	set(value):
		if price != value:
			price = value
			_resize()
## The thing to do first (vermilion); else tea.
var main: bool = true:
	set(value):
		main = value
		queue_redraw()
## It lies on the popup's paper (else on the dark window).
var paper: bool = true:
	set(value):
		paper = value
		queue_redraw()


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_ALL
	action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	set_meta(ResponsivePanelLayout.OWN_MINIMUM, true)
	var none := StyleBoxEmpty.new()
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, none)
	for change: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited, button_down, button_up]:
		change.connect(queue_redraw)
	custom_minimum_size = Vector2(64.0, HEIGHT)


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED or what == NOTIFICATION_ENTER_TREE:
		_resize()


## The room the word and the price need.
func wanted() -> Vector2:
	var font: Font = get_theme_default_font()
	var px: int = get_theme_default_font_size()
	var wide: float = PAD + font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + PAD + 6.0
	if price > 0:
		wide += GAP + DIAMOND * 2.0 + 4.0 + font.get_string_size(str(price), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return Vector2(ceilf(wide), HEIGHT)


func _resize() -> void:
	if is_inside_tree():
		custom_minimum_size = wanted()
		update_minimum_size()
	queue_redraw()


func _draw() -> void:
	var font: Font = get_theme_default_font()
	var px: int = get_theme_default_font_size()
	var state: String = "disabled" if disabled else ("pressed" if get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED] else ("hover" if is_hovered() or has_focus() else "normal"))
	var role: BrushLook.Role = BrushLook.Role.MAIN if main else BrushLook.Role.SIDE
	var words: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var number: String = str(price)
	var content: float = words
	if price > 0:
		content += GAP + DIAMOND * 2.0 + 4.0 + font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var from: float = maxf(PAD, (size.x - 6.0 - content) * 0.5)
	(BrushLook.of(role, paper)[state] as BrushBox).paint(get_canvas_item(), Rect2(Vector2.ZERO, size), self, null, Vector2(from, from + content))
	var ink: Color = UiPalette.LIGHT_TEXT if main or not paper else UiPalette.INK
	if disabled:
		ink = Color(UiPalette.INK_SOFT, 0.8) if paper else Color(UiPalette.LIGHT_TEXT, 0.45)
	var base: float = roundf((size.y - font.get_ascent(px) - font.get_descent(px)) * 0.5 + font.get_ascent(px))
	draw_string(font, Vector2(roundf(from), base), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
	if price <= 0:
		return
	var c := Vector2(roundf(from + words + GAP + DIAMOND), roundf(size.y * 0.5))
	var fade: float = 0.5 if disabled else 1.0
	_diamond(c, DIAMOND + 1.5, Color(TeachTile.BLACK, fade))
	_diamond(c, DIAMOND, Color(TeachTile.GOLD_PALE, fade))
	draw_string(font, Vector2(c.x + DIAMOND + 4.0, base), number, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


func _diamond(c: Vector2, r: float, colour: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), colour)
