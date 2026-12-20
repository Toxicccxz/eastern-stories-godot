class_name PerformFunction
extends RefCounted

## One perform action file (perform <skill>.<id>, a martial skill's
## perform_action_file()): perform() returns 1 after its effect, or notify_fail() and 0.
var id: StringName
## Its name in the skill's help (doc/skill/<skill>), e.g. 「封」字诀.
var label: String
## The timed apply it starts (CharacterTimedApplies, named by its query_temp() flag),
## or empty for none.
var effect_id: StringName
## The busy it always leaves its performer in (counterattack.c's 1, hasten.c's 3); 0 for none
## or one that comes only sometimes (fakefault.c's on a failure). Under 战斗拍数 it counts into
## the beats the perform costs (max, DECISIONS「战斗拍数 C」); the battle panel says so.
var own_busy: int = 0
## Native (DECISIONS「点字诀」): the numbers the file reads from its skill's record (skills.json
## `perform_rules.<id>.numbers`), each required there; [] for a file whose numbers are ES2's own.
var number_keys: Array[String] = []
## 师娘彩蛋第二批 Z2 (DECISIONS「温芦雪与第八招」): it can only be the hand the performer's school
## won this round (春风快意刀's 连): under 战斗拍数 the battle greys it until that hand is what is left.
var on_earned_hand: bool = false
## 师娘彩蛋第二批 Z2: its blow strikes with the performer's first move of the kind that beats the
## move its target shows this round (CombatMoveTags.BEATS; CombatRoundModifiers.Fighter.strike_tag),
## so the counter ring reads it as 克; a move drawn as ever when the target shows none.
var counters_target: bool = false
## 师娘彩蛋第二批 B1 (DECISIONS「顾停云与回锋」): the perform whose own busy this one may be played in
## (ActionBusyState.left_by: 「回锋」 in 「玄羽乱舞」's), &"" for none: such a one is played only
## there, once (it spends the opening), and the busy does not hold it back.
var in_busy_of: StringName = &""
## 师娘彩蛋第二批 B1: played, its performer stands guard against the next blow at them — dodging and
## parrying as one not busy, with a 守 move's bonus (CombatRoundModifiers.Fighter.steady) — and
## that blow dodged or parried ends the busy they are in; landed, the busy goes on.
var ends_busy_on_guard: bool = false
## 师娘彩蛋 花紫会 H2 (DECISIONS「七娘与解缆」): played, its performer stands in a 守 until the next
## blow at them this round, and that blow wins them a hand by their school (讨) whether it lands,
## is dodged or is parried; the round's cap on won hands is unchanged, and a round that ends with
## no blow at them leaves it spent for nothing.
var earns_on_next_blow: bool = false
## 师娘彩蛋 番坊 T2 (DECISIONS「盾娘与展翼」): its blow strikes with the performer's heaviest move of
## this kind (CombatRoundModifiers.Fighter.strike_tag, strike_heaviest) and takes that kind's damage
## lean; &"" none (a move drawn as ever).
var strikes_with: StringName = &""
## 师娘彩蛋 番坊 T2: the kind its blow counts as on the counter ring and for its aim (CombatRoundModifiers.
## Fighter.ring_tag), and the kind its performer holds for the rest of the round (a 守: dodging and
## parrying with a 守's bonus, a 重 beats it); &"" none.
var counts_as: StringName = &""
## 师娘彩蛋 番坊 G2 (DECISIONS「静与待潮」): played, it is its performer's 按刀 of the round (a 蓄
## school's hold: CombatSkeletonState.held_round, its hand due next round) and a 守 until the next
## blow at them this round. That blow missed (dodged or parried), the held hand comes now instead of
## next round; landed, it waits for the next round as any hold's. No cap is raised: one hand won a
## round, as ever, and one hold a round.
var holds_till_blow: bool = false
## 师娘线修补二 甲 (DECISIONS「师娘线修补二 · 甲」): under 战斗拍数 it costs no hand of the round
## (「解缆」: the stance is taken with the move, not instead of one); its inner force and the
## performs' shared cooldown are what it costs.
var costs_no_hand: bool = false
## A start-of-round reminder reads the original file's cost even for a renamed move.
var reminder_skill: StringName
var reminder_rule: StringName
## A lesson carried over to a weapon taught by the wielder's current family.
var cross_weapon_art: StringName = &""
var answers_heavy_miss: bool = false


func miss_ready(_state: CharacterState, _catalog: ContentCatalog) -> bool:
	return false


## 师娘线修补二 乙 (DECISIONS「师娘线修补二 · 乙」): played as its performer's hold of the round
## (holds_till_blow), the percent their first blow carries — on its attack power and on its damage —
## in the round the hand that hold brings comes to them (early, or with the next round); 0 none.
func held_edge_percent(_catalog: ContentCatalog) -> int:
	return 0


## Dodge/parry while guarding, then attack/damage on one stroke if the guard succeeds.
func guard_edge_percent(_catalog: ContentCatalog) -> int:
	return 0


func perform(_context: SpecialContext) -> bool:
	return false


## What it does and costs, for its battle button's hover; "" for none.
func hint(_catalog: ContentCatalog) -> String:
	return ""


## The call_out() that ends `entry` in a fight (remove_effect()), for `context.me`,
## with the one it named as `context.target`. The entry's applies are gone already.
func remove_effect(_context: SpecialContext, _entry: CharacterTimedApplies.Entry) -> void:
	pass


## 师娘线修补二 甲 (DECISIONS「师娘线修补二 · 甲」): the percent off the damage of the move that meets
## this perform's 守势 (earns_on_next_blow) — CombatRoundModifiers.Fighter.taken_percent while it
## stands; 0: none.
func softens(_catalog: ContentCatalog) -> int:
	return 0
