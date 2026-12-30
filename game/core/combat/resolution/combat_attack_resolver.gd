class_name CombatAttackResolver
extends RefCounted

const UNARMED_SKILL_ID: StringName = &"unarmed"
const FORCE_SKILL_ID: StringName = &"force"


## Resolves only combatd.c::do_attack()'s hook-free ordinary core through
## damage/wound mutation and threshold observation. Scheduling, progression,
## busy mutation, relationships, post_action, and riposte are intentionally
## outside this operation.
static func resolve(
	input: CombatAttackInput,
	defender_essence: CharacterResourceState,
	defender_vitality: CharacterResourceState,
	defender_spirit: CharacterResourceState,
	random_source: CombatRandomSource,
	attacker_force: CharacterInternalResourceState = null,
	attacker_essence: CharacterResourceState = null,
	attacker_vitality: CharacterResourceState = null,
	attacker_spirit: CharacterResourceState = null,
	defender_conditions: CharacterConditionState = null,
) -> CombatAttackResult:
	if (
		input == null
		or not input.is_valid()
		or defender_essence == null
		or defender_vitality == null
		or defender_spirit == null
	):
		return CombatAttackResult.new(
			CombatAttackResult.Outcome.INVALID_SOURCE_STATE,
			CombatAttackResult.FailureStage.INVALID_ATTACK_INPUT,
		)

	var attacker: CombatAttackerSnapshot = input.attacker
	var defender: CombatDefenderSnapshot = input.defender
	var action: CombatActionDefinition = input.selected_action
	# The combat power knobs (CombatPowerRules; DECISIONS「战斗数值」): at ES2's they change nothing.
	var rules: CombatPowerRules = input.rules
	var calculation: CombatAttackCalculation = CombatAttackCalculation.new()
	var standard_force_result: StandardForceHitResult
	var vitality_current_before: int = defender_vitality.current
	var vitality_effective_before: int = defender_vitality.effective
	var mutation: CombatResourceMutationResult = _mutation_snapshot(
		false,
		false,
		0,
		0,
		vitality_current_before,
		vitality_effective_before,
		defender_vitality,
	)
	var weapon: WeaponCombatProfile = attacker.weapon_profile
	var selected_attack_skill_type: StringName = (
		weapon.skill_type if weapon != null else UNARMED_SKILL_ID
	)
	if selected_attack_skill_type != attacker.projected_attack_skill_type:
		return _finish(
			CombatAttackResult.Outcome.INVALID_SOURCE_STATE,
			CombatAttackResult.FailureStage.ATTACK_SKILL_PROJECTION_MISMATCH,
			CombatAttackResult.AuthoredPolicyKind.NONE,
			CombatAttackResult.ThresholdCandidate.NOT_OBSERVED,
			false,
			attacker,
			defender,
			action,
			calculation,
			mutation,
		)
	if (
		attacker.force_hit_policy_status == CombatHitPolicyStatus.Value.STANDARD_FORCE
		and (
			attacker.projected_force_skill_type != FORCE_SKILL_ID
			or defender.projected_force_skill_type != FORCE_SKILL_ID
		)
	):
		return _finish(
			CombatAttackResult.Outcome.INVALID_SOURCE_STATE,
			CombatAttackResult.FailureStage.FORCE_SKILL_PROJECTION_MISMATCH,
			CombatAttackResult.AuthoredPolicyKind.FORCE,
			CombatAttackResult.ThresholdCandidate.NOT_OBSERVED,
			false,
			attacker,
			defender,
			action,
			calculation,
			mutation,
			attacker.mapped_force_skill_id,
		)

	var limbs: Array[StringName] = defender.limbs()
	if limbs.is_empty():
		return _finish(
			CombatAttackResult.Outcome.INVALID_SOURCE_STATE,
			CombatAttackResult.FailureStage.INVALID_LIMB_SET,
			CombatAttackResult.AuthoredPolicyKind.NONE,
			CombatAttackResult.ThresholdCandidate.NOT_OBSERVED,
			false,
			attacker,
			defender,
			action,
			calculation,
			mutation,
		)
	if random_source == null:
		return _finish(
			CombatAttackResult.Outcome.INVALID_SOURCE_STATE,
			CombatAttackResult.FailureStage.RANDOM_SOURCE_MISSING,
			CombatAttackResult.AuthoredPolicyKind.NONE,
			CombatAttackResult.ThresholdCandidate.NOT_OBSERVED,
			false,
			attacker,
			defender,
			action,
			calculation,
			mutation,
		)

	var limb_roll: int = _draw(random_source, limbs.size(), calculation)
	if not _is_valid_draw(limb_roll, limbs.size()):
		return _invalid_draw_result(
			CombatAttackResult.FailureStage.LIMB_RANDOM_DRAW,
			attacker,
			defender,
			action,
			calculation,
			mutation,
		)
	calculation._selected_limb = limbs[limb_roll]
	calculation._reached_stage = CombatAttackCalculation.ReachedStage.LIMB_SELECTED

	calculation._attack_skill_type = selected_attack_skill_type
	var attack_power_input: CombatSkillPowerInput = CombatSkillPowerInput.new(
		attacker.living,
		attacker.effective_attack_skill_level,
		attacker.attack_usage_bonus,
		attacker.combat_experience,
		attacker.maximum_spirit,
		attacker.current_spirit,
	)
	calculation._attack_power = CombatMath.skill_power(attack_power_input, rules)
	# 战斗决策层 1B: the stance's and the move tag's lean on the attack power (0: nothing).
	# 师娘彩蛋 番坊 T2 (DECISIONS「盾娘与展翼」): a blow that counts as another kind (「展翼」: a 守)
	# aims and meets the ring as that kind; its damage leans as its move's own.
	var ring_tag: StringName = attacker.ring_tag if not attacker.ring_tag.is_empty() else action.tag
	var attack_percent: int = attacker.attack_power_percent + CombatMoveTags.attack_percent(ring_tag, defender.move_tag, rules.action_tag_bonus_percent, rules.tag_counter_percent)
	# 战斗拍数 C: the ring's verdict, recorded for the show (no number changes on it).
	if CombatMoveTags.beats(ring_tag, defender.move_tag):
		calculation._ring = 1
	elif CombatMoveTags.beats(defender.move_tag, ring_tag):
		calculation._ring = -1
	if attack_percent != 0:
		@warning_ignore("integer_division")
		calculation._attack_power += calculation._attack_power * attack_percent / 100
	if calculation._attack_power < 1:
		calculation._attack_power = 1

	var dodge_power_input: CombatSkillPowerInput = CombatSkillPowerInput.new(
		defender.living,
		defender.effective_dodge_skill_level,
		defender.defense_usage_bonus,
		defender.combat_experience,
		defender.maximum_spirit,
		defender.current_spirit,
	)
	calculation._dodge_power = CombatMath.skill_power(dodge_power_input, rules, true)
	if defender.dodge_power_percent != 0:
		@warning_ignore("integer_division")
		calculation._dodge_power += calculation._dodge_power * defender.dodge_power_percent / 100
	if calculation._dodge_power < 1:
		calculation._dodge_power = 1
	if defender.busy:
		@warning_ignore("integer_division")
		calculation._dodge_power /= 3
	# 小野兽 (DECISIONS「小野兽」): what the player's misses in a row left of its dodge and parry. Only this
	# blow's draws see it: the calculation keeps the dodge itself, by which both sides learn from
	# the blow (CombatProgressionService).
	var beast_percent: int = rules.small_beast_defense_percent(attacker.misses_in_row) if defender.small_beast else 100
	var dodge_left: int = calculation._dodge_power
	if beast_percent != 100:
		@warning_ignore("integer_division")
		dodge_left = maxi(1, dodge_left * beast_percent / 100)
	calculation._reached_stage = (
		CombatAttackCalculation.ReachedStage.ATTACK_AND_DODGE_POWER_READY
	)

	var dodge_bound: int = calculation._attack_power + dodge_left
	var dodge_roll: int = _draw(random_source, dodge_bound, calculation)
	if not _is_valid_draw(dodge_roll, dodge_bound):
		return _invalid_draw_result(
			CombatAttackResult.FailureStage.DODGE_RANDOM_DRAW,
			attacker,
			defender,
			action,
			calculation,
			mutation,
		)
	calculation._reached_stage = CombatAttackCalculation.ReachedStage.DODGE_EVALUATED
	# 留形 spoils the first paid heavy, never a riposte or a special's strike.
	# At 0 % the blow lands, whatever the draw (taken all the same).
	if (dodge_roll < dodge_left and beast_percent > 0) or (attacker.facing_image and attacker.beat_blow and action.tag == CombatMoveTags.HEAVY):
		return _finish(
			CombatAttackResult.Outcome.DODGE,
			CombatAttackResult.FailureStage.NONE,
			CombatAttackResult.AuthoredPolicyKind.NONE,
			CombatAttackResult.ThresholdCandidate.NOT_OBSERVED,
			false,
			attacker,
			defender,
			action,
			calculation,
			mutation,
		)

	# combatd.c (4): the parry skill when armed (doubled against bare hands), none bare-handed
	# against a weapon, the unarmed skill bare-handed against bare hands; the 空手对兵器 knobs
	# (CombatPowerRules.parry_power, DECISIONS「空手对兵器」) set the doubling and the none, by who
	# parries (the player, the player's foe, or neither).
	var side: CombatPowerRules.ParrySide = CombatPowerRules.parry_side(attacker.player, defender.player)
	if defender.has_primary_weapon:
		calculation._parry_power = rules.parry_power(true, weapon != null, _defense_skill_power(defender, defender.effective_parry_skill_level, rules), 0, side)
	elif weapon != null and rules.bare_parry_percent_for(side) == 0:
		calculation._parry_power = 0
	else:
		calculation._parry_power = rules.parry_power(false, weapon != null, 0, _defense_skill_power(defender, defender.effective_unarmed_skill_level, rules), side)
	var parry_percent: int = defender.parry_power_percent + CombatMoveTags.parry_percent(action.tag, rules.action_tag_bonus_percent)
	if parry_percent != 0:
		@warning_ignore("integer_division")
		calculation._parry_power += calculation._parry_power * parry_percent / 100
	if defender.busy:
		@warning_ignore("integer_division")
		calculation._parry_power /= 3
	var parries: bool = true
	if defender.small_beast:
		@warning_ignore("integer_division")
		calculation._parry_power = calculation._parry_power * rules.small_beast_parry_percent / 100 * beast_percent / 100
		parries = rules.small_beast_parry_percent > 0 and beast_percent > 0
	if calculation._parry_power < 1:
		calculation._parry_power = 1
	calculation._reached_stage = CombatAttackCalculation.ReachedStage.PARRY_POWER_READY

	var parry_bound: int = calculation._attack_power + calculation._parry_power
	var parry_roll: int = _draw(random_source, parry_bound, calculation)
	if not _is_valid_draw(parry_roll, parry_bound):
		return _invalid_draw_result(
			CombatAttackResult.FailureStage.PARRY_RANDOM_DRAW,
			attacker,
			defender,
			action,
			calculation,
			mutation,
		)
	calculation._reached_stage = CombatAttackCalculation.ReachedStage.PARRY_EVALUATED
	if parry_roll < calculation._parry_power and parries:
		return _finish(
			CombatAttackResult.Outcome.PARRY,
			CombatAttackResult.FailureStage.NONE,
			CombatAttackResult.AuthoredPolicyKind.NONE,
			CombatAttackResult.ThresholdCandidate.NOT_OBSERVED,
			false,
			attacker,
			defender,
			action,
			calculation,
			mutation,
		)

	# 空手对兵器: a bare-handed blow's weapon share (0 at ES2's knob).
	calculation._base_apply_damage = attacker.projected_apply_damage + rules.bare_damage(weapon != null, attacker.effective_attack_skill_level, attacker.trained_bare_hands)
	calculation._damage_value = calculation._base_apply_damage
	calculation._reached_stage = CombatAttackCalculation.ReachedStage.APPLY_DAMAGE_PROJECTED
	var damage_roll: int = _draw(random_source, calculation._damage_value, calculation)
	if not _is_valid_draw(damage_roll, calculation._damage_value):
		return _invalid_draw_result(
			CombatAttackResult.FailureStage.APPLY_DAMAGE_RANDOM_DRAW,
			attacker,
			defender,
			action,
			calculation,
			mutation,
		)
	@warning_ignore("integer_division")
	calculation._damage_value = (calculation._damage_value + damage_roll) / 2
	calculation._reached_stage = CombatAttackCalculation.ReachedStage.BASE_DAMAGE_READY
	if action.damage_percent != 0:
		@warning_ignore("integer_division")
		calculation._damage_value += (
			action.damage_percent * calculation._damage_value / 100
		)
	calculation._reached_stage = CombatAttackCalculation.ReachedStage.ACTION_DAMAGE_READY

	var strength_projection: CombatStrengthProjection = attacker.strength_projection
	calculation._initial_strength_bonus = CombatMath.effective_strength(strength_projection)
	calculation._final_strength_bonus = calculation._initial_strength_bonus
	calculation._reached_stage = CombatAttackCalculation.ReachedStage.INITIAL_STRENGTH_READY

	if (
		strength_projection.force_factor != 0
		and not attacker.mapped_force_skill_id.is_empty()
		# A story trial's blow struck without inner force (inner_force_percent 0): no force hook.
		and attacker.inner_force_percent > 0
	):
		if attacker_force == null:
			return _finish(
				CombatAttackResult.Outcome.INVALID_SOURCE_STATE,
				CombatAttackResult.FailureStage.FORCE_POLICY_INVALID_INPUT,
				CombatAttackResult.AuthoredPolicyKind.FORCE,
				CombatAttackResult.ThresholdCandidate.NOT_OBSERVED,
				false,
				attacker,
				defender,
				action,
				calculation,
				mutation,
				attacker.mapped_force_skill_id,
			)
		if attacker_force.current > strength_projection.force_factor:
			if attacker.force_hit_policy_status == CombatHitPolicyStatus.Value.STANDARD_FORCE:
				standard_force_result = StandardForceHitPolicy.resolve(
					StandardForceHitInput.new(
						attacker.mapped_force_skill_id,
						attacker.character_id,
						defender.character_id,
						strength_projection.force_factor,
						calculation._final_strength_bonus,
						weapon != null,
						attacker.projected_force_skill_type,
						attacker.effective_force_skill_level,
						defender.projected_force_skill_type,
						defender.effective_force_skill_level,
						defender.current_inner_force,
						defender.armor_vs_force,
					).sparing(attacker.spare_life),
					attacker_force,
					attacker_essence,
					attacker_vitality,
					attacker_spirit,
					random_source,
				)
				_append_force_rng(calculation, standard_force_result)
				if standard_force_result.outcome == StandardForceHitResult.Outcome.INVALID_SOURCE_STATE:
					return _finish(
						CombatAttackResult.Outcome.INVALID_SOURCE_STATE,
						_force_failure_stage(standard_force_result.failure_stage),
						CombatAttackResult.AuthoredPolicyKind.FORCE,
						CombatAttackResult.ThresholdCandidate.NOT_OBSERVED,
						false,
						attacker,
						defender,
						action,
						calculation,
						mutation,
						attacker.mapped_force_skill_id,
						standard_force_result,
					)
				var wound_result: CombatAttackResult = _force_hit_wound(
					attacker, defender, action, calculation, mutation, standard_force_result,
					defender_vitality, defender_conditions, random_source,
				)
				if wound_result != null:
					return wound_result
				if standard_force_result.has_numeric_contribution() and calculation._force_wound == 0:
					calculation._final_strength_bonus += _force_share(attacker, standard_force_result.numeric_contribution)
			else:
				var force_policy_result: CombatAttackResult = _policy_gate_result(
					attacker.force_hit_policy_status,
					CombatAttackResult.FailureStage.FORCE_HIT_POLICY,
					CombatAttackResult.AuthoredPolicyKind.FORCE,
					attacker.mapped_force_skill_id,
					attacker,
					defender,
					action,
					calculation,
					mutation,
				)
				if force_policy_result != null:
					return force_policy_result
	calculation._reached_stage = CombatAttackCalculation.ReachedStage.FORCE_HOOK_PASSED

	## combatd.c applies action force after the force hook but before martial.
	if action.force_percent != 0:
		@warning_ignore("integer_division")
		calculation._final_strength_bonus += (
			action.force_percent * calculation._final_strength_bonus / 100
		)
	calculation._reached_stage = CombatAttackCalculation.ReachedStage.ACTION_FORCE_READY

	if attacker.martial_hit_policy_status == CombatHitPolicyStatus.Value.MARTIAL_WOUND:
		var martial_result: CombatAttackResult = _martial_hit_wound(
			attacker, defender, action, calculation, mutation, standard_force_result, defender_vitality, random_source,
		)
		if martial_result != null:
			return martial_result
	elif not attacker.mapped_attack_skill_id.is_empty():
		var martial_policy_result: CombatAttackResult = _policy_gate_result(
			attacker.martial_hit_policy_status,
			CombatAttackResult.FailureStage.MARTIAL_HIT_POLICY,
			CombatAttackResult.AuthoredPolicyKind.MARTIAL,
			attacker.mapped_attack_skill_id,
			attacker,
			defender,
			action,
			calculation,
			mutation,
			standard_force_result,
		)
		if martial_policy_result != null:
			return martial_policy_result
	calculation._reached_stage = CombatAttackCalculation.ReachedStage.MARTIAL_HOOK_PASSED

	var terminal_policy_result: CombatAttackResult
	if weapon != null and weapon.hit_policy_status == CombatHitPolicyStatus.Value.GHOST_BANE:
		terminal_policy_result = _weapon_ghost_bane(
			weapon, attacker, defender, action, calculation, mutation, standard_force_result, defender_essence,
			attacker_essence, attacker_vitality, attacker_spirit, random_source,
		)
	elif weapon != null:
		terminal_policy_result = _policy_gate_result(
			weapon.hit_policy_status,
			CombatAttackResult.FailureStage.WEAPON_HIT_POLICY,
			CombatAttackResult.AuthoredPolicyKind.WEAPON,
			weapon.weapon_id,
			attacker,
			defender,
			action,
			calculation,
			mutation,
			standard_force_result,
		)
	elif attacker.attacker_hit_policy_status == CombatHitPolicyStatus.Value.CONDITION_ON_HIT:
		# The attacker's own hit_ob() (venomsnake.c): random(damage_bonus) > the
		# victim's apply/armor and its condition below the mark set the condition.
		var hit: NpcHitCondition = attacker.hit_condition
		var bonus: int = calculation._final_strength_bonus
		var roll: int = _draw(random_source, bonus, calculation) if bonus > 0 else 0
		if not _is_valid_draw(roll, bonus):
			return _invalid_draw_result(
				CombatAttackResult.FailureStage.ATTACKER_HIT_POLICY,
				attacker,
				defender,
				action,
				calculation,
				mutation,
				standard_force_result,
			)
		if roll > defender.armor and defender_conditions != null and not attacker.spare_life and _condition_below(defender_conditions, hit.condition_id, hit.below):
			defender_conditions.add_or_replace_duration(hit.condition_id, hit.duration)
			calculation._hit_condition_applied = true
			calculation._hit_condition = hit
	else:
		terminal_policy_result = _policy_gate_result(
			attacker.attacker_hit_policy_status,
			CombatAttackResult.FailureStage.ATTACKER_HIT_POLICY,
			CombatAttackResult.AuthoredPolicyKind.ATTACKER,
			attacker.character_id,
			attacker,
			defender,
			action,
			calculation,
			mutation,
			standard_force_result,
		)
	if terminal_policy_result != null:
		return terminal_policy_result
	calculation._reached_stage = CombatAttackCalculation.ReachedStage.TERMINAL_HOOK_PASSED

	if calculation._final_strength_bonus > 0:
		var strength_roll: int = _draw(
			random_source,
			calculation._final_strength_bonus,
			calculation,
		)
		if not _is_valid_draw(strength_roll, calculation._final_strength_bonus):
			return _invalid_draw_result(
				CombatAttackResult.FailureStage.STRENGTH_RANDOM_DRAW,
				attacker,
				defender,
				action,
				calculation,
				mutation,
				standard_force_result,
			)
		@warning_ignore("integer_division")
		calculation._damage_value += (
			(calculation._final_strength_bonus + strength_roll) / 2
		)
	if calculation._damage_value < 0:
		calculation._damage_value = 0
	# DECISIONS「姿态整记」: the stance's and the move tag's damage percents weigh the whole blow,
	# weapon and strength (an unarmed fighter's weapon share is 0: on it alone they did nothing).
	var damage_percent: int = attacker.damage_percent_bonus + CombatMoveTags.damage_percent(action.tag, defender.move_tag, rules.action_tag_bonus_percent, rules.tag_counter_percent, rules.heavy_blow_percent > 0 and attacker.beat_blow, attacker.ring_tag)
	if damage_percent != 0:
		@warning_ignore("integer_division")
		calculation._damage_value += damage_percent * calculation._damage_value / 100
	# 战斗拍数 E: a 重 the fighter paid its beats for weighs two — its whole blow, weapon and
	# strength (no draw); a riposte's or a special's 重 keeps the lean above.
	if action.tag == CombatMoveTags.HEAVY and rules.heavy_blow_percent > 0 and attacker.beat_blow:
		@warning_ignore("integer_division")
		calculation._damage_value += calculation._damage_value * rules.heavy_blow_percent / 100
	calculation._reached_stage = CombatAttackCalculation.ReachedStage.STRENGTH_DAMAGE_READY

	var defense_factor: int = defender.combat_experience
	# MODERN experience defense (CombatPowerRules): one bounded reduction, no draw, in the
	# loop's place; the loop below is combatd.c's.
	var modern_defense: bool = rules.experience_defense == CombatPowerRules.ExperienceDefense.MODERN
	while true:
		calculation._defense_factor_at_exit = defense_factor
		# random(0) is 0, so `random(f) > exp` ends the loop for any exp >= 0.
		# A negative attacker exp would loop for ever in the LPC: invalid state.
		if attacker.combat_experience < 0:
			return _finish(
				CombatAttackResult.Outcome.INVALID_SOURCE_STATE,
				CombatAttackResult.FailureStage.DEFENSE_LOOP_NEGATIVE_EXPERIENCE,
				CombatAttackResult.AuthoredPolicyKind.NONE,
				CombatAttackResult.ThresholdCandidate.NOT_OBSERVED,
				false,
				attacker,
				defender,
				action,
				calculation,
				mutation,
				&"",
				standard_force_result,
			)
		if modern_defense:
			var percent: int = rules.experience_defense_percent(attacker.combat_experience, defender.combat_experience)
			if percent > 0:
				@warning_ignore("integer_division")
				calculation._damage_value -= calculation._damage_value * percent / 100
				calculation._defense_iterations = 1
			calculation._defense_factor_at_exit = percent
			break
		var defense_roll: int = _draw(random_source, defense_factor, calculation)
		if not _is_valid_draw(defense_roll, defense_factor):
			return _invalid_draw_result(
				CombatAttackResult.FailureStage.DEFENSE_FACTOR_RANDOM_DRAW,
				attacker,
				defender,
				action,
				calculation,
				mutation,
				standard_force_result,
			)
		if defense_roll <= attacker.combat_experience:
			break
		@warning_ignore("integer_division")
		calculation._damage_value -= calculation._damage_value / 3
		@warning_ignore("integer_division")
		defense_factor /= 2
		calculation._defense_iterations += 1
	calculation._reached_stage = CombatAttackCalculation.ReachedStage.DEFENSE_LOOP_COMPLETED

	# 战斗拍数 D: a lesson's blow lands (the ring, the skeletons read it) but draws no blood.
	if attacker.harmless:
		calculation._damage_value = 0
	# A 较技榜 bout scores the same hit as a regular spar, but the blow stops short.
	if attacker.point_spar and calculation._damage_value > 0:
		calculation._point_scored = true
		calculation._damage_value = 0
	calculation._requested_damage = calculation._damage_value
	defender_vitality.apply_damage(calculation._requested_damage)
	mutation = _mutation_snapshot(
		true,
		false,
		calculation._requested_damage,
		0,
		vitality_current_before,
		vitality_effective_before,
		defender_vitality,
	)
	calculation._reached_stage = CombatAttackCalculation.ReachedStage.DAMAGE_APPLIED

	calculation._armor = defender.armor
	# A story trial's blow (spare_life) leaves no lasting wound: the kee it took comes back.
	calculation._wound_eligible = (attacker.lethal_intent or weapon != null) and not attacker.harmless and not attacker.spare_life
	calculation._reached_stage = (
		CombatAttackCalculation.ReachedStage.WOUND_ELIGIBILITY_EVALUATED
	)
	if calculation._wound_eligible:
		var wound_roll: int = _draw(
			random_source,
			calculation._requested_damage,
			calculation,
		)
		if not _is_valid_draw(wound_roll, calculation._requested_damage):
			return _finish(
				CombatAttackResult.Outcome.INVALID_SOURCE_STATE,
				CombatAttackResult.FailureStage.WOUND_RANDOM_DRAW,
				CombatAttackResult.AuthoredPolicyKind.NONE,
				CombatAttackResult.ThresholdCandidate.NOT_OBSERVED,
				false,
				attacker,
				defender,
				action,
				calculation,
				mutation,
				&"",
				standard_force_result,
			)
		calculation._wound_roll_performed = true
		if wound_roll > calculation._armor:
			calculation._wound_amount = calculation._requested_damage - calculation._armor
			defender_vitality.apply_wound(calculation._wound_amount)
			mutation = _mutation_snapshot(
				true,
				true,
				calculation._requested_damage,
				calculation._wound_amount,
				vitality_current_before,
				vitality_effective_before,
				defender_vitality,
			)
		calculation._reached_stage = CombatAttackCalculation.ReachedStage.WOUND_EVALUATED

	return _finish(
		CombatAttackResult.Outcome.HIT,
		CombatAttackResult.FailureStage.NONE,
		CombatAttackResult.AuthoredPolicyKind.NONE,
		_observe_threshold(defender_essence, defender_vitality, defender_spirit, calculation),
		calculation._requested_damage > 0,
		attacker,
		defender,
		action,
		calculation,
		mutation,
		&"",
		standard_force_result,
	)


