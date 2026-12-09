class_name CombatForecastFighter
extends RefCounted

## 战前预判 (DECISIONS「预判照实打」): how one side of the fight spends a round, for
## CombatForecast — what the attack input (CombatAttackInput) does not carry. Left as made it is
## ES2's one move a round drawn at random from the selectable moves, under the input's own 加力.

## The beats it starts a round with (CombatBeatRules.round_beats for the player, an NPC's own
## `beats`); 1: ES2's one move a round.
var beats: int = 1
## How its school wins a beat (CombatSchoolSkeleton.earn), &"" for none.
var earn: StringName = &""
## Whether it picks its moves (the player's orders under player_turns): the move with the most
## damage per beat, 守 left out; false: drawn by `tag_weights`.
var orders: bool = false
## Weight per move tag of the draw (CombatStyle.weights_at; 平 under &""), 1 when left out.
var tag_weights: Dictionary[StringName, int] = {}
## The 加力 it will fight with when not the input's own (the player's stance puts it as the fight
## opens, DECISIONS「姿态整记」); -1: the input's.
var force_factor: int = -1
## Its 内力 now, for the force hook's share (0: no force hook is read).
var current_force: int = 0


static func plain() -> CombatForecastFighter:
	return CombatForecastFighter.new()


func weight_of(tag: StringName) -> int:
	return tag_weights.get(tag, 1)
