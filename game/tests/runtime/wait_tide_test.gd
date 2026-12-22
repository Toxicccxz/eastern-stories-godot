extends RefCounted

## 师娘彩蛋 番坊 G2 (DECISIONS「静与待潮」): 鬼笠刀法's 「待潮」 (perform wait_tide) — only for one 静
## taught it, one hand, 10 force. Played, it is the player's 按刀 of the round (蓄: its hand due next
## round) and a 守 until the next blow at them: that blow missed, the held hand comes this round
## instead; landed, it waits for next round as any hold's. No cap is raised: one hand won a round,
## one hold a round (按刀 and 「待潮」 grey each other: 已按刀). An NPC's perform at them counts as a
## blow that landed. Played between rounds, it is the hold of the round to come. Data first, then
## the scheduler.
## TEST-ONLY fixtures, each marked where used: the fighters' skills, marks, force and vitality, the
## scripted draws, the stand set by hand.
const Fixtures := preload("res://tests/runtime/combat_encounter_scheduler_test.gd")
const Beats := preload("res://tests/runtime/combat_beats_test.gd")
const PLAYER: StringName = Fixtures.ACTOR_ID
const ENEMY: StringName = Fixtures.TARGET_ID
const ID: StringName = Fixtures.ENCOUNTER_ID
const GHOST: StringName = &"ghost-hat-sword"
const PERFORM: StringName = &"wait_tide"
const ACTION: StringName = &"perform.wait_tide"
const KEY: StringName = &"perform/wait_tide"
const MARK: String = "学了待潮"
const MOON: StringName = &"wait_moon"
const MOON_ACTION: StringName = &"perform.wait_moon"
const MOON_KEY: StringName = &"perform/wait_moon"
const MOON_MARK: String = "学了待月"
const CAME: String = "潮落了空，$N按着的那一拍到了"
const STRUCK: String = "挨了这一下"
const CAPPED: String = "已多过一拍"
const EDGE: String = "这头一刀是按着刀等来的"
const XU: StringName = CombatSchoolSkeleton.EARN_HELD_BEAT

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
	_test_missed_blow_brings_it_now()
	_test_landed_blow_leaves_it_for_next()
	_test_cap_holds()
	_test_one_hold_a_round()
	_test_between_rounds()
	_test_parts()
	_test_lesson_of_waiting()
	_test_moon()
	_test_edge_data()
	_test_edge_on_first_blow()
	_test_edge_waits_for_own_beat()
	_test_edge_lapses()
	_test_edge_back_to_back()
	_test_shared_cooldown()
	BattlePace.manual_turns = pace_turns
	BattlePace.stance = pace_stance
	return {"assertions": _count, "failures": _failures.duplicate()}


func _test_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var skill: SkillDefinition = catalog.skill(GHOST)
	var perform: PerformFunction = SpecialFunctions.perform(PERFORM)
	_check(perform is WaitTidePerform and perform.label == "「待潮」" and perform.holds_till_blow and not perform.earns_on_next_blow and not perform.ends_busy_on_guard and perform.in_busy_of.is_empty() and perform.own_busy == 0 and not perform.on_earned_hand and not perform.counters_target, "「待潮」: a hold that is a 守 till the next blow, nothing else")
	_check(skill.perform_functions.has(PERFORM) and skill.performs(PERFORM, _learned([MARK])) and not skill.performs(PERFORM, _learned([])), "鬼笠刀法 lists it; her mark its condition")
	_check(skill.perform_number(PERFORM, "force") == 10 and catalog.pacing().beat_rules().cost_of_action(KEY) == 1, "10 force, one hand")
	var tip: String = BattleActionPresentationCatalog.new().tooltip_for(ACTION)
	_check(tip.begins_with("使出「待潮」：") and tip.contains("按刀") and tip.contains("这一回合就到") and tip.contains("每回合最多多一拍") and tip.contains("用 10 点内力"), "its button says what it does and costs: %s" % tip)
	_check(tip.contains("头一刀的攻击和伤害各加 %d%%" % skill.perform_number(PERFORM, "edge")) and not tip.contains("{"), "and what the held hand's first blow gains: %s" % tip)
	var line: String = (perform as WaitTidePerform)._guard_line()
	_check(line.contains("等潮") and (perform as WaitTidePerform)._short_line().contains("「待潮」"), "its own lines")
	# Out of a fight the file refuses, nothing spent.
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	var force: int = f.bindings[0].state.recovery.inner_force.current
	var context := SpecialContext.new(SpecialSide.new(PLAYER, f.bindings[0].state, ActionBusyState.new()), [], func(_n: int) -> int: return 0, catalog)
	_check(not PerformService.perform(context, PERFORM) and context.fail_line != null and f.bindings[0].state.recovery.inner_force.current == force, "out of a fight: refused, nothing spent")
	# Short of force: refused, nothing spent.
	f.bindings[0].state.recovery.inner_force = CharacterInternalResourceState.new(5, 100) # TEST-ONLY
	_advance(f)
	_order(f, ACTION)
	_advance(f, 0.0)
	_check(f.bindings[0].state.recovery.inner_force.current == 5 and not f.scheduler._tide.has(PLAYER), "short of force: not played, nothing spent") # TEST-ONLY