static func _defense_skill_power(
	defender: CombatDefenderSnapshot,
	effective_level: int,
	rules: CombatPowerRules = null,
) -> int:
	return CombatMath.skill_power(
		CombatSkillPowerInput.new(
			defender.living,
			effective_level,
			defender.defense_usage_bonus,
			defender.combat_experience,
			defender.maximum_spirit,
			defender.current_spirit,
		),
		rules,
		true,
	)


static func _draw(
	random_source: CombatRandomSource,
	exclusive_upper_bound: int,
	calculation: CombatAttackCalculation,
) -> int:
	var draw: int = random_source.legacy_random(exclusive_upper_bound)
	if exclusive_upper_bound > 0:
		calculation._random_upper_bounds.append(exclusive_upper_bound)
		calculation._random_draws.append(draw)
	return draw


static func _is_valid_draw(draw: int, exclusive_upper_bound: int) -> bool:
	return exclusive_upper_bound <= 0 or (draw >= 0 and draw < exclusive_upper_bound)


## A trial's blow (inner_force_percent) takes only its share of the force hook's bonus.
static func _force_share(attacker: CombatAttackerSnapshot, contribution: int) -> int:
	@warning_ignore("integer_division")
	return contribution * attacker.inner_force_percent / 100 if contribution > 0 else contribution


