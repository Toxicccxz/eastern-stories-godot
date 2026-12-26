class_name TrainingLines
extends RefCounted

## What cmds/std/enable.c, practice.c, exercise.c, selflearn.c and study.c print to
## the player for one result, with feature/skill.c improve_skill()'s line and the
## skill's skill_improved() line when the skill gains a level. In the shown language;
## names come from skills.json and items.json as authored.

# TRANSLATORS: feature/skill.c improve_skill(): %s is the skill's name.
const LEVEL_UP: String = "你的「%s」进步了！"


## enable <use> <skill>; `use` is the basic skill of that use.
static func enable(result: SkillMappingChangeResult, use: SkillDefinition, skill: SkillDefinition) -> Array[ColoredLine]:
	var use_name: String = _t(use.display_name) if use != null else ""
	var skill_name: String = _t(skill.display_name) if skill != null else ""
	match result.failure:
		SkillMappingChangeResult.Failure.NOT_A_USE:
			return _plain(["没有这个技能种类，用 enable ? 可以查看有哪些种类。"])
		SkillMappingChangeResult.Failure.BASIC_OF_ITSELF:
			var kind: String = _t(SkillUseIds.KINDS.get(use.skill_id, "")) if use != null else ""
			return [ColoredLine.new(_t("「{skill}」是所有{kind}的基础，不需要 enable。").format({"skill": use_name, "kind": kind}))]
		SkillMappingChangeResult.Failure.SKILL_NOT_KNOWN, SkillMappingChangeResult.Failure.MAPPING_REJECTED:
			return _plain(["你不会这种技能。"])
		SkillMappingChangeResult.Failure.USE_NOT_KNOWN:
			return [ColoredLine.new(_t("你连「{basic}」都没学会，更别提{skill}了。").format({"basic": use_name, "skill": skill_name}))]
		SkillMappingChangeResult.Failure.INVALID_USE:
			return _plain(["这个技能不能当成这种用途。"])
	var out: Array[ColoredLine] = [_ok()]
	match result.internal_resource_reset:
		SkillMappingChangeResult.InternalResourceReset.ATMAN:
			out.append(ColoredLine.new(_t("你改用另一种法术系，灵力必须重新锻炼。")))
		SkillMappingChangeResult.InternalResourceReset.INNER_FORCE:
			out.append(ColoredLine.new(_t("你改用另一种内功，内力必须重新锻炼。")))
		SkillMappingChangeResult.InternalResourceReset.MANA:
			out.append(ColoredLine.new(_t("你改用另一种咒文系，法力必须重新修炼。")))
	return out


## enable <use> none.
static func disable() -> Array[ColoredLine]:
	return [_ok()]


# TRANSLATORS: native (DECISIONS「学会就用上」): a lesson gave the first level of a skill and the game put the art {skill} to use by itself; {uses} the kinds of use it now serves, joined (剑法、招架).
const TAKEN_UP: String = "「{skill}」用上了：{uses}。"
# TRANSLATORS: the same when it did not: putting {skill} to use as {use} (内功, 法术, 咒文) would reset the player's {resource} (内力, 灵力, 法力) to nothing, so that is left to the player on the 武学 page.
const TAKEN_UP_HELD: String = "「{skill}」还没用上：换{use}会把{resource}清零。想换，去武学页。"


## 学会就用上 (LearnedArt; DECISIONS「学会就用上」): what a skill's first level put to use, in one
## line, and a line for each use left to the player.
static func taken_up(taken: LearnedArt) -> Array[ColoredLine]:
	var out: Array[ColoredLine] = []
	if taken == null:
		return out
	if not taken.enabled.is_empty():
		var uses: PackedStringArray = []
		for use: LearnedArt.Use in taken.enabled:
			uses.append(_t(SkillUseIds.KINDS[use.use_id]))
		# TRANSLATORS: joins the names of skills in a sentence (基本剑法、基本招架).
		var joint: String = _t("、")
		out.append(ColoredLine.new(_t(TAKEN_UP).format({"skill": _t(taken.enabled[0].skill.display_name), "uses": joint.join(uses)})))
	var reset: Dictionary[StringName, String] = {SkillUseIds.FORCE: RUN_INNER_FORCE, SkillUseIds.MAGIC: RUN_ATMAN, SkillUseIds.SPELLS: RUN_MANA}
	for use: LearnedArt.Use in taken.held:
		out.append(ColoredLine.new(_t(TAKEN_UP_HELD).format({
			"skill": _t(use.skill.display_name), "use": _t(SkillUseIds.KINDS[use.use_id]), "resource": _t(reset.get(use.use_id, "")),
		})))
	return out


