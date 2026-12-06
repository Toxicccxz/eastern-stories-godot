class_name SystemPaper
extends Control

## The paper at the right of the 系统 page (DECISIONS「系统页」): the journey being played — the
## player's face, their name in the brush hand, where they stand, how long they have played,
## what comes next — and under a rule a slip for each save slot: the miniature of the place it
## was made in (the 沙盘's), the slot's name, whose save it is and where, how long played and how
## long ago (as many of those lines as its height holds). A slip of the journey being played
## carries a red edge and the 本程 seal; another character's is a shade darker. With 存档 or
## 读档 under the hand the slips that row can use light up.
##
## Drawn here, read by nobody's hand (the slot list still does the saving and loading); the
## accessors say what is drawn and where.

enum Lit { NONE, SAVE, LOAD }
## How many lines a slip holds, by its height.
enum Tier { FOUR, THREE, TWO, ONE }

const PAD: float = 18.0
const GAP: float = 10.0
const SLIP_MAX: float = 170.0
## Slips narrower than this side by side lie one under the other instead (1280×720).
const SLIP_PAIR_FROM: float = 300.0
## The least a slip is high (one line), and the least room between two.
const SLIP_LEAST: float = 26.0
const BETWEEN_LEAST: float = 2.0
## The journey's block from its fullest to its barest: [所在's lines, 眼下's lines (-1: as many
## as the face beside it leaves; 0: the row is left out), whether the 存档栏 heading stands].
## The first that leaves every slip its least height is the one drawn (a low window, six slips).
const SHAPES: Array[Array] = [[2, -1, true], [1, 1, true], [1, 0, true], [1, 0, false]]
const FACE_SHARE: float = 0.36
const FACE_MIN: float = 64.0
const FACE_MAX: float = 192.0
const NAME_SIZE: int = 44
const NAME_SIZE_LOW: int = 28
## A paper lower than this is a small window's: the smaller name.
const LOW: float = 430.0
const DEAL_EACH: float = 0.07
const DEAL_SECONDS: float = 0.3

var _overview: ApplicationPauseOverview
var _face: Texture2D
var _pictures: Dictionary[StringName, Texture2D] = {}
var _lit: Lit = Lit.NONE
## Seconds since the slips began to be dealt; INF: they lie there.
var _deal: float = INF
var _fitted: Dictionary[String, String] = {}
## The SHAPES row in use; -1: not yet found for this size and these words.
var _shape: int = -1


func _init() -> void:
	name = "Paper"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED or what == NOTIFICATION_THEME_CHANGED:
		_fitted.clear()
		_shape = -1
		queue_redraw()
	elif what == NOTIFICATION_RESIZED:
		_shape = -1


func fill(overview: ApplicationPauseOverview) -> void:
	_overview = overview
	_fitted.clear()
	_shape = -1
	# The new pictures are found before the old ones are let go: a refill keeps what it shows.
	var pictures: Dictionary[StringName, Texture2D] = {}
	_face = null
	if overview != null:
		_face = PersonPortraits.bust(PersonPortraits.player_id(String(overview.gender)))
		for row: GameSaveSlotSummary in overview.rows():
			if row.state == GameSaveSlotSummary.State.READY:
				pictures[row.slot_id] = picture_of(row.zone_id)
	_pictures = pictures
	queue_redraw()


func overview() -> ApplicationPauseOverview:
	return _overview


## The slips 存档 or 读档 can use light up while that row is under the hand.
func light(which: Lit) -> void:
	if _lit == which:
		return
	_lit = which
	queue_redraw()


func lit() -> Lit:
	return _lit


## The slips' dealing, `seconds` in; INF once they lie there.
func deal(seconds: float) -> void:
	if _deal == seconds:
		return
	_deal = seconds
	queue_redraw()


## The 沙盘's miniature of the place `zone_id` belongs to; null when the bake has none.
static func picture_of(zone_id: StringName) -> Texture2D:
	var catalog: ContentCatalog = GameContent.catalog()
	var zone: ZoneDefinition = null if catalog == null else catalog.zone(zone_id)
	if zone == null:
		return null
	var home: StringName = catalog.atlas().home_of(catalog, zone.map_id)
	var file: String = "%s%s.png" % [AtlasPictures.DIRECTORY, home if home != &"" else zone.map_id]
	return load(file) as Texture2D if ResourceLoader.exists(file) else null


# --- where things stand ---


func low() -> bool:
	return size.y < LOW


func _font() -> Font:
	return get_theme_default_font()


