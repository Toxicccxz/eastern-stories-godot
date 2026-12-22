extends RefCounted

## 师娘彩蛋 花紫会 H2 (DECISIONS「七娘与解缆」): 油流麻香手's 「解缆」 (perform untie) — only for one
## 七娘 taught it, 15 force; played, the player stands in a 守 and the opponent's next
## move this round wins them a hand by 讨 whether it lands, is parried or is dodged (H1's 讨 wins
## only a landed one). No cap is raised: a blow that lands earns the same one hand. A round that
## ends with no move at them leaves it spent for nothing, and the log says so. An NPC's perform at
## them is the move it waited for. 师娘线修补二 甲 (DECISIONS「师娘线修补二 · 甲」): it costs no hand
## (the round waits on the same hand again), and its button is lit only while someone fighting the
## player still has a hand this round and the round's won hand is not theirs yet. Data first, then the scheduler. 「系缆」 (perform moor, H3; DECISIONS
## 「湖心那一夜」) is the same move under the name the night on the lake gave it: one player has one of the two.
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
const MOOR: StringName = &"moor"
const MOOR_ACTION: StringName = &"perform.moor"
const MOOR_KEY: StringName = &"perform/moor"
const MOOR_MARK: String = "学了系缆"
const WASTED: String = "这一下白摆了"
const NOBODY: String = "对面这一回合出不了手"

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
	_test_moor()
	BattlePace.manual_turns = pace_turns
	BattlePace.stance = pace_stance
	return {"assertions": _count, "failures": _failures.duplicate()}


func _test_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var skill: SkillDefinition = catalog.skill(SPICY)
	var perform: PerformFunction = SpecialFunctions.perform(PERFORM)
	_check(perform is UntiePerform and perform.label == "「解缆」" and perform.earns_on_next_blow and not perform.ends_busy_on_guard and perform.in_busy_of.is_empty() and perform.own_busy == 0, "「解缆」: a 守 that earns on the next blow, nothing else")
	_check(perform.costs_no_hand and CombatEncounterScheduler.costs_no_hand(ACTION) and CombatEncounterScheduler.costs_no_hand(MOOR_ACTION) and not CombatEncounterScheduler.costs_no_hand(&"perform.hasten"), "it costs no hand (「系缆」 neither); another perform does")
	_check(skill.perform_functions.has(PERFORM) and skill.performs(PERFORM, _learned([MARK])) and not skill.performs(PERFORM, _learned([])), "油流麻香手 lists it; her mark its condition")
	_check(skill.perform_number(PERFORM, "force") == 15 and skill.perform_number(PERFORM, "soften") == 40 and perform.softens(catalog) == 40 and SpecialFunctions.perform(MOOR).softens(catalog) == 40 and SpecialFunctions.perform(&"hasten").softens(catalog) == 0, "15 force; the move that meets it 40% lighter (「系缆」 the same; another perform none)")
	var tip: String = BattleActionPresentationCatalog.new().tooltip_for(ACTION)
	_check(tip.contains("不占拍") and tip.contains("伤你轻 40%") and tip.contains("打中、架住、闪开都算") and tip.contains("每回合最多多一拍") and tip.contains("还出得了手才摆得出") and tip.contains("用 15 点内力"), "its button says what it does and costs: %s" % tip)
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
	var now: CombatRoundBeats = f.scheduler.beats_now(PLAYER, f.bindings)
	_check(now.remaining == 2 and now.spent.is_empty() and f.scheduler.waiting_for_player(f.bindings) and f.scheduler._untied.has(PLAYER), "no hand paid: both hands still theirs, the fight waits on the first again (left %d, spent %s)" % [now.remaining, now.spent]) # TEST-ONLY
	_run_round(f)
	var beats: CombatRoundBeats = f.scheduler.round_beats_of(PLAYER)
	_check(not _any_landed(f, ENEMY), "the enemy's moves missed")
	_check(f.scheduler.earned_count(PLAYER) == 1 and _logged(f, "抢得一拍（讨）"), "a move that missed still won the hand (讨): %d %s" % [f.scheduler.earned_count(PLAYER), beats.earned])
	_check(beats.beats_taken() == 3 and not beats.spent.has(KEY), "the round: their two hands and the one won, none of them the stance (%s)" % [beats.spent])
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


