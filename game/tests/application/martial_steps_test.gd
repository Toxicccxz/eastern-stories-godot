extends RefCounted

## 武学页的「下一步」 (DECISIONS「下一步只说做得成的」): whatever it says can be done is done here by the
## game's own 激发, 练习, 请教 and 打坐, for a new disciple of every master there is, step after step
## (2026-12 review: 柳淳风's new disciple was sent to ask for 封山剑法, and he refused). What a refused
## skill wants first takes its place and says what for; what is in the way otherwise is said.
const LIU: StringName = &"common.npc.swordsman.master"
const ROUNDS: int = 60
const HANDS: Array[String] = [MartialSteps.STEP_LEARN_WHY, MartialSteps.STEP_PRACTICE_WHY]

var _count: int = 0
var _failures: Array[String] = []


func run_all(_tree: SceneTree) -> Dictionary[String, Variant]:
	_every_school()
	_the_sword_waits_for_force()
	_another_force_on()
	_no_inner_art_to_learn()
	_what_is_in_the_way()
	_short_of_a_level()
	_never_for_him()
	_a_teacher_away()
	_the_use_not_learned()
	_every_line_reads()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _catalog() -> ContentCatalog:
	return GameContent.catalog()


## A new player just taken by `master`, who wanted them (apprentice.c's first branch: no test asked).
func disciple(master: NpcDefinition, gender: StringName) -> CharacterState:
	var state: CharacterState = NewPlayerInitializationPolicy.create(gender, "试手").state
	var asked := NpcApprenticeship.new()
	asked.restore_offer(master.definition_id)
	asked.request(state, master, _catalog().family(master.teaching().family_id), 0, "")
	return state


## The masters who take disciples, and as whom one comes to them.
func schools() -> Array[Array]:
	var out: Array[Array] = []
	for npc: NpcDefinition in _catalog().npcs():
		var teaching: NpcTeaching = npc.teaching()
		if teaching == null or teaching.apprentice == null or not teaching.has_family() or teaching.apprentice.kind == NpcTeaching.Kind.REFUSES:
			continue
		var genders: Array[StringName] = [CharacterState.GENDER_MALE, CharacterState.GENDER_FEMALE]
		for check: NpcTeaching.RequirementCheck in teaching.apprentice.checks:
			if not check.gender.is_empty():
				genders = [StringName(check.gender)]
		for gender: StringName in genders:
			out.append([npc, gender])
	return out


## Step after step, the first and the second by turns, each done the way the player would. Returns
## what was told on the way.
func walk(state: CharacterState, who: String, rounds: int = ROUNDS, shield: bool = true) -> Array[String]:
	var told: Array[String] = []
	var worn: Array[StringName] = []
	if shield:
		worn.append(&"shield")
	for round: int in rounds:
		_rest(state)
		var chart := MartialChart.of(state, _catalog())
		var steps: Array[MartialSteps.Step] = chart.next_steps(2, worn)
		if round == 0:
			_check(not steps.is_empty() and steps[0].ready, "%s, just taken: something to do at once: %s" % [who, _told(steps)])
		if steps.is_empty():
			break
		var step: MartialSteps.Step = steps[mini(round % 2, steps.size() - 1)]
		told.append("%s%s" % ["" if step.ready else "〔等〕", step.told()])
		if step.ready:
			var done: String = _do(state, chart, step, worn)
			_check(done.is_empty(), "%s: 「%s」 can be done: %s" % [who, step.told(), done])
		else:
			_check(not _refusal_now(state, chart, step, worn).is_empty(), "%s: 「%s」 is really in the way" % [who, step.told()])
			if not _mend(state, chart, step):
				# Nothing to mend it with here: the walk goes on with the other one.
				if steps.size() < 2 or not steps.any(func(other: MartialSteps.Step) -> bool: return other.ready):
					break
	return told


func _rest(state: CharacterState) -> void:
	for resource: CharacterResourceState in [state.essence, state.vitality, state.spirit]:
		resource.effective = resource.maximum
		resource.current = resource.maximum
	state.recovery.inner_force.current = state.recovery.inner_force.maximum
	state.recovery.mana.current = state.recovery.mana.maximum
	state.progression.potential = state.progression.potential_spent + 20


