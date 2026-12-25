class_name TrainingPlan
extends RefCounted

## Native (练功 三; DECISIONS「修炼帖」): one run along a TrainingPathDefinition with one teacher —
## which of its skills rise by lessons (potential, 精), which by practice (气, 内力; no potential),
## in what order, and what a level aimed at and a potential set aside likely come to. The steps
## are ES2's own learn and practice, one after another (PlayerPlanRun): the plan only chooses the
## next one and says beforehand what it sees. Nothing is drawn or changed by looking.
##
## The order: lessons first, always for the lowest of the path's skills (the first named where
## two stand level), a level at a time, until each is at the level aimed at, as far as this
## teacher takes it, or the potential set aside is spent; then every practice, each as far as its
## basic skill now stands. A school's skill is practised rather than taught where practice
## raises it (it is enabled, practice_skill() does not refuse, its basic skill is or will be
## above it): practice costs no potential.

enum How {
	## Nothing to gain here now (the page says why: `quote`, `unmapped`, `refused`).
	NONE,
	LEARN,
	PRACTICE,
}


class Member:
	extends RefCounted
	var skill_id: StringName
	var level: int = 0
	## The teacher's quote for it (null: not asked, not taught).
	var quote: LearnQuote
	## How far lessons take it here (its level where they take it nowhere), a lesson's 精 and what
	## one likely adds (LearnEstimate.mean_gain()).
	var ceiling: int = 0
	var cost: int = 0
	var gain: float = 1.0
	## The uses it is enabled on and can be practised through now, with the place's percent for
	## each (DECISIONS「练功的地方」), as the map found them; of them, the one the plan practises
	## it through (&"": none; the one that takes it furthest), with what a practice costs.
	var practice_uses: Array[StringName] = []
	var practice_spots: Dictionary[StringName, int] = {}
	var practice_use: StringName = &""
	var practice_policy: PracticePolicy
	var spot_percent: int = 100
	## Practice would raise it but for this: it is enabled on no use, or practice_skill() refuses
	## now (no weapon, no 内力: the refusal's own result).
	var unmapped: bool = false
	var refused: PracticeResult
	var how: How = How.NONE
	## The furthest this plan can take it.
	var reach: int = 0
	## A step found it goes no further (PlayerPlanRun), with the lines that said so.
	var closed: bool = false
	var closed_lines: Array[ColoredLine] = []


## What a run to a level with a potential set aside likely comes to.
class Estimate:
	extends RefCounted
	## Skill ID -> the level likely reached.
	var levels: Dictionary[StringName, int] = {}
	## The potential likely spent, the practices on the way, the game minutes the rests take.
	var lessons: int = 0
	var practices: int = 0
	var minutes: int = 0
	## The rests the run takes as reckoned step by step (the one it ends with too, where it ends
	## rested).
	var rests: int = 0
	## The potential set aside likely gives out before the level aimed at.
	var short: bool = false
	## Skill ID -> &"force" / &"mana" where that gives out before its practice is done.
	var short_of: Dictionary[StringName, StringName] = {}
	## The levels and the potential are the run's own to the point (lessons that draw nothing,
	## counted on a stand-in: `trials`, for a run whose rests are sure, that needs none or has
	## none to take); the page says them without 大约.
	var exact: bool = false
	## The run has no rest to take and ends where 精, 气 or 神 gives out, short of what was asked;
	## `bar`: why it has none, a TrainingLines message for the slip ("" unsaid).
	var tired: bool = false
	var bar: String = ""


## One skill of a run that was made: where it stood and stands (level, learning progress).
class Row:
	extends RefCounted
	var skill_id: StringName
	var how: How = How.NONE
	var from: int = 0
	var to: int = 0
	var learned_from: int = 0
	var learned_to: int = 0


## A run along the plan, once over (PlayerPlanRun), for TrainingLines.plan().
class Result:
	extends RefCounted
	var rows: Array[Row] = []
	## Lessons and practices taken; the potential spent and what is left; the rests on the way.
	var steps: int = 0
	var spent: int = 0
	var left: int = 0
	var rests: int = 0
	var rest_minutes: int = 0
	var fed: bool = false
	## The potential set aside gave out with a lesson still to take.
	var budget_out: bool = false
	## The step that broke the run off (a fight, 停止, no rest to be had), with the skill it was
	## for and the basic skill under a practice; null when the run went its whole way.
	var ended_by: TrainingRun
	var ended_skill: SkillDefinition
	var ended_basic: SkillDefinition
	## What the steps said that is kept (a level's line, a skill_improved() effect's), and the
	## lines of the skills that went no further (实战经验不足 …).
	var kept: Array[ColoredLine] = []
	var notes: Array[ColoredLine] = []
	## What the student would do next, where the run shows it: &"experience" (`next_skill` waits
	## on 实战经验), &"potential" (none left), &"teacher" (the path is at this teacher's end); &"".
	var next: StringName = &""
	var next_skill: StringName = &""

	func rose() -> bool:
		for row: Row in rows:
			if row.to > row.from or row.learned_to != row.learned_from:
				return true
		return false


