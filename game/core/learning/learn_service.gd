class_name LearnService
extends RefCounted

const CharacterStateType := preload("res://core/characters/character_state.gd")
const TeachingContextType := preload("res://core/learning/teaching_context.gd")
const SkillDefinitionType := preload("res://core/skills/skill_definition.gd")
const SkillLearnPolicyType := preload("res://core/learning/skill_learn_policy.gd")
const SkillLearnPolicyResultType := preload(
	"res://core/learning/skill_learn_policy_result.gd"
)
const TeacherPolicyResultType := preload("res://core/learning/teacher_policy_result.gd")
const LearnResultType := preload("res://core/learning/learn_result.gd")
const EffectRegistryType := preload(
	"res://core/skills/improvement_effects/skill_improvement_effect_registry.gd"
)

const ESSENCE_COST_NUMERATOR: int = 150
const TEACHER_SPIRIT_COST_DIVISOR: int = 5
const COMBAT_EXPERIENCE_DIVISOR: int = 10
const RANDOM_EXPERIENCE_BASE_DIVISOR: int = 1000


## Deterministic translation of cmds/std/learn.c after command/world lookup.
## The order is intentionally mutation-sensitive and must not be refactored
## into an all-validations-first transaction.
## `steady` (native; pacing learn_steady_gain; DECISIONS「请教的价钱是准的」): step 16's draw gives
## way to its average (SteadyLesson), nothing drawn from `improvement_random`; every other step is
## learn.c's. False: ES2's draw.
## Native (番坊 D; DECISIONS「番坊 D」): the skill's `learn` rules written in data, judged where
## valid_learn() is — an armor type the student must wear (铁盾剑法's shield), marks whose bearer
## it never teaches (a 鬼笠馆 man and 铁盾剑法) — or NONE.
static func authored_refusal(student: CharacterStateType, context: TeachingContextType, skill: SkillDefinitionType) -> int:
	if skill == null:
		return LearnResultType.FailureReason.NONE
	if not skill.learn_requires_armor_type.is_empty() and not context.worn_armor_types.has(skill.learn_requires_armor_type):
		return LearnResultType.FailureReason.ARMOR_TYPE_MISSING
	for mark: String in skill.learn_forbids_marks:
		if student.marks.get(mark, 0) != 0:
			return LearnResultType.FailureReason.FORBIDDEN_MARK
	return LearnResultType.FailureReason.NONE