## Does `step` with the game's own rules: "" once done, else why not. A level a lesson or a practice
## adds is given at once (TEST-ONLY: it takes many), as the 内力 a long 打坐 comes to.
func _do(state: CharacterState, chart: MartialChart, step: MartialSteps.Step, worn: Array[StringName]) -> String:
	var item: MartialChart.Entry = _about(chart, step)
	if item == null:
		return "about nothing on the chart (%s)" % step.key
	var skill: SkillDefinition = _catalog().skill(item.id)
	match step.line:
		MartialSteps.STEP_ENABLE, MartialSteps.STEP_ENABLE_WHY:
			for use_id: StringName in item.uses:
				if not item.mapped_uses.has(use_id) and SkillEnableService.enable(state, skill, use_id).applied:
					return ""
			return "enable.c refuses every use"
		MartialSteps.STEP_PRACTICE:
			for use_id: StringName in item.mapped_uses:
				if state.skills.raw_level(use_id) <= item.level:
					continue
				var practised: PracticeResult = PracticeService.practice(state, use_id, skill.practice_policy(), MartialSteps.rules().policy_for(item.id), false, true, null, func(most: int) -> int: return most - 1)
				if practised.success or practised.failure_reason == PracticeResult.FailureReason.PRACTICE_CONJURED:
					state.skills.set_raw_level(item.id, maxi(state.skills.raw_level(item.id), item.level + 1))
					return ""
				return "practice.c: %s %s" % [PracticeResult.FailureReason.find_key(practised.failure_reason), practised.refusal]
			return "no use above it"
		MartialSteps.STEP_LEARN_NEW, MartialSteps.STEP_LEARN_WHY, MartialSteps.STEP_LEARN_BASIC:
			var teacher: NpcDefinition = null
			for teacher_id: StringName in item.teachers:
				if _catalog().npc(teacher_id).display_name == step.values.teacher:
					teacher = _catalog().npc(teacher_id)
			if teacher == null:
				return "nobody by that name teaches it"
			var learned: LearnResult = LearnService.learn(state, NpcTeacher.at_hand(teacher, item.id, worn), skill, MartialSteps.lesson_rules(_catalog().pacing()).policy_for(item.id))
			if learned.failure_reason != LearnResult.FailureReason.NONE or learned.completion not in [LearnResult.Completion.PROGRESSED, LearnResult.Completion.LEVEL_INCREASED]:
				return "learn.c: %s %s" % [LearnResult.FailureReason.find_key(learned.failure_reason), LearnResult.Completion.find_key(learned.completion)]
			state.skills.set_raw_level(item.id, maxi(state.skills.raw_level(item.id), item.level + 1))
			return ""
		MartialSteps.STEP_EXERCISE, MartialSteps.STEP_EXERCISE_WHY:
			var sat: CultivationResult = CultivationService.exercise(state, 20, false)
			if sat.failure_reason != CultivationResult.FailureReason.NONE:
				return "exercise.c: %s" % CultivationResult.FailureReason.find_key(sat.failure_reason)
			state.recovery.inner_force.maximum = CultivationService.exercise_cap(state)
			return ""
		MartialSteps.STEP_MEDITATE_WHY:
			var calmed: CultivationResult = CultivationService.meditate(state, 20, false)
			if calmed.failure_reason != CultivationResult.FailureReason.NONE:
				return "meditate.c: %s" % CultivationResult.FailureReason.find_key(calmed.failure_reason)
			state.recovery.mana.maximum = CultivationService.meditate_cap(state)
			return ""
	return "no such step: %s" % step.line


## The entry `step` is about, the chart's own or one of a skill it does not show.
func _about(chart: MartialChart, step: MartialSteps.Step) -> MartialChart.Entry:
	var shown: MartialChart.Entry = chart.entry(step.key)
	return shown if shown != null else chart.entry_of(StringName(step.key.get_slice(":", 1)))


