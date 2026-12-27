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
	_test_exercise_time()
	_test_watched()
	_test_practice()
	await _test_practice_page(tree)
	_test_practice_time()
	_test_wounded_time()
	_test_other_sittings()
	_test_parched_board()
	await _test_last_rest_cut_short(tree)
	await _test_page_supplies(tree)
	await _test_parched_sitting(tree)
	await _test_next_steps(tree)
	await _test_art_plates(tree)
	await _test_plates(tree)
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
	var run := PlayerTrainingRun.cultivate(_session, TrainingRun.Kind.EXERCISE, _bottleneck())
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
	var run := PlayerTrainingRun.cultivate(_session, TrainingRun.Kind.EXERCISE, _bottleneck())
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


func _bottleneck() -> int:
	return _session.martial_arts().cultivation_offer(TrainingRun.Kind.EXERCISE).cap


## 打坐 (请教一页 三; DECISIONS「打坐的气由游戏挑」): to a maximum named, to the bottleneck, and the 内力
## filled up past it — by the commands themselves, as many sittings and as much 气 as told beforehand.
func _test_exercise() -> void:
	_sitting(30)
	var arts: PlayerMartialArts = _session.martial_arts()
	var kind: TrainingRun.Kind = TrainingRun.Kind.EXERCISE
	var offer: CultivationOffer = arts.cultivation_offer(kind)
	_check(offer.fed and offer.rests and offer.cap == 50 and offer.maximum == 30, "at the school: fed, it rests by itself, the bottleneck at 50 (%d)" % offer.cap)
	var told: CultivationEstimate = offer.estimate(35)
	var run := PlayerTrainingRun.cultivate(_session, kind, 35)
	while run.step():
		_check_once(not run.resting(), "settled: never left resting in the world here")
	_check(_state.recovery.inner_force.maximum == 35 and run.training.stop == TrainingRun.Stop.TARGET and run.gained(), "to the maximum named: %d" % _state.recovery.inner_force.maximum)
	_check([told.maximum, told.sittings, told.rests] == [35, run.training.steps, run.training.rests], "as told: %d sittings and %d rests, told %d and %d" % [run.training.steps, run.training.rests, told.sittings, told.rests])
	var lines: Array[String] = ColoredLine.texts(run.finish())
	_check(lines.count("你的内力增强了！") == 1 and lines[0].contains("内力上限 30→35") and lines[-1] == "内力上限到 35 了，收手。", "its line once: %s" % [lines])
	var on := PlayerTrainingRun.cultivate(_session, kind, 90)
	while on.step():
		pass
	lines = ColoredLine.texts(on.finish())
	_check(_state.recovery.inner_force.maximum == 50 and on.training.stop == TrainingRun.Stop.TARGET and lines[-1] == "内力上限到 50 了，眼下只能到这里。再往上，得先把基本内功学上去。", "past the bottleneck: as far as that, and why: %s" % [lines])
	told = arts.cultivation_offer(kind).estimate(CultivationOffer.FILL)
	var had: int = _state.recovery.inner_force.current
	var fill := PlayerTrainingRun.cultivate(_session, kind, CultivationOffer.FILL)
	while fill.step():
		pass
	lines = ColoredLine.texts(fill.finish())
	var has: int = _state.recovery.inner_force.current
	_check(_state.recovery.inner_force.maximum == 50 and has > 90 and has <= 100 and has == told.current and not fill.gained(), "filled up past the maximum, which stays: %d, told %d" % [has, told.current])
	_check(lines[0].contains("：内力 %d→%d。" % [had, has]) and lines[-1] == "内力蓄到 %d 了（上限 50），收手。" % has, "and says so: %s" % [lines])
	# 自动歇 off: what is at hand is used up, then exercise.c's own refusal.
	_sitting(30)
	var bare := PlayerTrainingRun.cultivate(_session, kind, 50)
	bare.auto_rest = false
	while bare.step():
		pass
	lines = ColoredLine.texts(bare.finish())
	_check(bare.training.steps > 1 and bare.training.rests == 0 and _state.vitality.current < 30 and lines[-1] == "你现在的气太少了，无法产生内息运行全身经脉。", "no rest to take: %d sittings, 气 %d left: %s" % [bare.training.steps, _state.vitality.current, lines])
	# Where something is wanting before a sitting at all there is no way to look at: what is said is what.
	_check(arts.cultivation_offer(TrainingRun.Kind.MEDITATE) == null and not arts.cultivation_hint(CultivationLines.BASICS[TrainingRun.Kind.MEDITATE]).is_empty(), "no 基本咒文: no 冥思, and why: %s" % arts.cultivation_hint(CultivationLines.BASICS[TrainingRun.Kind.MEDITATE]))


## The time told beforehand is the time it takes, within half a 时辰 on average: the run beside the
## master with the rest it ends with, over twelve of them.
func _test_exercise_time() -> void:
	_sitting(30)
	var offer: CultivationOffer = _session.martial_arts().cultivation_offer(TrainingRun.Kind.EXERCISE)
	offer.ends_rested = true
	var told: CultivationEstimate = offer.estimate(50)
	var minutes: int = 0
	var rested: bool = true
	for round: int in 12:
		_sitting(30)
		var run := PlayerTrainingRun.cultivate(_session, TrainingRun.Kind.EXERCISE, 50)
		run.beside_id = _school.npc.character_id
		while run.step():
			pass
		run.finish()
		minutes += run.training.rest_minutes
		rested = rested and RestRules.rested(_state) and run.training.steps == told.sittings
	_check(told.maximum == 50 and rested and absf(minutes / 12.0 - told.minutes) < 60.0, "about as long as told: %.0f minutes, told %d" % [minutes / 12.0, told.minutes])


