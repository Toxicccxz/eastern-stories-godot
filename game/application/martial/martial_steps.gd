class_name MartialSteps
extends RefCounted

## The 武学谱's 下一步 (DECISIONS「下一步只说做得成的」): what on the chart can be done as things stand,
## the cheapest first — 激发 what waits, practise what can rise, a lesson not had yet, the basic skill
## a practice waits on, 打坐 — each asked of the rule that would refuse it (enable.c, practice.c, learn.c,
## the skill's own valid_learn()). What is refused gives its place to what it wants first and says for
## what: 封山剑法 wants 内力, so 基本内功, 封山派内功, 激发, 打坐 one after another. What nothing on the
## chart mends (the wrong thing in hand, no 潜能 left, too little 实战经验) comes after all of those,
## with its reason. What never opens to this player (柔虹指 to a man) is not named.

# TRANSLATORS: the 武学谱's 下一步: a learned skill nothing is enabled with ({use} 剑法 …): 激发 it.
const STEP_ENABLE: String = "激发{skill}：{use}还空着，激发了才用得上"
# TRANSLATORS: the 武学谱's 下一步: 激发 {skill}; {why} says what for (封山剑法要配着它练).
const STEP_ENABLE_WHY: String = "激发{skill}：{why}"
# TRANSLATORS: the 武学谱's 下一步: practice raises {skill} to {level} (its basic skill's level).
const STEP_PRACTICE: String = "练习{skill}：还能练到 {level} 级"
# TRANSLATORS: the 武学谱's 下一步: practise {skill}, but not as the player stands: {why} is what it needs first (你必须先找一把剑才能练剑法).
const STEP_PRACTICE_WHY: String = "练习{skill}：{why}"
# TRANSLATORS: the 武学谱's 下一步: {teacher} (the master, or someone met) teaches {skill}, which the player has not learned.
const STEP_LEARN_NEW: String = "向{teacher}请教{skill}：你还没学过"
# TRANSLATORS: the 武学谱's 下一步: ask {teacher} for {skill}; {why} says what for (封山剑法要内力上限 50), or what the lesson needs first (练柳家拳法必须空手).
const STEP_LEARN_WHY: String = "向{teacher}请教{skill}：{why}"
# TRANSLATORS: under a skill pointed at on a master's 请教 page, which that master takes no further: {teacher} (another the player knows) teaches more of {skill}.
const STEP_LEARN_ELSEWHERE: String = "向{teacher}请教{skill}：那里还能往上学"
# TRANSLATORS: the 武学谱's 下一步: {special} is as high as {basic}; practice stops until {basic} grows: ask {teacher}.
const STEP_LEARN_BASIC: String = "向{teacher}请教{basic}：{special}已经和它一样高，练习要等它先涨"
# TRANSLATORS: the 武学谱's 下一步: 打坐 raises the maximum 内力 to {cap}.
const STEP_EXERCISE: String = "打坐：最大内力还能练到 {cap}"
# TRANSLATORS: the 武学谱's 下一步: 打坐; {why} says what for (封山剑法要内力上限 50).
const STEP_EXERCISE_WHY: String = "打坐：{why}"
# TRANSLATORS: the 武学谱's 下一步: 冥思; {why} says what for (茅山道术要法力上限 10).
const STEP_MEDITATE_WHY: String = "冥思：{why}"
# TRANSLATORS: the 武学谱's 下一步: the maximum 内力 is at its bottleneck {cap}; {basic} must grow first.
const STEP_FORCE_BOTTLENECK: String = "最大内力到了瓶颈（{cap}），先提高{basic}"
# TRANSLATORS: the 武学谱's 下一步, when nobody the player knows teaches an 内功心法: {art} needs a maximum 内力 of {need}.
const STEP_NO_FORCE: String = "{art}要内力上限 {need}：得先找人学一门内功心法"
# TRANSLATORS: the 武学谱's 下一步: no lesson without 潜能, and there is none left.
const STEP_POTENTIAL: String = "潜能用完了：切磋、办差都能得，得了再去请教"
# TRANSLATORS: the 武学谱's 下一步: there is 潜能 left, but less than the next whole level of {skill} costs (lessons are sold by the whole level): where more comes from.
const STEP_POTENTIAL_SHORT: String = "切磋、办差都能得潜能：攒够一整级，再去请教{skill}"
# TRANSLATORS: the 武学谱's 下一步: no lesson takes {skill} further before the player has {need} 实战经验.
const STEP_EXPERIENCE: String = "{skill}再往上要实战经验 {need}：先去切磋、办差"
# TRANSLATORS: the 武学谱's 下一步: {skill} cannot be learned or practised now; {why} is the rule's own refusal (你的杀气太重，无法修炼天师正道).
const STEP_LACKS: String = "{skill}眼下还不行：{why}"

