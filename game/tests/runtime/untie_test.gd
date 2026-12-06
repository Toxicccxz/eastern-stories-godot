extends RefCounted

## 师娘彩蛋 花紫会 H2 (DECISIONS「七娘与解缆」): 油流麻香手's 「解缆」 (perform untie) — only for one
## 七娘 taught it, one hand, 15 force; played, the player stands in a 守 and the opponent's next
## move this round wins them a hand by 讨 whether it lands, is parried or is dodged (H1's 讨 wins
## only a landed one). No cap is raised: a blow that lands earns the same one hand. A round that
## ends with no move at them leaves it spent for nothing, and the log says so. An NPC's perform at
## them is the move it waited for. Data first, then the scheduler.
## TEST-ONLY fixtures, each marked where used: the fighters' skills, marks and force, the scripted
## draws, the guard set by hand.
const Fixtures := preload("res://tests/runtime/combat_encounter_scheduler_test.gd")
const Beats := preload("res://tests/runtime/combat_beats_test.gd")
const PLAYER: StringName = Fixtures.ACTOR_ID
const ENEMY: StringName = Fixtures.TARGET_ID
const ID: StringName = Fixtures.ENCOUNTER_ID
const SPICY: StringName = &"spicyclaw"
const PERFORM: StringName = &"untie"
const ACTION: StringName = &"perform.untie"
const KEY: StringName = &"perform/untie"
const MARK: String = "学了解缆"
const WASTED: String = "这一下白摆了"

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
	_test_missed_blow_earns()
	_test_landed_blow_earns_once()
	_test_wasted()
	_test_parts()
	BattlePace.manual_turns = pace_turns
	BattlePace.stance = pace_stance
	return {"assertions": _count, "failures": _failures.duplicate()}


func _test_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var skill: SkillDefinition = catalog.skill(SPICY)
	var perform: PerformFunction = SpecialFunctions.perform(PERFORM)
	_check(perform is UntiePerform and perform.label == "「解缆」" and perform.earns_on_next_blow and not perform.ends_busy_on_guard and perform.in_busy_of.is_empty() and perform.own_busy == 0, "「解缆」: a 守 that earns on the next blow, nothing else")
	_check(skill.perform_functions.has(PERFORM) and skill.performs(PERFORM, _learned([MARK])) and not skill.performs(PERFORM, _learned([])), "油流麻香手 lists it; her mark its condition")
	_check(skill.perform_number(PERFORM, "force") == 15 and catalog.pacing().beat_rules().cost_of_action(KEY) == 1, "15 force, one hand")
	var tip: String = BattleActionPresentationCatalog.new().tooltip_for(ACTION)
	_check(tip.contains("打中、架住、闪开都算") and tip.contains("每回合最多多一手") and tip.contains("白摆") and tip.contains("用 15 点内力"), "its button says what it does and costs: %s" % tip)
	# Out of a fight the file refuses, nothing spent.
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	var force: int = f.bindings[0].state.recovery.inner_force.current
	var context := SpecialContext.new(SpecialSide.new(PLAYER, f.bindings[0].state, ActionBusyState.new()), [], func(_n: int) -> int: return 0, catalog)
	_check(not PerformService.perform(context, PERFORM) and context.fail_line != null and f.bindings[0].state.recovery.inner_force.current == force, "out of a fight: refused, nothing spent")


## Every draw 0: the enemy's moves are dodged or parried. Without 「解缆」 nothing is won (H1); in it,
## the first move at the player wins one hand (讨), 15 force spent.
func _test_missed_blow_earns() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	_npc_beats[ENEMY] = 2
	_advance(f)
	var force: int = f.bindings[0].state.recovery.inner_force.current
	_check(f.scheduler.unaffordable_action_reason(KEY, f.bindings).is_empty(), "taught, in a fight: lit")
	_check(_order(f, ACTION), "「解缆」 ordered")
	_advance(f, 0.0)
	_check(f.bindings[0].state.recovery.inner_force.current == force - 15, "15 force spent (%d → %d)" % [force, f.bindings[0].state.recovery.inner_force.current])
	_run_round(f)
	var beats: CombatRoundBeats = f.scheduler.round_beats_of(PLAYER)
	_check(not _any_landed(f, ENEMY), "the enemy's moves missed")
	_check(f.scheduler.earned_count(PLAYER) == 1 and _logged(f, "抢得一手（讨）"), "a move that missed still won the hand (讨): %d %s" % [f.scheduler.earned_count(PLAYER), beats.earned])
	_check(not f.scheduler._untied.has(PLAYER) and not _logged(f, WASTED), "the 守 met its move: gone, not wasted") # TEST-ONLY


