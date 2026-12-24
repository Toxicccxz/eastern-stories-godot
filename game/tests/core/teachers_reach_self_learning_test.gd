extends RefCounted

## DECISIONS「轻功教到自学的门槛」 (全项目复查 2026-12): a basic skill one can teach oneself
## (selflearn.c: from level 40) is taught by every family that teaches it at all up to that level,
## so that the one way ends where the other begins. 山烟寺's 玄智 and 日陀罗寺's 龙若 taught 基本轻功
## to 30, ES2's own level for both: their students stood ten levels short of teaching themselves
## with nobody left to ask, and the refusal only spoke of 入门知识.

## Known and left as it is (the same gap, outside the 2026-12 pack; the PR asks the owner):
## 鬼笠馆's 早川直义 teaches 基本拳脚 to 30. Taken out of here once somebody of the family teaches
## it to 40: the check below fails then.
const KNOWN_SHORT: Dictionary[StringName, Array] = {&"family.ghost_hat_ronin": [&"unarmed"]}

var _assertions: int = 0
var _failures: Array[String] = []


func run_all() -> Dictionary[String, Variant]:
	_test_families()
	_test_the_line()
	return {"assertions": _assertions, "failures": _failures.duplicate()}


func _test_families() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var least: int = SelfLearningService.MINIMUM_RAW_SKILL_LEVEL
	# The highest level each family's people hold of each skill they teach.
	var best: Dictionary[StringName, Dictionary] = {}
	for npc: NpcDefinition in catalog.npcs():
		var teaching: NpcTeaching = npc.teaching()
		if teaching == null or teaching.family_id.is_empty():
			continue
		var taught: Array[StringName] = NpcTeacher.teachable_skills(npc, catalog)
		var levels: Dictionary = best.get_or_add(teaching.family_id, {})
		for skill: NpcSkillLevelDefinition in npc.skill_levels():
			if taught.has(skill.skill_id):
				levels[skill.skill_id] = maxi(levels.get(skill.skill_id, 0), skill.raw_level)
	_check(best.size() >= 16, "every family with people who teach was looked at: %d" % best.size())
	for family_id: StringName in best:
		for skill_id: StringName in SelfLearningService.SELF_LEARNABLE:
			var level: int = best[family_id].get(skill_id, 0)
			if level == 0:
				continue
			var known: bool = KNOWN_SHORT.get(family_id, []).has(skill_id)
			if known:
				_check(level < least, "%s teaches %s to %d now: take it out of KNOWN_SHORT" % [family_id, skill_id, level])
			else:
				_check(level >= least, "%s teaches %s only to %d: its students cannot go on by themselves before %d" % [family_id, skill_id, level, least])
	for id: StringName in [&"common.npc.bonze.master", &"fanfang.npc.lama_master"]:
		var dodge: int = 0
		for skill: NpcSkillLevelDefinition in catalog.npc(id).skill_levels():
			if skill.skill_id == &"dodge":
				dodge = skill.raw_level
		_check(dodge == least, "%s teaches 基本轻功 to %d: %d" % [id, least, dodge])


## Too low to teach oneself: the line says from which level (selflearn.c only spoke of 入门知识).
func _test_the_line() -> void:
	var state: CharacterState = NewPlayerInitializationPolicy.create(CharacterState.GENDER_MALE, "轻功").state
	var skill: SkillDefinition = GameContent.catalog().skill(&"dodge")
	for level: int in [30, 39]:
		state.skills.set_raw_level(&"dodge", level) # TEST-ONLY
		var short: SelfLearningResult = SelfLearningService.self_learn(state, &"dodge", false, 0)
		var lines: Array[String] = []
		for line: ColoredLine in TrainingLines.self_learn(short, skill):
			lines.append(line.text)
		_check(short.failure_reason == SelfLearningResult.FailureReason.RAW_SKILL_BELOW_MINIMUM and lines == ["你得有「基本轻功」的入门知识才行：要到 40 级才能自学。"], "基本轻功 %d: refused, and the line says 40: %s" % [level, lines])
	state.skills.set_raw_level(&"dodge", 40) # TEST-ONLY
	_check(SelfLearningService.self_learn(state, &"dodge", false, 0).failure_reason != SelfLearningResult.FailureReason.RAW_SKILL_BELOW_MINIMUM, "基本轻功 40: where the two masters now teach to, self-learning is open")


func _check(condition: bool, label: String) -> void:
	_assertions += 1
	if not condition:
		_failures.append(label)
