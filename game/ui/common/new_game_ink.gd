extends RefCounted
## 江湖初见. Static layers are recorded once by their controls. Only the falling leaves
## need to be painted anew each frame. All texture and landscape noise is local to the art.


static func grad(c: Control, r: Rect2, a: Color, b: Color, vertical := false) -> void:
	var p := r.position
	var e := r.end
	c.draw_polygon(PackedVector2Array([p, Vector2(e.x, p.y), e, Vector2(p.x, e.y)]), PackedColorArray([a, a if vertical else b, b, b if vertical else a]))


static func diamond(c: Control, p: Vector2, r: float, col: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([p + Vector2.UP * r, p + Vector2.RIGHT * r, p + Vector2.DOWN * r, p + Vector2.LEFT * r]), col)


static func line(c: Control, x: float, y: float, w: float, col: Color) -> void:
	for signum: int in [-1, 1]:
		c.draw_line(Vector2(x + 14 * signum, y), Vector2(x + w * signum, y), col, 1)
		diamond(c, Vector2(x + signum * 12, y), 2, col)
	diamond(c, Vector2(x, y), 6, col)
	diamond(c, Vector2(x, y), 3, UiPalette.INK)


static func backdrop(c: Control) -> void:
	grad(c, Rect2(Vector2.ZERO, c.size), Color("0e191cfe"), Color("15293381"))
	grad(c, Rect2(Vector2.ZERO, c.size), Color("0b242624"), Color("0b171bdf"), true)


static func rules(c: Control) -> void:
	line(c, 339, 162, 255, Color("c69c58"))
	for side: int in [23, 696]:
		c.draw_line(Vector2(50, side), Vector2(1230, side), Color("dfb36383"), 1)
		for j: int in [40, 1240]:
			diamond(c, Vector2(j, side), 5, Color("c69c58"))


static func mask(c: Control) -> void:
	c.draw_circle(Vector2(290, 290), 277, Color.WHITE)


static func frame(c: Control) -> void:
	var p := Vector2(290, 290)
	for radius: int in [301, 294, 283]:
		c.draw_circle(p, radius, Color("10141130"))
	c.draw_circle(p, 289, Color("152628"))
	for radius: int in [278, 284, 292]:
		c.draw_arc(p, radius, 0, TAU, 256, Color("dbb367"), 2 if radius != 284 else 1, true)
	for k: int in 4:
		var d := Vector2.from_angle(k * PI / 2.0)
		diamond(c, p + d * 286, 13, Color("ddb26a"))
		diamond(c, p + d * 286, 9, Color("59291d"))
		diamond(c, p + d * 286, 5, Color("df5836"))


