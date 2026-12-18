class_name CombatTacticalRuntime
extends RefCounted

const Code := CombatTacticalResult.Code
const Kind := CombatTacticalEvent.Kind
const Target := CombatTacticalRequest.TargetRule

var _encounter: CombatEncounter
var _player_id: StringName
var _registry: CombatTacticalActionRegistry
var _order: CombatProgressionOrder
var _next_request_sequence: int = 1
## Correlation tombstones, NOT pending actions. Includes rejected/replaced/executed IDs.
var _seen_request_ids: Array[StringName] = []
var _events: Array[CombatTacticalEvent] = []
## 战斗决策层 1B (pacing perform_cooldown_rounds): rounds each perform waits before the
## same one again, by action ID; 0 rounds: no cooldown (ES2).
var _cooldown_rounds: int = 0
var _cooldowns: Dictionary[StringName, int] = {}
## The scheduler's round modifiers, handed to the policies' contexts (Codex on #207).
var modifiers: CombatRoundModifiers


func _init(
	p_encounter: CombatEncounter,
	p_player_id: StringName,
	p_registry: CombatTacticalActionRegistry,
	p_order: CombatProgressionOrder,
) -> void:
	_encounter = p_encounter
	_player_id = p_player_id
	_registry = p_registry
	_order = p_order


func events() -> Array[CombatTacticalEvent]:
	var result: Array[CombatTacticalEvent] = []
	for event: CombatTacticalEvent in _events:
		result.append(event.duplicate_snapshot())
	return result


## Incremental defensive read: walks only the new suffix, never clones old history.
func events_after(progression_order: int) -> Array[CombatTacticalEvent]:
	var result: Array[CombatTacticalEvent] = []
	for index: int in range(_events.size() - 1, -1, -1):
		var event: CombatTacticalEvent = _events[index]
		if event.progression_order <= progression_order:
			break
		result.append(event.duplicate_snapshot())
	result.reverse()
	return result


func set_cooldown_rounds(rounds: int) -> void:
	_cooldown_rounds = maxi(0, rounds)


## 师娘线修补二 甲: whether `actor_id` can give the order `action_id` in this fight at all — it is
## registered, its policy takes the fight's mode, and nothing bars it where they stand.
func can_order(action_id: StringName, actor_id: StringName) -> bool:
	var policy: CombatTacticalActionPolicy = _registry.find(action_id)
	return policy != null and policy.supports_mode(_encounter.mode) and policy.barred_for(actor_id).is_empty()


## What bars `action_id` where `actor_id` stands (CombatTacticalActionPolicy.barred_for()), "" nothing.
func bar_reason(action_id: StringName, actor_id: StringName) -> String:
	var policy: CombatTacticalActionPolicy = _registry.find(action_id)
	return "" if policy == null else policy.barred_for(actor_id)


## Rounds left before `action_id` may run again (0: now).
func cooldown_left(action_id: StringName) -> int:
	return _cooldowns.get(action_id, 0)


## A round passed: every cooldown counts down.
func note_round() -> void:
	for action_id: StringName in _cooldowns.keys():
		if _cooldowns[action_id] <= 1:
			_cooldowns.erase(action_id)
		else:
			_cooldowns[action_id] -= 1


func queue_status() -> int:
	var action: CombatQueuedAction = _encounter.queued_player_action()
	if action == null:
		return CombatQueuedAction.Status.EMPTY
	var policy: CombatTacticalActionPolicy = _registry.find(action.request.action_id)
	var actor: CombatParticipant = _encounter.participant_for(action.request.actor_id)
	if policy != null and actor != null and policy.blocks_when_busy and actor.binding.busy.is_busy():
		return CombatQueuedAction.Status.WAITING_FOR_BUSY
	return CombatQueuedAction.Status.READY


