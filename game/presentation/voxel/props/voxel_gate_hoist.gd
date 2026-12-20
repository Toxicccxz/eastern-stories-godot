extends RefCounted

## A pair of vertical iron leaves hangs from two drums on a common shaft.
## The shaft's outer sprocket and the winding drum share a named hoist,
## so the hauling chain follows the two props even if either is moved.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Chain = preload("res://presentation/voxel/props/voxel_chain_anchor.gd")
const BLACK := "28232a"
const SCALE := "48505a"
const BRIGHT := "c7baa0:gloss"
const RUST := "9f4f2a"
const DRIVE_RADIUS := 0.35

var s: Shapes
var root: Node3D
var chain: Chain


func _init(shapes: Shapes, holder: Node3D) -> void:
	s = shapes
	root = holder
	chain = Chain.new(s, root)


## Riveted cover plates behind the shaft. The back edge is the one
## exposed to windblown sand; the washed seams catch the high sun.
static func cover(shapes: Shapes, holder: Node3D, top: Vector3, span: float, depth: float) -> void:
	const OXIDE := ["54434a", "594841", "604b43", "4b434b"]
	var count := maxi(3, roundi(span / 1.19))
	var pitch := span / count
	for i: int in count:
		var seam := top + Vector3((i - count * 0.5) * pitch, 0.022, -depth * 0.093)
		shapes.box(holder, seam + Vector3.RIGHT * (pitch * 0.5),
			Vector3(pitch - 0.026, 0.056, depth * 0.755), OXIDE[i % OXIDE.size()])
		if i == 0:
			continue
		shapes.box(holder, seam, Vector3(0.121, 0.098, depth * 0.853), BLACK)
		shapes.box(holder, seam + Vector3(0, 0.056, -depth * 0.331), Vector3(0.085, 0.052, 0.085), "aa8259")
	shapes.box(holder, top + Vector3(0, 0.052, -depth * 0.472), Vector3(span, 0.068, 0.068), SCALE)


static func cage(shapes: Shapes, holder: Node3D, hook: Vector3) -> void:
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			shapes.box(holder, hook + Vector3(side * 0.177, 0, end * 0.177),
				Vector3(0.044, 0.561, 0.046), "8c492c")
		shapes.box(holder, hook + Vector3.UP * (side * 0.202), Vector3(0.391, 0.033, 0.397), "bd7443")
	shapes.box(holder, hook - Vector3.UP * 0.395, Vector3(0.118, 0.103, 0.118), "af6536")


## A wheel in the YZ plane. The faces of its short straight segments meet
## on the inside of the rim, leaving the outside visibly faceted.
func _rim(hub: Vector3, radius: float, width: float, thick: float, finish: String, count: int = 12) -> void:
	var length := 2.0 * (radius + thick * 0.25) * tan(PI / count)
	for i: int in count:
		var a := TAU * i / count
		var at := hub + Vector3(0, cos(a), sin(a)) * radius
		s.tilted_box(root, at, Vector3(width, thick, length), finish, Vector3(a, 0, 0))


## Chain seats between the cheeks. Short polished flats on alternating
## teeth pick up the sunlight above the stone.
func _sprocket(hub: Vector3) -> void:
	_rim(hub, DRIVE_RADIUS * 0.5, 0.21, DRIVE_RADIUS, BLACK)
	_rim(hub, DRIVE_RADIUS, 0.22, 0.064, SCALE)
	for side: int in [-1, 1]:
		var cheek := hub + Vector3.RIGHT * (0.132 * side)
		_rim(cheek, DRIVE_RADIUS, 0.058, 0.104, RUST)
		s.box(root, cheek, Vector3(0.15, 0.23, 0.23), SCALE)
		for i: int in 6:
			var a := TAU * i / 6
			s.tilted_box(root, cheek + Vector3(0, cos(a), sin(a)) * 0.372,
				Vector3(0.063, 0.088, 0.083), BRIGHT, Vector3(a, 0, 0))


