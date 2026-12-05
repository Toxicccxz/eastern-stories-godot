class_name GiftStar
extends Control
## The eight 天赋 as a star (角色页重做): an eight-sided seal in the middle is what everyone is born
## with (`base`), and each gift is a ray out of it as long as the gift has grown past that — so a
## new character's star is the bare seal, and it opens its own way as skills raise the gifts. A
## gift under `base` cuts a grey notch into the seal. Each gift's number is a StatCell beside its
## ray (the mouse rests on it, the keys stop on it; its ray lights).

const ORDER: Array[StringName] = [&"strength", &"courage", &"intelligence", &"spirituality", &"composure", &"personality", &"constitution", &"karma"]
## The seal's radius, a ray's length per point over `base` and the longest ray.
const CORE: float = 20.0
const PER_POINT: float = 2.0
const LONGEST: float = 60.0
## The 星盘 look: the gap between the star and the first of the arcs round it, and an arc's width
## with its gap.
const RING_GAP: float = 18.0
const RING_STEP: float = 17.0
const RING_WIDTH: float = 10.0
## The arcs leave this much open at the foot (radians).
const RING_OPEN: float = 1.1
const CELL_HEIGHT: float = 22.0

var cells: Dictionary[StringName, StatCell] = {}
var values: Dictionary[StringName, int] = {}
var base: int = 30
## How far the rays have grown as the page opens (0..1).
var grown: float = 1.0:
	set(value):
		if not is_equal_approx(grown, value):
			grown = value
			queue_redraw()
## The whole star larger (the 星盘 look's middle).
var scale_up: float = 1.0:
	set(value):
		if not is_equal_approx(scale_up, value):
			scale_up = value
			_fit()
## The 星盘 look: 精 / 气 / 神 as arcs round the star, innermost first (each bar's own numbers and
## how far it has run out); empty: none.
var rings: Array[VitalBar] = []:
	set(value):
		rings = value
		_fit()
var _lit: StringName = &""


func _init() -> void:
	name = "GiftStar"
	for stat_id: StringName in ORDER:
		var cell := StatCell.new(String(stat_id).capitalize().replace(" ", ""))
		cell.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
		cell.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cell.clip_text = true
		cell.focus_entered.connect(_light.bind(stat_id))
		cell.focus_exited.connect(_light.bind(&""))
		cell.mouse_entered.connect(_light.bind(stat_id))
		cell.mouse_exited.connect(_light.bind(&""))
		add_child(cell)
		cells[stat_id] = cell


func show_gift(stat_id: StringName, value: int) -> void:
	if values.get(stat_id, -1) != value:
		values[stat_id] = value
		_place.call_deferred()


func reach() -> float:
	return (CORE + LONGEST) * scale_up


## How far the whole figure reaches from its middle: the rays, and the arcs round them.
func outer() -> float:
	return reach() + (RING_GAP + RING_STEP * float(rings.size()) if not rings.is_empty() else 0.0)


func _fit() -> void:
	update_minimum_size()
	_place()


## Its own height (the menu's layout resets custom minimums to what they were first).
func _get_minimum_size() -> Vector2:
	return Vector2(0, outer() * 2.0 + CELL_HEIGHT * 2.0 + 4.0)


## A ray's length for a gift of `value` (negative: a notch into the seal).
func ray_length(value: int) -> float:
	return clampf(float(value - base) * PER_POINT, -CORE * 0.6, LONGEST) * scale_up


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_place()


## The star in the middle; the four gifts on the axes over, under and beside it, the four
## between them at the corners.
func _place() -> void:
	var middle: Vector2 = size * 0.5
	var out: float = outer()
	var side: float = maxf(40.0, middle.x - out - 8.0)
	var across: float = minf(size.x, maxf(120.0, out * 2.0))
	for index: int in ORDER.size():
		var cell: StatCell = cells[ORDER[index]]
		var rect: Rect2
		match index:
			0: rect = Rect2(middle.x - across * 0.5, middle.y - out - CELL_HEIGHT - 2.0, across, CELL_HEIGHT)
			4: rect = Rect2(middle.x - across * 0.5, middle.y + out + 2.0, across, CELL_HEIGHT)
			2: rect = Rect2(middle.x + out + 8.0, middle.y - CELL_HEIGHT * 0.5, side, CELL_HEIGHT)
			6: rect = Rect2(0, middle.y - CELL_HEIGHT * 0.5, side, CELL_HEIGHT)
			1: rect = Rect2(middle.x + out * 0.74 + 8.0, middle.y - out * 0.74 - CELL_HEIGHT, middle.x - out * 0.74 - 8.0, CELL_HEIGHT)
			3: rect = Rect2(middle.x + out * 0.74 + 8.0, middle.y + out * 0.74, middle.x - out * 0.74 - 8.0, CELL_HEIGHT)
			5: rect = Rect2(0, middle.y + out * 0.74, middle.x - out * 0.74 - 8.0, CELL_HEIGHT)
			_: rect = Rect2(0, middle.y - out * 0.74 - CELL_HEIGHT, middle.x - out * 0.74 - 8.0, CELL_HEIGHT)
		# As wide as its words (the frame of the keys' focus goes round the cell), against the star.
		var words: float = minf(rect.size.x, StatCell.text_width(cell) + 6.0)
		if index in [0, 4]:
			rect.position.x += (rect.size.x - words) * 0.5
		elif index in [5, 6, 7]:
			rect.position.x = rect.end.x - words
		rect.size.x = words
		cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.position = rect.position
		cell.size = rect.size
	queue_redraw()