## Why what `step` waits for stops it now, "" when nothing does.
func _refusal_now(state: CharacterState, chart: MartialChart, step: MartialSteps.Step, worn: Array[StringName]) -> String:
	if step.line == MartialSteps.STEP_POTENTIAL:
		return "" if state.progression.potential_spent < state.progression.potential else "潜能"
	if step.line == MartialSteps.STEP_POTENTIAL_SHORT:
		return "" if _pays_a_level(state, chart, worn, step.values.skill) else "潜能不够一整级"
	var item: MartialChart.Entry = _about(chart, step)
	if item == null:
		return ""
	if step.line == MartialSteps.STEP_ENABLE_WHY:
		# Another is on: to change it empties the 内力 there is, which is the player's own choice.
		return "" if [&"", item.id].has(state.skills.mapped_skill(SkillUseIds.FORCE)) else "另一门内功"
	if step.line == MartialSteps.STEP_EXPERIENCE:
		return "" if LearnService.required_combat_experience(item.level) <= state.progression.combat_experience else "实战经验"
	if step.line == MartialSteps.STEP_FORCE_BOTTLENECK:
		return "" if state.recovery.inner_force.maximum < CultivationService.exercise_cap(state) else "瓶颈"
	if item.status == MartialChart.Status.LEARNED and _catalog().skill(item.id).practice_policy() != null:
		for use_id: StringName in item.mapped_uses:
			var asked: PracticeResult = PracticeService.practice(state, use_id, _catalog().skill(item.id).practice_policy(), MartialSteps.rules().policy_for(item.id), false, true, null, Callable(), "", false, true)
			if not asked.success:
				return "practice.c"
	for teacher: StringName in item.teachers:
		var asked: LearnResult = LearnPreview.next(state, NpcTeacher.at_hand(_catalog().npc(teacher), item.id, worn), _catalog().skill(item.id), MartialSteps.lesson_rules(_catalog().pacing()).policy_for(item.id))
		if asked.failure_reason != LearnResult.FailureReason.NONE:
			return "learn.c"
	return ""


## 只学整级: the potential left pays the next whole level of the chart's skill named `skill`, by the
## lessons one of its teachers gives.
func _pays_a_level(state: CharacterState, chart: MartialChart, worn: Array[StringName], skill: String) -> bool:
	var rules: SkillLearnPolicyRegistry = MartialSteps.lesson_rules(_catalog().pacing())
	for item: MartialChart.Entry in chart.entries():
		if item.name != skill:
			continue
		for teacher: StringName in item.teachers:
			var lesson := func(asked: StringName) -> TeachingContext: return NpcTeacher.at_hand(_catalog().npc(teacher), asked, worn)
			if LessonTrial.new(state, _catalog(), rules, null, lesson).take_level(item.id) > 0:
				return true
	return false


## What the player would do about it: another thing in hand, more fights. False when there is nothing.
func _mend(state: CharacterState, chart: MartialChart, step: MartialSteps.Step) -> bool:
	if step.line == MartialSteps.STEP_EXPERIENCE:
		state.progression.combat_experience = int(step.values.need)
		return true
	if not HANDS.has(step.line):
		return false
	var item: MartialChart.Entry = _about(chart, step)
	var refused: SkillLearnPolicyResult = MartialSteps.rules().policy_for(item.id).evaluate(state)
	if refused.reason == SkillLearnPolicyResult.Reason.WEAPON_REFERENCES_NOT_EMPTY:
		_hold(state, &"")
		return true
	var wanted: StringName = refused.required_id
	var paid := _catalog().skill(item.id).practice_policy() as VitalityInnerForcePracticePolicy
	if wanted.is_empty() and paid != null and paid.refuses_weapon(state):
		wanted = paid.required_weapon_skill_type
	if wanted.is_empty():
		return false
	_hold(state, wanted)
	return true


func _hold(state: CharacterState, skill_type: StringName) -> void:
	for held: EquippedWeaponRef in [state.equipment.secondary_weapon(), state.equipment.primary_weapon()]:
		if held != null:
			state.equipment.unwield(held.instance_id)
	if not skill_type.is_empty():
		state.equipment.wield(EquippedWeaponRef.new(&"test.weapon", WeaponDefinition.new(&"test_weapon", skill_type)), false)


