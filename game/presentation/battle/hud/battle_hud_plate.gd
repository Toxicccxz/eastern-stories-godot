class_name BattleHudPlate
extends BattleHudPaint

## 战斗界面重做 包 2: one side's plate in a corner of the screen (计划二: 左上「我」, 右上
## 「他」) — the face on a blot of ink, 气 as one brush stroke with its number, 内力 a thin line
## under it, the round's beats as diamonds; 精 and 神 only once they have dropped, the conditions
## as small signs under the face; by the other's name the forecast's seal. What a blow takes off
## the 气 goes white first and drains a moment later, what wounds have taken off its top lies
## darker and cracked, what is mended shows a gold line; near death the stroke reddens and shakes.
## Nothing here is pressed: what each part means is on its hover.

const BAR_X: float = 134.0
const BAR_W: float = 372.0
const BEAT_X: float = 142.0
const BEAT_STEP: float = 40.0
const BEAT_Y: float = 108.0
const FREE: StringName = &""
const YIELDED: StringName = &"yielded"
## Beats that went on nothing of the fighter's choosing: struck through.
const STRUCK: Array[StringName] = [&"busy", &"wait", &"yielded"]
## A pressed move's beats wait this long at most for the round's record to show them.
const PENDING_SECONDS: float = 3.0
const NEAR_DEATH: float = 0.25
const ORDER_SIGNS: Dictionary[StringName, StringName] = {
	CombatBeatRules.COST_STANCE: &"sign:stance.attack", CombatBeatRules.COST_EXERT: &"sign:order.exert",
	CombatBeatRules.COST_FLEE: &"sign:order.flee", CombatBeatRules.COST_CAST: &"sign:order.cast",
	CombatBeatRules.COST_HOLD: &"sign:order.hold",
}

var right: bool = false
var now: float = 0.0
var who: BattleParticipantProjection
var bust: Texture2D
var beats: CombatRoundBeats
var rules: CombatBeatRules
## The dashed beat after the others while the school can still win one this round, and how.
var earnable: bool = false
var earn_hint: String = ""
## The pointed move's price on the free beats (0: none) in its tag's colour.
var preview_cost: int = 0
var preview_tag: StringName = &""
## The won beat a stop is about (连战's 得拍 / 蓄满): rays round the newest one.
var mark_won: bool = false
## A stop about the fighter's own danger (危急): the plate pulses red.
var mark_low: bool = false
var _slots: Array[StringName] = []
var _earned: int = 0
var _base: int = 0
var _earned_at: float = -9.0
## Slot → when the tile flying to it lands (until then it is a hollow).
var _landing: Dictionary[int, float] = {}
## Presses the round's record does not show yet: [first slot, count, key, seconds left].
var _holds: Array[Array] = []
var _last_seen: CombatRoundBeats
var _shown: float = -1.0
var _lagged: float = -1.0
var _struck_at: float = -9.0
var _owed_at: float = -1.0
## Whether a blow at this one is still to be told or to land: its loss waits for that, however long.
var blow_due: bool = false
var _settled_at: float = -9.0
var _mended_at: float = -9.0
var _mended_from: float = 0.0
var _tips: Dictionary[StringName, Tip] = {}
## The 气 as the finished fight left them (its last blow may come after the last look).
var _final: BattleResourceProjection
var _name_px: int = 30
var _name_wide: float = 0.0


## What a part of the plate says when pointed at, in lines.
class Tip extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED

	func _make_custom_tooltip(for_text: String) -> Object:
		return BattleHudPaint.hover_of(for_text, self)


func _init() -> void:
	super()
	size = CANVAS
	for key: StringName in [&"face", &"bars", &"forecast", &"conditions", &"beats"]:
		var tip := Tip.new()
		tip.name = "Tip%s" % String(key).capitalize()
		add_child(tip)
		_tips[key] = tip


func mx(x: float) -> float:
	return CANVAS.x - x if right else x


## A rect given as the left plate has it, where this one has it.
func _mirrored(rect: Rect2) -> Rect2:
	return Rect2(CANVAS.x - rect.end.x, rect.position.y, rect.size.x, rect.size.y) if right else rect