## A student of 基本内功 5 and 封山派心法 1 with a maximum 内力 of `most`, all whole.
func _sitting(most: int) -> void:
	_state.skills.set_raw_level(&"force", 5) # TEST-ONLY
	_state.skills.set_raw_level(&"fonxanforce", 1)
	_state.skills.map_skill(&"force", &"fonxanforce")
	_state.recovery.inner_force.maximum = most
	_state.recovery.inner_force.current = 0
	_ready_for(&"sword", 15, 0)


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
	# 内力 short with nothing to rest for: 倒乱七星步 says so and the run ends there.
	_ready_for(&"dodge", 20, 50) # TEST-ONLY
	_state.skills.set_raw_level(&"chaos-steps", 5)
	_state.skills.map_skill(&"dodge", &"chaos-steps")
	_state.recovery.inner_force.maximum = 200
	_state.recovery.inner_force.current = 2
	var dry := PlayerTrainingRun.practice(_session, &"dodge")
	_check(not dry.step() and not dry.resting() and dry.training.stop == TrainingRun.Stop.REFUSED and dry.training.steps == 0 and dry.training.rests == 0, "no 内力, rested: refused, no rest")
	_check(ColoredLine.texts(dry.finish()) == ["你的气或内力不够，不能练倒乱七星步法。"], "its own line: %s" % [ColoredLine.texts(dry.lines)])
	_check(PracticeOffer.through(_state, GameContent.catalog(), &"dodge", _session.martial_arts().preview_practice(&"dodge"), 100, PracticeEstimate.Rests.FED) == null, "and nothing to offer")
	# 歇的时候内力也回来: tired as well, where the rest brings it back (at the school, which feeds it;
	# or while the player's own water and food last), the run rests first, and what the rest brought
	# back of the 内力 (基本内功 / 2 a beat, heal_up()) pays the practices after it: by oneself in the
	# hall (请教一页 三) as beside the teacher.
	_state.skills.set_raw_level(&"force", 10) # TEST-ONLY
	_state.vitality.current = 40
	_state.skills.set_learned_progress(&"chaos-steps", 0)
	var alone := PlayerTrainingRun.practice(_session, &"dodge")
	alone.training.target_level = 6
	while alone.step():
		_check_once(not alone.resting(), "never left resting in the world here")
		if alone.resting():
			alone.cancel()
	alone.finish()
	_check(_session.school_feeds() and alone.training.stop == TrainingRun.Stop.TARGET and alone.training.rests > 0 and _state.skills.raw_level(&"chaos-steps") == 6, "内力 2 and 气 40 by oneself in the school's hall: rested, then practised to 6 (stop %d, %d rests)" % [alone.training.stop, alone.training.rests])
	_state.skills.set_raw_level(&"chaos-steps", 5) # TEST-ONLY: and again, beside the teacher
	_state.skills.set_learned_progress(&"chaos-steps", 0)
	_state.recovery.inner_force.current = 2
	_state.vitality.current = 40
	var mended := PlayerTrainingRun.practice(_session, &"dodge")
	mended.beside_id = _school.npc.character_id
	mended.training.target_level = 6
	while mended.step():
		_check_once(not mended.resting(), "never left resting in the world here")
		if mended.resting():
			mended.cancel()
	mended.finish()
	_check(mended.training.stop == TrainingRun.Stop.TARGET and mended.training.rests > 0 and _state.skills.raw_level(&"chaos-steps") == 6, "内力 2 and 气 40 at the school: rested, then practised to 6 (stop %d, %d rests, 内力 %d)" % [mended.training.stop, mended.training.rests, _state.recovery.inner_force.current])
	# Where the rest brings none back (no 基本内功), it rests once and says the same line.
	_state.skills.set_raw_level(&"force", 0) # TEST-ONLY
	_state.skills.set_raw_level(&"chaos-steps", 5)
	_state.skills.set_learned_progress(&"chaos-steps", 0)
	_state.recovery.inner_force.current = 2
	_state.vitality.current = 40
	var bare_store := PlayerTrainingRun.practice(_session, &"dodge")
	bare_store.beside_id = _school.npc.character_id
	bare_store.training.target_level = 6
	while bare_store.step():
		if bare_store.resting():
			bare_store.cancel()
	_check(bare_store.training.stop == TrainingRun.Stop.REFUSED and bare_store.training.steps == 0 and bare_store.training.rests == 1 and ColoredLine.texts(bare_store.finish()).has("你的气或内力不够，不能练倒乱七星步法。"), "no 基本内功: one rest, then its own line (stop %d, %d rests): %s" % [bare_store.training.stop, bare_store.training.rests, ColoredLine.texts(bare_store.lines)])
	_ready_for(&"dodge", 20, 50)
	_state.recovery.inner_force.current = 2
	# 内力 for some of the way only (倒乱七星步 takes 3 a practice): the offer stops where it gives out,
	# the count to there is exact, and one level more is refused on the way.
	_state.skills.set_learned_progress(&"chaos-steps", 0)
	_state.recovery.inner_force.current = 100
	var offer: PracticeOffer = PracticeOffer.through(_state, GameContent.catalog(), &"dodge", _session.martial_arts().preview_practice(&"dodge"), 100, PracticeEstimate.Rests.FED)
	_check(offer != null and offer.short_of == &"force" and offer.level == 5 and offer.basic == 20 and offer.ceiling > 5 and offer.ceiling < 20, "内力 100: offered part of the way (%s)" % ["none" if offer == null else "to %d" % offer.ceiling])
	if offer != null:
		var paid: PracticeEstimate = offer.estimate(offer.ceiling)
		_check(paid.short_of.is_empty() and paid.count <= 33 and offer.estimate(offer.ceiling + 1).level == offer.ceiling, "33 practices paid for: %d to level %d, not one level more" % [paid.count, offer.ceiling])
		_check(PracticeLines.note(offer, GameContent.catalog()) == "内力只够练到 %d 级" % offer.ceiling, "the line under its plate says what holds it: %s" % PracticeLines.note(offer, GameContent.catalog()))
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


