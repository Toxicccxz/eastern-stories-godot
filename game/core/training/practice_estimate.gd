class_name PracticeEstimate
extends RefCounted

## Native (练功 二; DECISIONS「练习快结算」): what a 练习 run to a level comes to, told before it
## begins. practice.c adds skill_basic / 5 + 1 each time (improve_skill()'s share and least 1) and
## draws nothing, so the count is exact while the basic skill and the place stay as they are (a
## mind gone astray, necromancy.c, breaks a run off sooner: the run says so); the time is the
## average the rests on the way take. Nothing is changed by looking.

## The level reached, and the practices on the way.
var level: int = 0
var count: int = 0
## The game minutes the rests on the way likely take.
var minutes: int = 0
## Of them, what the first rest takes to mend a wound (LearnEstimate.mend_minutes()).
var mend: int = 0
## &"force" or &"mana" when that gives out before the level asked (PracticePolicy.refusal()'s
## names; a rest does not bring them back): `level` and `count` are then as far as it goes.
var short_of: StringName = &""


## `use_id`: the use practised (its basic skill bounds the run); `target`: the level to stop at;
## `policy`: the practised skill's own (what a practice costs); `spot_percent`: the place's
## (DECISIONS「练功的地方」; 100 is ES2). `basic_level` (练功 三): the basic skill's level the run would
## find, where lessons planned before it raise that first (TrainingPlan); -1: as it stands.
## `ends_rested` (练完是歇好的: a run beside a teacher): the time is all its rests', the last one too.
static func of(state: CharacterState, use_id: StringName, target: int, policy: PracticePolicy, spot_percent: int, pacing: PacingDefinition, basic_level: int = -1, ends_rested: bool = false) -> PracticeEstimate:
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
	var afforded: Array = [-1, &""] if paid == null else _afforded(state, paid)
	# practice.c: no level once the basic skill is not above (weak mode).
	while estimate.level < mini(target, basic):
		var next: int = estimate.level + 1
		# improve_skill(): the level comes once the progress is over its square, a practice at least.
		var steps: int = 1
		progress += first if estimate.count == 0 else gain
		if progress <= next * next:
			@warning_ignore("integer_division")
			steps += (next * next - progress) / gain + 1
		if afforded[0] >= 0 and estimate.count + steps > afforded[0]:
			estimate.short_of = afforded[1]
			break
		estimate.count += steps
		estimate.level = next
		progress = 0
	if paid == null:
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


## The practices the 内力 and 法力 at hand pay for, and which of the two gives out first
## ([-1, &""]: neither is asked). practice_skill() asks `required` at hand, then takes `cost`.
static func _afforded(state: CharacterState, paid: VitalityInnerForcePracticePolicy) -> Array:
	var force: int = _pays(state.recovery.inner_force.current, paid.required_inner_force, paid.inner_force_cost)
	var mana: int = _pays(state.recovery.mana.current, paid.required_mana, paid.mana_cost)
	if force < 0 and mana < 0:
		return [-1, &""]
	# refusal() asks 内力 before 法力.
	if mana < 0 or (force >= 0 and force <= mana):
		return [force, &"force"]
	return [mana, &"mana"]


## How many times `at_hand` passes "at least `required`, then `cost` less"; -1 for no end.
static func _pays(at_hand: int, required: int, cost: int) -> int:
	if at_hand < required:
		return 0
	if cost <= 0:
		return -1
	@warning_ignore("integer_division")
	return (at_hand - required) / cost + 1
