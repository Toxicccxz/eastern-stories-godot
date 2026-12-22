extends RefCounted

## A doorway cut into a cliff. Measure from the outer edge of the door's wall,
## so even a deep recess clears the neighbouring rock from either camera.
## Both poses belong to the view's shutters and use their normal cutaway.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const IRON := "343539"
# The pooled glaze keeps the polished edges' low roughness through cutaway.
const STEEL := "aabbbb" + Shapes.GLAZED_CLAY
const RIME := "8fc8d8:glow"

var s := Shapes.new()
var root: Node3D
var wear: RandomNumberGenerator
var w: float


func _init(parent: Node3D, width: float, depth: float) -> void:
	root = parent
	w = width
	s.frame.origin = Vector3.BACK * depth * 0.5
	wear = Shapes.spot_rng(root.position, 304)


func _threshold(rock: Array, height: float, is_open: bool) -> void:
	# The reveal returns into the rock behind the leaf. The worn sill
	# continues past the door as two courses fading into the shade.
	if is_open:
		s.box(root, Vector3(0, height * 0.5, -0.78), Vector3(w + 0.13, height, 0.148), "080f15")
		for row: int in 2:
			var z := -0.359 - row * 0.236
			var tint := "354346" if row == 0 else "1c292e"
			s.box(root, Vector3(0, 0.003, z), Vector3(w, 0.029, 0.227), tint)
			for side: float in [-1.0, 1.0]:
				for course: int in 6:
					var at := Vector3(side * w * 0.47, (course + 0.5) * height / 6, z)
					s.box(root, at, Vector3(0.18, height / 6 - 0.014, 0.234), tint)
	else:
		s.box(root, Vector3(0, height * 0.5, -0.073), Vector3(w, height, 0.18), "101a1d")
	var count := maxi(3, roundi(w / 0.46))
	for i: int in count:
		var x := ((i + 0.5) / count - 0.5) * w
		var depth := wear.randf_range(0.33, 0.48)
		var at := Vector3(x, 0.006, depth * 0.5 - 0.24)
		s.box(root, at, Vector3(w / count - 0.014, 0.046, depth), rock[i % rock.size()])


## A moss bed on a ledge with short uneven fingers running down its face.
func _moss(at: Vector3, colors: Array, count: int, fall: float) -> void:
	for i: int in count:
		var t := (i + 0.5) / count
		var length := fall * sin(PI * t) * wear.randf_range(0.13, 1.0)
		var lip := at + Vector3((t - 0.5) * count * 0.103, 0, wear.randf_range(0.0, 0.04))
		var depth := wear.randf_range(0.12, 0.37)
		s.box(root, lip + Vector3(0, -length * 0.5, 0), Vector3(0.104, length, 0.065), colors[-1])
		s.box(root, lip + Vector3(0, 0.013, -depth * 0.41), Vector3(0.117, wear.randf_range(0.06, 0.179), depth), colors[wear.randi_range(0, 1)])
		if length > 0.13:
			s.box(root, lip + Vector3(0, -length * 0.22, 0.03), Vector3(0.09, length * 0.65, 0.05), colors[0])


