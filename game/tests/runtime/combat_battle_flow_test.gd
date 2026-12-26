extends RefCounted

## The same scripted exchanges as the school and scheduler suites. No presentation timer
## or real-time frame advances any part of the battle in these tests.
const Fixtures := preload("res://tests/runtime/combat_encounter_scheduler_test.gd")
const Beats := preload("res://tests/runtime/combat_beats_test.gd")
const Stroke := preload("res://tests/runtime/backstroke_test.gd")
const Held := preload("res://tests/runtime/held_answer_test.gd")
const Spread := preload("res://tests/runtime/spread_test.gd")
const Tide := preload("res://tests/runtime/wait_tide_test.gd")
const PLAYER: StringName = Fixtures.ACTOR_ID
const ENEMY: StringName = Fixtures.TARGET_ID
const THIRD: StringName = Fixtures.THIRD_ID


## Supply the fixture's bindings in place of a live session.
class Fight:
	extends CombatEncounterCoordinator

	var bindings: Array[CombatSliceCharacterBinding]

	func use(f: Fixtures.SchedulerFixture) -> Fight:
		_active_encounter = f.encounter
		_active_scheduler = f.scheduler
		bindings = f.bindings
		return self

	func read() -> CombatEncounterRead:
		return CombatEncounterRead.new(_active_scheduler, bindings)


var _assertions: int = 0
var _failures: Array[String] = []
var _beats := Beats.new()


func run_all(_tree: SceneTree) -> Dictionary[String, Variant]:
	var turns: bool = BattlePace.manual_turns
	var stance: int = BattlePace.stance
	_modes()
	_dangers()
	_schools()
	_earned_perform()
	_reminders()
	_threat_reminders()
	_holds()
	_strategies()
	BattlePace.manual_turns = turns
	BattlePace.stance = stance
	return {"assertions": _assertions, "failures": _failures.duplicate()}


func _modes() -> void:
	var f: Fixtures.SchedulerFixture = _beats._fixture(Beats._modern(), true)
	var fight := Fight.new().use(f)
	var flow := CombatBattleFlow.new().update(fight)
	_check(flow.available and flow.waiting and not flow.started and not flow.running and flow.reason == &"opening", "a fresh fight awaits 开战 or one manual move")
	_check(flow.next_move(fight).is_empty() and f.scheduler.player_choice().is_empty(), "the panel's refresh cannot start the fight")
	var order: Array[StringName] = f.scheduler.beat_order()
	_check(order == ([PLAYER, ENEMY, THIRD] as Array[StringName]), "exchange order for three participants")
	order.clear()
	_check(f.scheduler.beat_order().size() == 3, "the strip does not own the order")
	flow.resume()
	var first: StringName = flow.next_move(fight)
	_check(not first.is_empty() and flow.next_move(fight) == first and f.random.call_count() == 0 and f.scheduler.player_choice().is_empty(), "a suggestion draws nothing and commits no order")
	_check(f.scheduler.choose_attack(first, f.bindings), "the offered move is legal")
	flow.ordered(true)
	flow.request_takeover()
	_check(flow.takeover and not flow.waiting and flow.next_move(fight).is_empty(), "接管 queues no second order")
	_beats._advance(f)
	flow.update(fight)
	_check(flow.waiting and not flow.running and not flow.takeover and flow.reason == &"takeover", "next legal hand pauses exactly once (%s)" % flow.reason)
	flow.set_manual(true)
	flow.resume()
	_check(not flow.running and flow.next_move(fight).is_empty(), "逐拍手动 cannot trigger an automatic order")
	flow.set_manual(false)
	flow.resume()
	flow.ordered()
	_check(not flow.running, "a manual tap gives one order only")
	flow.resume()
	BattlePace.manual_turns = false
	flow.update(fight)
	_check(not flow.available and not flow.running, "the existing independent automatic clock has no second pilot")
	BattlePace.manual_turns = true
	flow.update(fight)
	flow.resume()
	var next: Fixtures.SchedulerFixture = _beats._fixture(Beats._modern())
	flow.update(fight.use(next))
	_check(flow.available and not flow.started and not flow.running, "even a same-ID new fight never inherits an automatic order")
	next.encounter._trigger._requested_mode = CombatEncounterMode.Value.LESSON # TEST-ONLY
	_check(not flow.update(fight).available, "no automatic move in a lesson, including lessons of waiting")
	f = _beats._fixture(Beats._modern())
	flow.update(fight.use(f))
	flow.resume()
	f.bindings[0].busy.start_busy(2)
	_check(flow.update(fight).running and not flow.waiting and flow.next_move(fight).is_empty(), "a busy hand retains the mode without placing an order")
	f.bindings[0].set_life_status(CombatSliceLifeStatus.Value.UNCONSCIOUS)
	_check(not flow.update(fight).available and not flow.running, "no orders survive a knockout")
	f.bindings[0].set_life_status(CombatSliceLifeStatus.Value.ACTIVE)
	f.bindings[0].relationship.remove_opponent(ENEMY)
	_check(not flow.update(fight).available, "a spectator has no controls even in a fight with player tactics")
	f = _beats._fixture(Beats._modern())
	flow.update(fight.use(f))
	flow.resume()
	flow.clear()
	_check(not flow.available and not flow.started and not flow.running and not flow.waiting, "no stale order on closing the fight")


