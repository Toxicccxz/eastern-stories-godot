extends RefCounted

## 师娘彩蛋第二批 Z2 (DECISIONS「温芦雪与第八招」): 春风快意刀's eighth move, 「长亭送人远」 (perform
## longpavilion) — only for one taught it, only as the hand 连 won (greyed until then), one hand
## and some force for one blow that strikes with the kind of move beating the one its target
## shows (快 beats 重 beats 守 beats 虚 beats 快); normal damage. Data first, then the scheduler.
## TEST-ONLY fixtures, each marked where used: the fighters' skills, marks and force, the
## scripted draws, the target's shown move.
const Fixtures := preload("res://tests/runtime/combat_encounter_scheduler_test.gd")
const Beats := preload("res://tests/runtime/combat_beats_test.gd")
const PLAYER: StringName = Fixtures.ACTOR_ID
const ENEMY: StringName = Fixtures.TARGET_ID
const ID: StringName = Fixtures.ENCOUNTER_ID
const SPRING: StringName = Beats.SPRING
const PERFORM: StringName = &"longpavilion"
const ACTION: StringName = &"perform.longpavilion"
const KEY: StringName = &"perform/longpavilion"
const MARK: String = "学了长亭送人远"
const WHIP_HEAVY: StringName = &"es2:daemon/skill/snowwhip/kuang-feng-zhou-xue"
const GUARD_MOVE: StringName = &"es2:daemon/skill/spring-blade/cai-die-zhuo-ren-yi"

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
	_test_counter_tag()
	_test_strikes_with_the_kind()
	_test_only_the_earned_hand()
	_test_refusals()
	_test_guardian()
	_test_guardian_whip()
	BattlePace.manual_turns = pace_turns
	BattlePace.stance = pace_stance
	return {"assertions": _count, "failures": _failures.duplicate()}


func _test_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var blade: SkillDefinition = catalog.skill(SPRING)
	var perform: PerformFunction = SpecialFunctions.perform(PERFORM)
	_check(blade.perform_functions.has(PERFORM) and blade.perform_when.get(PERFORM).when == JournalEntryDefinition.When.ALL and blade.perform_when.get(PERFORM).parts[0].key == MARK and blade.perform_number(PERFORM, "force") == 15, "春风快意刀 lists 「长亭送人远」, her mark its condition (unless the night gave 「孤灯照人眠」, Z3), 15 force")
	_check(perform.label == "「长亭送人远」" and perform.on_earned_hand and perform.counters_target and catalog.pacing().beat_rules().cost_of_action(KEY) == 1, "one hand, only the one 连 won, striking with the counter")
	var actions: Array[StringName] = []
	for action: CombatActionDefinition in blade.action_set().actions():
		actions.append(action.action_id)
	_check(actions.size() == 7, "the skill's own seven moves stay seven (the eighth is a perform): %d" % actions.size())
	var state := CharacterState.new()
	state.skills.set_raw_level(&"blade", 40) # TEST-ONLY
	state.skills.set_raw_level(SPRING, 40) # TEST-ONLY
	state.skills.map_skill(&"blade", SPRING)
	_check(not blade.performs(PERFORM, state), "untaught: not theirs")
	state.marks[MARK] = 1 # TEST-ONLY
	_check(blade.performs(PERFORM, state), "taught: theirs")
	_check(blade.perform_cooldowns.get(PERFORM, -1) == 0 and blade.perform_cooldowns.get(&"lonelylamp", -1) == 0, "both names share the cooldown exemption")
	var tip: String = BattleActionPresentationCatalog.new().tooltip_for(ACTION)
	_check(tip.contains("「连」来的那一拍") and tip.contains("用 15 点内力"), "its button says when it can be played and what it costs: %s" % tip)


