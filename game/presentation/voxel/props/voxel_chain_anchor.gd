extends RefCounted

## Forged iron links at a descent. The hanging part establishes the bend
## over the lip. Its top run is fitted to the stake when the blocked
## furnishing is drawn, in the same way a winch finds its rope's eye.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const SCALE := "26232a"
const STEEL := "435161"
const WEAR := "c3c6b8"
const RUST := "a35030"

var s: Shapes
var root: Node3D


func _init(shapes: Shapes, holder: Node3D) -> void:
	s = shapes
	root = holder


## Long cheeks and stepped shoulders alternate between the two planes.
## Measure the pitch between the *inside* faces so adjacent crowns touch.
func _links(start: Vector3, end: Vector3, count: int, finish: Dictionary) -> void:
	var steel: String = finish.get("steel", STEEL)
	var bright: String = finish.get("wear", WEAR) + ":gloss"
	var rust: String = finish.get("rust", RUST)
	var saved := s.frame
	var stride := (end - start) / count
	var half := stride.length() * 0.5
	var axis := stride.normalized()
	var normal := Vector3.RIGHT.cross(axis).normalized()
	var basis := Basis(axis.cross(normal), axis, normal)
	for i: int in count:
		var yaw := (i % 2) * PI * 0.5 + sin(i * 0.74) * 0.11
		s.frame = saved * Transform3D(basis * Basis(Vector3.UP, yaw), start + stride * (i + 0.5))
		for side: int in [-1, 1]:
			var cheek := Vector3(side * 0.144, 0, 0)
			s.box(root, cheek, Vector3(0.083, half * 2.0, 0.09), steel if side > 0 else SCALE)
			var collar := Vector3(0, side * (half + 0.044), 0)
			s.box(root, collar, Vector3(0.217, 0.088, 0.086), "748089" if side < 0 else SCALE)
			for edge: int in [-1, 1]:
				s.box(root, collar + Vector3(edge * 0.126, -side * 0.031, 0),
					Vector3(0.074, 0.091, 0.094), steel)
		# A short flat from the hammer and a flash of bare iron near each end.
		var x := -0.144 if i % 3 == 2 else 0.144
		s.box(root, Vector3(x, -half * 0.19, 0), Vector3(0.094, half * 0.67, 0.099), rust if i % 5 == 3 else steel)
		s.box(root, Vector3(-x, -half * 0.68, 0), Vector3(0.087, 0.093, 0.096), bright)
	s.frame = saved


## A finer gauge than the cliff chain. Keep the same link proportions
## and fit a whole number of links between the two points of contact.
func haul(start: Vector3, end: Vector3) -> void:
	const GAUGE := 0.57
	var saved := s.frame
	var run := (end - start) / GAUGE
	s.frame = saved * Transform3D(Basis.from_scale(Vector3.ONE * GAUGE), start)
	_links(Vector3.ZERO, run, maxi(1, roundi(run.length() / 0.366)), {})
	s.frame = saved


func descend(head: Vector3, drop: float, links: int, anchor: Dictionary) -> void:
	root.name = "HangingChain"
	_links(head, Vector3(head.x, -drop, head.z), maxi(1, links), anchor)


## Rammed earth rises from a rounded toe to the straight cut above the cliff.
## The edge columns expose a red band beneath the wind-scoured cap.
func _bank(w: float, d: float, h: float, soil: Array) -> void:
	var rng := Shapes.spot_rng(root.position, 603)
	var dx := w / 13
	var dz := d / 10
	for i: int in range(-6, 7):
		for j: int in 10:
			var radius := Vector2(i / 6.75, (j - 8.6) / 9.0).length()
			if radius > 1.0:
				continue
			var top := h * maxf(2.0, roundf(10.0 - radius * radius * 8.0 + rng.randf_range(-0.86, 0.86))) * 0.1
			var at := Vector3(i * dx, 0, (j - 4.5) * dz)
			var cap := h * rng.randf_range(0.105, 0.18)
			var body := top - cap
			s.box(root, at + Vector3.UP * body * 0.5, Vector3(dx, body, dz),
				Shapes.tinted(soil[0] if j >= 8 else soil[1], rng, 0.086))
			s.box(root, at + Vector3.UP * (top - cap * 0.5), Vector3(dx, cap, dz),
				Shapes.tinted(soil[rng.randi_range(1, soil.size() - 1)], rng, 0.06))
			if (i < -3 or j < 3) and rng.randf() < 0.18:
				for k: int in 3:
					s.tilted_box(root, at + Vector3((k - 1) * 0.038, top + 0.066, 0),
						Vector3(0.039, 0.23 - k * 0.04, 0.05), "b49d47" if k else "876a33", Vector3(0.28, 0, -0.33 * k))


