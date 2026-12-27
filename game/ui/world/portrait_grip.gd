extends PortraitPixels
## Raised forearms on the full-length pictures. A grip belongs to the same layer
## as its weapon, pivoting from the painted elbow just below the moving sleeve.
const Arms := preload("res://ui/world/portrait_arms.gd")

var _female: bool
var _both: bool
var _skin: Color
var _shade: Color
var _shadow: Color


func _init(female: bool, main: StringName) -> void:
	_female = female
	var weapon := GameContent.catalog().item(main) if not main.is_empty() else null
	_both = weapon != null and weapon.is_two_handed
	_skin = Color("f3c7aa" if female else "f7cbaa")
	_shade = Color("d8b29f" if female else "d4a990")
	_shadow = Color("9f6c5d" if female else "966c5f")


## Remove only the arm that moves. Restore the hem behind the relaxed fingers
## in the source palette, before the tunic is dyed and the mantle is put on.
func uncover(body: Image, looks: Dictionary[StringName, Dictionary]) -> void:
	canvas = body
	if looks.has(PlayerOutfit.PRIMARY):
		if _female:
			box(Vector2i(10, 111), 17, 49, Color.TRANSPARENT)
			box(Vector2i(27, 144), 2, 13, Color("9e9a9f"))
			poly([Vector2i(30, 129), Vector2i(24, 158), Vector2i(29, 155)], Color("5b5766"))
		else:
			box(Vector2i(25, 100), 15, 45, Color.TRANSPARENT)
			box(Vector2i(40, 125), 6, 16, Color("143841"))
			box(Vector2i(40, 141), 5, 4, Color("143841"))
	if _both or looks.has(PlayerOutfit.SECONDARY) or looks.has(&"shield"):
		if _female:
			box(Vector2i(78, 111), 22, 49, Color.TRANSPARENT)
			poly([Vector2i(74, 116), Vector2i(78, 128), Vector2i(83, 159), Vector2i(77, 155)], Color("9e9a9f"))
			line(Vector2i(74, 117), Vector2i(83, 158), Color("5b5766"), 2)
		else:
			box(Vector2i(90, 100), 13, 42, Color.TRANSPARENT)
			box(Vector2i(89, 105), 2, 31, Color("942e26"))


func layer(looks: Dictionary[StringName, Dictionary]) -> Image:
	canvas = Image.create_empty(128, 256, false, Image.FORMAT_RGBA8)
	var arms := Arms.new()
	arms.canvas = canvas
	var palm := Vector2i(21, 150) if _female else Vector2i(37, 134)
	var wrist := palm - Vector2i(5, 11)
	var across := Vector2.RIGHT
	for side: int in [-1, 1]:
		var weapon: Dictionary = looks.get(PlayerOutfit.PRIMARY if side < 0 or _both else PlayerOutfit.SECONDARY, {})
		if weapon.is_empty():
			continue
		var elbow := Vector2i(20, 111) if _female else Vector2i(32, 100)
		if side > 0:
			elbow = Vector2i(83, 111) if _female else Vector2i(95, 100)
		if not _both and weapon.kind in ["staff", "fork", "axe", "hammer", "meat"]:
			elbow += Vector2i(-3 * side, 3)
		var hand := _grip(elbow, side, weapon.kind)
		if _both:
			hand = elbow + Vector2i(26, -7) if side < 0 else palm + Arms.LOWER_GRIP
		var along := Vector2(hand - elbow).normalized()
		var cuff := hand - Vector2i((along * 8.0).round())
		_bracer(elbow, cuff, along.orthogonal())
		oval(hand, 7, 6, _shadow)
		if side < 0 or not _both:
			arms.hold(hand, side, weapon, Arms.Carry.BOTH if _both else Arms.Carry.HAND)
		if weapon.kind == "fan":
			_fan_grip(hand, side)
		else:
			_fingers(hand, -1 if hand.x > elbow.x else 1)
		if side < 0:
			palm = hand
			wrist = cuff
			across = along.orthogonal()
	if looks.has(&"shield"):
		arms.hold(Vector2i(90, 114) if _female else Vector2i(97, 102), 1, looks[&"shield"])
	if looks.has(&"wrists"):
		var bead := ink(looks[&"wrists"], "color", "b8452f")
		for i: int in 6:
			var p := wrist + Vector2i((across * (2 * i - 5)).round()) + Vector2i(0, absi(3 - i) - 2)
			oval(p, 2, 2, bead.darkened(0.28))
			oval(p, 1, 1, bead)
			dot(p - Vector2i.ONE, bead.lightened(0.55))
	if looks.has(&"finger"):
		var ring: Dictionary = looks[&"finger"]
		var at := palm + Vector2i(-1, 3)
		line(at, at + Vector2i(3, -2), ink(ring, "band", "d8bf7a"), 2)
		oval(at, 1, 1, ink(ring, "gem", "cfe8e4"))
		dot(at - Vector2i.ONE, Color.WHITE)
	return canvas