## The kind that beats what the target shows: its next planned move, else its last; nothing for
## one who will guard, for the player, for none.
func _test_counter_tag() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	_npc_beats[ENEMY] = 2
	_advance(f)
	f.scheduler._plans.erase(ENEMY) # TEST-ONLY: no move planned, only the one last used
	var pairs: Dictionary[StringName, StringName] = {
		CombatMoveTags.HEAVY: CombatMoveTags.QUICK, CombatMoveTags.GUARD: CombatMoveTags.HEAVY,
		CombatMoveTags.FEINT: CombatMoveTags.GUARD, CombatMoveTags.QUICK: CombatMoveTags.FEINT,
	}
	for shown: StringName in pairs:
		f.scheduler._round_tags[ENEMY] = shown # TEST-ONLY
		_check(f.scheduler.countering_tag(ENEMY) == pairs[shown], "%s shown: %s beats it (%s)" % [shown, pairs[shown], f.scheduler.countering_tag(ENEMY)])
	f.scheduler._round_tags.erase(ENEMY)
	_check(f.scheduler.countering_tag(ENEMY).is_empty(), "nothing shown: no kind")
	_check(f.scheduler.countering_tag(PLAYER).is_empty() and f.scheduler.countering_tag(&"").is_empty(), "not at oneself, not at nobody")
	# A plan's first move leads the last one used.
	var planned: Fixtures.SchedulerFixture = _fixture(_zeros())
	_npc_beats[ENEMY] = 2
	_advance(planned)
	var plan: CombatNpcBeatPlan = planned.scheduler.beat_plan(ENEMY)
	_check(plan != null and not plan.is_empty() and not plan.first().is_perform(), "the enemy planned its round")
	if plan != null and not plan.is_empty():
		planned.scheduler._round_tags[ENEMY] = CombatMoveTags.GUARD if plan.first().tag != CombatMoveTags.GUARD else CombatMoveTags.QUICK # TEST-ONLY
		var expected: StringName = &""
		for winner: StringName in CombatMoveTags.BEATS:
			if CombatMoveTags.BEATS[winner] == plan.first().tag:
				expected = winner
		_check(planned.scheduler.countering_tag(ENEMY) == expected and (planned.scheduler.next_move_guards(ENEMY) or not expected.is_empty()), "its planned %s: %s" % [plan.first().tag, expected])
		# A perform planned next shows no move (the ring reads none of it): no kind, as _fill_modifiers() reads it.
		plan.entries.insert(0, CombatNpcBeatPlan.Entry.new(&"perform/x", &"")) # TEST-ONLY
		_check(planned.scheduler.countering_tag(ENEMY).is_empty(), "a perform planned next: no kind, its last move not read")


## A special's blow with a kind to strike with takes the attacker's first move of that kind.
func _test_strikes_with_the_kind() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	var modifiers := CombatRoundModifiers.new()
	modifiers.side(PLAYER).strike_tag = CombatMoveTags.GUARD
	var source := CombatSpecialAttackSource.new(f.bindings, f.random, f.effects, modifiers)
	var attack: SpecialAttack = source.attack(PLAYER, ENEMY)
	_check(attack != null and attack.forward != null and attack.forward.selected_action_id == GUARD_MOVE, "守 asked: 彩蝶灼人衣, 春风快意刀's one 守 move (%s)" % ("-" if attack == null or attack.forward == null else String(attack.forward.selected_action_id)))
	for tag: StringName in [CombatMoveTags.QUICK, CombatMoveTags.HEAVY, CombatMoveTags.FEINT]:
		modifiers.side(PLAYER).strike_tag = tag
		var struck: SpecialAttack = source.attack(PLAYER, ENEMY)
		_check(struck != null and struck.forward != null and _tag_of(f, struck.forward.selected_action_id) == tag, "%s asked: a %s move" % [tag, tag])


## Greyed until the hand 连 won is what is left; then played, the blow strikes with the counter.
func _test_only_the_earned_hand() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	_npc_beats[ENEMY] = 2
	_advance(f)
	var reason: String = f.scheduler.unaffordable_action_reason(KEY, f.bindings)
	_check(reason == "等「连」来的那一拍", "the round's first hand: greyed, 「%s」" % reason)
	_check(f.scheduler.choose_attack(Beats.SPRING_QUICK, f.bindings) and _advance(f, 1.0).outcome == CombatSchedulerAdvanceResult.Outcome.WAITING_FOR_PLAYER, "a first move, then the wait")
	_check(not f.scheduler.unaffordable_action_reason(KEY, f.bindings).is_empty(), "the second hand, nothing won yet: still greyed")
	f.scheduler.choose_attack(Beats.SPRING_QUICK_TOO, f.bindings)
	_advance(f, 0.0)
	var beats: CombatRoundBeats = f.scheduler.round_beats_of(PLAYER)
	_check(beats.earned.size() == 1 and beats.remaining == 1 and f.scheduler.waiting_for_player(f.bindings), "the move changed: 连 won a hand, the round waits on it")
	_check(f.scheduler.unaffordable_action_reason(KEY, f.bindings).is_empty(), "the hand 连 won: 「长亭送人远」 can be played")
	f.scheduler._round_tags[ENEMY] = CombatMoveTags.FEINT # TEST-ONLY: the enemy shows a 虚
	f.scheduler._plans.erase(ENEMY) # TEST-ONLY
	_check(f.scheduler.countering_tag(ENEMY) == CombatMoveTags.GUARD, "against its 虚, 守")
	_check(_order(f), "ordered")
	_advance(f, 0.0)
	var spent: CombatRoundBeats = f.scheduler.round_beats_of(PLAYER)
	_check(f.scheduler.player_tactics().cooldown_left(ACTION) == 0, "the earned beat already gates this move")
	_check(spent.spent.has(KEY) and spent.remaining == 0, "one hand paid: spent %s left %d" % [spent.spent, spent.remaining])
	_check(f.bindings[0].state.recovery.inner_force.current == 85, "15 force spent (%d)" % f.bindings[0].state.recovery.inner_force.current)
	var special: SpecialReport = _special(f)
	_check(special != null and special.lines().any(func(line: VisionLine) -> bool: return line.template.contains("长亭送人远") and line.color == ColoredLine.HIY), "its line said")
	var struck: StringName = &"" if special == null or special.attacks().is_empty() or special.attacks()[0].forward == null else special.attacks()[0].forward.selected_action_id
	_check(struck == GUARD_MOVE, "its blow is 彩蝶灼人衣, the 守 that beats the 虚 shown (%s)" % struck)
	f.scheduler.choose_attack(Beats.SPRING_QUICK, f.bindings)
	_advance(f, 1.0)
	_check(f.scheduler._modifiers.read(PLAYER).strike_tag.is_empty(), "the next beat strikes with its own move again (%s)" % f.scheduler._modifiers.read(PLAYER).strike_tag) # TEST-ONLY


