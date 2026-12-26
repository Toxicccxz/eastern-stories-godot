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
## The rests a run by trial takes (by_trial(): the one it ends with too, where it ends rested).
var rests: int = 0
## `level` and `lessons` are the run's own to the point (by_trial(): lessons that draw nothing,
## counted on a stand-in, for a run whose rests are sure, that needs none or has none to take);
## the page says them without 多半.
var exact: bool = false
## The run has no rest to take and stops where 精 gives out (LessonTrial.tired), short of what
## was asked; `bar`: why it has none, a TrainingLines message for the slip ("" unsaid).
var tired: bool = false
var bar: String = ""


## `target`: the level to stop at; `budget`: the most potential to spend; `cost`: a lesson's 精
## (doubled, as learn.c does, while the skill is not known yet).
static func of(state: CharacterState, skill_id: StringName, cost: int, target: int, budget: int, pacing: PacingDefinition) -> LearnEstimate:
	var estimate := LearnEstimate.new()
	estimate.level = state.skills.raw_level(skill_id)
	var gain: float = mean_gain(state, skill_id)
	var progress: float = float(state.skills.learned_progress(skill_id))
	var essence: int = 0
	# 练完是歇好的: the time is all the run's rests', the last one too.
	var ledger: RestLedger = RestLedger.of(state, pacing) if ends_rested(pacing) else null
	while estimate.level < target and estimate.lessons < budget:
		var next: int = estimate.level + 1
		# improve_skill(): the level comes once the progress is over its square.
		var needed: int = maxi(1, ceili((float(next * next) + 1.0 - progress) / gain))
		var taken: int = mini(needed, budget - estimate.lessons)
		estimate.lessons += taken
		var each: int = cost * 2 if estimate.level == 0 else cost
		essence += taken * each
		if ledger != null:
			ledger.pay(Vector3i(each, 0, 0), Vector3i(each + 1, 0, 0), taken)
		if taken < needed:
			break
		estimate.level = next
		progress = 0.0
	if ledger != null:
		if estimate.lessons > 0:
			ledger.finish()
		estimate.minutes = ledger.minutes(pacing)
		return estimate
	estimate.minutes = rest_minutes(state, maxi(0, essence - state.essence.current), pacing, cost)
	if estimate.minutes > 0:
		estimate.minutes += mend_minutes(state, pacing)
	return estimate


## 请教一页 一 (DECISIONS「请教的价钱是准的」; pacing learn_steady_gain): the same told from lessons
## taken on a stand-in (`trial`, fresh: LessonTrial), which draw nothing, so the level and the
## potential are what the run comes to. Where the run ends rested (pacing training_ends_rested)
## the time is all its rests', the last one too (RestLedger).
## `whole` (请教一页 二; DECISIONS「只学整级」): whole levels only (LessonTrial.take_level()).
static func by_trial(state: CharacterState, trial: LessonTrial, skill_id: StringName, target: int, budget: int, pacing: PacingDefinition, whole: bool = false) -> LearnEstimate:
	var estimate := LearnEstimate.new()
	var unrested: bool = trial.resting == LessonTrial.Rests.NONE
	if not unrested:
		# The rests on the way are counted whether or not the run ends with one.
		trial.ledger = RestLedger.of(state, pacing)
	if whole:
		# 只学整级: a level is taken where the potential pays for all of it.
		while trial.student.skills.raw_level(skill_id) < target:
			var given: int = trial.take_level(skill_id, budget - estimate.lessons if budget >= 0 else -1)
			if given <= 0:
				break
			estimate.lessons += given
	else:
		estimate.lessons = trial.take_to(skill_id, target, budget)
	estimate.level = trial.student.skills.raw_level(skill_id)
	if unrested:
		# No rest on the way nor at the end: the lessons the 精 at hand pays, and no time.
		estimate.exact = true
		estimate.tired = trial.tired
		estimate.bar = trial.bar if trial.tired else ""
		return estimate
	# A run that cannot be sure of its rests is the trial's own only while it needs none.
	estimate.exact = trial.resting == LessonTrial.Rests.SURE or trial.ledger.rests == 0
	if ends_rested(pacing):
		if estimate.lessons > 0:
			trial.ledger.finish()
		estimate.minutes = trial.ledger.minutes(pacing)
	else:
		estimate.minutes = run_minutes(state, trial.essence, trial.dearest, pacing)
	estimate.rests = trial.ledger.rests
	return estimate


## A run beside a teacher ends with a rest to full (练完是歇好的: the knob, and the rest it rides on).
static func ends_rested(pacing: PacingDefinition) -> bool:
	return pacing.training_ends_rested and pacing.training_auto_rest


## The game minutes the rests on the way of a run of lessons take that costs `essence` 精 in all,
## `dearest` its dearest lesson: what the 精 at hand does not pay, a wound mended in the first.
static func run_minutes(state: CharacterState, essence: int, dearest: int, pacing: PacingDefinition) -> int:
	var minutes: int = rest_minutes(state, maxi(0, essence - state.essence.current), pacing, dearest)
	return minutes + mend_minutes(state, pacing) if minutes > 0 else 0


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

## The game minutes the rests take that bring `essence` points of 精 back, a lesson costing `cost`
## (0: not said).
static func rest_minutes(state: CharacterState, essence: int, pacing: PacingDefinition, cost: int = 0) -> int:
	@warning_ignore("integer_division")
	var tick: int = (state.attributes.constitution / 3 + state.recovery.atman.current / 10) * maxi(1, pacing.player_recovery_gain)
	return rest_minutes_at(essence, tick, pacing, state.essence.maximum, cost)


## The game minutes the first rest of a run takes beyond the others: a rest lasts until 精, 气 and
## 神 are whole (RestRules.rested()), and heal_up() mends what a wound took of one (its effective
## value) by the recovery gain a tick. 0 for one unhurt.
static func mend_minutes(state: CharacterState, pacing: PacingDefinition) -> int:
	var hurt: int = 0
	for resource: CharacterResourceState in [state.essence, state.vitality, state.spirit]:
		hurt = maxi(hurt, resource.maximum - resource.effective)
	if hurt <= 0:
		return 0
	var ticks: float = ceilf(float(hurt) / float(maxi(1, pacing.player_recovery_gain)))
	return RestRules.game_minutes(ticks * MEAN_TICK_BEATS * pacing.heart_beat_seconds, pacing.day_length_minutes)


## The game minutes heal_up() takes to give `amount` back at `tick` a tick (0: nothing to wait for).
## Where `pool` (the resource's most) and `cost` (what a step of the run takes) are said, by the
## rests the run makes: it rests once a step cannot be paid, each rest lasts whole ticks, and a
## tick that gives more than was spent still takes its time (one with much 内力 has 气 back in a
## tick, and a tick is the least a rest lasts).
static func rest_minutes_at(amount: int, tick: int, pacing: PacingDefinition, pool: int = 0, cost: int = 0) -> int:
	if amount <= 0 or tick <= 0:
		return 0
	var ticks: float = float(amount) / float(tick)
	if pool > 0 and cost > 0:
		# A step needs more than its cost at hand: from full, so many steps before the rest.
		@warning_ignore("integer_division")
		var spent: int = maxi(1, (pool - 1) / cost) * cost
		ticks = ceilf(float(amount) / float(spent)) * ceilf(float(spent) / float(tick))
	var seconds: float = ticks * MEAN_TICK_BEATS * pacing.heart_beat_seconds
	return RestRules.game_minutes(seconds, pacing.day_length_minutes)
