class_name CombatSliceProjectionBuilder
extends RefCounted

const FORCE_SKILL_ID: StringName = &"force"
const UNARMED_SKILL_ID: StringName = &"unarmed"
const DODGE_SKILL_ID: StringName = &"dodge"
const PARRY_SKILL_ID: StringName = &"parry"
const PERCEPTION_SKILL_ID: StringName = &"perception"


static func build_opponent_availability(
	owner: CombatSliceCharacterBinding,
	participants: Array[CombatSliceCharacterBinding],
) -> Array[CombatOpponentAvailabilityFacts]:
	var facts: Array[CombatOpponentAvailabilityFacts] = []
	if owner == null or not owner.is_valid():
		return facts
	for opponent_id: StringName in owner.relationship.opponent_ids():
		var opponent: CombatSliceCharacterBinding = find_binding(
			participants,
			opponent_id,
		)
		if opponent == null:
			facts.append(CombatOpponentAvailabilityFacts.new(opponent_id))
			continue
		var exists: bool = (
			opponent.exists_in_encounter
			and opponent.life_status != CombatSliceLifeStatus.Value.DEAD
		)
		facts.append(
			CombatOpponentAvailabilityFacts.new(
				opponent_id,
				exists,
				owner.location_id == opponent.location_id,
				opponent.life_status == CombatSliceLifeStatus.Value.ACTIVE,
			)
		)
	return facts


static func build_fight_facts(
	attacker: CombatSliceCharacterBinding,
	victim: CombatSliceCharacterBinding,
) -> CombatFightDecisionFacts:
	if attacker == null or victim == null:
		return null
	return CombatFightDecisionFacts.new(
		attacker.character_id,
		attacker.life_status == CombatSliceLifeStatus.Value.ACTIVE,
		attacker.sees(victim),
		CombatPerceptionSkillProjection.new(
			PERCEPTION_SKILL_ID,
			attacker.state.skills.effective_level(PERCEPTION_SKILL_ID),
		),
		attacker.state.attributes.courage,
		attacker.state.attributes.bellicosity,
		victim.character_id,
		victim.life_status == CombatSliceLifeStatus.Value.ACTIVE,
		victim.busy.is_busy(),
		victim.state.attributes.composure,
	)


static func build_action_selection_input(
	attacker: CombatSliceCharacterBinding,
	chosen_action_id: StringName = &"",
) -> CombatActionSelectionInput:
	if attacker == null or not attacker.is_valid():
		return null
	var primary: EquippedWeaponRef = attacker.state.equipment.primary_weapon()
	var attack_skill_id: StringName = (
		primary.skill_type if primary != null else UNARMED_SKILL_ID
	)
	var mapped_skill_id: StringName = attacker.state.skills.mapped_skill(
		attack_skill_id
	)
	var primary_set: CombatActionSet = null
	if primary != null and attacker.content.is_verified_primary(primary):
		primary_set = attacker.content.weapon_action_set()
	return CombatActionSelectionInput.new(
		not mapped_skill_id.is_empty(),
		attacker.content.mapped_action_set(mapped_skill_id),
		primary != null,
		primary_set,
		attacker.content.unarmed_action_set(),
		chosen_action_id,
	)


