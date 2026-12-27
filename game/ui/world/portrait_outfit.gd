extends PortraitPixels
## Dress the two full-body paintings from their own palettes. Only the clothing pixels
## change dye: the face, fingers, hair and the shading in the source stay intact.
const Arms := preload("res://ui/world/portrait_arms.gd")
const Jewels := preload("res://ui/world/portrait_jewels.gd")

var _female: bool
var _belt: Vector2i
var _palm: Vector2i
var _other: Vector2i
var _held: Image


func paint(source: Image, female: bool, items: Dictionary[StringName, StringName]) -> void:
	_female = female
	_belt = Vector2i(55, 116) if female else Vector2i(66, 102)
	_palm = Vector2i(21, 150) if female else Vector2i(37, 134)
	_other = Vector2i(92, 149) if female else Vector2i(95, 133)
	var looks: Dictionary[StringName, Dictionary] = {}
	for slot: StringName in items:
		looks[slot] = VoxelItemLook.look(items[slot])
	var armor: Dictionary = looks.get(&"armor", {})
	var cloth: Dictionary = looks.get(&"cloth", {})
	var waist: Dictionary = looks.get(&"waist", {})
	var cape: Dictionary = looks.get(&"surcoat", {})
	# The headless renderer can return the same image again on the next outfit.
	canvas = source.duplicate()
	canvas.convert(Image.FORMAT_RGBA8)
	_remove_painted_sword()
	_shoes(looks.get(&"boots", {}), looks.get(&"feet", {}))
	if armor.get("kind") == "garment":
		_tunic(armor)
		# A robe in the armour slot leaves the shirt's inner lapel visible.
		if not cloth.is_empty():
			line(_belt + Vector2i(5, -50), _belt + Vector2i(-10, -33), ink(cloth, "cloth", "99846b"), 3)
			line(_belt + Vector2i(2, -50), _belt + Vector2i(-11, -35), ink(cloth, "trim", "624634"))
	elif not cloth.is_empty():
		_tunic(cloth)
	if waist.get("kind") == "skirt":
		_skirt(waist, true)
	if armor.get("kind") == "armor_suit":
		_plates(armor)
	if waist.get("kind") == "belt":
		_buckle(waist)
	if not cape.is_empty() or armor.has("cloak"):
		_mantle(cape, armor)
	var jewels := Jewels.new()
	jewels.canvas = canvas
	jewels.adorn(female, looks.get(&"head", {}), looks.get(&"neck", {}), armor if armor.get("kind") == "helmet" else {})
	_hands(looks)


## The original paintings have a sword even when unarmed. Trim the hilt above the
## man's shoulder and the scabbards outside the legs, leaving both sashes in place.
func _remove_painted_sword() -> void:
	if _female:
		box(Vector2i(85, 160), 24, 59, Color.TRANSPARENT)
		box(Vector2i(85, 157), 4, 3, Color.TRANSPARENT)
	else:
		box(Vector2i(26, 22), 15, 21, Color.TRANSPARENT)
		box(Vector2i(41, 40), 2, 3, Color.TRANSPARENT)
		box(Vector2i(36, 43), 13, 6, Color.TRANSPARENT)
		box(Vector2i(36, 49), 10, 1, Color.TRANSPARENT)
		box(Vector2i(36, 50), 8, 1, Color.TRANSPARENT)
		box(Vector2i(90, 147), 16, 5, Color.TRANSPARENT)
		box(Vector2i(89, 152), 16, 10, Color.TRANSPARENT)
		box(Vector2i(88, 162), 16, 23, Color.TRANSPARENT)


## A hand stays on the hilt throughout a breath. Hold these in front of the body.
func _hands(looks: Dictionary[StringName, Dictionary]) -> void:
	_held = Image.create_empty(128, 256, false, Image.FORMAT_RGBA8)
	var arms := Arms.new()
	arms.canvas = _held
	for side: int in [-1, 1]:
		var weapon: Dictionary = looks.get(PlayerPortrait.PRIMARY if side < 0 else PlayerPortrait.SECONDARY, {})
		if weapon.is_empty():
			continue
		var hand: Vector2i = _palm if side < 0 else _other
		arms.hold(hand, side, weapon)
		# The fingers close over the grip; keep the original shading on the knuckles.
		var fingers := Rect2i(hand - Vector2i(4, 4), Vector2i(9, 9))
		_held.blit_rect(canvas, fingers, fingers.position)
	if looks.has(&"shield"):
		arms.hold(_other, 1, looks[&"shield"])
	if looks.has(&"wrists"):
		var bead := ink(looks[&"wrists"], "color", "b8452f")
		for i: int in 6:
			var p := _palm + Vector2i(i * 2 - 10, -10 - absi(3 - i))
			arms.oval(p, 2, 2, bead.darkened(0.28))
			arms.oval(p, 1, 1, bead)
			arms.dot(p - Vector2i.ONE, bead.lightened(0.55))
	if looks.has(&"finger"):
		var ring: Dictionary = looks[&"finger"]
		var at := _palm + Vector2i(-1, 3)
		arms.line(at, at + Vector2i(3, -2), ink(ring, "band", "d8bf7a"), 2)
		arms.oval(at, 1, 1, ink(ring, "gem", "cfe8e4"))
		arms.dot(at - Vector2i.ONE, Color.WHITE)


