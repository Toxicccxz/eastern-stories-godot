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
	var missing: Array[StringName] = []
	for item: ItemContentDefinition in GameContent.catalog().items():
		if String(item.item_definition_id).contains("#"):
			continue
		var slot: StringName
		if item.weapon_definition() != null:
			slot = PlayerPortrait.PRIMARY
		elif item.armor_definition() != null:
			slot = item.armor_definition().armor_type
		else:
			continue
		var items: Dictionary[StringName, StringName] = {slot: item.item_definition_id}
		outfit.paint(source, female, items)
		if outfit.pose(0).get_data() == plain.get_data():
			missing.append(item.item_definition_id)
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
	gear[PlayerPortrait.SECONDARY] = &"es2:d/oldpine/obj/short_sword"
	outfit.paint(source, female, gear)
	var short_sword: Image = outfit.pose(0)
	gear[PlayerPortrait.PRIMARY] = &"es2:obj/longsword"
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
