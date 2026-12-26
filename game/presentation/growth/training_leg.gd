class_name TrainingLeg
extends RefCounted

## 练功演出 (DECISIONS「跟师父学」): one skill's part in the show of a run. A run a master arranged goes
## through several, and its steps are done before the show begins (快结算), so the parts are laid out
## from what the run came to (PlayerTrainingRun.rows()): each skill that moved, where its ink begins
## and ends, how the figure is shown at it, for how long. Presentation only.

var skill: SkillDefinition
## What the stroke is headed with: the skill, or what a cultivation is doing (打坐到 50).
var title: String = ""
## TrainingShow.form_for() for it.
var form: Dictionary = {}
var moves: TrainingMoves
## Learned in this run, an art with moves of its own: the master goes through them (`form` first).
var first: bool = false
## The stroke's ends (LevelInk.tell()) and where the run began and got on it, in levels and shares
## of one, or a cultivation's maximum.
var ink_from: float = 0.0
var ink_to: float = 1.0
var began: float = 0.0
var came_to: float = 0.0
var by_levels: bool = true
var seconds: float = 0.0


## The part of `run` its step under way is for, as it stands now: what a run is shown by while its
## steps are still being taken.
static func now(run: PlayerTrainingRun, what: String) -> TrainingLeg:
	var step: PlayerTrainingRun = run.under_way()
	if step.training.cultivates():
		return _sitting(run, what)
	for row: TrainingPlan.Row in run.rows():
		if row.skill_id == step.training.skill_id:
			return _of(run, step.training.kind, step.use_id(), row)
	return null


## The parts of a run whose steps are all taken, in its own order, as many as `trip` seconds hold: an
## art learned for the first time before one with moves, one that rose before one that did not.
static func all(run: PlayerTrainingRun, what: String) -> Array[TrainingLeg]:
	if run.training.cultivates():
		return [_sitting(run, what)]
	var rows: Array[TrainingPlan.Row] = run.rows()
	var alone: bool = rows.size() == 1
	var found: Array[TrainingLeg] = []
	for row: TrainingPlan.Row in rows:
		if alone or row.to > row.from or row.learned_to != row.learned_from:
			var leg: TrainingLeg = _of(run, run.training.kind, run.use_id(), row)
			if not leg.form.is_empty():
				leg.seconds = leg.least(not run.teacher_id().is_empty(), alone)
				found.append(leg)
	var ranked: Array[TrainingLeg] = found.duplicate()
	ranked.sort_custom(func(a: TrainingLeg, b: TrainingLeg) -> bool: return a._weight() > b._weight() or (a._weight() == b._weight() and found.find(a) < found.find(b)))
	var room: float = float(GrowthFx.training().get("trip", 5.0))
	var kept: Array[TrainingLeg] = []
	for leg: TrainingLeg in ranked:
		if kept.is_empty() or leg.seconds <= room:
			kept.append(leg)
			room -= leg.seconds
	return found.filter(func(leg: TrainingLeg) -> bool: return kept.has(leg))


## The arts `run` teaches for the first time that a master goes through once its steps are taken: what
## is told of them waits for that (GrowthMoments.waiting_for).
static func to_go_through(run: PlayerTrainingRun) -> Array[StringName]:
	var out: Array[StringName] = []
	if run.training.cultivates() or run.teacher_id().is_empty():
		return out
	for row: TrainingPlan.Row in run.rows():
		if row.from == 0 and has_form(GameContent.catalog().skill(row.skill_id)):
			out.append(row.skill_id)
	return out


## Where `run` stands now, step by step, is taken in; false: it has gone on to another skill.
func follows(run: PlayerTrainingRun) -> bool:
	var step: PlayerTrainingRun = run.under_way()
	if step.training.cultivates():
		var store: Vector2i = step.training.store_in(TrainingRun.Snapshot.of(run.state(), &""))
		came_to = maxf(came_to, store.y if step.training.target_maximum > 0 else store.x)
		ink_to = maxf(ink_to, came_to)
		return skill == null
	if skill == null or step.training.skill_id != skill.skill_id:
		return false
	var state: CharacterState = run.state()
	came_to = maxf(came_to, progress_of(state.skills.raw_level(skill.skill_id), state.skills.learned_progress(skill.skill_id)))
	ink_to = maxf(ink_to, ceilf(came_to - 0.02))
	return true


