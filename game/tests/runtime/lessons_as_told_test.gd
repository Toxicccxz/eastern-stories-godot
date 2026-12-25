extends "res://tests/runtime/training_plan_test.gd"

## 请教一页 一 (owner, 2026-12-24; DECISIONS「请教的价钱是准的」「学会就用上」「跟师父学不看手里拿什么」
## 「练完是歇好的」), beside 柳淳风 as the game ships: the potential a run is told to cost is the
## potential it spends, one skill or a road of several, and looking draws nothing; a skill's first
## level puts the art to use and says so; lessons and the practice held beside him ask no weapon,
## practice by oneself still does; a run that went its way ends rested, in the world too, and one
## stopped by hand does not; a run with no rest to take (a timed errand, no water) is told as far
## as it goes, and one whose rests last while the water does is told as likely. With the four
## knobs off all of it is ES2's again.
## TEST-ONLY fixtures, marked where used: levels, potential, 精, 内力 and what is enabled set directly.


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	TestSettle.use()
	await _enter_school(tree)
	_test_price_of_a_skill()
	_test_price_of_a_road()
	_test_first_day()
	_test_ends_rested()
	_test_deep_wound_at_the_end()
	_test_no_rest_to_take()
	_test_rests_while_the_water_lasts()
	_test_rest_at_the_end_in_the_world()
	_test_art_taken_up()
	_test_lent_hand()
	_test_es2()
	await _leave(tree)
	TestSettle.restore()
	TestDay.restore()
	return {"assertions": _count, "failures": _failures}


## One skill: the lessons and the level told are the lessons and the level the run comes to.
func _test_price_of_a_skill() -> void:
	for case: Array in [[&"sword", 0, 5, 300], [&"sword", 15, 20, 4000], [&"sword", 15, 20, 7], [&"unarmed", 8, 12, 300], [&"literate", 0, 8, 300], [&"force", 9, 10, 300]]:
		var skill_id: StringName = case[0]
		_stand({skill_id: case[1]}, case[3])
		_ready_for(skill_id, case[1], case[3])
		var stream: int = _lesson_stream()
		var told: LearnEstimate = _school.estimate_learn(skill_id, case[2], case[3])
		_check(told.exact and _lesson_stream() == stream and _state.progression.potential_spent == 0 and _state.skills.raw_level(skill_id) == int(case[1]), "%s: asking the price draws nothing and changes nothing" % skill_id)
		var run: PlayerTrainingRun = _run_of(skill_id, case[2], case[3])
		_check(run.training.rests == told.rests and told.rests >= 1, "%s: as many rests as reckoned: %d, told %d" % [skill_id, run.training.rests, told.rests])
		_check(_state.progression.potential_spent == told.lessons and _state.skills.raw_level(skill_id) == told.level and run.training.steps == told.lessons, "%s %d to %d with %d: told %d lessons to %d, took %d to %d" % [skill_id, case[1], case[2], case[3], told.lessons, told.level, _state.progression.potential_spent, _state.skills.raw_level(skill_id)])
		_check(absi(run.training.rest_minutes - told.minutes) <= maxi(60, told.minutes * 35 / 100), "%s: about as long as told: %d minutes, told %d" % [skill_id, run.training.rest_minutes, told.minutes])
	# The same price asked twice, and after a lesson one less.
	_ready_for(&"sword", 15, 4000)
	var first: LearnEstimate = _school.estimate_learn(&"sword", 18, 4000)
	var again: LearnEstimate = _school.estimate_learn(&"sword", 18, 4000)
	_school.request_learn(&"sword")
	var after: LearnEstimate = _school.estimate_learn(&"sword", 18, 4000)
	_check(first.lessons == again.lessons and after.lessons == first.lessons - 1 and first.lessons > 3, "asked twice the same; a lesson taken, one less: %d, %d, %d" % [first.lessons, again.lessons, after.lessons])
	# A lesson is the same lesson whatever the world's stream holds.
	_ready_for(&"sword", 15, 4000)
	_school.request_learn(&"sword")
	var gained: int = _state.skills.learned_progress(&"sword")
	_ready_for(&"sword", 15, 4000)
	_session.world_interaction_random_source().next_below(1000) # TEST-ONLY: the stream moved on
	var stream: int = _lesson_stream()
	_school.request_learn(&"sword")
	_check(_state.skills.learned_progress(&"sword") == gained and gained > 0 and _lesson_stream() == stream, "a lesson draws nothing and adds the same: %d" % gained)


