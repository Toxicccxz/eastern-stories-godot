class_name CombatAttackerSnapshot
extends RefCounted

var _character_id: StringName
var _living: bool
var _combat_experience: int
var _current_spirit: int
var _maximum_spirit: int
var _projected_attack_skill_type: StringName
var _effective_attack_skill_level: int
var _attack_usage_bonus: int
var _projected_apply_damage: int
var _strength_projection: CombatStrengthProjection
var _lethal_intent: bool
## 战斗拍数 D: the blow is a lesson's — it may land, but takes no kee and leaves no wound.
var harmless: bool = false
## A story trial's blow (CombatRoundModifiers.inner_force_percent / spare_life).
var inner_force_percent: int = 100
var spare_life: bool = false
var point_spar: bool = false
var _mapped_force_skill_id: StringName
var _force_hit_policy_status: int
var _mapped_attack_skill_id: StringName
var _martial_hit_policy_status: int
var _attacker_hit_policy_status: int
var _weapon_profile: WeaponCombatProfile
var _projected_force_skill_type: StringName
var _effective_force_skill_level: int
var _hit_condition: NpcHitCondition
var _force_hit_wound: ForceHitWound
var _mapped_force_skill_level: int
var _martial_hit_wound: MartialHitWound
## 战斗决策层 1B (CombatRoundModifiers): the stance's and the tag's percents on the attack
## power and the damage, applied at combatd.c's percent sites; 0 changes nothing.
var attack_power_percent: int = 0
var damage_percent_bonus: int = 0
## 战斗拍数 E: the blow is the beat's own (the move the fighter paid its beats for), so a 重 weighs
## two beats (CombatPowerRules.heavy_blow_percent); a riposte's or a special's blow does not.
var beat_blow: bool = false
## 小野兽 (DECISIONS「小野兽」): how many of the player's own blows missed in a row before this one (0 on
## anyone else's, a riposte's, a special's); CombatPowerRules.small_beast_defense_percent() reads it.
var misses_in_row: int = 0
var facing_image: bool = false
## 师娘彩蛋 番坊 T2 (DECISIONS「盾娘与展翼」): the kind the blow counts as on the counter ring and for
## its attack power (CombatRoundModifiers.Fighter.ring_tag), its damage leaning as its move's own;
## &"": its move's.
var ring_tag: StringName = &""
## 空手对兵器 (DECISIONS「空手对兵器」): the blow is the player's trained bare hands — no weapon in
## hand and a fist art enabled on unarmed — so it carries CombatPowerRules.bare_damage().
var trained_bare_hands: bool = false
## 空手对兵器: the attacker is the player (the bare-hand parry knobs apply to this blow).
var player: bool = false

var character_id: StringName:
	get:
		return _character_id
var living: bool:
	get:
		return _living
var combat_experience: int:
	get:
		return _combat_experience
var current_spirit: int:
	get:
		return _current_spirit
var maximum_spirit: int:
	get:
		return _maximum_spirit
var projected_attack_skill_type: StringName:
	get:
		return _projected_attack_skill_type
var effective_attack_skill_level: int:
	get:
		return _effective_attack_skill_level
var attack_usage_bonus: int:
	get:
		return _attack_usage_bonus
var projected_apply_damage: int:
	get:
		return _projected_apply_damage
var strength_projection: CombatStrengthProjection:
	get:
		return _strength_projection.duplicate_snapshot()
var lethal_intent: bool:
	get:
		return _lethal_intent
var mapped_force_skill_id: StringName:
	get:
		return _mapped_force_skill_id
var force_hit_policy_status: int:
	get:
		return _force_hit_policy_status
var mapped_attack_skill_id: StringName:
	get:
		return _mapped_attack_skill_id
var martial_hit_policy_status: int:
	get:
		return _martial_hit_policy_status
## The attacker's own hit_ob() when attacker_hit_policy_status is CONDITION_ON_HIT.
var hit_condition: NpcHitCondition:
	get:
		return _hit_condition
## The mapped force's hit_ob() after std/force.c's (iceforce.c), or null.
var force_hit_wound: ForceHitWound:
	get:
		return _force_hit_wound
## query_skill() of the mapped force skill itself (iceforce.c's random(query_skill("iceforce"))).
var mapped_force_skill_level: int:
	get:
		return _mapped_force_skill_level
## The mapped martial art's hit_ob() when martial_hit_policy_status is MARTIAL_WOUND.
var martial_hit_wound: MartialHitWound:
	get:
		return _martial_hit_wound
var attacker_hit_policy_status: int:
	get:
		return _attacker_hit_policy_status
var weapon_profile: WeaponCombatProfile:
	get:
		return _weapon_profile.duplicate_snapshot() if _weapon_profile != null else null
var has_weapon: bool:
	get:
		return _weapon_profile != null
var projected_force_skill_type: StringName:
	get:
		return _projected_force_skill_type
var effective_force_skill_level: int:
	get:
		return _effective_force_skill_level


