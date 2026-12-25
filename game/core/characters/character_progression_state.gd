class_name CharacterProgressionState
extends RefCounted

## Minimal persistent progression fields required by cmds/std/selflearn.c.
## Legacy mappings: combat_experience -> combat_exp,
## potential_spent -> learned_points.
var combat_experience: int
var potential: int
var potential_spent: int
## query("score") (综合评价): betrayal (recruit.c) sets it to 0.
var score: int
## query("MKS"): NPCs killed (combatd.c killer_reward()).
var kills: int
## Native: the player has been told once that their bellicosity can now boil over
## (Berserk.can_lose_control()); owner, 水烟阁 C.
var berserk_warned: bool
## Native (A2): hundredths of a point a 落后补偿 gain left over (ProgressionGain.scaled()),
## 0-99. Saved.
var gain_carry: int = 0


func _init(
	p_combat_experience: int = 0,
	p_potential: int = 0,
	p_potential_spent: int = 0,
	p_score: int = 0,
	p_kills: int = 0,
	p_berserk_warned: bool = false,
) -> void:
	combat_experience = p_combat_experience
	potential = p_potential
	potential_spent = p_potential_spent
	score = p_score
	kills = p_kills
	berserk_warned = p_berserk_warned


## The same numbers on their own (CharacterState.stand_in()).
func copy() -> CharacterProgressionState:
	var other := CharacterProgressionState.new(combat_experience, potential, potential_spent, score, kills, berserk_warned)
	other.gain_carry = gain_carry
	return other
