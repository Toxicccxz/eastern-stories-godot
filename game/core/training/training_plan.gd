class_name TrainingPlan
extends RefCounted

## Native (请教一页 二; DECISIONS「师父的安排」, after DECISIONS_HISTORY「修炼帖」): what a master arranges for a
## student in one go — every martial skill he teaches them, as far as it goes now. Which rise by
## lessons (potential, 精), which by practice (气, 内力; no potential), in what order, and what it
## comes to. The steps are ES2's own learn and practice, one after another (PlayerPlanRun): the
## plan only chooses the next one and says beforehand what it sees. Nothing is drawn or changed
## by looking.
##
## The order: lessons first, always for the lowest skill (a basic skill before a school's art
## where two stand level), a level at a time; then every practice, each as far as its basic skill
## now stands. What practice cannot raise goes by lessons as far as this teacher takes it: the
## basic skills, and the arts with no practice of their own (an inner art). A school's art that
## practice raises takes one lesson where the student has none of it (学会就用上 then puts it to
## use), and practice from there: practice costs no potential.
## 只学整级 (DECISIONS「只学整级」; with pacing learn_steady_gain): a lesson is taken only where the
## potential left pays for the whole level it works towards; a skill whose next level it does not
## pay for is passed over, the others go on.

enum How {
	## Nothing to gain here now (the page says why).
	NONE,
	## By lessons.
	LEARN,
	## By practice (after a first lesson where `opens`).
	PRACTICE,
}


class Member:
	extends RefCounted
	var skill_id: StringName
	var level: int = 0
	## The teacher's quote for it (null: not asked, not taught).
	var quote: LearnQuote
	## How far lessons take it here (its level where they take it nowhere), a lesson's 精 and what
	## one likely adds (LearnEstimate.mean_gain(): the reckoning without learn_steady_gain).
	var ceiling: int = 0
	var cost: int = 0
	var gain: float = 1.0
	## A school's art with a practice of its own (practice_skill() raises it): the map says so.
	var by_practice: bool = false
	var how: How = How.NONE
	## Its first level comes by a lesson of this plan, the rest by practice.
	var opens: bool = false
	## How far this plan's lessons take it (its level: no lesson).
	var lessons_to: int = 0
	## A step found it goes no further (PlayerPlanRun), with the lines that said so.
	var closed: bool = false
	var closed_lines: Array[ColoredLine] = []


## What the plan comes to with the potential at hand.
class Estimate:
	extends RefCounted
	## Skill ID -> the level reached.
	var levels: Dictionary[StringName, int] = {}
	## The potential spent, the practices on the way, the game minutes the rests take.
	var lessons: int = 0
	var practices: int = 0
	var minutes: int = 0
	## The rests the run takes as reckoned step by step (the one it ends with too, where it ends
	## rested).
	var rests: int = 0
	## The potential gives out with a lesson still to be had (a level it does not pay for).
	var short: bool = false
	## Skill ID -> &"force" / &"mana" where that gives out before its practice is done.
	var short_of: Dictionary[StringName, StringName] = {}
	## The levels and the potential are the run's own to the point (lessons that draw nothing,
	## counted on a stand-in: `trials`, for a run whose rests are sure, that needs none or has
	## none to take); the page says them without 大约.
	var exact: bool = false
	## The run has no rest to take and leaves what the 精, 气 and 神 at hand do not pay a whole
	## level of, short of what it could be (`tired`); or the water the player carries gives out in a
	## rest on the way (`thirsty`). `bar`: which, a TrainingLines message for the page ("" unsaid).
	var tired: bool = false
	var thirsty: bool = false
	var bar: String = ""

	## The skills that rise, in `members`' order.
	func rising(members: Array[Member]) -> Array[StringName]:
		var out: Array[StringName] = []
		for entry: Member in members:
			if int(levels.get(entry.skill_id, entry.level)) > entry.level:
				out.append(entry.skill_id)
		return out


## One skill of a run that was made: where it stood and stands (level, learning progress).
class Row:
	extends RefCounted
	var skill_id: StringName
	var how: How = How.NONE
	var from: int = 0
	var to: int = 0
	var learned_from: int = 0
	var learned_to: int = 0


