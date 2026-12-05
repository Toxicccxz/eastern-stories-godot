class_name PortraitScroll
extends Control
## The 角色 page's hanging scroll (角色页重做, DECISIONS「角色页」): the player's 立绘 as a painting —
## a rod and its cord, a band of patterned silk, old paper with a vermilion sun behind the head and
## far hills in thin ink, a roller at the foot — let down as the page opens. The painting is
## drawn on the picture's own pixel grid and the picture shown at a whole multiple of its pixels,
## so every pixel stays square. What one has seen through is struck on the paper as small seals
## up its left edge, over the seal of what one is: the longer one plays, the more of them. Once
## it hangs, a light crosses the paper once; afterwards only the tassels sway and a few petals
## drift over the paper. Presentation only.

const ROD: float = 12.0
const TOP: float = 12.0
const SILK_SIDE: float = 14.0
const SILK_HEAD: float = 20.0
const SILK_FOOT: float = 16.0
const TASSEL: float = 44.0
## The light across the paper once the scroll hangs: seconds after it lands, and how long it takes.
const SHEEN_AFTER: float = 0.45
const SHEEN_SECONDS: float = 0.9
const PETALS: int = 5
## The small seals up the paper's left edge: the most of them, a seal's half side and their step.
const SEALS_MOST: int = 7
const SEAL_HALF: float = 7.0
const SEAL_STEP: float = 19.0
const SILK := Color("2c4447")
const SILK_LIGHT := Color("3a5a5c")
const SUN := Color("b8382a")
const PETAL := Color("f3c9c4")

var picture: Texture2D
## How far the scroll has been let down as the page opens (0 rolled up .. 1 hanging; a little
## over 1 as it bounces).
var unrolled: float = 1.0
## Whether the small standing motion runs.
var alive: bool = true
## The room kept at the paper's lower left for the seal of what one is (the page stands it there).
var corner: Vector2 = Vector2.ZERO
## What one has seen through, oldest first (DeedTrail's sealed kinds): a small seal each.
var seals: PackedStringArray = []
## How far those seals have been struck as the page opens (0..1, oldest first).
var struck: float = 1.0

var _sheet: Control
## What moves on the paper once it hangs (the petals, the one light): drawn every frame, so the
## paper under it is drawn once.
var _live: Control
var _front: Control
## What the sheet and the wall behind it were last drawn from.
var _painted: Array = []
var _hung: float = -1.0
var _clock: float = 0.0
var _landed: float = -10.0
var _was_down: bool = true
var _noise: PackedFloat32Array = []


func _init() -> void:
	name = "PortraitScroll"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 220
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i: int in 96:
		_noise.append(rng.randf())
	_sheet = Control.new()
	_sheet.name = "Sheet"
	_sheet.clip_contents = true
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sheet.draw.connect(_draw_sheet)
	add_child(_sheet)
	_live = Control.new()
	_live.name = "Live"
	_live.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live.draw.connect(_draw_live)
	_sheet.add_child(_live)
	_front = Control.new()
	_front.name = "Front"
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.draw.connect(_draw_front)
	add_child(_front)


func show_portrait(texture: Texture2D) -> void:
	if texture != picture:
		picture = texture
		queue_redraw()


## The newest of what one has seen through (`kinds` oldest first), as seals on the paper.
func show_seals(kinds: PackedStringArray) -> void:
	seals = kinds.slice(maxi(0, kinds.size() - SEALS_MOST))


## The scroll's width and its left edge in this control.
func _span() -> Vector2:
	var wide: float = floorf(minf(size.x - 30.0, (size.y - TOP - TASSEL * 0.3) * 0.62))
	return Vector2(floorf((size.x - wide) * 0.5), wide)


## The silk hanging whole, in this control.
func _silk() -> Rect2:
	var span: Vector2 = _span()
	return Rect2(span.x, TOP + ROD * 0.5, span.y, maxf(40.0, size.y - TOP - ROD * 1.5 - 4.0))


## The paper inside the silk, in this control (hanging whole).
func paper() -> Rect2:
	var silk: Rect2 = _silk()
	return Rect2(silk.position.x + SILK_SIDE, silk.position.y + SILK_HEAD, silk.size.x - SILK_SIDE * 2.0, maxf(10.0, silk.size.y - SILK_HEAD - SILK_FOOT))


## Where the roller hangs now.
func _foot() -> float:
	var silk: Rect2 = _silk()
	return lerpf(silk.position.y + 12.0, silk.end.y, unrolled)


