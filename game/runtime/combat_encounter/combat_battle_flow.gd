class_name CombatBattleFlow
extends RefCounted

## 关键时停 leaves the scheduler in its normal player-turn mode. One call to
## next_move offers at most one ordinary order, submitted through choose_attack by
## the controller. An unanswered question can never advance the fight by itself.
## 师娘线修补二 甲 (DECISIONS「师娘线修补二 · 甲」): the one order besides a move it gives is the
## answer to the busy a perform of the player's own left (next_answer(): 「回锋」 after 「玄羽乱舞」
## — nothing else can be done there, and passing it up only loses): the stop there (&"school")
## can be resumed, and 连战 gives it. A busy an enemy left that 「寂识·止念」 could answer stops it
## (&"held": once a fight, the player's to spend or to pass up with 收势).
## 师娘线修补二 乙 (DECISIONS「师娘线修补二 · 乙」): for one whose school wins its beat by holding
## (蓄: 鬼笠刀法's 按刀) it gives that hold too (next_hold()) — the school's basic act, not a perform:
## it costs no inner force, as the 守 it leads with for a 挡 school — in a round no held hand came
## to. It stops for the earned beat (&"full"); on 继续 it favors a heavy opening if 蓄势 is on.
## It never orders 「待潮」. The hold preference belongs to the selected strategy.
var available: bool = false
var manual: bool = false
var strategy: int = CombatStance.Value.GUARD
## 蓄势 is remembered per preference across encounters. 抢攻 starts with it off.
var _hold_choices: Dictionary[int, bool] = {}
var holds: bool:
	get:
		return _hold_choices.get(strategy, strategy != CombatStance.Value.ATTACK)
	set(value):
		_hold_choices[strategy] = value
var started: bool = false
var running: bool = false
var waiting: bool = false
var takeover: bool = false
var reason: StringName
var actor_id: StringName
var victim_id: StringName

var _fight: CombatEncounter
var _checked: bool = false
var _before_draw: bool = false
var _target: StringName
var _low: int = 0
var _earned_round: int = -1
var _reminded_round: int = -1
var reminder: StringName
var _seen: Dictionary[StringName, CombatNpcBeatPlan.Entry] = {}
var _announced: Dictionary[StringName, String] = {}
var _open: Array[StringName] = []
## 师娘线修补二 甲: next_answer() gave the answer to the busy the player is in once already.
var _tried: bool = false


## The modes and strategy follow the player across encounters, the orders never do.
func clear() -> void:
	available = false
	_fight = null
	started = false
	waiting = false
	_checked = false
	_before_draw = false
	_target = &""
	_low = 0
	_earned_round = -1
	_reminded_round = -1
	reminder = &""
	_seen.clear()
	_announced.clear()
	_open.clear()
	_tried = false
	_stop(&"")


func _stop(why: StringName, actor: StringName = &"") -> void:
	reminder = &""
	reason = why
	actor_id = actor
	victim_id = &""
	running = false
	takeover = false


func set_manual(on: bool) -> void:
	manual = on
	if manual:
		request_takeover()


func request_takeover() -> void:
	if running:
		if waiting:
			_stop(&"takeover")
		else:
			takeover = true


func resume() -> void:
	if not available or manual or reason in [&"held", &"blocked"]:
		return
	_stop(&"")
	started = true
	running = true
	# 继续 in a busy whose answer the fight refused tries it once more (and says why again).
	_tried = false


## Only after an accepted order. Tapping a move by hand gives one order, even in
## 关键时停. The player can choose to continue from the next hand.
func ordered(automatic: bool = false) -> void:
	if not available:
		return
	started = true
	waiting = false
	_checked = false
	reminder = &""
	if not automatic:
		_stop(&"")


