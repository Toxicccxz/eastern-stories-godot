extends RefCounted

const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const SWORD: StringName = &"es2:obj/longsword"
const SHORT: StringName = &"es2:d/oldpine/obj/short_sword"
const LINEN: StringName = &"es2:d/snow/obj/linen"
const ARMOR: StringName = &"es2:obj/npc/obj/golden_armor"
const SHIELD: StringName = &"es2:d/snow/obj/shield"
const AXE: StringName = &"es2:d/goathill/obj/hand_axe"

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	for gender: StringName in [CharacterState.GENDER_MALE, CharacterState.GENDER_FEMALE]:
		_check_dress(tree, gender)
		_check_catalog(tree, gender)
	_check_actions(tree)
	_check_off_hand(tree)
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
	var second := model.elbows[1].get_node("SecondWeapon") as Node3D
	_check(blade.visible and second.visible and blade.get_parent() != second.get_parent(), "one drawn blade in each hand")
	_check(not (carried.get_node("Primary") as Node3D).visible and not (carried.get_node("Secondary") as Node3D).visible, "neither drawn blade is left on the back")
	_check(second.position == blade.position and not model.off_hand_free(), "both hilts at their grips")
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
	second = model.elbows[1].get_node("SecondWeapon") as Node3D
	_check(model.lead_hand().distance_to(model.blade_point(1.0)) < long_reach and second.visible and not (model.torso.get_node("Stowed/Secondary") as Node3D).visible, "the shorter blade now leads, the other stays drawn")
	model.stand_down()
	model._process(0.1)
	_check(not blade.visible and not second.visible and (model.torso.get_node("Stowed/Primary") as Node3D).visible and (model.torso.get_node("Stowed/Secondary") as Node3D).visible, "both put away after the fight")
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
	_check(model.weapon_node() == null and model.off_guard() == &"second" and not (model.torso.get_node("Stowed/Secondary") as Node3D).visible, "unwielding the primary leaves only the other grip occupied")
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


