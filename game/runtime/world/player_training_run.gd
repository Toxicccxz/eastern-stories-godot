class_name PlayerTrainingRun
extends RefCounted

## One continuous run of the player's (TrainingRun; DECISIONS「连续修炼」): each step() is
## the command itself (TeacherService.request_learn(), PlayerMartialArts' practice, exercise,
## meditate, respirate), quiet, after a look at what it would do (LearnPreview,
## PracticeService.weak_progress_full()), a sitting with what the game picks for it
## (CultivationOffer.pick(); DECISIONS「打坐的气由游戏挑」).
## It stops on what TrainingRun decides, or when the player can no longer act: a fight, a
## fall, the menu closed (portable actions), the teacher out of reach. finish() tells the
## run in a few lines (TrainingLines.run()) instead of each step's.
## 自动歇 (成长曲线 B; pacing training_auto_rest; DECISIONS「连续修炼」): at a stop for 精, 气 or 神
## short (TrainingRun.rest_mends()) the run rests by itself — the session's 歇到回满, quiet, the page
## left open (begin_rest(true)) — and step() waits meanwhile. A rest that ends with the three full
## (or at its longest with something come back) takes the same run on; any other end (有人来袭, 掉血,
## 断水, 剧情, 换图, 倒下) ends it with the rest's own line, and so does a rest that cannot begin. Full
## already and still short (气 asked above the maximum): it stops there, as without 自动歇. With
## 朱鸿雪's task running against its time it does not rest by itself (TrainingRun.rest_held_back()).
## The page that starts the run names its window's holds (`window_holds`): only those are lifted.
## 快结算 (DECISIONS「快结算」; pacing training_settle): a run that `settles` goes through levels and
## raised maxima to its goal, and a rest of its own in a quiet place is run to its end within the
## step (WorldSessionController.settle_rest()); elsewhere it rests as above. The steps are the same
## either way. 练习 (练功 二) goes to the level aimed at, or until practice.c gives no more: the
## basic skill reached and this level's progress full.
## 练完是歇好的 (请教一页 一; DECISIONS「练完是歇好的」; pacing training_ends_rested): a run beside a
## teacher that went its way (not broken off, not stopped by hand) rests once more before it is
## told, by the same 歇到回满: step() goes on until that rest is over. What the rest brings back is
## the rest's (the run's drift), its time the run's; a rest that cannot begin or is cut short
## says its own line after the run's.

## The stops of a run that went its whole way: not broken off, not refused, not stopped by hand.
const WHOLE_WAY: Array[TrainingRun.Stop] = [TrainingRun.Stop.TARGET, TrainingRun.Stop.BUDGET, TrainingRun.Stop.LEVEL_UP]

var training: TrainingRun
## 自动歇 for this run (pacing's knob; the suites may set it).
var auto_rest: bool:
	get:
		return training.auto_rest
	set(value):
		training.auto_rest = value
## The holds on world time of the window the run is on (SharedGameplayUI's popup or menu hold),
## lifted while the run rests by itself; empty: none (a run with no window holding the world).
var window_holds: Array[StringName] = []
## 快结算: set by the pacing for the kinds it serves; off, the run is watched step by step.
var settles: bool = false:
	set(value):
		settles = value
		training.through = value
## The run's lines, once finished; and what the master said with it, as authored ("" nothing):
## the family's question a lesson of it called for (入门的一问), else his word on a run he
## arranged (PlayerPlanRun). The lines tell it too; a page may show it by itself.
var lines: Array[ColoredLine] = []
var said: String = ""
## What he said is his family's question (DECISIONS「入门的一问」), told once in a life.
var said_question: bool = false
var _session: WorldSessionController
var _teacher: TeacherService
## The NPC a run with no teacher of its own is held beside (练习 asked on a teacher's page): a
## settled rest leaves them where they stand, as it does a run's teacher (teacher_id()).
var beside_id: StringName = &""
## The teacher on whose page the run of one skill was asked (TeacherPanel): where it went its way
## and the skill rose, he has a word on a run of one of his school's own arts (art_word()).
var watcher: TeacherService
var _use_id: StringName = &""
## The skill a step improves (null for cultivation) and the one the stop may name.
var _skill: SkillDefinition
var _basic: SkillDefinition
var _finished: bool = false
## 自动歇: a rest of the run's own is under way, and the three when it began.
var _resting: bool = false
var _rest_from: Vector3i = Vector3i.ZERO
## 练完是歇好的: the run ends with a rest (the pacing's knob for a run beside a teacher; a plan's
## steps leave it to the plan), whether that rest was tried, and whether it is the one under way.
var ends_rested: bool = true
var _last_rest_tried: bool = false
var _last_rest: bool = false


