class_name UntiePerform
extends PerformFunction

## 油流麻香手's 「解缆」 (perform untie): the game's own (师娘彩蛋 花紫会 H2; DECISIONS「七娘与解缆」).
## 花紫会's 讨 (CombatSchoolSkeleton.EARN_OPPONENT_LANDED) wins a hand only from a blow that
## lands: a hand paid for in blood. 七娘, who ties every knot of 花紫会 and has kept a boat on
## 翠柳湖 for twenty years, pays for it in inner force instead: its performer stands in a 守 —
## one hand of theirs — and the opponent's next move this round wins them that hand whether it
## lands, is parried or is dodged (earns_on_next_blow, the scheduler's part). It raises no cap:
## one hand won a round, as ever; an opponent with no hand left this round never comes, and the
## 守 is spent for nothing (reading that is the move's own difficulty).
## 「系缆」 (MoorPerform, 包 H3) is the same move by its other name: a child of this one that
## calls super() in its _init and reads these numbers.
## Its number is the skill's own (skills.json `perform_rules.untie.numbers`):
## - `force`: the internal power it takes (short of it the file refuses, nothing spent).
const SKILL: StringName = &"spicyclaw"
const NUMBERS: StringName = &"untie"
const FORCE: String = "force"


func _init() -> void:
	id = &"untie"
	label = "「解缆」"
	number_keys = [FORCE]
	earns_on_next_blow = true


func perform(context: SpecialContext) -> bool:
	var me: SpecialSide = context.me
	if not context.is_fighting():
		return context.refuse(_not_fighting_line())
	var skill: SkillDefinition = context.catalog.skill(SKILL)
	if skill == null:
		return context.refuse("你所使用的外功中没有这种功能。")
	var force: CharacterInternalResourceState = me.state.recovery.inner_force
	var cost: int = skill.perform_number(NUMBERS, FORCE)
	if force.current < cost:
		return context.refuse(_short_line())
	force.current -= cost
	context.say(_guard_line(), &"", _color())
	return true


## The lines and colour of this name of the move.
func _not_fighting_line() -> String:
	return "「解缆」只能在战斗中使用。"


func _short_line() -> String:
	return "你的内力不够，使不出「解缆」。"


func _guard_line() -> String:
	return "$N两手一松，身子往后一让，像船头解开了缆，由着水把船推开半尺——就等对面那一下过来。"


func _color() -> StringName:
	return ColoredLine.HIY


func hint(catalog: ContentCatalog) -> String:
	var skill: SkillDefinition = catalog.skill(SKILL)
	if skill == null:
		return ""
	# TRANSLATORS: hover of 使出「解缆」 (a 花紫会 move): {force} the internal power it takes. 讨 is 花紫会's way of winning an extra move (手): from a blow that lands on you.
	return TranslationServer.translate("摆一个守势：这一回合对方下一招，打中、架住、闪开都算，你都讨回一手（每回合最多多一手）；对方这一回合没手了，就白摆。用 {force} 点内力").format({"force": skill.perform_number(NUMBERS, FORCE)})