## Both leaves stay above the opening (canyon5.c). The drums wind at the
## same speed; each chain bears on the iron shoe near a leaf's foot.
func gate(w: float, d: float, raised: float, height: float, plates: Array) -> Vector3:
	root.name = "RaisedIronGate"
	var half := w * 0.5 - d
	var axle := Vector3(0, height + 1.06, d * 0.5 + 0.1)
	var drive := axle + Vector3.RIGHT * (w * 0.5 - 0.25)
	s.box(root, axle, Vector3(w - 0.34, 0.164, 0.164), BLACK)
	s.box(root, axle + Vector3.UP * 0.083, Vector3(w - 0.42, 0.027, 0.103), SCALE)
	_sprocket(drive)
	s.box(root, axle, Vector3(0.311, 0.232, 0.236), SCALE)
	for side: int in [-1, 1]:
		_leaf(side, half, raised, height, plates)
		s.box(root, axle + Vector3.RIGHT * (0.149 * side), Vector3(0.067, 0.28, 0.28), "ab6939")
		var journal := axle + Vector3.RIGHT * (side * half)
		s.box(root, journal + Vector3(0, -0.415, -0.179), Vector3(0.41, 0.341, 0.793), "753b29")
		s.box(root, journal - Vector3.UP * 0.092, Vector3(0.262, 0.51, 0.415), BLACK)
		s.box(root, journal + Vector3.UP * 0.154, Vector3(0.314, 0.087, 0.468), "976b3b")
		for pin: int in [-1, 1]:
			s.box(root, journal + Vector3(0, 0.221, pin * 0.144), Vector3(0.081, 0.05, 0.084), BRIGHT)
		var hub := axle + Vector3.RIGHT * (side * half * 0.8)
		_rim(hub, 0.135, 0.288, 0.27, "78402a")
		_rim(hub, 0.275, 0.201, 0.085, SCALE)
		for flange: int in [-1, 1]:
			_rim(hub + Vector3.RIGHT * (0.161 * flange), 0.275, 0.079, 0.167, BLACK)
		var shoe := Vector3(hub.x, raised + 0.31, 0.349)
		s.box(root, shoe - Vector3.BACK * 0.125, Vector3(0.327, 0.405, 0.313), BLACK)
		s.box(root, shoe, Vector3(0.395, 0.155, 0.144), RUST)
		s.box(root, shoe + Vector3.BACK * 0.077, Vector3(0.108, 0.1, 0.056), BRIGHT)
		chain.haul(shoe, hub + Vector3.BACK * 0.288)
	return root.transform * drive


