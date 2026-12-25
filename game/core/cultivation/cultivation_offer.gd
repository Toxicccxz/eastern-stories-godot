class_name CultivationOffer
extends RefCounted

## Native (请教一页 三; DECISIONS「打坐的气由游戏挑」): 打坐, 冥思 or 修行 (`kind`) as the player
## stands now. ES2's 「exercise 30」 has the player name what each sitting spends, and which amount is
## best is a sum only an old hand does: a point more than its gain needs is thrown away, and so is
## all that goes over twice the maximum. Here the player says how far — the maximum to reach, or
## the current value filled up past it (FILL) — and the game picks what each sitting spends
## (pick()); what the whole comes to is told before it begins (estimate()). The formulas stay
## CultivationService's own. Nothing is changed by looking.

## The goal that is no maximum: the current value filled up towards twice the maximum, which
## stays as it is (what 运功疗伤 and the 绝招 spend).
const FILL: int = 0
## pick()'s answers that are no amount: rest first; nothing to be had of what is at hand, and no
## rest to take; the goal is reached.
const REST: int = 0
const SPENT: int = -1
const DONE: int = -2
## A walk that comes to no end (a body that grows nothing): its sittings at most.
const MOST_SITTINGS: int = 200000

var kind: TrainingRun.Kind
## 内力 (法力, 灵力): at hand, its maximum, and how far the skills let that grow (the bottleneck).
var current: int = 0
var maximum: int = 0
var cap: int = 0
## 气 (神, 精) at hand and its most.
var at_hand: int = 0
var pool: int = 0
## The run rests by itself where a sitting cannot be paid (自动歇, no errand against its time,
## something to drink); `fed`: where the school feeds the rest (师门管茶饭).
var rests: bool = true
var fed: bool = false
## 练完是歇好的: the run is held beside a teacher, so the time told is all its rests', the last one too.
var ends_rested: bool = false
## What the place gives (percent) so many game minutes from now, where it helps at some hours only
## (a Callable of the minutes): a run's rests take it through them. Unset: as it gives now.
var percent_at: Callable

## Which of 精, 气, 神 it spends (RestLedger's 0, 1, 2), and which store it fills.
var _which: int = 1
## CultivationService.gain_of(): what stands behind a gain, the pacing's and the place's share.
var _strength: int = 0
var _multiplier: int = 1
var _percent: int = 100
## heal_up(): con / 3, and the recovery gain.
var _constitution: int = 0
var _recovery: int = 1
var _age: int = 0
var _state: CharacterState
var _pacing: PacingDefinition


## `age`: the player's (race/human.c's maxima); `modifier`: apply/force (apply/spells, apply/magic),
## what is worn and cast adds to the skill; `percent`: the place's (DECISIONS「练功的地方」).
static func of(state: CharacterState, p_kind: TrainingRun.Kind, age: int, pacing: PacingDefinition, modifier: int = 0, percent: int = 100) -> CultivationOffer:
	var offer := CultivationOffer.new()
	offer.kind = p_kind
	offer._state = state
	offer._pacing = pacing
	offer._age = age
	offer._percent = percent
	@warning_ignore("integer_division")
	offer._constitution = state.attributes.constitution / 3
	offer._recovery = maxi(1, pacing.player_recovery_gain)
	var source: CharacterResourceState = state.vitality
	var store: CharacterInternalResourceState = state.recovery.inner_force
	match p_kind:
		TrainingRun.Kind.MEDITATE:
			offer._which = 2
			source = state.spirit
			store = state.recovery.mana
			offer._strength = CultivationService.meditate_strength(state, modifier)
			offer.cap = CultivationService.meditate_cap(state)
		TrainingRun.Kind.RESPIRATE:
			offer._which = 0
			source = state.essence
			store = state.recovery.atman
			offer._strength = CultivationService.respirate_strength(state, modifier)
			offer.cap = CultivationService.respirate_cap(state)
		_:
			offer._strength = CultivationService.exercise_strength(state)
			offer._multiplier = pacing.player_exercise_gain
			offer.cap = CultivationService.exercise_cap(state, modifier)
	offer.at_hand = source.current
	offer.pool = source.maximum
	offer.current = store.current
	offer.maximum = store.maximum
	return offer


