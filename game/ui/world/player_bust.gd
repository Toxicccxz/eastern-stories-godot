class_name PlayerBust
extends PortraitPixels
## The dialogue paintings have their own faces, collars and palettes. Keep one
## finished texture for the box, including across pages and changes of speaker.
const Arms := preload("res://ui/world/portrait_arms.gd")
const Jewels := preload("res://ui/world/portrait_jewels.gd")

var _wearer: String
var _items: Dictionary[StringName, StringName] = {}
var _texture: Texture2D


func picture(wearer: String, items: Dictionary[StringName, StringName]) -> Texture2D:
	if wearer == _wearer and items == _items:
		return _texture
	var source := PersonPortraits.bust(wearer)
	if source == null:
		return null
	_wearer = wearer
	_items = items.duplicate()
	var female := wearer == PersonPortraits.player_id(CharacterState.GENDER_FEMALE)
	var looks := PlayerOutfit.looks(items)
	canvas = source.get_image().duplicate()
	canvas.convert(Image.FORMAT_RGBA8)
	if not female:
		# Trim the painted sword up to the ribbon and the slope of the shoulder.
		box(Vector2i(0, 45), 30, 8, Color.TRANSPARENT)
		box(Vector2i(0, 53), 45, 38, Color.TRANSPARENT)
		var widths: Array[int] = [42, 41, 39, 36, 33, 31]
		for row: int in widths.size():
			box(Vector2i(0, 91 + row), widths[row], 1, Color.TRANSPARENT)
	var armor: Dictionary = looks.get(&"armor", {})
	var cloth: Dictionary = looks.get(&"cloth", {})
	var robe: bool = armor.get("kind") == "garment"
	if robe or not cloth.is_empty():
		_tunic(female, armor if robe else cloth, cloth if robe else {})
	var collar := Vector2i(52, 86) if female else Vector2i(73, 88)
	if looks.has(&"surcoat") or armor.has("cloak"):
		_mantle(collar, looks.get(&"surcoat", {}), armor)
	if armor.get("kind") == "armor_suit":
		_plates(collar, armor)
	var head: Dictionary = looks.get(&"head", {})
	# Let the loose scarf ends fly behind the grips, keeping its knot on the hair.
	var silhouette := canvas.duplicate() as Image if head.get("style") == "scarf" else canvas
	_ornaments(collar, head, looks.get(&"neck", {}), armor if armor.get("kind") == "helmet" else {})
	_back(female, looks, silhouette)
	_texture = ImageTexture.create_from_image(canvas)
	return _texture


func _tunic(female: bool, data: Dictionary, inner: Dictionary) -> void:
	var cloth := ink(data, "cloth", "99846b")
	var trim := ink(data, "trim", "624634")
	var palette: Dictionary = {
		0xf4f4f2: cloth, 0xd8d9db: cloth.darkened(0.10), 0xc2bcbc: cloth.darkened(0.21),
		0x9e9fa5: cloth.darkened(0.33), 0x62595d: trim.darkened(0.35), 0x877c87: trim,
	} if female else {
		0x59abad: cloth, 0x4d999e: cloth.darkened(0.09), 0x368990: cloth.darkened(0.22),
		0x21727c: cloth.darkened(0.32), 0x225b65: cloth.darkened(0.47), 0x123348: trim.darkened(0.40),
	}
	for y: int in range(76, 128):
		for x: int in range(94 if female else 128):
			var pixel := canvas.get_pixel(x, y)
			var rgb := pixel.to_rgba32() >> 8
			if pixel.a > 0.0 and palette.has(rgb):
				canvas.set_pixel(x, y, palette[rgb])
	var top := Vector2i(65, 95) if female else Vector2i(88, 99)
	var end := top + Vector2i(-32, 31)
	line(top, end, trim.darkened(0.34), 6)
	line(top - Vector2i.ONE, end - Vector2i.ONE, trim, 4)
	if not inner.is_empty():
		line(top - Vector2i(4, 1), end - Vector2i(4, 1), ink(inner, "cloth", "99846b"), 3)
	if data.get("style") == "kasaya":
		line(top - Vector2i(39, 6), top + Vector2i(-1, 31), ink(data, "drape", "2e5350"), 12)


func _mantle(collar: Vector2i, cape: Dictionary, armor: Dictionary) -> void:
	var color := ink(cape, "color", armor.get("cloak", "6e6254"))
	var shade := ink(cape, "collar", color.darkened(0.36).to_html(false))
	var straw: bool = cape.get("style") == "straw"
	var light := ink(cape, "color2" if straw else "fur", color.lightened(0.25).to_html(false))
	for side: int in [-1, 1]:
		var start := collar + Vector2i(-17, 1) if side < 0 else collar + Vector2i(17, 10)
		var span := 35 if side < 0 else 21
		var end := start + Vector2i(side * span, 17)
		poly([start, end, end + Vector2i(side * 8, 23), start + Vector2i(side * 10, 31)], shade)
		for i: int in range(0, span, 3):
			var at := start + Vector2i(i * side, roundi(i * 0.46))
			if straw:
				var tip := at + Vector2i(side * 10, 18 + i % 7)
				line(at, tip, shade, 5)
				line(at, tip, light if i % 2 else color, 3)
			else:
				oval(at + Vector2i(0, 5), 8, 9, shade)
				oval(at, 7, 7, color)
				oval(at - Vector2i(2, 3), 4, 3 + i % 4, light)