static func build_attack_input(
	attacker: CombatSliceCharacterBinding,
	defender: CombatSliceCharacterBinding,
	selected_action: CombatActionDefinition,
	modifiers: CombatRoundModifiers = null,
) -> CombatAttackInput:
	if (
		attacker == null or defender == null or selected_action == null
		or not attacker.is_valid() or not defender.is_valid()
		or attacker.content.action_readiness(attacker.state.equipment.primary_weapon(), selected_action)
		!= CombatSliceContentProfile.Readiness.READY
	):
		return null
	var attacker_armor: ArmorNumericModifiers = (
		attacker.armor.aggregate_numeric_modifiers()
	)
	var defender_armor: ArmorNumericModifiers = (
		defender.armor.aggregate_numeric_modifiers()
	)
	var primary: EquippedWeaponRef = attacker.state.equipment.primary_weapon()
	var attack_skill_id: StringName = (
		primary.skill_type if primary != null else UNARMED_SKILL_ID
	)
	var attack_skill_modifier: int = _apply(attacker, attacker_armor, attack_skill_id)
	var mapped_attack_id: StringName = attacker.state.skills.mapped_skill(
		attack_skill_id
	)
	var approved_actions: CombatActionSet = attacker.content.approved_action_set(primary, attack_skill_id, mapped_attack_id)
	if approved_actions != null and not approved_actions.contains_exact(selected_action):
		return null
	var mapped_force_id: StringName = attacker.state.skills.mapped_skill(
		FORCE_SKILL_ID
	)
	var weapon_profile: WeaponCombatProfile = null
	if primary != null:
		var weapon_policy: int = CombatHitPolicyStatus.Value.AUTHORED_POLICY_UNAVAILABLE
		var weapon_content: ItemContentDefinition = GameContent.catalog().item(primary.weapon_id)
		if attacker.content.is_verified_primary(primary):
			weapon_policy = CombatHitPolicyStatus.Value.PROVEN_NO_AUTHORED_EFFECT
			if weapon_content != null and weapon_content.ghost_bane != null:
				weapon_policy = CombatHitPolicyStatus.Value.GHOST_BANE
		weapon_profile = WeaponCombatProfile.new(
			primary.weapon_id,
			primary.skill_type,
			weapon_policy,
		)
		if weapon_policy == CombatHitPolicyStatus.Value.GHOST_BANE:
			weapon_profile.ghost_bane = weapon_content.ghost_bane
			weapon_profile.wielder_max_atman = attacker.state.recovery.atman.maximum
			# attribute.c query_spi(): spi and apply/spirituality (the sword's own 30).
			weapon_profile.wielder_spirituality = attacker.state.attributes.spirituality + _apply(attacker, attacker_armor, &"spirituality")
	var attacker_snapshot: CombatAttackerSnapshot = CombatAttackerSnapshot.new(
		attacker.character_id,
		attacker.life_status == CombatSliceLifeStatus.Value.ACTIVE,
		attacker.state.progression.combat_experience,
		attacker.state.spirit.current,
		attacker.state.spirit.maximum,
		attack_skill_id,
		attacker.state.skills.effective_level(
			attack_skill_id,
			attack_skill_modifier,
		),
		_apply(attacker, attacker_armor, &"attack"),
		attacker.content.projected_apply_damage(primary) + attacker.state.timed_applies.value(&"damage") + _secondary_apply(attacker, &"damage") + attacker.state.applies.get("damage", 0),
		CombatStrengthProjection.new(
			attacker.state.attributes.strength,
			attacker.state.attributes.force_factor,
			attacker.state.attributes.strength_modifier,
		),
		attacker.relationship.has_lethal_target(defender.character_id),
		mapped_force_id,
		(
			CombatHitPolicyStatus.Value.NOT_APPLICABLE
			if mapped_force_id.is_empty()
			else _force_hit_policy(mapped_force_id)
		),
		mapped_attack_id,
		(
			CombatHitPolicyStatus.Value.NOT_APPLICABLE
			if mapped_attack_id.is_empty()
			else _martial_hit_policy(mapped_attack_id, approved_actions)
		),
		(
			CombatHitPolicyStatus.Value.NOT_APPLICABLE
			if primary != null
			else CombatHitPolicyStatus.Value.CONDITION_ON_HIT
			if attacker.content.hit_condition() != null
			else CombatHitPolicyStatus.Value.PROVEN_NO_AUTHORED_EFFECT
		),
		weapon_profile,
		FORCE_SKILL_ID,
		attacker.state.skills.effective_level(FORCE_SKILL_ID, _apply(attacker, attacker_armor, FORCE_SKILL_ID)),
		attacker.content.hit_condition() if primary == null else null,
		_force_hit_wound(mapped_force_id),
		0 if mapped_force_id.is_empty() else attacker.state.skills.effective_level(mapped_force_id, _apply(attacker, attacker_armor, mapped_force_id)),
		_martial_hit_wound(mapped_attack_id, approved_actions),
	)
	var defender_snapshot: CombatDefenderSnapshot = CombatDefenderSnapshot.new(
		defender.character_id,
		defender.life_status == CombatSliceLifeStatus.Value.ACTIVE,
		shown_busy(defender, modifiers),
		defender.state.progression.combat_experience,
		defender.state.spirit.current,
		defender.state.spirit.maximum,
		defender.state.skills.effective_level(DODGE_SKILL_ID, _apply(defender, defender_armor, DODGE_SKILL_ID)),
		defender.state.skills.effective_level(PARRY_SKILL_ID, _apply(defender, defender_armor, PARRY_SKILL_ID)),
		defender.state.skills.effective_level(UNARMED_SKILL_ID, _apply(defender, defender_armor, UNARMED_SKILL_ID)),
		_apply(defender, defender_armor, &"defense"),
		_apply(defender, defender_armor, &"armor"),
		not defender.state.equipment.is_primary_hand_empty(),
		defender.content.limbs(),
		FORCE_SKILL_ID,
		defender.state.skills.effective_level(FORCE_SKILL_ID, _apply(defender, defender_armor, FORCE_SKILL_ID)),
		defender.state.recovery.inner_force.current,
		_apply(defender, defender_armor, &"armor_vs_force"),
		CombatMath.effective_strength(CombatStrengthProjection.new(
			defender.state.attributes.strength,
			defender.state.attributes.force_factor,
			defender.state.attributes.strength_modifier,
		)),
	)
	if defender.content != null and defender.content.is_ghost:
		defender_snapshot.ghost_atman = defender.state.recovery.atman.current
	# 空手对兵器: the player on either side (the parry knobs, by who parries: the player or the
	# player's foe), the player's bare hands with a fist art enabled (the bare share); NPCs among
	# themselves keep combatd.c's.
	attacker_snapshot.player = attacker.is_user
	attacker_snapshot.trained_bare_hands = attacker.is_user and primary == null and not mapped_attack_id.is_empty()
	defender_snapshot.player = defender.is_user
	defender_snapshot.small_beast = defender.content != null and defender.content.small_beast
	defender_snapshot.trained_bare_hands = defender.is_user and CombatPowerRules.trained_bare_hands(defender.state)
	# 战斗决策层 1B: the round's standing modifiers (stance, a 守 move, the move tag held).
	if modifiers != null:
		var mine: CombatRoundModifiers.Fighter = modifiers.read(attacker.character_id)
		var theirs: CombatRoundModifiers.Fighter = modifiers.read(defender.character_id)
		attacker_snapshot.harmless = modifiers.harmless or mine.harmless
		attacker_snapshot.inner_force_percent = modifiers.inner_force_percent
		attacker_snapshot.spare_life = modifiers.spare_life or modifiers.point_spar
		attacker_snapshot.point_spar = modifiers.point_spar
		attacker_snapshot.attack_power_percent = mine.attack_percent
		attacker_snapshot.damage_percent_bonus = mine.damage_percent - theirs.taken_percent
		attacker_snapshot.beat_blow = mine.beat_blow
		attacker_snapshot.misses_in_row = mine.misses_in_row
		attacker_snapshot.ring_tag = mine.ring_tag
		attacker_snapshot.facing_image = theirs.guarded_by_image
		var opening: int = theirs.extra_opening(attacker.character_id)
		defender_snapshot.dodge_power_percent = theirs.dodge_percent - opening
		defender_snapshot.parry_power_percent = theirs.parry_percent - opening
		defender_snapshot.move_tag = theirs.move_tag
	return CombatAttackInput.new(attacker_snapshot, defender_snapshot, selected_action, approved_actions, GameContent.catalog().pacing().combat_rules())