func _every_school() -> void:
	var seen: Array[StringName] = []
	for school: Array in schools():
		var master: NpcDefinition = school[0]
		if not seen.has(master.teaching().family_id):
			seen.append(master.teaching().family_id)
		var state: CharacterState = disciple(master, school[1])
		_check(state.apprenticeship.master_teacher_id == master.definition_id, "%s takes one (%s)" % [master.display_name, school[1]])
		var told: Array[String] = walk(state, "%s的弟子（%s）" % [master.display_name, school[1]])
		_check(told.size() >= 9, "%s: a long way of steps: %d" % [master.display_name, told.size()])
	_check(seen.size() == 12, "every school that takes disciples: %d" % seen.size())


## The review's own case, from the first lesson on.
func _the_sword_waits_for_force() -> void:
	var state: CharacterState = disciple(_catalog().npc(LIU), CharacterState.GENDER_MALE)
	_hold(state, &"sword")
	state.skills.set_raw_level(&"sword", 1)
	var way: Array[String] = []
	for round: int in 30:
		_rest(state)
		state.progression.combat_experience = 1000
		var chart := MartialChart.of(state, _catalog())
		var steps: Array[MartialSteps.Step] = chart.next_steps(1)
		way.append(steps[0].told())
		if steps[0].key == "skill:fonxansword":
			break
		_check(steps[0].ready and _do(state, chart, steps[0], []).is_empty(), "on the way to 封山剑法: 「%s」" % steps[0].told())
	_check(way[0] == "向柳淳风请教基本内功：封山剑法要内力上限 50", "封山剑法 waits for 内力, and the first lesson says so: %s" % [way])
	_check(way.has("向柳淳风请教封山派内功：封山剑法要内力上限 50") and way.has("打坐：封山剑法要内力上限 50"), "then the 内功心法 and 打坐: %s" % [way])
	_check(way.any(func(line: String) -> bool: return line.begins_with("激发封山派内功：")), "and 激发 between them: %s" % [way])
	_check(way.back() == "向柳淳风请教封山剑法：你还没学过", "at last 封山剑法 itself, and he teaches it: %s" % [way])
	# The sword put away: he teaches it all the same (DECISIONS「跟师父学不看手里拿什么」) …
	_hold(state, &"")
	var asks: Array[MartialSteps.Step] = MartialChart.of(state, _catalog()).next_steps(9).filter(func(s: MartialSteps.Step) -> bool: return s.key == "skill:fonxansword")
	_check(asks.size() == 1 and asks[0].ready and asks[0].told() == "向柳淳风请教封山剑法：你还没学过", "no sword in hand: the lesson asks none: %s" % [_told(asks)])
	# … and by valid_learn()'s own rule it is said, not left out.
	var kept: Array[bool] = TestTeaching.use(true, true, false, true)
	asks = MartialChart.of(state, _catalog()).next_steps(9).filter(func(s: MartialSteps.Step) -> bool: return s.key == "skill:fonxansword")
	_check(asks.size() == 1 and not asks[0].ready and asks[0].told() == "向柳淳风请教封山剑法：你必须先找一把剑才能练剑法", "ES2: no sword in hand: %s" % [_told(asks)])
	TestTeaching.restore(kept)