## Reads the same legal wait as the battle panel. A lesson (including the guide
## who asks the player to wait) and the independent full-auto switch bypass this.
func update(coordinator: CombatEncounterCoordinator, read: CombatEncounterRead = null) -> CombatBattleFlow:
	var fight: CombatEncounter = coordinator.active_encounter()
	var scheduler: CombatEncounterScheduler = coordinator.active_scheduler()
	if read == null:
		read = coordinator.read()
	if (fight == null or fight.phase != CombatEncounterLifecycle.Value.ACTIVE or fight.mode == CombatEncounterMode.Value.LESSON
		or scheduler == null or scheduler.beat_rules().round_beats <= 1 or not scheduler.can_direct_player(read.bindings())):
		if _fight != null:
			clear()
		return self
	if fight != _fight:
		clear()
		_fight = fight
		available = true
	waiting = coordinator.waiting_for_player(read)
	if not waiting:
		_checked = false
	# A first projection can precede the scheduler's opening draws by one frame.
	elif not _checked or (_before_draw and scheduler.beat_plan(_target) != null):
		_checked = true
		_inspect(scheduler, read)
		_before_draw = not started and scheduler.beat_plan(_target) == null
	return self


## The three resources used in char.c's wimpy check. Each crossing is new, even
## when one of the other two is already below the line.
static func _low_resources(state: CharacterState, percent: int) -> int:
	if percent <= 0:
		return 0
	var mask: int = 0
	for value: CharacterResourceState in [state.essence, state.vitality, state.spirit]:
		mask <<= 1
		if value.maximum > 0 and value.current * 100 <= value.maximum * percent:
			mask |= 1
	return mask


## A move that the player sees as ？ or 守势 cannot signal a heavy or guide a counter.
static func _known_tag(scheduler: CombatEncounterScheduler, read: CombatEncounterRead, id: StringName) -> StringName:
	if id.is_empty() or scheduler.next_move_guards(id):
		return &""
	var move: CombatActionDefinition = read.next_move(id)
	var player: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(read.bindings(), scheduler.player_id())
	if move == null or not MoveRecognition.recognised(player.state, move, scheduler.decisions(), GameContent.catalog()):
		return &""
	return move.tag


## 展翼 and other learned, ready performs with on_earned_hand are grey until
## only the won beats remain. Leave those beats for their owner, even under 抢攻.
static func _has_earned_perform(scheduler: CombatEncounterScheduler, state: CharacterState) -> bool:
	for id: StringName in PerformService.offered(state, GameContent.catalog()):
		var perform: PerformFunction = SpecialFunctions.perform(id)
		if perform == null or not perform.on_earned_hand:
			continue
		if scheduler.player_tactics().cooldown_left(CombatPerformTacticalPolicy.action_id_for(id)) == 0:
			return true
	return false


