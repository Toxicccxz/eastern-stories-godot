extends RefCounted

## 快结算 and 师门管茶饭 (练功 一; DECISIONS「快结算」「师门管茶饭」): a 请教 / 打坐 run that settles
## comes to what the same run rested beat by beat in the world comes to (the same seed, no room
## reset between), crosses levels and raised maxima to its goal, spends no more than its budget,
## stops where the run would (thirst, the teacher gone), and leaves the world caught up: the
## teacher where he stood, the rooms due reset once, a save taken midway holding all of it. Where
## something could come at the player it rests in the world as before.
## TEST-ONLY fixtures, marked where used: 精, water, potential and skill levels set directly.
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const SCHOOL: StringName = &"snow.school_compound.schoolhall.master"
## One hand-driven frame of the session that is one 2 s beat of a resting world (40 times).
const BEAT_FRAME: float = 0.05

var _count: int = 0
var _failures: Array[String] = []
var _session: WorldSessionController
var _player: WorldPlayerRuntimeState
var _state: CharacterState
var _hud: SharedGameplayUI
var _school: TeacherService


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_knobs()
	TestDay.use()
	TestSettle.use(true, false)
	var watched: Dictionary = await _same_run(tree, false)
	var settled: Dictionary = await _same_run(tree, true)
	# The clock is kept to the millisecond and told in seconds.
	_check(absi(int(watched["day"]) - int(settled["day"])) <= 1, "the clock with it: %d, %d" % [watched["day"], settled["day"]])
	watched.erase("day")
	_check(watched["steps"] > 100 and watched["rests"] > 5, "a run worth comparing: %s" % [watched])
	for key: String in watched:
		_check(watched[key] == settled[key], "the same %s: %s beat by beat, %s settled" % [key, watched[key], settled[key]])
	TestSettle.use()
	await _enter_school(tree)
	_test_budget()
	_test_target()
	_test_estimate()
	_test_board()
	_test_thirst_midway()
	_test_teacher_gone()
	_test_not_quiet()
	_test_world_caught_up()
	_test_saved_midway()
	_test_exercise()
	_test_watched()
	_test_practice()
	await _test_practice_page(tree)
	await _test_swap(tree)
	await _test_slip(tree)
	await _test_show(tree)
	_test_own_resets()
	await _test_elsewhere(tree)
	await _leave(tree)
	TestSettle.restore()
	TestDay.restore()
	return {"assertions": _count, "failures": _failures}


func _test_knobs() -> void:
	_check(TestSettle.production_settle and TestSettle.production_board, "pacing.json: runs settle, the school feeds")
	_check(is_equal_approx(TestFeel.production.training_settled_seconds, 2.0) and is_equal_approx(TestFeel.production.training_settled_short_seconds, 1.0), "shown two seconds, a short run one")
	var errors: Array[String] = []
	var left_out: PacingDefinition = PacingDefinition.from_record(ContentRecordReader.new({"combat_round_ms": 1000}, "pacing", errors))
	_check(errors.is_empty() and not left_out.training_settle and not left_out.school_board, "left out: ES2")
	var broken: Array[String] = []
	PacingDefinition.from_record(ContentRecordReader.new({"combat_round_ms": 1000, "training_settle": true}, "p", broken))
	_check(broken.size() == 1 and broken[0].contains("training_settle"), "settling needs 自动歇: %s" % [broken])
	var copy: PacingDefinition = left_out.copy().with_school(true, true).copy()
	_check(copy.training_settle and copy.school_board, "a copy keeps both")


## 请教 from 15 with 150 potential, in a session of its own: settled, or the same run resting in the
## world. What the player is afterwards.
func _same_run(tree: SceneTree, settles: bool) -> Dictionary:
	await _enter_school(tree)
	_session._room_resets = null # TEST-ONLY: a room's reset draws from the stream a lesson draws from
	_ready_for(&"sword", 15, 150)
	var run := PlayerTrainingRun.learn(_session, _school, &"sword")
	run.settles = settles
	run.training.through = true
	var frames: int = 0
	while run.step():
		_check_once(not (settles and run.resting()), "settled: never left resting in the world")
		while run.resting() and frames < 20000:
			_session._process(BEAT_FRAME)
			frames += 1
	var result: Dictionary = {
		"steps": run.training.steps, "rests": run.training.rests, "minutes": run.training.rest_minutes, "stop": run.training.stop,
		"level": _state.skills.raw_level(&"sword"), "progress": _state.skills.learned_progress(&"sword"),
		"potential": _state.progression.potential_spent, "potential had": _state.progression.potential, "exp": _state.progression.combat_experience,
		"essence": _state.essence.current, "vitality": _state.vitality.current, "spirit": _state.spirit.current,
		"force": _state.recovery.inner_force.current, "food": _state.recovery.food, "water": _state.recovery.water,
		"day": _session.day_clock().day_seconds(), "draws": _lesson_stream(),
	}
	await _leave(tree)
	return result


func _test_budget() -> void:
	for budget: int in [1, 2, 7]:
		_ready_for(&"sword", 15, 40)
		var run: PlayerTrainingRun = _run(0, budget)
		_check(_state.progression.potential_spent == budget and run.training.stop == TrainingRun.Stop.BUDGET, "a budget of %d spends just that: %d" % [budget, _state.progression.potential_spent])
		_check(run.lines[-1].text == "说好的 %d 点潜能花完了，收手。还留着 %d 点。" % [budget, 40 - budget], "and says so: %s" % [ColoredLine.texts(run.lines)])
	_ready_for(&"sword", 15, 5)
	var all: PlayerTrainingRun = _run(0, 5)
	_check(_state.progression.potential_spent == 5 and all.training.stop == TrainingRun.Stop.BUDGET, "a budget of all there is")
	_ready_for(&"sword", 15, 5)
	var short: PlayerTrainingRun = _run(0, 50)
	_check(_state.progression.potential_spent == 5 and short.lines[-1].text == "你的潜能已经发挥到极限了，没有办法再成长了。", "less than the budget: learn.c's own line: %s" % [ColoredLine.texts(short.lines)])
	# The last point of the budget is the one that brings the level aimed at.
	_ready_for(&"sword", 15, 40)
	_state.skills.set_learned_progress(&"sword", 256) # TEST-ONLY: any lesson brings 16
	var level: PlayerTrainingRun = _run(16, 1)
	_check(_state.skills.raw_level(&"sword") == 16 and _state.progression.potential_spent == 1 and level.training.stop == TrainingRun.Stop.TARGET, "the level with the last point")


