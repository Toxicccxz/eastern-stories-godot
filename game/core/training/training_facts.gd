class_name TrainingFacts
extends RefCounted

## Native (DECISIONS「一行一块牌」): everything of a character that what training comes to is judged
## from — levels, what is enabled, the attributes, what is at hand, what a rule of learning asks —
## as one number. A page that shows the same judgement again and again (武学: ten times a second)
## makes it anew only where the number changed; nothing else is promised of it.
static func of(state: CharacterState) -> int:
	var gifts: CharacterBaseAttributes = state.attributes
	var seen: Array = [
		state.skills.fingerprint(), state.gender, state.family.family_id, state.family.generation,
		state.apprenticeship.master_teacher_id, state.apprenticeship.betrayer_count, state.affiliation.class_id, state.marks,
		gifts.strength, gifts.courage, gifts.intelligence, gifts.spirituality, gifts.composure, gifts.personality, gifts.constitution, gifts.karma,
		gifts.force_factor, gifts.bellicosity,
		state.progression.combat_experience, state.progression.potential, state.progression.potential_spent,
		state.recovery.water, state.recovery.food, state.recovery.atman.current, state.recovery.atman.maximum,
		state.recovery.inner_force.current, state.recovery.inner_force.maximum, state.recovery.mana.current, state.recovery.mana.maximum,
	]
	for key: String in CharacterBaseAttributes.KEYS:
		seen.append(gifts.effective(key))
	for pool: CharacterResourceState in [state.essence, state.vitality, state.spirit]:
		seen.append_array([pool.current, pool.effective, pool.maximum])
	for weapon: EquippedWeaponRef in [state.equipment.primary_weapon(), state.equipment.secondary_weapon()]:
		seen.append(&"" if weapon == null else weapon.instance_id)
	return hash(seen)
