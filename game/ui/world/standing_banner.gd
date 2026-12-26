class_name StandingBanner
extends Control

## One house's banner on the 声望 page's beam (DECISIONS「声望页」): a cloth in the house's colour
## hanging from a rod, its crest in a disc at the top and its name down the cloth. The cloth's
## end says the layer: a 门派's is a swallowtail, 交情's a fringe, a 秘密's a dark point. The
## chosen one hangs lower and is lit; the player's own house carries a red tassel.
## A stop for keys, pad and mouse: coming onto it (or a click) chooses the house.

signal picked(house: FactionDefinition)

const Ink := preload("res://ui/common/new_game_ink.gd")
const STITCH_SECONDS: float = 0.88
## The cloth starts this far under the control's top (cords and rod above it).
const ROD: float = 10.0
const TAIL: float = 22.0
## The chosen banner's cloth is this much longer.
const LIT_DROP: float = 18.0
## What a control needs under its cloth for the chosen one's drop.
const FOOT: float = 26.0
const NAME_GAP: float = 3.0
## The crest's disc: its radius as a share of the cloth's width, and from the cloth's top to the
## disc's foot in radii (a margin above it, then the disc).
const DISC_SHARE: float = 0.36
const DISC_SPAN: float = 2.39
## A name in letters takes this many lines down the cloth at most.
const NAME_LINES: int = 3

var house: FactionDefinition
var member: bool = false
var lit: bool = false:
	set(value):
		lit = value
		queue_redraw()
## The cloth's length while not chosen.
var high: float = 200.0:
	set(value):
		high = value
		queue_redraw()
## How much of the cloth has come down (the opening), 0–1.
var unrolled: float = 1.0:
	set(value):
		unrolled = value
		queue_redraw()
## The cloth's lean about its rod, radians.
var swing: float = 0.0:
	set(value):
		swing = value
		queue_redraw()
## A changed house: the two gold threads running down the hems, 0 waiting, 1 gone.
var stitch: float = 1.0
var _cloth := Color.WHITE
var _hovered: bool = false


func _init(of: FactionDefinition = null, own: bool = false) -> void:
	house = of
	member = own
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if house != null:
		name = "Banner_%s" % house.faction_id
		_cloth = Color.html(house.banner)
	focus_entered.connect(func() -> void:
		picked.emit(house)
		queue_redraw())
	focus_exited.connect(queue_redraw)
	mouse_entered.connect(func() -> void:
		_hovered = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hovered = false
		queue_redraw())


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		grab_focus()
		accept_event()


## Whether `text` is written in square characters alone (Han, kana, hangul): such a name stands
## one character under the other.
static func squares(text: String) -> bool:
	for index: int in text.length():
		if text.unicode_at(index) < RankSeal.SQUARE_SCRIPTS:
			return false
	return not text.is_empty()


## The crest as the shown language writes it.
func crest() -> String:
	return "" if house == null else KoreanText.without_joiners(tr(house.crest, "crest"))


## The house's name as the cloth carries it. A control's translation comes with Korean's word
## joiners (KoreanText): the cloth sets each character itself, so they come out again.
func shown_name() -> String:
	return "" if house == null else KoreanText.without_joiners(tr(house.name))


## Whether the whole name stands on the cloth (else the paper and the hint carry it).
func name_fits() -> bool:
	var text: String = shown_name()
	return _name_room(text) >= 0.0 if squares(text) else not name_lines().is_empty()


## A name in letters as it runs down the cloth on its side: as few lines as carry it whole, each
## no longer than the cloth at rest has room for (none: it does not fit).
func name_lines() -> PackedStringArray:
	var font: Font = get_theme_default_font()
	var px: int = _name_size()
	var room: float = _name_to(high) - _name_from()
	var words: PackedStringArray = shown_name().split(" ", false)
	var most: int = clampi(int((size.x - 16.0 + NAME_GAP) / (px + NAME_GAP)), 0, NAME_LINES)
	for count: int in range(1, mini(most, words.size()) + 1):
		var lines: PackedStringArray = _split(words, count, font, px)
		if _longest(lines, font, px) <= room:
			return lines
	return PackedStringArray()