func _plates(collar: Vector2i, data: Dictionary) -> void:
	var metal := ink(data, "plate", "8e979d")
	var shade := ink(data, "plate2", "6f777b")
	var cord := ink(data, "trim", "6b1c12")
	var mirror := ink(data, "mirror", "d6dcdf")
	var heart := collar + Vector2i(6, 38)
	for side: int in [-1, 1]:
		var shoulder := collar + Vector2i(-36, 12) if side < 0 else collar + Vector2i(27, 18)
		line(shoulder, heart, cord, 10)
		line(shoulder, heart, shade, 6)
		for i: int in 3:
			var at := shoulder + Vector2i(side * 3 * i, 8 * i)
			var radius := 19 if side < 0 else 13
			oval(at + Vector2i.DOWN, radius, 9, cord)
			oval(at, radius, 8, shade)
			oval(at - Vector2i(1, 2), radius - 2, 6, metal)
			line(at - Vector2i(5, 5), at + Vector2i(3, -6), metal.lightened(0.32), 2)
			for stud: int in [-1, 0, 1]:
				oval(at + Vector2i(stud * (radius - 6), 3 - absi(stud)), 1, 1, mirror)
	oval(heart, 20, 20, cord)
	oval(heart, 17, 17, mirror)
	oval(heart, 14, 14, metal)
	oval(heart, 10, 10, mirror)


## Both near ears here are 16 px left and 28 px below the brow. Double the
## smaller portrait's ornaments there, with a shorter drop below the collar.
func _ornaments(collar: Vector2i, head: Dictionary, neck: Dictionary, helmet: Dictionary) -> void:
	if head.is_empty() and neck.is_empty() and helmet.is_empty():
		return
	var jewels := Jewels.new()
	jewels.canvas = Image.create_empty(128, 96, false, Image.FORMAT_RGBA8)
	if not head.is_empty() or not helmet.is_empty():
		jewels.adorn(false, head, {}, helmet)
		var hat := jewels.canvas.get_region(Rect2i(31, 2, 56, 44))
		hat.resize(112, 88, Image.INTERPOLATE_NEAREST)
		canvas.blend_rect(hat, Rect2i(0, 0, 112, 88), Vector2i(collar.x - 63, 0))
	if not neck.is_empty():
		jewels.canvas.fill(Color.TRANSPARENT)
		jewels.adorn(false, {}, neck, {})
		var pendant := jewels.canvas.get_region(Rect2i(47, 43, 36, 40))
		pendant.resize(45, 50, Image.INTERPOLATE_NEAREST)
		canvas.blend_rect(pendant, Rect2i(0, 0, 45, 50), collar - Vector2i(25, 5))


## Cross the grips behind the shoulders. Long poles rise past the shoulders
## whereas the blades run down the back. Neither can cover the painted face.
func _back(female: bool, looks: Dictionary[StringName, Dictionary], silhouette: Image) -> void:
	if not looks.has(PlayerOutfit.PRIMARY) and not looks.has(PlayerOutfit.SECONDARY) and not looks.has(&"shield"):
		return
	var arms := Arms.new()
	arms.canvas = Image.create_empty(128, 256, false, Image.FORMAT_RGBA8)
	for side: int in [-1, 1]:
		var item: Dictionary = looks.get(PlayerOutfit.PRIMARY if side < 0 else PlayerOutfit.SECONDARY, {})
		if item.is_empty():
			continue
		var kind: String = item.kind
		var grip := Vector2i(22 if female else 36, 101) if side < 0 else Vector2i(82 if female else 108, 105)
		var turn := side
		if kind in ["sword", "saber", "dagger"]:
			grip = Vector2i(14, 66) if side < 0 else Vector2i(111, 49 if female else 62)
			turn = -side
		elif kind in ["staff", "fork"]:
			grip = Vector2i(14 if female else 19, 135) if side < 0 else Vector2i(108, 124)
		elif kind in ["axe", "hammer"]:
			grip = Vector2i(28 if side < 0 else 94, 107)
		elif kind == "fan":
			grip = Vector2i(23 if female else 33, 80) if side < 0 else Vector2i(86 if female else 106, 85)
		elif kind in ["whip", "rope", "whisk", "broom", "ruler", "cleaver", "scissors"]:
			grip = Vector2i(18, 72) if side < 0 else Vector2i(106, 72)
			turn = -side
		arms.hold(grip, turn, item)
	if looks.has(&"shield"):
		arms.hold(Vector2i(105, 100), 1, looks[&"shield"])
	var region := Rect2i(Vector2i.ZERO, PersonPortraits.BUST_SIZE)
	arms.canvas.blit_rect_mask(canvas, silhouette, region, Vector2i.ZERO)
	canvas.blit_rect_mask(arms.canvas, arms.canvas, region, Vector2i.ZERO)
