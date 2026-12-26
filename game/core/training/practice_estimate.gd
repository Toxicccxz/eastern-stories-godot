class_name PracticeEstimate
extends RefCounted

## Native (练功 二; DECISIONS「练习快结算」): what a 练习 run to a level comes to, told before it
## begins. practice.c adds skill_basic / 5 + 1 each time (improve_skill()'s share and least 1) and
## draws nothing, so the count is exact while the basic skill and the place stay as they are (a
## mind gone astray, necromancy.c, breaks a run off sooner: the run says so); the time is the
## average the rests on the way take. Nothing is changed by looking.

## How the run rests where a practice cannot be paid (DECISIONS「歇的时候内力也回来」): a rest brings
## 精, 气 and 神 back, and 内力 and 法力 with them, as heal_up() does.
enum Rests {
	## The school feeds the rests (师门管茶饭).
	FED,
	## They are on the water and food the player carries, while those last.
	OWN,
	## No rest to take (a timed errand, no water): what is at hand, 气 and 神 too.
	NONE,
}

## The level reached, and the practices on the way.
var level: int = 0
var count: int = 0
## The game minutes the rests on the way likely take.
var minutes: int = 0
## Of them, what the first rest takes to mend a wound (LearnEstimate.mend_minutes()).
var mend: int = 0
## &"force" or &"mana" when that gives out before the level asked (PracticePolicy.refusal()'s
## names): `level` and `count` are then as far as it goes. `asks`: what going on asks of it at
## hand — a practice's own where the rests bring it back and there is less than that now, else the
## whole of the levels to the one it stopped short of.
var short_of: StringName = &""
var asks: int = 0
## 气 or 神 gave out with no rest to take (Rests.NONE): the run stops there, `level` and `count`
## as far as it goes. `long`: all the 气 and 神 there are would not have paid that level in one go.
var tired: bool = false
var long: bool = false
## The water the player carries gave out in a rest on the way (Rests.OWN): the same.
var thirsty: bool = false
## What the rests leave to drink or to eat, whichever is less (Rests.OWN); -1: not theirs to use.
var supplies: int = -1


## `use_id`: the use practised (its basic skill bounds the run); `target`: the level to stop at (no
## further than valid_learn() lets the art go: PracticeOffer.reach);
## `policy`: the practised skill's own (what a practice costs); `spot_percent`: the place's
## (DECISIONS「练功的地方」; 100 is ES2).
## `rests`: the practices are those the rests on the way pay for (RestLedger); with none to take
## (Rests.NONE), those the 气 and 神 at hand pay, and it takes no time.
## `ends_rested` (练完是歇好的: a run beside a teacher): the time is all its rests', the last one too.
static func of(state: CharacterState, use_id: StringName, target: int, policy: PracticePolicy, spot_percent: int, pacing: PacingDefinition, rests: Rests = Rests.FED, ends_rested: bool = false) -> PracticeEstimate:
	var estimate := PracticeEstimate.new()
	var special_id: StringName = state.skills.mapped_skill(use_id)
	var basic: int = state.skills.raw_level(use_id)
	estimate.level = state.skills.raw_level(special_id)
	@warning_ignore("integer_division")
	var amount: int = PracticeSpotDefinition.scaled(basic / 5 + 1, spot_percent)
	# improve_skill() shares among the skills with learning progress as they stand before the step:
	# a skill with no entry yet (a death took it) is counted from its second practice on.
	var learning: int = state.skills.learned_skill_ids().size()
	var entered: bool = state.skills.has_learned_progress(special_id)
	var gain: int = CharacterSkillState.shared_improvement(amount, state.attributes.spirituality, learning if entered else learning + 1)
	var first: int = gain if entered else CharacterSkillState.shared_improvement(amount, state.attributes.spirituality, learning)
	var progress: int = state.skills.learned_progress(special_id)
	var paid := policy as VitalityInnerForcePracticePolicy
	var afforded: Array = _afforded(state, paid) if paid != null and rests == Rests.NONE else [-1, &""]
	# The run's rests as they go.
	var kept: RestLedger = null
	if paid != null and rests != Rests.NONE:
		kept = RestLedger.of(state, pacing)
		if rests == Rests.OWN:
			kept.on_own_board(state)
	# practice.c: no level once the basic skill is not above (weak mode).
	while estimate.level < mini(target, basic):
		var next: int = estimate.level + 1
		# improve_skill(): the level comes once the progress is over its square, a practice at least.
		var steps: int = 1
		progress += first if estimate.count == 0 else gain
		if progress <= next * next:
			@warning_ignore("integer_division")
			steps += (next * next - progress) / gain + 1
		if kept != null:
			var before: Array = kept.mark()
			_practise(kept, paid, steps)
			if kept.stopped():
				estimate._stop_as(kept, paid, state, estimate.count + steps)
				kept.restore(before)
				break
		elif afforded[0] >= 0 and estimate.count + steps > afforded[0]:
			if afforded[1] in TrainingRun.MENDED_PRACTICE:
				# A rest would mend it and there is none: the practices paid are taken.
				estimate.tired = true
				estimate.long = [
					_pays(state.vitality.maximum, paid.required_vitality, paid.vitality_cost), _pays(state.spirit.maximum, paid.required_spirit, paid.spirit_cost),
				].any(func(most: int) -> bool: return most >= 0 and most < steps)
				estimate.count = afforded[0]
			else:
				estimate.short_of = afforded[1]
				estimate.asks = _asked(paid, estimate.short_of, estimate.count + steps)
			break
		estimate.count += steps
		estimate.level = next
		progress = 0
	if kept == null:
		return estimate
	# The rests reckoned on the way; with 练完是歇好的, the last one too.
	if kept.rests > 0:
		estimate.mend = LearnEstimate.mend_minutes(state, pacing)
		estimate.supplies = kept.supplies()
	if ends_rested and estimate.count > 0:
		kept.finish()
	estimate.minutes = kept.minutes(pacing)
	return estimate