## Five pixel poses. The shoulders rise with the ribs and the chin follows by
## only two pixels. Take up slack at the collar and let out folds above the sash.
func pose(step: int) -> Image:
	var frame := Image.create_empty(128, 256, false, Image.FORMAT_RGBA8)
	var neck: int = _belt.y - 56
	var chest: int = _belt.y - 26
	var chin: int = step >> 1
	var shoulders: int = mini(step, 3)
	var ribs: int = (step + 1) >> 1
	frame.blit_rect(canvas, Rect2i(0, 0, 128, neck), Vector2i(0, -chin))
	frame.blit_rect(canvas, Rect2i(0, neck, 128, chest - neck + shoulders - ribs), Vector2i(0, neck - shoulders))
	var waist: int = _belt.y - 10
	frame.blit_rect(canvas, Rect2i(0, chest, 128, waist - chest + ribs), Vector2i(0, chest - ribs))
	frame.blit_rect(canvas, Rect2i(0, waist, 128, canvas.get_height() - waist), Vector2i(0, waist))
	frame.blend_rect(_held, Rect2i(Vector2i.ZERO, _held.get_size()), Vector2i.ZERO)
	return frame


func _tunic(data: Dictionary) -> void:
	var cloth := ink(data, "cloth", "99846b")
	var trim := ink(data, "trim", "624634")
	var sash := ink(data, "sash", trim.to_html(false))
	var style: String = data.get("style", "shirt")
	var palette: Dictionary = {
		0xeef1ed: cloth, 0xd5dadb: cloth.darkened(0.09), 0xc6c5c6: cloth.darkened(0.16),
		0xb9b8b9: cloth.darkened(0.21), 0xa9a6a8: cloth.darkened(0.28), 0x9e9a9f: cloth.darkened(0.35),
		0x5b5766: trim.darkened(0.32), 0x867584: trim,
	} if _female else {
		0x63aeb0: cloth, 0x5da2a4: cloth.darkened(0.08), 0x267682: cloth.darkened(0.31),
		0x2d5a66: cloth.darkened(0.51), 0x143841: trim.darkened(0.46),
		0x96ada3: trim.lightened(0.15), 0x8ac2b9: cloth.lightened(0.22),
		0xc94d2f: sash, 0xab472d: sash.darkened(0.16), 0x942e26: sash.darkened(0.32),
	}
	var end: int = 161 if _female else 140
	for y: int in range(_belt.y - 57, end):
		for x: int in range(12, 100):
			if _female and ((y < 67 and (x < 31 or x > 66)) or (y > 103 and (x < 28 or x > 81))):
				continue
			var pixel := canvas.get_pixel(x, y)
			if pixel.a > 0.0:
				var rgb: int = pixel.to_rgba32() >> 8
				if palette.has(rgb):
					canvas.set_pixel(x, y, palette[rgb])
				elif _female and x >= 34 and x < 75 and y >= 68 and rgb in [0xd8b29f, 0xf3c7aa]:
					canvas.set_pixel(x, y, cloth.darkened(0.13))
	if style in ["robe", "dress", "kasaya"]:
		_skirt(data, false)
	var collar := _belt + Vector2i(9, -49)
	var lapel := _belt + Vector2i(-17, -20)
	line(collar, lapel, trim.darkened(0.25), 4)
	line(collar - Vector2i(1, 0), lapel - Vector2i(1, 0), trim, 2)
	line(lapel, _belt + Vector2i(-14, -4), trim, 3)
	if style == "jacket":
		var buttons := ink(data, "buttons", "d8bf7a")
		for i: int in 4:
			var at := _belt + Vector2i(-1, -30 + i * 7)
			line(at - Vector2i(4, 0), at + Vector2i(3, 0), trim, 2)
			oval(at, 1, 1, buttons)
	elif style == "kasaya":
		line(_belt + Vector2i(-20, -45), _belt + Vector2i(14, -7), ink(data, "drape", "2e5350"), 9)
	var accent := ink(data, "accent", "e6c34a")
	match String(data.get("pattern", "")):
		"flower", "cloud":
			for p: Vector2i in [Vector2i(10, -22), Vector2i(5, -16), Vector2i(-11, 23)]:
				var at := _belt + p
				if data.pattern == "flower":
					for offset: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
						oval(at + offset * 2, 1, 1, accent)
					dot(at, ink(data, "accent2", trim.to_html(false)))
				else:
					oval(at, 3, 2, accent)
					oval(at, 2, 1, cloth)
					line(at + Vector2i(-5, 2), at + Vector2i(3, 2), accent)
		"bagua", "emblem":
			var at := _belt + Vector2i(7, -21)
			oval(at, 9, 9, accent)
			oval(at, 7, 7, cloth)
			for i: int in 8:
				var p := at + Vector2i((Vector2.UP.rotated(i * PI / 4.0) * 7.0).round())
				oval(p, 1, 1, cloth)
			oval(at, 4, 4, accent)
			oval(at + Vector2i(1, 2), 2, 2, cloth)
			dot(at + Vector2i(0, -2), cloth)
	_band(sash)