static func learn(
	student: CharacterStateType,
	context: TeachingContextType,
	skill_definition: SkillDefinitionType,
	skill_policy: SkillLearnPolicyType,
	effect_registry: EffectRegistryType = null,
	improvement_random: WorldInteractionRandomSource = null,
	steady: bool = false,
) -> LearnResultType:
	var skill_id: StringName = context.offer.skill_id
	var result: LearnResultType = LearnResultType.new(skill_id)
	_snapshot_initial(result, student, context)

	## 1. me->is_fighting().
	if context.student_is_fighting:
		return _fail(result, LearnResultType.FailureReason.STUDENT_FIGHTING)

	## 2. present()/is_character()/living() become ordered typed facts.
	if not context.teacher_is_available:
		return _fail(result, LearnResultType.FailureReason.TEACHER_UNAVAILABLE)
	if not context.teacher_is_character:
		return _fail(result, LearnResultType.FailureReason.TEACHER_NOT_CHARACTER)
	if not context.teacher_is_awake:
		return _fail(result, LearnResultType.FailureReason.TEACHER_ASLEEP)

	## 3. Preserve learn.c's private ID+generation predicate separately from
	## feature/apprentice.c's ID+legacy-name predicate used by F_MASTER.
	var admission_failure: int = admit(result, student, context)
	if admission_failure != LearnResultType.FailureReason.NONE:
		return _fail(result, admission_failure)

	## 4. LPC truthiness rejects exactly zero, not negative raw values.
	if context.teacher_raw_level == 0:
		return _fail(result, LearnResultType.FailureReason.TEACHER_SKILL_ZERO)

	## 5. Teacher prevent_learn(). No additional policy explicitly permits
	## continuation; dependency unavailable is not a gameplay rejection.
	var prevention: TeacherPolicyResultType = context.prevention_policy.evaluate(
		student,
		context,
		result.student_raw_before,
	)
	if prevention.status == TeacherPolicyResultType.Status.DEPENDENCY_UNAVAILABLE:
		return _fail(
			result,
			LearnResultType.FailureReason.PREVENTION_DEPENDENCY_UNAVAILABLE,
		)
	if prevention.status == TeacherPolicyResultType.Status.REJECTED:
		return _fail(result, LearnResultType.FailureReason.TEACHER_PREVENTED)

	## 6. Student and teacher raw comparison is strict.
	if result.student_raw_before >= context.teacher_raw_level:
		return _fail(
			result,
			LearnResultType.FailureReason.STUDENT_SKILL_NOT_BELOW_TEACHER,
		)

	## 7. SKILL_D(skill)->valid_learn(). Request integrity checks live at the
	## same boundary and never turn missing authored coverage into allow.
	if skill_definition == null or skill_definition.skill_id != skill_id:
		return _fail(result, LearnResultType.FailureReason.SKILL_DEFINITION_MISMATCH)
	if skill_policy == null or skill_policy.skill_id != skill_id:
		return _fail(result, LearnResultType.FailureReason.SKILL_POLICY_MISMATCH)
	var authored: int = authored_refusal(student, context, skill_definition)
	if authored != LearnResultType.FailureReason.NONE:
		return _fail(result, authored)
	var learn_policy_result: SkillLearnPolicyResultType = skill_policy.evaluate(student)
	result.skill_learn_policy_result = learn_policy_result
	if learn_policy_result.status == SkillLearnPolicyResultType.Status.DEPENDENCY_UNAVAILABLE:
		return _fail(
			result,
			LearnResultType.FailureReason.SKILL_LEARN_DEPENDENCY_UNAVAILABLE,
		)
	if learn_policy_result.status == SkillLearnPolicyResultType.Status.REJECTED:
		return _fail(result, LearnResultType.FailureReason.SKILL_LEARN_REJECTED)

	## 8. LPC evaluates teacher division before student division.
	if context.base_intelligence == 0:
		return _legacy_error(
			result,
			LearnResultType.FailureReason.LEGACY_TEACHER_INTELLIGENCE_DIVISION_BY_ZERO,
		)
	if student.attributes.intelligence == 0:
		return _legacy_error(
			result,
			LearnResultType.FailureReason.LEGACY_STUDENT_INTELLIGENCE_DIVISION_BY_ZERO,
		)
	var calculated_cost: int = base_essence_cost(
		context.base_intelligence,
		student.attributes.intelligence,
	)

	## 9. A raw value of zero (missing or explicit) doubles cost and writes an
	## explicit zero entry before every later rejection.
	if result.student_raw_before == 0:
		calculated_cost *= 2
		student.skills.set_raw_level(skill_id, 0)
		result.wrote_explicit_zero_skill_entry = true
		result.created_explicit_zero_skill_entry = not result.student_had_raw_entry_before
	result.calculated_essence_cost = calculated_cost
	_sync_student_state(result, student, context)

	## 10. Potential check follows the zero-entry mutation.
	if student.progression.potential_spent >= student.progression.potential:
		return _fail(result, LearnResultType.FailureReason.POTENTIAL_EXHAUSTED)

	## 11. env/no_teach follows potential.
	if context.teaching_temporarily_disabled:
		return _fail(
			result,
			LearnResultType.FailureReason.TEACHING_TEMPORARILY_DISABLED,
		)

	## 12. Exact strict teacher sen threshold.
	@warning_ignore("integer_division")
	var teacher_spirit_cost: int = calculated_cost / TEACHER_SPIRIT_COST_DIVISOR + 1
	result.teacher_spirit_cost = teacher_spirit_cost
	if context.current_spirit <= teacher_spirit_cost:
		result.completion = LearnResultType.Completion.NO_PROGRESS_TEACHER_FATIGUE
		return _fail(result, LearnResultType.FailureReason.TEACHER_TOO_TIRED)

	## 13. userp(ob) is an explicit projection policy. Negative damage would
	## error here, after the zero-entry and late checks, so preserve them.
	if context.teacher_pays_spirit_cost:
		if teacher_spirit_cost < 0:
			return _legacy_error(
				result,
				LearnResultType.FailureReason.LEGACY_NEGATIVE_TEACHER_SPIRIT_DAMAGE,
			)
		context.current_spirit -= teacher_spirit_cost
		result.teacher_spirit_after = context.current_spirit

	## 14. Only strict gin > cost can progress.
	if student.essence.current <= calculated_cost:
		var available_essence: int = student.essence.current
		result.actual_essence_cost = available_essence
		if available_essence < 0:
			return _legacy_error(
				result,
				LearnResultType.FailureReason.LEGACY_NEGATIVE_STUDENT_ESSENCE_DAMAGE,
			)
		student.essence.apply_damage(available_essence)
		result.success = true
		result.completion = LearnResultType.Completion.NO_PROGRESS_INSUFFICIENT_ESSENCE
		_sync_student_state(result, student, context)
		return result

	## 15. Martial experience gate uses the raw level before this Learn.
	if skill_definition.skill_type == SkillDefinitionType.Type.MARTIAL:
		var required_experience: int = required_combat_experience(result.student_raw_before)
		result.required_combat_experience = required_experience
		if required_experience > student.progression.combat_experience:
			if not _apply_student_essence_cost(result, student, context, calculated_cost):
				return result
			result.success = true
			result.completion = LearnResultType.Completion.NO_PROGRESS_COMBAT_EXPERIENCE
			return result

	## 16. learned_points changes before random() and improve_skill().
	student.progression.potential_spent += 1
	result.potential_spent_after = student.progression.potential_spent

	## LPC evaluates the nested denominator only on the actual progress path.
	@warning_ignore("integer_division")
	var random_denominator: int = (
		RANDOM_EXPERIENCE_BASE_DIVISOR
		+ student.progression.combat_experience / RANDOM_EXPERIENCE_BASE_DIVISOR
	)
	if random_denominator == 0:
		return _legacy_error(
			result,
			LearnResultType.FailureReason.LEGACY_RANDOM_DENOMINATOR_DIVISION_BY_ZERO,
		)
	@warning_ignore("integer_division")
	var random_upper_bound: int = (
		student.attributes.intelligence
		+ student.progression.combat_experience / random_denominator
	)
	result.random_upper_bound = random_upper_bound
	# Runtime draws here, after spent and bound evaluation, never during a quote.
	# Existing deterministic contexts remain testable without a runtime generator.
	var improvement_roll: int = context.deterministic_improvement_roll
	if steady:
		# The lessons of a life counted by learned_points as it stood before this one.
		improvement_roll = SteadyLesson.roll(
			random_upper_bound, student.attributes.spirituality,
			student.skills.learning_count(), result.potential_spent_before,
		)
	elif improvement_random != null:
		improvement_roll = improvement_random.legacy_random(random_upper_bound)
	elif random_upper_bound <= 0:
		improvement_roll = 0
	result.deterministic_improvement_roll = improvement_roll
	if not steady and random_upper_bound > 0 and (
		improvement_roll < 0
		or improvement_roll >= random_upper_bound
	):
		return _legacy_error(
			result,
			LearnResultType.FailureReason.INVALID_DETERMINISTIC_ROLL,
		)

	## 17. Existing generic progression executes exactly once.
	result.skill_improvement = student.skills.improve_skill(
		skill_id,
		improvement_roll,
		student.attributes.spirituality,
	)

	## 18. Reuse the same authored callback pipeline as Practice/Selflearn.
	var registry: EffectRegistryType = effect_registry
	if registry == null:
		registry = EffectRegistryType.new()
		registry.register_legacy_defaults()
	result.authored_effect = registry.apply(student, result.skill_improvement)

	## 19. gin damage occurs after skill_improved(). A negative cost would have
	## raised feature/damage.c::receive_damage() here, preserving prior effects.
	if not _apply_student_essence_cost(result, student, context, calculated_cost):
		return result
	result.success = true
	result.completion = (
		LearnResultType.Completion.LEVEL_INCREASED
		if result.skill_improvement.leveled_up
		else LearnResultType.Completion.PROGRESSED
	)
	return result


