extends RefCounted

const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const SWORD: StringName = &"es2:obj/longsword"
const SHORT: StringName = &"es2:d/oldpine/obj/short_sword"
const LINEN: StringName = &"es2:d/snow/obj/linen"
const ARMOR: StringName = &"es2:obj/npc/obj/golden_armor"

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	for gender: StringName in [CharacterState.GENDER_MALE, CharacterState.GENDER_FEMALE]:
		_check_dress(tree, gender)
		_check_catalog(tree, gender)
	await _check_map(tree)
	return {"assertions": _count, "failures": _failures}


func _check_dress(tree: SceneTree, gender: StringName) -> void:
	var card := PersonLooks.player(String(gender))
	var before := card.duplicate(true)
	var model := Person.new()
	model.configure(card)
	model.dress_player({})
	tree.root.add_child(model)
	_check(model.look.prop == "none" and not model.torso.has_node("Stowed"), "no painted sword when unarmed")
	var neck := model.neck
	var arm: Node3D = model.arms[0]
	model.set_detail(true)
	var items: Dictionary[StringName, StringName] = {&"cloth": LINEN, &"armor": ARMOR, PlayerOutfit.SECONDARY: SHORT}
	model.dress_player(items)
	_check(model.coat == VoxelItemLook.look(LINEN).cloth and model.drawn.has("armor"), "linen sleeves under the plates")
	_check(model.look.armor_color == String(VoxelItemLook.look(ARMOR).plate).get_slice(":", 0), "the armour's own metal")
	_check(model.torso.has_node("Stowed/Secondary") and not model.torso.has_node("Stowed/Primary"), "a secondary weapon alone")
	items[PlayerOutfit.PRIMARY] = SWORD
	model.dress_player(items)
	var carried := model.torso.get_node("Stowed") as Node3D
	_check(carried.get_child_count() == 2, "both blades travel with the player")
	model.dress_player(items)
	_check(model.torso.get_node("Stowed") == carried, "unchanged equipment keeps its meshes")
	model.take_guard("sword")
	model._process(0.1)
	var blade := model.weapon_node()
	_check(blade.visible and not (carried.get_node("Primary") as Node3D).visible and (carried.get_node("Secondary") as Node3D).visible, "only the drawn blade comes off the back")
	items[PlayerOutfit.PRIMARY] = &"es2:obj/npc/obj/golden_sword"
	model.dress_player(items)
	var gold := Color(String(VoxelItemLook.look(items[PlayerOutfit.PRIMARY]).blade).get_slice(":", 0))
	var gilded := false
	for child: Node in blade.get_children():
		if child is MultiMeshInstance3D and (child.material_override as StandardMaterial3D).albedo_color.is_equal_approx(gold):
			gilded = true
	_check(gilded, "a different sword colours the same weapon in the hand")
	items.erase(&"armor")
	model.dress_player(items)
	model._process(0.1)
	_check(model.weapon_node() == blade and model.fighting and not model.drawn.has("armor"), "changing clothes keeps the fight")
	model.stand_down()
	model._process(0.1)
	_check(not blade.visible and (model.torso.get_node("Stowed/Primary") as Node3D).visible, "put away after the fight")
	model.dress_player({})
	_check(model.coat == before.coat and not model.torso.has_node("Stowed"), "removing everything restores the plain clothes")
	_check(model.neck == neck and model.arms[0] == arm and model.costume.visible, "same bones and detail level")
	_check(card == before, "the shared player card stays untouched")
	model.free()


## An equipped item changes a dye or adds a shape. Count boxes too, even in the
## headless renderer, so a tiny ring sharing the hand's batch is accounted for.
func _check_catalog(tree: SceneTree, gender: StringName) -> void:
	var model := Person.new()
	model.configure(PersonLooks.player(String(gender)))
	model.dress_player({})
	tree.root.add_child(model)
	var plain := model.look
	var count := _boxes(model)
	for item: ItemContentDefinition in GameContent.catalog().items():
		var slot: StringName
		if item.weapon_definition() != null:
			slot = PlayerOutfit.PRIMARY
		elif item.armor_definition() != null:
			slot = item.armor_definition().armor_type
		else:
			continue
		model.dress_player({slot: item.item_definition_id})
		_check(model.look != plain or _boxes(model) != count, "%s shows %s on the map" % [gender, item.item_definition_id])
	model.dress_player({})
	_check(_boxes(model) == count, "no equipment left on the bones")
	model.free()


func _boxes(model: Person) -> int:
	var count := 0
	for batch: MultiMeshInstance3D in model.find_children("*", "MultiMeshInstance3D", true, false):
		count += batch.multimesh.instance_count
	return count


func _check_map(tree: SceneTree) -> void:
	var session: WorldSessionController = Work.create_session(tree)
	for i: int in 4:
		await tree.process_frame
	var inn := session.active_map() as WorldMapController
	var view := inn.get_node("MapView") as WorldVoxelView
	var id := inn.player_body.character_id
	var model := view.actors[id].get_child(0) as Person
	var equipment: EquipmentState = inn.player_runtime().state.equipment
	var sword: StringName = inn.give_new_item_to_player(SWORD)
	_check(OldPineTestMap.wield(inn, sword).succeeded, "the player wields a sword")
	view._sync_states(1.0)
	_check(model.torso.has_node("Stowed/Primary") and equipment.has_weapon_instance(sword), "a weapon drawn from the map's own equipment")
	_check(OldPineTestMap.unwield(inn, sword).succeeded, "the player puts it away")
	view._sync_states(1.0)
	_check(view.actors[id].get_child(0) == model and not model.torso.has_node("Stowed"), "unwield in the same room, on the same figure")
	session.free()


func _check(ok: bool, message: String) -> void:
	_count += 1
	if not ok:
		_failures.append(message)