static func build_progression_facts(
	binding: CombatSliceCharacterBinding,
	modifiers: CombatRoundModifiers = null,
) -> CombatProgressionFacts:
	if binding == null or not binding.is_valid():
		return null
	var primary: EquippedWeaponRef = binding.state.equipment.primary_weapon()
	var attack_skill_id: StringName = (
		primary.skill_type if primary != null else UNARMED_SKILL_ID
	)
	# The player's exp knob (pacing.json), 落后补偿 where they fight and their stage's
	# potential cap (A2); NPCs grow at ES2's pace.
	var facts := CombatProgressionFacts.new(
		binding.character_id,
		binding.is_user,
		binding.state.attributes.intelligence,
		binding.state.attributes.spirituality,
		attack_skill_id,
		binding.content.has_attack_skill_definition(attack_skill_id),
		GameContent.catalog().pacing().player_exp_gain if binding.is_user else 1,
	)
	if modifiers != null and modifiers.point_spar:
		facts.with_progression(0, facts.potential_cap, true)
	elif binding.is_user:
		facts.with_progression(
			WorldProgressionRewards.catch_up_percent(binding.state, binding.location_id),
			WorldProgressionRewards.potential_cap(binding.state),
		)
	return facts


static func build_busy_projection(
	binding: CombatSliceCharacterBinding,
	modifiers: CombatRoundModifiers = null,
) -> CombatBusyInterruptProjection:
	if binding == null or binding.busy == null:
		return null
	return CombatBusyInterruptProjection.new(
		(
			CombatBusyInterruptProjection.BusyKind.INTEGER
			if shown_busy(binding, modifiers)
			else CombatBusyInterruptProjection.BusyKind.NOT_BUSY
		),
		CombatBusyInterruptProjection.InterruptKind.INTEGER,
	)


