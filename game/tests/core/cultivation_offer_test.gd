extends RefCounted

## 请教一页 三 (owner, 2026-12-24; DECISIONS「打坐的气由游戏挑」), the picking by itself: of all that
## brings as much the least is spent, what goes over is never more than a gain's own grain, a run
## uses up what is at hand before it rests, and comes close to the least time any choice of amounts
## could take (searched through, on small bodies), never noticeably slower than the 30 a sitting
## the page used to offer. What it is told to come to beforehand (CultivationOffer.estimate()) is
## what the commands themselves come to, sitting by sitting and tick by tick: exercise.c,
## meditate.c, respirate.c, heal_up() with what there is to eat and drink. Looking changes nothing.
## TEST-ONLY fixtures: every body here is set directly.

const KINDS: Array[TrainingRun.Kind] = [TrainingRun.Kind.EXERCISE, TrainingRun.Kind.MEDITATE, TrainingRun.Kind.RESPIRATE]

var _count: int = 0
var _failures: Array[String] = []
var _pacing: PacingDefinition


## One body, walked by the commands themselves.
class Walk:
	extends RefCounted
	var sittings: int = 0
	var ticks: int = 0
	var rests: int = 0
	## Of them, those that reached their longest (PlayerRest's limit) with something still to mend.
	var limits: int = 0
	var thirsty: bool = false
	var tired: bool = false
	var wasted: Array[String] = []


func run_all() -> Dictionary[String, Variant]:
	# TEST-ONLY: the suites' day stands still.
	_pacing = GameContent.catalog().pacing().copy().with_day_length(24)
	_test_least()
	_test_told_is_done()
	_test_hours()
	_test_no_rest()
	_test_own_board()
	_test_fill()
	_test_least_time()
	_test_against_thirty()
	_test_ends()
	return {"assertions": _count, "failures": _failures}


## least() is gain_of() solved for its cost: the first of 10 and up that brings as much.
func _test_least() -> void:
	var wrong: Array[String] = []
	for strength: int in [11, 23, 24, 60, 150, 301, 640]:
		for kind: TrainingRun.Kind in [TrainingRun.Kind.EXERCISE, TrainingRun.Kind.MEDITATE]:
			for percent: int in [100, 150]:
				var offer: CultivationOffer = _offer(kind, strength, percent)
				for wanted: int in [1, 2, 5, 6, 7, 12, 13, 40, 91]:
					var amount: int = CultivationService.MINIMUM_SOURCE_COST
					while offer.gain(amount) < wanted:
						amount += 1
					if offer.least(wanted) != amount:
						wrong.append("strength %d %s %d%% for %d: %d, not %d" % [strength, kind, percent, wanted, offer.least(wanted), amount])
	_check(wrong.is_empty(), "the least that brings as much: %s" % [wrong.slice(0, 5)])
	var none := CultivationOffer.new()
	_check(none.least(1) == RestLedger.MOST_TICKS and none.gain(1000) == 0, "with nothing behind a gain no amount brings one")


## The estimate's maximum, sittings, rests and ticks are the commands' own, for all three kinds, fed at
## the school: from full and from tired, wounded (some past what one rest mends), with the other two
## under 70 %, at a place that helps, ending rested and not.
func _test_told_is_done() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 20261225
	var wrong: Array[String] = []
	var wasted: Array[String] = []
	var raises: int = 0
	var several: int = 0
	for case: int in 90:
		var kind: TrainingRun.Kind = KINDS[case % 3]
		var age: int = random.randi_range(14, 33)
		var state: CharacterState = _body(kind, random.randi_range(2, 60), random.randi_range(10, 32), age, random.randi_range(0, 60))
		if case % 4 == 1:
			state.vitality.current = random.randi_range(0, state.vitality.maximum)
			state.spirit.current = random.randi_range(0, state.spirit.maximum)
			state.essence.current = random.randi_range(0, state.essence.maximum)
		if case % 4 == 2:
			state.vitality.effective -= random.randi_range(1, 40) if case % 8 == 2 else mini(state.vitality.effective, 100 + case)
			state.vitality.current = state.vitality.effective
		if case % 5 == 3:
			# One that stands over its most, which came down with the store it hangs on: whole.
			state.essence.effective += 9
			state.essence.current = state.essence.effective
		var percent: int = 150 if case % 5 == 0 else 100
		var first: CultivationOffer = _asked(state, kind, age, percent, true)
		first.ends_rested = case % 2 == 0
		var goal: int = mini(first.cap, first.maximum + random.randi_range(1, 30))
		if goal <= first.maximum:
			continue
		var before: String = _text(state)
		var told: CultivationEstimate = first.estimate(goal)
		if _text(state) != before:
			wrong.append("case %d: looking changed the body" % case)
		var done: Walk = _walk(state, kind, age, percent, goal, true)
		if first.ends_rested:
			_finish(state, done, true)
		several += 1 if done.limits > 0 else 0
		raises += goal - first.maximum
		wasted.append_array(done.wasted)
		var store: CharacterInternalResourceState = _store(state, kind)
		if told.maximum != goal or [told.maximum, told.sittings, told.rests, told.minutes] != [store.maximum, done.sittings, done.rests, _minutes(done.ticks)]:
			wrong.append("case %d (%s to %d): told %d in %d sittings, %d rests, %d minutes; done %d in %d, %d, %d" % [case, kind, goal, told.maximum, told.sittings, told.rests, told.minutes, store.maximum, done.sittings, done.rests, _minutes(done.ticks)])
	_check(wrong.is_empty() and raises > 500 and several > 3, "what is told is what is done, over %d raises, %d bodies with a wound over more than one rest: %s" % [raises, several, wrong.slice(0, 4)])
	_check(wasted.is_empty(), "no sitting spends a point its gain does not need: %s" % [wasted.slice(0, 4)])


