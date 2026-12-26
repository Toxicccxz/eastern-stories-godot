class_name ActionFeedback
extends Node2D
## The ink on a control that just changed. One mark per control, never another
## stop for focus or a row for the layout. The result itself is already readable.

const LIFE := 0.78
const JOIN := 0.46
const LINE := 0.38
const GOLD := Color("ffcf67")
const RED := Color("e66747")
const INK := Color("26594d")
const RUST := Color("8e3723")
const PX := 18

var amount: int = 0
var success: bool = false
var _age: float = 0.0
var _anchor: Control
var _words: String
var _width: float
var _slot: Callable


static func of(anchor: Control) -> ActionFeedback:
	if not is_instance_valid(anchor):
		return null
	var mark := anchor.get_node_or_null(^"ActionFeedback") as ActionFeedback
	return mark if mark != null and mark.is_processing() else null


static func clear_for(anchor: Control) -> void:
	var mark := of(anchor)
	if mark != null:
		mark._stop()


static func _start(anchor: Control) -> ActionFeedback:
	if not is_instance_valid(anchor) or not anchor.is_visible_in_tree():
		return null
	if GameContent.catalog().pacing().feel.menu_fade_seconds <= 0.0:
		clear_for(anchor)
		return null
	var mark := anchor.get_node_or_null(^"ActionFeedback") as ActionFeedback
	if mark == null:
		mark = ActionFeedback.new()
		mark.name = "ActionFeedback"
		mark._anchor = anchor
		anchor.add_child(mark, false, Node.INTERNAL_MODE_BACK)
		mark.hidden.connect(mark._stop)
	if mark._age > JOIN:
		mark.amount = 0
	mark._slot = Callable()
	mark._age = 0.0
	mark.set_process(true)
	mark.queue_redraw()
	return mark


static func pulse(anchor: Control, ok: bool) -> void:
	var mark := _start(anchor)
	if mark != null:
		mark.amount = 0
		mark.success = ok


## Combine successive spends or gains, in base units. A reversal starts afresh.
## An optional formatter (money) takes the absolute value after addition.
static func within(anchor: Control, delta: int, slot: Callable = Callable(), format_amount: Callable = Callable()) -> void:
	if delta == 0:
		return
	var mark := _start(anchor)
	if mark == null:
		return
	mark.amount = mark.amount + delta if signi(mark.amount) == signi(delta) else delta
	mark.success = delta > 0
	mark._slot = slot
	var n := absi(mark.amount)
	mark._words = ("+" if delta > 0 else "-") + (String(format_amount.call(n)) if format_amount.is_valid() else str(n))
	mark._width = ceilf(GameTheme.text_font().get_string_size(mark._words, HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x) + 12


## On a purse or currency label, keep the change near the words. A long
## translation or a wrapped sum leaves only the stroke underneath.
static func beside(label: Label, delta: int, format_amount: Callable = Callable()) -> void:
	within(label, delta, _space_after.bind(label), format_amount)


static func _space_after(label: Label) -> Rect2:
	if label.horizontal_alignment != HORIZONTAL_ALIGNMENT_LEFT:
		return Rect2()
	var words := label.atr(label.text) if label.can_auto_translate() else label.text
	var px := label.get_theme_font_size("font_size")
	var left := label.get_theme_font("font").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 8.0
	return Rect2(left, 0, minf(132, label.size.x - left), label.size.y)


func _stop() -> void:
	amount = 0
	_slot = Callable()
	set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	if _age >= (LINE if amount == 0 else LIFE):
		_stop()
	else:
		queue_redraw()


func _draw() -> void:
	if not is_processing():
		return
	var size := _anchor.size
	var tint := INK if success else RUST
	var light := GOLD if success else RED
	var slot := Rect2(Vector2.ZERO, size)
	if _slot.is_valid():
		slot = _slot.call()
	var line := slot if amount == 0 or slot.size.x >= _width else Rect2(Vector2.ZERO, size)
	if _age < LINE and line.size.x >= 8:
		var t := _age / LINE
		var a := 1.0 - smoothstep(0.48, 1.0, t)
		var y := line.end.y - 0.5 if line.size.y <= 28 else line.end.y - 2.0
		var head := lerpf(line.position.x + 3, line.end.x - 3.0, 1.0 - pow(1.0 - t, 3))
		var tail := Vector2(line.position.x + 3, y)
		var tip := Vector2(head, y)
		if not success and amount == 0:
			# A refusal checks the stroke twice. Keep the target itself still.
			tip.y -= 3.0 * absf(sin(t * TAU))
		draw_line(tail, tip, Color(tint, a), 4.0)
		draw_line(tail, tip, Color(light, a), 2.0)
		draw_circle(tip, 3.0, Color(light, a))
	if amount == 0 or slot.size.x < _width:
		return
	var t := _age / LIFE
	var fade := 1.0 - smoothstep(0.68, 1.0, t)
	var at := (slot.get_center() - Vector2(_width * 0.5, 0)).round()
	var edge := Rect2(at - Vector2(0, 11), Vector2(_width, 22))
	draw_rect(edge, Color(tint, fade))
	draw_rect(edge.grow(-1), Color(GOLD, fade * 0.8), false)
	var font := GameTheme.text_font()
	var base := roundf(font.get_ascent(PX) - font.get_height(PX) * 0.5)
	draw_string(font, at + Vector2(0, base), _words, HORIZONTAL_ALIGNMENT_CENTER, _width, PX, Color("fff5d8", fade))