## The 武学 page (请教一页 三; DECISIONS「一行一块牌」): one plate, saying how far and about how long;
## one press and it is that high, nothing asked in between, in the practices it had counted.
func _test_practice_page(tree: SceneTree) -> void:
	_practice_from(20, 12)
	_hud.open_martial_arts()
	await tree.process_frame
	var page: MartialArtsPage = _hud.martial_arts_page()
	var plate: MartialPlate = TestArts.practice(page, &"liuh-ken")
	var offer: PracticeOffer = _session.martial_arts().practice_offer(&"liuh-ken")
	_check(offer != null and offer.ceiling == 20 and offer.whole.count > 400 and offer.whole.minutes > 0, "as high as 基本拳脚: %s" % ["none" if offer == null else "%d in %d practices, %d minutes" % [offer.ceiling, offer.whole.count, offer.whole.minutes]])
	_check(TestArts.lit(plate) and plate.plate.text == "练到 20 级" and plate.time.text == RestLines.about(offer.whole.minutes) and plate.time.text.begins_with("约") and plate.note.text == "练习可练到 20 级（基本拳脚的等级）", "how far, how long and why no further: " + TestArts.words(plate))
	plate.plate.grab_focus()
	page.set_compact(true)
	page.open_sheet()
	_check(page.sheet_open() and plate.is_visible_in_tree() and plate.plate.has_focus() and plate.plate.text == "练到 20 级", "小屏: the same plate on the sheet, the focus on it")
	page.close_sheet()
	page.set_compact(false)
	_check(TestArts.press(plate) and not page.progress.running() and _state.skills.raw_level(&"liuh-ken") == 20, "pressed: done at once with no show asked for (%d)" % _state.skills.raw_level(&"liuh-ken"))
	var lines: Array[String] = ColoredLine.texts(_session.martial_arts().last_lines)
	_check(lines[0].begins_with("你练习柳家拳 %d 次（其间歇了 " % offer.whole.count) and page.feedback.text == "\n".join(lines) and lines.has("「柳家拳」到 20 级了，和基本拳脚一样高。再往上，得先把基本拳脚学上去。"), "in the practices counted, and the page says it: %s" % [lines])
	# As high as the basic skill: nothing to practise for, and why; the focus goes to what there is.
	_check(TestArts.dark(plate) and plate.plate.text == "练习" and not plate.time.visible and plate.note.text == "练习越不过基本拳脚：基本拳脚先往上，它才练得动", "and then: " + TestArts.words(plate))
	var focused: Control = page.get_viewport().gui_get_focus_owner()
	_check(focused != null and page.is_ancestor_of(focused) and not focused.name.begins_with("disable_"), "the focus is somewhere of use, not on 停用: %s" % ["none" if focused == null else String(focused.name)])
	page._practise()
	_check(not page.progress.running() and _state.skills.learned_progress(&"liuh-ken") == 0, "a press that finds nothing to do takes nothing")
	# Not enabled for any use it is not practised: its card says so over what enables it.
	_practice_from(20, 12)
	_state.skills.unmap_skill(&"unarmed")
	plate = TestArts.practice(page, &"liuh-ken")
	_check(not plate.visible and page.buttons.has("enable:unarmed:liuh-ken") and page._card_entry() == page.buttons["enable:unarmed:liuh-ken"], "not in use: no plate, 激发 is the thing to do")
	_hud.dismiss_current_panel()
	await tree.process_frame


## The time on the plate is the time it takes, within half a 时辰 on average (twelve runs of each):
## at the school, which feeds the rests, and on the player's own water and food. TEST-ONLY: 倒乱七星
## 步 takes 内力 too, which the rests bring back.
func _test_practice_time() -> void:
	for fed: bool in [true, false]:
		TestSettle.use(true, fed)
		_steps_ready()
		var offer: PracticeOffer = _session.martial_arts().practice_offer(&"chaos-steps")
		if not _check(offer != null and offer.ceiling == 9 and not offer.whole.thirsty and not offer.whole.tired, "倒乱七星步 to 9 (%s): %s" % ["fed" if fed else "on their own board", "none" if offer == null else "to %d, %d minutes" % [offer.ceiling, offer.whole.minutes]]):
			continue
		var minutes: int = 0
		var as_told: bool = true
		var rests: int = 0
		var left: Array[int] = []
		for round: int in 12:
			_steps_ready()
			var run := PlayerTrainingRun.practice(_session, &"dodge")
			run.training.target_level = offer.ceiling
			run.training.through = true
			while run.step():
				pass
			run.finish()
			minutes += run.training.rest_minutes
			rests += run.training.rests
			left.append(-1 if fed else mini(_state.recovery.water, _state.recovery.food))
			as_told = as_told and run.training.stop == TrainingRun.Stop.TARGET and run.training.steps == offer.whole.count
		_check(as_told and rests > 12 and absf(minutes / 12.0 - offer.whole.minutes) < 60.0, "%s: about as long as told: %.0f minutes, told %d (%d practices, %.1f rests)" % ["fed" if fed else "on their own board", minutes / 12.0, offer.whole.minutes, offer.whole.count, rests / 12.0])
		_check(left.all(func(rest: int) -> bool: return absi(rest - offer.whole.supplies) <= 1), "%s: what is left to eat and drink as told: %s, told %d" % ["fed" if fed else "on their own board", left, offer.whole.supplies])
	TestSettle.use()
	_state.skills.unmap_skill(&"dodge")


## A wound that takes several rests to heal (one lasts 600 s at most) is in the time told, by the
## school's table and on what the player carries.
func _test_wounded_time() -> void:
	for fed: bool in [true, false]:
		TestSettle.use(true, fed)
		var told: PracticeOffer = null
		var minutes: int = 0
		var as_told: bool = true
		for round: int in 6:
			_practice_from(16, 15)
			_state.vitality.effective = 6 # TEST-ONLY
			_state.vitality.current = 6
			if told == null:
				told = _session.martial_arts().practice_offer(&"liuh-ken")
			var run: PlayerTrainingRun = _practise(told.ceiling)
			as_told = as_told and run.training.steps == told.whole.count and run.training.stop == TrainingRun.Stop.TARGET
			minutes += run.training.rest_minutes
		_check(told.ceiling == 16 and as_told and told.whole.minutes > 700 and absf(minutes / 6.0 - told.whole.minutes) < 90.0, "%s, 气 6 of %d left: %.0f minutes, told %d" % ["fed" if fed else "on their own board", _state.vitality.maximum, minutes / 6.0, told.whole.minutes])
	TestSettle.use()