## A run along the plan, once over (PlayerPlanRun), for TrainingLines.plan().
class Result:
	extends RefCounted
	var rows: Array[Row] = []
	## Lessons and practices taken; the potential spent and what is left; the rests on the way.
	var steps: int = 0
	var spent: int = 0
	var left: int = 0
	var rests: int = 0
	var rest_minutes: int = 0
	var fed: bool = false
	## The potential gave out with a lesson still to be had.
	var budget_out: bool = false
	## The step that broke the run off (a fight, 停止, no rest to be had), with the skill it was
	## for and the basic skill under a practice; null when the run went its whole way.
	var ended_by: TrainingRun
	var ended_skill: SkillDefinition
	var ended_basic: SkillDefinition
	## What the steps said that is kept (a level's line, a skill_improved() effect's), and the
	## lines of the skills that went no further (实战经验不足 …).
	var kept: Array[ColoredLine] = []
	var notes: Array[ColoredLine] = []
	## The run left what the 精, 气 and 神 at hand did not pay, with no rest to take or no water left
	## for one: why (a TrainingLines message, as authored; "": it rested, or left nothing for that).
	var bar: String = ""
	## What the student would do next, where the run shows it: &"experience" (`next_skill` waits
	## on 实战经验), &"potential" (none left), &"teacher" (he has no more to give); &"".
	var next: StringName = &""
	var next_skill: StringName = &""

	func rose() -> bool:
		for row: Row in rows:
			if row.to > row.from or row.learned_to != row.learned_from:
				return true
		return false


## Basic skills first, then the school's arts, each in the teacher's order.
var members: Array[Member] = []
## The potential at hand.
var potential: int = 0
## 请教的价钱是准的: () -> a fresh LessonTrial of this teacher's lessons for this student
## (TeacherService.lesson_trial()); with pacing learn_steady_gain estimate() takes the lessons on
## it, whole levels only. Not set: reckoned from learn.c's average, as ES2's draw leaves it.
var trials: Callable = Callable()
## (state, use) -> what practice <use> would do for `state` now, nothing changed (the map's:
## PlayerMartialArts.preview_practice_as()); (use) -> the place's percent (DECISIONS「练功的地方」).
var previews: Callable = Callable()
var spots: Callable = Callable()
## How the run rests on the way (PlayerMartialArts.practice_rests(); DECISIONS「歇的时候内力也回来」):
## fed, on what the player carries, or not at all.
var rests: PracticeEstimate.Rests = PracticeEstimate.Rests.FED

var _state: CharacterState
var _catalog: ContentCatalog
var _pacing: PacingDefinition


## `members` as the map found them (skill_id, quote, cost, by_practice), in the teacher's order;
## the plan settles how each rises.
static func of(p_members: Array[Member], state: CharacterState, catalog: ContentCatalog) -> TrainingPlan:
	var plan := TrainingPlan.new()
	plan.potential = maxi(0, state.progression.potential - state.progression.potential_spent)
	plan._state = state
	plan._catalog = catalog
	plan._pacing = catalog.pacing()
	for basics: bool in [true, false]:
		for member: Member in p_members:
			var skill: SkillDefinition = catalog.skill(member.skill_id)
			if skill != null and (skill.kind == SkillDefinition.Kind.BASIC) == basics:
				plan.members.append(member)
	for member: Member in plan.members:
		member.level = state.skills.raw_level(member.skill_id)
		member.ceiling = member.level if member.quote == null or not member.quote.taught() else maxi(member.level, member.quote.ceiling)
		member.gain = LearnEstimate.mean_gain(state, member.skill_id)
		member.lessons_to = member.level
		member.opens = false
		member.how = How.PRACTICE if member.by_practice and member.level > 0 else How.NONE
		# Nothing to pay a lesson with: what only lessons raise stays as it is this time.
		if plan.potential <= 0:
			continue
		if not member.by_practice:
			member.lessons_to = member.ceiling
		elif member.level == 0:
			member.lessons_to = mini(1, member.ceiling)
			member.opens = member.lessons_to > 0
		if member.lessons_to > member.level:
			member.how = How.PRACTICE if member.opens else How.LEARN
	return plan


func member(skill_id: StringName) -> Member:
	for entry: Member in members:
		if entry.skill_id == skill_id:
			return entry
	return null


## The skill the next lesson is for with the skills at `levels` (skill ID -> level): the lowest
## still short of where this plan's lessons take it (the first in `members` where two stand
## level); null for none. `but`: skills left out (passed over, or a lesson gave them nothing).
func next_lesson(levels: Dictionary[StringName, int], but: Array[StringName] = []) -> Member:
	var next: Member = null
	for entry: Member in members:
		if entry.closed or but.has(entry.skill_id):
			continue
		var level: int = levels.get(entry.skill_id, entry.level)
		if level >= entry.lessons_to:
			continue
		if next == null or level < int(levels.get(next.skill_id, next.level)):
			next = entry
	return next


