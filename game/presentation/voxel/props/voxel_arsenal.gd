extends RefCounted

## Long weapons rest in the end bays, leaving the wall above the shields
## clear. The bow stave changes section at the grip and the recurved tips.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")


static func rack(s: Shapes, root: Node3D, w: float, d: float, wood: String, stock: String) -> void:
	var edge := Color(wood).lightened(0.19).to_html(false)
	var care := stock == "honing"
	var height := 0.92 if care else 0.28
	for x: float in [-w * 0.455, -w * 0.16, w * 0.16, w * 0.455]:
		s.box(root, Vector3(x, height * 0.5, 0), Vector3(0.15, height, d * 0.89), wood)
		s.box(root, Vector3(x, 0.061, 0), Vector3(0.26, 0.122, d), "474040")
	s.box(root, Vector3(0, height - 0.098, 0), Vector3(w * 0.96, 0.15, d * 0.85), wood)
	s.box(root, Vector3(0, height, 0), Vector3(w, 0.112, d), edge)
	if care:
		_honing(s, root, w, d)
		return
	var bows := stock == "bows"
	var rail := 1.55 if bows else 1.41
	for side: int in [-1, 1]:
		for offset: float in [0.253, 0.484]:
			var x := w * offset * side
			s.box(root, Vector3(x, rail * 0.54, -d * 0.35), Vector3(0.12, rail, 0.128), wood)
			s.box(root, Vector3(x, rail + 0.1, -d * 0.35), Vector3(0.154, 0.112, 0.155), "b68445")
		s.box(root, Vector3(w * 0.37 * side, rail, -d * 0.34), Vector3(w * 0.25, 0.14, 0.14), edge)
		if bows:
			_quiver(s, root, w * side * 0.37, side)
		else:
			for j: int in 4:
				_pike(s, root, w * (0.291 + 0.052 * j) * side, j, side)
	if bows:
		s.box(root, Vector3(0, 1.87, -d * 0.35), Vector3(w * 0.53, 0.134, 0.11), wood)
		for side: int in [-1, 1]:
			s.box(root, Vector3(w * 0.251 * side, 1.725, -d * 0.35), Vector3(0.12, 0.34, 0.12), wood)
			_bow(s, root, w * side * 0.14, side)
	else:
		for i: int in 3:
			_shield(s, root, w * (i - 1) * 0.142, i)


static func _pike(s: Shapes, root: Node3D, x: float, index: int, side: int) -> void:
	var h := 2.26 + (index % 3) * 0.174
	var at := Vector3(x, h, 0.021)
	s.box(root, Vector3(x, (h + 0.332) * 0.5, 0.021), Vector3(0.076, h - 0.332, 0.076), "8e5536")
	s.box(root, Vector3(x, 1.4, 0.047), Vector3(0.133, 0.16, 0.112), "48392e")
	s.box(root, at, Vector3(0.145, 0.15, 0.121), "bc8845")
	s.box(root, at + Vector3.UP * 0.249, Vector3(0.149, 0.359, 0.069), "89969a")
	s.box(root, at + Vector3.UP * 0.413, Vector3(0.059, 0.267, 0.079), "d7e0df")
	if index == 2:
		s.box(root, at + Vector3(side * 0.114, 0.196, 0), Vector3(0.169, 0.187, 0.063), "88949f")
		s.box(root, at + Vector3(side * 0.197, 0.249, 0), Vector3(0.074, 0.319, 0.072), "c9dadc")
	else:
		for j: int in 3:
			var drop := 0.204 + 0.077 * ((index + j) % 3)
			var tuft := at + Vector3(side * (j * 0.066 - 0.028), -0.05 - drop * 0.5, 0.09)
			s.box(root, tuft, Vector3(0.067, drop, 0.075), ["b02e1e", "d84c1c", "852428"][j])