## Whether the maximum can grow at all now (below the bottleneck).
func rises() -> bool:
	return maximum < cap


## What the next sitting of a run to `goal` spends — of all that bring as much, the least —, or
## REST, SPENT, DONE.
func pick(goal: int) -> int:
	return _pick(goal, current, maximum, at_hand, pool)


## What a run to `goal` (a maximum, or FILL) comes to from here: the same picks, the same growth,
## its rests reckoned tick by tick (RestLedger).
func estimate(goal: int) -> CultivationEstimate:
	var out := CultivationEstimate.new()
	var ledger: RestLedger = RestLedger.of(_state, _pacing, fed)
	if rests and not fed:
		ledger.on_own_board(_state)
	var percent_now: int = _percent
	while out.sittings < MOST_SITTINGS:
		var amount: int = _pick(goal, ledger.store(_which), ledger.store_pool(_which), ledger.at_hand(_which), ledger.pool(_which))
		if amount == DONE:
			break
		# exercise.c asks 70 % of the other two as well.
		if amount > 0 and _others_low(ledger):
			amount = REST if rests else SPENT
		if amount == SPENT:
			out.tired = true
			break
		if amount == REST:
			ledger.rest()
			if ledger.dry():
				out.thirsty = true
				break
			if not ledger.whole():
				# Nothing comes back to this body.
				out.tired = true
				break
			if percent_at.is_valid():
				_percent = percent_at.call(ledger.minutes(_pacing))
			continue
		var most: int = ledger.store_pool(_which)
		var come_to: Vector2i = CultivationService.grown(ledger.store(_which), most, gain(amount), cap)
		ledger.sit(_which, amount, come_to.x, come_to.y, _pools(ledger, come_to.y) if come_to.y != most else _pools_now(ledger))
		out.sittings += 1
		out.spent += amount
	_percent = percent_now
	out.maximum = ledger.store_pool(_which)
	out.current = ledger.store(_which)
	out.reached = not out.tired and not out.thirsty and (goal == FILL or out.maximum >= goal)
	if ends_rested and LearnEstimate.ends_rested(_pacing) and rests and out.sittings > 0 and not out.thirsty:
		ledger.finish()
	out.rests = ledger.rests
	out.minutes = ledger.minutes(_pacing)
	out.supplies = ledger.supplies() if out.rests > 0 else -1
	return out


## What a sitting that spends `amount` brings.
func gain(amount: int) -> int:
	return CultivationService.gain_of(amount, _strength, _multiplier, _percent)


## The least a sitting may spend to bring `wanted` (gain_of() solved for its cost).
func least(wanted: int) -> int:
	if _strength <= 0:
		return RestLedger.MOST_TICKS
	var plain: int = maxi(1, wanted)
	if _percent > 100:
		plain = _over(plain * 100, _percent)
	plain = _over(plain, maxi(1, _multiplier))
	return maxi(CultivationService.MINIMUM_SOURCE_COST, _over(plain * CultivationService.GAIN_DIVISOR, _strength))


func _pick(goal: int, now: int, most: int, have: int, whole: int) -> int:
	if goal == FILL:
		return _pick_fill(now, most, have, whole)
	if most >= mini(goal, cap):
		return DONE
	# What takes the maximum up by one (over twice what it is).
	var cost: int = least(most * 2 + 1 - now)
	if cost > have:
		return _of_what_is_left(have, whole)
	# The last one, or the whole of the next is paid for too: no rest in between to think of.
	if not rests or most + 1 >= goal or have - cost >= least(most + 2):
		return cost
	return _before_or_after(cost, now, most, have, whole)


