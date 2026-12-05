extends RefCounted

## 师娘彩蛋第二批 B1 (DECISIONS「顾停云与回锋」): 步玄七诀's 「回锋」 (perform backstroke) — only for
## one taught it, only in the busy 「玄羽乱舞」 left and once there; the round waits on the player's
## busy beat for it (or 收势, which passes it up), the rest greyed; played, the player stands guard
## as one not busy with a 守's bonus, and the next blow dodged or parried ends the busy, landed
## leaves it. Data first, then the scheduler.
## TEST-ONLY fixtures, each marked where used: the fighters' skills, marks and force, the scripted
## draws, a busy set by hand.
const Fixtures := preload("res://tests/runtime/combat_encounter_scheduler_test.gd")
const Beats := preload("res://tests/runtime/combat_beats_test.gd")
const PLAYER: StringName = Fixtures.ACTOR_ID
const ENEMY: StringName = Fixtures.TARGET_ID
const ID: StringName = Fixtures.ENCOUNTER_ID
const SKILL: StringName = &"mysterrier"
const PERFORM: StringName = &"backstroke"
const ACTION: StringName = &"perform.backstroke"
const KEY: StringName = &"perform/backstroke"
const HASTEN: StringName = &"perform.hasten"
const MARK: String = "学了回锋"
const ONLY: String = "忙着，只使得出「回锋」"

## The fixture's fight is a SCRIPTED one (TEST-ONLY): the perform's own policy, taking it.
class AnyMode:
	extends CombatPerformTacticalPolicy

	func supports_mode(_mode: int) -> bool:
		return true


var _count: int = 0
var _failures: Array[String] = []
var _npc_beats: Dictionary[StringName, int] = {}
var _requests: int = 0


func run_all(_tree: SceneTree) -> Dictionary[String, Variant]:
	var pace_turns: bool = BattlePace.manual_turns
	var pace_stance: CombatStance.Value = BattlePace.stance
	_test_data()
	_test_opening()
	_test_no_opening()
	_test_guard_settles()
	_test_pass()
	_test_steady_snapshot()
	BattlePace.manual_turns = pace_turns
	BattlePace.stance = pace_stance
	return {"assertions": _count, "failures": _failures.duplicate()}


func _test_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var skill: SkillDefinition = catalog.skill(SKILL)
	var perform: PerformFunction = SpecialFunctions.perform(PERFORM)
	_check(skill.perform_functions.has(PERFORM) and skill.perform_when.get(PERFORM).key == MARK and skill.perform_number(PERFORM, "force") == 10, "步玄七诀 lists 「回锋」, her mark its condition, 10 force")
	_check(perform.label == "「回锋」" and perform.in_busy_of == &"hasten" and perform.ends_busy_on_guard and catalog.pacing().beat_rules().cost_of_action(KEY) == 1, "one hand, only in 「玄羽乱舞」's busy, standing guard")
	_check(SpecialFunctions.perform(&"hasten").own_busy == 3, "「玄羽乱舞」 still leaves busy 3 (hasten.c, untouched)")
	var policy := CombatPerformTacticalPolicy.new(PERFORM)
	_check(not policy.blocks_when_busy and CombatPerformTacticalPolicy.new(&"hasten").blocks_when_busy, "the busy holds every perform back but this one")
	var tip: String = BattleActionPresentationCatalog.new().tooltip_for(ACTION)
	_check(tip.contains("「玄羽乱舞」之后") and tip.contains("用 10 点内力"), "its button says when it can be played and what it costs: %s" % tip)


