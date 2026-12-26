class_name LearnLines
extends RefCounted

## What cmds/std/learn.c (with std/char/master.c prevent_learn() and
## feature/skill.c improve_skill()) prints to the student for one LearnResult.
## `context` is the request's (NpcTeacher.context()).

# TRANSLATORS: learn.c: {npc} is the teacher, {skill} the skill asked about.
const ASKED: String = "你向{npc}请教有关「{skill}」的疑问。"
# TRANSLATORS: learn.c: the skill's own rule refuses and says nothing of its own.
const CANNOT_LEARN: String = "依你目前的能力，没有办法学习这种技能。"


## In the shown language; `teacher` and `respect` are as authored.
static func lines(result: LearnResult, teacher: String, skill: SkillDefinition, student: CharacterState, context: TeachingContext, respect: String) -> Array[String]:
	return ColoredLine.texts(colored(result, teacher, skill, student, context, respect))


## The lines with the colours ES2 prints them in (improve_skill()'s is HIC).
static func colored(result: LearnResult, teacher: String, skill: SkillDefinition, student: CharacterState, context: TeachingContext, respect: String) -> Array[ColoredLine]:
	var out: Array[ColoredLine] = []
	for line: String in _plain_lines(result, teacher, skill, student, context, respect):
		out.append(ColoredLine.new(line))
	if result.failure_reason == LearnResult.FailureReason.NONE:
		out.append_array(TrainingLines.improved(result.skill_improvement, result.authored_effect, skill))
	return out


static func _plain_lines(result: LearnResult, teacher: String, skill: SkillDefinition, student: CharacterState, context: TeachingContext, respect: String) -> Array[String]:
	var policy: NpcRecognitionPolicy = context.recognition_policy as NpcRecognitionPolicy
	var out: Array[String] = []
	var npc: String = _t(teacher)
	var asked: Dictionary = {"npc": npc, "skill": _t(skill.display_name)}
	match result.failure_reason:
		LearnResult.FailureReason.NONE:
			pass
		LearnResult.FailureReason.STUDENT_FIGHTING:
			return [_t("临阵磨枪？来不及啦。")]
		LearnResult.FailureReason.TEACHER_UNAVAILABLE, LearnResult.FailureReason.TEACHER_NOT_CHARACTER:
			return [_t("你要向谁求教？")]
		LearnResult.FailureReason.TEACHER_ASLEEP:
			return [_t("嗯....你得先把%s弄醒再说。") % npc]
		LearnResult.FailureReason.RECOGNITION_POLICY_ABSENT, LearnResult.FailureReason.RECOGNITION_REJECTED:
			var rule: NpcTeaching.RecognizeRule = null if policy == null else policy.matched_rule
			if rule != null:
				for line: NpcLine in rule.lines:
					out.append(line.sentence(teacher, respect))
			if rule != null and not rule.fail.is_empty():
				out.append(_t(rule.fail))
			elif policy != null and policy.reject_index >= 0 and policy.reject_index < NpcRecognitionPolicy.REJECT_LINES.size():
				out.append(_t(NpcRecognitionPolicy.REJECT_LINES[policy.reject_index]) % npc)
			return out
		LearnResult.FailureReason.TEACHER_SKILL_ZERO:
			return [_t("这项技能你恐怕必须找别人学了。")]
		LearnResult.FailureReason.TEACHER_PREVENTED:
			if student.apprenticeship.betrayer_count != 0 and result.student_raw_before >= context.teacher_raw_level - student.apprenticeship.betrayer_count * 20:
				out.append(_t("%s神色间似乎对你不是十分信任，也许是想起你从前背叛师门的事情 ...。") % npc)
				out.append(_t("%s说道：嗯 .... 师父能教你的都教了，其他的你自己练吧。") % npc)
			else:
				# command("hmm") and command("pat") print nothing (data/emoted.o is not in the mudlib).
				out.append(_t("%s说道：虽然你是我门下的弟子，可是并非我的嫡传弟子 ....") % npc)
				out.append(_t("%s说道：我只能教你这些粗浅的本门功夫，其他的还是去找你师父学吧。") % npc)
			out.append(_t("%s不愿意教你这项技能。") % npc)
			return out
		LearnResult.FailureReason.STUDENT_SKILL_NOT_BELOW_TEACHER:
			return [_t("这项技能你的程度已经不输你师父了。")]
		LearnResult.FailureReason.SKILL_LEARN_REJECTED:
			# valid_learn()'s own notify_fail() replaces learn.c's (the last call wins).
			var refusal: String = skill.valid_learn_line(result.skill_learn_policy_result)
			return [_t(refusal if not refusal.is_empty() else CANNOT_LEARN)]
		LearnResult.FailureReason.ARMOR_TYPE_MISSING:
			# 番坊 D: the skill's own `learn.armor_refusal`, said by the master.
			return [_t("%s说道：%s") % [npc, _t(skill.learn_armor_refusal)]]
		LearnResult.FailureReason.FORBIDDEN_MARK:
			return [_t("%s说道：%s") % [npc, _t(skill.learn_forbidden_refusal)]]
		LearnResult.FailureReason.POTENTIAL_EXHAUSTED:
			return [_t("你的潜能已经发挥到极限了，没有办法再成长了。")]
		LearnResult.FailureReason.TEACHING_TEMPORARILY_DISABLED:
			return [_t(ASKED).format(asked), _t("但是%s现在并不准备回答你的问题。") % npc]
		LearnResult.FailureReason.TEACHER_TOO_TIRED:
			return [_t(ASKED).format(asked), _t("但是%s显然太累了，没有办法教你什麽。") % npc]
		_:
			# A rule the game cannot evaluate yet, or a broken state: no ES2 line.
			return [_t("你向%s请教，但这次请教无法进行。") % npc]
	out.append(_t(ASKED).format(asked))
	match result.completion:
		LearnResult.Completion.NO_PROGRESS_COMBAT_EXPERIENCE:
			out.append(_t("也许是缺乏实战经验，你对%s的回答总是无法领会。") % npc)
		LearnResult.Completion.NO_PROGRESS_INSUFFICIENT_ESSENCE:
			out.append(_t("你今天太累了，结果什麽也没有学到。"))
		LearnResult.Completion.PROGRESSED, LearnResult.Completion.LEVEL_INCREASED:
			out.append(_t("你听了%s的指导，似乎有些心得。") % npc)
	# improve_skill()'s and skill_improved()'s lines follow (colored()).
	return out


static func _t(text: String) -> String:
	return TranslationServer.translate(text)