## A road: the lessons told are the lessons taken, lowest skill first, the levels as told.
func _test_price_of_a_road() -> void:
	var levels: Dictionary = {&"unarmed": 14, &"liuh-ken": 12, &"sword": 12, &"parry": 8, &"dodge": 12, &"chaos-steps": 10, &"force": 10, &"fonxanforce": 10}
	_stand(levels, 300)
	var titles: Array[String] = []
	for plan: TrainingPlan in _school.training_plans():
		titles.append(TrainingLines.plan_title(plan, GameContent.catalog()))
	_check(titles.size() >= 3, "roads to walk: %s" % [titles])
	var most: int = 0
	for title: String in titles:
		for budget: int in [300, 9]:
			_stand(levels, 300)
			var plan: TrainingPlan = _road(title)
			if not _check(plan != null, "%s is offered" % title):
				continue
			var target: int = mini(plan.top(), plan.bottom() + 4)
			var stream: int = _lesson_stream()
			var told: TrainingPlan.Estimate = plan.estimate(target, budget)
			most = maxi(most, told.lessons)
			_check(told.exact and _lesson_stream() == stream and _state.progression.potential_spent == 0, "%s: asking draws nothing" % title)
			var run: PlayerPlanRun = _walk(plan, target, budget)
			var came: Dictionary = {}
			for member: TrainingPlan.Member in plan.members:
				if member.how != TrainingPlan.How.NONE:
					came[member.skill_id] = _state.skills.raw_level(member.skill_id)
			var as_told: bool = run.result.spent == told.lessons and _state.progression.potential_spent == told.lessons
			for skill_id: StringName in came:
				as_told = as_told and int(told.levels.get(skill_id, -1)) == int(came[skill_id])
			_check(as_told, "%s to %d with %d: told %d lessons and %s, took %d and %s" % [title, target, budget, told.lessons, told.levels, run.result.spent, came])
			_check(told.short == (run.training.stop == TrainingRun.Stop.BUDGET) or told.lessons == 0, "%s with %d: short as told: %s, stop %d" % [title, budget, told.short, run.training.stop])
			# Its steps do not each rest: the rests are those a step could not be paid without, and
			# the one at its end.
			_check(run.result.rests == told.rests and (told.rests >= 1 or told.lessons + told.practices == 0), "%s with %d: as many rests as reckoned: %d, told %d" % [title, budget, run.result.rests, told.rests])
			_check(absi(run.result.rest_minutes - told.minutes) <= maxi(60, told.minutes * 35 / 100), "%s with %d: about as long as told: %d minutes, told %d" % [title, budget, run.result.rest_minutes, told.minutes])
	_check(most > 30, "roads worth the comparison: %d lessons in the longest" % most)


## A new disciple with nothing learned (凌雪's numbers are whatever the game gives): the first
## road is walked as told, and what was learned is in use.
func _test_first_day() -> void:
	_stand({}, 99)
	_state.recovery.inner_force.maximum = 0 # TEST-ONLY: a newcomer has no 内力
	_state.recovery.inner_force.current = 0
	var plans: Array[TrainingPlan] = _school.training_plans()
	if not _check(not plans.is_empty(), "a road for one who knows nothing"):
		return
	var plan: TrainingPlan = plans[0]
	var target: int = plan.first_target(TrainingSlip.FIRST_GOAL)
	var told: TrainingPlan.Estimate = plan.estimate(target, 99)
	var run: PlayerPlanRun = _walk(plan, target, 99)
	_check(told.exact and told.lessons > 0 and run.result.spent == told.lessons and _state.progression.potential_spent == told.lessons, "「%s」 to %d: told %d, spent %d" % [TrainingLines.plan_title(plan, GameContent.catalog()), target, told.lessons, run.result.spent])
	for member: TrainingPlan.Member in plan.members:
		_check_once(int(told.levels.get(member.skill_id, 0)) == _state.skills.raw_level(member.skill_id), "%s as told: %d, told %s" % [member.skill_id, _state.skills.raw_level(member.skill_id), told.levels.get(member.skill_id, 0)])
	_check(RestRules.rested(_state), "and the newcomer is rested after it")
	# 「打牢内功」: 基本内功 and 封山派内功 from nothing, a step of the road for each level: the
	# rests are those the 精 at hand asks and the run's last, not one a step.
	_stand({}, 99)
	_state.recovery.inner_force.maximum = 0 # TEST-ONLY: a newcomer has no 内力
	_state.recovery.inner_force.current = 0
	var inner: TrainingPlan = _road("打牢内功")
	if not _check(inner != null and inner.member(&"force") != null and inner.member(&"fonxanforce") != null, "「打牢内功」 is offered to one who knows nothing"):
		return
	var aim: int = inner.first_target(TrainingSlip.FIRST_GOAL)
	var price: TrainingPlan.Estimate = inner.estimate(aim, 99)
	var walked: PlayerPlanRun = _walk(inner, aim, 99)
	var texts: Array[String] = ColoredLine.texts(walked.lines)
	_check(price.exact and price.lessons > 2 and walked.result.spent == price.lessons and _state.skills.raw_level(&"force") == int(price.levels[&"force"]) and _state.skills.raw_level(&"fonxanforce") == int(price.levels[&"fonxanforce"]) and _state.skills.raw_level(&"fonxanforce") >= 2, "「打牢内功」 to %d: told %d and %s, spent %d" % [aim, price.lessons, price.levels, walked.result.spent])
	var legs: int = _state.skills.raw_level(&"force") + _state.skills.raw_level(&"fonxanforce")
	_check(walked.result.rests == price.rests and price.rests >= 1 and price.rests < legs and legs >= 4 and RestRules.rested(_state), "its %d steps do not each rest: %d rests, reckoned %d" % [legs, walked.result.rests, price.rests])
	_check(_state.skills.mapped_skill(&"force") == &"fonxanforce" and texts.count("「封山派内功」用上了：内功。") == 1, "封山派内功 learned on the way is in use, said once: 打坐 needs no step more: %s" % [texts])


