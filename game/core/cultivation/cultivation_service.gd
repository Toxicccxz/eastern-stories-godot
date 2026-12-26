class_name CultivationService
extends RefCounted

const CharacterStateType := preload("res://core/characters/character_state.gd")
const CharacterInternalResourceStateType := preload(
	"res://core/characters/character_internal_resource_state.gd"
)
const SkillIdsType := preload("res://core/skills/skill_ids.gd")
const CultivationResultType := preload("res://core/cultivation/cultivation_result.gd")

const MINIMUM_SOURCE_COST: int = 10
const REQUIRED_HEALTH_PERCENT: int = 70
const GAIN_DIVISOR: int = 300
const MAXIMUM_SKILL_MULTIPLIER: int = 10


## Pure domain translation of cmds/std/exercise.c. Runtime combat state and
## temporary skill modifiers are explicit inputs rather than service dependencies.
## `gain_multiplier` (pacing player_exercise_gain, A2) times force_gain once it is at least
## 1; 1 is ES2. `spot_percent` (as in meditate() and respirate(); DECISIONS「练功的地方」): where
## the training goes further, that percent of the formula's gain (PracticeSpotDefinition.scaled);
## 100 is ES2.
static func exercise(
	character: CharacterStateType,
	vitality_cost: int,
	is_fighting: bool,
	force_temporary_modifier: int = 0,
	gain_multiplier: int = 1,
	spot_percent: int = 100,
) -> CultivationResultType:
	var action: int = CultivationResultType.Action.EXERCISE
	if is_fighting:
		return _failure(action, CultivationResultType.FailureReason.IN_COMBAT, vitality_cost)
	if character.skills.mapped_skill(SkillIdsType.FORCE) == &"":
		return _failure(
			action,
			CultivationResultType.FailureReason.FORCE_STYLE_NOT_ENABLED,
			vitality_cost,
		)
	if vitality_cost < MINIMUM_SOURCE_COST:
		return _failure(
			action,
			CultivationResultType.FailureReason.COST_BELOW_MINIMUM,
			vitality_cost,
		)
	if character.vitality.current < vitality_cost:
		return _failure(
			action,
			CultivationResultType.FailureReason.INSUFFICIENT_VITALITY,
			vitality_cost,
		)
	if character.spirit.maximum == 0:
		return _failure(
			action,
			CultivationResultType.FailureReason.LEGACY_ZERO_MAXIMUM_SPIRIT_DIVISOR,
			vitality_cost,
		)
	if _is_below_required_health(character.spirit.current, character.spirit.maximum):
		return _failure(
			action,
			CultivationResultType.FailureReason.SPIRIT_BELOW_HEALTH_THRESHOLD,
			vitality_cost,
		)
	if character.essence.maximum == 0:
		return _failure(
			action,
			CultivationResultType.FailureReason.LEGACY_ZERO_MAXIMUM_ESSENCE_DIVISOR,
			vitality_cost,
		)
	if _is_below_required_health(character.essence.current, character.essence.maximum):
		return _failure(
			action,
			CultivationResultType.FailureReason.ESSENCE_BELOW_HEALTH_THRESHOLD,
			vitality_cost,
		)

	character.vitality.apply_damage(vitality_cost)
	var gain: int = gain_of(vitality_cost, exercise_strength(character), gain_multiplier, spot_percent)
	var skill_cap: int = exercise_cap(character, force_temporary_modifier)
	return _apply_gain(action, vitality_cost, character.recovery.inner_force, gain, skill_cap)


