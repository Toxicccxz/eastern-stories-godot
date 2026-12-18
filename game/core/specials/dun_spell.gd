class_name DunSpell
extends CastFunction

## daemon/class/juechen/magic-array/dun.c (奇门遁甲's 遁), in a fight only. At an enemy
## (an NPC's cast_spell() names none: offensive_target()): nothing while that one is
## busy already (正自顾不暇, to the caster alone); else 200 mana and 80 sen, and one time
## in random(spells) < 40 it fails (write(): the caster alone reads it). Otherwise one of
## five spells closes round the target and, when random(ap + dp) > dp (ap = spells³ / 10
## * sen / 100 after the cost, dp the target's combat_exp), the target is busy
## mana / 200 (after the cost; the misspelt mana_facter adds nothing) less its own
## max_mana / 100, at least 0, plus 2; else it leaps free and the caster is busy 1.
## At oneself: 80 mana and 30 sen, random(spells) < 30 fails, else the caster turns into
## one of five lights and is gone to Snow's temple (me->move("/d/snow/temple")). Deviation
## (owner, 鬼门关 A): a ghost fails at oneself, the cost spent (dun.c asks nothing of is_ghost(),
## and took a ghost to the living world, where it stayed a ghost).
const MANA_COST: int = 200
const SEN_COST: int = 80
const FAIL_BELOW: int = 40
const SELF_MANA_COST: int = 80
const SELF_SEN_COST: int = 30
const SELF_FAIL_BELOW: int = 30
## /d/snow/temple, where the caster goes.
const DESTINATION: StringName = &"es2:d/snow/temple"
const CHANT: String = "$N口中喃喃地念著咒文，忽然大喝一声“疾！”"
const SPELLS: Array[String] = [
	"只见一道黑气罩在$n身上！",
	"只见一道金光罩在$n身上！",
	"只见一团火焰罩在$n身上！",
	"只听在一声海啸，海水将$n团团围住！",
	"只见空中落下无数大木，正把$n困在中央！",
]
const VANISHINGS: Array[String] = [
	"只见$N化作一道黑气，然后消失得无影无踪！",
	"只见$N化作一道金光，然后消失得无影无踪！",
	"只见$N化作一团火焰，然后消失得无影无踪！",
	"只见$N化作一道长虹，然后消失得无影无踪！",
	"只见$N化作一团大雾，然后消失得无影无踪！",
]
const ESCAPED: String = "但是$n纵身一跃，脱离了围困。"


## 《独坐》: 留形 is an enemy-only variation. Its decoy costs one turn
## of the bind and absorbs the recoil when an opponent breaks free.
var _afterimage: bool


func _init(afterimage: bool = false) -> void:
	_afterimage = afterimage
	if afterimage:
		id = &"afterimage"
		label = "留形"
	else:
		id = &"dun"
		label = "困"
		self_label = "遁"


func cast(context: SpecialContext) -> bool:
	var me: SpecialSide = context.me
	var target: SpecialSide = context.target_or_offensive()
	if target == null:
		return context.refuse("你要对谁施展这个法术？")
	if not context.is_fighting():
		return context.refuse("这个法术只能在战斗中使用！")
	if target.character_id == me.character_id:
		if _afterimage:
			return context.refuse("留形只能对敌人施展。")
		return _vanish(context)
	if target.busy != null and target.busy.is_busy():
		return context.refuse("$n正自顾不暇，放胆进攻吧。", target.character_id)
	var mana: CharacterInternalResourceState = me.state.recovery.mana
	if mana.current < MANA_COST:
		return context.refuse("你的法力不够！")
	if me.state.spirit.current < SEN_COST:
		return context.refuse("你的精神没有办法有效集中！")
	mana.current -= MANA_COST
	me.state.spirit.apply_damage(SEN_COST)
	var spells: int = me.query_skill(&"spells")
	if context.random.call(spells) < FAIL_BELOW:
		context.write("你失败了。")
		return true
	var spell: String = SPELLS[clampi(context.random.call(SPELLS.size()), 0, SPELLS.size() - 1)]
	@warning_ignore("integer_division")
	var ap: int = (spells * spells * spells / 10) * me.state.spirit.current / 100
	var dp: int = target.state.progression.combat_experience
	context.say(CHANT, target.character_id, ColoredLine.HIW)
	context.say(spell, target.character_id, ColoredLine.HIW)
	if context.random.call(ap + dp) > dp:
		@warning_ignore("integer_division")
		var busy_time: int = maxi(mana.current / 200 - target.state.recovery.mana.maximum / 100, 0)
		context.restrain(target, busy_time + (1 if _afterimage else 2))
	else:
		context.say(ESCAPED, target.character_id)
		if _afterimage:
			context.say("$n扑向阵眼，只扑散了$N留在原地的一道影子。", target.character_id)
		else:
			me.busy.start_busy(1)
	return true


## The cast at oneself: away to Snow's temple, or 你失败了 with the cost spent.
func _vanish(context: SpecialContext) -> bool:
	var me: SpecialSide = context.me
	var mana: CharacterInternalResourceState = me.state.recovery.mana
	if mana.current < SELF_MANA_COST:
		return context.refuse("你的法力不够！")
	if me.state.spirit.current < SELF_SEN_COST:
		return context.refuse("你的精神没有办法有效集中！")
	mana.current -= SELF_MANA_COST
	me.state.spirit.apply_damage(SELF_SEN_COST)
	if me.state.ghost or context.random.call(me.query_skill(&"spells")) < SELF_FAIL_BELOW:
		context.write("你失败了。")
		return true
	var vanishing: String = VANISHINGS[clampi(context.random.call(VANISHINGS.size()), 0, VANISHINGS.size() - 1)]
	context.say(CHANT, &"", ColoredLine.HIW)
	context.say(vanishing, &"", ColoredLine.HIW)
	context.departure = DESTINATION
	return true
