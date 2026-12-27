class_name TeachTile
extends Button

## A master's entry on the 武学谱: the same slip the player reads in 武学, with the price of
## the next level on the right. The whole row takes focus. Reading it never buys the lesson.
signal pointed(tile: TeachTile)
signal chosen(tile: TeachTile)

const INK := Color("2b190f")
const THIN := Color("8c6a4c")
const LIGHT := Color("fff6de")
const PAPER := Color("f3e6c6")
const PAPER_SHADE := Color("b99f73")
const DEEP := Color("3a2416")
const BLACK := Color("0d0a0a")
const GOLD := Color("d9a441")
const GOLD_PALE := Color("f6dc8f")
const RED := Color("b5301c")

const INDENT: float = 28.0
const DOTS: float = 14.0
const SMALL: int = 14
const LESSON_GAP: float = 8.0
const LESSON_PAD: float = 5.0


## Say what the number counts. The longest translated names can use more than the two
## lines of a fixed-height 武学 slip, so let those slips grow with their name.
class Slip extends MartialChartNode:
	var _long: TextParagraph
	var _drawing_long: bool = false

	func _number() -> String:
		return tr("%d 级") % entry.level if entry.level > 0 else ""

	func fit(width: float) -> void:
		_long = null
		setup(entry, Style.SCROLL, false, width)
		if plaque_width(width) > width:
			_long = TextParagraph.new()
			_long.width = maxf(1.0, _name_room(width))
			_long.break_flags = TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE | TextServer.BREAK_MANDATORY
			_long.add_string(tr(entry.name), _font(), WRAPPED_SIZE)
			custom_minimum_size.y = maxf(PLAQUE_SIZE.y, ceilf(_long.get_size().y) + 6.0)
			size.y = custom_minimum_size.y

	func _name_text() -> String:
		return "" if _drawing_long else super._name_text()

	func _draw_plaque(hot: bool) -> void:
		if hot:
			draw_rect(Rect2(13, 6, size.x - 20, size.y - 12), UiPalette.STROKE_INK)
		_drawing_long = _long != null
		super._draw_plaque(hot)
		_drawing_long = false
		if _long != null:
			_long.draw(get_canvas_item(), Vector2(26, (size.y - _long.get_size().y) * 0.5), _text_colour())


var tile: TeachBoard.Tile
var plaque := Slip.new()
var picked: bool = false
var related: bool = false
var required: bool = false
var preview: bool = false
var rose: int = 0:
	set(value):
		if rose == value:
			return
		rose = value
		if rose == 0:
			_end_glint()
		queue_redraw()

## Only a paid quote has a lesson label. The amount and its unit stay together.
var lesson: String = ""
var lesson_rect := Rect2()
## The price or status, replaced by the planned level during 「请师父安排」.
var figure: String = ""
var figure_rect := Rect2()
var _price: String = ""
var _ahead: String = ""
var _px: int
var _tag_width: float = 0.0
var _glint: Tween
var _light: float = 0.0:
	set(value):
		_light = value
		plaque.flash = value
		plaque.queue_redraw()