## 师娘线修补二 甲: the button is lit only while the stance can win something. After the enemy's only
## hand of the round it is greyed (nothing would come); so it is against an enemy whose busy takes
## their hand, and once the round's one won hand is the player's. Played and then nobody came (the
## enemy thrown into a busy after it): the round ends, the 守 is spent for nothing and the log says so.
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
	_check(f.scheduler.waiting_for_player(f.bindings) and f.scheduler.round_beats_of(ENEMY) != null and not f.scheduler.round_beats_of(ENEMY).has_beats(), "the enemy's one hand spent; the player's second to play (waiting %s, running %s, steps %d)" % [f.scheduler.waiting_for_player(f.bindings), f.scheduler.round_running(), steps])
	_check(f.scheduler.unaffordable_action_reason(KEY, f.bindings) == NOBODY, "nobody left to come this round: greyed, 「%s」" % f.scheduler.unaffordable_action_reason(KEY, f.bindings))
	# Between rounds, an enemy whose busy takes their one hand: greyed; with two hands, one is left: lit.
	var g: Fixtures.SchedulerFixture = _fixture(_zeros())
	_npc_beats[ENEMY] = 1
	_advance(g)
	g.bindings[1].busy.start_busy(1) # TEST-ONLY
	_check(g.scheduler.unaffordable_action_reason(KEY, g.bindings) == NOBODY, "the enemy busy for their one hand: greyed")
	_npc_beats[ENEMY] = 2
	_check(g.scheduler.unaffordable_action_reason(KEY, g.bindings).is_empty(), "two hands, one of them free of the busy: lit")
	g.bindings[1].busy.advance() # TEST-ONLY
	# An order of theirs since the last round took the one hand of the round to come: greyed.
	_npc_beats[ENEMY] = 1
	g.scheduler._npc_pending_costs[ENEMY] = [[CombatBeatRules.COST_EXERT, 1]] # TEST-ONLY
	_check(g.scheduler.unaffordable_action_reason(KEY, g.bindings) == NOBODY, "the enemy's one hand owed to an order already: greyed")
	g.scheduler._npc_pending_costs.erase(ENEMY) # TEST-ONLY
	_check(g.scheduler.unaffordable_action_reason(KEY, g.bindings).is_empty(), "nothing owed: lit")
	# The round's one won hand theirs already: greyed.
	g.scheduler._pending_earns = 1 # TEST-ONLY: a hand won for the round to come
	_check(g.scheduler.unaffordable_action_reason(KEY, g.bindings) == "这一回合的一拍已到手", "the round's hand won already: greyed, 「%s」" % g.scheduler.unaffordable_action_reason(KEY, g.bindings))
	g.scheduler._pending_earns = 0 # TEST-ONLY
	# Played, and then the enemy is thrown into a busy that takes their hand: nobody comes.
	_npc_beats[ENEMY] = 1
	var round: int = g.scheduler.rounds_completed()
	_check(_order(g, ACTION), "「解缆」 ordered, the enemy's hand still to come")
	_advance(g, 0.0)
	g.bindings[1].busy.start_busy(1) # TEST-ONLY: as a 重 of the player's own that landed would
	_check(g.scheduler.choose_attack(_quick(g), g.bindings), "the player's hand")
	steps = 0
	while g.scheduler.rounds_completed() == round and steps < 12:
		if g.scheduler.waiting_for_player(g.bindings):
			g.scheduler.yield_round(g.bindings)
		_advance(g, 1.0)
		steps += 1
	_check(g.scheduler.earned_count(PLAYER) == 0 and _logged(g, WASTED) and not g.scheduler._untied.has(PLAYER), "no move came: nothing won, 「%s」 (earned %d, untied %s)" % [WASTED, g.scheduler.earned_count(PLAYER), g.scheduler._untied]) # TEST-ONLY


## The parts by hand: the 守's bonus; an NPC's perform at the player wins the hand; a round over
## with it standing is wasted, one standing for a later round is kept.
func _test_parts() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	_advance(f)
	f.scheduler._untied[PLAYER] = f.scheduler.rounds_completed() # TEST-ONLY
	f.scheduler._fill_modifiers(f.bindings) # TEST-ONLY
	_check(f.scheduler._modifiers.read(PLAYER).move_tag == CombatMoveTags.GUARD and f.scheduler._modifiers.read(PLAYER).taken_percent == 0, "in a 守势 no perform set (TEST-ONLY): a 守, with its bonus, nothing off the damage")
	# Played for real: the move that meets it does 40% less (off the striker's damage percent),
	# and once it is met nothing is left of that.
	var p: Fixtures.SchedulerFixture = _fixture(_zeros())
	_npc_beats[ENEMY] = 1
	_advance(p)
	_check(_order(p, ACTION), "「解缆」 ordered")
	_advance(p, 0.0)
	p.scheduler._fill_modifiers(p.bindings) # TEST-ONLY
	var standing: CombatRoundModifiers.Fighter = p.scheduler._modifiers.read(PLAYER)
	_check(p.scheduler._untied.has(PLAYER) and standing.move_tag == CombatMoveTags.GUARD and standing.taken_percent == 40, "played: a 守, 40%% off the damage of what comes (taken %d)" % standing.taken_percent)
	var enemy_move: CombatActionDefinition = CombatSliceProjectionBuilder.build_action_selection_input(p.bindings[1]).current_action_set().actions()[0]
	var blow: CombatAttackInput = CombatSliceProjectionBuilder.build_attack_input(p.bindings[1], p.bindings[0], enemy_move, p.scheduler._modifiers)
	_check(blow.attacker.damage_percent_bonus == p.scheduler._modifiers.read(ENEMY).damage_percent - 40, "the enemy's blow at them: 40%% off its damage (%d)" % blow.attacker.damage_percent_bonus)
	p.scheduler._untie_met(PLAYER, p.bindings) # TEST-ONLY: the move came
	p.scheduler._fill_modifiers(p.bindings) # TEST-ONLY
	_check(p.scheduler._modifiers.read(PLAYER).taken_percent == 0, "met: nothing off the next one")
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