func _dangers() -> void:
	var f: Fixtures.SchedulerFixture = _beats._fixture(Beats._modern(), true)
	var fight := Fight.new().use(f)
	f.encounter.set_current_target(THIRD, PLAYER)
	f.scheduler._pending_labels[THIRD] = "蓄势" # TEST-ONLY: the other enemy announced a special
	var flow := CombatBattleFlow.new().update(fight)
	_check(flow.reason == &"special" and flow.actor_id == THIRD and flow.victim_id.is_empty(), "an off-focus special does not promise its caster's ordinary target")
	_check(f.encounter.current_target_for(PLAYER) == ENEMY, "no automatic retargeting")
	var both: Fixtures.SchedulerFixture = _beats._fixture(Beats._modern(), true)
	for id: StringName in [ENEMY, THIRD]:
		both.scheduler._pending_labels[id] = "蓄势" # TEST-ONLY: both announced a special
	for aimed: StringName in [ENEMY, THIRD]:
		both.encounter.set_current_target(PLAYER, aimed)
		var told: CombatBattleFlow = CombatBattleFlow.new().update(Fight.new().use(both))
		_check(told.reason == &"special" and told.actor_id == aimed, "two at once: the stop is about the one aimed at (%s): %s" % [aimed, told.actor_id])
	flow.resume()
	flow.ordered(true)
	_check(flow.update(fight).running, "the very same announced threat does not pause again")
	f.scheduler._pending_labels.clear()
	f.scheduler._exposed[ENEMY] = 30 # TEST-ONLY: a heavy whiffed
	flow.ordered(true)
	_check(flow.update(fight).reason == &"exposed" and flow.actor_id == ENEMY, "an exposed target offers the next hand")
	f.bindings[1].set_combat_available(false)
	flow.resume()
	flow.ordered(true)
	_check(flow.update(fight).reason == &"target", "a lost target offers a change before the next blow")
	var rules: CombatDecisionRules = GameContent.catalog().pacing().decision_rules()
	_check(rules.flow_alert_percent == 30 and rules.duplicate_snapshot().flow_alert_percent == 30 and CombatDecisionRules.classic().flow_alert_percent == 0, "low-resource warning is explicit pacing")
	for percent: int in [-1, 101]:
		var errors: Array[String] = []
		var invalid := ContentRecordReader.new({"flow_alert_percent": percent}, "pacing", errors)
		_check(not CombatDecisionRules.from_record(invalid).is_valid() and not errors.is_empty(), "reject a warning outside 0–100")
	f.scheduler.decisions().flow_alert_percent = rules.flow_alert_percent
	f.bindings[0].state.spirit.current = 0
	flow.resume()
	flow.ordered(true)
	_check(flow.update(fight).reason == &"low", "low 神 warns as well as low 气")
	flow.resume()
	flow.ordered(true)
	_check(flow.update(fight).running, "no second warning without a new crossing")
	f.bindings[0].state.essence.current = 0
	flow.ordered(true)
	_check(flow.update(fight).reason == &"low", "another resource can still raise a new warning")

	# TEST-ONLY: a school heavy the player has never seen.
	f = _beats._fixture(Beats._modern())
	Beats._learn(f.bindings[1], Beats.SPRING)
	var plan := CombatNpcBeatPlan.new(ENEMY)
	plan.append(CombatNpcBeatPlan.Entry.new(Beats.SPRING_HEAVY, CombatMoveTags.HEAVY, 2))
	f.scheduler._plans[ENEMY] = plan
	f.encounter.set_current_target(ENEMY, PLAYER)
	flow.update(fight.use(f))
	_check(flow.reason == &"opening", "a ？ does not reveal a heavy (%s)" % flow.reason)
	for _index: int in f.scheduler.decisions().recognise_after:
		MoveRecognition.note(f.bindings[0].state, Beats.SPRING_HEAVY)
	flow.resume()
	flow.ordered(true)
	_check(flow.update(fight).reason == &"heavy" and flow.actor_id == ENEMY and flow.victim_id == PLAYER, "the recognised ordinary heavy still points at its target")


