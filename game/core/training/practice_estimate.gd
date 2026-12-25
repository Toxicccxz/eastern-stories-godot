class_name PracticeEstimate
extends RefCounted

## Native (练功 二; DECISIONS「练习快结算」): what a 练习 run to a level comes to, told before it
## begins. practice.c adds skill_basic / 5 + 1 each time (improve_skill()'s share and least 1) and
## draws nothing, so the count is exact while the basic skill and the place stay as they are (a
## mind gone astray, necromancy.c, breaks a run off sooner: the run says so); the time is the
## average the rests on the way take. Nothing is changed by looking.

## How the run rests where a practice cannot be paid (DECISIONS「歇的时候内力也回来」).
enum Rests {
	## 精, 气 and 神 come back; the 内力 and 法力 are those at hand (beside a teacher whose place
	## does not feed the player).
	PLAIN,
	## The school feeds the rests: they bring 内力 and 法力 back as well, as heal_up() does.
	FED,
	## So do they by oneself (the 武学 page), while the water and food the player carries last.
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
## hand — the whole of the level it stopped short of where nothing comes back on the way, a
## practice's own where the rests bring it back (it stopped rested, with less than that).
var short_of: StringName = &""
var asks: int = 0
## 气 or 神 gave out with no rest to take (`at_hand`): the run stops there, `level` and `count`
## as far as it goes. `long`: all the 气 and 神 there are would not have paid that level in one go.
var tired: bool = false
var long: bool = false
## The water the player carries gave out in a rest on the way (Rests.OWN): the same.
var thirsty: bool = false
## What the rests leave to drink or to eat, whichever is less (Rests.OWN); -1: not theirs to use.
var supplies: int = -1


## `use_id`: the use practised (its basic skill bounds the run); `target`: the level to stop at;
## `policy`: the practised skill's own (what a practice costs); `spot_percent`: the place's
## (DECISIONS「练功的地方」; 100 is ES2). `basic_level` (练功 三): the basic skill's level the run would
## find, where lessons planned before it raise that first (TrainingPlan); -1: as it stands.
## `ends_rested` (练完是歇好的: a run beside a teacher): the time is all its rests', the last one too.
## `at_hand`: the 气 and 神 a run with no rest to take has (Rests.NONE; below 0: the player's own):
## the practices are those they pay, and it takes no time.
## `rests` (DECISIONS「歇的时候内力也回来」): where they bring 内力 and 法力 back, the practices are
## those the rests on the way pay for (RestLedger); else those the 内力 and 法力 at hand pay.
static func of(state: CharacterState, use_id: StringName, target: int, policy: PracticePolicy, spot_percent: int, pacing: PacingDefinition, basic_level: int = -1, ends_rested: bool = false, at_hand: Vector2i = Vector2i(-1, -1), rests: Rests = Rests.PLAIN) -> PracticeEstimate:
	var estimate := PracticeEstimate.new()
	var special_id: StringName = state.skills.mapped_skill(use_id)
	var basic: int = state.skills.raw_level(use_id) if basic_level < 0 else basic_level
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
	if rests == Rests.NONE and at_hand.x < 0:
		at_hand = Vector2i(state.vitality.current, state.spirit.current)
	var afforded: Array = [-1, &""] if paid == null else _afforded(state, paid, at_hand)
	# The run's rests as they go, where they bring 内力 and 法力 back.
	var kept: RestLedger = null
	if rests in [Rests.FED, Rests.OWN] and paid != null and at_hand.x < 0:
		kept = RestLedger.of(state, pacing, true)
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
			kept.pay(Vector3i(0, paid.vitality_cost, paid.spirit_cost), Vector3i(0, paid.required_vitality, paid.required_spirit), steps, Vector3i(0, paid.inner_force_cost, paid.mana_cost), Vector3i(0, paid.required_inner_force, paid.required_mana))
			if kept.stopped():
				if kept.dry():
					estimate.thirsty = true
				else:
					estimate.short_of = kept.stopped_for
					estimate.asks = _asked(paid, estimate.short_of, 1 if kept.brings(estimate.short_of) > 0 else estimate.count + steps)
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
	if paid == null or at_hand.x >= 0:
		return estimate
	if kept != null:
		# The rests reckoned on the way; with 练完是歇好的, the last one too.
		if kept.rests > 0:
			estimate.mend = LearnEstimate.mend_minutes(state, pacing)
			estimate.supplies = kept.supplies()
		if ends_rested and estimate.count > 0:
			kept.finish()
		estimate.minutes = kept.minutes(pacing)
		return estimate
	if ends_rested:
		var ledger: RestLedger = RestLedger.of(state, pacing)
		ledger.pay(Vector3i(0, paid.vitality_cost, paid.spirit_cost), Vector3i(0, paid.required_vitality, paid.required_spirit), estimate.count)
		if estimate.count > 0:
			ledger.finish()
		estimate.minutes = ledger.minutes(pacing)
		return estimate
	var gain_of_rest: int = maxi(1, pacing.player_recovery_gain)
	@warning_ignore("integer_division")
	var constitution: int = state.attributes.constitution / 3
	@warning_ignore("integer_division")
	var kee: int = LearnEstimate.rest_minutes_at(estimate.count * paid.vitality_cost - state.vitality.current, (constitution + state.recovery.inner_force.current / 10) * gain_of_rest, pacing, state.vitality.maximum, paid.vitality_cost)
	@warning_ignore("integer_division")
	var sen: int = LearnEstimate.rest_minutes_at(estimate.count * paid.spirit_cost - state.spirit.current, (constitution + state.recovery.mana.current / 10) * gain_of_rest, pacing, state.spirit.maximum, paid.spirit_cost)
	estimate.minutes = maxi(kee, sen)
	if estimate.minutes > 0:
		estimate.mend = LearnEstimate.mend_minutes(state, pacing)
		estimate.minutes += estimate.mend
	return estimate


## The practices the 内力 and 法力 at hand pay for (and, with no rest to take, the 气 and 神 of
## `at_hand`; below 0: a rest brings those back), and which gives out first ([-1, &""]: none is
## asked). practice_skill() asks `required` at hand, then takes `cost`.
static func _afforded(state: CharacterState, paid: VitalityInnerForcePracticePolicy, at_hand: Vector2i = Vector2i(-1, -1)) -> Array:
	var kee: int = -1 if at_hand.x < 0 else _pays(at_hand.x, paid.required_vitality, paid.vitality_cost)
	var sen: int = -1 if at_hand.y < 0 else _pays(at_hand.y, paid.required_spirit, paid.spirit_cost)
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