var path: TrainingPathDefinition
## The skill the path is about (an `each` path's {skill}; else the first that rises).
var lead_id: StringName = &""
var members: Array[Member] = []
## The potential at hand.
var potential: int = 0
## 请教一页 一 (DECISIONS「请教的价钱是准的」): () -> a fresh LessonTrial of this teacher's lessons
## for this student (TeacherService.lesson_trial()); with pacing learn_steady_gain estimate() counts
## the lessons on it instead of reckoning them from the average. Not set: the average, as before.
var trials: Callable = Callable()

var _state: CharacterState
var _pacing: PacingDefinition


## `members` as the map found them (skill_id, quote, cost, the practice's use and refusal); the
## plan settles how each rises. `lead_id`: the skill an `each` path names.
static func of(p_path: TrainingPathDefinition, p_lead_id: StringName, p_members: Array[Member], state: CharacterState, pacing: PacingDefinition) -> TrainingPlan:
	var plan := TrainingPlan.new()
	plan.path = p_path
	plan.members = p_members
	plan.potential = maxi(0, state.progression.potential - state.progression.potential_spent)
	plan._state = state
	plan._pacing = pacing
	for member: Member in p_members:
		member.level = state.skills.raw_level(member.skill_id)
		member.ceiling = member.level if member.quote == null or not member.quote.taught() else maxi(member.level, member.quote.ceiling)
		member.gain = LearnEstimate.mean_gain(state, member.skill_id)
		member.reach = member.level
		member.how = How.NONE
	# Lessons first: a practice goes as far as its basic skill will stand.
	for member: Member in p_members:
		if member.practice_uses.is_empty():
			plan._by_lessons(member)
	for member: Member in p_members:
		if member.practice_uses.is_empty():
			continue
		# Through the use that takes it furthest (one enabled on 剑法 and 招架 both: the higher).
		var furthest: int = member.level
		for use_id: StringName in member.practice_uses:
			var basic: Member = plan.member(use_id)
			var basic_reach: int = basic.reach if basic != null and basic.how == How.LEARN and plan.potential > 0 else state.skills.raw_level(use_id)
			if basic_reach > furthest:
				furthest = basic_reach
				member.practice_use = use_id
				member.spot_percent = int(member.practice_spots.get(use_id, 100))
		if furthest > member.level:
			member.how = How.PRACTICE
			member.reach = furthest
		else:
			member.practice_use = &""
			plan._by_lessons(member)
	# Nothing to pay a lesson with: what only lessons raise stays as it is this time (the levels
	# a run can aim at are those something reaches).
	if plan.potential <= 0:
		for member: Member in p_members:
			if member.how == How.LEARN:
				member.how = How.NONE
				member.reach = member.level
	# The road is about what rises on it: a school's skill that cannot (not learned yet, its own
	# conditions unmet) leaves its basic skill to name it.
	var named: Member = plan.member(p_lead_id)
	plan.lead_id = p_lead_id if named != null and plan.moves(named) else &""
	if plan.lead_id.is_empty():
		for member: Member in p_members:
			if plan.moves(member):
				plan.lead_id = member.skill_id
				break
	return plan


## `entry` rises on a run now: by practice, or by lessons with potential to pay for them.
func moves(entry: Member) -> bool:
	return entry.how == How.PRACTICE or (entry.how == How.LEARN and potential > 0)


func _by_lessons(member: Member) -> void:
	if member.ceiling > member.level:
		member.how = How.LEARN
		member.reach = member.ceiling


func member(skill_id: StringName) -> Member:
	for entry: Member in members:
		if entry.skill_id == skill_id:
			return entry
	return null


## Something on this path rises now: a practice, or a lesson with potential to pay for it.
func open() -> bool:
	for entry: Member in members:
		if moves(entry):
			return true
	return false


## The levels a run can aim at: one above the lowest of what rises, up to the furthest any goes.
func bottom() -> int:
	var lowest: int = -1
	for entry: Member in members:
		if moves(entry) and (lowest < 0 or entry.level < lowest):
			lowest = entry.level
	return lowest + 1


func top() -> int:
	var highest: int = 0
	for entry: Member in members:
		if moves(entry):
			highest = maxi(highest, entry.reach)
	return highest


