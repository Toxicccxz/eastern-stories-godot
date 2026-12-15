class_name CombatAttackCalculation
extends RefCounted

enum ReachedStage {
	NONE,
	LIMB_SELECTED,
	ATTACK_AND_DODGE_POWER_READY,
	DODGE_EVALUATED,
	PARRY_POWER_READY,
	PARRY_EVALUATED,
	APPLY_DAMAGE_PROJECTED,
	BASE_DAMAGE_READY,
	ACTION_DAMAGE_READY,
	INITIAL_STRENGTH_READY,
	FORCE_HOOK_PASSED,
	ACTION_FORCE_READY,
	MARTIAL_HOOK_PASSED,
	TERMINAL_HOOK_PASSED,
	STRENGTH_DAMAGE_READY,
	DEFENSE_LOOP_COMPLETED,
	DAMAGE_APPLIED,
	WOUND_ELIGIBILITY_EVALUATED,
	WOUND_EVALUATED,
	THRESHOLD_OBSERVED,
}

var _reached_stage: int = ReachedStage.NONE
var _selected_limb: StringName
var _attack_skill_type: StringName
var _attack_power: int
var _dodge_power: int
var _parry_power: int
var _base_apply_damage: int
var _damage_value: int
var _initial_strength_bonus: int
var _final_strength_bonus: int
var _requested_damage: int
var _point_scored: bool = false
var _armor: int
var _defense_iterations: int
var _defense_factor_at_exit: int
var _wound_eligible: bool
var _wound_roll_performed: bool
var _wound_amount: int
var _hit_condition_applied: bool = false
var _hit_condition: NpcHitCondition
var _force_wound: int = 0
var _force_hit_wound: ForceHitWound
var _martial_wound: int = 0
var _martial_hit_wound: MartialHitWound
var _martial_message: String = ""
var _weapon_bane: WeaponGhostBane
var _weapon_bane_amount: int = 0
var _random_upper_bounds: Array[int] = []
var _random_draws: Array[int] = []
## 战斗拍数 C: the counter ring's verdict on this blow (CombatMoveTags.beats): 1 the move
## counters the defender's, -1 the defender's counters it, 0 neither (or no tags).
var _ring: int = 0

var selected_limb: StringName:
	get:
		return _selected_limb
var attack_skill_type: StringName:
	get:
		return _attack_skill_type
var attack_power: int:
	get:
		return _attack_power
var dodge_power: int:
	get:
		return _dodge_power
var parry_power: int:
	get:
		return _parry_power
var base_apply_damage: int:
	get:
		return _base_apply_damage
var damage_value: int:
	get:
		return _damage_value
var initial_strength_bonus: int:
	get:
		return _initial_strength_bonus
var final_strength_bonus: int:
	get:
		return _final_strength_bonus
var point_scored: bool:
	get:
		return _point_scored
var requested_damage: int:
	get:
		return _requested_damage
var armor: int:
	get:
		return _armor
var defense_iterations: int:
	get:
		return _defense_iterations
var defense_factor_at_exit: int:
	get:
		return _defense_factor_at_exit
var wound_eligible: bool:
	get:
		return _wound_eligible
var wound_roll_performed: bool:
	get:
		return _wound_roll_performed
var wound_amount: int:
	get:
		return _wound_amount
## The attacker's hit_ob() set its condition on the victim (NpcHitCondition).
var hit_condition_applied: bool:
	get:
		return _hit_condition_applied
## The hit_ob() that set it (its message is told to the victim), or null.
var hit_condition: NpcHitCondition:
	get:
		return _hit_condition
## The kee the mapped force's hit_ob() wounded the victim by (iceforce.c), 0 when it did not.
var force_wound: int:
	get:
		return _force_wound
## The ForceHitWound that did it (its message joins the blow's lines), or null.
var force_hit_wound: ForceHitWound:
	get:
		return _force_hit_wound
## The kee the mapped martial art's hit_ob() wounded the victim by (spicyclaw.c), 0 when it
## did not.
var martial_wound: int:
	get:
		return _martial_wound
## The MartialHitWound that cracked a bone, or null.
var martial_hit_wound: MartialHitWound:
	get:
		return _martial_hit_wound
## The line its hit_ob() returned (one of its messages, drawn), "" when it returned 0.
var martial_message: String:
	get:
		return _martial_message
## The weapon's hit_ob() against a ghost that returned its line (咒剑王禅), or null.
var weapon_bane: WeaponGhostBane:
	get:
		return _weapon_bane
## The gin it took from the ghost and gave back to its wielder (query_spi()), 0 when none.
var weapon_bane_amount: int:
	get:
		return _weapon_bane_amount
var reached_stage: int:
	get:
		return _reached_stage
var ring: int:
	get:
		return _ring


func has_reached(stage: int) -> bool:
	if stage == ReachedStage.WOUND_EVALUATED:
		return _wound_roll_performed
	return stage >= ReachedStage.NONE and stage <= _reached_stage


func random_upper_bounds() -> Array[int]:
	return _random_upper_bounds.duplicate()


func random_draws() -> Array[int]:
	return _random_draws.duplicate()


func duplicate_snapshot() -> CombatAttackCalculation:
	var copy: CombatAttackCalculation = CombatAttackCalculation.new()
	copy._reached_stage = _reached_stage
	copy._selected_limb = _selected_limb
	copy._attack_skill_type = _attack_skill_type
	copy._attack_power = _attack_power
	copy._dodge_power = _dodge_power
	copy._parry_power = _parry_power
	copy._base_apply_damage = _base_apply_damage
	copy._damage_value = _damage_value
	copy._initial_strength_bonus = _initial_strength_bonus
	copy._final_strength_bonus = _final_strength_bonus
	copy._requested_damage = _requested_damage
	copy._point_scored = _point_scored
	copy._armor = _armor
	copy._defense_iterations = _defense_iterations
	copy._defense_factor_at_exit = _defense_factor_at_exit
	copy._wound_eligible = _wound_eligible
	copy._wound_roll_performed = _wound_roll_performed
	copy._wound_amount = _wound_amount
	copy._hit_condition_applied = _hit_condition_applied
	copy._hit_condition = _hit_condition
	copy._force_wound = _force_wound
	copy._force_hit_wound = _force_hit_wound
	copy._martial_wound = _martial_wound
	copy._martial_hit_wound = _martial_hit_wound
	copy._martial_message = _martial_message
	copy._weapon_bane = _weapon_bane
	copy._weapon_bane_amount = _weapon_bane_amount
	copy._random_upper_bounds = _random_upper_bounds.duplicate()
	copy._random_draws = _random_draws.duplicate()
	copy._ring = _ring
	return copy