## The top draws: the enemy's moves land. In 「解缆」 the first wins the hand; the second wins
## nothing more (the round's cap of one).
func _test_landed_blow_earns_once() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(Beats.TopRandom.new())
	f.bindings[0].relationship.mark_lethal_target(ENEMY) # TEST-ONLY: a landed blow does not end a friendly fight
	f.bindings[1].relationship.mark_lethal_target(PLAYER)
	f.bindings[0].state.vitality = CharacterResourceState.new(4000, 4000, 4000) # TEST-ONLY
	_npc_beats[ENEMY] = 2
	_advance(f)
	_check(_order(f, ACTION), "「解缆」 ordered")
	_advance(f, 0.0)
	_run_round(f)
	_check(_any_landed(f, ENEMY), "the enemy's moves landed")
	_check(f.scheduler.earned_count(PLAYER) == 1, "one hand won, no more (cap one): %d" % f.scheduler.earned_count(PLAYER))


## Played as the player's last hand, after the enemy's only one: no move comes, the round ends,
## the 守 is spent for nothing and the log says so.
func _test_wasted() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	_npc_beats[ENEMY] = 1
	_advance(f)
	_check(f.scheduler.choose_attack(_quick(f), f.bindings), "a 快 first (one hand)")
	_advance(f, 1.0)
	var steps: int = 0
	while f.scheduler.round_running() and not f.scheduler.waiting_for_player(f.bindings) and steps < 8:
		_advance(f, 1.0)
		steps += 1
	var round: int = f.scheduler.rounds_completed()
	_check(f.scheduler.waiting_for_player(f.bindings) and f.scheduler.round_beats_of(ENEMY) != null and not f.scheduler.round_beats_of(ENEMY).has_beats(), "the enemy's one hand spent; the player's second to play (waiting %s, running %s, steps %d)" % [f.scheduler.waiting_for_player(f.bindings), f.scheduler.round_running(), steps])
	_check(_order(f, ACTION), "「解缆」 as the last hand")
	_advance(f, 0.0)
	steps = 0
	while f.scheduler.rounds_completed() == round and steps < 8:
		_advance(f, 1.0)
		steps += 1
	_check(f.scheduler.earned_count(PLAYER) == 0 and _logged(f, WASTED) and not f.scheduler._untied.has(PLAYER), "no move came: nothing won, 「%s」 (earned %d, untied %s)" % [WASTED, f.scheduler.earned_count(PLAYER), f.scheduler._untied]) # TEST-ONLY


## The parts by hand: the 守's bonus; an NPC's perform at the player wins the hand; a round over
## with it standing is wasted, one standing for a later round is kept.
func _test_parts() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	_advance(f)
	f.scheduler._untied[PLAYER] = f.scheduler.rounds_completed() # TEST-ONLY
	f.scheduler._fill_modifiers(f.bindings) # TEST-ONLY
	_check(f.scheduler._modifiers.read(PLAYER).move_tag == CombatMoveTags.GUARD, "in 「解缆」: a 守, with its bonus")
	f.scheduler._untie_met(PLAYER, f.bindings) # TEST-ONLY: an enemy's perform at the player
	_check(f.scheduler.earned_count(PLAYER) == 1 and not f.scheduler._untied.has(PLAYER), "an NPC's perform at them: the hand won before its blows")
	var g: Fixtures.SchedulerFixture = _fixture(_zeros())
	_advance(g)
	g.scheduler._untied[PLAYER] = g.scheduler.rounds_completed() # TEST-ONLY: for the round to come
	g.scheduler._untie_spent(g.bindings) # TEST-ONLY
	_check(g.scheduler._untied.has(PLAYER) and not _logged(g, WASTED), "standing for a round not yet run: kept")
	g.scheduler._untied[PLAYER] = g.scheduler.rounds_completed() - 1 # TEST-ONLY: the round just run
	g.scheduler._untie_spent(g.bindings) # TEST-ONLY
	_check(not g.scheduler._untied.has(PLAYER) and _logged(g, WASTED), "the round ran out: wasted, said")
	# A player not of 油流麻香手 (no 讨): 「解缆」 met by a move wins nothing.
	var h: Fixtures.SchedulerFixture = _fixture(_zeros())
	h.bindings[0].state.skills.map_skill(&"unarmed", &"") # TEST-ONLY
	_advance(h)
	h.scheduler._untie_met(PLAYER, h.bindings) # TEST-ONLY
	_check(h.scheduler.earned_count(PLAYER) == 0, "no school of 讨: nothing won")


