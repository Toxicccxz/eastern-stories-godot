extends RefCounted

## 武学谱 (DECISIONS「武学谱」): MartialChart reads the rules as they stand. A column per use the
## player has learned in (enable.c's order, the others after), a special skill under its first
## `enable` use only; its 绝招, the ones not theirs grouped and unnamed; the 内功 column's 内力上限;
## who teaches what (the master, the family's people, those met); 下一步 cheapest first (激发,
## 练习, a new skill to ask for, the basic skill a practice waits on, 打坐). The look is a setting
## (MartialChartPreference, settings schema 15).
const ShellTests := preload("res://tests/application/application_shell_test.gd")
const MASTER: StringName = &"common.npc.swordsman.master"

var _count: int = 0
var _failures: Array[String] = []


func run_all(_tree: SceneTree) -> Dictionary[String, Variant]:
	_empty()
	_sword_student()
	_steps_order()
	_teachers()
	_renamed()
	_force_cap()
	_setting()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _catalog() -> ContentCatalog:
	return GameContent.catalog()


func _empty() -> void:
	var chart := MartialChart.of(CharacterState.new(), _catalog())
	var keys: Array = chart.entries().map(func(e: MartialChart.Entry) -> String: return e.key)
	_check(chart.columns.size() == 1 and keys.has("skill:force") and keys.has("cap:%s" % MartialChart.FORCE_CAP) and chart.entry("skill:force").status == MartialChart.Status.OPEN, "nothing learned, nobody to ask: only 内功 and its 内力上限 (where 打坐 is): %s" % [keys])
	_check(chart.next_steps().is_empty(), "and nothing to do")


## One secret before the lesson, none left after it under either name. 「点」 is independent.
func _renamed() -> void:
	_check_pair(&"fonxansword", &"sword", &"rainpress", &"nightrain", "学了听雨", "学了夜雨")
	_check_pair(&"spring-blade", &"blade", &"longpavilion", &"lonelylamp", "学了长亭送人远", "学了孤灯照人眠")
	_check_pair(&"mysterrier", &"dodge", &"backstroke", &"hiddenstroke", "学了回锋", "学了藏锋")
	_check_pair(&"spicyclaw", &"unarmed", &"untie", &"moor", "学了解缆", "学了系缆")
	_check_pair(&"shield-sword", &"sword", &"spread", &"furl", "学了展翼", "学了敛翼")
	_check_pair(&"ghost-hat-sword", &"sword", &"wait_tide", &"wait_moon", "学了待潮", "学了待月")
	_check_pair(&"cloudstaff", &"staff", &"rest_cloud", &"linger_cloud", "学了息云", "学了留云")
	_check_pair(&"snowwhip", &"whip", &"gather_snow", &"draw_silk", "学了收雪", "学了牵丝")
	var guardian := CharacterState.new()
	guardian.skills.set_raw_level(&"snowwhip", 20)
	guardian.marks["学了收雪"] = 1 # TEST-ONLY
	guardian.marks["学了收劲"] = 1 # TEST-ONLY
	var chart := MartialChart.of(guardian, _catalog())
	var recovery: MartialChart.Entry = chart.entry("perform:snowwhip:retract")
	_check(recovery != null and recovery.status == MartialChart.Status.LEARNED, "收劲 does not need an enabled whip")
	_check(chart.entry("sealed:snowwhip") == null and chart.entry("perform:snowwhip:gather_snow") == null, "no second secret or whip attack for a guardian")


func _check_pair(skill: StringName, use: StringName, original: StringName, renamed: StringName, taught: String, changed: String) -> void:
	for expected: StringName in [&"", original, renamed]:
		var state := CharacterState.new()
		state.skills.set_raw_level(use, 40)
		state.skills.set_raw_level(skill, 40)
		state.skills.map_skill(use, skill)
		if skill == &"fonxansword":
			state.marks["学了点字诀"] = 1 # TEST-ONLY
		if expected == original or (expected == renamed and skill != &"fonxansword"):
			state.marks[taught] = 1 # TEST-ONLY
		if expected == renamed:
			state.marks[changed] = 1 # TEST-ONLY
		var chart := MartialChart.of(state, _catalog())
		var hidden: MartialChart.Entry = chart.entry("sealed:%s" % skill)
		_check((hidden != null and hidden.maximum == 1) if expected.is_empty() else hidden == null, "%s with %s: one secret until learned" % [skill, expected])
		for move: StringName in [original, renamed]:
			var shown: bool = chart.entry("perform:%s:%s" % [skill, move]) != null
			_check(shown == (move == expected), "%s with %s: only show the learned name (%s)" % [skill, expected, move])


