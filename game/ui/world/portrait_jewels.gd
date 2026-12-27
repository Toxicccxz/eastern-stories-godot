extends PortraitPixels
## The two paintings have different proportions. Anchor ornaments to the brow, near ear
## and collar, keeping the face and the top two rows of the breathing frames clear.


func adorn(female: bool, head: Dictionary, neck: Dictionary, helmet: Dictionary) -> void:
	var brow := Vector2i(55, 27) if female else Vector2i(65, 19)
	var ear := Vector2i(45, 47) if female else Vector2i(57, 33)
	if not neck.is_empty():
		_neck(Vector2i(56, 63) if female else Vector2i(67, 47), neck)
	# Both copper helmets are body armour in ES2. The head slot can still be occupied.
	if not helmet.is_empty():
		_dome(brow, helmet, true)
	match String(head.get("kind", "")):
		"eyepatch":
			var eye := Vector2i(58, 41) if female else Vector2i(69, 27)
			var strap := ink(head, "strap", "4b3a2c")
			var patch := ink(head, "color", "1d1612")
			line(ear + Vector2i(-2, -9), eye, strap, 2)
			line(eye, eye + Vector2i(9, -8), strap)
			oval(eye, 6 if female else 4, 4 if female else 3, patch)
			line(eye + Vector2i(-3, -1), eye + Vector2i(1, -2), patch.lightened(0.18))
		"earrings":
			var hook := ink(head, "hook", "d8bf7a")
			_stone(ear, hook)
			line(ear, ear + Vector2i(0, 7), hook)
			_stone(ear + Vector2i(0, 6), ink(head, "drop", "c8344a"))
			dot(ear + Vector2i(0, 9), hook)
		"flower":
			_flower(brow + Vector2i(-13, -3), head)
		"headwear":
			var style: String = head.get("style", "crown")
			match style:
				"hairpin":
					_pin(brow + Vector2i(-17, -10), head)
				"cap", "scarf":
					if helmet.is_empty():
						_dome(brow, head, false)
					else:
						# Only the lower edge of the cloth shows under the metal brim.
						line(brow + Vector2i(-15, 8), brow + Vector2i(14, 2), ink(head, "color", "6b5a45"), 2)
					if style == "scarf":
						_tails(brow + Vector2i(-15, 4), head)
				_:
					_crown(brow + Vector2i(-3, -4), head, style == "tall")


func _stone(p: Vector2i, color: Color) -> void:
	oval(p, 2, 2, color.darkened(0.35))
	box(p - Vector2i.ONE, 3, 3, color)
	dot(p - Vector2i.ONE, color.lightened(0.72))


func _flower(p: Vector2i, data: Dictionary) -> void:
	var count: int = data.get("petals", 5)
	var petal := ink(data, "petal", "e8b83a")
	var shade := ink(data, "petal2", "d08a1a")
	for i: int in count:
		var tip := p + Vector2i((Vector2.UP.rotated(TAU * i / count) * 4.0).round())
		oval(tip, 3, 3, shade)
		oval(tip - Vector2i.ONE, 2, 2, petal)
		dot(tip - Vector2i(1, 2), petal.lightened(0.28))
	_stone(p, shade if data.get("bud", false) else ink(data, "heart", "f2dc8e"))


func _pin(p: Vector2i, data: Dictionary) -> void:
	var shaft := ink(data, "color", "c9ccc8")
	var accent := ink(data, "accent", "a8aca8")
	line(p, p + Vector2i(19, 7), shaft.darkened(0.3), 2)
	line(p, p + Vector2i(19, 7), shaft.lightened(0.35))
	if data.has("wings_color"):
		var wings := ink(data, "wings_color", "d6dcdf")
		for side: int in [-1, 1]:
			line(p, p + Vector2i(6 * side, -4), wings, 2)
			line(p, p + Vector2i(5 * side, -1), wings.darkened(0.18))
	_stone(p, accent)
	line(p + Vector2i(0, 2), p + Vector2i(0, 8), shaft)
	_stone(p + Vector2i(0, 9), accent)


func _crown(p: Vector2i, data: Dictionary, tall: bool) -> void:
	var color := ink(data, "color", "3a2e26")
	var trim := ink(data, "accent", "d8bf7a")
	var h := mini(16, p.y - 4)
	oval(p + Vector2i(0, -3), 10, 5, color)
	if tall:
		for side: int in [-1, 1, 0]:
			var tip := p + Vector2i(10 * side, -h + 3 * absi(side))
			var root := p + Vector2i(side * 4, 0)
			line(root, tip, color, 5)
			line(root, tip, trim, 2)
			dot(tip, trim.lightened(0.5))
	else:
		box(p + Vector2i(-6, -h + 2), 13, h - 3, color)
		box(p + Vector2i(-3, -h), 7, 3, color.lightened(0.18))
		line(p + Vector2i(-15, -4), p + Vector2i(14, -7), trim)
		_stone(p + Vector2i(-14, -4), trim)
		_stone(p + Vector2i(4, -4), ink(data, "gem", "7fbf9a"))
	line(p + Vector2i(-10, 1), p + Vector2i(10, -1), trim, 2)


