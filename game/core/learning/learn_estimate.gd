class_name LearnEstimate
extends RefCounted

## Native (练功 一; DECISIONS「快结算」): what a 请教 run would likely come to, told before it begins.
## Every number is learn.c's own average over its draw (improve_skill() of random(int + exp / …),
## a tenth of a lesson off either way at most over a level or two); nothing is drawn or changed, so
## looking costs nothing and what comes may differ: the page says 多半.

## The level likely reached, and the potential likely spent on the way.
var level: int = 0
var lessons: int = 0
## The game minutes the rests on the way likely take.
var minutes: int = 0


## `target`: the level to stop at; `budget`: the most potential to spend; `cost`: a lesson's 精
## (doubled, as learn.c does, while the skill is not known yet).
static func of(state: CharacterState, skill_id: StringName, cost: int, target: int, budget: int, pacing: PacingDefinition) -> LearnEstimate:
	var estimate := LearnEstimate.new()
	estimate.level = state.skills.raw_level(skill_id)
	var gain: float = mean_gain(state, skill_id)
	var progress: float = float(state.skills.learned_progress(skill_id))
	var essence: int = 0
	while estimate.level < target and estimate.lessons < budget:
		var next: int = estimate.level + 1
		# improve_skill(): the level comes once the progress is over its square.
		var needed: int = maxi(1, ceili((float(next * next) + 1.0 - progress) / gain))
		var taken: int = mini(needed, budget - estimate.lessons)
		estimate.lessons += taken
		essence += taken * (cost * 2 if estimate.level == 0 else cost)
		if taken < needed:
			break
		estimate.level = next
		progress = 0.0
	estimate.minutes = _rest_minutes(state, maxi(0, essence - state.essence.current), pacing)
	return estimate


## The average of what one lesson adds (LearnService's bound, improve_skill()'s share and least 1).
static func mean_gain(state: CharacterState, skill_id: StringName) -> float:
	var experience: int = state.progression.combat_experience
	@warning_ignore("integer_division")
	var divisor: int = LearnService.RANDOM_EXPERIENCE_BASE_DIVISOR + experience / LearnService.RANDOM_EXPERIENCE_BASE_DIVISOR
	@warning_ignore("integer_division")
	var bound: int = state.attributes.intelligence + (0 if divisor == 0 else experience / divisor)
	if bound <= 0:
		return 1.0
	var known: Array[StringName] = state.skills.learned_skill_ids()
	var share: int = maxi(1, known.size() - state.attributes.spirituality)
	var sum: int = 0
	for roll: int in bound:
		@warning_ignore("integer_division")
		sum += maxi(1, roll / share)
	return float(sum) / float(bound)


## heal_up() gives 精 con / 3 + atman / 10 a tick, a tick every 5 + random(10) beats and one.
const MEAN_TICK_BEATS: float = 10.5

static func _rest_minutes(state: CharacterState, essence: int, pacing: PacingDefinition) -> int:
	@warning_ignore("integer_division")
	var tick: int = (state.attributes.constitution / 3 + state.recovery.atman.current / 10) * maxi(1, pacing.player_recovery_gain)
	return rest_minutes_at(essence, tick, pacing)


## The game minutes heal_up() takes to give `amount` back at `tick` a tick (0: nothing to wait for).
static func rest_minutes_at(amount: int, tick: int, pacing: PacingDefinition) -> int:
	if amount <= 0 or tick <= 0:
		return 0
	var seconds: float = float(amount) / float(tick) * MEAN_TICK_BEATS * pacing.heart_beat_seconds
	return RestRules.game_minutes(seconds, pacing.day_length_minutes)
