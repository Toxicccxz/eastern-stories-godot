class_name BattleBeatChips
extends Control

## 战斗拍数 B (DECISIONS「战斗拍数」), 战斗界面第二轮 (DECISIONS「战斗界面 · 节拍条」): the player's
## beats this round (拍) as wooden slots lying in one groove above
## the moves, in exchange order from the left — a timeline, not a meter. A beat spent takes
## the colour and the one character of what it went on (the move's tag, a perform, an order);
## a move that cost two lies over its two slots as one long slot; one given up by 收势 or paid
## to busy is struck through with one ink stroke and greyed; a beat won slides in from the
## right as a gold-edged slot over feel.beat_chip_ms with where it came from (隙 / 压 / 连 / 讨 / 挡 / 蓄)
## written small in its corner. While the school can still win a beat this round a dashed gold slot
## stands after the others with how it is won written inside (set_earnable). The slot the
## player's next beat takes has a gold edge and a small triangle (set_cursor); pointing at a
## move lays its ghost over the slots it would take, red where the beats cannot pay
## (set_preview). Every value is the projection's (CombatRoundBeats) or the panel's; nothing
## here touches a rule.
##
## 节拍填格 (DECISIONS「节拍填格」): a move pressed holds its slots as spent from the press
## (`hold`) — the panel's fill plays over them — and the strip stays as it was until the fill is
## full (`release`): a beat resolved the next frame, or a round that closed with it, shows only
## then. The hold goes once the record has a beat there, a new round comes, or PENDING_SECONDS
## pass.

const CHIP := Vector2(96, 44)
const COMPACT_CHIP := Vector2(56, 28)
const GAP: float = 10.0
const COMPACT_GAP: float = 6.0
const PAD := Vector2(8, 5)
## Closed up the groove is lower (DECISIONS「小屏战斗场景过半」).
const COMPACT_PAD := Vector2(8, 3)
const SLIDE_PX: float = 24.0
const GROOVE := UiPalette.EBONY_SIDE
const FREE_FACE := Color("112723")
const FREE_LINE := UiPalette.PATINA
const INK := Color("1d1612")
const STRUCK := Color("5e5852")
const GOLD := UiPalette.LANTERN
const SOURCE_TEXT := Color("f2d27a")
const SHORT := Color("c0392b")
## What a spent beat is painted: the four tags, 平, a perform, an order, busy / wait.
const COLORS: Dictionary[StringName, Color] = {
	CombatMoveTags.QUICK: Color("177968"), CombatMoveTags.HEAVY: UiPalette.LACQUER,
	CombatMoveTags.FEINT: Color("865992"), CombatMoveTags.GUARD: Color("436d94"),
	CombatBeatRules.COST_PLAIN: Color("c9b48a"), CombatBeatRules.COST_STANCE: Color("7a6034"),
	CombatBeatRules.COST_EXERT: Color("7a6034"), CombatBeatRules.COST_ITEM: Color("7a6034"),
	CombatBeatRules.COST_FLEE: Color("7a6034"), CombatBeatRules.COST_CAST: Color("7a6034"),
	CombatBeatRules.COST_HOLD: Color("8e98a8"),
}
const PERFORM_COLOR := Color("d9a441")
## The one character on a spent slot.
const GLYPHS: Dictionary[StringName, String] = {
	CombatBeatRules.COST_STANCE: "势", CombatBeatRules.COST_EXERT: "功", CombatBeatRules.COST_ITEM: "物",
	CombatBeatRules.COST_FLEE: "逃", CombatBeatRules.COST_CAST: "法",
	# TRANSLATORS: the one character on a battle slot spent holding the blade (按刀, 鬼笠刀法).
	CombatBeatRules.COST_HOLD: "按",
}
const STRUCK_KEYS: Array[StringName] = [&"busy", &"wait", &"yielded"]
## A pressed move's slots wait this long at most for the record to show them spent.
const PENDING_SECONDS: float = 3.0
const FREE: StringName = &""
const YIELDED: StringName = &"yielded"

