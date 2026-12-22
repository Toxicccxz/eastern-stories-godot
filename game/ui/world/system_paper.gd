class_name SystemPaper
extends Control

const Desk := preload("res://ui/common/desk_art.gd")

## The paper at the right of the 系统 page (DECISIONS「系统页」): the journey being played — the
## player's face, their name in the body type, where they stand, how long they have played,
## what comes next — and under a rule a slip for each save slot: the miniature of the place it
## was made in (the 沙盘's), the slot's name, whose save it is and where, how long played and how
## long ago (as many of those lines as its height holds). A slip of the journey being played
## carries a red edge and the 本程 seal; another character's is a shade darker. With 存档 or
## 读档 under the hand the slips that row can use light up.
##
## The slot list's choice is made on these slips (DECISIONS「存档栏」): choose() puts the list's
## rows in the slips' place — the ones that can be used lit, the one under the hand lifted,
## the others dimmed — and the heading asks where to. The SlotListPanel lays its buttons over
## the slips and tells the paper which one the hand is on; the paper only draws. A save being
## written is a brush going across its slip (write()), a save made a 已存 stamped on it
## (stamp()). `slips_only` is the same paper without a journey: a heading and the slips (the
## title's 读取存档, a pause without the 系统 page).

enum Lit { NONE, SAVE, LOAD }
## What the slips are chosen for.
enum Purpose { SAVE, LOAD }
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
const SHAPES: Array[Array] = [[2, -1, true], [1, 1, true], [1, 0, true], [1, 0, false], [0, 0, true]]
const FACE_SHARE: float = 0.36
const FACE_MIN: float = 64.0
const FACE_MAX: float = 192.0
const NAME_SIZE: int = 32
const NAME_SIZE_LOW: int = 22
## A paper lower than this is a small window's: the smaller name.
const LOW: float = 430.0
const DEAL_EACH: float = 0.07
const DEAL_SECONDS: float = 0.3
## The slip under the hand lifts this far, in this long.
const LIFT: float = 2.0
const LIFT_SECONDS: float = 0.14
## The brush crosses a slip being written in this long, again and again; the stamp lands in
## this long and throws a ring for RING_SECONDS more.
const SWEEP_SECONDS: float = 0.7
const STAMP_SECONDS: float = 0.24
const RING_SECONDS: float = 0.35
const STAMP_SIZE: int = 30
## A sheet of slips alone: its heading's size and the room at its foot (返回 stands there).
const SHEET_HEAD: int = 40
const SHEET_FOOT: float = 48.0

var _overview: ApplicationPauseOverview
var _face: Texture2D
var _pictures: Dictionary[StringName, Texture2D] = {}
var _lit: Lit = Lit.NONE
## Seconds since the slips began to be dealt; INF: they lie there.
var _deal: float = INF
var _fitted: Dictionary[String, String] = {}
## The SHAPES row in use; -1: not yet found for this size and these words.
var _shape: int = -1
## A heading and the slips, no journey (the title's 读取存档); `sheet_title` is the heading.
var slips_only: bool = false:
	set(value):
		slips_only = value
		_shape = -1
		queue_redraw()
var sheet_title: String = "":
	set(value):
		sheet_title = value
		queue_redraw()
## The slot list's rows while a slot is chosen here, each with the heading that replaces its
## slot's name ("" for none), whether it can be picked, and its place's miniature.
var _choice: Array[GameSaveSlotSummary] = []
var _choice_headings: Array[String] = []
var _choice_usable: Array[bool] = []
var _choice_pictures: Array[Texture2D] = []
var _choosing: bool = false
var _purpose: Purpose = Purpose.SAVE
## Where each of those rows lies among the slips: the slots' own order (the list's may be
## another), so a slip stays where it lay when the choice begins.
var _places := PackedInt32Array()
## The slip under the hand (-1: none), how far each slip is lifted, the slip a question is
## asked about.
var _pointed: int = -1
var _lifts := PackedFloat32Array()
var _asked: int = -1
## The slot a save is being written to, and how far across its slip the brush is.
var _writing: StringName = &""
var _sweep: float = 0.0
## The slot whose slip carries 已存, and the seconds since it was stamped (INF: it lies there).
var _stamped: StringName = &""
var _stamp_clock: float = INF
## Held for as long as the paper draws with it: a font nobody holds is freed with the frame
## that drew it, and its glyphs are blocks (the title, where no other page has it).
var _brush: Font


