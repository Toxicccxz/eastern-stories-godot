class_name BattleMoveCard
extends PanelContainer

## 招式签 (DECISIONS「战斗界面 · 图画」): a move's tile is a picture, so what the move is stands
## on a leaf of the game's worn paper beside the tiles while the move is pointed at (hovered or
## focused, the mouse and the pad alike):
## - its whole name;
## - its tag and its price (「快 · 1 拍」), in the tag's colour;
## - why it cannot be pressed now (够不着, 拍不够), in red;
## - its own ES2 line and what its tag does.
## It stands where its host puts it (show_for(): beside an anchor, inside bounds); it opens in
## POP_SECONDS and moves at once from one move to the next (no other control moves for it).
## Presentation only: it takes no mouse and no focus.

const WIDTH: float = 324.0
const POP_SECONDS: float = 0.12
## Its foot stands this far above the panel's top; it rises this far as it opens.
const GAP: float = 4.0
const RISE: float = 8.0
const INK_RED := UiPalette.INK_WORSE
const STAMP: float = 24.0

var _title: Label
var _sub: Label
var _reason: Label
var _text: Label
## The move's plaque and the panel, on the screen.
var _anchor := Rect2()
var _bounds := Rect2()
## What the move's tag does to the target's opening, stamped at the card's corner as on the
## plaque: 1 克, -1 怕, 0 nothing.
var verdict: int = 0
## How far it has opened (0 shut, 1 open).
var _open: float = 0.0:
	set(value):
		_open = value
		_place()
var _pop: Tween


func _init() -> void:
	# Over the panel and free of its layout.
	top_level = true
	visible = false
	custom_minimum_size.x = WIDTH
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper := UiBlocks.spec(UiBlocks.Kind.PAPER, UiPalette.PAPER, UiPalette.PAPER_SIDE, 80, 58, 7, 2, 71)
	add_theme_stylebox_override("panel", UiBlocks.material(paper, Vector4(10, 7, 10, 10)))
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", 1)
	add_child(lines)
	_title = _line(lines, "Title", UiPalette.INK)
	_sub = _line(lines, "Sub", UiPalette.INK_SOFT)
	_reason = _line(lines, "Reason", INK_RED)
	_text = _line(lines, "Text", UiPalette.UMBER)
	minimum_size_changed.connect(_place)


func _line(lines: VBoxContainer, node_name: String, colour: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", GameTheme.BODY_SIZE)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_constant_override("line_spacing", 0)
	lines.add_child(label)
	return label


## Shows the card for the plaque at `anchor` on a panel at `bounds` (both on the screen): the
## move's name, its tag and price in `colour`, why it cannot be pressed ("" when it can), and
## its lines.
func show_for(anchor: Rect2, bounds: Rect2, title: String, sub: String, colour: Color, reason: String, text: String, p_verdict: int = 0) -> void:
	_anchor = anchor
	_bounds = bounds
	if verdict != p_verdict:
		verdict = p_verdict
		queue_redraw()
	_title.text = title
	_sub.text = sub
	# The tag's colour as ink on paper.
	_sub.add_theme_color_override("font_color", colour.darkened(0.45))
	_reason.text = reason
	_reason.visible = not reason.is_empty()
	# A move that cannot be pressed has its reason for a hover: its own lines are not repeated.
	_text.text = "" if text == reason else text
	_text.visible = not _text.text.is_empty()
	if visible and _open > 0.0:
		_place()
		return
	visible = true
	if _pop != null and _pop.is_valid():
		_pop.kill()
	_open = 0.0
	_pop = create_tween()
	_pop.tween_property(self, "_open", 1.0, POP_SECONDS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


func put_away() -> void:
	if not visible:
		return
	if _pop != null and _pop.is_valid():
		_pop.kill()
	visible = false
	_open = 0.0


func _draw() -> void:
	if verdict == 0:
		return
	var font: Font = GameTheme.pixel_font()
	var word: String = BattleWords.verdict_word(verdict)
	var colour: Color = BattleHudPaint.RED if verdict > 0 else Color("6f8496").darkened(0.25)
	var wide: float = maxf(STAMP, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, GameTheme.BODY_SIZE).x + 8.0)
	var box := Rect2(size.x - wide - 12.0, 9.0, wide, STAMP)
	draw_rect(box, colour)
	draw_rect(box.grow(2.0), colour, false, 1.0)
	draw_string(font, Vector2(box.position.x, box.position.y + 18.0), word, HORIZONTAL_ALIGNMENT_CENTER, wide, GameTheme.BODY_SIZE, UiPalette.PAPER)


## Whether it shows now, and the move's name on it (tests).
func shown() -> bool:
	return visible


func title() -> String:
	return _title.text


## Above the panel, over the plaque, inside the panel's width; as tall as its lines. Below it where
## there is no room above and there is below (a page's row near the top of the screen).
func _place() -> void:
	if not visible:
		return
	var tall: float = get_combined_minimum_size().y
	size = Vector2(WIDTH, tall)
	var left: float = clampf(_anchor.get_center().x - WIDTH * 0.5, _bounds.position.x, maxf(_bounds.position.x, _bounds.end.x - WIDTH))
	var top: float = _bounds.position.y - GAP - tall
	var from: float = 1.0
	if top < 2.0 and _bounds.end.y + GAP + tall <= get_viewport_rect().size.y:
		top = _bounds.end.y + GAP
		from = -1.0
	position = Vector2(roundf(left), roundf(maxf(2.0, top) + from * RISE * (1.0 - _open)))
	modulate.a = _open