## Every draw 0: the enemy's moves miss. In 「待潮」 the first one at the player brings the held
## hand at once (蓄, this round), 10 force spent; the round after brings none.
func _test_missed_blow_brings_it_now() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	_npc_beats[ENEMY] = 2
	_advance(f)
	var force: int = f.bindings[0].state.recovery.inner_force.current
	_check(f.scheduler.unaffordable_action_reason(KEY, f.bindings).is_empty(), "taught, in a fight: lit")
	_check(_order(f, ACTION), "「待潮」 ordered")
	_advance(f, 0.0)
	_check(f.bindings[0].state.recovery.inner_force.current == force - 10, "10 force spent (%d → %d)" % [force, f.bindings[0].state.recovery.inner_force.current])
	var round: int = f.scheduler.rounds_completed()
	_check(f.scheduler._tide.get(PLAYER, -1) == round and f.scheduler.hold_reason(f.bindings) == "已按刀", "played before the round: that round's 按刀 (已按刀)") # TEST-ONLY
	_run_round(f)
	var beats: CombatRoundBeats = f.scheduler.round_beats_of(PLAYER)
	_check(not _any_landed(f, ENEMY), "the enemy's moves missed")
	_check(beats.earned == ([XU] as Array[StringName]) and f.scheduler.earned_count(PLAYER) == 1 and _logged(f, CAME) and _logged(f, "抢得一拍（蓄）"), "a move that missed brought the held hand this round (蓄): %s" % [beats.earned])
	_check(f.scheduler.held_hand_round(PLAYER) == round and not f.scheduler._tide.has(PLAYER), "the hand came in that round; the 守 is down") # TEST-ONLY
	_run_round(f)
	_check(f.scheduler.round_beats_of(PLAYER).earned.is_empty() and f.scheduler.earned_count(PLAYER) == 1, "the round after: no second hand for it: %s" % [f.scheduler.round_beats_of(PLAYER).earned])


## The top draws: the enemy's moves land. In 「待潮」 nothing comes this round; the next round
## opens with the held hand, as a plain 按刀's.
func _test_landed_blow_leaves_it_for_next() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(Beats.TopRandom.new())
	f.bindings[0].relationship.mark_lethal_target(ENEMY) # TEST-ONLY: a landed blow does not end a friendly fight
	f.bindings[1].relationship.mark_lethal_target(PLAYER)
	f.bindings[0].state.vitality = CharacterResourceState.new(4000, 4000, 4000) # TEST-ONLY
	f.bindings[1].state.vitality = CharacterResourceState.new(4000, 4000, 4000) # TEST-ONLY
	_npc_beats[ENEMY] = 2
	_advance(f)
	_check(_order(f, ACTION), "「待潮」 ordered")
	_advance(f, 0.0)
	var round: int = f.scheduler.rounds_completed()
	_run_round(f)
	_check(_any_landed(f, ENEMY), "the enemy's moves landed")
	_check(f.scheduler.round_beats_of(PLAYER).earned.is_empty() and _logged(f, STRUCK) and not _logged(f, CAME), "a move that landed: nothing this round, and the log says the hand waits")
	_run_round(f)
	_check(f.scheduler.round_beats_of(PLAYER).earned == ([XU] as Array[StringName]) and f.scheduler.held_hand_round(PLAYER) == round + 1, "the next round opens with the held hand: %s" % [f.scheduler.round_beats_of(PLAYER).earned])


## 按刀 in one round, 「待潮」 in the next: that round opened with its hand won already (the cap of
## one), so a missed move brings nothing more now; the hand of 「待潮」 comes the round after.
func _test_cap_holds() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	_npc_beats[ENEMY] = 2
	_advance(f)
	_check(f.scheduler.hold_blade(f.bindings), "round one: 按刀")
	_advance(f, 1.0)
	_run_round(f)
	_advance(f)
	_check(f.scheduler.unaffordable_action_reason(KEY, f.bindings).is_empty() and _order(f, ACTION), "「待潮」 for round two, between rounds")
	_advance(f, 0.0)
	_run_round(f)
	_check(f.scheduler.round_beats_of(PLAYER).earned == ([XU] as Array[StringName]) and f.scheduler.held_hand_round(PLAYER) == 1, "round two opened with 按刀's hand all the same")
	_check(f.scheduler.earned_count(PLAYER) == 1 and _logged(f, CAPPED) and not _logged(f, CAME), "a missed move: no second hand this round (cap one), and the log says so: %s" % [f.scheduler.round_beats_of(PLAYER).earned])
	_run_round(f)
	_check(f.scheduler.round_beats_of(PLAYER).earned == ([XU] as Array[StringName]) and f.scheduler.earned_count(PLAYER) == 2, "round three opens with 「待潮」's hand")


