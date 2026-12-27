extends PortraitPixels

## The same kinds, materials and ornaments as the bag's VoxelItemLook, at the scale of
## the player's full portrait. Work outwards from either palm. Positive y is down.
const STEEL := "c9d1d6"
const BRASS := "a88447"
const LOWER_GRIP := Vector2i(17, 30)
enum Carry { BACK, HAND, BOTH }

var _palm: Vector2i
var _side: int
var _room: int
var _lean: float


func hold(hand: Vector2i, side: int, look: Dictionary, carry: Carry = Carry.BACK) -> void:
	_palm = hand
	_side = side
	_room = (hand.x if side < 0 else canvas.get_width() - 1 - hand.x) - 3
	_lean = 0.0
	var kind := String(look.get("kind", ""))
	match kind:
		"sword", "saber", "dagger":
			_blade(look, kind)
		"axe", "hammer":
			_haft(look, kind, carry == Carry.BOTH)
		"staff", "fork":
			_pole(look, kind, carry != Carry.BACK)
		"whip", "rope", "whisk", "broom":
			_strands(look, kind)
		"fan":
			_fan(look)
		"cleaver", "scissors", "ruler":
			_tool(look, kind)
		"meat":
			_roast(look)
		"shield":
			_shield(look)
		"knives", "darts", "needles", "feather", "leaves", "petals", "chess":
			_missiles(look, kind)


func _p(x: int, y: int) -> Vector2i:
	return _palm + Vector2i((x + roundi(y * _lean)) * _side, y)


## Across the weapon, including both ends.
func _span(x: int, end: int, y: int, tone: Color) -> void:
	box(_p(x if _side > 0 else end, y), end - x + 1, 1, tone)


func _rod(top: int, bottom: int, tone: Color, radius: int = 2) -> void:
	var light := tone.lightened(0.26)
	var shade := tone.darkened(0.32)
	for y: int in range(top, bottom + 1):
		_span(-radius, radius, y, tone)
		dot(_p(-radius, y), shade)
		dot(_p(radius - 1, y), light)


func _loop(center: Vector2i, rx: int, ry: int, tone: Color, width: int = 1) -> void:
	var previous := center + Vector2i(rx, 0)
	for i: int in range(1, 25):
		var angle: float = TAU * i / 24.0
		var at := center + Vector2i(roundi(rx * cos(angle)), roundi(ry * sin(angle)))
		line(previous, at, tone.lightened(0.3) if i in [15, 16, 17, 18] else tone, width)
		previous = at


## The two faces of a 剑 meet at a ridge. A 刀 has a thick back and sweeps out at the tip.
func _blade(data: Dictionary, kind: String) -> void:
	var short: bool = kind == "dagger"
	var curved: bool = kind == "saber"
	var length := roundi((42.0 if short else 76.0) * float(data.get("length", 0.7 if short else 1.0)))
	var width := maxi(3, roundi(77.0 * float(data.get("width", 0.11 if curved else 0.075))))
	var sweep := roundi(length * float(data.get("curve", 0.06))) if curved else 0
	var guard_y: int = 9 if short else 13
	var broken := bool(data.get("broken", false))
	_lean = minf(0.55, float(_room - sweep - 2) / (length + guard_y))
	var steel := ink(data, "blade", STEEL)
	var ridge := ink(data, "back" if curved else "ridge", "8e979d")
	var edge := steel.lightened(0.46)
	var shade := steel.darkened(0.21)
	var end: int = roundi(length * 0.42) if broken else length
	for i: int in range(end):
		var t := float(i) / length
		var y: int = guard_y + i
		var w := maxi(1, roundi(width * minf(1.0, (1.0 - t) * 6.0)))
		var x := roundi(sweep * t * t * t) - floori(w * 0.5)
		var seam := x + (0 if curved else floori(w * 0.5))
		_span(x, x + w - 1, y, steel)
		if seam > x:
			_span(x, seam - 1, y, shade)
		dot(_p(seam, y), ridge)
		dot(_p(x + w - 1, y), edge)
		if i > 3 and seam + 1 <= x + w - 2 and (i + y) % 39 < 6:
			_span(seam + 1, x + w - 2, y, steel.lightened(0.22))
		if data.has("notch") and absi(i - roundi(length * 0.6)) < 2:
			_span(x, x + 1, y, ink(data, "notch", "343538"))
	if broken:
		for x: int in range(-2, 3):
			line(_p(x, guard_y + end - 1), _p(x, guard_y + end + absi(x * 3) % 4), steel)
	var guard := ink(data, "guard", BRASS)
	var grip := ink(data, "grip", "4a3426")
	var wrap := ink(data, "wrap", "2e2119")
	var base: int = -guard_y
	_rod(base, guard_y, grip)
	for y: int in range(base + 1, guard_y, 4):
		line(_p(-2, y), _p(2, y - 2), wrap)
	var span: int = 6 if short else (8 if curved else 10)
	for sign_x: int in [-1, 1]:
		var x: int = span * sign_x
		var rise: int = -roundi(x * _lean) + (0 if curved else 2)
		line(_p(0, guard_y), _p(x, guard_y + rise), guard.darkened(0.32), 4)
		line(_p(0, guard_y - 1), _p(x, guard_y + rise - 1), guard.lightened(0.2), 2)
	_rod(guard_y - 2, guard_y + 3, guard, 4)
	_span(-4, 4, guard_y + 2, guard.lightened(0.48))
	if data.has("inlay"):
		oval(_p(0, guard_y + 1), 2, 3, ink(data, "inlay", STEEL))
	var pommel: Color = ink(data, "pommel", guard.to_html(false))
	if data.get("ring", false):
		_loop(_p(0, base - 4), 4, 4, pommel, 2)
	else:
		_rod(base - 2, base + 1, pommel, 3)
		_span(-2, 2, base - 2, pommel.lightened(0.38))
	if data.has("tassel"):
		var silk := ink(data, "tassel", "a6291e")
		var knot := _p(12, base + 8)
		line(_p(2, base - 1), knot, silk.darkened(0.18), 2)
		oval(knot, 2, 3, silk)
		for i: int in range(-2, 3):
			line(knot + Vector2i(0, 3), knot + Vector2i(_side * (5 + i), 17 - absi(i)), silk.lightened(0.12) if i == 1 else silk.darkened(absf(i) * 0.13))