## A guardian can use the blade of the school without switching to a whip.
func _test_guardian() -> void:
	var action: StringName = &"perform.retract"
	for test: String in ["take", "pass", "short", "foreign", "unarmed", "untaught"]:
		var f: Fixtures.SchedulerFixture = _fixture(_zeros())
		var state: CharacterState = f.bindings[0].state
		state.family = FamilyState.new(&"family.zhenyuan" if test != "foreign" else &"family.juechen", 2)
		if test != "untaught":
			state.marks["学了收劲"] = 1
		if test == "unarmed":
			Beats._learn(f.bindings[0], Beats.LIUH)
			_check(not PerformService.offered(state, GameContent.catalog()).has(&"retract"), "no weapon, no 收劲")
			continue
		if test == "short":
			state.recovery.inner_force.current = 9
		f.scheduler.configure_beats(Beats._modern().with_heavy(1, 30), func(_id: StringName) -> int: return 1)
		_advance(f)
		_check(not f.scheduler.unaffordable_action_reason(&"perform/retract", f.bindings).is_empty(), "cannot prepare 收劲 before the miss")
		_check(f.scheduler.choose_attack(Beats.SPRING_HEAVY, f.bindings), "a two-beat heavy")
		_advance(f)
		var ready: bool = f.scheduler.busy_opening(f.bindings) == action
		_check(ready == (test in ["take", "pass"]), test + ": answer before the enemy can spend 露空")
		if not ready:
			continue
		_check(f.scheduler._exposed.get(PLAYER) == 30 and f.scheduler.waiting_for_player(f.bindings), "full opening before answering")
		if test == "pass":
			_check(f.scheduler.yield_round(f.bindings) and f.scheduler._exposed.get(PLAYER) == 30 and state.recovery.inner_force.current == 100, "pass keeps the full penalty and costs nothing")
		else:
			var request := CombatTacticalRequest.new(&"recover", ID, PLAYER, action, CombatTacticalRequest.Category.MARTIAL_SPECIAL)
			_check(f.scheduler.player_tactics().submit(request, true, ID, f.bindings).accepted(), "may answer on zero remaining beats")
			_advance(f, 0.0)
			_check(state.recovery.inner_force.current == 90, "one payment")
			_check(f.scheduler._modifiers.read(PLAYER).exposed_percent == 15 and not f.scheduler.exposed(PLAYER), "the enemy's reply spends the halved penalty: %d" % f.scheduler._modifiers.read(PLAYER).exposed_percent)
			_check(f.scheduler.choose_attack(Beats.SPRING_HEAVY, f.bindings), "another heavy next round")
			_advance(f)
			_check(f.scheduler.busy_opening(f.bindings).is_empty(), "no second answer while cooling down")
			_check(f.scheduler.player_tactics().cooldown_left(action) == 2, "two rounds left after the current round: %d" % f.scheduler.player_tactics().cooldown_left(action))
		_check(f.scheduler.busy_opening(f.bindings).is_empty(), "once per miss")


