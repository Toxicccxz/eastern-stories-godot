class_name BattleMovePlaque
extends Button

## 战斗观感 C (DECISIONS「战斗观感 C」): a move's button on the fight's panel, drawn by itself as
## a plaque of dark wood with its corners cut — its place, its size and what pressing it does
## are the panel's and never change:
## - its tag is a square seal in its corner;
## - pointed at (hovered or focused): it rises a little, its edge turns gold with a glint running
##   round it once, the seal grows, ink of the tag's colour washes in behind the name and a brush
##   line is drawn under it;
## - pressed: it sinks, a white light crosses it and ink is thrown from it; while its plaque flies
##   to the strip (BattleBeatFill) it is the hollow the plaque left, the plaque set back as the
##   stamp settles;
## - only while it is pointed at: a vermilion 克 stamped on its corner when its tag beats the
##   target's opening (a cold 怕 when the opening beats it).
## Presentation only: a verdict is shown for the one button pointed at, never for the others.

const WOOD := Color("3d2b1f")
const WOOD_GRAIN := Color("2a1c13")
const WOOD_FOOT := Color("1c120c")
const WOOD_LIGHT := Color("6a4f36")
const WOOD_SHORT := Color("2d2824")
const HOLLOW := Color("150e0a")
const LACQUER := Color("6e2519")
const EDGE := Color("9a7840")
const EDGE_LIT := Color("e8b34b")
const EDGE_COLD := Color("7f8a93")
const VERMILION := Color("d43a1f")
const FEAR := Color("6f8496")
const WHITE_LIGHT := Color("fff4dc")
const CUT: float = 6.0
const SEAL: float = 15.0
const SEAL_LIT: float = 18.0
const STAMP: float = 22.0
const RISE: float = 2.0
const HOVER_SECONDS: float = 0.12
const GLINT_SECONDS: float = 0.38
const SWEEP_SECONDS: float = 0.26
const STAMP_SECONDS: float = 0.14
const BREATH_SECONDS: float = 0.9
const INK_DOTS: int = 9

var tag: StringName = CombatMoveTags.NONE
var tag_colour: Color = UiPalette.MUTED
## The price cannot be paid or the school locks it (the panel says why in its sub line).
var short: bool = false:
	set(value):
		if short != value:
			short = value
			_show_lines()
			queue_redraw()
var compact: bool = false
## Chosen for the beat: lacquer while the round plays and the others grey.
var chosen: bool = false:
	set(value):
		if chosen != value:
			chosen = value
			queue_redraw()
## 1 its tag beats the target's opening, -1 the opening beats it, 0 neither (or not pointed at).
var verdict: int = 0
var _pointed: bool = false
var _hover: float = 0.0
var _glint: float = 1.0
var _sweep: float = 1.0
var _stamp: float = 1.0
var _time: float = 0.0
## The plaque is away (flying to the strip): how long it is gone for, and how far through.
var _away_seconds: float = 0.0
var _away: float = 1.0
var _grain: int = 0
var _over: Control
var _mark: Control
var _lines: Control
var _lines_top: float = 0.0
var _lines_bottom: float = 0.0
var _font: Font


## Dressed for a move of `p_tag` (its colour `colour`); `lines` holds its name and its sub line,
## `ridge` the theme look's bar of the tag's colour (the seal stands for it). `grain` varies the
## wood.
func dress(p_tag: StringName, colour: Color, lines: Control, ridge: Control, grain: int) -> void:
	tag = p_tag
	tag_colour = colour
	_lines = lines
	_lines_top = lines.offset_top
	_lines_bottom = lines.offset_bottom
	_grain = grain
	_font = GameTheme.pixel_font()
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	ridge.visible = false
	# Over the lines, inside the plaque: the brush line, the light as it is pressed.
	_over = Control.new()
	_over.name = "Over"
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over.z_index = 1
	_over.clip_contents = true
	_over.draw.connect(_draw_over)
	add_child(_over)
	# Past the plaque's edge: the stamp over its corner, the ink thrown from it.
	_mark = Control.new()
	_mark.name = "Mark"
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mark.z_index = 2
	_mark.draw.connect(_draw_mark)
	add_child(_mark)
	for wake: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited, resized]:
		wake.connect(_wake)
	toggled.connect(_wake.unbind(1))
	pressed.connect(_struck)
	fit()
	set_process(false)