## A place that helps at dawn only: the run's rests take it out of those hours and into them again,
## and what it is told to take follows them.
func _test_hours() -> void:
	var state: CharacterState = _body(TrainingRun.Kind.EXERCISE, 9, 20, 17, 10)
	var plain: CultivationEstimate = _asked(state, TrainingRun.Kind.EXERCISE, 17, 100, true).estimate(90)
	var always: CultivationEstimate = _asked(state, TrainingRun.Kind.EXERCISE, 17, 150, true).estimate(90)
	var offer: CultivationOffer = _asked(state, TrainingRun.Kind.EXERCISE, 17, 150, true)
	var asked: Array[int] = []
	offer.percent_at = func(minutes: int) -> int:
		asked.append(minutes)
		return 150 if minutes % 1440 < 360 else 100
	var by_hour: CultivationEstimate = offer.estimate(90)
	_check(always.minutes < by_hour.minutes and by_hour.minutes < plain.minutes, "six hours of the day at half as much again: %d minutes, between %d and %d" % [by_hour.minutes, always.minutes, plain.minutes])
	_check(asked.size() == by_hour.rests and asked[0] > 0 and asked[-1] <= by_hour.minutes, "the hour is asked after every rest: %d times" % asked.size())
	_check(offer.gain(100) == _asked(state, TrainingRun.Kind.EXERCISE, 17, 150, true).gain(100), "and the offer stands as before: this hour's")


## With no rest to take: what is at hand is used as far as it goes, no rest is asked for, and the
## estimate says where it stops.
func _test_no_rest() -> void:
	var state: CharacterState = _body(TrainingRun.Kind.EXERCISE, 5, 20, 16, 20)
	var offer: CultivationOffer = _asked(state, TrainingRun.Kind.EXERCISE, 16, 100, false)
	offer.rests = false
	var told: CultivationEstimate = offer.estimate(offer.cap)
	_check(told.tired and told.rests == 0 and told.minutes == 0 and told.maximum > offer.maximum and told.maximum < offer.cap, "no rest: from 20 to %d of %d on the 气 at hand, no time gone" % [told.maximum, offer.cap])
	var done: Walk = _walk(state, TrainingRun.Kind.EXERCISE, 16, 100, offer.cap, false, false)
	_check(done.tired and done.rests == 0 and [told.maximum, told.sittings] == [state.recovery.inner_force.maximum, done.sittings], "as the commands do: %d sittings" % done.sittings)
	state.vitality.current = 9 # TEST-ONLY: exercise.c wants 10 at least
	offer = _asked(state, TrainingRun.Kind.EXERCISE, 16, 100, false)
	offer.rests = false
	_check(offer.pick(offer.cap) == CultivationOffer.SPENT, "nine 气 and no rest: spent")
	offer.rests = true
	_check(offer.pick(offer.cap) == CultivationOffer.REST, "nine 气 and a rest to be had: rest first")
	state.vitality.current = state.vitality.maximum
	state.spirit.current = 1
	offer = _asked(state, TrainingRun.Kind.EXERCISE, 16, 100, false)
	offer.rests = false
	told = offer.estimate(offer.cap)
	_check(told.tired and told.sittings == 0 and told.maximum == offer.maximum, "神 under 70 %% and no rest: exercise.c refuses at once")