## The slots as last presented: each a key (what it went on; FREE for one still to spend,
## YIELDED for one given up), and which of them are won beats with their source; `_spans`
## the runs of slots one spending covers ([first, count]).
var _slots: Array[StringName] = []
var _spans: Array[Vector2i] = []
var _earned: Array[StringName] = []
var _base: int = 0
var _remaining: int = 0
## The dashed slot after the others and the words under it ("" none).
var _earnable: bool = false
var _earn_hint: String = ""
var _hint_lines: PackedStringArray
var _hint_width: float = 0.0
var _cursor: bool = false
## The ghost: how many slots, in what colour, whether the beats pay for it (0: none).
var _preview_cost: int = 0
var _preview_color: Color = Color.WHITE
var _preview_ok: bool = true
## The slide of the newest won slots: 1 lying in the groove, 0 off to the right.
var _slide: float = 1.0
var _sliding_from: int = 0
var _slide_tween: Tween
var _font: Font
var _compact: bool = false
## 节拍填格: a pressed move's slots before the record has them — from `_pending_first`,
## `_pending_count` long, on `_pending_key` — and how long they may still wait.
var _pending_first: int = -1
var _pending_count: int = 0
var _pending_key: StringName = FREE
var _pending_left: float = 0.0
## While a fill plays the strip stays as it was; the record's last look waits here ([beats,
## rules, chip_seconds], empty: none).
var _frozen: bool = false
var _latest: Array = []
## The last round's record as last looked at, and as it was at the press (another since: the
## round closed, the hold goes).
var _last_seen: CombatRoundBeats = null
var _hold_last: CombatRoundBeats = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = GameTheme.pixel_font()
	_fit()
	set_process(false)


## 节拍填格: a pressed move takes `cost` slots from the first free one on `key` now, before the
## round's record has them; returns [first, count], or [] when no slot is free or a press waits.
func hold(key: StringName, cost: int) -> Array[int]:
	if _pending_first >= 0:
		return []
	var first: int = _first_free()
	var count: int = mini(maxi(1, cost), _slots.size() - first)
	if count <= 0:
		return []
	_pending_first = first
	_pending_count = count
	_pending_key = key
	_pending_left = PENDING_SECONDS
	_frozen = true
	_hold_last = _last_seen
	set_process(true)
	queue_redraw()
	return [first, count]


## The slots a press holds that the record does not show yet (0: none).
func pending_count() -> int:
	return _pending_count if _pending_first >= 0 else 0


## Slot `index`'s rect (a run `count` long) in this control, as it lies still.
func slot_rect(index: int, count: int = 1) -> Rect2:
	var chip: Vector2 = _chip()
	var n: int = maxi(1, count)
	return Rect2(_slot_at(index, 2.0), Vector2(n * chip.x + (n - 1) * _gap(), chip.y))


## The fill is full: the strip takes the record's last look (a new round, the beat resolved).
func release() -> void:
	if not _frozen:
		return
	_frozen = false
	var latest: Array = _latest
	_latest = []
	if not latest.is_empty():
		present(latest[0], latest[1], latest[2], latest[3])


func frozen() -> bool:
	return _frozen


func _process(delta: float) -> void:
	_pending_left -= delta
	if _pending_left <= 0.0:
		_drop_pending()
		release()


func _drop_pending() -> void:
	_pending_first = -1
	_pending_count = 0
	_pending_key = FREE
	set_process(false)
	queue_redraw()


## A short screen: smaller slots.
func set_compact(on: bool) -> void:
	_compact = on
	_fit()
	queue_redraw()