# TRANSLATORS: why to do a 下一步 (after 请教, 激发 or 打坐 and a colon): {art} needs a maximum 内力 of {need}.
const WHY_FORCE: String = "{art}要内力上限 {need}"
# TRANSLATORS: why to do a 下一步: {art} needs a maximum 法力 of {need}.
const WHY_MANA: String = "{art}要法力上限 {need}"
# TRANSLATORS: why to ask for 基本内功: the maximum 内力 is at its bottleneck, {cap}.
const WHY_BOTTLENECK: String = "最大内力到了瓶颈（{cap}）"
# TRANSLATORS: why to ask for a skill (it): {art} needs it at level {need}.
const WHY_LEVEL: String = "{art}要它先到 {need} 级"
# TRANSLATORS: why to ask for a skill (it): {art} grows only as it does.
const WHY_HIGHER: String = "{art}要它先涨上去"
# TRANSLATORS: why to learn or 激发 an 内功心法 (it): {art} can only be practised with it enabled.
const WHY_PAIR: String = "{art}要配着它练"
# TRANSLATORS: why to 激发 another 内功心法 (it) than the one enabled: {art} can only be practised with it, but the change empties the present 内力 (its maximum stays).
const WHY_PAIR_SWITCH: String = "{art}要配着它练，换过去现有的内力会清空"
# TRANSLATORS: why to ask for a basic skill: {art} cannot be 激发 before it is learned.
const WHY_ENABLE: String = "学会了才能激发{art}"

## What a teacher answers who has nothing (more) to give: the next one is asked.
const NOT_FROM_THEM: Array[LearnResult.FailureReason] = [
	LearnResult.FailureReason.RECOGNITION_POLICY_ABSENT, LearnResult.FailureReason.RECOGNITION_REJECTED,
	LearnResult.FailureReason.RECOGNITION_DEPENDENCY_UNAVAILABLE, LearnResult.FailureReason.TEACHER_SKILL_ZERO,
	LearnResult.FailureReason.TEACHER_PREVENTED, LearnResult.FailureReason.STUDENT_SKILL_NOT_BELOW_TEACHER,
]
## valid_learn()'s refusals nothing the player does undoes.
const NEVER: Array[SkillLearnPolicyResult.Reason] = [
	SkillLearnPolicyResult.Reason.GENDER_MISMATCH, SkillLearnPolicyResult.Reason.BASE_SPIRITUALITY_TOO_LOW,
	SkillLearnPolicyResult.Reason.LEGACY_REQUIRED_SKILL_MISSING,
]


## A line of 下一步, about the chart's entry `key` (none by that key: about nothing on it).
class Step:
	extends RefCounted
	## A template (untranslated), filled with `values`: numbers, player text, or another Step (a reason).
	var line: String = ""
	var values: Dictionary = {}
	var key: String = ""
	## It can be done as things stand; else the line says what is in the way.
	var ready: bool = true

	## In the shown language.
	func told() -> String:
		var filled: Dictionary = {}
		for name: Variant in values:
			var value: Variant = values[name]
			if value is Step:
				value = (value as Step).told()
			elif value is String:
				value = String(TranslationServer.translate(value))
			# A rule's own refusal is a sentence: at the end of the line, without its full stop.
			filled[name] = (value as String).trim_suffix("。") if value is String else value # NO_TRANSLATE
		return TranslationServer.translate(line).format(filled)


var _chart: MartialChart
var _state: CharacterState
var _catalog: ContentCatalog
var _worn: Array[StringName] = []
## The teachers who are nowhere to be found now.
var _away: Array[StringName] = []
## What the plates of the page that shows the steps come to: none names what a plate there refuses.
## Null (nobody's page): the rules alone are asked, as if a rest gave everything back.
var _offers: TrainingOffers
## The skills whose wants are being followed: a want that leads back to one of them ends there.
var _following: Array[StringName] = []