## 基本剑法 20, 封山剑法 10 (enabled for sword and parry), 基本内功 5.
func _student() -> CharacterState:
	var state := CharacterState.new()
	state.progression.potential = 100
	state.attributes.intelligence = NewPlayerInitializationPolicy.BIRTH_GIFT
	state.skills.set_raw_level(&"sword", 20)
	state.skills.set_raw_level(&"fonxansword", 10)
	state.skills.set_raw_level(&"force", 5)
	state.skills.map_skill(&"sword", &"fonxansword")
	state.skills.map_skill(&"parry", &"fonxansword")
	return state


func _sword_student() -> void:
	var state: CharacterState = _student()
	var chart := MartialChart.of(state, _catalog())
	var uses: Array[StringName] = []
	for column: MartialChart.Column in chart.columns:
		uses.append(column.use_id)
	_check(uses == [&"sword", &"force", &"parry"], "a column for each use learned in, in enable.c's order; 招架 after (nothing learned in it, but 封山剑法 enabled for it): %s" % [uses])
	var sword: MartialChart.Column = chart.columns[0]
	_check(sword.entries[0].key == "skill:sword" and sword.entries[0].kind == MartialChart.Kind.BASIC and sword.entries[0].level == 20, "the basic skill heads its column")
	var special: MartialChart.Entry = chart.entry("skill:fonxansword")
	_check(special != null and special.parent == "skill:sword" and special.uses == [&"sword", &"parry"] and special.mapped_uses.has(&"sword") and special.mapped_uses.has(&"parry"), "封山剑法 hangs under 剑法 only, enabled for both")
	_check(special.needed == 121 and special.status == MartialChart.Status.LEARNED, "the next level needs (level + 1)²")
	var performs: Array[String] = []
	var sealed: MartialChart.Entry = null
	for item: MartialChart.Entry in chart.children("skill:fonxansword"):
		if item.status == MartialChart.Status.SEALED:
			sealed = item
		elif item.kind == MartialChart.Kind.PERFORM:
			performs.append(String(item.id))
	_check(performs == ["counterattack", "swordjab", "fakefault"], "the 绝招 anyone with the skill has: %s" % [performs])
	_check(sealed != null and sealed.key == "sealed:fonxansword" and sealed.name == MartialChart.SEALED_NAME and sealed.maximum == 2, "点 and 雨: one entry, how many, never which")
	_check(chart.path_to("perform:fonxansword:swordjab").map(func(e: MartialChart.Entry) -> String: return e.key) == ["skill:sword", "skill:fonxansword", "perform:fonxansword:swordjab"], "the path from the root")
	_check(chart.effective_level(&"sword") == state.skills.effective_level(&"sword"), "effective level as enable.c counts it")
	var exerts: Array[MartialChart.Entry] = chart.children("skill:force")
	_check(not exerts.is_empty() and exerts.all(func(e: MartialChart.Entry) -> bool: return e.status == MartialChart.Status.LEARNED or e.kind == MartialChart.Kind.CAP), "基本内功's own 运功 are theirs with it learned")
	# Not enabled: its 绝招 wait on 激发.
	state.skills.unmap_skill(&"sword")
	state.skills.unmap_skill(&"parry")
	chart = MartialChart.of(state, _catalog())
	_check(chart.entry("perform:fonxansword:counterattack").status == MartialChart.Status.OPEN, "a 绝招 of a skill enabled for nothing waits (激发)")