func _test_target() -> void:
	_ready_for(&"sword", 10, 1000)
	var run: PlayerTrainingRun = _run(14, 900)
	var texts: Array[String] = ColoredLine.texts(run.lines)
	_check(_state.skills.raw_level(&"sword") == 14 and run.training.stop == TrainingRun.Stop.TARGET, "over levels to the one aimed at: %d" % _state.skills.raw_level(&"sword"))
	_check(texts[0].contains("基本剑法 10→14 级") and texts[0].contains("茶饭都在师门"), "one summary: %s" % [texts])
	_check(texts.count("你的「基本剑法」进步了！") == 1 and texts.size() == 3, "a level's line once, not four times: %s" % [texts])
	_check(texts[-1] == "「基本剑法」到 14 级了，收手。还留着 %d 点潜能。" % (1000 - _state.progression.potential_spent), "what is left is told: %s" % [texts])


## The slip's average against twelve runs, and nothing drawn for it.
func _test_estimate() -> void:
	_ready_for(&"sword", 15, 4000)
	var draws: int = _lesson_stream()
	var likely: LearnEstimate = _estimate(20, 4000)
	_school.quote(&"sword")
	_check(_lesson_stream() == draws, "looking draws nothing")
	_check(likely.level == 20 and likely.lessons > 0 and likely.minutes > 0, "to 20 with plenty: %d lessons, %d minutes" % [likely.lessons, likely.minutes])
	var lessons: int = 0
	var minutes: int = 0
	for round: int in 12:
		_ready_for(&"sword", 15, 4000)
		var run: PlayerTrainingRun = _run(20, 4000)
		lessons += run.training.steps
		minutes += run.training.rest_minutes
	_check(absf(lessons / 12.0 - likely.lessons) < likely.lessons * 0.1, "about as many lessons as told: %.1f, told %d" % [lessons / 12.0, likely.lessons])
	_check(absf(minutes / 12.0 - likely.minutes) < likely.minutes * 0.3, "about as long as told: %.0f minutes, told %d" % [minutes / 12.0, likely.minutes])
	_ready_for(&"sword", 15, 4000)
	var few: LearnEstimate = _estimate(20, 3)
	_check(few.lessons == 3 and few.level == 15, "three points bring no level: %d, %d" % [few.lessons, few.level])


## 师门管茶饭: by one's master nothing is eaten or drunk, not even with none left; the knob off, ES2's.
func _test_board() -> void:
	_check(_session.school_feeds(), "by 柳淳风, his apprentice eats at the school")
	_ready_for(&"sword", 15, 60)
	_state.recovery.water = 0 # TEST-ONLY
	_state.recovery.food = 0
	var run: PlayerTrainingRun = _run(0, -1)
	# All of it spent: the sixty, and a point the player's own reset may bring during the rests.
	var spent: int = _state.progression.potential_spent
	_check(spent >= 60 and spent == _state.progression.potential and run.training.rests > 0 and _state.recovery.water == 0 and _state.recovery.food == 0, "with nothing to drink it goes on, and nothing is filled: spent %d of %d, %d rests, water %d, food %d" % [spent, _state.progression.potential, run.training.rests, _state.recovery.water, _state.recovery.food])
	var family: StringName = _state.family.family_id
	var master: StringName = _state.apprenticeship.master_teacher_id
	_state.family.family_id = &"" # TEST-ONLY: a stranger
	_state.apprenticeship.master_teacher_id = &""
	_check(not _session.school_feeds(), "a stranger is not fed")
	_state.family.family_id = family
	_state.apprenticeship.master_teacher_id = master
	TestSettle.use(true, false)
	_check(not _session.school_feeds(), "the knob off: ES2's hunger and thirst")
	TestSettle.use()


func _test_thirst_midway() -> void:
	TestSettle.use(true, false)
	_ready_for(&"sword", 15, 600)
	_state.recovery.water = 6 # TEST-ONLY: some rests' worth
	var run: PlayerTrainingRun = _run(0, -1)
	var spent: int = _state.progression.potential_spent
	_check(_state.recovery.water == 0 and spent > 5 and spent < 600 and run.training.steps == spent, "thirst stops it midway, what was learned stays: %d" % spent)
	_check(run.lines[-1].text.contains("口干舌燥"), "and says why: %s" % [ColoredLine.texts(run.lines)])
	_check(not _session.resting(), "on one's feet")
	TestSettle.use()


func _test_teacher_gone() -> void:
	_ready_for(&"sword", 15, 600)
	var run := PlayerTrainingRun.learn(_session, _school, &"sword")
	while run.training.steps < 30 and run.step():
		pass
	var body: Node2D = (_session.active_map() as WorldMapController).runtime_player_body()
	var stood: Vector2 = body.global_position
	body.global_position += Vector2(4000, 0) # TEST-ONLY: out of his reach
	_check(not run.step() and run.training.stop in [TrainingRun.Stop.INTERRUPTED, TrainingRun.Stop.REFUSED], "the teacher gone: it stops: %d" % run.training.stop)
	body.global_position = stood
	run.finish()
	_check(_state.progression.potential_spent == 30, "the thirty lessons stay: %d" % _state.progression.potential_spent)


## Someone here hunting the player, a timed errand: the rest passes in the world, or not at all.
func _test_not_quiet() -> void:
	_check(_session.settled_rest().quiet(), "the hall is quiet")
	var map: WorldMapController = _session.active_map() as WorldMapController
	var other: NpcRuntimeState = null
	for npc: NpcRuntimeState in map.npcs.residents:
		if npc.exists_in_map and npc != _school.npc and not map.npc_life.player_shares_zone(npc):
			other = npc
			break
	other.set_flag(NpcDefinition.FLAG_HUNTS_PLAYER, true) # TEST-ONLY
	_check(not _session.settled_rest().quiet(), "someone on this map hunts the player: not quiet")
	_ready_for(&"sword", 15, 60)
	var run := PlayerTrainingRun.learn(_session, _school, &"sword")
	while run.step() and not run.resting():
		pass
	_check(run.resting() and _session.resting_for_training(), "so the rest goes by in the world")
	run.cancel()
	run.finish()
	other.set_flag(NpcDefinition.FLAG_HUNTS_PLAYER, false)
	var temper: int = _state.attributes.bellicosity
	_state.attributes.bellicosity = 4000 # TEST-ONLY
	_check(not _session.settled_rest().quiet(), "nor with the player's own temper out of hand")
	_state.attributes.bellicosity = temper
	map.npc_life.approach_greetings[other.character_id] = false # TEST-ONLY
	_check(_session.settled_rest().quiet(), "a greeting waiting for the player to come near is nothing to wait for")
	map.npc_life.approach_greetings.erase(other.character_id)
	_check(_session.settled_rest().quiet(), "quiet again")