## The least time it takes to see what it is: the master's going through it, one round of a drill,
## a stroke; for a skill with no moves a glimpse. `alone`: the run is this skill's only, whose time
## the feel gives (a drill still gets its round).
func least(taught: bool, alone: bool) -> float:
	if first:
		return TrainingShow.form_seconds(moves.pieces.size())
	var round_seconds: float = TrainingShow.first_round_seconds(form)
	if round_seconds > 0.0:
		return round_seconds
	if alone:
		return 0.0
	if form.has("round"):
		return TrainingShow.strokes_seconds(mini(int(GrowthFx.training().get("strokes", 3)), moves.pieces.size()), taught)
	return float(GrowthFx.training().get("leg", 0.8))


## How far the ink is with `share` (0 … 1) of the part gone by.
func at(share: float) -> float:
	return lerpf(began, came_to, clampf(share, 0.0, 1.0))


func rose() -> bool:
	return floori(came_to) > floori(began)


func _weight() -> int:
	return (8 if first else 0) + (4 if has_form(skill) else 0) + (2 if rose() else 0) + (1 if moves != null and moves.any() else 0)


static func _of(run: PlayerTrainingRun, kind: TrainingRun.Kind, use_id: StringName, row: TrainingPlan.Row) -> TrainingLeg:
	var catalog: ContentCatalog = GameContent.catalog()
	var state: CharacterState = run.state()
	var leg := TrainingLeg.new()
	leg.skill = catalog.skill(row.skill_id)
	leg.title = TranslationServer.translate(leg.skill.display_name)
	leg.form = TrainingShow.form_for(kind, leg.skill, use_id, state.equipment.primary_weapon_skill_type())
	leg.began = progress_of(row.from, row.learned_from)
	leg.came_to = maxf(leg.began, progress_of(row.to, row.learned_to))
	leg.ink_from = row.from
	# To the level it got to; to the next where it stands between two.
	leg.ink_to = maxf(ceilf(leg.came_to - 0.02), row.from + 1.0)
	if leg.form.get("form", "") == TrainingShow.FORM_STRIKE:
		leg.moves = TrainingMoves.of(leg.skill, state, catalog)
		leg.first = row.from == 0 and row.to > 0 and has_form(leg.skill) and not run.teacher_id().is_empty()
		if leg.first:
			leg.form["first"] = true
		if run.settles and leg.moves.any():
			leg.form = TrainingShow.at_pace(leg.form)
	return leg


## Whether a master has something to go through when `skill` is first learned: an art with moves of
## its own. (A basic skill's are the weapon's plain cuts, which everyone has.)
static func has_form(skill: SkillDefinition) -> bool:
	return skill != null and skill.kind == SkillDefinition.Kind.SPECIALIZED and skill.action_set() != null and not skill.action_set().actions().is_empty()


## A level with its share of the next one (improve_skill()'s own measure).
static func progress_of(level: int, learned: int) -> float:
	return level + clampf(float(learned) / float((level + 1) * (level + 1) + 1), 0.0, 0.98)


static func _sitting(run: PlayerTrainingRun, what: String) -> TrainingLeg:
	var training: TrainingRun = run.training
	var leg := TrainingLeg.new()
	leg.title = ShownText.of(what)
	leg.form = TrainingShow.form_for(training.kind, null, &"")
	leg.by_levels = false
	var was: Vector2i = training.store_in(training.before)
	var is_now: Vector2i = training.store_in(TrainingRun.Snapshot.of(run.state(), &""))
	if training.target_maximum > 0:
		leg.began = was.y
		leg.came_to = is_now.y
		leg.ink_to = maxi(training.target_maximum, is_now.y)
	else:
		# Filled up past its maximum (内力蓄到 …): the current value.
		leg.began = was.x
		leg.came_to = maxi(was.x, is_now.x)
		leg.ink_to = maxi(is_now.x, is_now.y * 2)
	leg.ink_from = leg.began
	leg.ink_to = maxf(leg.ink_to, leg.ink_from + 1.0)
	return leg