## FILL: as much as still fits under twice the maximum; a point over it and the maximum would
## grow (at the bottleneck: all of it fall back to the maximum).
func _pick_fill(now: int, most: int, have: int, whole: int) -> int:
	var fits: int = _under(least(most * 2 + 1 - now))
	if fits <= 0:
		return DONE
	return fits if fits <= have else _of_what_is_left(have, whole)


## What is at hand does not pay for it: all of it that brings something is used before the rest.
func _of_what_is_left(have: int, whole: int) -> int:
	if have >= CultivationService.MINIMUM_SOURCE_COST and gain(have) > 0:
		return least(gain(have))
	return REST if rests and have < whole else SPENT


## The next rise is paid for, the one after is not: a rest lies between the two. A tick gives 气
## back by con / 3 and a tenth of the 内力 at hand (heal_up()), and a rise takes the 内力 from
## twice its maximum down to the maximum: a rest just before it gives more a tick than one just
## after. Whichever gives more 气 back a tick goes first.
func _before_or_after(cost: int, now: int, most: int, have: int, whole: int) -> int:
	var part: int = _under(cost)
	var kept: int = have - cost
	var then: int = most + 1
	if kept >= CultivationService.MINIMUM_SOURCE_COST and gain(kept) > 0:
		then += gain(kept)
		kept -= least(gain(kept))
	var wanted_before: int = whole - have + part
	var wanted_after: int = _pool_at(most + 1) - kept
	var before: int = _ticks(wanted_before, now + (gain(part) if part > 0 else 0))
	var after: int = _ticks(wanted_after, then)
	if before > 0 and wanted_before * after > wanted_after * before:
		return part if part > 0 else REST
	return cost


## The least that brings as much as one point under `cost` does (`cost`: the least for its own
## gain); 0 where that brings nothing.
func _under(cost: int) -> int:
	var short: int = cost - 1
	if short < CultivationService.MINIMUM_SOURCE_COST or gain(short) < 1:
		return 0
	return least(gain(short))


## heal_up()'s ticks to give `wanted` back with `store` at hand.
func _ticks(wanted: int, store: int) -> int:
	if wanted <= 0:
		return 0
	@warning_ignore("integer_division")
	var tick: int = (_constitution + store / 10) * _recovery
	return RestLedger.MOST_TICKS if tick <= 0 else _over(wanted, tick)


## The most of what it spends once the store's maximum is `most` (race/human.c setup_human()).
func _pool_at(most: int) -> int:
	match _which:
		0:
			return CharacterDerivedValues.human_maximum_essence(_age, most)
		2:
			return CharacterDerivedValues.human_maximum_spirit(_age, most)
	return CharacterDerivedValues.human_maximum_vitality(_age, most)


## 精, 气 and 神's most once the store filled has a maximum of `most`: all three are reckoned anew
## as it grows (CharacterDerivedValues.refresh_human_player_maxima()).
func _pools(ledger: RestLedger, most: int) -> Vector3i:
	return Vector3i(
		CharacterDerivedValues.human_maximum_essence(_age, most if _which == 0 else ledger.store_pool(0)),
		CharacterDerivedValues.human_maximum_vitality(_age, most if _which == 1 else ledger.store_pool(1)),
		CharacterDerivedValues.human_maximum_spirit(_age, most if _which == 2 else ledger.store_pool(2)),
	)


func _pools_now(ledger: RestLedger) -> Vector3i:
	return Vector3i(ledger.pool(0), ledger.pool(1), ledger.pool(2))


## One of the other two is under the 70 % exercise.c, meditate.c and respirate.c ask of them.
func _others_low(ledger: RestLedger) -> bool:
	for other: int in 3:
		if other != _which and ledger.at_hand(other) * 100 < CultivationService.REQUIRED_HEALTH_PERCENT * ledger.pool(other):
			return true
	return false


## `dividend` / `divisor`, rounded up.
static func _over(dividend: int, divisor: int) -> int:
	@warning_ignore("integer_division")
	return (dividend + divisor - 1) / divisor
