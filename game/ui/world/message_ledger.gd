class_name MessageLedger
extends ScrollContainer
## The journal's 山水行笺. The world prints into a bounded history, including
## while this page is closed. Only lay out rich text when the player reads it.

const Ink := HudArt.Ink
const Book := HudArt.Book
## ES2 hues on light paper. Toasts and combat retain the bright palette on dark wood.
const COLORS: Dictionary[StringName, Color] = {
	ColoredLine.HIR: HudArt.RED, ColoredLine.HIY: Color("94501c"),
	ColoredLine.HIC: Color("155b66"), ColoredLine.HIW: Color("241512"),
	ColoredLine.HIM: Color("893864"), ColoredLine.HIG: Color("266044"),
	ColoredLine.HIB: Color("354e89"), ColoredLine.CYN: Color("205454"),
	ColoredLine.RED: Color("772320"), ColoredLine.GRN: Color("345127"),
}

class Entry:
	extends RefCounted
	var line: String
	var color: StringName
	var spans: Array
	var tag: String
	var place: String
	var description: String


var entries: Array[Entry] = []
var _column := VBoxContainer.new()
var _well: PanelContainer
var _reveal: Tween
var _follow := true


func _init() -> void:
	name = "Ledger"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_to_group(PadSupport.SCROLL_GROUP)
	_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_column.add_theme_constant_override("separation", 1)
	add_child(_column)
	var bar := get_v_scroll_bar()
	bar.add_theme_stylebox_override("scroll", Book.box(Color("8865373b"), Color.TRANSPARENT, 0, 3))
	for key: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(key, Book.box(HudArt.RED, HudArt.FADE, 1, 3))
	bar.changed.connect(_follow_end)
	bar.value_changed.connect(_scrolled)


func mount(well: PanelContainer) -> void:
	_well = well
	well.add_theme_stylebox_override("panel", HudArt.margins(33, 82, 20, 20))
	well.draw.connect(_paper)
	visibility_changed.connect(_opened)


func append(entry: Entry) -> void:
	entries.append(entry)
	if entries.size() > SharedGameplayUI.MAX_LOG_LINES:
		entries.pop_front()
		if is_visible_in_tree():
			_drop_first()
	if is_visible_in_tree():
		_add_row(entry)
		_well.queue_redraw()


func _drop_first() -> void:
	var row := _column.get_child(0) as Control
	_column.remove_child(row)
	row.queue_free()
	for remaining: Control in _column.get_children():
		remaining.queue_redraw()
	if not _follow:
		scroll_vertical = maxi(0, scroll_vertical - int(row.size.y) - _column.get_theme_constant("separation"))


func clear() -> void:
	entries.clear()
	_clear_rows()
	if _well != null:
		_well.queue_redraw()


func _clear_rows() -> void:
	for row: Node in _column.get_children():
		_column.remove_child(row)
		row.queue_free()


func _opened() -> void:
	_clear_rows()
	if not is_visible_in_tree():
		return
	_follow = true
	for entry: Entry in entries:
		_add_row(entry)
	_follow_end()
	_well.queue_redraw()
	if _reveal != null:
		_reveal.kill()
	_reveal = _well.create_tween().set_parallel().set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_reveal.tween_property(_well, "modulate:a", 1.0, 0.29).from(0.0)
	_reveal.tween_property(_well, "scale", Vector2.ONE, 0.49).from(Vector2(0.72, 1))


func _follow_end() -> void:
	if _follow:
		scroll_vertical = int(ceilf(get_v_scroll_bar().max_value))


func _scrolled(value: float) -> void:
	var bar := get_v_scroll_bar()
	_follow = value + bar.page >= bar.max_value - 1.0