func _test_world_caught_up() -> void:
	_ready_for(&"sword", 15, 400)
	_session.settle_debts(true)
	var map: WorldMapController = _session.active_map() as WorldMapController
	var body: WorldCharacterBody2D = map.npcs.runtime_body_for_character(_school.npc.character_id)
	var stood: Vector2 = body.global_position
	var zone: StringName = _school.npc.world_location().zone_id
	var mine: Vector2 = map.runtime_player_body().global_position
	var run := PlayerTrainingRun.learn(_session, _school, &"sword")
	while run.step():
		pass
	var settled: WorldSettledRest = _session.settled_rest()
	_check(settled.owed > 1000.0 and settled.rooms_due() == 0, "the world is owed the time first: %.0f s" % settled.owed)
	run.finish()
	_check(settled.owed == 0.0 and settled.rooms_due() > 0, "then it has gone by, the rooms due waiting: %d" % settled.rooms_due())
	var due: int = settled.rooms_due()
	_check(due <= WorldRoomResets.resetting_rooms().size(), "each room once")
	var frames: int = 0
	while settled.rooms_due() > 0 and frames < 2000:
		_session._process(0.016)
		frames += 1
	_check(settled.rooms_due() == 0, "reset a few a frame: %d rooms in %d frames" % [due, frames])
	_check(_school.npc.world_location().zone_id == zone and body.global_position == stood and _school.can_teach(), "the teacher stands where he stood")
	_check(map.runtime_player_body().global_position == mine, "and so does the player")


func _test_saved_midway() -> void:
	_ready_for(&"sword", 15, 400)
	var run := PlayerTrainingRun.learn(_session, _school, &"sword")
	for step: int in 200:
		run.step()
	_check(_session.settled_rest().owed > 0.0 and not run.training.stopped(), "midway, time owed")
	var snapshot: GameSaveSnapshot = Work.capture(_session)
	_check(snapshot != null and _session.settled_rest().owed == 0.0 and _session.settled_rest().rooms_due() == 0, "a save holds the world caught up")
	_check(run.step(), "and the run goes on")
	for step: int in 200:
		run.step()
	_check(_session.settled_rest().owed > 0.0, "owed again")
	_session.get_tree().paused = true
	var paused: GameSaveSnapshot = Work.capture(_session)
	_session.get_tree().paused = false
	_check(paused != null and _session.settled_rest().owed == 0.0 and _session.settled_rest().rooms_due() == 0, "the player's own save, the game paused, too: %d rooms left" % _session.settled_rest().rooms_due())
	run.cancel()
	run.finish()


## obj/user.c reset() goes on during the rests, each at its own time: a point of potential while
## fewer than 100 are unspent.
func _test_own_resets() -> void:
	_state.recovery.inner_force.maximum = 30 # TEST-ONLY
	_state.recovery.inner_force.current = 0
	_state.skills.set_raw_level(&"force", 20)
	_state.skills.set_raw_level(&"fonxanforce", 8)
	_state.skills.map_skill(&"force", &"fonxanforce")
	_ready_for(&"sword", 15, 0)
	var run := PlayerTrainingRun.cultivate(_session, TrainingRun.Kind.EXERCISE, 30)
	while run.step():
		pass
	run.finish()
	var seconds: float = run.training.rest_world_seconds
	var got: int = _state.progression.potential
	_check(seconds > 7200.0 and got >= int(seconds / 1800.0) and got <= int(seconds / 900.0) + 1, "%d resets of the player's own in %.0f s" % [got, seconds])


## Places that are quiet by day, or to one the law does not want, and not otherwise.
func _test_elsewhere(tree: SceneTree) -> void:
	var settled: WorldSettledRest = _session.settled_rest()
	_state.progression.potential = 0
	# The night's people come during a run: from there on it rests in the world.
	_state.marks["拔了穿灵"] = 1 # TEST-ONLY
	_session.wait_until_phase([&"noon"])
	var village: WorldMapController = MapPlaces.enter(_session, &"village.road1", GameContent.catalog().map(&"village.main").entry_spawn_id)
	await tree.process_frame
	_check(village != null and settled.quiet(), "the village by day is quiet")
	_ready_for(&"sword", 15, 0)
	_state.recovery.inner_force.maximum = 30
	_state.recovery.inner_force.current = 0
	var run := PlayerTrainingRun.cultivate(_session, TrainingRun.Kind.EXERCISE, 30)
	while run.step() and not run.resting():
		_state.recovery.water = 400 # TEST-ONLY: the thirst is another test's
		_state.recovery.food = 400
	_check(run.training.rests > 0 and run.resting() and _session.day_phase_id() == &"night" and settled.owed == 0.0, "at nightfall the dead are about: the run rests in the world (%s)" % _session.day_phase_id())
	run.cancel()
	run.finish()
	_state.marks.erase("拔了穿灵")
	# The constables and the night watch.
	_session.wait_until_phase([&"noon"])
	var town: WorldMapController = MapPlaces.enter(_session, &"choyin.n_gate", GameContent.catalog().map(&"choyin.town").entry_spawn_id)
	await tree.process_frame
	_check(town != null and settled.quiet(), "乔阴 by day is quiet")
	CrimeRecord.add_thief(_state, 1) # TEST-ONLY
	_check(not settled.quiet(), "not to one the constables want")
	CrimeRecord.add_thief(_state, -1)
	var garden: WorldMapController = MapPlaces.enter(_session, &"imperial.garden", &"imperial.garden.lanes_arrival")
	await tree.process_frame
	_check(garden != null and settled.quiet(), "the palace garden by day")
	_session.wait_until_phase([&"night"])
	_check(not settled.quiet(), "not while the night watch walks it")