## One hold a round: 按刀 greys 「待潮」, and 「待潮」 greys 按刀 (已按刀) — also once its hand came early.
func _test_one_hold_a_round() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	_npc_beats[ENEMY] = 2
	_advance(f)
	_check(f.scheduler.hold_blade(f.bindings), "按刀")
	_advance(f, 1.0)
	_check(f.scheduler.round_running() and f.scheduler.unaffordable_action_reason(KEY, f.bindings) == "已按刀", "held: 「待潮」 greyed (已按刀)")
	# In a round running: a 快 first, then 「待潮」 as the second hand.
	var g: Fixtures.SchedulerFixture = _fixture(_zeros())
	_npc_beats[ENEMY] = 2
	_advance(g)
	g.scheduler.choose_attack(_quick(g), g.bindings)
	_advance(g, 1.0)
	_check(g.scheduler.round_running() and g.scheduler.waiting_for_player(g.bindings), "the round running, the player's second hand to play")
	_check(_order(g, ACTION), "「待潮」 as the second hand")
	_advance(g, 0.0)
	_check(g.scheduler.hold_reason(g.bindings) == "已按刀" and not g.scheduler.hold_blade(g.bindings), "in 「待潮」: 按刀 greyed (已按刀)")
	_check(g.scheduler.unaffordable_action_reason(KEY, g.bindings) == "已按刀", "and 「待潮」 itself, once a round")
	# Its hand came early (the enemy missed): still one hold this round.
	g.scheduler._tide.erase(PLAYER) # TEST-ONLY
	g.scheduler._skeleton_state(PLAYER).held_round = false # TEST-ONLY
	g.scheduler._tide_came[PLAYER] = g.scheduler.rounds_completed() # TEST-ONLY
	_check(g.scheduler.hold_reason(g.bindings) == "已按刀" and g.scheduler.unaffordable_action_reason(KEY, g.bindings) == "已按刀", "its hand came early: still 已按刀 this round")


## Played between rounds (the player's order for the round to come): it is that round's hold and
## its 守, and a missed move in it brings the hand in that round.
func _test_between_rounds() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	_npc_beats[ENEMY] = 2
	_advance(f)
	f.scheduler.choose_attack(_quick(f), f.bindings)
	_run_round(f)
	_check(not f.scheduler.round_running(), "between rounds")
	var coming: int = f.scheduler.rounds_completed()
	_check(_order(f, ACTION), "「待潮」 ordered between rounds")
	_advance(f, 0.0)
	_check(f.scheduler._tide.get(PLAYER, -1) == coming and f.scheduler.hold_reason(f.bindings) == "已按刀", "it stands for the round to come; 按刀 greyed for it") # TEST-ONLY
	_run_round(f)
	_check(f.scheduler.round_beats_of(PLAYER).earned == ([XU] as Array[StringName]) and f.scheduler.held_hand_round(PLAYER) == coming and _logged(f, CAME), "in that round a missed move brought the hand: %s" % [f.scheduler.round_beats_of(PLAYER).earned])
	_run_round(f)
	_check(f.scheduler.round_beats_of(PLAYER).earned.is_empty(), "and the round after has none")


## The parts by hand: the 守's bonus; an NPC's perform at them counts as a blow that landed; a
## round over with it standing keeps the hold (its hand next round), the 守 gone.
func _test_parts() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	_advance(f)
	f.scheduler.choose_attack(_quick(f), f.bindings)
	_advance(f, 1.0)
	_check(f.scheduler.round_running(), "a round running")
	f.scheduler._tide[PLAYER] = f.scheduler.rounds_completed() # TEST-ONLY
	f.scheduler._skeleton_state(PLAYER).note_hold() # TEST-ONLY
	f.scheduler._fill_modifiers(f.bindings) # TEST-ONLY
	_check(f.scheduler._modifiers.read(PLAYER).move_tag == CombatMoveTags.GUARD, "in 「待潮」: a 守, with its bonus")
	f.scheduler._tide_met(PLAYER, true, f.bindings) # TEST-ONLY: an enemy's perform at the player
	_check(f.scheduler.earned_count(PLAYER) == 0 and not f.scheduler._tide.has(PLAYER) and f.scheduler._skeleton_state(PLAYER).held_round and _logged(f, STRUCK), "an NPC's perform at them: as a landed blow, the hand next round")
	var g: Fixtures.SchedulerFixture = _fixture(_zeros())
	_advance(g)
	g.scheduler._tide[PLAYER] = g.scheduler.rounds_completed() - 1 # TEST-ONLY: the round just run
	g.scheduler._tide_spent() # TEST-ONLY
	_check(not g.scheduler._tide.has(PLAYER), "the round ran out: the 守 gone")
	# A player of no 蓄 school: a miss brings nothing.
	var h: Fixtures.SchedulerFixture = _fixture(_zeros())
	h.bindings[0].state.skills.unmap_skill(&"sword") # TEST-ONLY
	_advance(h)
	h.scheduler.choose_attack(_quick(h), h.bindings)
	_advance(h, 1.0)
	h.scheduler._tide[PLAYER] = h.scheduler.rounds_completed() # TEST-ONLY
	h.scheduler._tide_met(PLAYER, false, h.bindings) # TEST-ONLY
	_check(h.scheduler.earned_count(PLAYER) == 0, "no school of 蓄: nothing won")