## Where the parts `keys` (face, bars, forecast, conditions, beats) stand on the screen, as one
## rectangle; empty when none is shown (新手提示 points at them).
func part_rect(keys: Array[StringName]) -> Rect2:
	var found := Rect2()
	for key: StringName in keys:
		var tip: Tip = _tips.get(key)
		if tip != null and tip.is_visible_in_tree() and tip.size.x > 0.0:
			found = tip.get_global_rect() if not found.has_area() else found.merge(tip.get_global_rect())
	return found


func beat_at(index: int) -> Vector2:
	return Vector2(mx(BEAT_X + BEAT_STEP * index), BEAT_Y)


func present(value: BattleParticipantProjection, p_bust: Texture2D, p_beats: CombatRoundBeats, p_rules: CombatBeatRules, last: CombatRoundBeats = null) -> void:
	var changed: bool = who == null or value == null or who.participant_id != value.participant_id
	who = value
	_final = null
	bust = p_bust
	rules = p_rules
	visible = value != null
	if value == null:
		return
	if changed:
		_shown = float(value.vitality.current)
		_lagged = _shown
		_struck_at = -9.0
		_owed_at = -1.0
		_settled_at = -9.0
		_mended_at = -9.0
		_slots.clear()
		_landing.clear()
		_holds.clear()
		_earned = 0
		_base = 0
	_present_beats(p_beats, last)
	_fit_name()
	_present_tips()
	queue_redraw()


func _present_beats(p_beats: CombatRoundBeats, last: CombatRoundBeats) -> void:
	var round_passed: bool = last != _last_seen
	_last_seen = last
	beats = p_beats
	var slots: Array[StringName] = []
	var earned: int = 0
	var base: int = 0
	if p_beats != null:
		base = p_beats.base
		earned = p_beats.earned.size()
		var total: int = base + earned
		for key: StringName in p_beats.spent:
			for _n: int in _slots_of(rules, key):
				if slots.size() < total:
					slots.append(key)
		for _n: int in p_beats.yielded:
			if slots.size() < total:
				slots.append(YIELDED)
		while slots.size() < total:
			slots.append(FREE)
	# A beat won since the last look comes in lit; a new round lies still.
	var fresh_round: bool = base != _base or slots.size() < _slots.size() or (not slots.is_empty() and not _slots.is_empty() and slots[0] == FREE and _slots[0] != FREE)
	if fresh_round:
		_landing.clear()
	elif earned > _earned:
		_earned_at = now
	# A press's hold goes once the record has a beat where it lies, or with a new round.
	var spent: int = spent_count(slots)
	for index: int in range(_holds.size() - 1, -1, -1):
		if fresh_round or round_passed or spent > int(_holds[index][0]):
			_holds.remove_at(index)
	_slots = slots
	_earned = earned
	_base = base


## How many slots from the left are spent or given up (the free ones follow them).
static func spent_count(slots: Array[StringName]) -> int:
	var at: int = slots.find(FREE)
	return slots.size() if at < 0 else at


## The slots as drawn: the record's, with the presses it does not show yet over them.
func shown_slots() -> Array[StringName]:
	var slots: Array[StringName] = _slots.duplicate()
	for held: Array in _holds:
		for index: int in range(int(held[0]), mini(int(held[0]) + int(held[1]), slots.size())):
			slots[index] = held[2]
	return slots


## 飞牌盖印: a pressed move takes `cost` beats from the first free one on `key` now, before the
## round's record has them; its tile lands there in `lands_in` seconds. [first, count], or []
## when no beat is free.
func hold(key: StringName, cost: int, lands_in: float) -> Array[int]:
	var shown: Array[StringName] = shown_slots()
	var first: int = shown.find(FREE)
	if first < 0:
		return []
	var count: int = mini(maxi(1, cost), shown.size() - first)
	_holds.append([first, count, key, PENDING_SECONDS])
	for index: int in count:
		_landing[first + index] = now + lands_in
	return [first, count]


## A new fight: nothing of the last one is carried into it (the same fighter's 气, changed in
## between, would be told as a blow or a mend).
func forget() -> void:
	who = null


