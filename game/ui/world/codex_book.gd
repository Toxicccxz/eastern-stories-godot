extends Control
## 江湖图志. The stationary binding sits behind the two independent scrolling columns.
const Ink := preload("res://ui/common/new_game_ink.gd")
const Art := preload("res://ui/common/settings_book_art.gd")
const DARK := Color("30231a")
const FADE := Color("7c572f")
const GOLD := Color("d2af6c")
const RED := Color("9f3221")
const BROWN := Color("6b4428")
const PAPER := Color("f8eac9")
const RIM := Color("b0884f")

var split: int = 281
var section: String = ""
var index: String = ""


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	if size.x < split + 90 or size.y < 145:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 886
	Ink.grad(self, Rect2(Vector2.ZERO, size), Color("6e4429"), Color("95623b"), true)
	for y: int in range(0, 89, 18):
		for x: int in range(y % 36, int(size.x), 36):
			for radius: int in [6, 12, 17]:
				draw_arc(Vector2(x, y), radius, -PI, 0, 14, Color("e0c48019"))
	draw_rect(Rect2(Vector2.ZERO, size).grow(-4), GOLD, false)
	var leaf := Rect2(9, 62, size.x - 18, size.y - 72)
	for n: int in [5, 3, 1]:
		var edge := Rect2(leaf.position + Vector2(0, n), leaf.size)
		draw_rect(edge.grow(1), Color("674926"))
		draw_rect(edge, Color("d3b884"))
	Ink.grad(self, leaf, Color("efdbb3"), Color("fff5d8"), true)
	Ink.grad(self, Rect2(9, 62, split - 9, leaf.size.y), Color("f4e3bf"), Color("dcc297"))
	for i: int in 5000:
		var spot := leaf.position + leaf.size * Vector2(rng.randf(), rng.randf())
		draw_rect(Rect2(spot, Vector2(rng.randi_range(1, 4), rng.randi_range(1, 2))), Color("8d4e1511") if i % 2 else Color("ffffff2f"))
	for side: int in [-1, 1]:
		Ink.grad(self, Rect2(split, 62, 40 * side, leaf.size.y), Color("5f301a6b"), Color("5f301a00"))
	draw_rect(Rect2(split - 2, 62, 4, leaf.size.y), Color("6a3f23"))
	for y: int in range(92, int(size.y) - 17, 59):
		for x: int in [-9, 9]:
			draw_circle(Vector2(split + x, y), 4, DARK)
		draw_rect(Rect2(split - 10, y - 2, 20, 5), Color("9f7646"))
		draw_rect(Rect2(split - 10, y - 2, 20, 3), Color("fff2c8"))
	_rim(Rect2(18, 71, split - 36, leaf.size.y - 18))
	_rim(Rect2(split + 19, 71, size.x - split - 37, leaf.size.y - 18))
	Art.line(self, 28, 114, split - 57, RIM)
	draw_set_transform(Vector2(29, 14), 0, Vector2.ONE * 0.79)
	Ink.chop(self)
	draw_set_transform(Vector2.ZERO)
	_heading(tr("江湖图志"), Rect2(62, 0, split - 82, 62), GameTheme.brush_font(), 39 if GameTheme.brush_hand else 22, PAPER)
	var boxes := _directory_boxes()
	_heading(section, boxes[0], GameTheme.text_font(), GameTheme.BODY_SIZE, BROWN)
	_heading(index, boxes[1], GameTheme.text_font(), GameTheme.BODY_SIZE, FADE)


## Leave the section its full name. On a narrow leaf the counter can shrink,
## then sit under the name inside the same band above the directory.
func _directory_boxes() -> Array[Rect2]:
	var font := GameTheme.text_font()
	var room := split - 32 - 35
	for px: int in [GameTheme.BODY_SIZE, 12]:
		var width := ceilf(font.get_string_size(index, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
		var left := room - width - 5
		if font.get_string_size(section, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= left:
			return [Rect2(32, 72, left, 40), Rect2(split - 35 - width, 72, width, 40)]
	return [Rect2(32, 72, room, 24), Rect2(32, 96, room, 16)]


func _heading(value: String, rect: Rect2, font: Font, height: int, color: Color) -> void:
	while height > 12 and (font.get_height(height) > rect.size.y or font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x > rect.size.x):
		height -= 1
	var baseline: float = rect.get_center().y + (font.get_ascent(height) - font.get_descent(height)) / 2
	draw_string(font, Vector2(rect.position.x, roundf(baseline)), value, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, height, color)


func _rim(rect: Rect2) -> void:
	draw_rect(rect, RIM, false)
	for x: int in [-1, 1]:
		for y: int in [-1, 1]:
			var direction := Vector2(x, y)
			var corner := rect.get_center() + (rect.size * 0.5 - Vector2(7, 7)) * direction
			draw_rect(Rect2(corner - Vector2(7, 7), Vector2(14, 14)), RIM, false)
			Ink.diamond(self, corner, 4, RIM)


static func button(item: Button, tab: bool) -> void:
	item.set_meta(TitleMenuFx.NO_ARROW, true)
	if tab:
		BrushLook.dress(item, BrushLook.Role.TAB, false, Vector4(9, 4, 9, 4))
	else:
		BrushLook.dress_ruled(item, true, Vector4(9, 2, 12, 2))
	item.add_theme_constant_override("h_separation", 10)
	item.add_theme_constant_override("icon_max_width", 40)
	item.add_theme_font_size_override("font_size", 18)
	item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


static func bar(scroll: ScrollContainer) -> void:
	var vertical := scroll.get_v_scroll_bar()
	vertical.add_theme_stylebox_override("scroll", Art.box(Color("94653025"), Color.TRANSPARENT, 0, 3))
	for style: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		vertical.add_theme_stylebox_override(style, Art.box(RED, FADE, 1, 3))


## A silk bookmark in the right margin of the tab and its directory row.
static func ribbon(c: Button) -> void:
	var x := c.size.x - 7.0
	var tail := PackedVector2Array([Vector2(x - 4, 1), Vector2(x + 4, 1), Vector2(x + 4, 19), Vector2(x, 15), Vector2(x - 4, 19)])
	c.draw_colored_polygon(tail, RED)
	c.draw_polyline(tail, GOLD, 1.0, true)
	Ink.diamond(c, Vector2(x, 8), 3, PAPER)


static func rule(c: Control, progress: float) -> void:
	Art.line(c, 3, 4, c.size.x - 7, RIM)
	c.draw_rect(Rect2(0, 3, 78, 3), RED)
	Ink.diamond(c, Vector2(80, 4), 5, RED)
	if progress >= 1.0 or c.size.x < 40:
		return
	# A narrow gilt scroll opens below the heading, leaving the text and seal clear.
	var alpha := smoothstep(0.0, 0.10, progress) * (1.0 - smoothstep(0.63, 1.0, progress))
	var end := 12 + (c.size.x - 18) * (1.0 - pow(1.0 - progress, 3))
	c.draw_rect(Rect2(5, 0, end - 5, 9), Color(RED, alpha))
	c.draw_rect(Rect2(5, 2, end - 5, 5), Color(GOLD, alpha))
	for x: int in range(17, int(end) - 5, 18):
		Ink.diamond(c, Vector2(x, 4), 3, Color(PAPER, alpha))
	for x: float in [5.0, end]:
		c.draw_rect(Rect2(x - 3, -5, 6, 19), Color(BROWN, alpha))
		c.draw_rect(Rect2(x - 2, -3, 4, 15), Color(GOLD, alpha))
		c.draw_rect(Rect2(x, 0, 1, 9), Color(PAPER, alpha))