## 「玄羽乱舞」 ordered: its busy is marked as its; the round waits on the busy beat, only 「回锋」 lit;
## played, one hand and 10 force, the opening spent, the player on guard.
func _test_opening() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	_npc_beats[ENEMY] = 3
	_advance(f)
	_check(f.scheduler.waiting_for_player(f.bindings) and f.scheduler.unaffordable_action_reason(KEY, f.bindings) == "只在「玄羽乱舞」之后的忙里使得出", "not busy: greyed, 「只在「玄羽乱舞」之后的忙里使得出」 (%s)" % f.scheduler.unaffordable_action_reason(KEY, f.bindings))
	_check(_order(f, HASTEN), "「玄羽乱舞」 ordered")
	_advance(f, 0.0)
	var player: CombatSliceCharacterBinding = f.bindings[0]
	_check(player.busy.is_busy() and player.busy.left_by == &"hasten", "its busy is its own (%d, %s)" % [player.busy.busy_value, player.busy.left_by])
	_check(f.scheduler.busy_opening(f.bindings) == PERFORM, "the opening: 「回锋」")
	_check(f.scheduler.waiting_for_player(f.bindings), "busy, the round waits on the player's beat for it")
	_check(f.scheduler.unaffordable_action_reason(KEY, f.bindings).is_empty(), "「回锋」 lit")
	_check(f.scheduler.unaffordable_action_reason(&"perform/hasten", f.bindings) == ONLY and f.scheduler.unaffordable_moves(f.bindings).values().all(func(reason: String) -> bool: return reason == ONLY), "the rest greyed: 「%s」" % ONLY)
	_check(not f.scheduler.choose_attack(_any_move(f), f.bindings), "a move is refused")
	var force: int = player.state.recovery.inner_force.current
	var busy: int = player.busy.busy_value
	_check(_order(f, ACTION), "「回锋」 ordered")
	_advance(f, 0.0)
	_check(player.state.recovery.inner_force.current == force - 10 and player.busy.left_by.is_empty(), "10 force spent, the opening spent (%d → %d)" % [force, player.state.recovery.inner_force.current])
	_check(f.scheduler.beats_now(PLAYER, f.bindings).spent.has(KEY), "one hand paid: %s" % [f.scheduler.beats_now(PLAYER, f.bindings).spent])
	_check(f.scheduler._steady.has(PLAYER) or player.busy.busy_value < busy, "the player on guard (or the guard already met a blow)") # TEST-ONLY
	_check(f.scheduler.busy_opening(f.bindings).is_empty(), "no second 「回锋」 in the same busy")


## A busy no perform left (失衡), or one untaught: no opening, no wait.
func _test_no_opening() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	_npc_beats[ENEMY] = 1
	_advance(f)
	f.bindings[0].busy.start_busy(2) # TEST-ONLY: thrown off balance
	_check(f.scheduler.busy_opening(f.bindings).is_empty() and f.scheduler.unaffordable_action_reason(KEY, f.bindings) == "只在「玄羽乱舞」之后的忙里使得出", "失衡's busy: no opening")
	var untaught: Fixtures.SchedulerFixture = _fixture(_zeros())
	untaught.bindings[0].state.marks.erase(MARK)
	_advance(untaught)
	untaught.bindings[0].busy.start_busy(2) # TEST-ONLY
	untaught.bindings[0].busy.left_by = &"hasten" # TEST-ONLY: 「玄羽乱舞」's
	_check(untaught.scheduler.busy_opening(untaught.bindings).is_empty() and not untaught.scheduler.waiting_for_player(untaught.bindings), "untaught: no opening, no wait")
	var force: int = f.bindings[0].state.recovery.inner_force.current
	var context := SpecialContext.new(SpecialSide.new(PLAYER, f.bindings[0].state, ActionBusyState.new()), [], func(_n: int) -> int: return 0, GameContent.catalog())
	_check(not PerformService.perform(context, PERFORM) and context.fail_line != null and f.bindings[0].state.recovery.inner_force.current == force, "not busy, out of the fight: the file refuses, nothing spent (%s)" % context.fail_line)


