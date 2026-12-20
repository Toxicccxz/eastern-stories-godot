class_name QuestBanner
extends Control
## The HUD's paper on two wooden rollers. The folded dispatch lands
## on the actual mark of the HUD note. All coordinates are in this canvas.

const Ink := HudArt.Ink
const WOOD := Color("704327")
const GRAIN := Color("995f36")
const BRASS := Color("b88949")
const EDGE := 24.0
const PAD := 38.0
const FOLD := 0.23
const FLIGHT := 0.38
const PULSE := 0.18

var _clip := Control.new()
var _sheet := Control.new()
var _heading: Label
var _detail: Label
var _category: Label
var _accent: Color
var _target: Label
var _fold_sound: StringName
var _box: Rect2
var _age := 0.0
var _duration: float
var _scale_time: float
var _folded := false
var compact: bool = false


func _ready() -> void:
	name = "QuestBanner"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = GameTheme.shared()
	_clip.clip_contents = true
	_clip.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_clip)
	# The fibre pattern and the text stay still under the moving rollers.
	_sheet.mouse_filter = MOUSE_FILTER_IGNORE
	_clip.add_child(_sheet)
	_sheet.draw.connect(_paper)
	_category = _label("Category", HudArt.LIGHT)
	_heading = _label("Heading", HudArt.PEN)
	_detail = _label("Objective", HudArt.PEN)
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


func present(category: String, heading: String, detail: String, accent: Color, seconds: float, row: Label, fold_sound: StringName, brief: bool = false) -> void:
	_target = row
	_accent = accent
	compact = brief
	_category.text = category
	_heading.text = heading
	_detail.text = detail
	_fold_sound = fold_sound
	_age = 0.0
	_duration = seconds
	_scale_time = minf(1.0, seconds / 2.4)
	_folded = false
	show()
	_fit()


## Keep the animation clock. Only a destination still on the paper needs to be resumed.
func shorten() -> bool:
	if compact:
		return false
	if _folded:
		# The HUD is now behind a panel. Don't fly across it to a hidden target.
		hide()
		return false
	var interrupted := _detail.visible
	compact = true
	_fit()
	return interrupted


func _fit() -> void:
	if not visible or _heading == null:
		return
	_category.show()
	_detail.visible = not compact and not _detail.text.is_empty()
	if compact:
		_fit_strip()
		return
	var limit := maxf(100.0, minf(size.x - EDGE * 2.0, size.x * 0.68) - PAD * 2.0)
	var font := _heading.get_theme_font("font")
	var large := GameTheme.BODY_SIZE * 2
	var wide := font.get_string_size(_heading.text, HORIZONTAL_ALIGNMENT_LEFT, -1, large).x
	# Stay on whole pixel-face sizes even in a long translation.
	var points := large if wide <= limit else GameTheme.BODY_SIZE
	_heading.add_theme_font_size_override("font_size", points)
	var width := minf(limit, maxf(320.0, ceilf(wide) + 8.0))
	for label: Label in [_category, _detail]:
		width = minf(limit, maxf(width, ceilf(font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, GameTheme.BODY_SIZE).x) + 8.0))
	var y := 8.0
	for label: Label in [_category, _heading, _detail]:
		if not label.visible:
			continue
		label.size = Vector2(width, 0)
		# A wrapped Label still reports the previous width's height on assignment.
		label.size.y = label.get_minimum_size().y
		label.position = Vector2(PAD, y)
		y += label.size.y + (6.0 if label == _category else 4.0)
	var outer := Vector2(width + PAD * 2.0, y + 10.0)
	_sheet.size = outer
	_sheet.queue_redraw()
	_box = Rect2(Vector2((size.x - outer.x) * 0.5, maxf(14.0, size.y * 0.10 - outer.y * 0.5)).round(), outer)
	_layout()


