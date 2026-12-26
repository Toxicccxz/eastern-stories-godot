class_name BrushBox
extends StyleBox

## 一笔 as a style box (DECISIONS「一笔」): what a button of any kind wears. It is shared by the
## theme; what moves belongs to the control being drawn (its Hand): a chosen row's stroke is
## written in and the last one fades, a press lays another stroke over the word, a line runs
## under what the pointer or the focus is on.

enum Mark { NONE, STROKE, LINE }

const HAND := &"_brush_hand"
const WRITE_SECONDS: float = 0.22
const FADE_SECONDS: float = 0.12
const LINE_SECONDS: float = 0.2

@export var mark: Mark = Mark.NONE
@export var tint: Color = Color.WHITE
## What comes under a word that is pointed at or has the focus: a line (a cancel wears its own
## always, fainter), `foot` from the box's lower edge, and a faint stroke behind it.
@export var under: Color = Color.TRANSPARENT
@export var foot: float = 1.0
@export var wash: Color = Color.TRANSPARENT
## The longest dry end; a centred word is kept clear of it.
@export var tail: float = 26.0
## How far the stroke goes past the box: left, top, right, bottom (the ends change sides when
## the stroke is written from the right).
@export var spread: Vector4 = Vector4(2, 0, 7, 0)
## This box is worn while the control is chosen (a row, a tab, a toggle).
@export var chosen: bool = false
## This box is worn while an action is held down.
@export var held: bool = false
## What lies under the ink (a paper patch), and a thin rule along the foot of a row not chosen.
@export var base: StyleBox
@export var rule: Color = Color.TRANSPARENT
## Drawn whole each time, nothing moving: a line of a drop-down list, which is not a control.
@export var still: bool = false


