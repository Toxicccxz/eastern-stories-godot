class_name FocusedRoarExertFunction
extends ExertFunction

## 《孤亭剑泣》: same resistance as roar.c, but the sound reaches
## one opponent, deals no wound and never calls kill_ob().
func _init() -> void:
	id = &"focused_roar"
	number_keys = ["force", "busy"]
	fight_only = true
	aims = true


func exert(context: ExertContext) -> bool:
	if not context.is_fighting:
		context.fail_line = _t("天邪虎啸只能在战斗中使用。")
		return false
	var force: CharacterInternalResourceState = context.character.recovery.inner_force
	var cost: int = context.numbers["force"]
	if force.current < cost:
		context.fail_line = _t("你的内力不够。")
		return false
	var foe: SpecialSide = context.pick_offensive_target()
	if foe == null or not foe.living or foe.state == context.character:
		context.fail_line = _t("你要对谁施展「束啸」？")
		return false
	force.current -= cost
	context.character.vitality.apply_damage(RoarExertFunction.KEE_COST)
	context.busy.start_busy(context.numbers["busy"])
	context.vision_at(foe, "$N将啸声束成一线，直送入$n耳中。", ColoredLine.HIR)
	@warning_ignore("integer_division")
	var half: int = context.force_level / 2
	@warning_ignore("integer_division")
	var damage: int = context.force_level - foe.state.recovery.inner_force.maximum / 10
	if half + context.legacy_random(half) < foe.state.attributes.composure * RoarExertFunction.CPS_MULTIPLIER or damage <= 0:
		@warning_ignore("integer_division")
		force.current += cost / 2
		context.vision_by(foe, "$N凝神守住了这一声。")
	else:
		foe.state.spirit.apply_damage(damage)
	return true