## The panel's other buttons (stances, orders, switches) as plain plaques of the same wood, their
## corners cut, their edge and words in `accent`: gold-edged when pointed at, lacquer when
## pressed or held. The theme's variation stays (what the button is); only its boards change.
static func dress_plain(button: Button, accent: Color = EDGE) -> void:
	button.add_theme_stylebox_override("normal", _board(WOOD, accent.darkened(0.15), 1))
	button.add_theme_stylebox_override("hover", _board(WOOD.lightened(0.08), EDGE_LIT, 2))
	button.add_theme_stylebox_override("pressed", _board(LACQUER, EDGE_LIT, 2))
	button.add_theme_stylebox_override("hover_pressed", _board(LACQUER.lightened(0.08), EDGE_LIT, 2))
	button.add_theme_stylebox_override("disabled", _board(WOOD_SHORT, EDGE.darkened(0.5), 1))
	var focus: StyleBoxFlat = _board(WOOD, EDGE_LIT, 2)
	focus.draw_center = false
	focus.shadow_size = 0
	button.add_theme_stylebox_override("focus", focus)
	var words: Color = UiPalette.BONE.lerp(accent.lightened(0.35), 0.0 if accent == EDGE else 0.7)
	button.add_theme_color_override("font_color", words)
	button.add_theme_color_override("font_focus_color", words.lightened(0.2))
	button.add_theme_color_override("font_hover_color", words.lightened(0.2))
	button.add_theme_color_override("font_pressed_color", Color("ffe9c2"))
	button.add_theme_color_override("font_hover_pressed_color", Color("ffe9c2"))
	button.add_theme_color_override("font_disabled_color", UiPalette.DIM)


static func _board(body: Color, edge: Color, width: int) -> StyleBoxFlat:
	var board := StyleBoxFlat.new()
	board.bg_color = body
	board.border_color = edge
	board.set_border_width_all(width)
	# A radius of one step is a cut corner.
	board.set_corner_radius_all(5)
	board.corner_detail = 1
	board.anti_aliasing = false
	board.shadow_color = Color(WOOD_FOOT, 0.9)
	board.shadow_size = 1
	board.shadow_offset = Vector2(0, 2)
	board.content_margin_left = 8.0
	board.content_margin_right = 8.0
	board.content_margin_top = 4.0
	board.content_margin_bottom = 5.0
	return board


## The lines' room beside the seal (after the panel has fitted the button: compact or not).
func fit() -> void:
	if _lines == null:
		return
	compact = custom_minimum_size.y < 50.0
	_lines.offset_left = (9.0 if compact else SEAL) + 6.0
	queue_redraw()


## Pointed at (hovered or focused), with what its tag does to the target's opening.
func point(p_verdict: int) -> void:
	if not _pointed or verdict != p_verdict:
		_stamp = 0.0 if p_verdict != 0 else 1.0
	if not _pointed:
		_glint = 0.0
	_pointed = true
	verdict = p_verdict
	_wake()


func unpoint() -> void:
	_pointed = false
	verdict = 0
	_wake()


func pointed() -> bool:
	return _pointed


## Its plaque flies to the strip for `seconds`: the button is the hollow it left until the stamp
## settles.
func leave(seconds: float) -> void:
	if seconds <= 0.0:
		return
	_away_seconds = seconds
	_away = 0.0
	_wake()


## How much of the plaque is gone now (0 here, 1 away): gone as it lifts, back as the stamp
## settles.
func gone() -> float:
	if _away >= 1.0:
		return 0.0
	if _away < BattleBeatFill.LIFT:
		return _away / BattleBeatFill.LIFT
	return 1.0 - clampf((_away - BattleBeatFill.FLASH) / (1.0 - BattleBeatFill.FLASH), 0.0, 1.0)


func _struck() -> void:
	_sweep = 0.0
	_wake()


func _wake() -> void:
	set_process(true)
	queue_redraw()
	if _over != null:
		_over.queue_redraw()
		_mark.queue_redraw()


func _lit() -> bool:
	return _pointed or is_hovered() or has_focus()


func _process(delta: float) -> void:
	var target: float = 1.0 if _lit() else 0.0
	_hover = move_toward(_hover, target, delta / HOVER_SECONDS)
	_glint = minf(1.0, _glint + delta / GLINT_SECONDS)
	_sweep = minf(1.0, _sweep + delta / SWEEP_SECONDS)
	_stamp = minf(1.0, _stamp + delta / STAMP_SECONDS)
	if _away < 1.0:
		_away = minf(1.0, _away + delta / _away_seconds)
	_time += delta
	_show_lines()
	queue_redraw()
	_over.queue_redraw()
	_mark.queue_redraw()
	# A 克 breathes for as long as it is pointed at.
	var breathing: bool = _pointed and verdict > 0
	if _hover == target and _glint >= 1.0 and _sweep >= 1.0 and _stamp >= 1.0 and _away >= 1.0 and not breathing:
		set_process(false)