## A picture pixel in this control's units (the painting's grid), and the picture's rect.
func _picture_rect() -> Rect2:
	var sheet: Rect2 = paper()
	if picture == null:
		return Rect2(sheet.position, Vector2.ZERO)
	var scale_now: float = maxf(1.0, get_viewport().get_stretch_transform().get_scale().x) if is_inside_tree() else 1.0
	var shown: Vector2 = PersonPortraits.fitted(Vector2i(picture.get_size()), (sheet.size - Vector2(8, 4)) * scale_now, scale_now)
	return Rect2(Vector2(roundf(sheet.position.x + (sheet.size.x - shown.x) * 0.5), sheet.end.y - 2.0 - shown.y), shown)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if alive:
		_clock += delta
	var down: bool = unrolled >= 0.999
	if down and not _was_down:
		_landed = _clock
	_was_down = down
	if unrolled <= 0.0:
		_was_down = false
	var silk: Rect2 = _silk()
	_sheet.position = silk.position
	_sheet.size = Vector2(silk.size.x, maxf(0.0, _foot() - silk.position.y))
	_live.position = Vector2.ZERO
	_live.size = silk.size
	_front.position = Vector2.ZERO
	_front.size = size
	# The silk and the paper are some thousands of small rects: drawn again only when what they
	# show changes (the roller coming down only cuts them off).
	var painted: Array = [silk, _picture_rect(), picture, seals, struck, corner]
	if painted != _painted:
		_painted = painted
		_sheet.queue_redraw()
	var hung: float = _foot()
	if not is_equal_approx(hung, _hung):
		_hung = hung
		queue_redraw()
	_live.queue_redraw()
	_front.queue_redraw()


## Behind the scroll: the nail and the cord, and the shadow it throws on the wood.
func _draw() -> void:
	if size.x < 60.0 or size.y < 80.0:
		return
	var silk: Rect2 = _silk()
	draw_rect(Rect2(silk.position + Vector2(6, 6), Vector2(silk.size.x, _foot() - silk.position.y)), Color(0, 0, 0, 0.32))
	var middle: float = silk.position.x + silk.size.x * 0.5
	draw_polyline(PackedVector2Array([Vector2(silk.position.x + silk.size.x * 0.16, TOP + 2.0), Vector2(middle, 3.0), Vector2(silk.end.x - silk.size.x * 0.16, TOP + 2.0)]), UiPalette.PAPER_SIDE, 2.0)
	draw_rect(Rect2(middle - 3.0, 0.0, 6.0, 6.0), UiPalette.BRONZE)
	draw_rect(Rect2(middle - 3.0, 0.0, 6.0, 2.0), UiPalette.GOLD)