func _run_round(f: Fixtures.SchedulerFixture) -> void:
	var round: int = f.scheduler.rounds_completed()
	BattlePace.manual_turns = false
	var steps: int = 0
	while f.scheduler.rounds_completed() == round and steps < 8:
		_advance(f, 1.0)
		steps += 1
	BattlePace.manual_turns = true


func _any_landed(f: Fixtures.SchedulerFixture, actor_id: StringName) -> bool:
	for event: CombatSchedulerEvent in f.scheduler.events():
		if event.kind != CombatSchedulerEvent.Kind.ORDINARY_OPPORTUNITY_RESOLVED or event.actor_id != actor_id or event.resolution == null:
			continue
		var forward: CombatSingleAttackExecutionResult = event.resolution.forward_result
		if forward != null and forward.ordinary_attack_result != null and forward.ordinary_attack_result.has_base_result and forward.ordinary_attack_result.base_result.outcome == CombatAttackResult.Outcome.HIT:
			return true
	return false


func _quick(f: Fixtures.SchedulerFixture) -> StringName:
	for move: CombatActionDefinition in f.scheduler.player_moves(f.bindings):
		if move.tag == CombatMoveTags.QUICK:
			return move.action_id
	return &""


func _logged(f: Fixtures.SchedulerFixture, text: String) -> bool:
	for event: CombatSchedulerEvent in f.scheduler.events():
		if event.kind != CombatSchedulerEvent.Kind.NPC_CHAT or event.chat == null:
			continue
		for line: VisionLine in event.chat.lines():
			if line.template.contains(text):
				return true
	return false


## 油流麻香手 bare-handed (H1's way), taught 「解缆」, force to spare; the enemy one or two moves a round.
func _fixture(random: CombatRandomSource) -> Fixtures.SchedulerFixture:
	var f: Fixtures.SchedulerFixture = Fixtures.new()._fixture(false)
	var registry := CombatTacticalActionRegistry.new()
	registry.register_policy(AnyMode.new(PERFORM))
	f.scheduler.configure_decisions(Beats._rules())
	f.scheduler.configure_player_tactics(PLAYER, registry)
	f.scheduler.configure_styles(func(_id: StringName) -> CombatStyle: return null)
	_npc_beats = {}
	var costs: Dictionary[StringName, int] = {
		CombatMoveTags.QUICK: 1, CombatMoveTags.HEAVY: 2, CombatMoveTags.FEINT: 1, CombatMoveTags.GUARD: 1, CombatBeatRules.COST_PLAIN: 1, KEY: 1,
	}
	f.scheduler.configure_beats(CombatBeatRules.new(2, costs, 1, true, true), func(id: StringName) -> int: return _npc_beats.get(id, 1))
	var state: CharacterState = f.bindings[0].state
	Beats._learn(f.bindings[0], SPICY, 60) # TEST-ONLY
	state.marks[MARK] = 1 # TEST-ONLY
	state.recovery.inner_force = CharacterInternalResourceState.new(400, 100) # TEST-ONLY
	state.vitality = CharacterResourceState.new(400, 400, 400) # TEST-ONLY
	f.encounter.set_current_target(PLAYER, ENEMY)
	f.random = random
	BattlePace.manual_turns = true
	BattlePace.stance = CombatStance.Value.ATTACK
	return f


## A state holding `marks` (TEST-ONLY).
static func _learned(marks: Array) -> CharacterState:
	var state := CharacterState.new()
	for mark: String in marks:
		state.marks[mark] = 1
	return state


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
	return f.scheduler.player_tactics().submit(CombatTacticalRequest.new(StringName("untie-%d" % _requests), ID, PLAYER, action, CombatTacticalRequest.Category.MARTIAL_SPECIAL), true, ID, f.bindings).accepted()


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append("untie: " + label)