## What practising 封山剑法 asks: a sword in hand, its 内功 enabled, 内力.
func _armed(state: CharacterState) -> void:
	state.equipment.wield(EquippedWeaponRef.new(&"test.sword", WeaponDefinition.new(&"test_sword", &"sword")), false)
	state.skills.set_raw_level(&"fonxanforce", 5)
	state.skills.map_skill(&"force", &"fonxanforce")
	state.recovery.inner_force.maximum = 60


func _steps_order() -> void:
	var state: CharacterState = _student()
	_armed(state)
	var steps: Array[MartialSteps.Step] = MartialChart.of(state, _catalog()).next_steps(5)
	_check(not steps.is_empty() and steps[0].line == MartialSteps.STEP_PRACTICE and steps[0].values.level == 20 and steps[0].key == "skill:fonxansword", "练习 first while the basic skill is higher: %s" % [_lines(steps)])
	state.skills.unmap_skill(&"sword")
	state.skills.unmap_skill(&"parry")
	steps = MartialChart.of(state, _catalog()).next_steps(5)
	_check(steps[0].line == MartialSteps.STEP_ENABLE and steps[0].values.use == "剑法", "激发 before anything else: %s" % [_lines(steps)])
	_check(MartialChart.of(state, _catalog()).next_steps(1).size() == 1, "no more than asked")


func _teachers() -> void:
	var state: CharacterState = _student()
	_armed(state)
	state.progression.combat_experience = 10000
	var master: NpcDefinition = _catalog().npc(MASTER)
	state.apprenticeship.master_teacher_id = MASTER
	state.family = FamilyState.new(master.teaching().family_id, master.teaching().family_generation + 1)
	var chart := MartialChart.of(state, _catalog())
	var fist: MartialChart.Entry = chart.entry("skill:liuh-ken")
	_check(fist != null and fist.status == MartialChart.Status.OPEN and fist.teachers.size() > 0 and fist.teachers[0] == MASTER, "柳家拳, not learned, shows: the master teaches it")
	var order: Array = chart.columns.map(func(c: MartialChart.Column) -> StringName: return c.use_id)
	_check(order.find(&"unarmed") > order.find(&"force"), "a use with nothing learned comes after the learned ones: %s" % [order])
	_check(chart.teacher_level(MASTER, &"fonxansword") > 0, "how far the master takes it")
	var steps: Array[MartialSteps.Step] = chart.next_steps(5)
	var asks: Array[MartialSteps.Step] = steps.filter(func(s: MartialSteps.Step) -> bool: return s.line == MartialSteps.STEP_LEARN_NEW)
	_check(not asks.is_empty() and asks[0].values.teacher == master.display_name, "下一步 names whom to ask: %s" % [_lines(steps)])
	# The practice waits on the basic skill: ask for it.
	state.skills.set_raw_level(&"sword", 10)
	steps = MartialChart.of(state, _catalog()).next_steps(8)
	_check(steps.any(func(s: MartialSteps.Step) -> bool: return s.line == MartialSteps.STEP_LEARN_BASIC and s.key == "skill:sword"), "the basic skill a practice waits on, from the master: %s" % [_lines(steps)])
	# Practice goes through the highest of its uses' basic skills: 基本招架 20 above 封山剑法 10 means
	# no waiting on 基本剑法 10.
	state.skills.set_raw_level(&"parry", 20)
	steps = MartialChart.of(state, _catalog()).next_steps(8)
	_check(not steps.any(func(s: MartialSteps.Step) -> bool: return s.line == MartialSteps.STEP_LEARN_BASIC and s.values.special == "封山剑法") and steps.any(func(s: MartialSteps.Step) -> bool: return s.line == MartialSteps.STEP_PRACTICE and s.values.level == 20), "practice through 招架: no 'ask for 基本剑法' beside it: %s" % [_lines(steps)])
	# Someone unmet outside the family is not on the chart.
	var stranger := CharacterState.new()
	stranger.skills.set_raw_level(&"sword", 5)
	_check(MartialChart.of(stranger, _catalog()).entry("skill:fonxansword") == null, "no master, nobody met: no skill they have not learned")