## 静's 喂招 (a lesson of waiting) by hand: the player's blow before hers is striking first (lost);
## after hers, a blow in a round no held hand came to them is no answer; one in a round it came, on
## a beat of theirs, is.
func _test_lesson_of_waiting() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	_check(f.scheduler.configure_lesson(ENEMY, Callable(), false, true, true), "a lesson of waiting")
	f.scheduler._note_lesson_blow(PLAYER, ENEMY, true) # TEST-ONLY
	_check(f.scheduler.lesson_struck_first() and not f.scheduler.lesson_answered(), "struck before her: lost")
	var g: Fixtures.SchedulerFixture = _fixture(_zeros())
	g.scheduler.configure_lesson(ENEMY, Callable(), false, true, true)
	g.scheduler._note_lesson_blow(ENEMY, PLAYER, true) # TEST-ONLY
	g.scheduler._note_lesson_blow(PLAYER, ENEMY, true) # TEST-ONLY: no held hand came this round
	_check(not g.scheduler.lesson_struck_first() and not g.scheduler.lesson_answered(), "after hers, with no held hand: no answer, not lost")
	g.scheduler._held_hand_at[PLAYER] = g.scheduler.rounds_completed() # TEST-ONLY
	g.scheduler._note_lesson_blow(PLAYER, ENEMY, false) # TEST-ONLY: a riposte, no beat of theirs
	_check(not g.scheduler.lesson_answered(), "a riposte is no answer")
	g.scheduler._note_lesson_blow(PLAYER, ENEMY, true) # TEST-ONLY
	_check(g.scheduler.lesson_answered(), "on a beat of theirs in the round the held hand came: answered")
	var plain: Fixtures.SchedulerFixture = _fixture(_zeros())
	plain.scheduler.configure_lesson(ENEMY, Callable(), false, true, false)
	plain.scheduler._note_lesson_blow(PLAYER, ENEMY, true) # TEST-ONLY
	_check(not plain.scheduler.lesson_struck_first(), "another lesson: striking first is nothing")