## 练完是歇好的: the run ends with a rest, counted and told; not one stopped by hand, nor one that
## took no step; a road rests once, at its end.
func _test_ends_rested() -> void:
	_ready_for(&"sword", 15, 40)
	_state.vitality.current = 40 # TEST-ONLY: 气 short too, which no lesson asks for
	var run: PlayerTrainingRun = _run_of(&"sword", 16, 40)
	var texts: Array[String] = ColoredLine.texts(run.lines)
	_check(run.training.stop == TrainingRun.Stop.TARGET and RestRules.rested(_state) and _state.vitality.current == _state.vitality.maximum, "to 16, and rested: 精 %d, 气 %d" % [_state.essence.current, _state.vitality.current])
	_check(run.training.rests >= 1 and run.training.rest_minutes > 0 and texts[0].contains("其间歇了 %d 回" % run.training.rests), "the rest is the run's, counted and told: %s" % [texts])
	_check(texts[0].contains("精 -%d" % (run.training.steps * _cost_of(&"sword"))) and not texts.any(func(line: String) -> bool: return line.contains("歇到回满")), "what the lessons took is still told, and no hint to rest: %s" % [texts])
	# One lesson is a run too: one rest for it.
	_ready_for(&"sword", 15, 40)
	_state.skills.set_learned_progress(&"sword", 256) # TEST-ONLY: the next lesson brings 16
	var single: PlayerTrainingRun = _run_of(&"sword", 16, 40)
	_check(single.training.steps == 1 and single.training.rests == 1 and RestRules.rested(_state), "one lesson, one rest for it: %d" % single.training.rests)
	# No step taken (no potential): no rest for a run that did nothing.
	_ready_for(&"sword", 15, 0)
	_state.essence.current = 30 # TEST-ONLY
	var none: PlayerTrainingRun = _run_of(&"sword", 16, 5)
	_check(none.training.steps == 0 and none.training.rests == 0 and _state.essence.current == 30, "refused at once: nothing rested: %s" % [ColoredLine.texts(none.lines)])
	# Stopped by hand: as it stands.
	_ready_for(&"sword", 15, 40)
	var stopped := PlayerTrainingRun.learn(_session, _school, &"sword")
	stopped.training.target_level = 17
	stopped.step()
	stopped.step()
	stopped.cancel()
	stopped.finish()
	_check(stopped.training.stop == TrainingRun.Stop.CANCELLED and stopped.training.rests == 0 and _state.essence.current < _state.essence.maximum and not stopped.step(), "停止: no rest, 精 as the lessons left it: %d" % _state.essence.current)
	# The practice held beside him ends rested; the same practice by oneself does not.
	_practice_from(20, 12)
	var beside := PlayerTrainingRun.practice(_session, &"unarmed")
	beside.beside_id = _school.npc.character_id
	beside.training.target_level = 13
	while beside.step():
		pass
	beside.finish()
	_check(_state.skills.raw_level(&"liuh-ken") == 13 and RestRules.rested(_state), "练习 beside the master: rested: 气 %d" % _state.vitality.current)
	_practice_from(20, 12)
	var alone: PlayerTrainingRun = _practise(13)
	_check(_state.skills.raw_level(&"liuh-ken") == 13 and not RestRules.rested(_state) and alone.training.stop == TrainingRun.Stop.TARGET, "by oneself: as the last practice left it: 气 %d" % _state.vitality.current)
	# A road: its steps do not each rest; the run does, once.
	_stand({&"unarmed": 14, &"liuh-ken": 12}, 300)
	var plan: TrainingPlan = _road(ROAD_FIST)
	var road: PlayerPlanRun = _walk(plan, 15, 300)
	_check(road.training.stop == TrainingRun.Stop.TARGET and RestRules.rested(_state) and road.result.rests >= 1, "a road ends rested: %d rests" % road.result.rests)
	var told: String = "\n".join(ColoredLine.texts(road.lines))
	_check(told.contains("照「柳家拳再进一层」练了一趟（其间歇了 %d 回" % road.result.rests), "and tells its rests: %s" % told)


