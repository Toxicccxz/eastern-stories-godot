class_name SkillLearnPolicyRegistry
extends RefCounted

const SkillIdsType := preload("res://core/skills/skill_ids.gd")
const SkillLearnPolicyType := preload("res://core/learning/skill_learn_policy.gd")
const PolicyResultType := preload("res://core/learning/skill_learn_policy_result.gd")
const DefaultPolicyType := preload("res://core/learning/default_skill_learn_policy.gd")
const DependencyPolicyType := preload(
	"res://core/learning/dependency_unavailable_skill_learn_policy.gd"
)
const MinimumInnerForcePolicyType := preload(
	"res://core/learning/minimum_inner_force_skill_learn_policy.gd"
)
const MaximumBellicosityPolicyType := preload(
	"res://core/learning/maximum_bellicosity_skill_learn_policy.gd"
)
const ScaledBellicosityPolicyType := preload(
	"res://core/learning/scaled_bellicosity_skill_learn_policy.gd"
)
const StrengthForcePolicyType := preload(
	"res://core/learning/strength_force_skill_learn_policy.gd"
)
const ScaledMaximumManaPolicyType := preload(
	"res://core/learning/scaled_maximum_mana_skill_learn_policy.gd"
)
const MinimumRawSkillPolicyType := preload(
	"res://core/learning/minimum_raw_skill_learn_policy.gd"
)
const MinimumEffectivePolicyType := preload(
	"res://core/learning/minimum_effective_skill_learn_policy.gd"
)
const MinimumEffectiveRatioPolicyType := preload(
	"res://core/learning/minimum_effective_skill_ratio_learn_policy.gd"
)
const StrictlyGreaterEffectivePolicyType := preload(
	"res://core/learning/strictly_greater_effective_skill_learn_policy.gd"
)
const RequiredMappedPolicyType := preload(
	"res://core/learning/required_mapped_skill_learn_policy.gd"
)
const OrderedPolicyType := preload("res://core/learning/ordered_skill_learn_policy.gd")
const BothWeaponRefsEmptyPolicyType := preload(
	"res://core/learning/require_both_weapon_refs_empty_skill_learn_policy.gd"
)
const PrimaryWeaponSkillTypePolicyType := preload(
	"res://core/learning/require_primary_weapon_skill_type_skill_learn_policy.gd"
)
const RequiredGenderPolicyType := preload(
	"res://core/learning/required_gender_skill_learn_policy.gd"
)
const MinimumBaseSpiritualityPolicyType := preload(
	"res://core/learning/minimum_base_spirituality_skill_learn_policy.gd"
)
const CharacterStateType := preload("res://core/characters/character_state.gd")

var _policies: Dictionary[StringName, SkillLearnPolicyType] = {}
## Native (请教一页 一; DECISIONS「跟师父学不看手里拿什么」; pacing teacher_lends_hand): set before
## the policies are registered, valid_learn()'s two checks of what the hands hold (a weapon of the
## skill's kind, or none at all) are left out of them: beside a teacher the hands are lent what
## the lesson wants. False: ES2's checks.
var hands_lent: bool = false

## The known rules, built once each: the rules hold no state.
static var _known: Dictionary[bool, SkillLearnPolicyRegistry] = {}


## Every skill's valid_learn(): ES2's, or with `lent` as a teacher asks them where he lends a hand.
## Shared: nothing is registered on what this returns.
static func known(lent: bool = false) -> SkillLearnPolicyRegistry:
	if not _known.has(lent):
		var registry := SkillLearnPolicyRegistry.new()
		registry.hands_lent = lent
		registry.register_known_legacy_policies()
		_known[lent] = registry
	return _known[lent]


func register_policy(policy: SkillLearnPolicyType) -> void:
	_policies[policy.skill_id] = policy


func has_policy(skill_id: StringName) -> bool:
	return _policies.has(skill_id)


func policy_for(skill_id: StringName) -> SkillLearnPolicyType:
	return _policies.get(skill_id)


func registered_count() -> int:
	return _policies.size()


## Explicit registry for all 45 active daemon/skill valid_learn() overrides.
func register_active_legacy_policies() -> void:
	_policies.clear()
	_register_always_allowed()
	_register_existing_state_policies()
	_register_equipment_backed_policies()
	_register_gender_backed_policies()
	_register_deferred_policies()