func _light(stat_id: StringName) -> void:
	if _lit != stat_id:
		_lit = stat_id
		queue_redraw()


static func _direction(index: int) -> Vector2:
	return Vector2.from_angle(-PI * 0.5 + float(index) * TAU / 8.0)


func _draw() -> void:
	var middle: Vector2 = size * 0.5
	var core: float = CORE * scale_up
	_draw_rings(middle)
	# The rings a ray is read against: every ten points past what one is born with.
	for step: int in [10, 20, 30]:
		var ring: float = core + float(step) * PER_POINT * scale_up
		if ring > reach() + 0.5:
			break
		draw_polyline(_octagon(middle, ring, true), Color(UiPalette.BONE, 0.10), 1.0)
	for index: int in ORDER.size():
		var stat_id: StringName = ORDER[index]
		var along: Vector2 = _direction(index)
		var across := Vector2(-along.y, along.x)
		var lit: bool = stat_id == _lit
		draw_line(middle + along * core, middle + along * reach(), Color(UiPalette.BONE, 0.22 if lit else 0.08), 1.0)
		var length: float = ray_length(int(values.get(stat_id, base))) * grown
		if length > 0.5:
			var root: Vector2 = middle + along * (core - 2.0)
			var tip: Vector2 = middle + along * (core + length)
			var half: float = (4.0 + minf(length, 30.0) * 0.1) * scale_up
			var body: Color = UiPalette.LANTERN if lit else UiPalette.GOLD
			draw_colored_polygon(PackedVector2Array([root - across * half, tip, root + across * half]), body.darkened(0.35))
			draw_colored_polygon(PackedVector2Array([root - across * half * 0.45, tip, root + across * half * 0.45]), body)
			draw_rect(Rect2(tip - Vector2(2, 2), Vector2(4, 4)), UiPalette.LIGHT_TEXT)
	draw_colored_polygon(_octagon(middle, core + 3.0, false), Color(0, 0, 0, 0.4))
	draw_colored_polygon(_octagon(middle, core, false), UiPalette.LACQUER.lightened(0.1))
	draw_polyline(_octagon(middle, core - 4.0 * scale_up, true), Color(UiPalette.BONE, 0.7), 2.0)
	draw_rect(Rect2(middle - Vector2(3, 3) * scale_up, Vector2(6, 6) * scale_up), UiPalette.BONE)
	for index: int in ORDER.size():
		var length: float = ray_length(int(values.get(ORDER[index], base)))
		if length < -0.5:
			var along: Vector2 = _direction(index)
			var across := Vector2(-along.y, along.x)
			var rim: Vector2 = middle + along * core
			draw_colored_polygon(PackedVector2Array([rim - across * 5.0 * scale_up, rim + along * length, rim + across * 5.0 * scale_up]), UiPalette.STONE_SIDE)


## An eight-sided outline round `middle`, its flats facing the rays' gaps.
static func _octagon(middle: Vector2, radius: float, closed: bool) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index: int in 8:
		points.append(middle + Vector2.from_angle(-PI * 0.5 + (float(index) + 0.5) * TAU / 8.0) * radius)
	if closed:
		points.append(points[0])
	return points


## 精 / 气 / 神 round the star: each an arc open at the foot, read as its bar is — the lit part
## what one has, the dark groove what rest brings back, a gold tick at the effective maximum and
## broken strokes after it for what a wound holds down.
func _draw_rings(middle: Vector2) -> void:
	var from: float = PI * 0.5 + RING_OPEN * 0.5
	var whole: float = TAU - RING_OPEN
	for index: int in rings.size():
		var bar: VitalBar = rings[index]
		var radius: float = reach() + RING_GAP + RING_STEP * float(index)
		var share: Vector2 = bar.shares()
		draw_arc(middle, radius, from, from + whole, 64, UiPalette.INK, RING_WIDTH)
		if share.y < 0.999:
			var strokes: int = maxi(1, int((1.0 - share.y) * 40.0))
			for stroke: int in strokes:
				var a: float = from + whole * lerpf(share.y, 1.0, float(stroke) / float(strokes))
				var b: float = from + whole * lerpf(share.y, 1.0, (float(stroke) + 0.55) / float(strokes))
				draw_arc(middle, radius, a, b, 4, bar.colour.darkened(0.5), RING_WIDTH - 2.0)
		if share.x * bar.shown > 0.002:
			draw_arc(middle, radius, from, from + whole * share.x * bar.shown, 64, bar.colour, RING_WIDTH - 2.0)
			var tip: Vector2 = middle + Vector2.from_angle(from + whole * share.x * bar.shown) * radius
			draw_rect(Rect2(tip - Vector2(3, 3), Vector2(6, 6)), bar.colour.lightened(0.55))
		if share.y < 0.999:
			var at: Vector2 = Vector2.from_angle(from + whole * share.y)
			draw_line(middle + at * (radius - RING_WIDTH * 0.5 - 2.0), middle + at * (radius + RING_WIDTH * 0.5 + 2.0), UiPalette.GOLD, 2.0)
