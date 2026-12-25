class_name TrainingRun
extends RefCounted

## Continuous 请教, 练习, 打坐, 冥思 and 修行 (owner, 2026-10-19; DECISIONS「连续修炼」): the
## same ES2 command again and again, each step through its own service with fresh facts,
## so nothing about a step changes. ES2's commands set no busy and take no count; this
## keeps what the run did: the steps taken, the player's state before and after, the
## lines kept from the steps (a level's, a skill_improved() effect's, a maximum's), the
## refusing command's own lines, and why it stopped.
## A step is looked at first (LearnPreview, PracticeService.weak_progress_full()): one that would
## spend and gain nothing is not taken, and the run says why instead (owner, 2026-10-19). One that
## is refused at no cost is taken: its own lines say why. A cultivation goes to a goal
## (target_maximum), what each sitting spends picked by the game (CultivationOffer; DECISIONS
## 「打坐的气由游戏挑」): none of them spends for nothing.
## 自动歇 (成长曲线 B; pacing training_auto_rest): a stop for 精, 气 or 神 short (rest_mends())
## need not end the run: the player rests (歇到回满) and resume() takes the same run on, its count,
## its summary and its look-ahead as before; the run keeps how often and how long it rested.

enum Kind { LEARN, PRACTICE, EXERCISE, MEDITATE, RESPIRATE }

enum Stop {
	NONE,
	## The command refused (its lines say why) or came to something else than progress
	## (practice's conjured 观想虫).
	REFUSED,
	## The skill gained a level.
	LEVEL_UP,
	## Looked at first: learn would spend all the gin left (gin not above the cost).
	WASTE_ESSENCE,
	## Looked at first: learn would spend gin on a level combat_exp does not reach yet.
	WASTE_EXPERIENCE,
	## Looked at first: practice in weak mode has the next level's progress already.
	PROGRESS_FULL,
	## A fight, a fall, the menu or the teacher out of reach.
	INTERRUPTED,
	## The player stopped it.
	CANCELLED,
	## MAX_STEPS taken without a rest (a guard: every run ends on its own well before).
	LIMIT,
	## The skill reached the level aimed at (快结算: target_level); 打坐 / 冥思 / 修行 its goal
	## (target_maximum).
	TARGET,
	## 快结算: the potential set aside for the run (budget) is spent.
	BUDGET,
}

const MAX_STEPS: int = 999

## The cultivations refused for 精, 气 or 神 short (the cost, or the 70% exercise.c, meditate.c
## and respirate.c ask of the other two): a rest brings them back.
const MENDED_CULTIVATION: Array[int] = [
	CultivationResult.FailureReason.INSUFFICIENT_ESSENCE,
	CultivationResult.FailureReason.INSUFFICIENT_VITALITY,
	CultivationResult.FailureReason.INSUFFICIENT_SPIRIT,
	CultivationResult.FailureReason.ESSENCE_BELOW_HEALTH_THRESHOLD,
	CultivationResult.FailureReason.VITALITY_BELOW_HEALTH_THRESHOLD,
	CultivationResult.FailureReason.SPIRIT_BELOW_HEALTH_THRESHOLD,
]
## practice_skill()'s checks a rest mends (PracticePolicy.refusal()): kee and sen; where the rest
## is fed, force and mana too (rest_mends_practice()). The weapon and the water it wants are not
## the rest's.
const MENDED_PRACTICE: Array[StringName] = [&"kee", &"sen"]
## 内力 and 法力 by the same names: what the rests of a run that takes them bring back as well.
const STORES: Array[StringName] = [&"force", &"mana"]


## The player's numbers a run changes.
class Snapshot:
	extends RefCounted
	var essence: int
	var vitality: int
	var spirit: int
	var inner_force: int
	var mana: int
	var atman: int
	## 内力, 法力, 灵力's maxima (no rest changes them: they are not in a drift).
	var inner_force_maximum: int
	var mana_maximum: int
	var atman_maximum: int
	var potential: int
	var level: int
	var learned: int

	## Adds what changed from `then` to `now` (a rest's drift).
	func add_change(then: Snapshot, now: Snapshot) -> void:
		essence += now.essence - then.essence
		vitality += now.vitality - then.vitality
		spirit += now.spirit - then.spirit
		inner_force += now.inner_force - then.inner_force
		mana += now.mana - then.mana
		atman += now.atman - then.atman
		potential += now.potential - then.potential
		level += now.level - then.level
		learned += now.learned - then.learned

	static func of(state: CharacterState, skill_id: StringName) -> Snapshot:
		var snapshot := Snapshot.new()
		snapshot.essence = state.essence.current
		snapshot.vitality = state.vitality.current
		snapshot.spirit = state.spirit.current
		snapshot.inner_force = state.recovery.inner_force.current
		snapshot.mana = state.recovery.mana.current
		snapshot.atman = state.recovery.atman.current
		snapshot.inner_force_maximum = state.recovery.inner_force.maximum
		snapshot.mana_maximum = state.recovery.mana.maximum
		snapshot.atman_maximum = state.recovery.atman.maximum
		snapshot.potential = state.progression.potential - state.progression.potential_spent
		snapshot.level = state.skills.raw_level(skill_id) if not skill_id.is_empty() else 0
		snapshot.learned = state.skills.learned_progress(skill_id) if not skill_id.is_empty() else 0
		return snapshot