## Complete known active daemon/skill inventory: the 45 explicit overrides
## plus the 25 definitions that inherit std/skill.c's permissive default (and the native 关北马刀, 铁盾剑法, 鬼笠刀法).
## Unknown IDs remain unregistered and are never guessed to be allowed.
func register_known_legacy_policies() -> void:
	register_active_legacy_policies()
	_register_inherited_default_policies()


func _register_inherited_default_policies() -> void:
	var skill_ids: Array[StringName] = [
		SkillIdsType.AXE,
		SkillIdsType.BLADE,
		SkillIdsType.CHANTING,
		SkillIdsType.DAGGER,
		SkillIdsType.DODGE,
		SkillIdsType.FORK,
		SkillIdsType.HAMMER,
		SkillIdsType.INSTRUMENTS,
		SkillIdsType.IRON_CLOTH,
		SkillIdsType.LITERATE,
		SkillIdsType.MAGIC,
		SkillIdsType.MOVE,
		SkillIdsType.MUSIC,
		SkillIdsType.PARRY,
		SkillIdsType.PERCEPTION,
		SkillIdsType.SPELLS,
		SkillIdsType.SPIDER_ARRAY,
		SkillIdsType.STAFF,
		SkillIdsType.STEALING,
		SkillIdsType.SWORD,
		SkillIdsType.TAO_MYSTERY,
		SkillIdsType.THROWING,
		SkillIdsType.UNARMED,
		SkillIdsType.WHIP,
		SkillIdsType.YIRONG,
		# Native (关北 D): 关北马刀, read from 郭承's manual by anyone (owner Q3: no 拜师), std/skill.c's default.
		SkillIdsType.GUANBEI_SABER,
		# Native (番坊 D): 铁盾剑法 and 鬼笠刀法; their own rules (a shield worn, the other hall's
		# marks) are the skills' `learn` data, judged by LearnService.authored_refusal().
		SkillIdsType.SHIELD_SWORD,
		SkillIdsType.GHOST_HAT_SWORD,
		# Native (第九章 E): 禁中刀, read from 冯策's manual by anyone, std/skill.c's default (as 关北马刀).
		SkillIdsType.PALACE_BLADE,
	]
	for skill_id: StringName in skill_ids:
		register_policy(DefaultPolicyType.new(skill_id))


func _register_always_allowed() -> void:
	var skill_ids: Array[StringName] = [
		SkillIdsType.BOLOMIDUO,
		SkillIdsType.FONXAN_FORCE,
		SkillIdsType.FORCE,
		SkillIdsType.ICEFORCE,
		SkillIdsType.JIN_GANG,
		SkillIdsType.JUECHEN_FORCE,
		SkillIdsType.MYSTFORCE,
		SkillIdsType.PYROBAT_STEPS,
		SkillIdsType.QIDAOFORCE,
		SkillIdsType.SERPENTFORCE,
		SkillIdsType.SHORTSONG_BLADE,
		SkillIdsType.SNOWSHADE_FORCE,
		SkillIdsType.SPRING_BLADE,
	]
	for skill_id: StringName in skill_ids:
		register_policy(DefaultPolicyType.new(skill_id))


