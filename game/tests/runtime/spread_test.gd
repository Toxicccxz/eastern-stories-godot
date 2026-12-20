extends RefCounted

## 师娘彩蛋 番坊 T2 (DECISIONS「盾娘与展翼」): 铁盾剑法's 「展翼」 (perform spread) — only for one taught
## it (学了展翼), only as the hand 挡 won (greyed until then), one hand and some force for one blow
## that strikes with the school's heaviest 重 (盾下一剑) and takes a 重's damage lean, but counts as
## a 守 on the ring and for its aim; the player holds that 守 for the rest of the round (a 重 at
## them still beats it). Raises no caps. Data first, then the ring's arithmetic, then the
## scheduler; last, the hands the school won counted when they land (the 喂招's goal).
## TEST-ONLY fixtures, each marked where used: the fighters' skills, marks and force, the
## scripted draws.
const Fixtures := preload("res://tests/runtime/combat_encounter_scheduler_test.gd")
const Beats := preload("res://tests/runtime/combat_beats_test.gd")
const PLAYER: StringName = Fixtures.ACTOR_ID
const ENEMY: StringName = Fixtures.TARGET_ID
const ID: StringName = Fixtures.ENCOUNTER_ID
const SHIELD: StringName = Beats.SHIELD
const PERFORM: StringName = &"spread"
const ACTION: StringName = &"perform.spread"
const KEY: StringName = &"perform/spread"
const MARK: String = "学了展翼"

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
	_test_ring_arithmetic()
	_test_strikes_with_the_heaviest()
	_test_only_the_earned_hand()
	_test_held_guard()
	_test_refusals()
	_test_earned_landed()
	BattlePace.manual_turns = pace_turns
	BattlePace.stance = pace_stance
	return {"assertions": _count, "failures": _failures.duplicate()}


func _test_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var skill: SkillDefinition = catalog.skill(SHIELD)
	var perform: PerformFunction = SpecialFunctions.perform(PERFORM)
	_check(skill.perform_functions.has(PERFORM) and skill.perform_when.get(PERFORM).when == JournalEntryDefinition.When.ALL and skill.perform_when.get(PERFORM).parts[0].key == MARK and skill.perform_number(PERFORM, "force") == 15, "铁盾剑法 lists 「展翼」, her mark its condition (and not 「敛翼」, T3), 15 force")
	_check(perform is SpreadPerform and perform.label == "「展翼」" and perform.on_earned_hand and not perform.counters_target and perform.strikes_with == CombatMoveTags.HEAVY and perform.counts_as == CombatMoveTags.GUARD and catalog.pacing().beat_rules().cost_of_action(KEY) == 1, "one hand, only the one 挡 won, a 重 counted as a 守")
	_check(not perform.earns_on_next_blow and perform.in_busy_of.is_empty(), "it wins no hand and is no busy play (no 解缆, no 回锋)")
	var actions: Array[StringName] = []
	for action: CombatActionDefinition in skill.action_set().actions():
		actions.append(action.action_id)
	_check(actions.size() == 7, "the skill's own seven moves stay seven (「展翼」 is a perform): %d" % actions.size())
	var state := CharacterState.new()
	state.skills.set_raw_level(&"sword", 40) # TEST-ONLY
	state.skills.set_raw_level(SHIELD, 40) # TEST-ONLY
	state.skills.map_skill(&"sword", SHIELD)
	_check(not skill.performs(PERFORM, state), "untaught: not theirs")
	state.marks[MARK] = 1 # TEST-ONLY
	_check(skill.performs(PERFORM, state), "taught: theirs")
	_check(skill.perform_cooldowns.get(PERFORM, -1) == 0 and skill.perform_cooldowns.get(&"furl", -1) == 0, "both names share the cooldown exemption")
	var tip: String = BattleActionPresentationCatalog.new().tooltip_for(ACTION)
	_check(tip.contains("「挡」来的那一拍") and tip.contains("用 15 点内力") and tip.contains("重招照样克它"), "its button says when it can be played, that a 重 still beats it, and what it costs: %s" % tip)


