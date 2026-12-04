class_name BattleCounterRing
extends Control

## The counter ring 快→重→守→虚→快 (CombatMoveTags.BEATS) on the fight's panel, in the panel's
## look (battle_stage.json `panel.look`; 战斗观感 C, DECISIONS「战斗观感 C」). `mark(tag)` is the
## target's next move (他起手), `light(tag)` the tag of the move pointed at. Never a verdict on a
## move that is not pointed at; nothing here touches a rule.
## - seal 「印」 / token 「令」: two seals and the line between them — his opening on the left
##   (ringed in white: a known thing; 「？」 while it is not read), the move pointed at on the right
##   (turned over as the pointing changes), and between them the one answer: a vermilion stroke
##   from mine to his with 克 stamped on it, a cold dashed one coming back with 怕, a plain line
##   with 平. Under them the whole ring in one small row, the two tags it is about lit.
## - light 「光」: the four seals on a diamond (快 top, 重 right, 守 bottom, 虚 left) joined
##   clockwise by arrows; the pointed tag's two arrows are trails of light with a spark running
##   along them, marked 克 (what it beats) and 怕 (what beats it).

const SIZE := Vector2(150, 130)
const PAIR_SIZE := Vector2(140, 90)
const COMPACT_SIZE := Vector2(76, 68)
const COMPACT_PAIR_SIZE := Vector2(76, 30)
const SEAL: float = 15.0
const COMPACT_SEAL: float = 9.0
const PAIR_SEAL: float = 38.0
const COMPACT_PAIR_SEAL: float = 22.0
const MINI: float = 14.0
const TITLE_LINE: float = 16.0
const FAINT := Color(0.85, 0.75, 0.6, 0.28)
const LIT := UiPalette.LANTERN
const FLIP_SECONDS: float = 0.1
const LINE_SECONDS: float = 0.18
## The diamond's corners as fractions of the drawing box.
const PLACES: Dictionary[StringName, Vector2] = {
	CombatMoveTags.QUICK: Vector2(0.5, 0.0), CombatMoveTags.HEAVY: Vector2(1.0, 0.5),
	CombatMoveTags.GUARD: Vector2(0.5, 1.0), CombatMoveTags.FEINT: Vector2(0.0, 0.5),
}
## The ring in one row (快 at both ends).
const ROW: Array[StringName] = [CombatMoveTags.QUICK, CombatMoveTags.HEAVY, CombatMoveTags.GUARD, CombatMoveTags.FEINT, CombatMoveTags.QUICK]

var look: StringName = BattleMovePlaque.LOOK_SEAL
var _lit: StringName = &""
var _marked: StringName = &""
var _compact: bool = false
var _font: Font
var _flip: float = 1.0
var _line: float = 1.0
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_font = GameTheme.pixel_font()
	look = BattleMovePlaque.look_now()
	# TRANSLATORS: hover of the battle panel's counter ring.
	tooltip_text = "克制：快克重、重克守、守克虚、虚克快。箭头从克的一方指向被克的一方；想克他起手的那一类，就找指向它的那一印。"
	set_process(false)
	_fit()


func set_compact(on: bool) -> void:
	_compact = on
	_fit()
	queue_redraw()


## The tag of the move pointed at (&"" none): on the diamond its two arrows brighten.
func light(tag: StringName) -> void:
	if tag != _lit:
		_lit = tag
		_flip = 0.0
		_line = 0.0
		set_process(true)
		queue_redraw()


## The target's next move (&"" none, or not read).
func mark(tag: StringName) -> void:
	if tag != _marked:
		_marked = tag
		_line = 0.0
		set_process(true)
		queue_redraw()


func lit() -> StringName:
	return _lit


func marked() -> StringName:
	return _marked


## What the pointed tag does to the marked one: 1 beats it, -1 is beaten by it, 0 neither (or
## one of them is not known).
func verdict() -> int:
	return verdict_of(_lit, _marked)


static func verdict_of(mine: StringName, his: StringName) -> int:
	if CombatMoveTags.beats(mine, his):
		return 1
	return -1 if CombatMoveTags.beats(his, mine) else 0


func _pair() -> bool:
	return look != BattleMovePlaque.LOOK_LIGHT