func _band(color: Color) -> void:
	var left := _belt - Vector2i(19, 1)
	var right := _belt + Vector2i(16, -1)
	for i: int in range(-4, 5):
		var offset := Vector2i(0, i)
		var paint := color.darkened(0.32 if i in [-4, 0, 4] else 0.0)
		line(left + offset, _belt + offset, paint)
		line(_belt + offset, right + offset, paint)
	line(left + Vector2i(9, 2), right - Vector2i(0, 2), color.lightened(0.22))


func _buckle(data: Dictionary) -> void:
	var leather := ink(data, "color", "a0703f")
	var metal := ink(data, "buckle", "a88447")
	_band(leather)
	if data.get("tails", false):
		for i: int in [-1, 1]:
			var end := _belt + Vector2i(8 + 6 * i, 31 + 5 * i)
			line(_belt + Vector2i(7, 1), end, leather.darkened(0.18), 5)
			line(end - Vector2i(2, 3), end + Vector2i(2, -3), metal, 2)
	oval(_belt, 8, 6, metal.darkened(0.35))
	oval(_belt - Vector2i.DOWN, 7, 5, metal)
	oval(_belt - Vector2i.DOWN, 4, 3, ink(data, "gem", leather.to_html(false)))
	line(_belt + Vector2i(-4, -4), _belt + Vector2i(2, -5), metal.lightened(0.45))


## Folds spread from the waist. Lift the front of a robe for the leading leg.
func _skirt(data: Dictionary, separate: bool) -> void:
	var dress: bool = separate or data.get("style") == "dress"
	var cloth := ink(data, "color" if separate else "cloth", "927e68")
	var hem := ink(data, "band" if separate else "trim", "6b4a33")
	var shade := ink(data, "color2", cloth.darkened(0.22).to_html(false))
	var length: int = (210 if dress else 188) - _belt.y
	var start: int = 4 if separate else (36 if _female else 28)
	var front: int = 1 if _female else -1
	for i: int in range(start, length + 5):
		var t := float(i) / length
		var half := roundi(19.0 + t * (26.0 if dress else 21.0))
		for x: int in range(-half, half + 1):
			var at := _belt + Vector2i(x - roundi(t * 4.0), i)
			if i < 47 and (at.x < 29 or at.x > 80) and _female:
				continue
			if not _female and i < 42 and (at.x < 40 or at.x > 88):
				continue
			var fold: float = fposmod(float(x) * 4.5 / half, 1.0)
			var edge: int = length - i + roundi(3 * sin(fold * PI)) - roundi(5 * absf(float(x) / half))
			if edge < 0 or (not dress and absi(x - front * 12) < (i - 44) * 0.22):
				continue
			var tone: Color = shade if fold < 0.33 or x < -half * 0.7 else cloth
			if fold < 0.12:
				tone = shade.darkened(0.25)
			elif fold > 0.85 and x > -half * 0.6:
				tone = cloth.lightened(0.11)
			if edge < 3 or edge == 6:
				tone = hem
			elif edge == 4 and data.has("accent"):
				tone = ink(data, "accent", "eeddb4")
			dot(at, tone)
	if separate:
		_band(hem)