## The silk, the paper and what is painted on it; drawn in the sheet's own space (its origin the
## silk's top left), cut off where the roller hangs.
func _draw_sheet() -> void:
	var silk: Rect2 = _silk()
	var origin: Vector2 = silk.position
	var wide: float = silk.size.x
	_sheet.draw_rect(Rect2(Vector2.ZERO, silk.size), SILK)
	# The silk's woven figure: small lozenges in rows, every other row set off.
	var row: int = 0
	var y: float = 5.0
	while y < silk.size.y:
		var x: float = 4.0 + (5.0 if row % 2 == 1 else 0.0)
		while x < wide - 4.0:
			_sheet.draw_rect(Rect2(x, y, 3.0, 1.5), SILK_LIGHT)
			_sheet.draw_rect(Rect2(x + 0.75, y - 1.0, 1.5, 3.5), SILK_LIGHT)
			x += 10.0
		y += 8.0
		row += 1
	var sheet := Rect2(paper().position - origin, paper().size)
	# The gold strips over and under the paper.
	_sheet.draw_rect(Rect2(sheet.position.x - 3.0, sheet.position.y - 6.0, sheet.size.x + 6.0, 3.0), UiPalette.GOLD.darkened(0.25))
	_sheet.draw_rect(Rect2(sheet.position.x - 3.0, sheet.end.y + 3.0, sheet.size.x + 6.0, 3.0), UiPalette.GOLD.darkened(0.25))
	_sheet.draw_rect(sheet.grow(1.0), UiPalette.PAPER_SIDE.darkened(0.3))
	var paper_colour: Color = UiPalette.PAPER.darkened(0.07)
	_sheet.draw_rect(sheet, paper_colour)
	var shown := Rect2(_picture_rect().position - origin, _picture_rect().size)
	var unit: float = maxf(1.0, shown.size.x / float(maxi(1, PersonPortraits.FULL_SIZE.x)))
	_paint_sun(sheet, unit)
	_paint_hills(sheet, unit, paper_colour)
	_paint_birds(sheet, unit)
	# The paper's age: darker toward its edges, a few stains.
	var edge := Color(UiPalette.PAPER_SIDE, 0.34)
	var clear := Color(UiPalette.PAPER_SIDE, 0.0)
	var deep: float = sheet.size.x * 0.16
	_sheet.draw_polygon(PackedVector2Array([sheet.position, sheet.position + Vector2(deep, 0), Vector2(sheet.position.x + deep, sheet.end.y), Vector2(sheet.position.x, sheet.end.y)]), PackedColorArray([edge, clear, clear, edge]))
	_sheet.draw_polygon(PackedVector2Array([Vector2(sheet.end.x - deep, sheet.position.y), Vector2(sheet.end.x, sheet.position.y), sheet.end, Vector2(sheet.end.x - deep, sheet.end.y)]), PackedColorArray([clear, edge, edge, clear]))
	_sheet.draw_polygon(PackedVector2Array([sheet.position, Vector2(sheet.end.x, sheet.position.y), Vector2(sheet.end.x, sheet.position.y + deep), Vector2(sheet.position.x, sheet.position.y + deep)]), PackedColorArray([edge, edge, clear, clear]))
	for index: int in 14:
		var at := Vector2(sheet.position.x + _noise[index * 3] * sheet.size.x, sheet.position.y + _noise[index * 3 + 1] * sheet.size.y)
		var big: float = _noise[index * 3 + 2]
		_sheet.draw_rect(Rect2(at, Vector2(unit * (2.0 + big * 5.0), unit * (1.0 + big * 2.0))).intersection(sheet), Color(UiPalette.PAPER_SIDE, 0.12 + big * 0.12))
	# The paper's grain: a fleck here and there, lighter or darker.
	for index: int in 60:
		var grain := Vector2(sheet.position.x + fposmod(_noise[index] * 7.31 + float(index) * 0.137, 1.0) * sheet.size.x, sheet.position.y + fposmod(_noise[(index + 31) % _noise.size()] * 5.17 + float(index) * 0.291, 1.0) * sheet.size.y)
		_sheet.draw_rect(Rect2(grain, Vector2(unit, unit)), Color(1, 1, 1, 0.1) if index % 2 == 0 else Color(UiPalette.PAPER_SIDE, 0.16))
	if picture != null and shown.size.x > 0.0:
		_sheet.draw_texture_rect(picture, shown, false)
	_paint_seals(sheet)


## Over the paper: the petals and the one light.
func _draw_live() -> void:
	var sheet := Rect2(paper().position - _silk().position, paper().size)
	var unit: float = maxf(1.0, _picture_rect().size.x / float(maxi(1, PersonPortraits.FULL_SIZE.x)))
	_paint_petals(sheet, unit)
	_paint_sheen(sheet)


## What one has seen through, struck up the paper's left edge over the seal of what one is: the
## oldest lowest, each a little askew as a hand sets them.
func _paint_seals(sheet: Rect2) -> void:
	var x: float = sheet.position.x + 8.0 + SEAL_HALF
	var y: float = sheet.end.y - 8.0 - corner.y - 10.0
	for index: int in seals.size():
		var came: float = clampf(struck * float(seals.size()) - float(index), 0.0, 1.0)
		if came <= 0.0:
			continue
		var askew: float = (_noise[20 + index] - 0.5) * 0.14
		var at := Vector2(x + (_noise[30 + index] - 0.5) * 4.0, y - float(index) * SEAL_STEP)
		_sheet.draw_set_transform(at, askew, Vector2.ONE * lerpf(1.7, 1.0, came))
		DeedTrail.draw_seal(_sheet, seals[index], Vector2.ZERO, SEAL_HALF, came * 0.92)
		_sheet.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A vermilion sun high on the paper beside the head, cut on the picture's pixel grid; its rim
