extends RefCounted

## 师娘线修补二 甲 (DECISIONS「师娘线修补二 · 甲」): 「寂识·止念」 as an answer to a hold. A busy an
## enemy left the player in (a 重 that landed: 失衡; 封; 困) opens on it: the fight waits there for
## one who was taught it, has the 灵力 and has not used it this fight — every other button greyed,
## naming it; conjured, two beats of that busy are gone and no hand is paid (the round waits on the
## player's own hand again); 收势 passes it up at no cost. A busy of the player's own doing opens
## nothing. Its own rules (cost, once a fight, lines) are sanyen_conjure_test's.
## TEST-ONLY fixtures, each marked where used: the skills, mark and 灵力, the scripted draws, the
## 重 that lands given by hand (the scheduler's own note of it).
const Fixtures := preload("res://tests/runtime/combat_encounter_scheduler_test.gd")
const Beats := preload("res://tests/runtime/combat_beats_test.gd")
const PLAYER: StringName = Fixtures.ACTOR_ID
const ENEMY: StringName = Fixtures.TARGET_ID
const ID: StringName = Fixtures.ENCOUNTER_ID
const ACTION: StringName = &"conjure.silent_sense"
const MARK: String = "学了寂识止念"
const ONLY: String = "忙着，只使得出寂识·止念"

## The fixture's fight is a SCRIPTED one (TEST-ONLY): the conjure's own policy, taking it.
class AnyMode:
	extends CombatConjureTacticalPolicy

	func supports_mode(_mode: int) -> bool:
		return true


var _count: int = 0
var _failures: Array[String] = []
var _npc_beats: Dictionary[StringName, int] = {}
var _requests: int = 0


func run_all(_tree: SceneTree) -> Dictionary[String, Variant]:
	var pace_turns: bool = BattlePace.manual_turns
	var pace_stance: CombatStance.Value = BattlePace.stance
	_test_answer()
	_test_pass()
	_test_no_opening()
	_test_barred()
	_test_between_rounds()
	_test_long_hold()
	BattlePace.manual_turns = pace_turns
	BattlePace.stance = pace_stance
	return {"assertions": _count, "failures": _failures.duplicate()}


## Thrown off balance on the enemy's hand, with a hand of their own still to come: the fight waits
## on the hold; 「寂识·止念」 takes it off and the hand is theirs again.
func _test_answer() -> void:
	var f: Fixtures.SchedulerFixture = _fixture()
	var player: CombatSliceCharacterBinding = f.bindings[0]
	_advance(f)
	_check(f.scheduler.unaffordable_action_reason(CombatBeatRules.COST_CAST, f.bindings, ACTION) == "被制住时才使得出", "not held: greyed, 「%s」" % f.scheduler.unaffordable_action_reason(CombatBeatRules.COST_CAST, f.bindings, ACTION))
	_to_second_hand(f)
	_stagger(f)
	_check(player.busy.busy_value == 1 and player.busy.left_by == ActionBusyState.BY_FOE, "a 重 landed: off balance one beat, an enemy's doing")
	_check(f.scheduler.busy_opening(f.bindings) == ACTION and f.scheduler.held_opening(f.bindings) and f.scheduler.waiting_for_player(f.bindings), "the hold opens on 「寂识·止念」: the fight waits")
	_check(f.scheduler.unaffordable_action_reason(CombatBeatRules.COST_CAST, f.bindings, ACTION).is_empty(), "its button lit")
	_check(f.scheduler.unaffordable_action_reason(CombatBeatRules.COST_CAST, f.bindings, &"cast.dun") == ONLY and f.scheduler.unaffordable_action_reason(CombatBeatRules.COST_EXERT, f.bindings) == ONLY and f.scheduler.unaffordable_moves(f.bindings).values().all(func(reason: String) -> bool: return reason == ONLY), "the rest greyed, another spell too: 「%s」" % ONLY)
	_check(not f.scheduler.choose_attack(_quick(f), f.bindings), "a move is refused")
	var before: CombatRoundBeats = f.scheduler.beats_now(PLAYER, f.bindings)
	var left: int = before.remaining
	_check(_order(f), "「寂识·止念」 ordered")
	_advance(f, 0.0)
	var after: CombatRoundBeats = f.scheduler.beats_now(PLAYER, f.bindings)
	_check(player.state.recovery.atman.current == 50 and not player.busy.is_busy() and player.relationship.restraint_answered, "50 灵力, the 失衡 gone")
	_check(after.remaining == left and not after.spent.has(CombatBeatRules.COST_CAST) and not f.scheduler._staggered.has(PLAYER), "no hand paid, nothing owed at the fight's end (left %d → %d, spent %s)" % [left, after.remaining, after.spent]) # TEST-ONLY
	_check(f.scheduler.busy_opening(f.bindings).is_empty() and f.scheduler.waiting_for_player(f.bindings) and not f.scheduler.unaffordable_moves(f.bindings).has(_quick(f)) and f.scheduler.choose_attack(_quick(f), f.bindings), "the fight waits on their own hand again, and a move is taken")
	_check(f.scheduler.unaffordable_action_reason(CombatBeatRules.COST_CAST, f.bindings, ACTION) == "这一场已起过一念", "once a fight: greyed, saying so")
	# A second hold in the same fight opens nothing: the busy takes its beat.
	_stagger(f)
	_check(player.busy.is_busy() and f.scheduler.busy_opening(f.bindings).is_empty() and not f.scheduler.held_opening(f.bindings), "a second 失衡: no opening")


