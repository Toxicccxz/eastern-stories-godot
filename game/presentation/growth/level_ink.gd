class_name LevelInk
extends BattleHudPaint

## 练功演出's 「一笔墨」 (DECISIONS「跟师父学」): what a run of training came to, as one brush stroke over
## the map — the name of what is trained, then the ink from where the run began to where it gets,
## a diamond at every level on the way with its number over it. As the ink reaches one it jumps:
## the diamond opens, light about it, the number brightens. A 打坐's stroke has only its two ends.
## Presentation only: whoever shows the run says how far it is.

## The stroke's height, and the room its numbers take over it.
const TALL: float = 12.0
const NUMBERS: float = 17.0
const GAP: float = 10.0
## How long a level reached is marked.
const JUMP: float = 0.4
## The least the stroke itself keeps beside a long name; a name that leaves less has a line of its own
## over it, this tall.
const LEAST: float = 180.0
const LINE: float = 20.0
## At most this many numbers along the stroke (a run over thirty levels tells every fifth).
const MARKS: int = 8
const STEPS: Array[int] = [1, 2, 5, 10, 20, 50, 100]
const UNREACHED := Color("6b5338")

## What is trained, as shown.
var title: String = ""
## Where the stroke begins and ends, and how far it is now, in the run's own numbers (a level and
## its share of the next; 内力's maximum).
var from: float = 0.0
var to: float = 1.0
var value: float = 0.0:
	set(now_at):
		if is_equal_approx(value, now_at):
			return
		for mark: int in _marks:
			if mark > from and value < mark and now_at >= mark:
				_jumps[mark] = 0.0
				reached.append(mark)
				set_process(true)
		value = now_at
		queue_redraw()
## The marks the ink has passed since tell() (tests, kits).
var reached: Array[int] = []
var _marks: Array[int] = []
var _told: Array[int] = []
var _jumps: Dictionary[int, float] = {}
var _by_levels: bool = true
## The name stands over the stroke (fit()).
var above: bool = false


func _init() -> void:
	super()
	name = "LevelInk"
	custom_minimum_size.y = NUMBERS + TALL + 4.0
	set_process(false)
	resized.connect(func() -> void: _strokes.clear())


## A new stroke: `p_title` from `p_from` to `p_to`. `levels`: a mark at every whole number between;
## else the two ends alone.
func tell(p_title: String, p_from: float, p_to: float, levels: bool = true) -> void:
	title = p_title
	from = p_from
	_by_levels = levels
	_marks.clear()
	_jumps.clear()
	reached.clear()
	value = p_from
	reach(p_to)


## The stroke goes on to `p_to` from where it is (a run on over the level it was headed for): what it
## has passed stays passed.
func reach(p_to: float) -> void:
	to = maxf(p_to, from + 0.001)
	# (Its length goes by the name before it: cut afresh.)
	_strokes.clear()
	_marks.clear()
	_told.clear()
	var first: int = floori(from)
	var last: int = ceili(to)
	if not _by_levels:
		_marks.assign([first, last])
		_told.assign(_marks)
	else:
		var step: int = STEPS[-1]
		for each: int in STEPS:
			if ceili(float(last - first) / each) + 1 <= MARKS:
				step = each
				break
		for level: int in range(first, last + 1):
			_marks.append(level)
			# (The ends always; the ones between by the step, none right against an end.)
			if level == first or level == last or (level % step == 0 and level - first >= step * 0.5 and last - level >= step * 0.5):
				_told.append(level)
	queue_redraw()


func jumping() -> bool:
	return not _jumps.is_empty()


func _process(delta: float) -> void:
	for mark: int in _jumps.keys():
		_jumps[mark] += delta
		if _jumps[mark] >= JUMP:
			_jumps.erase(mark)
	queue_redraw()
	if _jumps.is_empty():
		set_process(false)


## The name beside the stroke where `room` is wide enough for both, else over it.
func fit(room: float) -> void:
	above = least_wide() > room
	custom_minimum_size.y = _top() + NUMBERS + TALL + 4.0
	_strokes.clear()
	queue_redraw()


func _top() -> float:
	return LINE if above else 0.0


## The width the name takes with the least stroke worth the name after it.
func least_wide() -> float:
	return title_wide() + GAP + LEAST + 16.0


func title_wide() -> float:
	return ceilf(pf.get_string_size(title, L, -1, GameTheme.BODY_SIZE).x) if not title.is_empty() else 0.0


## Where the stroke itself lies: after the name, room for a number at both ends.
func ink_rect() -> Rect2:
	var named: float = 0.0
	if not title.is_empty() and not above:
		named = title_wide() + GAP
	return Rect2(named + 8.0, _top() + NUMBERS, maxf(40.0, size.x - named - 16.0), TALL)


func _draw() -> void:
	ci = get_canvas_item()
	var ink: Rect2 = ink_rect()
	var middle: float = ink.position.y + ink.size.y * 0.5
	if not title.is_empty():
		var at_foot := Vector2(maxf(0.0, roundf((size.x - title_wide()) * 0.5)), LINE - 5.0) if above else Vector2(0.0, roundf(middle + GameTheme.BODY_SIZE * 0.36))
		draw_string_outline(pf, at_foot, title, L, -1, GameTheme.BODY_SIZE, 5, Color(BLACK, 0.9))
		draw_string(pf, at_foot, title, L, -1, GameTheme.BODY_SIZE, LIGHT)
	var stroke: Stroke = stroke_of("level", ink.size.x, ink.size.y, ink.size.y * 1.2)
	var up: float = 0.0
	for mark: int in _jumps:
		up = maxf(up, 3.0 * sin(PI * clampf(_jumps[mark] / (JUMP * 0.5), 0.0, 1.0)))
	var at: Vector2 = ink.position - Vector2(0.0, roundf(up))
	lay(stroke, at, 0.0, stroke.w, Color(BLACK, 0.88))
	var lit: float = ink.size.x * share(value)
	lay(stroke, at, 0.0, lit, GOLD)
	var wet: Stroke = stroke_of("levelWet", ink.size.x, ink.size.y * 0.36, ink.size.y)
	lay(wet, at + Vector2(0.0, 1.0), 0.0, lit - ink.size.y * 0.6, Color(GOLD_PALE, 0.8))
	for mark: int in _marks:
		_draw_mark(mark, Vector2(ink.position.x + ink.size.x * share(mark), middle - roundf(up)))


## How far along the stroke `at` lies (0 … 1).
func share(at: float) -> float:
	return clampf((at - from) / (to - from), 0.0, 1.0)


func _draw_mark(mark: int, c: Vector2) -> void:
	var passed: bool = value >= mark
	var told: bool = _told.has(mark)
	var open: float = 0.0
	if _jumps.has(mark):
		var gone: float = _jumps[mark] / JUMP
		open = 1.0 - gone
		glow(c, 12.0 + 26.0 * gone, Color(GOLD_PALE, 0.9 * open))
	var r: float = (4.5 if told else 2.5) + 5.0 * open
	diamond(c, r + 2.0, BLACK)
	diamond(c, r, GOLD_PALE.lerp(LIGHT, open) if passed else UNREACHED)
	if told:
		var px: int = GameTheme.BODY_SIZE
		word(Vector2(c.x, _top() + NUMBERS * 0.5 - 1.0 - roundf(4.0 * open)), str(mark), px, LIGHT if passed else Color(LIGHT, 0.6), 4)