## Rain boards laid in steps, weighted with stones instead of a tiled roof.
func chained(wood: Array, stones: Array, is_open: bool) -> void:
	_threshold(stones, 2.41, is_open)
	for side: float in [-1.0, 1.0]:
		var x := side * (w * 0.5 + 0.163)
		s.box(root, Vector3(x, 1.21, -0.07), Vector3(0.36, 2.42, 0.58), wood[2])
		s.box(root, Vector3(x, 1.26, 0.196), Vector3(0.267, 2.19, 0.081), wood[0])
		s.box(root, Vector3(x, 0.17, -0.04), Vector3(0.53, 0.34, 0.72), stones[0])
		s.box(root, Vector3(x, 0.36, -0.04), Vector3(0.45, 0.09, 0.64), stones[1])
		for y: float in [0.51, 1.51, 2.11]:
			s.box(root, Vector3(x, y, -0.02), Vector3(0.391, 0.143, 0.56), IRON)
			s.box(root, Vector3(x, y, 0.271), Vector3.ONE * 0.073, STEEL)
		s.box(root, Vector3(x, 2.27, 0.042), Vector3(0.25, 0.185, 0.72), wood[1])
		s.box(root, Vector3(x, 2.42, 0.061), Vector3(0.411, 0.176, 0.926), wood[2])
	s.box(root, Vector3(0, 2.46, -0.07), Vector3(w + 1.28, 0.22, 0.67), wood[0])
	var span := w + 1.67
	var boards := ceili(span / 0.31)
	for i: int in boards:
		var x := ((i + 0.5) / boards - 0.5) * span
		var lip := wear.randf_range(0.46, 0.61)
		var timber := Shapes.tinted(wood[wear.randi_range(0, 1)], wear, 0.07)
		for row: int in 3:
			var at := Vector3(x, 2.604 + row * 0.102, lip - 0.235 - row * 0.38)
			s.box(root, at, Vector3(span / boards - 0.009, 0.116, 0.47), timber)
			var streak := at + Vector3(wear.randf_range(-0.092, 0.092), 0.058, 0.068)
			s.box(root, streak, Vector3(0.039, 0.022, wear.randf_range(0.073, 0.29)), wood[2 if row % 2 else 1])
			if row == 0:
				s.box(root, at + Vector3(0, 0.058, 0.09), Vector3.ONE * 0.052, IRON)
	var green := ["577336", "829747", "345232"]
	for side: float in [-1.0, 1.0]:
		var base := Vector3(side * (w * 0.5 + 0.17), 2.718, 0.125)
		s.box(root, base, Vector3(0.97, 0.146, 0.7), stones[2])
		s.box(root, base + Vector3(0.06, 0.123, -0.01), Vector3(0.79, 0.121, 0.62), stones[0])
		if side < 0:
			s.box(root, base + Vector3(0.18, 0.235, -0.052), Vector3(0.394, 0.107, 0.469), stones[1])
		else:
			_moss(base + Vector3(-0.087, 0.184, 0.289), green, 4, 0.12)
		_moss(base + Vector3(side * 0.24, 0.072, 0.35), green, 5, 0.28)
		_moss(Vector3(side * (w * 0.5 + 0.24), 0.39, 0.30), green, 4, 0.27)
	for i: int in 13:
		var ice := Vector3(w * wear.randf_range(-0.48, 0.48), 0.046, wear.randf_range(0.125, 0.25))
		s.box(root, ice, Vector3(0.108, 0.05, 0.095), "a8c1c7" if i % 3 else RIME)
	if is_open:
		for side: float in [-1.0, 1.0]:
			s.box(root, Vector3(side * w * 0.46, 1.17, -0.13), Vector3(0.158, 2.29, 0.35), wood[2])
		for link: int in 5:
			_link(Vector3(-w * 0.5 - 0.11, 1.47 - link * 0.274, 0.355), -PI / 2, 0.274, link % 2 == 1)
	else:
		_planks(wood)
		_chain()
	s.pool_plain_colours()
	s.flush()


