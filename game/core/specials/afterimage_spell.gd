class_name AfterimageSpell
extends CastFunction

## 《独坐》. The image belongs to the caster. Count opposing beats in the scheduler.
const SKILL: StringName = &"magic-array"


func _init() -> void:
	id = &"afterimage"
	label = "留形"
	number_keys = ["mana", "sen", "beats"]


func cast(context: SpecialContext) -> bool:
	var target: SpecialSide = context.target_or_offensive()
	if target == null:
		return context.refuse("你要对谁施展这个法术？")
	if not context.is_fighting():
		return context.refuse("这个法术只能在战斗中使用！")
	if target.character_id == context.me.character_id:
		return context.refuse("留形只能对敌人施展。")
	var costs: Dictionary = context.catalog.skill(SKILL).cast_numbers[id]
	var caster: CharacterState = context.me.state
	if caster.recovery.mana.current < costs["mana"]:
		return context.refuse("你的法力不够！")
	if caster.spirit.current < costs["sen"]:
		return context.refuse("你的精神没有办法有效集中！")
	caster.recovery.mana.current -= costs["mana"]
	caster.spirit.apply_damage(costs["sen"])
	context.shadow_beats = costs["beats"]
	context.say("$N脚下一错，阵眼里只留了一道影子。", target.character_id, ColoredLine.HIW)
	return true