func _schools() -> void:
	var f: Fixtures.SchedulerFixture = _beats._fixture(Beats._modern())
	Beats._learn(f.bindings[0], Beats.SPRING)
	var fight := Fight.new().use(f)
	var flow := CombatBattleFlow.new().update(fight)
	flow.strategy = CombatStance.Value.ATTACK
	flow.resume()
	var first: StringName = flow.next_move(fight)
	_check(f.scheduler.choose_attack(first, f.bindings), "春风 has a legal first beat")
	flow.ordered(true)
	_beats._advance(f)
	var second: StringName = flow.next_move(fight)
	_check(not second.is_empty() and first != second and f.scheduler.choose_attack(second, f.bindings), "春风 changes its move, within the remaining beat")
	flow.ordered(true)
	_beats._advance(f, 0.0)
	_check(flow.update(fight).reason == &"earned" and not flow.running and f.scheduler.round_beats_of(PLAYER).remaining == 1, "the scheduler awarded 连 and the player owns it")
	f = _beats._fixture(Beats._modern())
	Beats._learn(f.bindings[0], Beats.LIUH)
	flow.update(fight.use(f))
	flow.resume()
	_check(fight.read().locked_moves().has(Beats.HEAVY_FIST) and flow.next_move(fight) == Beats.QUICK_FIST, "柳家拳 closes with a quick move while the heavy is locked")
	f = _beats._fixture(Beats._modern())
	Beats._learn(f.bindings[0], Beats.SHIELD)
	flow.update(fight.use(f))
	flow.resume()
	_check(f.scheduler._player_move_tag(f.bindings[0], flow.next_move(fight)) == CombatMoveTags.GUARD, "铁盾 uses its guard even under 抢攻")
	var stroke := Stroke.new()
	f = stroke._fixture(Stroke._zeros())
	f.bindings[0].busy.start_busy(2) # TEST-ONLY: 「玄羽乱舞」 left a busy
	f.bindings[0].busy.left_by = &"hasten"
	flow.update(fight.use(f))
	_check(flow.reason == &"school" and not flow.running and flow.next_move(fight).is_empty() and flow.next_answer(fight).is_empty(), "stopped at 回锋's opening: nothing is ordered for the player")
	# 师娘线修补二 甲: 继续 there, and 连战 gives 「回锋」 (never a move); given once with the busy still
	# open (the fight refused it), it stops for the player.
	flow.resume()
	_check(flow.running and flow.next_move(fight).is_empty() and flow.next_answer(fight) == Stroke.ACTION, "继续: 连战 gives 回锋, no move")
	_check(flow.next_answer(fight).is_empty() and flow.reason == &"school" and not flow.running, "refused (the busy still open): the player's to settle")
	flow.resume()
	_check(flow.running and flow.next_answer(fight) == Stroke.ACTION, "继续 again: it is tried once more (and the fight says why again)")
	flow.refused()
	_check(flow.reason == &"school" and not flow.running, "refused before the fight took it: stopped again")
	# Danger still stops 连战 in that busy; 继续 then gives the answer.
	flow.resume()
	flow.ordered(true) # TEST-ONLY: a new wait, as after a blow
	f.scheduler.decisions().flow_alert_percent = 30 # TEST-ONLY: the game's line
	var kee: CharacterResourceState = f.bindings[0].state.vitality
	var whole: int = kee.current
	kee.current = maxi(1, kee.effective / 10) # TEST-ONLY: badly hurt
	_check(flow.update(fight).reason == &"low" and not flow.running, "badly hurt in the busy: 连战 stops (危急), reason %s" % flow.reason)
	flow.resume()
	_check(flow.next_answer(fight) == Stroke.ACTION, "继续: the answer all the same")
	kee.current = whole # TEST-ONLY
	# A busy an enemy left, 「寂识·止念」 to answer it: 连战 stops and cannot be resumed past it.
	var held := Held.new()
	f = held._fixture()
	f.bindings[0].busy.start_busy(1) # TEST-ONLY: thrown off balance
	f.bindings[0].busy.left_by = ActionBusyState.BY_FOE # TEST-ONLY
	flow.update(fight.use(f))
	_check(flow.reason == &"held" and not flow.running, "held, an answer known: 连战 stops (受制)")
	flow.resume()
	_check(flow.reason == &"held" and not flow.running and flow.next_answer(fight).is_empty() and flow.next_move(fight).is_empty(), "the answer is the player's to give or pass up: no 继续 past it")
	f.bindings[0].state.marks.erase(Held.MARK) # TEST-ONLY
	_check(CombatBattleFlow.new().update(fight).reason != &"held", "no answer known: no such stop")