## The level offered first: the next multiple of `step` above the lowest (the whole path: all of it).
func first_target(step: int) -> int:
	if path != null and path.whole:
		return top()
	@warning_ignore("integer_division")
	return clampi(((bottom() - 1) / maxi(1, step) + 1) * maxi(1, step), bottom(), top())


## The potential at hand likely pays for all of it (a `whole` path is offered only then).
func covered() -> bool:
	return not estimate(top(), potential, true).short


## The skill the next lesson is for with the skills at `levels` (skill ID -> level) and `target`
## aimed at: the lowest still short of it and of what this teacher gives; null for none. `but`:
## skills left out (an estimate's: those a lesson gave nothing to).
func next_lesson(levels: Dictionary[StringName, int], target: int, but: Array[StringName] = []) -> Member:
	var next: Member = null
	for entry: Member in members:
		if entry.how != How.LEARN or entry.closed or but.has(entry.skill_id):
			continue
		var level: int = levels.get(entry.skill_id, entry.level)
		if level >= mini(target, entry.ceiling):
			continue
		if next == null or level < int(levels.get(next.skill_id, next.level)):
			next = entry
	return next


## The skills practised once the lessons are done, in the path's order.
func practices() -> Array[Member]:
	var out: Array[Member] = []
	for entry: Member in members:
		if entry.how == How.PRACTICE and not entry.closed:
			out.append(entry)
	return out


## What a run to `target` with at most `budget` potential comes to: counted lesson by lesson on a
## stand-in where lessons draw nothing (`trials`, pacing learn_steady_gain: the run's own numbers),
## else reckoned from learn.c's average (likely numbers). `rests_aside`: what the potential pays
## for, whether or not the run has a rest to take now (covered()).
func estimate(target: int, budget: int, rests_aside: bool = false) -> Estimate:
	var told := Estimate.new()
	var progress: Dictionary[StringName, float] = {}
	for entry: Member in members:
		told.levels[entry.skill_id] = entry.level
		progress[entry.skill_id] = float(_state.skills.learned_progress(entry.skill_id))
	var purse: int = clampi(budget, 0, potential)
	var trial: LessonTrial = trials.call() as LessonTrial if _pacing.learn_steady_gain and trials.is_valid() else null
	if trial != null and rests_aside:
		trial.resting = LessonTrial.Rests.SURE
	# A run with no rest to take (PlayerPlanRun: it ends at the first step it cannot pay).
	var unrested: bool = trial != null and trial.resting == LessonTrial.Rests.NONE
	# The run's rests, reckoned step by step: with 练完是歇好的 the time is all of theirs.
	var rested: bool = LearnEstimate.ends_rested(_pacing) and not unrested
	var ledger: RestLedger = null if unrested else RestLedger.of(_state, _pacing)
	if trial != null:
		trial.ledger = ledger
	var essence: int = 0
	var dearest: int = 0
	var stuck: Array[StringName] = []
	while true:
		var next: Member = next_lesson(told.levels, target, stuck)
		if next == null:
			break
		var level: int = told.levels[next.skill_id]
		if trial != null:
			# The run's own step (PlayerPlanRun): lessons of the lowest skill until its next level
			# or the end of the potential set aside.
			var left: int = purse - told.lessons
			var given: int = trial.take_to(next.skill_id, level + 1, left)
			told.lessons += given
			if trial.student.skills.raw_level(next.skill_id) > level:
				told.levels[next.skill_id] = level + 1
			elif trial.tired:
				told.tired = true
				break
			elif given >= left:
				told.short = true
				break
			else:
				# A lesson gave nothing (its own refusal): the run leaves this skill there.
				stuck.append(next.skill_id)
			continue
		dearest = maxi(dearest, next.cost)
		# improve_skill(): the level comes once the progress is over its square.
		var needed: int = maxi(1, ceili((float((level + 1) * (level + 1)) + 1.0 - progress[next.skill_id]) / next.gain))
		var taken: int = mini(needed, purse - told.lessons)
		told.lessons += taken
		var each: int = next.cost * 2 if level == 0 else next.cost
		essence += taken * each
		if ledger != null:
			ledger.pay(Vector3i(each, 0, 0), Vector3i(each + 1, 0, 0), taken)
		if taken < needed:
			told.short = true
			break
		told.levels[next.skill_id] = level + 1
		progress[next.skill_id] = 0.0
	if trial != null:
		essence = trial.essence
		dearest = trial.dearest
	if not rested and not unrested:
		told.minutes = LearnEstimate.run_minutes(_state, essence, dearest, _pacing)
	# A wound is mended once, in the run's first rest.
	var mended: bool = told.minutes > 0
	# The practices find the skills as the lessons left them.
	var after: CharacterState = _state if trial == null else trial.student
	# With no rest to take, the 气 and 神 the practices before left.
	var at_hand: Vector2i = Vector2i(after.vitality.current, after.spirit.current) if unrested else Vector2i(-1, -1)
	for entry: Member in practices():
		if told.tired:
			break
		var basic: int = told.levels.get(entry.practice_use, _state.skills.raw_level(entry.practice_use))
		var practice: PracticeEstimate = PracticeEstimate.of(after, entry.practice_use, target, entry.practice_policy, entry.spot_percent, _pacing, basic, false, at_hand)
		told.levels[entry.skill_id] = maxi(entry.level, practice.level)
		told.practices += practice.count
		if not practice.short_of.is_empty():
			told.short_of[entry.skill_id] = practice.short_of
		var paid := entry.practice_policy as VitalityInnerForcePracticePolicy
		if unrested:
			told.tired = practice.tired
			if paid != null:
				at_hand -= Vector2i(paid.vitality_cost, paid.spirit_cost) * practice.count
			continue
		if paid != null:
			ledger.pay(Vector3i(0, paid.vitality_cost, paid.spirit_cost), Vector3i(0, paid.required_vitality, paid.required_spirit), practice.count)
		if rested:
			continue
		told.minutes += practice.minutes - (practice.mend if mended else 0)
		mended = mended or practice.mend > 0
	if unrested:
		# The steps what is at hand pays, and no time: the run's own.
		told.exact = true
		told.bar = trial.bar if told.tired else ""
		return told
	# A run that cannot be sure of its rests is the trial's own only while it needs none.
	told.exact = trial != null and (trial.resting == LessonTrial.Rests.SURE or ledger.rests == 0)
	if rested:
		if told.lessons + told.practices > 0:
			ledger.finish()
		told.minutes = ledger.minutes(_pacing)
	told.rests = ledger.rests
	return told


