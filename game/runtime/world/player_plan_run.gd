class_name PlayerPlanRun
extends PlayerTrainingRun

## Native (练功 三; DECISIONS「修炼帖」): one run along a TrainingPlan with a teacher — the lessons
## and the practices it names, each a PlayerTrainingRun of its own taken to its end before the
## next (a level of the lowest skill at a time, then every practice), so every step, every rest
## and every stop is the single run's. `training` is the whole of it for the one that shows it
## (TrainingProgress: the count, the rests, why it ended); finish() tells it in one piece
## (TrainingLines.plan()). The potential set aside (`budget`) is a hard cap: a lesson costs one
## point and none is taken past it; practice costs none.
## 练完是歇好的 (DECISIONS「练完是歇好的」): the rest a run ends with is the whole run's, taken once
## after its last step (PlayerTrainingRun._rest_at_end()); its steps do not each end with one.

var plan: TrainingPlan
## The level aimed at and the most potential to spend.
var target: int = 0
var budget: int = 0
## Once finished: what the run came to.
var result: TrainingPlan.Result

## The step under way and the skill it is for.
var _leg: PlayerTrainingRun
var _member: TrainingPlan.Member
## The lessons are over (the practices follow), and the practices still to take.
var _lessons_done: bool = false
var _queue: Array[TrainingPlan.Member] = []
var _budget_out: bool = false
## The step that broke the run off.
var _ended_by: PlayerTrainingRun
var _spent: int = 0
var _learned_from: Dictionary[StringName, int] = {}
## What the steps over came to (the one under way is added as it goes: _mirror()).
var _steps: int = 0
var _rests: int = 0
var _rest_minutes: int = 0
var _rest_world_seconds: float = 0.0
var _kept: Array[ColoredLine] = []


func _init(session: WorldSessionController, teacher: TeacherService, p_plan: TrainingPlan, p_target: int, p_budget: int) -> void:
	super(session, TrainingRun.Kind.LEARN, p_plan.lead_id)
	_teacher = teacher
	plan = p_plan
	target = p_target
	budget = maxi(0, p_budget)
	var state: CharacterState = _state()
	for member: TrainingPlan.Member in plan.members:
		member.closed = false
		member.closed_lines = []
		_learned_from[member.skill_id] = state.skills.learned_progress(member.skill_id)


func step() -> bool:
	if _resting or training.stopped():
		# Over: the rest the run ends with, begun once and waited for.
		return super()
	if _leg == null and not _begin_leg():
		return _rest_at_end()
	var goes_on: bool = _leg.step()
	_mirror()
	if goes_on or _leg_over():
		return true
	return _rest_at_end()


func resting() -> bool:
	return (_leg != null and _leg.resting()) or super()


func rest_minutes() -> int:
	return _leg.rest_minutes() if _leg != null else super()


func cancel() -> void:
	if _leg != null:
		var ended: PlayerTrainingRun = _leg
		ended.cancel()
		_mirror()
		_fold()
		# Its own rest was broken off as it was stopped (a fight, the page gone): told as that,
		# with the rest's line, as a run of one skill is.
		if ended.training.stop != TrainingRun.Stop.CANCELLED:
			_last_rest_tried = true
			_end_with(ended)
			return
	# The rest the run ends with stops with it.
	super()


## Whether a level came of the run (TrainingProgress: the gain's moment on the stage).
func gained() -> bool:
	var state: CharacterState = _state()
	for member: TrainingPlan.Member in plan.members:
		if state.skills.raw_level(member.skill_id) > member.level:
			return true
	return false


func _wind_up() -> void:
	if _leg != null or _resting:
		cancel()


## The potential the run has spent so far.
func spent() -> int:
	# obj/user.c reset() can give potential back during a rest. Each leg already
	# separates those gains from the potential paid for its own lessons.
	return _spent + (_leg.training.spent() if _leg != null and _leg.training.kind == TrainingRun.Kind.LEARN else 0)