## learn <skill> from the teacher, again and again.
static func learn(session: WorldSessionController, teacher: TeacherService, skill_id: StringName) -> PlayerTrainingRun:
	var run := PlayerTrainingRun.new(session, TrainingRun.Kind.LEARN, skill_id)
	run._teacher = teacher
	return run


## practice <use>, again and again.
static func practice(session: WorldSessionController, use_id: StringName) -> PlayerTrainingRun:
	var state: CharacterState = session.player_runtime().state
	var run := PlayerTrainingRun.new(session, TrainingRun.Kind.PRACTICE, state.skills.mapped_skill(use_id))
	run._use_id = use_id
	run._basic = GameContent.catalog().skill(use_id)
	return run


## exercise / meditate / respirate (`kind`) again and again until the maximum is `goal`, or
## (CultivationOffer.FILL) the current value is filled up past it. What each sitting spends is
## picked as it comes.
static func cultivate(session: WorldSessionController, kind: TrainingRun.Kind, goal: int) -> PlayerTrainingRun:
	var run := PlayerTrainingRun.new(session, kind, &"")
	run.training.target_maximum = goal
	run._basic = GameContent.catalog().skill(CultivationLines.BASICS[kind])
	return run


func _init(session: WorldSessionController, kind: TrainingRun.Kind, skill_id: StringName) -> void:
	_session = session
	training = TrainingRun.new(kind, skill_id, session.player_runtime().state)
	training.auto_rest = GameContent.catalog().pacing().training_auto_rest
	settles = training.auto_rest and GameContent.catalog().pacing().training_settle
	_skill = null if skill_id.is_empty() else GameContent.catalog().skill(skill_id)


## One step, or the stop; true while the run goes on (a rest of its own under way included: the
## step waits for it).
func step() -> bool:
	if _resting:
		if _session.resting_for_training():
			return true
		# The rest went without a word to the run (it should not): the run is broken off.
		_resting = false
		if _last_rest:
			_last_rest = false
			return false
		_break_off(TrainingRun.Stop.INTERRUPTED, "")
		return false
	if training.stopped():
		return _rest_at_end()
	if not can_act():
		training.end(TrainingRun.Stop.INTERRUPTED)
		return false
	match training.kind:
		TrainingRun.Kind.LEARN:
			_learn_step()
		TrainingRun.Kind.PRACTICE:
			_practice_step()
		_:
			_cultivation_step()
	if not training.stopped() and not can_act():
		training.end(TrainingRun.Stop.INTERRUPTED)
	if training.stopped() and training.auto_rest and training.rest_mends():
		if not _rest():
			return false
		if settles:
			if _session.settle_rest(teacher_id()):
				return true if not training.stopped() else _rest_at_end()
			# Not a quiet place (any more): the world runs on from here, the time owed first.
			_session.settle_debts()
		return true
	return true if not training.stopped() else _rest_at_end()


## 练完是歇好的: the run is over; true while the rest it ends with goes on (begun here, and again
## only after one that ended at its longest with something come back).
func _rest_at_end() -> bool:
	if _last_rest_tried or not _owes_last_rest():
		return false
	_last_rest_tried = true
	_last_rest = true
	if not _rest():
		_last_rest = false
		return false
	if settles:
		if _session.settle_rest(teacher_id()):
			return _resting or not _last_rest_tried
		_session.settle_debts()
	return true


## The run took a step beside a teacher, went its way and something is short: it rests before it
## is told. Not one broken off (a fight, the teacher gone), stopped by hand, or whose own rest
## already failed (its line says why).
func _owes_last_rest() -> bool:
	if not ends_rested or not training.auto_rest or not GameContent.catalog().pacing().training_ends_rested:
		return false
	if training.steps <= 0 or teacher_id().is_empty() or not training.rest_line.is_empty():
		return false
	if training.stop in [TrainingRun.Stop.INTERRUPTED, TrainingRun.Stop.CANCELLED]:
		return false
	return can_act() and not RestRules.rested(_state())


## Steps until the run stops, rests in the world, or `budget_usec` is spent; true while it goes on.
func step_for(budget_usec: int) -> bool:
	var began: int = Time.get_ticks_usec()
	while step():
		if resting() or Time.get_ticks_usec() - began >= budget_usec:
			return true
	return false