func _haft(data: Dictionary, kind: String, both: bool) -> void:
	var y := -roundi((38.0 if both else 49.0) * float(data.get("length", 0.9)))
	_lean = -float(LOWER_GRIP.x) / LOWER_GRIP.y if both else -minf(0.35, float(_room - 15) / (10 - y))
	var end_y: int = LOWER_GRIP.y + 12 if both else 15
	var head := ink(data, "head", "8f979b")
	var band := ink(data, "band", "4c5356")
	_rod(y - 9, end_y, ink(data, "haft", "6b4a2e"))
	_rod(end_y - 2, end_y + 1, ink(data, "cap", "4b3a2c"), 3)
	if kind == "axe":
		poly([_p(-6, y - 4), _p(5, y - 5), _p(13, y - 11), _p(15, y), _p(12, y + 11), _p(4, y + 5), _p(-6, y + 4)], head)
		poly([_p(13, y - 11), _p(15, y), _p(12, y + 11), _p(10, y + 9), _p(12, y), _p(11, y - 9)], ink(data, "edge", "d4dadd"))
		_rod(y - 6, y + 6, head.darkened(0.14), 3)
		return
	var square: bool = data.get("shape") == "square"
	var radius := roundi(float(data.get("size", 0.24)) * 43.0)
	for i: int in range(-radius, radius + 1):
		var r := 14 if square else radius - maxi(0, absi(i) - 5)
		if data.get("shape") == "round":
			r = roundi(sqrt(float(radius * radius - i * i)))
		_span(-r, r, y + i, head.darkened(maxf(0.0, i * 0.025)))
		if r > 4:
			_span(-r, -r + 3, y + i, head.darkened(0.31))
			_span(r - 4, r - 2, y + i, head.lightened(0.27))
	for end: int in [-1, 1]:
		_rod(y + end * (radius - 2) - 1, y + end * (radius - 2), band, 8 if not square else 13)


func _pole(data: Dictionary, kind: String, grounded: bool) -> void:
	var y := -roundi((51.0 if grounded else 74.0) * float(data.get("length", 1.0)))
	var bottom: int = 246 - _palm.y if grounded else 74
	if data.get("head") == "vajra":
		bottom -= 17
	_lean = 0.04 if grounded else -minf(0.18, float(_room - 11) / (26 - y))
	var cap := ink(data, "cap", BRASS)
	_rod(y, bottom, ink(data, "shaft", "8a6a3e"), roundi(39.0 * float(data.get("thick", 0.05))))
	_rod(bottom - 6, bottom + 1, cap, 3)
	if kind == "fork":
		var steel := ink(data, "head", STEEL)
		var half := floori(float(data.get("prongs", 5)) * 0.5)
		_rod(y, y + 3, steel, 3 * half + 1)
		for i: int in range(-half, half + 1):
			var top: int = y - 24 + absi(i) * 3
			line(_p(i * 3, y), _p(i * 3, top + 2), steel, 2)
			line(_p(i * 3, y), _p(i * 3, top), steel.lightened(0.32))
		return
	_rod(y - 2, y + 7, cap, 3)
	if data.has("bands"):
		for at: int in [-50, -25, 25, 50]:
			_rod(at, at + 2, ink(data, "bands", BRASS), 3)
	match String(data.get("head", "")):
		"vajra":
			for end: int in [-1, 1]:
				var at: int = y if end < 0 else bottom
				for x: int in [-6, 0, 6]:
					line(_p(0, at), _p(x, at + end * 8), cap, 3)
					line(_p(x, at + end * 8), _p(0, at + end * 17), cap.lightened(0.25), 2)
		"rings":
			_loop(_p(0, y - 11), 9, 11, cap, 3)
			_rod(y - 25, y, cap, 1)
			for x: int in [-8, -4, 4, 8]:
				_loop(_p(x, y + 2 - absi(x)), 2, 6, ink(data, "jingle", BRASS), 2)