## 挡 can arrive after the very first 守. The second ordinary beat still stands
## before the hand on which 展翼 can be ordered.
func _earned_perform() -> void:
	var spread := Spread.new()
	var f: Fixtures.SchedulerFixture = spread._fixture(Spread._zeros())
	spread._npc_beats[ENEMY] = 2
	spread._advance(f)
	var fight := Fight.new().use(f)
	var flow := CombatBattleFlow.new().update(fight)
	flow.strategy = CombatStance.Value.ATTACK
	flow.resume()
	_check(f.scheduler.choose_attack(flow.next_move(fight), f.bindings), "铁盾 opens under 抢攻")
	flow.ordered(true)
	spread._advance(f)
	var beats: CombatRoundBeats = f.scheduler.round_beats_of(PLAYER)
	_check(beats.remaining == 2 and beats.earned.size() == 1 and not f.scheduler.unaffordable_action_reason(Spread.KEY, f.bindings).is_empty(), "挡 won, 展翼 still grey")
	# TEST-ONLY: the same position without a ready perform still stops as soon as 挡 is won.
	f.bindings[0].state.marks.erase(Spread.MARK)
	_check(CombatBattleFlow.new().update(fight).reason == &"earned", "untaught 展翼 does not postpone the earned stop")
	f.bindings[0].state.marks[Spread.MARK] = 1
	f.scheduler.player_tactics()._cooldowns[Spread.ACTION] = 1
	_check(CombatBattleFlow.new().update(fight).reason == &"earned", "cooling 展翼 does not postpone the earned stop")
	f.scheduler.player_tactics()._cooldowns.erase(Spread.ACTION)
	var move: StringName = flow.next_move(fight)
	_check(flow.running and not move.is_empty() and f.scheduler._player_move_tag(f.bindings[0], move) != CombatMoveTags.HEAVY, "no early stop, even 抢攻 reserves the won beat")
	_check(f.scheduler.choose_attack(move, f.bindings), "one ordinary beat before the earned hand")
	flow.ordered(true)
	spread._advance(f, 0.0)
	_check(flow.next_move(fight).is_empty() and flow.reason == &"earned" and not flow.running, "the automatic orders stop on the actual earned hand")
	_check(beats.remaining == 1 and f.scheduler.unaffordable_action_reason(Spread.KEY, f.bindings).is_empty() and spread._order(f), "展翼 can be ordered at the stop")


