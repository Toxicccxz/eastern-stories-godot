extends RefCounted
## The character's register. One continuous sheet under the numbers, a folded
## spine between the columns, a ruled margin at the foot for the journey.
const Ink := preload("res://ui/common/new_game_ink.gd")
const BRASS := Color("b58a4f")
const FADE := Color("75482155")


static func paper(c: Control, page: Rect2, fold: float, across: float, trail: float) -> void:
	if page.size.x < 80.0 or page.size.y < 80.0:
		return
	var p := page.position
	var e := page.end
	c.draw_rect(Rect2(p + Vector2(1, 3), page.size), Color("170e0988"))
	Ink.grad(c, page, Color("f0d8a8"), Color("fff1cf"), true)
	if trail > 0.0:
		Ink.grad(c, Rect2(p.x, trail, page.size.x, e.y - trail), Color("e4d2a8"), Color("efe7c6"), true)
		_rule(c, p.x + 12, e.x - 12, trail)
	if fold > 0.0:
		var span := (trail if trail > 0.0 else e.y) - p.y
		Ink.grad(c, Rect2(fold - 24, p.y, 24, span), Color("5c310d00"), Color("5c310d38"))
		Ink.grad(c, Rect2(fold, p.y, 20, span), Color("713c1455"), Color("713c1400"))
		c.draw_rect(Rect2(fold - 1, p.y, 2, span), Color("93582d"))
		c.draw_rect(Rect2(fold + 1, p.y, 1, span), HudArt.LIGHT)
		for y: int in range(int(p.y + 27), int(p.y + span - 10), 56):
			for x: float in [fold - 6, fold + 6]:
				c.draw_circle(Vector2(x, y), 2.8, UiPalette.WOOD_SIDE)
			c.draw_rect(Rect2(fold - 6, y - 1, 12, 3), UiPalette.WOOD)
			c.draw_rect(Rect2(fold - 6, y - 1, 12, 1), HudArt.LIGHT)
	if across > 0.0:
		if fold > 0.0:
			_rule(c, p.x + 14, fold - 14, across)
			_rule(c, fold + 14, e.x - 14, across)
		else:
			_rule(c, p.x + 14, e.x - 14, across)
	var rng := RandomNumberGenerator.new()
	rng.seed = 339
	for i: int in int(page.get_area() / 145):
		var at := p + (page.size - Vector2(4, 1)) * Vector2(rng.randf(), rng.randf())
		c.draw_rect(Rect2(at, Vector2(rng.randi_range(1, 4), 1)), Color("96562817") if i % 2 else Color("fff9d24a"))
	c.draw_rect(page.grow(-1), UiPalette.WOOD, false, 2)
	c.draw_rect(page.grow(-5), BRASS, false)
	for x: float in [p.x + 8, e.x - 8]:
		for y: float in [p.y + 8, e.y - 8]:
			Ink.diamond(c, Vector2(x, y), 4, BRASS)


static func _rule(c: Control, start: float, end: float, y: float) -> void:
	c.draw_rect(Rect2(start, y, end - start, 1), FADE)
	for x: float in [start, end]:
		Ink.diamond(c, Vector2(x, y), 3, BRASS)


static func name_plate(c: Control, rect: Rect2) -> void:
	Ink.grad(c, rect, Color("325851"), Color("193a38"), true)
	c.draw_rect(rect.grow(-3), Color("d5b274ae"), false)
	for x: float in [rect.position.x + 3, rect.end.x - 3]:
		Ink.diamond(c, Vector2(x, rect.get_center().y), 4, HudArt.GOLD)


## The register's four red chops have a flame, peaks, a star and a blade.
static func chop(c: Control, section: int) -> void:
	var centre := (c.size * 0.5).round()
	var plate := Rect2(centre - Vector2(11, 11), Vector2(22, 22))
	c.draw_rect(plate, HudArt.RED)
	c.draw_rect(plate.grow(-2), Color(HudArt.LIGHT, 0.7), false)
	c.draw_set_transform(centre)
	var ink := HudArt.LIGHT
	match section:
		0:
			c.draw_colored_polygon(PackedVector2Array([
				Vector2(-6, 1), Vector2(-5, -3), Vector2(-3, -1), Vector2(0, -8),
				Vector2(3, -1), Vector2(5, -4), Vector2(6, 1), Vector2(4, 5),
				Vector2(0, 7), Vector2(-4, 5)]), ink)
			c.draw_colored_polygon(PackedVector2Array([Vector2(-3, 4), Vector2(0, -2), Vector2(3, 4), Vector2(0, 7)]), HudArt.RED)
		1:
			c.draw_polyline(PackedVector2Array([Vector2(-7, 5), Vector2(-3, -2), Vector2(-1, 1), Vector2(2, -6), Vector2(7, 5)]), ink, 2)
			c.draw_line(Vector2(-6, 6), Vector2(6, 6), ink, 1.5)
		2:
			for i: int in 4:
				var arm := Vector2.from_angle(PI * i * 0.25) * (8 if i % 2 == 0 else 6)
				c.draw_line(-arm, arm, ink, 1.5)
			Ink.diamond(c, Vector2.ZERO, 4, ink)
		3:
			c.draw_colored_polygon(PackedVector2Array([Vector2(-4, 2), Vector2(3, -5), Vector2(7, -7), Vector2(5, -3), Vector2(-2, 4)]), ink)
			c.draw_line(Vector2(-6, 0), Vector2(0, 6), ink, 2.0)
			c.draw_line(Vector2(-3, 3), Vector2(-7, 7), ink, 2.0)
	c.draw_set_transform(Vector2.ZERO)


static func gear_socket(row: Control) -> void:
	var rect := Rect2(0, roundf((row.size.y - 28) * 0.5), 28, 28)
	row.draw_rect(rect, Color("9c683022"))
	row.draw_rect(rect, Color("ad8046b3"), false)


static func focus(cell: StatCell) -> void:
	if cell.has_focus():
		cell.draw_rect(Rect2(Vector2.ZERO, cell.size).grow(1), HudArt.RED, false, 2)
