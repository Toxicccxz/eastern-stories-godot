class_name MartialChartNode
extends Button

## One entry of the 武学谱 (MartialChart.Entry): a button the mouse and the pad reach, drawn in
## the chart's style — a small board (谱), an acupoint (经脉) or a blossom (梅枝) — with its name
## and level. MartialChartView places it and draws the links and the effects around it.

enum Style { SCROLL, MERIDIAN, PLUM }

const PLAQUE_SIZE := Vector2(150, 38)
const GLYPH_RADIUS: float = 11.0
## A label beside a glyph: this far from the glyph's centre.
const LABEL_GAP: float = 18.0

var entry: MartialChart.Entry
var style: Style = Style.SCROLL
## The label goes on the glyph's left (the chart's left half).
var flip: bool = false
var chosen: bool = false
## 0 hidden … 1 shown (the opening reveal).
var appear: float = 1.0
## A level-up's flash, 1 … 0.
var flash: float = 0.0
## Seconds since the chart opened (the view's clock, for a slow pulse).
var clock: float = 0.0
## 经脉 / 梅枝: a 绝招 or 运功 folded beside its skill: a small bead, no label (the chosen skill's open).
var folded: bool = false
## The label the button was sized for (setup()).
var shown_label: String = ""


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	text = ""
	clip_text = true
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())


## Sets the entry and the button's size for `style`; returns the glyph's centre in the button.
func setup(p_entry: MartialChart.Entry, p_style: Style, p_flip: bool, width: float = PLAQUE_SIZE.x) -> void:
	entry = p_entry
	style = p_style
	flip = p_flip
	name = "Node_" + entry.key.replace(":", "_")
	tooltip_text = ""
	shown_label = label_text()
	if style == Style.SCROLL:
		size = Vector2(width, PLAQUE_SIZE.y)
	elif folded:
		size = Vector2(16, 24)
	else:
		var label_width: float = _font().get_string_size(_label(), HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size()).x
		size = Vector2(GLYPH_RADIUS * 2 + LABEL_GAP + label_width + 8, 30)
	custom_minimum_size = size
	pivot_offset = size / 2
	queue_redraw()


## Where links meet the node, in the button's own frame.
func glyph_center() -> Vector2:
	if style == Style.SCROLL:
		return Vector2(14, size.y / 2)
	if folded:
		return size / 2
	return Vector2(size.x - GLYPH_RADIUS - 2 if flip else GLYPH_RADIUS + 2, size.y / 2)


func _font() -> Font:
	return get_theme_font("font", "Label")


func _font_size() -> int:
	return get_theme_font_size("font_size", "Label")


## The label as drawn now (the level's digits, the language).
func label_text() -> String:
	return _label()


func _label() -> String:
	var shown: String = tr(entry.name) if entry.status != MartialChart.Status.SEALED else entry.name
	if entry.status == MartialChart.Status.SEALED and entry.maximum > 1:
		return "%s×%d" % [shown, entry.maximum]
	if entry.kind in [MartialChart.Kind.BASIC, MartialChart.Kind.SPECIAL] and entry.level > 0:
		return "%s %d" % [shown, entry.level]
	if entry.kind == MartialChart.Kind.CAP:
		return "%s %d" % [tr(entry.name), entry.maximum]
	return shown


func _mapped() -> bool:
	return entry != null and not entry.mapped_uses.is_empty()


func _text_colour() -> Color:
	match entry.status:
		MartialChart.Status.SEALED:
			return UiPalette.DIM
		MartialChart.Status.OPEN:
			return UiPalette.MUTED
	if chosen or _mapped():
		return UiPalette.LANTERN
	return UiPalette.BONE


func _draw() -> void:
	if entry == null or appear <= 0.0:
		return
	var hot: bool = chosen or has_focus() or is_hovered()
	if folded and style != Style.SCROLL:
		_draw_bead(hot)
		return
	match style:
		Style.SCROLL:
			_draw_plaque(hot)
		Style.MERIDIAN:
			_draw_point(hot)
		Style.PLUM:
			_draw_blossom(hot)


# --- 谱: a small board -----------------------------------------------------------------------

