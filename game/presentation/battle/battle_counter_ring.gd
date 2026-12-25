class_name BattleCounterRing
extends Control

## The counter ring 快→重→守→虚→快 (CombatMoveTags.BEATS) on the fight's panel as 「双印对线」
## (战斗观感 C, DECISIONS「战斗观感 C」): two seals and the line between them — his opening on the
## left (ringed in white: a known thing; 「？」 while it is not read, 守势 when he holds the guard
## stance instead of a move), the move pointed at on the right (turned over as the pointing
## changes), and between them the one answer: a vermilion stroke from mine to his with 克 stamped
## on it (my seal knocks into his, which lights and shakes), a cold dashed one coming back with
## 怕, a plain line with 平. Under them the whole ring in one small row, the two tags it is about
## lit. `mark(tag)` is the target's next move (他起手), `light(tag)` the tag of the move pointed
## at. Never a verdict on a move that is not pointed at; nothing here touches a rule.

const PAIR_SIZE := Vector2(140, 90)
const COMPACT_PAIR_SIZE := Vector2(76, 30)
const PAIR_SEAL: float = 38.0
const COMPACT_PAIR_SEAL: float = 22.0
const MINI: float = 14.0
const ARROW_GAP: float = 10.0
const TITLE_LINE: float = 16.0
const FAINT := Color(UiPalette.INK_SOFT, 0.68)
const LIT := UiPalette.INK_WORSE
const FLIP_SECONDS: float = 0.1
const LINE_SECONDS: float = 0.18
## The ring in one row (快 at both ends).
const ROW: Array[StringName] = [CombatMoveTags.QUICK, CombatMoveTags.HEAVY, CombatMoveTags.GUARD, CombatMoveTags.FEINT, CombatMoveTags.QUICK]

var _lit: StringName = &""
var _marked: StringName = &""
var _guarding: bool = false
var _compact: bool = false
var _font: Font
var _flip: float = 1.0
var _line: float = 1.0
var _time: float = 0.0
var _title: String = ""
var _description: Label
var _seal_width: float
var _mine_hint: String
var _mini_widths: Array[float] = []
var _row_width: float


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_font = GameTheme.pixel_font()
	# TRANSLATORS: hover of the battle panel's counter ring.
	tooltip_text = "克制：快克重、重克守、守克虚、虚克快。左边是他起手的那一类，右边是你指着的这一招；中间盖「克」是你克他，写「怕」是他克你。"
	_description = Label.new()
	_description.name = "MoveLine"
	_description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_description.add_theme_font_size_override("font_size", 12)
	_description.add_theme_color_override("font_color", UiPalette.UMBER)
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_description.clip_text = true
	_description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_description)
	_description.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_description.offset_top = PAIR_SIZE.y + TITLE_LINE + 4
	resized.connect(_fit_description)
	set_process(false)
	_fit()


func set_compact(on: bool) -> void:
	_compact = on
	_fit()
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_fit.call_deferred()


## In the wider layout there is room for the technique's own line below the diagram.
func preview(title: String, description: String) -> void:
	if _title != title:
		_title = title
		queue_redraw()
	_description.text = description.get_slice("\n", 0)


func _fit_description() -> void:
	var room: int = floori((size.y - _description.offset_top) / 17.0)
	_description.visible = not _compact and room > 0
	_description.max_lines_visible = maxi(1, room)


## The tag of the move pointed at (&"" none).
func light(tag: StringName) -> void:
	if tag != _lit:
		_lit = tag
		_flip = 0.0
		_line = 0.0
		set_process(true)
		queue_redraw()


## The target's next move (&"" none, or not read); `guarding` he holds the guard stance instead
## of a move (no tag, said as such).
func mark(tag: StringName, guarding: bool = false) -> void:
	if tag != _marked or guarding != _guarding:
		_marked = tag
		_guarding = guarding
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


func _draw() -> void:
	if _font == null:
		return
	if not _compact:
		# TRANSLATORS: the small title over the battle panel's counter ring.
		var title: String = tr("克制") if _title.is_empty() else _title
		var px: int = 18 if _font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x <= size.x else 12
		draw_string(_font, Vector2(0, 14), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, px, UiPalette.INK)
	_draw_pair()