## The fight is over: the 气 it left them with.
func show_final(vitality: CharacterResourceState) -> void:
	_final = BattleResourceProjection.new(vitality.current, vitality.effective, vitality.maximum)


func _vital() -> BattleResourceProjection:
	return _final if _final != null else who.vitality


## The slots as the round's record has them (shown_slots(): with the presses it lacks yet).
func record_slots() -> Array[StringName]:
	return _slots.duplicate()


## Beats the record already shows, spent without a press here (the fight left to run): their
## tile lands on them in `lands_in` seconds (0: stamped now).
func landing(first: int, count: int, lands_in: float) -> void:
	for index: int in count:
		_landing[first + index] = now + lands_in


## The beats a press holds that the record does not show yet.
func pending_count() -> int:
	var count: int = 0
	for held: Array in _holds:
		count += int(held[1])
	return count


## The blow has landed on the screen: the 气 falls to what it is now, the face jolts.
func struck() -> void:
	if who == null:
		return
	_struck_at = now
	_shown = float(_vital().current)
	_owed_at = -1.0
	_settled_at = now


## Whether a blow's loss still waits for its moment on the screen.
func owes() -> bool:
	return _owed_at >= 0.0


func tick(p_now: float, delta: float) -> void:
	now = p_now
	if who == null:
		return
	var hp: float = float(_vital().current)
	if _shown < 0.0:
		_shown = hp
		_lagged = hp
	if hp < _shown - 0.5:
		# A wound waits for its blow to land on the screen (with none on its way, a moment at most).
		if now - _settled_at < 0.5:
			_shown = hp
		elif _owed_at < 0.0 or blow_due:
			_owed_at = now
		elif now - _owed_at > 0.8:
			struck()
	elif hp > _shown:
		if hp - _shown >= 1.0:
			_mended_at = now
			_mended_from = _shown
		_shown = hp
		_lagged = maxf(_lagged, hp)
		_owed_at = -1.0
	if now - _struck_at > seconds("lag_ms", 400.0):
		_lagged = move_toward(_lagged, _shown, delta * maxf(40.0, absf(_lagged - _shown) * 3.0))
	for index: int in range(_holds.size() - 1, -1, -1):
		_holds[index][3] = float(_holds[index][3]) - delta
		if float(_holds[index][3]) <= 0.0:
			_holds.remove_at(index)
	queue_redraw()


func _fit_name() -> void:
	var title: String = who.fighter_name()
	_name_px = 30
	_name_wide = bf.get_string_size(title, L, -1, _name_px).x
	while _name_wide > 330.0 and _name_px > 18:
		_name_px -= 4
		_name_wide = bf.get_string_size(title, L, -1, _name_px).x


func _forecast_at() -> Vector2:
	return Vector2(mx(BAR_X + 6.0 + _name_wide + 26.0), 27.0)


func _conditions() -> Array[StringName]:
	var signs: Array[StringName] = []
	for id: StringName in who.conditions:
		var sign: StringName = BattleConditionTags.sign_of(id)
		if not sign.is_empty() and not signs.has(sign):
			signs.append(sign)
	return signs


