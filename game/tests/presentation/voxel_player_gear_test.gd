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
	_check_actions(tree)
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
	var long_reach := model.lead_hand().distance_to(model.blade_point(1.0))
	items[PlayerOutfit.PRIMARY] = &"es2:obj/npc/obj/golden_sword"
	model.dress_player(items)
	var gold := VoxelItemLook.look(items[PlayerOutfit.PRIMARY])
	var held := blade.get_node("Item") as Node3D
	_check(_gloss(held, gold.blade) and _gloss(held, gold.ridge) and _gloss(held, gold.guard), "the golden blade, its ridge and its guard keep their own metal")
	_check(held.to_global(Vector3(0, -0.37, 0)).is_equal_approx(model.lead_hand()), "wrapped grip centred on the palm")
	_check(held.to_global(Vector3.UP * VoxelItemLook.bounds(held).end.y).is_equal_approx(model.blade_point(1.0)), "the trail ends at the sword's point")
	items.erase(&"armor")
	model.dress_player(items)
	model._process(0.1)
	_check(model.weapon_node() == blade and blade.get_node("Item") == held and model.fighting and not model.drawn.has("armor"), "changing clothes keeps the fight and the blade")
	items[PlayerOutfit.PRIMARY] = SHORT
	items[PlayerOutfit.SECONDARY] = SWORD
	model.dress_player(items)
	_check(model.lead_hand().distance_to(model.blade_point(1.0)) < long_reach and (model.torso.get_node("Stowed/Secondary") as Node3D).visible, "swapping hands draws the shorter blade and keeps the other stowed")
	model.stand_down()
	model._process(0.1)
	_check(not blade.visible and (model.torso.get_node("Stowed/Primary") as Node3D).visible, "put away after the fight")
	model.dress_player({})
	_check(model.coat == before.coat and not model.torso.has_node("Stowed"), "removing everything restores the plain clothes")
	_check(model.neck == neck and model.arms[0] == arm and model.costume.visible, "same bones and detail level")
	_check(card == before, "the shared player card stays untouched")
	model.free()


func _gloss(held: Node3D, metal: String) -> bool:
	for child: MultiMeshInstance3D in held.get_children():
		var material := child.material_override as StandardMaterial3D
		if material.albedo_color.is_equal_approx(Color(metal.get_slice(":", 0))) and material.metallic > 0.0:
			return true
	return false