func _grip(elbow: Vector2i, side: int, kind: String) -> Vector2i:
	match kind:
		"staff", "fork":
			return Vector2i(13 if side < 0 else 112, 88 if _female else 86)
		"axe", "hammer", "meat":
			return Vector2i(23 if side < 0 else 104, elbow.y - 24)
		"sword":
			return elbow + (Vector2i(22, 20) if side < 0 else Vector2i(-11, 26))
		"saber":
			return elbow + Vector2i(-25 * side, 10)
		"dagger", "cleaver", "scissors", "ruler":
			return elbow + Vector2i(-13 * side, 25)
		"whip", "whisk", "rope", "broom":
			return elbow + Vector2i(-9 * side, 23)
		"fan":
			return elbow + Vector2i(-21 * side, -14)
		_:
			return elbow + Vector2i(-24 * side, -8)


func _bracer(elbow: Vector2i, cuff: Vector2i, across: Vector2) -> void:
	var leather := Color("353a57" if _female else "372727")
	var lit := Color("626987" if _female else "614335")
	var dark := Color("181a25" if _female else "1a1216")
	oval(elbow - Vector2i(0, 2), 7, 8, _shadow)
	oval(elbow - Vector2i(0, 3), 6, 7, _shade)
	oval(elbow - Vector2i(0, 5), 5, 6, _skin)
	elbow += Vector2i((Vector2(cuff - elbow).normalized() * 3.0).round())
	var wide := Vector2i((across * 7.0).round())
	var narrow := Vector2i((across * 5.0).round())
	poly([elbow - wide, elbow + wide, cuff + narrow, cuff - narrow], dark)
	poly([elbow - wide / 2, elbow + wide, cuff + narrow, cuff - narrow / 2], leather)
	line(elbow + wide / 2, cuff + narrow / 2, lit, 3)
	for end: Vector2i in [elbow, cuff]:
		var span: Vector2i = wide if end == elbow else narrow
		line(end - span, end + span, dark, 3)
		line(end - span / 2, end + span, lit)
	var middle := (elbow + cuff) / 2
	line(elbow - wide / 2, middle + narrow / 2, dark, 2)
	line(middle + narrow / 2, cuff - narrow / 2, dark, 2)
	dot(middle + narrow / 2, Color("ba9569"))


## A fan rests on the fingers. The thumb presses the ribs just above the pin.
func _fan_grip(hand: Vector2i, side: int) -> void:
	var heel := hand + Vector2i(3 * side, 2)
	oval(heel, 4, 4, _shade)
	oval(heel - Vector2i(0, 1), 3, 4, _skin)
	for i: int in 3:
		var knuckle := hand + Vector2i(0, i * 3 - 1)
		var tip := knuckle + Vector2i((i - 6) * side, -1)
		line(knuckle, tip, _shadow, 3)
		line(knuckle, tip, _skin if i < 2 else _shade, 2)
	var thumb := hand - Vector2i(side * 4, 4)
	line(heel, thumb, _shadow, 4)
	line(heel - Vector2i(0, 1), thumb - Vector2i(0, 1), _skin, 3)
	dot(thumb - Vector2i(0, 1), _skin.lightened(0.48))


## Three curled fingers and the opposing thumb wrap over the haft.
func _fingers(hand: Vector2i, side: int) -> void:
	oval(hand + Vector2i(side * 3, 0), 4, 5, _shade)
	oval(hand + Vector2i(side * 3, -1), 3, 4, _skin)
	for i: int in 3:
		var p := hand + Vector2i(0, i * 3 - 2)
		line(p, p - Vector2i(side * (4 - i), 0), _shadow, 3)
		line(p + Vector2i(side * 2, 0), p - Vector2i(side * (4 - i), 0), _skin, 2)
	line(hand + Vector2i(side * 2, -5), hand - Vector2i(side * 4, 1), _shadow, 4)
	line(hand + Vector2i(side * 2, -6), hand - Vector2i(side * 4, 2), _skin, 3)