## A wound too deep for one rest (TEST-ONLY: 气 of 5000, ten of it left): the rest at the end
## goes to its longest, has brought something back, and is taken again; 停止 ends it.
func _test_deep_wound_at_the_end() -> void:
	_ready_for(&"sword", 15, 40)
	_state.skills.set_learned_progress(&"sword", 256) # TEST-ONLY: the next lesson brings 16
	var vitality: CharacterResourceState = _state.vitality
	var saved: Vector3i = Vector3i(vitality.current, vitality.effective, vitality.maximum)
	vitality.maximum = 5000
	vitality.effective = 10
	vitality.current = 10
	var run := PlayerTrainingRun.learn(_session, _school, &"sword")
	run.training.target_level = 16
	var mended: Array[int] = []
	for _rest: int in 3:
		_check_once(run.step() and not run.resting(), "the run goes on while its last rest brings something back")
		mended.append(vitality.effective)
	_check(run.training.steps == 1 and _state.skills.raw_level(&"sword") == 16 and run.training.rests == 3 and mended[0] > 10 and mended[1] > mended[0] and mended[2] > mended[1] and not RestRules.rested(_state), "one lesson, and three rests so far, each at its longest: 气 mended to %s" % [mended])
	run.cancel()
	_check(not run.step() and run.training.stop == TrainingRun.Stop.TARGET and run.training.rests == 3, "停止 between two of them: no further rest, the level stands")
	run.finish()
	vitality.maximum = saved.z
	vitality.effective = saved.y
	vitality.current = saved.x


