class_name BattlePresentationProjection
extends RefCounted

var _encounter_id: StringName
var _mode: int
var _player_id: StringName
var _current_target_id: StringName
var _participants: Array[BattleParticipantProjection]
var _actions: Array[CombatTacticalActionInfo]
var _queued: CombatQueuedAction
var _queue_status: int
var _completion_outcome: int
var completion_outcome: int:
	get: return _completion_outcome
var encounter_id: StringName:
	get: return _encounter_id
var active: bool:
	get: return not _encounter_id.is_empty()
var mode: int:
	get: return _mode
var player_id: StringName:
	get: return _player_id
var current_target_id: StringName:
	get: return _current_target_id
## Show the ordinary blow's destination even before the encounter has assigned it.
## A tactical order still uses current_target_id alone.
var opening_target_id: StringName = &""
var focused_target_id: StringName:
	get: return opening_target_id if _current_target_id.is_empty() else _current_target_id
var queue_status: int:
	get: return _queue_status
var _enforce_limit: int
## enforce.c's highest factor for the player, -1 without an enabled force.
var enforce_limit: int:
	get: return _enforce_limit
## 战斗决策层 1B (DECISIONS「战斗决策」): the moves the player may choose, the one chosen for
## this round, whether the clock waits for the player now, whether the 自动 switch is
## offered (pacing player_turns) and on (manual), the stances offered and the one held.
var moves: Array[CombatActionDefinition] = []
var chosen_action_id: StringName = &""
var waiting: bool = false
var turns_offered: bool = false
var manual: bool = false
var stances_offered: bool = false
var stance: int = CombatStance.Value.ATTACK
## 战斗拍数 A (DECISIONS「战斗拍数」): the player's moves their school locks now, by ID, with why
## (够不着); the beats of a round (null: the fight has none / ES2's one beat).
var locked_moves: Dictionary[StringName, String] = {}
var beat_rules: CombatBeatRules = null
## 战斗拍数 B: the player's beats now (the round running: what is left, spent, won, given up;
## else the round to come), the round that last ran (null before the first), whether a round
## runs now, the moves costing more than is left (手不够), each move's and each order's cost
## in beats (an order of 0: none), the beats an order takes in all, its busy counted
## (CombatEncounterCoordinator.action_beats()), and the tag of the current target's next move
## as the player reads it (&"" unknown; the strip's 他起手 and the ring's mark).
var player_beats: CombatRoundBeats = null
var last_round_beats: CombatRoundBeats = null
var round_running: bool = false
var round_number: int = 1
var beat_order: Array[StringName] = []
var unaffordable_moves: Dictionary[StringName, String] = {}
var move_costs: Dictionary[StringName, int] = {}
var action_costs: Dictionary[StringName, int] = {}
var action_beats: Dictionary[StringName, int] = {}
var opponent_tag: StringName = &""
## How the player's school wins a beat (CombatSchoolSkeleton EARN_*, &"" none), for the
## dashed beat on the player's plate (DECISIONS「战斗界面 · 图画」).
var player_earn: StringName = &""
## 师娘彩蛋第二批 Z1: the move of the player's last beat this round (&"" before the first),
## for the strip's 连 word on a pointed move.
var player_chain_last: StringName = &""
## 师娘彩蛋 番坊 G1 (DECISIONS「鬼笠馆的打法：蓄」): whether the panel offers 按刀 (the player's
## school is 蓄), why it cannot be pressed now ("" when it can), and what it costs in beats.
var hold_offered: bool = false
var hold_reason: String = ""
var hold_cost: int = 1


## Whether the beats change anything from ES2's one beat a round (the panel's chips, 收势
## and costs show only then).
func beats_shown() -> bool:
	return beat_rules != null and not beat_rules.is_classic() and beat_rules.round_beats > 1


func _init(
	p_encounter_id: StringName = &"", p_mode: int = -1,
	p_player_id: StringName = &"", p_current_target_id: StringName = &"",
	p_participants: Array[BattleParticipantProjection] = [],
	p_actions: Array[CombatTacticalActionInfo] = [],
	p_queued: CombatQueuedAction = null,
	p_queue_status: int = CombatQueuedAction.Status.EMPTY,
	p_completion_outcome: int = -1,
	p_enforce_limit: int = -1,
) -> void:
	_encounter_id = p_encounter_id
	_mode = p_mode
	_player_id = p_player_id
	_current_target_id = p_current_target_id
	_participants = p_participants.duplicate()
	_actions = p_actions.duplicate()
	_queued = null if p_queued == null else p_queued.duplicate_snapshot()
	_queue_status = p_queue_status
	_completion_outcome = p_completion_outcome
	_enforce_limit = p_enforce_limit


func participants() -> Array[BattleParticipantProjection]:
	return _participants.duplicate()


## With no explicit target, a perform can choose a different foe from an ordinary blow.
func previews_one_of_many() -> bool:
	if opening_target_id.is_empty() or not current_target_id.is_empty():
		return false
	for value: BattleParticipantProjection in _participants:
		if value.hostile_to_player and value.participant_id != opening_target_id and value.available:
			return true
	return false


## The controller keeps this encounter's order across snapshots, so a reinforcement
## gets a fresh number and a departure never renumbers the survivors.
func number_namesakes(groups: Dictionary[String, Array]) -> void:
	for value: BattleParticipantProjection in _participants:
		var title: String = tr(value.display_name)
		if not groups.has(title):
			groups[title] = []
		if not groups[title].has(value.participant_id):
			groups[title].append(value.participant_id)
	for value: BattleParticipantProjection in _participants:
		var group: Array = groups[tr(value.display_name)]
		value.roster_number = group.find(value.participant_id) + 1 if group.size() > 1 else 0


func fighter_name(id: StringName) -> String:
	var value: BattleParticipantProjection = participant(id)
	return tr("无") if value == null else value.fighter_name()


func actions() -> Array[CombatTacticalActionInfo]:
	return _actions.duplicate()


func queued_action() -> CombatQueuedAction:
	return null if _queued == null else _queued.duplicate_snapshot()


func participant(id: StringName) -> BattleParticipantProjection:
	for value: BattleParticipantProjection in _participants:
		if value.participant_id == id:
			return value
	return null


func display_name(id: StringName) -> String:
	if id.is_empty():
		return tr("无")
	var value: BattleParticipantProjection = participant(id)
	return String(id) if value == null else value.display_name


func gender(id: StringName) -> StringName:
	var value: BattleParticipantProjection = participant(id)
	return &"" if value == null else value.gender


## The player's move `id` (null: no such move now).
func move(id: StringName) -> CombatActionDefinition:
	for one: CombatActionDefinition in moves:
		if one.action_id == id:
			return one
	return null


## The beats the order `id` takes from the player in all: its price and the busy it leaves
## them in (DECISIONS「运功和法术占几拍」); an order of no price takes none.
func beats_of(id: StringName) -> int:
	var cost: int = action_costs.get(id, 0)
	return maxi(cost, action_beats.get(id, 0)) if cost > 0 else 0
