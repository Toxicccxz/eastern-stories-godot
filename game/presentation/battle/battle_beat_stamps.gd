class_name BattleBeatStamps
extends Control

## 战斗拍数 B (DECISIONS「战斗拍数」): an enemy's beat plan as stamps down the edge of its card
## that faces the middle of the screen — the first beat a solid vermilion seal bearing what
## it is (the move's tag, the perform's 「」 word, 守 for 守势, ？ unread), each beat it only
## reads an empty dashed seal with ？. The seals grow towards the stage, leaving the
## card's text clear even when a short screen has no portrait.

const SIZE: float = 24.0
const GAP: float = 6.0
const TOP: float = 46.0
const INSET: float = 4.0
const SOLID := Color(0.72, 0.22, 0.16, 0.96)
const SOLID_EDGE := Color(0.45, 0.12, 0.08)
const HOLLOW := Color(0.82, 0.32, 0.24, 0.9)
const TEXT := Color("f5e6c8")
const DASH: float = 3.0

var _first: String = ""
var _read: int = 0
## Whether the first seal is a settled beat (solid) or one only read (hollow, its word kept).
var _settled: bool = true
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font = GameTheme.pixel_font()


## `first`: the first beat's word ("" for no plan), `settled` whether it is the settled beat
## (solid) or one the enemy only reads (hollow); `read`: how many read beats follow.
func present(first: String, read: int, settled: bool = true) -> void:
	if first == _first and read == _read and settled == _settled:
		return
	_first = first
	_read = maxi(0, read)
	_settled = settled
	queue_redraw()


func first_settled() -> bool:
	return _settled


func first_text() -> String:
	return _first


func read_count() -> int:
	return _read


func first_rect() -> Rect2:
	var width: float = maxf(SIZE, _font.get_string_size(_first, HORIZONTAL_ALIGNMENT_LEFT, -1, _word_size(_first)).x + 6)
	return Rect2(-width - INSET, TOP, width, SIZE)


func _word_size(text: String) -> int:
	return GameTheme.BODY_SIZE if _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, GameTheme.BODY_SIZE).x <= SIZE - 6 else 12


func _draw() -> void:
	if _first.is_empty():
		return
	var x: float = -SIZE - INSET
	var y: float = TOP
	var seal: Rect2 = first_rect()
	if _settled:
		draw_rect(seal, SOLID)
		draw_rect(seal, SOLID_EDGE, false, 1.5)
	else:
		_dashed(seal, HOLLOW)
	_word(seal, _first)
	for _index: int in _read:
		y += SIZE + GAP
		var hollow := Rect2(Vector2(x, y), Vector2(SIZE, SIZE))
		_dashed(hollow, HOLLOW)
		_word(hollow, tr("？"))


func _word(seal: Rect2, text: String) -> void:
	var px: int = _word_size(text)
	var baseline: float = roundf(seal.get_center().y + 0.5 * (_font.get_ascent(px) - _font.get_descent(px)))
	draw_string(_font, Vector2(seal.position.x, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, seal.size.x, px, TEXT)


func _dashed(rect: Rect2, color: Color) -> void:
	var corners: Array[Vector2] = [rect.position, rect.position + Vector2(rect.size.x, 0), rect.end, rect.position + Vector2(0, rect.size.y)]
	for index: int in 4:
		var from: Vector2 = corners[index]
		var to: Vector2 = corners[(index + 1) % 4]
		var length: float = from.distance_to(to)
		var step: Vector2 = (to - from) / length
		var at: float = 0.0
		while at < length:
			draw_line(from + step * at, from + step * minf(at + DASH, length), color, 1.5)
			at += DASH * 2.0
