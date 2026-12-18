class_name VitalBar
extends Control
## One of 精 / 气 / 神 on the 角色 page as one bar that says three things (角色页重做): the bar's
## whole length is the maximum, the lit part what one has now, the dark groove after it what rest
## brings back (up to the effective maximum, marked by a gold tick), and the hatched end what a
## wound holds down until it is healed. A number with no effective maximum (内力, 可用潜能) is
## shown with `effective` = `maximum`: no tick, no hatch.

const HATCH_STEP: float = 7.0

var colour: Color
var current: int = 0
var effective: int = 0
var maximum: int = 0
## How far the lit part has run out as the page opens (0..1).
var shown: float = 1.0:
	set(value):
		if not is_equal_approx(shown, value):
			shown = value
			queue_redraw()


func _init(node_name: String, p_colour: Color, height: float = 14.0) -> void:
	name = node_name
	colour = p_colour
	custom_minimum_size.y = height
	mouse_filter = Control.MOUSE_FILTER_STOP


func show_track(p_current: int, p_effective: int, p_maximum: int) -> void:
	if p_current == current and p_effective == effective and p_maximum == maximum:
		return
	current = p_current
	effective = p_effective
	maximum = p_maximum
	queue_redraw()


## The lit part's share of the bar, and where the effective maximum stands on it (0..1).
func shares() -> Vector2:
	if maximum <= 0:
		# Nothing to have yet (内力 before the first sitting): an empty groove, nothing held down.
		return Vector2(0.0, 1.0)
	var most: float = float(maxi(maximum, 1))
	return Vector2(clampf(float(current) / most, 0.0, 1.0), clampf(float(effective) / most, 0.0, 1.0))


func _draw() -> void:
	var wide: float = size.x
	var high: float = size.y
	if wide <= 0.0 or high <= 0.0:
		return
	var share: Vector2 = shares()
	var lit: float = roundf(wide * share.x * shown)
	var held: float = roundf(wide * share.y)
	draw_rect(Rect2(0, 0, wide, high).grow(1), Color("a27c4c"))
	draw_rect(Rect2(0, 0, wide, high), Color("d4bd92"))
	draw_rect(Rect2(0, 0, wide, 2), Color("64401d41"))
	if held < wide - 0.5:
		# What a wound holds down: slanted strokes in the bar's own colour, dimmed.
		draw_rect(Rect2(held, 0, wide - held, high), colour.darkened(0.82))
		var stroke: Color = colour.darkened(0.45)
		var x: float = held - high
		while x < wide:
			var from: float = clampf((held - x) / high, 0.0, 1.0)
			var to: float = clampf((wide - x) / high, 0.0, 1.0)
			if to > from:
				draw_line(Vector2(x + from * high, high - from * high), Vector2(x + to * high, high - to * high), stroke, 2.0)
			x += HATCH_STEP
	if lit > 0.0:
		draw_rect(Rect2(0, 0, lit, high), colour)
		draw_rect(Rect2(0, high - 2, lit, 2), colour.darkened(0.25))
		draw_rect(Rect2(0, 0, lit, 2), colour.lightened(0.25))
		draw_rect(Rect2(maxf(0.0, lit - 2), 0, minf(2.0, lit), high), colour.lightened(0.55))
	if held < wide - 0.5:
		draw_rect(Rect2(held - 1, -3, 2, high + 6), UiPalette.GOLD)