## 收势 on the hold passes the answer up: nothing spent, no hand given up, no wait again there.
func _test_pass() -> void:
	var f: Fixtures.SchedulerFixture = _fixture()
	var player: CombatSliceCharacterBinding = f.bindings[0]
	_advance(f)
	_to_second_hand(f)
	_stagger(f)
	var yielded: int = f.scheduler.beats_now(PLAYER, f.bindings).yielded
	_check(f.scheduler.waiting_for_player(f.bindings) and f.scheduler.yield_round(f.bindings), "收势 on the hold")
	_check(player.busy.is_busy() and player.busy.left_by.is_empty() and player.state.recovery.atman.current == 100 and not player.relationship.restraint_answered and f.scheduler.beats_now(PLAYER, f.bindings).yielded == yielded, "passed up: the busy stands, nothing spent, no hand given up")
	_check(f.scheduler.busy_opening(f.bindings).is_empty() and not f.scheduler.waiting_for_player(f.bindings), "no wait again in that busy")
	_check(f.scheduler.unaffordable_action_reason(CombatBeatRules.COST_CAST, f.bindings, ACTION) == "这一阵忙解不了", "its button greyed, saying this busy is past it: 「%s」" % f.scheduler.unaffordable_action_reason(CombatBeatRules.COST_CAST, f.bindings, ACTION))
	var events: int = f.scheduler.player_tactics().events().size()
	_check(_order(f), "ordered all the same: the order is taken")
	_advance(f, 0.0)
	_check(f.scheduler.player_tactics().events().size() > events and player.state.recovery.atman.current == 100 and not player.relationship.restraint_answered, "and run: it is refused, nothing is spent")


## No wait for one untaught, one short of 灵力, or in a busy of their own doing.
func _test_no_opening() -> void:
	var untaught: Fixtures.SchedulerFixture = _fixture()
	untaught.bindings[0].state.marks.erase(MARK)
	_advance(untaught)
	_to_second_hand(untaught)
	_stagger(untaught)
	_check(untaught.bindings[0].busy.is_busy() and untaught.scheduler.busy_opening(untaught.bindings).is_empty() and not untaught.scheduler.waiting_for_player(untaught.bindings), "untaught: no opening, no wait")
	var short: Fixtures.SchedulerFixture = _fixture()
	short.bindings[0].state.recovery.atman.current = 49 # TEST-ONLY
	_advance(short)
	_to_second_hand(short)
	_stagger(short)
	_check(short.scheduler.busy_opening(short.bindings).is_empty() and not short.scheduler.waiting_for_player(short.bindings) and short.scheduler.unaffordable_action_reason(CombatBeatRules.COST_CAST, short.bindings, ACTION) == "灵力不够", "short of 灵力: no wait, and the button says why")
	var own: Fixtures.SchedulerFixture = _fixture()
	_advance(own)
	own.bindings[0].busy.start_busy(2) # TEST-ONLY: a busy of their own doing (a perform's, a failed spell's)
	_check(own.scheduler.busy_opening(own.bindings).is_empty() and not own.scheduler.waiting_for_player(own.bindings), "their own busy: no opening")
	# An NPC thrown off balance is marked the same and waits on nothing.
	var npc: Fixtures.SchedulerFixture = _fixture()
	_advance(npc)
	npc.scheduler._note_heavy(PLAYER, ENEMY, _heavy(), CombatAttackResult.Outcome.HIT, false, npc.bindings) # TEST-ONLY
	_check(npc.bindings[1].busy.left_by == ActionBusyState.BY_FOE and npc.scheduler.busy_opening(npc.bindings).is_empty(), "an NPC's 失衡: marked, no opening")


