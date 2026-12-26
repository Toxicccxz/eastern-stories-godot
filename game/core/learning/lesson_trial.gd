class_name LessonTrial
extends RefCounted

## Native (请教一页 一; DECISIONS「请教的价钱是准的」): a teacher's lessons taken on a stand-in of
## the student (CharacterState.stand_in()) by learn.c's own rule, to say what a run will cost
## before it begins. With learn_steady_gain a lesson draws nothing, so the count is the run's own
## to the point; the student, the teacher and the world's random source stay as they are.
## 精 is not the trial's to run short of where the run rests (`resting`): it rests where it is
## short (自动歇) and takes the same lessons after, so each lesson here finds 精 whole, and what
## the lessons take is only summed. A run with no rest to take (Rests.NONE: a timed errand holds
## it back, no water, 自动歇 off) stops at the first lesson 精 cannot pay, and so does the trial,
## from the 精 at hand (`tired`).

## The stand-in, as the lessons taken so far left it.
var student: CharacterState
## The lessons that spent a point of potential, the 精 they took, and the dearest one's.
var lessons: int = 0
var essence: int = 0
var dearest: int = 0

## How the run this stands for rests where a step cannot be paid.
enum Rests {
	## It rests and goes on, the school's own board feeding the rest: sure to its end.
	SURE,
	## It rests while the water at hand lasts: what it comes to is likely once it has to rest.
	LIKELY,
	## It has no rest to take: it stops there.
	NONE,
}

## 学会就用上 (pacing learned_art_enables) follows a first level here as it does in the run.
var enables: bool = false
## TeacherService.lesson_trial() says how the run rests, and for Rests.NONE why not: a
## TrainingLines message the page shows under what the run comes to (`bar`), and a line that says
## where a rest is to be had all the same (`way`); "" unsaid.
var resting: Rests = Rests.SURE
var bar: String = ""
var way: String = ""
## A lesson found 精 short with no rest to take: the run stops there.
var tired: bool = false
## Where the time is wanted too, or the rests are on what the player carries: each lesson's 精 is
## paid from it (the rests it comes to; ledger_of()).
var ledger: RestLedger

## Why take_level() took nothing.
enum Miss {
	NONE,
	## The potential gives out before the level comes.
	SHORT,
	## 精 gives out with no rest to take (`tired`).
	TIRED,
	## The water the player carries gives out in a rest on the way (`ledger`, on their own board).
	THIRSTY,
	## A lesson gives nothing: the teacher's or the skill's own refusal, the level waits on 实战经验.
	STUCK,
}
var missed: Miss = Miss.NONE
## The last lesson asked for (take()): what stopped a run of them.
var last: LearnResult

var _catalog: ContentCatalog
var _policies: SkillLearnPolicyRegistry
var _effects: SkillImprovementEffectRegistry
var _context_of: Callable
var _contexts: Dictionary[StringName, TeachingContext] = {}
## take_level(): the 精 of the lessons tried, owed to the ledger once the level is kept.
var _held: bool = false
var _owed: Array[int] = []


## `of`: the student as they stand (untouched); `policies`: valid_learn() as the teacher's lessons
## ask it; `effects`: skill_improved() as they apply it (null: the legacy defaults);
## `context_of`: skill ID -> the TeachingContext a lesson of it is given with, its random source
## apart from the world's (TeacherService.trial_context()).
func _init(of: CharacterState, catalog: ContentCatalog, policies: SkillLearnPolicyRegistry, effects: SkillImprovementEffectRegistry, context_of: Callable) -> void:
	student = of.stand_in()
	_catalog = catalog
	_policies = policies
	_effects = effects
	_context_of = context_of