var kind: Kind
## The skill a step improves: learn's, practice's special skill; &"" for cultivation.
var skill_id: StringName
var steps: int = 0
var stop: Stop = Stop.NONE
var before: Snapshot
var after: Snapshot
## improve_skill()'s and skill_improved()'s lines, the maximum's, in order.
var kept: Array[ColoredLine] = []
## The refusing command's own lines (Stop.REFUSED).
var refused_lines: Array[ColoredLine] = []
## What the look ahead saw: learn's gin cost, the gin left, the combat_exp it needs.
var cost: int = 0
var have: int = 0
var required: int = 0
## The goal of 打坐, 冥思 and 修行: the maximum to reach; CultivationOffer.FILL (0): the current value
## filled up past it, the maximum as it is.
var target_maximum: int = 0
## Native (练功 一; DECISIONS「快结算」): the run goes on over levels and raised maxima to its goal;
## what its steps said alike (a level's line, a maximum's) is kept once. False: it stops at each, as
## ES2's player would look up.
var through: bool = false
## The goal of 请教 and 练习: the level to stop at (0: none); 请教's alone: the most potential to
## spend (-1: no such cap).
var target_level: int = 0
var budget: int = -1
## 练习's: the level of the basic skill practised through (practice.c gives no level past it); a
## cultivation's: the bottleneck, how far the maximum goes now.
var reach: int = 0
## The player ate and drank where they rested (DECISIONS「师门管茶饭」).
var fed: bool = false
## The stop (WASTE_ESSENCE, or a REFUSED step's) is for 精, 气 or 神 short: a rest mends it.
var mendable: bool = false
## The step was refused for 内力 or 法力 short (a practice's): mended only by a rest that is fed,
## and where that rest brought no more, the skill's own stop, not the run's.
var store_short: bool = false
## 自动歇 is on for this run (the stop lines leave out the 歇到回满 hint).
var auto_rest: bool = false
## 自动歇: the rests taken during the run, the world seconds and game minutes they lasted.
var rests: int = 0
var rest_world_seconds: float = 0.0
var rest_minutes: int = 0
## Said after the stop: the line of a rest that ended the run (有人来袭 …), or why none could
## begin (no water …); "" when none.
var rest_line: String = ""
## The rest the run ended with (练完是歇好的) was cut short: `rest_line` says by what (断水, 有人来袭 …).
var rest_cut: bool = false
## What the rests changed (精, 气, 神 back; 内力, 法力, 灵力 back by heal_up()), not the steps: the
## summary tells the steps' own change.
var drift: Snapshot = Snapshot.new()
## Steps since the run began or last rested (what MAX_STEPS counts).
var _stretch: int = 0


func _init(p_kind: Kind, p_skill_id: StringName, state: CharacterState) -> void:
	kind = p_kind
	skill_id = p_skill_id
	before = Snapshot.of(state, skill_id)
	after = before


func stopped() -> bool:
	return stop != Stop.NONE


## 打坐, 冥思 or 修行, not a skill's run.
func cultivates() -> bool:
	return kind in [Kind.EXERCISE, Kind.MEDITATE, Kind.RESPIRATE]


## The store the run cultivates (内力, 法力, 灵力) in `seen`: (current, maximum).
func store_in(seen: Snapshot) -> Vector2i:
	match kind:
		Kind.MEDITATE:
			return Vector2i(seen.mana, seen.mana_maximum)
		Kind.RESPIRATE:
			return Vector2i(seen.atman, seen.atman_maximum)
	return Vector2i(seen.inner_force, seen.inner_force_maximum)


## Whether the run raised the skill's level, or the maximum it cultivates.
func gained() -> bool:
	return after.level > before.level if not cultivates() else store_in(after).y > store_in(before).y


## A step was taken (and paid for). (A run to a goal says a raised maximum's line once.)
func took_step(state: CharacterState, lines: Array[ColoredLine] = []) -> void:
	steps += 1
	_stretch += 1
	after = Snapshot.of(state, skill_id)
	for line: ColoredLine in lines:
		if not (through or cultivates()) or not kept.any(func(said: ColoredLine) -> bool: return said.text == line.text):
			kept.append(line)
	if stop == Stop.NONE and _stretch >= MAX_STEPS:
		stop = Stop.LIMIT


## The step was refused (or conjured): its own lines say why; `for_rest` when it was for 精, 气
## or 神 short (rest_mends_cultivation(), rest_mends_practice()).
func refused(lines: Array[ColoredLine], for_rest: bool = false, for_store: bool = false) -> void:
	refused_lines = lines
	mendable = for_rest
	store_short = for_store
	stop = Stop.REFUSED


func end(why: Stop) -> void:
	if stop == Stop.NONE:
		stop = why


## The potential the run's own steps spent.
func spent() -> int:
	return before.potential - after.potential + drift.potential