func _strands(data: Dictionary, kind: String) -> void:
	var style := String(data.get("style", ""))
	var hair := ink(data, "lash", "7a5232")
	_lean = 0.19 if style == "segmented" else 0.1
	if kind != "rope" and style != "tail":
		_rod(-44 if kind == "broom" else -12, 18, ink(data, "handle", "4a3426"))
		_rod(15, 18, ink(data, "tie" if kind == "broom" else "cap", BRASS), 3)
	if style == "segmented":
		_rod(16, 83, ink(data, "cap", BRASS), 1)
		for i: int in 8:
			_rod(17 + i * 8, 23 + i * 8, hair, 3 if i < 4 else 2)
	elif style == "tail":
		for y: int in range(-5, 58):
			var x := roundi(5.0 * sin(y * 0.055))
			var r := 4 - floori(maxi(0, y) / 18.0)
			_span(x - r, x + r, y, hair)
			dot(_p(x + r, y), hair.lightened(0.24))
		for x: int in range(-5, 6):
			line(_p(0, 56), _p(x, 78 - absi(x)), ink(data, "tuft", "3a2a20"), 2)
	elif kind == "rope" or kind == "whip":
		if kind == "rope":
			hair = ink(data, "color", "b49a62")
			_rod(-7, 18, hair)
		for i: int in 3:
			_loop(_p(i - 3, 35 + i * 3), 9 + i, 20 + i, hair.darkened(i * 0.12), 2)
		line(_p(6, 49), _p(11, 70), hair, 2)
	else:
		var straw: bool = kind == "broom"
		hair = ink(data, "bristle" if straw else "hair", "eee8dc")
		for x: int in range(-11, 12):
			line(_p(roundi(x * 0.23), 18), _p(x, (59 if straw else 73) - x * x % 7), hair.darkened(absf(x - 3) * 0.025), 2)
		if straw:
			_rod(28, 31, ink(data, "tie", "6b4a2e"), 6)


func _tool(data: Dictionary, kind: String) -> void:
	var steel := ink(data, "blade", STEEL)
	_lean = 0.18
	match kind:
		"ruler":
			_rod(-12, 50, ink(data, "wood", "b98a4a"), 4)
			for i: int in 20:
				_span(-4, 0 if i % 5 == 0 else -2, i * 3 - 9, ink(data, "marks", "3a2618"))
		"cleaver":
			_rod(-10, 10, ink(data, "grip", "6b4a2e"))
			_rod(8, 10, ink(data, "band", "4b3a2c"), 3)
			for y: int in range(11, 36):
				_span(-2, 12, y, steel)
				_span(-2, -1, y, ink(data, "back", "6f777b"))
				_span(10, 12, y, steel.lightened(0.56))
			if data.has("hole"):
				oval(_p(2, 31), 1, 1, ink(data, "hole", "2e2119"))
		"scissors":
			var handle := ink(data, "handle", "3d3530")
			var long_arms: bool = data.get("style") == "long"
			for i: int in [-1, 1]:
				line(_p(-4 * i, -12 if long_arms else -2), _p(0, 11), handle, 3)
				if not long_arms:
					_loop(_p(-5 * i, -4), 4, 6, handle, 2)
				poly([_p(-2, 10), _p(2, 10), _p(7 * i, 50 if long_arms else 33)], steel)
			oval(_p(0, 11), 2, 2, ink(data, "pin", BRASS))


