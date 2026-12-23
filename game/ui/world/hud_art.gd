class_name HudArt
extends RefCounted
## 山水行笺. All marks sit on the panels themselves so reflow, clipping and
## input stay with the existing widgets. Neither grain nor hills use game RNG.

const Ink := preload("res://ui/common/new_game_ink.gd")
const Book := preload("res://ui/common/settings_book_art.gd")
const BROWN := Color("654026")
const PAPER := Color("f6e7c4")
const RED := Color("a43521")
const PEN := Color("3e2d20")
const FADE := Color("87613b")
const GOLD := Color("e4ba72")
const LIGHT := Color("fff2d4")


static func margins(left: int, top: int, right: int, bottom: int) -> StyleBoxEmpty:
	var style := StyleBoxEmpty.new()
	style.content_margin_left = left
	style.content_margin_top = top
	style.content_margin_right = right
	style.content_margin_bottom = bottom
	return style


static func button(item: Button, primary: bool) -> void:
	BrushLook.dress(item, BrushLook.Role.MAIN if primary else BrushLook.Role.SIDE, false, GameTheme.HUD_CHIP_PAD)
	item.add_theme_font_size_override("font_size", GameTheme.BODY_SIZE)


static func paper(c: Control) -> void:
	var r := Rect2(Vector2.ZERO, c.size)
	c.draw_rect(Rect2(Vector2(1, 3), c.size), Color("2b160c89"))
	c.draw_rect(r.grow(1), Color("714726"))
	Ink.grad(c, r, Color("ead1a1"), Color("fff2ce"), true)
	c.draw_rect(r.grow(-3), Color("bb904f"), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 339
	for i: int in int(r.get_area() / 140):
		var pt := c.size * Vector2(rng.randf(), rng.randf())
		c.draw_rect(Rect2(pt, Vector2(rng.randi_range(1, 4), 1)), Color("96562820") if i % 2 else Color("fff9d254"))


static func hills(c: Control, area: Rect2) -> void:
	var w := int(area.size.x)
	var h := int(area.size.y)
	if w < 60:
		return
	c.draw_set_transform(area.position)
	c.draw_circle(Vector2(w * 0.72, h * 0.34), h * 0.22, RED)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.026
	for k: int in 3:
		noise.seed = 38 + k
		var color: Color = [Color("cdb283"), Color("a27a50"), BROWN][k]
		for i: int in range(0, w, 2):
			var y := roundf(h * (0.48 + k * 0.16 + noise.get_noise_1d(i) * 0.25 + sin(i * 0.088 + k * 1.7) * 0.09))
			color.a = clampf(float(i) / w * 2.3, 0, 1)
			c.draw_rect(Rect2(i, y, 2, h - y), color)
			if k == 2 and i % 8 == 0 and i > 30:
				for j: int in 4:
					c.draw_rect(Rect2(i - j, y - 7 + j * 2, 2 * j + 1, 2), color)
	for pt: Vector2 in [Vector2(w * 0.35, h * 0.27), Vector2(w * 0.44, h * 0.17)]:
		for j: int in 3:
			for side: int in [-1, 1]:
				c.draw_rect(Rect2(pt.x + side * 2 * j, pt.y - j, 2, 1), BROWN)
	c.draw_set_transform(Vector2.ZERO)


## The slip a question is asked on and a word is told on: a sheet with its corner tiles, the
## hills along its foot, over whatever it lies on.
static func slip(c: Control) -> void:
	var w := c.size.x
	var h := c.size.y
	if w < 40 or h < 40:
		return
	for spread: int in [3, 7, 11]:
		c.draw_rect(Rect2(0, 5, w, h).grow(spread), Color("170e0a3b"))
	paper(c)
	var tint := Color("a2703c")
	c.draw_rect(Rect2(Vector2.ZERO, c.size).grow(-9), tint, false)
	for x: float in [14.0, w - 14]:
		for y: float in [14.0, h - 14]:
			c.draw_rect(Rect2(x - 5, y - 5, 10, 10), tint, false)
			Ink.diamond(c, Vector2(x, y), 2.5, UiPalette.LACQUER)
	_ranges(c, w, h)


static func _ranges(c: Control, w: float, h: float) -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.018
	var layers := [Color("dac296"), Color("c2a073"), Color("9b744d"), Color("6b482f")]
	for k: int in layers.size():
		noise.seed = 433 + 51 * k
		var tone: Color = layers[k]
		for x: int in range(10, int(w) - 11, 2):
			var high := smoothstep(w * 0.24, w * 0.5, absf(x - w * 0.5)) * clampf((w - 300) / 165, 0.16, 1.0)
			var crest := 0.87 + noise.get_noise_1d(x) * 0.5 + sin(0.067 * x + k) * 0.12
			var y := h - 10 - roundf((5 + high * 55) * (1 - k * 0.209) * crest)
			c.draw_rect(Rect2(x, y, 2, h - 10 - y), tone)
			if k > 1 and high > 0.32 and (int(y) * 7 + x * 11) % 33 < 4:
				for n: int in 4:
					c.draw_rect(Rect2(x - n, y - 7 + n * 2, n * 2 + 1, 2), tone)
		if k < 3:
			Ink.grad(c, Rect2(10, h - 49 + k * 10, w - 20, 39 - k * 10), Color("ffefc700"), Color("ffefc7ac"), true)


static func seal(c: Control, at: Vector2, word: String, dim: int) -> void:
	c.draw_rect(Rect2(at, Vector2.ONE * dim), RED)
	c.draw_rect(Rect2(at + Vector2.ONE * 2, Vector2.ONE * (dim - 4)), Color("ffdfa0"), false)
	c.draw_string(GameTheme.brush_font(), at + Vector2(0, dim * 0.79), word, HORIZONTAL_ALIGNMENT_CENTER, dim, dim - 5, LIGHT)


static func banner(c: Control) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 197
	for j: int in range(0, int(c.size.y), 2):
		var edge := absf(float(j) / c.size.y - 0.5)
		var left := rng.randf_range(-4, 0) + edge * 3
		var right := c.size.x - rng.randf_range(0, 13) - edge * 19
		c.draw_rect(Rect2(left, j, right - left, 2), Color("1c120cce"))
		c.draw_rect(Rect2(right, j, rng.randi_range(2, 15), 1), Color("20150ec0"))
	Book.line(c, 16, c.size.y - 4, c.size.x - 45, GOLD)


## `label`'s words in `colour`; nothing done while they are (a row refreshed every frame).
static func tint(label: Label, colour: Color) -> void:
	if not label.has_theme_color_override("font_color") or label.get_theme_color("font_color") != colour:
		label.add_theme_color_override("font_color", colour)


const NOTE_MARK := Vector2(18, 12)


static func note(row: Control) -> void:
	Ink.diamond(row, NOTE_MARK, 7, RED)
	Ink.diamond(row, NOTE_MARK, 3, PAPER)


## The heading scrolls with its numbers even when the rest of the card is taller than the screen.
static func heading(c: Control, hero: Texture2D) -> void:
	var r := Rect2(Vector2.ZERO, c.size)
	Ink.grad(c, r, Color("6b4329"), Color("915f3a"), true)
	c.draw_rect(r.grow(-3), Color("b9925c"), false)
	var p := Vector2(41, roundf(c.size.y * 0.5))
	c.draw_circle(p, 35, Color("5a3822"))
	c.draw_circle(p, 33, Color("f0cf92"))
	c.draw_circle(p + Vector2(11, -11), 16, Color("c64f30"))
	if hero != null:
		c.draw_texture_rect(hero, Rect2(p - Vector2.ONE * 28, Vector2.ONE * 56), false)
	c.draw_arc(p, 32, 0, TAU, 100, BROWN, 5, true)
	c.draw_arc(p, 33, 0, TAU, 100, GOLD, 2, true)
	for side: int in [-1, 1]:
		Ink.diamond(c, p + Vector2(33 * side, 0), 4, GOLD)
	Ink.diamond(c, p + Vector2(0, 33), 6, RED)
	Ink.diamond(c, p + Vector2(0, 33), 3, LIGHT)