## A trial's blow (spare_life) wounds nobody: what would have wounded the kee takes it instead
## (it comes back as kee does), and no condition comes of it. The one who fails falls, and wakes.
static func _wound_or_spare(attacker: CombatAttackerSnapshot, vitality: CharacterResourceState, amount: int) -> void:
	if attacker.spare_life:
		vitality.apply_damage(amount)
	else:
		vitality.apply_wound(amount)


## iceforce.c hit_ob() after ::hit_ob(): when std/force.c returned a number (not its
## reflection line) and damage_bonus plus it is above 0, random(query_skill("iceforce"))
## over that sum wounds the victim's kee by it and sets iceshock to factor / 3; the hook
## then returns its line, so the number is not added. Null unless a draw went wrong.
static func _force_hit_wound(
	attacker: CombatAttackerSnapshot,
	defender: CombatDefenderSnapshot,
	action: CombatActionDefinition,
	calculation: CombatAttackCalculation,
	mutation: CombatResourceMutationResult,
	standard_force_result: StandardForceHitResult,
	defender_vitality: CharacterResourceState,
	defender_conditions: CharacterConditionState,
	random_source: CombatRandomSource,
) -> CombatAttackResult:
	var wound: ForceHitWound = attacker.force_hit_wound
	if wound == null or standard_force_result.outcome == StandardForceHitResult.Outcome.REFLECTION:
		return null
	var foo: int = _force_share(attacker, standard_force_result.numeric_contribution) if standard_force_result.has_numeric_contribution() else 0
	var total: int = calculation._final_strength_bonus + foo
	if total <= 0:
		return null
	var level: int = attacker.mapped_force_skill_level
	var roll: int = _draw(random_source, level, calculation)
	if not _is_valid_draw(roll, level):
		return _invalid_draw_result(
			CombatAttackResult.FailureStage.FORCE_HIT_POLICY, attacker, defender, action, calculation, mutation,
			standard_force_result,
		)
	if roll > total:
		_wound_or_spare(attacker, defender_vitality, total)
		if defender_conditions != null and not attacker.spare_life:
			@warning_ignore("integer_division")
			defender_conditions.add_or_replace_duration(wound.condition_id, standard_force_result.factor / wound.factor_divisor)
		calculation._force_wound = total
		calculation._force_hit_wound = wound
	return null