func _init() -> void:
	name = "Paper"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED or what == NOTIFICATION_THEME_CHANGED:
		_fitted.clear()
		_shape = -1
		_brush = GameTheme.brush_font()
		queue_redraw()
	elif what == NOTIFICATION_RESIZED:
		_shape = -1
	elif what == NOTIFICATION_READY:
		# Ticking only while something on it moves.
		set_process(_moves())
	elif what == NOTIFICATION_VISIBILITY_CHANGED:
		if not is_visible_in_tree():
			_stamped = &""
			_stamp_clock = INF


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
	if _brush == null:
		_brush = GameTheme.brush_font()
	queue_redraw()


func overview() -> ApplicationPauseOverview:
	return _overview


# --- a slot chosen on the slips ---


## The slot list's rows take the slips' place: `rows` in the list's order, `headings[i]`
## instead of row i's slot name where it is not empty (上一份自动存档), `usable[i]` whether it
## can be picked.
func choose(rows: Array[GameSaveSlotSummary], headings: Array[String], usable: Array[bool], purpose: Purpose) -> void:
	_choice = rows.duplicate()
	_choice_headings = headings.duplicate()
	_choice_usable = usable.duplicate()
	_choice_pictures.clear()
	for row: GameSaveSlotSummary in _choice:
		_choice_pictures.append(picture_of(row.zone_id) if row.state == GameSaveSlotSummary.State.READY else null)
	_purpose = purpose
	_choosing = true
	var order: Array[int] = []
	for index: int in _choice.size():
		order.append(index)
	# A heading's row (上一份自动存档) lies right after its slot's own.
	var key: Callable = func(index: int) -> int: return ApplicationPauseOverview.rank(_choice[index].slot_id) * 2 + (0 if _choice_headings[index].is_empty() else 1)
	order.sort_custom(func(a: int, b: int) -> bool: return key.call(a) < key.call(b) or (key.call(a) == key.call(b) and a < b))
	_places.resize(_choice.size())
	for place: int in order.size():
		_places[order[place]] = place
	_pointed = -1
	_asked = -1
	_lifts.resize(_choice.size())
	_lifts.fill(0.0)
	_fitted.clear()
	_shape = -1
	if _brush == null:
		_brush = GameTheme.brush_font()
	queue_redraw()


## The slips say the slots as they are again.
func rest() -> void:
	if not _choosing:
		return
	_choosing = false
	_choice.clear()
	_choice_headings.clear()
	_choice_usable.clear()
	_choice_pictures.clear()
	_pointed = -1
	_asked = -1
	_fitted.clear()
	_shape = -1
	queue_redraw()


func choosing() -> bool:
	return _choosing


func purpose() -> Purpose:
	return _purpose


## The slip under the hand (-1: none).
func point(index: int) -> void:
	if _pointed == index:
		return
	_pointed = index
	if not SystemPage.moving():
		for at: int in _lifts.size():
			_lifts[at] = 1.0 if at == _pointed else 0.0
	else:
		set_process(true)
	queue_redraw()


func pointed() -> int:
	return _pointed


## The slip a question is asked about (-1: none): the answer is given on it.
func ask(index: int) -> void:
	if _asked == index:
		return
	_asked = index
	queue_redraw()


func asked() -> int:
	return _asked


## A save is being written to `slot_id` (&"": none is): the brush goes across its slip.
func write(slot_id: StringName) -> void:
	if _writing == slot_id:
		return
	if slot_id != &"":
		_stamped = &""
		_stamp_clock = INF
	_writing = slot_id
	_sweep = 0.0
	if slot_id != &"" and SystemPage.moving():
		set_process(true)
	queue_redraw()


func writing() -> StringName:
	return _writing


## 已存 on the slip of `slot_id`; it stays until the paper is put away.
func stamp(slot_id: StringName) -> void:
	_stamped = slot_id
	_stamp_clock = 0.0 if SystemPage.moving() else INF
	if SystemPage.moving():
		set_process(true)
	queue_redraw()