func _present_tips() -> void:
	var mine: bool = not right
	var face: Tip = _tips[&"face"]
	face.position = _mirrored(Rect2(12, 4, 116, 116)).position
	face.size = Vector2(116, 116)
	var said := PackedStringArray([who.fighter_name()])
	if not who.style_word.is_empty():
		said.append(who.style_word)
	face.tooltip_text = "\n".join(said)
	var bars: Tip = _tips[&"bars"]
	var bar_box: Rect2 = _mirrored(Rect2(BAR_X, 42, BAR_W + 60.0, 50))
	bars.position = bar_box.position
	bars.size = bar_box.size
	var lines := PackedStringArray([BattleWords.track_line(&"vitality", _vital())])
	if mine:
		lines.append_array([BattleWords.track_line(&"essence", who.essence), BattleWords.track_line(&"spirit", who.spirit)])
		lines.append(BattleWords.force_line(who.force.current, who.force.maximum))
		lines.append(BattleWords.power_line(&"force"))
		for shown: Array in [[who.show_enforce, &"enforce"], [who.show_mana, &"mana"], [who.show_atman, &"atman"]]:
			if shown[0]:
				lines.append(BattleWords.power_line(shown[1]))
	bars.tooltip_text = "\n".join(lines)
	var forecast: Tip = _tips[&"forecast"]
	forecast.visible = right and who.strength >= 0
	if forecast.visible:
		forecast.position = _forecast_at() - Vector2(18, 18)
		forecast.size = Vector2(36, 36)
		forecast.tooltip_text = who.strength_line if not who.strength_line.is_empty() else CombatForecast.verdict_word(who.strength)
	var conditions: Tip = _tips[&"conditions"]
	var signs: Array[StringName] = _conditions()
	conditions.visible = not signs.is_empty()
	if conditions.visible:
		var box: Rect2 = _mirrored(Rect2(14, 120, 40.0 * signs.size(), 40))
		conditions.position = box.position
		conditions.size = box.size
		conditions.tooltip_text = "\n".join(BattleConditionTags.descriptions(who.conditions))
	var row: Tip = _tips[&"beats"]
	row.visible = beats != null and not _slots.is_empty()
	if row.visible:
		var count: int = _slots.size() + (1 if earnable else 0)
		var box: Rect2 = _mirrored(Rect2(BEAT_X - 20.0, BEAT_Y - 20.0, BEAT_STEP * count, 40))
		row.position = box.position
		row.size = box.size
		var told := PackedStringArray()
		for index: int in beats.spent.size():
			var line: String = BattleWords.beat_line(beats, index)
			if not line.is_empty():
				told.append(line)
		if earnable and not earn_hint.is_empty():
			told.append(earn_hint)
		if beats.remaining > 0 or told.is_empty():
			told.append(BattleWords.beats_left(beats.remaining))
		row.tooltip_text = "\n".join(told)


func _draw() -> void:
	ci = get_canvas_item()
	if who == null:
		return
	var since: float = now - _struck_at
	var jolt: float = jolt_of(since, 6.0)
	var key: String = "R" if right else "L"
	var most: float = maxf(1.0, float(_vital().maximum))
	var share: float = clampf(_shown / most, 0.0, 1.0)
	var dying: bool = share < NEAR_DEATH and who.available
	if mark_low or dying:
		glow(Vector2(mx(250.0), 70.0), 300.0, Color(0.9, 0.12, 0.06, 0.22 + 0.12 * sin(now * 6.0)))
	# The ink the face sits on, and the long stroke the 气 is written in.
	blot(Vector2(mx(70.0), 64.0), 50.0, key + "blot", INKED, right)
	var bed: Stroke = stroke_of(key + "bed", 476.0, 42.0, 110.0, 0)
	lay(bed, Vector2(mx(100.0) - (bed.w if right else 0.0), 44.0), 0.0, bed.w, INKED, right)
	_draw_vitality(key, most, share, since, dying)
	if not right:
		_draw_powers()
	# The name, and the 气 left as a number at the stroke's end.
	var title: String = who.fighter_name()
	var name_at := Vector2(mx(BAR_X + 6.0) - (_name_wide if right else 0.0), 38.0)
	draw_string_outline(bf, name_at, title, L, -1, _name_px, 6, Color(BLACK, 0.85))
	draw_string(bf, name_at, title, L, -1, _name_px, PAPER)
	var number: String = str(maxi(0, roundi(_shown)))
	if right:
		txt(Vector2(CANVAS.x - BAR_X - BAR_W - 10.0 - 80.0, 65.0), number, 18, GOLD_PALE, R, 80.0, 6)
	else:
		txt(Vector2(BAR_X + BAR_W + 10.0, 65.0), number, 18, GOLD_PALE, L, -1.0, 6)
	if right and who.strength >= 0:
		_draw_forecast()
	_draw_face(jolt, since)
	var signs: Array[StringName] = _conditions()
	for index: int in signs.size():
		var c := Vector2(mx(34.0 + 40.0 * index), 140.0)
		draw_circle(c, 18.0, BLACK)
		draw_circle(c, 16.0, Color("2a1d17"))
		sign_at(c, signs[index])
	_draw_beats()