## 冥思 and 修行 as their plates say: on to the bottleneck in the sittings and the rests told, about
## as long as told. TEST-ONLY: 基本咒文 and 基本法术, the two maxima.
func _test_other_sittings() -> void:
	for case: Array in [[TrainingRun.Kind.MEDITATE, &"spells", _state.recovery.mana], [TrainingRun.Kind.RESPIRATE, &"magic", _state.recovery.atman]]:
		var kind: TrainingRun.Kind = case[0]
		var store: CharacterInternalResourceState = case[2]
		var told: CultivationEstimate = null
		var cap: int = 0
		var minutes: int = 0
		var as_told: bool = true
		for round: int in 6:
			_ready_for(case[1], 6, 0)
			store.maximum = 30
			store.current = 0
			if told == null:
				var offer: CultivationOffer = _session.martial_arts().cultivation_offer(kind)
				cap = offer.cap
				told = offer.estimate(cap)
			var run := PlayerTrainingRun.cultivate(_session, kind, told.maximum)
			while run.step():
				_check_once(not run.resting(), "never left resting in the world here")
			run.finish()
			as_told = as_told and [store.maximum, run.training.steps, run.training.rests] == [told.maximum, told.sittings, told.rests]
			minutes += run.training.rest_minutes
		_check(cap > 40 and told.maximum == cap and told.rests > 3 and as_told and absf(minutes / 6.0 - told.minutes) < 60.0, "%s to %d, as told: %d sittings, %d rests; %.0f minutes, told %d" % [CultivationLines.plate(kind, cap), cap, told.sittings, told.rests, minutes / 6.0, told.minutes])
		_state.skills.set_raw_level(case[1], 0)
		store.maximum = 0
		store.current = 0


## Beside a teacher whose place feeds nobody, with little to drink: a level the water does not last
## for is not sold and its tile says so; the arrangement takes the whole levels the water pays, in
## the lessons it had counted, and says that it was the water.
func _test_parched_board() -> void:
	TestSettle.use(true, false)
	_ready_for(&"sword", 15, 600)
	_state.recovery.water = 1 # TEST-ONLY
	_state.essence.current = 20
	var tile: TeachBoard.Tile = TeachBoard.of(_school).tile(&"sword")
	_check(tile.parched and not tile.paid and not tile.worn and tile.price > 0 and tile.short == 0 and tile.why == PracticeLines.WHY_THIRSTY, "one draught: no level of it, and why: %s" % tile.why)
	_state.recovery.water = 400
	tile = TeachBoard.of(_school).tile(&"sword")
	_check(tile.paid and not tile.parched, "with enough to drink it is sold")
	_state.recovery.water = 25
	var plan: TrainingPlan = _school.arrangement()
	var likely: TrainingPlan.Estimate = plan.estimate()
	var run := PlayerPlanRun.new(_session, _school, plan)
	while run.step():
		pass
	run.finish()
	var lines: Array[String] = ColoredLine.texts(run.lines)
	_check(likely.thirsty and likely.lessons > 0 and _state.progression.potential_spent == likely.lessons and _state.recovery.water >= 0, "25 draughts: told %d lessons, took %d (%d left to drink)" % [likely.lessons, _state.progression.potential_spent, _state.recovery.water])
	_check(lines.has(TrainingLines.PLAN_WATER), "and says it was the water: %s" % [lines])
	_state.recovery.water = 400
	TestSettle.use()


## The rest a run ends with, cut short because the water is out: every lesson was had, and why the
## player is not whole is said — in the log, and on the page under what the run came to. A run of one
## skill the same.
func _test_last_rest_cut_short(tree: SceneTree) -> void:
	const DRY: String = "口干舌燥，再歇也回不过来：先找水喝。"
	TestSettle.use(true, false)
	# TEST-ONLY: nothing put to use, so nothing to practise after the lessons.
	var mapped: Dictionary[StringName, StringName] = {}
	for use_id: StringName in SkillUseIds.KINDS:
		mapped[use_id] = _state.skills.mapped_skill(use_id)
		_state.skills.unmap_skill(use_id)
	_school.interact()
	await tree.process_frame
	var page: TeacherPanel = _school.ui
	for whole: bool in [true, false]:
		_ready_for(&"sword", 5, 6)
		for skill_id: StringName in [&"force", &"parry", &"dodge", &"unarmed", &"literate", &"fonxanforce", &"fonxansword", &"chaos-steps", &"liuh-ken"]:
			_state.skills.set_raw_level(skill_id, 5) # TEST-ONLY
			_state.skills.set_learned_progress(skill_id, 0)
		_state.recovery.water = 2 # TEST-ONLY: a rest's first two ticks
		page._dirty = true
		page.refresh()
		if whole:
			_check(page.board.plate_acts() and not page.board.estimate.thirsty, "lessons the 精 at hand pays, the water none of them: %d" % page.board.estimate.lessons)
			page.big_plate.pressed.emit()
		else:
			_check(TestTeachPage.learn_level(page, &"sword"), "「学一级」 pressed")
		var lines: Array[String] = ColoredLine.texts(_school.last_colored)
		_check(_state.progression.potential_spent > 0 and not RestRules.rested(_state) and _state.recovery.water == 0, "the lessons were had, and the rest after them gave out: %d spent" % _state.progression.potential_spent)
		_check(lines.filter(func(line: String) -> bool: return line.ends_with(DRY)).size() == 1, "said once in the log: %s" % [lines])
		_check(page.result_text.text.count(DRY) == 1, "and on the page: %s" % page.result_text.text)
	page.close_panel()
	await tree.process_frame
	for use_id: StringName in mapped:
		if not mapped[use_id].is_empty():
			_state.skills.map_skill(use_id, mapped[use_id])
	_state.recovery.water = 400
	TestSettle.use()