## The guard, the draw and the meeting.
func _check_off_hand(tree: SceneTree) -> void:
	var player := Person.new()
	player.configure(PersonLooks.player(String(CharacterState.GENDER_FEMALE)))
	tree.root.add_child(player)
	var enemy := Person.new()
	enemy.configure({"coat": "734322"})
	var other := Node3D.new()
	tree.root.add_child(other)
	other.position.z = 2.6
	other.add_child(enemy)
	enemy.rotation.y = PI
	var items: Dictionary[StringName, StringName] = {PlayerOutfit.PRIMARY: SWORD}
	for gear: StringName in [SHORT, AXE, &"es2:d/goathill/obj/sledge_hammer", SHIELD]:
		var shield := gear == SHIELD
		var cover := &"shield" if shield else &"second"
		items.erase(PlayerOutfit.SECONDARY)
		items[&"shield" if shield else PlayerOutfit.SECONDARY] = gear
		player.dress_player(items)
		player.take_guard("sword")
		player.seize_pose(null)
		player._process(0.1)
		var rest := player.limb(cover)[1]
		for tag: StringName in [&"quick", &"heavy"]:
			for fighter: Person in [player, enemy]:
				fighter.position = Vector3.ZERO
				fighter.aim = Vector3.INF
				fighter.take_guard("sword")
				fighter.seize_pose(BattleDuelTake.guard_of(fighter))
				fighter.show_pose()
			var take := BattleDuelTake.of(enemy, player, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.FORWARD, 2.6, tag, "", CombatAttackResult.Outcome.PARRY, false, 1.0, 0.0)
			take.advance(take.meets)
			_check(rest.distance_to(player.limb(cover)[1]) > 0.08, "%s moves to parry" % gear)
			_check(take.parried_with == cover and take.meeting.is_equal_approx(player.limb(cover)[1]), "%s takes %s on the actual guard" % [gear, tag])
			var gap := enemy.limb(take.with, take.share_on, take.in_units)[1].distance_to(take.meeting)
			_check(gap < 0.08, "%s meets %s at contact, gap %.3f" % [gear, tag, gap])
			if shield:
				var face := player.elbows[1].get_node("Shield") as Node3D
				_check(face.global_basis.z.normalized().z > 0.9 and take.meeting.is_equal_approx(face.to_global(Vector3(0, 0, 0.08))), "the raised shield faces the attack, met on the boss")
			else:
				_check(player.held_along(cover).x < -0.4 and player.held_along(&"blade").x > 0.0, "the blades cross before the chest")
				var item := player.elbows[1].get_node("SecondWeapon/Item") as Node3D
				var at := item.to_local(take.meeting)
				if gear == AXE:
					_check(at.is_equal_approx(Vector3(0.23, 0.36, 0)), "the short axe catches on its edge")
				elif gear != SHORT:
					_check(at.distance_to(Vector3(0, 0.3, 0)) < 0.14, "the hammer catches on its head")
		player.position = Vector3.ZERO
		enemy.position = Vector3.ZERO
		var attack := BattleDuelTake.of(player, enemy, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.BACK, 2.6, &"quick", "", CombatAttackResult.Outcome.HIT, false, 1.0, 0.0)
		attack.advance(attack.sets_off)
		var wind := player.fist(1)
		attack.advance(attack.meets - attack.sets_off)
		_check(attack.with == &"blade" and player.fist(1).distance_to(wind) > 0.16, "the second hand clears the leading sword in a duel")
		_check(player.limb(attack.with, attack.share_on, attack.in_units)[1].distance_to(attack.meeting) < 0.08, "the leading blade still reaches the target")
	# A shield may be worn after both weapons are drawn.
	items[PlayerOutfit.SECONDARY] = SHORT
	player.dress_player(items)
	_check(player.off_guard() == &"shield" and player.elbows[1].has_node("SecondWeapon"), "forearm strap leaves the second grip intact")
	var shield_model := player.elbows[1].get_node("Shield") as Node3D
	var other_blade := player.elbows[1].get_node("SecondWeapon") as Node3D
	player.take_guard("", 0.0, true)
	player._process(0.1)
	_check(player.off_hand_free() and not shield_model.visible and not other_blade.visible and (player.torso.get_node("Stowed/Secondary") as Node3D).visible, "two empty hands can accept a token without drawing a second blade")
	player.stand_down()
	player._process(0.1)
	_check(shield_model.visible and not other_blade.visible, "the shield returns at rest")
	player.take_guard("sword")
	player._process(0.1)
	_check(not player.off_hand_free() and shield_model.visible and other_blade.visible, "a fight uses both hands again")
	player.dress_player({&"shield": SHIELD})
	player.take_guard("")
	_check(player.striking_hand().is_equal_approx(player.lead_hand()) and player.off_guard() == &"shield", "a shield leaves only the leading fist free")
	player.dress_player({})
	_check(player.off_hand_free() and not player.elbows[1].has_node("SecondWeapon") and not player.elbows[1].has_node("Shield"), "removing both frees the hand")
	# Finish aiming at the last blow's target before checking a fresh guard.
	player.stand_down()
	player.dress_player({PlayerOutfit.PRIMARY: &"es2:d/canyon/npc/obj/fan_sword"})
	player.take_guard("sword")
	player.seize_pose(BattleDuelTake.guard_of(player))
	player.show_pose()
	var fan := player.weapon_node().get_node("Item") as Node3D
	_check(player.fights_with() == "fan" and player.armed == "sword", "the iron fan has a fan stance and keeps its sword skill")
	_check(fan.to_global(Vector3(0, -0.26, 0.012)).is_equal_approx(player.lead_hand()), "the hand is at the fan's pivot")
	_check(fan.global_basis.y.y > 0.5, "the ribs open upward in guard (%s)" % fan.global_basis.y)
	_check(VoxelFightPose.named(&"thrust").support == Vector2.ZERO, "off-hand motions leave the shared cuts alone")
	player.free()
	other.free()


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