## spicyclaw.c hit_ob(me, victim, damage_bonus): below the wound's at_least nothing; else
## random(damage_bonus / 2) over the victim's query_str() wounds its kee by
## (damage_bonus - at_least) / 2 and returns one of the messages (random(3)); the damage_bonus
## itself is unchanged either way (a string is not added to it).
static func _martial_hit_wound(
	attacker: CombatAttackerSnapshot,
	defender: CombatDefenderSnapshot,
	action: CombatActionDefinition,
	calculation: CombatAttackCalculation,
	mutation: CombatResourceMutationResult,
	standard_force_result: StandardForceHitResult,
	defender_vitality: CharacterResourceState,
	random_source: CombatRandomSource,
) -> CombatAttackResult:
	var wound: MartialHitWound = attacker.martial_hit_wound
	var bonus: int = calculation._final_strength_bonus
	if wound == null or bonus < wound.at_least:
		return null
	@warning_ignore("integer_division")
	var bound: int = bonus / 2
	var roll: int = _draw(random_source, bound, calculation) if bound > 0 else 0
	if not _is_valid_draw(roll, bound):
		return _invalid_draw_result(
			CombatAttackResult.FailureStage.MARTIAL_HIT_POLICY, attacker, defender, action, calculation, mutation,
			standard_force_result,
		)
	if roll <= defender.strength:
		return null
	@warning_ignore("integer_division")
	var amount: int = (bonus - wound.at_least) / 2
	if amount > 0:
		_wound_or_spare(attacker, defender_vitality, amount)
	var count: int = wound.messages.size()
	var pick: int = _draw(random_source, count, calculation)
	if not _is_valid_draw(pick, count):
		return _invalid_draw_result(
			CombatAttackResult.FailureStage.MARTIAL_HIT_POLICY, attacker, defender, action, calculation, mutation,
			standard_force_result,
		)
	calculation._martial_wound = amount
	calculation._martial_hit_wound = wound
	calculation._martial_message = wound.messages[pick]
	return null


