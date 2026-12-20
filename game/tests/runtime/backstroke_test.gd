extends RefCounted

## 师娘彩蛋第二批 B1 (DECISIONS「顾停云与回锋」): 步玄七诀's 「回锋」 (perform backstroke) — only for
## one taught it, only in the busy 「玄羽乱舞」 left and once there; the round waits on the player's
## busy beat for it (or 收势, which passes it up), the rest greyed; played, the player stands guard
## as one not busy with a 守's bonus, and the next blow dodged or parried ends the busy, landed
## leaves it. 师娘线修补二 甲 (DECISIONS「师娘线修补二 · 甲」): played, one beat of that busy is gone
## at once, whatever the guard meets. Data first, then the scheduler.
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
## 师娘彩蛋第二批 B2: the night's other name for the stroke.
const HIDDEN: StringName = &"hiddenstroke"
const HIDDEN_MARK: String = "学了藏锋"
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
	_test_game_busy()
	# The rest plays 「回锋」 in hasten.c's own busy 3 (TEST-ONLY: Es2Pacing), where a beat of the
	# busy is left after the one 「回锋」 takes back and its guard has something to settle; the
	# game's shorter busy (DECISIONS「玄羽乱舞的忙」) is _test_game_busy()'s.
	var pacing: PacingDefinition = Es2Pacing.use_es2_perform_busy()
	_test_opening()
	_test_no_opening()
	_test_guard_settles()
	_test_pass()
	_test_hidden()
	_test_steady_snapshot()
	Es2Pacing.restore(pacing)
	BattlePace.manual_turns = pace_turns
	BattlePace.stance = pace_stance
	return {"assertions": _count, "failures": _failures.duplicate()}


func _test_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var skill: SkillDefinition = catalog.skill(SKILL)
	var perform: PerformFunction = SpecialFunctions.perform(PERFORM)
	_check(skill.perform_functions.has(PERFORM) and skill.performs(PERFORM, _learned([MARK])) and not skill.performs(PERFORM, _learned([])) and skill.perform_number(PERFORM, "force") == 10 and skill.perform_number(PERFORM, "ease") == 1, "步玄七诀 lists 「回锋」, her mark its condition, 10 force, one beat of the busy")
	_check(perform.label == "「回锋」" and perform.in_busy_of == &"hasten" and perform.ends_busy_on_guard and CombatEncounterScheduler.costs_no_hand(ACTION), "no hand of the player's, only in 「玄羽乱舞」's busy, standing guard")
	var rules: CombatBeatRules = catalog.pacing().beat_rules()
	_check(SpecialFunctions.perform(&"hasten").own_busy == 3 and HastenPerform.BUSY == 3 and rules.busy_of_perform(&"hasten", 3) == 2 and rules.busy_of_perform(&"counterattack", 2) == 2 and CombatBeatRules.classic().busy_of_perform(&"hasten", 3) == 3, "hasten.c's busy 3 stays its file's; the game's is 2 (pacing perform_busy), ES2's rules and another perform keep their own")
	_check(CombatBeatRules.classic().is_classic() and not CombatBeatRules.classic().with_perform_busy({&"hasten": 2}).is_classic() and rules.duplicate_snapshot().busy_of_perform(&"hasten", 3) == 2, "a busy of the game's own is no longer ES2's beats; a snapshot keeps it")
	_check(BattleActionPanel.own_busy_of(HASTEN) == 2 and BattleActionPanel.own_busy_of(ACTION) == 0, "the panel says the game's")
	for bad: Dictionary in [{"hasten": -1}, {"backstroke": 1}, {"nosuch": 1}]:
		var errors: Array[String] = []
		CombatBeatRules.from_record(ContentRecordReader.new({"perform_busy": bad}, "pacing", errors))
		_check(not errors.is_empty(), "perform_busy %s: refused" % [bad])
	var policy := CombatPerformTacticalPolicy.new(PERFORM)
	_check(not policy.blocks_when_busy and CombatPerformTacticalPolicy.new(&"hasten").blocks_when_busy, "the busy holds every perform back but this one")
	var tip: String = BattleActionPresentationCatalog.new().tooltip_for(ACTION)
	_check(tip.contains("「玄羽乱舞」之后") and tip.contains("不占拍") and tip.contains("收回 1 拍的忙") and tip.contains("各加 50%") and tip.contains("用 10 点内力"), "its button says when it can be played, what it does and costs: %s" % tip)