func _px() -> int:
	return GameTheme.BODY_SIZE


func _line() -> float:
	return float(_px()) + 6.0


func _scale() -> float:
	return maxf(get_viewport().get_final_transform().get_scale().x, 0.001) if is_inside_tree() else 1.0


## The face: the bust at a whole multiple of its own pixels (in a window so small that one
## multiple is more than its room, the room).
func face_rect() -> Rect2:
	var room: float = clampf(size.y * FACE_SHARE, FACE_MIN, FACE_MAX)
	var scale_now: float = _scale()
	var side: float = minf(PersonPortraits.fitted(PersonPortraits.BUST_SIZE, Vector2(room, room) * scale_now, scale_now).x, room)
	return Rect2(PAD, PAD, side, side)


func _name_px() -> int:
	return GameTheme.brush_size(NAME_SIZE_LOW if low() else NAME_SIZE)


## The journey's three rows: [label, text] each.
func journey_rows() -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	if _overview == null:
		return rows
	# TRANSLATORS: the 系统 page, a short label before where the player stands ("Place").
	rows.append(PackedStringArray([tr("所在"), _overview.place()]))
	# TRANSLATORS: the 系统 page, a short label before the time played ("Played").
	rows.append(PackedStringArray([tr("时长"), _overview.played()]))
	# TRANSLATORS: the 系统 page, a short label before the objective now ("Next").
	rows.append(PackedStringArray([tr("眼下"), _overview.next()]))
	return rows


## Where the journey's words start, and how wide their room is.
func _words() -> Rect2:
	var face: Rect2 = face_rect()
	var left: float = face.end.x + 18.0
	return Rect2(left, PAD - 4.0, maxf(size.x - left - PAD, 40.0), 0.0)


func _label_wide() -> float:
	var wide: float = 0.0
	for row: PackedStringArray in journey_rows():
		wide = maxf(wide, _font().get_string_size(row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, _px()).x)
	return wide + 12.0


## The journey's block as drawn: a row of SHAPES.
func shape() -> Array:
	if _shape < 0:
		_shape = SHAPES.size() - 1
		var down: int = ceili(slip_count() / float(across()))
		var least: float = down * SLIP_LEAST + maxi(down - 1, 0) * BETWEEN_LEAST
		for index: int in SHAPES.size():
			if size.y - PAD - _slips_top_of(SHAPES[index]) >= least:
				_shape = index
				break
	return SHAPES[_shape]


## Whether the 眼下 row is drawn (a low paper leaves it to the 任务 page).
func next_shown() -> bool:
	return int(shape()[1]) != 0


func heading_shown() -> bool:
	return bool(shape()[2])


## How many lines the journey's row `index` takes from `y` down in `as_shape`; 0: left out.
func _row_lines(index: int, y: float, as_shape: Array) -> int:
	match index:
		0:
			return int(as_shape[0])
		1:
			return 1
	var lines: int = int(as_shape[1])
	if lines >= 0:
		return lines
	return maxi(2, int((face_rect().end.y - y) / _font().get_height(_px())))


func _rule_of(as_shape: Array) -> float:
	var words: Rect2 = _words()
	var y: float = words.position.y + float(_name_px()) + 12.0
	var label: float = _label_wide()
	var rows: Array[PackedStringArray] = journey_rows()
	for index: int in rows.size():
		var lines: int = _row_lines(index, y, as_shape)
		if lines > 0:
			y += _high(_fit(rows[index][1], words.size.x - label, lines), words.size.x - label) + 6.0
	return maxf(face_rect().end.y, y) + 10.0


func _slips_top_of(as_shape: Array) -> float:
	return _rule_of(as_shape) + (14.0 + float(_px()) if bool(as_shape[2]) else 8.0)


## The rule under the journey: its height on the paper.
func rule_y() -> float:
	return _rule_of(shape())


func _slips_top() -> float:
	return _slips_top_of(shape())


func slip_count() -> int:
	return 0 if _overview == null else _overview.rows().size()


## How many slips lie side by side: two where each keeps the width its lines need.
func across() -> int:
	return 2 if (size.x - PAD * 2.0 - GAP) / 2.0 >= SLIP_PAIR_FROM else 1