## Whether a blow at `binding` meets them busy: their busy, unless they stand guard in it
## (师娘彩蛋第二批 B1, 「回锋」; DECISIONS「顾停云与回锋」): then they defend as one not busy and the
## blow leaves the busy alone (the scheduler settles it). The defender snapshot, the busy
## projection and the busy state the blow is resolved against all read this one fact.
static func shown_busy(binding: CombatSliceCharacterBinding, modifiers: CombatRoundModifiers = null) -> bool:
	return binding.busy.is_busy() and not (modifiers != null and modifiers.read(binding.character_id).steady)


## The busy state a blow at `binding` may interrupt: none when they are not shown busy.
static func busy_state_of(binding: CombatSliceCharacterBinding, modifiers: CombatRoundModifiers = null) -> ActionBusyState:
	return binding.busy if shown_busy(binding, modifiers) else null


static func build_reverse_projection(
	attacker: CombatSliceCharacterBinding,
	defender: CombatSliceCharacterBinding,
	request: CombatRiposteRequest,
	modifiers: CombatRoundModifiers = null,
) -> CombatReverseAttackProjection:
	if (
		attacker == null
		or defender == null
		or not attacker.is_valid()
		or not defender.is_valid()
		or request == null
		or request.attacker_id != attacker.character_id
		or request.victim_id != defender.character_id
	):
		return null
	return build_live_projection(attacker, defender, &"", modifiers)


## `chosen_action_id`: the move the attacker takes without a draw (the player's pick, an
## NPC's move drawn a beat early); `modifiers`: the round's standing modifiers.
static func build_live_projection(attacker: CombatSliceCharacterBinding, defender: CombatSliceCharacterBinding, chosen_action_id: StringName = &"", modifiers: CombatRoundModifiers = null) -> CombatReverseAttackProjection:
	if attacker == null or defender == null or not attacker.is_valid() or not defender.is_valid():
		return null
	var primary: EquippedWeaponRef = attacker.state.equipment.primary_weapon()
	var template_action: CombatActionDefinition = (
		template_action_for(attacker)
	)
	var attacker_armor: ArmorNumericModifiers = (
		attacker.armor.aggregate_numeric_modifiers()
	)
	var defender_armor: ArmorNumericModifiers = (
		defender.armor.aggregate_numeric_modifiers()
	)
	var modifier_projection: CombatReverseModifierProjection = (
		CombatReverseModifierProjection.new(
			attacker.character_id,
			defender.character_id,
			_apply(attacker, attacker_armor, primary.skill_type if primary != null else UNARMED_SKILL_ID),
			_apply(attacker, attacker_armor, FORCE_SKILL_ID),
			_apply(defender, defender_armor, DODGE_SKILL_ID),
			_apply(defender, defender_armor, PARRY_SKILL_ID),
			_apply(defender, defender_armor, UNARMED_SKILL_ID),
			_apply(defender, defender_armor, FORCE_SKILL_ID),
			_apply(attacker, attacker_armor, &"attack"),
			_apply(defender, defender_armor, &"defense"),
			attacker.content.projected_apply_damage(primary) + attacker.state.timed_applies.value(&"damage") + _secondary_apply(attacker, &"damage") + attacker.state.applies.get("damage", 0),
			_apply(defender, defender_armor, &"armor"),
			_apply(defender, defender_armor, &"armor_vs_force"),
		)
	)
	return CombatReverseAttackProjection.new(
		CombatCharacterAuthority.new(attacker.character_id, attacker.state),
		CombatCharacterAuthority.new(defender.character_id, defender.state),
		build_action_selection_input(attacker, chosen_action_id),
		build_attack_input(attacker, defender, template_action, modifiers),
		build_progression_facts(attacker, modifiers),
		build_progression_facts(defender, modifiers),
		build_busy_projection(defender, modifiers),
		busy_state_of(defender, modifiers),
		attacker.relationship,
		defender.relationship,
		modifier_projection,
	)


