class_name MartialChartNode
extends Button

## One entry of the 武学谱 (MartialChart.Entry): a button the mouse and the pad reach, drawn in
## the chart's style — a small board (谱), an acupoint (经脉) or a blossom (梅枝) — with its name
## and level. MartialChartView places it and draws the links and the effects around it.

enum Style { SCROLL, MERIDIAN, PLUM }

const PLAQUE_SIZE := Vector2(150, 36)
const SLIP_FONT_SIZE := GameTheme.BODY_SIZE
const WRAPPED_SIZE := 14
const SLIP_MARGIN := 34.0 # glyph and left inset 26, right inset 8
const LABEL_FONT_SIZE := GameTheme.BODY_SIZE
const GLYPH_RADIUS: float = 11.0
## A label beside a glyph: this far from the glyph's centre.
const LABEL_GAP: float = 18.0
## A 绝招's, 运功's, 神通's or 法术's glyph is the fight's own small tile (DECISIONS「别的界面用同一套
## 画」): its picture no wider than this, and how much further right its name starts on a slip.
const TILE_MOST: float = 29.0
const TILE_SHIFT: float = 9.0
const GROUPS: Dictionary[int, String] = {
	MartialChart.Kind.PERFORM: BattlePictures.PERFORM, MartialChart.Kind.EXERT: BattlePictures.EXERT,
	MartialChart.Kind.CONJURE: BattlePictures.CONJURE, MartialChart.Kind.CAST: BattlePictures.CAST,
}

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
## The tile's picture (BattlePictures); &"" for an entry that is not a function.
var _picture: StringName = &""
## The label the button was sized for (setup()).
var shown_label: String = ""
## Height of the compact name when it needs the smaller, two-line setting.
var _wrapped_height: float = 0.0


func _init() -> void:
	set_meta(ResponsivePanelLayout.OWN_MINIMUM, true)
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
	_picture = _picture_of(entry)
	shown_label = label_text()
	if style == Style.SCROLL:
		# A resize or a change to a denser layout can shrink a previously wide slip.
		custom_minimum_size = Vector2.ZERO
		size = Vector2(width, PLAQUE_SIZE.y)
		_wrapped_height = _wrapped(width).y if width < _single_width() else 0.0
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


## The picture the fight's tile of `item` has; a sealed one tells nothing: 「？」. (游识's list writes
## people's names on these slips: no function, no picture.)
static func _picture_of(item: MartialChart.Entry) -> StringName:
	if not GROUPS.has(item.kind) or (item.id.is_empty() and item.status != MartialChart.Status.SEALED):
		return &""
	if item.status == MartialChart.Status.SEALED:
		return BattlePictures.unread_sign()
	var skill: SkillDefinition = GameContent.catalog().skill(item.skill_id)
	var basic: StringName = BattlePictures.shared().basic_of(skill) if skill != null and item.kind == MartialChart.Kind.PERFORM else &""
	return BattlePictures.shared().of_special(GROUPS[item.kind], item.id, basic)


## What of a slip's width its name does not have.
func _slip_margin() -> float:
	return SLIP_MARGIN if _picture.is_empty() else SLIP_MARGIN + TILE_SHIFT


func _font() -> Font:
	return get_theme_font("font", "Label")


func _font_size() -> int:
	return SLIP_FONT_SIZE if style == Style.SCROLL else LABEL_FONT_SIZE


## The label as drawn now (the level's digits, the language).
func label_text() -> String:
	return _label()


func _label() -> String:
	var number: String = _number()
	var space: String = " " if not number.is_empty() and entry.status != MartialChart.Status.SEALED else ""
	return _name_text() + space + number


func _name_text() -> String:
	return tr(entry.name) if entry.status != MartialChart.Status.SEALED else entry.name


func _number() -> String:
	if entry.status == MartialChart.Status.SEALED and entry.maximum > 1:
		return "×%d" % entry.maximum
	if entry.kind in [MartialChart.Kind.BASIC, MartialChart.Kind.SPECIAL] and entry.level > 0:
		return str(entry.level)
	if entry.kind == MartialChart.Kind.CAP:
		return str(entry.maximum)
	return ""


func _single_width() -> float:
	return _font().get_string_size(_label(), HORIZONTAL_ALIGNMENT_LEFT, -1, SLIP_FONT_SIZE).x + _slip_margin()