## Up to `most` steps for the player as `state` on `chart`; `worn`: the armor types they wear (铁盾剑法
## wants a shield); `away`: the teachers nobody finds anywhere now (WorldStoryPresence.away()), whom no
## step names; `offers`: what the page's own plates come to.
static func of(chart: MartialChart, state: CharacterState, catalog: ContentCatalog, worn: Array[StringName] = [], most: int = 2, away: Array[StringName] = [], offers: TrainingOffers = null) -> Array[Step]:
	var steps := MartialSteps.new()
	steps._chart = chart
	steps._state = state
	steps._catalog = catalog
	steps._worn = worn
	steps._away = away
	steps._offers = offers
	var out: Array[Step] = []
	var waiting: Array[Step] = []
	# One step about each entry, the first said.
	var said: Dictionary[String, bool] = {}
	var groups: Array[Callable] = [steps._enable, steps._practice, steps._learn_new, steps._learn_basic, steps._exercise]
	for group: Callable in groups:
		for step: Step in group.call():
			var about: String = step.key if not step.key.is_empty() else step.line
			if step.line == STEP_MEDITATE_WHY:
				about = step.line # on 打坐's own entry
			if said.has(about):
				continue
			said[about] = true
			if step.ready:
				out.append(step)
			else:
				waiting.append(step)
		if out.size() >= most:
			break
	out.append_array(waiting)
	return out.slice(0, most)


## 请教一页 二: what takes `skill_id` further as things stand, for one who points at that skill alone
## (a tile of a master's 请教 page): 激发 where a learned art is in no use, the practice that raises
## it, the basic skill its practice waits on, else a lesson from whoever gives one, or what that
## lesson waits for (the same judgements as of(), about one entry). `lent`: asked beside a teacher
## who lends a hand (pacing teacher_lends_hand: what the hands hold is not asked). Null where
## nothing on the chart takes it further.
## A teacher quoting a specific lesson prerequisite needs the path to that lesson,
## even when the next ordinary practice would start by raising a basic skill.
static func about(chart: MartialChart, state: CharacterState, catalog: ContentCatalog, skill_id: StringName, worn: Array[StringName] = [], away: Array[StringName] = [], lent: bool = false, offers: TrainingOffers = null, lesson_only: bool = false) -> Step:
	var steps := MartialSteps.new()
	steps._chart = chart
	steps._state = state
	steps._catalog = catalog
	steps._worn = worn
	steps._away = away
	steps._offers = offers
	var item: MartialChart.Entry = chart.entry_of(skill_id)
	if item == null:
		return null
	if not lesson_only and item.kind == MartialChart.Kind.SPECIAL and item.status == MartialChart.Status.LEARNED and steps._practised(item):
		if item.mapped_uses.is_empty():
			var enable: Step = steps._enable_step(item)
			if enable != null:
				return enable
		else:
			var use_id: StringName = steps._practised_through(item)
			if state.skills.raw_level(use_id) > item.level:
				return steps._practice_step(item, use_id, lent)
			var basic: MartialChart.Entry = chart.entry("skill:%s" % use_id)
			var first: Step = null if basic == null else steps._lesson(basic, STEP_LEARN_BASIC, {"basic": basic.name, "special": item.name})
			if first != null:
				return first
	return steps._lesson(item, STEP_LEARN_NEW if item.level <= 0 else STEP_LEARN_ELSEWHERE)


func _enable() -> Array[Step]:
	var out: Array[Step] = []
	for item: MartialChart.Entry in _chart.entries():
		if item.kind != MartialChart.Kind.SPECIAL or item.status != MartialChart.Status.LEARNED or not item.mapped_uses.is_empty():
			continue
		_add(out, _enable_step(item))
	return out


## 激发 for `item`, a learned art nothing is enabled with: on the first of its uses that stands
## free, else the lesson that use's own basic skill waits for; null when none is free.
func _enable_step(item: MartialChart.Entry) -> Step:
	var unlearned: StringName = &""
	var free: StringName = &""
	for use_id: StringName in item.uses:
		if not SkillUseIds.KINDS.has(use_id) or not _state.skills.mapped_skill(use_id).is_empty():
			continue
		if _state.skills.raw_level(use_id) > 0:
			free = use_id
			break
		if unlearned.is_empty():
			unlearned = use_id
	if not free.is_empty():
		return _step(STEP_ENABLE, {"skill": item.name, "use": SkillUseIds.KINDS[free]}, item.key)
	if not unlearned.is_empty():
		# enable.c: 你连内功都没学会 … the use's own basic skill comes first.
		return _lesson(_chart.entry_of(unlearned), STEP_LEARN_WHY, {"why": _step(WHY_ENABLE, {"art": item.name})})
	return null