## practice <use>; `special` is the skill the use is enabled for (null when none is);
## `conjured_name` names the NPC a PRACTICE_CONJURED result conjured.
static func practice(result: PracticeResult, special: SkillDefinition, conjured_name: String = "") -> Array[ColoredLine]:
	var name: String = _t(special.display_name) if special != null else ""
	var conjuring: PracticeConjuring = null if special == null else special.practice_policy().conjuring
	match result.failure_reason:
		PracticeResult.FailureReason.NONE:
			pass
		PracticeResult.FailureReason.IN_COMBAT:
			return _plain(["你已经在战斗中了，学一点实战经验吧。"])
		PracticeResult.FailureReason.SKILL_NOT_MAPPED:
			return _plain(["你只能练习用 enable 指定的特殊技能。"])
		PracticeResult.FailureReason.SPECIAL_SKILL_NOT_LEARNED:
			return _plain(["你好像还没「学会」这项技能吧？最好先去请教别人。"])
		PracticeResult.FailureReason.BASIC_SKILL_NOT_LEARNED:
			return _plain(["你对这方面的技能还是一窍不通，最好从先从基本学起。"])
		PracticeResult.FailureReason.VALID_LEARN_REJECTED:
			var refusal: String = "" if special == null else special.valid_learn_line(result.skill_learn_policy_result)
			return _plain([refusal if not refusal.is_empty() else "你现在不能练习这项技能。"])
		PracticeResult.FailureReason.PRACTICE_WEAPON_REJECTED:
			if special != null and not special.practice_weapon_fail.is_empty():
				return _plain([special.practice_weapon_fail])
			return [ColoredLine.new(_t("你试著练习%s，但是并没有任何进步。") % name)]
		PracticeResult.FailureReason.PRACTICE_FORCE_REJECTED:
			if special != null and not special.practice_force_fail.is_empty():
				return _plain([special.practice_force_fail])
			if special != null and not special.practice_fail.is_empty():
				return _plain([special.practice_fail])
			return [ColoredLine.new(_t("你试著练习%s，但是并没有任何进步。") % name)]
		PracticeResult.FailureReason.PRACTICE_HOOK_REJECTED:
			# necromancy.c says its own line for each check that refuses.
			if special != null and special.practice_refusal_lines.has(result.refusal):
				return _plain([special.practice_refusal_lines[result.refusal]])
			if special != null and not special.practice_fail.is_empty():
				return _plain([special.practice_fail])
			return [ColoredLine.new(_t("你试著练习%s，但是并没有任何进步。") % name)]
		PracticeResult.FailureReason.PRACTICE_CONJURED_STANDING:
			if conjuring != null:
				return [ColoredLine.new(MessageGrammar.fill(_t(conjuring.standing), MessageGrammar.other(), _t(result.standing_conjured)))]
			return _plain(["你现在不能练习这项技能。"])
		PracticeResult.FailureReason.PRACTICE_CONJURED:
			# write() before the draw, the conjuring's write(), then its notify_fail().
			var came: Array[ColoredLine] = []
			if not special.practice_done.is_empty():
				came.append(ColoredLine.new(_t(special.practice_done)))
			for line: String in [conjuring.came, conjuring.caught]:
				came.append(ColoredLine.new(MessageGrammar.fill(_t(line), MessageGrammar.other(), _t(conjured_name))))
			return came
		_:
			# A rule the game does not have for this skill: practice.c's first notify_fail().
			return _plain(["你现在不能练习这项技能。"])
	var out: Array[ColoredLine] = []
	if special != null and not special.practice_done.is_empty():
		out.append(ColoredLine.new(_t(special.practice_done)))
	out.append_array(improved(result.skill_improvement, result.authored_effect, special))
	out.append(ColoredLine.new(_t("你的%s进步了！") % name, ColoredLine.HIY))
	return out


## exercise <kee>.
static func exercise(result: CultivationResult) -> Array[ColoredLine]:
	match result.failure_reason:
		CultivationResult.FailureReason.NONE:
			pass
		CultivationResult.FailureReason.IN_COMBAT:
			return _plain(["战斗中不能练内功，会走火入魔。"])
		CultivationResult.FailureReason.FORCE_STYLE_NOT_ENABLED:
			return _plain(["你必须先用 enable 选择你要用的内功心法。"])
		CultivationResult.FailureReason.COST_BELOW_MINIMUM:
			return _plain(["你最少要花 10 点「气」才能练功。"])
		CultivationResult.FailureReason.INSUFFICIENT_VITALITY:
			return _plain(["你现在的气太少了，无法产生内息运行全身经脉。"])
		CultivationResult.FailureReason.SPIRIT_BELOW_HEALTH_THRESHOLD:
			return _plain(["你现在精神状况太差了，无法凝神专一！"])
		CultivationResult.FailureReason.ESSENCE_BELOW_HEALTH_THRESHOLD:
			return _plain(["你现在精力不够，无法控制内息的流动！"])
		_:
			# A zero maximum: exercise.c divides by it and the driver stops the command.
			return _plain(["你现在无法练功。"])
	var out: Array[ColoredLine] = _plain(["你坐下来运气用功，一股内息开始在体内流动。"])
	match result.completion:
		CultivationResult.Completion.NO_GAIN:
			# exercise.c's 全身□麻: the character was lost in the source's conversion (痠).
			out.append(ColoredLine.new(_t("但是当你行功完毕，只觉得全身酸麻。")))
		CultivationResult.Completion.SKILL_CAP_REACHED:
			# The source line's last characters were lost (瓶颈。).
			out.append(ColoredLine.new(_t("当你的内息遍布全身经脉时却没有功力提升的迹象，似乎内力修为已经遇到了瓶颈。")))
		CultivationResult.Completion.MAXIMUM_INCREASED:
			out.append(ColoredLine.new(_t("你的内力增强了！")))
	return out