func stamped() -> StringName:
	return _stamped


## The overwrite note covers part of the miniature. Set its stamp aside until the note closes.
func shows_stamp(index: int) -> bool:
	var row: GameSaveSlotSummary = slip_row(index)
	return row != null and index != _asked and _stamped != &"" and _writing != _stamped and row.slot_id == _stamped


func stamp_text() -> String:
	# TRANSLATORS: stamped on a save slot's slip when a save has just been written to it ("Saved"); one short word.
	return tr("已存")


## The heading that stands for row `index`'s slot name while a slot is chosen ("" for none).
func choice_heading(index: int) -> String:
	return _choice_headings[index] if _choosing and index >= 0 and index < _choice_headings.size() else ""


## Where row `index` lies among the slips, counted along the rows.
func place_of(index: int) -> int:
	return _places[index] if _choosing and index >= 0 and index < _places.size() else index


func slip_usable(index: int) -> bool:
	return _choosing and index >= 0 and index < _choice_usable.size() and _choice_usable[index]


func _moves() -> bool:
	if _writing != &"" and SystemPage.moving():
		return true
	if not is_inf(_stamp_clock):
		return true
	for at: int in _lifts.size():
		if absf(_lifts[at] - (1.0 if at == _pointed else 0.0)) > 0.001:
			return true
	return false


func _process(delta: float) -> void:
	for at: int in _lifts.size():
		_lifts[at] = move_toward(_lifts[at], 1.0 if at == _pointed else 0.0, delta / LIFT_SECONDS)
	if _writing != &"":
		_sweep = fmod(_sweep + delta / SWEEP_SECONDS, 1.0)
	if not is_inf(_stamp_clock):
		_stamp_clock += delta
		if _stamp_clock >= STAMP_SECONDS + RING_SECONDS:
			_stamp_clock = INF
	queue_redraw()
	if not _moves():
		set_process(false)


## The rows the slips say now: the slot list's while one is chosen, else the slots as read.
func _shown() -> Array[GameSaveSlotSummary]:
	if _choosing:
		return _choice
	if _overview == null:
		var none: Array[GameSaveSlotSummary] = []
		return none
	return _overview.rows()


## The slip's first line: the slot's name (or the heading that stands for it), or what is
## wrong with its save.
func slip_title(index: int) -> String:
	var row: GameSaveSlotSummary = slip_row(index)
	if row == null or _overview == null:
		return ""
	var heading: String = _choice_headings[index] if _choosing and index < _choice_headings.size() else ""
	if heading.is_empty():
		return _overview.slip_title(row)
	return heading if row.state == GameSaveSlotSummary.State.READY else ApplicationSlotText.row(row, heading)


func _picture_at(index: int) -> Texture2D:
	if _choosing:
		return _choice_pictures[index] if index < _choice_pictures.size() else null
	var row: GameSaveSlotSummary = slip_row(index)
	return null if row == null else _pictures.get(row.slot_id)


## Where the words of slip `index` stand (from its picture's right to its own): the room a
## question asked on the slip has.
func words_rect(index: int) -> Rect2:
	var at: Rect2 = slip_rect(index)
	var row: GameSaveSlotSummary = slip_row(index)
	if row == null or row.state != GameSaveSlotSummary.State.READY:
		return at
	var wide: float = _slip_words(index) + 6.0
	return Rect2(at.end.x - wide, at.position.y, wide, at.size.y)


## Where a 返回 of `want` stands: at the right of the heading's line, or of the journey's
## foot when the heading is left out; at a sheet's foot.
func back_rect(want: Vector2) -> Rect2:
	if slips_only:
		return Rect2(size.x - PAD - want.x, size.y - PAD - want.y + 6.0, want.x, want.y)
	var rule: float = rule_y()
	if heading_shown():
		return Rect2(size.x - PAD - want.x, rule + 2.0, want.x, minf(want.y, _slips_top() - rule - 3.0))
	return Rect2(size.x - PAD - want.x, rule - want.y - 3.0, want.x, want.y)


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
	return NAME_SIZE_LOW if low() else NAME_SIZE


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
			if size.y - PAD - _foot() - _slips_top_of(SHAPES[index]) >= least:
				_shape = index
				break
	return SHAPES[_shape]


