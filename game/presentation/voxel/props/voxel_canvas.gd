extends RefCounted

## Canvas pulled over poles. The wall's own bounds supply the span. Short
## courses follow the laced ribs, right down to the darker weighted hem.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")


static func fly(s: Shapes, root: Node3D, span: Vector2, look: Dictionary) -> void:
	var form := String(look["canopy"])
	var dyes: Array = look["fly"]
	var edge := String(look["band"])
	var braid := String(look["cord"])
	var height := float(look["rise"])
	var random := Shapes.spot_rng(root.get_parent_node_3d().position, 129)
	var cols := maxi(13, roundi(span.x * 3))
	var rows := maxi(11, roundi(span.y * 3))
	var dx := span.x / cols
	var dz := span.y / rows
	var step := 0.145
	var worn := form in ["lean", "ridge"]
	var patch := Vector2i(random.randi_range(6, cols - 7), random.randi_range(5, rows - 6))
	for x: int in cols:
		var u := 2.0 * (x + 0.5) / cols - 1.0
		var seam := posmod(x - cols / 2, 8)
		var panel := (x / 8) % dyes.size()
		for z: int in rows:
			var v := 2.0 * (z + 0.5) / rows - 1.0
			var a := absf(u)
			var b := absf(v)
			var t := 0.0
			match form:
				"lean": # a low off-centre ridge above the sleeping mats
					t = minf((1.0 - a) * 2.7, minf((v + 1.0) / 0.67, (1.0 - v) / 1.33))
				"ridge":
					t = minf((1.0 - a) * 2.0, 1.0 - b)
				"peak":
					t = 1.0 - maxf(maxf(a, b), (a + b) * 0.53)
				"hip":
					t = minf(1.0 - a, (1.0 - b) * 1.7)
				"lantern": # a second, squat cap above the eaves
					t = minf((1.0 - a) * 1.38, 1.0 - b)
					t = t * 0.8 + (0.18 if t > 0.67 else 0.0)
				"twin":
					t = minf(1.0 - b, minf((1.0 - a) * 1.79, 1.0 - absf(a - 0.43) * 0.67))
			var lip := mini(mini(x, cols - 1 - x), mini(z, rows - 1 - z))
			var pull := absf(seam - 4) / 4.0
			var top := step * roundi((height * pow(maxf(t, 0.0), 1.19) + 0.109 * pull) / step)
			var tint: String = dyes[panel]
			if lip <= 1 or (form == "lantern" and absf(t - 0.52) < 0.025):
				tint = edge
			elif lip == 2 or (not worn and lip == 4 and (x + z) % 3 == 0):
				tint = braid
			elif worn and absi(x - patch.x) <= 2 and absi(z - patch.y) <= 1:
				tint = String(look["colors"][0])
			elif seam == 0:
				tint = String(look["colors"][1])
			elif random.randf() < 0.08:
				tint = String(dyes[(panel + 1) % dyes.size()])
			var at := Vector3((x + 0.5) * dx - span.x * 0.5, top, (z + 0.5) * dz - span.y * 0.5)
			var depth := 0.91 if form == "lantern" and t > 0.67 else 0.61
			s.box(root, at + Vector3.DOWN * (depth * 0.5 - 0.015), Vector3(dx, depth, dz), tint)
			if seam == 0:
				s.box(root, at + Vector3.UP * 0.044, Vector3(0.06, 0.072, dz), braid if z % 6 else edge)
			if lip == 0:
				var fall := 0.69 + (0.12 if (x + z) % 3 == 0 else 0.0)
				s.box(root, Vector3(at.x, -fall * 0.5, at.z), Vector3(dx, fall, dz), edge)
				s.box(root, Vector3(at.x, -fall, at.z), Vector3(dx, 0.077, dz), braid)
	if form in ["twin", "lantern", "peak"]:
		for offset: float in [-0.43, 0.43] if form == "twin" else [0.0]:
			var at := Vector3(span.x * offset * 0.5, height, 0)
			for n: int in 5:
				var side: float = [1.02, 0.85, 0.46, 0.29, 0.12][n]
				s.box(root, at + Vector3.UP * (n * 0.18 - 0.08), Vector3(side, 0.19, side), braid if n % 2 == 0 else edge)