func _reminders() -> void:
	var tide := Tide.new()
	var f: Fixtures.SchedulerFixture = tide._fixture(Tide._zeros())
	tide._advance(f)
	var fight := Fight.new().use(f)
	var state: CharacterState = f.bindings[0].state
	var flow := CombatBattleFlow.new().update(fight)
	_check(flow.reminder == Tide.ACTION and not flow.running, "待潮 at the very first choice")
	flow.resume()
	flow.ordered(true)
	flow.update(fight)
	_check(flow.running and flow.reminder.is_empty() and f.scheduler.player_tactics().events().is_empty(), "continue passes it up without spending or stopping twice")
	CombatArtReminder.set_enabled(Tide.PERFORM, false)
	_check(CombatBattleFlow.new().update(fight).reminder.is_empty() and not CombatArtReminder.muted.has(Tide.MOON), "mute only the selected move")
	CombatArtReminder.set_enabled(Tide.PERFORM, true)
	f.scheduler.player_tactics()._cooldowns[Tide.ACTION] = 1
	_check(CombatBattleFlow.new().update(fight).reminder.is_empty(), "no reminder during cooldown")
	f.scheduler.player_tactics()._cooldowns.clear()
	state.recovery.inner_force.current = 9
	_check(CombatBattleFlow.new().update(fight).reminder.is_empty(), "no reminder below the cost")
	state.recovery.inner_force.current = 10
	_check(CombatBattleFlow.new().update(fight).reminder == Tide.ACTION, "exact cost")
	state.marks.erase(Tide.MARK)
	_check(CombatBattleFlow.new().update(fight).reminder.is_empty(), "never reveal an untaught move")
	_check(not CombatArtReminder.supports(&"retract") and not CombatArtReminder.supports(&"silent_sense"), "responses keep their own stops")


func _threat_reminders() -> void:
	var tide := Tide.new()
	var f: Fixtures.SchedulerFixture = tide._fixture(Tide._zeros())
	f.encounter._trigger._requested_mode = CombatEncounterMode.Value.LETHAL # TEST-ONLY
	var registry: CombatTacticalActionRegistry = f.scheduler.player_tactics()._registry
	registry.register_policy(CombatExertTacticalPolicy.new(&"focused_roar"))
	var spell := CombatCastTacticalPolicy.new(&"afterimage")
	registry.register_policy(spell)
	var state: CharacterState = f.bindings[0].state
	state.marks.erase(Tide.MARK)
	state.skills.set_raw_level(&"celestial", 40)
	state.skills.map_skill(&"force", &"celestial")
	state.marks["学了束啸"] = 1
	tide._advance(f)
	var fight := Fight.new().use(f)
	_check(CombatBattleFlow.new().update(fight).reminder.is_empty(), "a quiet opening does not invite a roar")
	f.scheduler._pending_labels[ENEMY] = "虎啸"
	var flow := CombatBattleFlow.new().update(fight)
	_check(flow.reason == &"special" and flow.reminder == &"exert.focused_roar", "the warning names the response without losing the threat")
	state.recovery.inner_force.current = 59
	_check(CombatBattleFlow.new().update(fight).reminder.is_empty(), "a roar needs the full cost even if blocked")
	state.skills.set_raw_level(&"magic-array", 45)
	state.skills.map_skill(&"spells", &"magic-array")
	state.marks["学了留形"] = 1
	state.recovery.mana = CharacterInternalResourceState.new(200, 100)
	state.spirit = CharacterResourceState.new(100, 100, 100)
	_check(CombatBattleFlow.new().update(fight).reminder.is_empty(), "the shadow takes no announced special: no image suggested")
	# TEST-ONLY: the target's next move a heavy the player knows.
	Beats._learn(f.bindings[1], Beats.SPRING)
	var plan := CombatNpcBeatPlan.new(ENEMY)
	plan.append(CombatNpcBeatPlan.Entry.new(Beats.SPRING_HEAVY, CombatMoveTags.HEAVY, 2))
	f.scheduler._plans[ENEMY] = plan
	f.encounter.set_current_target(ENEMY, PLAYER)
	for _index: int in f.scheduler.decisions().recognise_after:
		MoveRecognition.note(state, Beats.SPRING_HEAVY)
	_check(CombatBattleFlow.new().update(fight).reminder.is_empty(), "the special comes before the heavy: still none")
	f.scheduler._pending_labels.clear()
	_check(CombatBattleFlow.new().update(fight).reminder == &"cast.afterimage", "a recognised heavy, an affordable image")
	f.encounter._targets[f.encounter._target_index(ENEMY)] = CombatTargetAssignment.new(ENEMY, THIRD) # TEST-ONLY: a companion
	_check(CombatBattleFlow.new().update(fight).reminder.is_empty(), "the heavy is for another: the shadow would wait in vain")
	f.encounter.set_current_target(ENEMY, PLAYER)
	spell._no_magic = func(_id: StringName) -> bool: return true
	_check(CombatBattleFlow.new().update(fight).reminder.is_empty(), "no spell suggestion in a no-magic room")