## The skills practised once the lessons are done, in `members`' order.
func practices() -> Array[Member]:
	var out: Array[Member] = []
	for entry: Member in members:
		if entry.by_practice and not entry.closed:
			out.append(entry)
	return out


## 练习 of `skill_id` for `state` through the use that takes it furthest now (PracticeOffer), or
## null: `state` the student, or a stand-in as lessons would leave them.
func offer(state: CharacterState, skill_id: StringName) -> PracticeOffer:
	return PracticeOffer.of_skill(state, _catalog, skill_id, _preview_of(state), _percent_of(), rests) if previews.is_valid() else null


## `practice` (offer(); null: no level to be had) goes no further, or `skill_id` rises by no level at
## all, for want of a rest: what is at hand is spent and there is none to take, or the water is gone.
func held_back(state: CharacterState, skill_id: StringName, practice: PracticeOffer) -> bool:
	if practice == null and not previews.is_valid():
		return false
	var went: PracticeEstimate = PracticeOffer.next_level(state, _catalog, skill_id, _preview_of(state), _percent_of(), rests) if practice == null else practice.whole
	return went != null and (went.tired or went.thirsty)


func _preview_of(state: CharacterState) -> Callable:
	return func(use_id: StringName) -> PracticeResult: return previews.call(state, use_id) as PracticeResult


func _percent_of() -> Callable:
	return func(use_id: StringName) -> int: return int(spots.call(use_id)) if spots.is_valid() else 100


## What the run comes to with at most `budget` potential (below 0: all at hand): taken lesson by
## lesson on a stand-in where lessons draw nothing (`trials`, pacing learn_steady_gain: the run's
## own numbers, whole levels only), else reckoned from learn.c's average (likely numbers).
func estimate(budget: int = -1) -> Estimate:
	var told := Estimate.new()
	for entry: Member in members:
		told.levels[entry.skill_id] = entry.level
	var purse: int = potential if budget < 0 else clampi(budget, 0, potential)
	var trial: LessonTrial = trials.call() as LessonTrial if _pacing.learn_steady_gain and trials.is_valid() else null
	# A run with no rest to take (PlayerPlanRun: it goes as far as what is at hand pays).
	var unrested: bool = rests == PracticeEstimate.Rests.NONE
	# The run's rests, reckoned step by step: with 练完是歇好的 the time is all of theirs. They bring
	# 内力 and 法力 back, and the ledger keeps them for the practices.
	var rested: bool = LearnEstimate.ends_rested(_pacing) and not unrested
	var ledger: RestLedger = null if unrested else RestLedger.of(_state, _pacing)
	if rests == PracticeEstimate.Rests.OWN:
		ledger.on_own_board(_state)
	var essence: Vector2i = Vector2i.ZERO
	if trial != null:
		trial.ledger = ledger
		_lessons_on(trial, purse, told)
		essence = Vector2i(trial.essence, trial.dearest)
	else:
		essence = _lessons_likely(purse, told, ledger)
	if not rested and not unrested:
		told.minutes = LearnEstimate.run_minutes(_state, essence.x, essence.y, _pacing)
	# A wound is mended once, in the run's first rest.
	var mended: bool = told.minutes > 0
	# The practices find the skills as the lessons left them, and 气, 神, 内力 and 法力 (what there is to
	# eat and drink with them) as the practices before them and the rests on the way did.
	var after: CharacterState = _state.stand_in() if trial == null else trial.student
	if trial == null:
		for entry: Member in members:
			if told.levels[entry.skill_id] <= entry.level:
				continue
			after.skills.set_raw_level(entry.skill_id, told.levels[entry.skill_id])
			if entry.level == 0 and _pacing.learned_art_enables:
				LearnedArt.take_up(after, _catalog, _catalog.skill(entry.skill_id))
	if ledger != null:
		# The lessons may have raised what a tick brings back (基本内功).
		ledger.brings_as(after)
	for entry: Member in practices():
		if ledger != null:
			# The stand-in stands as the run would here: the practice is asked of what it finds.
			ledger.put_on(after)
		# Each art goes the whole levels it can (PlayerPlanRun): with no rest to take those the 气 and
		# 神 at hand pay, none of a level they do not, and the art after it finds them there.
		var chosen: PracticeOffer = offer(after, entry.skill_id)
		if held_back(after, entry.skill_id, chosen):
			told.tired = told.tired or unrested
			told.thirsty = told.thirsty or not unrested
		if chosen == null:
			continue
		var practice: PracticeEstimate = chosen.estimate(chosen.ceiling)
		told.levels[entry.skill_id] = maxi(told.levels[entry.skill_id], practice.level)
		told.practices += practice.count
		if not chosen.short_of.is_empty():
			told.short_of[entry.skill_id] = chosen.short_of
		var paid := chosen.policy() as VitalityInnerForcePracticePolicy
		if paid != null and unrested:
			after.vitality.current -= paid.vitality_cost * practice.count
			after.spirit.current -= paid.spirit_cost * practice.count
			after.recovery.inner_force.current -= paid.inner_force_cost * practice.count
			after.recovery.mana.current -= paid.mana_cost * practice.count
		elif paid != null:
			ledger.pay(
				Vector3i(0, paid.vitality_cost, paid.spirit_cost), Vector3i(0, paid.required_vitality, paid.required_spirit), practice.count,
				Vector3i(0, paid.inner_force_cost, paid.mana_cost), Vector3i(0, paid.required_inner_force, paid.required_mana),
			)
		if rested or unrested:
			continue
		told.minutes += practice.minutes - (practice.mend if mended else 0)
		mended = mended or practice.mend > 0
	if unrested:
		# The steps what is at hand pays, and no time: the run's own.
		told.exact = trial != null
		told.bar = trial.bar if told.tired and trial != null else ""
		return told
	if told.thirsty:
		told.bar = TrainingLines.PLAN_WATER
	# A run that cannot be sure of its rests is the trial's own only while it needs none.
	told.exact = trial != null and (trial.resting == LessonTrial.Rests.SURE or ledger.rests == 0)
	if rested:
		if told.lessons + told.practices > 0:
			ledger.finish()
		told.minutes = ledger.minutes(_pacing)
	told.rests = ledger.rests
	return told