## Two visible sides of the same fabric. Keep the low front wall a narrow
## bound roll when the camera looks through it.
static func curtain(s: Shapes, root: Node3D, at: Vector3, h: float, look: Dictionary, along_x: bool) -> void:
	var line := Vector3.RIGHT if along_x else Vector3.BACK
	var face := Vector3.BACK if along_x else Vector3.RIGHT
	var index := floori(2.0 * line.dot(at))
	var seed := Shapes.place_seed(index, floori(face.dot(at)), 172)
	var fold := posmod(index, 7)
	var cloth: Array = look["colors"]
	var hem := String(look["band"])
	var trim := String(look["cord"])
	var oak := "533228"
	var rib := fold == 0
	var sag := 0.035 * mini(fold, 7 - fold)
	var depth := 0.34 - sag
	s.box(root, at + Vector3.UP * (h * 0.5), line * 0.5 + Vector3.UP * h + face * depth, cloth[seed % cloth.size()])
	s.box(root, at + Vector3.UP * 0.14, line * 0.5 + Vector3.UP * 0.28 + face * 0.42, hem)
	if h < 1.0:
		s.box(root, at + Vector3.UP * h, line * 0.5 + Vector3.UP * 0.09 + face * 0.39, oak if rib else trim)
		return
	if rib:
		s.box(root, at + Vector3.UP * h * 0.52, line * 0.145 + Vector3.UP * (h * 1.04) + face * 0.49, oak)
		if posmod(index, 21) == 0:
			buckler(s, root, at + Vector3.UP * 1.39, line, face, hem)
		for y: float in [0.38, h - 0.68]:
			for dy: float in [-0.053, 0.053]:
				s.box(root, at + Vector3.UP * (y + dy), line * 0.176 + Vector3.UP * 0.064 + face * 0.52, trim)
	else:
		s.box(root, at + Vector3.UP * h * 0.49 + line * 0.18, line * 0.044 + Vector3.UP * (h * 0.96) + face * (depth + 0.03), cloth[2])
		if seed % 8 == 0:
			var mid := at + Vector3.UP * (0.67 + 0.22 * (seed % 6))
			s.box(root, mid, line * 0.35 + Vector3.UP * 0.44 + face * 0.38, cloth[0])
			for dy: float in [-0.13, 0.0, 0.13]:
				s.box(root, mid + Vector3.UP * dy + line * 0.136, line * 0.044 + Vector3.UP * 0.055 + face * 0.398, trim)
	# Scalloped band with a step of roof visible from inside.
	var drop := h - 0.39 - sag
	s.box(root, at + Vector3.UP * drop, line * 0.5 + Vector3.UP * 0.28 + face * 0.42, hem)
	s.box(root, at + Vector3.UP * (drop - 0.14), line * 0.5 + Vector3.UP * 0.061 + face * 0.44, trim)
	if fold in [3, 4]:
		s.box(root, at + Vector3.UP * (drop - 0.26), line * 0.21 + Vector3.UP * 0.22 + face * 0.39, hem)
		s.box(root, at + Vector3.UP * (drop - 0.22), line * 0.10 + Vector3.UP * 0.10 + face * 0.42, trim)
	s.box(root, at + Vector3.UP * (h - sag), line * 0.5 + Vector3.UP * 0.17 + face * 0.76, hem)
	s.box(root, at + Vector3.UP * (h + 0.13 - sag), line * 0.5 + Vector3.UP * 0.15 + face * 0.52, look["fly"][seed % 3])


## Straw and chipped stone gather in the lee of the sill, never across
## the walk. The seeds are local so they cannot change a room's contents.
static func verge(s: Shapes, root: Node3D, p: Vector3, line: Vector3, face: Vector3) -> void:
	var place := Shapes.place_seed(floori(p.x * 2), floori(p.z * 2), 73)
	if place % 5 > 2:
		return
	var random := Shapes.spot_rng(p, 31)
	var side := face if place % 2 else -face
	for n: int in 4:
		var here := p + side * random.randf_range(0.28, 0.72) + line * random.randf_range(-0.31, 0.31)
		var radius := random.randf_range(0.075, 0.22)
		s.box(root, here + Vector3.UP * 0.029, Vector3(radius, radius * 0.82, radius * 1.19), ["886044","804834","654031","d39b60"][n])
	if place % 3 == 0:
		return
	var foot := p + side * 0.38
	for n: int in 12:
		var height := random.randf_range(0.16, 0.84)
		var tuft := foot + line * random.randf_range(-0.25, 0.25) + side * random.randf_range(0, 0.18)
		var tilt := Vector3(random.randf_range(-0.5, 0.5), 0, random.randf_range(-0.74, 0.24))
		var blade := Basis.from_euler(tilt).y * height
		var shade: String = ["746126","977435","c69546","ac8342","95823d","b38842"][n % 6]
		s.tilted_box(root, tuft + blade * 0.5, Vector3(0.044, height, 0.05), shade, tilt)
		if height > 0.61 and n % 2 == 1:
			s.tilted_box(root, tuft + blade, Vector3(0.064, 0.174, 0.062), "dfbd71", tilt)


## Hide bucklers slung from cloth wall uprights. An octagonal rim,
## iron boss, two pigment bands and a few remaining studs.
static func buckler(s: Shapes, root: Node3D, p: Vector3, line: Vector3, face: Vector3, paint: String) -> void:
	for i: int in range(-5, 6):
		var a := absi(i)
		var mid := p + Vector3.UP * (0.086 * i)
		var width := 0.086 * (11 - 2 * maxi(a - 2, 0))
		s.box(root, mid, line * width + Vector3.UP * 0.086 + face * 0.58, "34272a")
		if a < 5:
			s.box(root, mid, line * (width - 0.16) + Vector3.UP * 0.086 + face * 0.62, paint if a in [2,3] else "9b5734")
	for k: int in [-1,1]:
		for j: int in [-1,1]:
			s.box(root, p + line * (k * 0.26) + Vector3.UP * (j * 0.26), line * 0.055 + Vector3.UP * 0.055 + face * 0.65, "dfb56e")
	s.box(root, p, line * 0.31 + Vector3.UP * 0.31 + face * 0.69, "5b4a41")
	s.box(root, p, line * 0.18 + Vector3.UP * 0.18 + face * 0.76, "b59975")