## `words` in `count` lines, the longest of them as short as it can be.
static func _split(words: PackedStringArray, count: int, font: Font, px: int) -> PackedStringArray:
	if count <= 1 or words.size() <= 1:
		return PackedStringArray([" ".join(words)])
	var best := PackedStringArray()
	var least: float = INF
	for cut: int in range(1, words.size() - count + 2):
		var lines := PackedStringArray([" ".join(words.slice(0, cut))])
		lines.append_array(_split(words.slice(cut), count - 1, font, px))
		var longest: float = _longest(lines, font, px)
		if longest < least:
			least = longest
			best = lines
	return best


static func _longest(lines: PackedStringArray, font: Font, px: int) -> float:
	var longest: float = 0.0
	for line: String in lines:
		longest = maxf(longest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	return longest


## The cloth's end, by the house's layer, from its top corners round: the points of its outline.
func outline(length: float) -> PackedVector2Array:
	var half: float = size.x * 0.5
	var tail: float = minf(TAIL, length * 0.2)
	var points := PackedVector2Array([Vector2(-half, ROD), Vector2(half, ROD)])
	match house.layer:
		FactionDefinition.LAYER_SECT:
			points.append_array([Vector2(half, ROD + length), Vector2(0.0, ROD + length - tail), Vector2(-half, ROD + length)])
		FactionDefinition.LAYER_TIE:
			points.append_array([Vector2(half, ROD + length - 6.0), Vector2(-half, ROD + length - 6.0)])
		_:
			points.append_array([Vector2(half, ROD + length - tail), Vector2(0.0, ROD + length), Vector2(-half, ROD + length - tail)])
	return points


func _secret() -> bool:
	return house.layer == FactionDefinition.LAYER_SECRET


func _disc() -> Vector2:
	return Vector2(0.0, ROD + 6.0 + _radius() * (DISC_SPAN - 1.0))


## A wide cloth that is short (few houses in a low window) carries a smaller disc: the crest
## stands on every banner, whatever else it has room for.
func _radius() -> float:
	return minf(size.x * DISC_SHARE, (high - minf(TAIL, high * 0.2) - 8.0) / DISC_SPAN)


## Whether the cloth at rest carries its crest (tests).
func crest_shown() -> bool:
	return _radius() >= 8.0 and _disc().y + _radius() < ROD + high - minf(TAIL, high * 0.2)


func _name_size() -> int:
	return GameTheme.text_size(20)


## Where the name starts under the crest, and where a cloth `length` long ends it.
func _name_from() -> float:
	return _disc().y + _radius() + 12.0


func _name_to(length: float) -> float:
	return ROD + length - minf(TAIL, length * 0.2) - 4.0


## The room left under a name in square characters on a cloth at rest (negative: it does not fit).
func _name_room(text: String) -> float:
	return _name_to(high) - _name_from() - (_name_size() + NAME_GAP) * text.length()


## Flutter twice as the thread runs down. Limit the travel at the foot of a long
## banner to the gap to its neighbour. Only the drawing moves, never its target.
func flutter(seconds: float) -> float:
	stitch = minf(1.0, stitch + seconds / STITCH_SECONDS)
	var reach: float = minf(0.09, 9.0 / (ROD + high + LIT_DROP))
	return sin(stitch * TAU * 2.0) * (1.0 - stitch) * reach


func _embroidery(half: float, hem: float) -> void:
	var strength: float = smoothstep(0.0, 0.12, stitch) * (1.0 - smoothstep(0.58, 1.0, stitch))
	var gold := Color(UiPalette.LANTERN, strength)
	var from_y: float = ROD + 5.0
	var to_y: float = lerpf(from_y, hem - 3.0, ease(minf(stitch / 0.62, 1.0), 0.68))
	for x: float in [-half + 3.0, half - 3.0]:
		var point := Vector2(x, to_y)
		draw_line(Vector2(x, from_y), point, gold, 2.0)
		Ink.diamond(self, point, 3.5, Color(UiPalette.BUTTON_LIT, strength))
	draw_arc(_disc(), _radius() + 2.0, 0.0, TAU, 40, gold, 2.5, true)


func _draw() -> void:
	if house == null or size.x < 8.0:
		return
	var wide: float = size.x
	var half: float = wide * 0.5
	var full: float = high + (LIT_DROP if lit else 0.0)
	var length: float = maxf(14.0, full * unrolled)
	var tail: float = minf(TAIL, length * 0.2)
	var hang := Transform2D(swing, Vector2(half, 0.0))
	draw_set_transform_matrix(hang)
	# Cords and rod.
	for x: float in [-half + 8.0, half - 8.0]:
		draw_line(Vector2(x, -6.0), Vector2(x, 6.0), UiPalette.PAPER_SIDE, 2.0)
	draw_rect(Rect2(-half - 4.0, 4.0, wide + 8.0, 6.0), UiPalette.WOOD_SIDE)
	draw_rect(Rect2(-half - 4.0, 4.0, wide + 8.0, 2.0), UiPalette.PLANK)
	# The cloth.
	var body: Color = _cloth if lit else (_cloth.darkened(0.1) if _hovered else _cloth.darkened(0.22))
	var cloth: PackedVector2Array = outline(length)
	draw_colored_polygon(cloth, body)
	draw_rect(Rect2(-half, ROD, 5.0, length - tail), body.darkened(0.25))
	draw_rect(Rect2(half - 5.0, ROD, 5.0, length - tail), body.darkened(0.25))
	draw_rect(Rect2(-half, ROD, wide, 6.0), body.lightened(0.18))
	if house.layer == FactionDefinition.LAYER_TIE:
		var x: float = -half + 3.0
		while x < half:
			draw_line(Vector2(x, ROD + length - 6.0), Vector2(x, ROD + length + 4.0), UiPalette.GOLD, 2.0)
			x += 6.0
	var edge: PackedVector2Array = cloth.duplicate()
	edge.append(cloth[0])
	var focused: bool = has_focus()
	draw_polyline(edge, UiPalette.FOCUS if focused else (UiPalette.GOLD if lit else UiPalette.OUTLINE), 2.0 if (lit or focused) else 1.0)
	# The crest in its disc.
	var disc: Vector2 = _disc()
	var radius: float = _radius()
	if disc.y + radius < ROD + length - tail:
		draw_circle(disc, radius + 2.0, body.darkened(0.4))
		draw_circle(disc, radius, UiPalette.CREST_NIGHT if _secret() else UiPalette.BONE)
		var word: String = crest()
		var brush: Font = GameTheme.brush_font()
		var px: int = GameTheme.brush_size(int(radius * (1.35 if word.length() <= 1 else 0.9)))
		var room: Vector2 = brush.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
		draw_string(brush, Vector2(disc.x - room.x * 0.5, disc.y - (brush.get_ascent(px) + brush.get_descent(px)) * 0.5 + brush.get_ascent(px)), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiPalette.GOLD if _secret() else _cloth.darkened(0.25))
		if stitch > 0.0 and stitch < 1.0:
			_embroidery(half, ROD + length - tail)
	# The name down the cloth: square characters one under the other, letters on their side.
	var text: String = shown_name()
	var font: Font = get_theme_default_font()
	var name_px: int = _name_size()
	var ink := Color(UiPalette.BONE, 1.0 if lit else 0.78)
	var y: float = _name_from()
	var to: float = _name_to(length)
	if squares(text):
		if _name_room(text) >= 0.0:
			for index: int in text.length():
				if y + name_px > to:
					break
				var glyph: String = text[index]
				var room: Vector2 = font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, name_px)
				draw_string(font, Vector2(-room.x * 0.5, y + (name_px - font.get_ascent(name_px) - font.get_descent(name_px)) * 0.5 + font.get_ascent(name_px)), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, name_px, ink)
				y += name_px + NAME_GAP
	else:
		var lines: PackedStringArray = name_lines()
		if not lines.is_empty() and y + _longest(lines, font, name_px) <= to:
			# Turned a quarter: the first line is the rightmost.
			var step: float = name_px + NAME_GAP
			var across: float = (lines.size() - 1) * step * 0.5
			for line: String in lines:
				draw_set_transform_matrix(hang * Transform2D(PI * 0.5, Vector2(across - (font.get_ascent(name_px) - font.get_descent(name_px)) * 0.5, y)))
				draw_string(font, Vector2.ZERO, line, HORIZONTAL_ALIGNMENT_LEFT, -1, name_px, ink)
				across -= step
			draw_set_transform_matrix(hang)
	if member and unrolled >= 1.0:
		# The player's own house: a red tassel at the rod.
		draw_line(Vector2(half + 4.0, 8.0), Vector2(half + 4.0, 34.0), UiPalette.LACQUER, 3.0)
		draw_circle(Vector2(half + 4.0, 36.0), 4.0, UiPalette.LACQUER)
	draw_set_transform_matrix(Transform2D.IDENTITY)
