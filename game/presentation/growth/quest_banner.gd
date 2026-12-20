class_name QuestBanner
extends Control
## A silk dispatch. The two rollers close on a travelling seal, which lands
## on the actual mark of the HUD note. All coordinates are in this canvas.

const Ink := HudArt.Ink
const GOLD := Color("e8bb71")
const IVORY := Color("fff0cf")
const SILK := Color("112624")
const EDGE := 24.0
const PAD := 38.0
const FOLD := 0.23
const FLIGHT := 0.32
const PULSE := 0.18

var _clip := Control.new()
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


func _ready() -> void:
	name = "QuestBanner"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = GameTheme.shared()
	_clip.clip_contents = true
	_clip.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_clip)
	_category = _label("Category", IVORY)
	_heading = _label("Heading", GOLD)
	_detail = _label("Objective", IVORY)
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
	_clip.add_child(label)
	return label


func present(category: String, heading: String, detail: String, accent: Color, seconds: float, row: Label, fold_sound: StringName) -> void:
	_target = row
	_accent = accent
	_category.text = category
	_heading.text = heading
	_heading.add_theme_color_override("font_color", accent)
	_detail.text = detail
	_detail.visible = not detail.is_empty()
	_fold_sound = fold_sound
	_age = 0.0
	_duration = seconds
	_scale_time = minf(1.0, seconds / 2.4)
	_folded = false
	show()
	_fit()


func _fit() -> void:
	if not visible or _heading == null:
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
	var y := 0.0
	for label: Label in [_category, _heading, _detail]:
		if not label.visible:
			continue
		label.size = Vector2(width, 0)
		# A wrapped Label still reports the previous width's height on assignment.
		label.size.y = label.get_minimum_size().y
		label.position = Vector2(0, y)
		y += label.size.y + (10.0 if label == _category else 5.0)
	var outer := Vector2(width + PAD * 2.0, y + 12.0)
	_box = Rect2(Vector2((size.x - outer.x) * 0.5, maxf(14.0, size.y * 0.10 - outer.y * 0.5)).round(), outer)
	_layout()


## Advanced by GrowthMoments, on the queue's clock (including pauses).
func advance(delta: float) -> void:
	_age += delta
	if _age >= _duration:
		hide()
		return
	if not _folded and _remaining() <= FOLD + FLIGHT + PULSE:
		_folded = true
		if not _fold_sound.is_empty():
			BattleSounds.cue(_fold_sound)
	_layout()


func _remaining() -> float:
	return (_duration - _age) / _scale_time


func _layout() -> void:
	var opening := clampf(_age / (_scale_time * 0.32), 0.0, 1.0)
	var closing := clampf((_remaining() - FLIGHT - PULSE) / FOLD, 0.0, 1.0)
	var width := lerpf(16.0, _box.size.x, 1.0 - pow(1.0 - minf(opening, closing), 3.0))
	_clip.size = Vector2(width, _box.size.y)
	_clip.position = _box.position + Vector2((_box.size.x - width) * 0.5, 0)
	_clip.visible = closing > 0.0
	for label: Label in [_category, _heading, _detail]:
		label.position.x = roundf(PAD + _box.position.x - _clip.position.x)
	queue_redraw()


func landing() -> Vector2:
	if not ObjectiveHints.shown or not is_instance_valid(_target) or not _target.is_visible_in_tree():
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


func _draw() -> void:
	if not _clip.visible:
		_draw_flight()
		return
	var cloth := _clip.get_rect()
	var center := cloth.get_center()
	cloth.position.y += 10
	cloth.size.y -= 10
	draw_rect(Rect2(cloth.position + Vector2(0, 5), cloth.size).grow(3), Color(0, 0, 0, 0.38))
	Ink.grad(self, cloth, Color("28433d"), SILK, true)
	draw_rect(cloth, GOLD, false, 2)
	draw_rect(cloth.grow(-5), Color(GOLD, 0.55), false)
	# Gold stitching and twin clasps travel with the rollers.
	for side: float in [-1.0, 1.0]:
		var x := center.x + side * cloth.size.x * 0.5
		var rod := Rect2(x - 5, cloth.position.y - 5, 10, cloth.size.y + 10)
		Ink.grad(self, rod, Color("b8723d"), Color("4b231b"))
		draw_line(rod.position + Vector2(3, 0), rod.end - Vector2(7, 0), GOLD, 2)
		for y: float in [rod.position.y, rod.end.y]:
			draw_rect(Rect2(x - 7, y - 3, 14, 6), GOLD)
			Ink.diamond(self, Vector2(x, y), 4, IVORY)
		if cloth.size.x > 80:
			Ink.diamond(self, Vector2(x - side * 19, center.y + 5), 7, _accent)
			Ink.diamond(self, Vector2(x - side * 19, center.y + 5), 4, SILK)
		var gleam := 1.0 - clampf(_age / (_scale_time * 0.62), 0.0, 1.0)
		if gleam > 0.0:
			for n: int in 6:
				var spark := Vector2(x + side * (1.0 - gleam) * (12 + n * 5), center.y + sin(n * 4.0) * 42 - 28 * (1.0 - gleam))
				Ink.diamond(self, spark, 1.0 + gleam * (n % 3 + 1), Color(_accent, gleam))
	var tab_width := minf(cloth.size.x - 6, _category.get_theme_font("font").get_string_size(_category.text, HORIZONTAL_ALIGNMENT_LEFT, -1, GameTheme.BODY_SIZE).x + 36)
	var tab := Rect2(center.x - tab_width / 2, _box.position.y - 2, tab_width, _category.size.y + 5)
	draw_rect(tab, Color("943827"))
	draw_rect(tab, GOLD, false)


func _draw_flight() -> void:
	var to := landing()
	if not to.is_finite():
		return
	var t := clampf(1.0 - (_remaining() - PULSE) / FLIGHT, 0.0, 1.0)
	if t >= 1.0:
		var fade := _remaining() / PULSE
		draw_arc(to, 8 + 22 * (1.0 - fade), 0, TAU, 32, Color(GOLD, fade), 2, true)
		Ink.diamond(self, to, 10 * fade, Color(IVORY, fade))
		return
	var start := _box.get_center()
	var bend := Vector2(lerpf(start.x, to.x, 0.58), maxf(8.0, minf(start.y, to.y) - 90))
	# A tapering comet trail and a miniature red seal with the note's diamond.
	for i: int in range(10, -1, -1):
		var u := maxf(0.0, t - i * 0.024)
		var point := start.bezier_interpolate(start, bend, to, smoothstep(0.0, 1.0, u))
		var radius := lerpf(16.0, 7.0, u) * (1.0 - i / 11.0)
		draw_circle(point, radius * 1.6, Color(_accent, (1.0 - i / 11.0) * 0.16))
		Ink.diamond(self, point, radius, Color(_accent, 1.0 - i / 11.0))
		if i == 0:
			Ink.diamond(self, point, radius * 0.8, HudArt.RED)
			Ink.diamond(self, point, radius * 0.38, IVORY)