## 封山剑法 is only practised with 封山派内功 on. In place of another 内功 that change empties the 内力 there
## is, and says so: a step for one whose master teaches it and not the other, else only told. With
## 基本内功 not learned (enable.c takes none) that is the step.
func _another_force_on() -> void:
	var state: CharacterState = disciple(_catalog().npc(LIU), CharacterState.GENDER_MALE)
	_rest(state)
	_hold(state, &"sword")
	for skill_id: StringName in [&"sword", &"force", &"parry", &"dodge", &"unarmed"]:
		state.skills.set_raw_level(skill_id, 20)
	for skill_id: StringName in [&"fonxansword", &"fonxanforce", &"celestial"]:
		state.skills.set_raw_level(skill_id, 10)
	state.skills.map_skill(&"sword", &"fonxansword")
	state.skills.map_skill(&"force", &"celestial")
	state.recovery.inner_force = CharacterInternalResourceState.new(80, 80)
	var words: String = "激发封山派内功：封山剑法要配着它练，换过去现有的内力会清空"
	var switch: MartialSteps.Step = _about_the_pair(state)
	_check(switch != null and switch.told() == words and switch.ready, "his own master's art, another 内功 on: %s" % [_told(MartialChart.of(state, _catalog()).next_steps(9))])
	if switch != null:
		_check(_do(state, MartialChart.of(state, _catalog()), switch, []).is_empty() and state.skills.mapped_skill(&"force") == &"fonxanforce", "it can be done")
		_check(state.recovery.inner_force.current == 0 and state.recovery.inner_force.maximum == 80, "and as it says the 内力 is gone, its maximum not: %d / %d" % [state.recovery.inner_force.current, state.recovery.inner_force.maximum])
		_rest(state)
		_check(MartialChart.of(state, _catalog()).next_steps(9).any(func(s: MartialSteps.Step) -> bool: return s.ready and s.line == MartialSteps.STEP_PRACTICE and s.key == "skill:fonxansword"), "then 封山剑法 is practised: %s" % [_told(MartialChart.of(state, _catalog()).next_steps(9))])
	# To one of another school the change is told, not offered as the thing to do.
	state.skills.map_skill(&"force", &"celestial")
	state.apprenticeship.master_teacher_id = &"" # TEST-ONLY: no master of his now
	switch = _about_the_pair(state)
	_check(switch != null and switch.told() == words and not switch.ready, "no master of his: his own choice: %s" % [_told(MartialChart.of(state, _catalog()).next_steps(9))])
	# None on: 激发 costs nothing. No 基本内功: that comes first.
	state.apprenticeship.master_teacher_id = LIU
	state.skills.unmap_skill(&"force")
	switch = _about_the_pair(state)
	_check(switch != null and switch.ready and not switch.told().contains("清空"), "none on: nothing to lose: %s" % [_told(MartialChart.of(state, _catalog()).next_steps(9))])
	state.skills.set_raw_level(&"celestial", 0)
	state.skills.set_raw_level(&"force", 0) # TEST-ONLY: 内力 and no 基本内功
	var steps: Array[MartialSteps.Step] = MartialChart.of(state, _catalog()).next_steps(9)
	_check(steps.any(func(s: MartialSteps.Step) -> bool: return s.ready and s.told() == "向柳淳风请教基本内功：学会了才能激发封山派内功") and _about_the_pair(state) == null, "基本内功 first: %s" % [_told(steps)])


## The step that says to 激发 封山派内功, or null.
func _about_the_pair(state: CharacterState) -> MartialSteps.Step:
	for step: MartialSteps.Step in MartialChart.of(state, _catalog()).next_steps(20):
		if step.key == "skill:fonxanforce" and [MartialSteps.STEP_ENABLE, MartialSteps.STEP_ENABLE_WHY].has(step.line):
			return step
	return null


## 铁盾会 and 鬼笠馆 teach no 内功心法 (2026-12 review): their art wants 内力 all the same.
func _no_inner_art_to_learn() -> void:
	for school: Array in schools():
		var master: NpcDefinition = school[0]
		var arts: Array = NpcTeacher.teachable_skills(master, _catalog()).filter(func(id: StringName) -> bool: return _catalog().skill(id).valid_enabled_uses().has(SkillUseIds.FORCE))
		if not arts.is_empty() or master.teaching().family_id != &"iron_shield" and not NpcTeacher.teachable_skills(master, _catalog()).has(&"shield-sword"):
			continue
		var state: CharacterState = disciple(master, school[1])
		_rest(state)
		_hold(state, &"sword")
		for skill_id: StringName in [&"sword", &"force", &"parry", &"dodge", &"unarmed"]:
			state.skills.set_raw_level(skill_id, 10)
		state.skills.set_raw_level(&"shield-sword", 5)
		state.skills.map_skill(&"sword", &"shield-sword")
		var steps: Array[MartialSteps.Step] = MartialChart.of(state, _catalog()).next_steps(9, [&"shield"] as Array[StringName])
		_check(not steps.any(func(s: MartialSteps.Step) -> bool: return s.line == MartialSteps.STEP_PRACTICE and s.key == "skill:shield-sword"), "铁盾剑法 without 内力 is not told as practice: %s" % [_told(steps)])
		_check(steps.any(func(s: MartialSteps.Step) -> bool: return not s.ready and s.told() == "铁盾剑法要内力上限 2：得先找人学一门内功心法"), "and what it wants is said: %s" % [_told(steps)])
		return
	_check(false, "a school without an 内功心法 to try this with")