## 「玄羽乱舞」 ordered: its busy is marked as its; the round waits on the busy beat, only 「回锋」 lit;
## played in a hand of that busy (no hand of the player's) for 10 force, the opening spent, on guard.
func _test_opening() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	_npc_beats[ENEMY] = 3
	_advance(f)
	_check(f.scheduler.waiting_for_player(f.bindings) and f.scheduler.unaffordable_action_reason(KEY, f.bindings) == "只在「玄羽乱舞」之后的忙里使得出", "not busy: greyed, 「只在「玄羽乱舞」之后的忙里使得出」 (%s)" % f.scheduler.unaffordable_action_reason(KEY, f.bindings))
	_check(_order(f, HASTEN), "「玄羽乱舞」 ordered")
	_advance(f, 0.0)
	var player: CombatSliceCharacterBinding = f.bindings[0]
	_check(player.busy.is_busy() and player.busy.left_by == &"hasten", "its busy is its own (%d, %s)" % [player.busy.busy_value, player.busy.left_by])
	_check(f.scheduler.busy_opening(f.bindings) == ACTION and not f.scheduler.held_opening(f.bindings), "the opening: 「回锋」 (their own busy, not one an enemy left)")
	_check(f.scheduler.waiting_for_player(f.bindings), "busy, the round waits on the player's beat for it")
	_check(f.scheduler.unaffordable_action_reason(KEY, f.bindings).is_empty(), "「回锋」 lit")
	_check(f.scheduler.unaffordable_action_reason(&"perform/hasten", f.bindings) == ONLY and f.scheduler.unaffordable_moves(f.bindings).values().all(func(reason: String) -> bool: return reason == ONLY), "the rest greyed: 「%s」" % ONLY)
	_check(not f.scheduler.choose_attack(_any_move(f), f.bindings), "a move is refused")
	var force: int = player.state.recovery.inner_force.current
	var busy: int = player.busy.busy_value
	_check(_order(f, ACTION), "「回锋」 ordered")
	_advance(f, 0.0)
	_check(player.state.recovery.inner_force.current == force - 10 and player.busy.left_by.is_empty(), "10 force spent, the opening spent (%d → %d)" % [force, player.state.recovery.inner_force.current])
	_check(busy == 2 and player.busy.busy_value == 1, "one beat of the busy gone at once (%d → %d)" % [busy, player.busy.busy_value])
	_check(not f.scheduler.beats_now(PLAYER, f.bindings).spent.has(KEY), "played in a hand of the busy: no hand of the player's paid (%s)" % [f.scheduler.beats_now(PLAYER, f.bindings).spent])
	_check(f.scheduler._steady.has(PLAYER) or _logged(f, "这一笔收住了") or _logged(f, "这一笔没收住"), "the player on guard (or the guard already met a blow, and the log says how)") # TEST-ONLY
	_check(f.scheduler.busy_opening(f.bindings).is_empty(), "no second 「回锋」 in the same busy")


## The game's 「玄羽乱舞」 (DECISIONS「玄羽乱舞的忙」): busy 2, of which the perform's own beat is
## one — one beat lost after it; 「回锋」 takes that one back, and nothing of the busy is left.
func _test_game_busy() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	_npc_beats[ENEMY] = 3
	_advance(f)
	_check(_order(f, HASTEN), "「玄羽乱舞」 ordered")
	_advance(f, 0.0)
	var player: CombatSliceCharacterBinding = f.bindings[0]
	_check(player.busy.busy_value == 1 and player.busy.left_by == &"hasten" and f.scheduler.busy_opening(f.bindings) == ACTION, "one beat of busy left after its own (%d), 「回锋」's opening" % player.busy.busy_value)
	_check(_order(f, ACTION), "「回锋」 ordered")
	_advance(f, 0.0)
	_check(not player.busy.is_busy() and f.scheduler.waiting_for_player(f.bindings) and f.scheduler.choose_attack(_any_move(f), f.bindings), "the busy gone whole: the hand is theirs again, and a move is taken")
	f.scheduler._fill_modifiers(f.bindings) # TEST-ONLY
	_check(f.scheduler._modifiers.read(PLAYER).steady and f.scheduler._guard_bonus == 50, "guard survives easing the final beat")
	f.scheduler._settle_guard(PLAYER, CombatAttackResult.Outcome.DODGE, false, f.bindings) # TEST-ONLY
	_check(f.scheduler._return_bonus == 50 and not f.scheduler._steady.has(PLAYER), "dodge readies one return stroke")
	_advance(f, 1.0)
	_check(f.scheduler._return_bonus == 0 and _logged(f, "笔锋一转"), "an ordinary move spends the bonus even on a miss")