## Away from the school the rests go on what the belly holds: the food gone, the stores no longer
## come back; the water gone, the run stops there, and is told so.
func _test_own_board() -> void:
	var wrong: Array[String] = []
	for case: Array in [[60, 60], [60, 3], [12, 60], [7, 0], [1, 5]]:
		for kind: TrainingRun.Kind in KINDS:
			var state: CharacterState = _body(kind, 9, 18, 17, 10)
			_store(state, kind).current = 0
			state.vitality.current = 40
			state.spirit.current = 80
			state.recovery.water = case[0]
			state.recovery.food = case[1]
			var offer: CultivationOffer = _asked(state, kind, 17, 100, false)
			var told: CultivationEstimate = offer.estimate(offer.cap)
			var done: Walk = _walk(state, kind, 17, 100, offer.cap, false)
			var store: CharacterInternalResourceState = _store(state, kind)
			if [told.maximum, told.sittings, told.rests, told.thirsty, told.minutes] != [store.maximum, done.sittings, done.rests, done.thirsty, _minutes(done.ticks)]:
				wrong.append("water %d food %d %s: told %s, done %s" % [case[0], case[1], kind, [told.maximum, told.sittings, told.rests, told.thirsty, told.minutes], [store.maximum, done.sittings, done.rests, done.thirsty, _minutes(done.ticks)]])
	_check(wrong.is_empty(), "on what there is to eat and drink: %s" % [wrong.slice(0, 3)])
	var dry: CharacterState = _body(TrainingRun.Kind.EXERCISE, 9, 18, 17, 10)
	dry.recovery.water = 12
	var short: CultivationEstimate = _asked(dry, TrainingRun.Kind.EXERCISE, 17, 100, false).estimate(90)
	dry.recovery.water = 400
	var full: CultivationEstimate = _asked(dry, TrainingRun.Kind.EXERCISE, 17, 100, false).estimate(90)
	_check(short.thirsty and short.maximum > 10 and short.maximum < 90 and full.maximum == 90 and not full.thirsty, "twelve ticks of water take it to %d, enough of it to %d" % [short.maximum, full.maximum])


## FILL: towards twice the maximum, never over it (the maximum would grow; at the bottleneck all of
## it would fall back), whatever the bottleneck; then there is nothing left to do.
func _test_fill() -> void:
	var wrong: Array[String] = []
	for kind: TrainingRun.Kind in KINDS:
		for most: int in [1, 7, 30, 50, 85, 260]:
			for percent: int in [100, 150]:
				var state: CharacterState = _body(kind, 26, 20, 20, most)
				var offer: CultivationOffer = _asked(state, kind, 20, percent, true)
				var told: CultivationEstimate = offer.estimate(CultivationOffer.FILL)
				var done: Walk = _walk(state, kind, 20, percent, CultivationOffer.FILL, true)
				var store: CharacterInternalResourceState = _store(state, kind)
				var after: CultivationOffer = _asked(state, kind, 20, percent, true)
				# The least gain any sitting brings: less than that is left.
				var grain: int = after.gain(after.least(1))
				if store.maximum != most or store.current > most * 2 or store.current + grain <= most * 2 or after.pick(CultivationOffer.FILL) != CultivationOffer.DONE:
					wrong.append("%s %d at %d%%: %d of %d" % [kind, most, percent, store.current, store.maximum])
				if [told.current, told.maximum, told.sittings, told.rests] != [store.current, most, done.sittings, done.rests]:
					wrong.append("%s %d told %d in %d, done %d in %d" % [kind, most, told.current, told.sittings, store.current, done.sittings])
				if not done.wasted.is_empty():
					wrong.append(done.wasted[0])
	_check(wrong.is_empty(), "filled as near twice the maximum as it goes: %s" % [wrong.slice(0, 4)])
	var capped: CharacterState = _body(TrainingRun.Kind.EXERCISE, 5, 20, 16, 50)
	capped.recovery.inner_force.current = 100
	_check(_asked(capped, TrainingRun.Kind.EXERCISE, 16, 100, true).pick(CultivationOffer.FILL) == CultivationOffer.DONE, "full already: nothing to do")


