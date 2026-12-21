extends RefCounted

## Carved stone and plaited rushes for a meditation hall.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")


## A split reed catches light on its rim. Stagger the joins between the
## coils and sink the middle where a sitter's weight has flattened them.
static func cushion(s: Shapes, root: Node3D, w: float, data: Dictionary) -> void:
	var braid: Array = data["braid"]
	var worn: bool = data.get("worn", true)
	for row: int in 13:
		var dz := (row - 6) / 13.0
		var half := roundi(13.0 * sqrt(0.25 - dz * dz))
		var y := 0.137 - absf(dz) * 0.065
		s.box(root, Vector3(0, y * 0.5, dz * w), Vector3(2 * half, 0, 1) * w / 13.0 + Vector3.UP * y, braid[0])
	for band: int in 5:
		var radius := (0.059 + 0.094 * band) * w
		var count := 4 + band * 6
		for i: int in count:
			var angle := TAU * i / count + 0.36 * band
			var point := Vector3(cos(angle), 0, sin(angle)) * radius
			point.y = 0.134 + band * (0.007 if worn else 0.004)
			var fiber: String = braid[1 + (band + i) % 2]
			if worn and i <= 2 and band >= 3:
				fiber = braid[0]
			s.tilted_box(root, point, Vector3(0.105 * w, 0.052, radius * TAU / count), fiber, Vector3(0, -angle + 0.26, 0.04))
	for stitch: int in 8:
		var angle := TAU * stitch / 8.0
		var edge := Vector3(0.453 * w * cos(angle), 0.145, 0.453 * w * sin(angle))
		s.tilted_box(root, edge, Vector3(w * 0.126, 0.094, 0.042), braid[0], Vector3(0, -angle, 0))