func _init() -> void:
	set_meta(ResponsivePanelLayout.OWN_MINIMUM, true)
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	flat = true
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["focus", "normal", "hover", "pressed", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_child(plaque)
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plaque.focus_mode = Control.FOCUS_NONE
	focus_entered.connect(func() -> void:
		pointed.emit(self)
		queue_redraw())
	pressed.connect(func() -> void: chosen.emit(self))
	for change: Signal in [focus_exited, mouse_entered, mouse_exited]:
		change.connect(queue_redraw)
	hidden.connect(_end_glint)


func show_entry(shown: TeachBoard.Tile, entry: MartialChart.Entry) -> void:
	tile = shown
	plaque.entry = entry
	_price = _quote()
	_ahead = tr("学到 {level} 级").format({"level": tile.arranged}) if tile.arranged > tile.level else ""
	queue_redraw()


func _quote() -> String:
	lesson = ""
	if tile.mark == TeachBoard.Mark.LOCKED:
		return tr("暂不能学")
	if tile.mark == TeachBoard.Mark.TOP:
		var capped: bool = tile.quote != null and tile.quote.bound in [LearnQuote.Bound.EXPERIENCE, LearnQuote.Bound.TEACHER, LearnQuote.Bound.BETRAYAL, LearnQuote.Bound.NOT_DIRECT]
		return tr("已到上限") if capped and not tile.worn and not tile.parched and not tile.needs_sitting else tr("暂不能学")
	if tile.offer != null and not tile.paid:
		return tr("可自练")
	if tile.short > 0:
		return tr("还差 %d 潜能") % tile.short
	if not tile.paid:
		return tr("潜能不足")
	if tile.price <= 0:
		return tr("师授")
	# TRANSLATORS: Short labels before the separate price for a first or subsequent lesson.
	lesson = tr("入门", "lesson") if tile.level == 0 else tr("师授", "lesson")
	return tr("%d 潜能", "lesson") % tile.price


func highlight(selected: bool, linked: bool, need: bool) -> void:
	picked = selected
	related = linked
	required = need
	plaque.chosen = picked
	plaque.modulate = Color(1.0, 1.0, 1.0, 0.65) if tile.mark == TeachBoard.Mark.LOCKED and not picked else Color.WHITE
	plaque.queue_redraw()
	queue_redraw()


## Keep the name, level and price whole. If shortening the dotted leader and using the
## smaller price still cannot fit them together, the price goes on a line of its own.
func fit(width: float, branch: bool) -> float:
	var indent: float = INDENT if branch else 0.0
	var room: float = width - indent
	var font: Font = get_theme_default_font()
	_tag_width = ceilf(font.get_string_size("+%d" % rose, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL).x) + 12.0 if rose > 0 else 0.0
	var planned: bool = preview and not _ahead.is_empty()
	figure = _ahead if planned else _price
	lesson_rect = Rect2()
	if not planned and not lesson.is_empty():
		lesson_rect.size.x = ceilf(font.get_string_size(lesson, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL).x) + LESSON_PAD * 2.0
		lesson_rect.size.y = ceilf(font.get_height(SMALL)) + 4.0
		room -= lesson_rect.size.x + LESSON_GAP
	_px = get_theme_default_font_size()
	var wide: float = ceilf(font.get_string_size(figure, HORIZONTAL_ALIGNMENT_LEFT, -1, _px).x)
	var slip: float = room - wide - _tag_width - DOTS
	if slip < 125.0 or plaque.plaque_width(slip) > slip:
		_px = SMALL
		wide = ceilf(font.get_string_size(figure, HORIZONTAL_ALIGNMENT_LEFT, -1, _px).x)
		slip = room - wide - _tag_width - DOTS
	var separate: bool = slip < 104.0 or plaque.plaque_width(slip) > slip
	if separate:
		slip = width - indent
	var usual: float = 177.0 if tile.level > 0 else (154.0 if branch else 164.0)
	plaque.position = Vector2(indent, 0)
	plaque.fit(minf(slip, maxf(usual, plaque._single_width())))
	var height: float = plaque.size.y
	var line: float = ceilf(font.get_height(_px)) + 4.0 if separate else height
	figure_rect = Rect2(width - wide - _tag_width, height if separate else 0.0, wide, line)
	if lesson_rect.has_area():
		lesson_rect.position = Vector2(figure_rect.position.x - LESSON_GAP - lesson_rect.size.x, roundf(figure_rect.get_center().y - lesson_rect.size.y * 0.5))
	queue_redraw()
	return figure_rect.end.y


func light_gain() -> void:
	if rose <= 0 or not is_visible_in_tree() or GameContent.catalog().pacing().feel.menu_fade_seconds <= 0.0:
		return
	_end_glint()
	_light = 1.0
	_glint = create_tween()
	_glint.tween_property(self, "_light", 0.0, 0.56)


func _end_glint() -> void:
	if _glint != null and _glint.is_valid():
		_glint.kill()
	_glint = null
	_light = 0.0


## A reason cut short by the page is available in full. Godot asks even for an empty tip.
func _make_custom_tooltip(for_text: String) -> Object:
	var tip: Label = FocusTip.hover(for_text, self)
	tip.visible = not for_text.strip_edges().is_empty()
	return tip


func _draw() -> void:
	if tile == null or figure.is_empty():
		return
	if (is_hovered() or has_focus()) and not picked:
		draw_rect(Rect2(Vector2(0, 1), size - Vector2(0, 2)), Color("b8843e2c"))
	if related and not picked:
		draw_rect(plaque.get_rect().grow(-1), Color("cc8b302b"))
		draw_rect(plaque.get_rect().grow(-1), UiPalette.LACQUER if required else Color("ae702f"), false, 2.0 if required else 1.0)
	var font: Font = get_theme_default_font()
	var base: float = roundf(figure_rect.get_center().y + (font.get_ascent(_px) - font.get_descent(_px)) * 0.5)
	var dull: bool = tile.mark in [TeachBoard.Mark.LOCKED, TeachBoard.Mark.TOP]
	var ink: Color = UiPalette.INK_SOFT if dull else UiPalette.INK
	if (picked and not dull) or (preview and not _ahead.is_empty()):
		ink = UiPalette.LACQUER
	draw_string(font, Vector2(figure_rect.position.x, base), figure, HORIZONTAL_ALIGNMENT_LEFT, -1, _px, ink)
	var stop: float = figure_rect.position.x
	if lesson_rect.has_area():
		stop = lesson_rect.position.x
		var label_y: float = roundf(lesson_rect.get_center().y + (font.get_ascent(SMALL) - font.get_descent(SMALL)) * 0.5)
		draw_rect(lesson_rect, Color(UiPalette.STROKE_WASH, 0.65))
		draw_string(font, Vector2(stop, label_y), lesson, HORIZONTAL_ALIGNMENT_CENTER, lesson_rect.size.x, SMALL, DEEP)
	var dot: float = plaque.get_rect().end.x + 7.0
	while figure_rect.position.y == 0.0 and dot < stop - 6.0:
		draw_rect(Rect2(dot, base - 4, 2, 2), Color("98765199"))
		dot += 7.0
	if rose > 0:
		var tag := Rect2(size.x - _tag_width + 4.0, figure_rect.get_center().y - 9.0, _tag_width - 4.0, 18.0)
		draw_rect(tag, RED)
		draw_string(font, Vector2(tag.position.x, tag.get_center().y + (font.get_ascent(SMALL) - font.get_descent(SMALL)) * 0.5), "+%d" % rose, HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, SMALL, LIGHT)