## 打坐 on one's own water: it stops at the number on its plate, and the time beside that is this
## run's — not the longer one of going on until the water is out.
func _test_parched_sitting(tree: SceneTree) -> void:
	TestSettle.use(true, false)
	var kind: TrainingRun.Kind = TrainingRun.Kind.EXERCISE
	var body := func() -> void:
		_sitting(60)
		_state.skills.set_raw_level(&"force", 30) # TEST-ONLY
		_state.recovery.water = 20
		_state.recovery.inner_force.current = 60
	body.call()
	_hud.open_martial_arts()
	await tree.process_frame
	var page: MartialArtsPage = _hud.martial_arts_page()
	var plate: MartialPlate = TestArts.sitting(page)
	var offers: TrainingOffers = page._judged()
	var cap: int = offers.sitting(kind).cap
	var dry: CultivationEstimate = offers.sit(kind, cap)
	var told: CultivationEstimate = offers.sit_to(kind, cap)
	_check(dry.thirsty and told.maximum == dry.maximum and told.maximum < cap and not told.thirsty and told.minutes < dry.minutes, "to %d of %d: %d minutes, and %d until it is dry" % [told.maximum, cap, told.minutes, dry.minutes])
	_check(TestArts.lit(plate) and plate.plate.text == "打坐到 %d" % told.maximum and plate.time.text == RestLines.about(told.minutes) and plate.note.text.contains("口干舌燥"), "the plate: %s" % TestArts.words(plate))
	# (下一步 names the plate's number, not the bottleneck it cannot come to now.)
	var steps: Array = page.chart.next_steps(20, [], [], offers).map(func(step: MartialSteps.Step) -> String: return step.told())
	_check(steps.has("打坐：最大内力还能练到 %d" % told.maximum), "下一步 with it: %s" % [steps])
	_hud.dismiss_current_panel()
	await tree.process_frame
	var minutes: int = 0
	var as_told: bool = true
	for round: int in 8:
		body.call()
		var run := PlayerTrainingRun.cultivate(_session, kind, told.maximum)
		while run.step():
			pass
		run.finish()
		as_told = as_told and [_state.recovery.inner_force.maximum, run.training.steps, run.training.rests] == [told.maximum, told.sittings, told.rests]
		minutes += run.training.rest_minutes
	_check(as_told and absf(minutes / 8.0 - told.minutes) < 30.0, "%d sittings, %d rests: %.0f minutes, told %d" % [told.sittings, told.rests, minutes / 8.0, told.minutes])
	_state.recovery.water = 400
	TestSettle.use()


## 下一步 over the tree and the plates on the card are one judgement (DECISIONS「下一步只说做得成的」): the
## level it names is the plate's, and beside a dark plate it waits, for what the plate says.
func _test_next_steps(tree: SceneTree) -> void:
	TestSettle.use(true, false)
	_practice_from(20, 12)
	_state.skills.set_raw_level(&"force", 5) # TEST-ONLY, all of it
	_state.skills.set_raw_level(&"fonxanforce", 1)
	_state.skills.map_skill(&"force", &"fonxanforce")
	_state.recovery.inner_force.maximum = 30
	_state.recovery.inner_force.current = 0
	_hud.open_martial_arts()
	await tree.process_frame
	var page: MartialArtsPage = _hud.martial_arts_page()
	var steps := func() -> Array:
		page.refresh()
		return page.chart.next_steps(20, [], [], page._judged()).map(func(step: MartialSteps.Step) -> String: return ("" if step.ready else "~") + step.told())
	var plate: MartialPlate = TestArts.practice(page, &"liuh-ken")
	var told: Array = steps.call()
	var far: String = plate.plate.text
	_check(TestArts.lit(plate) and told.has("练习柳家拳：还能%s" % far), "as far as the plates: %s, and: %s" % [TestArts.words(plate), told])
	_check(told.any(func(line: String) -> bool: return line.begins_with("打坐：")), "and 打坐: %s" % [told])
	_state.recovery.water = 60
	plate = TestArts.practice(page, &"liuh-ken")
	told = steps.call()
	_check(TestArts.lit(plate) and plate.plate.text != far and told.has("练习柳家拳：还能%s" % plate.plate.text), "sixty draughts: %s, and: %s" % [TestArts.words(plate), told])
	_state.recovery.water = 4
	plate = TestArts.practice(page, &"liuh-ken")
	told = steps.call()
	_check(TestArts.dark(plate) and told.has("~练习柳家拳：%s" % plate.note.text), "four: %s, and: %s" % [TestArts.words(plate), told])
	# A timed errand: no rest by itself. What is at hand pays no level and no point.
	_state.recovery.water = 400
	_state.vitality.current = 20
	_state.quest.assign(QuestDefinition.new("疯狗", QuestDefinition.KILL, 300, 20, 10, 5), 1)
	plate = TestArts.practice(page, &"liuh-ken")
	told = steps.call()
	_check(TestArts.dark(plate) and told.has("~练习柳家拳：%s" % plate.note.text.get_slice("\n", 0)), "an errand: %s, and: %s" % [TestArts.words(plate), told])
	var sitting: MartialPlate = TestArts.sitting(page)
	_check(TestArts.dark(sitting) and told.has("~打坐：%s" % sitting.note.text.get_slice("\n", 0)), "and 打坐 with it: %s" % TestArts.words(sitting))
	_state.quest.clear_task()
	# The same numbers are judged once; a number moved, anew.
	page.refresh()
	var judged: TrainingOffers = page._judged()
	page.refresh()
	_check(page._judged() == judged, "nothing changed: the same judgement")
	_state.recovery.water -= 1
	page.refresh()
	_check(page._judged() != judged, "a draught less: judged anew")
	_hud.dismiss_current_panel()
	await tree.process_frame
	_state.recovery.water = 400
	TestSettle.use()