## 打坐 to a maximum named, then with none named to the bottleneck.
func _test_exercise() -> void:
	_state.skills.set_raw_level(&"force", 5) # TEST-ONLY
	_state.skills.set_raw_level(&"fonxanforce", 1)
	_state.skills.map_skill(&"force", &"fonxanforce")
	_state.recovery.inner_force.maximum = 30
	_state.recovery.inner_force.current = 0
	_ready_for(&"sword", 15, 0)
	var run := PlayerTrainingRun.cultivate(_session, TrainingRun.Kind.EXERCISE, 30)
	run.training.target_maximum = 35
	while run.step():
		pass
	_check(_state.recovery.inner_force.maximum == 35 and run.training.stop == TrainingRun.Stop.MAXIMUM_UP, "to the maximum named: %d" % _state.recovery.inner_force.maximum)
	var lines: Array[String] = ColoredLine.texts(run.finish())
	_check(lines.count("你的内力增强了！") == 1, "its line once: %s" % [lines])
	var on := PlayerTrainingRun.cultivate(_session, TrainingRun.Kind.EXERCISE, 30)
	while on.step():
		pass
	on.finish()
	var cap: int = CultivationService.exercise_cap(_state, _session.martial_arts().apply_modifier(&"force"))
	_check(_state.recovery.inner_force.maximum == cap and on.training.stop in [TrainingRun.Stop.BOTTLENECK, TrainingRun.Stop.NO_GAIN], "with none named to the bottleneck %d: %d, stop %d" % [cap, _state.recovery.inner_force.maximum, on.training.stop])


## 跟着练: the same run watched stops at a level and rests in the world.
func _test_watched() -> void:
	_ready_for(&"sword", 15, 400)
	var run := PlayerTrainingRun.learn(_session, _school, &"sword")
	run.settles = false
	while run.step() and not run.resting():
		pass
	_check(run.resting(), "it rests in the world")
	run.cancel()
	run.finish()
	_ready_for(&"sword", 15, 400)
	_state.skills.set_learned_progress(&"sword", 256) # TEST-ONLY: the next lesson brings 16
	var level := PlayerTrainingRun.learn(_session, _school, &"sword")
	level.settles = false
	# 练完是歇好的: over at the level, it rests in the world before it is told.
	_check(level.step() and level.resting() and level.training.stop == TrainingRun.Stop.LEVEL_UP and level.training.steps == 1, "a level ends it, and it rests")
	level.finish()


