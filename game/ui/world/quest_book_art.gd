extends RefCounted
## Cloth, paper and pen strokes on the travel book.
const Ink := preload("res://ui/common/new_game_ink.gd")
const BROWN := Color("6b4428")
const NIGHT := Color("2f1a10")
const PALE := Color("ffefcf")
const DARK := Color("31251b")
const TEA := Color("72502d")
const BRASS := Color("b68b50")
const GOLD := Color("e2bf79")
const CIN := Color("a13421")


static func fade(at: float) -> float:
	return 1.0 - smoothstep(0.6, 1.0, at)


static func tick(c: Control, pt: Vector2, at: float, tint: Color) -> void:
	var start := pt + Vector2(-8, -1)
	var turn := pt + Vector2(-2, 6)
	var end := pt + Vector2(10, -8)
	var ink := Color(tint, fade(at))
	c.draw_line(start, start.lerp(turn, minf(at / 0.14, 1.0)), ink, 3.4, true)
	if at > 0.14:
		c.draw_line(turn, turn.lerp(end, minf((at - 0.14) / 0.28, 1.0)), ink, 2.5, true)


## A single loop with a short overlap where the brush lifts off. Flatten the
## shoulders of a wide loop to keep the first and last characters clear.
static func circle(c: Control, pt: Vector2, radius: Vector2, at: float, tint: Color) -> void:
	if at <= 0.0 or at >= 1.0:
		return
	var path := PackedVector2Array()
	var end := minf(at * 2.5, 1.0)
	for i: int in 49:
		var angle := -1.1 + 6.85 * end * float(i) / 48.0
		var p := Vector2.from_angle(angle)
		if radius.x > 20:
			p = p.sign() * Vector2(sqrt(absf(p.x)), sqrt(absf(p.y)))
		path.append(pt + p * radius + Vector2(0, p.x * -1.5 + sin(angle * 2.7) * 0.8))
	c.draw_polyline(path, Color(tint, fade(at)), 2.2, true)


static func rule(c: Control, x: float, y: float, w: float, tint: Color) -> void:
	c.draw_rect(Rect2(x, y, w, 1), tint)
	for end: float in [x, x + w]:
		Ink.diamond(c, Vector2(end, y), 3, tint)