## sword.c hit_ob(me, victim, damage_bonus) against a ghost: random(max_atman) above the
## ghost's atman / 2 wounds its gin by query_spi() and heals the wielder's gin, kee and sen by
## as much (receive_heal(): up to their eff_), returning the line; otherwise random(query_spi())
## adds to damage_bonus. Against anyone else it returns 0. random(n) with n <= 0 is 0.
static func _weapon_ghost_bane(
	weapon: WeaponCombatProfile,
	attacker: CombatAttackerSnapshot,
	defender: CombatDefenderSnapshot,
	action: CombatActionDefinition,
	calculation: CombatAttackCalculation,
	mutation: CombatResourceMutationResult,
	standard_force_result: StandardForceHitResult,
	defender_essence: CharacterResourceState,
	attacker_essence: CharacterResourceState,
	attacker_vitality: CharacterResourceState,
	attacker_spirit: CharacterResourceState,
	random_source: CombatRandomSource,
) -> CombatAttackResult:
	if defender.ghost_atman < 0:
		return null
	var bound: int = weapon.wielder_max_atman
	var roll: int = _draw(random_source, bound, calculation) if bound > 0 else 0
	if not _is_valid_draw(roll, bound):
		return _invalid_draw_result(
			CombatAttackResult.FailureStage.WEAPON_HIT_POLICY, attacker, defender, action, calculation, mutation,
			standard_force_result,
		)
	@warning_ignore("integer_division")
	var half: int = defender.ghost_atman / 2
	if roll > half:
		var amount: int = weapon.wielder_spirituality
		defender_essence.apply_wound(amount)
		for resource: CharacterResourceState in [attacker_essence, attacker_vitality, attacker_spirit]:
			if resource != null:
				resource.heal(amount)
		calculation._weapon_bane = weapon.ghost_bane
		calculation._weapon_bane_amount = amount
		return null
	var spirit: int = weapon.wielder_spirituality
	var bonus: int = _draw(random_source, spirit, calculation) if spirit > 0 else 0
	if not _is_valid_draw(bonus, spirit):
		return _invalid_draw_result(
			CombatAttackResult.FailureStage.WEAPON_HIT_POLICY, attacker, defender, action, calculation, mutation,
			standard_force_result,
		)
	calculation._final_strength_bonus += bonus
	return null