## 师娘彩蛋 番坊 G3 (DECISIONS「台风夜与待月」): 「待月」 (perform wait_moon), the move named the night
## one stayed in the boathouse: the same move, its number 「待潮」's, one hand; one player has one of
## the two (taught both marks, only 「待月」). Played, a missed move at the player brings the held
## hand at once, as 「待潮」's does.
func _test_moon() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var skill: SkillDefinition = catalog.skill(GHOST)
	var moon: PerformFunction = SpecialFunctions.perform(MOON)
	_check(moon is WaitMoonPerform and moon is WaitTidePerform and moon.label == "「待月」" and moon.holds_till_blow and not moon.earns_on_next_blow and moon.number_keys.is_empty() and not moon.ends_busy_on_guard and moon.in_busy_of.is_empty(), "「待月」: 「待潮」 under another name")
	_check(skill.perform_functions.has(MOON) and catalog.pacing().beat_rules().cost_of_action(MOON_KEY) == 1, "鬼笠刀法 lists it; one hand")
	_check(skill.performs(PERFORM, _learned([MARK])) and not skill.performs(MOON, _learned([MARK])), "taught 「待潮」 only: 「待潮」")
	_check(not skill.performs(PERFORM, _learned([MARK, MOON_MARK])) and skill.performs(MOON, _learned([MARK, MOON_MARK])), "the night stayed: 「待月」 in its place, never both")
	_check(not skill.performs(PERFORM, _learned([])) and not skill.performs(MOON, _learned([])), "neither without her")
	var tip: String = BattleActionPresentationCatalog.new().tooltip_for(MOON_ACTION)
	var tide_tip: String = BattleActionPresentationCatalog.new().tooltip_for(ACTION)
	_check(tip.begins_with("使出「待月」：") and tip.trim_prefix("使出「待月」：") == tide_tip.trim_prefix("使出「待潮」：") and tip.contains("用 10 点内力"), "its button says what 「待潮」's says, 「待潮」's number: %s" % tip)
	_check((moon as WaitTidePerform)._guard_line().contains("等云开") and (moon as WaitTidePerform)._short_line().contains("「待月」"), "its own lines, its own name in them")
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	f.bindings[0].state.marks[MOON_MARK] = 1 # TEST-ONLY
	var tide_context := SpecialContext.new(SpecialSide.new(PLAYER, f.bindings[0].state, ActionBusyState.new()), [], func(_n: int) -> int: return 0, catalog)
	var moon_context := SpecialContext.new(SpecialSide.new(PLAYER, f.bindings[0].state, ActionBusyState.new()), [], func(_n: int) -> int: return 0, catalog)
	_check(not PerformService.perform(tide_context, PERFORM) and tide_context.fail_line != null and tide_context.fail_line.template.contains("没有这种功能"), "「待潮」 no longer theirs")
	_check(not PerformService.perform(moon_context, MOON) and moon_context.fail_line != null and moon_context.fail_line.template.contains("只能在战斗中使用"), "「待月」 theirs, only not out of a fight")
	_npc_beats[ENEMY] = 2
	_advance(f)
	var force: int = f.bindings[0].state.recovery.inner_force.current
	_check(_order(f, MOON_ACTION), "「待月」 ordered")
	_advance(f, 0.0)
	_check(f.bindings[0].state.recovery.inner_force.current == force - 10, "「待潮」's 10 force spent (%d → %d)" % [force, f.bindings[0].state.recovery.inner_force.current])
	_check(f.scheduler.hold_reason(f.bindings) == "已按刀", "the round's 按刀, as 「待潮」's")
	_run_round(f)
	_check(not _any_landed(f, ENEMY) and f.scheduler.earned_count(PLAYER) == 1 and _logged(f, "抢得一拍（蓄）"), "a move that missed brought the held hand this round, as 「待潮」's: %d" % f.scheduler.earned_count(PLAYER))


## 师娘线修补二 乙 (DECISIONS「师娘线修补二 · 乙」): the hand 「待潮」 holds comes with an edge for
## the first blow of the round it comes in; 「待月」 the same.
func _test_edge_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var skill: SkillDefinition = catalog.skill(GHOST)
	var tide: PerformFunction = SpecialFunctions.perform(PERFORM)
	var moon: PerformFunction = SpecialFunctions.perform(MOON)
	var edge: int = skill.perform_number(PERFORM, "edge")
	_check(edge > 0 and tide.held_edge_percent(catalog) == edge and moon.held_edge_percent(catalog) == edge, "its edge is the skill's number, 「待月」's the same: %d" % edge)
	_check(tide.number_keys == (["force", "edge"] as Array[String]), "both numbers are required of the record")
	_check(PerformFunction.new().held_edge_percent(catalog) == 0, "any other perform: no edge")
	for id: StringName in SpecialFunctions.PERFORMS:
		if id != PERFORM and id != MOON:
			_check(SpecialFunctions.perform(id).held_edge_percent(catalog) == 0, "%s holds no edge" % id)


## The enemy's moves land (the top draws): the hand comes with the next round, and that round's
## first blow of the player's is heavier by the edge than the same blow after a plain 按刀; the
## second blow is not. The log says so once, right after that blow (the events keep their order).
func _test_edge_on_first_blow() -> void:
	var edge: int = GameContent.catalog().skill(GHOST).perform_number(PERFORM, "edge")
	var dealt: Dictionary[bool, Array] = {}
	for with_tide: bool in [false, true]:
		var f: Fixtures.SchedulerFixture = _fixture(Beats.TopRandom.new())
		f.bindings[0].relationship.mark_lethal_target(ENEMY) # TEST-ONLY: a landed blow does not end a friendly fight
		f.bindings[1].relationship.mark_lethal_target(PLAYER)
		f.bindings[0].state.vitality = CharacterResourceState.new(40000, 40000, 40000) # TEST-ONLY
		f.bindings[1].state.vitality = CharacterResourceState.new(40000, 40000, 40000) # TEST-ONLY
		_advance(f)
		if with_tide:
			_check(_order(f, ACTION), "「待潮」 ordered")
			_advance(f, 0.0)
		else:
			_check(f.scheduler.hold_blade(f.bindings), "按刀")
		_run_round(f)
		_check(f.scheduler.held_edge(PLAYER) == 0 and not _logged(f, EDGE), "the round it is held in: no edge yet")
		var kee: CharacterResourceState = f.bindings[1].state.vitality
		var quick: StringName = _quick(f)
		var blows: Array = []
		for blow: int in 2:
			var before: int = kee.current
			_check(f.scheduler.choose_attack(quick, f.bindings), "a 快 ordered")
			_advance(f, 1.0)
			blows.append(before - kee.current)
			if blow == 0:
				_check(f.scheduler.round_beats_of(PLAYER).earned == ([XU] as Array[StringName]), "the held hand opened the round")
				_check(f.scheduler.held_edge(PLAYER) == 0, "the first blow struck: the edge is spent")
		dealt[with_tide] = blows
		_check(int(blows[0]) > 0 and int(blows[1]) > 0, "both blows landed: %s" % [blows])
		_check(_logged(f, EDGE) == with_tide, "the log names the edged blow only after 「待潮」")
	var plain: Array = dealt[false]
	var edged: Array = dealt[true]
	@warning_ignore("integer_division")
	var least: int = int(plain[0]) * (100 + edge / 2) / 100
	_check(int(edged[0]) >= least and int(edged[0]) > int(plain[0]), "the first blow after 「待潮」 is heavier (%d against %d, edge %d%%)" % [edged[0], plain[0], edge])
	_check(int(edged[1]) == int(plain[1]), "the second blow is as any (%d against %d)" % [edged[1], plain[1]])


