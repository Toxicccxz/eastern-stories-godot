class_name CombatConjureTacticalPolicy
extends CombatTacticalActionPolicy

## Self-directed combat 神通 use the spell panel but the enabled magic skill and 灵力.
const PREFIX: String = "conjure."
var _function_id: StringName
var _no_magic: Callable


func _init(function_id: StringName, no_magic: Callable) -> void:
	super(StringName(PREFIX + String(function_id)), CombatTacticalRequest.Category.SPELL, CombatTacticalRequest.TargetRule.SELF)
	_function_id = function_id
	_no_magic = no_magic


static func function_for(id: StringName) -> StringName:
	return StringName(String(id).trim_prefix(PREFIX)) if String(id).begins_with(PREFIX) else &""


func offered_to(state: CharacterState) -> bool:
	return state != null and ConjureService.offered(state, GameContent.catalog()).has(_function_id)


func supports_mode(mode: int) -> bool:
	return mode in [CombatEncounterMode.Value.LETHAL, CombatEncounterMode.Value.SPAR, CombatEncounterMode.Value.LESSON]


func validate_request(context: CombatTacticalContext) -> int:
	if context == null or context.actor == null or context.target == null or context.target.participant_id != context.actor.participant_id:
		return CombatTacticalResult.Code.TARGET_INVALID
	return CombatTacticalResult.Code.ACCEPTED if supports_mode(context.mode) else CombatTacticalResult.Code.POLICY_UNSUPPORTED


func validate_execution(context: CombatTacticalContext) -> int:
	return validate_request(context)


func execute(context: CombatTacticalContext, random_source: CombatRandomSource) -> CombatTacticalExecutionResult:
	var actor := CombatSliceProjectionBuilder.find_binding(context.bindings, context.actor.participant_id)
	if actor == null:
		return CombatTacticalExecutionResult.new(CombatTacticalExecutionResult.Outcome.FAILED, _function_id)
	var special := CombatSpecialAttackSource.context_for(actor, context.bindings, random_source, context.effect_registry, context.modifiers)
	special.target = special.me
	var blocked: bool = _no_magic.is_valid() and bool(_no_magic.call(actor.character_id))
	var applied := ConjureService.conjure(special, _function_id, blocked)
	var outcome: int = CombatTacticalExecutionResult.Outcome.APPLIED if applied else CombatTacticalExecutionResult.Outcome.FAILED
	return CombatTacticalExecutionResult.new(outcome, _function_id, [], special.report())