## On one's own food and water the plate says when the run leaves little of them (a fifth of what the
## body holds, where the HUD's hint begins too), and says it is thirst that stops it where it does;
## with plenty, or at the school's table, neither. TEST-ONLY: the food and water set.
func _test_page_supplies(tree: SceneTree) -> void:
	const HUNGRY: String = "这一趟下来又饿又渴：先备好吃的喝的"
	TestSettle.use(true, false)
	_steps_ready()
	_hud.open_martial_arts()
	await tree.process_frame
	var page: MartialArtsPage = _hud.martial_arts_page()
	var holds: int = CharacterRecovery.maximum_food_capacity(_session.player_runtime().body_facts.body_weight)
	var uses: int = 400 - _session.martial_arts().practice_offer(&"chaos-steps").whole.supplies
	var plate: MartialPlate = TestArts.practice(page, &"chaos-steps")
	_check(uses > 5 and TestArts.lit(plate) and plate.plate.text == "练到 9 级" and not plate.note.text.contains(HUNGRY), "plenty of both: nothing said (%d of 400 used): %s" % [uses, TestArts.words(plate)])
	_state.recovery.water = uses + holds / 10
	plate = TestArts.practice(page, &"chaos-steps")
	_check(plate.plate.text == "练到 9 级" and plate.note.text == "练习可练到 9 级（基本轻功的等级）\n" + HUNGRY, "a tenth of it left: said: " + TestArts.words(plate))
	var sitting: MartialPlate = TestArts.sitting(page)
	_check(TestArts.lit(sitting) and sitting.note.text.contains("口干舌燥") != sitting.note.text.contains(HUNGRY), "打坐 says one of the two: " + TestArts.words(sitting))
	_state.recovery.water = 3
	plate = TestArts.practice(page, &"chaos-steps")
	_check(plate.note.text.contains("口干舌燥") and not plate.note.text.contains(HUNGRY), "three draughts: thirst is what stops it: " + TestArts.words(plate))
	TestSettle.use(true, true)
	_state.recovery.water = uses + holds / 10
	plate = TestArts.practice(page, &"chaos-steps")
	_check(TestArts.lit(plate) and not plate.note.text.contains(HUNGRY), "at the school's table: nothing said: " + TestArts.words(plate))
	_hud.dismiss_current_panel()
	await tree.process_frame
	_state.recovery.water = 400
	TestSettle.use()
	_state.skills.unmap_skill(&"dodge")


## 基本轻功 9 and 倒乱七星步 6, 内力 60 with 基本内功 12 under it, all whole and fed.
func _steps_ready() -> void:
	_ready_for(&"dodge", 9, 0) # TEST-ONLY, all of it
	_state.skills.set_raw_level(&"force", 12)
	_state.skills.set_raw_level(&"chaos-steps", 6)
	_state.skills.set_learned_progress(&"chaos-steps", 0)
	_state.skills.map_skill(&"dodge", &"chaos-steps")
	_state.recovery.inner_force.maximum = 60
	_state.recovery.inner_force.current = 60


## At the teacher's (请教一页 二, 计划 4.2): a school's art the student has is raised two ways from
## its tile — 「练到 N 级」 for no potential, the plate the page leads with, and 「学一级」 for
## potential beside it. At its basic skill's level practice has no more to give: the lesson's plate
## alone, with why. Not enabled, nothing is practised and the page says so.
func _test_art_plates(tree: SceneTree) -> void:
	_practice_from(20, 12)
	_state.progression.potential = 300 # TEST-ONLY
	_school.interact()
	await tree.process_frame
	var page: TeacherPanel = _school.ui
	var basic: TeachBoard.Tile = TestTeachPage.choose(page, &"sword")
	_check(basic != null and not basic.practised and basic.offer == null and TestTeachPage.shows(page, page.one_plate) and page.one_plate.main, "a basic skill: lessons only, 学一级 the thing to do")
	var art: TeachBoard.Tile = TestTeachPage.choose(page, &"liuh-ken")
	_check(art != null and art.practised and art.mark == TeachBoard.Mark.RISES and art.offer != null and art.offer.ceiling == 20 and art.lesson and art.paid and art.price > 0, "柳家拳 12 under 基本拳脚 20: practice to 20, or a lesson for %d" % (art.price if art != null else -1))
	_check(TestTeachPage.shows(page, page.top_plate) and page.top_plate.word == "练到 20 级" and page.top_plate.price == 0 and page.top_plate.main, "the practice's plate leads, and names no price: %s" % page.top_plate.word)
	_check(TestTeachPage.shows(page, page.one_plate) and page.one_plate.word == "学到 13 级" and page.one_plate.price == art.price and not page.one_plate.main, "学一级 beside it, with the level's price: %d" % page.one_plate.price)
	_check(page.name_text.text == "柳家拳 12 级 · 自练最高与基本拳脚同级" and art.top >= 20 and page.top_plate.cost_text == "不花潜能" and page.top_plate.time_text == RestLines.about(art.offer.minutes()), "said under the tiles: %s / %s" % [page.name_text.text, page.top_plate.time_text])
	_check(TestTeachPage.to_top(page, &"liuh-ken") and not page.progress.running(), "练到 20 级, done at once with no show asked for")
	_check(_state.skills.raw_level(&"liuh-ken") == 20 and _state.progression.potential_spent == 0 and RestRules.rested(_state), "practised to 20, no potential spent, rested after it")
	_check(page.result != null and page.result.rises == ({&"liuh-ken": 8} as Dictionary[StringName, int]) and page.result_text.text.begins_with("柳家拳到了 20 级 · 过了"), "the page says what it came to: %s" % page.result_text.text)
	var practised: Array[String] = ColoredLine.texts(_session.martial_arts().last_lines)
	# The school's words for its own art (families.json training.by_skill) end them.
	var of_fist: Array = GameContent.catalog().family(&"family.fonxan").training_skill_lines[&"liuh-ken"]
	_check(practised[0].begins_with("你练习柳家拳 ") and practised[-2].contains("和基本拳脚一样高") and of_fist.any(func(line: String) -> bool: return practised[-1] == "柳淳风说道：%s" % line), "and the log the run's own lines, then his word on 柳家拳: %s" % [practised])
	_check(of_fist.any(func(line: String) -> bool: return page.result.said == "「%s」" % line), "which the page shows: %s" % page.result.said)
	# As high as its basic skill: practice has no more to give, a lesson has.
	art = TestTeachPage.choose(page, &"liuh-ken")
	_check(art.offer == null and art.lesson and art.mark == TeachBoard.Mark.RISES and art.no_practice == "练习越不过基本拳脚：基本拳脚先往上，它才练得动", "at 基本拳脚's level: no practice, and why: %s" % art.no_practice)
	_check(TestTeachPage.shows(page, page.one_plate) and page.one_plate.main and not page.top_plate.visible and page._asides == [art.no_practice], "学一级 alone, the reason beside it: %s" % [page._asides])
	var price: int = art.price
	_check(TestTeachPage.learn_level(page, &"liuh-ken") and _state.skills.raw_level(&"liuh-ken") == 21 and _state.progression.potential_spent == price, "学一级: 21 for the %d on the plate (%d spent)" % [price, _state.progression.potential_spent])
	# Lessons in the basic skill leave the art behind it: its tile offers the practice again.
	_state.skills.set_raw_level(&"unarmed", 24) # TEST-ONLY
	_state.skills.set_learned_progress(&"unarmed", 0) # TEST-ONLY
	art = TestTeachPage.choose(page, &"liuh-ken")
	_check(art.offer != null and art.offer.ceiling == 24 and page.top_plate.word == "练到 24 级" and page.top_plate.main, "基本拳脚 24: 练到 24 级 again: %s" % page.top_plate.word)
	# Short of a level's price the lesson's plate is dark; the practice beside it is not.
	_state.progression.potential = _state.progression.potential_spent + 1 # TEST-ONLY: one point left
	art = TestTeachPage.choose(page, &"liuh-ken")
	_check(art.mark == TeachBoard.Mark.RISES and not art.paid and art.short == art.price - 1 and page.one_plate.visible and page.one_plate.disabled and TestTeachPage.shows(page, page.top_plate), "one point: 学一级 dark (%d short), 练到 24 级 as before" % art.short)
	_check(not TestTeachPage.learn_level(page, &"liuh-ken") and _state.skills.raw_level(&"liuh-ken") == 21, "and a press on the dark plate does nothing")
	# Why the dark one is dark is said under the two (beside them stands the lit one's 「不花潜能」).
	await tree.process_frame
	await tree.process_frame
	var missing: String = "学到 22 级 · 潜能差 %d" % art.short
	var said: PackedStringArray = TestTeachPage.zone_lines(page)
	_check(page._below == missing and (said.has(missing) or page.grid.tiles[&"liuh-ken"].tooltip_text.contains(missing)) and page.top_plate.cost_text == "不花潜能", "under the two plates, why the dark one is dark: %s (hover %s)" % [said, page.grid.tiles[&"liuh-ken"].tooltip_text])
	_state.progression.potential = 300 # TEST-ONLY
	# Not enabled: practice.c would refuse, and the page says what to do about it.
	for use_id: StringName in [&"unarmed", &"parry"]:
		_state.skills.unmap_skill(use_id) # TEST-ONLY
	art = TestTeachPage.choose(page, &"liuh-ken")
	_check(art.offer == null and art.lesson and not page.top_plate.visible and art.no_practice.contains("激发"), "not enabled: no practice offered, and why: %s" % art.no_practice)
	page.close_panel()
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