## 师娘线修补二 乙 (DECISIONS「师娘线修补二 · 乙」): for a 蓄 school (鬼笠刀法) 连战 holds the blade in
## a round no held hand came to — once, never a perform — and stops (蓄满) the round one comes; that
## round it holds nothing and picks moves only on 继续. 蓄势 off, or another school, it never holds.
func _holds() -> void:
	var tide := Tide.new()
	var f: Fixtures.SchedulerFixture = tide._fixture(Tide._zeros())
	tide._advance(f)
	var fight := Fight.new().use(f)
	var flow := CombatBattleFlow.new().update(fight)
	_check(flow.holds and flow.reason == &"opening" and not flow.next_hold(fight), "蓄势 is on from the start; before 开战 nothing is held for the player")
	flow.resume()
	var force: int = f.bindings[0].state.recovery.inner_force.current
	_check(flow.next_hold(fight) and f.scheduler.player_tactics().events().is_empty(), "开战, no held hand: 连战 holds (no perform is ordered)")
	_check(f.scheduler.hold_blade(f.bindings), "the fight takes 按刀")
	flow.ordered(true)
	tide._advance(f, 1.0)
	_check(flow.update(fight).running and flow.waiting and f.scheduler.hold_reason(f.bindings) == "已按刀" and not flow.next_hold(fight), "held: not a second time this round")
	var move: StringName = flow.next_move(fight)
	_check(not move.is_empty() and f.scheduler.choose_attack(move, f.bindings), "the round's other beat is a move")
	flow.ordered(true)
	tide._advance(f, 1.0)
	var steps: int = 0
	while f.scheduler.round_running() and steps < 6:
		tide._advance(f, 1.0)
		steps += 1
	_check(not f.scheduler.round_running() and f.bindings[0].state.recovery.inner_force.current == force, "the round is over; it cost no inner force")
	_check(flow.update(fight).reason == &"full" and not flow.running and flow.waiting, "the held hand is due: 连战 stops (蓄满), reason %s" % flow.reason)
	_check(not flow.next_hold(fight) and flow.next_move(fight).is_empty() and f.scheduler.player_choice().is_empty(), "stopped: nothing is ordered for the player")
	_check(fight.read().beats_now(PLAYER).earned.size() == 1 and fight.read().beats_now(PLAYER).remaining == 3 and not fight.read().unaffordable_moves().has(tide._quick(f)), "what it stopped for is there to play: three beats, a move affordable")
	flow.resume()
	_check(flow.running and not flow.next_hold(fight), "继续: no hold in the round the hand came to")
	for beat: int in 2:
		move = flow.next_move(fight)
		_check(not move.is_empty() and f.scheduler.choose_attack(move, f.bindings), "继续: beat %d of that round is a move" % (beat + 1))
		flow.ordered(true)
		tide._advance(f, 1.0)
		if beat == 0:
			_check(fight.read().beats_now(PLAYER).spent == [CombatMoveTags.HEAVY] and not flow.next_hold(fight), "继续 on 蓄满 leads with a heavy blow")
	steps = 0
	while f.scheduler.round_running() and steps < 6:
		tide._advance(f, 1.0)
		steps += 1
	_check(not flow.update(fight).running and flow.reason == &"art" and flow.reminder == Tide.ACTION, "ask before 连战 holds the blade in a new round")
	flow.resume()
	_check(flow.next_hold(fight), "continue holds again, without spending force")
	# 蓄势 off: as before, a move.
	flow.holds = false
	_check(not flow.next_hold(fight) and not flow.next_move(fight).is_empty(), "蓄势 off: no hold, a move")
	flow.holds = true
	flow.strategy = CombatStance.Value.ATTACK
	_check(not flow.holds and not flow.next_hold(fight), "抢攻 starts without 按刀")
	flow.holds = true
	_check(flow.next_hold(fight), "抢攻 may opt in")
	flow.strategy = CombatStance.Value.GUARD
	flow.holds = false
	flow.strategy = CombatStance.Value.ATTACK
	_check(flow.holds, "the two preferences keep independent choices")
	# 应变 only reacts to what the player could read.
	var reading: Fixtures.SchedulerFixture = tide._fixture(Tide._zeros())
	Beats._learn(reading.bindings[1], Beats.SPRING)
	var planned := CombatNpcBeatPlan.new(ENEMY)
	planned.append(CombatNpcBeatPlan.Entry.new(Beats.SPRING_HEAVY, CombatMoveTags.HEAVY, 2))
	reading.scheduler._plans[ENEMY] = planned # TEST-ONLY
	reading.encounter.set_current_target(ENEMY, PLAYER)
	var adapt := CombatBattleFlow.new().update(fight.use(reading))
	adapt.strategy = CombatStance.Value.EVADE
	adapt.resume()
	_check(adapt.next_hold(fight), "应变 does not see a hidden heavy")
	for _index: int in reading.scheduler.decisions().recognise_after:
		MoveRecognition.note(reading.bindings[0].state, Beats.SPRING_HEAVY)
	_check(not adapt.next_hold(fight) and not adapt.next_move(fight).is_empty(), "应变 counters the recognised move instead of holding")
	# Resuming after a manual quick move must never turn the last beat into an automatic hold.
	var quick: Fixtures.SchedulerFixture = tide._fixture(Tide._zeros())
	tide._advance(quick)
	var resumed := CombatBattleFlow.new().update(fight.use(quick))
	_check(quick.scheduler.choose_attack(tide._quick(quick), quick.bindings), "manual quick move")
	resumed.ordered()
	tide._advance(quick)
	resumed.update(fight)
	resumed.resume()
	_check(fight.read().beats_now(PLAYER).remaining == 1 and not resumed.next_hold(fight) and not resumed.next_move(fight).is_empty(), "继续 after a move spends the last beat on a move")
	# A hold taken by hand stops it for 蓄满 too (the stop is the school's, not the switch's).
	var g: Fixtures.SchedulerFixture = tide._fixture(Tide._zeros())
	tide._advance(g)
	var by_hand := CombatBattleFlow.new().update(fight.use(g))
	by_hand.holds = false
	_check(g.scheduler.hold_blade(g.bindings), "按刀 by hand")
	by_hand.ordered()
	tide._advance(g, 1.0)
	g.scheduler.choose_attack(tide._quick(g), g.bindings)
	by_hand.ordered()
	tide._advance(g, 1.0)
	steps = 0
	while g.scheduler.round_running() and steps < 6:
		tide._advance(g, 1.0)
		steps += 1
	by_hand.resume()
	_check(by_hand.update(fight).reason == &"full" and not by_hand.running, "蓄势 off, held by hand: the held hand still stops 连战 (蓄满)")
	# Busy: no hold is offered (the beat pays the busy).
	var h: Fixtures.SchedulerFixture = tide._fixture(Tide._zeros())
	tide._advance(h)
	var busy := CombatBattleFlow.new().update(fight.use(h))
	busy.resume()
	h.bindings[0].busy.start_busy(1) # TEST-ONLY
	_check(not busy.next_hold(fight) and not h.scheduler.hold_blade(h.bindings), "busy (the beat pays the busy): 连战 does not try 按刀, and the fight would not take it")
	# Another school never holds.
	var other: Fixtures.SchedulerFixture = _beats._fixture(Beats._modern())
	Beats._learn(other.bindings[0], Beats.SPRING)
	var spring := CombatBattleFlow.new().update(fight.use(other))
	spring.resume()
	_check(spring.holds and not spring.next_hold(fight) and not spring.next_move(fight).is_empty(), "春风快意刀: nothing to hold, a move")


func _strategies() -> void:
	var tactic := CombatFlowTactic.new()
	var moves: Array[CombatActionDefinition] = GameContent.catalog().skill(Beats.LIUH).action_set().actions()
	_check(tactic.pick(moves) == Beats.GUARD_FIST, "稳守 opens with a guard")
	tactic.strategy = CombatStance.Value.ATTACK
	_check(tactic.pick(moves) == Beats.HEAVY_FIST, "抢攻 prefers the heavy")
	tactic.strategy = CombatStance.Value.EVADE
	tactic.opponent_tag = CombatMoveTags.QUICK
	_check(tactic.pick(moves) == Beats.FEINT_FIST, "应变 counters a known quick")
	var thrown: Array[CombatActionDefinition] = [CombatActionDefinition.new(&"throw", 0, 0, &"", &"", "", "", CombatPostActionIds.THROW_WEAPON)]
	_check(tactic.pick(thrown).is_empty(), "do not consume the player's throwing weapons")


func _check(ok: bool, label: String) -> void:
	_assertions += 1
	if not ok:
		_failures.append(label)