## Small bodies searched through every amount at every step: the least heal_up() ticks there are,
## and the picks close to it.
func _test_least_time() -> void:
	for case: Array in [[14, 20, 3, 4, 10, 18], [15, 30, 5, 7, 14, 22], [17, 12, 6, 6, 24, 30]]:
		var state: CharacterState = _body(TrainingRun.Kind.EXERCISE, case[2], case[1], case[0], case[4])
		state.skills.set_raw_level(&"fonxanforce", case[3])
		var offer: CultivationOffer = _asked(state, TrainingRun.Kind.EXERCISE, case[0], 100, true)
		offer.ends_rested = true
		var told: CultivationEstimate = offer.estimate(case[5])
		var best: int = _searched(offer, case[0], case[1], case[4], case[5])
		var ticks: int = 0
		var ledger_ticks: Walk = _walk(state, TrainingRun.Kind.EXERCISE, case[0], 100, case[5], true)
		_finish(state, ledger_ticks, true)
		ticks = ledger_ticks.ticks
		_check(told.maximum == case[5] and best > 0 and ticks >= best and float(ticks) <= float(best) * 1.16 + 1.0, "from %d to %d with 根骨 %d: %d ticks, the least there is %d" % [case[4], case[5], case[1], ticks, best])


## Never noticeably slower than 30 a sitting (what the page offered), and on the whole a good deal
## sooner: over bodies of every sort.
func _test_against_thirty() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var shares: Array[float] = []
	var worst: String = ""
	var most: float = 0.0
	for case: int in 70:
		var force: int = random.randi_range(3, 110)
		var constitution: int = random.randi_range(10, 34)
		var age: int = random.randi_range(14, 30)
		var from: int = random.randi_range(0, force * 10)
		var state: CharacterState = _body(TrainingRun.Kind.EXERCISE, force, constitution, age, from)
		var goal: int = mini(CultivationService.exercise_cap(state), from + random.randi_range(6, 30))
		if goal <= from:
			continue
		var plain: CharacterState = state.stand_in()
		var picked: Walk = _walk(state, TrainingRun.Kind.EXERCISE, age, 100, goal, true)
		_finish(state, picked, true)
		var thirty: Walk = _walk(plain, TrainingRun.Kind.EXERCISE, age, 100, goal, true, true, 30)
		_finish(plain, thirty, true)
		var share: float = float(picked.ticks) / float(maxi(1, thirty.ticks))
		shares.append(share)
		if share > most:
			most = share
			worst = "基本内功 %d, 根骨 %d, from %d to %d: %d ticks, %d with 30 each" % [force, constitution, from, goal, picked.ticks, thirty.ticks]
	var sum: float = 0.0
	for share: float in shares:
		sum += share
	_check(shares.size() > 50 and sum / shares.size() < 0.8, "sooner than 30 a sitting: %.2f of its time over %d bodies" % [sum / shares.size(), shares.size()])
	_check(most < 1.1, "and never noticeably slower: %.2f (%s)" % [most, worst])


## Where a run ends: at its goal, at the bottleneck where the goal lies past it, at once where the
## goal is behind.
func _test_ends() -> void:
	var state: CharacterState = _body(TrainingRun.Kind.EXERCISE, 5, 20, 16, 30)
	var offer: CultivationOffer = _asked(state, TrainingRun.Kind.EXERCISE, 16, 100, true)
	_check(offer.cap == 50 and offer.rises() and offer.maximum == 30, "基本内功 5: the bottleneck at 50 (%d)" % offer.cap)
	_check(offer.pick(30) == CultivationOffer.DONE and offer.estimate(30).maximum == 30 and offer.estimate(30).sittings == 0, "there already")
	var past: CultivationEstimate = offer.estimate(80)
	_check(past.maximum == 50 and not past.tired and not past.thirsty, "past the bottleneck: as far as that")
	state.recovery.inner_force.maximum = 50
	state.recovery.inner_force.current = 50
	_check(not _asked(state, TrainingRun.Kind.EXERCISE, 16, 100, true).rises(), "at it: no further")
	# A maximum of none: a point of 内力 is over twice it.
	state = _body(TrainingRun.Kind.EXERCISE, 3, 20, 14, 0)
	offer = _asked(state, TrainingRun.Kind.EXERCISE, 14, 100, true)
	_check(offer.pick(10) == offer.least(1) and offer.estimate(10).maximum == 10, "from nothing: %d 气 for the first point" % offer.pick(10))


# --- the bodies and the walks ---------------------------------------------------------------------