## Every draw 0: the enemy misses, the hand comes at once, in the enemy's beat. The edge is the
## player's until a beat of their own strikes: whatever they do in the enemy's beat (a riposte)
## neither carries it nor spends it.
func _test_edge_waits_for_own_beat() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	var edge: int = GameContent.catalog().skill(GHOST).perform_number(PERFORM, "edge")
	_npc_beats[ENEMY] = 2
	_advance(f)
	_check(_order(f, ACTION), "「待潮」 ordered")
	_advance(f, 0.0)
	# By hand: 「待潮」 was the first hand; a 快 the second (it strikes before any hand came: no
	# edge on it); then the enemy's beat misses and the hand comes there.
	_check(f.scheduler.choose_attack(_quick(f), f.bindings), "a 快 as the second hand")
	var steps: int = 0
	_advance(f, 1.0)
	while not f.scheduler.waiting_for_player(f.bindings) and steps < 6:
		_advance(f, 1.0)
		steps += 1
	_check(f.scheduler.round_running() and f.scheduler.round_beats_of(PLAYER).earned == ([XU] as Array[StringName]) and _logged(f, CAME), "the enemy missed: the hand came in its beat")
	_check(f.scheduler.held_edge(PLAYER) == edge and not _logged(f, EDGE), "the edge is live and unspent after the enemy's beat (%d)" % f.scheduler.held_edge(PLAYER))
	f.scheduler._fill_modifiers(f.bindings) # TEST-ONLY: as for anyone else's beat
	var standing: Array[int] = [f.scheduler._modifiers.read(PLAYER).attack_percent, f.scheduler._modifiers.read(PLAYER).damage_percent]
	var live: Array = f.scheduler._edge_live[PLAYER] # TEST-ONLY
	f.scheduler._edge_live.erase(PLAYER) # TEST-ONLY
	f.scheduler._fill_modifiers(f.bindings) # TEST-ONLY
	_check(standing == ([f.scheduler._modifiers.read(PLAYER).attack_percent, f.scheduler._modifiers.read(PLAYER).damage_percent] as Array[int]), "the round's standing percents (what any blow outside a beat of their own is filled with) do not hold the edge: it is added on their own beat only")
	f.scheduler._edge_live[PLAYER] = live # TEST-ONLY
	_check(f.scheduler.waiting_for_player(f.bindings) and f.scheduler.choose_attack(_quick(f), f.bindings), "their own beat: a 快")
	_advance(f, 1.0)
	_check(f.scheduler.held_edge(PLAYER) == 0 and _logged(f, EDGE), "struck on their own beat: spent, and said")
	# A plain 按刀's hand has none.
	var g: Fixtures.SchedulerFixture = _fixture(_zeros())
	_advance(g)
	_check(g.scheduler.hold_blade(g.bindings), "按刀")
	_run_round(g)
	g.scheduler.choose_attack(_quick(g), g.bindings)
	_advance(g, 1.0)
	_check(g.scheduler.round_beats_of(PLAYER).earned == ([XU] as Array[StringName]) and g.scheduler.held_edge(PLAYER) == 0 and not _logged(g, EDGE) and g.scheduler._edge_owed.is_empty() and g.scheduler._edge_live.is_empty(), "a plain 按刀's hand: no edge") # TEST-ONLY


