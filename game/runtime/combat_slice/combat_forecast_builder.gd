class_name CombatForecastBuilder
extends RefCounted

## The 战前预判 for the player's 攻击 (or 切磋) on `target` as the map stands now: the
## same bindings and attack inputs a fight would open with (WorldMapCombatLifecycle,
## CombatSliceProjectionBuilder), the gang that would fall on the player with it
## (WorldMapHostilities.would_join()), read by CombatForecast without a draw.


## Null when the player or the target cannot be bound (nothing to foresee).
static func for_attack(map: WorldMapController, target: NpcRuntimeState) -> CombatForecast:
	if map == null or target == null:
		return null
	var everyone: Array[CombatSliceCharacterBinding] = map.combat_lifecycle.build_participants()
	var player: CombatSliceCharacterBinding = null
	for binding: CombatSliceCharacterBinding in everyone:
		if binding.is_user:
			player = binding
			break
	if player == null:
		return null
	var outgoing: Array[CombatAttackInput] = []
	var incoming: Array[CombatAttackInput] = []
	var kee: Array[int] = []
	var outgoing_chance: Array[float] = []
	var incoming_chance: Array[float] = []
	var them: Array[CombatForecastFighter] = []
	var foes: Array[CombatSliceCharacterBinding] = []
	var stance: CombatRoundModifiers = _stance(player)
	for npc: NpcRuntimeState in map.hostilities.would_join(target):
		var enemy: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(everyone, npc.character_id)
		if enemy == null:
			continue
		var out: CombatAttackInput = _attack(player, enemy, stance)
		if out == null:
			continue
		outgoing.append(out)
		incoming.append(_attack(enemy, player, stance))
		kee.append(enemy.state.vitality.current)
		outgoing_chance.append(_chance(player, enemy))
		incoming_chance.append(_chance(enemy, player))
		them.append(_npc_fighter(enemy, npc))
		foes.append(enemy)
	if outgoing.is_empty():
		return null
	var helpers: Array[CombatForecastHelper] = _helpers(map, everyone, foes)
	return CombatForecast.estimate(outgoing, incoming, kee, player.state.vitality.current, outgoing_chance, incoming_chance, true, _player_fighter(player), them, _beat_rules(), helpers)


## The player against `target` alone, whoever else would join (the battle card's word,
## DECISIONS「战斗界面」); null when either cannot be bound or has no attack to read.
static func for_one(map: WorldMapController, target: NpcRuntimeState) -> CombatForecast:
	if map == null or target == null:
		return null
	var everyone: Array[CombatSliceCharacterBinding] = map.combat_lifecycle.build_participants()
	var player: CombatSliceCharacterBinding = null
	for binding: CombatSliceCharacterBinding in everyone:
		if binding.is_user:
			player = binding
			break
	var enemy: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(everyone, target.character_id)
	if player == null or enemy == null:
		return null
	var stance: CombatRoundModifiers = _stance(player)
	var out: CombatAttackInput = _attack(player, enemy, stance)
	if out == null:
		return null
	return CombatForecast.estimate([out], [_attack(enemy, player, stance)], [enemy.state.vitality.current], player.state.vitality.current, [_chance(player, enemy)], [_chance(enemy, player)], true, _player_fighter(player), [_npc_fighter(enemy, target)], _beat_rules())


## Those already at the player's side who come in as the fight opens (WorldMapHostilities.would_help(),
## DECISIONS「预判算上在场的帮手」), each read against every one of `foes`.
static func _helpers(map: WorldMapController, everyone: Array[CombatSliceCharacterBinding], foes: Array[CombatSliceCharacterBinding]) -> Array[CombatForecastHelper]:
	var result: Array[CombatForecastHelper] = []
	for npc: NpcRuntimeState in map.hostilities.would_help():
		var binding: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(everyone, npc.character_id)
		if binding == null:
			continue
		var helper := CombatForecastHelper.new()
		for foe: CombatSliceCharacterBinding in foes:
			helper.outgoing.append(_attack(binding, foe))
			helper.incoming.append(_attack(foe, binding))
			helper.outgoing_chance.append(_chance(binding, foe))
			helper.incoming_chance.append(_chance(foe, binding))
		helper.kee = binding.state.vitality.current
		helper.fighter = _npc_fighter(binding, npc)
		result.append(helper)
	return result