## meditate <sen>.
static func meditate(result: CultivationResult) -> Array[ColoredLine]:
	match result.failure_reason:
		CultivationResult.FailureReason.NONE:
			pass
		CultivationResult.FailureReason.IN_COMBAT:
			return _plain(["战斗中冥思——找死吗？"])
		CultivationResult.FailureReason.COST_BELOW_MINIMUM:
			return _plain(["你最少要花 10 点「神」才能冥思。"])
		CultivationResult.FailureReason.INSUFFICIENT_SPIRIT:
			return _plain(["你现在精神太差了，进行冥思将会迷失，永远醒不过来！"])
		CultivationResult.FailureReason.VITALITY_BELOW_HEALTH_THRESHOLD:
			return _plain(["你现在身体状况太差了，无法集中精神！"])
		CultivationResult.FailureReason.ESSENCE_BELOW_HEALTH_THRESHOLD:
			return _plain(["你现在身体状况太虚弱了，无法进入冥思的状态！"])
		_:
			# A zero maximum: meditate.c divides by it and the driver stops the command.
			return _plain(["你现在无法冥思。"])
	var out: Array[ColoredLine] = _plain(["你盘膝而坐，静坐冥思了一会儿。"])
	match result.completion:
		CultivationResult.Completion.NO_GAIN:
			out.append(ColoredLine.new(_t("但是当你睁开眼睛，只觉得脑中一片空白。")))
		CultivationResult.Completion.SKILL_CAP_REACHED:
			out.append(ColoredLine.new(_t("当你的法力增加的瞬间你忽然觉得脑中一片混乱，似乎魔力的提升已经到了瓶颈。")))
		CultivationResult.Completion.MAXIMUM_INCREASED:
			out.append(ColoredLine.new(_t("你的魔力提高了！")))
	return out


## respirate <gin>.
static func respirate(result: CultivationResult) -> Array[ColoredLine]:
	match result.failure_reason:
		CultivationResult.FailureReason.NONE:
			pass
		CultivationResult.FailureReason.IN_COMBAT:
			return _plain(["战斗也是一种修行，但不能和灵力的修行同时进行。"])
		CultivationResult.FailureReason.COST_BELOW_MINIMUM:
			return _plain(["你最少要花 10 点精力才能进行修行。"])
		CultivationResult.FailureReason.INSUFFICIENT_ESSENCE:
			return _plain(["你现在精力不足，无法修行灵力！"])
		CultivationResult.FailureReason.VITALITY_BELOW_HEALTH_THRESHOLD:
			return _plain(["你现在身体状况太差了，无法集中精神！"])
		CultivationResult.FailureReason.SPIRIT_BELOW_HEALTH_THRESHOLD:
			return _plain(["你现在精神状况太差了，无法控制自己的心灵！"])
		_:
			# A zero maximum: respirate.c divides by it and the driver stops the command.
			return _plain(["你现在无法修行。"])
	var out: Array[ColoredLine] = _plain(["你闭上眼睛开始打坐。"])
	match result.completion:
		CultivationResult.Completion.NO_GAIN:
			out.append(ColoredLine.new(_t("但是你一不小心却睡著了。")))
		CultivationResult.Completion.SKILL_CAP_REACHED:
			out.append(ColoredLine.new(_t("你忽然觉得一阵天旋地转，头涨得像要裂开一样，似乎灵力的修行已经遇到了瓶颈。")))
		CultivationResult.Completion.MAXIMUM_INCREASED:
			out.append(ColoredLine.new(_t("你的道行提高了！")))
	return out


