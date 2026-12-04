class_name BattleMovePlaque
extends Button

## 战斗观感 C (DECISIONS「战斗观感 C」): a move's button on the fight's panel, drawn by itself in
## the panel's look (battle_stage.json `panel.look`) — its place, its size and what pressing it
## does are the panel's and never change:
## - seal 「印」: a plaque of dark wood with its corners cut, its tag a square seal in the corner
##   (larger while pointed at, a brush line drawn under the name), a white light across it as it
##   is pressed, and — only while it is pointed at — a vermilion 克 stamped on it when its tag
##   beats the target's opening (a cold 怕 when the opening beats it).
## - light 「光」: the theme's own button; pointing sweeps a light across it, pressing flashes a
##   white line, a 克 is a rim of light running round it.
## - token 「令」: a hanging tablet with its cord's hole; pointing lets it sway, pressing slaps
##   it down, a 克 is a round seal and a red knot at its cord.
## Presentation only: a verdict is shown for the one button pointed at, never for the others.

const LOOK_SEAL: StringName = &"seal"
const LOOK_LIGHT: StringName = &"light"
const LOOK_TOKEN: StringName = &"token"

const WOOD := Color("3d2b1f")
const WOOD_GRAIN := Color("2a1c13")
const WOOD_FOOT := Color("1c120c")
const WOOD_LIGHT := Color("6a4f36")
const WOOD_SHORT := Color("2d2824")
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
const HOVER_SECONDS: float = 0.12
const SWEEP_SECONDS: float = 0.22
const STAMP_SECONDS: float = 0.14
const SWAY_SECONDS: float = 1.1

var look: StringName = LOOK_SEAL
var tag: StringName = CombatMoveTags.NONE
var tag_colour: Color = UiPalette.MUTED
## The price cannot be paid or the school locks it (the panel says why in its sub line).
var short: bool = false:
	set(value):
		if short != value:
			short = value
			_show_short()
			queue_redraw()
var compact: bool = false
## 1 its tag beats the target's opening, -1 the opening beats it, 0 neither (or not pointed at).
var verdict: int = 0
var _pointed: bool = false
var _hover: float = 0.0
var _sweep: float = 1.0
var _stamp: float = 1.0
var _time: float = 0.0
var _grain: int = 0
var _over: Control
var _mark: Control
var _lines: Control
var _font: Font


## The look named by battle_stage.json's `panel.look`.
static func look_now() -> StringName:
	var panel: Dictionary = BattleArena.data().get("panel", {})
	var named := StringName(str(panel.get("look", LOOK_SEAL)))
	return named if [LOOK_SEAL, LOOK_LIGHT, LOOK_TOKEN].has(named) else LOOK_SEAL


## How far a token sways while pointed at (radians).
static func sway_angle() -> float:
	var panel: Dictionary = BattleArena.data().get("panel", {})
	return deg_to_rad(float(panel.get("sway_degrees", 2.0)))


## Dressed in `p_look` for a move of `p_tag` (its colour `colour`); `lines` holds its name and its
## sub line, `ridge` the theme look's bar of the tag's colour. `grain` varies the wood.
func dress(p_look: StringName, p_tag: StringName, colour: Color, lines: Control, ridge: Control, grain: int) -> void:
	look = p_look
	tag = p_tag
	tag_colour = colour
	_lines = lines
	_grain = grain
	_font = GameTheme.pixel_font()
	if look != LOOK_LIGHT:
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		ridge.visible = false
	_over = Control.new()
	_over.name = "Over"
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over.z_index = 1
	_over.clip_contents = look != LOOK_TOKEN
	_over.draw.connect(_draw_over)
	add_child(_over)
	# The stamp stands over the plaque's corner, a little past its edge.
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


## The lines' room in this look (after the panel has fitted the button: compact or not).
func fit() -> void:
	if _lines == null:
		return
	compact = custom_minimum_size.y < 50.0
	match look:
		LOOK_SEAL:
			_lines.offset_left = (9.0 if compact else SEAL) + 6.0
		LOOK_TOKEN:
			_lines.offset_left = 6.0
			_lines.offset_top = 6.0 if compact else 9.0
			_lines.offset_bottom = -8.0
	queue_redraw()


## Pointed at (hovered or focused), with what its tag does to the target's opening.
func point(p_verdict: int) -> void:
	if not _pointed or verdict != p_verdict:
		_stamp = 0.0 if p_verdict != 0 else 1.0
	_pointed = true
	verdict = p_verdict
	_wake()


func unpoint() -> void:
	_pointed = false
	verdict = 0
	_wake()