func _init(
	p_character_id: StringName = &"",
	p_living: bool = true,
	p_combat_experience: int = 0,
	p_current_spirit: int = 0,
	p_maximum_spirit: int = 0,
	p_projected_attack_skill_type: StringName = &"unarmed",
	p_effective_attack_skill_level: int = 0,
	p_attack_usage_bonus: int = 0,
	p_projected_apply_damage: int = 0,
	p_strength_projection: CombatStrengthProjection = null,
	p_lethal_intent: bool = false,
	p_mapped_force_skill_id: StringName = &"",
	p_force_hit_policy_status: int = CombatHitPolicyStatus.Value.NOT_APPLICABLE,
	p_mapped_attack_skill_id: StringName = &"",
	p_martial_hit_policy_status: int = CombatHitPolicyStatus.Value.NOT_APPLICABLE,
	p_attacker_hit_policy_status: int = CombatHitPolicyStatus.Value.NOT_APPLICABLE,
	p_weapon_profile: WeaponCombatProfile = null,
	p_projected_force_skill_type: StringName = &"force",
	p_effective_force_skill_level: int = 0,
	p_hit_condition: NpcHitCondition = null,
	p_force_hit_wound: ForceHitWound = null,
	p_mapped_force_skill_level: int = 0,
	p_martial_hit_wound: MartialHitWound = null,
) -> void:
	_character_id = p_character_id
	_living = p_living
	_combat_experience = p_combat_experience
	_current_spirit = p_current_spirit
	_maximum_spirit = p_maximum_spirit
	_projected_attack_skill_type = p_projected_attack_skill_type
	_effective_attack_skill_level = p_effective_attack_skill_level
	_attack_usage_bonus = p_attack_usage_bonus
	_projected_apply_damage = p_projected_apply_damage
	_strength_projection = (
		p_strength_projection.duplicate_snapshot()
		if p_strength_projection != null
		else CombatStrengthProjection.new()
	)
	_lethal_intent = p_lethal_intent
	_mapped_force_skill_id = p_mapped_force_skill_id
	_force_hit_policy_status = p_force_hit_policy_status
	_mapped_attack_skill_id = p_mapped_attack_skill_id
	_martial_hit_policy_status = p_martial_hit_policy_status
	_attacker_hit_policy_status = p_attacker_hit_policy_status
	_weapon_profile = (
		p_weapon_profile.duplicate_snapshot() if p_weapon_profile != null else null
	)
	_projected_force_skill_type = p_projected_force_skill_type
	_effective_force_skill_level = p_effective_force_skill_level
	_hit_condition = p_hit_condition
	_force_hit_wound = p_force_hit_wound
	_mapped_force_skill_level = p_mapped_force_skill_level
	_martial_hit_wound = p_martial_hit_wound


func is_valid() -> bool:
	return (
		not _character_id.is_empty()
		and not _projected_attack_skill_type.is_empty()
		and not _projected_force_skill_type.is_empty()
		and CombatHitPolicyStatus.is_valid(_force_hit_policy_status)
		and CombatHitPolicyStatus.is_non_force_valid(_martial_hit_policy_status)
		and CombatHitPolicyStatus.is_non_force_valid(_attacker_hit_policy_status)
		and (_mapped_force_skill_id.is_empty())
		== (_force_hit_policy_status == CombatHitPolicyStatus.Value.NOT_APPLICABLE)
		and (_mapped_attack_skill_id.is_empty())
		== (_martial_hit_policy_status == CombatHitPolicyStatus.Value.NOT_APPLICABLE)
		and (
			_weapon_profile != null
			or _attacker_hit_policy_status != CombatHitPolicyStatus.Value.NOT_APPLICABLE
		)
		and (_weapon_profile == null or _weapon_profile.is_valid())
		and (_attacker_hit_policy_status == CombatHitPolicyStatus.Value.CONDITION_ON_HIT) == (_hit_condition != null)
		and (_force_hit_wound == null or _force_hit_policy_status == CombatHitPolicyStatus.Value.STANDARD_FORCE)
		and (_martial_hit_policy_status == CombatHitPolicyStatus.Value.MARTIAL_WOUND) == (_martial_hit_wound != null)
	)


func duplicate_snapshot() -> CombatAttackerSnapshot:
	var copy: CombatAttackerSnapshot = _copy()
	copy.attack_power_percent = attack_power_percent
	copy.damage_percent_bonus = damage_percent_bonus
	copy.beat_blow = beat_blow
	copy.misses_in_row = misses_in_row
	copy.facing_image = facing_image
	copy.ring_tag = ring_tag
	return copy


func _copy() -> CombatAttackerSnapshot:
	var copied: CombatAttackerSnapshot = _copy_fields()
	copied.harmless = harmless
	copied.inner_force_percent = inner_force_percent
	copied.spare_life = spare_life
	copied.point_spar = point_spar
	copied.trained_bare_hands = trained_bare_hands
	copied.player = player
	return copied


func _copy_fields() -> CombatAttackerSnapshot:
	return CombatAttackerSnapshot.new(
		_character_id,
		_living,
		_combat_experience,
		_current_spirit,
		_maximum_spirit,
		_projected_attack_skill_type,
		_effective_attack_skill_level,
		_attack_usage_bonus,
		_projected_apply_damage,
		_strength_projection,
		_lethal_intent,
		_mapped_force_skill_id,
		_force_hit_policy_status,
		_mapped_attack_skill_id,
		_martial_hit_policy_status,
		_attacker_hit_policy_status,
		_weapon_profile,
		_projected_force_skill_type,
		_effective_force_skill_level,
		_hit_condition,
		_force_hit_wound,
		_mapped_force_skill_level,
		_martial_hit_wound,
	)
