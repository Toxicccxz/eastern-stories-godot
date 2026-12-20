class_name UntiePerform
extends PerformFunction

## 油流麻香手's 「解缆」 (perform untie): the game's own (师娘彩蛋 花紫会 H2; DECISIONS「七娘与解缆」).
## 花紫会's 讨 (CombatSchoolSkeleton.EARN_OPPONENT_LANDED) wins a hand only from a blow that
## lands: a hand paid for in blood. 七娘, who ties every knot of 花紫会 and has kept a boat on
## 翠柳湖 for twenty years, pays for it in inner force instead: its performer stands in a 守, and
## the opponent's next move this round wins them that hand whether it lands, is parried or is
## dodged (earns_on_next_blow, the scheduler's part). It raises no cap: one hand won a round, as ever.
## 师娘线修补二 甲 (DECISIONS「师娘线修补二 · 甲」): the stance costs no hand (costs_no_hand) — it is
## taken with the round's move, not instead of one; measured, a hand paid for a hand back won
## nothing — and its button is lit only while it can win something: someone fighting its performer
## still has a hand this round, and the round's one won hand is not theirs yet (the scheduler's
## _no_blow_reason()). A stance nobody came at (the opponent held back, or was thrown off balance
## by the performer's own 重 first) is still spent for nothing.
## 「系缆」 (MoorPerform, 包 H3) is the same move by its other name: a child of this one that
## calls super() in its _init and reads these numbers.
## Owner 2026-12-18「轻四成」: measured, the free stance was still worth nothing (讨 wins that hand
## already whenever the blow lands, and the blow landed whole), so the move that meets the stance
## does `soften` percent less: 七娘's 「推过来那一下，你借着它走」.
## Its numbers are the skill's own (skills.json `perform_rules.untie.numbers`):
## - `force`: the internal power it takes (short of it the file refuses, nothing spent);
## - `soften`: the percent off the damage of the move that meets the stance (softens()).
const SKILL: StringName = &"spicyclaw"
const NUMBERS: StringName = &"untie"
const FORCE: String = "force"
const SOFTEN: String = "soften"


func _init() -> void:
	reminder_skill = SKILL
	reminder_rule = NUMBERS
	id = &"untie"
	label = "「解缆」"
	number_keys = [FORCE, SOFTEN]
	earns_on_next_blow = true
	costs_no_hand = true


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


func softens(catalog: ContentCatalog) -> int:
	var skill: SkillDefinition = catalog.skill(SKILL)
	return 0 if skill == null else skill.perform_number(NUMBERS, SOFTEN)


func hint(catalog: ContentCatalog) -> String:
	var skill: SkillDefinition = catalog.skill(SKILL)
	if skill == null:
		return ""
	# TRANSLATORS: hover of 使出「解缆」 (a 花紫会 move): {force} the internal power it takes, {soften} the percent less damage the opponent's next move does. 讨 is 花紫会's way of winning an extra move (拍): from a blow that lands on you. 「解缆」 costs no move itself.
	return TranslationServer.translate("摆一个守势，不占拍：这一回合对方下一招伤你轻 {soften}%，打中、架住、闪开都算，你都讨回一拍（每回合最多多一拍）。对面这一回合还出得了手才摆得出；摆了之后自己把对方打得失衡，就等不到那一招。用 {force} 点内力").format({"force": skill.perform_number(NUMBERS, FORCE), "soften": skill.perform_number(NUMBERS, SOFTEN)})
