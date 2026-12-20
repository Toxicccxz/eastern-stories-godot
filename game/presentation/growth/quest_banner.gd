class_name QuestBanner
extends PaperScroll
## The folded dispatch lands on the actual mark of the HUD note.

const PAD := 38.0
const SIDE_PAD := 24.0
const ACTION_SPACE := 112.0
const FOOT := 14.0
const FOLD := 0.23
const FLIGHT := 0.38
const PULSE := 0.18

var _detail: Label
var _category: Label
var _target: Label
var _fold_sound: StringName
var _scale_time: float
var _folded := false
var compact: bool = false


func _ready() -> void:
	super()
	name = "QuestBanner"
	_category = _label("Category", HudArt.LIGHT)
	_detail = _label("Objective", HudArt.PEN)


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
	_heading.remove_theme_constant_override("line_spacing")
	_fit_full(_paper_width(0.68, 320.0 + PAD * 2.0), PAD)
	# The middle of the map belongs to the player and the action prompt.
	# A long dispatch that would reach them becomes a column on the right.
	var side := floorf(size.x * 0.5) - ACTION_SPACE - EDGE
	if _card_right > 0.0 and _box.end.y > size.y * 0.4 and side > 2.0 * SIDE_PAD + 100.0:
		_fit_full(minf(side, _box.size.x), SIDE_PAD)
		_box.position.x = size.x - EDGE - _box.size.x
	_layout()


func _fit_full(space: float, pad: float) -> void:
	var limit := maxf(100.0, space - pad * 2.0)
	var font := _heading.get_theme_font("font")
	var large := GameTheme.BODY_SIZE * 2
	var wide := font.get_string_size(_heading.text, HORIZONTAL_ALIGNMENT_LEFT, -1, large).x
	# Stay on whole pixel-face sizes even in a long translation.
	var points := large if wide <= limit else GameTheme.BODY_SIZE
	_heading.add_theme_font_size_override("font_size", points)
	var width := minf(limit, maxf(320.0, ceilf(wide) + 8.0))
	for label: Label in [_category, _detail]:
		width = minf(limit, maxf(width, ceilf(font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, GameTheme.BODY_SIZE).x) + 8.0))
	_detail.max_lines_visible = -1
	_detail.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	var y := 8.0
	for label: Label in [_category, _heading, _detail]:
		if not label.visible:
			continue
		label.size = Vector2(width, 0)
		# A wrapped Label still reports the previous width's height on assignment.
		label.size.y = label.get_minimum_size().y
		var remaining := size.y - y - TOP - FOOT - CAP
		if label == _detail and label.size.y > remaining:
			# A few objectives list every school and contact. Keep whole lines
			# on screen and mark the continuation; the journal has the full text.
			var line := label.get_line_height() + label.get_theme_constant("line_spacing")
			label.max_lines_visible = maxi(1, floori(remaining / line))
			label.size.y = label.get_minimum_size().y
			label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.position = Vector2(pad, y)
		y += label.size.y + (6.0 if label == _category else 4.0)
	var outer := Vector2(width + pad * 2.0, y + FOOT - 4.0)
	_place(outer)


## Give the title the seal's place before wrapping. Above the 720p frame
## two lines of the body face and both roller caps share just 60 pixels.
func _fit_strip() -> void:
	var font := _heading.get_theme_font("font")
	var points := GameTheme.BODY_SIZE
	_heading.add_theme_font_size_override("font_size", points)
	_heading.add_theme_constant_override("line_spacing", 0)
	var room := maxf(1.0, size.x - _card_right - (EDGE + PAD) * 2.0)
	var title := ceilf(font.get_string_size(_heading.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x) + 4.0
	var seal := ceilf(font.get_string_size(_category.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x) + 4.0
	var inset := seal + 32.0
	# Don't turn a one-line title into two for the seal. If it wraps
	# anyway, keep the seal as long as both lines still fit.
	_category.visible = title + inset <= room or (title > room and inset < room)
	if not _category.visible:
		inset = 0.0
	_heading.size = Vector2(minf(room - inset, title), 0)
	if _category.visible and _heading.get_line_count() > 2:
		_category.hide()
		inset = 0.0
		_heading.size = Vector2(room, 0)
	_heading.size.y = _heading.get_minimum_size().y
	_category.size = Vector2(seal, 0)
	_category.size.y = _category.get_minimum_size().y
	var height := maxf(_heading.size.y + 4.0, _category.size.y + 14.0)
	_category.position = Vector2(PAD, roundf((height - _category.size.y) * 0.5))
	_heading.position = Vector2(PAD + inset, roundf((height - _heading.size.y) * 0.5))
	_place(Vector2(PAD * 2.0 + inset + _heading.size.x, height), true)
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
	_reveal(minf(opening, closing))
	_clip.visible = closing > 0.0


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
	super()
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


func _draw() -> void:
	if _clip.visible:
		super()
	else:
		_draw_flight()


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