func _what_is_in_the_way() -> void:
	var state: CharacterState = disciple(_catalog().npc(LIU), CharacterState.GENDER_MALE)
	# No 潜能: no lesson at all, one line for all of them, after what can be done.
	state.progression.potential = state.progression.potential_spent
	var steps: Array[MartialSteps.Step] = MartialChart.of(state, _catalog()).next_steps(9)
	_check(_told(steps) == ["潜能用完了：切磋、办差都能得，得了再去请教"] and not steps[0].ready, "no 潜能: one line, no lesson: %s" % [_told(steps)])
	state.skills.set_raw_level(&"unarmed", 5)
	state.skills.set_raw_level(&"liuh-ken", 2)
	state.skills.map_skill(&"unarmed", &"liuh-ken")
	steps = MartialChart.of(state, _catalog()).next_steps(2)
	_check(steps.size() == 2 and steps[0].line == MartialSteps.STEP_PRACTICE and steps[1].line == MartialSteps.STEP_POTENTIAL, "practice, which needs none, goes before it: %s" % [_told(steps)])
	# Something in hand: 柳家拳 wants none.
	_hold(state, &"sword")
	steps = MartialChart.of(state, _catalog()).next_steps(2)
	_check(steps.any(func(s: MartialSteps.Step) -> bool: return not s.ready and s.told() == "练习柳家拳：练柳家拳法必须空手"), "柳家拳 with a sword in hand: %s" % [_told(steps)])
	_hold(state, &"")
	# As high as the basic skill, which no lesson takes further before some fights.
	state.progression.potential += 20
	state.progression.combat_experience = 0
	state.skills.set_raw_level(&"unarmed", 6)
	state.skills.set_raw_level(&"liuh-ken", 6)
	steps = MartialChart.of(state, _catalog()).next_steps(20)
	_check(steps.any(func(s: MartialSteps.Step) -> bool: return not s.ready and s.told() == "基本拳脚再往上要实战经验 21：先去切磋、办差"), "too little 实战经验: %s" % [_told(steps)])
	state.progression.combat_experience = 21
	steps = MartialChart.of(state, _catalog()).next_steps(20)
	_check(steps.any(func(s: MartialSteps.Step) -> bool: return s.ready and s.line == MartialSteps.STEP_LEARN_BASIC and s.key == "skill:unarmed"), "with it the lesson is there: %s" % [_told(steps)])