## 师娘彩蛋 花紫会 H3: 「系缆」 (perform moor), the move named the night one stayed on the lake: the same
## move, its number 「解缆」's, one hand; one player has one of the two (taught both marks, only 「系缆」).
## Played, a missed move at the player wins the hand as 「解缆」's does.
func _test_moor() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var skill: SkillDefinition = catalog.skill(SPICY)
	var moor: PerformFunction = SpecialFunctions.perform(MOOR)
	_check(moor is MoorPerform and moor is UntiePerform and moor.label == "「系缆」" and moor.earns_on_next_blow and moor.number_keys.is_empty() and not moor.ends_busy_on_guard and moor.in_busy_of.is_empty(), "「系缆」: 「解缆」 under another name")
	_check(skill.perform_functions.has(MOOR) and moor.costs_no_hand, "油流麻香手 lists it; no hand, as 「解缆」")
	_check(skill.performs(PERFORM, _learned([MARK])) and not skill.performs(MOOR, _learned([MARK])), "taught 「解缆」 only: 「解缆」")
	_check(not skill.performs(PERFORM, _learned([MARK, MOOR_MARK])) and skill.performs(MOOR, _learned([MARK, MOOR_MARK])), "the night stayed: 「系缆」 in its place, never both")
	_check(not skill.performs(PERFORM, _learned([])) and not skill.performs(MOOR, _learned([])), "neither without her")
	var tip: String = BattleActionPresentationCatalog.new().tooltip_for(MOOR_ACTION)
	var untie_tip: String = BattleActionPresentationCatalog.new().tooltip_for(ACTION)
	_check(tip.begins_with("使出「系缆」：") and tip.trim_prefix("使出「系缆」：") == untie_tip.trim_prefix("使出「解缆」：") and tip.contains("用 15 点内力"), "its button says what 「解缆」's says, 「解缆」's number: %s" % tip)
	_check((moor as UntiePerform)._guard_line().contains("缆绳绕上了木桩") and (moor as UntiePerform)._short_line().contains("「系缆」"), "its own lines, its own name in them")
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	f.bindings[0].state.marks[MOOR_MARK] = 1 # TEST-ONLY
	# Out of a fight the file is asked for before its own rules: 「解缆」 is no longer theirs at all,
	# 「系缆」 is (refused only for want of a fight).
	var untie_context := SpecialContext.new(SpecialSide.new(PLAYER, f.bindings[0].state, ActionBusyState.new()), [], func(_n: int) -> int: return 0, catalog)
	var moor_context := SpecialContext.new(SpecialSide.new(PLAYER, f.bindings[0].state, ActionBusyState.new()), [], func(_n: int) -> int: return 0, catalog)
	_check(not PerformService.perform(untie_context, PERFORM) and untie_context.fail_line != null and untie_context.fail_line.template.contains("没有这种功能"), "「解缆」 no longer theirs")
	_check(not PerformService.perform(moor_context, MOOR) and moor_context.fail_line != null and moor_context.fail_line.template.contains("只能在战斗中使用"), "「系缆」 theirs, only not out of a fight")
	_npc_beats[ENEMY] = 2
	_advance(f)
	var force: int = f.bindings[0].state.recovery.inner_force.current
	_check(_order(f, MOOR_ACTION), "「系缆」 ordered")
	_advance(f, 0.0)
	_check(f.bindings[0].state.recovery.inner_force.current == force - 15, "「解缆」's 15 force spent (%d → %d)" % [force, f.bindings[0].state.recovery.inner_force.current])
	_run_round(f)
	_check(not _any_landed(f, ENEMY) and f.scheduler.earned_count(PLAYER) == 1 and _logged(f, "抢得一拍（讨）"), "a move that missed won the hand, as 「解缆」's: %d" % f.scheduler.earned_count(PLAYER))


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
	registry.register_policy(AnyMode.new(MOOR))
	f.scheduler.configure_decisions(Beats._rules())
	f.scheduler.configure_player_tactics(PLAYER, registry)
	f.scheduler.configure_styles(func(_id: StringName) -> CombatStyle: return null)
	_npc_beats = {}
	var costs: Dictionary[StringName, int] = {
		CombatMoveTags.QUICK: 1, CombatMoveTags.HEAVY: 2, CombatMoveTags.FEINT: 1, CombatMoveTags.GUARD: 1, CombatBeatRules.COST_PLAIN: 1, KEY: 1, MOOR_KEY: 1,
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