func submit(
	request: CombatTacticalRequest,
	application_active: bool,
	gate_owner: StringName,
	bindings: Array[CombatSliceCharacterBinding],
) -> CombatTacticalResult:
	if request == null or not request.is_valid():
		return CombatTacticalResult.new(Code.INVALID_REQUEST)
	if _seen_request_ids.has(request.request_id):
		return CombatTacticalResult.new(Code.DUPLICATE_REQUEST)
	if _next_request_sequence == 9223372036854775807:
		return CombatTacticalResult.new(Code.SEQUENCE_EXHAUSTED)
	var sequence: int = _next_request_sequence
	_next_request_sequence += 1
	_seen_request_ids.append(request.request_id)
	var action := CombatQueuedAction.new(request, sequence, request.target_id)
	_emit(Kind.REQUESTED, action)
	var code: int = _base_validation(action, application_active, gate_owner, bindings)
	var policy: CombatTacticalActionPolicy = _registry.find(request.action_id)
	if code == Code.ACCEPTED and cooldown_left(request.action_id) > 0:
		code = Code.COOLING_DOWN
	if code == Code.ACCEPTED:
		var target_id: StringName = request.target_id
		match policy.target_rule:
			Target.NONE:
				if not target_id.is_empty():
					code = Code.TARGET_INVALID
			Target.SELF:
				if not target_id.is_empty() and target_id != request.actor_id:
					code = Code.TARGET_INVALID
				target_id = request.actor_id
			Target.CURRENT_HOSTILE:
				var current: StringName = _encounter.current_target_for(request.actor_id)
				if not target_id.is_empty() and target_id != current:
					code = Code.TARGET_INVALID
				target_id = current
		action = CombatQueuedAction.new(request, sequence, target_id)
	if code == Code.ACCEPTED:
		code = _target_validation(action, policy, bindings)
	if code == Code.ACCEPTED:
		code = policy.validate_request(_context(action))
	if code != Code.ACCEPTED:
		_emit(Kind.REJECTED, action, code)
		return CombatTacticalResult.new(code, sequence)
	var previous: CombatQueuedAction = _encounter.queued_player_action()
	if not _encounter.replace_queued_player_action(action):
		_emit(Kind.REJECTED, action, Code.INACTIVE)
		return CombatTacticalResult.new(Code.INACTIVE, sequence)
	if previous != null:
		_events.append(CombatTacticalEvent.new(
			_order.take(), Kind.REPLACED, previous, Code.ACCEPTED, null,
			request.request_id, sequence,
		))
	_emit(Kind.ACCEPTED, action)
	_emit(Kind.QUEUED, action)
	return CombatTacticalResult.new(Code.ACCEPTED, sequence)


func cancel(
	expected_request_id: StringName,
	application_active: bool,
	gate_owner: StringName,
) -> CombatTacticalResult:
	if _encounter.phase != CombatEncounterLifecycle.Value.ACTIVE:
		return CombatTacticalResult.new(Code.INACTIVE)
	if not application_active:
		return CombatTacticalResult.new(Code.APPLICATION_BLOCKED)
	if gate_owner != _encounter.encounter_id:
		return CombatTacticalResult.new(Code.WORLD_GATE_MISMATCH)
	var action: CombatQueuedAction = _encounter.queued_player_action()
	if action == null or not _encounter.clear_queued_player_action(expected_request_id):
		return CombatTacticalResult.new(Code.STALE_CANCEL)
	_emit(Kind.CANCELLED, action, Code.CANCELLED)
	return CombatTacticalResult.new(Code.CANCELLED, action.sequence)


## Only the scheduler calls this, after its foreground/gate/delta/authority gates
## and BEFORE advancing ordinary cycles. One snapshot, at most one attempt.
func process_command_boundary(
	bindings: Array[CombatSliceCharacterBinding],
	random_source: CombatRandomSource,
	effect_registry: SkillImprovementEffectRegistry = null,
) -> CombatTacticalExecutionResult:
	var action: CombatQueuedAction = _encounter.queued_player_action()
	if action == null:
		return null
	var code: int = _base_validation(action, true, _encounter.encounter_id, bindings)
	var policy: CombatTacticalActionPolicy = _registry.find(action.request.action_id)
	if code == Code.ACCEPTED and policy.blocks_when_busy and _context(action).actor.busy.is_busy():
		return null
	if code == Code.ACCEPTED:
		code = _target_validation(action, policy, bindings)
	if code == Code.ACCEPTED:
		code = policy.validate_execution(_context(action))
	if code != Code.ACCEPTED:
		_encounter.clear_queued_player_action(action.request.request_id)
		_emit(Kind.EXECUTION_REJECTED, action, code)
		_emit(Kind.CANCELLED, action, code)
		return null
	## Consume BEFORE execution: a failed attempt has no implicit retry/rollback.
	if not _encounter.clear_queued_player_action(action.request.request_id):
		return null
	_emit(Kind.EXECUTION_STARTED, action)
	var result: CombatTacticalExecutionResult = policy.execute(_context(action, effect_registry, bindings), random_source)
	if result == null:
		result = CombatTacticalExecutionResult.new(CombatTacticalExecutionResult.Outcome.FAILED)
	# It runs at this round's boundary and the round itself counts down once: N + 1 keeps
	# the N rounds after this one closed.
	if _cooldown_rounds > 0 and result.outcome == CombatTacticalExecutionResult.Outcome.APPLIED and not CombatPerformTacticalPolicy.function_for(action.request.action_id).is_empty():
		# 师娘线修补二 乙: a perform may name its own wait (PerformFunction.cooldown_rounds: 「待潮」 none).
		var perform: PerformFunction = SpecialFunctions.perform(CombatPerformTacticalPolicy.function_for(action.request.action_id))
		var own: int = -1 if perform == null else perform.cooldown_rounds(GameContent.catalog())
		var rounds: int = _cooldown_rounds if own < 0 else own
		if rounds > 0:
			_cooldowns[action.request.action_id] = rounds + 1
	_emit(Kind.RESOLVED, action, Code.ACCEPTED, result)
	return result


