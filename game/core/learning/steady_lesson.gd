class_name SteadyLesson
extends RefCounted

## Native (请教一页 一; DECISIONS「请教的价钱是准的」; pacing learn_steady_gain): what a lesson adds
## when it adds learn.c's average instead of its draw. learn.c draws random(int + exp / (1000 +
## exp / 1000)) and improve_skill() shares the draw among the skills being learned, never to
## nothing; over that draw the average is total() / bound, seldom a whole number. So the lessons
## of a life give, one after another, the whole parts of that average's running sum: the lesson
## after `taken` others adds (taken + 1) * total / bound - taken * total / bound. Over any stretch
## that is ES2's average to within a point, nothing lost and nothing given; and nothing is drawn,
## so what a run will cost can be counted before it begins (LessonTrial).


## improve_skill()'s share of every draw below `bound`, summed (CharacterSkillState.
## shared_improvement(): the draw over `learning - spirituality` where that is more than one,
## and 1 where that leaves nothing). A bound of 0 or less draws 0 (MudOS random()): one draw.
@warning_ignore("integer_division")
static func total(bound: int, spirituality: int, learning: int) -> int:
	var draws: int = maxi(1, bound)
	var share: int = learning - spirituality if learning > spirituality else 1
	# The draws below `share` each leave 1; the others their whole quotient, `share` of each.
	var whole: int = draws / share
	return share * whole * (whole - 1) / 2 + whole * (draws % share) + mini(draws, share)


## What the lesson after `taken` lessons of a life adds to the skill's learning progress, for a
## student whose draw is below `bound` and who is learning `learning` skills (as improve_skill()
## counts them: before the lesson's own skill gets its entry). At least 1, as improve_skill()'s.
@warning_ignore("integer_division")
static func amount(bound: int, spirituality: int, learning: int, taken: int) -> int:
	var draws: int = maxi(1, bound)
	var sum: int = total(draws, spirituality, learning)
	var before: int = maxi(0, taken)
	return maxi(1, (before + 1) * sum / draws - before * sum / draws)


## The draw that stands for it: handed to improve_skill() in the draw's place, its share comes
## back to amount() (the rule that levels the skill up is improve_skill()'s own, untouched).
static func roll(bound: int, spirituality: int, learning: int, taken: int) -> int:
	var share: int = learning - spirituality if learning > spirituality else 1
	return amount(bound, spirituality, learning, taken) * share