func _practice() -> Array[Step]:
	var out: Array[Step] = []
	for item: MartialChart.Entry in _chart.entries():
		if item.kind != MartialChart.Kind.SPECIAL or item.status != MartialChart.Status.LEARNED or item.mapped_uses.is_empty() or not _practised(item):
			continue
		var use_id: StringName = _practised_through(item)
		if _state.skills.raw_level(use_id) > item.level:
			_add(out, _practice_step(item, use_id))
	return out


func _learn_new() -> Array[Step]:
	var out: Array[Step] = []
	for item: MartialChart.Entry in _chart.entries():
		if item.kind in [MartialChart.Kind.BASIC, MartialChart.Kind.SPECIAL] and item.status == MartialChart.Status.OPEN:
			_add(out, _lesson(item, STEP_LEARN_NEW))
	return out


## Practice goes through whichever of its uses' basic skills is highest: it waits only when none is
## above the skill; then that one is to be asked for.
func _learn_basic() -> Array[Step]:
	var out: Array[Step] = []
	for item: MartialChart.Entry in _chart.entries():
		if item.kind != MartialChart.Kind.SPECIAL or item.status != MartialChart.Status.LEARNED or item.mapped_uses.is_empty() or not _practised(item):
			continue
		var basic: MartialChart.Entry = _chart.entry("skill:%s" % _practised_through(item))
		if basic != null and basic.level <= item.level:
			_add(out, _lesson(basic, STEP_LEARN_BASIC, {"basic": basic.name, "special": item.name}))
	return out


func _exercise() -> Array[Step]:
	var out: Array[Step] = []
	var cap: MartialChart.Entry = _cap()
	# exercise.c refuses with no 内功心法 enabled: then 打坐 is no step (激发 or 请教 one is).
	if cap == null or cap.cap <= 0 or _state.skills.mapped_skill(SkillUseIds.FORCE).is_empty():
		return out
	if cap.maximum < cap.cap:
		# As far as the page's own plate takes it (the water may give out before the bottleneck).
		var offer: CultivationOffer = null if _offers == null else _offers.sitting(TrainingRun.Kind.EXERCISE)
		var come_to: int = cap.cap if offer == null else _offers.sit_to(TrainingRun.Kind.EXERCISE, offer.cap).maximum
		out.append(_sitting(TrainingRun.Kind.EXERCISE, _step(STEP_EXERCISE, {"cap": come_to}, cap.key)))
		return out
	var basic: MartialChart.Entry = _chart.entry_of(SkillIds.FORCE)
	var lesson: Step = _lesson(basic, STEP_LEARN_WHY, {"why": _step(WHY_BOTTLENECK, {"cap": cap.cap})})
	out.append(lesson if lesson != null else _waiting(STEP_FORCE_BOTTLENECK, {"cap": cap.cap, "basic": basic.name}, cap.key))
	return out


# --- one skill -----------------------------------------------------------------------------------

## practice.c takes `item` further (an 内功心法 grows by 请教 alone).
func _practised(item: MartialChart.Entry) -> bool:
	var policy: PracticePolicy = _catalog.skill(item.id).practice_policy()
	return policy != null and not policy is UnpracticeablePracticePolicy


## The use `item` is practised through: of those it is enabled for, the one whose basic skill is highest.
func _practised_through(item: MartialChart.Entry) -> StringName:
	var through: StringName = item.mapped_uses[0]
	for use_id: StringName in item.mapped_uses:
		if _state.skills.raw_level(use_id) > _state.skills.raw_level(through):
			through = use_id
	return through