## Whether the 眼下 row is drawn (a low paper leaves it to the 任务 page).
func next_shown() -> bool:
	return int(shape()[1]) != 0


func heading_shown() -> bool:
	return not slips_only and bool(shape()[2])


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
	if slips_only:
		return PAD + float(GameTheme.brush_size(SHEET_HEAD)) + 10.0
	# A previous autosave can make a seventh row on a very short paper.
	if int(as_shape[0]) == 0:
		return 6.0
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
	if slips_only:
		return _rule_of(as_shape) + 12.0
	return _rule_of(as_shape) + (14.0 + float(_px()) if bool(as_shape[2]) else 8.0)


## The room under the slips that is not theirs (a sheet's foot).
func _foot() -> float:
	return SHEET_FOOT if slips_only else 0.0


## The rule under the journey: its height on the paper.
func rule_y() -> float:
	return _rule_of(shape())


func _slips_top() -> float:
	return _slips_top_of(shape())


func slip_count() -> int:
	return _shown().size()


## How many slips lie side by side: two where each keeps the width its lines need (a sheet's
## lie one under another: they are read down, each with all its lines).
func across() -> int:
	if slips_only:
		return 1
	return 2 if (size.x - PAD * 2.0 - GAP) / 2.0 >= SLIP_PAIR_FROM else 1


## The slips fill the room under the rule, as high as it allows.
func slip_rect(index: int) -> Rect2:
	var count: int = slip_count()
	if index < 0 or index >= count:
		return Rect2()
	var columns: int = across()
	var down: int = ceili(count / float(columns))
	var top: float = _slips_top()
	var room: float = size.y - PAD - _foot() - top
	var between: float = GAP if columns == 2 or slips_only else GAP * 0.5
	if room < down * SLIP_LEAST + between * (down - 1):
		between = BETWEEN_LEAST
	var wide: float = (size.x - PAD * 2.0 - GAP * (columns - 1)) / columns
	var high: float = clampf((room - between * (down - 1)) / down, SLIP_LEAST, SLIP_MAX)
	var place: int = place_of(index)
	@warning_ignore("integer_division")
	return Rect2(PAD + (place % columns) * (wide + GAP), top + (place / columns) * (high + between), wide, high)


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
	return null if index < 0 or index >= slip_count() else _shown()[index]


## Whether the slip carries the mark of the journey being played.
func slip_mine(index: int) -> bool:
	return _overview != null and _overview.mine(slip_row(index))


## Whether the slip is lit now: the row under the hand can use it, or it can be picked.
func slip_lit(index: int) -> bool:
	var row: GameSaveSlotSummary = slip_row(index)
	if row == null:
		return false
	if _choosing:
		return slip_usable(index)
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
	lines.append(slip_title(index))
	var why: String = refusal(index)
	if not why.is_empty():
		if tier() == Tier.ONE or row.state != GameSaveSlotSummary.State.READY:
			lines[0] += " · " + why
		else:
			lines.append(why)
			if tier() in [Tier.THREE, Tier.FOUR]:
				lines.append(_joined([_overview.slip_who(row), _overview.when(row)]))
		return lines
	if row.state != GameSaveSlotSummary.State.READY:
		return lines
	var who: String = _overview.slip_who(row)
	var when: String = _overview.when(row)
	match tier():
		Tier.FOUR:
			lines.append(who)
			lines.append(_overview.slip_place(row))
			lines.append(_joined([ApplicationSlotText.played(row.played_seconds), when]))
			# A sheet's slip, when it is high enough, says what the save was about to do.
			var next: String = ApplicationSlotText.objective_line(row)
			if slips_only and not next.is_empty() and slip_rect(index).size.y >= _line() * 5.0 + 8.0:
				lines.append(next)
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
	if _choosing:
		if _purpose == Purpose.SAVE:
			# TRANSLATORS: the 系统 page, over the save slots' slips while the player picks one to save in ("Save where?"); short.
			return tr("存到哪一格？")
		# TRANSLATORS: the 系统 page, over the save slots' slips while the player picks one to load ("Load which?"); short.
		return tr("读哪一份？")
	# TRANSLATORS: the 系统 page, the heading over the save slots' slips: a noun ("Saves", "Save slots"), not the 存档 button's verb.
	return tr("存档栏")