## Pure domain translation of cmds/std/meditate.c.
static func meditate(
	character: CharacterStateType,
	spirit_cost: int,
	is_fighting: bool,
	spells_temporary_modifier: int = 0,
	spot_percent: int = 100,
) -> CultivationResultType:
	var action: int = CultivationResultType.Action.MEDITATE
	if is_fighting:
		return _failure(action, CultivationResultType.FailureReason.IN_COMBAT, spirit_cost)
	if spirit_cost < MINIMUM_SOURCE_COST:
		return _failure(
			action,
			CultivationResultType.FailureReason.COST_BELOW_MINIMUM,
			spirit_cost,
		)
	if character.spirit.current < spirit_cost:
		return _failure(
			action,
			CultivationResultType.FailureReason.INSUFFICIENT_SPIRIT,
			spirit_cost,
		)
	if character.vitality.maximum == 0:
		return _failure(
			action,
			CultivationResultType.FailureReason.LEGACY_ZERO_MAXIMUM_VITALITY_DIVISOR,
			spirit_cost,
		)
	if _is_below_required_health(character.vitality.current, character.vitality.maximum):
		return _failure(
			action,
			CultivationResultType.FailureReason.VITALITY_BELOW_HEALTH_THRESHOLD,
			spirit_cost,
		)
	if character.essence.maximum == 0:
		return _failure(
			action,
			CultivationResultType.FailureReason.LEGACY_ZERO_MAXIMUM_ESSENCE_DIVISOR,
			spirit_cost,
		)
	if _is_below_required_health(character.essence.current, character.essence.maximum):
		return _failure(
			action,
			CultivationResultType.FailureReason.ESSENCE_BELOW_HEALTH_THRESHOLD,
			spirit_cost,
		)

	character.spirit.apply_damage(spirit_cost)
	var gain: int = gain_of(spirit_cost, meditate_strength(character, spells_temporary_modifier), 1, spot_percent)
	var skill_cap: int = meditate_cap(character)
	return _apply_gain(action, spirit_cost, character.recovery.mana, gain, skill_cap)


## Pure domain translation of cmds/std/respirate.c.
static func respirate(
	character: CharacterStateType,
	essence_cost: int,
	is_fighting: bool,
	magic_temporary_modifier: int = 0,
	spot_percent: int = 100,
) -> CultivationResultType:
	var action: int = CultivationResultType.Action.RESPIRATE
	if is_fighting:
		return _failure(action, CultivationResultType.FailureReason.IN_COMBAT, essence_cost)
	if essence_cost < MINIMUM_SOURCE_COST:
		return _failure(
			action,
			CultivationResultType.FailureReason.COST_BELOW_MINIMUM,
			essence_cost,
		)
	if character.essence.current < essence_cost:
		return _failure(
			action,
			CultivationResultType.FailureReason.INSUFFICIENT_ESSENCE,
			essence_cost,
		)
	if character.vitality.maximum == 0:
		return _failure(
			action,
			CultivationResultType.FailureReason.LEGACY_ZERO_MAXIMUM_VITALITY_DIVISOR,
			essence_cost,
		)
	if _is_below_required_health(character.vitality.current, character.vitality.maximum):
		return _failure(
			action,
			CultivationResultType.FailureReason.VITALITY_BELOW_HEALTH_THRESHOLD,
			essence_cost,
		)
	if character.spirit.maximum == 0:
		return _failure(
			action,
			CultivationResultType.FailureReason.LEGACY_ZERO_MAXIMUM_SPIRIT_DIVISOR,
			essence_cost,
		)
	if _is_below_required_health(character.spirit.current, character.spirit.maximum):
		return _failure(
			action,
			CultivationResultType.FailureReason.SPIRIT_BELOW_HEALTH_THRESHOLD,
			essence_cost,
		)

	character.essence.apply_damage(essence_cost)
	var gain: int = gain_of(essence_cost, respirate_strength(character, magic_temporary_modifier), 1, spot_percent)
	var skill_cap: int = respirate_cap(character)
	return _apply_gain(action, essence_cost, character.recovery.atman, gain, skill_cap)