static func binding(c: Control, split: float, title: String) -> void:
	var h: float = c.size.y
	if c.size.x <= split + 42 or h < 120:
		return
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color("653d23"))
	var sheet := Rect2(split, 0, c.size.x - split, h).grow(-2)
	Ink.grad(c, sheet, Color("f2deb7"), Color("fff5db"), true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 553
	for i: int in 5300:
		var spot := sheet.position + sheet.size * Vector2(rng.randf(), rng.randf())
		c.draw_rect(Rect2(spot, Vector2(rng.randi_range(1, 4), 1)), Color("90603312") if i % 2 else Color("fffff44a"))
	var rim := sheet.grow(-8)
	var tint := Color("b58a4cbb")
	c.draw_rect(rim, tint, false, 1)
	for a: float in [rim.position.x + 5, rim.end.x - 5]:
		for b: float in [rim.position.y + 5, rim.end.y - 5]:
			c.draw_rect(Rect2(a - 5, b - 5, 10, 10), tint, false, 1)
			Ink.diamond(c, Vector2(a, b), 2.3, tint)
	var cloth := Rect2(0, 0, split, h)
	Ink.grad(c, cloth, Color("9c633b"), Color("6e4429"), true)
	for y: int in range(12, int(h) - 2, 9):
		for x: int in range(13 + (y % 18), int(split) - 11, 27):
			for radius: float in [4, 8, 12]:
				c.draw_arc(Vector2(x, y), radius, -PI, 0, 18, Color("d9cf9712") if y < 60 or y > h - 66 else Color("d9cf9707"))
	c.draw_rect(cloth.grow(-4), Color("e8c07a9b"), false, 1)
	Ink.grad(c, Rect2(split, 2, 41, h - 4), Color("73452150"), Color("996d4100"))
	Ink.grad(c, Rect2(split - 34, 0, 34, h), Color("24160d00"), Color("1c100966"))
	for dx: int in [-2, 0, 2]:
		c.draw_rect(Rect2(split + dx, 0, 2, h), DARK if dx == 0 else BRASS)
	for y: int in range(31, int(h) - 13, 49):
		for dx: int in [-9, 10]:
			c.draw_circle(Vector2(split + dx, y), 4, Color("654224"))
			c.draw_circle(Vector2(split + dx, y), 2.4, NIGHT)
		c.draw_line(Vector2(split - 10, y), Vector2(split + 11, y), Color("af875a"), 4)
		c.draw_line(Vector2(split - 10, y - 1), Vector2(split + 11, y - 1), PALE, 2)
	c.draw_set_transform(Vector2(25, 15), 0, Vector2.ONE * 0.74)
	Ink.chop(c)
	c.draw_set_transform(Vector2.ZERO)
	words(c, title, Rect2(61, 4, split - 116, 50), PALE, 39, HORIZONTAL_ALIGNMENT_LEFT)
	rule(c, 22, 55, split - 48, Color("dbb772aa"))
	rule(c, 22, h - 54, split - 48, Color("dbb772aa"))
	for i: int in 2:
		var at := Vector2(split - 55 + i * 11, 29)
		Ink.diamond(c, at, 3 + i * 2, GOLD)
		Ink.diamond(c, at, 1 + i * 2, BROWN)


static func words(c: Control, title: String, rect: Rect2, tint: Color, brush: int = 0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font: Font = GameTheme.brush_font() if brush else GameTheme.text_font()
	var px: int = GameTheme.brush_size(brush) if brush else 18
	if brush and font.get_string_size(title, align, -1, px).x > rect.size.x:
		px = 18
	var line := TextLine.new()
	line.add_string(title, font, px)
	line.width = maxf(1, rect.size.x)
	line.alignment = align
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.draw(c.get_canvas_item(), Vector2(rect.position.x, rect.get_center().y - line.get_size().y * 0.5).round(), tint)


static func pin(c: Control, pt: Vector2, ink: Color) -> void:
	c.draw_arc(pt - Vector2(0, 3), 6.4, PI * 0.76, PI * 2.25, 24, ink, 1.8, true)
	c.draw_polyline(PackedVector2Array([pt + Vector2(-5, 1), pt + Vector2(0, 9), pt + Vector2(5, 1)]), ink, 1.6, true)
	c.draw_circle(pt - Vector2(0, 3), 2.5, ink)


static func hills(c: Control) -> void:
	var width := int(c.size.x)
	var ground := int(c.size.y) - 5
	var top := ground - 89
	var sun := Vector2(width - 114, top + 18)
	for ring: int in 4:
		c.draw_circle(sun, 21 + ring * 6, Color("ca48130b"))
	c.draw_circle(sun, 21, Color("cd5534"))
	for k: int in 3:
		c.draw_rect(Rect2(sun.x - 52 + k * 15, sun.y + k * 5, 90, 2), Color("fff4d48e"))
	var noise := FastNoiseLite.new()
	noise.frequency = 0.009
	var rng := RandomNumberGenerator.new()
	rng.seed = 2544
	var shades: Array[Color] = [Color("e3cda0"), Color("cfae7e"), Color("aa8055"), Color("7d5537"), Color("553721")]
	for k: int in shades.size():
		var tint: Color = shades[k]
		noise.seed = 1783 + k * 5
		for x: int in range(1, width - 2, 2):
			var amp := noise.get_noise_1d(x) * 0.21 + sin(x * 0.024 + k * 5) * 0.078 + cos(0.033 * x + k) * 0.05
			var y := int(floor((top + 89 * (0.28 + 0.123 * k + amp)) / 2) * 2)
			y = clampi(y, top - 1, ground - 6)
			c.draw_rect(Rect2(x, y, 2, ground - y), tint)
			if k == 3 and rng.randf() < 0.18:
				var z := rng.randi_range(4, 12)
				c.draw_rect(Rect2(x, y - z, 1, z), tint)
				for n: int in 4:
					c.draw_rect(Rect2(x - 1 - n % 2, y - z + n * 2, 3 + 2 * (n % 2), 2), tint)
		if k < 4:
			Ink.grad(c, Rect2(1, top + 89 * (0.25 + 0.125 * k), width - 3, 23), Color("faefca00"), Color("f6e8c5b0"), true)
	c.draw_set_transform(Vector2(roundf(width * 0.67), top + 56), 0)
	c.draw_rect(Rect2(-1, -39, 2, 43), BROWN)
	for j: int in 3:
		var py := -32 + j * 9
		var half := 9 + 2 * j
		for m: int in 6:
			var e := 2 + int((half - 2) * m / 5.0)
			c.draw_rect(Rect2(-e, py + m, e * 2, 1), NIGHT)
		for d: int in [-1, 1]:
			c.draw_rect(Rect2(half * d - 1, py + 4, 3, 2), NIGHT)
		c.draw_rect(Rect2(-half + 4, py + 6, half * 2 - 8, 6 if j < 2 else 22), BROWN)
		for xx: int in [-3, 1]:
			c.draw_rect(Rect2(xx, py + 6, 2, 3), GOLD)
	c.draw_set_transform(Vector2.ZERO)
	Ink.grad(c, Rect2(1, ground - 44, width - 3, 44), Color("55372100"), Color("402818ef"), true)