## One lesson of `skill_id`: learn.c's result for it (null: this teacher has no such lesson).
func take(skill_id: StringName) -> LearnResult:
	if not _contexts.has(skill_id):
		_contexts[skill_id] = _context_of.call(skill_id) as TeachingContext
	var context: TeachingContext = _contexts[skill_id]
	if context == null:
		return null
	var skill: SkillDefinition = _catalog.skill(skill_id)
	var policy: SkillLearnPolicy = _policies.policy_for(skill_id)
	if resting != Rests.NONE:
		student.essence.effective = student.essence.maximum
		student.essence.current = student.essence.maximum
	else:
		# The run looks before each lesson and takes none that 精 cannot pay
		# (TrainingRun.look_at_learn()); with no rest to take it ends there.
		var ahead: LearnResult = LearnPreview.next(student, context, skill, policy)
		if ahead.completion == LearnResult.Completion.NO_PROGRESS_INSUFFICIENT_ESSENCE:
			tired = true
			last = ahead
			return ahead
	var result: LearnResult = LearnService.learn(student, context, skill, policy, _effects, null, true)
	last = result
	if progressed(result):
		lessons += 1
		essence += result.actual_essence_cost
		dearest = maxi(dearest, result.actual_essence_cost)
		if _held:
			_owed.append(result.actual_essence_cost)
		else:
			_pay(result.actual_essence_cost)
		if enables and result.student_raw_before == 0 and student.skills.raw_level(skill_id) > 0:
			LearnedArt.take_up(student, _catalog, skill)
	return result


## Lessons of `skill_id` until it stands at `target`, `budget` points of potential are spent
## (below 0: no such cap) or a lesson gives nothing (refused, the experience gate, no potential
## left, 精 short with no rest to take: `tired`); the lessons taken.
func take_to(skill_id: StringName, target: int, budget: int = -1) -> int:
	var taken: int = 0
	while student.skills.raw_level(skill_id) < target and (budget < 0 or taken < budget):
		if not progressed(take(skill_id)):
			break
		taken += 1
	return taken


## The rests of the run this stands for (`resting`), to be paid from: fed, or on what `state`
## carries to eat and drink; null: none to take.
func ledger_of(state: CharacterState, pacing: PacingDefinition) -> RestLedger:
	if resting == Rests.NONE:
		return null
	var kept: RestLedger = RestLedger.of(state, pacing)
	if resting == Rests.LIKELY:
		kept.on_own_board(state)
	return kept


## Native (请教一页 二; DECISIONS「只学整级」): the next level of `skill_id` whole or not at all —
## lessons until it stands one higher, kept only if `purse` points of potential pay for every one
## (below 0: what the stand-in has), none gives nothing on the way and the water lasts for the rests
## (`ledger`, where it counts it). Else the stand-in is as it was and `missed` says why. The lessons
## kept: the level's price.
func take_level(skill_id: StringName, purse: int = -1) -> int:
	var kept: CharacterState = student
	var counted: Vector3i = Vector3i(lessons, essence, dearest)
	var level: int = kept.skills.raw_level(skill_id)
	student = kept.stand_in()
	missed = Miss.NONE
	tired = false
	_held = true
	_owed.clear()
	var given: int = take_to(skill_id, level + 1, purse)
	_held = false
	if student.skills.raw_level(skill_id) > level:
		var before: Array = [] if ledger == null else ledger.mark()
		for cost: int in _owed:
			_pay(cost)
		if ledger == null or not ledger.dry():
			return given
		ledger.restore(before)
		missed = Miss.THIRSTY
	elif tired:
		missed = Miss.TIRED
	elif (purse >= 0 and given >= purse) or (last != null and last.failure_reason == LearnResult.FailureReason.POTENTIAL_EXHAUSTED):
		missed = Miss.SHORT
	else:
		missed = Miss.STUCK
	student = kept
	lessons = counted.x
	essence = counted.y
	dearest = counted.z
	return 0


## The stand-in's 精 as a rest leaves it: what a level asks of one who comes rested (a page says
## whether a rest would pay a level the 精 at hand does not).
func rest() -> void:
	student.essence.effective = student.essence.maximum
	student.essence.current = student.essence.maximum


## The stand-in is given `points` of potential the student has not: what a level would cost one
## who could pay for it (a page says how much is missing).
func fund(points: int) -> void:
	student.progression.potential += maxi(0, points)


## learn.c: gin must be above the cost.
func _pay(cost: int) -> void:
	if ledger != null:
		ledger.pay(Vector3i(cost, 0, 0), Vector3i(cost + 1, 0, 0))


## The lesson added to the skill (a point of potential spent on it).
static func progressed(result: LearnResult) -> bool:
	return result != null and result.failure_reason == LearnResult.FailureReason.NONE and result.completion in [
		LearnResult.Completion.PROGRESSED, LearnResult.Completion.LEVEL_INCREASED,
	]