func _name_room(width: float) -> float:
	var number: String = _number()
	return width - _slip_margin() - (_font().get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, SLIP_FONT_SIZE).x + 4.0 if not number.is_empty() else 0.0)


func _wrapped(width: float) -> Vector2:
	return _font().get_multiline_string_size(_name_text(), HORIZONTAL_ALIGNMENT_LEFT, _name_room(width), WRAPPED_SIZE)


func plaque_width(limit: float) -> float:
	var single: float = _single_width()
	if single <= limit:
		return single
	var wrapped: Vector2 = _wrapped(limit)
	return limit if wrapped.y <= PLAQUE_SIZE.y - 4 and wrapped.x <= _name_room(limit) else single


func _mapped() -> bool:
	return entry != null and not entry.mapped_uses.is_empty()


func _text_colour() -> Color:
	if chosen or is_hovered() or has_focus():
		return UiPalette.LIGHT_TEXT
	if entry.status == MartialChart.Status.SEALED:
		return Color("815d39")
	return UiPalette.LACQUER if _mapped() else UiPalette.INK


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


# --- 谱: an ink slip --------------------------------------------------------------------------

func _draw_plaque(hot: bool) -> void:
	var box := Rect2(Vector2.ZERO, size).grow(-1)
	var learned: bool = entry.status == MartialChart.Status.LEARNED
	if hot:
		Brush.stroke(get_canvas_item(), box.grow_individual(2, 0, 5, 0), UiPalette.STROKE_INK, 1.0, Brush.seed_of(entry.key), 12.0)
	elif not learned:
		_dashed_rect(box.grow(-2), Color("ae8959"))
	else:
		draw_rect(box, Color("c661382a") if _mapped() else Color("dab97c55"))
		draw_rect(Rect2(1, 6, 3, size.y - 12), UiPalette.LACQUER if _mapped() else Color("a6834d"))
		draw_line(Vector2(1, size.y - 1), Vector2(size.x - 1, size.y - 1), Color("aa845666"))
	if flash > 0.0:
		draw_rect(box, Color(UiPalette.LANTERN, flash * 0.55))
	var font: Font = _font()
	var font_size: int = _font_size()
	var baseline: float = (size.y + font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
	var level_text: String = _number()
	var level_width: float = font.get_string_size(level_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_glyph_mark(Vector2(14, size.y / 2), hot)
	var left: float = 26.0 + _slip_margin() - SLIP_MARGIN
	if _wrapped_height > 0:
		var y: float = (size.y - _wrapped_height) / 2.0 + font.get_ascent(WRAPPED_SIZE) - 1
		draw_multiline_string(font, Vector2(left, y), _name_text(), HORIZONTAL_ALIGNMENT_LEFT, _name_room(size.x), WRAPPED_SIZE, 2, _text_colour())
	else:
		draw_string(font, Vector2(left, baseline), _name_text(), HORIZONTAL_ALIGNMENT_LEFT, size.x - _slip_margin() - level_width, font_size, _text_colour())
	if not level_text.is_empty():
		draw_string(font, Vector2(size.x - 8 - level_width, baseline), level_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _text_colour())


## The little mark at a board's left: what the entry is.
func _glyph_mark(at: Vector2, hot: bool) -> void:
	if not _picture.is_empty():
		_draw_tile(at, hot)
		return
	var colour: Color = _text_colour()
	match entry.kind:
		MartialChart.Kind.BASIC:
			draw_rect(Rect2(at - Vector2(4, 4), Vector2(8, 8)), colour)
		MartialChart.Kind.SPECIAL:
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -6), at + Vector2(6, 0), at + Vector2(0, 6), at + Vector2(-6, 0)]), colour)
		MartialChart.Kind.CAP:
			draw_arc(at, 5, 0, TAU, 12, colour, 2.0)
			draw_rect(Rect2(at - Vector2(1, 1), Vector2(3, 3)), colour)
		_:
			draw_circle(at, 4, colour)
	if hot and entry.status == MartialChart.Status.LEARNED:
		var halo: Color = UiPalette.LANTERN
		halo.a = 0.25 + 0.15 * sin(clock * 4.0)
		draw_circle(at, 9, halo)