## The edge is that round's: the round over with no blow of theirs, it is gone; a hold whose hand
## never came (the holder out of the fight when it was due) leaves none; two holds back to back
## each keep their own.
func _test_edge_lapses() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(Beats.TopRandom.new())
	f.bindings[0].relationship.mark_lethal_target(ENEMY) # TEST-ONLY
	f.bindings[1].relationship.mark_lethal_target(PLAYER)
	f.bindings[0].state.vitality = CharacterResourceState.new(40000, 40000, 40000) # TEST-ONLY
	f.bindings[1].state.vitality = CharacterResourceState.new(40000, 40000, 40000) # TEST-ONLY
	_advance(f)
	_check(_order(f, ACTION), "「待潮」 ordered")
	_advance(f, 0.0)
	_run_round(f)
	var due: int = f.scheduler.rounds_completed()
	_check(f.scheduler._edge_owed.get(PLAYER, {}).has(due - 1), "its edge is owed for the round it was held in") # TEST-ONLY
	# The round the hand comes: 收势, no blow of theirs.
	_check(f.scheduler.yield_round(f.bindings), "收势")
	_advance(f, 1.0)
	var steps: int = 0
	while f.scheduler.rounds_completed() == due and steps < 6:
		_advance(f, 1.0)
		steps += 1
	_check(f.scheduler.rounds_completed() == due + 1 and not _logged(f, EDGE), "the round ran out with no blow of theirs")
	f.scheduler.choose_attack(_quick(f), f.bindings)
	_advance(f, 1.0)
	_check(f.scheduler.held_edge(PLAYER) == 0 and not _logged(f, EDGE) and f.scheduler._edge_live.is_empty() and f.scheduler._edge_owed.is_empty(), "the next round has none of it") # TEST-ONLY
	# By hand: one held last round, one played for the round about to open — each its own.
	var g: Fixtures.SchedulerFixture = _fixture(_zeros())
	_advance(g)
	g.scheduler._edge_owed[PLAYER] = {0: 30, 1: 40} # TEST-ONLY
	g.scheduler._rounds_completed = 1 # TEST-ONLY
	g.scheduler._round_running = true # TEST-ONLY
	g.scheduler._edge_comes(PLAYER, 0) # TEST-ONLY
	_check(g.scheduler.held_edge(PLAYER) == 30 and g.scheduler._edge_owed[PLAYER].has(1) and not g.scheduler._edge_owed[PLAYER].has(0), "last round's hold came: its own edge, the other still owed") # TEST-ONLY
	g.scheduler._edge_comes(PLAYER, 5) # TEST-ONLY: no such hold
	_check(g.scheduler.held_edge(PLAYER) == 30, "a hand no 「待潮」 held brings no edge")
	g.scheduler._round_running = false # TEST-ONLY
	_check(g.scheduler.held_edge(PLAYER) == 0, "between rounds nothing is live")


## Two holds back to back through the rounds themselves (TopRandom: every blow lands): 「待潮」 in
## round one, and between the rounds 「待潮」 again for round two. Round two opens with the first
## one's hand and its edge (one blow); the second stays owed and comes with round three (one blow).
## The events stay in order, the edge's line right after the blow it rode.
func _test_edge_back_to_back() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(Beats.TopRandom.new())
	f.scheduler.player_tactics().set_cooldown_rounds(0) # TEST-ONLY: the bookkeeping, not the wait
	f.bindings[0].relationship.mark_lethal_target(ENEMY) # TEST-ONLY
	f.bindings[1].relationship.mark_lethal_target(PLAYER)
	f.bindings[0].state.vitality = CharacterResourceState.new(40000, 40000, 40000) # TEST-ONLY
	f.bindings[1].state.vitality = CharacterResourceState.new(40000, 40000, 40000) # TEST-ONLY
	_advance(f)
	_check(_order(f, ACTION), "round one: 「待潮」")
	_advance(f, 0.0)
	_run_round(f)
	var second: int = f.scheduler.rounds_completed()
	_check(_order(f, ACTION), "between the rounds: 「待潮」 again, for round two (no rounds to wait)")
	_advance(f, 0.0)
	_check(f.scheduler._edge_owed.get(PLAYER, {}).size() == 2, "both edges are owed, each by its round: %s" % [f.scheduler._edge_owed.get(PLAYER, {})]) # TEST-ONLY
	var quick: StringName = _quick(f)
	_check(f.scheduler.choose_attack(quick, f.bindings), "round two: a 快")
	_advance(f, 1.0)
	_check(f.scheduler.round_beats_of(PLAYER).earned == ([XU] as Array[StringName]) and _times_logged(f, EDGE) == 1 and f.scheduler._edge_owed.get(PLAYER, {}).has(second), "round two opened with the first hold's hand, its edge on that blow; the second's still owed") # TEST-ONLY
	_check(f.scheduler.choose_attack(quick, f.bindings), "round two: another 快")
	_run_round(f)
	_check(_times_logged(f, EDGE) == 1, "one blow a hold: the second 快 of round two carried none")
	_check(f.scheduler.choose_attack(quick, f.bindings), "round three: a 快")
	_advance(f, 1.0)
	_check(f.scheduler.round_beats_of(PLAYER).earned == ([XU] as Array[StringName]) and _times_logged(f, EDGE) == 2 and f.scheduler._edge_owed.is_empty(), "round three opened with the second hold's hand and its edge: %d" % _times_logged(f, EDGE)) # TEST-ONLY
	var events: Array[CombatSchedulerEvent] = f.scheduler.events()
	var ordered: bool = true
	var after_blow: bool = true
	for index: int in events.size():
		ordered = ordered and events[index].sequence == index + 1 and (index == 0 or events[index].progression_order > events[index - 1].progression_order)
		if events[index].kind == CombatSchedulerEvent.Kind.NPC_CHAT and events[index].chat != null and events[index].chat.lines()[0].template.contains(EDGE):
			after_blow = after_blow and index > 0 and events[index - 1].kind == CombatSchedulerEvent.Kind.ORDINARY_OPPORTUNITY_RESOLVED and events[index - 1].actor_id == PLAYER
	_check(ordered, "the events keep their sequence and their order")
	_check(after_blow, "the edge's line stands right after the player's blow")