## A timed errand holds every rest back (TrainingRun.rest_held_back()): the slip tells the lessons
## the 精 at hand pays and why no more, the run takes those and says so; what needs no rest is
## done whole, the rest at its end held back with its line; along a road the same, the practices
## as far as 气 goes.
func _test_no_rest_to_take() -> void:
	var errand := QuestDefinition.new("疯狗", QuestDefinition.KILL, 300, 20, 10, 5)
	_ready_for(&"sword", 15, 4000)
	_state.quest.assign(errand, 1) # TEST-ONLY: a task running
	var time_left: int = _state.quest.remaining_ms
	var cost: int = _cost_of(&"sword")
	var told: LearnEstimate = _school.estimate_learn(&"sword", 20, 4000)
	# learn.c: 精 above the cost.
	@warning_ignore("integer_division")
	var paid: int = (_state.essence.current - 1) / cost
	_check(told.exact and told.tired and told.lessons == paid and paid > 3 and told.level < 20 and told.minutes == 0 and told.rests == 0 and told.bar == TrainingLines.SLIP_TASK_TIME, "the errand: %d lessons to %d told, the 精 at hand pays %d: 「%s」" % [told.lessons, told.level, paid, told.bar])
	var run: PlayerTrainingRun = _run_of(&"sword", 20, 4000)
	var texts: Array[String] = ColoredLine.texts(run.lines)
	_check(_state.progression.potential_spent == told.lessons and _state.skills.raw_level(&"sword") == told.level and run.training.rests == 0 and _state.quest.remaining_ms == time_left, "and takes them: %d to %d, no rest, the errand's time untouched" % [_state.progression.potential_spent, _state.skills.raw_level(&"sword")])
	_check(texts.has(TrainingLines.RUN_TASK_TIME), "saying why it stopped: %s" % [texts])
	# What needs no rest is done whole; the rest at its end is held back and says so.
	_ready_for(&"sword", 15, 4000)
	_state.skills.set_learned_progress(&"sword", 256) # TEST-ONLY: the next lesson brings 16
	told = _school.estimate_learn(&"sword", 16, 4000)
	_check(told.exact and not told.tired and told.lessons == 1 and told.level == 16 and told.minutes == 0 and told.bar.is_empty(), "one lesson needs no rest: whole, and no time told")
	run = _run_of(&"sword", 16, 4000)
	texts = ColoredLine.texts(run.lines)
	_check(run.training.stop == TrainingRun.Stop.TARGET and _state.skills.raw_level(&"sword") == 16 and run.training.rests == 0 and not RestRules.rested(_state) and texts.has(TrainingLines.RUN_TASK_TIME), "done, not rested, and why: %s" % [texts])
	# A road: the lessons 精 pays, then it ends; the practices are not come to.
	var levels: Dictionary = {&"unarmed": 14, &"liuh-ken": 12, &"sword": 12, &"parry": 8, &"dodge": 12, &"chaos-steps": 10, &"force": 10, &"fonxanforce": 10}
	var tired: int = 0
	for title: String in ["都补上", ROAD_FIST, "打牢内功"]:
		# 「都补上」 is offered where the potential pays for all of it, errand or not.
		_stand(levels, 20000 if title == "都补上" else 300)
		var plan: TrainingPlan = _road(title)
		if not _check(plan != null, "「%s」 is offered under the errand" % title):
			continue
		var target: int = mini(plan.top(), plan.bottom() + 4)
		var price: TrainingPlan.Estimate = plan.estimate(target, 300)
		var walked: PlayerPlanRun = _walk(plan, target, 300)
		var as_told: bool = price.exact and walked.result.spent == price.lessons and walked.result.rests == 0 and price.minutes == 0 and walked.result.steps == price.lessons + price.practices
		for member: TrainingPlan.Member in plan.members:
			if member.how != TrainingPlan.How.NONE:
				as_told = as_told and int(price.levels.get(member.skill_id, -1)) == _state.skills.raw_level(member.skill_id)
		tired += 1 if price.tired and price.bar == TrainingLines.SLIP_TASK_TIME else 0
		_check(as_told, "%s under the errand: told %d lessons, %d practices and %s (tired %s); took %d steps, spent %d, %d rests" % [title, price.lessons, price.practices, price.levels, price.tired, walked.result.steps, walked.result.spent, walked.result.rests])
	_check(tired >= 2, "roads that stop for want of a rest: %d" % tired)
	# Practice alone along a road: as far as 气 goes.
	_stand({&"unarmed": 14, &"liuh-ken": 12}, 300)
	_state.skills.set_learned_progress(&"liuh-ken", 168) # TEST-ONLY: a practice short of 13
	var fist: TrainingPlan = _road(ROAD_FIST)
	if _check(fist != null and fist.member(&"liuh-ken").how == TrainingPlan.How.PRACTICE, "the road practises 柳家拳"):
		var price: TrainingPlan.Estimate = fist.estimate(14, 0)
		var walked: PlayerPlanRun = _walk(fist, 14, 0)
		_check(price.exact and price.tired and price.lessons == 0 and price.practices > 2 and int(price.levels[&"liuh-ken"]) == 13 and _state.skills.raw_level(&"liuh-ken") == 13 and walked.result.steps == price.practices and walked.result.rests == 0, "practice as far as 气 goes: told %d practices to %s, took %d to %d" % [price.practices, price.levels[&"liuh-ken"], walked.result.steps, _state.skills.raw_level(&"liuh-ken")])
	_state.quest.clear_task()
	for resource: CharacterResourceState in [_state.essence, _state.vitality, _state.spirit]:
		resource.current = resource.maximum