func _planks(wood: Array) -> void:
	var count := maxi(4, roundi(w / 0.63) * 2)
	var width := w / count
	# A sliver of cold light reaches the sill through the gap between the leaves.
	s.box(root, Vector3(0, 0.73, 0.109), Vector3(0.036, 1.31, 0.048), RIME)
	s.box(root, Vector3(0, 1.645, 0.118), Vector3(0.021, 0.448, 0.027), RIME)
	s.box(root, Vector3(0, 0.079, 0.122), Vector3(w * 0.841, 0.061, 0.042), RIME)
	for i: int in count:
		var x := (i + 0.5) * width - w * 0.5
		var front := wear.randf_range(0.109, 0.141)
		s.box(root, Vector3(x, 1.253, front - 0.182), Vector3(width - 0.033, 2.26, 0.364), wood[i % 2])
		for j: int in 5:
			var grain := Vector3(x + (j - 2) * width * 0.16, wear.randf_range(0.55, 1.97), front)
			s.box(root, grain, Vector3(0.028, wear.randf_range(0.22, 0.78), 0.015), wood[2 if j % 3 else 1])
			var wet := wear.randf_range(0.14, 0.39)
			s.box(root, Vector3(grain.x, 0.119 + wet * 0.5, front), Vector3(width * 0.17, wet, 0.016), "39453b")
		for y: float in [0.53, 2.02]:
			s.box(root, Vector3(x, y, 0.174), Vector3.ONE * 0.076, STEEL)
	for side: float in [-1.0, 1.0]:
		for y: float in [0.53, 2.02]:
			s.box(root, Vector3(side * w * 0.264, y, 0.139), Vector3(w * 0.48, 0.145, 0.072), IRON)


## Blued iron with a bright worn crown on each loop. The plane of every
## second link turns a quarter to pass through the neighbouring loops.
func _link(at: Vector3, angle: float, pitch: float, edge_on: bool) -> void:
	var old := s.frame
	var roll := 0.72 if edge_on else 0.72 - PI / 2
	var half := pitch * 0.5
	s.frame = old * Transform3D(Basis(Vector3.BACK, angle) * Basis(Vector3.RIGHT, roll), at)
	for side: float in [-1.0, 1.0]:
		var rim := STEEL if side > 0 else "58616a"
		s.box(root, Vector3(0, side * 0.126, 0), Vector3(pitch - 0.046, 0.071, 0.076), rim)
		s.box(root, Vector3(side * (half + 0.035), 0, 0), Vector3(0.073, 0.134, 0.076), "818c90")
		for end: float in [-1.0, 1.0]:
			s.tilted_box(root, Vector3(end * half, side * 0.09, 0), Vector3(0.138, 0.074, 0.078), rim, Vector3(0, 0, -end * side * PI / 4))
	s.frame = old


func _chain() -> void:
	var span := w + 0.17
	var steps := maxi(4, roundi(span / 0.73) * 2)
	for i: int in steps + 1:
		var t := float(i) / steps - 0.5
		var at := Vector3(t * span, 1.156 + 1.414 * t * t, 0.351)
		var angle := atan(2.828 * t / span)
		_link(at, angle, span / steps / cos(angle), i % 2 == 1)
	# Patina over a flat brass padlock.
	for side: float in [-1.0, 1.0]:
		s.box(root, Vector3(side * 0.093, 0.985, 0.426), Vector3(0.056, 0.29, 0.058), IRON)
	s.box(root, Vector3(0, 1.114, 0.426), Vector3(0.193, 0.058, 0.058), STEEL)
	s.box(root, Vector3(0, 0.808, 0.407), Vector3(0.406, 0.211, 0.153), "875633")
	s.box(root, Vector3(0, 0.872, 0.409), Vector3(0.437, 0.074, 0.178), "d4a45d" + Shapes.GLAZED_CLAY)
	s.box(root, Vector3(-0.115, 0.764, 0.489), Vector3(0.119, 0.113, 0.021), "4b7662")
	s.box(root, Vector3(0.039, 0.802, 0.505), Vector3(0.071, 0.113, 0.026), "302323")