## A seated figure cut from one block. The pearl illuminates the hands and
## the stone immediately below. Mineral pigment survives in the robe folds.
static func statue(s: Shapes, root: Node3D, w: float, d: float, data: Dictionary) -> void:
	var stone: Array = data.get("stone", ["828879", "b4bba1", "525c5a"])
	var robe: String = data.get("robe", "597677")
	var base: String = data.get("base", "454646")
	var pearl: String = data["pearl"]
	var scale := minf(float(data.get("height", 4.12)) / 4.12, minf(w / 2.91, d / 2.36))
	var figure := Node3D.new()
	root.add_child(figure)
	figure.scale = Vector3.ONE * scale
	s.compact[figure] = true
	# A squared plinth carries two interleaved ranks of upright lotus petals.
	s.box(figure, Vector3(0, 0.118, 0), Vector3(2.91, 0.236, 2.36), base)
	s.box(figure, Vector3(0, 0.274, 0), Vector3(2.79, 0.08, 2.23), stone[0])
	s.box(figure, Vector3(0, 0.402, 0), Vector3(2.54, 0.183, 1.98), stone[2])
	for ring: int in 2:
		for i: int in 16:
			var a := TAU * (i + 0.5 * ring) / 16.0
			var p := Vector3(1.14 * cos(a), 0.53 + 0.18 * ring, 0.895 * sin(a))
			var petal: String = stone[(i + ring) % 2]
			s.tilted_box(figure, p, Vector3(0.42, 0.242, 0.326), petal, Vector3(0, -a, 0.34))
			s.tilted_box(figure, p + Vector3(0.153 * cos(a), 0.162, 0.153 * sin(a)), Vector3(0.176, 0.136, 0.172), petal, Vector3(0, -a, 0))
	s.box(figure, Vector3(0, 0.705, 0), Vector3(1.82, 0.57, 1.47), base)
	# A broken brass edge to the aureole. Stepped edges also show in silhouette.
	for i: int in 17:
		var offset := i - 8
		var width := roundf(sqrt(73.0 - offset * offset)) * 0.242
		var p := Vector3(0, 2.808 + offset * 0.122, -0.855)
		s.box(figure, p, Vector3(width, 0.125, 0.273), base)
		s.box(figure, p + Vector3.BACK * 0.051, Vector3(width - 0.165, 0.122, 0.231), "a98249" if i % 6 else "766347")
		if absi(offset) < 8:
			s.box(figure, p + Vector3.BACK * 0.082, Vector3(width - 0.31, 0.124, 0.21), stone[2])
	s.box(figure, Vector3(0, 1.208, 0), Vector3(2.03, 0.468, 1.18), robe)
	s.box(figure, Vector3(0, 1.889, -0.122), Vector3(1.27, 1.186, 0.87), stone[0])
	s.box(figure, Vector3(0, 2.496, -0.042), Vector3(0.512, 0.25, 0.492), stone[1])
	for side: float in [-1.0, 1.0]:
		# The robe falls in successive narrow pleats from shoulder to knee.
		for i: int in 5:
			var fold := Vector3(side * (0.252 + 0.086 * i), 2.032 - i * 0.063, 0.316 + i * 0.026)
			s.tilted_box(figure, fold, Vector3(0.198, 0.89, 0.127), robe if i % 2 else stone[2], Vector3(0, 0, -side * 0.53))
			s.box(figure, Vector3(side * (0.122 + 0.195 * i), 1.215, 0.571 + 0.06 * sin(i)), Vector3(0.203, 0.339, 0.156), stone[2] if i % 2 else robe)
		s.box(figure, Vector3(side * 0.743, 1.889, -0.052), Vector3(0.352, 0.936, 0.65), robe)
		s.tilted_box(figure, Vector3(side * 0.566, 1.552, 0.363), Vector3(0.512, 0.287, 0.458), robe, Vector3(0, side * 0.58, 0))
		s.box(figure, Vector3(side * 0.173, 1.536, 0.553), Vector3(0.468, 0.144, 0.302), stone[1])
		s.box(figure, Vector3(side * 0.154, 1.657, 0.573), Vector3(0.309, 0.102, 0.13), stone[0])
	# Downcast eyes and a short row of curls narrowing towards the topknot.
	s.box(figure, Vector3(0, 2.991, 0), Vector3(0.907, 0.879, 0.87), stone[1])
	s.box(figure, Vector3(0, 2.987, 0.461), Vector3(0.101, 0.219, 0.106), stone[0])
	s.box(figure, Vector3(0, 2.774, 0.446), Vector3(0.209, 0.036, 0.039), "875e4b")
	for side: float in [-1.0, 1.0]:
		s.box(figure, Vector3(side * 0.504, 2.871, -0.018), Vector3(0.127, 0.667, 0.188), stone[0])
		s.box(figure, Vector3(side * 0.232, 3.022, 0.441), Vector3(0.188, 0.033, 0.039), base)
		s.box(figure, Vector3(side * 0.196, 3.14, 0.448), Vector3(0.28, 0.046, 0.044), stone[2])
	for band: int in 3:
		var half := 3 - band
		for ix: int in range(-half, half + 1):
			for iz: int in range(-half, half + 1):
				if ix * ix + iz * iz <= half * (half + 1):
					var tuft := Vector3(0.154 * ix, 3.393 + 0.165 * band, 0.154 * iz - 0.028)
					s.box(figure, tuft, Vector3(0.159, 0.185, 0.159), "2c4246" if (ix + iz + band) % 3 else "395957")
	s.box(figure, Vector3(0, 3.818, 0), Vector3(0.327, 0.087, 0.331), "c29e5e")
	for axis: Vector3 in [Vector3.UP, Vector3.RIGHT, Vector3.BACK]:
		s.box(figure, Vector3(0, 3.988, 0), Vector3.ONE * 0.201 + axis * 0.087, pearl + ":glow")
	var light := OmniLight3D.new()
	light.position = Vector3(0, 4.04 * scale, 0.691 * scale)
	light.light_color = Color(pearl)
	light.omni_range = float(data.get("range", 8.0))
	light.set_meta("day_energy", 1.24)
	light.set_meta("night_energy", 1.64)
	root.add_child(light)
