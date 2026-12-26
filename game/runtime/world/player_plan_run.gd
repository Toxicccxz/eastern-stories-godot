class_name PlayerPlanRun
extends PlayerTrainingRun

## Native (请教一页 二; DECISIONS「师父的安排」, after DECISIONS_HISTORY「修炼帖」): one run along a TrainingPlan with
## a teacher — the lessons and the practices it names, each a PlayerTrainingRun of its own taken to
## its end before the next (a level of the lowest skill at a time, then every practice), so every
## step, every rest and every stop is the single run's. `training` is the whole of it for the one
## that shows it (TrainingProgress: the count, the rests, why it ended); finish() tells it in one
## piece (TrainingLines.plan()). The potential at hand when it begins (`budget`) is a hard cap: a
## lesson costs one point and none is taken past it; practice costs none.
## 只学整级 (DECISIONS「只学整级」; with pacing learn_steady_gain): before a level's lessons the run
## takes them on a stand-in (LessonTrial.take_level()); a level the potential left does not pay
## for is passed over and the others go on, so no point is left in half a level. A run with no
## rest to take (a timed errand, no water) passes the levels the 精 at hand does not pay for too,
## and practises each art the whole levels the 气 and 神 at hand pay, none of a level they do
## not; one that rests on the water the player carries, those it lasts for: that is as far as it
## was arranged (TrainingPlan.estimate() tells it so beforehand).
## 练完是歇好的 (DECISIONS「练完是歇好的」): the rest a run ends with is the whole run's, taken once
## after its last step (PlayerTrainingRun._rest_at_end()); its steps do not each end with one.

var plan: TrainingPlan
## The most potential to spend: what was at hand as the run began.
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
## Skills whose next level is not to be had this time (not paid for).
var _passed: Array[StringName] = []
## The run left what it could not rest for (`_bar`: no rest to take, or no water left for one).
var _bar: String = ""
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


## `p_budget`: the most potential to spend (below 0: all the plan found at hand).
func _init(session: WorldSessionController, teacher: TeacherService, p_plan: TrainingPlan, p_budget: int = -1) -> void:
	super(session, TrainingRun.Kind.LEARN, &"" if p_plan.members.is_empty() else p_plan.members[0].skill_id)
	_teacher = teacher
	plan = p_plan
	budget = p_plan.potential if p_budget < 0 else mini(p_budget, p_plan.potential)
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


func under_way() -> PlayerTrainingRun:
	return _leg if _leg != null else self


func rows() -> Array[TrainingPlan.Row]:
	var state: CharacterState = _state()
	var out: Array[TrainingPlan.Row] = []
	for member: TrainingPlan.Member in plan.members:
		var row := TrainingPlan.Row.new()
		row.skill_id = member.skill_id
		row.how = member.how
		row.from = member.level
		row.to = state.skills.raw_level(member.skill_id)
		row.learned_from = _learned_from.get(member.skill_id, 0)
		row.learned_to = state.skills.learned_progress(member.skill_id)
		out.append(row)
	return out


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