## How far the plaque stands off its place now: up while pointed at, down as it is pressed.
func _shift() -> float:
	return -RISE * _hover * (0.0 if short else 1.0) + 3.0 * (1.0 - _sweep) * (1.0 - _sweep)


## The lines with the plaque: lifted and sunk with it, grey when the move cannot be paid, gone
## while the plaque is away.
func _show_lines() -> void:
	if _lines == null:
		return
	var grey: Color = Color(0.66, 0.63, 0.6) if short else Color.WHITE
	_lines.modulate = Color(grey, 1.0 - 0.85 * gone())
	var shift: float = roundf(_shift())
	_lines.offset_top = _lines_top + shift
	_lines.offset_bottom = _lines_bottom + shift


## A box with its corners cut by `top` / `bottom`.
static func cut_box(box: Rect2, top: float, bottom: float) -> PackedVector2Array:
	var a: Vector2 = box.position
	var b: Vector2 = box.end
	return PackedVector2Array([
		Vector2(a.x + top, a.y), Vector2(b.x - top, a.y), Vector2(b.x, a.y + top), Vector2(b.x, b.y - bottom),
		Vector2(b.x - bottom, b.y), Vector2(a.x + bottom, b.y), Vector2(a.x, b.y - bottom), Vector2(a.x, a.y + top),
	])


static func _closed(points: PackedVector2Array) -> PackedVector2Array:
	var line: PackedVector2Array = points.duplicate()
	line.append(points[0])
	return line


func _edge_colour() -> Color:
	if verdict < 0:
		return EDGE_COLD
	var lit: Color = EDGE.lerp(EDGE_LIT, _hover)
	return lit.darkened(0.35) if short and _hover <= 0.0 else lit


func _body_colour() -> Color:
	var body: Color = LACQUER if button_pressed or chosen else (WOOD_SHORT if short else WOOD)
	return body.lerp(HOLLOW, gone())


func _box() -> Rect2:
	return Rect2(Vector2(0, RISE + roundf(_shift())), size - Vector2(0, RISE)).grow(-1.0)


func _cut() -> float:
	return 4.0 if compact else CUT


func _draw() -> void:
	var box: Rect2 = _box()
	var cut: float = _cut()
	var shape: PackedVector2Array = cut_box(box, cut, cut)
	var body: Color = _body_colour()
	var away: float = gone()
	# What it stands over: darker the higher it has risen.
	if _hover > 0.0 and not short:
		draw_colored_polygon(cut_box(Rect2(box.position + Vector2(1, 3), box.size), cut, cut), Color(0, 0, 0, 0.45 * _hover))
	draw_colored_polygon(shape, body)
	# Its foot in shadow: a thick board, not a flat tile.
	draw_colored_polygon(PackedVector2Array([Vector2(box.position.x + 1.0, box.end.y - cut - 3.0), Vector2(box.end.x - 1.0, box.end.y - cut - 3.0), Vector2(box.end.x - 1.0, box.end.y - cut), Vector2(box.end.x - cut, box.end.y - 1.0), Vector2(box.position.x + cut, box.end.y - 1.0), Vector2(box.position.x + 1.0, box.end.y - cut)]), WOOD_FOOT.lerp(body, 0.35))
	# Ink of the tag's colour washing in from the seal while it is pointed at.
	if _hover > 0.0 and not short and away <= 0.0:
		var reach: float = box.size.x * (0.35 + 0.65 * _hover)
		var ink := Color(tag_colour, 0.42 * _hover)
		draw_polygon(
			PackedVector2Array([Vector2(box.position.x + 1.0, box.position.y + cut), Vector2(box.position.x + reach, box.position.y + 2.0), Vector2(box.position.x + reach, box.end.y - 4.0), Vector2(box.position.x + 1.0, box.end.y - cut)]),
			PackedColorArray([ink, Color(ink, 0.0), Color(ink, 0.0), ink]))
	var rng := RandomNumberGenerator.new()
	rng.seed = _grain
	for grain: int in 2:
		var y: float = roundf(box.position.y + box.size.y * (0.34 + 0.36 * float(grain))) + float(rng.randi_range(-2, 2))
		var from: float = box.position.x + cut + float(rng.randi_range(2, 14))
		var to: float = box.end.x - cut - float(rng.randi_range(2, 18))
		var gap: float = from + (to - from) * rng.randf_range(0.3, 0.7)
		draw_line(Vector2(from, y), Vector2(gap - 3.0, y), WOOD_GRAIN.lerp(body, 0.3), 1.0)
		draw_line(Vector2(gap + 3.0, y + 1.0), Vector2(to, y + 1.0), WOOD_GRAIN.lerp(body, 0.3), 1.0)
	if away > 0.0:
		# The hollow the plaque left: its top edge in shadow.
		draw_rect(Rect2(box.position + Vector2(cut, 1), Vector2(box.size.x - cut * 2.0, 5.0)), Color(0, 0, 0, 0.6 * away))
	else:
		draw_line(Vector2(box.position.x + cut, box.position.y + 1.5), Vector2(box.end.x - cut, box.position.y + 1.5), WOOD_LIGHT.lerp(body, 0.5 if short else 0.0), 1.0)
	var edge: Color = _edge_colour().lerp(WOOD_GRAIN, 0.7 * away)
	if short and has_focus():
		for index: int in shape.size():
			draw_dashed_line(shape[index], shape[(index + 1) % shape.size()], EDGE_LIT, 1.0, 4.0)
	else:
		draw_polyline(_closed(shape), edge, 2.0 if _hover > 0.5 else 1.0)
	if verdict > 0:
		var breath: float = 0.65 + 0.35 * sin(_time * TAU / BREATH_SECONDS)
		draw_polyline(_closed(cut_box(box.grow(-3.0), maxf(cut - 2.0, 1.0), maxf(cut - 2.0, 1.0))), Color(VERMILION, minf(1.0, _stamp * 2.0) * breath), 1.0)
	if _glint < 1.0 and not short:
		_draw_glint(shape)
	_draw_corner_seal(box, away)