## A lesson's or a practice's `outcome` (after_learn(), after_practice()) seen with the run's goal:
## a run that goes through levels stops at its level or with its potential spent, not at each level.
func towards_goal(outcome: Stop) -> Stop:
	if outcome != Stop.NONE and outcome != Stop.LEVEL_UP:
		return outcome
	if target_level > 0 and after.level >= target_level:
		return Stop.TARGET
	if budget >= 0 and spent() >= budget:
		return Stop.BUDGET
	return Stop.NONE if through else outcome


## The run stopped for 精, 气 or 神 short: a rest would let it go on.
func rest_mends() -> bool:
	return mendable and stop in [Stop.WASTE_ESSENCE, Stop.REFUSED]


## A rest of `world_seconds` (`minutes` game minutes) was taken during the run.
func rested(world_seconds: float, minutes: int) -> void:
	rests += 1
	rest_world_seconds += maxf(world_seconds, 0.0)
	rest_minutes += maxi(minutes, 0)


## After a rest that mended the stop: the same run goes on, as if it had not stopped (`state`:
## the player now, the numbers the look-ahead and the progress read). What the rest changed
## goes to `drift`.
func resume(state: CharacterState) -> void:
	stop = Stop.NONE
	mendable = false
	refused_lines = []
	cost = 0
	have = 0
	required = 0
	_stretch = 0
	var now: Snapshot = Snapshot.of(state, skill_id)
	drift.add_change(after, now)
	after = now


## 练完是歇好的 (pacing training_ends_rested): the run, over, rested once more. Why it stopped and
## what its steps did stand as they are; what the rest brought back is the rest's (`drift`).
func rested_at_end(state: CharacterState) -> void:
	var now: Snapshot = Snapshot.of(state, skill_id)
	drift.add_change(after, now)
	after = now


## 自动歇 holds back while 朱鸿雪's task runs against its time (god.c's task_time): a rest would
## spend it unasked. The player rests by hand (歇到回满) if they choose.
static func rest_held_back(state: CharacterState) -> bool:
	return state.quest.has_task() and not state.quest.is_expired()


## A cultivation refused for 精, 气 or 神 short.
static func rest_mends_cultivation(result: CultivationResult) -> bool:
	return result != null and MENDED_CULTIVATION.has(result.failure_reason)


## A practice refused for kee or sen short.
## `fed` (DECISIONS「歇的时候内力也回来」): the rest would be had where the school feeds it, and
## brings 内力 and 法力 back as well (heal_up()).
static func rest_mends_practice(result: PracticeResult, fed: bool = false) -> bool:
	if result == null:
		return false
	if result.failure_reason == PracticeResult.FailureReason.PRACTICE_HOOK_REJECTED and MENDED_PRACTICE.has(result.refusal):
		return true
	return fed and practice_store_short(result)


## A practice refused for 内力 or 法力 short (PracticePolicy.refusal()'s &"force", &"mana").
static func practice_store_short(result: PracticeResult) -> bool:
	return (
		result != null and STORES.has(result.refusal)
		and result.failure_reason in [PracticeResult.FailureReason.PRACTICE_HOOK_REJECTED, PracticeResult.FailureReason.PRACTICE_FORCE_REJECTED]
	)


## The learn that LearnPreview.next() saw next for a student with `combat_experience`:
## Stop.NONE to take it.
func look_at_learn(preview: LearnResult, combat_experience: int) -> Stop:
	if not LearnPreview.wastes(preview):
		return Stop.NONE
	cost = preview.calculated_essence_cost
	if preview.completion == LearnResult.Completion.NO_PROGRESS_INSUFFICIENT_ESSENCE:
		have = preview.essence_before
		mendable = true
		return Stop.WASTE_ESSENCE
	required = preview.required_combat_experience
	have = combat_experience
	return Stop.WASTE_EXPERIENCE


## A learn taken: Stop.NONE to go on.
static func after_learn(result: LearnResult) -> Stop:
	if result.failure_reason != LearnResult.FailureReason.NONE:
		return Stop.REFUSED
	match result.completion:
		LearnResult.Completion.LEVEL_INCREASED:
			return Stop.LEVEL_UP
		LearnResult.Completion.PROGRESSED:
			return Stop.NONE
	# NO_PROGRESS_*: the look ahead's to keep away; its lines say what happened.
	return Stop.REFUSED


## A practice taken: Stop.NONE to go on.
static func after_practice(result: PracticeResult) -> Stop:
	if result.failure_reason != PracticeResult.FailureReason.NONE:
		return Stop.REFUSED
	return Stop.LEVEL_UP if result.completion == PracticeResult.Completion.LEVEL_INCREASED else Stop.NONE


## A cultivation taken: Stop.NONE to go on, until the maximum is the one aimed at.
func after_cultivation(result: CultivationResult) -> Stop:
	if result.failure_reason != CultivationResult.FailureReason.NONE:
		return Stop.REFUSED
	return Stop.TARGET if target_maximum > 0 and result.maximum_after >= target_maximum else Stop.NONE