static func _shield(s: Shapes, root: Node3D, x: float, index: int) -> void:
	var coat := "27383a" if index == 1 else "7e2b22"
	for row: int in 7:
		var width := 1.19 - 0.17 * maxi(0, absi(row - 3) - 1)
		var p := Vector3(x, 0.418 + 0.173 * row, 0)
		s.box(root, p, Vector3(width, 0.172, 0.203), "45362a")
		s.box(root, p + Vector3.BACK * 0.104, Vector3(width - 0.06, 0.173, 0.067), "bd8f4b")
		if row in [0, 6]:
			continue
		s.box(root, p + Vector3.BACK * 0.15, Vector3(width - 0.21, 0.172, 0.067), coat)
		for side: int in [-1, 1]:
			s.box(root, p + Vector3((width * 0.5 - 0.069) * side, 0, 0.147), Vector3(0.048, 0.056, 0.056), "f0ca78")
	s.box(root, Vector3(x, 0.935, 0.203), Vector3(0.566, 0.252, 0.073), "bd8f4b")
	s.box(root, Vector3(x, 0.935, 0.204), Vector3(0.252, 0.566, 0.075), "bd8f4b")
	s.box(root, Vector3(x, 0.935, 0.23), Vector3(0.315, 0.315, 0.111), "585c59")


static func _quiver(s: Shapes, root: Node3D, x: float, side: int) -> void:
	for i: int in 2:
		var centre := x + 0.528 * (i - 0.5)
		s.box(root, Vector3(centre, 0.78, 0.018), Vector3(0.408, 0.912, 0.379), "643629")
		for y: float in [0.44, 1.174]:
			s.box(root, Vector3(centre, y, 0.018), Vector3(0.441, 0.099, 0.401), "b87d37")
		for j: int in 6:
			var h := 0.46 + 0.089 * ((i + j * 2 + side + 5) % 4)
			var p := Vector3(centre + 0.113 * (j % 3 - 1), 1.22, 0.016 + 0.095 * (j % 2))
			s.box(root, p + Vector3.UP * h * 0.5, Vector3(0.044, h, 0.045), "d3a357")
			s.box(root, p + Vector3.UP * (h - 0.08), Vector3(0.072, 0.167, 0.088), "ddcfb3" if i == 0 else "a6422c")


static func _bow(s: Shapes, root: Node3D, x: float, side: int) -> void:
	var grip := Vector3(x - side * 0.23, 1.46, 0.032)
	s.box(root, grip, Vector3(0.116, 0.44, 0.086), "53221b")
	s.box(root, grip + Vector3(0.35 * side, 0, 0), Vector3(0.022, 2.21, 0.026), "ccc4a4")
	for end: int in [-1, 1]:
		for i: int in 8:
			var offset: float = [0.0, 0.069, 0.162, 0.256, 0.348, 0.433, 0.439, 0.35][i]
			var p := grip + Vector3(offset * side, (0.26 + 0.121 * i) * end, 0)
			s.box(root, p, Vector3(0.132, 0.132, 0.09), "cc8a38" if i in [0, 6] else "924123")


## A blade on an oil cloth beside the whetstone, spare scabbards below.
static func _honing(s: Shapes, root: Node3D, w: float, d: float) -> void:
	for y: float in [0.31, 0.52]:
		s.box(root, Vector3(0, y, 0), Vector3(w * 0.91, 0.074, d * 0.81), "8c542f")
		for side: int in [-1, 1]:
			s.box(root, Vector3(w * 0.31 * side, y + 0.093, 0.04), Vector3(w * 0.26, 0.105, 0.139), "372928")
			s.box(root, Vector3(w * 0.412 * side, y + 0.093, 0.04), Vector3(0.09, 0.112, 0.152), "cf9f61")
	s.box(root, Vector3(0, 0.999, 0), Vector3(w * 0.514, 0.051, d), "355154")
	s.box(root, Vector3(-0.49, 0.818, d * 0.5), Vector3(0.9, 0.403, 0.037), "39565a")
	s.box(root, Vector3(-0.49, 0.703, d * 0.5 + 0.022), Vector3(0.91, 0.063, 0.017), "e1b477")
	s.box(root, Vector3(0.27, 1.06, 0), Vector3(1.89, 0.065, 0.177), "879dab")
	s.box(root, Vector3(0.16, 1.061, 0.103), Vector3(1.62, 0.059, 0.046), "d8e4df")
	s.box(root, Vector3(1.22, 1.065, -0.028), Vector3(0.225, 0.06, 0.105), "c1d8de")
	s.box(root, Vector3(-0.74, 1.105, 0), Vector3(0.132, 0.173, 0.378), "c49859")
	s.box(root, Vector3(-1.12, 1.085, 0), Vector3(0.632, 0.12, 0.114), "63261d")
	for i: int in 5:
		s.box(root, Vector3(-0.892 - i * 0.128, 1.085, 0), Vector3(0.038, 0.126, 0.13), "b75827")
	s.box(root, Vector3(w * 0.35, 1.032, 0), Vector3(w * 0.186, 0.11, d * 0.89), "45291f")
	s.box(root, Vector3(w * 0.35, 1.164, 0), Vector3(w * 0.15, 0.16, d * 0.71), "77716c")
	s.box(root, Vector3(w * 0.35, 1.242, 0), Vector3(w * 0.09, 0.012, d * 0.37), "525c5e")
	for i: int in 2:
		var p := Vector3(w * (-0.41 + i * 0.083), 0.976, 0)
		s.box(root, p + Vector3.UP * 0.183, Vector3(0.349, 0.384, 0.349), "97542f" if i == 0 else "3a5557")
		s.box(root, p + Vector3.UP * 0.389, Vector3(0.229, 0.115, 0.229), "b78554")
		s.box(root, p + Vector3.UP * 0.476, Vector3(0.14, 0.12, 0.14), "4a2920")


