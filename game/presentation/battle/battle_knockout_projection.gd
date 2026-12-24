class_name BattleKnockoutProjection
extends RefCounted

## DECISIONS「了结 / 放过」: one who fell while the player's side was killing them, waiting
## on the player's choice. Read-only value snapshot.
var _revive_seconds: int
## Real seconds until they come to (the fight's clock at the 战斗速度), at least 1.
var revive_seconds: int:
	get: return _revive_seconds
var _quest_target: bool
## Killing them does the task 朱鸿雪 gave.
var quest_target: bool:
	get: return _quest_target
var _own_master: bool
## They are the player's own master: killing them leaves the family (弑师).
var own_master: bool:
	get: return _own_master
var _leaves: bool
## Spared, they are gone for good once the fight is over (their card's `spared.leave`).
var leaves: bool:
	get: return _leaves


func _init(p_revive_seconds: int = 0, p_quest_target: bool = false, p_own_master: bool = false, p_leaves: bool = false) -> void:
	_revive_seconds = p_revive_seconds
	_quest_target = p_quest_target
	_own_master = p_own_master
	_leaves = p_leaves