## Away from the school's board (TEST-ONLY: the knob off) a rest lasts while the water does: what
## needs no rest is told as the run's own, what needs one as likely; with no water there is no
## rest to take, and the slip says so.
func _test_rests_while_the_water_lasts() -> void:
	TestSettle.use(true, false)
	_ready_for(&"sword", 15, 4000)
	_state.skills.set_learned_progress(&"sword", 256) # TEST-ONLY: the next lesson brings 16
	var near: LearnEstimate = _school.estimate_learn(&"sword", 16, 4000)
	var far: LearnEstimate = _school.estimate_learn(&"sword", 20, 4000)
	_check(near.exact and near.lessons == 1 and not far.exact and far.level == 20 and not far.tired and far.rests >= 2, "water at hand: one lesson is sure, a long run likely: %d lessons, %d rests" % [far.lessons, far.rests])
	var run: PlayerTrainingRun = _run_of(&"sword", 20, 4000)
	_check(_state.progression.potential_spent == far.lessons and _state.skills.raw_level(&"sword") == 20 and run.training.rests == far.rests, "and with water enough it comes to the same: %d lessons, %d rests" % [_state.progression.potential_spent, run.training.rests])
	# No water: no rest to take.
	_ready_for(&"sword", 15, 4000)
	_state.recovery.water = 0 # TEST-ONLY
	var cost: int = _cost_of(&"sword")
	var dry: LearnEstimate = _school.estimate_learn(&"sword", 20, 4000)
	@warning_ignore("integer_division")
	var paid: int = (_state.essence.current - 1) / cost
	_check(dry.exact and dry.tired and dry.lessons == paid and dry.bar == TrainingLines.SLIP_THIRSTY and dry.minutes == 0, "no water: %d lessons told, 「%s」" % [dry.lessons, dry.bar])
	run = _run_of(&"sword", 20, 4000)
	var texts: Array[String] = ColoredLine.texts(run.lines)
	_check(_state.progression.potential_spent == dry.lessons and _state.skills.raw_level(&"sword") == dry.level and run.training.rests == 0 and texts.has(RestLines.REFUSE_THIRSTY), "and taken, the rest refused with its line: %s" % [texts])
	_state.recovery.water = 400
	TestSettle.use()
	for resource: CharacterResourceState in [_state.essence, _state.vitality, _state.spirit]:
		resource.current = resource.maximum


## Where the world goes on (跟着练): the run is over, rests in the world, and is told when rested;
## a rest cut short says its own line after the run's.
func _test_rest_at_the_end_in_the_world() -> void:
	_ready_for(&"sword", 15, 40)
	_state.skills.set_learned_progress(&"sword", 256) # TEST-ONLY: the next lesson brings 16
	var run := PlayerTrainingRun.learn(_session, _school, &"sword")
	run.settles = false
	_check(run.step() and run.resting() and run.training.stop == TrainingRun.Stop.LEVEL_UP and _session.resting_for_training(), "a level, and it rests in the world")
	var frames: int = 0
	while run.resting() and frames < 20000:
		_session._process(BEAT_FRAME)
		frames += 1
	_check(not run.resting() and not run.step() and RestRules.rested(_state), "rested, and over: %d frames" % frames)
	var texts: Array[String] = ColoredLine.texts(run.finish())
	_check(run.training.stop == TrainingRun.Stop.LEVEL_UP and run.training.rests == 1 and texts[0].contains("基本剑法 15→16 级") and texts[0].contains("其间歇了 1 回") and texts.size() == 2, "told as the level it was: %s" % [texts])
	# Something hurts during it (TEST-ONLY: 神 taken): the run stands, the rest's line follows.
	_ready_for(&"sword", 15, 40)
	_state.skills.set_learned_progress(&"sword", 256)
	var hurt := PlayerTrainingRun.learn(_session, _school, &"sword")
	hurt.settles = false
	hurt.step()
	_session._process(BEAT_FRAME)
	_state.spirit.current -= 50
	_session._process(BEAT_FRAME)
	_check(not hurt.resting() and not hurt.step() and hurt.training.stop == TrainingRun.Stop.LEVEL_UP, "the rest broken off: the run is over as it was")
	texts = ColoredLine.texts(hurt.finish())
	_check(texts.size() == 3 and texts[1] == "你的「基本剑法」进步了！" and texts[2].contains("歇不下去了") and not texts.has("停下：你被打断了。"), "its line after the run's: %s" % [texts])
	# 停止 during it: the rest stops, the run is told as it ended.
	_ready_for(&"sword", 15, 40)
	_state.skills.set_learned_progress(&"sword", 256)
	var cut := PlayerTrainingRun.learn(_session, _school, &"sword")
	cut.settles = false
	cut.step()
	cut.cancel()
	_check(not _session.resting() and cut.training.stop == TrainingRun.Stop.LEVEL_UP and not cut.step(), "停止 while it rests: the rest stops, the level stands")
	cut.finish()
	for resource: CharacterResourceState in [_state.essence, _state.vitality, _state.spirit]:
		resource.current = resource.maximum


