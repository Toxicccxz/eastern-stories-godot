class_name NpcTeacher
extends RefCounted

## An NPC as cmds/std/learn.c sees it: what it can teach and the TeachingContext
## of one request, from its definition (NpcTeaching) and its current state.
## Teachers are data: any NPC whose family or recognize_apprentice() admits a
## student teaches the skills it has that skills.json defines.


## The skills `definition` teaches, in its authored order.
static func teachable_skills(definition: NpcDefinition, catalog: ContentCatalog) -> Array[StringName]:
	var result: Array[StringName] = []
	if definition == null or catalog == null or definition.teaching() == null or not definition.teaching().can_teach():
		return result
	for skill: NpcSkillLevelDefinition in definition.skill_levels():
		if skill.raw_level > 0 and catalog.skill(skill.skill_id) != null:
			result.append(skill.skill_id)
	return result


## What `definition` offers `student` (the 请教 list): every skill it teaches, or, to one outside its
## family it recognises by a rule for some skills only (DECISIONS「只教这几门」), those.
static func taught_to(definition: NpcDefinition, catalog: ContentCatalog, student: CharacterState) -> Array[StringName]:
	var skills: Array[StringName] = teachable_skills(definition, catalog)
	var teaching: NpcTeaching = null if definition == null else definition.teaching()
	if teaching == null or student == null or (not teaching.family_id.is_empty() and student.family.family_id == teaching.family_id):
		return skills
	var rule: NpcTeaching.RecognizeRule = teaching.recognize(student.family.family_id, student.marks)
	if rule == null or rule.skills.is_empty() or not rule.accept:
		return skills
	return skills.filter(func(skill_id: StringName) -> bool: return rule.skills.has(skill_id))


## learn.c's facts about the teacher for one request: present and a character
## (`here`), living(), query("int"), query("sen"), its raw skill level and family
## (with its privs: only -1 teaches every member).
## An NPC never pays sen (only userp(ob) does).
static func context(npc: NpcRuntimeState, skill_id: StringName, here: bool, student_fighting: bool, random: WorldInteractionRandomSource, worn_armor_types: Array[StringName] = []) -> TeachingContext:
	var state: CharacterState = npc.character_state
	var result: TeachingContext = _of(npc.definition(), skill_id, state.skills.raw_level(skill_id), state.attributes.intelligence, state.spirit.current, random, worn_armor_types)
	result.teacher_is_available = here and npc.exists_in_map and npc.life_status != CharacterRuntimeLifeStatus.Value.DEAD
	result.teacher_is_awake = npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE
	result.student_is_fighting = student_fighting
	return result


## The same facts for a teacher the player is not before, from the definition alone: taken as at hand,
## awake and rested (the 武学谱's 下一步 asks whether they would teach it). Nothing is drawn.
static func at_hand(definition: NpcDefinition, skill_id: StringName, worn_armor_types: Array[StringName] = []) -> TeachingContext:
	var level: int = 0
	for skill: NpcSkillLevelDefinition in definition.skill_levels():
		if skill.skill_id == skill_id:
			level = skill.raw_level
	return _of(definition, skill_id, level, RESTED_INTELLIGENCE, RESTED_SPIRIT, WorldInteractionRandomSource.new(), worn_armor_types)


## What at_hand() takes an unseen teacher's int and sen to be (a lesson's 精 is asked where it is given).
const RESTED_INTELLIGENCE: int = 20
const RESTED_SPIRIT: int = 1000


static func _of(definition: NpcDefinition, skill_id: StringName, level: int, intelligence: int, spirit: int, random: WorldInteractionRandomSource, worn_armor_types: Array[StringName]) -> TeachingContext:
	var teaching: NpcTeaching = definition.teaching()
	var result := TeachingContext.new(
		definition.definition_id, TeachingOffer.new(skill_id), level, intelligence, spirit,
		&"" if teaching == null else teaching.family_id,
		0 if teaching == null else teaching.family_generation,
		teaching.family_privileges if teaching != null and teaching.has_family() else 0,
		definition.display_name,
	)
	result.worn_armor_types = worn_armor_types
	result.recognition_policy = NpcRecognitionPolicy.new(teaching, random)
	if teaching != null and teaching.f_master:
		result.prevention_policy = FMasterTeacherPreventionPolicy.new()
	return result