## selflearn <skill>.
static func self_learn(result: SelfLearningResult, skill: SkillDefinition) -> Array[ColoredLine]:
	var name: String = _t(skill.display_name) if skill != null else String(result.skill_id)
	match result.failure_reason:
		SelfLearningResult.FailureReason.NONE:
			pass
		SelfLearningResult.FailureReason.SKILL_NOT_SELF_LEARNABLE:
			return _plain(["这项技能不能通过自学取得进步！"])
		SelfLearningResult.FailureReason.IN_COMBAT:
			return _plain(["临阵磨枪？来不及啦。"])
		SelfLearningResult.FailureReason.RAW_SKILL_BELOW_MINIMUM:
			# selflearn.c says only 「你得有「%s」的入门知识才行。」; the level it means is written out
			# (DECISIONS「轻功教到自学的门槛」: one taught to 30 read it as "I have that").
			# TRANSLATORS: %s a basic skill's name, %d the level from which it can be self-taught.
			return [ColoredLine.new(_t("你得有「%s」的入门知识才行：要到 %d 级才能自学。") % [name, SelfLearningService.MINIMUM_RAW_SKILL_LEVEL])]
		SelfLearningResult.FailureReason.POTENTIAL_EXHAUSTED:
			return _plain(["你的潜能已经发挥到极限了，没有办法再成长了。"])
		_:
			# selflearn.c divides by a non-positive int (driver error), or a bad draw.
			return _plain(["你现在无法自学。"])
	var out: Array[ColoredLine] = [ColoredLine.new(_t("你开始钻研有关「%s」的问题。") % name)]
	match result.completion:
		SelfLearningResult.Completion.NO_PROGRESS_INSUFFICIENT_ESSENCE:
			out.append(ColoredLine.new(_t("你今天太累了，结果什麽也没有学到。")))
		SelfLearningResult.Completion.NO_PROGRESS_COMBAT_EXPERIENCE:
			out.append(ColoredLine.new(_t("也许是缺乏实战经验，结果是一无所获。")))
		_:
			out.append(ColoredLine.new(_t("你苦思冥想，似乎有些心得。")))
			out.append_array(improved(result.skill_improvement, result.authored_effect, skill))
	return out


## study <item>; `skill` is the one the item teaches.
static func study(result: StudyResult, skill: SkillDefinition) -> Array[ColoredLine]:
	var name: String = _t(skill.display_name) if skill != null else String(result.skill_id)
	match result.outcome:
		StudyResult.Outcome.IN_COMBAT:
			return _plain(["你无法在战斗中专心下来研读新知！"])
		StudyResult.Outcome.NOTHING_TO_LEARN:
			return _plain(["你无法从这样东西学到任何东西。"])
		StudyResult.Outcome.ILLITERATE:
			return _plain(["你是个文盲，先学学读书识字吧。"])
		StudyResult.Outcome.COMBAT_EXPERIENCE_TOO_LOW:
			return _plain(["你的实战经验不足，再怎麽读也没用。"])
		StudyResult.Outcome.VALID_LEARN_REJECTED:
			var refusal: String = "" if skill == null else skill.valid_learn_line(result.skill_learn_policy_result)
			return _plain([refusal if not refusal.is_empty() else "以你目前的能力，还没有办法学这个技能。"])
		StudyResult.Outcome.TOO_TIRED:
			return _plain(["你现在过於疲倦，无法专心下来研读新知。"])
		StudyResult.Outcome.TOO_SHALLOW:
			return _plain(["你研读了一会儿，但是发现上面所说的对你而言都太浅了，没有学到任何东西。"])
		StudyResult.Outcome.STUDIED:
			var out: Array[ColoredLine] = improved(result.skill_improvement, result.authored_effect, skill)
			out.append(ColoredLine.new(_t("你研读有关%s的技巧，似乎有点心得。") % name))
			return out
	# A negative cost (receive_damage() errors) or a rule the game does not have.
	return _plain(["你现在无法研读。"])


## improve_skill()'s level line and the skill's skill_improved() line.
static func improved(improvement: SkillImprovementResult, effect: SkillImprovementEffectResult, skill: SkillDefinition) -> Array[ColoredLine]:
	var out: Array[ColoredLine] = []
	if improvement == null or not improvement.leveled_up:
		return out
	var name: String = _t(skill.display_name) if skill != null else String(improvement.skill_id)
	out.append(ColoredLine.new(_t(LEVEL_UP) % name, ColoredLine.HIC))
	if (
		skill != null and not skill.improved_line.is_empty()
		and effect != null and effect.status == SkillImprovementEffectResult.Status.APPLIED
		and (skill.improved_every == 0 or improvement.current_level % skill.improved_every == 0)
	):
		out.append(ColoredLine.new(_t(skill.improved_line), skill.improved_color))
	return out


## A continuous run (TrainingRun; DECISIONS「连续修炼」): what it did in one line, the
## lines kept from its steps (a level, a skill_improved() effect, a maximum), then why it
## stopped (the refusing command's own lines, or a native one). `skill` is the skill a
## step improves (null for cultivation), `teacher` learn's teacher as authored, `basic`
## practice's basic skill or the one a cultivation's bottleneck waits on.
static func run(training: TrainingRun, skill: SkillDefinition, teacher: String = "", basic: SkillDefinition = null) -> Array[ColoredLine]:
	var out: Array[ColoredLine] = []
	if training.steps > 0:
		out.append(ColoredLine.new(_run_summary(training, skill, teacher)))
	out.append_array(training.kept)
	out.append_array(stop_lines(training, skill, basic))
	return out


## What a master (`teacher`, as authored) says with what is told (`line`, as authored).
static func master_says(teacher: String, line: String) -> ColoredLine:
	return ColoredLine.new(_t(PLAN_SAID).format({"npc": _t(teacher), "line": _t(line)}))


