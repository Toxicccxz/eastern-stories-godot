class_name SilentSenseConjure
extends ConjureFunction

## Native continuation of doc/skill/essencemagic's eighth sense (DECISIONS「俗名」), an answer to
## being held since 师娘线修补二 甲 (DECISIONS「师娘线修补二 · 甲」): conjured only in a busy an enemy
## put its conjurer in (a 重 that landed: 失衡; 封; 困 — ActionBusyState.BY_FOE), once a fight.
## So many beats of that busy are gone (`beats`; a shorter one altogether) for so much 灵力
## (`atman`), both in 八识神通's record (`conjure_rules.silent_sense.numbers`); under 战斗拍数 it
## costs no hand, and the fight waits on the hold for it. A busy of the conjurer's own doing it
## does not touch.
const SKILL: StringName = &"essencemagic"
const ATMAN: String = "atman"
const BEATS: String = "beats"


func _init() -> void:
	id = &"silent_sense"
	label = "寂识·止念"
	combat_only = true
	in_busy_of = ActionBusyState.BY_FOE
	number_keys = [ATMAN, BEATS]


func refusal(state: CharacterState, relationship: CombatRelationshipState, catalog: ContentCatalog) -> String:
	if relationship != null and relationship.restraint_answered:
		# TRANSLATORS: 寂识·止念's battle button greyed: it can be used once per fight and was used already.
		return "这一场已起过一念"
	if state.recovery.atman.current < _number(catalog, ATMAN):
		# TRANSLATORS: 寂识·止念's battle button greyed: not enough 灵力 (the resource 神通 spend).
		return "灵力不够"
	return ""


func conjure(context: SpecialContext) -> bool:
	var me: SpecialSide = context.me
	if not context.is_fighting() or (context.target != null and context.target != me):
		return context.refuse("止念只能在战斗中对自己施展。")
	if me.relationship.restraint_answered:
		return context.refuse("这一场你已起过一念，钟声不再来了。")
	if not me.busy.is_busy() or me.busy.left_by != in_busy_of:
		return context.refuse("没有人制住你，不必起念。")
	var cost: int = _number(context.catalog, ATMAN)
	if me.state.recovery.atman.current < cost:
		return context.refuse("你的灵力不够！")
	me.state.recovery.atman.current -= cost
	me.relationship.restraint_answered = true
	me.busy.ease(_number(context.catalog, BEATS))
	if me.busy.is_busy():
		context.say("$N垂下手，仿佛听见远处一声钟响，心头一静——身上的牵制松了大半。", &"", ColoredLine.HIY)
	else:
		context.say("$N垂下手，仿佛听见远处一声钟响，心头一静——身上的牵制脱开了。", &"", ColoredLine.HIY)
	return true


func hint(catalog: ContentCatalog) -> String:
	# TRANSLATORS: hover of 寂识·止念 (a 神通 of 日陀罗寺): {cost} 灵力; {beats} beats (拍) of a busy an enemy caused are removed (a shorter busy ends at once); usable once per fight, only while held.
	return TranslationServer.translate("被人制住时才用得上（重招震得失衡、被封、被困）：耗 {cost} 灵力，那一阵忙少 {beats} 拍，不满 {beats} 拍的当场解开；不占拍，每场一次，解不了自己招式带来的忙").format({"cost": _number(catalog, ATMAN), "beats": _number(catalog, BEATS)})


func _number(catalog: ContentCatalog, key: String) -> int:
	var skill: SkillDefinition = null if catalog == null else catalog.skill(SKILL)
	return 0 if skill == null else skill.conjure_number(id, key)