func _draw_plaque(hot: bool) -> void:
	var box := Rect2(Vector2.ZERO, size).grow(-1)
	var learned: bool = entry.status == MartialChart.Status.LEARNED
	var face: Color = UiPalette.EBONY.lightened(0.08)
	var edge: Color = UiPalette.OUTLINE
	if learned and _mapped():
		face = UiPalette.LACQUER_SIDE.lerp(UiPalette.EBONY, 0.25)
	elif not learned:
		face = UiPalette.INK.lerp(UiPalette.EBONY, 0.4)
	if hot:
		face = face.lightened(0.1)
	if learned:
		draw_rect(Rect2(box.position + Vector2(0, 3), box.size), UiPalette.EBONY_SIDE)
		draw_rect(box, face)
		draw_rect(box, edge, false, 2.0)
		# A gilt rule along the top, brighter while chosen.
		var gilt: Color = UiBlocks.GILT.lerp(UiPalette.LANTERN, 0.5 if hot else 0.0)
		gilt.a = 0.85 if hot or _mapped() else 0.45
		draw_rect(Rect2(box.position + Vector2(3, 3), Vector2(box.size.x - 6, 2)), gilt)
	else:
		_dashed_rect(box, UiPalette.DIM if entry.status == MartialChart.Status.OPEN else UiPalette.DIM.darkened(0.3))
	if flash > 0.0:
		var glow: Color = UiPalette.LANTERN
		glow.a = flash * 0.55
		draw_rect(box, glow)
	var font: Font = _font()
	var font_size: int = _font_size()
	var baseline: float = (size.y + font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
	var name_text: String = tr(entry.name) if entry.status != MartialChart.Status.SEALED else entry.name
	var level_text: String = ""
	if entry.status == MartialChart.Status.SEALED and entry.maximum > 1:
		level_text = "×%d" % entry.maximum
	if entry.kind in [MartialChart.Kind.BASIC, MartialChart.Kind.SPECIAL] and entry.level > 0:
		level_text = str(entry.level)
	elif entry.kind == MartialChart.Kind.CAP:
		level_text = str(entry.maximum)
	var level_width: float = font.get_string_size(level_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_glyph_mark(Vector2(14, size.y / 2), hot)
	draw_string(font, Vector2(26, baseline), name_text, HORIZONTAL_ALIGNMENT_LEFT, size.x - 34 - level_width, font_size, _text_colour())
	if not level_text.is_empty():
		draw_string(font, Vector2(size.x - 8 - level_width, baseline), level_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, UiPalette.GOLD if learned else UiPalette.DIM)
	if chosen:
		_seal(Vector2(size.x - 4, 2), 1.0)


## The little mark at a board's left: what the entry is.
func _glyph_mark(at: Vector2, hot: bool) -> void:
	var colour: Color = _text_colour()
	match entry.kind:
		MartialChart.Kind.BASIC:
			draw_rect(Rect2(at - Vector2(4, 4), Vector2(8, 8)), colour)
		MartialChart.Kind.SPECIAL:
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -6), at + Vector2(6, 0), at + Vector2(0, 6), at + Vector2(-6, 0)]), colour)
		MartialChart.Kind.PERFORM:
			# A blade's point.
			draw_colored_polygon(PackedVector2Array([at + Vector2(-5, 5), at + Vector2(5, -5), at + Vector2(2, 5)]), colour)
		MartialChart.Kind.CAP:
			draw_arc(at, 5, 0, TAU, 12, colour, 2.0)
			draw_rect(Rect2(at - Vector2(1, 1), Vector2(3, 3)), colour)
		_:
			draw_circle(at, 4, colour)
	if hot and entry.status == MartialChart.Status.LEARNED:
		var halo: Color = UiPalette.LANTERN
		halo.a = 0.25 + 0.15 * sin(clock * 4.0)
		draw_circle(at, 9, halo)


## A cinnabar seal in the corner of the chosen board.
func _seal(corner: Vector2, amount: float) -> void:
	var side: float = 14.0 * amount
	var rect := Rect2(corner - Vector2(side, 0), Vector2(side, side))
	draw_rect(rect, Color("b8321f"))
	draw_rect(rect.grow(-3), Color("e9d6b0"), false, 1.0)


