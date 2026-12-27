class_name TeachPlate
extends Button

## Native (请教一页 二; DECISIONS「请教一页」): a plate of a master's 请教 page — one brush stroke
## (一笔: vermilion for the thing to do first, tea for the other). A tile's two actions show
## their potential cost and estimated game minutes in matching rows.
## A long explanation can move the cost onto the stroke.
## The foot and the narrowest rows use the header's diamond.

enum Cost { DIAMOND, BELOW, SMALL_TIME, INLINE }

const HEIGHT: float = 34.0
const COST_HEIGHT: float = 20.0
## A pair stacked on narrow paper fits in the height of the usual three rows (36 + 2 + 36).
const COMPACT_HEIGHT: float = 36.0
const COMPACT_PX: int = 14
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
## A zero price alone does not mean free (e.g. a lesson with no quote).
var price: int = 0
var cost_text: String = ""
var time_text: String = ""
var layout: Cost = Cost.DIAMOND:
	set(value):
		if layout != value:
			layout = value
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


## The time is for the whole action. A negative value means there is no estimate to show.
func show_cost(amount: int, no_potential_cost: bool = false, minutes: int = -1) -> void:
	price = amount
	cost_text = TeachBoard.cost_line(price) if price > 0 or no_potential_cost else ""
	time_text = ""
	if minutes > 0:
		# TRANSLATORS: Total estimated game minutes to reach this target, including all rests.
		time_text = tr("约 {minutes} 游戏分钟").format({"minutes": minutes})
	elif minutes == 0:
		# TRANSLATORS: A lesson or practice with no rest. No game time passes.
		time_text = tr("不耗时")
	_resize()


func _caption(mode: Cost) -> String:
	if mode != Cost.INLINE or cost_text.is_empty():
		return word
	var parts: PackedStringArray = [word, cost_text]
	if not time_text.is_empty():
		parts.append(time_text)
	return tr(" · ").join(parts)


func _compact(mode: Cost) -> bool:
	return mode == Cost.DIAMOND and not time_text.is_empty()


func _time_px(mode: Cost) -> int:
	return COMPACT_PX if mode == Cost.SMALL_TIME or _compact(mode) else get_theme_default_font_size()


## The room the word and the price need, including the clickable cost line.
func wanted(mode: Cost = layout) -> Vector2:
	var font: Font = get_theme_default_font()
	var px: int = COMPACT_PX if _compact(mode) else get_theme_default_font_size()
	var wide: float = PAD + font.get_string_size(_caption(mode), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + PAD + 6.0
	if mode in [Cost.BELOW, Cost.SMALL_TIME] and not cost_text.is_empty():
		var cost: float = font.get_string_size(cost_text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		wide = maxf(wide, cost + PAD * 2.0)
		if time_text.is_empty():
			return Vector2(ceilf(wide), HEIGHT + COST_HEIGHT)
		var time_width: float = font.get_string_size(time_text, HORIZONTAL_ALIGNMENT_LEFT, -1, _time_px(mode)).x
		return Vector2(ceilf(maxf(wide, time_width + 8.0)), HEIGHT + COST_HEIGHT * 2.0)
	if mode == Cost.DIAMOND and not cost_text.is_empty():
		wide += GAP + DIAMOND * 2.0 + 4.0 + font.get_string_size(str(price), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		if _compact(mode):
			var minutes: float = font.get_string_size(time_text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			return Vector2(ceilf(maxf(wide, minutes + PAD * 2.0)), COMPACT_HEIGHT)
	return Vector2(ceilf(wide), HEIGHT)


func _resize() -> void:
	tooltip_text = cost_text if layout == Cost.DIAMOND else ""
	if is_inside_tree():
		custom_minimum_size = wanted()
		update_minimum_size()
	queue_redraw()


func _make_custom_tooltip(for_text: String) -> Object:
	var tip: Label = FocusTip.hover(for_text, self)
	tip.visible = not for_text.strip_edges().is_empty()
	return tip


func _draw() -> void:
	var font: Font = get_theme_default_font()
	var compact: bool = _compact(layout)
	var px: int = COMPACT_PX if compact else get_theme_default_font_size()
	var state: String = "disabled" if disabled else ("pressed" if get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED] else ("hover" if is_hovered() or has_focus() else "normal"))
	var role: BrushLook.Role = BrushLook.Role.MAIN if main else BrushLook.Role.SIDE
	var caption: String = _caption(layout)
	var words: float = font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var number: String = str(price)
	var content: float = words
	if layout == Cost.DIAMOND and not cost_text.is_empty():
		content += GAP + DIAMOND * 2.0 + 4.0 + font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var from: float = maxf(PAD, (size.x - 6.0 - content) * 0.5)
	var below: bool = layout in [Cost.BELOW, Cost.SMALL_TIME]
	var stroke := Vector2(size.x, HEIGHT if below else size.y)
	var span := Vector2(from, from + content)
	if compact:
		# Keep the brush solid behind both lines, including a longer duration.
		var inset: float = (size.x - font.get_string_size(time_text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) * 0.5
		span = Vector2(minf(span.x, inset), maxf(span.y, size.x - inset))
	(BrushLook.of(role, paper)[state] as BrushBox).paint(get_canvas_item(), Rect2(Vector2.ZERO, stroke), self, null, span)
	var ink: Color = UiPalette.LIGHT_TEXT if main or not paper else UiPalette.INK
	if disabled:
		ink = Color(UiPalette.INK_SOFT, 0.8) if paper else Color(UiPalette.LIGHT_TEXT, 0.45)
	var line: float = stroke.y * 0.5 if compact else stroke.y
	var base: float = roundf((line - font.get_ascent(px) - font.get_descent(px)) * 0.5 + font.get_ascent(px))
	draw_string(font, Vector2(roundf(from), base), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
	if cost_text.is_empty() or layout == Cost.INLINE:
		return
	if below:
		var cost_ink: Color = UiPalette.INK if paper else UiPalette.LIGHT_TEXT
		var y: float = base + (HEIGHT + COST_HEIGHT) * 0.5
		draw_string(font, Vector2(0.0, y), cost_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, px, ink if disabled else cost_ink)
		if not time_text.is_empty():
			draw_string(font, Vector2(0.0, y + COST_HEIGHT), time_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, _time_px(layout), UiPalette.INK_SOFT if paper else cost_ink)
		return
	if compact:
		draw_string(font, Vector2(0.0, base + line), time_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, px, ink)
	var c := Vector2(roundf(from + words + GAP + DIAMOND), roundf(line * 0.5))
	var fade: float = 0.5 if disabled else 1.0
	_diamond(c, DIAMOND + 1.5, Color(TeachTile.BLACK, fade))
	_diamond(c, DIAMOND, Color(TeachTile.GOLD_PALE, fade))
	draw_string(font, Vector2(c.x + DIAMOND + 4.0, base), number, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


func _diamond(c: Vector2, r: float, colour: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), colour)