## A 重 counted as a 守: its damage leans as a 重 and its counter is a 守's (beats 虚 only); its aim
## a 守's; nothing changes for a blow with no ring of its own.
func _test_ring_arithmetic() -> void:
	var bonus: int = 20
	var counter: int = 50
	_check(CombatMoveTags.damage_percent(CombatMoveTags.HEAVY, CombatMoveTags.FEINT, bonus, counter, false, CombatMoveTags.GUARD) == bonus + counter, "at a 虚: a 重's lean and a 守's counter")
	_check(CombatMoveTags.damage_percent(CombatMoveTags.HEAVY, CombatMoveTags.GUARD, bonus, counter, false, CombatMoveTags.GUARD) == bonus, "at a 守: a 重's lean, no counter (a 重 would have had it)")
	_check(CombatMoveTags.damage_percent(CombatMoveTags.HEAVY, CombatMoveTags.GUARD, bonus, counter) == bonus + counter, "the same 重 without a ring of its own beats the 守")
	_check(CombatMoveTags.damage_percent(CombatMoveTags.HEAVY, CombatMoveTags.FEINT, bonus, counter, true, CombatMoveTags.GUARD) == counter, "a beat's whole heavy (战斗拍数 E): no +p, the counter as a 守's")
	_check(CombatMoveTags.beats(CombatMoveTags.HEAVY, CombatMoveTags.GUARD), "and a 重 at one holding the 守 still beats it")


## Its blow takes the school's heaviest 重 (盾下一剑, not 盾撞, the first one listed).
func _test_strikes_with_the_heaviest() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	var modifiers := CombatRoundModifiers.new()
	modifiers.side(PLAYER).strike_tag = CombatMoveTags.HEAVY
	var source := CombatSpecialAttackSource.new(f.bindings, f.random, f.effects, modifiers)
	var first: SpecialAttack = source.attack(PLAYER, ENEMY)
	_check(first != null and first.forward != null and first.forward.selected_action_id == Beats._shield("dun-zhuang"), "重 asked, as 「长亭送人远」 asks: the first 重 (盾撞)")
	modifiers.side(PLAYER).strike_heaviest = true
	var heaviest: SpecialAttack = source.attack(PLAYER, ENEMY)
	_check(heaviest != null and heaviest.forward != null and heaviest.forward.selected_action_id == Beats._shield("dun-xia-yi-jian"), "the heaviest asked: 盾下一剑 (%s)" % ("-" if heaviest == null or heaviest.forward == null else String(heaviest.forward.selected_action_id)))


## Greyed until the hand 挡 won is what is left; then played: one hand, 15 force, its line, 盾下一剑.
func _test_only_the_earned_hand() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	_npc_beats[ENEMY] = 2
	_advance(f)
	_check(f.scheduler.unaffordable_action_reason(KEY, f.bindings) == "等「挡」来的那一拍", "the round's first hand: greyed, 「%s」" % f.scheduler.unaffordable_action_reason(KEY, f.bindings))
	_earned(f, false)
	var beats: CombatRoundBeats = f.scheduler.round_beats_of(PLAYER)
	_check(beats.earned.size() == 1 and beats.remaining == 1 and f.scheduler.waiting_for_player(f.bindings), "the shield met a blow: 挡 won a hand, the round waits on it (%s, %d left)" % [beats.earned, beats.remaining])
	_check(f.scheduler.unaffordable_action_reason(KEY, f.bindings).is_empty(), "the hand 挡 won: 「展翼」 can be played")
	_check(_order(f), "ordered")
	_advance(f, 0.0)
	# What the enemy held as the blow came (read after it: its plan for the next beat is not yet drawn).
	var theirs: StringName = f.scheduler._modifiers.read(ENEMY).move_tag
	var spent: CombatRoundBeats = f.scheduler.round_beats_of(PLAYER)
	_check(f.scheduler.player_tactics().cooldown_left(ACTION) == 0, "the earned beat already gates this move")
	_check(spent.spent.has(KEY) and spent.remaining == 0, "one hand paid: spent %s left %d" % [spent.spent, spent.remaining])
	_check(f.bindings[0].state.recovery.inner_force.current == 85, "15 force spent (%d)" % f.bindings[0].state.recovery.inner_force.current)
	var special: SpecialReport = _special(f)
	_check(special != null and special.lines().any(func(line: VisionLine) -> bool: return line.template.contains("展翼") and line.color == ColoredLine.HIY), "its line said")
	var struck: StringName = &"" if special == null or special.attacks().is_empty() or special.attacks()[0].forward == null else special.attacks()[0].forward.selected_action_id
	_check(struck == Beats._shield("dun-xia-yi-jian"), "its blow is 盾下一剑 (%s)" % struck)
	# Through the resolver: the ring reads it as a 守 (CombatAttackerSnapshot.ring_tag).
	var ordinary: CombatOrdinaryAttackResult = null if special == null or special.attacks().is_empty() or special.attacks()[0].forward == null else special.attacks()[0].forward.ordinary_attack_result
	var as_guard: int = 1 if CombatMoveTags.beats(CombatMoveTags.GUARD, theirs) else (-1 if CombatMoveTags.beats(theirs, CombatMoveTags.GUARD) else 0)
	_check(not theirs.is_empty() and as_guard != (1 if CombatMoveTags.beats(CombatMoveTags.HEAVY, theirs) else (-1 if CombatMoveTags.beats(theirs, CombatMoveTags.HEAVY) else 0)) and ordinary != null and ordinary.base_result != null and ordinary.base_result.calculation.ring == as_guard, "on the ring its blow met %s as a 守: %d (%s)" % [theirs, as_guard, "-" if ordinary == null or ordinary.base_result == null else str(ordinary.base_result.calculation.ring)])