## A single stop covers all simultaneous dangers (of two alike it names the one aimed at). Remember the announced special
## and the actual public plan entry, so a fighter whose next move is still waiting
## cannot freeze the next hand again. Never retarget the player's blow here.
func _inspect(scheduler: CombatEncounterScheduler, read: CombatEncounterRead) -> void:
	var me: StringName = scheduler.player_id()
	var old: StringName = _target
	_target = scheduler.player_blow_target(read.bindings())
	var changed: bool = not old.is_empty() and old != _target and not scheduler.can_target(me, old, read.bindings())
	var player: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(read.bindings(), me)
	var low: int = _low_resources(player.state, scheduler.decisions().flow_alert_percent)
	var danger: bool = (low & ~_low) != 0
	_low = low
	var beats: CombatRoundBeats = read.beats_now(me)
	var earned: bool = not beats.earned.is_empty() and _earned_round != scheduler.rounds_completed()
	if earned and beats.remaining > beats.earned.size() and _has_earned_perform(scheduler, player.state):
		earned = false
	if earned:
		_earned_round = scheduler.rounds_completed()
	var special: StringName
	var heavy: StringName
	var exposed: StringName
	for fighter: CombatSliceCharacterBinding in read.bindings():
		var id: StringName = fighter.character_id
		if id == me or not scheduler.can_target(me, id, read.bindings()):
			continue
		if scheduler.exposed(id):
			if id not in _open:
				_open.append(id)
				if exposed.is_empty() or id == _target:
					exposed = id
		else:
			_open.erase(id)
		var charge: String = scheduler.pending_special_label(id)
		if not charge.is_empty() and charge != _announced.get(id, "") and (special.is_empty() or id == _target):
			special = id
		_announced[id] = charge
		var plan: CombatNpcBeatPlan = scheduler.beat_plan(id)
		var entry: CombatNpcBeatPlan.Entry = null if plan == null else plan.first()
		if entry == null or fighter.busy.is_busy() or entry == _seen.get(id):
			continue
		if not scheduler.planned_perform_label(id).is_empty():
			if special.is_empty() or id == _target:
				special = id
		elif _known_tag(scheduler, read, id) == CombatMoveTags.HEAVY:
			if heavy.is_empty() or id == _target:
				heavy = id
		else:
			continue
		_seen[id] = entry

	var opening: StringName = scheduler.busy_opening(read.bindings())
	if opening.is_empty():
		_tried = false
	if scheduler.held_opening(read.bindings()):
		_stop(&"held")
	elif not opening.is_empty():
		var move: PerformFunction = SpecialFunctions.perform(CombatPerformTacticalPolicy.function_for(opening))
		# A missed heavy leaves the next choice to the player. 继续 accepts it once.
		if move != null and move.answers_heavy_miss:
			_stop(&"school")
			return
		# The answer to the player's own perform: 连战 gives it (next_answer()); stopped, it waits as
		# ever. Danger still stops it (继续 then gives the answer).
		if not running or takeover:
			_stop(&"school")
		elif danger:
			_stop(&"low")
	elif not special.is_empty():
		# A telegraph names the caster, not a victim. An NPC may target itself,
		# everyone, or draw an enemy only when the special actually runs.
		_stop(&"special", special)
	elif not heavy.is_empty():
		_stop(&"heavy", heavy)
		victim_id = _fight.current_target_for(heavy)
	elif danger:
		_stop(&"low")
	elif earned:
		# 师娘线修补二 乙: a 蓄 school's won beat is the hand its hold brought — 蓄满.
		var own: CombatSchoolSkeleton = read.skeleton(me)
		_stop(&"full" if own != null and own.holds() else &"earned")
	elif changed:
		_stop(&"target")
	elif not exposed.is_empty():
		_stop(&"exposed", exposed)
	elif takeover:
		_stop(&"takeover")
	elif not running and reason.is_empty():
		_stop(&"choose" if started else &"opening")

	# An existing stop (especially a danger) carries the name on the same line.
	# Only the start of a round, never the hand after a free order or a takeover.
	if manual or not opening.is_empty() or not beats.spent.is_empty() or (not _before_draw and _reminded_round == scheduler.rounds_completed()):
		return
	var announced: bool = not _target.is_empty() and not scheduler.pending_special_label(_target).is_empty()
	var blow: bool = _known_tag(scheduler, read, _target) == CombatMoveTags.HEAVY
	# The shadow takes an ordinary heavy aimed at its caster, never an announced special.
	var for_shadow: bool = blow and not announced and _fight.current_target_for(_target) in [&"", me]
	var ready: StringName = CombatArtReminder.available(scheduler, read, player, _target, announced or blow, for_shadow)
	if not ready.is_empty():
		_reminded_round = scheduler.rounds_completed()
		if running or reason in [&"", &"choose"]:
			_stop(&"art")
		reminder = ready


## 师娘线修补二 甲: the order 连战 gives in the busy a perform of the player's own left (its action
## id: 「回锋」 / 「藏锋」 after 「玄羽乱舞」), &"" when it is not running, not waiting, or the player is
## in no such busy. refused() when the fight would not take it.
func next_answer(coordinator: CombatEncounterCoordinator) -> StringName:
	var read: CombatEncounterRead = coordinator.read()
	update(coordinator, read)
	if not running or not waiting:
		return &""
	var scheduler: CombatEncounterScheduler = coordinator.active_scheduler()
	var answer: StringName = &"" if scheduler.held_opening(read.bindings()) else scheduler.busy_opening(read.bindings())
	if answer.is_empty():
		return &""
	# Given once already and the busy still open: the fight refused it (no inner force) — the player's to settle.
	if _tried:
		_stop(&"school")
		return &""
	_tried = true
	return answer