func _fit() -> void:
	if _pair():
		custom_minimum_size = COMPACT_PAIR_SIZE if _compact else PAIR_SIZE + Vector2(0, TITLE_LINE)
	else:
		custom_minimum_size = (COMPACT_SIZE if _compact else SIZE) + Vector2(0, 0.0 if _compact else TITLE_LINE)


func _process(delta: float) -> void:
	_flip = minf(1.0, _flip + delta / FLIP_SECONDS)
	_line = minf(1.0, _line + delta / LINE_SECONDS)
	_time += delta
	queue_redraw()
	# The light's sparks run for as long as a tag is pointed at.
	if _flip >= 1.0 and _line >= 1.0 and (_pair() or _lit.is_empty()):
		set_process(false)


func _seal() -> float:
	return COMPACT_SEAL if _compact else SEAL


func _centre_of(tag: StringName) -> Vector2:
	var box: Vector2 = COMPACT_SIZE if _compact else SIZE
	var top: float = 0.0 if _compact else TITLE_LINE
	var inner := Rect2(Vector2(_seal() + 2, top + _seal() + 2), box - Vector2(_seal() + 2, _seal() + 2) * 2.0)
	var offset: Vector2 = Vector2((size.x - box.x) * 0.5, 0)
	return offset + inner.position + inner.size * PLACES[tag]


func _draw() -> void:
	if _font == null:
		return
	if not _compact:
		# TRANSLATORS: the small title over the battle panel's counter ring.
		var title: String = tr("克制")
		var width: float = _font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		draw_string(_font, Vector2((size.x - width) * 0.5, 12), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiPalette.MUTED)
	if _pair():
		_draw_pair()
	else:
		_draw_diamond()


func _word(at: Vector2, word: String, text_size: int, colour: Color) -> void:
	var width: float = _font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
	draw_string(_font, at + Vector2(-width * 0.5, float(text_size) * 0.36), word, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, colour)


## One of the pair's seals: `tag`'s colour and word (square, or round with its cord's hole for a
## token); `known` false an empty dashed one holding `unknown`.
func _draw_seal(centre: Vector2, side: float, tag: StringName, known: bool, unknown: String, squeeze: float, ringed: bool) -> void:
	var half := Vector2(side * squeeze, side) * 0.5
	var box := Rect2(centre - half, half * 2.0)
	var round: bool = look == BattleMovePlaque.LOOK_TOKEN
	if not known:
		if round:
			draw_arc(centre, side * 0.5, 0.0, TAU, 28, UiPalette.DIM, 1.0)
		else:
			for edge: Array in [[box.position, Vector2(box.end.x, box.position.y)], [Vector2(box.end.x, box.position.y), box.end], [box.end, Vector2(box.position.x, box.end.y)], [Vector2(box.position.x, box.end.y), box.position]]:
				draw_dashed_line(edge[0], edge[1], UiPalette.DIM, 1.0, 4.0)
		if not unknown.is_empty():
			_word(centre, unknown, 12 if _compact else GameTheme.text_size(18), UiPalette.DIM)
		return
	var colour: Color = BattleBeatChips.COLORS[tag]
	if round:
		draw_circle(centre, side * 0.5 * squeeze, colour)
		draw_arc(centre, side * 0.5 * squeeze, 0.0, TAU, 28, colour.lightened(0.3), 1.0)
		draw_circle(centre - Vector2(0, side * 0.5 - 4.0), 2.0, UiPalette.OUTLINE)
	else:
		draw_rect(box, colour)
		draw_rect(box.grow(-2.0), colour.lightened(0.3), false, 1.0)
	if ringed:
		if round:
			draw_arc(centre, side * 0.5 + 3.0, 0.0, TAU, 32, UiPalette.BONE, 2.0)
		else:
			draw_rect(box.grow(3.0), UiPalette.BONE, false, 2.0)
	if squeeze > 0.6:
		_word(centre, CombatMoveTags.label(tag), 12 if _compact else GameTheme.text_size(18), UiPalette.LIGHT_TEXT)