## The next blow at one on guard: dodged or parried ends the busy; landed leaves it.
func _test_guard_settles() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	var player: CombatSliceCharacterBinding = f.bindings[0]
	player.busy.start_busy(2) # TEST-ONLY
	f.scheduler._steady[PLAYER] = f.scheduler._logical_cycle # TEST-ONLY
	f.scheduler._settle_guard(PLAYER, CombatAttackResult.Outcome.HIT, false, f.bindings) # TEST-ONLY
	_check(player.busy.busy_value == 2 and not f.scheduler._steady.has(PLAYER), "landed: the busy goes on, the guard down")
	f.scheduler._steady[PLAYER] = f.scheduler._logical_cycle # TEST-ONLY
	f.scheduler._settle_guard(PLAYER, CombatAttackResult.Outcome.PARRY, false, f.bindings) # TEST-ONLY
	_check(not player.busy.is_busy() and not f.scheduler._steady.has(PLAYER), "parried: the busy ends")
	player.busy.start_busy(2) # TEST-ONLY
	f.scheduler._steady[PLAYER] = f.scheduler._logical_cycle # TEST-ONLY
	f.scheduler._settle_guard(PLAYER, CombatAttackResult.Outcome.DODGE, false, f.bindings) # TEST-ONLY
	_check(not player.busy.is_busy(), "dodged: the busy ends")
	# Played against an enemy that only guards (every draw 0: no blow comes): the busy is held while
	# the guard stands, then the guard lapses (a round and the next at most) and the busy goes on —
	# never stuck.
	var g: Fixtures.SchedulerFixture = _fixture(_zeros())
	_npc_beats[ENEMY] = 2
	_advance(g)
	_order(g, HASTEN)
	_advance(g, 0.0)
	var busy: int = g.bindings[0].busy.busy_value
	_check(_order(g, ACTION), "「回锋」 ordered")
	_advance(g, 0.0)
	_check(g.scheduler._steady.has(PLAYER) and g.bindings[0].busy.busy_value == busy, "on guard, its hand its own: the busy as it was (%d)" % g.bindings[0].busy.busy_value) # TEST-ONLY
	var held: int = 0
	var steps: int = 0
	while g.bindings[0].busy.is_busy() and steps < 12:
		_advance(g, 1.0)
		if g.scheduler._steady.has(PLAYER) and g.bindings[0].busy.busy_value == busy: # TEST-ONLY
			held += 1
		if g.scheduler.waiting_for_player(g.bindings):
			g.scheduler.yield_round(g.bindings)
		steps += 1
	_check(held > 0 and not g.bindings[0].busy.is_busy() and not g.scheduler._steady.has(PLAYER), "held while on guard (%d steps), then the guard lapsed and the busy ran out (%d steps)" % [held, steps]) # TEST-ONLY


## 收势 in the opening passes it up: no beats given up, the busy goes on, no wait again.
func _test_pass() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	_npc_beats[ENEMY] = 3
	_advance(f)
	_order(f, HASTEN)
	_advance(f, 0.0)
	_check(f.scheduler.waiting_for_player(f.bindings), "waiting on 「回锋」")
	var yielded: int = f.scheduler.beats_now(PLAYER, f.bindings).yielded
	_check(f.scheduler.yield_round(f.bindings) and f.bindings[0].busy.left_by.is_empty() and f.scheduler.beats_now(PLAYER, f.bindings).yielded == yielded, "收势: passed up, no beat given up")
	_check(f.scheduler.busy_opening(f.bindings).is_empty() and not f.scheduler.waiting_for_player(f.bindings), "no wait again in that busy")


## On guard the blow at the player meets them as one not busy (no dodge and parry cut to a third).
func _test_steady_snapshot() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	var player: CombatSliceCharacterBinding = f.bindings[0]
	var enemy: CombatSliceCharacterBinding = f.bindings[1]
	player.busy.start_busy(2) # TEST-ONLY
	var move: CombatActionDefinition = CombatSliceProjectionBuilder.build_action_selection_input(enemy).current_action_set().actions()[0]
	var plain := CombatRoundModifiers.new()
	_check(CombatSliceProjectionBuilder.build_attack_input(enemy, player, move, plain).defender.busy, "busy: met as busy")
	var guarded := CombatRoundModifiers.new()
	guarded.side(PLAYER).steady = true
	_check(not CombatSliceProjectionBuilder.build_attack_input(enemy, player, move, guarded).defender.busy, "on guard: met as one not busy")