## Why a run stopped: the refusing command's own lines or a native one, then a rest's line.
static func stop_lines(training: TrainingRun, skill: SkillDefinition, basic: SkillDefinition) -> Array[ColoredLine]:
	var out: Array[ColoredLine] = []
	var skill_name: String = _t(skill.display_name) if skill != null else ""
	var basic_name: String = _t(basic.display_name) if basic != null else ""
	match training.stop:
		TrainingRun.Stop.REFUSED:
			out.append_array(training.refused_lines)
		TrainingRun.Stop.WASTE_ESSENCE:
			# 自动歇 tried to rest and says after this why it could not: no 歇到回满 hint here.
			var waste: String = RUN_WASTE_ESSENCE_AUTO if training.auto_rest and not training.rest_line.is_empty() else RUN_WASTE_ESSENCE
			out.append(ColoredLine.new(_t(waste).format({"cost": training.cost, "have": training.have})))
		TrainingRun.Stop.WASTE_EXPERIENCE:
			out.append(ColoredLine.new(_t(RUN_WASTE_EXPERIENCE).format({
				"skill": skill_name, "level": training.after.level, "required": training.required, "have": training.have,
			})))
		TrainingRun.Stop.PROGRESS_FULL:
			out.append(ColoredLine.new(_t(RUN_PROGRESS_FULL).format({
				"skill": skill_name, "basic": basic_name, "level": training.after.level + 1,
			})))

		TrainingRun.Stop.INTERRUPTED:
			# A rest's own line says what broke it off (有人来袭 …).
			if training.rest_line.is_empty():
				out.append(ColoredLine.new(_t(RUN_INTERRUPTED)))
		TrainingRun.Stop.CANCELLED:
			out.append(ColoredLine.new(_t(RUN_CANCELLED)))
		TrainingRun.Stop.TARGET:
			if training.cultivates():
				var store: Vector2i = training.store_in(training.after)
				var come_to: String = RUN_FILLED
				if training.target_maximum > 0:
					# At the bottleneck the maximum grows no further: the line says what would let it.
					come_to = RUN_CULTIVATED_REACHED if store.y >= training.reach else RUN_CULTIVATED
				out.append(ColoredLine.new(_t(come_to).format({"resource": _t(RUN_RESOURCES[training.kind]), "have": store.x, "maximum": store.y, "basic": basic_name})))
			elif training.kind == TrainingRun.Kind.PRACTICE:
				# As high as its basic skill, practice.c gives no level more: the line says what would.
				var reached: String = RUN_PRACTICE_REACHED if training.after.level >= training.reach else RUN_PRACTICE_TARGET
				out.append(ColoredLine.new(_t(reached).format({"skill": skill_name, "level": training.after.level, "basic": basic_name})))
			else:
				out.append(ColoredLine.new(_t(RUN_TARGET).format({"skill": skill_name, "level": training.after.level, "left": training.after.potential})))
		TrainingRun.Stop.BUDGET:
			if training.after.potential <= 0: # All there was: what the teacher's refusal says.
				out.append(ColoredLine.new(_t("你的潜能已经发挥到极限了，没有办法再成长了。")))
			else:
				out.append(ColoredLine.new(_t(RUN_BUDGET).format({"count": training.spent(), "left": training.after.potential})))
		TrainingRun.Stop.LIMIT:
			out.append(ColoredLine.new(_t(RUN_LIMIT).format({"count": training.steps})))
	# 自动歇: why the rest ended the run, or why none could begin (already in the shown language).
	if not training.rest_line.is_empty() and training.stop != TrainingRun.Stop.CANCELLED:
		out.append(ColoredLine.new(training.rest_line))
	return out


## The paper shows four lines before it scrolls. Lead with the actual cost and
## one change per line. A story cue still takes precedence (PlayerTrainingRun.finish).
static func plan(result: TrainingPlan.Result, teacher: String, said: String, catalog: ContentCatalog) -> Array[ColoredLine]:
	var out: Array[ColoredLine] = []
	if result.steps > 0:
		out.append(ColoredLine.new(_t(PLAN_COST).format({"spent": result.spent, "left": result.left})))
		for row: TrainingPlan.Row in result.rows:
			var skill_name: String = _t(catalog.skill(row.skill_id).display_name)
			if row.to != row.from:
				out.append(ColoredLine.new(_t(RUN_LEVELS).format({"skill": skill_name, "from": row.from, "to": row.to})))
			elif row.learned_to != row.learned_from:
				out.append(ColoredLine.new(_t(RUN_PROGRESS).format({"skill": skill_name, "change": _signed(row.learned_to - row.learned_from)})))
	if result.ended_by != null:
		out.append_array(stop_lines(result.ended_by, result.ended_skill, result.ended_basic))
	elif result.budget_out:
		out.append(ColoredLine.new(_t(PLAN_BUDGET if result.left > 0 else PLAN_SPENT)))
	if not said.is_empty():
		out.append(master_says(teacher, said))
	if result.steps > 0:
		var head: String = _t(PLAN_HEAD).format({"npc": _t(teacher)})
		if result.rests > 0:
			head += _t(RUN_RESTS_FED if result.fed else RUN_RESTS).format({"rests": result.rests, "time": RestLines.duration(result.rest_minutes)})
		out.append(ColoredLine.new(_t(RUN_SUMMARY_PLAIN).format({"head": head})))
	out.append_array(result.kept)
	out.append_array(result.notes)
	match result.next:
		&"experience":
			out.append(ColoredLine.new(_t(PLAN_NEXT_EXPERIENCE).format({"skill": _t(catalog.skill(result.next_skill).display_name)})))
		&"potential":
			out.append(ColoredLine.new(_t(PLAN_NEXT_POTENTIAL)))
		&"teacher":
			out.append(ColoredLine.new(_t(PLAN_NEXT_TEACHER).format({"npc": _t(teacher)})))
	return out