## 练习 (练功 二; DECISIONS「练习快结算」): settled, it goes through the levels to the one aimed at, at
## most as high as the basic skill; as many practices as the estimate counted; no potential; at the
## basic skill's level it only fills that level's progress, as before; watched, a level ends it.
func _test_practice() -> void:
	var pacing: PacingDefinition = GameContent.catalog().pacing()
	var policy: PracticePolicy = GameContent.catalog().skill(&"liuh-ken").practice_policy()
	_practice_from(20, 12)
	# practice.c: 20 / 5 + 1 a time; improve_skill(): the level once the progress is over 13 * 13.
	var one: PracticeEstimate = PracticeEstimate.of(_state, &"unarmed", 13, policy, 100, pacing)
	_check(one.level == 13 and one.count == 34 and one.short_of.is_empty(), "34 practices of 5 to pass 169: %d" % one.count)
	var far: PracticeEstimate = PracticeEstimate.of(_state, &"unarmed", 99, policy, 100, pacing)
	_check(far.level == 20 and far.count > 400 and far.minutes > 0, "no further than the basic skill: level %d, %d practices, %d minutes" % [far.level, far.count, far.minutes])
	_check(PracticeEstimate.of(_state, &"unarmed", 13, policy, 150, pacing).count < one.count, "fewer where the place helps")
	var spirituality: int = _state.attributes.spirituality
	_state.attributes.spirituality = _state.skills.learned_skill_ids().size() - 2 # TEST-ONLY: improve_skill() halves it
	var shared: PracticeEstimate = PracticeEstimate.of(_state, &"unarmed", 13, policy, 100, pacing)
	_check(shared.count == 85, "improve_skill()'s share: 2 a time, 85 practices to pass 169 (%d)" % shared.count)
	var before: int = _state.skills.learned_progress(&"liuh-ken")
	_session.martial_arts().practice(&"unarmed", true)
	_check(_state.skills.learned_progress(&"liuh-ken") - before == 2, "as the practice itself adds")
	# A skill with no learning-progress entry (a death took it): improve_skill() counts the skills
	# before it adds this one's, so the first practice is shared among one fewer.
	_practice_from(20, 12)
	_state.skills._learned_progress.erase(&"liuh-ken") # TEST-ONLY: as apply_death_penalty() leaves it
	_state.attributes.spirituality = _state.skills.learned_skill_ids().size() - 1
	var bare: PracticeEstimate = PracticeEstimate.of(_state, &"unarmed", 13, policy, 100, pacing)
	var bare_run: PlayerTrainingRun = _practise(13)
	_check(bare.count == 84 and bare_run.training.steps == bare.count and _state.skills.raw_level(&"liuh-ken") == 13, "no entry yet: one practice of 5, then 2 a time — %d counted, %d practised" % [bare.count, bare_run.training.steps])
	_state.attributes.spirituality = spirituality
	_practice_from(20, 12)
	var two: PracticeEstimate = PracticeEstimate.of(_state, &"unarmed", 14, policy, 100, pacing)
	var near: PlayerTrainingRun = _practise(14)
	var lines: Array[String] = ColoredLine.texts(near.lines)
	_check(_state.skills.raw_level(&"liuh-ken") == 14 and near.training.stop == TrainingRun.Stop.TARGET and near.training.steps == two.count, "to the level named in the practices counted: %d, %d of %d" % [_state.skills.raw_level(&"liuh-ken"), near.training.steps, two.count])
	_check(near.training.rests > 0 and _state.progression.potential_spent == 0 and _state.recovery.water == 400, "with rests of its own, no potential, fed at the school: %d rests" % near.training.rests)
	_check(lines[0].begins_with("你练习柳家拳 %d 次（其间歇了 %d 回，共" % [two.count, near.training.rests]) and lines[0].contains("茶饭都在师门）：柳家拳 12→14 级，气 -%d" % (two.count * 30)) and lines.count("你的「柳家拳」进步了！") == 1 and lines[-1] == "「柳家拳」到 14 级了，收手。", "told once: %s" % [lines])
	var all: PlayerTrainingRun = _practise(20)
	_check(_state.skills.raw_level(&"liuh-ken") == 20 and all.training.stop == TrainingRun.Stop.TARGET and ColoredLine.texts(all.lines)[-1] == "「柳家拳」到 20 级了，和基本拳脚一样高。再往上，得先把基本拳脚学上去。", "as high as the basic skill: %s" % [ColoredLine.texts(all.lines)])
	var more: PlayerTrainingRun = _practise(0)
	_check(_state.skills.raw_level(&"liuh-ken") == 20 and more.training.stop == TrainingRun.Stop.PROGRESS_FULL and _state.skills.learned_progress(&"liuh-ken") > 441, "there it fills the level's progress and stops: %d" % _state.skills.learned_progress(&"liuh-ken"))
	_practice_from(20, 12)
	var open: PlayerTrainingRun = _practise(0)
	_check(_state.skills.raw_level(&"liuh-ken") == 20 and open.training.stop == TrainingRun.Stop.PROGRESS_FULL, "with no level named: as far as practice goes")
	_practice_from(20, 12)
	_state.skills.set_learned_progress(&"liuh-ken", 165) # TEST-ONLY: the next practice brings 13
	var watched := PlayerTrainingRun.practice(_session, &"unarmed")
	watched.settles = false
	_check(not watched.step() and watched.training.stop == TrainingRun.Stop.LEVEL_UP, "跟着练: a level ends it")
	watched.finish()
	# 内力 short is not a rest's to mend: 倒乱七星步 says so and the run ends there.
	_state.skills.set_raw_level(&"dodge", 20) # TEST-ONLY
	_state.skills.set_raw_level(&"chaos-steps", 5)
	_state.skills.map_skill(&"dodge", &"chaos-steps")
	_state.recovery.inner_force.maximum = 200
	_state.recovery.inner_force.current = 2
	var dry := PlayerTrainingRun.practice(_session, &"dodge")
	_check(not dry.step() and not dry.resting() and dry.training.stop == TrainingRun.Stop.REFUSED and dry.training.steps == 0, "no 内力: refused, no rest")
	_check(ColoredLine.texts(dry.finish()) == ["你的气或内力不够，不能练倒乱七星步法。"], "its own line: %s" % [ColoredLine.texts(dry.lines)])
	_check(PracticeOffer.through(_state, GameContent.catalog(), &"dodge", _session.martial_arts().preview_practice(&"dodge"), 100) == null, "and nothing to offer on a slip")
	# 内力 for some of the way only (倒乱七星步 takes 3 a practice): the offer stops where it gives out,
	# the count to there is exact, and one level more is refused on the way.
	_state.skills.set_learned_progress(&"chaos-steps", 0)
	_state.recovery.inner_force.current = 100
	var offer: PracticeOffer = PracticeOffer.through(_state, GameContent.catalog(), &"dodge", _session.martial_arts().preview_practice(&"dodge"), 100)
	_check(offer != null and offer.short_of == &"force" and offer.level == 5 and offer.basic == 20 and offer.ceiling > 5 and offer.ceiling < 20, "内力 100: offered part of the way (%s)" % ["none" if offer == null else "to %d" % offer.ceiling])
	if offer != null:
		var paid: PracticeEstimate = offer.estimate(offer.ceiling)
		_check(paid.short_of.is_empty() and paid.count <= 33 and offer.estimate(offer.ceiling + 1).level == offer.ceiling, "33 practices paid for: %d to level %d, not one level more" % [paid.count, offer.ceiling])
		var paper := TrainingSlip.new()
		_check(paper.practice_bound(offer, "基本轻功") == "内力只够练到 %d 级" % offer.ceiling, "the slip says what holds it")
		paper.free()
		var part := PlayerTrainingRun.practice(_session, &"dodge")
		part.training.target_level = offer.ceiling
		while part.step():
			if part.resting():
				part.cancel()
		part.finish()
		_check(part.training.stop == TrainingRun.Stop.TARGET and part.training.steps == paid.count and _state.skills.raw_level(&"chaos-steps") == offer.ceiling, "run to there in the practices counted: %d of %d, stop %d" % [part.training.steps, paid.count, part.training.stop])
	# A run asked on a teacher's page keeps that teacher where they stand while its rests are settled.
	var beside := PlayerTrainingRun.practice(_session, &"dodge")
	_check(beside.teacher_id() == &"", "a run of the player's own keeps nobody")
	beside.beside_id = &"test.teacher"
	_check(beside.teacher_id() == &"test.teacher", "beside_id is who a settled rest keeps in place")
	_state.skills.map_skill(&"dodge", &"")


