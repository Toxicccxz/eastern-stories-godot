class_name TipSpotlight
extends Control

## What a 新手提示 points at, shown (TipCoach; DECISIONS「新手提示」, 引导步): a frame round the
## target that pulses, a ring that spreads from it and fades; for a guide the rest of the screen
## dimmed, leaving the target and any sign to read lit. A key the guide does not take makes the frame
## shake once (`nudge`). It draws only: the input is the coach's.

## The dim over what is not the target.
const DIM: Color = Color(0.03, 0.025, 0.04, 0.66)
const FRAME: Color = UiPalette.LANTERN
const REFUSED: Color = UiPalette.WARNING
## One pulse of the frame, one spreading ring (seconds).
const PULSE_SECONDS: float = 1.1
## The ring spreads this far from the frame (logical pixels).
const RING_REACH: float = 16.0
const FRAME_WIDTH: float = 2.0
## The corners' marks reach this far along each side.
const CORNER: float = 12.0
const NUDGE_SECONDS: float = 0.3
const NUDGE_REACH: float = 7.0
## The dim and the frame come and go in this long.
const FADE_SECONDS: float = 0.18

var _hole := Rect2()
var _also := Rect2()
var _dims: bool = false
var _lit: bool = false
var _age: float = 0.0
var _nudge: float = 0.0
## 0 away, 1 shown.
var _shown: float = 0.0


func _init() -> void:
	name = "TipSpotlight"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Lights `rect` (empty: nothing framed); `dims`: the rest of the screen goes dark (a guide).
## A second thing to read (like the seal above the foe) stays lit but takes no input.
func light(rect: Rect2, dims: bool, also: Rect2 = Rect2()) -> void:
	if not _lit:
		_age = 0.0
	_lit = dims or rect.has_area()
	_hole = rect
	_also = also.grow(CORNER * 0.5) if also.has_area() else Rect2()
	_dims = dims


## Nothing lit (it fades away).
func clear() -> void:
	_lit = false


## The lit rectangle (empty for none).
func hole() -> Rect2:
	return _hole if _lit else Rect2()


func reading_hole() -> Rect2:
	return _also if _lit else Rect2()


## Whether the rest of the screen is dimmed now.
func dims() -> bool:
	return _lit and _dims


## A press the guide did not take: the frame shakes once.
func nudge() -> void:
	_nudge = NUDGE_SECONDS


## The frame is shaking (tests).
func nudged() -> bool:
	return _nudge > 0.0


func _process(delta: float) -> void:
	_shown = move_toward(_shown, 1.0 if _lit else 0.0, delta / FADE_SECONDS)
	visible = _shown > 0.0
	if not visible:
		return
	_age += delta
	_nudge = maxf(0.0, _nudge - delta)
	queue_redraw()


## The four bands around a hole, clipped to this part of the screen. Cutting the second
## hole out of each band also handles the two touching or overlapping.
static func _bands(view: Rect2, cut: Rect2) -> Array[Rect2]:
	var hole: Rect2 = cut.intersection(view)
	if not hole.has_area():
		return [view]
	return [
		Rect2(view.position.x, view.position.y, view.size.x, hole.position.y - view.position.y),
		Rect2(view.position.x, hole.end.y, view.size.x, view.end.y - hole.end.y),
		Rect2(view.position.x, hole.position.y, hole.position.x - view.position.x, hole.size.y),
		Rect2(hole.end.x, hole.position.y, view.end.x - hole.end.x, hole.size.y),
	]


func _draw() -> void:
	var view := Rect2(Vector2.ZERO, size)
	var hole: Rect2 = _hole.intersection(view) if _hole.has_area() else Rect2()
	if _dims:
		var dim := Color(DIM, DIM.a * _shown)
		for band: Rect2 in _bands(view, hole):
			for part: Rect2 in _bands(band, _also):
				if part.has_area():
					draw_rect(part, dim)
		if _also.has_area():
			draw_rect(_also, Color(FRAME, _shown), false, FRAME_WIDTH)
	if not hole.has_area():
		return
	var shake: float = 0.0
	var color: Color = FRAME
	if _nudge > 0.0:
		var left: float = _nudge / NUDGE_SECONDS
		shake = sin(_age * 46.0) * NUDGE_REACH * left
		color = FRAME.lerp(REFUSED, left)
	var beat: float = fposmod(_age, PULSE_SECONDS) / PULSE_SECONDS
	var frame: Rect2 = hole
	frame.position.x += shake
	# The ring: out from the frame, fading.
	draw_rect(frame.grow(beat * RING_REACH), Color(color, (1.0 - beat) * 0.7 * _shown), false, FRAME_WIDTH)
	# The frame: breathing.
	var breath: float = 0.62 + 0.38 * (0.5 + 0.5 * cos(beat * TAU))
	draw_rect(frame, Color(color, breath * _shown), false, FRAME_WIDTH)
	# The corners: solid.
	var solid := Color(color, _shown)
	var reach: float = minf(CORNER, minf(frame.size.x, frame.size.y) / 2.0)
	for corner: Vector2 in [frame.position, Vector2(frame.end.x, frame.position.y), frame.end, Vector2(frame.position.x, frame.end.y)]:
		var inward := Vector2(1.0 if corner.x == frame.position.x else -1.0, 1.0 if corner.y == frame.position.y else -1.0)
		draw_line(corner, corner + Vector2(inward.x * reach, 0.0), solid, FRAME_WIDTH * 2.0)
		draw_line(corner, corner + Vector2(0.0, inward.y * reach), solid, FRAME_WIDTH * 2.0)
