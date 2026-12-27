class_name TeachHeading
extends Control

## The chosen skill stays by its quote while the chart above scrolls. The link only
## moves focus. The label and price buttons take precedence over the optional art.
var title := Label.new()
var note := Label.new()
var link := TeachPlate.new()
var target: StringName
var _picture: Texture2D
var _art: bool
var _full_link: String
var _hint: String
var _icon: float
var _layout: Array = []


class Legend extends Control:
	## Same marks as MartialChartNode. Leave room beside the potential for the cost
	## stroke after a lesson; on narrow paper the names and links stand on their own.
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func _draw() -> void:
		var font: Font = get_theme_default_font()
		var px: int = get_theme_default_font_size()
		var basic: String = tr("基本功")
		var art: String = tr("门派功法")
		var step: float = font.get_string_size(basic, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 45.0
		var span: float = step + 16.0 + font.get_string_size(art, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		if span > size.x - 94.0:
			return
		var x: float = roundf((size.x - span + 84.0) * 0.5)
		var y: float = roundf(size.y * 0.5)
		var base: float = roundf(y + (font.get_ascent(px) - font.get_descent(px)) * 0.5)
		var ink: Color = get_theme_color("font_color", "MutedLabel")
		draw_rect(Rect2(x - 4, y - 4, 8, 8), ink)
		draw_string(font, Vector2(x + 13, base), basic, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
		x += step
		draw_colored_polygon(PackedVector2Array([Vector2(x, y - 6), Vector2(x + 6, y), Vector2(x, y + 6), Vector2(x - 6, y)]), ink)
		draw_string(font, Vector2(x + 13, base), art, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


func _init() -> void:
	name = "Pointed"
	set_meta(ResponsivePanelLayout.OWN_MINIMUM, true)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for label: Label in [title, note]:
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
	note.theme_type_variation = &"MutedLabel"
	link.name = "ViewRelated"
	link.main = false
	link.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_child(link)


func show_skill(tile: TeachBoard.Tile, other: TeachBoard.Tile, hint: String) -> void:
	_art = tile.art
	var inks := BattlePictures.Inks.new(TeachTile.GOLD_PALE, TeachTile.GOLD, TeachTile.LIGHT) if _art else BattlePictures.Inks.new(TeachTile.INK, TeachTile.THIN, TeachTile.LIGHT)
	_picture = BattlePictures.shared().texture(tile.picture, inks)
	target = other.skill_id if other != null else &""
	# TRANSLATORS: View this related skill on the same teacher's chart. No lesson is bought.
	_full_link = tr("查看{skill}").format({"skill": tr(other.skill.display_name)}) if other != null else ""
	_hint = hint
	_layout.clear()
	queue_redraw()


func _height(label: Label, words: String, width: float) -> float:
	var font: Font = label.get_theme_font("font")
	var px: int = label.get_theme_font_size("font_size")
	var flags: int = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	var height: float = font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, maxf(1.0, width), px, -1, flags).y
	return height + maxf(0, roundf(height / font.get_height(px)) - 1) * label.get_theme_constant("line_spacing")


## Give the name, the link and the most useful sentence the width that is actually
## left. A translated long name can have the second line too.
func fit(width: float, room: float, heads: Array[String]) -> void:
	if width <= 0 or heads.is_empty():
		return
	var key: Array = [width, room, title.get_theme_font_size("font_size"), heads[0]]
	if key == _layout:
		return
	_layout = key
	var line: float = _height(title, heads[-1], width)
	var inset: float = 0.0
	var right: float = 0.0
	link.visible = not target.is_empty()
	if link.visible:
		link.word = _full_link
		if link.wanted().x > width * 0.4:
			link.word = tr("查看关联")
		link.size = link.wanted()
		right = link.size.x + 10.0
	_icon = 44.0 if width >= 500.0 and room >= 48.0 else 0.0
	if _icon > 0.0:
		inset = _icon + 10.0
	var left: float = maxf(1.0, width - inset - right)
	# Keep a long translated skill name above both quotes, even at maximum UI scale.
	if _height(title, heads[-1], left) + 5.0 > room:
		_icon = 0.0
		inset = 0.0
		if link.visible:
			link.word = tr("查看关联")
			link.size = link.wanted()
			right = link.size.x + 10.0
		left = maxf(1.0, width - right)
	var title_height: float = _height(title, heads[0], left)
	var full: bool = title_height <= maxf(line, room - 5.0)
	title.text = heads[0] if full else heads[-1]
	if not full:
		title_height = _height(title, title.text, left)
	var note_height: float = 0.0 if _hint.is_empty() else _height(note, _hint, left)
	note.visible = note_height > 0.0 and title_height + note_height + 7.0 <= room
	note.text = _hint
	var words: float = title_height + (note_height + 2.0 if note.visible else 0.0)
	var body: float = maxf(maxf(words, _icon), link.size.y if link.visible else 0.0)
	var tall: float = body + clampf(room - body, 1.0, 5.0)
	title.position = Vector2(inset, floorf((tall - words) * 0.5) + 1.0)
	title.size = Vector2(left, title_height)
	if note.visible:
		note.position = title.position + Vector2(0, title_height + 2.0)
		note.size = Vector2(left, note_height)
	if link.visible:
		link.position = Vector2(width - link.size.x, floorf((tall - link.size.y) * 0.5))
	custom_minimum_size.y = tall
	queue_redraw()


func _draw() -> void:
	draw_line(Vector2.ZERO, Vector2(size.x, 0), Color("ad895d"))
	if _icon <= 0.0 or _picture == null:
		return
	var box := Rect2(0, roundf((size.y - _icon) * 0.5) + 1.0, _icon, _icon)
	draw_rect(box, TeachTile.GOLD if _art else TeachTile.PAPER_SHADE)
	draw_rect(box.grow(-2), TeachTile.DEEP if _art else TeachTile.PAPER)
	draw_texture_rect(_picture, box.grow(-2), false)