## After it, the player holds a 守 for the rest of the round (the enemy's next blow meets a 守);
## the next round they hold their own move again. The enemy has three moves (TEST-ONLY), one
## left after it.
func _test_held_guard() -> void:
	var f: Fixtures.SchedulerFixture = _earned(_fixture(_zeros()), false, 3)
	var round_index: int = f.scheduler._rounds_completed
	_order(f)
	_advance(f, 0.0)
	var held: Array = f.scheduler._held_as.get(PLAYER, []) # TEST-ONLY
	_check(held == [round_index, CombatMoveTags.GUARD], "「展翼」 played: a 守 held the rest of that round (%s)" % [held])
	var theirs: CombatRoundBeats = f.scheduler.round_beats_of(ENEMY)
	_check(theirs != null and theirs.against.size() == 3 and theirs.against[0] == CombatMoveTags.GUARD and theirs.against[1] == CombatMoveTags.QUICK and theirs.against[2] == CombatMoveTags.GUARD, "the enemy's moves met 盾墙's 守, 侧刺's 快, then the 守 「展翼」 left (%s)" % [[] if theirs == null else theirs.against])
	f.scheduler._fill_modifiers(f.bindings) # TEST-ONLY: the modifiers as the next beat reads them
	_check(f.scheduler._modifiers.read(PLAYER).ring_tag.is_empty() and f.scheduler._modifiers.read(PLAYER).strike_tag.is_empty() and not f.scheduler._modifiers.read(PLAYER).strike_heaviest, "the blow's own kinds do not outlive it")
	if f.scheduler.round_running():
		_advance(f, 0.0)
	_check(f.scheduler._rounds_completed > round_index, "the round ended")
	f.scheduler.choose_attack(Beats._shield("ce-ci"), f.bindings)
	_advance(f, 1.0)
	f.scheduler._fill_modifiers(f.bindings) # TEST-ONLY
	_check(f.scheduler._modifiers.read(PLAYER).move_tag != CombatMoveTags.GUARD, "the next round: their own move again (%s)" % f.scheduler._modifiers.read(PLAYER).move_tag)


## Untaught or short of force: refused, no force spent.
func _test_refusals() -> void:
	var short: Fixtures.SchedulerFixture = _earned(_fixture(_zeros()), false)
	short.bindings[0].state.recovery.inner_force.current = 14 # TEST-ONLY
	_order(short)
	_advance(short, 0.0)
	_check(short.bindings[0].state.recovery.inner_force.current == 14 and not short.scheduler.round_beats_of(PLAYER).spent.has(KEY), "short of force: refused, nothing spent")
	var untaught: Fixtures.SchedulerFixture = _fixture(_zeros())
	untaught.bindings[0].state.marks.erase(MARK)
	_earned(untaught, false)
	_order(untaught)
	_advance(untaught, 0.0)
	_check(untaught.bindings[0].state.recovery.inner_force.current == 100 and not untaught.scheduler.round_beats_of(PLAYER).spent.has(KEY), "untaught: refused, nothing spent")


## The 喂招's count: a blow that drew kee with the hand the school won (an ordinary move or
## 「展翼」); the round's other hands count nothing; a blow that missed counts nothing.
func _test_earned_landed() -> void:
	var missed: Fixtures.SchedulerFixture = _earned(_fixture(_zeros()), false)
	missed.scheduler.choose_attack(Beats._shield("ce-ci"), missed.bindings)
	_advance(missed, 0.0)
	_check(missed.scheduler.earned_landed_count(PLAYER) == 0, "the won hand's blow missed: nothing counted")
	var landed: Fixtures.SchedulerFixture = _earned(_lethal(_fixture(_zeros())), true)
	_check(landed.scheduler.earned_landed_count(PLAYER) == 0, "two ordinary hands landed: nothing counted (%d)" % landed.scheduler.earned_landed_count(PLAYER))
	landed.scheduler.choose_attack(Beats._shield("ce-ci"), landed.bindings)
	_advance(landed, 0.0)
	_check(landed.scheduler.earned_landed_count(PLAYER) == 1, "the won hand's move landed: one (%d)" % landed.scheduler.earned_landed_count(PLAYER))
	var spread: Fixtures.SchedulerFixture = _earned(_lethal(_fixture(_zeros())), true)
	_order(spread)
	_advance(spread, 0.0)
	_check(spread.scheduler.round_beats_of(PLAYER).spent.has(KEY) and spread.scheduler.earned_landed_count(PLAYER) == 1, "「展翼」 on the won hand landed: one (%d)" % spread.scheduler.earned_landed_count(PLAYER))


