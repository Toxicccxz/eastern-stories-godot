class_name BattleHudCrowd
extends BattleHudPaint

## 战斗界面重做 包 4 (群战): the fighters besides the two the plates show, on the scene itself.
## A fight of two shows none of it. With more:
## - over each of the other side's heads one thin brush stroke of their 气 (what a blow took
##   white for a moment, as on the plates), gold corners round the one the right plate shows;
##   at its left end the small seal of what they do next (the one aimed at wears the large one
##   over their head instead), at its right their place in the round's order of blows;
## - one lying there and held for 了结 / 放过 wears 倒 (its sign where no character is
##   written) in the bar's place; one dead, nothing;
## - those beside the player are a row of small faces under the player's plate, each with a
##   thin line of their 气 and their place in the order; the player's own place stands by the
##   player's face.
## Pointing at one of them says what their card said (name, how the fight is likely to go, what
## they do next, their states); a click on one of the other side makes them the target, on one
## held brings their choice to the plate (LB / RB and Q / E step through the same).
##
## It draws in the viewport's own pixels (heads come from the camera), at the plates' scale `k`.
## battle_stage.json `hud.crowd` holds its sizes.

signal target_requested(participant_id: StringName)

const LOCK_SECONDS: float = 0.24
const COME_SECONDS: float = 0.35

## One fighter other than the player.
class Mark extends RefCounted:
	var id: StringName
	var value: BattleParticipantProjection
	var face: Texture2D
	var head := Vector2.ZERO
	var feet := Vector2.ZERO
	var seen: bool = false
	## Where its bar is drawn (the head's place, moved clear of another's).
	var at := Vector2.ZERO
	var shown: float = -1.0
	var lagged: float = -1.0
	var struck_at: float = -9.0
	var settled_at: float = -9.0
	var owed_at: float = -1.0
	var came_at: float = -9.0
	var order: int = 0
	## How far its bar was raised clear of another's (dots): a thread ties it to its head.
	var lifted: float = 0.0
	var hit: Hit
	## As the finished fight left them (its last blow comes after the last look): -1 the fight
	## goes on, 0 standing, 1 lying senseless, 2 dead; and their 气 then.
	var ended: int = -1
	var final_hp: float = -1.0

	func hp() -> float:
		return final_hp if ended >= 0 else float(value.vitality.current)

	func down() -> bool:
		return ended == 1 if ended >= 0 else (value.knockout != null or BattleHud.is_down(value))

	func hostile() -> bool:
		return value.hostile_to_player