## The 武学 page: 连续练习 asks first on the card; 算了 goes back; 练 runs to the level chosen.
func _test_practice_page(tree: SceneTree) -> void:
	_practice_from(20, 12)
	_hud.open_martial_arts()
	await tree.process_frame
	var page: MartialArtsPage = _hud.martial_arts_page()
	var slip: TrainingSlip = page.slip
	var button: Button = page.buttons["practice_run:unarmed"]
	button.pressed.emit()
	await tree.process_frame
	_check(slip.is_visible_in_tree() and not page.progress.running() and not page.card_actions.visible and slip.go_button.has_focus(), "asked first, on the card")
	_check(not slip.budget.visible and not slip.budget_text.visible and int(slip.target.value) == 20 and int(slip.target.min_value) == 13, "how far only, the furthest first: %d from %d" % [int(slip.target.value), int(slip.target.min_value)])
	_check(slip.heading.text == "「柳家拳」12 级，练习不花潜能" and slip.estimate_text.text.begins_with("要练 ") and slip.estimate_text.text.contains(" 次，连练带歇约") and slip.bound_text.text == "练习可练到 20 级（基本拳脚的等级）", "said: %s / %s / %s" % [slip.heading.text, slip.estimate_text.text, slip.bound_text.text])
	slip.target.value = 13
	_check(slip.target_text.text == "练到 13 级" and slip.estimate_text.text.begins_with("要练 34 次"), "told anew: %s / %s" % [slip.target_text.text, slip.estimate_text.text])
	page.set_compact(true)
	_check(page.sheet_open() and slip.is_visible_in_tree() and slip.go_button.has_focus() and int(slip.target.value) == 13, "shrinking keeps the practice offer and the chosen level on the sheet")
	page.set_compact(false)
	slip.cancel()
	await tree.process_frame
	_check(not slip.visible and page.card_actions.visible and button.has_focus() and _state.skills.learned_progress(&"liuh-ken") == 0, "算了: back on the card, nothing practised")
	button.pressed.emit()
	slip.target.value = 13
	slip.go_button.pressed.emit()
	_check(not slip.visible and not page.progress.running() and _state.skills.raw_level(&"liuh-ken") == 13 and page.card_actions.visible, "练: done at once with no show asked for")
	_check(page.feedback.text.contains("「柳家拳」到 13 级了，收手。"), "the page says it: %s" % page.feedback.text)
	# At the basic skill's level there is nothing to ask: the run fills the progress, as before.
	_state.skills.set_raw_level(&"liuh-ken", 20) # TEST-ONLY
	_state.skills.set_learned_progress(&"liuh-ken", 0)
	page.refresh()
	page.buttons["practice_run:unarmed"].pressed.emit()
	_check(not slip.visible and _state.skills.learned_progress(&"liuh-ken") > 441, "nothing to choose: it runs")
	# Leaving the page puts the slip away.
	_practice_from(20, 12)
	page.refresh()
	page.buttons["practice_run:unarmed"].pressed.emit()
	_check(slip.visible, "asked again")
	_hud.dismiss_current_panel()
	await tree.process_frame
	_check(not slip.visible, "the page closed: the slip with it")


## At the teacher's: the slip before 请教 a skill practice raises offers 改成练习, and the same slip
## then asks how far; the practice runs there and the page says what it came to.
func _test_swap(tree: SceneTree) -> void:
	_practice_from(20, 12)
	_state.progression.potential = 300 # TEST-ONLY
	_school.interact()
	await tree.process_frame
	var panel: TeacherPanel = _school.ui
	var slip: TrainingSlip = panel.slip
	var folded: bool = not panel.learn_buttons[&"liuh-ken"].is_visible_in_tree()
	if folded:
		panel.own_row.pressed.emit()
	panel.run_buttons[&"sword"].pressed.emit()
	_check(slip.visible and not slip.swap_button.visible, "a basic skill: lessons only")
	slip.cancel()
	panel.run_buttons[&"liuh-ken"].pressed.emit()
	await tree.process_frame
	_check(slip.is_visible_in_tree() and slip.swap_button.is_visible_in_tree() and slip.swap_button.text == "改成练习（到 20 级，不花潜能）" and slip.swap_button.tooltip_text == "练习最多练到和基本拳脚一样高。", "柳家拳 can be practised: offered: %s" % slip.swap_button.text)
	slip.swap_button.pressed.emit()
	_check(slip.visible and slip.heading.text == "「柳家拳」12 级，练习不花潜能" and not slip.budget.visible and not slip.swap_button.visible and int(slip.target.value) == 20, "改成练习: the slip asks how far: %s" % slip.heading.text)
	_check(slip.bound_text.text == "练习可练到 20 级（基本拳脚的等级）" and slip.estimate_text.text.begins_with("要练 "), "and what it comes to: %s / %s" % [slip.bound_text.text, slip.estimate_text.text])
	slip.target.value = 13
	slip.go_button.pressed.emit()
	_check(not slip.visible and not panel.progress.running() and _state.skills.raw_level(&"liuh-ken") == 13 and _state.progression.potential_spent == 0, "练: practised to 13, no potential spent")
	_check(panel.feedback.text.contains("你练习柳家拳 34 次") and panel.feedback.text.contains("「柳家拳」到 13 级了，收手。"), "the page says it: %s" % panel.feedback.text)
	# Asked about lessons again, the slip is 请教's again.
	panel.run_buttons[&"liuh-ken"].pressed.emit()
	_check(slip.visible and slip.budget.visible and slip.swap_button.visible and slip.heading.text == "「柳家拳」13 级，可用潜能 300 点", "请教's slip again: %s" % slip.heading.text)
	slip.target.value = 14
	slip.go_button.pressed.emit()
	_check(_state.skills.raw_level(&"liuh-ken") == 14 and _state.progression.potential_spent > 0, "and its 练 is lessons")
	# 接着练习: lessons in the basic skill leave 柳家拳 behind it, and the page offers the practice.
	var follow: Button = panel.follow_button
	_check(follow.is_visible_in_tree() and follow.text == "接着练习柳家拳" and follow.has_focus(), "after the lessons, 接着练习 has the focus: %s" % follow.text)
	_check(panel.feedback.text.begins_with("柳淳风说道：「柳家拳」你自己就能练到 20 级。把潜能留给别的功夫吧。"), "the master points out the free practice: %s" % panel.feedback.text)
	_check(follow.tooltip_text == "「柳家拳」可以练到 20 级（基本拳脚的等级），练习不花潜能。", "and says how far: %s" % follow.tooltip_text)
	# Both entrances offer the same practice. Cancelling returns to the one we took.
	var repeat_lesson: Button = panel.run_buttons[&"liuh-ken"]
	repeat_lesson.grab_focus()
	repeat_lesson.pressed.emit()
	slip.swap_button.pressed.emit()
	_check(slip.is_visible_in_tree() and not slip.budget.visible, "改成练习 while 接着练习 offers the same skill")
	slip.cancel()
	await tree.process_frame
	_check(repeat_lesson.has_focus(), "算了 after 改成练习: back on 连续请教, even with 接着练习 available")
	# 歇到回满 opens the page again: the 接着练习 that stood beside it is still there.
	panel._reopen()
	await tree.process_frame
	_check(panel.panel.visible and follow.is_visible_in_tree() and follow.text == "接着练习柳家拳", "after a rest the page still offers it")
	var spent: int = _state.progression.potential_spent
	follow.pressed.emit()
	_check(slip.is_visible_in_tree() and not follow.visible and slip.heading.text == "「柳家拳」14 级，练习不花潜能" and not slip.budget.visible, "it asks how far on the slip: %s" % slip.heading.text)
	slip.cancel()
	await tree.process_frame
	_check(not slip.visible and follow.is_visible_in_tree() and follow.has_focus(), "算了: back on 接着练习")
	follow.pressed.emit()
	slip.target.value = 16
	slip.go_button.pressed.emit()
	_check(_state.skills.raw_level(&"liuh-ken") == 16 and _state.progression.potential_spent == spent and panel.feedback.text.contains("「柳家拳」到 16 级了，收手。") and follow.visible, "练: to 16 for nothing, and still offered: %s" % panel.feedback.text)
	follow.pressed.emit()
	slip.go_button.pressed.emit()
	_check(_state.skills.raw_level(&"liuh-ken") == 20 and not follow.visible and panel.feedback.text.contains("和基本拳脚一样高"), "to the basic skill's level: nothing left to offer: %s" % panel.feedback.text)
	# A lesson in the basic skill itself: the art enabled on it is the one to practise.
	_state.skills.set_raw_level(&"unarmed", 24) # TEST-ONLY
	_state.skills.set_learned_progress(&"unarmed", 0) # TEST-ONLY
	_state.essence.current = _state.essence.maximum # TEST-ONLY
	panel.learn_buttons[&"unarmed"].pressed.emit()
	await tree.process_frame
	_check(not panel.feedback.text.contains("把潜能留给别的功夫"), "the same master does not nag")
	_check(follow.is_visible_in_tree() and follow.text == "接着练习柳家拳" and follow.tooltip_text.contains("24 级"), "请教 基本拳脚: 柳家拳 offered: %s / %s" % [follow.text, follow.tooltip_text])
	# Looking at a different skill's slip is not a lesson in it.
	panel.run_buttons[&"sword"].pressed.emit()
	_check(slip.is_visible_in_tree() and slip.budget.visible, "the sword lesson is still only an offer")
	slip.cancel()
	panel._reopen()
	await tree.process_frame
	_check(follow.is_visible_in_tree() and follow.text == "接着练习柳家拳", "after a rest: cancelling a sword lesson kept the practice from 基本拳脚")
	# Not enabled: practice.c would refuse, nothing is offered.
	for use_id: StringName in [&"unarmed", &"parry"]:
		_state.skills.unmap_skill(use_id) # TEST-ONLY
	panel.run_buttons[&"liuh-ken"].pressed.emit()
	_check(slip.visible and not slip.swap_button.visible, "not enabled: no offer")
	slip.cancel()
	if folded:
		panel.own_row.pressed.emit()
	panel.close_panel()
	await tree.process_frame


