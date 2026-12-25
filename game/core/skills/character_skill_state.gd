class_name CharacterSkillState
extends RefCounted

const SkillLoadoutType := preload("res://core/skills/skill_loadout.gd")
const SkillProgressStateType := preload("res://core/skills/skill_progress_state.gd")
const SkillImprovementResultType := preload(
	"res://core/skills/skill_improvement_result.gd"
)

## Specific typed equivalents of feature/skill.c's skills and learned maps.
## They are not exposed as a generic dbase or mutable collection.
var _raw_levels: Dictionary[StringName, int] = {}
var _learned_progress: Dictionary[StringName, int] = {}
var _has_skills_mapping: bool = false
var _has_learned_mapping: bool = false
var _loadout: SkillLoadoutType


func _init() -> void:
	## Mapping mutation stays behind map_skill()/unmap_skill() so callers cannot
	## bypass the target-presence and enable-transition boundaries.
	_loadout = SkillLoadoutType.new()


## The same skills, learning progress and mapping on their own (CharacterState.stand_in()).
func copy() -> CharacterSkillState:
	var other := CharacterSkillState.new()
	other._raw_levels = _raw_levels.duplicate()
	other._learned_progress = _learned_progress.duplicate()
	other._has_skills_mapping = _has_skills_mapping
	other._has_learned_mapping = _has_learned_mapping
	other._loadout = _loadout.copy()
	return other


## A number that changes with any level, the progress towards one, or what is enabled (TrainingFacts).
func fingerprint() -> int:
	return hash([_raw_levels, _learned_progress, _loadout.fingerprint()])


func set_raw_level(skill_id: StringName, level: int) -> void:
	_has_skills_mapping = true
	_raw_levels[skill_id] = level


func set_learned_progress(skill_id: StringName, progress: int) -> void:
	_has_learned_mapping = true
	_learned_progress[skill_id] = progress


## `probe` called as if `skill_id` were at raw `level`, then this state exactly as it was
## (how far a teacher can take a skill, LearnQuote: valid_learn() reads levels): its
## result.
func probe_raw_level(skill_id: StringName, level: int, probe: Callable) -> Variant:
	var had_mapping: bool = _has_skills_mapping
	var had_entry: bool = _raw_levels.has(skill_id)
	var before: int = _raw_levels.get(skill_id, 0)
	_has_skills_mapping = true
	_raw_levels[skill_id] = level
	var result: Variant = probe.call()
	if had_entry:
		_raw_levels[skill_id] = before
	else:
		_raw_levels.erase(skill_id)
	_has_skills_mapping = had_mapping
	return result


func remove_skill(skill_id: StringName) -> bool:
	if not _has_skills_mapping:
		return false
	_raw_levels.erase(skill_id)
	if _has_learned_mapping:
		_learned_progress.erase(skill_id)
	## feature/skill.c returns undefinedp() after deletion, so once the lazy
	## skills mapping exists the legacy return value is true even for a missing ID.
	return true


func has_raw_level(skill_id: StringName) -> bool:
	return _raw_levels.has(skill_id)


## query_skill(skill, 1): missing and explicitly absent skills both read as 0.
func raw_level(skill_id: StringName) -> int:
	return _raw_levels.get(skill_id, 0)


func learned_progress(skill_id: StringName) -> int:
	return _learned_progress.get(skill_id, 0)


func has_skills_mapping() -> bool:
	return _has_skills_mapping


func has_learned_mapping() -> bool:
	return _has_learned_mapping


## Typed, read-only persistence projections. These expose no mutable
## Dictionary and preserve the lazy-map presence facts separately.
func raw_skill_ids() -> Array[StringName]:
	return _sorted_ids(_raw_levels)


func learned_skill_ids() -> Array[StringName]:
	return _sorted_ids(_learned_progress)


func enabled_use_ids() -> Array[StringName]:
	return _loadout.enabled_use_ids()


func progress_state(skill_id: StringName) -> SkillProgressStateType:
	return SkillProgressStateType.new(
		_raw_levels.has(skill_id),
		raw_level(skill_id),
		_learned_progress.has(skill_id),
		learned_progress(skill_id),
	)


## query_skill(skill): explicit modifier input replaces query_temp("apply/...").
## The mapped special skill contributes its full raw level.
func effective_level(skill_id: StringName, temporary_modifier: int = 0) -> int:
	var value: int = temporary_modifier + raw_level(skill_id) / 2
	if _loadout.has_enabled_skill(skill_id):
		value += raw_level(_loadout.enabled_skill(skill_id))
	return value


## Low-level feature/skill.c mapping semantics: the target must have a defined
## raw entry, but the base/use skill need not be present. Definition-level
## valid_enable checks belong to SkillEnableTransition.
func map_skill(use_id: StringName, mapped_skill_id: StringName) -> bool:
	if not _has_skills_mapping or not _raw_levels.has(mapped_skill_id):
		return false
	_loadout.set_enabled_skill(use_id, mapped_skill_id)
	return true