func _fit() -> void:
	if _font == null:
		return
	# Reserve the widest tag up front so pointing at a move never shifts the board.
	_seal_width = maxf(COMPACT_PAIR_SEAL if _compact else PAIR_SEAL, _small_width(tr("守势")) + 4)
	_mini_widths.clear()
	_row_width = ARROW_GAP * (ROW.size() - 1)
	for tag: StringName in ROW:
		var width: float = _small_width(CombatMoveTags.label(tag))
		_seal_width = maxf(_seal_width, width + 4)
		_mini_widths.append(maxf(MINI, width + 2))
		_row_width += _mini_widths[-1]
	# On a short board the empty right seal identifies whose move goes here.
	_mine_hint = tr("出招")
	if _compact and _small_width(_mine_hint) > _seal_width - 4:
		_mine_hint = tr("你")
	_seal_width = maxf(_seal_width, _small_width(_mine_hint) + 4)
	var gap: float = 20.0
	if not _compact:
		gap = max(52.0, _small_width(BattleWords.verdict_word(1)) + 22, _small_width(BattleWords.verdict_word(-1)) + 12, _small_width(CombatMoveTags.label(CombatMoveTags.NONE)) + 12)
	var board: Vector2 = COMPACT_PAIR_SIZE if _compact else PAIR_SIZE + Vector2(0, TITLE_LINE)
	board.x = max(board.x, _seal_width * 2 + 12 + gap, 0.0 if _compact else _row_width)
	custom_minimum_size = board
	_fit_description()
	queue_redraw()


func _small_width(word: String) -> float:
	return ceilf(_font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x)


func _process(delta: float) -> void:
	_flip = minf(1.0, _flip + delta / FLIP_SECONDS)
	_line = minf(1.0, _line + delta / LINE_SECONDS)
	_time += delta
	queue_redraw()
	# A 克 breathes for as long as it is pointed at.
	if _flip >= 1.0 and _line >= 1.0 and verdict() <= 0:
		set_process(false)


func _word(at: Vector2, word: String, text_size: int, colour: Color) -> void:
	var width: float = _font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
	draw_string(_font, at + Vector2(-width * 0.5, float(text_size) * 0.36), word, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, colour)


func _seal_word(centre: Vector2, word: String, colour: Color) -> void:
	var px: int = 12 if _compact or _font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, GameTheme.BODY_SIZE).x > _seal_width - 2 else GameTheme.BODY_SIZE
	_word(centre, word, px, colour)


## One of the pair's seals: `tag`'s colour and word; `known` false an empty dashed one holding
## `unknown`. `struck` (0..1) lights it as it is knocked into.
func _draw_seal(centre: Vector2, side: float, tag: StringName, known: bool, unknown: String, squeeze: float, ringed: bool, struck: float = 0.0) -> void:
	var half := Vector2(_seal_width * squeeze, side) * 0.5
	var box := Rect2(centre - half, half * 2.0)
	if not known:
		draw_rect(box, UiPalette.PAPER_WASH)
		for edge: Array in [[box.position, Vector2(box.end.x, box.position.y)], [Vector2(box.end.x, box.position.y), box.end], [box.end, Vector2(box.position.x, box.end.y)], [Vector2(box.position.x, box.end.y), box.position]]:
			draw_dashed_line(edge[0], edge[1], FAINT, 1.0, 4.0)
		if squeeze > 0.6:
			_seal_word(centre, unknown, UiPalette.INK_SOFT if ringed else UiPalette.INK_WORSE)
		return
	var colour: Color = BattleBeatChips.COLORS[tag]
	draw_rect(box, colour.lerp(BattleMovePlaque.WHITE_LIGHT, 0.7 * struck))
	if box.size.x > 4.0:
		draw_rect(box.grow(-2.0), colour.lightened(0.3), false, 1.0)
	if ringed:
		draw_rect(box.grow(3.0), UiPalette.INK_SOFT, false, 2.0)
	if squeeze > 0.6:
		_seal_word(centre, CombatMoveTags.label(tag), UiPalette.LIGHT_TEXT)