## What practising `item` through `use_id` comes to now: how far the page's own plate takes it, or
## why that gives no level (TrainingOffers; with none, short of 气, 内力 or 神 for the moment it is a
## step all the same: a rest gives them back). `lent`: beside a teacher who lends a hand.
func _practice_step(item: MartialChart.Entry, use_id: StringName, lent: bool = false) -> Step:
	var skill: SkillDefinition = _catalog.skill(item.id)
	var policy: PracticePolicy = skill.practice_policy()
	if lent:
		policy = policy.hands_lent()
	var asked: PracticeResult = PracticeService.practice(_state, use_id, policy, (lesson_rules(_catalog.pacing()) if lent else rules()).policy_for(item.id), false, true, null, Callable(), "", true, true)
	match asked.failure_reason:
		PracticeResult.FailureReason.VALID_LEARN_REJECTED:
			return _towards(item, asked.skill_learn_policy_result, STEP_PRACTICE_WHY, {"skill": item.name})
		PracticeResult.FailureReason.PRACTICE_WEAPON_REJECTED:
			return _waiting(STEP_PRACTICE_WHY, {"skill": item.name, "why": _step(skill.practice_weapon_fail)}, item.key)
	var paid := policy as VitalityInnerForcePracticePolicy
	if paid != null and paid.required_inner_force > _state.recovery.inner_force.maximum:
		return _inner_force(item, paid.required_inner_force)
	if paid != null and paid.required_mana > _state.recovery.mana.maximum:
		return _mana(item, paid.required_mana)
	if _offers == null:
		if policy.needs_water:
			return _waiting(STEP_PRACTICE_WHY, {"skill": item.name, "why": _step(skill.practice_refusal_lines.get(&"water", ""))}, item.key)
		return _step(STEP_PRACTICE, {"skill": item.name, "level": _state.skills.raw_level(use_id)}, item.key)
	var offer: PracticeOffer = _offers.practice(item.id)
	if offer != null:
		return _step(STEP_PRACTICE, {"skill": item.name, "level": offer.ceiling}, item.key)
	return _waiting(STEP_PRACTICE_WHY, {"skill": item.name, "why": PracticeLines.why(_offers.bar(item.id), _catalog)}, item.key)


## `step` (打坐 or 冥思), or, where the page's plate for it is dark, that it waits and for what.
func _sitting(kind: TrainingRun.Kind, step: Step) -> Step:
	var why: String = "" if _offers == null else _offers.sitting_why(kind)
	if why.is_empty():
		return step
	return _waiting(STEP_MEDITATE_WHY if kind == TrainingRun.Kind.MEDITATE else STEP_EXERCISE_WHY, {"why": why}, step.key)


## A lesson in `item` as things stand: asked of the first of its teachers who gives it (`line` with
## `values`), else what it waits for. Null when none of them has more to give, or never will to this
## player, or is about.
func _lesson(item: MartialChart.Entry, line: String, values: Dictionary = {}) -> Step:
	if item == null or _following.has(item.id):
		return null
	var skill: SkillDefinition = _catalog.skill(item.id)
	var refused: LearnResult = null
	var said: Dictionary = values.merged({"skill": item.name})
	for teacher: StringName in item.teachers:
		if _away.has(teacher):
			continue
		var asked: LearnResult = LearnPreview.next(_state, NpcTeacher.at_hand(_catalog.npc(teacher), item.id, _worn), skill, lesson_rules(_catalog.pacing()).policy_for(item.id))
		if NOT_FROM_THEM.has(asked.failure_reason) or (refused != null and asked.failure_reason != LearnResult.FailureReason.NONE):
			continue
		said["teacher"] = _catalog.npc(teacher).display_name
		if asked.failure_reason == LearnResult.FailureReason.NONE:
			var wanted: int = LearnService.required_combat_experience(item.level) if skill.skill_type == SkillDefinition.Type.MARTIAL else 0
			if wanted > _state.progression.combat_experience:
				return _waiting(STEP_EXPERIENCE, {"skill": item.name, "need": wanted}, item.key)
			# (What a level costs in potential is the student's own to pay: the same with every teacher.)
			if _level_short(item.id, teacher):
				return _waiting(STEP_POTENTIAL_SHORT, {"skill": item.name})
			return _step(line, said, item.key)
		refused = asked
	if refused == null:
		return null
	match refused.failure_reason:
		LearnResult.FailureReason.POTENTIAL_EXHAUSTED:
			return _waiting(STEP_POTENTIAL)
		LearnResult.FailureReason.ARMOR_TYPE_MISSING:
			return _waiting(STEP_LEARN_WHY, said.merged({"why": _step(skill.learn_armor_refusal)}, true), item.key)
		LearnResult.FailureReason.SKILL_LEARN_REJECTED:
			return _towards(item, refused.skill_learn_policy_result, STEP_LEARN_WHY, said)
	return null