## A lintel in three beds. Keep the cracked cap and all its growth in
## place as the slab withdraws into the rock.
func carved(rock: Array, moss: Array, inlay: String, is_open: bool) -> void:
	_threshold(rock, 3.03, is_open)
	for side: float in [-1.0, 1.0]:
		var x := side * (w * 0.5 + 0.36)
		s.box(root, Vector3(x, 1.54, -0.22), Vector3(0.75, 3.08, 0.82), rock[2])
		for course: int in 5:
			var ledge := wear.randf_range(0.262, 0.349)
			var y := 0.319 + course * 0.603
			s.box(root, Vector3(x, y, ledge - 0.321), Vector3(0.684, 0.574, 0.642), rock[0])
			s.box(root, Vector3(x, y + 0.266, ledge), Vector3(0.634, 0.036, 0.033), rock[1])
			if course % 2 == int(side < 0):
				_moss(Vector3(x + side * 0.18, y + 0.273, ledge), moss, 4, 0.57)
		# A recessed vertical channel with scraps of the metal lining left.
		var channel := Vector3(x - side * 0.193, 1.57, 0.354)
		s.box(root, channel, Vector3(0.148, 2.35, 0.073), rock[2])
		for j: int in 6:
			s.box(root, channel + Vector3(0, j * 0.366 - 0.91, 0.04), Vector3(0.052, wear.randf_range(0.06, 0.34), 0.022), inlay)
		for y: float in [0.147, 2.883]:
			s.box(root, Vector3(x, y, -0.052), Vector3(0.997, 0.302, 1.053), rock[0])
			s.box(root, Vector3(x, y + 0.109, 0.035), Vector3(1.052, 0.07, 0.92), rock[1])
		_moss(Vector3(x, 0.286, 0.495), moss, 8, 0.31)
	s.box(root, Vector3(0, 3.076, -0.064), Vector3(w + 1.92, 0.159, 0.865), rock[2])
	s.box(root, Vector3(0, 3.304, -0.082), Vector3(w + 2.26, 0.327, 1.072), rock[0])
	s.box(root, Vector3(0, 3.428, 0.436), Vector3(w + 2.08, 0.069, 0.092), rock[1])
	# Split off the underside of the cornice, exposing darker mineral beds.
	for i: int in 17:
		var flake := Vector3(wear.randf_range(-0.5, 0.5) * (w + 1.83), 3.19, 0.456)
		s.box(root, flake, Vector3(wear.randf_range(0.075, 0.229), wear.randf_range(0.064, 0.153), 0.017), rock[2])
	var start := -w * 0.5 - 1.08
	for end: float in [-w * 0.41, w * 0.14, w * 0.51, w * 0.5 + 1.08]:
		var x := (start + end) * 0.5
		var height := wear.randf_range(0.157, 0.283)
		_cap(x, end - start, height, rock, moss)
		start = end
	if is_open:
		s.box(root, Vector3(w * 0.455, 1.489, -0.108), Vector3(w * 0.09, 2.972, 0.456), rock[0])
	else:
		_slab(rock, moss, inlay)
	s.pool_plain_colours()
	s.flush()


## Chip the exposed corners back in two steps. A hairline crosses the
## upper bed through the lichen, with fallen leaves caught beside it.
func _cap(x: float, width: float, height: float, rock: Array, moss: Array) -> void:
	var high := 3.464 + height
	var lip := wear.randf_range(0.378, 0.54)
	s.box(root, Vector3(x, high - height * 0.5, lip - 0.66), Vector3(width - 0.025, height, 1.18), rock[0])
	s.box(root, Vector3(x, high - height * 0.56, lip - 0.032), Vector3(width - 0.126, height * 0.88, 0.12), rock[0])
	s.box(root, Vector3(x, high, lip - 0.685), Vector3(width - 0.118, 0.056, 1.13), rock[1])
	var crack := Vector3(x - width * 0.21, high + 0.033, lip - 0.114)
	for i: int in wear.randi_range(3, 8):
		s.box(root, crack, Vector3(0.061, 0.016, 0.141), rock[2])
		if wear.randf() < 0.4:
			s.box(root, crack + Vector3(-0.079, 0, -0.022), Vector3(0.131, 0.017, 0.041), rock[0])
		crack += Vector3(wear.randf_range(-0.023, 0.054), 0, -0.116)
	# Heavy at the shaded ends, sparse on the exposed centre stones.
	var shoulder := absf(x) > w * 0.5
	if shoulder or x < 0:
		_moss(Vector3(x + width * 0.104, high, lip + 0.012), moss, 8 if shoulder else 3, 0.97 if x < -w * 0.5 else 0.53)
	for i: int in (15 if shoulder else 5):
		var patch := Vector3(x + wear.randf_range(-0.33, 0.32) * width, high + 0.041, lip - wear.randf_range(0.27, 1.06))
		var broad := shoulder and i % 2 == 1
		var tint: String = moss[-1] if broad else (moss[0] if i % 3 else "b69141")
		var size := Vector3(0.304, 0.048, 0.341) if broad else Vector3(0.104, 0.093, 0.076)
		s.box(root, patch, size, tint)