## A body for `kind`: its skill at `level` with nothing enabled over it but an 内功 of no level, its
## gift, its store's maximum `most` with as much at hand, the three as race/human.c has them, whole.
func _body(kind: TrainingRun.Kind, level: int, constitution: int, age: int, most: int) -> CharacterState:
	var state := CharacterState.new()
	state.attributes.constitution = constitution
	state.attributes.spirituality = constitution
	state.skills.set_raw_level(&"force", level if kind == TrainingRun.Kind.EXERCISE else 1)
	state.skills.set_raw_level(&"fonxanforce", 0)
	state.skills.map_skill(&"force", &"fonxanforce")
	if kind == TrainingRun.Kind.MEDITATE:
		state.skills.set_raw_level(&"spells", level)
	elif kind == TrainingRun.Kind.RESPIRATE:
		state.skills.set_raw_level(&"magic", level)
	var store: CharacterInternalResourceState = _store(state, kind)
	store.maximum = most
	store.current = most
	CharacterDerivedValues.refresh_human_player_maxima(state, age)
	for resource: CharacterResourceState in [state.essence, state.vitality, state.spirit]:
		resource.effective = resource.maximum
		resource.current = resource.maximum
	state.recovery.water = 400
	state.recovery.food = 400
	return state


func _store(state: CharacterState, kind: TrainingRun.Kind) -> CharacterInternalResourceState:
	match kind:
		TrainingRun.Kind.MEDITATE:
			return state.recovery.mana
		TrainingRun.Kind.RESPIRATE:
			return state.recovery.atman
	return state.recovery.inner_force


func _asked(state: CharacterState, kind: TrainingRun.Kind, age: int, percent: int, fed: bool) -> CultivationOffer:
	var offer: CultivationOffer = CultivationOffer.of(state, kind, age, _pacing, 0, percent)
	offer.fed = fed
	return offer


## A bare offer with `strength` behind its gains.
func _offer(kind: TrainingRun.Kind, strength: int, percent: int) -> CultivationOffer:
	var state := CharacterState.new()
	state.attributes.constitution = strength
	state.attributes.spirituality = strength
	return CultivationOffer.of(state, kind, 20, _pacing, 0, percent)


## The run to `goal` by the commands themselves, each sitting picked anew from the body as it
## stands (`each` above 0: that much every time instead), resting as heal_up() goes.
func _walk(state: CharacterState, kind: TrainingRun.Kind, age: int, percent: int, goal: int, fed: bool, rests: bool = true, each: int = 0) -> Walk:
	var walk := Walk.new()
	while walk.sittings < 5000:
		var offer: CultivationOffer = _asked(state, kind, age, percent, fed)
		offer.rests = rests
		var amount: int = offer.pick(goal)
		if amount == CultivationOffer.DONE:
			return walk
		if each > 0:
			amount = each if offer.at_hand >= each else CultivationOffer.REST
		if amount == CultivationOffer.SPENT:
			walk.tired = true
			return walk
		if amount > 0:
			if each <= 0 and amount > CultivationService.MINIMUM_SOURCE_COST and offer.gain(amount - 1) == offer.gain(amount):
				walk.wasted.append("%s: %d spent where %d bring as much" % [kind, amount, amount - 1])
			var result: CultivationResult = _sit(state, kind, amount, percent)
			if result.success:
				walk.sittings += 1
				if result.completion == CultivationResult.Completion.MAXIMUM_INCREASED:
					CharacterDerivedValues.refresh_human_player_maxima(state, age)
				continue
			if not TrainingRun.rest_mends_cultivation(result) or not rests:
				walk.tired = true
				return walk
		if not _rest(state, walk, fed):
			return walk
	return walk


func _sit(state: CharacterState, kind: TrainingRun.Kind, amount: int, percent: int) -> CultivationResult:
	match kind:
		TrainingRun.Kind.MEDITATE:
			return CultivationService.meditate(state, amount, false, 0, percent)
		TrainingRun.Kind.RESPIRATE:
			return CultivationService.respirate(state, amount, false, 0, percent)
	return CultivationService.exercise(state, amount, false, 0, _pacing.player_exercise_gain, percent)


## The rests after the last sitting: until all is whole.
func _finish(state: CharacterState, walk: Walk, fed: bool) -> void:
	while not RestRules.rested(state) and walk.rests < 5000 and _rest(state, walk, fed):
		pass