## 学会就用上 in a lesson and in a run: put to use, said once; with 内力 to lose, left and said.
func _test_art_taken_up() -> void:
	_stand({&"force": 1}, 60)
	_state.recovery.inner_force.maximum = 0 # TEST-ONLY: no 内力 yet
	_state.recovery.inner_force.current = 0
	_school.request_learn(&"fonxanforce")
	_check(_state.skills.raw_level(&"fonxanforce") == 1 and _state.skills.mapped_skill(&"force") == &"fonxanforce", "the first lesson of 封山派内功 puts it to use")
	_check(_school.last_lines.has("「封山派内功」用上了：内功。") and _school.last_taken_up != null and _school.last_taken_up.enabled.size() == 1, "and says so: %s" % [_school.last_lines])
	_school.request_learn(&"fonxanforce")
	_check(not _school.last_lines.has("「封山派内功」用上了：内功。") and _school.last_taken_up == null, "once: %s" % [_school.last_lines])
	# The art before its basic skill: the basic skill's first level takes it up.
	_stand({}, 60)
	_state.recovery.inner_force.maximum = 0
	_state.recovery.inner_force.current = 0
	_school.request_learn(&"fonxanforce")
	_check(_state.skills.raw_level(&"fonxanforce") == 1 and _state.skills.mapped_skill(&"force").is_empty() and not _school.last_lines.any(func(line: String) -> bool: return line.contains("用上")), "no 基本内功 yet: nothing to put it on")
	_school.request_learn(&"force")
	_check(_state.skills.mapped_skill(&"force") == &"fonxanforce" and _school.last_lines.has("「封山派内功」用上了：内功。"), "基本内功's first level takes it up: %s" % [_school.last_lines])
	# A run says it with the level; the 内力 a player has is not taken.
	_stand({&"force": 1}, 60)
	_state.recovery.inner_force.maximum = 30 # TEST-ONLY: 内力 kept from an art taken off
	_state.recovery.inner_force.current = 20
	var run: PlayerTrainingRun = _run_of(&"fonxanforce", 2, 60)
	var texts: Array[String] = ColoredLine.texts(run.lines)
	_check(_state.skills.raw_level(&"fonxanforce") == 2 and _state.skills.mapped_skill(&"force").is_empty() and _state.recovery.inner_force.current == 20, "with 内力 to lose it is not put on")
	_check(texts.count("「封山派内功」还没用上：换内功会把内力清零。想换，去武学页。") == 1, "said once in the run's lines: %s" % [texts])
	_stand({&"dodge": 3, &"move": 3}, 60)
	var steps: PlayerTrainingRun = _run_of(&"chaos-steps", 2, 60)
	var uses: Array[StringName] = GameContent.catalog().skill(&"chaos-steps").valid_enabled_uses()
	var on: Array[StringName] = []
	for use_id: StringName in uses:
		if _state.skills.mapped_skill(use_id) == &"chaos-steps":
			on.append(use_id)
	_check(_state.skills.raw_level(&"chaos-steps") == 2 and on.has(&"dodge") and ColoredLine.texts(steps.lines).any(func(line: String) -> bool: return line.begins_with("「倒乱七星步法」用上了：")), "倒乱七星步法 in a run: on %s of %s: %s" % [on, uses, ColoredLine.texts(steps.lines)])


## 跟师父学不看手里拿什么: 封山剑法 with empty hands, 柳家拳 with a sword in the hand; the practice
## beside him too; by oneself the art's own rule.
func _test_lent_hand() -> void:
	_stand({&"sword": 12, &"parry": 12, &"force": 10, &"fonxanforce": 10, &"unarmed": 12}, 300)
	_state.skills.map_skill(&"force", &"fonxanforce") # TEST-ONLY: 封山剑法 asks its 内功 enabled
	_check(_state.equipment.primary_weapon() == null, "empty hands")
	var quote: LearnQuote = _school.quote(&"fonxansword")
	_check(quote != null and quote.taught(), "封山剑法 is offered to empty hands")
	_school.request_learn(&"fonxansword")
	_check(_school.last_learn.success and _state.skills.raw_level(&"fonxansword") >= 1 and _state.equipment.primary_weapon() == null, "and learned, nothing equipped: %s" % [_school.last_lines])
	_check(_state.skills.mapped_skill(&"sword") == &"fonxansword" and _state.skills.mapped_skill(&"parry") == &"fonxansword", "in use on 剑法 and 招架 at once")
	# Practised beside him with empty hands; by oneself, its own refusal.
	var arts: PlayerMartialArts = _session.martial_arts()
	var beside: PracticeResult = arts.preview_practice(&"sword", true)
	var alone: PracticeResult = arts.preview_practice(&"sword")
	_check(beside != null and beside.failure_reason == PracticeResult.FailureReason.NONE, "beside him: practice asks no sword: %d" % (beside.failure_reason if beside != null else -1))
	_check(alone != null and alone.failure_reason != PracticeResult.FailureReason.NONE, "by oneself: 你必须先找一把剑才能练剑法 as ever")
	var road: TrainingPlan = _road("封山剑法再进一层")
	if _check(road != null and road.member(&"fonxansword").how == TrainingPlan.How.PRACTICE, "the road practises it"):
		_walk(road, 4, 0)
		_check(_state.skills.raw_level(&"fonxansword") == 4 and _state.equipment.primary_weapon() == null, "to 4 with empty hands: %d" % _state.skills.raw_level(&"fonxansword"))
	# A sword in the hand, 柳家拳 all the same.
	var blade: StringName = _school.map.floor_items.give_new_item_to_player(&"es2:obj/longsword") # TEST-ONLY
	_check(OldPine.wield(_school.map, blade).succeeded, "a sword in the hand")
	_school.request_learn(&"liuh-ken")
	_check(_school.last_learn.success and _state.skills.raw_level(&"liuh-ken") >= 1 and _state.equipment.primary_weapon() != null, "柳家拳 learned sword in hand, the sword kept: %s" % [_school.last_lines])
	OldPine.unwield(_school.map, blade)