## The page's plates for a basic skill (请教一页 二, 计划 4.2): 「学一级 ◇N」 takes the level for the
## N it shows; 「学到 M 级 ◇K」 goes as far as the skill does now and the potential pays, for the K
## it shows. Nothing is asked twice, the run ends rested, and every word of it is translated.
func _test_plates(tree: SceneTree) -> void:
	_ready_for(&"sword", 12, 300)
	_school.interact()
	await tree.process_frame
	var page: TeacherPanel = _school.ui
	var tile: TeachBoard.Tile = TestTeachPage.choose(page, &"sword")
	_check(tile != null and tile.mark == TeachBoard.Mark.RISES and tile.lesson and tile.paid and tile.price > 0 and _state.progression.potential_spent == 0, "pointed at: nothing spent, a level costs %d" % (tile.price if tile != null else -1))
	_check(TestTeachPage.shows(page, page.one_plate) and page.one_plate.word == "学到 13 级" and page.one_plate.price == tile.price and page.one_plate.main, "学一级 with its price: %d" % page.one_plate.price)
	var far: LearnEstimate = page.board.to_top(tile)
	_check(far != null and far.level < tile.top and page.name_text.text == "基本剑法 12 级 · 这次能学到 %d 级" % far.level, "the actual affordable target: %s" % page.name_text.text)
	_check(far != null and far.exact and far.level > 13 and TestTeachPage.shows(page, page.top_plate) and page.top_plate.word == "学到 %d 级" % far.level and page.top_plate.price == far.lessons and not page.top_plate.main, "学到 %d 级 with its price: %s ◇%d" % [far.level if far != null else -1, page.top_plate.word, page.top_plate.price])
	# DECISIONS「请教的价钱是准的」「只学整级」: the number on the plate is the number spent.
	var price: int = tile.price
	_check(TestTeachPage.learn_level(page, &"sword") and not page.progress.running() and _state.skills.raw_level(&"sword") == 13, "学一级: done at once with no show asked for")
	_check(_state.progression.potential_spent == price and _state.skills.learned_progress(&"sword") < 14 * 14 and RestRules.rested(_state), "what the plate said is what was spent, and the run ends rested: %d on the plate, %d spent" % [price, _state.progression.potential_spent])
	_check(page.result != null and page.result.rises == ({&"sword": 1} as Dictionary[StringName, int]) and page.result_text.text.begins_with("基本剑法到了 13 级 · 花 %d 潜能 · 过了" % price) and page.picked.is_empty(), "the page says what it came to: %s" % page.result_text.text)
	_check(page.grid.tiles[&"sword"].rose == 1 and page.grid.tiles[&"sword"].has_focus(), "a red tag on the tile, the focus back on it")
	tile = TestTeachPage.choose(page, &"sword")
	far = page.board.to_top(tile)
	var spent: int = _state.progression.potential_spent
	_check(far != null and TestTeachPage.to_top(page, &"sword") and _state.skills.raw_level(&"sword") == far.level and _state.progression.potential_spent == spent + far.lessons, "学到 %d 级: there for the %d on the plate (%d spent)" % [far.level, far.lessons, _state.progression.potential_spent - spent])
	# The potential left pays no whole level: the plate is dark and says how much is missing.
	_ready_for(&"sword", 12, 300)
	tile = TestTeachPage.choose(page, &"sword")
	_state.progression.potential = tile.price - 2 # TEST-ONLY: two short of the level
	tile = TestTeachPage.choose(page, &"sword")
	_check(tile.mark == TeachBoard.Mark.SHORT and tile.short == 2 and page.one_plate.visible and page.one_plate.disabled and not page.top_plate.visible and page._asides == ["潜能差 2"], "two short: dark, 潜能差 2: %s" % [page._asides])
	_check(not TestTeachPage.learn_level(page, &"sword") and _state.progression.potential_spent == 0 and _state.skills.learned_progress(&"sword") == 0, "and nothing is spent on half a level")
	_ready_for(&"sword", 12, 300)
	var translation: Translation = PseudoLocale.translation()
	var locale: String = TranslationServer.get_locale()
	TranslationServer.add_translation(translation)
	TranslationServer.set_locale(PseudoLocale.CODE)
	# A change of language closes the windows.
	_school.interact()
	await tree.process_frame
	var said: PackedStringArray = [page.potential_text.words, page.experience_text.words, page.potential_text.tooltip_text, page.experience_text.tooltip_text, page.big_plate.word, page.after_text.text]
	said.append_array(TestTeachPage.zone_lines(page))
	TestTeachPage.choose(page, &"sword")
	said.append_array([page.name_text.text, page.one_plate.word, page.top_plate.word, page.one_plate.cost_text, page.top_plate.cost_text])
	said.append_array([page.one_plate.time_text, page.top_plate.time_text, page.one_plate.tooltip_text, page.top_plate.tooltip_text])
	said.append_array(PackedStringArray(page._asides))
	TestTeachPage.choose(page, &"fonxansword")
	said.append_array(TestTeachPage.zone_lines(page))
	TestTeachPage.learn_level(page, &"sword")
	said.append_array(TestTeachPage.zone_lines(page))
	_check(said.size() > 12, "words to check: %d" % said.size())
	for words: String in said:
		_check(not words.is_empty() and PseudoLocale.untranslated(words).is_empty(), "the page is translated: %s" % words)
	for line: String in ColoredLine.texts(_school.last_colored):
		_check(PseudoLocale.untranslated(line).is_empty(), "the run's lines are translated: %s" % line)
	TranslationServer.set_locale(locale)
	TranslationServer.remove_translation(translation)
	page.close_panel()
	await tree.process_frame