func _dome(p: Vector2i, data: Dictionary, metal: bool) -> void:
	var color := ink(data, "metal" if metal else "color", "8a6a3a")
	var trim := ink(data, "trim" if metal else "accent", "d8bf7a")
	var top := Vector2i(p.x - 3, maxi(5, p.y - 20))
	var left := p + Vector2i(-17, 6)
	var right := p + Vector2i(17, 0)
	var shade := color.darkened(0.31)
	poly([left, left + Vector2i(2, -11), top + Vector2i(-7, 2), top, top + Vector2i(9, 2), right - Vector2i(3, 7), right], color)
	poly([top, top + Vector2i(9, 2), right - Vector2i(3, 7), right, p + Vector2i(7, 2)], shade)
	line(left + Vector2i(4, -10), top + Vector2i(-5, 3), color.lightened(0.24), 2)
	if metal:
		var guard := left + Vector2i(1, 0)
		poly([guard, guard + Vector2i(10, -2), guard + Vector2i(13, 13), guard + Vector2i(4, 17)], shade)
		for n: int in 3:
			line(guard + Vector2i(3, 4 + n * 4), guard + Vector2i(10, 2 + n * 4), color, 2)
		line(top, p + Vector2i(6, 1), trim, 2)
		var plume := ink(data, "plume", "c0392b")
		poly([top, top + Vector2i(-7, -2), top + Vector2i(-16, 0), top + Vector2i(-25, 10), top + Vector2i(-13, 5)], plume)
		line(top + Vector2i(-8, 0), top + Vector2i(-18, 3), plume.lightened(0.24))
	_stone(top, trim)
	line(left, right, trim, 3)
	line(left - Vector2i.DOWN, right - Vector2i.DOWN, trim.lightened(0.32))
	_stone(p + Vector2i(8, 1), ink(data, "crest", "d8bf7a") if data.has("crest") else trim)


func _tails(p: Vector2i, data: Dictionary) -> void:
	var cloth := ink(data, "color", "b9d4e0")
	poly([p, p + Vector2i(-10, 4), p + Vector2i(-17, 18), p + Vector2i(-7, 9), p + Vector2i(0, 6)], cloth)
	poly([p, p + Vector2i(-7, 10), p + Vector2i(-5, 24), p + Vector2i(-2, 13), p + Vector2i(2, 5)], cloth.darkened(0.24))
	oval(p, 4, 3, ink(data, "accent", "4f8aa6"))


func _neck(p: Vector2i, data: Dictionary) -> void:
	var style: String = data.get("style", "")
	var bead := ink(data, "bead", "f2ece4")
	if style == "brooch":
		var brooch := p + Vector2i(-14, 9)
		var gold := ink(data, "setting", "d8bf7a")
		for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			oval(brooch + direction * 3, 2, 2, gold)
		_stone(brooch, bead)
		return
	var cord := ink(data, "cord", "8a1f12")
	var centre := p + Vector2i(3, 17)
	for side: int in [-1, 1]:
		var end := p + (Vector2i(-11, 0) if side < 0 else Vector2i(8, 2))
		if style == "beads":
			var other := ink(data, "bead2", "e8c8d8")
			for i: int in range(0 if side < 0 else 1, 6):
				var at := Vector2(centre).lerp(Vector2(end), i / 5.0)
				at.x += side * sin(PI * i / 5.0) * 1.5
				_stone(Vector2i(at.round()), other if i % 3 == 0 else bead)
		else:
			line(end, centre, cord)
	if style == "beads":
		return
	var token: bool = data.get("kind") == "token"
	var face := ink(data, "color" if token else "charm", "e6c34a")
	var mark := ink(data, "emblem" if token else "mark", "c0392b")
	var edge := ink(data, "border", "f0d070") if token else face.darkened(0.2)
	box(centre + Vector2i(-4, 0), 9, 11, edge)
	box(centre + Vector2i(-3, 1), 7, 9, face)
	line(centre + Vector2i(0, 2), centre + Vector2i(0, 8), mark)
	line(centre + Vector2i(-2, 4), centre + Vector2i(2, 4), mark)
	if token:
		box(centre + Vector2i(-1, 11), 3, 6, ink(data, "tassel", "c83a1a"))