## 自动歇 is resting the player now (a rest gone without a word is not: step() then ends the run).
func resting() -> bool:
	return _resting and _session.resting_for_training()


## The run whose step is under way: itself, or the one a master's arrangement is at (PlayerPlanRun).
func under_way() -> PlayerTrainingRun:
	return self


## What the run has come to so far, a row a skill (none for a cultivation): for the show of it
## (TrainingLeg) before finish() tells it.
func rows() -> Array[TrainingPlan.Row]:
	var out: Array[TrainingPlan.Row] = []
	if training.skill_id.is_empty():
		return out
	var state: CharacterState = _state()
	var row := TrainingPlan.Row.new()
	row.skill_id = training.skill_id
	row.how = TrainingPlan.How.PRACTICE if training.kind == TrainingRun.Kind.PRACTICE else TrainingPlan.How.LEARN
	row.from = training.before.level
	row.to = state.skills.raw_level(training.skill_id)
	row.learned_from = training.before.learned
	row.learned_to = state.skills.learned_progress(training.skill_id)
	out.append(row)
	return out


## Whether a level (or a raised maximum) came of the run (TrainingProgress: the gain's moment).
func gained() -> bool:
	return training.gained()


## Game minutes the run's rest under way has lasted.
func rest_minutes() -> int:
	return _session.rest_minutes() if _resting else 0


## Real seconds between two steps (feel: closer for a run that rests by itself).
func step_seconds() -> float:
	var feel: FeelDefinition = GameContent.catalog().pacing().feel
	return feel.training_auto_step_seconds if training.auto_rest else feel.training_step_seconds


## 快结算: how long a settled run is shown (`short`: one of a few steps); 0: the result at once.
func feel_seconds(short: bool = false) -> float:
	var feel: FeelDefinition = GameContent.catalog().pacing().feel
	return feel.training_settled_short_seconds if short else feel.training_settled_seconds


## The player stopped the run (a rest of its own under way stops with it).
func cancel() -> void:
	if _resting:
		if _session.resting_for_training():
			_session.stop_rest() # _on_rest_ended(CANCELLED)
		if _resting:
			_resting = false
			if not _last_rest:
				_break_off(TrainingRun.Stop.CANCELLED, "")
		_last_rest = false
	_last_rest_tried = true
	training.end(TrainingRun.Stop.CANCELLED)


## Every step at once (no pacing between them), then finish(). A rest takes world time, which
## does not pass here: the run stops where it would rest, as with 自动歇 off.
func run_to_end() -> Array[ColoredLine]:
	training.auto_rest = false
	settles = false
	while step():
		pass
	return finish()


## 自动歇 at a stop for 精, 气 or 神 short: true while the rest begun goes on. Full already (the
## step asks more than the maximum), the run stops as it is; a rest refused (no water, a scene)
## stops it with why.
func _rest() -> bool:
	var state: CharacterState = _state()
	if RestRules.rested(state):
		return false
	if TrainingRun.rest_held_back(state):
		training.rest_line = TranslationServer.translate(TrainingLines.RUN_TASK_TIME)
		return false
	# The player's own 歇到回满 may stand under this window (held with it): up from that one first.
	_session.stop_rest()
	var refused: String = _session.begin_rest(true, window_holds)
	if not refused.is_empty():
		training.rest_line = refused
		return false
	_resting = true
	training.fed = training.fed or _session.rest_fed()
	_rest_from = RestRules.currents(state)
	if not _session.rest_ended.is_connected(_on_rest_ended):
		_session.rest_ended.connect(_on_rest_ended, CONNECT_ONE_SHOT)
	return true


