class_name PlayerOutfit
extends RefCounted
## Appearance only. A slot's item definition determines what shows on the map, the
## dialogue and battle busts and the menu scroll. The bag has the same slots in its rows.

const PRIMARY: StringName = &"#primary"
const SECONDARY: StringName = &"#secondary"


static func equipped(player: WorldPlayerRuntimeState) -> Dictionary[StringName, StringName]:
	var items: Dictionary[StringName, StringName] = {}
	var equipment: EquipmentState = player.state.equipment
	if equipment != null:
		var primary := equipment.primary_weapon()
		var secondary := equipment.secondary_weapon()
		if primary != null:
			items[PRIMARY] = primary.weapon_id
		if secondary != null:
			items[SECONDARY] = secondary.weapon_id
	if player.armor != null:
		for slot: StringName in player.armor.occupied_slots():
			var worn: EquippedArmorRef = player.armor.equipped_ref_in_slot(slot)
			if worn != null:
				items[slot] = worn.item_definition_id
	return items


static func looks(items: Dictionary[StringName, StringName]) -> Dictionary[StringName, Dictionary]:
	var result: Dictionary[StringName, Dictionary] = {}
	for slot: StringName in items:
		var look: Dictionary = VoxelItemLook.look(items[slot])
		if not look.is_empty():
			result[slot] = look
	return result
