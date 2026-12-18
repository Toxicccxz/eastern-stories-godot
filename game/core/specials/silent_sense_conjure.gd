class_name SilentSenseConjure
extends ConjureFunction

## Native continuation of doc/skill/essencemagic's eighth sense (DECISIONS「俗名」).
const ATMAN_COST: int = 50
const ROUNDS: int = 2


func _init() -> void:
	id = &"silent_sense"
	label = "寂识·止念"
	combat_only = true


func conjure(context: SpecialContext) -> bool:
	var me: SpecialSide = context.me
	if not context.is_fighting() or (context.target != null and context.target != me):
		return context.refuse("止念只能在战斗中对自己施展。")
	if me.relationship.restraint_guard_rounds > 0:
		return context.refuse("钟声未歇，不必再起一念。")
	if me.state.recovery.atman.current < ATMAN_COST:
		return context.refuse("你的灵力不够！")
	me.state.recovery.atman.current -= ATMAN_COST
	me.relationship.restraint_guard_rounds = ROUNDS
	context.say("$N垂下手，仿佛听见远处一声钟响。", &"", ColoredLine.HIY)
	return true
