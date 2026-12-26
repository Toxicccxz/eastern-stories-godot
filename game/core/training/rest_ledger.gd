class_name RestLedger
extends RefCounted

## Native (请教一页 一; DECISIONS「练完是歇好的」; pacing training_ends_rested): the rests of a run,
## reckoned before it begins. 精, 气 and 神 go down as its steps would take them; where a step
## cannot be paid the run rests, as it does (自动歇): until all three are whole and a wound is
## mended (RestRules.rested()), or for as long as one rest may last (pacing rest_limit_seconds: a
## deep wound heals over several), heal_up() giving each its own amount a tick; and once more at its
## end (finish()), so the time told is the whole of it. A tick is taken at its average length
## (LearnEstimate.MEAN_TICK_BEATS), so the time is 约; the count of steps is not the ledger's.
## A rest is gone through tick by tick as damage.c heal_up() goes (CharacterRecovery): a tick
## first brings the current value up to what the wound left (the effective value), and the tick
## that reaches it mends the wound by the recovery gain; so do the ticks after, the current value
## one tick behind.
## 请教一页 二 (DECISIONS「歇的时候内力也回来」): heal_up() also brings 灵力, 内力 and 法力 back, half
## the raw 法术, 基本内功 and 咒术 a tick. The ledger keeps those three too, so a practice that asks
## 内力 is reckoned with what the rests before it brought back. The one resting is fed (师门管茶饭),
## or eats and drinks what they carry (on_own_board()): the food gone, the stores no longer come
## back; the water gone, nothing does.

## No end at all, in ticks.
const MOST_TICKS: int = 100000

## The rests reckoned so far.
var rests: int = 0
## Where the run stopped rested and short all the same: &"force" or &"mana" (a practice's 内力 or
## 法力); &"": 精, 气 or 神 asked for more than a rest brings.
var stopped_for: StringName = &""

## 精, 气, 神 in x, y, z: at hand, their most, and what a wound leaves of each.
var _at_hand: Vector3i
var _pool: Vector3i
var _sound: Vector3i
## con / 3, and the recovery gain: a tick gives each of the three con / 3 and a tenth of its own
## store (灵力, 内力, 法力), times the gain; and mends a wound by the gain.
var _constitution: int = 0
var _gain: int = 1
## 灵力, 内力, 法力 in x, y, z: at hand, their most, and what a tick of a rest brings back.
var _store: Vector3i
var _store_pool: Vector3i
var _store_tick: Vector3i
var _ticks: float = 0.0
## The longest one rest lasts, in ticks (PlayerRest's limit).
var _longest: int = MOST_TICKS
## A step asked more than a rest brings: the run stops there, nothing after it is reckoned.
var _stopped: bool = false
## What is left to drink and to eat, a point of each a tick (on_own_board()); below 0: not counted.
var _water: int = -1
var _food: int = -1


## The rests of one who stands as `state`, fed where they rest (WorldSessionController.school_feeds());
## on_own_board() for one who is not.
static func of(state: CharacterState, pacing: PacingDefinition) -> RestLedger:
	var ledger := RestLedger.new()
	ledger._gain = maxi(1, pacing.player_recovery_gain)
	if pacing.rest_limit_seconds > 0:
		ledger._longest = maxi(1, roundi(pacing.rest_limit_seconds / (LearnEstimate.MEAN_TICK_BEATS * pacing.heart_beat_seconds)))
	@warning_ignore("integer_division")
	ledger._constitution = state.attributes.constitution / 3
	ledger._at_hand = Vector3i(state.essence.current, state.vitality.current, state.spirit.current)
	ledger._pool = Vector3i(state.essence.maximum, state.vitality.maximum, state.spirit.maximum)
	ledger._sound = Vector3i(state.essence.effective, state.vitality.effective, state.spirit.effective)
	# damage.c heal_up(): gin by atman, kee by force, sen by mana, a tenth of each over con / 3.
	ledger._store = Vector3i(state.recovery.atman.current, state.recovery.inner_force.current, state.recovery.mana.current)
	ledger._store_pool = Vector3i(state.recovery.atman.maximum, state.recovery.inner_force.maximum, state.recovery.mana.maximum)
	ledger.brings_as(state)
	return ledger