func _register_existing_state_policies() -> void:
	register_policy(MaximumBellicosityPolicyType.new(SkillIdsType.BUDDHISM, 100))
	register_policy(
		ScaledBellicosityPolicyType.new(
			SkillIdsType.CELESTIAL,
			SkillIdsType.CELESTIAL,
			50,
		)
	)
	for skill_id: StringName in [SkillIdsType.CHAOS_STEPS, SkillIdsType.FALL_STEPS, SkillIdsType.NOTRACES]:
		register_policy(MinimumInnerForcePolicyType.new(skill_id, 50))
	register_policy(MinimumInnerForcePolicyType.new(SkillIdsType.SCRATCHING, 80))
	register_policy(StrengthForcePolicyType.new(SkillIdsType.CLOUDSTAFF, 50, 10))
	register_policy(StrengthForcePolicyType.new(SkillIdsType.JINGANG_STAFF, 50, 10))
	var essence_magic_steps: Array[SkillLearnPolicyType] = []
	essence_magic_steps.append(
		MinimumEffectivePolicyType.new(
			SkillIdsType.ESSENCE_MAGIC,
			SkillIdsType.BUDDHISM,
			10,
		)
	)
	essence_magic_steps.append(
		StrictlyGreaterEffectivePolicyType.new(
			SkillIdsType.ESSENCE_MAGIC,
			SkillIdsType.BUDDHISM,
			SkillIdsType.ESSENCE_MAGIC,
		)
	)
	register_policy(OrderedPolicyType.new(SkillIdsType.ESSENCE_MAGIC, essence_magic_steps))
	register_policy(
		ScaledMaximumManaPolicyType.new(
			SkillIdsType.GOUYEE,
			SkillIdsType.GOUYEE,
			5,
		)
	)
	register_policy(
		MinimumRawSkillPolicyType.new(
			SkillIdsType.LINBO_STEPS,
			SkillIdsType.LITERATE,
			60,
		)
	)
	register_policy(
		MinimumEffectiveRatioPolicyType.new(
			SkillIdsType.LOTUSFORCE,
			SkillIdsType.BUDDHISM,
			SkillIdsType.LOTUSFORCE,
		)
	)
	register_policy(
		StrictlyGreaterEffectivePolicyType.new(
			SkillIdsType.MAGIC_ARRAY,
			SkillIdsType.TAO_MYSTERY,
			SkillIdsType.MAGIC_ARRAY,
		)
	)
	var mysterrier_steps: Array[SkillLearnPolicyType] = []
	mysterrier_steps.append(
		RequiredMappedPolicyType.new(
			SkillIdsType.MYSTERRIER,
			SkillIdsType.FORCE,
			SkillIdsType.MYSTFORCE,
		)
	)
	mysterrier_steps.append(
		MinimumEffectiveRatioPolicyType.new(
			SkillIdsType.MYSTERRIER,
			SkillIdsType.MUSIC,
			SkillIdsType.MYSTERRIER,
			2,
		)
	)
	register_policy(OrderedPolicyType.new(SkillIdsType.MYSTERRIER, mysterrier_steps))
	register_policy(
		MinimumEffectiveRatioPolicyType.new(
			SkillIdsType.NECROMANCY,
			SkillIdsType.TAOISM,
			SkillIdsType.NECROMANCY,
			2,
		)
	)
	register_policy(MaximumBellicosityPolicyType.new(SkillIdsType.TAOISM, 100))
	register_policy(
		MinimumEffectiveRatioPolicyType.new(
			SkillIdsType.WU_SHUN,
			SkillIdsType.LITERATE,
			SkillIdsType.WU_SHUN,
		)
	)


func _register_deferred_policies() -> void:
	## All state facts are representable, but the required active skill daemon
	## nine-moon-force.c does not exist. Do not manufacture an executable rule.
	register_policy(
		DependencyPolicyType.new(
			SkillIdsType.NINE_MOON,
			PolicyResultType.Reason.LEGACY_REQUIRED_SKILL_MISSING,
		)
	)


func _register_gender_backed_policies() -> void:
	var stormdance_steps: Array[SkillLearnPolicyType] = [
		RequiredGenderPolicyType.new(
			SkillIdsType.STORMDANCE,
			CharacterStateType.GENDER_FEMALE,
		),
		MinimumBaseSpiritualityPolicyType.new(SkillIdsType.STORMDANCE, 20),
	]
	register_policy(OrderedPolicyType.new(SkillIdsType.STORMDANCE, stormdance_steps))

	var tenderzhi_steps: Array[SkillLearnPolicyType] = [
		RequiredGenderPolicyType.new(
			SkillIdsType.TENDERZHI,
			CharacterStateType.GENDER_FEMALE,
		),
		_empty_hands(SkillIdsType.TENDERZHI),
	]
	register_policy(OrderedPolicyType.new(SkillIdsType.TENDERZHI, tenderzhi_steps))


