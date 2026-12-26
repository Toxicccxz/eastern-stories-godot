class_name CombatActionSet
extends RefCounted

## A table of moves, copied as it is made and never changed after: whoever holds one may hand
## it on as it is. actions() and action_at() give copies of its moves; has_action() and
## action_named() answer for one move without copying the table (the battle panel asks for
## every fighter, every frame).
var _actions: Array[CombatActionDefinition] = []
## Each move's place in the table by its ID (the first of an ID given twice).
var _index: Dictionary[StringName, int] = {}
var _valid: bool = false


func _init(p_actions: Array[CombatActionDefinition] = []) -> void:
	_valid = not p_actions.is_empty()
	for action: CombatActionDefinition in p_actions:
		if action == null:
			_valid = false
			_actions.append(null)
			continue
		var snapshot: CombatActionDefinition = action.duplicate_snapshot()
		_actions.append(snapshot)
		if not snapshot.is_valid() or _index.has(snapshot.action_id):
			_valid = false
		else:
			_index[snapshot.action_id] = _actions.size() - 1


func is_valid() -> bool:
	return _valid


func is_empty() -> bool:
	return _actions.is_empty()


func size() -> int:
	return _actions.size()


func action_at(index: int) -> CombatActionDefinition:
	if index < 0 or index >= _actions.size():
		return null
	var action: CombatActionDefinition = _actions[index]
	return action.duplicate_snapshot() if action != null else null


## Whether the move `action_id` is in the table.
func has_action(action_id: StringName) -> bool:
	return _index.has(action_id)


## The moves' IDs, in the table's order.
func action_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(_index.keys())
	return ids


## The move `action_id`, null when the table has none.
func action_named(action_id: StringName) -> CombatActionDefinition:
	return action_at(_index.get(action_id, -1))


func actions() -> Array[CombatActionDefinition]:
	var snapshots: Array[CombatActionDefinition] = []
	for action: CombatActionDefinition in _actions:
		snapshots.append(action.duplicate_snapshot() if action != null else null)
	return snapshots


func contains_exact(action: CombatActionDefinition) -> bool:
	if not is_valid():
		return false
	for candidate: CombatActionDefinition in _actions:
		if same_action(candidate, action):
			return true
	return false


func matches_exact(other: CombatActionSet) -> bool:
	if other == null or not is_valid() or not other.is_valid() or size() != other.size():
		return false
	for index: int in range(size()):
		if not same_action(_actions[index], other.action_at(index)):
			return false
	return true


static func same_action(left: CombatActionDefinition, right: CombatActionDefinition) -> bool:
	return (
		left != null and right != null and left.is_valid() and right.is_valid()
		and left.action_id == right.action_id
		and left.damage_percent == right.damage_percent
		and left.force_percent == right.force_percent
		and left.damage_type == right.damage_type
		and left.presentation_key == right.presentation_key
		and left.legacy_action_text == right.legacy_action_text
		and left.displayed_weapon_or_body_token == right.displayed_weapon_or_body_token
		and left.post_action_policy_id == right.post_action_policy_id
		and left.tag == right.tag
		and left.display_name == right.display_name
	)
