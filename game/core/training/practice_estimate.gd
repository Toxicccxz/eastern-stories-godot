class_name PracticeEstimate
extends RefCounted

## Native (练功 二; DECISIONS「练习快结算」): what a 练习 run to a level comes to, told before it
## begins. practice.c adds skill_basic / 5 + 1 each time (improve_skill()'s share and least 1) and
## draws nothing, so the count is exact while the basic skill and the place stay as they are; the
## time is the average the rests on the way take. Nothing is changed by looking.

## The level reached, and the practices on the way.
var level: int = 0
var count: int = 0
## The game minutes the rests on the way likely take.
var minutes: int = 0


## `use_id`: the use practised (its basic skill bounds the run); `target`: the level to stop at;
## `policy`: the practised skill's own (what a practice costs); `spot_percent`: the place's
## (DECISIONS「练功的地方」; 100 is ES2).
static func of(state: CharacterState, use_id: StringName, target: int, policy: PracticePolicy, spot_percent: int, pacing: PacingDefinition) -> PracticeEstimate:
	var estimate := PracticeEstimate.new()
	var special_id: StringName = state.skills.mapped_skill(use_id)
	var basic: int = state.skills.raw_level(use_id)
	estimate.level = state.skills.raw_level(special_id)
	var gain: int = step_gain(state, use_id, spot_percent)
	var progress: int = state.skills.learned_progress(special_id)
	# practice.c: no level once the basic skill is not above (weak mode).
	while estimate.level < mini(target, basic):
		var next: int = estimate.level + 1
		# improve_skill(): the level comes once the progress is over its square.
		@warning_ignore("integer_division")
		estimate.count += maxi(1, (next * next - progress) / gain + 1)
		estimate.level = next
		progress = 0
	var paid := policy as VitalityInnerForcePracticePolicy
	if paid == null:
		return estimate
	var gain_of_rest: int = maxi(1, pacing.player_recovery_gain)
	@warning_ignore("integer_division")
	var constitution: int = state.attributes.constitution / 3
	@warning_ignore("integer_division")
	var kee: int = LearnEstimate.rest_minutes_at(estimate.count * paid.vitality_cost - state.vitality.current, (constitution + state.recovery.inner_force.current / 10) * gain_of_rest, pacing)
	@warning_ignore("integer_division")
	var sen: int = LearnEstimate.rest_minutes_at(estimate.count * paid.spirit_cost - state.spirit.current, (constitution + state.recovery.mana.current / 10) * gain_of_rest, pacing)
	estimate.minutes = maxi(kee, sen)
	return estimate


## What one practice of `use_id` adds now: practice.c's amount at the place, then improve_skill()'s
## share among the skills learnt past the spirituality, and least 1.
static func step_gain(state: CharacterState, use_id: StringName, spot_percent: int = 100) -> int:
	@warning_ignore("integer_division")
	var amount: int = PracticeSpotDefinition.scaled(state.skills.raw_level(use_id) / 5 + 1, spot_percent)
	var share: int = state.skills.learned_skill_ids().size() - state.attributes.spirituality
	if share > 0:
		@warning_ignore("integer_division")
		amount /= share
	return maxi(1, amount)