func _on_rest_ended(outcome: int, line: String) -> void:
	if not _resting:
		return
	_resting = false
	# PlayerRest keeps the last rest's length until the next begins.
	training.rested(_session.rest_world_seconds(), _session.rest_minutes())
	var state: CharacterState = _state()
	if _last_rest:
		# The run is over as it stopped; the rest only adds its time and what it brought back.
		_last_rest = false
		training.rested_at_end(state)
		match outcome:
			RestRules.Outcome.RESTED, RestRules.Outcome.CANCELLED:
				pass
			RestRules.Outcome.LIMIT:
				# At its longest and not whole yet (a deep wound): the next step() begins another
				# while something came back.
				var now: Vector3i = RestRules.currents(state)
				_last_rest_tried = not (now.x > _rest_from.x or now.y > _rest_from.y or now.z > _rest_from.z)
			_:
				# 有人来袭, 掉血, 断水, 剧情, 换图 say their own line.
				training.rest_line = line
				training.rest_cut = not line.is_empty()
		return
	match outcome:
		RestRules.Outcome.RESTED:
			training.resume(state)
		RestRules.Outcome.LIMIT:
			# At its longest: on while something came back (a deep wound heals over several), else
			# the stop stands, the rest's line saying why.
			var now: Vector3i = RestRules.currents(state)
			if now.x > _rest_from.x or now.y > _rest_from.y or now.z > _rest_from.z:
				training.resume(state)
			else:
				training.rest_line = line
		RestRules.Outcome.CANCELLED:
			# The page went away under the rest because the teacher left reach (not the player's hand).
			_break_off(TrainingRun.Stop.CANCELLED if can_act() else TrainingRun.Stop.INTERRUPTED, "")
		_:
			# 有人来袭, 掉血, 断水, 剧情, 换图 say their own line; a fall says its own elsewhere.
			_break_off(TrainingRun.Stop.INTERRUPTED, line)


## The run ends during its rest: `why`, with the rest's `line`.
func _break_off(why: TrainingRun.Stop, line: String) -> void:
	training.resume(_state())
	training.end(why)
	training.rest_line = line


## The player may take a step: conscious, not fighting, with portable actions (not in a
## fight or between maps), the teacher in reach for 请教.
func can_act() -> bool:
	var player: WorldPlayerRuntimeState = _session.player_runtime()
	if player == null or player.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE or player.relationship.is_fighting():
		return false
	if not _session.martial_arts().available():
		return false
	return _teacher == null or (is_instance_valid(_teacher) and _teacher.can_teach())


## Tells the run (the log, and the page's last lines) once it has stopped; again, nothing.
func finish() -> Array[ColoredLine]:
	if _finished:
		return lines
	_wind_up()
	training.end(TrainingRun.Stop.CANCELLED)
	_finished = true
	lines = _told()
	# 练功 四 (DECISIONS「入门的一问」): the master's word a lesson of the run called for leads what
	# is told, where a road's word stands (the page shows the first lines without scrolling).
	if _teacher != null and is_instance_valid(_teacher):
		var asked: String = _teacher.take_ask()
		if not asked.is_empty():
			said = asked
			said_question = true
			lines.insert(0, TrainingLines.master_says(_teacher.display_name(), asked))
	if said.is_empty() and watcher != null and is_instance_valid(watcher) and gained() and training.stop in WHOLE_WAY:
		var word: String = watcher.art_word(training.skill_id, training.steps)
		if not word.is_empty():
			said = word
			lines.append(TrainingLines.master_says(watcher.display_name(), word))
	_session.martial_arts().last_lines = lines
	_session.settle_debts()
	if _teacher != null and is_instance_valid(_teacher):
		_teacher.last_colored = lines
		_teacher.last_lines = ColoredLine.texts(lines)
	var hud: SharedGameplayUI = _session.shared_ui()
	if hud != null and not lines.is_empty():
		hud.append_colored_lines(lines)
	return lines


## What is still under way stops before the run is told (a rest of its own).
func _wind_up() -> void:
	if _resting:
		cancel()


## The run in a few lines.
func _told() -> Array[ColoredLine]:
	var teacher_name: String = "" if _teacher == null else _teacher.display_name()
	return TrainingLines.run(training, _skill, teacher_name, _basic)


func is_finished() -> bool:
	return _finished


## The player's state (the progress bar reads it).
func state() -> CharacterState:
	return _state()


## What the run is, for the one that shows it (练功演出): its session, the skill a step improves
## (null for cultivation), the use practised (&"" but for 练习) and the teacher's id (&"" none).
func session() -> WorldSessionController:
	return _session


func skill() -> SkillDefinition:
	return _skill


func use_id() -> StringName:
	return _use_id


func teacher_id() -> StringName:
	return _teacher.npc.character_id if _teacher != null and is_instance_valid(_teacher) and _teacher.npc != null else beside_id


func _state() -> CharacterState:
	return _session.player_runtime().state