## One line above the panel. Give the title the seal's place too if both won't fit.
func _fit_strip() -> void:
	var font := _heading.get_theme_font("font")
	var points := GameTheme.BODY_SIZE
	_heading.add_theme_font_size_override("font_size", points)
	var room := maxf(1.0, size.x - (EDGE + PAD) * 2.0)
	var title := ceilf(font.get_string_size(_heading.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x) + 4.0
	var seal := ceilf(font.get_string_size(_category.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x) + 4.0
	_category.visible = title + seal + 32.0 <= room
	var inset := seal + 32.0 if _category.visible else 0.0
	_heading.size = Vector2(minf(room, title), 0)
	_heading.size.y = _heading.get_minimum_size().y
	_category.size = Vector2(seal, 0)
	_category.size.y = _category.get_minimum_size().y
	var height := maxf(_heading.size.y, _category.size.y) + 14.0
	_category.position = Vector2(PAD, roundf((height - _category.size.y) * 0.5))
	_heading.position = Vector2(PAD + inset, roundf((height - _heading.size.y) * 0.5))
	_sheet.size = Vector2(PAD * 2.0 + inset + _heading.size.x, height)
	_sheet.queue_redraw()
	_box = Rect2(Vector2(roundf((size.x - _sheet.size.x) * 0.5), 7.0), _sheet.size)
	_layout()


## Advanced by GrowthMoments, on the queue's clock (including pauses).
func advance(delta: float) -> void:
	_age += delta
	if _age >= _duration:
		hide()
		return
	if not _folded and _remaining() <= FOLD + FLIGHT + PULSE:
		_folded = true
		if not compact and not _fold_sound.is_empty():
			BattleSounds.cue(_fold_sound)
	_layout()


func _remaining() -> float:
	return (_duration - _age) / _scale_time


func _layout() -> void:
	var opening := clampf(_age / (_scale_time * 0.32), 0.0, 1.0)
	var closing := clampf((_remaining() - FLIGHT - PULSE) / FOLD, 0.0, 1.0)
	var width := roundf(lerpf(20.0, _box.size.x, 1.0 - pow(1.0 - minf(opening, closing), 3.0)))
	_clip.size = Vector2(width, _box.size.y)
	_clip.position = _box.position + Vector2(roundf((_box.size.x - width) * 0.5), 0)
	_clip.visible = closing > 0.0
	_sheet.position = _box.position - _clip.position
	queue_redraw()


func landing() -> Vector2:
	if compact or not ObjectiveHints.shown or not is_instance_valid(_target) or not _target.is_visible_in_tree():
		return Vector2.INF
	var point := _target.get_global_transform_with_canvas() * HudArt.NOTE_MARK
	var parent := _target.get_parent()
	while parent is Control:
		var control := parent as Control
		if control.clip_contents and not Rect2(Vector2.ZERO, control.size).has_point(control.get_global_transform_with_canvas().affine_inverse() * point):
			return Vector2.INF
		parent = parent.get_parent()
	var local := get_global_transform_with_canvas().affine_inverse() * point
	return local if Rect2(Vector2.ZERO, size).has_point(local) else Vector2.INF


## Same paper as the room note. The heading is ink in every state, with
## only the small, double-bordered seal changing its pigment.
func _paper() -> void:
	var c := _sheet
	HudArt.paper(c)
	var w := c.size.x
	var h := c.size.y
	var mid := roundf(_category.get_rect().get_center().x)
	var text_width := _category.get_theme_font("font").get_string_size(_category.text, HORIZONTAL_ALIGNMENT_LEFT, -1, GameTheme.BODY_SIZE).x
	var half := minf(mid - 16, ceilf(text_width * 0.5) + 10)
	var seal := Rect2(mid - half, _category.position.y - 4, half * 2, _category.size.y + 7)
	var y := roundf(seal.get_center().y)
	if not compact and seal.position.x > 56:
		for x: float in [23.0, seal.end.x + 10]:
			HudArt.Book.line(c, x, y, seal.position.x - 33, HudArt.FADE)
	if _category.visible:
		c.draw_rect(seal, _accent)
		c.draw_rect(seal.grow(-2), HudArt.PAPER, false)
	for x: float in [12.0, w - 13]:
		c.draw_rect(Rect2(x, 4, 1, h - 8), BRASS)
		for bottom: bool in [false, true]:
			var corner := Vector2(x, h - 9 if bottom else 8)
			c.draw_rect(Rect2(corner - Vector2(4, 4), Vector2(9, 9)), HudArt.FADE, false)
			c.draw_rect(Rect2(corner - Vector2.ONE, Vector2(3, 3)), HudArt.RED)


func _draw() -> void:
	if not _clip.visible:
		_draw_flight()
		return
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


func _draw_flight() -> void:
	var to := landing()
	if not to.is_finite():
		return
	var t := clampf(1.0 - (_remaining() - PULSE) / FLIGHT, 0.0, 1.0)
	if t >= 1.0:
		# A brief impression of the same cinnabar diamond as the HUD note.
		var radius := roundf(7 + 6 * _remaining() / PULSE)
		Ink.diamond(self, to.round(), radius, HudArt.RED)
		Ink.diamond(self, to.round(), roundf(radius * 0.42), HudArt.PAPER)
		return
	var start := _box.get_center()
	var bend := Vector2(lerpf(start.x, to.x, 0.58), maxf(8.0, minf(start.y, to.y) - 90))
	var point := start.bezier_interpolate(start, bend, to, smoothstep(0.0, 1.0, t)).round()
	# A miniature paper roll, the brass ends still visible, bound in red.
	# Short, square-edged strokes keep it legible over the dark wooden frame.
	var speed := roundf(sin(PI * t) * 24)
	if speed > 3:
		for i: int in 3:
			var length := roundf(speed * (1.0 if i == 1 else 0.5))
			var stroke := Rect2(point.x + 14, point.y + (i - 1) * 7, length, 2)
			draw_rect(stroke.grow(1), HudArt.PEN)
			draw_rect(stroke, HudArt.GOLD if i == 1 else HudArt.PAPER)
	var unit := 3 if t < 0.14 else (2 if t < 0.84 else 1)
	draw_set_transform(point, 0, Vector2.ONE * unit)
	draw_rect(Rect2(-5, -9, 10, 18), HudArt.PEN)
	draw_rect(Rect2(-4, -8, 8, 16), BRASS)
	draw_rect(Rect2(-6, -7, 12, 14), HudArt.PEN)
	draw_rect(Rect2(-5, -6, 10, 12), HudArt.PAPER)
	draw_rect(Rect2(2, -6, 3, 12), Color("d2ac70"))
	draw_rect(Rect2(-6, -2, 12, 4), HudArt.RED)
	Ink.diamond(self, Vector2.ZERO, 4, HudArt.RED)
	Ink.diamond(self, Vector2.ZERO, 2, HudArt.LIGHT)
	draw_set_transform(Vector2.ZERO)