## The stake and the toe share one footprint. Twin runners protect the lip
## beneath the last links where they turn down over the face.
func mooring(w: float, d: float, h: float, soil: Array, anchor: Dictionary, bend: Vector3, air: VoxelAmbience) -> void:
	root.name = "ChainMooring"
	_bank(w, d, h, soil)
	var post := Vector3(0, h, -d * 0.1)
	s.box(root, post + Vector3.DOWN * 0.25, Vector3(0.519, 0.393, 0.432), "754634")
	s.box(root, post, Vector3(0.58, 0.16, 0.49), SCALE)
	s.box(root, post + Vector3.UP * 0.308, Vector3(0.259, 1.15, 0.258), STEEL)
	s.box(root, post + Vector3.UP * 0.848, Vector3(0.42, 0.134, 0.393), SCALE)
	s.box(root, post + Vector3.UP * 0.929, Vector3(0.307, 0.052, 0.327), "65676b")
	s.box(root, post + Vector3.UP * 0.954, Vector3(0.181, 0.022, 0.301), "8a8c86")
	var pin := post + Vector3(0, 0.367, 0.16)
	s.box(root, pin, Vector3(0.484, 0.14, 0.146), RUST)
	var reach := bend.z - 0.21
	for side: int in [-1, 1]:
		s.box(root, post + Vector3(side * 0.119, 0.858, 0.196), Vector3(0.063, 0.059, 0.048), "c2854d")
		s.box(root, post + Vector3(side * 0.122, 0.963, -side * 0.106), Vector3(0.073, 0.047, 0.064), "42393a")
		s.box(root, pin + Vector3(side * 0.213, 0, 0), Vector3(0.086, 0.222, 0.226), "91826a:gloss")
		var beam := Vector3(side * 0.274, bend.y - 0.09, reach * 0.5)
		s.box(root, beam, Vector3(0.111, 0.128, reach), "50332a")
		s.box(root, beam + Vector3.UP * 0.064, Vector3(0.12, 0.052, reach + 0.02), RUST)
		for rivet: float in [-0.38, 0.38]:
			s.box(root, beam + Vector3(0, 0.1, reach * rivet), Vector3(0.066, 0.048, 0.066), "b8aa91")
		var brace := Vector3(beam.x, -0.16, d * 0.45)
		var end := Vector3(beam.x, beam.y, reach)
		s.tilted_box(root, (brace + end) * 0.5, Vector3(0.133, brace.distance_to(end), 0.146),
			"563229", Vector3(atan2(end.z - brace.z, end.y - brace.y), 0, 0))
	s.box(root, bend + Vector3(0, -0.174, -0.263), Vector3(0.758, 0.201, 0.188), SCALE)
	_links(pin, bend, maxi(2, roundi(pin.distance_to(bend) / 0.35)), anchor)
	_tie(post + Vector3.UP * 0.641, anchor.get("rag", "bc3721"), air)
	if anchor.has("lamp"):
		_lamp(Vector3(w * 0.361, h * 0.74, d * 0.311), anchor["lamp"])


func _tie(knot: Vector3, rag: String, air: VoxelAmbience) -> void:
	for i: int in 4:
		s.box(root, knot + Vector3.UP * (i - 1.5) * 0.059, Vector3(0.30, 0.057, 0.312),
			"dbac6e" if i == 2 else "a66437")
	s.box(root, knot - Vector3.RIGHT * 0.172, Vector3(0.171, 0.201, 0.199), rag)
	for tail: int in 2:
		var cloth := Node3D.new()
		cloth.position = knot + Vector3(-0.19, -tail * 0.05, tail * 0.127)
		root.add_child(cloth)
		var length := 8 - tail * 3
		for j: int in length:
			var at := Vector3(-j * 0.116, -j * (0.028 + tail * 0.046), sin(1.04 * j) * 0.071)
			var height := 0.144 - tail * 0.04
			if j == length - 1:
				at.y += 0.046 * tail
				for edge: int in [-1, 1]:
					var span := 0.139 + 0.041 * edge
					s.box(cloth, at + Vector3(0.064 - span * 0.5, height * edge * 0.28, 0),
						Vector3(span, height * 0.34, 0.072), rag)
			else:
				s.box(cloth, at, Vector3(0.129, height, 0.08), rag if j % 3 else "dc5636")
			if j == 2:
				s.box(cloth, at, Vector3(0.036, height + 0.01, 0.09), "dc9041")
		if air != null:
			air.flutter(cloth, tail * 1.28)


## A squat wind lamp tucked into the shoulder, held by a bronze cage.
func _lamp(foot: Vector3, paper: String) -> void:
	s.box(root, foot + Vector3.DOWN * 0.209, Vector3(0.442, 0.418, 0.437), "7c4a33")
	var cage := Node3D.new()
	cage.position = foot
	cage.set_meta("light_fixture", true)
	root.add_child(cage)
	s.box(cage, Vector3.UP * 0.215, Vector3(0.311, 0.342, 0.311), paper + ":glow")
	for side: int in [-1, 1]:
		s.box(cage, Vector3.UP * (0.215 + side * 0.202), Vector3(0.431, 0.081, 0.45), "78402c")
		s.box(cage, Vector3(side * 0.092, 0.619, 0), Vector3(0.028, 0.178, 0.03), "85552d")
		for edge: int in [-1, 1]:
			s.box(cage, Vector3(side * 0.149, 0.221, edge * 0.149), Vector3(0.045, 0.373, 0.045), "954f2a")
	s.box(cage, Vector3.UP * 0.493, Vector3(0.314, 0.081, 0.30), "b5743d")
	s.box(cage, Vector3.UP * 0.563, Vector3(0.152, 0.069, 0.143), "614131")
	s.box(cage, Vector3.UP * 0.704, Vector3(0.218, 0.032, 0.036), "d19550:gloss")
	var wick := OmniLight3D.new()
	wick.position = Vector3.UP * 0.25
	wick.light_color = Color("ff8c3e")
	wick.light_energy = 0.47
	wick.omni_range = 4.7
	wick.set_meta("day_energy", 0.47)
	wick.set_meta("night_energy", 2.54)
	wick.set_meta("flicker", 0.12)
	cage.add_child(wick)
