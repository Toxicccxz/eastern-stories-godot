extends PortraitPixels
## The two paintings have different proportions. Anchor ornaments to the brow, near ear
## and collar, keeping the face and the top two rows of the breathing frames clear.


func adorn(female: bool, head: Dictionary, neck: Dictionary) -> void:
	var brow := Vector2i(55, 27) if female else Vector2i(65, 19)
	var ear := Vector2i(45, 47) if female else Vector2i(57, 33)
	if not neck.is_empty():
		_neck(Vector2i(56, 63) if female else Vector2i(67, 47), neck)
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
