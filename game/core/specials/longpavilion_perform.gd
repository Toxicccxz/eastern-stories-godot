class_name LongpavilionPerform
extends PerformFunction

## 春风快意刀's eighth move, 「长亭送人远」 (perform longpavilion): the game's own (师娘彩蛋第二批 Z2;
## DECISIONS「温芦雪与第八招」). daemon/skill/spring-blade.c has seven moves, each named for a
## person (×××人×), and says nothing of whose blade it was; the game's 温芦雪 is of the family it
## came from, and this is the move her family kept for its daughters.
## 春风快意刀's 连 wins a hand for changing the move, not for choosing well: the hand it wins
## often strikes into the wrong move. This one is only that hand (on_earned_hand) and strikes
## with whatever beats the move its target shows (counters_target): one ordinary blow of the
## performer's weapon at no extra damage, the ring's 克 its whole gain.
## Its number is the skill's own (skills.json `perform_rules.longpavilion.numbers`):
## - `force`: the internal power it takes (short of it the file refuses, nothing spent).
const SKILL: StringName = &"spring-blade"
const NUMBERS: StringName = &"longpavilion"
const FORCE: String = "force"


func _init() -> void:
	id = &"longpavilion"
	label = "「长亭送人远」"
	number_keys = [FORCE]
	on_earned_hand = true
	counters_target = true


func perform(context: SpecialContext) -> bool:
	var me: SpecialSide = context.me
	var target: SpecialSide = context.target_or_offensive()
	if target == null or not me.is_fighting(target.character_id):
		return context.refuse(_not_fighting_line())
	var skill: SkillDefinition = context.catalog.skill(SKILL)
	if skill == null:
		return context.refuse("你所使用的外功中没有这种功能。")
	var force: CharacterInternalResourceState = me.state.recovery.inner_force
	var cost: int = skill.perform_number(NUMBERS, FORCE)
	if force.current < cost:
		return context.refuse(_short_line())
	force.current -= cost
	context.say(_strike_line(), target.character_id, _color())
	context.do_attack(me, target)
	return true


## The lines and colour of this name of the move.
func _not_fighting_line() -> String:
	return "「长亭送人远」只能对战斗中的对手使用。"


func _short_line() -> String:
	return "你的内力不够，使不出「长亭送人远」。"


func _strike_line() -> String:
	return "$N刀锋一顿，使出「长亭送人远」，这一刀不追不赶，正送到$n身前露着的那一处！"


func _color() -> StringName:
	return ColoredLine.HIY


func hint(catalog: ContentCatalog) -> String:
	var skill: SkillDefinition = catalog.skill(SKILL)
	if skill == null:
		return ""
	# TRANSLATORS: hover of 使出「长亭送人远」: {force} the internal power it takes. 连 is 春风快意刀's way of winning a hand by changing the move; 快 / 重 / 虚 / 守 the four kinds of move.
	return TranslationServer.translate("只能当「连」来的那一手出：这一刀自动取克住对方这一招的那一种（快、重、虚、守），用 {force} 点内力").format({"force": skill.perform_number(NUMBERS, FORCE)})