func _plates(data: Dictionary) -> void:
	var metal := ink(data, "plate", "8e979d")
	var shade := ink(data, "plate2", "6f777b")
	var cord := ink(data, "trim", "6b1c12")
	var mirror := ink(data, "mirror", "d6dcdf")
	var heart := _belt - Vector2i(0, 28)
	for side: int in [-1, 1]:
		var p := heart + Vector2i(side * 24 - 3, -9)
		for i: int in 3:
			var at := p + Vector2i(side * (i * 2), i * 5)
			oval(at, 12, 6, cord)
			oval(at - Vector2i.DOWN, 11, 5, shade)
			oval(at + Vector2i(-2, -3), 8, 2, metal)
			dot(at + Vector2i(side * 8, 0), mirror)
		line(p + Vector2i(4 * side, -3), heart, cord, 6)
	for row: int in 5:
		var y: int = heart.y - 12 + row * 7
		for col: int in 6:
			var p := Vector2i(heart.x - 19 + col * 7, y + absi(3 - col) - 2)
			box(p, 8, 8, shade.darkened(0.32))
			box(p + Vector2i.ONE, 6, 6, shade if col < 2 else metal)
			line(p + Vector2i(1, 1), p + Vector2i(5, 1), metal.lightened(0.24))
			dot(p + Vector2i(3, 4), cord)
	oval(heart, 14, 15, cord)
	oval(heart, 12, 13, shade)
	oval(heart - Vector2i.ONE, 11, 12, mirror)
	oval(heart, 9, 10, metal)
	oval(heart, 6, 7, mirror)
	oval(heart - Vector2i(2, 3), 3, 3, mirror.lightened(0.58))


func _mantle(cape: Dictionary, armor: Dictionary) -> void:
	var color := ink(cape, "color", armor.get("cloak", "6e6254"))
	var straw: bool = cape.get("style") == "straw"
	var collar := ink(cape, "collar", color.darkened(0.34).to_html(false))
	var highlight := ink(cape, "color2" if straw else "fur", color.lightened(0.22).to_html(false))
	var front: Image = canvas
	canvas = Image.create_empty(128, 256, false, Image.FORMAT_RGBA8)
	var shoulder := _belt - Vector2i(3, 44)
	for side: int in [-1, 1]:
		var top := shoulder + Vector2i(side * 25, 0)
		var end := Vector2i(shoulder.x + side * 50, 166 if straw else 201)
		poly([top, end, end - Vector2i(side * 8, 9), end - Vector2i(side * 20, 0), _belt + Vector2i(0, 63), _belt, shoulder], collar)
		poly([top, end - Vector2i(side * 3, 7), end - Vector2i(side * 14, 17), _belt + Vector2i(side * 12, 0)], color)
		line(top, end - Vector2i(side * 3, 7), highlight)
	canvas.blit_rect_mask(front, front, Rect2i(Vector2i.ZERO, front.get_size()), Vector2i.ZERO)
	if cape.is_empty():
		return
	for side: int in [-1, 1]:
		for i: int in range(9, 35, 2):
			var p := shoulder + Vector2i(side * i, roundi((i - 12) * 0.56))
			if straw:
				var end := p + Vector2i(side * 6, 16 + (i * 7) % 9)
				line(p, end, collar, 4)
				line(p, end, highlight if i % 3 == 0 else color, 2)
			else:
				oval(p, 6, 7, collar)
				oval(p + Vector2i(0, -4), 5, 6, color)
				oval(p + Vector2i(-1, -6), 3, 3 + i % 3, highlight)
		line(shoulder + Vector2i(side * 11, -1), shoulder + Vector2i(3, 6), collar, 2)
	oval(shoulder + Vector2i(3, 6), 4, 4, ink(cape, "clasp", "c9bfa0"))


## ES2 can occupy feet and boots together. The upper shows above the outside shoe.
func _shoes(boots: Dictionary, feet: Dictionary) -> void:
	if boots.is_empty() and feet.is_empty():
		return
	var outer: Dictionary = feet if boots.is_empty() else boots
	var high: bool = outer.get("style") == "boots"
	var top: int = 209 if _female else 198
	for y: int in range(top, 253):
		var foot: bool = y >= 235
		var data: Dictionary = feet if not foot and not feet.is_empty() else outer
		if not foot and not high and data == outer:
			continue
		var leather := ink(data, "color", "9a6a3e")
		var trim := ink(data, "trim", leather.darkened(0.23).to_html(false))
		for x: int in range(12, 100):
			var old := canvas.get_pixel(x, y)
			if old.a == 0.0:
				continue
			var tone := leather.darkened(clampf(0.57 - old.v * 1.25, 0.0, 0.52))
			if y < top + 5:
				tone = ink(data, "fur", trim.to_html(false))
			elif y == top + 6 or y == 233:
				tone = trim
			elif foot and canvas.get_pixel(x, y + 3).a == 0.0:
				tone = ink(data, "sole", "3a2618")
			elif foot and data.has("straps") and (x + y) % 7 < 2:
				tone = ink(data, "straps", "8a6a3e")
			elif foot and data.has("accent") and y < 245 and (x - y) % 5 == 0:
				tone = ink(data, "accent", "f2c94a")
			canvas.set_pixel(x, y, tone)