## The next step: a level's lessons for the lowest skill while the potential pays for it, then
## the practices; false (the run ended) when none is left to take.
func _begin_leg() -> bool:
	if not can_act():
		training.end(TrainingRun.Stop.INTERRUPTED)
		return false
	var state: CharacterState = _state()
	var whole: bool = GameContent.catalog().pacing().learn_steady_gain
	while not _lessons_done:
		var next: TrainingPlan.Member = plan.next_lesson(_levels(), _passed)
		var left: int = budget - spent()
		if next == null or left <= 0:
			_budget_out = _budget_out or next != null
			break
		var price: int = left
		if whole:
			var trial: LessonTrial = _teacher.lesson_trial()
			if trial == null:
				training.end(TrainingRun.Stop.INTERRUPTED)
				return false
			price = trial.take_level(next.skill_id, left)
			if price <= 0 and trial.missed in [LessonTrial.Miss.TIRED, LessonTrial.Miss.THIRSTY]:
				# This level asks more 精 than is at hand with no rest to take, or more rests than the
				# water lasts for: the others go on.
				_bar = trial.bar if trial.missed == LessonTrial.Miss.TIRED else TrainingLines.PLAN_WATER
				_passed.append(next.skill_id)
				continue
			if price <= 0 and trial.missed == LessonTrial.Miss.SHORT:
				_budget_out = true
				_passed.append(next.skill_id)
				continue
			if price <= 0:
				# The lesson itself says why it gives nothing (实战经验, its own refusal).
				price = left
		_leg = PlayerTrainingRun.learn(_session, _teacher, next.skill_id)
		_leg.training.target_level = state.skills.raw_level(next.skill_id) + 1
		_leg.training.budget = price
		_member = next
		_dress()
		return true
	if not _lessons_done:
		_lessons_done = true
		_queue = plan.practices()
	while not _queue.is_empty():
		var member: TrainingPlan.Member = _queue.pop_front()
		# The whole levels what is at hand and the rests on the way pay, and none of a level they do
		# not: the art after this one finds them there.
		var offer: PracticeOffer = plan.offer(state, member.skill_id)
		if plan.held_back(state, member.skill_id, offer):
			var bare: LessonTrial = _rests_none()
			_bar = TrainingLines.PLAN_WATER if bare == null else bare.bar
		if offer == null:
			continue
		_leg = PlayerTrainingRun.practice(_session, offer.use_id)
		_leg.beside_id = teacher_id()
		_leg.training.target_level = offer.ceiling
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
			# The potential gave out inside a level (no 只学整级: ES2's draw): the lessons are over.
			_budget_out = plan.next_lesson(_levels(), _passed) != null
			_lessons_done = true
			_queue = plan.practices()
			return true
		TrainingRun.Stop.WASTE_EXPERIENCE:
			# This skill waits on 实战经验: the others go on.
			member.closed = true
			member.closed_lines = TrainingLines.stop_lines(leg, ended.skill(), null)
			return true
		TrainingRun.Stop.REFUSED:
			if not leg.mendable or leg.store_short:
				# The command's own refusal for this skill (its lines say why; 内力 or 法力 short
				# that no rest here brings back is this skill's too): the others go on.
				member.closed = true
				member.closed_lines = leg.refused_lines
				return true
	if _goes_unrested(ended):
		# 精, 气 or 神 short with no rest to take: as far as it was arranged.
		if leg.kind == TrainingRun.Kind.LEARN and not _lessons_done:
			# 精 gave out inside a level (no 只学整级: nothing took the level beforehand, and every
			# lesson asks 精): the lessons are over, the practices ask 气 and 神.
			_lessons_done = true
			_queue = plan.practices()
		else:
			_queue.clear()
		return true
	# A fight, 停止, the teacher out of reach, or no rest to be had: the run ends here.
	_end_with(ended)
	return false


## `ended` stopped for 精, 气 or 神 short and the run has no rest to take for a reason known
## before it began (_rests_none()).
func _goes_unrested(ended: PlayerTrainingRun) -> bool:
	if not ended.training.rest_mends():
		return false
	var trial: LessonTrial = _rests_none()
	if trial == null:
		return false
	_bar = trial.bar
	return true


## The run has no rest to take for a reason known before it began (TeacherService.lesson_trial():
## a timed errand, no water, 自动歇 off): the trial that says why (`bar`); null: it rests.
func _rests_none() -> LessonTrial:
	if not is_instance_valid(_teacher):
		return null
	var trial: LessonTrial = _teacher.lesson_trial()
	return trial if trial != null and trial.resting == LessonTrial.Rests.NONE else null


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
	result.rows = rows()
	for member: TrainingPlan.Member in plan.members:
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
	if not _bar.is_empty():
		result.bar = _bar
		result.notes.append(ColoredLine.new(TranslationServer.translate(_bar)))
	if training.rest_cut and _bar != TrainingLines.PLAN_WATER:
		# (Where the water kept a level from being begun, that line says it already.)
		result.notes.append(ColoredLine.new(training.rest_line))
	_look_ahead()
	var family: FamilyDefinition = catalog.family(_teacher.teaching().family_id) if is_instance_valid(_teacher) and _teacher.teaching() != null else null
	# The master's word on it, where the school has one and the run went its way.
	# (One with a question to send the player off with says that, and no more: finish().)
	if family != null and result.rose() and result.ended_by == null and not _teacher.word_due():
		# His word on the school's own art where one of them rose and the school has lines for it
		# (families.json training.by_skill: the first such in the plan's order), else on the run.
		var about: StringName = &""
		for row: TrainingPlan.Row in result.rows:
			if row.to > row.from and family.training_skill_lines.has(row.skill_id):
				about = row.skill_id
				break
		said = family.training_line(about, result.steps)
	return TrainingLines.plan(result, _teacher.display_name() if is_instance_valid(_teacher) else "", said, catalog)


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