## 只学整级 (DECISIONS): the potential at hand does not pay the next whole level of `skill_id`: its
## lessons taken on a stand-in, as a 请教 page prices it (LessonTrial). A lesson in it waits for
## potential then, as with none left. (Where a lesson draws its worth, no price is told: ES2's.)
func _level_short(skill_id: StringName, teacher: StringName) -> bool:
	var pacing: PacingDefinition = _catalog.pacing()
	if pacing == null or not pacing.learn_steady_gain:
		return false
	var trial := LessonTrial.new(_state, _catalog, lesson_rules(pacing), null, func(asked: StringName) -> TeachingContext: return NpcTeacher.at_hand(_catalog.npc(teacher), asked, _worn))
	return trial.take_level(skill_id) <= 0 and trial.missed == LessonTrial.Miss.SHORT


# --- what a refused skill wants first --------------------------------------------------------------

## What to do first for `item`, which valid_learn() refuses with `refused`. What it asks of the hands
## is said in `line` (with `values` and its own words as {why}).
func _towards(item: MartialChart.Entry, refused: SkillLearnPolicyResult, line: String, values: Dictionary) -> Step:
	if NEVER.has(refused.reason):
		return null
	_following.append(item.id)
	var first: Step = null
	match refused.reason:
		SkillLearnPolicyResult.Reason.MAXIMUM_INNER_FORCE_TOO_LOW:
			first = _inner_force(item, refused.required_value)
		SkillLearnPolicyResult.Reason.STRENGTH_AND_INNER_FORCE_TOO_LOW:
			var both := rules().policy_for(item.id) as StrengthForceSkillLearnPolicy
			if both != null:
				first = _inner_force(item, (refused.required_value - _state.attributes.strength) * both.inner_force_divisor)
		SkillLearnPolicyResult.Reason.MAXIMUM_MANA_TOO_LOW:
			first = _mana(item, refused.required_value)
		SkillLearnPolicyResult.Reason.MAPPED_SKILL_MISMATCH:
			first = _beside(item, refused.required_id)
		SkillLearnPolicyResult.Reason.RAW_SKILL_TOO_LOW:
			first = _lesson(_chart.entry_of(refused.subject_id), STEP_LEARN_WHY, {"why": _step(WHY_LEVEL, {"art": item.name, "need": refused.required_value})})
		SkillLearnPolicyResult.Reason.EFFECTIVE_SKILL_TOO_LOW:
			first = _lesson(_chart.entry_of(refused.subject_id), STEP_LEARN_WHY, {"why": _step(WHY_HIGHER, {"art": item.name})})
		SkillLearnPolicyResult.Reason.WEAPON_REFERENCES_NOT_EMPTY, SkillLearnPolicyResult.Reason.PRIMARY_WEAPON_MISSING, SkillLearnPolicyResult.Reason.PRIMARY_WEAPON_SKILL_TYPE_MISMATCH:
			first = _waiting(line, values.merged({"why": _refusal(item, refused)}, true), item.key)
	_following.pop_back()
	if first != null:
		return first
	return _waiting(STEP_LACKS, {"skill": item.name, "why": _refusal(item, refused)}, item.key)


## valid_learn()'s own words for `refused`, or learn.c's.
func _refusal(item: MartialChart.Entry, refused: SkillLearnPolicyResult) -> Step:
	var words: String = _catalog.skill(item.id).valid_learn_line(refused)
	return _step(words if not words.is_empty() else LearnLines.CANNOT_LEARN)


## The next thing towards a maximum 内力 of `need`, for `item`: 基本内功, an 内功心法, 激发, then
## 基本内功 as far as the bottleneck asks and 打坐.
func _inner_force(item: MartialChart.Entry, need: int) -> Step:
	var why: Dictionary = {"why": _step(WHY_FORCE, {"art": item.name, "need": need})}
	var basic: MartialChart.Entry = _chart.entry_of(SkillIds.FORCE)
	var cap: MartialChart.Entry = _cap()
	var enabled: bool = not _state.skills.mapped_skill(SkillUseIds.FORCE).is_empty()
	var lesson: Step = null
	if basic.level < 1:
		lesson = _lesson(basic, STEP_LEARN_WHY, why)
	elif not enabled:
		lesson = _force_art(why)
	elif cap.cap < need:
		lesson = _lesson(basic, STEP_LEARN_WHY, why)
	if lesson != null and lesson.ready:
		return lesson
	if enabled and cap.maximum < cap.cap:
		return _sitting(TrainingRun.Kind.EXERCISE, _step(STEP_EXERCISE_WHY, why, cap.key))
	if lesson != null:
		return lesson
	return _waiting(STEP_NO_FORCE if not enabled else STEP_FORCE_BOTTLENECK, {"art": item.name, "need": need, "cap": cap.cap, "basic": basic.name}, item.key if not enabled else cap.key)


