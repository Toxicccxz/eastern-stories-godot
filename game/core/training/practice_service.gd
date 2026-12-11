class_name PracticeService
extends RefCounted

const CharacterStateType := preload("res://core/characters/character_state.gd")
const PracticePolicyType := preload("res://core/training/practice_policy.gd")
const PracticeResultType := preload("res://core/training/practice_result.gd")
const SkillLearnPolicyType := preload("res://core/learning/skill_learn_policy.gd")
const SkillLearnPolicyResultType := preload(
	"res://core/learning/skill_learn_policy_result.gd"
)
const SkillImprovementResultType := preload(
	"res://core/skills/skill_improvement_result.gd"
)
const EffectRegistryType := preload(
	"res://core/skills/improvement_effects/skill_improvement_effect_registry.gd"
)
const EffectResultType := preload(
	"res://core/skills/improvement_effects/skill_improvement_effect_result.gd"
)


## Deterministic translation of cmds/std/practice.c after text parsing. A policy that
## conjures (PracticeConjuring) draws with `random` (a legacy_random()) and refuses while
## `standing_conjured` (the name of the one an earlier practice conjured) still stands.
## `at_water`: the practiser's room has resource/water (serpentforce.c asks it first).
## With `preview` nothing changes and nothing is drawn: a refusal is the command's, and
## a practice that would go through reads PROGRESSED (a continuous run looks first).
## `spot_percent` (DECISIONS「练功的地方」): where the practice goes further, that percent of
## practice.c's improvement amount (PracticeSpotDefinition.scaled); 100 is ES2.
static func practice(
	character: CharacterStateType,
	basic_skill_id: StringName,
	practice_policy: PracticePolicyType,
	skill_learn_policy: SkillLearnPolicyType,
	is_fighting: bool,
	is_player_character: bool = true,
	effect_registry: EffectRegistryType = null,
	random: Callable = Callable(),
	standing_conjured: String = "",
	at_water: bool = true,
	preview: bool = false,
	spot_percent: int = 100,
) -> PracticeResultType:
	if is_fighting:
		return _failure(PracticeResultType.FailureReason.IN_COMBAT, basic_skill_id)

	var special_skill_id: StringName = character.skills.mapped_skill(basic_skill_id)
	if special_skill_id == &"":
		return _failure(PracticeResultType.FailureReason.SKILL_NOT_MAPPED, basic_skill_id)

	var special_level: int = character.skills.raw_level(special_skill_id)
	var basic_level: int = character.skills.raw_level(basic_skill_id)
	if special_level < 1:
		return _failure(
			PracticeResultType.FailureReason.SPECIAL_SKILL_NOT_LEARNED,
			basic_skill_id,
			special_skill_id,
		)
	if basic_level < 1:
		return _failure(
			PracticeResultType.FailureReason.BASIC_SKILL_NOT_LEARNED,
			basic_skill_id,
			special_skill_id,
		)
	## practice.c invokes the selected daemon's valid_learn() before its
	## separate practice_skill(). Reuse the same authored policy abstraction as
	## LearnService instead of maintaining a PracticePolicy duplicate.
	if skill_learn_policy == null:
		return _failure(
			PracticeResultType.FailureReason.LEARN_POLICY_NOT_AVAILABLE,
			basic_skill_id,
			special_skill_id,
		)
	if skill_learn_policy.skill_id != special_skill_id:
		return _failure(
			PracticeResultType.FailureReason.LEARN_POLICY_SKILL_MISMATCH,
			basic_skill_id,
			special_skill_id,
		)
	var learn_policy_result: SkillLearnPolicyResultType = (
		skill_learn_policy.evaluate(character)
	)
	if learn_policy_result.status == SkillLearnPolicyResultType.Status.DEPENDENCY_UNAVAILABLE:
		return _failure(
			PracticeResultType.FailureReason.VALID_LEARN_DEPENDENCY_UNAVAILABLE,
			basic_skill_id,
			special_skill_id,
			learn_policy_result,
		)
	if learn_policy_result.status != SkillLearnPolicyResultType.Status.ALLOWED:
		return _failure(
			PracticeResultType.FailureReason.VALID_LEARN_REJECTED,
			basic_skill_id,
			special_skill_id,
			learn_policy_result,
		)

	if practice_policy == null:
		return _failure(
			PracticeResultType.FailureReason.POLICY_NOT_AVAILABLE,
			basic_skill_id,
			special_skill_id,
			learn_policy_result,
		)
	if practice_policy.skill_id != special_skill_id:
		return _failure(
			PracticeResultType.FailureReason.POLICY_SKILL_MISMATCH,
			basic_skill_id,
			special_skill_id,
			learn_policy_result,
		)

	# necromancy.c practice_skill(): query_temp("mind_bug") before anything else.
	if practice_policy.conjuring != null and not standing_conjured.is_empty():
		var standing: PracticeResultType = _failure(
			PracticeResultType.FailureReason.PRACTICE_CONJURED_STANDING,
			basic_skill_id,
			special_skill_id,
			learn_policy_result,
		)
		standing.standing_conjured = standing_conjured
		return standing

	var learned_before: int = character.skills.learned_progress(special_skill_id)
	var refusal: StringName = practice_policy.refusal(character)
	var dry: bool = practice_policy.needs_water and not at_water
	if dry:
		refusal = &"water"
	var refused_now: bool = dry or (
		practice_policy.refuses(character) if preview else not practice_policy.practice(character)
	)
	if refused_now:
		var reason: int = PracticeResultType.FailureReason.PRACTICE_HOOK_REJECTED
		if refusal == &"weapon":
			reason = PracticeResultType.FailureReason.PRACTICE_WEAPON_REJECTED
		elif refusal == &"force":
			reason = PracticeResultType.FailureReason.PRACTICE_FORCE_REJECTED
		var refused := PracticeResultType.new(
			false,
			reason,
			PracticeResultType.Completion.NO_PROGRESS,
			basic_skill_id,
			special_skill_id,
			basic_level,
			special_level,
			character.skills.raw_level(special_skill_id),
			0,
			false,
			learned_before,
			character.skills.learned_progress(special_skill_id),
			null,
			null,
			learn_policy_result,
		)
		refused.refusal = refusal
		return refused

	if preview:
		return PracticeResultType.new(
			true,
			PracticeResultType.FailureReason.NONE,
			PracticeResultType.Completion.PROGRESSED,
			basic_skill_id,
			special_skill_id,
			basic_level,
			special_level,
			special_level,
			0,
			basic_level <= special_level,
			learned_before,
			learned_before,
			null,
			null,
			learn_policy_result,
		)

	# Paid for: a mind gone astray conjures its NPC and practice.c improves nothing.
	if practice_policy.conjuring != null:
		if not random.is_valid():
			push_error("practice of %s conjures but has no random source" % special_skill_id)
		var conjured: StringName = practice_policy.conjuring.draw(character, random) if random.is_valid() else &""
		if not conjured.is_empty():
			var came := PracticeResultType.new(
				false,
				PracticeResultType.FailureReason.PRACTICE_CONJURED,
				PracticeResultType.Completion.NO_PROGRESS,
				basic_skill_id,
				special_skill_id,
				basic_level,
				special_level,
				special_level,
				0,
				false,
				learned_before,
				learned_before,
				null,
				null,
				learn_policy_result,
			)
			came.conjured_npc_id = conjured
			return came

	@warning_ignore("integer_division")
	var improvement_amount: int = PracticeSpotDefinition.scaled(basic_level / 5 + 1, spot_percent)
	var weak_mode: bool = basic_level <= special_level
	var improvement: SkillImprovementResultType = character.skills.improve_skill(
		special_skill_id,
		improvement_amount,
		character.attributes.spirituality,
		weak_mode,
		is_player_character,
	)
	var registry: EffectRegistryType = effect_registry
	if registry == null:
		registry = EffectRegistryType.new()
		registry.register_legacy_defaults()
	var authored_effect: EffectResultType = registry.apply(character, improvement)
	return PracticeResultType.new(
		true,
		PracticeResultType.FailureReason.NONE,
		(
			PracticeResultType.Completion.LEVEL_INCREASED
			if improvement.leveled_up
			else PracticeResultType.Completion.PROGRESSED
		),
		basic_skill_id,
		special_skill_id,
		basic_level,
		special_level,
		character.skills.raw_level(special_skill_id),
		improvement_amount,
		weak_mode,
		learned_before,
		character.skills.learned_progress(special_skill_id),
		improvement,
		authored_effect,
		learn_policy_result,
	)


## practice.c with the basic skill not above the special one (weak mode) only adds to a
## player's learning progress; improve_skill() levels up once the progress is past
## (level + 1)^2 and sets it to 0, so what is past that is lost: continuous 练习 stops
## before it (TrainingRun.Stop.PROGRESS_FULL).
static func weak_progress_full(character: CharacterStateType, basic_skill_id: StringName) -> bool:
	var special_skill_id: StringName = character.skills.mapped_skill(basic_skill_id)
	if special_skill_id == &"":
		return false
	var special_level: int = character.skills.raw_level(special_skill_id)
	if character.skills.raw_level(basic_skill_id) > special_level:
		return false
	var next_level: int = special_level + 1
	return character.skills.learned_progress(special_skill_id) > next_level * next_level


static func _failure(
	reason: int,
	basic_skill_id: StringName,
	special_skill_id: StringName = &"",
	skill_learn_policy_result: SkillLearnPolicyResultType = null,
) -> PracticeResultType:
	return PracticeResultType.new(
		false,
		reason,
		PracticeResultType.Completion.NONE,
		basic_skill_id,
		special_skill_id,
		0,
		0,
		0,
		0,
		false,
		0,
		0,
		null,
		null,
		skill_learn_policy_result,
	)