func _slab(rock: Array, moss: Array, inlay: String) -> void:
	s.box(root, Vector3(0, 1.515, -0.12), Vector3(w * 0.979, 2.956, 0.431), rock[2])
	s.box(root, Vector3(0, 1.515, 0.097), Vector3(w * 0.92, 2.832, 0.077), rock[0])
	for side: float in [-1.0, 1.0]:
		var x := side * w * 0.428
		s.box(root, Vector3(x, 1.51, 0.145), Vector3(0.089, 2.583, 0.071), rock[1])
		for y: float in [0.279, 2.74]:
			s.box(root, Vector3(x * 0.77, y, 0.144), Vector3(w * 0.217, 0.087, 0.071), rock[1])
			s.box(root, Vector3(x * 0.71, y, 0.191), Vector3(w * 0.132, 0.049, 0.032), inlay)
	# The eight-sided cut echoes the old array. Only a few lengths of
	# copper survive, leaving most of the channel in shadow.
	var centre := Vector3(0, 1.54, 0.141)
	var radius := minf(0.73, w * 0.356)
	for i: int in 8:
		var angle := i * PI / 4.0
		var spoke := Vector3.UP.rotated(Vector3.BACK, angle) * radius
		var turn := Vector3(0, 0, angle)
		for scale: float in [1.0, 0.56]:
			var at := centre + spoke * scale
			s.tilted_box(root, at, Vector3(radius * scale * 0.85, 0.097, 0.035), "243937", turn)
			if i % 3 != 1:
				s.tilted_box(root, at + Vector3.BACK * 0.022, Vector3(radius * scale * 0.60, 0.046, 0.024), inlay, turn)
		s.tilted_box(root, centre + spoke * 0.78, Vector3(0.065, radius * 0.34, 0.061), rock[1], turn)
	s.box(root, centre, Vector3(0.428, 0.428, 0.082), rock[2])
	s.box(root, centre + Vector3.BACK * 0.049, Vector3(0.281, 0.281, 0.055), inlay + Shapes.GLAZED_CLAY)
	s.box(root, centre + Vector3.BACK * 0.082, Vector3(0.15, 0.15, 0.024), rock[2])
	# A fault runs across the lower cut, breaking into two at the foot.
	for j: int in 9:
		var at := Vector3(-w * 0.394 + 0.076 * j, 1.518 - j * 0.152, 0.188)
		s.box(root, at, Vector3(0.048, 0.16, 0.021), "243937")
		s.box(root, at + Vector3(0.041, -0.074, 0), Vector3(0.10, 0.037, 0.018), "243937")
		if j >= 6:
			s.box(root, at + Vector3((6 - j) * 0.135, -0.011, 0), Vector3(0.076, 0.158, 0.021), "243937")
	_moss(Vector3(w * 0.23, 2.874, 0.17), moss, 8, 1.08)
	_moss(Vector3(-w * 0.31, 2.703, 0.164), moss, 4, 0.48)
	_moss(Vector3(-w * 0.2, 0.456, 0.168), moss, 7, 0.47)
