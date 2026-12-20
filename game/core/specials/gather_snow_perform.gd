class_name GatherSnowPerform
extends PerformFunction

## 晚月庄《第四鞭》. 瑷伦's two names for the same recovery share one ordinary
## snowwhip attack. Its return can open the opponent without winning a beat.
const SKILL: StringName = &"snowwhip"
const NUMBERS: StringName = &"gather_snow"
const FORCE: String = "force"
const OPEN_PERCENT: String = "open_percent"


func _init() -> void:
	reminder_skill = SKILL
	reminder_rule = NUMBERS
	id = NUMBERS
	label = "「收雪」"
	number_keys = [FORCE, OPEN_PERCENT]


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
	var attack: SpecialAttack = context.do_attack(me, target)
	# A riposte can end the spar or knock out the wielder before the whip comes back.
	if attack == null or not attack.is_complete() or attack.forward == null:
		return true
	if not attack.struck():
		return true
	var blow: CombatOrdinaryAttackResult = attack.forward.ordinary_attack_result
	if blow.base_result.outcome == CombatAttackResult.Outcome.HIT:
		force.current += cost
		return true
	if not me.is_fighting(target.character_id) or me.state.life_threshold() != CharacterState.LifeThreshold.ACTIVE:
		return true
	if blow.base_result.outcome in [CombatAttackResult.Outcome.DODGE, CombatAttackResult.Outcome.PARRY]:
		context.private_opening = true
		context.opened[target.character_id] = skill.perform_number(NUMBERS, OPEN_PERCENT)
		context.say(_open_line(), target.character_id, _color())
	return true


func _not_fighting_line() -> String:
	return "「收雪」只能对战斗中的对手使用。"


func _short_line() -> String:
	return "你的内力不够，使不出「收雪」。"


func _strike_line() -> String:
	return "$N使一招「收雪」，腕底留了半分劲，鞭梢斜斜扫向$n。"


func _open_line() -> String:
	return "$N一收腕，鞭梢贴地折回。$n脚下让了半步，门户一空。"


func _color() -> StringName:
	return ColoredLine.CYN


func hint(catalog: ContentCatalog) -> String:
	var skill: SkillDefinition = catalog.skill(SKILL)
	if skill == null:
		return ""
	# TRANSLATORS: {force} is the cost of one blow, {percent} the reduction on the next defense.
	return TranslationServer.translate("耗 {force} 点内力出一鞭，命中则返还。对方若闪开或架住，收鞭的回劲使其露出破绽，只在你下次打向此人时，其闪避和招架降低 {percent}%。").format({
		"force": skill.perform_number(NUMBERS, FORCE), "percent": skill.perform_number(NUMBERS, OPEN_PERCENT),
	})
