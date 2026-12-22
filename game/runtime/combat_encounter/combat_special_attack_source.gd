class_name CombatSpecialAttackSource
extends SpecialAttackSource

## do_attack() for a special file run in a fight: a direct attack between two of its
## participants (CombatSliceOpportunityExecutor.execute_direct_attack()) with the
## fight's random source and skill_improved() effects.
var _bindings: Array[CombatSliceCharacterBinding] = []
var _random: CombatRandomSource
var _effects: SkillImprovementEffectRegistry
## The round's standing modifiers (战斗决策层 1B), null outside the scheduler.
var _modifiers: CombatRoundModifiers


func _init(bindings: Array[CombatSliceCharacterBinding], random_source: CombatRandomSource, effects: SkillImprovementEffectRegistry, modifiers: CombatRoundModifiers = null) -> void:
	_bindings = bindings
	_random = random_source
	_effects = effects
	_modifiers = modifiers


## Null when either side cannot take part (not in the fight, not conscious).
func attack(attacker_id: StringName, victim_id: StringName) -> SpecialAttack:
	var actor: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(_bindings, attacker_id)
	var victim: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(_bindings, victim_id)
	var result: CombatSliceOpportunityResult = CombatSliceOpportunityExecutor.execute_direct_attack(actor, victim, _bindings, _random, _effects, _modifiers, _move_of_kind(actor))
	if result.forward_result == null:
		return null
	return _strike(attacker_id, victim_id, result)


func _strike(attacker_id: StringName, victim_id: StringName, result: CombatSliceOpportunityResult) -> SpecialAttack:
	var made := SpecialAttack.new(attacker_id, victim_id, result.forward_result, result.chain_result)
	# Later strikes in this special share this projection. The scheduler consumes
	# the actual opening when the full SpecialReport returns.
	if _modifiers != null:
		if made.struck():
			_modifiers.read(victim_id).private_openings.erase(attacker_id)
		if made.riposted():
			_modifiers.read(made.chain.reverse_victim_id).private_openings.erase(made.chain.reverse_attacker_id)
	made.told = result.post_action_lines()
	made.reverse_told = result.reverse_post_action_lines()
	return made


## 师娘彩蛋第二批 Z2: the attacker's first move of the kind their special strikes with
## (CombatRoundModifiers.Fighter.strike_tag), &"" (a move drawn as ever) when it names none or
## they have no move of it.
func _move_of_kind(actor: CombatSliceCharacterBinding) -> StringName:
	if _modifiers == null or actor == null or not actor.is_valid():
		return &""
	var mine: CombatRoundModifiers.Fighter = _modifiers.read(actor.character_id)
	var tag: StringName = mine.strike_tag
	if tag.is_empty():
		return &""
	var input: CombatActionSelectionInput = CombatSliceProjectionBuilder.build_action_selection_input(actor)
	var set: CombatActionSet = null if input == null else input.current_action_set()
	if set == null or not set.is_valid():
		return &""
	# 师娘彩蛋 番坊 T2 (DECISIONS「盾娘与展翼」): the heaviest of the kind (「展翼」's 盾下一剑), the first on a tie.
	var picked: CombatActionDefinition = null
	for action: CombatActionDefinition in set.actions():
		if action.tag != tag:
			continue
		if not mine.strike_heaviest:
			return action.action_id
		if picked == null or action.damage_percent > picked.damage_percent:
			picked = action
	return &"" if picked == null else picked.action_id


## combatd.c fight(): the fight's own opportunity at `victim_id` (CombatSliceOpportunityExecutor
## with the victim required): the courage draw, then the attack, or the guard line.
func fight(attacker_id: StringName, victim_id: StringName) -> SpecialAttack:
	var actor: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(_bindings, attacker_id)
	if actor == null:
		return null
	var result: CombatSliceOpportunityResult = CombatSliceOpportunityExecutor.execute_opportunity(actor, _bindings, _random, _effects, victim_id, &"", _modifiers)
	if result.forward_result != null:
		return _strike(attacker_id, victim_id, result)
	var decision: CombatFightDecisionResult = result.fight_decision_result
	if result.outcome == CombatSliceOpportunityResult.Outcome.ENTERED_GUARDING and decision != null and decision.has_guard_presentation_index:
		var guarded := SpecialAttack.new(attacker_id, victim_id)
		guarded.guard_index = decision.guard_presentation_index
		return guarded
	return null


## clean_up_enemy() and select_opponent() over the fight as it stands now.
func select_opponent(attacker_id: StringName, random: Callable) -> StringName:
	var actor: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(_bindings, attacker_id)
	if actor == null:
		return &""
	var enemies: Array[StringName] = enemy_ids(actor, _bindings)
	if enemies.is_empty():
		return &""
	var which: int = random.call(4)
	return enemies[which] if which >= 0 and which < enemies.size() else enemies[0]


## query_enemy() after clean_up_enemy(): `actor`'s enemies in its order, those here and
## conscious, or unconscious and marked to kill (a killer keeps them).
static func enemy_ids(actor: CombatSliceCharacterBinding, bindings: Array[CombatSliceCharacterBinding]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for opponent_id: StringName in actor.relationship.opponent_ids():
		var binding: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(bindings, opponent_id)
		if binding == null or binding == actor or not binding.exists_in_encounter or binding.location_id != actor.location_id:
			continue
		if binding.life_status == CombatSliceLifeStatus.Value.ACTIVE or (
			binding.life_status == CombatSliceLifeStatus.Value.UNCONSCIOUS and actor.relationship.has_lethal_target(opponent_id)
		):
			ids.append(opponent_id)
	return ids


## The special files' view of a fight: `actor` as `me`, everyone else as `others`
## and its enemies (in its order, those there and conscious, or unconscious and
## marked to kill: a killer keeps them) as `enemies`.
static func context_for(
	actor: CombatSliceCharacterBinding,
	bindings: Array[CombatSliceCharacterBinding],
	random_source: CombatRandomSource,
	effects: SkillImprovementEffectRegistry,
	modifiers: CombatRoundModifiers = null,
) -> SpecialContext:
	var others: Array[SpecialSide] = []
	for binding: CombatSliceCharacterBinding in bindings:
		if binding != actor:
			others.append(CombatNpcChat.side_of(binding, null))
	var enemies: Array[SpecialSide] = []
	for opponent_id: StringName in enemy_ids(actor, bindings):
		for side: SpecialSide in others:
			if side.character_id == opponent_id:
				enemies.append(side)
	var context := SpecialContext.new(
		CombatNpcChat.side_of(actor, null), enemies, random_source.legacy_random, GameContent.catalog(), effects, others,
	)
	context.attack_source = CombatSpecialAttackSource.new(bindings, random_source, effects, modifiers)
	return context