## breaks up like a dry brush. Paler than the figure: the figure is the darkest thing on the paper.
func _paint_sun(sheet: Rect2, unit: float) -> void:
	var radius: float = sheet.size.x * 0.25
	var middle := Vector2(sheet.position.x + sheet.size.x * 0.66, sheet.position.y + radius + sheet.size.y * 0.05)
	var step: float = unit * 2.0
	var rows: int = int(radius / step)
	var paper_colour: Color = UiPalette.PAPER.darkened(0.07)
	for line: int in range(-rows, rows + 1):
		var y: float = float(line) * step
		var half: float = floorf(sqrt(maxf(0.0, radius * radius - y * y)) / step) * step
		if half <= 0.0:
			continue
		var worn: float = _noise[absi(line * 3 + 5) % _noise.size()]
		_sheet.draw_rect(Rect2(middle.x - half, middle.y + y, half * 2.0, step), Color(SUN, 0.62))
		# The rim: a gap or two where the brush ran dry.
		if worn > 0.6:
			_sheet.draw_rect(Rect2(middle.x + half - step * (1.0 + floorf(worn * 3.0)), middle.y + y, step, step), Color(paper_colour, 0.7))
		if worn < 0.25:
			_sheet.draw_rect(Rect2(middle.x - half + step * floorf(worn * 8.0), middle.y + y, step, step), Color(paper_colour, 0.55))


## Far hills in thin ink, two rows of them, standing in mist: stepped on the pixel grid.
func _paint_hills(sheet: Rect2, unit: float, paper_colour: Color) -> void:
	var step: float = unit * 2.0
	for layer: int in 2:
		var base: float = sheet.position.y + sheet.size.y * (0.74 if layer == 0 else 0.84)
		var tall: float = sheet.size.y * (0.13 if layer == 0 else 0.1)
		var ink := Color(Color("4a5560") if layer == 0 else Color("39424a"), 0.22 if layer == 0 else 0.32)
		var x: float = sheet.position.x
		while x < sheet.end.x:
			var t: float = (x - sheet.position.x) / sheet.size.x
			var rise: float = (sin(t * 5.1 + float(layer) * 2.3) * 0.5 + sin(t * 11.7 + float(layer)) * 0.28 + sin(t * 23.0) * 0.1 + 0.6) / 1.5
			var top: float = base - floorf(tall * clampf(rise, 0.0, 1.0) / step) * step
			_sheet.draw_rect(Rect2(x, top, minf(step, sheet.end.x - x), sheet.end.y - top), ink)
			x += step
	# The mist the hills stand in, up from the paper's foot.
	var low: float = sheet.position.y + sheet.size.y * 0.8
	_sheet.draw_polygon(PackedVector2Array([Vector2(sheet.position.x, low), Vector2(sheet.end.x, low), sheet.end, Vector2(sheet.position.x, sheet.end.y)]), PackedColorArray([Color(paper_colour, 0.0), Color(paper_colour, 0.0), Color(paper_colour, 0.85), Color(paper_colour, 0.85)]))


func _paint_birds(sheet: Rect2, unit: float) -> void:
	var ink := Color("2f2a26", 0.42)
	for bird: Vector3 in [Vector3(0.17, 0.1, 3.0), Vector3(0.26, 0.07, 2.0), Vector3(0.11, 0.15, 2.0)]:
		var at := Vector2(sheet.position.x + sheet.size.x * bird.x, sheet.position.y + sheet.size.y * bird.y)
		for wing: int in int(bird.z):
			_sheet.draw_rect(Rect2(at + Vector2(-float(wing + 1), -float(wing)) * unit, Vector2(unit, unit)), ink)
			_sheet.draw_rect(Rect2(at + Vector2(float(wing + 1), -float(wing)) * unit, Vector2(unit, unit)), ink)
		_sheet.draw_rect(Rect2(at, Vector2(unit, unit)), ink)


## A few petals drifting down across the paper, each on its own slow way.
func _paint_petals(sheet: Rect2, unit: float) -> void:
	if unrolled < 0.999:
		return
	for index: int in PETALS:
		var seed: float = _noise[40 + index]
		var pace: float = 0.03 + _noise[50 + index] * 0.025
		var fall: float = fposmod(seed + _clock * pace, 1.0)
		var across: float = fposmod(_noise[60 + index] - fall * 0.35 + sin(_clock * 0.7 + seed * 9.0) * 0.03, 1.0)
		var at := Vector2(sheet.position.x + across * (sheet.size.x - unit * 3.0), sheet.position.y + fall * (sheet.size.y - unit * 3.0))
		var faded: float = clampf(minf(fall, 1.0 - fall) * 8.0, 0.0, 1.0)
		var turned: bool = sin(_clock * 1.9 + seed * 20.0) > 0.0
		_live.draw_rect(Rect2(at, Vector2(unit * (3.0 if turned else 2.0), unit * (2.0 if turned else 3.0))), Color(PETAL, 0.8 * faded))
		_live.draw_rect(Rect2(at + Vector2(unit, unit), Vector2(unit, unit)), Color(PETAL.darkened(0.25), 0.8 * faded))