## The next thing towards a maximum 法力 of `need`, for `item`: 基本咒文 as far as that asks, and 冥思.
func _mana(item: MartialChart.Entry, need: int) -> Step:
	var why: Dictionary = {"why": _step(WHY_MANA, {"art": item.name, "need": need})}
	var most: int = CultivationService.meditate_cap(_state)
	var lesson: Step = _lesson(_chart.entry_of(SkillIds.SPELLS), STEP_LEARN_WHY, why) if most < need else null
	if (lesson == null or not lesson.ready) and _state.recovery.mana.maximum < most:
		return _sitting(TrainingRun.Kind.MEDITATE, _step(STEP_MEDITATE_WHY, why, _cap().key))
	return lesson


## An 内功心法 to enable: one learned already, else one somebody teaches, their master's first.
func _force_art(why: Dictionary) -> Step:
	var master: StringName = _state.apprenticeship.master_teacher_id
	var other: Step = null
	for item: MartialChart.Entry in _chart.children("skill:%s" % SkillIds.FORCE):
		if item.kind != MartialChart.Kind.SPECIAL:
			continue
		if item.level > 0:
			return _step(STEP_ENABLE_WHY, why.merged({"skill": item.name}), item.key)
		var lesson: Step = _lesson(item, STEP_LEARN_WHY, why)
		if lesson == null:
			continue
		if lesson.ready and item.teachers.has(master):
			return lesson
		if other == null or (lesson.ready and not other.ready):
			other = lesson
	return other


## `item` is only learned and practised with `style` enabled as the 内功 (every skill whose
## valid_learn() asks for one asks it of 内功).
func _beside(item: MartialChart.Entry, style: StringName) -> Step:
	var why: Dictionary = {"why": _step(WHY_PAIR, {"art": item.name})}
	var pair: MartialChart.Entry = _chart.entry_of(style)
	if pair == null or pair.level < 1:
		return _lesson(pair, STEP_LEARN_WHY, why)
	# enable.c: 你连内功都没学会 … 基本内功 comes first.
	if _state.skills.raw_level(SkillUseIds.FORCE) < 1:
		return _lesson(_chart.entry_of(SkillIds.FORCE), STEP_LEARN_WHY, {"why": _step(WHY_ENABLE, {"art": pair.name})})
	var now: MartialChart.Entry = _chart.entry_of(_state.skills.mapped_skill(SkillUseIds.FORCE))
	if now == null:
		return _step(STEP_ENABLE_WHY, why.merged({"skill": pair.name}), pair.key)
	# In place of another, which empties the 内力 there is: their master's own art is worth it. Between
	# others the choice is the player's (each art would ask for its own back, by turns).
	var step: Step = _step(STEP_ENABLE_WHY, {"skill": pair.name, "why": _step(WHY_PAIR_SWITCH, {"art": item.name})}, pair.key)
	var master: StringName = _state.apprenticeship.master_teacher_id
	step.ready = pair.teachers.has(master) and not now.teachers.has(master)
	return step


# --- parts ---------------------------------------------------------------------------------------

## valid_learn() per skill, as practice by oneself asks it.
static func rules() -> SkillLearnPolicyRegistry:
	return SkillLearnPolicyRegistry.known()


## valid_learn() as a teacher's lesson asks it (TeacherService.learn_policies()): what the hands hold
## is not asked where `pacing` has him lend a hand (DECISIONS「跟师父学不看手里拿什么」).
static func lesson_rules(pacing: PacingDefinition) -> SkillLearnPolicyRegistry:
	return SkillLearnPolicyRegistry.known(pacing != null and pacing.teacher_lends_hand)


func _cap() -> MartialChart.Entry:
	return _chart.entry("cap:%s" % MartialChart.FORCE_CAP)


static func _step(line: String, values: Dictionary = {}, key: String = "") -> Step:
	var step := Step.new()
	step.line = line
	step.values = values
	step.key = key
	return step


static func _waiting(line: String, values: Dictionary = {}, key: String = "") -> Step:
	var step: Step = _step(line, values, key)
	step.ready = false
	return step


static func _add(out: Array[Step], step: Step) -> void:
	if step != null:
		out.append(step)