## One rest: heal_up() until all is whole or it has lasted its longest; false once the water is gone.
func _rest(state: CharacterState, walk: Walk, fed: bool) -> bool:
	var skills: RecoverySkillLevels = RecoverySkillLevelsAdapter.create_snapshot(state.skills)
	var longest: int = roundi(_pacing.rest_limit_seconds / (LearnEstimate.MEAN_TICK_BEATS * _pacing.heart_beat_seconds))
	var ticks: int = 0
	while not RestRules.rested(state) and ticks < longest:
		if not RestRules.can_recover(state, fed):
			walk.thirsty = true
			break
		CharacterRecovery.apply_tick(state, skills, true, false, _pacing.player_recovery_gain, 1, fed)
		ticks += 1
	if ticks > 0:
		walk.rests += 1
		walk.ticks += ticks
	if ticks == longest and not RestRules.rested(state):
		walk.limits += 1
	# The tick that drank the last of it brought nothing (or the run would go on).
	if not RestRules.rested(state) and not RestRules.can_recover(state, fed):
		walk.thirsty = true
	return not walk.thirsty


func _minutes(ticks: int) -> int:
	return RestRules.game_minutes(ticks * LearnEstimate.MEAN_TICK_BEATS * _pacing.heart_beat_seconds, _pacing.day_length_minutes)


## The least heal_up() ticks (the last rest's too) from a maximum of `from`, all whole, to `to`,
## over every amount that brings something at every step and a rest wherever one likes: worked
## back from the end. A body whose 气 has grown since it last rested mends that point too, a tick
## after the rest (`grew`).
func _searched(offer: CultivationOffer, age: int, constitution: int, from: int, to: int) -> int:
	@warning_ignore("integer_division")
	var third: int = constitution / 3
	var recovery: int = _pacing.player_recovery_gain
	var whole: int = CharacterDerivedValues.human_maximum_vitality(age, to)
	# after[grew][气]: from a maximum just reached.
	var after: Array = [[], []]
	for grew: int in 2:
		for have: int in whole + 1:
			(after[grew] as Array).append(_rest_ticks(have, whole, grew == 1, third, to, recovery))
	for most: int in range(to - 1, from - 1, -1):
		var next_whole: int = whole
		whole = CharacterDerivedValues.human_maximum_vitality(age, most)
		var amounts: Array = []
		var last: int = 0
		for amount: int in range(CultivationService.MINIMUM_SOURCE_COST, whole + 1):
			if offer.gain(amount) > last:
				last = offer.gain(amount)
				amounts.append([amount, last])
		var by_store: Dictionary = {}
		for now: int in range(most * 2, most - 1, -1):
			var rows: Array = [[], []]
			for grew: int in 2:
				var row: Array = []
				row.resize(whole + 1)
				rows[grew] = row
			for grew: int in 2:
				for have: int in range(whole, -1, -1):
					var best: int = 1 << 30
					for pair: Array in amounts:
						if pair[0] > have:
							break
						if now + pair[1] > most * 2:
							best = mini(best, after[1 if grew == 1 or next_whole > whole else 0][have - pair[0]])
							break
						best = mini(best, by_store[now + pair[1]][grew][have - pair[0]])
					if have < whole:
						# (A whole body's own row comes first: nothing is rested for there.)
						best = mini(best, _rest_ticks(have, whole, grew == 1, third, now, recovery) + int(rows[0][whole]))
					rows[grew][have] = best
			by_store[now] = rows
		# A maximum just reached: the 内力 stands at it, the 气 is what was left.
		after = by_store[most]
	return after[0][whole]


func _rest_ticks(have: int, whole: int, grew: bool, third: int, store: int, recovery: int) -> int:
	@warning_ignore("integer_division")
	var tick: int = (third + store / 10) * recovery
	var sound: int = whole - 1 if grew else whole
	if have >= whole:
		return 0
	return maxi(1, ceili(float(sound - have) / float(tick))) + (1 if grew else 0)


func _text(state: CharacterState) -> String:
	return str([
		state.essence.current, state.essence.effective, state.essence.maximum, state.vitality.current, state.vitality.effective, state.vitality.maximum,
		state.spirit.current, state.spirit.effective, state.spirit.maximum, state.recovery.inner_force.current, state.recovery.inner_force.maximum,
		state.recovery.mana.current, state.recovery.mana.maximum, state.recovery.atman.current, state.recovery.atman.maximum, state.recovery.water, state.recovery.food,
	])


func _check(ok: bool, label: String) -> bool:
	_count += 1
	if not ok:
		_failures.append("cultivation offer: " + label)
	return ok