func _register_equipment_backed_policies() -> void:
	for skill_id: StringName in [
		SkillIdsType.BLOODY_STRIKE,
		SkillIdsType.LIUH_KEN,
		SkillIdsType.MEIHUA_SHOU,
	]:
		register_policy(_empty_hands(skill_id))

	var celestrike_steps: Array[SkillLearnPolicyType] = [
		_empty_hands(SkillIdsType.CELESTRIKE),
		MinimumRawSkillPolicyType.new(
			SkillIdsType.CELESTRIKE,
			SkillIdsType.CELESTIAL,
			20,
		),
		MinimumInnerForcePolicyType.new(SkillIdsType.CELESTRIKE, 100),
	]
	register_policy(OrderedPolicyType.new(SkillIdsType.CELESTRIKE, celestrike_steps))

	_register_primary_weapon_policy(
		SkillIdsType.DEISWORD,
		50,
		SkillIdsType.SWORD,
	)

	var fonxansword_steps: Array[SkillLearnPolicyType] = [
		MinimumInnerForcePolicyType.new(SkillIdsType.FONXAN_SWORD, 50),
		RequiredMappedPolicyType.new(
			SkillIdsType.FONXAN_SWORD,
			SkillIdsType.FORCE,
			SkillIdsType.FONXAN_FORCE,
		),
		_weapon_in_hand(
			SkillIdsType.FONXAN_SWORD,
			SkillIdsType.SWORD,
		),
	]
	register_policy(OrderedPolicyType.new(SkillIdsType.FONXAN_SWORD, fonxansword_steps))

	var mystsword_steps: Array[SkillLearnPolicyType] = [
		MinimumRawSkillPolicyType.new(
			SkillIdsType.MYSTSWORD,
			SkillIdsType.MYSTFORCE,
			30,
		),
		MinimumInnerForcePolicyType.new(SkillIdsType.MYSTSWORD, 100),
		_weapon_in_hand(
			SkillIdsType.MYSTSWORD,
			SkillIdsType.SWORD,
		),
	]
	register_policy(OrderedPolicyType.new(SkillIdsType.MYSTSWORD, mystsword_steps))

	_register_primary_weapon_policy(
		SkillIdsType.SIX_CHAOS_SWORD,
		100,
		SkillIdsType.SWORD,
	)

	var snowshade_sword_steps: Array[SkillLearnPolicyType] = [
		MinimumInnerForcePolicyType.new(SkillIdsType.SNOWSHADE_SWORD, 50),
		RequiredMappedPolicyType.new(
			SkillIdsType.SNOWSHADE_SWORD,
			SkillIdsType.FORCE,
			SkillIdsType.SNOWSHADE_FORCE,
		),
		_weapon_in_hand(
			SkillIdsType.SNOWSHADE_SWORD,
			SkillIdsType.SWORD,
		),
	]
	register_policy(
		OrderedPolicyType.new(SkillIdsType.SNOWSHADE_SWORD, snowshade_sword_steps)
	)

	_register_primary_weapon_policy(
		SkillIdsType.SNOWWHIP,
		150,
		SkillIdsType.WHIP,
	)

	for skill_id: StringName in [SkillIdsType.SPICYCLAW, SkillIdsType.TS_FIST]:
		var empty_hand_force_steps: Array[SkillLearnPolicyType] = [
			_empty_hands(skill_id),
			MinimumInnerForcePolicyType.new(skill_id, 80),
		]
		register_policy(OrderedPolicyType.new(skill_id, empty_hand_force_steps))


func _register_primary_weapon_policy(
	skill_id: StringName,
	minimum_maximum_inner_force: int,
	required_weapon_skill_type: StringName,
) -> void:
	var steps: Array[SkillLearnPolicyType] = [
		MinimumInnerForcePolicyType.new(skill_id, minimum_maximum_inner_force),
		_weapon_in_hand(skill_id, required_weapon_skill_type),
	]
	register_policy(OrderedPolicyType.new(skill_id, steps))


## valid_learn()'s "both hands empty", or nothing asked where the hands are lent.
func _empty_hands(skill_id: StringName) -> SkillLearnPolicyType:
	if hands_lent:
		return DefaultPolicyType.new(skill_id)
	return BothWeaponRefsEmptyPolicyType.new(skill_id)


## valid_learn()'s "a weapon of this skill type in the hand", or nothing asked where the hands are lent.
func _weapon_in_hand(skill_id: StringName, required_weapon_skill_type: StringName) -> SkillLearnPolicyType:
	if hands_lent:
		return DefaultPolicyType.new(skill_id)
	return PrimaryWeaponSkillTypePolicyType.new(skill_id, required_weapon_skill_type)