## The rests from here bring the stores back as `state`'s skills have it (heal_up(): half the raw
## 法术, 基本内功 and 咒术 a tick; lessons on the way may have raised them).
func brings_as(state: CharacterState) -> void:
	var levels: RecoverySkillLevels = RecoverySkillLevelsAdapter.create_snapshot(state.skills)
	@warning_ignore("integer_division")
	_store_tick = Vector3i(levels.raw_magic / 2, levels.raw_force / 2, levels.raw_spells / 2) * _gain


## 请教一页 三: the rests from here are on what `state` carries in its belly (heal_up(): a point of
## water and one of food a tick; with no water left nothing comes back, with no food left the
## stores do not). dry() says when the water gave out.
func on_own_board(state: CharacterState) -> void:
	_water = maxi(0, state.recovery.water)
	_food = maxi(0, state.recovery.food)


## The water gave out in a rest (or there was none): no rest brings anything any more.
func dry() -> bool:
	return _water == 0


## What is left to drink or to eat, whichever is less, where the rests use it up (on_own_board());
## -1 where they do not.
func supplies() -> int:
	return -1 if _water < 0 else mini(_water, _food)


## `times` steps of the run, each taking `cost` (精, 气, 神) and asking `needs` of them at hand
## (a lesson: more 精 than it takes; a practice: what practice_skill() asks), and of 灵力, 内力 and
## 法力 `store_cost` and `store_needs` (a practice's). The run rests before a step it cannot pay;
## one it cannot pay rested either is where the run stops (it says so), and nothing after it is
## reckoned. (The steps between two rests are paid at once: a run may be tens of thousands.)
func pay(cost: Vector3i, needs: Vector3i, times: int = 1, store_cost: Vector3i = Vector3i.ZERO, store_needs: Vector3i = Vector3i.ZERO) -> void:
	var left: int = times
	while left > 0 and not _stopped:
		if _short(needs) or not _lacks(store_needs).is_empty():
			# (After one that reached its longest another, while something comes back.)
			while rest() and not whole() and not dry() and (_short(needs) or not _lacks(store_needs).is_empty()):
				pass
			# A rest broken off by thirst ends the run (PlayerTrainingRun), whatever it brought.
			if dry() or _short(needs) or not _lacks(store_needs).is_empty():
				_stopped = true
				stopped_for = &"" if dry() or _short(needs) else _lacks(store_needs)
				return
		var steps: int = maxi(1, mini(left, mini(_pays(_at_hand, needs, cost), _pays(_store, store_needs, store_cost))))
		_at_hand -= cost * steps
		_store -= store_cost * steps
		left -= steps


## How many steps `have` pays, each asking `needs` of it and taking `cost`.
static func _pays(have: Vector3i, needs: Vector3i, cost: Vector3i) -> int:
	var most: int = MOST_TICKS
	for which: int in 3:
		if cost[which] > 0:
			@warning_ignore("integer_division")
			most = mini(most, (have[which] - needs[which]) / cost[which] + 1)
	return most


## Whether a step was more than a rest brings: nothing after it was reckoned.
func stopped() -> bool:
	return _stopped


## One rest: heal_up()'s ticks until all three are whole, a wound with them, or it has reached its
## longest; nothing where all is whole already. Whether it brought any of the three back (a run
## takes no other rest after one that did not: PlayerTrainingRun).
func rest() -> bool:
	var ticks: int = 0
	var from: Vector3i = _at_hand
	while ticks < _longest and not whole():
		if _water >= 0:
			# apply_tick(): both go down first; with the water gone the tick brings nothing.
			if _water == 0:
				break
			_water -= 1
			_food = maxi(0, _food - 1)
			if _water == 0:
				ticks += 1
				break
		var before: Array[Vector3i] = [_at_hand, _sound]
		for which: int in 3:
			# CharacterRecovery._recover_primary_resource().
			@warning_ignore("integer_division")
			var now: int = _at_hand[which] + (_constitution + _store[which] / 10) * _gain
			if now >= _sound[which]:
				now = _sound[which]
				if _sound[which] < _pool[which]:
					_sound[which] = mini(_sound[which] + _gain, _pool[which])
			_at_hand[which] = now
		for which: int in 3:
			# CharacterRecovery._recover_internal_resource().
			if _food != 0 and _store_pool[which] > 0 and _store[which] < _store_pool[which]:
				_store[which] = mini(_store[which] + _store_tick[which], _store_pool[which])
		ticks += 1
		if _at_hand == before[0] and _sound == before[1]:
			# Nothing comes back to this body: no rest mends it.
			break
	if ticks > 0:
		rests += 1
		_ticks += ticks
	return _at_hand.x > from.x or _at_hand.y > from.y or _at_hand.z > from.z


