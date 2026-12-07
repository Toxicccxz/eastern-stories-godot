class_name SpreadPerform
extends PerformFunction

## 铁盾剑法's move as 莉维娅 taught it, 「展翼」 (perform spread): the game's own (师娘彩蛋 番坊 T2;
## DECISIONS「盾娘与展翼」). 铁盾剑法 wins its hand by a blow met on the raised shield (挡), but the
## hand it wins is a 守's, and a 守 hurts little: 守得住，打不死人. This one is only that hand
## (on_earned_hand): the shield stays up and the sword comes from under it — the blow strikes with
## the performer's heaviest 重 move and takes a 重's damage lean (strikes_with), while the ring and
## its aim read it as a 守 (counts_as) and the performer holds a 守 for the rest of the round: a 重
## still beats it. No cap is raised.
## Its number is the skill's own (skills.json `perform_rules.spread.numbers`):
## - `force`: the internal power it takes (short of it the file refuses, nothing spent).
## T3's other name of the move extends this class and keeps its rules (its `_init` calls super()).
const SKILL: StringName = &"shield-sword"
const NUMBERS: StringName = &"spread"
const FORCE: String = "force"


func _init() -> void:
	id = &"spread"
	label = "「展翼」"
	number_keys = [FORCE]
	on_earned_hand = true
	strikes_with = CombatMoveTags.HEAVY
	counts_as = CombatMoveTags.GUARD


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
	return "「展翼」只能对战斗中的对手使用。"


func _short_line() -> String:
	return "你的内力不够，使不出「展翼」。"


func _strike_line() -> String:
	return "$N盾不放下，盾沿往外一展，像鹰张开了翅膀——「展翼」！剑从盾底下直出，奔$n而去！"


func _color() -> StringName:
	return ColoredLine.HIY


func hint(catalog: ContentCatalog) -> String:
	var skill: SkillDefinition = catalog.skill(SKILL)
	if skill == null:
		return ""
	# TRANSLATORS: hover of 使出「展翼」: {force} the internal power it takes. 挡 is 铁盾剑法's way of winning a hand by a blow met on the raised shield; 重 / 守 two of the four kinds of move.
	return TranslationServer.translate("只能当「挡」来的那一手出：盾不放下，剑从盾下出——这一剑照重招算伤害，你自己照守招算难被打中；克制环里它算守，重招照样克它。不多挣手。用 {force} 点内力").format({"force": skill.perform_number(NUMBERS, FORCE)})