## Why a slip cannot be picked, said on it ("" when its title says so already).
func refusal(index: int) -> String:
	var row: GameSaveSlotSummary = slip_row(index)
	if not _choosing or row == null or slip_usable(index):
		return ""
	if _purpose == Purpose.SAVE and row.slot_id == GameSaveSnapshot.AUTO_SLOT_ID:
		# TRANSLATORS: on the autosave's slip while the player picks a slot to save in: only the game writes this one ("Written by the game"); short.
		return tr("游戏自己写")
	return ""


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
	if lines == 1:
		var keep: int = text.length()
		while keep > 0 and font.get_string_size(result, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide:
			keep -= 1
			result = text.left(keep) + "…"
	elif font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wide, px).y > room:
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
	Desk.leaf(self, Rect2(Vector2.ZERO, size))
	if _overview == null or size.x < 160.0:
		return
	var soft: Color = UiPalette.WOOD_SIDE
	if slips_only:
		var px: int = GameTheme.brush_size(SHEET_HEAD)
		while px > _px() and _brush.get_string_size(sheet_title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > size.x - PAD * 2.0:
			px -= 1
		_text(Vector2(PAD + 2.0, PAD - 6.0), sheet_title, UiPalette.INK, px, _brush)
		draw_rect(Rect2(PAD, rule_y(), size.x - PAD * 2.0, 1.0), Color(soft, 0.5))
		_draw_slips(soft)
		return
	if int(shape()[0]) > 0:
		_draw_journey()
	var rule: float = rule_y()
	if int(shape()[0]) > 0:
		Desk.Paper.line(self, PAD, rule, size.x - PAD * 2.0, Desk.BRASS)
	if heading_shown():
		_text(Vector2(PAD, rule + 8.0), heading_text(), UiPalette.LACQUER)
	_draw_slips(soft)


func _draw_journey() -> void:
	var face: Rect2 = face_rect()
	draw_rect(face.grow(5.0), Desk.BRASS, false, 1)
	draw_rect(face.grow(3.0), Desk.BROWN)
	draw_rect(face, UiPalette.WOOD_SIDE)
	if _face != null:
		draw_texture_rect(_face, face, false)
	var words: Rect2 = _words()
	var y: float = words.position.y
	_text(Vector2(words.position.x, y), _fit_name(_overview.who(), words.size.x), Desk.BROWN, _name_px())
	y += float(_name_px()) + 12.0
	var label: float = _label_wide()
	var rows: Array[PackedStringArray] = journey_rows()
	for index: int in rows.size():
		var lines: int = _row_lines(index, y, shape())
		if lines == 0:
			continue
		_text(Vector2(words.position.x, y), rows[index][0], UiPalette.LACQUER)
		y += _wrapped(Vector2(words.position.x + label, y), words.size.x - label, rows[index][1], UiPalette.INK, lines) + 6.0


## The slips, the one under the hand last: lifted, its shadow lies on its neighbours.
func _draw_slips(soft: Color) -> void:
	for index: int in slip_count():
		if index != _pointed:
			_draw_slip(index, soft)
	if _pointed >= 0 and _pointed < slip_count():
		_draw_slip(_pointed, soft)


## The name, shortened to its room (a name is a player's own: it may be long).
func _fit_name(text: String, wide: float) -> String:
	var font: Font = _font()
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
	# While a slot is chosen, a slip that cannot be picked steps back; the one under the hand
	# is lifted off the paper.
	var out: bool = _choosing and not is_lit
	var lift: float = _lifts[index] if _choosing and is_lit and index < _lifts.size() else 0.0
	var asked_here: bool = _choosing and index == _asked
	if _choosing and is_lit:
		draw_rect(Rect2(at.position + Vector2(2.0, 3.0) * (0.5 + lift), at.size), Color(UiPalette.OUTLINE, 0.25 * came))
		at.position -= Vector2(LIFT, LIFT) * lift
	var sheet: Color = UiPalette.PAPER.lightened(0.25) if is_lit else (UiPalette.PAPER.darkened(0.04) if (mine or not ready) and not out else UiPalette.PAPER.darkened(0.12))
	draw_rect(at, Color(sheet, came))
	var edge: Color = UiPalette.LACQUER if asked_here else (UiPalette.GOLD.lerp(UiPalette.LACQUER, lift) if is_lit else soft)
	draw_rect(at, Color(edge, (1.0 if is_lit else (0.3 if out else 0.5)) * came), false, (2.0 + lift if is_lit else 1.0))
	var fade: float = came * (0.55 if out else 1.0)
	var lines: PackedStringArray = slip_lines(index)
	var level: Tier = tier()
	if not ready:
		_centred(at, lines[0], Color(soft, 0.8 * fade))
		if lift > 0.5 and _purpose == Purpose.SAVE and row.state == GameSaveSlotSummary.State.EMPTY and not row.recoverable and at.size.y >= _line() * 3.0:
			var here: String = here_text()
			var wide: float = _font().get_string_size(here, HORIZONTAL_ALIGNMENT_LEFT, -1, _px()).x
			_text(Vector2(at.end.x - wide - 10.0, at.end.y - _line() - 2.0), here, Color(UiPalette.LACQUER, came * lift))
		_draw_marks(index, at, at, came)
		return
	if mine:
		draw_rect(Rect2(at.position, Vector2(3.0, at.size.y)), Color(UiPalette.LACQUER, fade))
	var inset: float = _inset(at)
	var thumb := Rect2(at.position + Vector2(inset + (2.0 if mine else 0.0), inset), Vector2(0.0, at.size.y - inset * 2.0))
	thumb.size.x = minf(thumb.size.y * 1.5, at.size.x * 0.36)
	_draw_picture(thumb, _picture_at(index), fade)
	var x: float = thumb.end.x + 10.0
	var right: float = at.end.x - 6.0
	var ink := Color(UiPalette.INK if mine else UiPalette.INK.lerp(soft, 0.5), fade)
	if level == Tier.ONE:
		var y: float = at.position.y + (at.size.y - float(_px())) * 0.5 - 2.0
		if shows_stamp(index):
			right = stamp_rect(index).position.x + at.position.x - slip_rect(index).position.x - 6.0
		elif mine and seals_beside_titles():
			_draw_seal(Vector2(right, y - 1.0), fade)
			right -= _seal_wide() + 6.0
		x += _text(Vector2(x, y), _fit(lines[0], right - x, 1), Color(UiPalette.LACQUER, fade)) + 10.0
		if lines.size() > 1 and right - x > 30.0:
			_text(Vector2(x, y), _fit(lines[1], right - x, 1), ink)
		_draw_marks(index, at, thumb, came)
		return
	var top: float = at.position.y + inset - 1.0
	if mine:
		if seals_beside_titles():
			_draw_seal(Vector2(right, top + 1.0), fade)
		else:
			_draw_seal(Vector2(thumb.position.x + _seal_wide(), thumb.position.y), fade)
	_text(Vector2(x, top), _fit(lines[0], right - x, 1), Color(UiPalette.LACQUER, fade))
	for line: int in range(1, lines.size()):
		# The last line (how long played, how long ago) in the softer ink.
		var last: bool = line == lines.size() - 1 and lines.size() > 2
		_text(Vector2(x, top + _line() * line), _fit(lines[line], right - x, 1), Color(soft, fade) if last else ink)
	_draw_marks(index, at, thumb, came)


## What is done to the slip: the brush going across it while its save is written, 已存 once
## it is.
func _draw_marks(index: int, at: Rect2, thumb: Rect2, alpha: float) -> void:
	var row: GameSaveSlotSummary = slip_row(index)
	if _writing != &"" and row.slot_id == _writing and SystemPage.moving():
		# Wet ink in front of what the brush has written.
		var band: float = at.position.x + at.size.x * _sweep
		var strength: float = 1.0 - absf(_sweep - 0.5) * 1.2
		for step: int in 5:
			var left: float = maxf(band - 34.0 + step * 7.0, at.position.x + 1.0)
			var right: float = minf(band - 26.0 + step * 7.0, at.end.x - 1.0)
			if right > left:
				draw_rect(Rect2(left, at.position.y + 1.0, right - left, at.size.y - 2.0), Color(UiPalette.INK, 0.12 * (step + 1) * strength * alpha))
	if shows_stamp(index):
		_draw_stamp(stamp_rect(index).get_center() + (at.position - slip_rect(index).position), stamp_rect(index).size)


## In one line 已存 replaces 本程. Otherwise it lies on slip `index`: over its picture's lower right corner, or in the middle of
## a slip without one; as high as the slip lets it be.
func stamp_rect(index: int) -> Rect2:
	var at: Rect2 = slip_rect(index)
	var row: GameSaveSlotSummary = slip_row(index)
	if row == null:
		return Rect2()
	var px: int = clampi(int(at.size.y * 0.36), 12, STAMP_SIZE)
	var font_px: int = GameTheme.brush_size(px)
	var stamp_wide: float = _brush.get_string_size(stamp_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, font_px).x + float(px) * 0.6
	var plate := Vector2(minf(stamp_wide, at.size.x * 0.36), minf(float(px) + float(px) * 0.46, at.size.y - 4.0))
	var centre: Vector2 = at.get_center()
	if row.state == GameSaveSlotSummary.State.READY:
		var inset: float = _inset(at)
		var thumb_wide: float = minf((at.size.y - inset * 2.0) * 1.5, at.size.x * 0.36)
		if tier() == Tier.ONE:
			# Replace the 本程 seal instead of covering the title beside a tiny picture.
			centre = Vector2(at.end.x - 6.0 - plate.x * 0.5, at.get_center().y)
		else:
			plate.x = minf(plate.x, thumb_wide + 4.0)
			centre = Vector2(at.position.x + inset + thumb_wide - plate.x * 0.5, at.end.y - inset - plate.y * 0.5 - 2.0)
	centre.x = maxf(centre.x, at.position.x + plate.x * 0.5 + 3.0)
	return Rect2(centre - plate * 0.5, plate)


## 已存, stamped: it comes down big and settles a little askew, and throws a ring as it lands.
func _draw_stamp(centre: Vector2, plate: Vector2) -> void:
	var landed: float = 1.0 if is_inf(_stamp_clock) else clampf(_stamp_clock / STAMP_SECONDS, 0.0, 1.0)
	var grow: float = lerpf(2.1, 1.0, 1.0 - pow(1.0 - landed, 3.0))
	var px: int = GameTheme.brush_size(int(plate.y / 1.46))
	var text: String = stamp_text()
	var angle: float = -minf(0.14, 6.0 / plate.x)
	draw_set_transform(centre.round(), angle, Vector2(grow, grow))
	var box := Rect2(-plate * 0.5, plate)
	draw_rect(box, Color(UiPalette.LACQUER, 0.92 * landed))
	draw_rect(box.grow(-2.0), Color(UiPalette.PAPER, 0.85 * landed), false, 1.0)
	var wide: float = _brush.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if wide > plate.x - 4.0:
		draw_set_transform(centre.round(), angle, Vector2(grow * (plate.x - 4.0) / wide, grow))
	draw_string(_brush, Vector2(-wide * 0.5, (_brush.get_ascent(px) - _brush.get_descent(px)) * 0.5).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(UiPalette.PAPER, landed))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not is_inf(_stamp_clock):
		var ring: float = clampf((_stamp_clock - STAMP_SECONDS * 0.7) / RING_SECONDS, 0.0, 1.0)
		if ring > 0.0 and ring < 1.0:
			draw_rect(Rect2(centre - plate * 0.5, plate).grow(4.0 + ring * 22.0), Color(UiPalette.LACQUER, (1.0 - ring) * 0.55), false, 2.0)


func here_text() -> String:
	# TRANSLATORS: on an empty save slot's slip while the hand is on it, picking where to save ("Save here"); short.
	return tr("存到这里")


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
		var title: float = font.get_string_size(slip_title(index), HORIZONTAL_ALIGNMENT_LEFT, -1, _px()).x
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