## TEST-ONLY: 柳家拳 at `special` enabled on 基本拳脚 at `basic`, rested, fed.
func _practice_from(basic: int, special: int) -> void:
	_ready_for(&"unarmed", basic, 50)
	_state.skills.set_raw_level(&"liuh-ken", special)
	_state.skills.set_learned_progress(&"liuh-ken", 0)
	_state.skills.map_skill(&"unarmed", &"liuh-ken")


func _practise(target: int) -> PlayerTrainingRun:
	var run := PlayerTrainingRun.practice(_session, &"unarmed")
	run.training.target_level = target
	while run.step():
		_check_once(not run.resting(), "never left resting in the world here")
		if run.resting():
			run.cancel()
	run.finish()
	return run


## The slip on the page: B goes back with nothing spent; 练 runs to what was chosen.
func _test_slip(tree: SceneTree) -> void:
	_ready_for(&"sword", 12, 300)
	_school.interact()
	await tree.process_frame
	var panel: TeacherPanel = _school.ui
	# 修炼帖: the skills' lines wait under 「我自己分」 where roads are open.
	if panel.roads_shown():
		panel.toggle_own()
	panel.run_buttons[&"sword"].pressed.emit()
	await tree.process_frame
	var slip: TrainingSlip = panel.slip
	_check(slip.is_visible_in_tree() and not panel.progress.running() and _state.progression.potential_spent == 0, "asked first, nothing spent")
	_check(not panel.learn_buttons[&"sword"].is_visible_in_tree() and slip.go_button.has_focus(), "the slip has the page")
	_check(int(slip.target.value) == 15 and int(slip.budget.value) == 300, "offered: the next fives' level, all the potential at most: %d, %d" % [int(slip.target.value), int(slip.budget.value)])
	_check(slip.heading.text == "「基本剑法」12 级，可用潜能 300 点" and slip.estimate_text.text.begins_with("到 15 级，花 "), "said: %s / %s" % [slip.heading.text, slip.estimate_text.text])
	slip.budget.value = 2
	_check(slip.budget_text.text == "最多花 2 点潜能，至少留 298 点" and slip.estimate_text.text == "到 12 级，花 2 点潜能。", "told anew: %s / %s" % [slip.budget_text.text, slip.estimate_text.text])
	_check(slip.estimate_text.theme_type_variation == &"WarningLabel", "the budget falls short of the target")
	slip.budget.value = 300
	_check(slip.estimate_text.theme_type_variation != &"WarningLabel", "a sufficient budget clears the warning")
	slip.cancel()
	await tree.process_frame
	_check(not slip.visible and panel.learn_buttons[&"sword"].is_visible_in_tree() and panel.run_buttons[&"sword"].has_focus() and _state.progression.potential_spent == 0, "算了: back on the page, nothing spent")
	panel.run_buttons[&"sword"].pressed.emit()
	slip.target.value = 14
	# DECISIONS「请教的价钱是准的」: the number on the slip is the number spent.
	var price := RegEx.create_from_string("^到 14 级，花 (\\d+) 点潜能。$").search(slip.estimate_text.text)
	slip.go_button.pressed.emit()
	_check(not panel.progress.running() and _state.skills.raw_level(&"sword") == 14, "练: done at once with no show asked for")
	_check(price != null and int(price.get_string(1)) == _state.progression.potential_spent and RestRules.rested(_state), "what the slip said is what was spent, and the run ends rested: %s, %d spent" % [slip.estimate_text.text, _state.progression.potential_spent])
	var translation: Translation = PseudoLocale.translation()
	var locale: String = TranslationServer.get_locale()
	TranslationServer.add_translation(translation)
	TranslationServer.set_locale(PseudoLocale.CODE)
	# A change of language closes the windows.
	_school.interact()
	await tree.process_frame
	panel.run_buttons[&"sword"].pressed.emit()
	for label: Label in [slip.heading, slip.target_text, slip.budget_text, slip.estimate_text, slip.estimate_details, slip.bound_text]:
		_check(PseudoLocale.untranslated(label.text).is_empty(), "the slip is translated: %s" % label.text)
	slip.go_button.pressed.emit()
	for line: String in ColoredLine.texts(_school.last_colored):
		_check(PseudoLocale.untranslated(line).is_empty(), "the run's lines are translated: %s" % line)
	TranslationServer.set_locale(locale)
	TranslationServer.remove_translation(translation)
	panel.close_panel()
	await tree.process_frame


