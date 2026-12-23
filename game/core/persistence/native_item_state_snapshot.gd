class_name NativeItemStateSnapshot
extends RefCounted

const CURRENT_SCHEMA_VERSION: int = 3

var _schema_version: int
var _item_records: Array[NativeItemRecord] = []
var _combined_stack_records: Array[NativeCombinedStackRecord] = []
var _character_equipment_records: Array[NativeCharacterEquipmentRecord] = []
var _character_armor_records: Array[NativeCharacterArmorRecord] = []
var _food_consumable_records: Array[NativeFoodConsumableRecord] = []
var _liquid_consumable_records: Array[NativeLiquidConsumableRecord] = []

var liquid_consumable_records: Array[NativeLiquidConsumableRecord]:
	get:
		var copies: Array[NativeLiquidConsumableRecord] = []
		for record: NativeLiquidConsumableRecord in _liquid_consumable_records:
			copies.append(null if record == null else record.duplicate_snapshot())
		return copies

var food_consumable_records: Array[NativeFoodConsumableRecord]:
	get:
		var copies: Array[NativeFoodConsumableRecord] = []
		for record: NativeFoodConsumableRecord in _food_consumable_records:
			copies.append(null if record == null else record.duplicate_snapshot())
		return copies

var schema_version: int:
	get:
		return _schema_version
var item_records: Array[NativeItemRecord]:
	get:
		return _duplicate_item_records()
var combined_stack_records: Array[NativeCombinedStackRecord]:
	get:
		return _duplicate_stack_records()
var character_equipment_records: Array[NativeCharacterEquipmentRecord]:
	get:
		return _duplicate_equipment_records()
var character_armor_records: Array[NativeCharacterArmorRecord]:
	get:
		return _duplicate_armor_records()


func _init(
	p_schema_version: int = CURRENT_SCHEMA_VERSION,
	p_item_records: Array[NativeItemRecord] = [],
	p_combined_stack_records: Array[NativeCombinedStackRecord] = [],
	p_character_equipment_records: Array[NativeCharacterEquipmentRecord] = [],
	p_character_armor_records: Array[NativeCharacterArmorRecord] = [],
	p_food_consumable_records: Array[NativeFoodConsumableRecord] = [],
	p_liquid_consumable_records: Array[NativeLiquidConsumableRecord] = [],
	p_adopt: bool = false,
) -> void:
	_schema_version = p_schema_version
	if p_adopt:
		# The records are new and nothing else holds them (a capture's, a decoder's): this
		# snapshot's own as they are (GameSaveValueTypes.CharacterStateSnapshot).
		_item_records = p_item_records
		_combined_stack_records = p_combined_stack_records
		_character_equipment_records = p_character_equipment_records
		_character_armor_records = p_character_armor_records
		_food_consumable_records = p_food_consumable_records
		_liquid_consumable_records = p_liquid_consumable_records
	else:
		for record: NativeItemRecord in p_item_records:
			_item_records.append(null if record == null else record.duplicate_snapshot())
		for record: NativeCombinedStackRecord in p_combined_stack_records:
			_combined_stack_records.append(null if record == null else record.duplicate_snapshot())
		for record: NativeCharacterEquipmentRecord in p_character_equipment_records:
			_character_equipment_records.append(null if record == null else record.duplicate_snapshot())
		for record: NativeCharacterArmorRecord in p_character_armor_records:
			_character_armor_records.append(null if record == null else record.duplicate_snapshot())
		for record: NativeFoodConsumableRecord in p_food_consumable_records:
			_food_consumable_records.append(null if record == null else record.duplicate_snapshot())
		for record: NativeLiquidConsumableRecord in p_liquid_consumable_records:
			_liquid_consumable_records.append(null if record == null else record.duplicate_snapshot())
	_liquid_consumable_records.sort_custom(func(a: NativeLiquidConsumableRecord, b: NativeLiquidConsumableRecord) -> bool:
		if a == null:
			return b != null
		return b != null and String(a.item_instance_id) < String(b.item_instance_id))
	_food_consumable_records.sort_custom(func(a: NativeFoodConsumableRecord, b: NativeFoodConsumableRecord) -> bool:
		if a == null:
			return b != null
		return b != null and String(a.item_instance_id) < String(b.item_instance_id))
	_item_records.sort_custom(NativeItemRecord.before)
	_combined_stack_records.sort_custom(NativeCombinedStackRecord.before)
	_character_equipment_records.sort_custom(NativeCharacterEquipmentRecord.before)
	_character_armor_records.sort_custom(NativeCharacterArmorRecord.before)