static func _run_summary(training: TrainingRun, skill: SkillDefinition, teacher: String) -> String:
	var skill_name: String = _t(skill.display_name) if skill != null else ""
	var changes: PackedStringArray = []
	if skill != null:
		if training.after.level != training.before.level:
			changes.append(_t(RUN_LEVELS).format({"skill": skill_name, "from": training.before.level, "to": training.after.level}))
		elif training.after.learned != training.before.learned:
			changes.append(_t(RUN_PROGRESS).format({"skill": skill_name, "change": _signed(training.after.learned - training.before.learned)}))
	# What the steps changed: what came back while the run rested (its drift) is not the run's.
	var drift: TrainingRun.Snapshot = training.drift
	var deltas: Array = [
		[RUN_ESSENCE, training.after.essence - training.before.essence - drift.essence],
		[RUN_VITALITY, training.after.vitality - training.before.vitality - drift.vitality],
		[RUN_SPIRIT, training.after.spirit - training.before.spirit - drift.spirit],
		[RUN_INNER_FORCE, training.after.inner_force - training.before.inner_force - drift.inner_force],
		[RUN_MANA, training.after.mana - training.before.mana - drift.mana],
		[RUN_ATMAN, training.after.atman - training.before.atman - drift.atman],
		[RUN_POTENTIAL, training.after.potential - training.before.potential - drift.potential],
	]
	if training.cultivates():
		# What a run to a goal is for: the maximum it raised, or what it filled up — from where to
		# where, for the rests on the way bring some of it back too.
		deltas = []
		var had: Vector2i = training.store_in(training.before)
		var has: Vector2i = training.store_in(training.after)
		var resource: String = _t(RUN_RESOURCES[training.kind])
		if has.y != had.y:
			changes.append(_t(RUN_MAXIMUM).format({"resource": resource, "from": had.y, "to": has.y}))
		elif has.x != had.x:
			changes.append(_t(RUN_STORE).format({"resource": resource, "from": had.x, "to": has.x}))
	for delta: Array in deltas:
		if int(delta[1]) != 0:
			changes.append(_t(RUN_CHANGE).format({"what": _t(delta[0]), "change": _signed(int(delta[1]))}))
	var head: String = _t(RUN_HEADS[training.kind]).format({"npc": _t(teacher), "skill": skill_name, "count": training.steps})
	if training.rests > 0:
		head += _t(RUN_RESTS_FED if training.fed else RUN_RESTS).format({"rests": training.rests, "time": RestLines.duration(training.rest_minutes)})
	if changes.is_empty():
		return _t(RUN_SUMMARY_PLAIN).format({"head": head})
	return _t(RUN_SUMMARY).format({"head": head, "changes": _t(RUN_JOIN).join(changes)})


static func _signed(value: int) -> String:
	return ("+%d" % value) if value > 0 else str(value)