## Where the answer cannot be given at all the fight does not wait for it: a no_magic room
## (conjure.c refuses there), a fight whose mode the 神通 has no part in.
func _test_barred() -> void:
	var room: Fixtures.SchedulerFixture = _fixture(func(_id: StringName) -> bool: return true)
	_advance(room)
	_to_second_hand(room)
	_stagger(room)
	_check(room.bindings[0].busy.left_by == ActionBusyState.BY_FOE and room.scheduler.busy_opening(room.bindings).is_empty() and not room.scheduler.held_opening(room.bindings) and not room.scheduler.waiting_for_player(room.bindings), "a no_magic room: held, no opening, no wait")
	_check(room.scheduler.unaffordable_action_reason(CombatBeatRules.COST_CAST, room.bindings, ACTION) == ConjureService.NO_MAGIC_LINE, "and the button says why: 「%s」" % room.scheduler.unaffordable_action_reason(CombatBeatRules.COST_CAST, room.bindings, ACTION))
	# The fixture's fight is a scripted one, which the real policy does not take.
	var scripted: Fixtures.SchedulerFixture = _fixture(Callable(), false)
	_advance(scripted)
	_to_second_hand(scripted)
	_stagger(scripted)
	_check(scripted.bindings[0].busy.is_busy() and scripted.scheduler.busy_opening(scripted.bindings).is_empty() and not scripted.scheduler.waiting_for_player(scripted.bindings), "a fight the 神通 has no part in: no opening, no wait")


## Thrown off balance on the round's last hand (an enemy of two hands a round): the fight waits on
## the hold between the rounds, and the answer gives the round to come back whole.
func _test_between_rounds() -> void:
	var f: Fixtures.SchedulerFixture = _fixture()
	var player: CombatSliceCharacterBinding = f.bindings[0]
	_npc_beats[ENEMY] = 2
	_advance(f)
	var steps: int = 0
	var round: int = f.scheduler.rounds_completed()
	while f.scheduler.rounds_completed() == round and steps < 16:
		if f.scheduler.waiting_for_player(f.bindings):
			f.scheduler.choose_attack(_quick(f), f.bindings)
		_advance(f, 1.0)
		steps += 1
	_check(f.scheduler.rounds_completed() == round + 1 and not f.scheduler.round_running(), "a round played out (steps %d)" % steps)
	_stagger(f)
	_check(player.busy.busy_value == 1 and f.scheduler.busy_opening(f.bindings) == ACTION and f.scheduler.waiting_for_player(f.bindings), "off balance between the rounds: the fight waits on the hold")
	_check(_order(f), "「寂识·止念」 ordered")
	_advance(f, 0.0)
	var beats: CombatRoundBeats = f.scheduler.beats_now(PLAYER, f.bindings)
	_check(not player.busy.is_busy() and player.state.recovery.atman.current == 50 and beats.remaining == 2 and beats.spent.is_empty(), "the 失衡 gone, both hands of the round to come theirs (left %d, spent %s)" % [beats.remaining, beats.spent])
	_check(f.scheduler.waiting_for_player(f.bindings) and f.scheduler.choose_attack(_quick(f), f.bindings), "and a move is taken")


## A hold of three beats (封): two are gone, one is left and takes its beat.
func _test_long_hold() -> void:
	var f: Fixtures.SchedulerFixture = _fixture()
	var player: CombatSliceCharacterBinding = f.bindings[0]
	_advance(f)
	_to_second_hand(f)
	var side := SpecialSide.new(PLAYER, player.state, player.busy, player.relationship)
	SpecialContext.new(SpecialSide.new(ENEMY, f.bindings[1].state, f.bindings[1].busy, f.bindings[1].relationship), [side], func(_n: int) -> int: return 0, GameContent.catalog()).restrain(side, 3)
	_check(player.busy.busy_value == 3 and f.scheduler.held_opening(f.bindings) and f.scheduler.waiting_for_player(f.bindings), "封 for three: the fight waits")
	_check(_order(f), "「寂识·止念」 ordered")
	_advance(f, 0.0)
	# The one beat left takes the player's second hand as the round goes on.
	_check(not player.busy.is_busy() and player.state.recovery.atman.current == 50 and f.scheduler.round_beats_of(PLAYER).spent.has(CombatEncounterScheduler.SPENT_BUSY), "two beats gone, the one left took its hand (spent %s)" % [f.scheduler.round_beats_of(PLAYER).spent])


