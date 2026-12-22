class_name RetractPerform
extends GatherSnowPerform

## 《第四鞭》护法所学的一半。The two endings keep their own story marks.
func _init() -> void:
	super()
	id = &"retract"
	label = "「收劲」"
	cross_weapon_art = SKILL
	answers_heavy_miss = true
	costs_no_hand = true
	number_keys = [FORCE, "soften"]


func miss_ready(state: CharacterState, catalog: ContentCatalog) -> bool:
	return state.recovery.inner_force.current >= catalog.skill(SKILL).perform_number(id, FORCE)


func perform(context: SpecialContext) -> bool:
	if not context.missed_heavy or not context.is_fighting():
		return context.refuse("本门兵器或寒雪鞭法的重招落空后才能收劲。")
	if not miss_ready(context.me.state, context.catalog):
		return context.refuse("你的内力不够。")
	context.me.state.recovery.inner_force.current -= context.catalog.skill(SKILL).perform_number(id, FORCE)
	context.write("你顺着落空的劲道一收，护住了半边门户。")
	return true


func softens(catalog: ContentCatalog) -> int:
	return clampi(catalog.skill(SKILL).perform_number(id, "soften"), 0, 100)


func hint(catalog: ContentCatalog) -> String:
	return TranslationServer.translate("本门兵器或寒雪鞭法的重招被闪开或架住时，耗 {force} 点内力，使这次露空的闪避、招架损失减少 {percent}%。不占拍。").format({
		"force": catalog.skill(SKILL).perform_number(id, FORCE), "percent": softens(catalog),
	})
