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
	## The potential set aside likely gives out before the level aimed at.
	var short: bool = false
	## Skill ID -> &"force" / &"mana" where that gives out before its practice is done.
	var short_of: Dictionary[StringName, StringName] = {}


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
	return not estimate(top(), potential).short


## The skill the next lesson is for with the skills at `levels` (skill ID -> level) and `target`
## aimed at: the lowest still short of it and of what this teacher gives; null for none.
func next_lesson(levels: Dictionary[StringName, int], target: int) -> Member:
	var next: Member = null
	for entry: Member in members:
		if entry.how != How.LEARN or entry.closed:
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


## What a run to `target` with at most `budget` potential likely comes to.
func estimate(target: int, budget: int) -> Estimate:
	var told := Estimate.new()
	var progress: Dictionary[StringName, float] = {}
	for entry: Member in members:
		told.levels[entry.skill_id] = entry.level
		progress[entry.skill_id] = float(_state.skills.learned_progress(entry.skill_id))
	var purse: int = clampi(budget, 0, potential)
	var essence: int = 0
	var dearest: int = 0
	while true:
		var next: Member = next_lesson(told.levels, target)
		if next == null:
			break
		dearest = maxi(dearest, next.cost)
		var level: int = told.levels[next.skill_id]
		# improve_skill(): the level comes once the progress is over its square.
		var needed: int = maxi(1, ceili((float((level + 1) * (level + 1)) + 1.0 - progress[next.skill_id]) / next.gain))
		var taken: int = mini(needed, purse - told.lessons)
		told.lessons += taken
		essence += taken * (next.cost * 2 if level == 0 else next.cost)
		if taken < needed:
			told.short = true
			break
		told.levels[next.skill_id] = level + 1
		progress[next.skill_id] = 0.0
	told.minutes = LearnEstimate.rest_minutes(_state, maxi(0, essence - _state.essence.current), _pacing, dearest)
	# A wound is mended once, in the run's first rest.
	var mended: bool = told.minutes > 0
	if mended:
		told.minutes += LearnEstimate.mend_minutes(_state, _pacing)
	for entry: Member in practices():
		var basic: int = told.levels.get(entry.practice_use, _state.skills.raw_level(entry.practice_use))
		var practice: PracticeEstimate = PracticeEstimate.of(_state, entry.practice_use, target, entry.practice_policy, entry.spot_percent, _pacing, basic)
		told.levels[entry.skill_id] = maxi(entry.level, practice.level)
		told.practices += practice.count
		told.minutes += practice.minutes - (practice.mend if mended else 0)
		mended = mended or practice.mend > 0
		if not practice.short_of.is_empty():
			told.short_of[entry.skill_id] = practice.short_of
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