## The answer next_answer() gave was refused (no inner force for it): the player's to settle.
func refused() -> void:
	_stop(&"school")


## 师娘线修补二 乙: whether 连战 holds the blade (按刀) on the player's next beat — running and
## waiting, `holds` on, the player's school one that holds, the hold possible now (hold_reason():
## not busy, a beat to pay it, not held already this round) and no held hand come to this round
## (that round is for striking: it stopped there, &"full"). The controller gives it with
## coordinator.hold_blade().
func next_hold(coordinator: CombatEncounterCoordinator) -> bool:
	var read: CombatEncounterRead = coordinator.read()
	update(coordinator, read)
	if not holds or not running or not waiting:
		return false
	var scheduler: CombatEncounterScheduler = coordinator.active_scheduler()
	if not scheduler.busy_opening(read.bindings()).is_empty():
		return false
	if not read.hold_offered() or not read.hold_reason().is_empty():
		return false
	var beats: CombatRoundBeats = read.beats_now(scheduler.player_id())
	if not beats.spent.is_empty() or not beats.earned.is_empty():
		return false
	if strategy == CombatStance.Value.EVADE:
		# Keep a known counter, an opening or a chance to interrupt. Never inspect hidden orders.
		var target: StringName = scheduler.player_blow_target(read.bindings())
		if target.is_empty() or scheduler.exposed(target) or not scheduler.pending_special_label(target).is_empty():
			return false
		return _known_tag(scheduler, read, target).is_empty()
	return true


## Revalidate the decision just before the order, including a target changed since
## the last stop. Keep every other special action, throwing weapons and 收势 in player hands.
func next_move(coordinator: CombatEncounterCoordinator) -> StringName:
	var read: CombatEncounterRead = coordinator.read()
	update(coordinator, read)
	if not running or not waiting:
		return &""
	var scheduler: CombatEncounterScheduler = coordinator.active_scheduler()
	if not scheduler.busy_opening(read.bindings()).is_empty():
		return &""
	var me: StringName = scheduler.player_id()
	_target = scheduler.player_blow_target(read.bindings())
	var tactic := CombatFlowTactic.new()
	tactic.strategy = strategy
	var own: CombatSchoolSkeleton = read.skeleton(me)
	if own != null:
		tactic.earn = own.earn
		tactic.close = scheduler.skeleton_close(me)
		tactic.last_move = read.chain_last_move(me)
	var beats: CombatRoundBeats = read.beats_now(me)
	tactic.turn = scheduler.rounds_completed() + beats.beats_taken()
	tactic.held_opening = holds and own != null and own.holds() and not beats.earned.is_empty() and beats.spent.is_empty() and _earned_round == scheduler.rounds_completed()
	tactic.guarded = CombatMoveTags.GUARD in beats.spent
	if scheduler.can_target(me, _target, read.bindings()):
		tactic.opponent_tag = _known_tag(scheduler, read, _target)
		tactic.charging = not scheduler.pending_special_label(_target).is_empty()
		tactic.exposed = scheduler.exposed(_target)
	var locked: Dictionary[StringName, String] = read.locked_moves()
	var costly: Dictionary[StringName, String] = read.unaffordable_moves()
	# Before the earned stop a two-beat move must not swallow the last, earned beat.
	var reserve: int = beats.earned.size() if _earned_round != scheduler.rounds_completed() else 0
	var moves: Array[CombatActionDefinition] = []
	for move: CombatActionDefinition in read.player_moves():
		if reserve > 0 and read.move_cost(move) > beats.remaining - reserve:
			continue
		if not locked.has(move.action_id) and not costly.has(move.action_id):
			moves.append(move)
	var choice: StringName = tactic.pick(moves)
	if choice.is_empty():
		if reserve > 0:
			_earned_round = scheduler.rounds_completed()
			_stop(&"full" if own != null and own.holds() else &"earned")
		else:
			_stop(&"blocked")
	return choice