## 「待潮」 waits the performs' shared rounds as any perform (measured without them it broke the
## ruler's cap: DECISIONS「师娘线修补二 · 乙」).
func _test_shared_cooldown() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_zeros())
	f.scheduler.player_tactics().set_cooldown_rounds(2)
	_advance(f)
	_check(_order(f, ACTION), "「待潮」 ordered")
	_advance(f, 0.0)
	_check(f.scheduler.player_tactics().cooldown_left(ACTION) == 3, "played: the shared wait (2 rounds after this one): %d" % f.scheduler.player_tactics().cooldown_left(ACTION))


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


func _times_logged(f: Fixtures.SchedulerFixture, text: String) -> int:
	var times: int = 0
	for event: CombatSchedulerEvent in f.scheduler.events():
		if event.kind != CombatSchedulerEvent.Kind.NPC_CHAT or event.chat == null:
			continue
		for line: VisionLine in event.chat.lines():
			times += int(line.template.contains(text))
	return times


func _logged(f: Fixtures.SchedulerFixture, text: String) -> bool:
	for event: CombatSchedulerEvent in f.scheduler.events():
		if event.kind != CombatSchedulerEvent.Kind.NPC_CHAT or event.chat == null:
			continue
		for line: VisionLine in event.chat.lines():
			if line.template.contains(text):
				return true
	return false


## 鬼笠刀法 through the fixture's sword, taught 「待潮」, force to spare; the enemy one or two moves a round.
func _fixture(random: CombatRandomSource) -> Fixtures.SchedulerFixture:
	var f: Fixtures.SchedulerFixture = Fixtures.new()._fixture(false)
	var registry := CombatTacticalActionRegistry.new()
	registry.register_policy(AnyMode.new(PERFORM))
	registry.register_policy(AnyMode.new(MOON))
	f.scheduler.configure_decisions(Beats._rules())
	f.scheduler.configure_player_tactics(PLAYER, registry)
	f.scheduler.configure_styles(func(_id: StringName) -> CombatStyle: return null)
	_npc_beats = {}
	var costs: Dictionary[StringName, int] = {
		CombatMoveTags.QUICK: 1, CombatMoveTags.HEAVY: 2, CombatMoveTags.FEINT: 1, CombatMoveTags.GUARD: 1, CombatBeatRules.COST_PLAIN: 1, CombatBeatRules.COST_HOLD: 1, KEY: 1, MOON_KEY: 1,
	}
	f.scheduler.configure_beats(CombatBeatRules.new(2, costs, 1, true, true), func(id: StringName) -> int: return _npc_beats.get(id, 1))
	var state: CharacterState = f.bindings[0].state
	Beats._learn(f.bindings[0], GHOST, 60) # TEST-ONLY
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
	for _n: int in 4000:
		draws.append(0)
	return ScriptedCombatRandomSource.new(draws)


func _advance(f: Fixtures.SchedulerFixture, seconds: float = 1.0) -> CombatSchedulerAdvanceResult:
	return f.scheduler.advance(seconds, true, ID, f.bindings, f.random, f.effects)


func _order(f: Fixtures.SchedulerFixture, action: StringName) -> bool:
	_requests += 1
	return f.scheduler.player_tactics().submit(CombatTacticalRequest.new(StringName("tide-%d" % _requests), ID, PLAYER, action, CombatTacticalRequest.Category.MARTIAL_SPECIAL), true, ID, f.bindings).accepted()


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append("wait_tide: " + label)