func _draw_vitality(key: String, most: float, share: float, since: float, dying: bool) -> void:
	var s: Stroke = stroke_of(key + "hp", BAR_W, 22.0, 12.0, 1)
	var at := Vector2(mx(BAR_X) - (s.w if right else 0.0), 54.0)
	if dying:
		at += Vector2(sin(now * 47.0) * 1.2, cos(now * 39.0) * 0.8)
	lay(s, at, 0.0, s.w, bar_colour("empty"), right)
	var cap: float = clampf(float(_vital().effective) / most, 0.0, 1.0)
	if cap < 0.995:
		lay(s, at, cap * s.w, s.w, bar_colour("worn"), right)
	var was: float = clampf(_lagged / most, 0.0, 1.0)
	if was > share:
		lay(s, at, share * s.w, was * s.w, Color(bar_colour("lost"), 0.96), right)
	var colour: Color = bar_colour("vitality")
	if dying:
		# (In steps: the stroke's cuts are kept, and a pulse's steps come round again.)
		colour = colour.lerp(Color("ff3b2a"), snappedf(0.6 + 0.4 * sin(now * 9.0), 0.1))
	lay(s, at, 0.0, share * s.w, colour.darkened(0.06), right)
	var top: Stroke = stroke_of(key + "hi", BAR_W, 8.0, 26.0, 1)
	lay(top, at + Vector2(0.0, 1.0), 0.0, share * top.w - 13.0, Color(colour.lightened(0.3), 0.8), right)
	if since < 0.25:
		lay(s, at, 0.0, share * s.w, Color(1, 1, 1, 0.8 * (1.0 - since / 0.25)), right)
	# What was just mended: a gold line over it.
	var mended: float = now - _mended_at
	if mended < 0.9:
		var from: float = clampf(_mended_from / most, 0.0, 1.0)
		lay(top, at + Vector2(0.0, 7.0), from * top.w, share * top.w, Color(GOLD_PALE, 1.0 - mended / 0.9), right)
	rule(Vector2(mx(BAR_X - 8.0), 50.0), BAR_W + 14.0, Color(GOLD_PALE, 0.75), 1.0, 31 if right else 17, right)
	# The wounds: cracks over what they have taken off the top.
	if cap < 0.995:
		var rng := RandomNumberGenerator.new()
		rng.seed = 31 if right else 5
		var x: float = BAR_X + cap * BAR_W + 7.0
		while x < BAR_X + BAR_W - 8.0:
			var from := Vector2(x, 55.0 + rng.randf() * 5.0)
			for k: int in 2 + rng.randi() % 3:
				var to := from + Vector2(rng.randf_range(-6.0, 6.0), rng.randf_range(4.0, 7.5))
				draw_line(Vector2(mx(from.x), from.y), Vector2(mx(to.x), to.y), Color(BLACK, 0.8), 1.5)
				if k == 1 and rng.randf() < 0.5:
					draw_line(Vector2(mx(from.x), from.y), Vector2(mx(from.x + rng.randf_range(5.0, 9.0)), from.y + rng.randf_range(-1.0, 4.0)), Color(BLACK, 0.7), 1.0)
				from = to
			x += rng.randf_range(14.0, 34.0)


## 内力 under the 气; 精 and 神 only once they have dropped (the player's own plate).
func _draw_powers() -> void:
	if who.force.maximum > 0:
		rule(Vector2(mx(BAR_X + 4.0), 82.0), 214.0, Color(0.0, 0.0, 0.0, 0.55), 1.0, 9, right)
		rule(Vector2(mx(BAR_X + 4.0), 82.0), 214.0, bar_colour("force"), clampf(float(who.force.current) / float(who.force.maximum), 0.0, 1.0), 9, right)
	var x: float = maxf(292.0, BEAT_X + BEAT_STEP * (_slots.size() + (1 if earnable else 0)) + 8.0)
	var y: float = 100.0
	for entry: Array in [[who.essence, "essence"], [who.spirit, "spirit"]]:
		var track: BattleResourceProjection = entry[0]
		if track.maximum > 0 and track.current < track.maximum:
			rule(Vector2(mx(x), y), 150.0, Color(0, 0, 0, 0.55), 1.0, int(y), right)
			rule(Vector2(mx(x), y), 150.0, bar_colour(String(entry[1])), clampf(float(track.current) / float(track.maximum), 0.0, 1.0), int(y), right)
			y += 12.0