## The beats as the projection has them (`rules` prices each spent key; a 重 covers two
## slots). `chip_seconds`: feel.beat_chip_ms, the slide of a beat won (0: at once).
## 节拍填格: `last` is the last round's record (a new one since a press: the round closed).
func present(beats: CombatRoundBeats, rules: CombatBeatRules, chip_seconds: float, last: CombatRoundBeats = null) -> void:
	if _frozen:
		_latest = [beats, rules, chip_seconds, last]
		return
	var round_passed: bool = _pending_first >= 0 and last != _hold_last
	_last_seen = last
	var slots: Array[StringName] = []
	var spans: Array[Vector2i] = []
	var earned: Array[StringName] = []
	var base: int = 0
	var remaining: int = 0
	if beats != null:
		base = beats.base
		remaining = beats.remaining
		earned = beats.earned.duplicate()
		var total: int = base + earned.size()
		for key: StringName in beats.spent:
			var first: int = slots.size()
			for _n: int in _chips_of(rules, key):
				if slots.size() < total:
					slots.append(key)
			if slots.size() > first:
				spans.append(Vector2i(first, slots.size() - first))
		for _n: int in beats.yielded:
			if slots.size() < total:
				spans.append(Vector2i(slots.size(), 1))
				slots.append(YIELDED)
		while slots.size() < total:
			slots.append(FREE)
	# A beat won since the last look slides in; a new round lies still.
	var fresh_round: bool = base != _base or slots.size() < _slots.size() or (not slots.is_empty() and _slots.size() > 0 and slots[0] == FREE and _slots[0] != FREE)
	if not fresh_round and earned.size() > _earned.size():
		_sliding_from = base + _earned.size()
		_start_slide(chip_seconds)
	elif fresh_round:
		_stop_slide()
	# 节拍填格: a press's hold goes once the record has a beat where it lies (priced as it ran:
	# a 重 that came to a wait is one slot), or with a new round.
	if _pending_first >= 0 and (fresh_round or round_passed or _spent_count(slots) > _pending_first):
		_drop_pending()
	_slots = slots
	_spans = spans
	_earned = earned
	_base = base
	_remaining = remaining
	_fit()
	queue_redraw()


## The dashed slot after the others while the school can still win a beat this round, with
## how it is won (`hint`, e.g. 对方打空得 1 手); false takes it away.
func set_earnable(on: bool, hint: String = "") -> void:
	if on == _earnable and hint == _earn_hint:
		return
	_earnable = on
	_earn_hint = hint
	_hint_lines = hint_lines(hint) if on else PackedStringArray()
	_fit()
	queue_redraw()


## Whether the slot the next beat takes shows it (the fight waits for the player).
func set_cursor(on: bool) -> void:
	if on != _cursor:
		_cursor = on
		queue_redraw()


## The ghost of a move pointed at: `cost` slots from the first free one in `key`'s colour
## (a tag or an order's key), red when the beats cannot pay. 0 clears it.
func set_preview(cost: int, key: StringName = FREE, ok: bool = true) -> void:
	_preview_cost = maxi(0, cost)
	_preview_color = _color_of(key)
	_preview_ok = ok
	queue_redraw()


func clear_preview() -> void:
	set_preview(0)


## The slots' keys in order (tests); the dashed slot is not one.
func slots() -> Array[StringName]:
	return _slots.duplicate()


func earnable() -> bool:
	return _earnable


func earn_hint() -> String:
	return _earn_hint if _earnable else ""


## The ghost now: [cost, ok] (tests).
func preview() -> Array:
	return [_preview_cost, _preview_ok]


func sliding() -> bool:
	return _slide < 1.0


func _chip() -> Vector2:
	return COMPACT_CHIP if _compact else CHIP


func _gap() -> float:
	return COMPACT_GAP if _compact else GAP


func _pad() -> Vector2:
	return pad_of(_compact)


## The groove's edge around the slots.
static func pad_of(compact: bool) -> Vector2:
	return COMPACT_PAD if compact else PAD


## How many slots are drawn: the beats and the dashed one (a ghost stays within them).
func _drawn_count() -> int:
	return maxi(2, _slots.size()) + (1 if _earnable else 0)


func _fit() -> void:
	var chip: Vector2 = _chip()
	var count: int = _drawn_count()
	var width: float = _pad().x * 2 + count * chip.x + maxf(0, count - 1) * _gap()
	# Only the dashed hint may grow. The real beats stay put for the flying plaque.
	_hint_width = chip.x
	if _earnable and _font != null:
		for line: String in _hint_lines:
			_hint_width = maxf(_hint_width, ceilf(_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x) + 8.0)
		width += _hint_width - chip.x
	custom_minimum_size = Vector2(width, chip.y + _pad().y * 2 + 2)