## A glint running once round the edge as it is pointed at.
func _draw_glint(shape: PackedVector2Array) -> void:
	var around: float = 0.0
	for index: int in shape.size():
		around += shape[index].distance_to(shape[(index + 1) % shape.size()])
	var head: float = _glint * around
	var tail: float = maxf(0.0, head - around * 0.22)
	var walked: float = 0.0
	for index: int in shape.size():
		var a: Vector2 = shape[index]
		var b: Vector2 = shape[(index + 1) % shape.size()]
		var length: float = a.distance_to(b)
		var from: float = clampf(tail - walked, 0.0, length)
		var to: float = clampf(head - walked, 0.0, length)
		if to > from:
			draw_line(a.lerp(b, from / length), a.lerp(b, to / length), Color(WHITE_LIGHT, 0.95 * (1.0 - _glint * 0.5)), 2.0)
		walked += length


## The tag's seal in the corner: larger, with a breath of its colour round it, while pointed at.
func _draw_corner_seal(plaque: Rect2, away: float) -> void:
	var colour: Color = tag_colour if not tag.is_empty() else tag_colour.darkened(0.3)
	if short:
		colour = colour.lerp(Color(0.35, 0.33, 0.31), 0.6)
	colour = Color(colour, 1.0 - 0.8 * away)
	var at: Vector2 = plaque.position + Vector2(3, 3)
	if compact:
		draw_rect(Rect2(at, Vector2(7, 7)), colour)
		return
	var side: float = lerpf(SEAL, SEAL_LIT, _hover)
	var box := Rect2(at, Vector2(side, side))
	if _hover > 0.0:
		draw_rect(box.grow(3.0), Color(colour, 0.25 * _hover * colour.a))
	draw_rect(box, colour)
	draw_rect(box, Color(colour.lightened(0.3), colour.a), false, 1.0)
	var glyph: String = CombatMoveTags.label(tag)
	var wide: float = _font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	if wide <= side:
		draw_string(_font, box.get_center() + Vector2(-wide * 0.5, 4.5), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(UiPalette.LIGHT_TEXT, colour.a))


## Over its lines: the brush line under the name, the light as it is pressed.
func _draw_over() -> void:
	var box := Rect2(Vector2.ZERO, _over.size)
	if _hover > 0.0 and _lines != null and not compact and gone() <= 0.0:
		var from: float = _lines.offset_left
		var room: float = box.size.x - from - 8.0
		var y: float = roundf(box.size.y * 0.5) + 2.0 + roundf(_shift())
		# Thick where the brush is set down, thin where it is lifted.
		_over.draw_line(Vector2(from, y), Vector2(from + room * _hover * 0.5, y), Color(tag_colour.lightened(0.25), 0.9), 2.0)
		_over.draw_line(Vector2(from + room * _hover * 0.5, y), Vector2(from + room * _hover, y), Color(tag_colour.lightened(0.25), 0.9), 1.0)
	if _sweep >= 1.0:
		return
	# Pressed: the whole plaque lights for the moment, and the white stroke crosses it
	# (黑场一线, small).
	var left: float = 1.0 - _sweep
	_over.draw_rect(box, Color(WHITE_LIGHT, 0.4 * left * left))
	var x: float = lerpf(-box.size.y, box.size.x, _sweep)
	_slant(box, x, 12.0, Color(WHITE_LIGHT, 0.75 * (1.0 - _sweep * 0.6)))
	_slant(box, x - 16.0, 4.0, Color(WHITE_LIGHT, 0.4 * left))
	_slant(box, x + 18.0, 2.0, Color(WHITE_LIGHT, 0.5 * left))


