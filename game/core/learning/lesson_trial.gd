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
## TrainingLines message the slip shows under what the run comes to ("" unsaid).
var resting: Rests = Rests.SURE
var bar: String = ""
## A lesson found 精 short with no rest to take: the run stops there.
var tired: bool = false
## Where the time is wanted too: each lesson's 精 is paid from it (the rests it comes to).
var ledger: RestLedger

var _catalog: ContentCatalog
var _policies: SkillLearnPolicyRegistry
var _effects: SkillImprovementEffectRegistry
var _context_of: Callable
var _contexts: Dictionary[StringName, TeachingContext] = {}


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
			return ahead
	var result: LearnResult = LearnService.learn(student, context, skill, policy, _effects, null, true)
	if progressed(result):
		lessons += 1
		essence += result.actual_essence_cost
		dearest = maxi(dearest, result.actual_essence_cost)
		if ledger != null:
			# learn.c: gin must be above the cost.
			ledger.pay(Vector3i(result.actual_essence_cost, 0, 0), Vector3i(result.actual_essence_cost + 1, 0, 0))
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


## The lesson added to the skill (a point of potential spent on it).
static func progressed(result: LearnResult) -> bool:
	return result != null and result.failure_reason == LearnResult.FailureReason.NONE and result.completion in [
		LearnResult.Completion.PROGRESSED, LearnResult.Completion.LEVEL_INCREASED,
	]