## The whip it was taught with takes it too, so a guardian whose school teaches no weapon art (花紫会,
## 逍遥派), who has no school or who left it has a use for the lesson. Another school's art is still none.
func _test_guardian_whip() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var schools: Array[StringName] = [&""]
	for school: StringName in catalog._families:
		schools.append(school)
	_check(schools.has(&"family.huazi") and schools.has(&"family.xiaoyao"), "the schools with no weapon art among them")
	var able: int = 0
	for school: StringName in schools:
		var f: Fixtures.SchedulerFixture = _fixture(_zeros())
		var state: CharacterState = f.bindings[0].state
		state.family = FamilyState.new(school, 2)
		state.marks["学了收劲"] = 1
		Beats._learn(f.bindings[0], &"snowwhip", 20) # TEST-ONLY: ridden by the fixture's sword, as SPRING is
		able += 1 if PerformService.offered(state, catalog).has(&"retract") else 0
		if school in [&"", &"family.huazi"]:
			f.scheduler.configure_beats(Beats._modern().with_heavy(1, 30), func(_id: StringName) -> int: return 1)
			_advance(f)
			_check(f.scheduler.choose_attack(WHIP_HEAVY, f.bindings), "school 「%s」: a heavy with the whip" % school)
			_advance(f)
			_check(f.scheduler.busy_opening(f.bindings) == &"perform.retract", "school 「%s」: missed, 收劲 may answer" % school)
			Beats._learn(f.bindings[0], SPRING)
			_check(not PerformService.offered(state, catalog).has(&"retract"), "school 「%s」: not with another school's blade" % school)
	_check(able == schools.size(), "every guardian has a weapon 收劲 works with (%d of %d)" % [able, schools.size()])


## Untaught or short of force: refused, no force spent.
func _test_refusals() -> void:
	var short: Fixtures.SchedulerFixture = _earned(_fixture(_zeros()))
	short.bindings[0].state.recovery.inner_force.current = 14 # TEST-ONLY
	_order(short)
	_advance(short, 0.0)
	_check(short.bindings[0].state.recovery.inner_force.current == 14 and not short.scheduler.round_beats_of(PLAYER).spent.has(KEY), "short of force: refused, nothing spent")
	var untaught: Fixtures.SchedulerFixture = _fixture(_zeros())
	untaught.bindings[0].state.marks.erase(MARK)
	_earned(untaught)
	_order(untaught)
	_advance(untaught, 0.0)
	_check(untaught.bindings[0].state.recovery.inner_force.current == 100 and not untaught.scheduler.round_beats_of(PLAYER).spent.has(KEY), "untaught: refused, nothing spent")


## `f` with 连's hand won and waiting.
func _earned(f: Fixtures.SchedulerFixture) -> Fixtures.SchedulerFixture:
	_npc_beats[ENEMY] = 2
	_advance(f)
	f.scheduler.choose_attack(Beats.SPRING_QUICK, f.bindings)
	_advance(f, 1.0)
	f.scheduler.choose_attack(Beats.SPRING_QUICK_TOO, f.bindings)
	_advance(f, 0.0)
	return f


## The first special the player's orders ran this fight, or null.
func _special(f: Fixtures.SchedulerFixture) -> SpecialReport:
	for event: CombatTacticalEvent in f.scheduler.player_tactics().events():
		if event.kind == CombatTacticalEvent.Kind.RESOLVED and event.execution != null and event.execution.special != null:
			return event.execution.special
	return null


func _tag_of(f: Fixtures.SchedulerFixture, action_id: StringName) -> StringName:
	for move: CombatActionDefinition in f.scheduler.player_moves(f.bindings):
		if move.action_id == action_id:
			return move.tag
	return &""


## 春风快意刀 in the player's hand, taught 「长亭送人远」, 100 force; the enemy two moves a round.
func _fixture(random: CombatRandomSource) -> Fixtures.SchedulerFixture:
	var f: Fixtures.SchedulerFixture = Fixtures.new()._fixture(false)
	var registry := CombatTacticalActionRegistry.new()
	registry.register_policy(AnyMode.new(PERFORM))
	registry.register_policy(AnyMode.new(&"retract"))
	f.scheduler.configure_decisions(Beats._rules())
	f.scheduler.configure_player_tactics(PLAYER, registry)
	f.scheduler.player_tactics().set_cooldown_rounds(2)
	f.scheduler.configure_styles(func(_id: StringName) -> CombatStyle: return null)
	_npc_beats = {}
	var costs: Dictionary[StringName, int] = {
		CombatMoveTags.QUICK: 1, CombatMoveTags.HEAVY: 2, CombatMoveTags.FEINT: 1, CombatMoveTags.GUARD: 1, CombatBeatRules.COST_PLAIN: 1, KEY: 1,
	}
	f.scheduler.configure_beats(CombatBeatRules.new(2, costs, 1, true, true), func(id: StringName) -> int: return _npc_beats.get(id, 1))
	Beats._learn(f.bindings[0], SPRING) # TEST-ONLY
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
	return f.scheduler.player_tactics().submit(CombatTacticalRequest.new(StringName("pavilion-%d" % _requests), ID, PLAYER, ACTION, CombatTacticalRequest.Category.MARTIAL_SPECIAL), true, ID, f.bindings).accepted()


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append("longpavilion: " + label)
