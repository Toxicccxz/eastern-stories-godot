class_name CombatDefenderSnapshot
extends RefCounted

var _character_id: StringName
var _living: bool
var _busy: bool
var _combat_experience: int
var _current_spirit: int
var _maximum_spirit: int
var _effective_dodge_skill_level: int
var _effective_parry_skill_level: int
var _effective_unarmed_skill_level: int
var _defense_usage_bonus: int
var _armor: int
var _has_primary_weapon: bool
var _limbs: Array[StringName] = []
var _projected_force_skill_type: StringName
var _effective_force_skill_level: int
var _current_inner_force: int
var _armor_vs_force: int
var _strength: int
## A ghost's query("atman") (is_ghost(): WeaponGhostBane reads it); -1 for anyone else.
var ghost_atman: int = -1
## 战斗决策层 1B (CombatRoundModifiers): the stance's and a 守 move's percents on the dodge
## and parry power, and the tag of the move held this round (the counter ring reads it).
var dodge_power_percent: int = 0
var parry_power_percent: int = 0
var move_tag: StringName = &""
## 空手对兵器 (DECISIONS「空手对兵器」): the defender is the player's trained bare hands — no weapon
## in hand and a fist art enabled on unarmed (the forecast reads it).
var trained_bare_hands: bool = false
## 空手对兵器: the defender is the player (the bare-hand parry knobs apply to this blow).
var player: bool = false
## 小野兽 (DECISIONS「小野兽」): a rat, a dog, a bird (NpcAuthoredCombatFacts.small_beast): the small_beast_*
## knobs apply to this blow.
var small_beast: bool = false

var character_id: StringName:
	get:
		return _character_id
var living: bool:
	get:
		return _living
var busy: bool:
	get:
		return _busy
var combat_experience: int:
	get:
		return _combat_experience
var current_spirit: int:
	get:
		return _current_spirit
var maximum_spirit: int:
	get:
		return _maximum_spirit
var effective_dodge_skill_level: int:
	get:
		return _effective_dodge_skill_level
var effective_parry_skill_level: int:
	get:
		return _effective_parry_skill_level
var effective_unarmed_skill_level: int:
	get:
		return _effective_unarmed_skill_level
var defense_usage_bonus: int:
	get:
		return _defense_usage_bonus
var armor: int:
	get:
		return _armor
var has_primary_weapon: bool:
	get:
		return _has_primary_weapon
var projected_force_skill_type: StringName:
	get:
		return _projected_force_skill_type
var effective_force_skill_level: int:
	get:
		return _effective_force_skill_level
var current_inner_force: int:
	get:
		return _current_inner_force
var armor_vs_force: int:
	get:
		return _armor_vs_force
## query_str() (feature/attribute.c): what spicyclaw.c's hit_ob() measures its roll against.
var strength: int:
	get:
		return _strength


func _init(
	p_character_id: StringName = &"",
	p_living: bool = true,
	p_busy: bool = false,
	p_combat_experience: int = 0,
	p_current_spirit: int = 0,
	p_maximum_spirit: int = 0,
	p_effective_dodge_skill_level: int = 0,
	p_effective_parry_skill_level: int = 0,
	p_effective_unarmed_skill_level: int = 0,
	p_defense_usage_bonus: int = 0,
	p_armor: int = 0,
	p_has_primary_weapon: bool = false,
	p_limbs: Array[StringName] = [],
	p_projected_force_skill_type: StringName = &"force",
	p_effective_force_skill_level: int = 0,
	p_current_inner_force: int = 0,
	p_armor_vs_force: int = 0,
	p_strength: int = 0,
) -> void:
	_character_id = p_character_id
	_living = p_living
	_busy = p_busy
	_combat_experience = p_combat_experience
	_current_spirit = p_current_spirit
	_maximum_spirit = p_maximum_spirit
	_effective_dodge_skill_level = p_effective_dodge_skill_level
	_effective_parry_skill_level = p_effective_parry_skill_level
	_effective_unarmed_skill_level = p_effective_unarmed_skill_level
	_defense_usage_bonus = p_defense_usage_bonus
	_armor = p_armor
	_has_primary_weapon = p_has_primary_weapon
	_limbs = p_limbs.duplicate()
	_projected_force_skill_type = p_projected_force_skill_type
	_effective_force_skill_level = p_effective_force_skill_level
	_current_inner_force = p_current_inner_force
	_armor_vs_force = p_armor_vs_force
	_strength = p_strength


func limbs() -> Array[StringName]:
	return _limbs.duplicate()


func is_valid() -> bool:
	return not _character_id.is_empty() and not _projected_force_skill_type.is_empty()


func duplicate_snapshot() -> CombatDefenderSnapshot:
	var copy: CombatDefenderSnapshot = _copy()
	copy.dodge_power_percent = dodge_power_percent
	copy.parry_power_percent = parry_power_percent
	copy.move_tag = move_tag
	copy.trained_bare_hands = trained_bare_hands
	copy.player = player
	copy.small_beast = small_beast
	return copy


func _copy() -> CombatDefenderSnapshot:
	var copy := CombatDefenderSnapshot.new(
		_character_id,
		_living,
		_busy,
		_combat_experience,
		_current_spirit,
		_maximum_spirit,
		_effective_dodge_skill_level,
		_effective_parry_skill_level,
		_effective_unarmed_skill_level,
		_defense_usage_bonus,
		_armor,
		_has_primary_weapon,
		_limbs,
		_projected_force_skill_type,
		_effective_force_skill_level,
		_current_inner_force,
		_armor_vs_force,
		_strength,
	)
	copy.ghost_atman = ghost_atman
	return copy