## What stands over one of them for the pointer: its hover, and a click.
class Hit extends BattleHudPlate.Tip:
	signal clicked
	var pointed: bool = false

	func _init() -> void:
		super()
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_NONE
		mouse_entered.connect(func() -> void: pointed = true)
		mouse_exited.connect(func() -> void: pointed = false)

	func _gui_input(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND:
			clicked.emit()
			accept_event()


var now: float = 0.0
var k: float = 1.0
## The blows are being told: the small seals are away, as the large one is.
var quiet: bool = false
## (participant id) -> Variant: a fighter's head on the screen (null: not seen).
var head_of: Callable
## (participant id) -> Variant: their feet.
var feet_of: Callable
## The one 连战 stopped for when the plate shows another (&"": none), and whether for a danger: the
## small seal at their bar calls for the eye (the slip by 「战」 makes them the target).
var called: StringName = &""
var called_alarm: bool = false
var _marks: Dictionary[StringName, Mark] = {}
## Those a blow is still to be told of or to land on (as the plates' blow_due).
var blows_due: Dictionary[StringName, bool] = {}
## The other side's, and the player's side's, in the fight's order.
var _theirs: Array[Mark] = []
var _ours: Array[Mark] = []
var _crowded: bool = false
var _shown_id: StringName = &""
var _planned: StringName = &""
var _player_order: int = 0
## Who was in the fight while it was of two; the other side's from the farthest to the nearest,
## as their places over one another were last set; where the large seal stands (kept clear).
var _there: Dictionary[StringName, bool] = {}
var _stacked: Array[StringName] = []
var _seal_box := Rect2()
var _locked_at: float = -9.0
var _encounter: StringName = &""


func _init() -> void:
	super()
	name = "Crowd"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


static func numbers() -> Dictionary:
	return look().get("crowd", {})


static func _n(key: String, otherwise: float) -> float:
	return float(numbers().get(key, otherwise))


## Whether more than two fight (the plates alone tell a fight of two).
func crowded() -> bool:
	return _crowded


## Those of the other side whose bars stand now, by id (tests): [box on the screen, the one shown].
func bars() -> Dictionary:
	var shown: Dictionary = {}
	for mark: Mark in _theirs:
		if _crowded and mark.seen and not _gone(mark):
			shown[mark.id] = [_bar_box(mark), mark.id == _shown_id]
	return shown


## The small faces under the player's plate, by id (tests): their boxes on the screen.
func faces() -> Dictionary:
	var shown: Dictionary = {}
	for index: int in _ours.size():
		if _crowded:
			shown[_ours[index].id] = _face_box(index)
	return shown


func mark_of(id: StringName) -> Mark:
	return _marks.get(id)


## The fight as it stands: `shown` the one the right plate shows, `planned` the one a waiting
## order is for, `face_of` (projection) -> Texture2D.
func present(p: BattlePresentationProjection, shown: StringName, planned: StringName, face_of: Callable) -> void:
	if p == null:
		return
	var fresh: bool = _encounter != p.encounter_id
	_encounter = p.encounter_id
	if fresh:
		forget()
	_crowded = p.participants().size() > 2
	if not _crowded:
		# A fight of two: the plates tell it all. (Who is in it is kept: should another join,
		# they are there already.)
		if not _marks.is_empty():
			forget()
		for value: BattleParticipantProjection in p.participants():
			_there[value.participant_id] = true
		return
	if shown != _shown_id:
		_shown_id = shown
		_locked_at = now if not fresh else -9.0
	_planned = planned
	var order: Array[StringName] = []
	for id: StringName in p.beat_order:
		if p.participant(id) != null:
			order.append(id)
	_player_order = order.find(p.player_id) + 1
	_theirs.clear()
	_ours.clear()
	var seen: Dictionary[StringName, bool] = {}
	for value: BattleParticipantProjection in p.participants():
		var id: StringName = value.participant_id
		if id == p.player_id:
			continue
		seen[id] = true
		var mark: Mark = _marks.get(id)
		if mark == null:
			mark = Mark.new()
			mark.id = id
			# (One who joins a fight under way arrives; those there from the first are there.)
			mark.came_at = -9.0 if fresh or _there.has(id) else now
			mark.hit = Hit.new()
			mark.hit.name = "Hit_" + String(id).validate_node_name()
			mark.hit.clicked.connect(func() -> void: target_requested.emit(id))
			add_child(mark.hit)
			_marks[id] = mark
		mark.value = value
		mark.ended = -1
		mark.face = face_of.call(value) if face_of.is_valid() else null
		mark.order = order.find(id) + 1
		if mark.shown < 0.0:
			mark.shown = float(value.vitality.current)
			mark.lagged = mark.shown
		(_theirs if value.hostile_to_player else _ours).append(mark)
		var pickable: bool = value.hostile_to_player and (value.targetable or value.knockout != null)
		mark.hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if pickable else Control.CURSOR_ARROW
		mark.hit.tooltip_text = "\n".join(said_of(value, id == _planned and id != p.focused_target_id, id != _shown_id))
	for id: StringName in _marks.keys():
		if not seen.has(id):
			_marks[id].hit.queue_free()
			_marks.erase(id)
	queue_redraw()


## Nobody known (a new fight).
func forget() -> void:
	for mark: Mark in _marks.values():
		mark.hit.queue_free()
	_marks.clear()
	_theirs.clear()
	_ours.clear()
	_there.clear()
	_stacked.clear()
	_shown_id = &""
	_locked_at = -9.0


## What pointing at one of them says, in lines: what their card said.
static func said_of(value: BattleParticipantProjection, planned: bool, to_pick: bool) -> PackedStringArray:
	var name: String = value.fighter_name()
	# Their 气 in figures beside the name (the plate's are by its bar): the head bar wears none.
	var lines := PackedStringArray(["%s%s  %s %d / %d" % [
		name, "" if value.style_word.is_empty() else " · " + value.style_word,
		StatCell.stat_name(&"vitality"), value.vitality.current, value.vitality.maximum]])
	if value.hostile_to_player and value.targetable and to_pick:
		lines.append(BattleWords.pick_line(name))
	if planned:
		lines.append(BattleWords.planned_target())
	if value.hostile_to_player and not value.strength_line.is_empty():
		lines.append(value.strength_line)
	if value.knockout != null:
		lines.append(BattleWords.downed_line(value.knockout))
	elif value.hostile_to_player and not BattleHud.is_down(value):
		lines.append_array(BattleWords.intent_lines(value))
		if value.round_running and value.beats != null and value.beats.remaining > 0:
			lines.append(BattleWords.beats_left(value.beats.remaining))
	lines.append_array(BattleConditionTags.descriptions(value.conditions))
	return lines


## The fight is over: `id` as it left them (their 气, and `state`: 0 standing, 1 lying
## senseless, 2 dead). The last blow's fall is not in the last look the fight gave.
func show_final(id: StringName, vitality: CharacterResourceState, state: int) -> void:
	var mark: Mark = _marks.get(id)
	if mark == null:
		return
	mark.ended = clampi(state, 0, 2)
	mark.final_hp = float(vitality.current) if vitality != null else float(mark.value.vitality.current)


## A blow landed on `id` on the screen: its 气 falls to what it is now.
func struck(id: StringName) -> void:
	var mark: Mark = _marks.get(id)
	if mark == null:
		return
	mark.struck_at = now
	mark.shown = mark.hp()
	mark.owed_at = -1.0
	mark.settled_at = now


func tick(p_now: float, delta: float) -> void:
	now = p_now
	for mark: Mark in _marks.values():
		var hp: float = mark.hp()
		if hp < mark.shown - 0.5:
			# A wound waits for its blow to land on the screen (as the plates do).
			if now - mark.settled_at < 0.5:
				mark.shown = hp
			elif mark.owed_at < 0.0 or blows_due.has(mark.id):
				mark.owed_at = now
			elif now - mark.owed_at > 0.8:
				struck(mark.id)
		elif hp > mark.shown:
			mark.shown = hp
			mark.lagged = maxf(mark.lagged, hp)
			mark.owed_at = -1.0
		if now - mark.struck_at > seconds("lag_ms", 400.0):
			mark.lagged = move_toward(mark.lagged, mark.shown, delta * maxf(40.0, absf(mark.lagged - mark.shown) * 3.0))
	_place()
	queue_redraw()


# ---------------------------------------------------------------- where

## One dead, or gone from the scene: nothing stands for them.
static func _gone(mark: Mark) -> bool:
	if mark.ended >= 0:
		return mark.ended == 2
	return mark.value.knockout == null and (mark.value.life_status == CombatSliceLifeStatus.Value.DEAD or mark.value.threshold == CharacterState.LifeThreshold.DEAD)


## How far under the middle of a bar the point is that the large seal of the one aimed at hangs
## over (BattleHudLayer's `head`): the seal stands on the bar.
func seal_drop() -> float:
	return _n("seal_drop", 2.0)


## Where the large seal of the one the plate shows stands (empty: none), for tests.
func seal_box() -> Rect2:
	return _seal_box


func _bar_size() -> Vector2:
	var size_px: Array = numbers().get("bar", [84.0, 9.0])
	return Vector2(float(size_px[0]), float(size_px[1]))


func _bar_box(mark: Mark) -> Rect2:
	var bar: Vector2 = _bar_size() * k
	return Rect2(mark.at - bar * 0.5, bar)


## The small face of the `index`th of those beside the player, on the screen.
func _face_box(index: int) -> Rect2:
	var first: Array = numbers().get("ally_at", [14.0, 166.0])
	var side: float = _n("ally_face", 44.0)
	return Rect2(Vector2(float(first[0]) + index * _n("ally_step", 54.0), float(first[1])) * k, Vector2(side, side) * k)


func _place() -> void:
	var settled: Array[Rect2] = []
	var front: Array[Mark] = _theirs.duplicate()
	for mark: Mark in front:
		var head: Variant = head_of.call(mark.id) if head_of.is_valid() else null
		var feet: Variant = feet_of.call(mark.id) if feet_of.is_valid() else null
		mark.seen = head != null and feet != null
		if mark.seen:
			mark.head = head
			mark.feet = feet
	# The one the plate shows first (their bar stays put, and their large seal over it is kept
	# clear), then the nearest: one standing behind another has its bar raised clear of theirs.
	front.sort_custom(func(a: Mark, b: Mark) -> bool:
		if (a.id == _shown_id) != (b.id == _shown_id):
			return a.id == _shown_id
		return a.feet.y > b.feet.y)
	var bar: Vector2 = _bar_size() * k
	_seal_box = Rect2()
	var stack: Array[StringName] = []
	for mark: Mark in front:
		var shown: bool = _crowded and mark.seen and not _gone(mark)
		mark.hit.visible = shown
		if not shown:
			continue
		stack.append(mark.id)
		mark.at = mark.head + Vector2(0.0, -_n("bar_rise", 4.0) * k)
		var box := Rect2(mark.at - bar * 0.5, bar).grow(3.0 * k)
		var tries: int = 0
		while tries < 6 and settled.any(func(other: Rect2) -> bool: return other.intersects(box)):
			box.position.y -= bar.y + 8.0 * k
			tries += 1
		mark.lifted = (mark.at.y - box.get_center().y) / k
		mark.at = box.get_center()
		settled.append(box)
		if mark.id == _shown_id and not mark.down():
			var side: float = BattleHudLayer.SEAL_SIDE * k
			_seal_box = Rect2(mark.at + Vector2(-side * 0.5, (seal_drop() - BattleHudLayer.SEAL_RISE) * k - side * 0.5), Vector2(side, side))
			settled.append(_seal_box.grow(2.0 * k))
		# The pointer's: the bar and the body under it.
		var half: float = maxf(bar.x, _n("body_wide", 70.0) * k) * 0.5
		var top: float = mark.at.y - bar.y
		var body := Rect2(mark.at.x - half, top, half * 2.0, maxf(bar.y * 2.0, mark.feet.y - top))
		if absf(mark.feet.x - mark.head.x) > half * 0.5:
			# One lying: the mark hangs over the middle of them, their feet at one end.
			body = Rect2(mark.feet, Vector2.ZERO).expand(mark.head * 2.0 - mark.feet).expand(mark.at).grow(_n("body_low", 44.0) * 0.5 * k)
		mark.hit.position = body.position
		mark.hit.size = body.size
	# Where two of them overlap the pointer takes the nearer: their places over one another
	# follow how near each stands (only when that changed).
	stack.sort_custom(func(a: StringName, b: StringName) -> bool: return _marks[a].feet.y < _marks[b].feet.y)
	if stack != _stacked:
		_stacked = stack
		for id: StringName in stack:
			move_child(_marks[id].hit, -1)
	for index: int in _ours.size():
		var mark: Mark = _ours[index]
		mark.hit.visible = _crowded
		var box: Rect2 = _face_box(index)
		mark.hit.position = box.position
		mark.hit.size = box.size + Vector2(0.0, 10.0 * k)


# ---------------------------------------------------------------- drawn

func _draw() -> void:
	ci = get_canvas_item()
	if not _crowded:
		return
	for mark: Mark in _theirs:
		if mark.seen and not _gone(mark):
			_draw_bar(mark)
	for index: int in _ours.size():
		_draw_ally(_ours[index], index)
	if _player_order > 0:
		var at: Array = numbers().get("my_order_at", [20.0, 112.0])
		stand(Transform2D(0.0, Vector2(k, k), 0.0, Vector2(float(at[0]), float(at[1])) * k))
		_order(Vector2.ZERO, _player_order, 11.0, 14)
		stand()


func _come(mark: Mark) -> float:
	return clampf((now - mark.came_at) / COME_SECONDS, 0.0, 1.0)


## A place in the round's order: a small number on a dark diamond.
func _order(c: Vector2, place: int, r: float, px: int) -> void:
	diamond(c, r + 2.0, BLACK)
	diamond(c, r, WELL)
	var number: String = str(place)
	var wide: float = pf.get_string_size(number, L, -1, px).x
	draw_string(pf, Vector2(roundf(c.x - wide * 0.5), roundf(c.y + px * 0.36)), number, L, -1, px, GOLD_PALE)


func _draw_bar(mark: Mark) -> void:
	var value: BattleParticipantProjection = mark.value
	var bar: Vector2 = _bar_size()
	var come: float = _come(mark)
	var since: float = now - mark.struck_at
	var jolt: float = jolt_of(since, 4.0)
	var current: bool = mark.id == _shown_id
	stand(Transform2D(0.0, Vector2(k, k), 0.0, mark.at + Vector2(jolt * k, (1.0 - come) * -18.0 * k)))
	var held: bool = mark.down()
	if held:
		# One lying there: 倒 in the bar's place.
		stamp(Vector2.ZERO, 22.0, Color("5a4a3a"), TranslationServer.translate(BattleWords.STAMP_UNCONSCIOUS) if worded() else "", 16, &"sign:state.down", 0.0, 1.0, come)
	else:
		var most: float = maxf(1.0, float(value.vitality.maximum))
		var share: float = clampf(mark.shown / most, 0.0, 1.0)
		var was: float = clampf(mark.lagged / most, 0.0, 1.0)
		var cap: float = clampf(float(value.vitality.effective) / most, 0.0, 1.0)
		var key: String = "crowd%d" % (absi(hash(mark.id)) % 5)
		var bed: Stroke = stroke_of(key + "bed", bar.x + 12.0, bar.y + 8.0, 10.0, 0)
		lay(bed, Vector2(-bed.w * 0.5, -bar.y * 0.5 - 4.0), 0.0, bed.w, Color(INKED, INKED.a * come))
		var s: Stroke = stroke_of(key, bar.x, bar.y, 6.0, 1)
		var at := Vector2(-bar.x * 0.5, -bar.y * 0.5)
		lay(s, at, 0.0, s.w, Color(bar_colour("empty"), come))
		if cap < 0.995:
			lay(s, at, cap * s.w, s.w, Color(bar_colour("worn"), come))
		if was > share:
			lay(s, at, share * s.w, was * s.w, Color(bar_colour("lost"), 0.96 * come))
		var colour: Color = bar_colour("vitality")
		if share < BattleHudPlate.NEAR_DEATH and value.available:
			colour = colour.lerp(Color("ff3b2a"), snappedf(0.6 + 0.4 * sin(now * 9.0), 0.1))
		# (In whole pixels: a 气 that has not changed asks for the same cut frame after frame.)
		lay(s, at, 0.0, roundf(share * s.w), Color(colour, come))
		if since < 0.25:
			lay(s, at, 0.0, roundf(share * s.w), Color(1, 1, 1, 0.8 * (1.0 - since / 0.25)))
		if mark.id == called and not current and not quiet and mark.ended < 0:
			_draw_call(Vector2(-bar.x * 0.5 - 14.0, 0.0))
		# What they do next, small, at the bar's left end (the one aimed at wears the large one).
		if not current and not quiet and mark.ended < 0 and not value.beat_plan_tags.is_empty():
			var face: Array = BattleHud.seal_face(value)
			stamp(Vector2(-bar.x * 0.5 - 14.0, 0.0), 20.0, face[3], String(face[1]) if worded() else "", 14, face[2], 0.0, 1.0, come)
	if mark.lifted > 1.0:
		# Raised clear of another's bar: a thread down to whose it is.
		draw_line(Vector2(0.0, bar.y * 0.5 + 2.0), Vector2(0.0, mark.lifted + 2.0), Color(INKED, 0.85 * come), 2.0)
		draw_rect(Rect2(-2.0, mark.lifted, 4.0, 4.0), Color(INKED, come))
	if mark.order > 0 and not held and mark.ended < 0:
		_order(Vector2(bar.x * 0.5 + 15.0, 0.0), mark.order, 8.0, 11)
	if mark.id == _planned and not current:
		# A waiting order is for this one: a hollow gold diamond under the bar.
		diamond(Vector2(0.0, bar.y * 0.5 + 9.0), 6.0, GOLD)
		diamond(Vector2(0.0, bar.y * 0.5 + 9.0), 3.5, BLACK)
	if current or mark.hit.pointed:
		_corners(bar, current, held)
	stand()


## Behind the small seal of the one a stop is about: what the large seal wears, at its size.
func _draw_call(c: Vector2) -> void:
	var colour: Color = Color("ff5a36") if called_alarm else GOLD_PALE
	glow(c, 34.0 + 5.0 * sin(now * 6.0), Color(colour, 0.6))
	if called_alarm:
		for pass_index: int in 2:
			var points := PackedVector2Array()
			for i: int in 24:
				var a: float = TAU * i / 24.0 + now * 0.4
				var r: float = (24.0 if i % 2 == 0 else 15.0) - 2.5 * pass_index
				points.append(c + Vector2(cos(a), sin(a)) * r)
			draw_colored_polygon(points, Color(BLACK, 0.85) if pass_index == 0 else Color("d43a1f"))
	else:
		var pulse: float = fposmod(now * 0.9, 1.0)
		draw_arc(c, 28.0 - 11.0 * pulse, 0.0, TAU, 32, Color(GOLD_PALE, 0.9 * (1.0 - pulse)), 2.0)
		draw_arc(c, 16.0, 0.0, TAU, 32, Color(GOLD, 0.9), 2.0)


## Gold corners round the one the plate shows (drawn in as the plate turns to them); white
## ones round one pointed at.
func _corners(bar: Vector2, current: bool, held: bool) -> void:
	var snap: float = pow(clampf(1.0 - (now - _locked_at) / LOCK_SECONDS, 0.0, 1.0), 2.0) if current else 0.0
	var half: Vector2 = (Vector2(15.0, 15.0) if held else bar * 0.5 + Vector2(7.0, 6.0)) * (1.0 + 0.6 * snap)
	var arm: float = 7.0
	var colour: Color = GOLD_PALE if current else Color(LIGHT, 0.9)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var corner := Vector2(half.x * sx, half.y * sy)
			for pass_index: int in 2:
				var ink: Color = Color(BLACK, 0.85) if pass_index == 0 else colour
				var wide: float = 5.0 if pass_index == 0 else 2.0
				draw_line(corner, corner - Vector2(arm * sx, 0.0), ink, wide)
				draw_line(corner, corner - Vector2(0.0, arm * sy), ink, wide)


## One beside the player: a small face on ink, a thin line of their 气, their place in the order.
func _draw_ally(mark: Mark, index: int) -> void:
	var value: BattleParticipantProjection = mark.value
	var box: Rect2 = _face_box(index)
	var side: float = _n("ally_face", 44.0)
	var come: float = _come(mark)
	var since: float = now - mark.struck_at
	var jolt: float = jolt_of(since, 3.0)
	stand(Transform2D(0.0, Vector2(k, k), 0.0, box.position + Vector2((jolt - (1.0 - come) * 40.0) * k, 0.0)))
	var c := Vector2(side, side) * 0.5
	var down: bool = mark.down() or _gone(mark)
	var tint: Color = Color(0.5, 0.48, 0.46, come) if down else Color(1, 1, 1, come)
	blot(c, side * 0.52, "ally%d" % (index % 3), Color(INKED, INKED.a * come), false)
	if mark.face != null:
		draw_texture_rect(mark.face, Rect2(Vector2.ZERO, Vector2(side, side)), false, tint)
		if reddens(since):
			draw_texture_rect(mark.face, Rect2(Vector2.ZERO, Vector2(side, side)), false, Color(1.0, 0.25, 0.15, 0.6 * (1.0 - since / 0.3)))
	else:
		word(c + Vector2(0, 2), value.fighter_name().left(1), 22, Color(PAPER, tint.r * come), 4, Color(BLACK, 0.85), bf)
	var most: float = maxf(1.0, float(value.vitality.maximum))
	var share: float = clampf(mark.shown / most, 0.0, 1.0)
	rule(Vector2(1.0, side + 4.0), side - 2.0, Color(0, 0, 0, 0.6 * come), 1.0, 41 + index)
	rule(Vector2(1.0, side + 4.0), side - 2.0, Color(bar_colour("vitality"), come), share, 41 + index)
	if down:
		stamp(c, 20.0, Color("5a4a3a"), TranslationServer.translate(BattleWords.STAMP_DEAD if _gone(mark) else BattleWords.STAMP_UNCONSCIOUS) if worded() else "", 14, &"sign:state.dead" if _gone(mark) else &"sign:state.down", 0.0, 1.0, come)
	elif mark.order > 0 and mark.ended < 0:
		_order(Vector2(side - 3.0, side - 5.0), mark.order, 7.0, 10)
	stand()