func _dashed_rect(box: Rect2, colour: Color) -> void:
	var points: Array[Vector2] = [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y), box.position]
	for i: int in 4:
		MartialChartNode.dashed(self, points[i], points[i + 1], colour, 2.0, 6.0, 4.0)


static func dashed(canvas: CanvasItem, from: Vector2, to: Vector2, colour: Color, width: float, dash: float, gap: float) -> void:
	var length: float = from.distance_to(to)
	if length <= 0.0:
		return
	var step: Vector2 = (to - from) / length
	var at: float = 0.0
	while at < length:
		canvas.draw_line(from + step * at, from + step * minf(at + dash, length), colour, width)
		at += dash + gap


## A folded 绝招 or 运功: a small point (经脉) or bud (梅枝) beside its skill.
func _draw_bead(hot: bool) -> void:
	var centre: Vector2 = glyph_center()
	var learned: bool = entry.status == MartialChart.Status.LEARNED
	if style == Style.MERIDIAN:
		var colour: Color = UiPalette.GOLD if learned else UiPalette.DIM
		if hot:
			var halo: Color = UiPalette.LANTERN
			halo.a = 0.35
			draw_circle(centre, 8, halo)
		draw_circle(centre, 5, UiPalette.INK)
		if learned:
			draw_circle(centre, 3.5, colour)
		else:
			draw_arc(centre, 4, 0, TAU, 10, colour, 1.5)
		return
	var deep: Color = PETAL_EDGE if entry.status != MartialChart.Status.SEALED else Color("4d2a2f")
	if learned:
		for i: int in 5:
			draw_circle(centre + Vector2.from_angle(TAU * i / 5.0 - PI / 2) * 3.0, 3.0, PETAL if not hot else Color.WHITE)
		draw_circle(centre, 1.8, STAMEN)
	else:
		draw_colored_polygon(PackedVector2Array([centre + Vector2(0, -6), centre + Vector2(4, 1), centre + Vector2(0, 4), centre + Vector2(-4, 1)]), deep)


# --- 经脉: an acupoint -------------------------------------------------------------------------

func _draw_point(hot: bool) -> void:
	var centre: Vector2 = glyph_center()
	var learned: bool = entry.status == MartialChart.Status.LEARNED
	var core: Color = UiPalette.LANTERN if learned and _mapped() else (UiPalette.GOLD if learned else UiPalette.DIM)
	if learned:
		var halo: Color = core
		halo.a = 0.18 + (0.18 if hot else 0.06) * (1.0 + sin(clock * 3.0 + float(entry.key.hash() % 7)))
		draw_circle(centre, GLYPH_RADIUS + 5, halo)
		draw_circle(centre, GLYPH_RADIUS, UiPalette.INK)
		draw_arc(centre, GLYPH_RADIUS, 0, TAU, 20, core, 2.0)
		# Fullness by rank: an inner disc that grows with the level.
		var fill: float = clampf(float(entry.rank_index() + 1) / 6.0, 0.25, 1.0) if entry.kind in [MartialChart.Kind.BASIC, MartialChart.Kind.SPECIAL] else 0.55
		draw_circle(centre, (GLYPH_RADIUS - 4) * fill, core)
	else:
		draw_circle(centre, GLYPH_RADIUS - 2, UiPalette.INK)
		for i: int in 8:
			var a: float = TAU * i / 8.0
			draw_arc(centre, GLYPH_RADIUS - 2, a, a + TAU / 16.0, 3, core, 2.0)
	if chosen:
		var ring: Color = UiPalette.LANTERN
		ring.a = 0.6 + 0.3 * sin(clock * 5.0)
		draw_arc(centre, GLYPH_RADIUS + 6 + 2 * sin(clock * 5.0), 0, TAU, 24, ring, 2.0)
	if flash > 0.0:
		var glow: Color = UiPalette.LANTERN
		glow.a = flash
		draw_circle(centre, GLYPH_RADIUS + 14 * (1.0 - flash), glow)
	_side_label(centre, hot)