## Splay the ribs above the hand, exposing the joint below the little finger.
func _fan(data: Dictionary) -> void:
	var ribs := ink(data, "ribs", "4c5356")
	var pin := ink(data, "pin", BRASS)
	var hinge := _p(1, 8)
	var previous := hinge
	var inner := hinge
	for i: int in 11:
		var angle := -1.36 + i * 0.225
		var axis := Vector2(_side * sin(angle) * 0.83, -cos(angle))
		var edge := hinge + Vector2i((axis * 32.0).round())
		var fold := hinge + Vector2i((axis * 13.0).round())
		if i > 0:
			var leaf := ink(data, "leaf" if i % 2 == 0 else "leaf2", STEEL)
			poly([inner, previous, edge, fold], leaf)
			line(previous, edge, leaf.lightened(0.52), 2)
			line(inner, fold, leaf.darkened(0.2))
			line(inner + (previous - inner) / 4, fold + (edge - fold) / 4, leaf.lightened(0.28))
			line(hinge, previous, ribs, 2 if i == 1 else 1)
			line(previous + (hinge - previous) / 8, edge + (hinge - edge) / 8, leaf.darkened(0.15))
		previous = edge
		inner = fold
	line(hinge, previous, ribs, 2)
	oval(hinge, 3, 3, ribs.darkened(0.3))
	oval(hinge, 2, 2, pin)
	dot(hinge - Vector2i.ONE, pin.lightened(0.6))


func _roast(data: Dictionary) -> void:
	var style := String(data.get("style", ""))
	var meat := ink(data, "meat", "9c5530")
	var r: int = 8 if style == "drumstick" else 12
	_lean = -0.18
	if style != "roast":
		var bone := ink(data, "bone", "ece2c8")
		_rod(-23, 10, bone)
		for i: int in [-2, 2]:
			oval(_p(i, 10), 2, 3, bone)
	var y: int = -14 if style == "roast" else -21
	oval(_p(0, y), r, r + 5, ink(data, "crust", "6e3518"))
	oval(_p(1, y - 3), r - 1, r + 1, meat)
	for x: int in [-3, 1, 5]:
		line(_p(x, y - 5), _p(x - 3, y), meat.lightened(0.3), 2)


func _missiles(data: Dictionary, kind: String) -> void:
	_lean = -0.28
	match kind:
		"knives", "darts":
			var steel := ink(data, "blade", STEEL)
			for i: int in [-1, 0, 1]:
				var x: int = 7 * i
				line(_p(-3 * i, 9), _p(x, -19), ink(data, "grip", "4a3426"), 2)
				poly([_p(x, -25), _p(x - 3, -18), _p(3 * i, -10), _p(x + 3, -18)], steel)
				line(_p(x, -25), _p(3 * i, -10), steel.darkened(0.3))
				line(_p(-3 * i, 8), _p(-6 * i, 16), ink(data, "tassel", "c0392b"), 3)
		"needles":
			for i: int in [-1, 0, 1]:
				line(_p(0, 4), _p(i * 7, -21), ink(data, "needle", STEEL))
			if data.has("thread"):
				_loop(_p(-4, 9), 4, 6, ink(data, "thread", "d84a5a"))
		"feather":
			for i: int in range(8, 33):
				var w := roundi(5 * sin((i - 8) * PI / 25.0))
				var vane := ink(data, "tip" if i > 27 else "vane", "c9874a")
				for j: int in [-1, 1]:
					line(_p(0, -i), _p(w * j, -i - 3), vane.darkened(0.22 if j < 0 else 0.0))
			line(_p(0, 4), _p(0, -34), Color("efe6d0"))
		"chess":
			for i: int in [0, 1]:
				oval(_p(5 * i, -8 - 5 * i), 5, 4, Color("282127") if i == 0 else Color("e0dbc4"))
				oval(_p(5 * i + 1, -10 - 5 * i), 2, 1, Color("857f82") if i == 0 else Color("fcf9e3"))
		"petals", "leaves":
			var key: String = "petal" if kind == "petals" else "leaf"
			for i: int in range(-2, 3):
				var tint := ink(data, key if i % 2 == 0 else key + "2", "6f9a45")
				line(_p(0, -3), _p(i * 4, -16 + absi(i) * 3), tint, 4)
				dot(_p(i * 4, -16 + absi(i) * 3), tint.lightened(0.3))


func _shield(data: Dictionary) -> void:
	var face := ink(data, "face", "a0703f")
	var rim := ink(data, "rim", "5a3a24")
	var boss := ink(data, "boss", BRASS)
	oval(_p(1, 1), 19, 25, rim.darkened(0.28))
	oval(_p(0, -1), 19, 25, rim)
	oval(_p(0, -1), 16, 22, face.darkened(0.25))
	oval(_p(1, -3), 15, 20, face)
	_loop(_p(0, -1), 17, 23, rim.lightened(0.31))
	for i: int in 12:
		var angle: float = TAU * i / 12.0
		oval(_p(roundi(14 * cos(angle)), roundi(19 * sin(angle)) - 1), 1, 1, ink(data, "studs", BRASS))
	oval(_p(0, 0), 8, 10, rim)
	oval(_p(0, -1), 7, 9, boss)
	oval(_p(2, -5), 3, 3, boss.lightened(0.46))
