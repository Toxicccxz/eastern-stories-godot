extends RefCounted
## The two menu views have one painting per player. Exercise both palettes and every
## authored look, including unusual weapons and the helmets in the armour slot.

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	for female: bool in [false, true]:
		var id: String = PersonPortraits.player_id(CharacterState.GENDER_FEMALE if female else CharacterState.GENDER_MALE)
		_test_looks(id, female)
		_test_motion(tree, id)
	return {"assertions": _count, "failures": _failures}


func _test_looks(id: String, female: bool) -> void:
	var source: Image = PersonPortraits.full(id).get_image()
	var original: PackedByteArray = source.get_data()
	var outfit := PlayerPortrait.Outfit.new()
	outfit.paint(source, female, {})
	var plain: Image = outfit.pose(0)
	_check(plain.get_pixel(96, 180).a == 0.0, "%s has no scabbard when unarmed" % id)
	_test_grips(source, female, plain)
	_test_fan(source, female, plain)
	var painter := PlayerBust.new()
	var face := painter.picture(id, {}).get_image()
	var eyes := Rect2i(54, 38, 21, 6) if female else Rect2i(65, 26, 14, 5)
	var close_eyes := Rect2i(63, 46, 23, 11) if female else Rect2i(78, 45, 24, 11)
	var knot := Rect2i(41, 6, 11, 5) if female else Rect2i(57, 5, 5, 3)
	var missing: Array[StringName] = []
	for item: ItemContentDefinition in GameContent.catalog().items():
		if String(item.item_definition_id).contains("#"):
			continue
		var slot: StringName
		if item.weapon_definition() != null:
			slot = PlayerOutfit.PRIMARY
		elif item.armor_definition() != null:
			slot = item.armor_definition().armor_type
		else:
			continue
		var items: Dictionary[StringName, StringName] = {slot: item.item_definition_id}
		outfit.paint(source, female, items)
		var figure := outfit.pose(0)
		if figure.get_data() == plain.get_data():
			missing.append(item.item_definition_id)
		var look := VoxelItemLook.look(item.item_definition_id)
		if look.get("kind") not in ["helmet", "headwear"]:
			continue
		var close := painter.picture(id, items).get_image()
		_check(figure.get_used_rect().position.y >= 2, "%s stays in frame through an inhale" % item.item_definition_id)
		_check(figure.get_region(eyes).get_data() == plain.get_region(eyes).get_data(), "%s keeps the original eyes" % item.item_definition_id)
		_check(close.get_region(close_eyes).get_data() == face.get_region(close_eyes).get_data(), "%s clears the eyes on the battle portrait" % item.item_definition_id)
		if look.get("style") == "scarf":
			_check(figure.get_region(knot).get_data() == plain.get_region(knot).get_data(), "a wrapped scarf leaves the bun out")
		elif look.get("style") in ["crown", "tall"]:
			_check(figure.get_region(knot).get_data() != plain.get_region(knot).get_data(), "a crown fits over the bun")
	_check(missing.is_empty(), "%s every equipped item shows on the body, missing %s" % [id, missing])
	var gear: Dictionary[StringName, StringName] = {&"armor": &"es2:d/waterfog/obj/guard_suit"}
	outfit.paint(source, female, gear)
	var robe: Image = outfit.pose(0)
	gear[&"cloth"] = &"es2:d/snow/obj/linen"
	outfit.paint(source, female, gear)
	_check(outfit.pose(0).get_data() != robe.get_data(), "the inner shirt shows under an outer robe")
	gear.erase(&"armor")
	outfit.paint(source, female, gear)
	var shirt: Image = outfit.pose(0)
	gear[PlayerOutfit.SECONDARY] = &"es2:d/oldpine/obj/short_sword"
	outfit.paint(source, female, gear)
	var short_sword: Image = outfit.pose(0)
	gear[PlayerOutfit.PRIMARY] = &"es2:obj/longsword"
	outfit.paint(source, female, gear)
	var both: Image = outfit.pose(0)
	var right := Rect2i(82, 135, 46, 110)
	_check(short_sword.get_region(right).get_data() != shirt.get_region(right).get_data(), "the off hand shows its short sword")
	_check(both.get_region(right).get_data() == short_sword.get_region(right).get_data() and both.get_data() != short_sword.get_data(), "both hands show together")
	gear[&"cloth"] = &"es2:d/snow/obj/pink_cloth"
	outfit.paint(source, female, gear)
	_check(outfit.pose(0).get_data() != both.get_data(), "a different shirt on the same player")
	var still := Rect2i(0, 122, 128, 134)
	var rest: Image = outfit.pose(0)
	for step: int in range(1, 5):
		var lifted: Image = outfit.pose(step)
		_check(lifted.get_data() != rest.get_data() and lifted.get_region(still).get_data() == rest.get_region(still).get_data(), "head and shoulders move, hands and feet stay planted at pose %d" % step)
	_check(source.get_data() == original, "no outfit changes the shared original")