## Once the scroll hangs a light goes over the paper, as from a door opened somewhere; once.
func _paint_sheen(sheet: Rect2) -> void:
	var since: float = _clock - _landed - SHEEN_AFTER
	if unrolled < 0.999 or since < 0.0 or since > SHEEN_SECONDS:
		return
	var t: float = since / SHEEN_SECONDS
	var x: float = lerpf(sheet.position.x - sheet.size.x * 0.6, sheet.end.x + sheet.size.x * 0.2, t)
	var band: float = sheet.size.x * 0.24
	var lean: float = sheet.size.y * 0.35
	var light := Color(1, 0.97, 0.88, 0.3 * sin(t * PI))
	var none := Color(1, 0.97, 0.88, 0.0)
	_live.draw_polygon(PackedVector2Array([Vector2(x + lean, sheet.position.y), Vector2(x + lean + band, sheet.position.y), Vector2(x + band, sheet.end.y), Vector2(x, sheet.end.y)]), PackedColorArray([none, light, light, none]))
	_live.draw_polygon(PackedVector2Array([Vector2(x + lean + band, sheet.position.y), Vector2(x + lean + band * 1.5, sheet.position.y), Vector2(x + band * 1.5, sheet.end.y), Vector2(x + band, sheet.end.y)]), PackedColorArray([light, none, none, light]))


## Before the scroll: the rod it hangs from with its tassels, the roller at its foot, and the
## dust the roller knocks off as it comes down.
func _draw_front() -> void:
	if size.x < 60.0 or size.y < 80.0:
		return
	var silk: Rect2 = _silk()
	var foot: float = _foot()
	_rod(Rect2(silk.position.x - 9.0, TOP, silk.size.x + 18.0, ROD))
	_rod(Rect2(silk.position.x - 13.0, foot - 3.0, silk.size.x + 26.0, ROD + 2.0))
	for side: int in 2:
		var hung := Vector2(silk.position.x - 5.0 if side == 0 else silk.end.x + 5.0, TOP + ROD)
		var swing: float = sin(_clock * 1.8 + float(side) * 1.7) * 0.05
		var end: Vector2 = hung + Vector2(sin(swing), cos(swing)) * TASSEL * minf(1.0, unrolled * 2.0)
		_front.draw_line(hung, end, UiPalette.GOLD.darkened(0.2), 1.5)
		_front.draw_rect(Rect2(end - Vector2(2.5, 0), Vector2(5, 4)), UiPalette.GOLD)
		_front.draw_rect(Rect2(end + Vector2(-2.5, 4), Vector2(5, 12)), UiPalette.LACQUER.lightened(0.1))
		_front.draw_rect(Rect2(end + Vector2(-2.5, 14), Vector2(5, 2)), UiPalette.LACQUER_SIDE)
	var since: float = _clock - _landed
	if since >= 0.0 and since < 0.6:
		var t: float = since / 0.6
		for index: int in 10:
			var side: float = -1.0 if index % 2 == 0 else 1.0
			var from := Vector2(silk.position.x + silk.size.x * (0.5 + side * (0.15 + _noise[70 + index] * 0.4)), foot + ROD)
			var at: Vector2 = from + Vector2(side * (6.0 + _noise[80 + index] * 22.0) * t, (4.0 + _noise[84 + index] * 10.0) * t - 8.0 * t * t)
			_front.draw_rect(Rect2(at, Vector2(3, 3)), Color(UiPalette.PAPER, 0.5 * (1.0 - t)))


func _rod(rod: Rect2) -> void:
	_front.draw_rect(rod.grow(1.0), Color(0, 0, 0, 0.55))
	_front.draw_rect(rod, UiPalette.WOOD)
	_front.draw_rect(Rect2(rod.position, Vector2(rod.size.x, 3.0)), UiPalette.PLANK)
	_front.draw_rect(Rect2(rod.position.x, rod.end.y - 3.0, rod.size.x, 3.0), UiPalette.WOOD_SIDE)
	for end: float in [rod.position.x - 2.0, rod.end.x - 6.0]:
		_front.draw_rect(Rect2(end, rod.position.y - 2.0, 8.0, rod.size.y + 4.0), UiPalette.BRONZE)
		_front.draw_rect(Rect2(end, rod.position.y - 2.0, 8.0, 3.0), UiPalette.GOLD.darkened(0.1))
		_front.draw_rect(Rect2(end, rod.end.y - 1.0, 8.0, 3.0), UiPalette.BRONZE_SIDE)
