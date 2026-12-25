class_name TestTeaching
extends RefCounted

## 请教一页 一 (DECISIONS「请教的价钱是准的」「学会就用上」「跟师父学不看手里拿什么」「练完是歇好的」) for the
## suites. They run with the four knobs as pacing.json has them: what the player gets. A suite
## that pins learn.c's own draw, enable.c's own step, a skill's valid_learn() beside a teacher or
## a run that ends where its last step did turns those off with es2() (or use(), one by one) and
## gives back what that returned with restore().


## All four at ES2's; what they were.
static func es2() -> Array[bool]:
	return use(false, false, false, false)


## `steady`: a lesson adds learn.c's average (甲); `enables`: a first level puts the art to use
## (丙); `lends`: beside a teacher the hands are not asked (丁); `rested`: a run ends with a rest
## (戊). What they were.
static func use(steady: bool = true, enables: bool = true, lends: bool = true, rested: bool = true) -> Array[bool]:
	var pacing: PacingDefinition = GameContent.catalog().pacing()
	var kept: Array[bool] = [pacing.learn_steady_gain, pacing.learned_art_enables, pacing.teacher_lends_hand, pacing.training_ends_rested]
	pacing.with_teaching(steady, enables, lends, rested)
	return kept


static func restore(kept: Array[bool]) -> void:
	GameContent.catalog().pacing().with_teaching(kept[0], kept[1], kept[2], kept[3])