func pointed() -> bool:
	return _pointed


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
	_sweep = minf(1.0, _sweep + delta / SWEEP_SECONDS)
	_stamp = minf(1.0, _stamp + delta / STAMP_SECONDS)
	_time += delta
	if look == LOOK_TOKEN and _lines != null:
		var turn: float = _turn()
		var grown: float = _slap()
		_lines.pivot_offset = _hole() - _lines.position
		_lines.rotation = turn
		_lines.scale = Vector2(grown, grown)
	queue_redraw()
	_over.queue_redraw()
	_mark.queue_redraw()
	# A light sweeps and a token sways for as long as it is pointed at.
	var moving: bool = _hover > 0.0 and look != LOOK_SEAL
	if _hover == target and _sweep >= 1.0 and _stamp >= 1.0 and not moving:
		set_process(false)


func _show_short() -> void:
	if _lines != null:
		_lines.modulate = Color(0.66, 0.63, 0.6) if short else Color.WHITE


## The token's turn about its hole now.
func _turn() -> float:
	return sin(_time * TAU / SWAY_SECONDS) * sway_angle() * _hover


## The token's size as it is slapped down (over 1 just struck).
func _slap() -> float:
	return 1.0 + 0.09 * pow(1.0 - _sweep, 2.0)


func _hole() -> Vector2:
	return Vector2(size.x * 0.5, 5.0)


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
	if button_pressed:
		return LACQUER
	return WOOD_SHORT if short else WOOD


