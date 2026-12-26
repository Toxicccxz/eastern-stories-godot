class_name GiftStar
extends Control
## The eight 天赋 as a star (角色页重做): an eight-sided seal in the middle is what everyone is born
## with (`base`), and each gift is a ray out of it as long as the gift has grown past that — so a
## new character's star is the bare seal, and it opens its own way as skills raise the gifts. A
## gift under `base` cuts a grey notch into the seal. The numbers stand in two columns of four
## beside the star (each a PairCell: the mouse rests on it, the keys stop on it), a thin line
## from each to its ray; the one being read lights with its ray.

## score.c's order: the first four down the left column, the last four down the right.
const ORDER: Array[StringName] = [&"strength", &"courage", &"intelligence", &"spirituality", &"composure", &"personality", &"constitution", &"karma"]
## The seal's radius, a ray's length per point over `base` and the longest ray.
const CORE: float = 18.0
const PER_POINT: float = 2.0
const LONGEST: float = 50.0
const ROW: float = 30.0
const CELL_HEIGHT: float = 24.0
const COLUMN_LEAST: float = 72.0
const CHANGE_ROOM: float = 34.0
const GAP: float = 12.0
## The star is never smaller than this share of its own size (a column of long words takes the
## rest), nor larger than this.
const GROW_LEAST: float = 0.8
const GROW_MOST: float = 1.5

var cells: Dictionary[StringName, StatCell] = {}
var values: Dictionary[StringName, int] = {}
var base: int = 30
## How far the rays have grown as the page opens (0..1).
var grown: float = 1.0:
	set(value):
		if not is_equal_approx(grown, value):
			grown = value
			queue_redraw()
var _lit: StringName = &""
var _placing: bool = false


func _init() -> void:
	name = "GiftStar"
	for stat_id: StringName in ORDER:
		var cell := PairCell.new(String(stat_id).capitalize().replace(" ", ""))
		cell.leader = false
		cell.size_flags_horizontal = Control.SIZE_FILL
		cell.focus_entered.connect(_light.bind(stat_id))
		cell.focus_exited.connect(_light.bind(&""))
		cell.mouse_entered.connect(_light.bind(stat_id))
		cell.mouse_exited.connect(_light.bind(&""))
		add_child(cell)
		cells[stat_id] = cell


func show_gift(stat_id: StringName, value: int) -> void:
	if values.get(stat_id, -1) != value:
		values[stat_id] = value
	# The words may have changed with the number or the language: the columns follow them.
	if not _placing:
		_placing = true
		_place.call_deferred()


## The width a column of numbers asks for: its longest name and value side by side.
func _asked_column() -> float:
	var most: float = COLUMN_LEAST
	for stat_id: StringName in cells:
		most = maxf(most, StatCell.text_width(cells[stat_id]) + 14.0)
	return most


## The width at which every gift's name stands whole beside the star at its least size (the
## page gives 天赋 this much where it can: PairCell draws a name that has no room smaller).
func asked_width() -> float:
	return ceilf(_asked_column() * 2.0 + (CORE + LONGEST) * GROW_LEAST * 2.0 + GAP * 2.0)


## The star grows with the room its well gives it (a taller page), up to half as large again,
## and gives way to the columns where a language's words are long.
func grow() -> float:
	if size.y <= 0.0:
		return 1.0
	var side := (size.x - GAP * 2.0) * 0.5 - _asked_column()
	# Keep the normal star on a narrow leaf. Spend only the room for an
	# enlarged star on showing a small signed change beside each gift.
	side = maxf(minf(side, CORE + LONGEST), side - CHANGE_ROOM)
	return clampf(minf((size.y - 6.0) * 0.5, side) / (CORE + LONGEST), GROW_LEAST, GROW_MOST)


func reach() -> float:
	return (CORE + LONGEST) * grow()


## The step from one row of numbers to the next.
func row() -> float:
	return clampf(size.y / 4.8, ROW, ROW + 12.0)


## Its own height (the menu's layout resets custom minimums to what they were first).
func _get_minimum_size() -> Vector2:
	return Vector2(0, maxf((CORE + LONGEST) * GROW_LEAST * 2.0 + 6.0, ROW * 4.0))


## A ray's length for a gift of `value` (negative: a notch into the seal).
func ray_length(value: int) -> float:
	return clampf(float(value - base) * PER_POINT, -CORE * 0.6, LONGEST) * grow()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_place()


## Let spare paper hold a signed change between name and value. This adds
## nothing to the minimum width of the page.
func column() -> float:
	return clampf((size.x - reach() * 2.0 - GAP * 2.0) * 0.5, COLUMN_LEAST, _asked_column() + CHANGE_ROOM)