## The slips fill the room under the rule, as high as it allows.
func slip_rect(index: int) -> Rect2:
	var count: int = slip_count()
	if index < 0 or index >= count:
		return Rect2()
	var columns: int = across()
	var down: int = ceili(count / float(columns))
	var top: float = _slips_top()
	var room: float = size.y - PAD - top
	var between: float = GAP if columns == 2 else GAP * 0.5
	if room < down * SLIP_LEAST + between * (down - 1):
		between = BETWEEN_LEAST
	var wide: float = (size.x - PAD * 2.0 - GAP * (columns - 1)) / columns
	var high: float = clampf((room - between * (down - 1)) / down, SLIP_LEAST, SLIP_MAX)
	@warning_ignore("integer_division")
	return Rect2(PAD + (index % columns) * (wide + GAP), top + (index / columns) * (high + between), wide, high)


func tier() -> Tier:
	var high: float = slip_rect(0).size.y
	if high >= _line() * 4.0 + 12.0:
		return Tier.FOUR
	if high >= _line() * 3.0 + 12.0:
		return Tier.THREE
	if high >= _line() * 2.0 + 10.0:
		return Tier.TWO
	return Tier.ONE


func slip_row(index: int) -> GameSaveSlotSummary:
	return null if index < 0 or index >= slip_count() else _overview.rows()[index]


## Whether the slip carries the mark of the journey being played.
func slip_mine(index: int) -> bool:
	return _overview != null and _overview.mine(slip_row(index))


## Whether the slip is lit now: the row under the hand can use it.
func slip_lit(index: int) -> bool:
	var row: GameSaveSlotSummary = slip_row(index)
	if row == null:
		return false
	match _lit:
		Lit.SAVE:
			return ApplicationPauseOverview.saves_to(row)
		Lit.LOAD:
			return ApplicationPauseOverview.loads_from(row)
	return false


## The slip's lines, top to bottom (as many as its height holds; a slot without a save, one).
func slip_lines(index: int) -> PackedStringArray:
	var row: GameSaveSlotSummary = slip_row(index)
	var lines := PackedStringArray()
	if row == null:
		return lines
	lines.append(_overview.slip_title(row))
	if row.state != GameSaveSlotSummary.State.READY:
		return lines
	var who: String = _overview.slip_who(row)
	var when: String = _overview.when(row)
	match tier():
		Tier.FOUR:
			lines.append(who)
			lines.append(_overview.slip_place(row))
			lines.append(_joined([ApplicationSlotText.played(row.played_seconds), when]))
		Tier.THREE:
			lines.append(_joined([who, _overview.slip_place(row)]))
			lines.append(_joined([ApplicationSlotText.played(row.played_seconds), when]))
		_:
			# One under the other they are wide: the place too, last (the first to be cut).
			var parts: Array[String] = [who, when]
			if across() == 1:
				parts.append(_overview.slip_place(row))
			lines.append(_joined(parts))
	return lines


static func _joined(parts: Array[String]) -> String:
	var kept: Array[String] = []
	for part: String in parts:
		if not part.is_empty():
			kept.append(part)
	return " · ".join(kept)


## What the paper says, line by line (tests).
func shown_text() -> String:
	var lines: Array[String] = []
	if _overview == null:
		return ""
	lines.append(_overview.who())
	var rows: Array[PackedStringArray] = journey_rows()
	for index: int in rows.size():
		if index < 2 or next_shown():
			lines.append("%s %s" % [rows[index][0], rows[index][1]])
	for index: int in slip_count():
		lines.append(" | ".join(slip_lines(index)) + ("  [%s]" % seal_text() if slip_mine(index) else ""))
	return "\n".join(lines)


func heading_text() -> String:
	# TRANSLATORS: the 系统 page, the heading over the save slots' slips: a noun ("Saves", "Save slots"), not the 存档 button's verb.
	return tr("存档栏")


func seal_text() -> String:
	# TRANSLATORS: the 系统 page: a small seal on a save slip of the character being played now ("this journey"); as short as can be, one short word.
	return tr("本程")


# --- text that fits ---


## `text` cut to `lines` lines of `wide`, an ellipsis where it was cut.
func _fit(text: String, wide: float, lines: int) -> String:
	var px: int = _px()
	var key: String = "%s|%d|%d" % [text, int(wide), lines]
	if _fitted.has(key):
		return _fitted[key]
	var font: Font = _font()
	var room: float = lines * font.get_height(px) + (lines - 1) * 3.0 + 1.0
	var result: String = text
	if font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wide, px).y > room:
		var keep: int = text.length() - 1
		while keep > 1 and font.get_multiline_string_size(text.substr(0, keep) + "…", HORIZONTAL_ALIGNMENT_LEFT, wide, px).y > room:
			keep -= 1
		result = text.substr(0, keep) + "…"
	_fitted[key] = result
	return result