## How the fight is likely to go, by the other's name: one small seal.
func _draw_forecast() -> void:
	var c: Vector2 = _forecast_at()
	var key: String = String(CombatForecast.Verdict.find_key(who.strength)).to_lower()
	var ring := Color(String((look().get("forecast", {}) as Dictionary).get(key, "e9bf3f")))
	draw_circle(c, 17.0, BLACK)
	draw_circle(c, 15.0, ring)
	draw_circle(c, 12.0, Color("1c1512"))
	sign_at(c, BattlePictures.verdict_sign(who.strength), 32.0, Color.WHITE, GOLD_PALE, Color("7a5a2a"), ring)


func _draw_face(jolt: float, since: float) -> void:
	var face: Rect2 = _mirrored(Rect2(12.0, 4.0, 116.0, 116.0))
	face.position.x += jolt
	var tint: Color = Color.WHITE if who.available else Color(0.55, 0.52, 0.5)
	if bust != null:
		draw_texture_rect(bust, face, false, tint)
		if reddens(since):
			draw_texture_rect(bust, face, false, Color(1.0, 0.25, 0.15, 0.6 * (1.0 - since / 0.3)))
	else:
		# No portrait drawn for this one: the first character of its name on the blot.
		word(face.get_center() + Vector2(0, 4), who.fighter_name().left(1), 40, Color(PAPER, tint.r), 6, Color(BLACK, 0.85), bf)


func _draw_beats() -> void:
	var shown: Array[StringName] = shown_slots()
	var left: int = shown.count(FREE)
	var short: bool = preview_cost > left
	var free_seen: int = 0
	for index: int in shown.size():
		var c: Vector2 = beat_at(index)
		var key: StringName = shown[index]
		if key == FREE:
			var fresh: float = 0.0
			if index >= _base and index == shown.size() - 1 and now - _earned_at < 0.7:
				fresh = 1.0 - (now - _earned_at) / 0.7
			_beat_free(c, fresh, preview_cost > 0 and free_seen < preview_cost, short, index)
			free_seen += 1
		else:
			_beat_spent(c, key, index)
	if earnable:
		_beat_earn(beat_at(shown.size()))


func _beat_free(c: Vector2, fresh: float, previewed: bool, short: bool, index: int) -> void:
	var pop: float = fresh * fresh
	var at: Vector2 = c + Vector2((-1.0 if right else 1.0) * 24.0 * pop, 0.0)
	if fresh > 0.0:
		glow(at, 30.0 + 70.0 * (1.0 - fresh), Color(1.0, 0.95, 0.7, 0.9 * fresh))
	var r: float = 15.0 * (1.0 + 0.7 * pop)
	var pulse: float = 0.5 + 0.5 * sin(now * 3.2)
	glow(at, 26.0 + 6.0 * pulse, Color(GOLD_PALE, 0.35 + 0.25 * pulse))
	diamond(at, r + 3.0, BLACK)
	diamond(at, r, GOLD)
	diamond(at + Vector2(0, -1), r - 5.0, GOLD_PALE)
	if previewed:
		# What the pointed move would take: its colour over the beat (red: the beats cannot pay).
		var colour: Color = RED if short else bright(preview_tag)
		diamond(at, r + 6.0, Color(colour, 0.5 + 0.3 * sin(now * 7.0)))
		diamond(at, r + 2.0, BLACK)
		diamond(at, r - 1.0, colour)
	if mark_won and index == _slots.size() - 1 and index >= _base:
		for k: int in 8:
			var angle: float = TAU * k / 8.0 + 0.3 + now * 0.5
			var dir := Vector2(cos(angle), sin(angle))
			var side := Vector2(-dir.y, dir.x)
			draw_colored_polygon(PackedVector2Array([at + dir * 26.0 + side * 3.0, at + dir * (40.0 + 8.0 * (k % 2)), at + dir * 26.0 - side * 3.0]), GOLD_PALE)