func _check_actions(tree: SceneTree) -> void:
	var model := Person.new()
	model.configure(PersonLooks.player(String(CharacterState.GENDER_MALE)))
	model.dress_player({PlayerOutfit.PRIMARY: &"es2:daemon/class/dancer/echowhip"})
	tree.root.add_child(model)
	model.take_guard("whip")
	model._process(0.1)
	model.seize_pose(BattleDuelTake.guard_of(model))
	model.show_pose()
	var tip := model._lash.end
	var held := model.weapon_node().get_node("Item") as Node3D
	_check(_boxes(held) == 3 and _gloss(held, "e0b84a"), "the capped handle, without the coil in the bag")
	_check(model.strike_edge()[0] == tip and model.limb(&"lash")[1].is_equal_approx(tip.global_position), "the animated lash supplies both the blow and the trail")
	model.dress_player({PlayerOutfit.PRIMARY: &"native:village/black_flame"})
	var link := model._lash._links[0] as MeshInstance3D
	_check(model._lash.end == tip and (link.material_override as StandardMaterial3D).emission_enabled, "changing whips preserves the tip and the luminous links")
	model.dress_player({PlayerOutfit.PRIMARY: &"es2:d/oldpine/obj/throwing_knife"})
	model.take_guard("throwing")
	model._process(0.1)
	model.let_fly()
	_check(not model.weapon_node().visible and model.strike_edge().is_empty(), "the knives leave the hand")
	model._process(0.5)
	_check(model.weapon_node().visible, "another throw is ready")
	model.dress_player({PlayerOutfit.SECONDARY: SHORT})
	_check(model.weapon_node() == null and model.torso.has_node("Stowed/Secondary"), "unwielding the primary leaves the hand empty")
	model.dress_player({PlayerOutfit.PRIMARY: SHORT})
	model._process(0.1)
	_check(model.weapon_node().visible and model.armed == "sword", "a new primary is drawn while still on guard")
	held = model.weapon_node().get_node("Item") as Node3D
	var point := Vector3.UP * VoxelItemLook.bounds(held).end.y
	for pose: StringName in [&"thrust_wind", &"thrust", &"thrust_through"]:
		model.seize_pose(VoxelFightPose.named(pose))
		model.show_pose()
		_check(held.to_global(point).distance_to(model.blade_point(1.0)) < 0.001, "%s keeps the short blade's point on the trail" % pose)
	model.dress_player({PlayerOutfit.PRIMARY: &"es2:d/goathill/obj/hand_axe"})
	model.take_guard("axe")
	model._process(0.1)
	var axe := model.weapon_node().get_node("Item") as Node3D
	_check(axe.to_global(Vector3(0.23, 0.36, 0)).is_equal_approx(model.blade_point(1.0)), "the hand axe lands at its cutting edge")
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
		if slot == PlayerOutfit.PRIMARY:
			model.take_guard(String(item.weapon_skill_type))
			var held := model.weapon_node().get_node("Item") as Node3D
			_check(held.transform.is_finite() and held.basis.determinant() > 0.0, "%s holds %s" % [gender, item.item_definition_id])
			if item.weapon_skill_type != &"whip":
				var bag := Node3D.new()
				VoxelItemLook.build(bag, VoxelItemLook.look(item.item_definition_id))
				_check(_boxes(held) == _boxes(bag) and VoxelItemLook.bounds(held) == VoxelItemLook.bounds(bag), "%s keeps the bag's model" % item.item_definition_id)
				bag.free()
	model.dress_player({})
	_check(_boxes(model) == count, "no equipment left on the bones")
	model.free()


func _boxes(model: Node3D) -> int:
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
	var show := BattleSceneShow.new()
	tree.root.add_child(show)
	show.begin(view, true)
	show.settle([[id, &"", false, "sword"]])
	_check(model.weapon_node().has_node("Item"), "battle draws the new sword before the map's next state poll")
	_check(model.torso.has_node("Stowed/Primary") and equipment.has_weapon_instance(sword), "a weapon drawn from the map's own equipment")
	var reach := model.lead_hand().distance_to(model.blade_point(1.0))
	_check(OldPineTestMap.unwield(inn, sword).succeeded, "the player puts it away")
	var short := inn.give_new_item_to_player(SHORT)
	_check(OldPineTestMap.wield(inn, short).succeeded, "wield a shorter sword")
	show.settle([[id, &"", false, "sword"]])
	_check(model.lead_hand().distance_to(model.blade_point(1.0)) < reach, "settle notices a new item of the same skill immediately")
	_check(OldPineTestMap.unwield(inn, short).succeeded, "unwield the short sword")
	show.settle([[id, &"", false, ""]])
	_check(model.weapon_node() == null and not model.torso.has_node("Stowed"), "unwield while still on guard")
	var knife := inn.give_new_item_to_player(&"es2:d/oldpine/obj/throwing_knife")
	_check(OldPineTestMap.wield(inn, knife).succeeded, "the last throwing knife")
	show.settle([[id, &"", false, "throwing"]])
	_check(OldPineTestMap.unwield(inn, knife).succeeded, "the rules have spent it")
	view._sync_states(1.0)
	show.settle([[id, &"", false, ""]], id)
	_check(model.fights_with() == "throwing" and model.weapon_node().has_node("Item"), "a queued throw keeps the knife until release")
	model.let_fly()
	show.settle([[id, &"", false, ""]])
	_check(model.weapon_node() == null, "the last knife stays gone after its throw")
	show.end()
	show.free()
	view._sync_states(1.0)
	_check(view.actors[id].get_child(0) == model and not model.torso.has_node("Stowed"), "unwield in the same room, on the same figure")
	session.free()


func _check(ok: bool, message: String) -> void:
	_count += 1
	if not ok:
		_failures.append(message)