func _high(text: String, wide: float) -> float:
	return _font().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wide, _px()).y


func _text(at: Vector2, text: String, colour: Color, px: int = 0, font: Font = null) -> float:
	var face: Font = _font() if font == null else font
	var size_px: int = _px() if px == 0 else px
	draw_string(face, at + Vector2(0.0, face.get_ascent(size_px)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, colour)
	return face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x


func _wrapped(at: Vector2, wide: float, text: String, colour: Color, lines: int) -> float:
	var fitted: String = _fit(text, wide, lines)
	var font: Font = _font()
	draw_multiline_string(font, at + Vector2(0.0, font.get_ascent(_px())), fitted, HORIZONTAL_ALIGNMENT_LEFT, wide, _px(), lines, colour)
	return _high(fitted, wide)


func _centred(rect: Rect2, text: String, colour: Color) -> void:
	var font: Font = _font()
	var px: int = _px()
	var fitted: String = _fit(text, rect.size.x - 8.0, 1)
	var room: Vector2 = font.get_string_size(fitted, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	draw_string(font, Vector2(rect.position.x + (rect.size.x - room.x) * 0.5, rect.position.y + (rect.size.y - font.get_ascent(px) - font.get_descent(px)) * 0.5 + font.get_ascent(px)).round(), fitted, HORIZONTAL_ALIGNMENT_LEFT, -1, px, colour)


# --- drawing ---


func _draw() -> void:
	draw_style_box(get_theme_stylebox("panel", &"PaperPanel"), Rect2(Vector2.ZERO, size))
	if _overview == null or size.x < 160.0:
		return
	var soft: Color = UiPalette.WOOD_SIDE
	var face: Rect2 = face_rect()
	draw_rect(face.grow(3.0), UiPalette.OUTLINE)
	draw_rect(face, UiPalette.WOOD_SIDE)
	if _face != null:
		draw_texture_rect(_face, face, false)
	var words: Rect2 = _words()
	var y: float = words.position.y
	_text(Vector2(words.position.x, y), _fit_name(_overview.who(), words.size.x), UiPalette.INK, _name_px(), GameTheme.brush_font())
	y += float(_name_px()) + 12.0
	var label: float = _label_wide()
	var rows: Array[PackedStringArray] = journey_rows()
	for index: int in rows.size():
		var lines: int = _row_lines(index, y, shape())
		if lines == 0:
			continue
		_text(Vector2(words.position.x, y), rows[index][0], UiPalette.LACQUER)
		y += _wrapped(Vector2(words.position.x + label, y), words.size.x - label, rows[index][1], UiPalette.INK, lines) + 6.0
	var rule: float = rule_y()
	draw_rect(Rect2(PAD, rule, size.x - PAD * 2.0, 1.0), Color(soft, 0.5))
	if heading_shown():
		_text(Vector2(PAD, rule + 8.0), heading_text(), UiPalette.LACQUER)
	for index: int in slip_count():
		_draw_slip(index, soft)


## The name, shortened to its room (a name is a player's own: it may be long).
func _fit_name(text: String, wide: float) -> String:
	var font: Font = GameTheme.brush_font()
	var px: int = _name_px()
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= wide:
		return text
	var keep: int = text.length() - 1
	while keep > 1 and font.get_string_size(text.substr(0, keep) + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide:
		keep -= 1
	return text.substr(0, keep) + "…"


func _draw_slip(index: int, soft: Color) -> void:
	var row: GameSaveSlotSummary = slip_row(index)
	var at: Rect2 = slip_rect(index)
	var came: float = 1.0 if is_inf(_deal) else ease(clampf((_deal - index * DEAL_EACH) / DEAL_SECONDS, 0.0, 1.0), 0.3)
	if came <= 0.0:
		return
	at.position.y += (1.0 - came) * 14.0
	var mine: bool = slip_mine(index)
	var is_lit: bool = slip_lit(index)
	var ready: bool = row.state == GameSaveSlotSummary.State.READY
	var sheet: Color = UiPalette.PAPER.lightened(0.25) if is_lit else (UiPalette.PAPER.darkened(0.04) if mine or not ready else UiPalette.PAPER.darkened(0.12))
	draw_rect(at, Color(sheet, came))
	draw_rect(at, Color(UiPalette.GOLD if is_lit else soft, (1.0 if is_lit else 0.5) * came), false, 2.0 if is_lit else 1.0)
	var lines: PackedStringArray = slip_lines(index)
	if not ready:
		_centred(at, lines[0], Color(soft, 0.8 * came))
		return
	if mine:
		draw_rect(Rect2(at.position, Vector2(3.0, at.size.y)), Color(UiPalette.LACQUER, came))
	var level: Tier = tier()
	var inset: float = _inset(at)
	var thumb := Rect2(at.position + Vector2(inset + (2.0 if mine else 0.0), inset), Vector2(0.0, at.size.y - inset * 2.0))
	thumb.size.x = minf(thumb.size.y * 1.5, at.size.x * 0.36)
	_draw_picture(thumb, _pictures.get(row.slot_id), came)
	var x: float = thumb.end.x + 10.0
	var right: float = at.end.x - 6.0
	var ink := Color(UiPalette.INK if mine else UiPalette.INK.lerp(soft, 0.5), came)
	if level == Tier.ONE:
		var y: float = at.position.y + (at.size.y - float(_px())) * 0.5 - 2.0
		if mine and seals_beside_titles():
			_draw_seal(Vector2(right, y - 1.0), came)
			right -= _seal_wide() + 6.0
		x += _text(Vector2(x, y), lines[0], Color(UiPalette.LACQUER, came)) + 10.0
		if right - x > 30.0:
			_text(Vector2(x, y), _fit(lines[1], right - x, 1), ink)
		return
	var top: float = at.position.y + inset - 1.0
	if mine:
		if seals_beside_titles():
			_draw_seal(Vector2(right, top + 1.0), came)
		else:
			_draw_seal(Vector2(thumb.position.x + _seal_wide(), thumb.position.y), came)
	_text(Vector2(x, top), _fit(lines[0], right - x, 1), Color(UiPalette.LACQUER, came))
	for line: int in range(1, lines.size()):
		# The last line (how long played, how long ago) in the softer ink.
		var last: bool = line == lines.size() - 1 and lines.size() > 2
		_text(Vector2(x, top + _line() * line), _fit(lines[line], right - x, 1), Color(soft, came) if last else ink)


## The room round a slip's picture.
func _inset(slip: Rect2) -> float:
	if slip.size.y < _line() + 8.0:
		return 3.0
	return 5.0 if tier() == Tier.ONE else 6.0


func _seal_wide() -> float:
	return _font().get_string_size(seal_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, _px()).x + 8.0


## The room a slip's words have: from the picture's right to the slip's.
func _slip_words(index: int) -> float:
	var at: Rect2 = slip_rect(index)
	var inset: float = _inset(at)
	var thumb: float = minf((at.size.y - inset * 2.0) * 1.5, at.size.x * 0.36)
	return at.size.x - inset - (2.0 if slip_mine(index) else 0.0) - thumb - 10.0 - 6.0


## Whether the 本程 seals stand at the slips' right, on their titles' line (every such title
## fits whole beside its seal); otherwise they lie on the pictures' corners, and slips of one
## line, whose pictures are too small for that, keep the red edge alone. One answer for the
## whole paper, so the seals stand in one column.
func seals_beside_titles() -> bool:
	var font: Font = _font()
	for index: int in slip_count():
		if not slip_mine(index):
			continue
		var title: float = font.get_string_size(_overview.slip_title(slip_row(index)), HORIZONTAL_ALIGNMENT_LEFT, -1, _px()).x
		if title + 8.0 + _seal_wide() > _slip_words(index):
			return false
	return true


## The 本程 seal, its right end at `at`.
func _draw_seal(at: Vector2, alpha: float) -> void:
	var text: String = seal_text()
	var wide: float = _seal_wide()
	var seal := Rect2(at.x - wide, at.y, wide, float(_px()) + 4.0)
	draw_rect(seal, Color(UiPalette.LACQUER, alpha))
	_text(seal.position + Vector2(4.0, 1.0), text, Color(UiPalette.PAPER, alpha))


func _draw_picture(rect: Rect2, texture: Texture2D, alpha: float) -> void:
	draw_rect(rect, Color(UiPalette.WELL, alpha))
	if texture != null and rect.size.x > 2.0 and rect.size.y > 2.0:
		# The middle of the miniature, cut to the frame's shape.
		var from := Vector2(texture.get_size())
		var cut := Vector2(from.x, from.x * rect.size.y / rect.size.x)
		if cut.y > from.y:
			cut = Vector2(from.y * rect.size.x / rect.size.y, from.y)
		draw_texture_rect_region(texture, rect, Rect2((from - cut) * 0.5, cut), Color(1, 1, 1, alpha))
	draw_rect(rect, Color(UiPalette.OUTLINE, alpha), false, 1.0)