func _any_move(f: Fixtures.SchedulerFixture) -> StringName:
	var moves: Array[CombatActionDefinition] = f.scheduler.player_moves(f.bindings)
	return &"" if moves.is_empty() else moves[0].action_id


func _logged(f: Fixtures.SchedulerFixture, text: String) -> bool:
	for event: CombatSchedulerEvent in f.scheduler.events():
		if event.kind != CombatSchedulerEvent.Kind.NPC_CHAT or event.chat == null:
			continue
		for line: VisionLine in event.chat.lines():
			if line.template.contains(text):
				return true
	return false


## 步玄七诀 on the player's dodge and move, taught 「回锋」, force well over its limit (玄羽乱舞's
## surplus 70); the enemy one or two moves a round.
func _fixture(random: CombatRandomSource) -> Fixtures.SchedulerFixture:
	var f: Fixtures.SchedulerFixture = Fixtures.new()._fixture(false)
	var registry := CombatTacticalActionRegistry.new()
	registry.register_policy(AnyMode.new(PERFORM))
	registry.register_policy(AnyMode.new(&"hasten"))
	f.scheduler.configure_decisions(Beats._rules())
	f.scheduler.configure_player_tactics(PLAYER, registry)
	f.scheduler.configure_styles(func(_id: StringName) -> CombatStyle: return null)
	_npc_beats = {}
	var costs: Dictionary[StringName, int] = {
		CombatMoveTags.QUICK: 1, CombatMoveTags.HEAVY: 2, CombatMoveTags.FEINT: 1, CombatMoveTags.GUARD: 1, CombatBeatRules.COST_PLAIN: 1, KEY: 1, &"perform/hasten": 1,
	}
	f.scheduler.configure_beats(CombatBeatRules.new(2, costs, 1, true, true), func(id: StringName) -> int: return _npc_beats.get(id, 1))
	var state: CharacterState = f.bindings[0].state
	state.skills.set_raw_level(SKILL, 60) # TEST-ONLY
	state.skills.set_raw_level(&"dodge", 60) # TEST-ONLY
	state.skills.set_raw_level(&"move", 60) # TEST-ONLY
	state.skills.map_skill(&"dodge", SKILL)
	state.skills.map_skill(&"move", SKILL)
	state.marks[MARK] = 1 # TEST-ONLY
	state.recovery.inner_force = CharacterInternalResourceState.new(400, 100) # TEST-ONLY: 300 over
	state.vitality = CharacterResourceState.new(400, 400, 400) # TEST-ONLY
	f.encounter.set_current_target(PLAYER, ENEMY)
	f.random = random
	BattlePace.manual_turns = true
	BattlePace.stance = CombatStance.Value.ATTACK
	return f


## Every draw 0 (TEST-ONLY): the attack's gates fail, the blow is dodged or parried.
static func _zeros() -> ScriptedCombatRandomSource:
	var draws: Array[int] = []
	for _n: int in 2000:
		draws.append(0)
	return ScriptedCombatRandomSource.new(draws)


func _advance(f: Fixtures.SchedulerFixture, seconds: float = 1.0) -> CombatSchedulerAdvanceResult:
	return f.scheduler.advance(seconds, true, ID, f.bindings, f.random, f.effects)


func _order(f: Fixtures.SchedulerFixture, action: StringName) -> bool:
	_requests += 1
	return f.scheduler.player_tactics().submit(CombatTacticalRequest.new(StringName("backstroke-%d" % _requests), ID, PLAYER, action, CombatTacticalRequest.Category.MARTIAL_SPECIAL), true, ID, f.bindings).accepted()


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append("backstroke: " + label)
