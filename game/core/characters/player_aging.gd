class_name PlayerAging
extends RefCounted

## 成长曲线 C (owner 2026-11-19「都照推荐」, plan Q6; DECISIONS「成长曲线 C」): the player grows up as
## they gain experience. ES2 ages a player by the time spent online (obj/user.c update_age(): 14 +
## age_modify + mud_age / 86400, a year for every 24 hours played), and race/human.c's setup_human()
## gives 精 and 气 20 more a year from 15 to 20 (神 stays until 30). The game keeps no such clock: the
## age follows combat_exp instead, by pacing.json's `player_age_by_exp` (left out, the player stays
## the 14 a new character starts at, as with no clock). An age once reached is kept: losing exp (a
## death) takes no year back. Pure: it reads numbers and decides nothing about time.

## One row of `player_age_by_exp`: from `min_exp` combat_exp on, the player is `age`. `mark`
## (DECISIONS「师娘线修补一」成年看年龄): the mark one of that age carries from then on (CharacterState.marks), for
## what asks "is the player this old" and must not ask the exp of the moment: a death takes exp
## back and no year (conditions read the state, which holds no age).
class Step:
	extends RefCounted
	var min_exp: int = 0
	var age: int = 0
	var mark: String = ""

	func _init(p_min_exp: int = 0, p_age: int = 0, p_mark: String = "") -> void:
		min_exp = p_min_exp
		age = p_age
		mark = p_mark


## The age a player of `current` years comes to at `combat_exp` by `steps`: the oldest step reached,
## never younger than `current`.
static func grown_age(current: int, combat_exp: int, steps: Array[Step]) -> int:
	var age: int = current
	for step: Step in steps:
		if combat_exp >= step.min_exp:
			age = maxi(age, step.age)
	return age


## The marks of the years `age` has reached (`steps`' rows that name one) that `marks` lacks yet.
static func marks_due(age: int, steps: Array[Step], marks: Dictionary[String, int]) -> Array[String]:
	var due: Array[String] = []
	for step: Step in steps:
		if not step.mark.is_empty() and age >= step.age and int(marks.get(step.mark, 0)) == 0:
			due.append(step.mark)
	return due