func _leaf(side: int, width: float, bottom: float, top: float, plates: Array) -> void:
	var h := top - bottom
	var middle := Vector3(side * width * 0.5, bottom + h * 0.5, 0)
	var rng := Shapes.spot_rng(root.position, 47 + side)
	s.box(root, middle, Vector3(width - 0.052, h, 0.121), BLACK)
	var cols := maxi(2, roundi(width / 0.63))
	var rows := maxi(2, roundi(h / 0.58))
	var dx := (width - 0.099) / cols
	var dy := h / rows
	for row: int in rows:
		for col: int in cols:
			var x := (col + 0.5) * dx + 0.059
			var at := Vector3(side * x, bottom + (row + 0.5) * dy, 0)
			var plate: String = plates[rng.randi_range(0, plates.size() - 1)]
			s.box(root, at, Vector3(dx - 0.016, dy - 0.023, rng.randf_range(0.157, 0.19)), plate)
			if rng.randf() < 0.42:
				var seam := at + Vector3(-dx * 0.37, dy * 0.381, 0.094)
				s.box(root, seam, Vector3(dx * 0.236, dy * 0.163, 0.023), "743b2b")
				var drip := rng.randf_range(0.09, 0.33)
				s.box(root, seam - Vector3.UP * (drip * 0.5), Vector3(0.052, drip, 0.029), RUST)
	for x: float in [0.104, width - 0.141]:
		var stile := Vector3(side * x, middle.y, 0)
		s.box(root, stile, Vector3(0.158, h, 0.281), BLACK)
		s.box(root, stile + Vector3(0, 0, 0.146), Vector3(0.064, h - 0.048, 0.039), SCALE)
		for i: int in rows:
			var at := stile + Vector3(0, (i + 0.5) * dy - h * 0.5, 0.177)
			s.box(root, at, Vector3(0.091, 0.091, 0.064), "ab7f4e")
	for y: float in [bottom + 0.153, top - 0.161]:
		var strap := Vector3(middle.x, y, 0)
		s.box(root, strap, Vector3(width - 0.076, 0.289, 0.293), BLACK)
		s.box(root, strap + Vector3(0, 0.103, 0.159), Vector3(width - 0.069, 0.049, 0.046), RUST)
		for i: int in cols * 2:
			var x := (i + 0.5) * dx * 0.5 + 0.061
			var rivet := Vector3(x * side, y - 0.022, 0.17)
			s.box(root, rivet, Vector3(0.119, 0.122, 0.078), SCALE)
			s.box(root, rivet + Vector3(0, 0.021, 0.044), Vector3(0.078, 0.075, 0.047), BRIGHT)
	var teeth := maxi(2, roundi(width / 0.42))
	for i: int in teeth:
		var tooth := Vector3(side * width * (i + 0.5) / teeth, bottom, 0)
		s.box(root, tooth - Vector3.UP * 0.096, Vector3(0.205, 0.207, 0.181), SCALE)
		s.box(root, tooth - Vector3.UP * 0.237, Vector3(0.138, 0.139, 0.132), BLACK)
		s.box(root, tooth - Vector3.UP * 0.346, Vector3(0.068, 0.102, 0.09), "957757")


## The guide is let into the side facing the opening. Two lips retain
## the moving stile, with a strip of bare metal inside the rusty shoe.
func pier(w: float, d: float, height: float, side: int, stone: Array, iron: String) -> void:
	root.name = "GateGuideLeft" if side > 0 else "GateGuideRight"
	var rng := Shapes.spot_rng(root.position)
	var courses := maxi(2, roundi(height / 0.53))
	var h := height / courses
	for i: int in courses:
		var y := h * (i + 0.5)
		var offset := rng.randf_range(-0.032, 0.032)
		var block := Vector3(w * 0.976, h, d + offset)
		var sandstone: String = stone[rng.randi_range(0, stone.size() - 1)]
		s.shard(root, Vector3(offset, y, 0), block, sandstone, i + side)
		if i % 3 == 1:
			var band := Vector3(0, y + h * 0.37, 0)
			s.box(root, band, Vector3(w + 0.053, 0.178, d + 0.074), iron)
			s.box(root, band + Vector3.UP * 0.078, Vector3(w + 0.061, 0.052, d + 0.087), SCALE)
			for corner: int in [-1, 1]:
				var stud := band + Vector3(corner * w * 0.338, -0.014, d * 0.5 + 0.045)
				s.box(root, stud, Vector3(0.091, 0.092, 0.076), "bc864a")
				var length := rng.randf_range(0.088, 0.391)
				var stain := stud - Vector3(0, length * 0.5 + 0.075, 0.08)
				s.box(root, stain, Vector3(0.053, length, 0.083), "814329")
	s.box(root, Vector3(0, height + 0.072, 0), Vector3(w + 0.121, 0.176, d + 0.097), iron)
	s.box(root, Vector3(0, height + 0.197, 0), Vector3(w + 0.195, 0.124, d + 0.174), stone[0])
	s.box(root, Vector3(0, 0.133, 0), Vector3(w + 0.065, 0.28, d + 0.063), stone[-1])
	for lip: int in [-1, 1]:
		var guide := Vector3(side * w * 0.477, height * 0.5, lip * 0.221)
		s.box(root, guide, Vector3(0.168, height, 0.137), iron)
		s.box(root, guide + Vector3(side * 0.083, 0, -lip * 0.041), Vector3(0.031, height, 0.053), "908576")


