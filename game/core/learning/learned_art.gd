class_name LearnedArt
extends RefCounted

## Native (请教一页 一; DECISIONS「学会就用上」; pacing learned_art_enables): a lesson just took a
## skill from nothing to its first level, and what was waiting for that is put to use — by
## enable.c's own rule (SkillEnableService), and only where a use stands empty:
## - a school's art goes onto every use it serves whose basic skill the student knows;
## - a basic skill's use takes the art the student knows best that serves it (one learned before
##   its basic skill, which enable.c would not have then).
## A use that has an art keeps it. Enabling on 内功, 法术 or 咒文 resets 内力, 灵力 or 法力
## (enable.c, on every enable): where that would take something from the student, the use is left
## to them (`held`); the 武学 page enables, changes and takes off as ever.


class Use:
	extends RefCounted
	var use_id: StringName
	var skill: SkillDefinition

	func _init(p_use_id: StringName, p_skill: SkillDefinition) -> void:
		use_id = p_use_id
		skill = p_skill


## What was put to use, and what was left to the student because it would cost them.
var enabled: Array[Use] = []
var held: Array[Use] = []


## `learned`: the skill a lesson just gave `state` its first level of.
static func take_up(state: CharacterState, catalog: ContentCatalog, learned: SkillDefinition) -> LearnedArt:
	var told := LearnedArt.new()
	if learned == null or state.skills.raw_level(learned.skill_id) <= 0:
		return told
	if learned.kind == SkillDefinition.Kind.SPECIALIZED:
		for use_id: StringName in learned.valid_enabled_uses():
			told._put(state, learned, use_id)
		return told
	var best: SkillDefinition = null
	for skill_id: StringName in state.skills.raw_skill_ids():
		var art: SkillDefinition = catalog.skill(skill_id)
		if art == null or art.kind != SkillDefinition.Kind.SPECIALIZED or state.skills.raw_level(skill_id) <= 0 or not art.can_enable_for(learned.skill_id):
			continue
		if best == null or state.skills.raw_level(skill_id) > state.skills.raw_level(best.skill_id):
			best = art
	if best != null:
		told._put(state, best, learned.skill_id)
	return told


## Something came of it (a line is due).
func any() -> bool:
	return not enabled.is_empty() or not held.is_empty()


func _put(state: CharacterState, art: SkillDefinition, use_id: StringName) -> void:
	if not SkillUseIds.is_enable_command_use(use_id) or not state.skills.mapped_skill(use_id).is_empty() or state.skills.raw_level(use_id) <= 0:
		return
	if _costs(state, use_id):
		held.append(Use.new(use_id, art))
	elif SkillEnableService.enable(state, art, use_id).applied:
		enabled.append(Use.new(use_id, art))


## enable.c would take something from the student on this use: the internal power it resets is
## not at nothing.
static func _costs(state: CharacterState, use_id: StringName) -> bool:
	match use_id:
		SkillUseIds.FORCE:
			return state.recovery.inner_force.current != 0
		SkillUseIds.MAGIC:
			return state.recovery.atman.current != 0
		SkillUseIds.SPELLS:
			return state.recovery.mana.current != 0
	return false