## 只学整级 (DECISIONS): lessons are sold by the whole level, so a potential that is not used up may
## still pay none: a lesson in such a skill is not a step to take now. What needs no potential goes
## first (打坐), and where nothing does, one line says where potential comes from.
func _short_of_a_level() -> void:
	var state: CharacterState = disciple(_catalog().npc(LIU), CharacterState.GENDER_MALE)
	state.progression.combat_experience = 1000
	for skill_id: StringName in [&"sword", &"force", &"fonxanforce"]:
		state.skills.set_raw_level(skill_id, 3)
	state.skills.map_skill(&"force", &"fonxanforce")
	var chart := MartialChart.of(state, _catalog())
	_check(CultivationService.exercise_cap(state) < 50 and state.recovery.inner_force.maximum < CultivationService.exercise_cap(state), "both 内功 at 3: sitting has room, and stops short of 50 (%d)" % CultivationService.exercise_cap(state))
	var steps: Array[MartialSteps.Step] = chart.next_steps(1)
	_check(steps[0].ready and steps[0].told() == "向柳淳风请教基本内功：封山剑法要内力上限 50", "the potential pays: the lesson is the step (%s)" % [_told(steps)])
	state.progression.potential = state.progression.potential_spent + 1
	steps = chart.next_steps(1)
	_check(steps[0].ready and steps[0].told() == "打坐：封山剑法要内力上限 50", "it pays no whole level of the 内功: sitting is (%s)" % [_told(steps)])
	var about: MartialSteps.Step = MartialSteps.about(chart, state, _catalog(), &"fonxansword", [], [], true)
	_check(about != null and about.ready and about.told() == "打坐：封山剑法要内力上限 50", "and so for one who points at 封山剑法: %s" % ("" if about == null else about.told()))
	# Every lesson out of reach, nothing else to do: one line, and where potential comes from.
	for item: MartialChart.Entry in chart.entries():
		if item.kind in [MartialChart.Kind.BASIC, MartialChart.Kind.SPECIAL]:
			state.skills.set_raw_level(item.id, 3)
	state.recovery.inner_force.maximum = CultivationService.exercise_cap(state)
	chart = MartialChart.of(state, _catalog())
	steps = chart.next_steps(9)
	_check(not steps.is_empty() and steps.all(func(s: MartialSteps.Step) -> bool: return not s.line.begins_with("向{teacher}请教")) and steps.any(func(s: MartialSteps.Step) -> bool: return not s.ready and s.told() == "切磋、办差都能得潜能：攒够一整级，再去请教%s" % s.values.skill), "no lesson is told, and the potential is: %s" % [_told(steps)])
	_check(steps.filter(func(s: MartialSteps.Step) -> bool: return s.line == MartialSteps.STEP_POTENTIAL_SHORT).size() == 1, "once: %s" % [_told(steps)])


## 柔虹指 is for women: a man is never told to ask for it.
func _never_for_him() -> void:
	for school: Array in schools():
		var master: NpcDefinition = school[0]
		if not NpcTeacher.teachable_skills(master, _catalog()).has(&"tenderzhi"):
			continue
		var state: CharacterState = disciple(master, school[1])
		_rest(state)
		for gender: StringName in [CharacterState.GENDER_FEMALE, CharacterState.GENDER_MALE]:
			state.gender = gender
			var steps: Array[MartialSteps.Step] = MartialChart.of(state, _catalog()).next_steps(40)
			var told: bool = steps.any(func(s: MartialSteps.Step) -> bool: return s.key == "skill:tenderzhi")
			_check(told == (gender == CharacterState.GENDER_FEMALE), "柔虹指 to %s: %s" % [gender, _told(steps)])
		return
	_check(false, "a master of 柔虹指 to try this with")


## enable.c takes a use only once its basic skill is learned.
## The story takes some masters away, for a while or for good: no step names one who is not there. Another
## of the school who teaches the same is asked in their place; with nobody left, nothing is said of it.
func _a_teacher_away() -> void:
	var others: int = 0
	for school: Array in schools():
		var master: NpcDefinition = school[0]
		var state: CharacterState = disciple(master, school[1])
		_rest(state)
		var chart: MartialChart = MartialChart.of(state, _catalog())
		# The same man by another id once he has moved (陆得财 at home).
		var gone: Array[StringName] = []
		for npc: NpcDefinition in _catalog().npcs():
			if npc.display_name == master.display_name:
				gone.append(npc.definition_id)
		var called: String = TranslationServer.translate(master.display_name)
		var asks := func(step: MartialSteps.Step) -> bool: return step.values.get("teacher", "") == master.display_name
		_check(chart.teachers().has(master.definition_id), "%s is among the chart's teachers" % called)
		_check(chart.next_steps(20).any(asks), "%s about: a lesson of theirs is a step" % called)
		var steps: Array[MartialSteps.Step] = chart.next_steps(20, [], gone)
		_check(not steps.any(asks) and not _told(steps).any(func(line: String) -> bool: return line.contains("向%s请教" % called)), "%s away: not named: %s" % [called, _told(steps)])
		others += int(steps.any(func(step: MartialSteps.Step) -> bool: return step.values.has("teacher")))
		steps = chart.next_steps(20, [], chart.teachers())
		_check(not steps.any(func(step: MartialSteps.Step) -> bool: return step.values.has("teacher")), "everybody away: nobody named: %s" % [_told(steps)])
	_check(others > 0, "somebody else of a school stands in for its master")


