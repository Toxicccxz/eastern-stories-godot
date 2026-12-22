class_name RestCloudPerform
extends PerformFunction

## 玄照的「息云」与「留云」（一炷香）。流云杖法的寻常一击，收杖时才回气。
## Both names share perform_rules.rest_cloud.numbers. feature/damage.c receive_heal
## restores current kee up to eff_kee. Cure part of the wound first, within the same budget.
const SKILL: StringName = &"cloudstaff"
const NUMBERS: StringName = &"rest_cloud"
const FORCE: String = "force"
const KEE: String = "kee"
const CURE: String = "cure"


func _init() -> void:
	reminder_skill = SKILL
	reminder_rule = NUMBERS
	id = NUMBERS
	label = "「息云」"
	number_keys = [FORCE, KEE, CURE]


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
	# A riposte can end the fight or knock the wielder out before the staff comes back.
	if attack == null or not attack.is_complete() or not me.is_fighting(target.character_id) or me.state.life_threshold() != CharacterState.LifeThreshold.ACTIVE:
		return true
	var kee: CharacterResourceState = me.state.vitality
	if attack.forward != null and kee.current < kee.maximum:
		var blow: CombatOrdinaryAttackResult = attack.forward.ordinary_attack_result
		if blow != null and blow.has_base_result and blow.base_result.outcome in [CombatAttackResult.Outcome.DODGE, CombatAttackResult.Outcome.PARRY]:
			var recovery: int = skill.perform_number(NUMBERS, KEE)
			kee.cure(mini(recovery, skill.perform_number(NUMBERS, CURE)))
			kee.heal(recovery)
			context.say(_breath_line(), target.character_id, _color())
	return true


func _not_fighting_line() -> String:
	return "「息云」只能对战斗中的对手使用。"


func _short_line() -> String:
	return "你的内力不够，使不出「息云」。"


func _strike_line() -> String:
	return "$N使一招「息云」，杖头贴地掠过，挑向$n的手腕。"


func _breath_line() -> String:
	return "$N顺势收杖，杖尾轻轻一点地，气息便匀了。"


func _color() -> StringName:
	return ColoredLine.CYN


func hint(catalog: ContentCatalog) -> String:
	var skill: SkillDefinition = catalog.skill(SKILL)
	if skill == null:
		return ""
	# TRANSLATORS: {force} is the cost of one blow, {kee} the most vitality it can restore.
	return TranslationServer.translate("耗 {force} 点内力出一杖。对方闪开或架住时，收杖回气，最多回 {kee} 点气，其中最多 {cure} 点可补回受伤损失的气上限。").format({
		"force": skill.perform_number(NUMBERS, FORCE), "kee": skill.perform_number(NUMBERS, KEE), "cure": skill.perform_number(NUMBERS, CURE),
	})