## How many slots a spent key covers: a tag's price (a 重 lies over two), an order's
## (perform/<id>, stance, exert, item, flee, cast), one for busy and a wait.
static func _chips_of(rules: CombatBeatRules, key: StringName) -> int:
	if rules == null or STRUCK_KEYS.has(key):
		return 1
	if not CombatBeatRules.perform_of(key).is_empty() or GLYPHS.has(key):
		return maxi(1, rules.cost_of_action(key))
	return maxi(1, rules.cost_of_tag(CombatMoveTags.NONE if key == CombatBeatRules.COST_PLAIN else key))


func _first_free() -> int:
	var shown: Array[StringName] = _shown_slots()
	var at: int = shown.find(FREE)
	return shown.size() if at < 0 else at


## How many slots from the left are spent or given up (the free ones follow them).
static func _spent_count(slots: Array[StringName]) -> int:
	var at: int = slots.find(FREE)
	return slots.size() if at < 0 else at


## The slots as drawn: the record's, with a press's hold over them.
func _shown_slots() -> Array[StringName]:
	var slots: Array[StringName] = _slots.duplicate()
	if _pending_first >= 0:
		for index: int in range(_pending_first, mini(_pending_first + _pending_count, slots.size())):
			slots[index] = _pending_key
	return slots


func _shown_spans() -> Array[Vector2i]:
	var spans: Array[Vector2i] = _spans.duplicate()
	if _pending_first >= 0:
		spans.append(Vector2i(_pending_first, mini(_pending_count, _slots.size() - _pending_first)))
	return spans


