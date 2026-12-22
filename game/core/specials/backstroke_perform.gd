class_name BackstrokePerform
extends PerformFunction

## 步玄七诀's 「回锋」 (perform backstroke): the game's own (师娘彩蛋第二批 B1; DECISIONS「顾停云与回锋」).
## daemon/class/scholar/mysterrier/hasten.c's 「玄羽乱舞」 circles the enemy two to seven times and
## leaves its performer busy 3, and busy (ES2) nothing can be done: the enemy's answer comes into a
## dodge and a parry cut to a third (combatd.c's `if( victim->is_busy() ) dp /= 3`). 步玄's script
## is 狂草, and a stroke of 狂草 ends by turning the brush back; the game's 顾停云 writes 楷书 and has
## that last stroke. Played only in the busy 「玄羽乱舞」 left (in_busy_of), once: its performer
## stands guard against the next blow (ends_busy_on_guard, the scheduler's part): dodged or parried,
## the busy left ends; landed, it goes on.
## 师娘线修补二 甲 (DECISIONS「师娘线修补二 · 甲」): played, it takes EASE beat of that busy for sure
## (measured, the guard alone met a blow it stopped in under a third of the plays, and
## 「玄羽乱舞」 with 「回锋」 still lost more fights than no 「玄羽乱舞」 at all); the guard may end the rest.
## DECISIONS「玄羽乱舞的忙」: with the game's busy 2 after 「玄羽乱舞」 one beat of it is left, so
## EASE 1 ends it whole. The guard still stands: meeting the next blow earns EDGE on the
## player's following ordinary attack. EDGE also strengthens the guard. At hasten.c's 3 the guard can also clear the rest.
## Its number is the skill's own (skills.json `perform_rules.backstroke.numbers`):
## - `force`: the internal power it takes (short of it the file refuses, nothing spent).
const SKILL: StringName = &"mysterrier"
const NUMBERS: StringName = &"backstroke"
const FORCE: String = "force"
const EASE: String = "ease"
const EDGE: String = "edge"


func _init() -> void:
	id = &"backstroke"
	label = "「回锋」"
	number_keys = [FORCE, EASE, EDGE]
	in_busy_of = &"hasten"
	ends_busy_on_guard = true


func guard_edge_percent(catalog: ContentCatalog) -> int:
	return catalog.skill(SKILL).perform_number(NUMBERS, EDGE)


func perform(context: SpecialContext) -> bool:
	var me: SpecialSide = context.me
	if not context.is_fighting():
		return context.refuse(_not_fighting_line())
	if not me.busy.is_busy() or me.busy.left_by != in_busy_of:
		return context.refuse(_not_now_line())
	var skill: SkillDefinition = context.catalog.skill(SKILL)
	if skill == null:
		return context.refuse("你所使用的外功中没有这种功能。")
	var force: CharacterInternalResourceState = me.state.recovery.inner_force
	var cost: int = skill.perform_number(NUMBERS, FORCE)
	if force.current < cost:
		return context.refuse(_short_line())
	force.current -= cost
	# The opening is spent (one 「回锋」 to a 「玄羽乱舞」), and so much of the busy with it.
	me.busy.ease(skill.perform_number(NUMBERS, EASE))
	context.say(_guard_line(), &"", _color())
	return true


## The lines and colour of this name of the move.
func _not_fighting_line() -> String:
	return "「回锋」只能在战斗中使用。"


func _not_now_line() -> String:
	return "「回锋」只在「玄羽乱舞」之后的那一阵忙里使得出。"


func _short_line() -> String:
	return "你的内力不够，使不出「回锋」。"


func _guard_line() -> String:
	return "$N身形一收，像一笔狂草写到了头，笔锋往回一勒——门户守住了。"


func _color() -> StringName:
	return ColoredLine.HIY


func hint(catalog: ContentCatalog) -> String:
	var skill: SkillDefinition = catalog.skill(SKILL)
	if skill == null:
		return ""
	# TRANSLATORS: {ease} beats recovered, {edge} percent bonus, {force} internal power cost.
	return TranslationServer.translate("只在「玄羽乱舞」之后的忙里使得出，不占拍。收回 {ease} 拍的忙，守到下回合末，闪避和招架各加 {edge}%。闪开或架住对方下一记普通招式，下一招的攻击和伤害各加 {edge}%，须在守住后的下回合结束前打出。用 {force} 点内力").format({"force": skill.perform_number(NUMBERS, FORCE), "ease": skill.perform_number(NUMBERS, EASE), "edge": guard_edge_percent(catalog)})