## The player's first hand (a 快) and the enemy's one, to the wait on the player's second.
func _to_second_hand(f: Fixtures.SchedulerFixture) -> void:
	f.scheduler.choose_attack(_quick(f), f.bindings)
	_advance(f, 1.0)
	var steps: int = 0
	while f.scheduler.round_running() and not f.scheduler.waiting_for_player(f.bindings) and steps < 8:
		_advance(f, 1.0)
		steps += 1
	_check(f.scheduler.round_running() and f.scheduler.waiting_for_player(f.bindings), "the round waits on the player's second hand")


## The scheduler's own note of a 重 of the enemy's that landed on the player (TEST-ONLY).
func _stagger(f: Fixtures.SchedulerFixture) -> void:
	f.scheduler._note_heavy(ENEMY, PLAYER, _heavy(), CombatAttackResult.Outcome.HIT, false, f.bindings)


static func _heavy() -> CombatActionDefinition:
	for move: CombatActionDefinition in GameContent.catalog().skill(Beats.LIUH).action_set().actions():
		if move.tag == CombatMoveTags.HEAVY:
			return move
	return null


func _quick(f: Fixtures.SchedulerFixture) -> StringName:
	for move: CombatActionDefinition in f.scheduler.player_moves(f.bindings):
		if move.tag == CombatMoveTags.QUICK:
			return move.action_id
	return &""


## 柳家拳 bare-handed, 八识神通 enabled and 「寂识·止念」 taught, 100 灵力; the enemy one hand a round;
## every draw 0 (the blows miss). `no_magic` as the fight's coordinator asks of the room;
## `any_mode` false registers the 神通's real policy (which takes no scripted fight).
func _fixture(no_magic: Callable = Callable(), any_mode: bool = true) -> Fixtures.SchedulerFixture:
	var f: Fixtures.SchedulerFixture = Fixtures.new()._fixture(false)
	var registry := CombatTacticalActionRegistry.new()
	registry.register_policy(AnyMode.new(&"silent_sense", no_magic) if any_mode else CombatConjureTacticalPolicy.new(&"silent_sense", no_magic))
	f.scheduler.configure_decisions(Beats._rules())
	f.scheduler.configure_player_tactics(PLAYER, registry)
	f.scheduler.configure_styles(func(_id: StringName) -> CombatStyle: return null)
	_npc_beats = {}
	var costs: Dictionary[StringName, int] = {
		CombatMoveTags.QUICK: 1, CombatMoveTags.HEAVY: 2, CombatMoveTags.FEINT: 1, CombatMoveTags.GUARD: 1, CombatBeatRules.COST_PLAIN: 1,
	}
	f.scheduler.configure_beats(CombatBeatRules.new(2, costs, 1, true, true).with_heavy(1, 30), func(id: StringName) -> int: return _npc_beats.get(id, 1))
	var state: CharacterState = f.bindings[0].state
	Beats._learn(f.bindings[0], Beats.LIUH, 60) # TEST-ONLY
	state.skills.set_raw_level(&"magic", 50) # TEST-ONLY
	state.skills.set_raw_level(&"essencemagic", 50) # TEST-ONLY
	state.skills.map_skill(&"magic", &"essencemagic")
	state.marks[MARK] = 1 # TEST-ONLY
	state.recovery.atman = CharacterInternalResourceState.new(100, 100) # TEST-ONLY
	state.vitality = CharacterResourceState.new(400, 400, 400) # TEST-ONLY
	f.encounter.set_current_target(PLAYER, ENEMY)
	var draws: Array[int] = []
	for _n: int in 2000:
		draws.append(0)
	f.random = ScriptedCombatRandomSource.new(draws)
	BattlePace.manual_turns = true
	BattlePace.stance = CombatStance.Value.ATTACK
	return f


func _advance(f: Fixtures.SchedulerFixture, seconds: float = 1.0) -> CombatSchedulerAdvanceResult:
	return f.scheduler.advance(seconds, true, ID, f.bindings, f.random, f.effects)


func _order(f: Fixtures.SchedulerFixture) -> bool:
	_requests += 1
	return f.scheduler.player_tactics().submit(CombatTacticalRequest.new(StringName("held-%d" % _requests), ID, PLAYER, ACTION, CombatTacticalRequest.Category.SPELL, PLAYER), true, ID, f.bindings).accepted()


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append("held answer: " + label)