func _start_slide(seconds: float) -> void:
	_stop_slide()
	if seconds <= 0.0:
		return
	_slide = 0.0
	_slide_tween = create_tween()
	_slide_tween.tween_method(func(value: float) -> void:
		_slide = value
		queue_redraw(), 0.0, 1.0, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _stop_slide() -> void:
	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()
	_slide = 1.0
	_sliding_from = 0


func _slot_at(index: int, top: float) -> Vector2:
	return Vector2(_pad().x + index * (_chip().x + _gap()), top + _pad().y)


func _draw() -> void:
	var chip: Vector2 = _chip()
	var count: int = _drawn_count()
	var groove := Rect2(Vector2(0, 2), custom_minimum_size - Vector2(0, 2))
	draw_rect(groove, GROOVE)
	var size_px: int = 12 if _compact else GameTheme.text_size(18)
	# The free and given-up slots one by one; a spending's run as one long slot (a press's hold too).
	var shown: Array[StringName] = _shown_slots()
	var covered: Dictionary[int, bool] = {}
	for span: Vector2i in _shown_spans():
		var key: StringName = shown[span.x]
		var at: Vector2 = _slot_at(span.x, groove.position.y)
		var width: float = span.y * chip.x + (span.y - 1) * _gap()
		_draw_slot(Rect2(at, Vector2(width, chip.y)), key, span.x, size_px, span.y)
		for n: int in span.y:
			covered[span.x + n] = true
	for index: int in shown.size():
		if covered.has(index):
			continue
		_draw_slot(Rect2(_slot_at(index, groove.position.y), chip), shown[index], index, size_px)
	var dashed_at: int = _slots.size()
	if _earnable:
		var rect := Rect2(_slot_at(dashed_at, groove.position.y), Vector2(_hint_width, chip.y))
		_draw_dashed(rect, Color(GOLD, 0.55))
		if not _earn_hint.is_empty() and _font != null:
			# How it is won, inside the slot in two short lines (对方打空 / 得 1 拍).
			var first_y: float = rect.get_center().y - (_hint_lines.size() - 1) * 7.0 + 4.0
			for n: int in _hint_lines.size():
				_draw_centered(_hint_lines[n], Vector2(rect.get_center().x, first_y + n * 14.0), 12, SOURCE_TEXT, _hint_width - 8.0)
	if _cursor:
		var next: int = _first_free()
		if next < _slots.size():
			var rect := Rect2(_slot_at(next, groove.position.y), chip)
			_frame(rect.grow(1), GOLD, 2.0)
			var tip := Vector2(rect.get_center().x, rect.position.y + 1)
			draw_colored_polygon(PackedVector2Array([tip + Vector2(-6, -7), tip + Vector2(6, -7), tip]), GOLD)
	if _preview_cost > 0 and not _preview_ok:
		var start: int = _first_free()
		var reach: int = clampi(_preview_cost, 1, maxi(1, count - start))
		var rect := Rect2(_slot_at(start, groove.position.y), Vector2(reach * chip.x + (reach - 1) * _gap(), chip.y))
		if start >= count:
			return
		if _earnable and start + reach == count:
			rect.size.x += _hint_width - chip.x
		draw_rect(rect, Color(SHORT, 0.35))
		_frame(rect, SHORT.lightened(0.28), 2.0)


func _frame(rect: Rect2, colour: Color, thickness: float) -> void:
	var cut: float = 4.0 if _compact else 7.0
	var rim: PackedVector2Array = BattleMovePlaque.cut_box(rect, cut, cut)
	rim.append(rim[0])
	draw_polyline(rim, colour, thickness)


## A free beat always names its position. When pointed, colour only what the move
## will use. A bonus beat carries the school mark in place of the number.
func _draw_open(rect: Rect2, index: int, alpha: float, won: bool, source: String) -> void:
	var first: int = _first_free()
	var using: bool = _preview_ok and _preview_cost > 0 and index < first + _preview_cost
	var lit: bool = using or (_cursor and index == first and _preview_cost == 0)
	var ink: Color = UiPalette.BUTTON_SIDE if lit else UiPalette.LORE.lightened(0.22)
	var edge: Color = UiPalette.BUTTON_GOLD if lit or won else FREE_LINE
	var face: Color = UiPalette.BUTTON_GOLD if lit else FREE_FACE
	var cut: float = 4.0 if _compact else 7.0
	var shadow: Color = face.darkened(0.3)
	draw_polygon(BattleMovePlaque.cut_box(rect, cut, cut), PackedColorArray([
		Color(face, alpha), Color(face, alpha), Color(face, alpha), Color(shadow, alpha),
		Color(shadow, alpha), Color(shadow, alpha), Color(shadow, alpha), Color(face, alpha),
	]))
	_frame(rect, Color(edge, alpha), 1.0)
	if _font == null:
		return
	var r: float = 8.0 if _compact else 14.0
	var at := Vector2(rect.position.x + r + (4 if _compact else 7), rect.get_center().y)
	var seal: Color = (_preview_color if using else UiPalette.BUTTON_SIDE) if lit else FREE_LINE.darkened(0.55)
	draw_circle(at, r, Color(seal, alpha))
	draw_arc(at, r, 0, TAU, 24, Color(edge, alpha))
	var mark: String = source if not source.is_empty() else str(index + 1)
	var px: int = 12 if _compact else 18
	_draw_centered(mark, at + Vector2.DOWN * float(px) * 0.35, px, Color(UiPalette.BUTTON_LIT, alpha), 2.0 * r)
	# TRANSLATORS: one beat slot: committed on preview, saved for later, or free.
	var label: String = tr("将用") if using else (tr("保留") if _preview_cost > 0 and _preview_ok else tr("可用"))
	var room: float = rect.end.x - at.x - r - 3.0
	if _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px = 12
	_draw_centered(label, Vector2(at.x + r + room * 0.5, at.y + float(px) * 0.35), px, Color(ink, alpha), room)


## One slot (or a run of them, `rect` as wide): free, spent, given up, won.
func _draw_slot(rect: Rect2, key: StringName, index: int, size_px: int, count: int = 1) -> void:
	var alpha: float = 1.0
	var won: bool = index + count > _base
	var word: String = ""
	if won:
		var source: StringName = _earned[maxi(index - _base, 0)] if not _earned.is_empty() else &""
		word = CombatSchoolSkeleton.EARN_LABELS.get(source, "")
		if not word.is_empty():
			word = TranslationServer.translate(word)
	if won and index >= _sliding_from and _slide < 1.0:
		rect.position.x += (1.0 - _slide) * SLIDE_PX
		alpha = _slide
	if key == FREE:
		_draw_open(rect, index, alpha, won, word)
		return
	var struck: bool = STRUCK_KEYS.has(key)
	var face: Color = FREE_FACE
	var glyph: String = ""
	if struck:
		face = STRUCK
	elif key != FREE:
		face = _color_of(key)
		glyph = _glyph_of(key)
	var cut: float = 4.0 if _compact else 7.0
	draw_colored_polygon(BattleMovePlaque.cut_box(rect, cut, cut), Color(face, alpha))
	if not struck:
		_frame(rect, Color(face.lightened(0.38), alpha), 1.0)
		draw_line(rect.position + Vector2(cut, rect.size.y - 2), rect.end - Vector2(cut, 2), Color(INK, 0.35 * alpha), 2.0)
	if won:
		_frame(rect, Color(GOLD, alpha), 2.0)
	if struck:
		draw_line(rect.position + Vector2(4, rect.size.y - 4), rect.position + Vector2(rect.size.x - 4, 4), Color(INK, alpha), 2.0)
	if not glyph.is_empty() and _font != null:
		_draw_centered(glyph, Vector2(rect.get_center().x, rect.get_center().y + size_px * 0.35), size_px, Color(UiPalette.BONE, alpha))
	if won and not word.is_empty() and _font != null:
		# Where it came from, small in the slot's top corner (隙 / 压 / 连 / 讨 / 挡 / 蓄).
		var width: float = minf(rect.size.x * 0.35, _font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x)
		draw_string(_font, Vector2(rect.end.x - width - 5, rect.position.y + 13), word, HORIZONTAL_ALIGNMENT_LEFT, width, 12, Color(SOURCE_TEXT, alpha))


## Prefer the gain (对方打空 / 得 1 拍), then the word break nearest the middle.
static func hint_lines(hint: String) -> PackedStringArray:
	var at: int = hint.rfind(TranslationServer.translate("得"))
	if at <= 0:
		var middle: int = hint.length() / 2
		var distance: int = hint.length()
		at = middle
		for i: int in range(1, hint.length()):
			if (hint[i] == " " or hint[i - 1] == "，") and absi(i - middle) < distance:
				at = i
				distance = absi(i - middle)
	return PackedStringArray([hint.left(at).strip_edges(), hint.substr(at).strip_edges()])


func _draw_dashed(rect: Rect2, color: Color) -> void:
	var dash: float = 5.0
	for side: Array in [[rect.position, Vector2(rect.end.x, rect.position.y)], [Vector2(rect.position.x, rect.end.y), rect.end],
			[rect.position, Vector2(rect.position.x, rect.end.y)], [Vector2(rect.end.x, rect.position.y), rect.end]]:
		var from: Vector2 = side[0]
		var to: Vector2 = side[1]
		var length: float = from.distance_to(to)
		var step: float = 0.0
		while step < length:
			draw_line(from.lerp(to, step / length), from.lerp(to, minf(step + dash, length) / length), color, 1.0)
			step += dash * 2.0


func _draw_centered(text: String, baseline_centre: Vector2, size_px: int, color: Color, limit: float = -1.0) -> void:
	var width: float = limit if limit > 0 else _chip().x - 4.0
	draw_string(_font, Vector2(baseline_centre.x - width * 0.5, baseline_centre.y), text, HORIZONTAL_ALIGNMENT_CENTER, width, size_px, color)


## A spent key's colour and its one character (the fill carries them).
static func color_of(key: StringName) -> Color:
	return _color_of(key)


static func glyph_of(key: StringName) -> String:
	return _glyph_of(key)


static func _color_of(key: StringName) -> Color:
	if not CombatBeatRules.perform_of(key).is_empty():
		return PERFORM_COLOR
	return COLORS.get(key, COLORS[CombatBeatRules.COST_PLAIN])


static func _glyph_of(key: StringName) -> String:
	var function_id: StringName = CombatBeatRules.perform_of(key)
	if not function_id.is_empty():
		var perform: PerformFunction = SpecialFunctions.perform(function_id)
		var label: String = "" if perform == null else TranslationServer.translate(perform.label)
		var name: String = CombatActionDefinition.name_in(label)
		return name.left(1) if not name.is_empty() else TranslationServer.translate("绝")
	if GLYPHS.has(key):
		return TranslationServer.translate(GLYPHS[key])
	return CombatMoveTags.label(CombatMoveTags.NONE if key == CombatBeatRules.COST_PLAIN else key)