## The fit of the panels suggests a concealed compartment without displaying
## any removable object. Blue light seeps out along the stepped bronze joints.
static func niche(s: Shapes, root: Node3D, w: float, d: float, stone: String, bronze: String) -> void:
	var lip := Color(stone).lightened(0.23).to_html(false)
	var dark := Color(stone).darkened(0.39).to_html(false)
	s.box(root, Vector3(0, 1.22, -d * 0.44), Vector3(w * 0.95, 2.44, d * 0.128), dark)
	for side: int in [-1, 1]:
		var x := side * w * 0.428
		s.box(root, Vector3(x, 1.24, 0), Vector3(w * 0.126, 2.48, d * 0.94), stone)
		for y: float in [0.35, 1.062, 2.227]:
			s.box(root, Vector3(x, y, 0), Vector3(w * 0.136, 0.078, d), bronze)
	for y: float in [0.13, 1.072, 2.384]:
		s.box(root, Vector3(0, y, 0), Vector3(w, 0.211, d), stone)
		s.box(root, Vector3(0, y + 0.091, 0), Vector3(w * 0.974, 0.049, d * 1.017), lip)
	s.box(root, Vector3(0, 2.548, -0.05), Vector3(w * 0.85, 0.155, d * 0.835), dark)
	s.box(root, Vector3(0, 2.662, -0.05), Vector3(w * 0.69, 0.073, d * 0.663), lip)
	for row: int in 2:
		var y := 0.285 + row * 0.943
		for i: int in (6 if row == 0 else 2):
			var h := 0.581 + ((i * 3 + row) % 4) * 0.041
			var x := w * (i * 0.113 - 0.285)
			var p := Vector3(x, y + h * 0.5, -0.02)
			s.box(root, p, Vector3(w * 0.102, h, d * 0.612), ["304454", "4a6b72", "696960", "615b44"][i % 4])
			s.box(root, p + Vector3(0, h * 0.2, d * 0.31), Vector3(0.082, 0.213, 0.017), "ccc6a1")
	var slab := Vector3(w * 0.111, 1.712, 0.023)
	s.box(root, slab, Vector3(w * 0.44, 1.016, d * 0.61), bronze)
	s.box(root, slab + Vector3.BACK * d * 0.304, Vector3(w * 0.391, 0.903, 0.039), "509dc7:glow")
	s.box(root, slab + Vector3.BACK * d * 0.328, Vector3(w * 0.351, 0.821, 0.038), dark)
	for i: int in 5:
		var p := slab + Vector3(0, (i - 2) * 0.087, d * 0.36)
		s.box(root, p, Vector3(0.495 - 0.168 * absi(i - 2), 0.088, 0.043), bronze)
	s.box(root, slab + Vector3.BACK * d * 0.388, Vector3(0.14, 0.141, 0.056), "78dcdf:glow")
