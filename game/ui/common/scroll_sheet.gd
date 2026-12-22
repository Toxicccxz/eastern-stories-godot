class_name ScrollSheet
extends RefCounted

## A mounted scroll (DECISIONS「一笔」), drawn on any control: what one talks on. Paper with its
## fibres, a strip of brocade along the top and the foot, a turned rod at either end. The
## interaction window unrolls it from the left, the dialogue box from the middle: the caller
## gives the part that is open.

const Ink := preload("res://ui/common/new_game_ink.gd")
## The fibres' picture, laid over a sheet in tiles.
const FIBRE_TILE: int = 512
## A rod's half width, and how far its knob stands past the paper.
const ROD: float = 8.0
const KNOB: float = 15.0

static var _fibres: ImageTexture


## The whole scroll open to `r`: `trim` the brocade's width, `sd` its fibres, `knob` how far
## the rods' knobs stand past it.
static func draw(c: Control, r: Rect2, sd: int, trim: float, knob: float = KNOB) -> void:
	if r.size.x < 2.0 or r.size.y < trim * 2.0:
		return
	shadow(c, r)
	paper(c, r, sd)
	brocade(c, Rect2(r.position, Vector2(r.size.x, trim)))
	brocade(c, Rect2(r.position.x, r.end.y - trim, r.size.x, trim))
	for x: float in [r.position.x, r.end.x]:
		rod(c, x, r.position.y - 4.0, r.end.y + 4.0, knob)


static func shadow(c: Control, r: Rect2) -> void:
	for spread: int in 7:
		c.draw_rect(Rect2(r.position + Vector2(0, 6), r.size).grow(spread * 1.7), Color(0.09, 0.05, 0.03, 0.085))


static func paper(c: Control, r: Rect2, sd: int) -> void:
	if r.size.x < 2.0 or r.size.y < 2.0:
		return
	Ink.grad(c, r, UiPalette.BAG_LINING, UiPalette.BAG_LINING_FOOT, true)
	# They keep their places while the sheet unrolls; `sd` where in the picture it begins.
	var picture := fibres()
	var from := r.position + Vector2(sd * 37, sd * 91)
	var y := r.position.y
	while y < r.end.y:
		var row := fposmod(from.y + y - r.position.y, FIBRE_TILE)
		var high := minf(FIBRE_TILE - row, r.end.y - y)
		var x := r.position.x
		while x < r.end.x:
			var column := fposmod(from.x + x - r.position.x, FIBRE_TILE)
			var wide := minf(FIBRE_TILE - column, r.end.x - x)
			c.draw_texture_rect_region(picture, Rect2(x, y, wide, high), Rect2(column, row, wide, high))
			x += wide
		y += high


## Paper's fibres, light and dark, one hair in 260 dots.
static func fibres() -> ImageTexture:
	if _fibres == null:
		var picture := Image.create_empty(FIBRE_TILE, FIBRE_TILE, false, Image.FORMAT_RGBA8)
		# Clear, in the paper's own colour: nothing dark comes in where the picture is filtered.
		picture.fill(Color(UiPalette.BAG_LINING_FOOT, 0.0))
		var rng := RandomNumberGenerator.new()
		rng.seed = 51
		for i: int in FIBRE_TILE * FIBRE_TILE / 260:
			picture.fill_rect(Rect2i(rng.randi_range(0, FIBRE_TILE - 5), rng.randi_range(0, FIBRE_TILE - 1), rng.randi_range(1, 4), 1), Color("96562817") if i % 2 else Color("fff9d24a"))
		_fibres = ImageTexture.create_from_image(picture)
	return _fibres


static func brocade(c: Control, r: Rect2) -> void:
	c.draw_rect(r, Color("95602f"))
	var half: float = clampf(r.size.y * 0.27, 2.0, 4.0)
	var x := r.position.x + ROD + 6.0
	while x < r.end.x - ROD - 6.0:
		Ink.diamond(c, Vector2(x, r.get_center().y), half, Color("c08a4c"))
		Ink.diamond(c, Vector2(x, r.get_center().y), half * 0.4, Color("f3d79a"))
		x += 18.0
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), Color("6a4428"))
	c.draw_rect(Rect2(r.position.x, r.end.y - 1, r.size.x, 1), Color("c39a5a"))