func _the_use_not_learned() -> void:
	var state: CharacterState = disciple(_catalog().npc(LIU), CharacterState.GENDER_MALE)
	_rest(state)
	state.skills.set_raw_level(&"fonxanforce", 1)
	var steps: Array[MartialSteps.Step] = MartialChart.of(state, _catalog()).next_steps(1)
	_check(steps[0].told() == "向柳淳风请教基本内功：学会了才能激发封山派内功", "基本内功 first: %s" % [_told(steps)])
	# An 内功心法 only grows by lessons: no practice waits on 基本内功.
	state.skills.set_raw_level(&"force", 1)
	state.skills.map_skill(&"force", &"fonxanforce")
	steps = MartialChart.of(state, _catalog()).next_steps(40)
	_check(not steps.any(func(s: MartialSteps.Step) -> bool: return s.line == MartialSteps.STEP_LEARN_BASIC), "封山派内功 is not practised, so no practice waits: %s" % [_told(steps)])


## Every template filled, in every language: no {name} left on the page.
func _every_line_reads() -> void:
	# Names in their case and with their articles, as a filled line is shown (ShownText).
	var templates: Array[String] = [
		MartialSteps.STEP_ENABLE, MartialSteps.STEP_ENABLE_WHY, MartialSteps.STEP_PRACTICE, MartialSteps.STEP_PRACTICE_WHY,
		MartialSteps.STEP_LEARN_NEW, MartialSteps.STEP_LEARN_WHY, MartialSteps.STEP_LEARN_BASIC, MartialSteps.STEP_EXERCISE,
		MartialSteps.STEP_EXERCISE_WHY, MartialSteps.STEP_MEDITATE_WHY, MartialSteps.STEP_FORCE_BOTTLENECK, MartialSteps.STEP_NO_FORCE, MartialSteps.STEP_POTENTIAL, MartialSteps.STEP_POTENTIAL_SHORT,
		MartialSteps.STEP_EXPERIENCE, MartialSteps.STEP_LACKS,
	]
	var reasons: Array[String] = [MartialSteps.WHY_FORCE, MartialSteps.WHY_MANA, MartialSteps.WHY_BOTTLENECK, MartialSteps.WHY_LEVEL, MartialSteps.WHY_HIGHER, MartialSteps.WHY_PAIR, MartialSteps.WHY_PAIR_SWITCH, MartialSteps.WHY_ENABLE]
	var service := LocalizationService.new()
	for language: String in ["zh_CN", "zh_Hant", "en", "ja", "ko", "ru", "es_ES", "es_419", "pt_BR"]:
		service.apply(language)
		for template: String in templates:
			for reason: String in reasons:
				var step := MartialSteps.Step.new()
				step.line = template
				var why := MartialSteps.Step.new()
				why.line = reason
				why.values = {"art": "封山剑法", "need": 50, "cap": 50}
				step.values = {"skill": "封山剑法", "use": "剑法", "level": 5, "teacher": "柳淳风", "basic": "基本剑法", "special": "封山剑法", "cap": 50, "art": "封山剑法", "need": 50, "why": why}
				var shown: String = ShownText.of(step.told())
				_check(not shown.contains("{") and not shown.contains("}"), "%s: %s" % [language, shown])
	service.apply("zh_CN")
	service.release()


func _told(steps: Array) -> Array[String]:
	var out: Array[String] = []
	for step: MartialSteps.Step in steps:
		out.append(step.told())
	return out


func _check(value: bool, label: String) -> void:
	_count += 1
	if not value:
		_failures.append(label)