## The run's own lessons on `trial`: a whole level of the lowest skill at a time, while `purse`
## pays for it and the rests are to be had (PlayerPlanRun takes them so). What the rests bring back
## follows the lessons (基本内功 raised on the way).
func _lessons_on(trial: LessonTrial, purse: int, told: Estimate) -> void:
	var passed: Array[StringName] = []
	while true:
		var next: Member = next_lesson(told.levels, passed)
		if next == null:
			return
		var left: int = purse - told.lessons
		if left <= 0:
			told.short = true
			return
		var given: int = trial.take_level(next.skill_id, left)
		if given > 0:
			told.lessons += given
			told.levels[next.skill_id] = trial.student.skills.raw_level(next.skill_id)
			if trial.ledger != null:
				trial.ledger.brings_as(trial.student)
			continue
		if trial.missed == LessonTrial.Miss.TIRED:
			# No rest to take, and this level asks more 精 than is at hand.
			told.tired = true
		elif trial.missed == LessonTrial.Miss.THIRSTY:
			told.thirsty = true
		elif trial.missed == LessonTrial.Miss.SHORT:
			told.short = true
		# Its next level is not to be had now (not paid for, or its own refusal): the others go on.
		passed.append(next.skill_id)


## The lessons as learn.c's average leaves them (no learn_steady_gain: ES2's draw), `purse` spent
## to the last point; the 精 they take in all and the dearest lesson's.
func _lessons_likely(purse: int, told: Estimate, ledger: RestLedger) -> Vector2i:
	var progress: Dictionary[StringName, float] = {}
	for entry: Member in members:
		progress[entry.skill_id] = float(_state.skills.learned_progress(entry.skill_id))
	var essence: int = 0
	var dearest: int = 0
	while true:
		var next: Member = next_lesson(told.levels)
		if next == null:
			break
		var level: int = told.levels[next.skill_id]
		dearest = maxi(dearest, next.cost)
		# improve_skill(): the level comes once the progress is over its square.
		var needed: int = maxi(1, ceili((float((level + 1) * (level + 1)) + 1.0 - progress[next.skill_id]) / next.gain))
		var taken: int = mini(needed, purse - told.lessons)
		told.lessons += taken
		var each: int = next.cost * 2 if level == 0 else next.cost
		essence += taken * each
		if ledger != null:
			ledger.pay(Vector3i(each, 0, 0), Vector3i(each + 1, 0, 0), taken)
		if taken < needed:
			told.short = true
			break
		told.levels[next.skill_id] = level + 1
		progress[next.skill_id] = 0.0
	return Vector2i(essence, dearest)