func duplicate_snapshot() -> NativeItemStateSnapshot:
	return NativeItemStateSnapshot.new(
		_schema_version,
		_item_records,
		_combined_stack_records,
		_character_equipment_records,
		_character_armor_records,
		_food_consumable_records,
		_liquid_consumable_records,
	)


## The items that hang on a character who is not among `holders`, with all that lies in them: nobody the
## save knows carries them, so nobody can ever come by them (DECISIONS「存档只为要紧的事拒收」: what a
## summoned one the save leaves out had on them).
func held_by_nobody(holders: Dictionary[StringName, bool]) -> Dictionary[StringName, bool]:
	var stray: Dictionary[StringName, bool] = {}
	var lies_in: Dictionary[StringName, StringName] = {}
	for record: NativeItemRecord in _item_records:
		var parent: ContainmentEndpoint = null if record == null else record.direct_parent
		if parent == null:
			continue
		if parent.kind == ContainmentEndpoint.Kind.ITEM:
			lies_in[record.item_instance_id] = parent.endpoint_id
		elif parent.kind == ContainmentEndpoint.Kind.CHARACTER and not holders.has(parent.endpoint_id):
			stray[record.item_instance_id] = true
	var more: bool = not stray.is_empty()
	while more:
		more = false
		for id: StringName in lies_in:
			if not stray.has(id) and stray.has(lies_in[id]):
				stray[id] = true
				more = true
	return stray


## This snapshot without the items `ids`: neither they nor what each was (a stack, a food, a drink).
func without(ids: Dictionary[StringName, bool]) -> NativeItemStateSnapshot:
	var items: Array[NativeItemRecord] = []
	for record: NativeItemRecord in _item_records:
		if record == null or not ids.has(record.item_instance_id):
			items.append(record)
	var stacks: Array[NativeCombinedStackRecord] = []
	for record: NativeCombinedStackRecord in _combined_stack_records:
		if record == null or not ids.has(record.item_instance_id):
			stacks.append(record)
	var foods: Array[NativeFoodConsumableRecord] = []
	for record: NativeFoodConsumableRecord in _food_consumable_records:
		if record == null or not ids.has(record.item_instance_id):
			foods.append(record)
	var liquids: Array[NativeLiquidConsumableRecord] = []
	for record: NativeLiquidConsumableRecord in _liquid_consumable_records:
		if record == null or not ids.has(record.item_instance_id):
			liquids.append(record)
	return NativeItemStateSnapshot.new(_schema_version, items, stacks, _character_equipment_records, _character_armor_records, foods, liquids)


func _duplicate_item_records() -> Array[NativeItemRecord]:
	var result: Array[NativeItemRecord] = []
	for record: NativeItemRecord in _item_records:
		result.append(null if record == null else record.duplicate_snapshot())
	return result


func _duplicate_stack_records() -> Array[NativeCombinedStackRecord]:
	var result: Array[NativeCombinedStackRecord] = []
	for record: NativeCombinedStackRecord in _combined_stack_records:
		result.append(null if record == null else record.duplicate_snapshot())
	return result


func _duplicate_equipment_records() -> Array[NativeCharacterEquipmentRecord]:
	var result: Array[NativeCharacterEquipmentRecord] = []
	for record: NativeCharacterEquipmentRecord in _character_equipment_records:
		result.append(null if record == null else record.duplicate_snapshot())
	return result


func _duplicate_armor_records() -> Array[NativeCharacterArmorRecord]:
	var result: Array[NativeCharacterArmorRecord] = []
	for record: NativeCharacterArmorRecord in _character_armor_records:
		result.append(null if record == null else record.duplicate_snapshot())
	return result