func _side_label(centre: Vector2, hot: bool) -> void:
	var font: Font = _font()
	var font_size: int = _font_size()
	var text_value: String = _label()
	var width: float = font.get_string_size(text_value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline: float = centre.y + (font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
	var x: float = centre.x - GLYPH_RADIUS - LABEL_GAP + 8 - width if flip else centre.x + GLYPH_RADIUS + LABEL_GAP - 8
	if hot:
		var back: Color = UiPalette.INK
		back.a = 0.7
		draw_rect(Rect2(Vector2(x - 4, centre.y - 12), Vector2(width + 8, 24)), back)
	draw_string_outline(font, Vector2(x, baseline), text_value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(UiPalette.OUTLINE, 0.85))
	draw_string(font, Vector2(x, baseline), text_value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _text_colour())


# --- 梅枝: a blossom ---------------------------------------------------------------------------

const PETAL := Color("f2c6c9")
const PETAL_DEEP := Color("d9727f")
const PETAL_EDGE := Color("8a3343")
const BUD := Color("9c4a52")
const STAMEN := Color("f5d76e")


func _draw_blossom(hot: bool) -> void:
	var centre: Vector2 = glyph_center()
	var learned: bool = entry.status == MartialChart.Status.LEARNED
	var open_amount: float = appear
	if entry.kind in [MartialChart.Kind.BASIC, MartialChart.Kind.CAP]:
		# The knot where a branch leaves the limb.
		draw_circle(centre, GLYPH_RADIUS - 1, Color("4a2c1c"))
		draw_circle(centre, GLYPH_RADIUS - 4, Color("6b4128") if learned else Color("3a2418"))
		if learned:
			draw_arc(centre, GLYPH_RADIUS - 1, 0, TAU, 18, UiBlocks.GILT if hot or chosen else Color("8a5a35"), 2.0)
	elif learned and entry.kind == MartialChart.Kind.SPECIAL:
		# Fuller by rank: petals grow from a bud to a wide-open flower.
		var full: float = clampf(0.45 + 0.11 * entry.rank_index(), 0.45, 1.0) * open_amount
		var spin: float = float(entry.key.hash() % 72) / 72.0 * TAU
		for i: int in 5:
			var a: float = spin + TAU * i / 5.0
			var p: Vector2 = centre + Vector2.from_angle(a) * (GLYPH_RADIUS - 3) * full
			draw_circle(p, (GLYPH_RADIUS - 3) * full + 0.5, PETAL_EDGE)
			draw_circle(p, (GLYPH_RADIUS - 4) * full + 0.5, PETAL if not _mapped() else PETAL.lerp(PETAL_DEEP, 0.35))
		draw_circle(centre, 3.5 * full + 1, PETAL_DEEP)
		for i: int in 5:
			draw_rect(Rect2(centre + Vector2.from_angle(spin + TAU * (i + 0.5) / 5.0) * 4.5 * full - Vector2(1, 1), Vector2(2, 2)), STAMEN)
	elif learned:
		# A 绝招 or 运功 that is theirs: a small open flower.
		for i: int in 5:
			var p: Vector2 = centre + Vector2.from_angle(TAU * i / 5.0 - PI / 2) * 4.5
			draw_circle(p, 4.5, PETAL_EDGE)
			draw_circle(p, 3.5, PETAL)
		draw_circle(centre, 2.5, STAMEN)
	else:
		# A closed bud; sealed ones darker and smaller.
		var r: float = 6.0 if entry.status == MartialChart.Status.OPEN else 4.5
		draw_colored_polygon(PackedVector2Array([centre + Vector2(0, -r - 3), centre + Vector2(r, 1), centre + Vector2(0, r), centre + Vector2(-r, 1)]), PETAL_EDGE if entry.status == MartialChart.Status.OPEN else Color("4d2a2f"))
		draw_colored_polygon(PackedVector2Array([centre + Vector2(0, -r - 1), centre + Vector2(r - 2, 1), centre + Vector2(0, r - 2), centre + Vector2(-r + 2, 1)]), BUD if entry.status == MartialChart.Status.OPEN else Color("5e3a3e"))
	if chosen:
		var ring: Color = PETAL
		ring.a = 0.5 + 0.3 * sin(clock * 4.0)
		draw_arc(centre, GLYPH_RADIUS + 5, 0, TAU, 24, ring, 2.0)
	if flash > 0.0:
		var glow: Color = Color(1, 0.95, 0.85, flash * 0.8)
		draw_circle(centre, GLYPH_RADIUS + 16 * (1.0 - flash), glow)
	_side_label(centre, hot)