## The show: the steps are done in a few frames, the lines come after about the feel's time, once;
## 跳过 cuts it short and changes nothing.
func _test_show(tree: SceneTree) -> void:
	TestFeel.use()
	_ready_for(&"sword", 12, 300)
	_school.interact()
	await tree.process_frame
	var page: TeacherPanel = _school.ui
	TestTeachPage.learn_level(page, &"sword")
	var moments: GrowthMoments = _hud.growth_moments
	var shown: float = 0.0
	var held: bool = false
	while page.progress.running() and shown < 10.0:
		await tree.process_frame
		shown += page.get_process_delta_time() if page.get_process_delta_time() > 0.0 else 1.0 / 60.0
		held = held or moments.held
	# A run of a few steps is shown the short time, a longer one the whole of it.
	var whole: float = TestFeel.production.training_settled_short_seconds if _state.progression.potential_spent <= TrainingProgress.SHORT_STEPS else TestFeel.production.training_settled_seconds
	_check(_state.skills.raw_level(&"sword") == 13 and shown > whole - 0.5 and shown < whole + 1.0, "shown about %.0f seconds for %d lessons: %.2f" % [whole, _state.progression.potential_spent, shown])
	_check(held and not moments.held, "the gains waited for their moment")
	_ready_for(&"sword", 12, 300)
	var far: LearnEstimate = page.board.to_top(TestTeachPage.choose(page, &"sword"))
	TestTeachPage.to_top(page, &"sword")
	var frames: int = 0
	while page.progress._done_at < 0.0 and frames < 600:
		await tree.process_frame
		frames += 1
	var spent: int = _state.progression.potential_spent
	page.progress.stop()
	_check(not page.progress.running() and page.progress.last_stop in TeacherPanel.WHOLE_WAY and _state.progression.potential_spent == spent and far != null and spent == far.lessons and _state.skills.raw_level(&"sword") == far.level, "跳过: the run's own end, at once")
	page.close_panel()
	await tree.process_frame
	await _test_counted_maximum(tree)
	TestFeel.restore()


## 打坐 is done within a frame or two: its maximum counts up with the show, as the bar does, and is not
## at the goal from the first word on.
func _test_counted_maximum(tree: SceneTree) -> void:
	_sitting(30)
	_hud.open_martial_arts()
	var page: MartialArtsPage = _hud.martial_arts_page()
	_check(TestArts.press(TestArts.sitting(page)) and page.progress.running(), "打坐 to the bottleneck, with its show: " + TestArts.words(page.sittings[TrainingRun.Kind.EXERCISE]))
	var pattern := RegEx.create_from_string("上限 (\\d+) → 50，还差 (\\d+)")
	var counted: Array[int] = []
	var frames: int = 0
	while page.progress.running() and frames < 900:
		await tree.process_frame
		frames += 1
		var found: RegExMatch = pattern.search(page.progress.status.text)
		if found != null and int(found.get_string(1)) + int(found.get_string(2)) == 50 and (counted.is_empty() or counted[-1] != int(found.get_string(1))):
			counted.append(int(found.get_string(1)))
	var up: Array[int] = counted.duplicate()
	up.sort()
	_check(_state.recovery.inner_force.maximum == 50 and counted.size() > 2 and counted[0] < 50 and counted[-1] == 50 and counted == up, "its maximum counts up to the goal: %s" % [counted])
	_hud.dismiss_current_panel()
	await tree.process_frame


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