## His opening on the left, the move pointed at on the right, the answer between them; the whole
## ring in one row beneath.
func _draw_pair() -> void:
	var box: Vector2 = COMPACT_PAIR_SIZE if _compact else PAIR_SIZE
	var top: float = 0.0 if _compact else TITLE_LINE + 4.0
	var side: float = COMPACT_PAIR_SEAL if _compact else PAIR_SEAL
	var offset: float = (size.x - box.x) * 0.5
	var his := Vector2(offset + 6.0 + side * 0.5, top + side * 0.5 + 3.0)
	var mine := Vector2(offset + box.x - 6.0 - side * 0.5, his.y)
	var answer: int = verdict()
	# A token knocks into his as it beats it.
	if look == BattleMovePlaque.LOOK_TOKEN and answer > 0:
		mine.x -= 7.0 * sin(PI * _line)
	_draw_seal(his, side, _marked, not _marked.is_empty(), "？", 1.0, true)
	_draw_seal(mine, side, _lit, not _lit.is_empty(), "", maxf(_flip, 0.05), false)
	var from := Vector2(mine.x - side * 0.5 - 5.0, his.y)
	var to := Vector2(his.x + side * 0.5 + 7.0, his.y)
	if _marked.is_empty() or _lit.is_empty():
		draw_dashed_line(from, to, Color(UiPalette.DIM, 0.6), 1.0, 3.0)
	elif answer > 0:
		# The stroke from mine to his, then the stamp on it.
		var reached: Vector2 = from.lerp(to, _line)
		draw_colored_polygon(PackedVector2Array([from + Vector2(0, -3.5), reached + Vector2(0, -1.5), reached + Vector2(0, 1.5), from + Vector2(0, 3.5)]), BattleMovePlaque.VERMILION)
		if _line >= 1.0:
			draw_colored_polygon(PackedVector2Array([to + Vector2(-6, 0), to + Vector2(3, -6), to + Vector2(3, 6)]), BattleMovePlaque.VERMILION)
		if _line > 0.6 and not _compact:
			_stamp((from + to) * 0.5, tr("克"), clampf((_line - 0.6) / 0.4, 0.0, 1.0))
	elif answer < 0:
		var reached: Vector2 = to.lerp(from, _line)
		draw_dashed_line(to, reached, BattleMovePlaque.FEAR, 2.0, 5.0)
		if _line >= 1.0:
			draw_colored_polygon(PackedVector2Array([from + Vector2(5, 0), from + Vector2(-3, -5), from + Vector2(-3, 5)]), BattleMovePlaque.FEAR)
		if not _compact:
			_word((from + to) * 0.5 + Vector2(0, -10), tr("怕"), 12, BattleMovePlaque.FEAR.lightened(0.3))
	else:
		draw_line(from, to, UiPalette.DIM, 2.0)
		if not _compact:
			_word((from + to) * 0.5 + Vector2(0, -10), CombatMoveTags.label(CombatMoveTags.NONE), 12, UiPalette.MUTED)
	if _compact:
		return
	# TRANSLATORS: under the counter ring's left seal: the target (whose opening it shows).
	_word(Vector2(his.x, top + side + 13.0), tr("他"), 12, UiPalette.MUTED)
	# TRANSLATORS: under the counter ring's right seal: the player (whose pointed move it shows).
	_word(Vector2(offset + box.x - 6.0 - side * 0.5, top + side + 13.0), tr("你"), 12, UiPalette.MUTED)
	# The whole ring, small: each beats the one on its right.
	var gap: float = 10.0
	var wide: float = MINI * float(ROW.size()) + gap * float(ROW.size() - 1)
	var y: float = top + side + 13.0
	var x: float = offset + (box.x - wide) * 0.5
	for index: int in ROW.size():
		var tag: StringName = ROW[index]
		var about: bool = not _lit.is_empty() and not _marked.is_empty() and answer != 0 and (tag == _lit or tag == _marked)
		var colour: Color = BattleBeatChips.COLORS[tag]
		var centre := Vector2(x + MINI * 0.5 + float(index) * (MINI + gap), y + 20.0)
		draw_rect(Rect2(centre - Vector2(MINI, MINI) * 0.5, Vector2(MINI, MINI)), colour if about or _lit.is_empty() else colour.darkened(0.5))
		_word(centre, CombatMoveTags.label(tag), 12, UiPalette.LIGHT_TEXT if about or _lit.is_empty() else UiPalette.DIM)
		if index + 1 < ROW.size():
			var next: StringName = ROW[index + 1]
			var lit: bool = answer != 0 and ((tag == _lit and next == _marked) or (tag == _marked and next == _lit))
			var head := centre + Vector2(MINI * 0.5 + gap - 3.0, 0)
			draw_line(centre + Vector2(MINI * 0.5 + 2.0, 0), head, LIT if lit else FAINT, 2.0 if lit else 1.0)
			draw_colored_polygon(PackedVector2Array([head + Vector2(2, 0), head + Vector2(-2, -3), head + Vector2(-2, 3)]), LIT if lit else FAINT)