func _learn_step() -> void:
	var preview: LearnResult = _teacher.preview_learn(training.skill_id)
	if preview == null:
		training.end(TrainingRun.Stop.INTERRUPTED)
		return
	var waste: TrainingRun.Stop = training.look_at_learn(preview, _state().progression.combat_experience)
	if waste != TrainingRun.Stop.NONE:
		training.end(waste)
		return
	var result: LearnResult = _teacher.request_learn(training.skill_id, true)
	var after: TrainingRun.Stop = TrainingRun.after_learn(result)
	if result.success:
		var kept: Array[ColoredLine] = TrainingLines.improved(result.skill_improvement, result.authored_effect, _skill)
		# 学会就用上: what the skill's first level put to use is told with the level.
		kept.append_array(TrainingLines.taken_up(_teacher.last_taken_up))
		training.took_step(_state(), kept)
	after = training.towards_goal(after)
	if after == TrainingRun.Stop.REFUSED:
		training.refused(_teacher.last_colored)
	elif after != TrainingRun.Stop.NONE:
		training.end(after)


func _practice_step() -> void:
	var arts: PlayerMartialArts = _session.martial_arts()
	# Held beside a teacher, the hands are lent what the practice wants (pacing teacher_lends_hand).
	var beside: bool = not teacher_id().is_empty()
	# The command's own refusals come first (weapon, water, kee …), as a single practice's.
	var preview: PracticeResult = arts.preview_practice(_use_id, beside)
	if preview == null:
		training.end(TrainingRun.Stop.INTERRUPTED)
		return
	if preview.failure_reason == PracticeResult.FailureReason.NONE and arts.practice_progress_full(_use_id) and not _conjures():
		training.end(TrainingRun.Stop.PROGRESS_FULL)
		return
	var result: PracticeResult = arts.practice(_use_id, true, false, beside)
	if result == null:
		training.end(TrainingRun.Stop.INTERRUPTED)
		return
	if result.failure_reason == PracticeResult.FailureReason.PRACTICE_CONJURED:
		# Paid for, and its lines (told already) open a fight: the run is interrupted.
		training.took_step(_state())
		training.end(TrainingRun.Stop.INTERRUPTED)
		return
	var after: TrainingRun.Stop = TrainingRun.after_practice(result)
	if after == TrainingRun.Stop.REFUSED:
		# 歇的时候内力也回来: 内力 or 法力 short is mended by a rest too.
		training.refused(arts.last_lines, TrainingRun.rest_mends_practice(result, training.auto_rest), TrainingRun.practice_store_short(result))
		return
	training.took_step(_state(), TrainingLines.improved(result.skill_improvement, result.authored_effect, _skill))
	training.reach = result.basic_level
	training.end(training.towards_goal(after))


## The practice may conjure what it is done for (necromancy.c's 观想虫, killed for 基本咒文): with no
## level left to give it goes on until that comes.
func _conjures() -> bool:
	var policy: PracticePolicy = null if _skill == null else _skill.practice_policy()
	return policy != null and policy.conjuring != null


func _cultivation_step() -> void:
	var arts: PlayerMartialArts = _session.martial_arts()
	var offer: CultivationOffer = arts.cultivation_offer(training.kind)
	if offer == null:
		training.end(TrainingRun.Stop.INTERRUPTED)
		return
	training.reach = offer.cap
	offer.rests = offer.rests and training.auto_rest
	var amount: int = offer.pick(training.target_maximum)
	if amount == CultivationOffer.DONE:
		training.end(TrainingRun.Stop.TARGET)
		return
	if amount == CultivationOffer.REST:
		# Nothing to ask of the command yet: the run rests (_rest()) and picks again.
		training.refused([], true)
		return
	if amount == CultivationOffer.SPENT:
		# More than there is: the command's own word for it.
		amount = maxi(CultivationService.MINIMUM_SOURCE_COST, offer.at_hand + 1)
	var result: CultivationResult
	match training.kind:
		TrainingRun.Kind.EXERCISE:
			result = arts.exercise(amount, true)
		TrainingRun.Kind.MEDITATE:
			result = arts.meditate(amount, true)
		TrainingRun.Kind.RESPIRATE:
			result = arts.respirate(amount, true)
	if result == null:
		training.end(TrainingRun.Stop.INTERRUPTED)
		return
	var after: TrainingRun.Stop = training.after_cultivation(result)
	if after == TrainingRun.Stop.REFUSED:
		training.refused(arts.last_lines, TrainingRun.rest_mends_cultivation(result))
		return
	# The maximum's line (你的内力增强了！), after the sitting down one.
	var kept: Array[ColoredLine] = []
	if result.completion == CultivationResult.Completion.MAXIMUM_INCREASED:
		kept = arts.last_lines.slice(1)
	training.took_step(_state(), kept)
	training.end(after)
