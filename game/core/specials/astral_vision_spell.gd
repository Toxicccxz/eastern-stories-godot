class_name AstralVisionSpell
extends CastFunction

## daemon/class/taoist/necromancy/astral_vision.c (茅山道术's 阴阳眼), in a fight or out of
## one, on the caster whoever is named: refused while query_temp("apply/astral_vision")
## is set (except for a learned early release, DECISIONS「莫回头」). Otherwise 30 mana
## off and 5 sen of damage, its line, apply/astral_vision for
## query_skill("spells") seconds (the call_out(): CharacterTimedApplies) and, in a fight,
## the caster busy 3. remove_effect() tells the caster alone. std/char.c visible() lets
## whoever has it see ghosts (CharacterState.sees_ghosts()).
## Native (茅山《莫回头》): a caster taught 收眼诀 can end the running spell instead.
const MANA_COST: int = 30
const SEN_COST: int = 5
const BUSY: int = 3
const LABEL: String = "阴阳眼"


func _init() -> void:
	id = &"astral_vision"
	number_keys = ["refund_cap", "seconds_per_sen"]
	self_label = LABEL
	self_anywhere = true
	effect_id = CharacterState.ASTRAL_VISION
	fight_busy = BUSY


## Closing the eye (收眼诀) leaves none.
func busy_left(state: CharacterState, catalog: ContentCatalog) -> int:
	return 0 if closing_refund(state, catalog) > 0 else fight_busy


func cast(context: SpecialContext) -> bool:
	var me: SpecialSide = context.me
	if me.state.timed_applies.value(CharacterState.ASTRAL_VISION) > 0:
		var refund: int = closing_refund(me.state, context.catalog)
		if refund > 0 and me.state.timed_applies.stop(effect_id):
			me.state.spirit.heal(refund)
			context.write("你默运收眼诀，眼前的阴影渐渐散去。")
			return true
		return context.refuse("你已经施展过阴阳眼的法术了。")
	var mana: CharacterInternalResourceState = me.state.recovery.mana
	if mana.current < MANA_COST:
		return context.refuse("你的法力不够。")
	var skill: int = me.query_skill(&"spells")
	mana.current -= MANA_COST
	me.state.spirit.apply_damage(SEN_COST)
	context.say("$N微一凝神，闭著眼睛念了几句咒语，施展「阴阳眼」法术。", &"", ColoredLine.HIB)
	# call_out(..., 0) still runs once the cast is over: at least a millisecond.
	me.state.timed_applies.start(effect_id, {CharacterState.ASTRAL_VISION: 1}, maxi(skill * 1000, 1))
	if context.is_fighting():
		me.busy.start_busy(BUSY)
	return true


## A positive result also identifies a learned, active release. Read the saved
## timer rather than the current spells level (which can change after opening).
static func closing_refund(state: CharacterState, catalog: ContentCatalog) -> int:
	if state == null or catalog == null or not state.timed_applies.has(CharacterState.ASTRAL_VISION):
		return 0
	var school: SkillDefinition = catalog.skill(state.skills.mapped_skill(CastService.SPELLS))
	var mark: String = school.cast_end_marks.get(&"astral_vision", "") if school != null else ""
	if mark.is_empty() or int(state.marks.get(mark, 0)) == 0:
		return 0
	var numbers: Dictionary = school.cast_numbers[&"astral_vision"]
	var cap: int = clampi(numbers["refund_cap"], 1, floori(SEN_COST * 0.5))
	for entry: CharacterTimedApplies.Entry in state.timed_applies.entries():
		if entry.effect_id == CharacterState.ASTRAL_VISION:
			return mini(cap, ceili(float(entry.remaining_ms) / (1000 * maxi(1, numbers["seconds_per_sen"]))))
	return 0


func self_sen_cost(state: CharacterState) -> int:
	var running: bool = state.timed_applies.value(CharacterState.ASTRAL_VISION) > 0
	return 0 if running or state.recovery.mana.current < MANA_COST else SEN_COST


func remove_effect(context: SpecialContext, _entry: CharacterTimedApplies.Entry) -> void:
	context.write("你的阴阳眼法术失效了。")