## query_temp("apply/<key>"): what the character's armor gives (equip.c wear()),
## what its wielded weapon and its own create() set (CombatSliceContentProfile) and
## what a special adds for a while (CharacterTimedApplies: powerup).
static func _apply(binding: CombatSliceCharacterBinding, armor: ArmorNumericModifiers, key: StringName) -> int:
	return (
		armor.value(key) + binding.content.apply_value(key, binding.state.equipment.primary_weapon())
		+ binding.state.timed_applies.value(key) + _secondary_apply(binding, key)
		+ binding.state.applies.get(String(key), 0)
	)


## equip.c wield() adds every wielded weapon's weapon_prop to apply/*, the secondary
## hand's too (damage included); only the primary attacks (combatd.c query_temp("weapon")).
static func _secondary_apply(binding: CombatSliceCharacterBinding, key: StringName) -> int:
	var secondary: EquippedWeaponRef = binding.state.equipment.secondary_weapon()
	var content: ItemContentDefinition = null if secondary == null else GameContent.catalog().item(secondary.weapon_id)
	if content == null:
		return 0
	return content.weapon_damage if key == &"damage" else content.weapon_apply.get(key, 0)


## query_temp("apply/<key>") for a participant (special files' query_skill()).
static func apply_of(binding: CombatSliceCharacterBinding, key: StringName) -> int:
	return _apply(binding, binding.armor.aggregate_numeric_modifiers(), key)


## A mapped force skill that inherits std/force.c's hit_ob() (skills.json
## standard_force_hit) takes combatd.c's force hit; any other is not ported.
static func _force_hit_policy(mapped_force_id: StringName) -> CombatHitPolicyStatus.Value:
	var skill: SkillDefinition = GameContent.catalog().skill(mapped_force_id)
	if skill != null and skill.standard_force_hit:
		return CombatHitPolicyStatus.Value.STANDARD_FORCE
	return CombatHitPolicyStatus.Value.AUTHORED_POLICY_UNAVAILABLE


## What the mapped force's hit_ob() adds after std/force.c's (iceforce.c), or null.
static func _force_hit_wound(mapped_force_id: StringName) -> ForceHitWound:
	var skill: SkillDefinition = null if mapped_force_id.is_empty() else GameContent.catalog().skill(mapped_force_id)
	return null if skill == null or not skill.standard_force_hit else skill.force_hit_wound


## combatd.c calls the mapped martial art's hit_ob(): proven absent for a skill whose
## moves are data and that does not define one (skills.json `hit_ob`).
static func _martial_hit_policy(mapped_attack_id: StringName, approved_actions: CombatActionSet) -> CombatHitPolicyStatus.Value:
	var skill: SkillDefinition = GameContent.catalog().skill(mapped_attack_id)
	if approved_actions != null and skill != null and skill.martial_hit_wound != null:
		return CombatHitPolicyStatus.Value.MARTIAL_WOUND
	if approved_actions != null and skill != null and not skill.has_own_hit_ob:
		return CombatHitPolicyStatus.Value.PROVEN_NO_AUTHORED_EFFECT
	return CombatHitPolicyStatus.Value.AUTHORED_POLICY_UNAVAILABLE


## The mapped martial art's own hit_ob() that wounds (spicyclaw.c), or null.
static func _martial_hit_wound(mapped_attack_id: StringName, approved_actions: CombatActionSet) -> MartialHitWound:
	if mapped_attack_id.is_empty() or _martial_hit_policy(mapped_attack_id, approved_actions) != CombatHitPolicyStatus.Value.MARTIAL_WOUND:
		return null
	return GameContent.catalog().skill(mapped_attack_id).martial_hit_wound


static func find_binding(
	participants: Array[CombatSliceCharacterBinding],
	character_id: StringName,
) -> CombatSliceCharacterBinding:
	for participant: CombatSliceCharacterBinding in participants:
		if participant != null and participant.character_id == character_id:
			return participant
	return null


static func template_action_for(attacker: CombatSliceCharacterBinding) -> CombatActionDefinition:
	var primary: EquippedWeaponRef = attacker.state.equipment.primary_weapon()
	var skill_id: StringName = primary.skill_type if primary != null else UNARMED_SKILL_ID
	var approved: CombatActionSet = attacker.content.approved_action_set(primary, skill_id, attacker.state.skills.mapped_skill(skill_id))
	# A source-membership witness only. The actual action is selected once later.
	return approved.action_at(0) if approved != null else attacker.content.attack_template_for(primary)