## The four knobs off: learn.c's draw, enable by hand, the hands asked, the run left as it ended.
func _test_es2() -> void:
	var kept: Array[bool] = TestTeaching.es2()
	_ready_for(&"sword", 15, 4000)
	var stream: int = _lesson_stream()
	_school.request_learn(&"sword")
	_check(_lesson_stream() != stream, "a lesson draws")
	_check(not _school.estimate_learn(&"sword", 20, 4000).exact, "the price is the average's again")
	_stand({&"force": 1}, 60)
	_state.recovery.inner_force.maximum = 0
	_state.recovery.inner_force.current = 0
	_school.request_learn(&"fonxanforce")
	# learn.c's draw may leave the first lesson short of a level: on to it.
	for _lesson: int in 5:
		if _state.skills.raw_level(&"fonxanforce") == 0:
			_ready_for(&"force", 1, 60)
			_school.request_learn(&"fonxanforce")
	_check(_state.skills.raw_level(&"fonxanforce") >= 1 and _state.skills.mapped_skill(&"force").is_empty() and _school.last_taken_up == null, "learned and not enabled")
	_stand({&"sword": 12, &"parry": 12, &"force": 10, &"fonxanforce": 10}, 300)
	_state.skills.map_skill(&"force", &"fonxanforce")
	_school.request_learn(&"fonxansword")
	_check(not _school.last_learn.success and _school.last_lines.any(func(line: String) -> bool: return line.contains("你必须先找一把剑")), "no sword, no 封山剑法: %s" % [_school.last_lines])
	_ready_for(&"sword", 15, 40)
	var run: PlayerTrainingRun = _run_of(&"sword", 16, 40)
	_check(run.training.stop == TrainingRun.Stop.TARGET and not RestRules.rested(_state), "the run ends where its last lesson left it: 精 %d" % _state.essence.current)
	TestTeaching.restore(kept)
	_check(GameContent.catalog().pacing().learn_steady_gain and GameContent.catalog().pacing().training_ends_rested, "and the game's again")
	for resource: CharacterResourceState in [_state.essence, _state.vitality, _state.spirit]:
		resource.current = resource.maximum


## 连续请教 of `skill_id` to its end (TEST-ONLY: never left resting in the world here).
func _run_of(skill_id: StringName, target: int, budget: int) -> PlayerTrainingRun:
	var run := PlayerTrainingRun.learn(_session, _school, skill_id)
	run.training.target_level = target
	run.training.budget = budget
	while run.step():
		_check_once(not run.resting(), "never left resting in the world here")
		if run.resting():
			run.cancel()
	run.finish()
	return run


## What a lesson of `skill_id` takes of 精 now (learn.c: twice for a skill not known yet).
func _cost_of(skill_id: StringName) -> int:
	var cost: int = LearnService.base_essence_cost(_school.npc.character_state.attributes.intelligence, _state.attributes.intelligence)
	return cost * 2 if _state.skills.raw_level(skill_id) == 0 and not _state.skills.has_learned_progress(skill_id) else cost


func _check_once(ok: bool, label: String) -> void:
	if not ok and not _failures.has("lessons as told: " + label):
		_failures.append("lessons as told: " + label)


func _check(ok: bool, label: String) -> bool:
	_count += 1
	if not ok:
		_failures.append("lessons as told: " + label)
	return ok