func _add_row(entry: Entry) -> void:
	var row := PanelContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_stylebox_override("panel", HudArt.margins(109, 10, 20, 10))
	row.draw.connect(_record.bind(row, entry))
	_column.add_child(row)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 3)
	row.add_child(body)
	if not entry.place.is_empty():
		var title := Label.new()
		title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.add_theme_font_override("font", GameTheme.brush_font())
		title.add_theme_font_size_override("font_size", GameTheme.brush_size(25))
		title.add_theme_color_override("font_color", HudArt.RED)
		title.text = entry.place
		body.add_child(title)
	var label := RichTextLabel.new()
	label.name = "Line"
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.fit_content = true
	label.scroll_active = false
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.bbcode_enabled = true
	label.add_theme_color_override("default_color", COLORS.get(entry.color, HudArt.PEN))
	label.add_theme_constant_override("line_separation", 4)
	label.text = marked_text(entry)
	body.add_child(label)


## Mark only the ranges captured when the line was read. Literal brackets in names
## and translated text cannot start tags. The lantern stroke has a dark backing.
static func marked_text(entry: Entry) -> String:
	var line := entry.line if entry.place.is_empty() else entry.description
	var out := ""
	var start := 0
	for span: Vector2i in entry.spans:
		out += line.substr(start, span.x - start).replace("[", "[lb]")
		out += "[bgcolor=#443222][color=#%s][u]%s[/u][/color][/bgcolor]" % [
			UiPalette.LANTERN.to_html(false), line.substr(span.x, span.y - span.x).replace("[", "[lb]")]
		start = span.y
	return out + line.substr(start).replace("[", "[lb]")


func _paper() -> void:
	var w := _well.size.x
	var h := _well.size.y
	HudArt.paper(_well)
	_well.draw_rect(Rect2(Vector2.ZERO, _well.size).grow(-9), Color("b7945d"), false)
	HudArt.seal(_well, Vector2(29, 23), tr("记"), 33)
	var title := tr(QuestPage.LOG_TITLE)
	var px := GameTheme.brush_size(36)
	var font := GameTheme.brush_font()
	var wide := minf(w - 170, font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	_well.draw_string(font, Vector2(74, 52), title, HORIZONTAL_ALIGNMENT_LEFT, wide, px, HudArt.PEN)
	var count := "· %d" % entries.size()
	_well.draw_string(GameTheme.text_font(), Vector2(92 + wide, 48), count, HORIZONTAL_ALIGNMENT_LEFT, 72, 18, HudArt.FADE)
	var hills := minf(235, w - wide - 185)
	HudArt.hills(_well, Rect2(w - hills - 12, 12, hills, 54))
	Book.line(_well, 22, 70, w - 44, HudArt.FADE)
	for y: int in range(94, int(h) - 14, 62):
		_well.draw_rect(Rect2(6, y - 1, 15, 4), HudArt.FADE)
		_well.draw_rect(Rect2(6, y - 1, 14, 2), HudArt.GOLD)
		_well.draw_circle(Vector2(21, y), 3, HudArt.PEN)


func _record(row: Control, entry: Entry) -> void:
	var h := row.size.y
	var w := row.size.x
	var stamp: Color = HudArt.RED if not entry.place.is_empty() else COLORS.get(entry.color, HudArt.JADE)
	if row.get_index() % 2 == 0:
		row.draw_rect(Rect2(0, 0, w - 10, h), Color("cc8f4121"))
	row.draw_rect(Rect2(90, 0, 1, h), Color("b79965"))
	Ink.diamond(row, Vector2(90, 22), 6, stamp)
	Ink.diamond(row, Vector2(90, 22), 3, HudArt.PAPER)
	row.draw_rect(Rect2(6, 9, 66, 27), stamp)
	row.draw_rect(Rect2(8, 11, 62, 23), Color("f8d698a0"), false)
	var px := Book.fitted(entry.tag, 62, 18)
	row.draw_string(GameTheme.brush_font(), Vector2(6, 28), entry.tag, HORIZONTAL_ALIGNMENT_CENTER, 66, px, HudArt.LIGHT)
	row.draw_rect(Rect2(5, h - 1, w - 16, 1), Color("a67f494b"))