func unmap_skill(use_id: StringName) -> bool:
	return _loadout.remove_enabled_skill(use_id)


func mapped_skill(use_id: StringName) -> StringName:
	return _loadout.enabled_skill(use_id)


## feature/skill.c skill_death_penalty(). A skill whose learning progress is
## more than half of the next level's cost loses that progress; every other
## skill drops one level and is deleted below 0. Then skill_map = 0: every
## enabled special skill is disabled.
func apply_death_penalty() -> Array[SkillDeathPenaltyChange]:
	var changes: Array[SkillDeathPenaltyChange] = []
	if not _has_skills_mapping:
		return changes
	for skill_id: StringName in _sorted_ids(_raw_levels):
		var level: int = _raw_levels[skill_id]
		@warning_ignore("integer_division")
		var progress_threshold: int = (level + 1) * (level + 1) / 2
		if _has_learned_mapping and _learned_progress.get(skill_id, 0) > progress_threshold:
			_learned_progress.erase(skill_id)
			changes.append(SkillDeathPenaltyChange.new(skill_id, level, level, true))
			continue
		if level - 1 < 0:
			_raw_levels.erase(skill_id)
			changes.append(SkillDeathPenaltyChange.new(skill_id, level, -1, false))
		else:
			_raw_levels[skill_id] = level - 1
			changes.append(SkillDeathPenaltyChange.new(skill_id, level, level - 1, false))
	_loadout.clear()
	return changes


## Trusted persistence seam used only after the typed save snapshot has been
## validated. It preserves the legacy distinction between an absent mapping
## and an existing-but-empty mapping without exposing either Dictionary.
func _restore_mapping_presence(
	has_skills_mapping: bool,
	has_learned_mapping: bool,
) -> bool:
	if not has_skills_mapping and (
		not _raw_levels.is_empty() or _loadout.size() != 0
	):
		return false
	if not has_learned_mapping and not _learned_progress.is_empty():
		return false
	_has_skills_mapping = has_skills_mapping
	_has_learned_mapping = has_learned_mapping
	return true


## improve_skill()'s share of `amount`: divided among the `learning` skills that have learning
## progress, those past the spirituality; never nothing. improve_skill() counts them before it adds
## the improved skill's own entry (an estimate that looks ahead counts the same way:
## PracticeEstimate).
static func shared_improvement(amount: int, base_spirituality: int, learning: int) -> int:
	var adjusted_amount: int = amount
	if learning > base_spirituality:
		@warning_ignore("integer_division")
		adjusted_amount /= learning - base_spirituality
	if adjusted_amount == 0:
		adjusted_amount = 1
	return adjusted_amount


## The skill has a learning-progress entry (improve_skill() adds it; a death may take it away).
func has_learned_progress(skill_id: StringName) -> bool:
	return _learned_progress.has(skill_id)


## The skills with a learning-progress entry: what improve_skill() shares a gain among.
func learning_count() -> int:
	return _learned_progress.size()


## Deterministic improve_skill() transition. The caller supplies the legacy
## userp() fact explicitly; no command, ability, or runtime dependency is used.
## Returns a typed snapshot; authored skill_improved() effects are processed by
## the separate SkillImprovementEffectRegistry.
func improve_skill(
	skill_id: StringName,
	amount: int,
	base_spirituality: int,
	weak_mode: bool = false,
	is_player_character: bool = true,
) -> SkillImprovementResultType:
	var previous_level: int = raw_level(skill_id)
	var learned_before: int = learned_progress(skill_id)
	var can_gain_raw_level: bool = not weak_mode or not is_player_character
	if can_gain_raw_level:
		_has_skills_mapping = true
		if not _raw_levels.has(skill_id):
			_raw_levels[skill_id] = 0

	var adjusted_amount: int = shared_improvement(amount, base_spirituality, _learned_progress.size())

	_has_learned_mapping = true
	_learned_progress[skill_id] = learned_progress(skill_id) + adjusted_amount
	var leveled_up: bool = false
	if can_gain_raw_level:
		var next_level: int = raw_level(skill_id) + 1
		var threshold: int = next_level * next_level
		if learned_progress(skill_id) > threshold:
			_raw_levels[skill_id] = next_level
			_learned_progress[skill_id] = 0
			leveled_up = true

	return SkillImprovementResultType.new(
		skill_id,
		previous_level,
		raw_level(skill_id),
		leveled_up,
		learned_before,
		learned_progress(skill_id),
	)


static func _sorted_ids(source: Dictionary[StringName, int]) -> Array[StringName]:
	var result: Array[StringName] = []
	result.assign(source.keys())
	result.sort_custom(
		func(left: StringName, right: StringName) -> bool:
			return String(left) < String(right)
	)
	return result