## A slanted band of light `wide` across, its foot at `x`.
func _slant(box: Rect2, x: float, wide: float, colour: Color) -> void:
	var lean: float = box.size.y * 0.6
	_over.draw_colored_polygon(PackedVector2Array([Vector2(x + lean, 0), Vector2(x + lean + wide, 0), Vector2(x + wide, box.size.y), Vector2(x, box.size.y)]), colour)


## Past its edge: the ink thrown as it is pressed, the stamp over its corner.
func _draw_mark() -> void:
	var box := Rect2(Vector2.ZERO, _mark.size)
	if _sweep < 1.0:
		var rng := RandomNumberGenerator.new()
		rng.seed = _grain + 7
		var out: float = 1.0 - (1.0 - _sweep) * (1.0 - _sweep)
		for n: int in INK_DOTS:
			var way: Vector2 = Vector2.from_angle(TAU * (float(n) + rng.randf_range(-0.3, 0.3)) / float(INK_DOTS))
			var far: float = rng.randf_range(0.5, 1.0)
			var side: float = rng.randf_range(2.0, 5.0) * (1.0 - _sweep * 0.6)
			var dot: Vector2 = box.get_center() + Vector2(way.x * (box.size.x * 0.5 + 16.0 * far * out), way.y * (box.size.y * 0.5 + 12.0 * far * out))
			_mark.draw_rect(Rect2(dot - Vector2(side, side) * 0.5, Vector2(side, side)), Color(tag_colour.lightened(0.2) if n % 3 > 0 else WHITE_LIGHT, 1.0 - _sweep))
	_stamp_square(box)


## The vermilion 克 struck onto its top right corner (the cold 怕 onto its foot).
func _stamp_square(box: Rect2) -> void:
	if verdict == 0:
		return
	var word: String = tr("克") if verdict > 0 else tr("怕")
	var word_wide: float = _font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, GameTheme.text_size(18)).x
	var wide: float = maxf(STAMP, word_wide + 6.0)
	var centre := Vector2(box.size.x - wide * 0.5 + 8.0, STAMP * 0.5 - 10.0 if verdict > 0 else box.size.y - STAMP * 0.5 + 7.0)
	var grown: float = lerpf(1.45, 1.0, ease(_stamp, 0.35))
	var colour: Color = VERMILION if verdict > 0 else FEAR
	var shown: float = minf(1.0, _stamp * 3.0)
	if verdict > 0:
		# The red breathing round it, and the ring it threw as it struck.
		var breath: float = 0.5 + 0.5 * sin(_time * TAU / BREATH_SECONDS)
		_mark.draw_rect(Rect2(centre - Vector2(wide, STAMP) * 0.5, Vector2(wide, STAMP)).grow(3.0 + 2.0 * breath), Color(VERMILION, 0.28 * shown * (0.5 + 0.5 * breath)))
		if _stamp < 1.0:
			_mark.draw_rect(Rect2(centre - Vector2(wide, STAMP) * 0.5, Vector2(wide, STAMP)).grow(4.0 + 14.0 * _stamp), Color(VERMILION, 0.8 * (1.0 - _stamp)), false, 2.0)
	_mark.draw_set_transform(centre, deg_to_rad(-8.0 if verdict > 0 else 5.0), Vector2(grown, grown))
	var seal := Rect2(Vector2(-wide, -STAMP) * 0.5, Vector2(wide, STAMP))
	_mark.draw_rect(seal, Color(colour, shown))
	_mark.draw_rect(seal.grow(-2.0), Color(UiPalette.LIGHT_TEXT, 0.55 * shown), false, 1.0)
	_mark.draw_string(_font, Vector2(-word_wide * 0.5, 6.5), word, HORIZONTAL_ALIGNMENT_LEFT, -1, GameTheme.text_size(18), UiPalette.LIGHT_TEXT)
	_mark.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
