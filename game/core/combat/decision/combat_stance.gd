class_name CombatStance
extends RefCounted

## 姿态 (DECISIONS「战斗决策」): the player's standing lean for the fight, three buttons in
## place of enforce.c's SpinBox under the modern pacing. 攻 ATTACK: damage +p, dodge and
## parry −p, and 加力 to stance_enforce_percent of its limit; 守 GUARD: the decision rules' guard_stance
## (DECISIONS「守改折中」: damage −10, parry +20, 加力 to a quarter of its limit, every blow at the
## player 10% lighter; left out, the even trade parry +p, damage −p);
## 游走 EVADE: dodge +p, attack power −p/2 (the attack power counts in both of the striker's
## gates, dodge and parry, the dodge in one of the foe's: at −p 游走 lost more than it saved in an
## even fight; DECISIONS「姿态整记」). Set at once, kept until changed, never queued; 攻 at
## every session's start.

enum Value { ATTACK, GUARD, EVADE }

const STORAGE: Dictionary[int, String] = {Value.ATTACK: "attack", Value.GUARD: "guard", Value.EVADE: "evade"}
## TRANSLATORS: the three stance buttons on the battle panel.
const LABELS: Dictionary[int, String] = {Value.ATTACK: "攻", Value.GUARD: "守", Value.EVADE: "游走"}
## TRANSLATORS: what each stance does, for the button's hover.
const DESCRIPTIONS: Dictionary[int, String] = {
	Value.ATTACK: "攻：伤害高，闪躲、招架低；有内功时加力到上限的一半。",
	Value.GUARD: "守：招架高，挨打轻些，伤害略低；有内功时加力到上限的四分之一。",
	Value.EVADE: "游走：闪躲高，命中低。",
}


static func is_valid(value: int) -> bool:
	return STORAGE.has(value)


static func label(value: int) -> String:
	return TranslationServer.translate(LABELS.get(value, LABELS[Value.ATTACK]))


static func description(value: int) -> String:
	return TranslationServer.translate(DESCRIPTIONS.get(value, DESCRIPTIONS[Value.ATTACK]))


## The stance's percents on `side`, in CombatRoundModifiers' order (attack, damage, dodge, parry),
## and 守's cut off the blows taken.
static func apply(side: CombatRoundModifiers.Fighter, value: int, rules: CombatDecisionRules) -> void:
	var percent: int = rules.stance_percent
	match value:
		Value.ATTACK:
			side.add(0, percent, -percent, -percent)
		Value.GUARD:
			side.add(0, rules.guard_damage_percent, 0, rules.guard_parry_percent)
			side.taken_percent += rules.guard_taken_percent
		Value.EVADE:
			@warning_ignore("integer_division")
			side.add(-percent / 2, 0, percent, 0)