func _beat_spent(c: Vector2, key: StringName, index: int) -> void:
	var r: float = 15.0
	if _landing.has(index):
		var since: float = now - float(_landing[index])
		if since < 0.0:
			# Its tile is still on the way: a hollow waits for the stamp.
			diamond(c, r + 3.0, BLACK)
			diamond(c, r, WELL)
			return
		r *= 1.0 + 0.7 * exp(-since * 9.0)
		if since < 0.5:
			glow(c, 30.0 + 90.0 * since, Color(_beat_colour(key), 0.9 * (1.0 - since / 0.5)))
	if STRUCK.has(key):
		diamond(c, r + 3.0, BLACK)
		diamond(c, r, Color("5e5852"))
		diamond(c, r - 4.0, Color("3d3833"))
		draw_line(c + Vector2(-7, 7), c + Vector2(7, -7), Color(BLACK, 0.8), 2.0)
		return
	var colour: Color = _beat_colour(key)
	diamond(c, r + 3.0, BLACK)
	diamond(c, r, colour)
	diamond(c + Vector2(0, -2), r - 4.0, colour.lightened(0.18))
	if worded():
		var words: String = CombatMoveTags.label(_tag_of(key)) if _is_move(key) else BattleWords.beat_glyph(key)
		word(c + Vector2(0, -0.5), words, 12, LIGHT, 3, Color(BLACK, 0.7))
	else:
		var sign: StringName = BattlePictures.tag_sign(_tag_of(key)) if _is_move(key) else ORDER_SIGNS.get(key, &"")
		if not sign.is_empty():
			sign_at(c, sign, 16.0, Color.WHITE, LIGHT, Color(LIGHT, 0.7), LIGHT)


static func _is_move(key: StringName) -> bool:
	return key == CombatBeatRules.COST_PLAIN or CombatMoveTags.ALL.has(key)


static func _tag_of(key: StringName) -> StringName:
	return CombatMoveTags.NONE if key == CombatBeatRules.COST_PLAIN else key


## What a spent beat is painted: its move's tag, a 绝招's gold, an order's bronze.
static func _beat_colour(key: StringName) -> Color:
	if not CombatBeatRules.perform_of(key).is_empty():
		return bright(PERFORM)
	if _is_move(key):
		return bright(_tag_of(key))
	return bright(EXERT) if key == CombatBeatRules.COST_EXERT else UiPalette.BRONZE.lightened(0.15)


func _beat_earn(c: Vector2) -> void:
	var r: float = 15.0
	diamond(c, r + 1.0, Color(0, 0, 0, 0.45))
	for k: int in 4:
		var a := Vector2(0, -r).rotated(TAU * k / 4.0)
		var b := Vector2(r, 0).rotated(TAU * k / 4.0)
		draw_line(c + a.lerp(b, 0.12), c + a.lerp(b, 0.42), GOLD, 2.0)
		draw_line(c + a.lerp(b, 0.58), c + a.lerp(b, 0.88), GOLD, 2.0)
	draw_rect(Rect2(c.x - 4.0, c.y - 1.0, 8.0, 2.0), GOLD)
	draw_rect(Rect2(c.x - 1.0, c.y - 4.0, 2.0, 8.0), GOLD)


## How many diamonds a spent key covers: a tag's price (a 重 lies over two), an order's
## (perform/<id>, stance, exert, item, flee, cast), one for busy, a wait and a beat given up.
static func _slots_of(rules: CombatBeatRules, key: StringName) -> int:
	if rules == null or key in [CombatEncounterScheduler.SPENT_BUSY, CombatEncounterScheduler.SPENT_WAIT, &"yielded"]:
		return 1
	if not CombatBeatRules.perform_of(key).is_empty() or BattleWords.BEAT_GLYPHS.has(key):
		return maxi(1, rules.cost_of_action(key))
	return maxi(1, rules.cost_of_tag(CombatMoveTags.NONE if key == CombatBeatRules.COST_PLAIN else key))