## Coordinator invokes only after its valid resolving transition cleared the slot.
func report_completion_cancellation(action: CombatQueuedAction) -> void:
	if action != null:
		_emit(Kind.CANCELLED, action, Code.INACTIVE)


func _base_validation(
	action: CombatQueuedAction,
	application_active: bool,
	gate_owner: StringName,
	bindings: Array[CombatSliceCharacterBinding],
) -> int:
	var request: CombatTacticalRequest = action.request
	if (_encounter.phase != CombatEncounterLifecycle.Value.ACTIVE
		or request.encounter_id != _encounter.encounter_id):
		return Code.INACTIVE
	if not application_active:
		return Code.APPLICATION_BLOCKED
	if gate_owner != _encounter.encounter_id:
		return Code.WORLD_GATE_MISMATCH
	if request.actor_id != _player_id:
		return Code.NOT_PLAYER
	var actor: CombatSliceCharacterBinding = _find(bindings, request.actor_id)
	if not _exact_authority(actor):
		return Code.AUTHORITY_INVALID
	if not _available(actor):
		return Code.ACTOR_UNAVAILABLE
	var policy: CombatTacticalActionPolicy = _registry.find(request.action_id)
	if policy == null or not policy.is_valid():
		return Code.UNKNOWN_ACTION
	if policy.category != request.category:
		return Code.CATEGORY_MISMATCH
	return Code.ACCEPTED


func _target_validation(
	action: CombatQueuedAction,
	policy: CombatTacticalActionPolicy,
	bindings: Array[CombatSliceCharacterBinding],
) -> int:
	if policy.target_rule == Target.NONE:
		return Code.ACCEPTED if action.resolved_target_id.is_empty() else Code.TARGET_INVALID
	if policy.target_rule == Target.CURRENT_HOSTILE and action.resolved_target_id.is_empty() and policy.accepts_no_target():
		return Code.ACCEPTED
	var target: CombatSliceCharacterBinding = _find(bindings, action.resolved_target_id)
	var actor: CombatSliceCharacterBinding = _find(bindings, action.request.actor_id)
	if not _exact_authority(target) or not (_available(target) or _downed_victim(policy, actor, target)):
		return Code.TARGET_INVALID
	if policy.target_rule == Target.SELF:
		return Code.ACCEPTED if target.character_id == actor.character_id else Code.TARGET_INVALID
	if (
		target.location_id != actor.location_id
		or not _encounter.is_hostile(actor.character_id, target.character_id)
		or not actor.relationship.has_opponent(target.character_id)
	):
		return Code.TARGET_INVALID
	return Code.ACCEPTED


func _exact_authority(binding: CombatSliceCharacterBinding) -> bool:
	if binding == null or not binding.is_valid():
		return false
	var participant: CombatParticipant = _encounter.participant_for(binding.character_id)
	return participant != null and (
		binding.state == participant.binding.state
		and binding.relationship == participant.binding.relationship
		and binding.busy == participant.binding.busy
		and binding.armor == participant.binding.armor
	)


## The actor's unconscious lethal target, for a policy that reaches one.
func _downed_victim(policy: CombatTacticalActionPolicy, actor: CombatSliceCharacterBinding, target: CombatSliceCharacterBinding) -> bool:
	return (
		policy.reaches_downed_target() and actor != null
		and _encounter.mode == CombatEncounterMode.Value.LETHAL
		and target.exists_in_encounter and target.combat_available
		and target.life_status == CombatSliceLifeStatus.Value.UNCONSCIOUS
		and actor.relationship.has_lethal_target(target.character_id)
	)


func _available(binding: CombatSliceCharacterBinding) -> bool:
	return (
		binding.exists_in_encounter and binding.combat_available
		and binding.life_status == CombatSliceLifeStatus.Value.ACTIVE
	)


func _context(
	action: CombatQueuedAction, effect_registry: SkillImprovementEffectRegistry = null,
	bindings: Array[CombatSliceCharacterBinding] = [],
) -> CombatTacticalContext:
	var target: CombatParticipant = _encounter.participant_for(action.resolved_target_id)
	var context := CombatTacticalContext.new(
		_encounter.participant_for(action.request.actor_id).binding,
		null if target == null else target.binding,
		_encounter.mode,
		effect_registry,
		bindings,
	)
	context.modifiers = modifiers
	return context


func _find(bindings: Array[CombatSliceCharacterBinding], id: StringName) -> CombatSliceCharacterBinding:
	for binding: CombatSliceCharacterBinding in bindings:
		if binding != null and binding.character_id == id:
			return binding
	return null


func _emit(
	kind: int,
	action: CombatQueuedAction,
	reason: int = Code.ACCEPTED,
	execution: CombatTacticalExecutionResult = null,
) -> void:
	_events.append(CombatTacticalEvent.new(_order.take(), kind, action, reason, execution))