static func _observe_threshold(
	essence: CharacterResourceState,
	vitality: CharacterResourceState,
	spirit: CharacterResourceState,
	calculation: CombatAttackCalculation,
) -> int:
	calculation._reached_stage = CombatAttackCalculation.ReachedStage.THRESHOLD_OBSERVED
	if (
		essence.is_death_threshold_reached()
		or vitality.is_death_threshold_reached()
		or spirit.is_death_threshold_reached()
	):
		return CombatAttackResult.ThresholdCandidate.DEATH
	if (
		essence.is_unconscious_threshold_reached()
		or vitality.is_unconscious_threshold_reached()
		or spirit.is_unconscious_threshold_reached()
	):
		return CombatAttackResult.ThresholdCandidate.UNCONSCIOUS
	return CombatAttackResult.ThresholdCandidate.NONE


static func _mutation_snapshot(
	damage_completed: bool,
	wound_completed: bool,
	requested_damage: int,
	requested_wound: int,
	current_before: int,
	effective_before: int,
	vitality: CharacterResourceState,
) -> CombatResourceMutationResult:
	return CombatResourceMutationResult.new(
		damage_completed,
		wound_completed,
		requested_damage,
		requested_wound,
		current_before,
		effective_before,
		vitality.current,
		vitality.effective,
	)