func _force_cap() -> void:
	var state: CharacterState = _student()
	state.recovery.inner_force.maximum = 10
	var none: Array[MartialSteps.Step] = MartialChart.of(state, _catalog()).next_steps(9)
	_check(not none.any(func(s: MartialSteps.Step) -> bool: return s.line in [MartialSteps.STEP_EXERCISE, MartialSteps.STEP_FORCE_BOTTLENECK]), "no 内功心法 enabled: exercise.c refuses, so 打坐 is no step: %s" % [_lines(none)])
	state.skills.set_raw_level(&"fonxanforce", 5)
	state.skills.map_skill(&"force", &"fonxanforce")
	# 封山剑法 as high as 基本剑法: no practice wants the 内力, so 打坐 is said for itself.
	state.skills.set_raw_level(&"fonxansword", 20)
	var chart := MartialChart.of(state, _catalog())
	var cap: MartialChart.Entry = chart.entry("cap:%s" % MartialChart.FORCE_CAP)
	_check(cap != null and cap.parent == "skill:force" and cap.cap == CultivationService.exercise_cap(state) and cap.maximum == 10, "内力上限 under 基本内功, with the bottleneck")
	var steps: Array[MartialSteps.Step] = chart.next_steps(9)
	_check(steps.back().line == MartialSteps.STEP_EXERCISE and steps.back().values.cap == cap.cap, "打坐 last: %s" % [_lines(steps)])
	state.recovery.inner_force.maximum = cap.cap
	steps = MartialChart.of(state, _catalog()).next_steps(9)
	_check(steps.back().line == MartialSteps.STEP_FORCE_BOTTLENECK and not steps.back().ready, "at the bottleneck, nobody to ask: raise 基本内功: %s" % [_lines(steps)])


## Settings schema 15: the look is kept; an older file reads as 谱; applying sets the preference.
func _setting() -> void:
	var files := ShellTests.MemoryFiles.new()
	var repository := ApplicationSettingsRepository.new(files)
	var written: ApplicationSettingsResult = repository.write(ApplicationSettingsSnapshot.defaults().with_martial_chart_style(MartialChartPreference.Value.MERIDIAN))
	var text: String = files.files[ApplicationSettingsRepository.SETTINGS_PATH].get_string_from_utf8()
	_check(written.succeeded() and text.contains("martial_chart=\"meridian\""), "stored")
	var back: ApplicationSettingsResult = repository.load()
	_check(back.succeeded() and back.snapshot().martial_chart_style() == MartialChartPreference.Value.MERIDIAN, "read back: 经脉")
	var older: String = ""
	for line: String in text.replace("schema_version=%d" % ApplicationSettingsSnapshot.SCHEMA_VERSION, "schema_version=14").split("\n"):
		if not line.begins_with("martial_chart=") and not line.begins_with("newcomer_tips=") and not line.begins_with("tips_learned=") and not line.begins_with("music_volume=") and not line.begins_with("effects_volume=") and not line.begins_with("ambience_volume="):
			older += line + "\n"
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = older.to_utf8_buffer()
	var old: ApplicationSettingsResult = repository.load()
	_check(old.succeeded() and old.snapshot().martial_chart_style() == MartialChartPreference.Value.SCROLL, "a version 14 file reads as 谱")
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = text.replace("martial_chart=\"meridian\"", "martial_chart=\"lotus\"").to_utf8_buffer()
	_check(repository.load().outcome() == ApplicationSettingsResult.Outcome.INVALID_SETTINGS, "an unknown look is refused")
	var before: int = MartialChartPreference.style
	ApplicationSettingsService._apply_battle(back.snapshot())
	_check(MartialChartPreference.style == MartialChartPreference.Value.MERIDIAN, "applied")
	MartialChartPreference.style = before
	_check(not ApplicationSettingsSnapshot.defaults().with_martial_chart_style(9).is_valid(), "a snapshot with no such look is invalid")


func _lines(steps: Array[MartialSteps.Step]) -> Array[String]:
	var out: Array[String] = []
	for step: MartialSteps.Step in steps:
		out.append(step.told())
	return out


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append("martial chart: " + label)