static func _apply_gain(
	action: int,
	requested_cost: int,
	internal_resource: CharacterInternalResourceStateType,
	calculated_gain: int,
	skill_cap: int,
) -> CultivationResultType:
	var internal_before: int = internal_resource.current
	var maximum_before: int = internal_resource.maximum
	if calculated_gain < 1:
		return CultivationResultType.new(
			action,
			true,
			CultivationResultType.FailureReason.NONE,
			CultivationResultType.Completion.NO_GAIN,
			requested_cost,
			requested_cost,
			calculated_gain,
			internal_before,
			internal_resource.current,
			maximum_before,
			internal_resource.maximum,
		)

	var come_to: Vector2i = grown(internal_before, maximum_before, calculated_gain, skill_cap)
	var current: int = come_to.x
	var maximum: int = come_to.y
	var completion: int = CultivationResultType.Completion.GAINED
	if maximum > maximum_before:
		completion = CultivationResultType.Completion.MAXIMUM_INCREASED
	elif internal_before + calculated_gain > maximum_before * 2:
		completion = CultivationResultType.Completion.SKILL_CAP_REACHED
	internal_resource.current = current
	internal_resource.maximum = maximum

	return CultivationResultType.new(
		action,
		true,
		CultivationResultType.FailureReason.NONE,
		completion,
		requested_cost,
		requested_cost,
		calculated_gain,
		internal_before,
		current,
		maximum_before,
		maximum,
	)


static func _failure(action: int, reason: int, requested_cost: int) -> CultivationResultType:
	return CultivationResultType.new(
		action,
		false,
		reason,
		CultivationResultType.Completion.NONE,
		requested_cost,
	)


## What stands behind a gain: exercise.c's query_skill("force", 1) + query_con().
static func exercise_strength(character: CharacterStateType) -> int:
	return character.skills.raw_level(SkillIdsType.FORCE) + character.attributes.constitution


## meditate.c's query_skill("spells") + query_spi().
static func meditate_strength(character: CharacterStateType, spells_temporary_modifier: int = 0) -> int:
	return character.skills.effective_level(SkillIdsType.SPELLS, spells_temporary_modifier) + character.attributes.spirituality


## respirate.c's query_skill("magic") + query_spi().
static func respirate_strength(character: CharacterStateType, magic_temporary_modifier: int = 0) -> int:
	return character.skills.effective_level(SkillIdsType.MAGIC, magic_temporary_modifier) + character.attributes.spirituality


## What `cost` spent brings (force_gain and its like): cost * `strength` / 300; from 1 on times
## `gain_multiplier`; and the place's share of it.
static func gain_of(cost: int, strength: int, gain_multiplier: int = 1, spot_percent: int = 100) -> int:
	var gain: int = _legacy_int_divide(cost * strength, GAIN_DIVISOR)
	if gain >= 1:
		gain *= maxi(gain_multiplier, 1)
	return PracticeSpotDefinition.scaled(gain, spot_percent)


## What `gain` makes of `current` of a most `maximum`, as (current, maximum): over twice the
## maximum, the maximum grows by one (up to `skill_cap`) and the current value goes back to it.
static func grown(current: int, maximum: int, gain: int, skill_cap: int) -> Vector2i:
	if current + gain <= maximum * 2:
		return Vector2i(current + gain, maximum)
	var most: int = maximum if maximum >= skill_cap else maximum + 1
	return Vector2i(most, most)


## exercise.c's bottleneck: max_force grows no further than (force, 1 + force / 5) * 10.
static func exercise_cap(character: CharacterStateType, force_temporary_modifier: int = 0) -> int:
	var effective_force: int = character.skills.effective_level(SkillIdsType.FORCE, force_temporary_modifier)
	return (
		character.skills.raw_level(SkillIdsType.FORCE) + _legacy_int_divide(effective_force, 5)
	) * MAXIMUM_SKILL_MULTIPLIER


## meditate.c's bottleneck: max_mana grows no further than spells (raw) * 10.
static func meditate_cap(character: CharacterStateType) -> int:
	return character.skills.raw_level(SkillIdsType.SPELLS) * MAXIMUM_SKILL_MULTIPLIER


## respirate.c's bottleneck: max_atman grows no further than magic (raw) * 10.
static func respirate_cap(character: CharacterStateType) -> int:
	return character.skills.raw_level(SkillIdsType.MAGIC) * MAXIMUM_SKILL_MULTIPLIER


static func _is_below_required_health(current: int, maximum: int) -> bool:
	return _legacy_int_divide(current * 100, maximum) < REQUIRED_HEALTH_PERCENT


static func _legacy_int_divide(dividend: int, divisor: int) -> int:
	@warning_ignore("integer_division")
	return dividend / divisor