static func landscape(c: Control) -> void:
	grad(c, Rect2(0, 0, 580, 580), Color("f7db9c"), Color("f5eace"), true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 725
	for y: int in range(-100, 101, 4):
		var w := floorf(sqrt(10000 - y * y) / 4) * 4
		c.draw_rect(Rect2(414 - w, 165 + y, w * 2, 4), Color("d65735"))
	for i: int in 28:
		c.draw_rect(Rect2(rng.randi_range(10, 510), rng.randi_range(20, 275), rng.randi_range(10, 148), 4), Color("feeac267"))
	for k: int in 4:
		var noise := FastNoiseLite.new()
		noise.seed = 40 + k
		noise.frequency = 0.008
		for x: int in range(0, 580, 4):
			var y := floorf((205 + k * 68 + noise.get_noise_1d(x) * 110 + sin(x * 0.02 + k) * 27) / 4) * 4
			var ink: Color = [Color("acaa86"), Color("829989"), Color("4b7676"), Color("294b52")][k]
			c.draw_rect(Rect2(x, y, 4, 580 - y), ink)
			if k > 1 and rng.randf() < 0.35:
				var h := rng.randi_range(3, 9)
				for n: int in h:
					var hw := (1 + n % 3) * 2
					c.draw_rect(Rect2(x - hw, y - (h - n) * 4, hw * 2, 4), ink)
		grad(c, Rect2(0, 200 + k * 68, 580, 94), Color("ffefc500"), Color("ffefc5bd"), true)
	for pos: Vector2 in [Vector2(125, 172), Vector2(158, 149), Vector2(176, 166)]:
		for i: int in 4:
			for d: int in [-1, 1]:
				c.draw_rect(Rect2(pos + Vector2(i * 3 * d, -i * 2), Vector2(4, 3)), Color("3b4541"))


static func drift(c: Control, elapsed: float) -> void:
	for i: int in 20:
		var a := fposmod(i * 2.88 + elapsed * 0.088, 1)
		var x := fposmod(i * 177.0 - a * 140 + sin(a * 9 + i) * 36, 660) - 40
		if absf(x - 292) < 140:
			continue
		var p := Vector2(x, a * 600 - 14)
		var col := Color("fdd78d") if i % 3 != 0 else Color("dd6127")
		col.a = sin(a * PI)
		c.draw_rect(Rect2(p, Vector2(4 + absf(sin(elapsed * 2 + i)) * 7, 5)), col)
		c.draw_rect(Rect2(p + Vector2(4, -2), Vector2(6, 3)), col.darkened(0.2))


static func swash(c: Control) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 135
	c.draw_set_transform(Vector2(0, 12), -0.035)
	for i: int in 38:
		var t := i / 38.0
		var x := rng.randf_range(4, 52) + absf(t - 0.5) * 75
		c.draw_rect(Rect2(x, i * 3, 580 - x - rng.randf_range(5, 57) - absf(t - 0.5) * 65, 4), Color("141917", clampf(sin(t * PI) * 2.8, 0, 0.97)))
	for i: int in 2:
		c.draw_rect(Rect2(90 + i * 27, 101 + 4 * i, 387 - 54 * i, 2), Color("dcb46a"))


static func chop(c: Control) -> void:
	c.draw_rect(Rect2(0, 0, 40, 40), UiPalette.LACQUER)
	c.draw_rect(Rect2(3, 3, 34, 34), Color("f7d395"), false, 1.5)
	c.draw_string(preload(GameTheme.BRUSH_FONT_PATH), Vector2(1, 31), "侠", HORIZONTAL_ALIGNMENT_CENTER, 38, 30, UiPalette.PAPER) # NO_TRANSLATE: the title seal


static func dice(c: Control) -> void:
	c.draw_rect(Rect2(0, 2, 26, 26), Color("6d4c2c"))
	c.draw_rect(Rect2(0, 0, 26, 25), Color("fff2c9"))
	c.draw_rect(Rect2(0, 0, 26, 25), Color("996e39"), false, 1.0)
	for x: int in [5, 17]:
		for y: int in [5, 16]:
			c.draw_rect(Rect2(x, y, 4, 4), Color("362417"))
	c.draw_rect(Rect2(10, 10, 6, 6), UiPalette.LACQUER)


static func clouds(c: Control) -> void:
	var col := Color("dcb46ab2")
	for d: int in [-1, 1]:
		c.draw_set_transform(Vector2(255, 49), 0, Vector2(d, 1))
		c.draw_polyline(PackedVector2Array([Vector2(18, 0), Vector2(39, 0), Vector2(39, -7), Vector2(31, -7), Vector2(31, -14), Vector2(46, -14), Vector2(46, -7), Vector2(63, -7), Vector2(63, 0), Vector2(78, 0)]), col, 2)
		c.draw_line(Vector2(47, 0), Vector2(55, 0), col, 2)
		c.draw_line(Vector2(25, 7), Vector2(64, 7), col, 2)
		c.draw_line(Vector2(35, 14), Vector2(50, 14), col, 2)
		grad(c, Rect2(78, -1, 177, 2), col, Color("dcb46a00"))
	c.draw_set_transform(Vector2.ZERO)
	diamond(c, Vector2(255, 49), 11, col)
	diamond(c, Vector2(255, 49), 8, Color("122025"))
	diamond(c, Vector2(255, 49), 5, Color("ce4a2d"))
