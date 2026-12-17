class_name CombatDecisionRules
extends RefCounted

## 战斗决策层 1B's knobs (DECISIONS「战斗决策」), each with ES2's value when left out: a
## record without them is ES2's auto-fight.
## - player_turns: the fight's clock waits for the player's order each round (the
##   BattlePace 自动 switch lets it roll as ES2); false (ES2): every beat on the clock.
## - flow_alert_percent: stop continuous orders as 精, 气 or 神 falls to this share of its
##   maximum, as char.c's wimpy reads the three (the player decides whether to flee). 0: off.
## - npc_telegraph: an NPC's next ordinary move is drawn one beat early and its tag shown
##   (「起手」); a special it draws (perform / cast / exert) is announced one round before it
##   runs and can be interrupted. false (ES2): drawn and run on the beat.
## - stance_percent: 攻 / 守 / 游走 (CombatStance); 0 (ES2): no stances, the 加力 SpinBox.
## - stance_enforce_percent: 攻 sets enforce.c's factor to this much of its limit; 0: none.
## - guard_stance (DECISIONS「守改折中」): 守's own percents, an object of damage_percent, parry_percent,
##   enforce_percent (加力 as a share of its limit, as 攻's) and taken_percent (off the damage of
##   every blow at the player). Left out: the even trade, damage −stance_percent and parry
##   +stance_percent, no 加力, nothing off.
## - evade_stance (DECISIONS「游走改命中不减」): 游走's own percents, an object of attack_percent,
##   dodge_percent and enforce_percent. Left out: dodge +stance_percent, attack power
##   −stance_percent/2, no 加力 (「姿态整记」).
## - perform_cooldown_rounds: the player's perform waits this many rounds before the same
##   one again; 0 (ES2): none.
## 战斗决策层 4 (DECISIONS「战斗内容」):
## - npc_special_cooldown_rounds: after an NPC's special ran, a special its chat() draws
##   within this many rounds is not announced or run (the draw itself is taken as npc.c
##   does); an NPC's fight style (CombatStyle) may set its own. 0 (ES2): none.
## - recognise_after: the player reads an enemy move's tag (起手) once it has been used this
##   many times in fights the player was in (MoveRecognition); the player's own schools'
##   moves are known. 0 (ES2): every tag is known.

var player_turns: bool = false
var flow_alert_percent: int = 0
var npc_telegraph: bool = false
var stance_percent: int = 0
var stance_enforce_percent: int = 0
var guard_damage_percent: int = 0
var guard_parry_percent: int = 0
var guard_enforce_percent: int = 0
var guard_taken_percent: int = 0
var evade_attack_percent: int = 0
var evade_dodge_percent: int = 0
var evade_enforce_percent: int = 0
var perform_cooldown_rounds: int = 0
var npc_special_cooldown_rounds: int = 0
var recognise_after: int = 0


func _init(p_player_turns: bool = false, p_npc_telegraph: bool = false, p_stance_percent: int = 0, p_stance_enforce_percent: int = 0, p_perform_cooldown_rounds: int = 0, p_npc_special_cooldown_rounds: int = 0, p_recognise_after: int = 0) -> void:
	player_turns = p_player_turns
	npc_telegraph = p_npc_telegraph
	stance_percent = p_stance_percent
	stance_enforce_percent = p_stance_enforce_percent
	guard_damage_percent = -p_stance_percent
	guard_parry_percent = p_stance_percent
	@warning_ignore("integer_division")
	evade_attack_percent = -p_stance_percent / 2
	evade_dodge_percent = p_stance_percent
	perform_cooldown_rounds = p_perform_cooldown_rounds
	npc_special_cooldown_rounds = p_npc_special_cooldown_rounds
	recognise_after = p_recognise_after


static func classic() -> CombatDecisionRules:
	return CombatDecisionRules.new()


func is_valid() -> bool:
	return (flow_alert_percent >= 0 and flow_alert_percent <= 100
		and stance_percent >= 0 and stance_enforce_percent >= 0 and stance_enforce_percent <= 100 and perform_cooldown_rounds >= 0 and npc_special_cooldown_rounds >= 0 and recognise_after >= 0
		and guard_parry_percent >= 0 and guard_enforce_percent >= 0 and guard_enforce_percent <= 100 and guard_taken_percent >= 0 and guard_taken_percent <= 100
		and evade_dodge_percent >= 0 and evade_enforce_percent >= 0 and evade_enforce_percent <= 100)


func has_stances() -> bool:
	return stance_percent > 0


## The 加力 `stance` puts, as a percent of enforce.c's limit: 攻's stance_enforce_percent, 守's
## guard_enforce_percent, 游走's evade_enforce_percent.
func enforce_percent_of(stance: int) -> int:
	match stance:
		CombatStance.Value.ATTACK:
			return stance_enforce_percent
		CombatStance.Value.GUARD:
			return guard_enforce_percent
		CombatStance.Value.EVADE:
			return evade_enforce_percent
	return 0


## Whether the NPCs' fight styles (weights, cooldowns) are read: the modern decision layer
## (the telegraph draws the move they weigh).
func uses_styles() -> bool:
	return npc_telegraph


func duplicate_snapshot() -> CombatDecisionRules:
	var copy := CombatDecisionRules.new(player_turns, npc_telegraph, stance_percent, stance_enforce_percent, perform_cooldown_rounds, npc_special_cooldown_rounds, recognise_after)
	copy.flow_alert_percent = flow_alert_percent
	copy.guard_damage_percent = guard_damage_percent
	copy.guard_parry_percent = guard_parry_percent
	copy.guard_enforce_percent = guard_enforce_percent
	copy.guard_taken_percent = guard_taken_percent
	copy.evade_attack_percent = evade_attack_percent
	copy.evade_dodge_percent = evade_dodge_percent
	copy.evade_enforce_percent = evade_enforce_percent
	return copy


static func from_record(reader: ContentRecordReader) -> CombatDecisionRules:
	var rules := CombatDecisionRules.new(
		reader.boolean("player_turns", false), reader.boolean("npc_telegraph", false),
		reader.integer("stance_percent", 0), reader.integer("stance_enforce_percent", 0),
		reader.integer("perform_cooldown_rounds", 0), reader.integer("npc_special_cooldown_rounds", 0),
		reader.integer("recognise_after", 0),
	)
	rules.flow_alert_percent = reader.integer("flow_alert_percent", 0)
	if reader.is_object("guard_stance"):
		var guard: ContentRecordReader = reader.child("guard_stance")
		rules.guard_damage_percent = guard.integer("damage_percent", rules.guard_damage_percent)
		rules.guard_parry_percent = guard.integer("parry_percent", rules.guard_parry_percent)
		rules.guard_enforce_percent = guard.integer("enforce_percent", 0)
		rules.guard_taken_percent = guard.integer("taken_percent", 0)
		guard.finish()
	if reader.is_object("evade_stance"):
		var evade: ContentRecordReader = reader.child("evade_stance")
		rules.evade_attack_percent = evade.integer("attack_percent", rules.evade_attack_percent)
		rules.evade_dodge_percent = evade.integer("dodge_percent", rules.evade_dodge_percent)
		rules.evade_enforce_percent = evade.integer("enforce_percent", 0)
		evade.finish()
	if rules.flow_alert_percent < 0 or rules.flow_alert_percent > 100:
		reader.fail("flow_alert_percent", "the low-resource warning must be between 0 and 100 percent")
	elif not rules.is_valid():
		reader.fail("stance_percent", "the decision knobs must not be negative (stance_enforce_percent, the guard's and evade's enforce_percent and the guard's taken_percent up to 100)")
	return rules