## The run's last rest (it ends rested): more than one where a wound asks it.
func finish() -> void:
	while rest() and not whole():
		pass


## 请教一页 三: a sitting of 打坐 (`which` 1), 冥思 (2) or 修行 (0): `cost` of its source gone, the
## store it fills come to `now` of a most `most`, and the three's own most with it (`pools`: a
## quarter of each store's most goes to them, race/human.c).
func sit(which: int, cost: int, now: int, most: int, pools: Vector3i) -> void:
	_at_hand[which] -= cost
	_store[which] = now
	_store_pool[which] = most
	_pool = pools


## All three are whole, and no wound is left (RestRules.rested(): one that stands over its most, which
## has come down since, is whole too).
func whole() -> bool:
	for which: int in 3:
		if _at_hand[which] < _pool[which] or _sound[which] < _pool[which]:
			return false
	return true


## 精, 气 or 神 (`which` 0, 1, 2) at hand and its most; the store that goes with it and its most.
func at_hand(which: int) -> int:
	return _at_hand[which]


func pool(which: int) -> int:
	return _pool[which]


func store(which: int) -> int:
	return _store[which]


func store_pool(which: int) -> int:
	return _store_pool[which]


## heal_up()'s ticks the rests reckoned take.
func ticks() -> int:
	return roundi(_ticks)


## The ledger as it stands, to try steps on and take them back (restore()).
func mark() -> Array:
	return [rests, stopped_for, _at_hand, _sound, _store, _ticks, _stopped, _water, _food, _pool, _store_pool]


func restore(kept: Array) -> void:
	rests = kept[0]
	stopped_for = kept[1]
	_at_hand = kept[2]
	_sound = kept[3]
	_store = kept[4]
	_ticks = kept[5]
	_stopped = kept[6]
	_water = kept[7]
	_food = kept[8]
	_pool = kept[9]
	_store_pool = kept[10]


## What a tick of a rest brings back of the 内力 (&"force") or 法力 (&"mana"); 0: nothing (the food
## is gone, where it is counted: heal_up()).
func brings(which: StringName) -> int:
	if _food == 0:
		return 0
	match which:
		&"force":
			return _store_tick.y if _store_pool.y > 0 else 0
		&"mana":
			return _store_tick.z if _store_pool.z > 0 else 0
	return 0


## `state` stands as the run would here: 精, 气 and 神 (a wound with them), the three stores, and
## what it carries to eat and drink where that is counted, as the steps and rests reckoned leave
## them — for a stand-in the next steps are asked of.
func put_on(state: CharacterState) -> void:
	var primary: Array[CharacterResourceState] = [state.essence, state.vitality, state.spirit]
	for which: int in 3:
		primary[which].effective = _sound[which]
		primary[which].current = _at_hand[which]
	state.recovery.atman.current = _store.x
	state.recovery.inner_force.current = _store.y
	state.recovery.mana.current = _store.z
	if _water >= 0:
		state.recovery.water = _water
		state.recovery.food = _food


func _short(needs: Vector3i) -> bool:
	return _at_hand.x < needs.x or _at_hand.y < needs.y or _at_hand.z < needs.z


## Which store is short of `needs` (PracticePolicy.refusal()'s names: 内力 before 法力); &"".
func _lacks(needs: Vector3i) -> StringName:
	if _store.y < needs.y:
		return &"force"
	if _store.z < needs.z:
		return &"mana"
	return &""


## The game minutes the rests reckoned take.
func minutes(pacing: PacingDefinition) -> int:
	return RestRules.game_minutes(_ticks * LearnEstimate.MEAN_TICK_BEATS * pacing.heart_beat_seconds, pacing.day_length_minutes)
