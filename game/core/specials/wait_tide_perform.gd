class_name WaitTidePerform
extends PerformFunction

## 鬼笠刀法's 「待潮」 (perform wait_tide): the game's own (师娘彩蛋 番坊 G2; DECISIONS「静与待潮」).
## 鬼笠馆's 蓄 (CombatSchoolSkeleton.EARN_HELD_BEAT) holds a hand back one round for one more the
## next: the hand held is given to the opponent for nothing. 静, who has honed 鬼笠馆's blades for
## twenty years and holds that a blade is one that can go back into its sheath, holds it as a 守:
## played, it is its performer's 按刀 of the round and a 守 until the next blow at them this round
## (holds_till_blow, the scheduler's part). That blow missed, the held hand comes at once, this
## round; landed, it comes next round as any hold's. It raises no cap: one hand won a round, one
## hold a round, as ever.
## 「待月」 (包 G3) is the same move by its other name: a child of this one that calls super() in its
## _init, reads these numbers and overrides only its lines and colour.
## 师娘线修补二 乙 (DECISIONS「师娘线修补二 · 乙」): the hand it holds comes with an edge — the first
## blow its performer strikes in the round that hand comes to them (early, or with the next round)
## is surer and heavier (`edge` percent on attack power and on damage); and it no longer waits the
## performs' shared rounds (`cooldown` 0): it stands in for the round's 按刀, once a round as that.
## Its numbers are the skill's own (skills.json `perform_rules.wait_tide.numbers`):
## - `force`: the internal power it takes (short of it the file refuses, nothing spent).
## - `edge`: the percent on that first blow's attack power and damage.
## - `cooldown`: the rounds it waits before it can be played again.
const SKILL: StringName = &"ghost-hat-sword"
const NUMBERS: StringName = &"wait_tide"
const FORCE: String = "force"
const EDGE: String = "edge"
const COOLDOWN: String = "cooldown"


func _init() -> void:
	id = &"wait_tide"
	label = "「待潮」"
	number_keys = [FORCE, EDGE, COOLDOWN]
	holds_till_blow = true


func held_edge_percent(catalog: ContentCatalog) -> int:
	var skill: SkillDefinition = catalog.skill(SKILL)
	return 0 if skill == null else skill.perform_number(NUMBERS, EDGE)


func cooldown_rounds(catalog: ContentCatalog) -> int:
	var skill: SkillDefinition = catalog.skill(SKILL)
	return -1 if skill == null else skill.perform_number(NUMBERS, COOLDOWN)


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
	return "「待潮」只能在战斗中使用。"


func _short_line() -> String:
	return "你的内力不够，使不出「待潮」。"


func _guard_line() -> String:
	return "$N刀不出鞘，拇指按住鞘口，身子往下一沉，像泊在港里的船等潮——就等对面那一下过来。"


func _color() -> StringName:
	return ColoredLine.HIC


func hint(catalog: ContentCatalog) -> String:
	var skill: SkillDefinition = catalog.skill(SKILL)
	if skill == null:
		return ""
	# TRANSLATORS: hover of 使出「待潮」 (a 鬼笠馆 move): {force} the internal power it takes, {edge} the percent its first blow gains. 按刀 is 鬼笠馆's way of winning an extra move (拍): hold one move back this round, get one more next round.
	return TranslationServer.translate("当「按刀」出，按着的时候也在守：对方下一招打空了，蓄来的那一拍这一回合就到；打中了，照旧等下一回合。那一拍到手的回合，头一刀的攻击和伤害各加 {edge}%（每回合最多多一拍，一回合只按一次）。用 {force} 点内力").format({
		"force": skill.perform_number(NUMBERS, FORCE), "edge": skill.perform_number(NUMBERS, EDGE)})