## What one control's brush is doing.
class Hand extends RefCounted:
	var beats: int = 0
	var down: bool = false
	var fresh: bool = true
	## The stroke worn while chosen, and how far it is written; left over, its strength.
	var worn: BrushBox
	var wrote: float = 1.0
	## A tab can follow the direction of travel. Zero leaves it to the word's seed.
	var direction: int = 0
	var left: float = 0.0
	var fading: bool = false
	## A press's new stroke over the last one.
	var over: float = 1.0
	var line: float = 0.0
	var lit: bool = false
	## Where the word stands in the box, from its left (from, to; nothing: not known).
	var word := Vector2.ZERO
	## What is drawn again while the hand moves (the control itself, or the part that shows it).
	var face: CanvasItem
	var _tweens: Dictionary[StringName, Tween] = {}

	func run(item: Control, what: StringName, from: float, to: float, seconds: float) -> void:
		stop(what)
		set(what, from)
		var tween := item.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween.tween_method(_step.bind(what, item), from, to, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tweens[what] = tween

	func stop(what: StringName) -> void:
		var tween: Tween = _tweens.get(what)
		if tween != null and tween.is_valid():
			tween.kill()
		_tweens.erase(what)

	func tween_of(what: StringName) -> Tween:
		return _tweens.get(what)

	func _step(value: float, what: StringName, item: Control) -> void:
		set(what, value)
		if is_instance_valid(face):
			face.queue_redraw()
		else:
			item.queue_redraw()


static func make(as_mark: Mark, colour: Color, line_colour: Color, content: Vector4) -> BrushBox:
	var box := BrushBox.new()
	box.mark = as_mark
	box.tint = colour
	box.under = line_colour
	box.content_margin_left = content.x
	box.content_margin_top = content.y
	box.content_margin_right = content.z
	box.content_margin_bottom = content.w
	return box


static func hand_of(item: Control) -> Hand:
	if not item.has_meta(HAND):
		item.set_meta(HAND, Hand.new())
	return item.get_meta(HAND)


## The stroke `item` wears is written again (its words are others now).
static func write(item: Control) -> void:
	if item.is_inside_tree():
		hand_of(item).run(item, &"wrote", 0.0, 1.0, WRITE_SECONDS)


## The words `item` shows, for its seed (a control that draws its own words says them in
## `brush_words`).
static func words_of(item: Control) -> String:
	if item.has_meta(&"brush_words"):
		return String(item.get_meta(&"brush_words"))
	# A list's stroke is its own, whatever is chosen on it.
	if item is OptionButton:
		return String(item.name)
	if item is Button and not (item as Button).text.is_empty():
		return (item as Button).text
	if item is Label:
		return (item as Label).text
	return String(item.name)


func _draw(canvas: RID, rect: Rect2) -> void:
	var item := get_current_item_drawn() as Control
	# A button that shows nothing of its own has its stroke from the part over it (paint()).
	if item != null and item.self_modulate.a <= 0.0:
		return
	if still or item == null or not item.is_inside_tree():
		_ground(canvas, rect)
		if mark == Mark.STROKE:
			_lay(canvas, rect, null, 7 + int(rect.position.y), tint, 1.0)
		return
	paint(canvas, rect, item)


## Draws the box for `item`, moving its Hand on. A control that draws itself calls this from its
## own _draw() with the box of the state it is in, and where its word stands in `rect` (from, to);
## one shown by another part (`face`) draws there.
func paint(canvas: RID, rect: Rect2, item: Control, face: CanvasItem = null, word: Vector2 = Vector2.ZERO) -> void:
	var hand := hand_of(item)
	hand.word = word if word.y > word.x else _word_in(rect, item)
	hand.face = face
	var sd := Brush.seed_of(words_of(item))
	_follow(item, hand)
	_ground(canvas, rect)
	if hand.left > 0.0 and hand.worn != null and not chosen:
		hand.worn._lay(canvas, rect, item, sd, Color(hand.worn.tint, hand.worn.tint.a * hand.left), Brush.PASSING)
	if wash.a > 0.0:
		_lay(canvas, rect, item, sd + 2, wash, hand.line)
	if mark == Mark.STROKE:
		if chosen:
			_lay(canvas, rect, item, sd, tint, hand.wrote)
		else:
			if hand.over < 1.0:
				_lay(canvas, rect, item, sd + (hand.beats - 1) * 5, tint, 1.0)
			_lay(canvas, rect, item, sd + hand.beats * 5, tint, hand.over)
	if under.a > 0.0:
		var inset := minf(8.0, rect.size.x * 0.08)
		var at := Vector2(rect.position.x + inset, rect.end.y + foot)
		if mark == Mark.LINE:
			Brush.line(canvas, at, rect.size.x - inset * 2.0, Color(under, under.a * 0.55), 1.0, sd)
		Brush.line(canvas, at, rect.size.x - inset * 2.0, under, hand.line, sd if mark == Mark.LINE else sd + 1)


func _ground(canvas: RID, rect: Rect2) -> void:
	if base != null:
		base.draw(canvas, rect)
	if rule.a > 0.0:
		RenderingServer.canvas_item_add_rect(canvas, Rect2(rect.position.x, rect.end.y - 1.0, rect.size.x, 1.0), rule)


## Where the control stands now, against where its hand was.
func _follow(item: Control, hand: Hand) -> void:
	if chosen:
		# One that comes up chosen (a page opened) has its stroke already.
		if hand.worn == null and not hand.fresh:
			# The new tab's lettering changes colour immediately. Bring paper under it early.
			hand.run(item, &"wrote", 0.0 if hand.direction == 0 else 0.45, 1.0, WRITE_SECONDS)
		hand.stop(&"left")
		hand.left = 0.0
		hand.fading = false
		hand.worn = self
	else:
		if hand.worn != null and not hand.fading:
			hand.fading = true
			hand.stop(&"wrote")
			hand.wrote = 1.0
			hand.run(item, &"left", 1.0, 0.0, FADE_SECONDS)
		elif hand.fading and hand.left <= 0.0:
			hand.fading = false
			hand.worn = null
	if held:
		hand.down = true
	elif hand.down:
		hand.down = false
		if not chosen:
			hand.beats += 1
			hand.run(item, &"over", 0.0, 1.0, WRITE_SECONDS)
	var button := item as BaseButton
	var off := button != null and button.disabled
	var lit := not off and (item.has_focus(true) or (button != null and button.is_hovered()))
	if lit != hand.lit:
		hand.lit = lit
		if lit:
			hand.run(item, &"line", 0.0, 1.0, LINE_SECONDS)
		else:
			hand.stop(&"line")
			hand.line = 0.0
	hand.fresh = false


func _lay(canvas: RID, rect: Rect2, item: Control, sd: int, colour: Color, p: float) -> void:
	if colour.a <= 0.0 or p <= 0.0:
		return
	var hand: Hand = null if item == null else hand_of(item)
	var flip := sd % 3 == 1 and _centred(item)
	if chosen and hand != null and hand.direction != 0:
		flip = hand.direction < 0
	var word := Vector2.ZERO if hand == null else hand.word
	var end := tail
	if word.y > word.x and _centred(item):
		end = clampf((word.x if flip else rect.size.x - word.y) - 4.0, 6.0, tail)
	# A small one keeps off its neighbour.
	var past := Vector4(spread.x, spread.y, minf(spread.z, rect.size.x * 0.04), spread.w)
	var out := Vector4(past.z, past.y, past.x, past.w) if flip else past
	Brush.stroke(canvas, rect.grow_individual(out.x, out.y, out.z, out.w), colour, p, sd, end, flip, word + Vector2(out.x, out.x) if word.y > word.x else word)


## Where the word of `item` stands in its box: a button's one line where the button puts it, a
## label's or a box's between the margins.
func _word_in(rect: Rect2, item: Control) -> Vector2:
	if item is Button:
		var words := _span(item)
		if words <= 0.0:
			# Several lines: as far as they may run.
			return Vector2.ZERO if (item as Button).text.is_empty() else Vector2(content_margin_left, rect.size.x - content_margin_right)
		if (item as Button).icon != null and _centred(item):
			# A key's picture stands at the left, the word in the middle of the rest.
			return Vector2(content_margin_left, rect.size.x - content_margin_right)
		var from := content_margin_left
		if _centred(item):
			from += (rect.size.x - content_margin_left - content_margin_right - words) * 0.5
		return Vector2(maxf(from, 0.0), minf(from + words, rect.size.x))
	return Vector2(content_margin_left, rect.size.x - content_margin_right) if item is Label or item is Container else Vector2.ZERO


static func _centred(item: Control) -> bool:
	return item is Button and (item as Button).alignment == HORIZONTAL_ALIGNMENT_CENTER


## The width of the word and its picture (0: not known, several lines).
static func _span(item: Control) -> float:
	var button := item as Button
	if button == null or button.autowrap_mode != TextServer.AUTOWRAP_OFF:
		return 0.0
	var title := button.atr(button.text)
	if "\n" in title:
		return 0.0
	var wide := button.get_theme_font(&"font").get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size(&"font_size")).x
	if button.icon != null:
		wide += button.icon.get_width() + button.get_theme_constant(&"h_separation")
	return wide
