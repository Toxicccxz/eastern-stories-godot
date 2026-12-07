class_name CombatSkeletonState
extends RefCounted

## 战斗拍数 A (DECISIONS「战斗拍数」): what a fighter's school skeleton (CombatSchoolSkeleton)
## reads of this fight — its own last move and whether it landed, whether it is 近身 (the
## `close` state: pulled apart at the start, close once a move of its lands, apart again
## once one misses), the moves it used this round (for 换招), and whether the last blow at it
## landed since it last struck a beat of its own (`struck`, for 讨's line), and whether it came
## while the fighter held a 守 move (`guarded`, for 挡's line), and whether it held its blade
## (按刀) this round or the last (`held_round`, `held_due`, for 蓄). Kept by the
## scheduler for the fight, never saved.

var close: bool = false
var attacked: bool = false
var last_action_id: StringName = &""
var last_tag: StringName = &""
var last_landed: bool = false
var round_moves: Array[StringName] = []
## 师娘彩蛋 花紫会 H1: the last blow at the fighter landed, and it has played no beat since.
var struck: bool = false
## 师娘彩蛋 番坊 T1: the last blow at the fighter came while it held a 守 move (met on the
## shield, landed or not), and it has played no beat since.
var guarded: bool = false
## 师娘彩蛋 番坊 G1 (DECISIONS「鬼笠馆的打法：蓄」): the fighter held its blade (按刀) in the round
## now running; and it held it in the round before, the hand that brings not yet spent on a
## beat of its own. A hold lasts one round: `held_due` is gone with the next new_round().
var held_round: bool = false
var held_due: bool = false


## A new round began: the moves of the last one are forgotten (the rest stays); a hold of the
## last round is due now (its hand comes at this round's start), one older is gone.
func new_round() -> void:
	round_moves.clear()
	held_due = held_round
	held_round = false


## 师娘彩蛋 番坊 G1: the fighter held its blade (按刀) as a beat of its own: no blow, its hand due
## next round.
func note_hold() -> void:
	held_round = true
	held_due = false
	struck = false
	guarded = false


## The fighter's move `action_id` (tag `tag`) struck or missed; `tracks_close` whether its
## skeleton keeps the 近身 state. Returns whether it changed its move from the last one this
## round (the 换招 fact). `own_beat` false: a riposte (the reply to a blow, not a beat the
## fighter chose) — it lands or misses as any blow, but is no link of the round's chain
## (师娘彩蛋第二批 Z1: 春风快意刀's 连 reads only the beats the fighter played).
func note_attack(action_id: StringName, tag: StringName, landed: bool, tracks_close: bool, own_beat: bool = true) -> bool:
	var changed: bool = own_beat and not round_moves.is_empty() and round_moves.back() != action_id
	attacked = true
	last_action_id = action_id
	last_tag = tag
	last_landed = landed
	if own_beat:
		round_moves.append(action_id)
		struck = false
		guarded = false
		held_due = false
	if tracks_close:
		close = landed
	return changed


## A blow at the fighter landed (or missed): it stands struck until its next beat, or the
## next blow at it misses (师娘彩蛋 花紫会 H1); `held_guard`: it held a 守 move as the blow
## came, so it stands guarded until its next beat, or the next blow at it finds no 守 (番坊 T1).
func note_struck(landed: bool, held_guard: bool = false) -> void:
	struck = landed
	guarded = held_guard


## The move of the fighter's last beat this round, &"" before its first (what a move must
## differ from to be 换招).
func last_round_move() -> StringName:
	return &"" if round_moves.is_empty() else round_moves.back()


## 师娘彩蛋第二批 Z2: the fighter played `key` (a perform, perform/<id>) as a beat of the round: a
## move of its chain like any, so the beat after it changes from it or not.
func note_move(key: StringName) -> void:
	round_moves.append(key)
	struck = false
	guarded = false
	held_due = false