## query_condition(id) < below; absent is 0. A payload that is not a duration (a
## mapping in ES2) cannot be compared: no.
static func _condition_below(conditions: CharacterConditionState, condition_id: StringName, below: int) -> bool:
	if not conditions.has_condition(condition_id):
		return 0 < below
	var duration: DurationConditionPayload = conditions.get_condition(condition_id) as DurationConditionPayload
	return duration != null and duration.remaining < below


static func _invalid_draw_result(
	stage: int,
	attacker: CombatAttackerSnapshot,
	defender: CombatDefenderSnapshot,
	action: CombatActionDefinition,
	calculation: CombatAttackCalculation,
	mutation: CombatResourceMutationResult,
	standard_force_result: StandardForceHitResult = null,
) -> CombatAttackResult:
	return _finish(
		CombatAttackResult.Outcome.INVALID_SOURCE_STATE,
		stage,
		CombatAttackResult.AuthoredPolicyKind.NONE,
		CombatAttackResult.ThresholdCandidate.NOT_OBSERVED,
		false,
		attacker,
		defender,
		action,
		calculation,
		mutation,
		&"",
		standard_force_result,
	)


static func _policy_gate_result(
	policy_status: int,
	stage: int,
	policy_kind: int,
	policy_id: StringName,
	attacker: CombatAttackerSnapshot,
	defender: CombatDefenderSnapshot,
	action: CombatActionDefinition,
	calculation: CombatAttackCalculation,
	mutation: CombatResourceMutationResult,
	standard_force_result: StandardForceHitResult = null,
) -> CombatAttackResult:
	if policy_status == CombatHitPolicyStatus.Value.PROVEN_NO_AUTHORED_EFFECT:
		return null
	var outcome: int = CombatAttackResult.Outcome.AUTHORED_HIT_POLICY_UNAVAILABLE
	if policy_status == CombatHitPolicyStatus.Value.DRIVER_AMBIGUITY:
		outcome = CombatAttackResult.Outcome.HIT_POLICY_DISPATCH_AMBIGUOUS
	return _finish(
		outcome,
		stage,
		policy_kind,
		CombatAttackResult.ThresholdCandidate.NOT_OBSERVED,
		false,
		attacker,
		defender,
		action,
		calculation,
		mutation,
		policy_id,
		standard_force_result,
	)