## learn.c's teacher check (step 3): sets `result.relationship_admission` and returns
## FailureReason.NONE, or the failure. The recognition policy may draw (its refusal line).
static func admit(
	result: LearnResultType,
	student: CharacterStateType,
	context: TeachingContextType,
) -> int:
	var is_learn_private_direct: bool = (
		student.apprenticeship.has_master()
		and student.apprenticeship.master_teacher_id == context.teacher_id
		and student.family.generation == context.teacher_generation + 1
	)
	if is_learn_private_direct:
		result.relationship_admission = LearnResultType.RelationshipAdmission.LEARN_PRIVATE_DIRECT
	elif context.teacher_is_spouse:
		result.relationship_admission = LearnResultType.RelationshipAdmission.SPOUSE_EXEMPTION
	elif (
		student.family.has_family()
		and context.teacher_family_id != &""
		and student.family.family_id == context.teacher_family_id
		and context.legacy_family_privileges == -1
	):
		result.relationship_admission = (
			LearnResultType.RelationshipAdmission.SAME_FAMILY_FULL_PRIVILEGE
		)
	else:
		var recognition: TeacherPolicyResultType = context.recognition_policy.evaluate(
			student,
			context,
		)
		if recognition.status == TeacherPolicyResultType.Status.NO_ADDITIONAL_POLICY:
			return LearnResultType.FailureReason.RECOGNITION_POLICY_ABSENT
		if recognition.status == TeacherPolicyResultType.Status.DEPENDENCY_UNAVAILABLE:
			return LearnResultType.FailureReason.RECOGNITION_DEPENDENCY_UNAVAILABLE
		if recognition.status != TeacherPolicyResultType.Status.ALLOWED:
			return LearnResultType.FailureReason.RECOGNITION_REJECTED
		result.relationship_admission = (
			LearnResultType.RelationshipAdmission.AUTHORED_RECOGNITION
		)
	return LearnResultType.FailureReason.NONE