## fight()'s courage gate (CombatFightDecisionFacts) as a chance per round. Under
## player_turns with the 自动 switch off the player's orders carry (DECISIONS「战斗内容」):
## their chance is 1; under 自动 the player fights as ES2, through the gate (Codex on #210).
static func _chance(attacker: CombatSliceCharacterBinding, victim: CombatSliceCharacterBinding) -> float:
	if attacker.is_user and GameContent.catalog().pacing().decision_rules().player_turns and BattlePace.manual_turns:
		return 1.0
	var facts: CombatFightDecisionFacts = CombatSliceProjectionBuilder.build_fight_facts(attacker, victim)
	if facts == null:
		return 1.0
	return CombatForecast.attack_chance(facts.attacker_raw_courage, facts.attacker_raw_bellicosity, facts.victim_raw_composure, facts.victim_busy)


static func _attack(attacker: CombatSliceCharacterBinding, defender: CombatSliceCharacterBinding, modifiers: CombatRoundModifiers = null) -> CombatAttackInput:
	var action: CombatActionDefinition = CombatSliceProjectionBuilder.template_action_for(attacker)
	return null if action == null else CombatSliceProjectionBuilder.build_attack_input(attacker, defender, action, modifiers)


## The player's stance on both ways' inputs, as the scheduler puts it each round (DECISIONS「姿态整记」).
static func _stance(player: CombatSliceCharacterBinding) -> CombatRoundModifiers:
	var modifiers := CombatRoundModifiers.new()
	var decisions: CombatDecisionRules = GameContent.catalog().pacing().decision_rules()
	if decisions.has_stances():
		CombatStance.apply(modifiers.side(player.character_id), BattlePace.stance, decisions.stance_percent)
	return modifiers


## The round's beats (DECISIONS「战斗拍数」); null under ES2's one beat.
static func _beat_rules() -> CombatBeatRules:
	var rules: CombatBeatRules = GameContent.catalog().pacing().beat_rules()
	return null if rules == null or (rules.round_beats <= 1 and not rules.interleaved) else rules


## The player as the fight will have them (DECISIONS「预判照实打」): the round's beats, their school's
## way to win one, their own pick of moves under player_turns, the stance's 加力 once the fight opens.
static func _player_fighter(player: CombatSliceCharacterBinding) -> CombatForecastFighter:
	var fighter := CombatForecastFighter.new()
	var rules: CombatBeatRules = _beat_rules()
	var decisions: CombatDecisionRules = GameContent.catalog().pacing().decision_rules()
	if rules != null:
		fighter.beats = rules.round_beats
		fighter.earn = _earn_of(player)
	fighter.orders = decisions.player_turns and BattlePace.manual_turns
	fighter.current_force = player.state.recovery.inner_force.current
	if decisions.has_stances() and not player.state.skills.mapped_skill(EnforceService.BASIC_FORCE).is_empty():
		var points: int = 0
		if BattlePace.stance == CombatStance.Value.ATTACK:
			@warning_ignore("integer_division")
			points = EnforceService.limit(player.state.skills.effective_level(EnforceService.BASIC_FORCE, 0)) * decisions.stance_enforce_percent / 100
		fighter.force_factor = points
	return fighter


## `enemy` as it fights: its own beats, its school's way to win one, its style's draw now.
static func _npc_fighter(enemy: CombatSliceCharacterBinding, npc: NpcRuntimeState) -> CombatForecastFighter:
	var fighter := CombatForecastFighter.new()
	fighter.current_force = enemy.state.recovery.inner_force.current
	var rules: CombatBeatRules = _beat_rules()
	var definition: NpcDefinition = null if npc == null else npc.definition()
	if rules != null:
		fighter.beats = 1 if definition == null else maxi(1, definition.beats)
		fighter.earn = _earn_of(enemy)
	if definition != null and GameContent.catalog().pacing().decision_rules().npc_telegraph:
		var style: CombatStyle = GameContent.catalog().combat_styles().style_of(definition)
		if style != null:
			var kee: CharacterResourceState = enemy.state.vitality
			fighter.tag_weights = style.weights_at(0 if kee.maximum <= 0 else kee.current * 100 / kee.maximum)
	return fighter


## How the school `fighter` attacks with wins a beat (CombatSchoolSkeleton.earn), &"" for none.
static func _earn_of(fighter: CombatSliceCharacterBinding) -> StringName:
	var primary: EquippedWeaponRef = fighter.state.equipment.primary_weapon()
	var use_id: StringName = primary.skill_type if primary != null else CombatSliceProjectionBuilder.UNARMED_SKILL_ID
	var mapped: StringName = fighter.state.skills.mapped_skill(use_id)
	var skill: SkillDefinition = null if mapped.is_empty() else GameContent.catalog().skill(mapped)
	return &"" if skill == null or skill.skeleton == null else skill.skeleton.earn