## The next step: a lesson for the lowest skill short of the level aimed at while potential set
## aside is left, then the practices; false (the run ended) when none is left to take.
func _begin_leg() -> bool:
	if not can_act():
		training.end(TrainingRun.Stop.INTERRUPTED)
		return false
	var state: CharacterState = _state()
	if not _lessons_done:
		var next: TrainingPlan.Member = plan.next_lesson(_levels(), target)
		var left: int = budget - spent()
		if next != null and left > 0:
			_leg = PlayerTrainingRun.learn(_session, _teacher, next.skill_id)
			_leg.training.target_level = state.skills.raw_level(next.skill_id) + 1
			_leg.training.budget = left
			_member = next
			_dress()
			return true
		_budget_out = next != null
		_lessons_done = true
		_queue = plan.practices()
	var arts: PlayerMartialArts = _session.martial_arts()
	while not _queue.is_empty():
		var member: TrainingPlan.Member = _queue.pop_front()
		if state.skills.mapped_skill(member.practice_use) != member.skill_id:
			continue
		var offer: PracticeOffer = PracticeOffer.through(state, GameContent.catalog(), member.practice_use, arts.preview_practice(member.practice_use, true), member.spot_percent)
		if offer == null or offer.level >= target:
			continue
		_leg = PlayerTrainingRun.practice(_session, member.practice_use)
		_leg.beside_id = teacher_id()
		_leg.training.target_level = mini(target, offer.ceiling)
		_member = member
		_dress()
		return true
	training.end(TrainingRun.Stop.BUDGET if _budget_out else TrainingRun.Stop.TARGET)
	return false


## The step is the run's own in everything but its goal: how it rests, what it holds.
func _dress() -> void:
	_leg.auto_rest = auto_rest
	_leg.settles = settles
	# The rest at the end is the whole run's.
	_leg.ends_rested = false
	# A level at a time whether settled or not: the step ends at its own level, not at each lesson.
	_leg.training.through = true
	_leg.window_holds = window_holds
	training.skill_id = _leg.training.skill_id


## `training` says what the steps so far come to.
func _mirror() -> void:
	var leg: TrainingRun = _leg.training
	training.steps = _steps + leg.steps
	training.rests = _rests + leg.rests
	training.rest_minutes = _rest_minutes + leg.rest_minutes
	training.rest_world_seconds = _rest_world_seconds + leg.rest_world_seconds
	training.fed = training.fed or leg.fed
	training.after = TrainingRun.Snapshot.of(_state(), training.skill_id)


## The step under way is over: what it came to is the run's.
func _fold() -> void:
	var leg: TrainingRun = _leg.training
	_spent = spent()
	_steps += leg.steps
	_rests += leg.rests
	_rest_minutes += leg.rest_minutes
	_rest_world_seconds += leg.rest_world_seconds
	for line: ColoredLine in leg.kept:
		if not _kept.any(func(said: ColoredLine) -> bool: return said.text == line.text):
			_kept.append(line)
	_leg = null


## The step stopped: on to the next (true), or the run ends with it.
func _leg_over() -> bool:
	var ended: PlayerTrainingRun = _leg
	var leg: TrainingRun = ended.training
	var member: TrainingPlan.Member = _member
	_fold()
	match leg.stop:
		TrainingRun.Stop.TARGET, TrainingRun.Stop.LEVEL_UP, TrainingRun.Stop.PROGRESS_FULL:
			return true
		TrainingRun.Stop.BUDGET:
			_budget_out = plan.next_lesson(_levels(), target) != null
			_lessons_done = true
			_queue = plan.practices()
			return true
		TrainingRun.Stop.WASTE_EXPERIENCE:
			# This skill waits on 实战经验: the others go on.
			member.closed = true
			member.closed_lines = TrainingLines.stop_lines(leg, ended.skill(), null, 0)
			return true
		TrainingRun.Stop.REFUSED:
			if not leg.mendable:
				# The command's own refusal for this skill (its lines say why): the others go on.
				member.closed = true
				member.closed_lines = leg.refused_lines
				return true
	# A fight, 停止, the teacher out of reach, or no rest to be had: the run ends here.
	_end_with(ended)
	return false