## His opening on the left, the move pointed at on the right, the answer between them; the whole
## ring in one row beneath.
func _draw_pair() -> void:
	var top: float = 0.0 if _compact else TITLE_LINE + 4.0
	var side: float = COMPACT_PAIR_SEAL if _compact else PAIR_SEAL
	var inset: float = (size.x - custom_minimum_size.x) * 0.5 + 6.0 + _seal_width * 0.5
	var his := Vector2(inset, top + side * 0.5 + 3.0)
	var mine := Vector2(size.x - inset, his.y)
	var answer: int = verdict()
	var mine_rest: Vector2 = mine
	var knock: float = sin(PI * _line) if answer > 0 else 0.0
	# Mine knocks into his as it beats it; his lights and shakes.
	mine.x -= 9.0 * knock
	his.x -= 3.0 * knock
	# TRANSLATORS: in the target's seal: the guard stance instead of a move.
	_draw_seal(his, side, _marked, not _marked.is_empty(), tr("守势") if _guarding else tr("？"), 1.0, true, knock)
	_draw_seal(mine, side, _lit, not _lit.is_empty(), _mine_hint, maxf(_flip, 0.05), false)
	if answer > 0 and not _compact:
		# The red breathing round mine while it beats his.
		var breath: float = 0.5 + 0.5 * sin(_time * TAU / BattleMovePlaque.BREATH_SECONDS)
		var seal_size := Vector2(_seal_width, side)
		draw_rect(Rect2(mine - seal_size * 0.5, seal_size).grow(3.0 + 2.0 * breath), Color(BattleMovePlaque.VERMILION, 0.5 + 0.4 * breath), false, 2.0)
	var from := Vector2(mine_rest.x - _seal_width * 0.5 - 5.0, his.y)
	var to := Vector2(his.x + _seal_width * 0.5 + 7.0, his.y)
	if _marked.is_empty() or _lit.is_empty():
		draw_dashed_line(from, to, FAINT, 1.0, 3.0)
	elif answer > 0:
		# The stroke from mine to his, then the stamp on it.
		var reached: Vector2 = from.lerp(to, _line)
		draw_colored_polygon(PackedVector2Array([from + Vector2(0, -3.5), reached + Vector2(0, -1.5), reached + Vector2(0, 1.5), from + Vector2(0, 3.5)]), BattleMovePlaque.VERMILION)
		if _line >= 1.0:
			draw_colored_polygon(PackedVector2Array([to + Vector2(-6, 0), to + Vector2(3, -6), to + Vector2(3, 6)]), BattleMovePlaque.VERMILION)
		if _line > 0.6 and not _compact:
			_stamp((from + to) * 0.5, BattleWords.verdict_word(1), clampf((_line - 0.6) / 0.4, 0.0, 1.0))
	elif answer < 0:
		var reached: Vector2 = to.lerp(from, _line)
		draw_dashed_line(to, reached, BattleMovePlaque.FEAR, 2.0, 5.0)
		if _line >= 1.0:
			draw_colored_polygon(PackedVector2Array([from + Vector2(5, 0), from + Vector2(-3, -5), from + Vector2(-3, 5)]), BattleMovePlaque.FEAR)
		if not _compact:
			_word((from + to) * 0.5 + Vector2(0, -10), BattleWords.verdict_word(-1), 12, BattleMovePlaque.FEAR.darkened(0.25))
	else:
		draw_line(from, to, UiPalette.DIM, 2.0)
		if not _compact:
			_word((from + to) * 0.5 + Vector2(0, -10), CombatMoveTags.label(CombatMoveTags.NONE), 12, UiPalette.INK_SOFT)
	if _compact:
		return
	# TRANSLATORS: under the counter ring's left seal: the target (whose opening it shows).
	_word(Vector2(inset, top + side + 13.0), tr("他"), 12, UiPalette.INK_SOFT)
	# TRANSLATORS: under the counter ring's right seal: the player (whose pointed move it shows).
	_word(Vector2(size.x - inset, top + side + 13.0), tr("你"), 12, UiPalette.INK_SOFT)
	# The whole ring, small: each beats the one on its right.
	var y: float = top + side + 13.0
	var x: float = (size.x - _row_width) * 0.5
	for index: int in ROW.size():
		var tag: StringName = ROW[index]
		var about: bool = not _lit.is_empty() and not _marked.is_empty() and answer != 0 and (tag == _lit or tag == _marked)
		var colour: Color = BattleBeatChips.COLORS[tag]
		var mini := Rect2(x, y + 20.0 - MINI * 0.5, _mini_widths[index], MINI)
		draw_rect(mini, colour if about or _lit.is_empty() else colour.darkened(0.5))
		_word(mini.get_center(), CombatMoveTags.label(tag), 12, UiPalette.LIGHT_TEXT if about or _lit.is_empty() else UiPalette.LORE)
		x = mini.end.x + ARROW_GAP
		if index + 1 < ROW.size():
			var next: StringName = ROW[index + 1]
			var lit: bool = answer != 0 and ((tag == _lit and next == _marked) or (tag == _marked and next == _lit))
			var head := Vector2(x - 3.0, mini.get_center().y)
			draw_line(Vector2(mini.end.x + 2.0, head.y), head, LIT if lit else FAINT, 2.0 if lit else 1.0)
			draw_colored_polygon(PackedVector2Array([head + Vector2(2, 0), head + Vector2(-2, -3), head + Vector2(-2, 3)]), LIT if lit else FAINT)


## The vermilion seal struck onto the stroke.
func _stamp(centre: Vector2, word: String, shown: float) -> void:
	var text_size: int = GameTheme.text_size(18)
	if _font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x > PAIR_SIZE.x - 2 * PAIR_SEAL - 24:
		text_size = 12
	var wide: float = maxf(20.0, _font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x + 6.0)
	var grown: float = lerpf(1.5, 1.0, ease(shown, 0.35))
	draw_set_transform(centre, deg_to_rad(-8.0), Vector2(grown, grown))
	var seal := Rect2(Vector2(-wide, -20.0) * 0.5, Vector2(wide, 20.0))
	draw_rect(seal, BattleMovePlaque.VERMILION)
	draw_rect(seal.grow(-2.0), Color(UiPalette.LIGHT_TEXT, 0.55), false, 1.0)
	_word(Vector2.ZERO, word, text_size, UiPalette.LIGHT_TEXT)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