## The fight's small tile with its middle at `at`: gold on a dark ground, a 运功's ink on paper with
## a green rim; one not theirs yet dim, one that tells nothing a dark one with 「？」.
func _draw_tile(at: Vector2, hot: bool) -> void:
	var exert: bool = entry.kind == MartialChart.Kind.EXERT
	var tag: StringName = BattleHudPaint.EXERT if exert else BattleHudPaint.PERFORM
	var pictures: BattlePictures = BattlePictures.shared()
	var per: float = get_viewport().get_final_transform().x.length()
	var sealed: bool = entry.status == MartialChart.Status.SEALED
	var window: float = BattlePictures.crisp(28, TILE_MOST, per)
	var body := Rect2((at - Vector2(window, window) * 0.5).round(), Vector2(window, window))
	var edge: Color = BattleHudPaint.bright(&"" if sealed else tag)
	if hot and not sealed:
		var halo: Color = UiPalette.LANTERN
		halo.a = 0.35 + 0.2 * sin(clock * 4.0)
		draw_rect(body.grow(4.0), halo)
	draw_rect(body.grow(2.0), BattleHudPaint.BLACK)
	draw_rect(body.grow(1.0), edge)
	draw_rect(body, BattleHudPaint.PAPER if exert and not sealed else BattleHudPaint.deep(&"" if sealed else tag).lerp(BattleHudPaint.BLACK, 0.45))
	var inks := BattlePictures.Inks.new(BattleHudPaint.GOLD_PALE, Color(BattleHudPaint.GOLD, 0.75), BattleHudPaint.LIGHT, edge)
	if sealed:
		inks = BattlePictures.Inks.new(edge, edge, edge, edge)
	elif exert:
		inks = BattlePictures.Inks.new(BattleHudPaint.INK, BattleHudPaint.THIN, BattleHudPaint.LIGHT)
	var art: Texture2D = pictures.texture(_picture, inks)
	if art != null:
		var side: float = BattlePictures.crisp(pictures.side(_picture), window, per)
		draw_texture_rect(art, Rect2(body.position + (body.size - Vector2(side, side)) * 0.5, Vector2(side, side)), false)
	if entry.status == MartialChart.Status.OPEN:
		draw_rect(body, Color(0.04, 0.03, 0.03, 0.4))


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
	if not _picture.is_empty():
		_draw_leaf(centre, hot)
		return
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


## A 绝招 or 运功 of the skill unfolded (经脉, 梅枝): its tile, its name beside it.
func _draw_leaf(centre: Vector2, hot: bool) -> void:
	_side_label(centre, hot)
	_draw_tile(centre, hot)
	if flash > 0.0:
		draw_rect(Rect2(centre, Vector2.ZERO).grow(GLYPH_RADIUS + 14 * (1.0 - flash)), Color(UiPalette.LANTERN, flash * 0.8), false, 3.0)


func _side_label(centre: Vector2, hot: bool) -> void:
	var font: Font = _font()
	var font_size: int = _font_size()
	var text_value: String = _label()
	var width: float = font.get_string_size(text_value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline: float = centre.y + (font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
	var x: float = centre.x - GLYPH_RADIUS - LABEL_GAP + 8 - width if flip else centre.x + GLYPH_RADIUS + LABEL_GAP - 8
	# Mask the branch or meridian behind each name, including an unselected one.
	var paper := Color("f7e8c4e6")
	if hot:
		Brush.stroke(get_canvas_item(), Rect2(x - 9, centre.y - 13, width + 22, 26), UiPalette.STROKE_INK, 1.0, Brush.seed_of(entry.key), 12.0, false, Vector2(9, 9 + width))
	else:
		draw_rect(Rect2(Vector2(x - 3, centre.y - 12), Vector2(width + 6, 24)), paper)
	draw_string(font, Vector2(x, baseline), text_value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _text_colour())


# --- 梅枝: a blossom ---------------------------------------------------------------------------

const PETAL := Color("f2c6c9")
const PETAL_DEEP := Color("d9727f")
const PETAL_EDGE := Color("8a3343")
const BUD := Color("9c4a52")
const STAMEN := Color("f5d76e")


func _draw_blossom(hot: bool) -> void:
	var centre: Vector2 = glyph_center()
	if not _picture.is_empty():
		_draw_leaf(centre, hot)
		return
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