## A single practice with no level to give (one that conjures is done for that all the same:
## PracticeConjuring): `count` 1 where it can be paid, a rest before it where it takes one; else what
## it stops for, as of() says it.
static func once(state: CharacterState, policy: PracticePolicy, pacing: PacingDefinition, rests: Rests) -> PracticeEstimate:
	var estimate := PracticeEstimate.new()
	var paid := policy as VitalityInnerForcePracticePolicy
	if paid == null:
		estimate.count = 1
	elif rests == Rests.NONE:
		var afforded: Array = _afforded(state, paid)
		if afforded[0] != 0:
			estimate.count = 1
		elif afforded[1] in TrainingRun.MENDED_PRACTICE:
			estimate.tired = true
		else:
			estimate.short_of = afforded[1]
			estimate.asks = _asked(paid, estimate.short_of, 1)
	else:
		var kept: RestLedger = RestLedger.of(state, pacing)
		if rests == Rests.OWN:
			kept.on_own_board(state)
		_practise(kept, paid, 1)
		if kept.stopped():
			estimate._stop_as(kept, paid, state, 1)
		else:
			estimate.count = 1
	return estimate


## `steps` practices on `kept`, with the rests they ask for (practice_skill() asks 气, 神, 内力 and 法力
## at hand, then takes its own of each).
static func _practise(kept: RestLedger, paid: VitalityInnerForcePracticePolicy, steps: int) -> void:
	kept.pay(Vector3i(0, paid.vitality_cost, paid.spirit_cost), Vector3i(0, paid.required_vitality, paid.required_spirit), steps, Vector3i(0, paid.inner_force_cost, paid.mana_cost), Vector3i(0, paid.required_inner_force, paid.required_mana))


## Why the run stops where `kept` did; `practices`: those on to the level it stopped short of.
func _stop_as(kept: RestLedger, paid: VitalityInnerForcePracticePolicy, state: CharacterState, practices: int) -> void:
	if kept.dry():
		thirsty = true
		return
	short_of = kept.stopped_for
	var one: int = _asked(paid, short_of, 1)
	var stored: int = state.recovery.inner_force.current if short_of == &"force" else state.recovery.mana.current
	asks = one if kept.brings(short_of) > 0 and one > stored else _asked(paid, short_of, practices)


## The practices what is at hand pays for with no rest to take, and which of 气, 内力, 法力 and 神
## gives out first ([-1, &""]: none is asked). practice_skill() asks `required` at hand, then takes
## `cost`.
static func _afforded(state: CharacterState, paid: VitalityInnerForcePracticePolicy) -> Array:
	var kee: int = _pays(state.vitality.current, paid.required_vitality, paid.vitality_cost)
	var sen: int = _pays(state.spirit.current, paid.required_spirit, paid.spirit_cost)
	# refusal()'s order: 气, 内力, 法力, 神 (神 first where the skill asks it so).
	var asked: Array = [
		[kee, &"kee"],
		[_pays(state.recovery.inner_force.current, paid.required_inner_force, paid.inner_force_cost), &"force"],
		[_pays(state.recovery.mana.current, paid.required_mana, paid.mana_cost), &"mana"],
		[sen, &"sen"],
	]
	if paid.spirit_first:
		asked.push_front([sen, &"sen"])
	var least: Array = [-1, &""]
	for entry: Array in asked:
		if entry[0] >= 0 and (least[0] < 0 or entry[0] < least[0]):
			least = entry
	return least


## What `count` practices ask of the 内力 (`which` &"force") or 法力 (&"mana") at hand, none
## coming back on the way: `required` for the last, `cost` for each before it.
static func _asked(paid: VitalityInnerForcePracticePolicy, which: StringName, count: int) -> int:
	match which:
		&"force":
			return paid.required_inner_force + maxi(0, count - 1) * paid.inner_force_cost
		&"mana":
			return paid.required_mana + maxi(0, count - 1) * paid.mana_cost
	return 0


## How many times `at_hand` passes "at least `required`, then `cost` less"; -1 for no end.
static func _pays(at_hand: int, required: int, cost: int) -> int:
	if at_hand < required:
		return 0
	if cost <= 0:
		return -1
	@warning_ignore("integer_division")
	return (at_hand - required) / cost + 1