static func _finish(
	outcome: int,
	failure_stage: int,
	policy_kind: int,
	threshold: int,
	interrupt_requested: bool,
	attacker: CombatAttackerSnapshot,
	defender: CombatDefenderSnapshot,
	action: CombatActionDefinition,
	calculation: CombatAttackCalculation,
	mutation: CombatResourceMutationResult,
	policy_id: StringName = &"",
	standard_force_result: StandardForceHitResult = null,
) -> CombatAttackResult:
	return CombatAttackResult.new(
		outcome,
		failure_stage,
		policy_kind,
		policy_id,
		threshold,
		attacker.character_id,
		defender.character_id,
		action.action_id,
		interrupt_requested,
		calculation,
		mutation,
		standard_force_result,
	)


static func _append_force_rng(
	calculation: CombatAttackCalculation,
	force_result: StandardForceHitResult,
) -> void:
	calculation._random_upper_bounds.append_array(force_result.random_upper_bounds())
	calculation._random_draws.append_array(force_result.random_draws())


static func _force_failure_stage(policy_stage: int) -> int:
	match policy_stage:
		StandardForceHitResult.FailureStage.REFLECTION_RANDOM_DRAW:
			return CombatAttackResult.FailureStage.FORCE_REFLECTION_RANDOM_DRAW
		StandardForceHitResult.FailureStage.NORMAL_RANDOM_DRAW:
			return CombatAttackResult.FailureStage.FORCE_NORMAL_RANDOM_DRAW
		_:
			return CombatAttackResult.FailureStage.FORCE_POLICY_INVALID_INPUT
