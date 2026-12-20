@abstract
class_name PaperScroll
extends Control
## Both kinds of notice use the HUD paper. Moving the clip under the rollers
## leaves the fibres, pictures and pixel letters fixed on the same grid.

const Ink := HudArt.Ink
const WOOD := Color("704327")
const GRAIN := Color("995f36")
const BRASS := Color("b88949")
const EDGE := 24.0

var _clip := Control.new()
var _sheet := Control.new()
var _heading: Label
var _accent: Color
var _age := 0.0
var _duration: float
var _box: Rect2


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = GameTheme.shared()
	_clip.clip_contents = true
	_clip.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_clip)
	_sheet.mouse_filter = MOUSE_FILTER_IGNORE
	_clip.add_child(_sheet)
	_sheet.draw.connect(_paper)
	_heading = _label("Heading", HudArt.PEN)
	resized.connect(_fit)
	hide()


func _label(id: String, colour: Color) -> Label:
	var label := Label.new()
	label.name = id
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	label.add_theme_color_override("font_color", colour)
	label.add_theme_font_size_override("font_size", GameTheme.BODY_SIZE)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sheet.add_child(label)
	return label


@abstract func _fit() -> void


## Driven by the queue's clock, including pauses.
@abstract func advance(delta: float) -> void


func _place(outer: Vector2) -> void:
	_sheet.size = outer
	_sheet.queue_redraw()
	_box = Rect2(Vector2((size.x - outer.x) * 0.5, maxf(14.0, size.y * 0.10 - outer.y * 0.5)).round(), outer)


func _reveal(amount: float) -> void:
	var width := roundf(lerpf(20.0, _box.size.x, 1.0 - pow(1.0 - amount, 3.0)))
	_clip.size = Vector2(width, _box.size.y)
	_clip.position = _box.position + Vector2(roundf((_box.size.x - width) * 0.5), 0)
	_sheet.position = _box.position - _clip.position
	queue_redraw()


func _paper() -> void:
	var c := _sheet
	HudArt.paper(c)
	var w := c.size.x
	var h := c.size.y
	for x: float in [12.0, w - 13]:
		c.draw_rect(Rect2(x, 4, 1, h - 8), BRASS)
		for bottom: bool in [false, true]:
			var corner := Vector2(x, h - 9 if bottom else 8)
			c.draw_rect(Rect2(corner - Vector2(4, 4), Vector2(9, 9)), HudArt.FADE, false)
			c.draw_rect(Rect2(corner - Vector2.ONE, Vector2(3, 3)), HudArt.RED)


func _draw() -> void:
	var sheet := _clip.get_rect()
	draw_rect(Rect2(sheet.position + Vector2(2, 4), sheet.size), Color("30190788"))
	for x: float in [sheet.position.x - 7, sheet.end.x + 7]:
		_roller(x, sheet.position.y, sheet.size.y)


## Stepped wood grain, end caps and brass bands. One-pixel cuts stay on
## the pixel grid as the roll opens and closes.
func _roller(x: float, y: float, height: float) -> void:
	draw_rect(Rect2(x - 7, y - 2, 14, height + 4), HudArt.PEN)
	draw_rect(Rect2(x - 5, y, 9, height), WOOD)
	draw_rect(Rect2(x - 4, y, 4, height), GRAIN)
	draw_rect(Rect2(x - 3, y, 1, height), Color("cc9359"))
	for j: int in range(12, int(height) - 18, 18):
		draw_rect(Rect2(x - 3, y + j, 1, 5), GRAIN)
		draw_rect(Rect2(x + 1, y + j + 6, 1, 8), HudArt.PEN)
		draw_rect(Rect2(x + 2, y + j + 2, 1, 5), GRAIN)
	for edge: float in [y, y + height]:
		var sign_y := 1 if edge == y else -1
		draw_rect(Rect2(x - 5, edge - sign_y * 3 - 4, 10, 8), HudArt.PEN)
		draw_rect(Rect2(x - 3, edge - sign_y * 4 - 2, 6, 4), WOOD)
		draw_rect(Rect2(x - 8, edge - 4, 16, 8), HudArt.PEN)
		draw_rect(Rect2(x - 7, edge - 3, 14, 5), BRASS)
		draw_rect(Rect2(x - 6, edge - 3, 9, 2), HudArt.GOLD)
		draw_rect(Rect2(x - 6, edge + sign_y * 7, 12, 2), BRASS)