func _test_grips(source: Image, female: bool, plain: Image) -> void:
	var outfit := PlayerPortrait.Outfit.new()
	var gear: Dictionary[StringName, StringName] = {PlayerOutfit.PRIMARY: &"es2:obj/longsword"}
	outfit.paint(source, female, gear)
	var sword := outfit.pose(0)
	var old_hand := Vector2i(19, 150) if female else Vector2i(35, 134)
	_check(plain.get_pixelv(old_hand).a == 1.0 and sword.get_pixelv(old_hand).a == 0.0, "a raised sword leaves no hanging hand")
	var grip := Rect2i(32, 118, 20, 20) if female else Rect2i(44, 107, 20, 20)
	gear[&"finger"] = &"es2:d/latemoon/park/npc/obj/ring"
	outfit.paint(source, female, gear)
	_check(outfit.pose(0).get_region(grip).get_data() != sword.get_region(grip).get_data(), "the ring moves with the curled fingers")
	gear.erase(&"finger")
	gear[PlayerOutfit.PRIMARY] = &"es2:daemon/class/bonze/buddha_staff"
	outfit.paint(source, female, gear)
	var staff := outfit.pose(0)
	var fingers := Rect2i(9, 84, 9, 7)
	var pole := Rect2i(3, 120, 14, 128)
	_check(staff.get_pixel(7, 246).a == 1.0 and staff.get_pixel(13, 89).a == 1.0, "a staff reaches from the raised hand to the floor")
	var inhale := outfit.pose(4)
	_check(inhale.get_region(fingers).get_data() == staff.get_region(fingers).get_data() and inhale.get_region(pole).get_data() == staff.get_region(pole).get_data(), "staff and fingers stay together through a breath")
	outfit.paint(source, female, {&"shield": &"es2:d/snow/obj/shield"})
	var shield := outfit.pose(0)
	_check(shield.get_pixel(104, 102).a == 1.0 and shield.get_pixel(96, 158).a == 0.0, "shield is raised to guard the torso")
	var off_hand := Vector2i(94, 149) if female else Vector2i(96, 131)
	outfit.paint(source, female, {PlayerOutfit.PRIMARY: &"es2:d/goathill/obj/hand_axe"})
	_check(outfit.pose(0).get_pixelv(off_hand) == plain.get_pixelv(off_hand), "a hand axe leaves the other hand at rest")
	outfit.paint(source, female, {PlayerOutfit.PRIMARY: &"es2:d/snow/obj/lumber_axe"})
	_check(outfit.pose(0).get_pixelv(off_hand).a == 0.0, "both hands lift to hold the two-handed axe")
	outfit.paint(source, female, {})
	_check(outfit.pose(0).get_data() == plain.get_data(), "putting everything away restores both relaxed arms")


func _test_fan(source: Image, female: bool, plain: Image) -> void:
	var item := &"es2:d/canyon/npc/obj/fan_sword"
	var look := VoxelItemLook.look(item)
	var leaf := Color(String(look.leaf).get_slice(":", 0))
	var outfit := PlayerPortrait.Outfit.new()
	var face := Rect2i(0, 0, 128, 60)
	for slot: StringName in [PlayerOutfit.PRIMARY, PlayerOutfit.SECONDARY]:
		outfit.paint(source, female, {slot: item})
		var fan := outfit.pose(0)
		var pin := Vector2i(40, 105) if female else Vector2i(52, 94)
		if slot == PlayerOutfit.SECONDARY:
			pin.x = 63 if female else 75
		var leaves := 0
		for x: int in range(pin.x - 14, pin.x + 15):
			if fan.get_pixel(x, pin.y - 20).is_equal_approx(leaf):
				leaves += 1
		_check(leaves >= 4 and fan.get_pixelv(pin).is_equal_approx(Color(look.pin)), "the fan opens above the hand, with the pin below the fingers")
		_check(fan.get_region(face).get_data() == plain.get_region(face).get_data(), "the fan clears the chin")
		var grip := Rect2i(pin - Vector2i(3, 11), Vector2i(7, 8))
		var inhale := outfit.pose(4)
		_check(inhale.get_region(grip).get_data() == fan.get_region(grip).get_data() and inhale.get_pixelv(pin) == fan.get_pixelv(pin), "the fan and hand stay together through a breath")


func _test_motion(tree: SceneTree, id: String) -> void:
	var art := PlayerPortrait.new()
	tree.root.add_child(art)
	art.dress(id, {})
	_check(not art.is_processing(), "no motion with the menu fade off")
	TestFeel.use()
	art.hide()
	art.show()
	var rest: Texture2D = art.texture
	art._process(PlayerPortrait.CYCLE * PlayerPortrait.RISE)
	_check(art.is_processing() and art.texture != rest, "intake lifts the figure")
	var lifted: Texture2D = art.texture
	art.dress(id, {})
	_check(art.texture == lifted, "a repeated refresh keeps the current breath")
	art._process(PlayerPortrait.CYCLE * (1.0 - PlayerPortrait.RISE))
	_check(art.texture == rest, "one full breath returns to rest")
	art.hide()
	_check(not art.is_processing(), "a hidden page stops breathing")
	art.dress("", {})
	_check(art.texture == null, "no wearer clears the figure")
	art.free()
	TestFeel.restore()


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append(message)