## The use a skill belongs under for the paths: a basic skill is its own; a school's skill the
## first of its uses the student has it enabled on, else the first it can serve.
static func home_use(state: CharacterState, skill: SkillDefinition) -> StringName:
	if skill.kind == SkillDefinition.Kind.BASIC:
		return skill.skill_id
	var uses: Array[StringName] = skill.valid_enabled_uses()
	for use: StringName in uses:
		if state.skills.mapped_skill(use) == skill.skill_id:
			return use
	return uses[0] if not uses.is_empty() else &""


## The skills of `taught` (the teacher's, in his order) each path of `paths` gathers for this
## student, as [path, lead skill, skill IDs] in the paths' order: one entry for an `each` path's
## every school skill (with the basic skill under it) and every basic skill left over, one for
## the others; a path with nothing is left out.
static func gather(paths: Array[TrainingPathDefinition], taught: Array[StringName], state: CharacterState, catalog: ContentCatalog) -> Array[Array]:
	var out: Array[Array] = []
	var home: Dictionary[StringName, StringName] = {}
	for skill_id: StringName in taught:
		var skill: SkillDefinition = catalog.skill(skill_id)
		if skill != null:
			home[skill_id] = home_use(state, skill)
	for path: TrainingPathDefinition in paths:
		if path.whole:
			var all: Array[StringName] = []
			all.assign(home.keys())
			if not all.is_empty():
				out.append([path, &"", all])
			continue
		var mine: Array[StringName] = []
		for skill_id: StringName in home:
			if path.uses.has(home[skill_id]):
				mine.append(skill_id)
		if not path.each:
			if not mine.is_empty():
				out.append([path, &"", _basics_first(mine, catalog)])
			continue
		var stood_on: Array[StringName] = []
		for skill_id: StringName in mine:
			if catalog.skill(skill_id).kind == SkillDefinition.Kind.BASIC:
				continue
			var group: Array[StringName] = []
			if mine.has(home[skill_id]):
				group.append(home[skill_id])
				stood_on.append(home[skill_id])
			group.append(skill_id)
			out.append([path, skill_id, group])
		for skill_id: StringName in mine:
			if catalog.skill(skill_id).kind == SkillDefinition.Kind.BASIC and not stood_on.has(skill_id):
				out.append([path, skill_id, [skill_id] as Array[StringName]])
	return out


static func _basics_first(skills: Array[StringName], catalog: ContentCatalog) -> Array[StringName]:
	var out: Array[StringName] = []
	for kind: int in [SkillDefinition.Kind.BASIC, SkillDefinition.Kind.SPECIALIZED]:
		for skill_id: StringName in skills:
			if catalog.skill(skill_id).kind == kind:
				out.append(skill_id)
	return out