## The timber frame stands wholly on the windlass's blocked bed. Both
## chain wheels have the same pitch radius, so their common tangent is
## one radius from the line between their axes.
func winch(w: float, d: float, wood: Array, iron: String, drive: Vector3) -> void:
	root.name = "GateWinch"
	var axle := Vector3.UP * 1.396
	s.box(root, Vector3.UP * 0.115, Vector3(w, 0.23, d), "7d614a")
	s.box(root, axle, Vector3(w, 0.149, 0.149), iron)
	for side: int in [-1, 1]:
		var x := side * w * 0.271
		s.box(root, Vector3(x, 0.292, 0), Vector3(0.275, 0.182, d * 0.947), wood[0])
		s.box(root, Vector3(x, 0.982, 0), Vector3(0.236, 1.34, 0.296), wood[-1])
		for end: int in [-1, 1]:
			var foot := Vector3(x, 0.355, end * d * 0.376)
			var brace := Vector3(x, 1.192, 0) - foot
			s.tilted_box(root, foot + brace * 0.5, Vector3(0.145, brace.length(), 0.173),
				wood[1 % wood.size()], Vector3(atan2(brace.z, brace.y), 0, 0))
			s.box(root, foot, Vector3(0.309, 0.087, 0.169), iron)
		for y: float in [0.496, 1.243, 1.589]:
			s.box(root, Vector3(x, y, 0), Vector3(0.274, 0.093, 0.346), iron)
			s.box(root, Vector3(x, y, 0.174), Vector3(0.068, 0.066, 0.049), BRIGHT)
	_sprocket(axle)
	# A ratchet and pawl hold the load while the gate stands open.
	var cog := axle + Vector3.RIGHT * (w * 0.409)
	_rim(cog, 0.205, 0.134, 0.395, iron)
	_rim(cog + Vector3.RIGHT * 0.071, 0.271, 0.064, 0.076, "ab6939", 10)
	s.box(root, cog + Vector3.RIGHT * 0.116, Vector3(0.101, 0.226, 0.226), SCALE)
	s.box(root, cog + Vector3.RIGHT * 0.173, Vector3(0.065, 0.121, 0.123), BRIGHT)
	for i: int in 10:
		var a := TAU * i / 10
		s.tilted_box(root, cog + Vector3(0, cos(a), sin(a)) * 0.416,
			Vector3(0.142, 0.141, 0.112), "ac733d", Vector3(a + 0.29, 0, 0))
	s.box(root, cog + Vector3(-0.114, -0.138, 0.156), Vector3(0.326, 0.121, 0.128), iron)
	s.tilted_box(root, cog + Vector3(0, 0.138, 0.286), Vector3(0.099, 0.609, 0.117), SCALE, Vector3(0.423, 0, 0))
	_wheel(axle - Vector3.RIGHT * (w * 0.418), d * 0.392, wood[0])
	var delta := drive - axle
	var tangent := Vector3(0, -delta.z, delta.y).normalized() * DRIVE_RADIUS
	chain.haul(axle + tangent, drive + tangent)


func _wheel(hub: Vector3, radius: float, wood: String) -> void:
	_rim(hub, radius, 0.162, 0.126, "ae6c38", 16)
	_rim(hub, radius + 0.067, 0.169, 0.049, SCALE, 16)
	for i: int in 8:
		var a := TAU * i / 8 + 0.188
		var offset := Vector3(0, cos(a), sin(a)) * radius
		s.tilted_box(root, hub + offset * 0.563, Vector3(0.124, radius * 1.118, 0.111),
			wood if i % 2 else "8c512a", Vector3(a, 0, 0))
		s.box(root, hub + offset - Vector3.RIGHT * 0.082, Vector3(0.073, 0.094, 0.099), BRIGHT)
		if i % 2 == 0:
			s.tilted_box(root, hub + offset * 1.143, Vector3(0.087, 0.187, 0.089), "c48a52", Vector3(a, 0, 0))
	s.box(root, hub, Vector3(0.237, 0.349, 0.337), BLACK)
	s.box(root, hub - Vector3.RIGHT * 0.119, Vector3(0.067, 0.173, 0.172), "cd9353")