## learn.c's gin cost before a new skill's doubling: 150 / the teacher's int + 150 / the
## student's (neither 0).
@warning_ignore("integer_division")
static func base_essence_cost(teacher_intelligence: int, student_intelligence: int) -> int:
	return (
		ESSENCE_COST_NUMERATOR / teacher_intelligence
		+ ESSENCE_COST_NUMERATOR / student_intelligence
	)


## learn.c's martial experience gate: a raw level of `raw_level` learns only with at
## least this much combat_exp.
@warning_ignore("integer_division")
static func required_combat_experience(raw_level: int) -> int:
	return raw_level * raw_level * raw_level / COMBAT_EXPERIENCE_DIVISOR


static func _snapshot_initial(
	result: LearnResultType,
	student: CharacterStateType,
	context: TeachingContextType,
) -> void:
	result.student_had_raw_entry_before = student.skills.has_raw_level(result.skill_id)
	result.student_raw_before = student.skills.raw_level(result.skill_id)
	result.student_raw_after = result.student_raw_before
	result.learned_before = student.skills.learned_progress(result.skill_id)
	result.learned_after = result.learned_before
	result.potential_spent_before = student.progression.potential_spent
	result.potential_spent_after = result.potential_spent_before
	result.essence_before = student.essence.current
	result.essence_after = result.essence_before
	result.teacher_spirit_before = context.current_spirit
	result.teacher_spirit_after = result.teacher_spirit_before
	result.deterministic_improvement_roll = context.deterministic_improvement_roll


static func _sync_student_state(
	result: LearnResultType,
	student: CharacterStateType,
	context: TeachingContextType,
) -> void:
	result.student_raw_after = student.skills.raw_level(result.skill_id)
	result.learned_after = student.skills.learned_progress(result.skill_id)
	result.potential_spent_after = student.progression.potential_spent
	result.essence_after = student.essence.current
	result.teacher_spirit_after = context.current_spirit


static func _apply_student_essence_cost(
	result: LearnResultType,
	student: CharacterStateType,
	context: TeachingContextType,
	cost: int,
) -> bool:
	result.actual_essence_cost = cost
	if cost < 0:
		_legacy_error(
			result,
			LearnResultType.FailureReason.LEGACY_NEGATIVE_STUDENT_ESSENCE_DAMAGE,
		)
		_sync_student_state(result, student, context)
		return false
	student.essence.apply_damage(cost)
	_sync_student_state(result, student, context)
	return true


static func _fail(result: LearnResultType, reason: int) -> LearnResultType:
	result.success = false
	result.failure_reason = reason
	return result


static func _legacy_error(result: LearnResultType, reason: int) -> LearnResultType:
	result.success = false
	result.failure_reason = reason
	result.completion = LearnResultType.Completion.LEGACY_ERROR
	return result
