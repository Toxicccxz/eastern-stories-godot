class_name VitalBar
extends BattleHudPaint
## One of 精 / 气 / 神 as one brush stroke that says three things (角色页重做; 笔触, DECISIONS
## 「别的界面用同一套画」): the stroke's whole length is the maximum, the coloured part what one has
## now, the dark ink after it what rest brings back (up to the effective maximum), and the cracked
## end what a wound holds down until it is healed — as on the fight's plates (BattleHudPlate). A
## number with no effective maximum (内力, 可用潜能) is shown with `effective` = `maximum`: no cracks.
## The 角色 page and the status card's 精气神 use it.

## From this height the stroke is wet along its top, and cracks show on what a wound holds down.
const WET: float = 9.0
const TRACE_SECONDS := 0.36

var colour: Color
## What the coloured part is written on: the fight's dark ink; a number that is no 精气神 takes a
## pale wash on the page's paper.
var ground: Color = bar_colour("empty")
var current: int = 0
var effective: int = 0
var maximum: int = 0
var _from: float = 0.0
var _trace: float = 0.0
## How far the lit part has run out as the page opens (0..1).
var shown: float = 1.0:
	set(value):
		if not is_equal_approx(shown, value):
			shown = value
			queue_redraw()


func _init(node_name: String, p_colour: Color, height: float = 14.0) -> void:
	super()
	name = node_name
	colour = p_colour
	custom_minimum_size.y = height
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(func() -> void: _strokes.clear())
	hidden.connect(_stop_trace)
	set_process(false)


func show_track(p_current: int, p_effective: int, p_maximum: int, live: bool = false) -> void:
	if p_current == current and p_effective == effective and p_maximum == maximum:
		return
	# The HUD shows the new values immediately. Leave a little wet ink only
	# over the part actually spent or regained, never on a change of scale.
	if live and maximum > 0 and p_maximum == maximum and p_current != current and is_visible_in_tree() and GameContent.catalog().pacing().feel.menu_fade_seconds > 0.0:
		var old := shares().x
		var next := clampf(float(p_current) / maximum, 0, 1)
		_from = _edge(old) if (old - _from) * (next - old) > 0.0 else old
		_trace = TRACE_SECONDS
		set_process(true)
	else:
		_stop_trace()
	current = p_current
	effective = p_effective
	maximum = p_maximum
	queue_redraw()


func _edge(to: float) -> float:
	return lerpf(to, _from, smoothstep(0.0, TRACE_SECONDS * 0.82, _trace))


func _process(delta: float) -> void:
	_trace = maxf(0.0, _trace - delta)
	set_process(_trace > 0.0)
	queue_redraw()


func _stop_trace() -> void:
	if _trace > 0.0:
		_trace = 0.0
		set_process(false)
		queue_redraw()


## The lit part's share of the bar, and where the effective maximum stands on it (0..1).
func shares() -> Vector2:
	if maximum <= 0:
		# Nothing to have yet (内力 before the first sitting): an empty groove, nothing held down.
		return Vector2(0.0, 1.0)
	var most: float = float(maxi(maximum, 1))
	return Vector2(clampf(float(current) / most, 0.0, 1.0), clampf(float(effective) / most, 0.0, 1.0))


func _draw() -> void:
	if size.x < 8.0 or size.y < 2.0:
		return
	ci = get_canvas_item()
	var share: Vector2 = shares()
	var held: float = size.x * share.y
	var stroke: Stroke = stroke_of(name, size.x, size.y, size.y * 0.55)
	lay(stroke, Vector2.ZERO, 0.0, stroke.w, ground)
	var worn: bool = share.y < 0.995
	if worn:
		lay(stroke, Vector2.ZERO, held, stroke.w, bar_colour("worn"))
	var lit: float = size.x * share.x * shown
	lay(stroke, Vector2.ZERO, 0.0, lit, colour)
	if _trace > 0.0:
		var edge := _edge(share.x) * size.x
		var tint := Color("ffe595") if _from < share.x else Color("fa8864")
		lay(stroke, Vector2.ZERO, minf(lit, edge), maxf(lit, edge), Color(tint, 0.85 * _trace / TRACE_SECONDS))
	if size.y < WET:
		return
	var top: Stroke = stroke_of(name + "Wet", size.x, size.y * 0.36, size.y)
	lay(top, Vector2(0.0, 1.0), 0.0, lit - size.y * 0.6, Color(colour.lightened(0.3), 0.8))
	if worn:
		_crack(held)


## The wounds: cracks over what they have taken off the end.
func _crack(from_x: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var x: float = from_x + 4.0
	while x < size.x - 4.0:
		var from := Vector2(x, rng.randf() * size.y * 0.2)
		for k: int in 2 + rng.randi() % 2:
			var to := from + Vector2(rng.randf_range(-4.0, 4.0), size.y * rng.randf_range(0.28, 0.42))
			draw_line(from, to.min(Vector2(size.x, size.y)), Color(BLACK, 0.85), 1.5)
			from = to
		x += rng.randf_range(8.0, 18.0)