# TRANSLATORS: the start of a continuous run's summary, by kind: {npc} the teacher, {skill} the skill, {count} how many times the command was done. The changes follow after a colon.
const RUN_HEADS: Dictionary[TrainingRun.Kind, String] = {
	TrainingRun.Kind.LEARN: "你向{npc}请教「{skill}」{count} 次",
	TrainingRun.Kind.PRACTICE: "你练习{skill} {count} 次",
	TrainingRun.Kind.EXERCISE: "你打坐 {count} 次",
	TrainingRun.Kind.MEDITATE: "你冥思 {count} 次",
	TrainingRun.Kind.RESPIRATE: "你修行 {count} 次",
}
# TRANSLATORS: after a continuous run's start (RUN_HEADS) when it rested by itself on the way: {rests} how many times, {time} how long in all (一盏茶的工夫, 两个时辰 …).
const RUN_RESTS: String = "（其间歇了 {rests} 回，共{time}）"
# TRANSLATORS: the same when the player ate and drank at their own school while resting (DECISIONS「师门管茶饭」): {rests} how many times, {time} how long in all.
const RUN_RESTS_FED: String = "（其间歇了 {rests} 回，共{time}，茶饭都在师门）"
# TRANSLATORS: a continuous run's summary: {head} what was done (one of the lines above), {changes} what it changed, joined by RUN_JOIN.
const RUN_SUMMARY: String = "{head}：{changes}。"
# TRANSLATORS: a continuous run's summary when nothing it shows changed: {head} what was done.
const RUN_SUMMARY_PLAIN: String = "{head}。"
# TRANSLATORS: joins the changes of a continuous run's summary (精 -96，潜能 -12).
const RUN_JOIN: String = "，"
# TRANSLATORS: a continuous run's summary: the skill went from level {from} to {to}.
const RUN_LEVELS: String = "{skill} {from}→{to} 级"
# TRANSLATORS: a continuous run's summary: the skill's learning progress changed by {change} (+12), no level.
const RUN_PROGRESS: String = "{skill}进度 {change}"
# TRANSLATORS: a continuous run's summary: one of the player's numbers ({what}: 精, 气 …) changed by {change} (-96, +12).
const RUN_CHANGE: String = "{what} {change}"
# TRANSLATORS: a 打坐 / 冥思 / 修行 run's summary: the maximum of {resource} (内力, 法力, 灵力) went from {from} to {to}.
const RUN_MAXIMUM: String = "{resource}上限 {from}→{to}"
# TRANSLATORS: the same where the maximum stayed and the {resource} (内力, 法力, 灵力) itself was filled up, from {from} to {to}.
const RUN_STORE: String = "{resource} {from}→{to}"
# TRANSLATORS: gin (精) in a continuous run's summary.
const RUN_ESSENCE: String = "精"
# TRANSLATORS: kee (气) in a continuous run's summary.
const RUN_VITALITY: String = "气"
# TRANSLATORS: sen (神) in a continuous run's summary.
const RUN_SPIRIT: String = "神"
# TRANSLATORS: force (内力) in a continuous run's summary.
const RUN_INNER_FORCE: String = "内力"
# TRANSLATORS: mana (法力) in a continuous run's summary.
const RUN_MANA: String = "法力"
# TRANSLATORS: atman (灵力) in a continuous run's summary.
const RUN_ATMAN: String = "灵力"
# TRANSLATORS: potential left (潜能) in a continuous run's summary.
const RUN_POTENTIAL: String = "潜能"

# TRANSLATORS: what each cultivation builds: 内力 for 打坐, 法力 for 冥思, 灵力 for 修行.
const RUN_RESOURCES: Dictionary[TrainingRun.Kind, String] = {
	TrainingRun.Kind.EXERCISE: "内力", TrainingRun.Kind.MEDITATE: "法力", TrainingRun.Kind.RESPIRATE: "灵力",
}

# TRANSLATORS: continuous 请教 stopped before a learn that would spend the gin left for nothing (learn.c: gin must be above the cost): {cost} the cost, {have} the gin left.
const RUN_WASTE_ESSENCE: String = "停下：精不够了。请教一次耗精 {cost}，精须多于此数（你还有 {have}）。精要时间才回得来，窗口开着时间不走：到武学页点「歇到回满」歇一会儿再来；学了内功的，也可以在那里运功恢复精。"
# TRANSLATORS: the same stop for a run that rests by itself (it could not rest: the line after says why): {cost} the cost, {have} the gin left.
const RUN_WASTE_ESSENCE_AUTO: String = "停下：精不够了。请教一次耗精 {cost}，精须多于此数（你还有 {have}）。"
# TRANSLATORS: a continuous run that would rest by itself does not while 朱鸿雪's task runs against its time (a rest lets time pass); the player may rest by hand.
const RUN_TASK_TIME: String = "身上有限时的差事，歇着时限照走，所以没有自己歇；要歇就到武学页点「歇到回满」。"
# TRANSLATORS: on the 请教 page under a skill too tiring to raise now: 朱鸿雪's task runs against its time, so nothing rests here; the player may rest by hand on the 武学 page (cite its button as translated).
const WAY_TASK_TIME: String = "有限时的差事在身，这里不歇；要歇到武学页点「歇到回满」"
# TRANSLATORS: on the 请教 page under what 「请师父安排」 does: 朱鸿雪's task runs against its time, so the run takes no rest and goes only as far as it can without one.
const SLIP_TASK_TIME: String = "身上有限时的差事，歇不得：这一趟只练到不用歇为止。"
# TRANSLATORS: the same where the player has no water left: a rest would bring nothing back.
const SLIP_THIRSTY: String = "口干舌燥，歇不回来：这一趟只练到不用歇为止。"
# TRANSLATORS: on the 请教 page under what 「请师父安排」 does, and with what it came to: nobody feeds the player here, and the water they carry lasts for the rests up to there only.
const PLAN_WATER: String = "带的水只够练到这里：喝过水再接着来。"
# TRANSLATORS: continuous 请教 stopped before a learn that would spend gin while combat_exp is too low (learn.c: level³/10): {skill}, its {level}, the {required} combat_exp and the player's {have}.
const RUN_WASTE_EXPERIENCE: String = "停下：实战经验不足。「{skill}」{level} 级要再学，须实战经验 ≥ {required}（你 {have}）。"
# TRANSLATORS: continuous 练习 stopped: with the basic skill not above the special one practice only adds progress, and this level's is full; {basic} must reach {level}.
const RUN_PROGRESS_FULL: String = "停下：「{skill}」这一级的进度已经攒满。先把{basic}提高到 {level} 级，再练才有长进。"