## The vermilion seal struck onto the stroke.
func _stamp(centre: Vector2, word: String, shown: float) -> void:
	var text_size: int = GameTheme.text_size(18)
	var wide: float = maxf(20.0, _font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x + 6.0)
	var grown: float = lerpf(1.5, 1.0, ease(shown, 0.35))
	draw_set_transform(centre, deg_to_rad(-8.0), Vector2(grown, grown))
	var seal := Rect2(Vector2(-wide, -20.0) * 0.5, Vector2(wide, 20.0))
	draw_rect(seal, BattleMovePlaque.VERMILION)
	draw_rect(seal.grow(-2.0), Color(UiPalette.LIGHT_TEXT, 0.55), false, 1.0)
	_word(Vector2.ZERO, word, text_size, UiPalette.LIGHT_TEXT)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The four seals on their diamond, the pointed tag's two arrows trails of light.
func _draw_diamond() -> void:
	var text_size: int = 12 if _compact else GameTheme.text_size(18)
	for from: StringName in CombatMoveTags.ALL:
		var to: StringName = CombatMoveTags.BEATS[from]
		var lit: bool = not _lit.is_empty() and (from == _lit or to == _lit)
		_arrow(_centre_of(from), _centre_of(to), LIT if lit else FAINT, 2.0 if lit else 1.0, lit)
		if lit and not _compact:
			# TRANSLATORS: the word on a lit arrow of the counter ring: 克 the lit tag beats the next one; 怕 the one before beats it.
			var word: String = tr("克") if from == _lit else tr("怕")
			var middle: Vector2 = (_centre_of(from) + _centre_of(to)) * 0.5
			var outward: Vector2 = (middle - (_centre_of(CombatMoveTags.QUICK) + _centre_of(CombatMoveTags.GUARD)) * 0.5).normalized() * 12.0
			_word(middle + outward, word, 12, LIT)
	for tag: StringName in CombatMoveTags.ALL:
		var centre: Vector2 = _centre_of(tag)
		var color: Color = BattleBeatChips.COLORS[tag]
		var dim: bool = not _lit.is_empty() and tag != _lit and CombatMoveTags.BEATS[tag] != _lit and CombatMoveTags.BEATS[_lit] != tag
		if tag == _lit:
			draw_circle(centre, _seal() + 5.0, Color(BattleMovePlaque.WHITE_LIGHT, 0.2 + 0.1 * sin(_time * TAU / 0.8)))
		draw_circle(centre, _seal(), color.darkened(0.45) if dim else color)
		draw_arc(centre, _seal(), 0.0, TAU, 24, UiPalette.INK, 1.0)
		if tag == _marked:
			draw_arc(centre, _seal() + 3.0, 0.0, TAU, 28, UiPalette.BONE, 2.0)
		_word(centre, CombatMoveTags.label(tag), text_size, UiPalette.BONE)


## An arrow from seal to seal, stopping short of both; `trail` a glow under it and a spark
## running along it.
func _arrow(from: Vector2, to: Vector2, color: Color, width: float, trail: bool) -> void:
	var direction: Vector2 = (to - from).normalized()
	var start: Vector2 = from + direction * (_seal() + 3.0)
	var end: Vector2 = to - direction * (_seal() + 3.0)
	if trail:
		draw_line(start, end, Color(BattleMovePlaque.WHITE_LIGHT, 0.22), 6.0)
	draw_line(start, end, color, width)
	var side: Vector2 = Vector2(-direction.y, direction.x)
	var head: float = 6.0 if not _compact else 4.0
	draw_colored_polygon(PackedVector2Array([end, end - direction * head + side * head * 0.6, end - direction * head - side * head * 0.6]), color)
	if trail:
		var spark: Vector2 = start.lerp(end, fposmod(_time / 0.7, 1.0))
		draw_circle(spark, 3.0, BattleMovePlaque.WHITE_LIGHT)
		draw_circle(spark, 6.0, Color(BattleMovePlaque.WHITE_LIGHT, 0.3))