## An upright rod at `x`.
static func rod(c: Control, x: float, top: float, foot: float, knob: float = KNOB) -> void:
	c.draw_rect(Rect2(x - 8, top - 2, 20, foot - top + 10), Color(0.08, 0.04, 0.02, 0.35))
	c.draw_rect(Rect2(x - 8, top, 16, foot - top), Color("7a4a2b"))
	c.draw_rect(Rect2(x - 6, top, 4, foot - top), Color("ab7043"))
	c.draw_rect(Rect2(x - 5, top, 1, foot - top), Color("dba76c"))
	c.draw_rect(Rect2(x + 4, top, 4, foot - top), Color("54301b"))
	for y: float in [top - knob, foot - 1]:
		c.draw_rect(Rect2(x - 5, y, 10, knob + 1), Color("241711"))
		c.draw_rect(Rect2(x - 4, y + 2, 3, knob - 3), Color("6c4a34"))
	for y: float in [top, foot - 5]:
		c.draw_rect(Rect2(x - 9, y, 18, 5), Color("c79a55"))
		c.draw_rect(Rect2(x - 9, y + 4, 18, 1), Color("6f4a22"))


## A rod lying across, at the head or the foot of a hanging slip.
static func bar(c: Control, r: Rect2) -> void:
	c.draw_rect(Rect2(r.position + Vector2(1, 3), r.size), Color(0.08, 0.04, 0.02, 0.3))
	c.draw_rect(r, Color("7a4a2b"))
	c.draw_rect(Rect2(r.position + Vector2(0, 1), Vector2(r.size.x, 3)), Color("ab7043"))
	c.draw_rect(Rect2(r.position + Vector2(0, 2), Vector2(r.size.x, 1)), Color("dba76c"))
	c.draw_rect(Rect2(r.position.x, r.end.y - 3, r.size.x, 3), Color("54301b"))
	for x: float in [r.position.x, r.end.x - 6.0]:
		c.draw_rect(Rect2(x, r.position.y - 1, 6, r.size.y + 2), Color("c79a55"))
		c.draw_rect(Rect2(x + 5, r.position.y - 1, 1, r.size.y + 2), Color("6f4a22"))


## Hills in a wet wash and the sun over them, faded out at both sides: what stands behind a
## person on the paper. `a` how strong.
static func wash(c: Control, r: Rect2, a: float) -> void:
	if a <= 0.0 or r.size.x < 60.0:
		return
	var sun := r.position + Vector2(r.size.x * 0.7, minf(120.0, r.size.y * 0.26))
	c.draw_circle(sun, minf(40.0, r.size.x * 0.16), Color(Color("d0593a"), 0.8 * a))
	for k: int in 4:
		c.draw_rect(Rect2(sun + Vector2(-62 + k * 14, -4 + k * 9), Vector2(100 - k * 10, 2)), Color(Color("fff4d4"), 0.7 * a))
	var noise := FastNoiseLite.new()
	noise.frequency = 0.012
	for k: int in 3:
		noise.seed = 158 + k * 7
		var tone: Color = [Color("cdb081"), Color("a98359"), Color("74502f")][k]
		for x: int in range(0, int(r.size.x), 2):
			var fade := clampf(minf(x / 30.0, (r.size.x - x) / 70.0), 0.0, 1.0)
			var top := r.size.y * (0.52 + k * 0.14) - noise.get_noise_1d(x) * 90.0 - sin(x * 0.03 + k * 2.0) * 14.0
			c.draw_rect(Rect2(r.position.x + x, r.position.y + top, 2, maxf(r.size.y - top, 0.0)), Color(tone, 0.42 * fade * a))
		Ink.grad(c, Rect2(r.position.x, r.position.y + r.size.y * (0.56 + k * 0.14), r.size.x, r.size.y * (0.44 - k * 0.14)), Color(Color("fbeccb"), 0.0), Color(Color("fbeccb"), 0.62 * a), true)
