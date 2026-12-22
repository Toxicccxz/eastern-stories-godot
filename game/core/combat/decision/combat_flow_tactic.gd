class_name CombatFlowTactic
extends RefCounted

## 连战 selects one of the player's affordable ordinary moves. It gets only the tag
## the player can read. These preferences cost no beats and never change the stance,
## 加力, a resource, the target or the fight's random stream.

var strategy: int = CombatStance.Value.GUARD
var earn: StringName
var last_move: StringName
var opponent_tag: StringName
var charging: bool = false
var exposed: bool = false
var close: bool = false
var guarded: bool = false
var held_opening: bool = false
var turn: int = 0


func pick(moves: Array[CombatActionDefinition]) -> StringName:
	var by_tag: Dictionary[StringName, Array] = {}
	var can_change: bool = false
	for move: CombatActionDefinition in moves:
		# A throwing move consumes a weapon. Only its owner may order that.
		if move.post_action_policy_id == CombatPostActionIds.THROW_WEAPON:
			continue
		if not by_tag.has(move.tag):
			by_tag[move.tag] = []
		by_tag[move.tag].append(move.action_id)
		if move.action_id != last_move:
			can_change = true
	# 连: another action, even one with the same tag, can earn the hand.
	if earn == CombatSchoolSkeleton.EARN_CHAIN_CHANGED_MOVE and not last_move.is_empty() and can_change:
		for group: Array in by_tag.values():
			group.erase(last_move)
	for tag: StringName in _preferences():
		var group: Array = by_tag.get(tag, [])
		if not group.is_empty():
			# Rotate equivalent moves instead of repeating the first plaque every time.
			return group[turn % group.size()]
	return &""


func _preferences() -> Array[StringName]:
	var result: Array[StringName] = []
	if charging:
		result.append(CombatMoveTags.FEINT)
	if exposed or held_opening:
		result.append(CombatMoveTags.HEAVY)
	if earn == CombatSchoolSkeleton.EARN_OWN_GUARD_MET and not guarded:
		result.append(CombatMoveTags.GUARD)
	if earn == CombatSchoolSkeleton.EARN_OWN_HIT_WHILE_CLOSE and not close:
		result.append(CombatMoveTags.QUICK)
	if earn == CombatSchoolSkeleton.EARN_CHAIN_CHANGED_MOVE and last_move.is_empty():
		result.append(CombatMoveTags.QUICK)
	match strategy:
		CombatStance.Value.ATTACK:
			if opponent_tag == CombatMoveTags.HEAVY:
				result.append(CombatMoveTags.QUICK)
			result.append_array([CombatMoveTags.HEAVY, CombatMoveTags.QUICK, CombatMoveTags.FEINT, CombatMoveTags.NONE, CombatMoveTags.GUARD])
		CombatStance.Value.EVADE:
			if not opponent_tag.is_empty():
				result.append(MoveRecognition.weakness(opponent_tag))
			result.append_array([CombatMoveTags.QUICK, CombatMoveTags.FEINT, CombatMoveTags.GUARD, CombatMoveTags.NONE, CombatMoveTags.HEAVY])
		_:
			if not guarded and opponent_tag != CombatMoveTags.HEAVY:
				result.append(CombatMoveTags.GUARD)
			if opponent_tag == CombatMoveTags.QUICK:
				result.append(CombatMoveTags.FEINT)
			result.append_array([CombatMoveTags.QUICK, CombatMoveTags.FEINT, CombatMoveTags.GUARD, CombatMoveTags.NONE, CombatMoveTags.HEAVY])
	return result