## The show: the steps are done in a few frames, the lines come after about the feel's time, once;
## 跳过 cuts it short and changes nothing.
func _test_show(tree: SceneTree) -> void:
	TestFeel.use()
	_ready_for(&"sword", 12, 300)
	_school.interact()
	await tree.process_frame
	var panel: TeacherPanel = _school.ui
	panel.run_buttons[&"sword"].pressed.emit()
	panel.slip.target.value = 14
	panel.slip.go_button.pressed.emit()
	var moments: GrowthMoments = _hud.growth_moments
	var shown: float = 0.0
	var held: bool = false
	while panel.progress.running() and shown < 10.0:
		await tree.process_frame
		shown += panel.get_process_delta_time() if panel.get_process_delta_time() > 0.0 else 1.0 / 60.0
		held = held or moments.held
	_check(_state.skills.raw_level(&"sword") == 14 and shown > 1.5 and shown < 3.0, "shown about two seconds: %.2f" % shown)
	_check(held and not moments.held, "the gains waited for their moment")
	_ready_for(&"sword", 12, 300)
	panel.run_buttons[&"sword"].pressed.emit()
	panel.slip.go_button.pressed.emit()
	var frames: int = 0
	while panel.progress._done_at < 0.0 and frames < 600:
		await tree.process_frame
		frames += 1
	var spent: int = _state.progression.potential_spent
	panel.progress.stop()
	_check(not panel.progress.running() and panel.progress.last_stop == TrainingRun.Stop.TARGET and _state.progression.potential_spent == spent and _state.skills.raw_level(&"sword") == 15, "跳过: the run's own end, at once")
	panel.close_panel()
	await tree.process_frame
	TestFeel.restore()


func _run(target: int, budget: int) -> PlayerTrainingRun:
	var run := PlayerTrainingRun.learn(_session, _school, &"sword")
	run.training.target_level = target
	run.training.budget = budget
	while run.step():
		_check_once(not run.resting(), "never left resting in the world here")
		if run.resting():
			run.cancel()
	run.finish()
	return run


func _estimate(target: int, budget: int) -> LearnEstimate:
	var cost: int = LearnService.base_essence_cost(_school.npc.character_state.attributes.intelligence, _state.attributes.intelligence)
	return LearnEstimate.of(_state, &"sword", cost, target, budget, GameContent.catalog().pacing())


## The stream a lesson draws from, where it stands.
func _lesson_stream() -> int:
	return _session.world_interaction_random_source().capture_random_state().state


func _ready_for(skill_id: StringName, level: int, potential: int) -> void:
	_state.skills.set_raw_level(skill_id, level) # TEST-ONLY, all of it
	_state.skills.set_learned_progress(skill_id, 0)
	for resource: CharacterResourceState in [_state.essence, _state.vitality, _state.spirit]:
		resource.effective = resource.maximum
		resource.current = resource.maximum
	var teacher: CharacterState = _school.npc.character_state
	teacher.spirit.current = teacher.spirit.maximum
	_state.progression.potential = potential
	_state.progression.potential_spent = 0
	_state.progression.combat_experience = 4000
	_state.recovery.water = 400
	_state.recovery.food = 400


func _enter_school(tree: SceneTree) -> void:
	# As Work.create_session(), the rests' heart beats seeded too.
	_session = (load("res://scenes/world/oldpine/oldpine_world_session.tscn") as PackedScene).instantiate()
	_session.configure_source_entry("雪工", CharacterState.GENDER_FEMALE)
	_session.deterministic_combat_seed = true
	_session.deterministic_npc_seed = true
	_session.deterministic_world_interaction_seed = true
	_session.configure_recovery_random_source(GodotRecoveryCadenceRandomSource.new(7, true))
	tree.root.add_child(_session)
	await tree.process_frame
	for _step: int in range(400):
		MapRoute.press_toward(_session.active_map().runtime_player_body(), Vector2.RIGHT)
		await tree.physics_frame
		if _session.active_map_id() == &"snow.outdoor":
			break
	MapPlaces.release()
	await tree.physics_frame
	_session.set_process(false)
	_player = _session.player_runtime()
	_state = _player.state
	_hud = _session.shared_ui()
	var map: WorldMapController = MapPlaces.enter(_session, &"snow.schoolhall", &"snow.schoolhall.master.1")
	var marker: WorldSpawnMarker2D = map.resolve_spawn_marker(&"snow.schoolhall.master.1")
	for offset: Vector2 in [Vector2(0, 48), Vector2(48, 0), Vector2(-48, 0), Vector2(0, -48), Vector2(40, 40), Vector2(-40, 40)]:
		if MapPlacementValidator.is_valid_character_position(map, &"snow.schoolhall", marker.global_position + offset):
			map.runtime_player_body().global_position = marker.global_position + offset
			_player.set_world_location(map.location_for_zone(&"snow.schoolhall"))
			break
	await tree.physics_frame
	await tree.process_frame
	await tree.process_frame
	_school = map.service(SCHOOL) as TeacherService
	_school.request_apprentice()
	_hud.life_overlay.go_on()


func _leave(tree: SceneTree) -> void:
	_session.free()
	await tree.process_frame


## Counted once however often it is asked.
func _check_once(ok: bool, label: String) -> void:
	if not ok and not _failures.has("training settle: " + label):
		_failures.append("training settle: " + label)


func _check(ok: bool, label: String) -> bool:
	_count += 1
	if not ok:
		_failures.append("training settle: " + label)
	return ok
