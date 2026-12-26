class_name PairCell
extends StatCell
## A number as a pair (角色页重做, DECISIONS「角色页」): its name at the left of its cell and its
## value at the right, a faint row of dots between, so a column of them lines up on both sides.
## `text` stays the whole line ("定力 30": what the keys' tip, the log and the suites read); the
## label's own words are not drawn, the cell draws the two halves itself.

const PAD: float = 3.0

var pair_name: String = ""
var pair_value: String = ""
var name_colour: Color = HudArt.PEN
var value_colour: Color = HudArt.BROWN
## Dots from the name to the value (a wide row); off for a narrow cell.
var leader: bool = true
## Lit with what it names (a gift's ray).
var lit: bool = false:
	set(value):
		if lit != value:
			lit = value
			queue_redraw()


func _init(node_name: String) -> void:
	super(node_name)
	clip_text = true
	set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_color_override("font_color", Color(0, 0, 0, 0))
	add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))


func show_pair(p_name: String, p_value: String, hint: String) -> void:
	pair_name = p_name
	pair_value = p_value
	show_stat("%s %s" % [p_name, p_value], hint)
	queue_redraw()


## A whole line in the shown language ("可用潜能 70 / 100"), parted where its number starts.
## `after` is said with the line (the cell's text) and drawn elsewhere by the page.
func show_line(line: String, hint: String, after: String = "") -> void:
	var at: int = -1
	for index: int in line.length():
		if line[index].is_valid_int():
			at = index
			break
	pair_name = line if at <= 0 else line.substr(0, at).strip_edges()
	pair_value = "" if at <= 0 else line.substr(at)
	show_stat(line + after, hint)
	queue_redraw()


## The leader is spare space for a change. Never shorten either half for it.
func gap() -> Rect2:
	var font := get_theme_font("font")
	var px := get_theme_font_size("font_size")
	var left := PAD + font.get_string_size(pair_name, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 4
	var right := size.x - PAD - font.get_string_size(pair_value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x - 4
	return Rect2(left, 0, maxf(0, right - left), size.y)


func _draw() -> void:
	super()
	var font: Font = get_theme_font(&"font")
	var px: int = get_theme_font_size(&"font_size")
	# A long translated gift still needs its number beside it on a narrow leaf.
	if font.get_string_size(pair_name + pair_value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 2 * PAD + 8 > size.x:
		px = 12
	var base: float = roundf((size.y - font.get_height(px)) * 0.5 + font.get_ascent(px))
	var value_wide: float = font.get_string_size(pair_value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var room: float = maxf(1.0, size.x - value_wide - PAD * 2.0 - (8.0 if not pair_value.is_empty() else 0.0))
	var name_wide: float = minf(room, font.get_string_size(pair_name, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	draw_string(font, Vector2(PAD, base), pair_name, HORIZONTAL_ALIGNMENT_LEFT, room, px, HudArt.RED if lit else name_colour)
	if pair_value.is_empty():
		return
	var value_at: float = size.x - PAD - value_wide
	draw_string(font, Vector2(value_at, base), pair_value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, HudArt.RED if lit else value_colour)
	if leader:
		var x: float = PAD + name_wide + 8.0
		while x < value_at - 8.0:
			draw_rect(Rect2(x, base - 3.0, 2.0, 2.0), Color(HudArt.FADE, 0.34))
			x += 8.0