## Where gift `index`'s cell stands: the first four down the left of the star, the rest down
## its right.
func cell_rect(index: int) -> Rect2:
	var middle: Vector2 = size * 0.5
	var wide: float = column()
	var left: bool = index < 4
	var y: float = middle.y + (float(index % 4) - 1.5) * row() - CELL_HEIGHT * 0.5
	return Rect2(middle.x - reach() - GAP - wide if left else middle.x + reach() + GAP, roundf(y), wide, CELL_HEIGHT)


func _place() -> void:
	_placing = false
	for index: int in ORDER.size():
		var cell: StatCell = cells[ORDER[index]]
		var rect: Rect2 = cell_rect(index)
		cell.position = rect.position
		cell.size = rect.size
	queue_redraw()


func _light(stat_id: StringName) -> void:
	if _lit == stat_id:
		return
	_lit = stat_id
	for id: StringName in cells:
		(cells[id] as PairCell).lit = id == stat_id
	queue_redraw()


## The way gift `index`'s ray points: the left column's four fan down the star's left side, the
## right column's four down its right.
static func _direction(index: int) -> Vector2:
	var off: float = PI / 8.0 + float(index % 4) * PI / 4.0
	return Vector2.from_angle(-PI * 0.5 - off if index < 4 else -PI * 0.5 + off)


func _draw() -> void:
	var middle: Vector2 = (size * 0.5).round()
	var core: float = CORE * grow()
	# A faint wash picks the chart out from the paper, even at the birth value.
	draw_colored_polygon(_octagon(middle, reach(), false), Color(HudArt.BROWN, 0.06))
	# The rings a ray is read against: every ten points past what one is born with.
	for step: int in [10, 20]:
		var ring: float = core + float(step) * PER_POINT * grow()
		if ring > reach() + 0.5:
			break
		draw_polyline(_octagon(middle, ring, true), Color(HudArt.BROWN, 0.23), 1.0)
	draw_polyline(_octagon(middle, reach(), true), Color(HudArt.BROWN, 0.52), 1.0)
	for index: int in ORDER.size():
		var stat_id: StringName = ORDER[index]
		var along: Vector2 = _direction(index)
		var across := Vector2(-along.y, along.x)
		var lit: bool = stat_id == _lit
		var line := HudArt.RED if lit else Color(HudArt.BROWN, 0.58)
		var rim: Vector2 = middle + along * reach()
		var cell: Rect2 = cell_rect(index)
		var to := Vector2(cell.end.x + 3.0 if index < 4 else cell.position.x - 3.0, cell.position.y + cell.size.y * 0.5)
		draw_line(middle + along * core, rim, line if lit else Color(HudArt.BROWN, 0.25), 1.0)
		draw_line(rim, to, line, 1.0)
		draw_rect(Rect2(to - Vector2(1.5, 1.5), Vector2(3, 3)), line)
		var length: float = ray_length(int(values.get(stat_id, base))) * grown
		if length > 0.5:
			var root: Vector2 = middle + along * (core - 2.0)
			var tip: Vector2 = middle + along * (core + length)
			var half: float = 4.0 + minf(length, 30.0) * 0.1
			var body: Color = HudArt.RED if lit else UiPalette.INK_LORE
			draw_colored_polygon(PackedVector2Array([root - across * half, tip, root + across * half]), body.darkened(0.35))
			draw_colored_polygon(PackedVector2Array([root - across * half * 0.45, tip, root + across * half * 0.45]), body)
			draw_rect(Rect2(tip - Vector2(2, 2), Vector2(4, 4)), body)
	draw_colored_polygon(_octagon(middle, core + 3.0, false), HudArt.PAPER)
	draw_polyline(_octagon(middle, core + 3.0, true), HudArt.FADE, 1.0)
	draw_colored_polygon(_octagon(middle, core, false), UiPalette.LACQUER.lightened(0.1))
	draw_polyline(_octagon(middle, core - 4.0, true), Color(UiPalette.BONE, 0.7), 2.0)
	draw_rect(Rect2(middle - Vector2(3, 3), Vector2(6, 6)), UiPalette.BONE)
	for index: int in ORDER.size():
		var length: float = ray_length(int(values.get(ORDER[index], base)))
		if length < -0.5:
			var along: Vector2 = _direction(index)
			var across := Vector2(-along.y, along.x)
			var rim: Vector2 = middle + along * core
			draw_colored_polygon(PackedVector2Array([rim - across * 5.0, rim + along * length, rim + across * 5.0]), UiPalette.STONE_SIDE)


## An eight-sided outline round `middle`, its flats facing the rays.
static func _octagon(middle: Vector2, radius: float, closed: bool) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index: int in 8:
		points.append(middle + Vector2.from_angle(-PI * 0.5 + float(index) * TAU / 8.0) * radius / cos(PI / 8.0))
	if closed:
		points.append(points[0])
	return points
