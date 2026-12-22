class_name BattleMovePlaque
extends Button

## 战斗观感 C, 一笔 (DECISIONS「战斗观感 C」,「一笔」): a move's button on the fight's panel, drawn
## by itself as a stroke of thinned ink on the planks, each its own — its place, its size and what
## pressing it does are the panel's and never change:
## - a trace of the tag's colour in the stroke;
## - pointed at (hovered or focused): it rises a little, a lighter stroke is written over it, a
##   brush line of the tag's colour under the name and a pale one under the whole;
## - pressed: it sinks, a white light crosses it and ink is thrown from it; while its stroke flies
##   to the strip (BattleBeatFill) only a trace is left, written again as the stamp settles;
## - only while it is pointed at: a vermilion 克 stamped on its corner when its tag beats the
##   target's opening (a cold 怕 when the opening beats it).
## Presentation only: a verdict is shown for the one button pointed at, never for the others.

const STROKE := UiPalette.STROKE_DEEP
const HOLLOW := UiPalette.OUTLINE
const LACQUER := UiPalette.LACQUER
const EDGE := UiPalette.BUTTON_BRASS
const EDGE_LIT := UiPalette.LIGHT_TEXT
const EDGE_COLD := Color("7f8a93")
const VERMILION := Color("d43a1f")
const FEAR := Color("6f8496")
const WHITE_LIGHT := Color("fff4dc")
const SEAL_LIT: float = 18.0
const STAMP: float = 22.0
const RISE: float = 2.0
const HOVER_SECONDS: float = 0.12
const WRITE_SECONDS: float = 0.2
const SWEEP_SECONDS: float = 0.26
const STAMP_SECONDS: float = 0.14
const BREATH_SECONDS: float = 0.9
const INK_DOTS: int = 9
const PLAIN_PAD := Vector4(10, 4, 10, 5)
## The stroke's dry end, and how near the ends the name may come.
const TAIL: float = 10.0
const WORD_INSET: float = 8.0
## A plaque lower than this holds one line; the room its number takes at the name's left then.
const SINGLE_LINE_UNDER: float = 34.0
const NUMBER_ROOM: float = 19.0

var tag: StringName = CombatMoveTags.NONE
var tag_colour: Color = UiPalette.MUTED
var number: int = 0
## The price cannot be paid or the school locks it (the panel says why in its sub line).
var short: bool = false:
	set(value):
		if short != value:
			short = value
			_show_lines()
			queue_redraw()
var compact: bool = false
## One line only (the short screen's low plaque): the name stands beside the number, and the panel
## shows no sub line.
var single_line: bool = false
## Chosen for the beat: lacquer while the round plays and the others grey.
var chosen: bool = false:
	set(value):
		if chosen != value:
			chosen = value
			queue_redraw()
## 1 its tag beats the target's opening, -1 the opening beats it, 0 neither (or not pointed at).
var verdict: int = 0
## Mouse and keyboard can point at different buttons. Only one preview is lit.
var another_pointed: bool = false:
	set(value):
		if another_pointed != value:
			another_pointed = value
			if has_focus() or is_hovered():
				_wake()
var _pointed: bool = false
var _hover: float = 0.0
## How far the stroke of being pointed at is written.
var _inked: float = 1.0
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
## `ridge` the theme look's bar of the tag's colour (the mark stands for it). `grain` varies the
## spray of ink when the move is pressed.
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