## `f` with the shield raised (盾墙), the enemy's blow met on it (挡 won), a second hand (侧刺)
## played, the won hand waiting. `top`: the fixture's draws land the blows; `enemy_beats` the
## enemy's moves a round.
func _earned(f: Fixtures.SchedulerFixture, top: bool, enemy_beats: int = 2) -> Fixtures.SchedulerFixture:
	_npc_beats[ENEMY] = enemy_beats
	if f.scheduler._rounds_completed == 0 and not f.scheduler.round_running():
		_advance(f)
	f.scheduler.choose_attack(Beats._shield("dun-qiang"), f.bindings)
	_advance(f, 1.0)
	f.scheduler.choose_attack(Beats._shield("ce-ci"), f.bindings)
	_advance(f, 1.0 if top else 0.0)
	if f.scheduler.round_beats_of(PLAYER).remaining > 1:
		_advance(f, 0.0)
	return f


func _lethal(f: Fixtures.SchedulerFixture) -> Fixtures.SchedulerFixture:
	f.random = Beats.TopRandom.new() # TEST-ONLY: the gates' draws at their top, the blows land
	f.bindings[0].relationship.mark_lethal_target(ENEMY)
	f.bindings[1].relationship.mark_lethal_target(PLAYER)
	return f


## The first special the player's orders ran this fight, or null.
func _special(f: Fixtures.SchedulerFixture) -> SpecialReport:
	for event: CombatTacticalEvent in f.scheduler.player_tactics().events():
		if event.kind == CombatTacticalEvent.Kind.RESOLVED and event.execution != null and event.execution.special != null:
			return event.execution.special
	return null


## 铁盾剑法 in the player's hand, taught 「展翼」, 100 force; the enemy two moves a round.
func _fixture(random: CombatRandomSource) -> Fixtures.SchedulerFixture:
	var f: Fixtures.SchedulerFixture = Fixtures.new()._fixture(false)
	var registry := CombatTacticalActionRegistry.new()
	registry.register_policy(AnyMode.new(PERFORM))
	f.scheduler.configure_decisions(Beats._rules())
	f.scheduler.configure_player_tactics(PLAYER, registry)
	f.scheduler.player_tactics().set_cooldown_rounds(2)
	f.scheduler.configure_styles(func(_id: StringName) -> CombatStyle: return null)
	_npc_beats = {}
	var costs: Dictionary[StringName, int] = {
		CombatMoveTags.QUICK: 1, CombatMoveTags.HEAVY: 2, CombatMoveTags.FEINT: 1, CombatMoveTags.GUARD: 1, CombatBeatRules.COST_PLAIN: 1, KEY: 1,
	}
	f.scheduler.configure_beats(CombatBeatRules.new(2, costs, 1, true, true), func(id: StringName) -> int: return _npc_beats.get(id, 1))
	Beats._learn(f.bindings[0], SHIELD) # TEST-ONLY
	f.bindings[0].state.marks[MARK] = 1 # TEST-ONLY
	f.bindings[0].state.recovery.inner_force = CharacterInternalResourceState.new(100, 100) # TEST-ONLY
	f.encounter.set_current_target(PLAYER, ENEMY)
	f.random = random
	BattlePace.manual_turns = true
	BattlePace.stance = CombatStance.Value.ATTACK
	return f


## Every draw 0 (TEST-ONLY): the attack's gates fail, the blow is dodged or parried.
static func _zeros() -> ScriptedCombatRandomSource:
	var draws: Array[int] = []
	for _n: int in 600:
		draws.append(0)
	return ScriptedCombatRandomSource.new(draws)


func _advance(f: Fixtures.SchedulerFixture, seconds: float = 1.0) -> CombatSchedulerAdvanceResult:
	return f.scheduler.advance(seconds, true, ID, f.bindings, f.random, f.effects)


func _order(f: Fixtures.SchedulerFixture) -> bool:
	_requests += 1
	return f.scheduler.player_tactics().submit(CombatTacticalRequest.new(StringName("spread-%d" % _requests), ID, PLAYER, ACTION, CombatTacticalRequest.Category.MARTIAL_SPECIAL), true, ID, f.bindings).accepted()


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append("spread: " + label)