func _draw() -> void:
	match look:
		LOOK_SEAL:
			_draw_plaque(Rect2(Vector2.ZERO, size).grow(-1.0), 4.0 if compact else CUT, 4.0 if compact else CUT)
			_draw_corner_seal()
		LOOK_TOKEN:
			var hole: Vector2 = _hole()
			var grown: float = _slap()
			# What it was lifted from, as it is slapped down.
			if _sweep < 1.0:
				draw_colored_polygon(cut_box(Rect2(Vector2(2, 5), size - Vector2(4, 6)), 11.0, 4.0), Color(0, 0, 0, 0.45 * (1.0 - _sweep)))
			# The cord it hangs by.
			draw_line(Vector2(hole.x, -3.0), hole, Color("6b4a2a"), 2.0)
			draw_set_transform(hole, _turn(), Vector2(grown, grown))
			_draw_plaque(Rect2(-hole + Vector2(1, 2), size - Vector2(2, 3)), 5.0 if compact else 11.0, 3.0)
			# The tag's colour along its foot.
			draw_rect(Rect2(Vector2(-hole.x + 5.0, size.y - hole.y - 7.0), Vector2(size.x - 10.0, 4.0)), tag_colour.darkened(0.25) if short else tag_colour)
			draw_circle(Vector2.ZERO, 3.5, EDGE.lerp(EDGE_LIT, _hover))
			draw_circle(Vector2.ZERO, 2.0, UiPalette.OUTLINE)
			if verdict > 0:
				# A red knot at the cord.
				draw_circle(Vector2(0, -1), 4.0, VERMILION)
				draw_line(Vector2(-2, 2), Vector2(-4, 9), VERMILION, 2.0)
				draw_line(Vector2(2, 2), Vector2(4, 9), VERMILION, 2.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The wood: its body, two lines of grain, a line of light under its top edge, its edge (gold as
## it is pointed at; gold and vermilion when it beats the opening, cold when it is beaten).
func _draw_plaque(box: Rect2, top: float, bottom: float) -> void:
	var shape: PackedVector2Array = cut_box(box, top, bottom)
	draw_colored_polygon(shape, _body_colour())
	# Its foot in shadow: a thick board, not a flat tile.
	draw_colored_polygon(PackedVector2Array([Vector2(box.position.x + 1.0, box.end.y - bottom - 3.0), Vector2(box.end.x - 1.0, box.end.y - bottom - 3.0), Vector2(box.end.x - 1.0, box.end.y - bottom), Vector2(box.end.x - bottom, box.end.y - 1.0), Vector2(box.position.x + bottom, box.end.y - 1.0), Vector2(box.position.x + 1.0, box.end.y - bottom)]), WOOD_FOOT.lerp(_body_colour(), 0.35))
	var rng := RandomNumberGenerator.new()
	rng.seed = _grain
	for grain: int in 2:
		var y: float = roundf(box.position.y + box.size.y * (0.34 + 0.36 * float(grain))) + float(rng.randi_range(-2, 2))
		var from: float = box.position.x + top + float(rng.randi_range(2, 14))
		var to: float = box.end.x - top - float(rng.randi_range(2, 18))
		var gap: float = from + (to - from) * rng.randf_range(0.3, 0.7)
		draw_line(Vector2(from, y), Vector2(gap - 3.0, y), WOOD_GRAIN.lerp(_body_colour(), 0.3), 1.0)
		draw_line(Vector2(gap + 3.0, y + 1.0), Vector2(to, y + 1.0), WOOD_GRAIN.lerp(_body_colour(), 0.3), 1.0)
	draw_line(Vector2(box.position.x + top, box.position.y + 1.5), Vector2(box.end.x - top, box.position.y + 1.5), WOOD_LIGHT.lerp(_body_colour(), 0.5 if short else 0.0), 1.0)
	# Pressed: the top goes into shadow for the moment.
	if _sweep < 1.0:
		draw_rect(Rect2(box.position + Vector2(top, 1), Vector2(box.size.x - top * 2.0, 4.0)), Color(0, 0, 0, 0.5 * (1.0 - _sweep)))
	var edge: Color = _edge_colour()
	if short and has_focus():
		_dashed(_closed(shape), EDGE_LIT)
	else:
		draw_polyline(_closed(shape), edge, 2.0 if _hover > 0.5 else 1.0)
	if verdict > 0:
		draw_polyline(_closed(cut_box(box.grow(-3.0), maxf(top - 2.0, 1.0), maxf(bottom - 2.0, 1.0))), Color(VERMILION, minf(1.0, _stamp * 2.0)), 1.0)


func _dashed(line: PackedVector2Array, colour: Color) -> void:
	for index: int in line.size() - 1:
		draw_dashed_line(line[index], line[index + 1], colour, 1.0, 4.0)


## The tag's seal in the corner: larger, with a breath of its colour round it, while pointed at.
func _draw_corner_seal() -> void:
	var colour: Color = tag_colour if not tag.is_empty() else tag_colour.darkened(0.3)
	if short:
		colour = colour.lerp(Color(0.35, 0.33, 0.31), 0.6)
	if compact:
		draw_rect(Rect2(Vector2(4, 4), Vector2(7, 7)), colour)
		return
	var side: float = lerpf(SEAL, SEAL_LIT, _hover)
	var box := Rect2(Vector2(4, 4), Vector2(side, side))
	if _hover > 0.0:
		draw_rect(box.grow(3.0), Color(colour, 0.25 * _hover))
	draw_rect(box, colour)
	draw_rect(box, colour.lightened(0.3), false, 1.0)
	var glyph: String = CombatMoveTags.label(tag)
	var wide: float = _font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	if wide <= side:
		draw_string(_font, box.get_center() + Vector2(-wide * 0.5, 4.5), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiPalette.LIGHT_TEXT)


## Over its lines: the brush line under the name, the light as it is pressed, the stamp.
func _draw_over() -> void:
	var box := Rect2(Vector2.ZERO, _over.size)
	match look:
		LOOK_SEAL:
			if _hover > 0.0 and _lines != null and not compact:
				var from: float = _lines.offset_left
				var room: float = box.size.x - from - 8.0
				var y: float = roundf(box.size.y * 0.5) + 1.0
				_over.draw_line(Vector2(from, y), Vector2(from + room * _hover, y), Color(tag_colour.lightened(0.25), 0.9), 2.0)
			_sweep_light(box, 0.55)
		LOOK_LIGHT:
			if _hover > 0.0:
				# A light sweeping across it, again and again, and a bright line along its top.
				var at: float = fposmod(_time / 1.2, 1.0)
				_slant(box, lerpf(-box.size.y, box.size.x + box.size.y, at), 26.0, Color(WHITE_LIGHT, 0.14 * _hover))
				_slant(box, lerpf(-box.size.y, box.size.x + box.size.y, at) + 8.0, 6.0, Color(WHITE_LIGHT, 0.22 * _hover))
				_over.draw_line(Vector2(4, 2), Vector2(box.size.x - 4.0, 2), Color(WHITE_LIGHT, 0.55 * _hover), 1.0)
			if _sweep < 1.0:
				_over.draw_rect(box, Color(WHITE_LIGHT, 0.22 * (1.0 - _sweep)))
			_sweep_light(box, 0.9)
			if verdict != 0:
				_rim_of_light(box)


## The stamp, over everything of the button.
func _draw_mark() -> void:
	var box := Rect2(Vector2.ZERO, _mark.size)
	match look:
		LOOK_SEAL:
			_stamp_square(box)
		LOOK_TOKEN:
			_stamp_round(box)


## A slanted band of light `wide` across, its foot at `x`.
func _slant(box: Rect2, x: float, wide: float, colour: Color) -> void:
	var lean: float = box.size.y * 0.6
	_over.draw_colored_polygon(PackedVector2Array([Vector2(x + lean, 0), Vector2(x + lean + wide, 0), Vector2(x + wide, box.size.y), Vector2(x, box.size.y)]), colour)


## The white light across it as it is pressed (the stroke of 黑场一线, small).
func _sweep_light(box: Rect2, strength: float) -> void:
	if _sweep >= 1.0:
		return
	var x: float = lerpf(-box.size.y, box.size.x, _sweep)
	_slant(box, x, 9.0, Color(WHITE_LIGHT, strength * (1.0 - _sweep * 0.6)))
	_slant(box, x - 14.0, 3.0, Color(WHITE_LIGHT, strength * 0.5 * (1.0 - _sweep)))


## The seal's word and how wide it is at 18.
func _stamp_word() -> Array:
	var word: String = tr("克") if verdict > 0 else tr("怕")
	return [word, _font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, GameTheme.text_size(18)).x]


## The vermilion 克 struck onto its top right corner (the cold 怕 onto its foot).
func _stamp_square(box: Rect2) -> void:
	if verdict == 0:
		return
	var word: Array = _stamp_word()
	var wide: float = maxf(STAMP, float(word[1]) + 6.0)
	var centre := Vector2(box.size.x - wide * 0.5 + 5.0, STAMP * 0.5 - 4.0 if verdict > 0 else box.size.y - STAMP * 0.5 + 3.0)
	var grown: float = lerpf(1.45, 1.0, ease(_stamp, 0.35))
	var colour: Color = VERMILION if verdict > 0 else FEAR
	_mark.draw_set_transform(centre, deg_to_rad(-8.0 if verdict > 0 else 5.0), Vector2(grown, grown))
	var seal := Rect2(Vector2(-wide, -STAMP) * 0.5, Vector2(wide, STAMP))
	_mark.draw_rect(seal, Color(colour, minf(1.0, _stamp * 3.0)))
	_mark.draw_rect(seal.grow(-2.0), Color(UiPalette.LIGHT_TEXT, 0.55 * minf(1.0, _stamp * 3.0)), false, 1.0)
	_mark.draw_string(_font, Vector2(-float(word[1]) * 0.5, 6.5), word[0], HORIZONTAL_ALIGNMENT_LEFT, -1, GameTheme.text_size(18), UiPalette.LIGHT_TEXT)
	_mark.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The token's round seal.
func _stamp_round(box: Rect2) -> void:
	if verdict == 0:
		return
	var word: Array = _stamp_word()
	var centre := Vector2(box.size.x - 8.0, 9.0 if verdict > 0 else box.size.y - 9.0)
	var grown: float = lerpf(1.45, 1.0, ease(_stamp, 0.35))
	var colour: Color = VERMILION if verdict > 0 else FEAR
	_mark.draw_set_transform(centre, _turn(), Vector2(grown, grown))
	_mark.draw_circle(Vector2.ZERO, 12.0, Color(colour, minf(1.0, _stamp * 3.0)))
	_mark.draw_arc(Vector2.ZERO, 10.0, 0.0, TAU, 24, Color(UiPalette.LIGHT_TEXT, 0.55), 1.0)
	if float(word[1]) <= 22.0:
		_mark.draw_string(_font, Vector2(-float(word[1]) * 0.5, 6.5), word[0], HORIZONTAL_ALIGNMENT_LEFT, -1, GameTheme.text_size(18), UiPalette.LIGHT_TEXT)
	_mark.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A rim of light round it: gold running to vermilion with a spark going round for a 克, cold
## and still for a 怕.
func _rim_of_light(box: Rect2) -> void:
	var inner: Rect2 = box.grow(-2.0)
	if verdict < 0:
		_over.draw_rect(inner, Color(FEAR, 0.8), false, 2.0)
		return
	var pulse: float = 0.6 + 0.4 * sin(_time * TAU / 0.7)
	_over.draw_rect(inner, Color(EDGE_LIT, 0.9 * minf(1.0, _stamp * 2.0)), false, 2.0)
	_over.draw_rect(inner.grow(-3.0), Color(VERMILION, 0.55 * pulse), false, 2.0)
	_over.draw_rect(inner.grow(-6.0), Color(VERMILION, 0.2 * pulse), false, 2.0)
	# The spark: once round in a second and a half.
	var around: float = (inner.size.x + inner.size.y) * 2.0
	var along: float = fposmod(_time / 1.5, 1.0) * around
	var at: Vector2 = inner.position
	if along < inner.size.x:
		at += Vector2(along, 0)
	elif along < inner.size.x + inner.size.y:
		at += Vector2(inner.size.x, along - inner.size.x)
	elif along < inner.size.x * 2.0 + inner.size.y:
		at += Vector2(inner.size.x - (along - inner.size.x - inner.size.y), inner.size.y)
	else:
		at += Vector2(0, inner.size.y - (along - inner.size.x * 2.0 - inner.size.y))
	_over.draw_circle(at, 4.0, Color(WHITE_LIGHT, 0.9))
	_over.draw_circle(at, 8.0, Color(WHITE_LIGHT, 0.25))