## The run ends as its step `ended` did, for that step's reason.
func _end_with(ended: PlayerTrainingRun) -> void:
	var leg: TrainingRun = ended.training
	_ended_by = ended
	training.cost = leg.cost
	training.have = leg.have
	training.required = leg.required
	training.mendable = leg.mendable
	training.rest_line = leg.rest_line
	training.end(leg.stop)


func _levels() -> Dictionary[StringName, int]:
	var state: CharacterState = _state()
	var levels: Dictionary[StringName, int] = {}
	for member: TrainingPlan.Member in plan.members:
		levels[member.skill_id] = state.skills.raw_level(member.skill_id)
	return levels


func _told() -> Array[ColoredLine]:
	var state: CharacterState = _state()
	var catalog: ContentCatalog = GameContent.catalog()
	result = TrainingPlan.Result.new()
	for member: TrainingPlan.Member in plan.members:
		if member.how == TrainingPlan.How.NONE:
			continue
		var row := TrainingPlan.Row.new()
		row.skill_id = member.skill_id
		row.how = member.how
		row.from = member.level
		row.to = state.skills.raw_level(member.skill_id)
		row.learned_from = _learned_from.get(member.skill_id, 0)
		row.learned_to = state.skills.learned_progress(member.skill_id)
		result.rows.append(row)
		for line: ColoredLine in member.closed_lines:
			if not result.notes.any(func(said: ColoredLine) -> bool: return said.text == line.text):
				result.notes.append(line)
	result.steps = training.steps
	result.spent = spent()
	result.left = state.progression.potential - state.progression.potential_spent
	result.rests = training.rests
	result.rest_minutes = training.rest_minutes
	result.fed = training.fed
	result.budget_out = _budget_out
	result.kept = _kept
	if _ended_by != null:
		result.ended_by = _ended_by.training
		result.ended_skill = _ended_by.skill()
		result.ended_basic = catalog.skill(_ended_by.use_id()) if not _ended_by.use_id().is_empty() else null
	elif training.stop == TrainingRun.Stop.CANCELLED or training.stop == TrainingRun.Stop.INTERRUPTED:
		# Broken off between two steps: told as the run's own stop.
		result.ended_by = training
	_look_ahead()
	var family: FamilyDefinition = catalog.family(_teacher.teaching().family_id) if is_instance_valid(_teacher) and _teacher.teaching() != null else null
	var said: String = ""
	# The master's word on it, where the school has one and the run went its way.
	# (One with a question to send the player off with says that, and no more: finish().)
	if family != null and result.rose() and result.ended_by == null and not _teacher.word_due():
		said = family.training_line(plan.lead_id if plan.path.each else &"", result.steps)
	return TrainingLines.plan(result, plan, _teacher.display_name() if is_instance_valid(_teacher) else "", said, catalog)


## What the student would do next along this path, read from the teacher's quotes as they stand:
## a skill of it waits on 实战经验; lessons are left and no potential; or he has no more to give.
func _look_ahead() -> void:
	if result.ended_by != null or not is_instance_valid(_teacher) or not _teacher.can_teach():
		return
	var more: bool = false
	var taught: bool = false
	for member: TrainingPlan.Member in plan.members:
		var quote: LearnQuote = _teacher.quote(member.skill_id)
		if quote == null or not quote.taught():
			continue
		taught = true
		if quote.ceiling > quote.level:
			more = true
		elif quote.bound == LearnQuote.Bound.EXPERIENCE and result.next.is_empty():
			result.next = &"experience"
			result.next_skill = member.skill_id
	if not result.next.is_empty():
		return
	if more and result.left <= 0:
		result.next = &"potential"
	elif taught and not more:
		result.next = &"teacher"