## A busy no perform left (失衡), or one untaught: no opening, no wait.
func _test_no_opening() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	_npc_beats[ENEMY] = 1
	_advance(f)
	f.bindings[0].busy.start_busy(2) # TEST-ONLY: thrown off balance
	f.bindings[0].busy.left_by = ActionBusyState.BY_FOE # TEST-ONLY: as the scheduler marks it
	_check(f.scheduler.busy_opening(f.bindings).is_empty() and f.scheduler.unaffordable_action_reason(KEY, f.bindings) == "只在「玄羽乱舞」之后的忙里使得出", "失衡's busy: no opening")
	var untaught: Fixtures.SchedulerFixture = _fixture(_zeros())
	untaught.bindings[0].state.marks.erase(MARK)
	_advance(untaught)
	untaught.bindings[0].busy.start_busy(2) # TEST-ONLY
	untaught.bindings[0].busy.left_by = &"hasten" # TEST-ONLY: 「玄羽乱舞」's
	_check(untaught.scheduler.busy_opening(untaught.bindings).is_empty() and not untaught.scheduler.waiting_for_player(untaught.bindings), "untaught: no opening, no wait")
	# Knocked out in 「玄羽乱舞」's busy: no opening, the fight does not wait on them.
	var out: Fixtures.SchedulerFixture = _fixture(_zeros())
	_advance(out)
	out.bindings[0].busy.start_busy(2) # TEST-ONLY
	out.bindings[0].busy.left_by = &"hasten" # TEST-ONLY
	_check(not out.scheduler.busy_opening(out.bindings).is_empty(), "awake in its busy: the opening")
	out.bindings[0].set_life_status(CombatSliceLifeStatus.Value.UNCONSCIOUS) # TEST-ONLY: knocked out
	_check(out.scheduler.busy_opening(out.bindings).is_empty() and not out.scheduler.waiting_for_player(out.bindings), "knocked out: no opening, no wait")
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
	# Played for real (every draw 0): the enemy's next blow comes at the busy player, meets them on
	# guard as one not busy and is dodged — the busy ends there, and the log says so.
	var g: Fixtures.SchedulerFixture = _fixture(_zeros())
	_npc_beats[ENEMY] = 2
	_advance(g)
	_order(g, HASTEN)
	_advance(g, 0.0)
	g.bindings[0].busy._busy_value = 3 # TEST-ONLY: a longer busy, so that the guard still stands when the blow comes
	var busy: int = g.bindings[0].busy.busy_value
	_check(_order(g, ACTION), "「回锋」 ordered")
	_advance(g, 0.0)
	_check(g.scheduler._steady.has(PLAYER) and g.bindings[0].busy.busy_value == busy - 1, "on guard, its hand its own: one beat of the busy gone (%d)" % g.bindings[0].busy.busy_value) # TEST-ONLY
	var steps: int = 0
	while g.bindings[0].busy.is_busy() and steps < 12:
		_advance(g, 1.0)
		if g.scheduler.waiting_for_player(g.bindings):
			g.scheduler.yield_round(g.bindings)
		steps += 1
	_check(not g.bindings[0].busy.is_busy() and not g.scheduler._steady.has(PLAYER) and _logged(g, "这一笔收住了"), "the blow met the guard and was dodged: the busy ended (%d steps)" % steps) # TEST-ONLY
	# No blow comes while the guard stands: it lapses after that round and the next, and the busy
	# goes on paying (never stuck).
	var h: Fixtures.SchedulerFixture = _fixture(_zeros())
	h.bindings[0].busy.start_busy(2) # TEST-ONLY
	h.scheduler._steady[PLAYER] = h.scheduler._logical_cycle # TEST-ONLY
	h.scheduler._fill_modifiers(h.bindings) # TEST-ONLY
	_check(h.scheduler._steady.has(PLAYER) and h.scheduler._modifiers.read(PLAYER).steady and h.scheduler._modifiers.read(PLAYER).move_tag == CombatMoveTags.GUARD, "the round it began: on guard, a 守, met as one not busy")
	h.scheduler._steady[PLAYER] = h.scheduler._logical_cycle - 2 # TEST-ONLY: two cycles on
	h.scheduler._fill_modifiers(h.bindings) # TEST-ONLY
	_check(not h.scheduler._steady.has(PLAYER) and not h.scheduler._modifiers.read(PLAYER).steady and h.bindings[0].busy.busy_value == 2, "no blow came: the guard lapsed, the busy left as it was")
	# The guard remains even when the busy has already ended.
	var k: Fixtures.SchedulerFixture = _fixture(_zeros())
	k.scheduler._steady[PLAYER] = k.scheduler._logical_cycle # TEST-ONLY: on guard, the busy already over
	k.scheduler._fill_modifiers(k.bindings) # TEST-ONLY
	_check(k.scheduler._steady.has(PLAYER) and k.scheduler._modifiers.read(PLAYER).steady, "the busy over: still on guard")
	k.scheduler._steady[PLAYER] = k.scheduler._logical_cycle # TEST-ONLY
	k.scheduler._settle_guard(PLAYER, CombatAttackResult.Outcome.HIT, false, k.bindings) # TEST-ONLY
	_check(not _logged(k, "这一笔没收住"), "not busy: a landed blow says nothing of the stroke")
	_check(k.scheduler._return_bonus == 0, "a landed blow never earns the return")
	# An NPC's special at one on guard: the guard is down before its blows (as one busy), the busy goes on.
	var m: Fixtures.SchedulerFixture = _fixture(_zeros())
	m.bindings[0].busy.start_busy(2) # TEST-ONLY
	m.scheduler._steady[PLAYER] = m.scheduler._logical_cycle # TEST-ONLY
	m.scheduler._fill_modifiers(m.bindings) # TEST-ONLY
	m.scheduler._special_at_guard(PLAYER, m.bindings) # TEST-ONLY: an enemy's perform at the player
	_check(not m.scheduler._steady.has(PLAYER) and not m.scheduler._modifiers.read(PLAYER).steady and m.bindings[0].busy.busy_value == 2, "a special at the guard: met as one busy, the guard down, the busy on")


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
	# The blow is checked against the same fact everywhere (snapshot, busy projection, busy state):
	# a live projection of a blow at one on guard holds together, so the fight goes on (it was
	# aborted as CALLER_AUTHORITY_MISMATCH before).
	for modifiers: CombatRoundModifiers in [plain, guarded]:
		var live: CombatReverseAttackProjection = CombatSliceProjectionBuilder.build_live_projection(enemy, player, &"", modifiers)
		_check(live != null and CombatLiveProjectionValidation.matches(ENEMY, PLAYER, live), "a blow at the busy player holds together (steady %s)" % modifiers.read(PLAYER).steady)
	_check(CombatSliceProjectionBuilder.busy_state_of(player, guarded) == null and CombatSliceProjectionBuilder.busy_state_of(player, plain) == player.busy, "on guard the blow cannot touch the busy; else it can")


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
	registry.register_policy(AnyMode.new(HIDDEN))
	registry.register_policy(AnyMode.new(&"hasten"))
	f.scheduler.configure_decisions(Beats._rules())
	f.scheduler.configure_player_tactics(PLAYER, registry)
	f.scheduler.configure_styles(func(_id: StringName) -> CombatStyle: return null)
	_npc_beats = {}
	var costs: Dictionary[StringName, int] = {
		CombatMoveTags.QUICK: 1, CombatMoveTags.HEAVY: 2, CombatMoveTags.FEINT: 1, CombatMoveTags.GUARD: 1, CombatBeatRules.COST_PLAIN: 1, KEY: 1, &"perform/hiddenstroke": 1, &"perform/hasten": 1,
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


## A state holding `marks` (TEST-ONLY).
static func _learned(marks: Array) -> CharacterState:
	var state := CharacterState.new()
	for mark: String in marks:
		state.marks[mark] = 1
	return state


## 师娘彩蛋第二批 B2: 「藏锋」 (perform hiddenstroke), the stroke named the night one stayed: the same
## move, its number 「回锋」's, one hand; one player has one of the two (taught both marks, only
## 「藏锋」). In 「玄羽乱舞」's busy it is the opening, the only button lit, 10 force, on guard.
func _test_hidden() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var skill: SkillDefinition = catalog.skill(SKILL)
	var hidden: PerformFunction = SpecialFunctions.perform(HIDDEN)
	_check(skill.perform_functions.has(HIDDEN) and hidden is BackstrokePerform and hidden.label == "「藏锋」" and hidden.in_busy_of == &"hasten" and hidden.ends_busy_on_guard and hidden.number_keys.is_empty() and catalog.pacing().beat_rules().cost_of_action(&"perform/hiddenstroke") == 1, "「藏锋」: 「回锋」 under another name, one hand")
	_check(skill.performs(PERFORM, _learned([MARK])) and not skill.performs(HIDDEN, _learned([MARK])), "taught 「回锋」 only: 「回锋」")
	_check(not skill.performs(PERFORM, _learned([MARK, HIDDEN_MARK])) and skill.performs(HIDDEN, _learned([MARK, HIDDEN_MARK])), "the night stayed: 「藏锋」 in its place, never both")
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	var player: CombatSliceCharacterBinding = f.bindings[0]
	player.state.marks[HIDDEN_MARK] = 1 # TEST-ONLY
	_npc_beats[ENEMY] = 3
	_advance(f)
	_check(f.scheduler.unaffordable_action_reason(&"perform/hiddenstroke", f.bindings) == "只在「玄羽乱舞」之后的忙里使得出", "not busy: 「藏锋」 greyed as 「回锋」 is")
	_check(_order(f, HASTEN), "「玄羽乱舞」 ordered")
	_advance(f, 0.0)
	_check(f.scheduler.busy_opening(f.bindings) == &"perform.hiddenstroke" and f.scheduler.waiting_for_player(f.bindings), "the opening: 「藏锋」, the round waits on it")
	_check(f.scheduler.unaffordable_action_reason(&"perform/hasten", f.bindings) == "忙着，只使得出「藏锋」", "the rest greyed, naming 「藏锋」")
	var force: int = player.state.recovery.inner_force.current
	_check(_order(f, &"perform.hiddenstroke"), "「藏锋」 ordered")
	_advance(f, 0.0)
	_check(player.state.recovery.inner_force.current == force - 10 and player.busy.left_by.is_empty() and player.busy.busy_value == 1, "「回锋」's 10 force and its one beat, the opening spent (%d → %d)" % [force, player.state.recovery.inner_force.current])
	_check((hidden as BackstrokePerform)._guard_line().contains("锋芒收进了笔画里头") and (hidden as BackstrokePerform)._short_line().contains("「藏锋」"), "its own lines, its own name in them")
	f.scheduler._settle_guard(PLAYER, CombatAttackResult.Outcome.PARRY, false, f.bindings) # TEST-ONLY
	_check(f.scheduler._return_bonus == 50 and not player.busy.is_busy(), "藏锋 on a parry earns the same return and clears any remaining busy")
	f.scheduler._logical_cycle += 1 # TEST-ONLY
	f.scheduler._fill_modifiers(f.bindings) # TEST-ONLY
	_check(f.scheduler._return_bonus == 50, "return remains available in the next round")
	f.scheduler._logical_cycle += 1 # TEST-ONLY
	f.scheduler._fill_modifiers(f.bindings) # TEST-ONLY
	_check(f.scheduler._return_bonus == 0, "no move played by the deadline: bonus lapses")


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