## The panel's other buttons (stances, orders, switches): strokes of the same ink, a choice that
## stays in paper with ink on it. Each has boxes of its own: the panel fits their margins. `accent` tints the words of what is no plain order (a perform,
## the blade held, 全自动). The theme's variation stays (what the button is).
static func dress_plain(button: Button, accent: Color = EDGE) -> void:
	BrushLook.dress(button, BrushLook.Role.TOGGLE if button.toggle_mode else BrushLook.Role.SIDE, false, PLAIN_PAD)
	for state: String in BrushLook.STATES:
		var box: BrushBox = button.get_theme_stylebox(state).duplicate()
		if not box.chosen and state != "disabled":
			box.tint = STROKE.lightened(0.14) if state == "hover" else (LACQUER if box.held else STROKE)
		button.add_theme_stylebox_override(state, box)
	if accent == EDGE:
		return
	var words: Color = UiPalette.BONE.lerp(accent.lightened(0.35), 0.7)
	button.add_theme_color_override("font_color", words)
	for state: String in ["font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, words.lightened(0.2))


## The lines' room beside the corner mark (after the panel has fitted the button: compact or not).
func fit() -> void:
	if _lines == null:
		return
	compact = custom_minimum_size.y < 50.0
	single_line = custom_minimum_size.y < SINGLE_LINE_UNDER
	if single_line:
		_lines.offset_left = NUMBER_ROOM if number > 0 else 4.0
	else:
		_lines.offset_left = 4.0 if compact else 6.0
	_lines_top = 0.0 if single_line else 3.0
	_lines_bottom = -2.0 if single_line else -5.0
	_show_lines()
	queue_redraw()


## Pointed at (hovered or focused), with what its tag does to the target's opening.
func point(p_verdict: int) -> void:
	if _pointed and verdict == p_verdict:
		return
	_stamp = 0.0 if p_verdict != 0 else 1.0
	if not _pointed:
		_inked = 0.0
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
	return not another_pointed and (_pointed or is_hovered() or has_focus())


func _process(delta: float) -> void:
	var target: float = 1.0 if _lit() else 0.0
	_hover = move_toward(_hover, target, delta / HOVER_SECONDS)
	_inked = minf(1.0, _inked + delta / WRITE_SECONDS)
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
	if _hover == target and _inked >= 1.0 and _sweep >= 1.0 and _stamp >= 1.0 and _away >= 1.0 and not breathing:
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


func _body_colour() -> Color:
	if button_pressed or chosen:
		return LACQUER
	if short:
		return Color(UiPalette.LIGHT_TEXT, 0.12)
	return STROKE.lerp(tag_colour, 0.16)


func _box() -> Rect2:
	return Rect2(Vector2(0, RISE + roundf(_shift())), size - Vector2(0, RISE)).grow(-1.0)


func _draw() -> void:
	var box: Rect2 = _box()
	var sd: int = absi(_grain) % 9973
	var on: RID = get_canvas_item()
	var away: float = gone()
	var body: Color = _body_colour()
	var held := Vector2(WORD_INSET, box.size.x - WORD_INSET)
	# Coming or going its strength is another each frame.
	var whole: float = 1.0 if away <= 0.0 else Brush.PASSING
	if away > 0.0:
		Brush.stroke(on, box, Color(HOLLOW, 0.4 * away), whole, sd, TAIL, false, held)
	if away < 1.0:
		Brush.stroke(on, box, Color(body, body.a * (1.0 - away)), whole, sd, TAIL, false, held)
		if _hover > 0.0 and not short:
			Brush.stroke(on, box, Color(body.lightened(0.16), _hover * (1.0 - away)), _inked if _hover >= 1.0 and away <= 0.0 else minf(_inked, Brush.PASSING), sd + 5, TAIL, false, held)
	_draw_number(box, away)
	# The line under what is pointed at: pale; vermilion, breathing, when it beats the opening,
	# cold when the opening beats it.
	if _hover > 0.0:
		var line := Color(EDGE_LIT, 0.45 if short else 1.0)
		if verdict > 0:
			line = Color(VERMILION, 0.65 + 0.35 * sin(_time * TAU / BREATH_SECONDS))
		elif verdict < 0:
			line = EDGE_COLD
		Brush.line(on, Vector2(box.position.x + 6.0, box.end.y - 1.0), box.size.x - 12.0, Color(line, line.a * _hover), _inked if _hover >= 1.0 and verdict <= 0 else minf(_inked, Brush.PASSING), sd)


## The little number is next to the cost, leaving the full width for long move names.
func _draw_number(box: Rect2, away: float) -> void:
	if number <= 0 or _font == null or box.size.x < 60:
		return
	var alpha: float = (0.5 if short else 1.0) * (1.0 - away)
	var centre := Vector2(box.position.x + (10 if compact else 13), box.end.y - (9 if compact else 12))
	if single_line:
		centre.y = roundf(box.get_center().y)
	var tile := Rect2(centre - Vector2(6, 7), Vector2(12, 14))
	draw_rect(tile, Color(HOLLOW, 0.72 * alpha))
	var wide: float = _font.get_string_size(str(number), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	draw_string(_font, centre + Vector2(-wide * 0.5, 4), str(number), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(UiPalette.BUTTON_GOLD, alpha))


## Over its lines: the brush line under the name, the light as it is pressed.
func _draw_over() -> void:
	var box := Rect2(Vector2.ZERO, _over.size)
	if _hover > 0.0 and _lines != null and not compact and gone() <= 0.0:
		var from: float = _lines.offset_left
		var room: float = box.size.x - from - 8.0
		var y: float = roundf(box.size.y * 0.5) + 2.0 + roundf(_shift())
		Brush.line(_over.get_canvas_item(), Vector2(from, y), room, Color(tag_colour.lightened(0.25), 0.9), _hover, absi(_grain) % 9973 + 1)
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
	var centre := Vector2(box.size.x - wide * 0.5 + 4.0, STAMP * 0.5 - 10.0 if verdict > 0 else box.size.y - STAMP * 0.5 + 1.0)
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