# TRANSLATORS: a continuous run stopped by a fight, a fall or the teacher out of reach.
const RUN_INTERRUPTED: String = "停下：你被打断了。"
# TRANSLATORS: the player stopped a continuous run.
const RUN_CANCELLED: String = "你停了下来。"
# TRANSLATORS: 请教 settled at once (DECISIONS「快结算」) stopped at the level the player aimed at: {skill}, its {level} now, {left} the potential still unspent.
const RUN_TARGET: String = "「{skill}」到 {level} 级了，收手。还留着 {left} 点潜能。"
# TRANSLATORS: a 练习 settled at once stopped at the level aimed at, below what practice could reach.
const RUN_PRACTICE_TARGET: String = "「{skill}」到 {level} 级了，收手。"
# TRANSLATORS: a 练习 settled at once took {skill} as high as {basic}, the basic skill under it: practice gives no level past that.
const RUN_PRACTICE_REACHED: String = "「{skill}」到 {level} 级了，和{basic}一样高。再往上，得先把{basic}学上去。"
# TRANSLATORS: a 打坐 / 冥思 / 修行 run came to the maximum aimed at, below what the skill allows: {resource} (内力, 法力, 灵力), its {maximum} now.
const RUN_CULTIVATED: String = "{resource}上限到 {maximum} 了，收手。"
# TRANSLATORS: the same at the bottleneck: {resource}'s maximum grows no further until {basic} (基本内功, 基本咒文, 基本法术) is higher.
const RUN_CULTIVATED_REACHED: String = "{resource}上限到 {maximum} 了，眼下只能到这里。再往上，得先把{basic}学上去。"
# TRANSLATORS: a 打坐 / 冥思 / 修行 run that filled up what is at hand past its maximum, as far as it holds: {resource}, {have} at hand now, its {maximum}.
const RUN_FILLED: String = "{resource}蓄到 {have} 了（上限 {maximum}），收手。"
# TRANSLATORS: 请教 settled at once stopped with the potential set aside for it spent: {count} points, {left} still unspent.
const RUN_BUDGET: String = "说好的 {count} 点潜能花完了，收手。还留着 {left} 点。"
# TRANSLATORS: native (请教一页, 入门的一问): what a master says with a lesson or a run just made: {npc} the master, {line} his words.
const PLAN_SAID: String = "{npc}说道：{line}"
# TRANSLATORS: the start of the summary of a run a master arranged on his 请教 page (lessons and practice of several skills): {npc} the master.
const PLAN_HEAD: String = "照{npc}的安排练了一趟"
# TRANSLATORS: first row of a training result. Actual potential spent and balance after resting.
const PLAN_COST: String = "潜能  花了 {spent} 点 · 还剩 {left} 点"
# TRANSLATORS: a run a master arranged ended with potential left that pays for no whole level more (lessons are taken a whole level at a time).
const PLAN_BUDGET: String = "剩下的潜能不够再学一整级，先练到这里。"
# TRANSLATORS: such a run ended with all the potential spent and a lesson still to take.
const PLAN_SPENT: String = "潜能花完了，收手。"
# TRANSLATORS: after such a run, what to do next: {skill} waits on 实战经验.
const PLAN_NEXT_EXPERIENCE: String = "下一步：「{skill}」要再往上，得先攒实战经验。"
# TRANSLATORS: after such a run, what to do next: no potential is left.
const PLAN_NEXT_POTENTIAL: String = "下一步：潜能用完了，出去历练一阵再回来。"
# TRANSLATORS: after such a run, what to do next: {npc} has nothing more to teach the player now.
const PLAN_NEXT_TEACHER: String = "下一步：{npc}眼下能教的都教到头了。"
# TRANSLATORS: a continuous run stopped after {count} times (a guard; it ends on its own long before).
const RUN_LIMIT: String = "停下：已经连续 {count} 次了，歇一歇吧。"


static func _ok() -> ColoredLine:
	# TRANSLATORS: enable.c's answer when a skill is enabled or disabled; ES2 prints it in English.
	return ColoredLine.new(TranslationServer.translate("Ok."))


static func _plain(texts: Array[String]) -> Array[ColoredLine]:
	var out: Array[ColoredLine] = []
	for text: String in texts:
		out.append(ColoredLine.new(_t(text)))
	return out


static func _t(text: String) -> String:
	return TranslationServer.translate(text)
