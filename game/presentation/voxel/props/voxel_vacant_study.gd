extends RefCounted

## Traces of a departed reader, in the local frame of each piece of furniture.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")


static func shelf(s: Shapes, root: Node3D, w: float, d: float, wood: String, dust: String) -> void:
	var edge := Color(wood).lightened(0.13).to_html(false)
	var back := Color(wood).darkened(0.3).to_html(false)
	s.box(root, Vector3(0, 1.39, -d * 0.43), Vector3(w, 2.78, 0.064), back)
	for side: int in [-1, 1]:
		s.box(root, Vector3(side * (w * 0.5 - 0.066), 1.42, 0), Vector3(0.128, 2.84, d), wood)
		for y: float in [0.22, 2.64]:
			s.box(root, Vector3(side * (w * 0.5 - 0.07), y, d * 0.502), Vector3(0.112, 0.18, 0.03), "946b41")
	for y: float in [0.25, 1.09, 1.91, 2.74]:
		s.box(root, Vector3(0, y, 0), Vector3(w, 0.098, d), wood)
		s.box(root, Vector3(0, y + 0.016, d * 0.5), Vector3(w - 0.2, 0.035, 0.027), edge)
	# Uneven lines of undisturbed dust. The widest gap was in the middle.
	for y: float in [1.14, 1.96]:
		s.box(root, Vector3(0, y, -d * 0.31), Vector3(w * 0.87, 0.011, d * 0.16), dust)
		s.box(root, Vector3(0, y, d * 0.42), Vector3(w * 0.87, 0.013, d * 0.13), dust)
		for side: int in [-1, 1]:
			for i: int in 5:
				var x := side * (0.111 + 0.072 * i) * w
				var length := d * (0.6 + 0.058 * sin(2.5 * i + side))
				s.box(root, Vector3(x, y, 0.08 * d), Vector3(0.03, 0.016, length), dust)
				s.box(root, Vector3(x, y + 0.27, -0.392 * d), Vector3(0.02, 0.54, 0.026), edge)
	# The scorched sheet has broken away on one side.
	for i: int in 9:
		var reach := 0.35 + 0.062 * sin(2.2 * i) + i * 0.022
		var p := Vector3(w * 0.16 + i * 0.058, 0.31, d * 0.47 - reach * 0.5)
		s.box(root, p, Vector3(0.059, 0.016, reach), "dec891")
		s.box(root, p - Vector3.BACK * reach * 0.5, Vector3(0.062, 0.025, 0.09), "754631")
		s.box(root, p - Vector3.BACK * (reach * 0.5 + 0.033), Vector3(0.062, 0.028, 0.046), "24181a")
		if i in [3, 5]:
			s.box(root, p + Vector3(0, 0.01, 0.06), Vector3(0.036, 0.012, 0.093), "453234")


static func case_open(s: Shapes, root: Node3D, w: float, d: float, lacquer: String) -> void:
	var bronze := "af8652"
	s.box(root, Vector3(0, 0.245, 0), Vector3(w * 0.99, 0.49, d * 0.67), lacquer)
	s.box(root, Vector3(0, 0.497, 0), Vector3(w * 0.9, 0.031, d * 0.58), bronze)
	s.box(root, Vector3(0, 0.519, 0), Vector3(w * 0.86, 0.03, d * 0.54), "15111e")
	# Black velvet crushed into a long, narrow trough.
	for side: int in [-1, 1]:
		s.box(root, Vector3(0, 0.556, side * d * 0.177), Vector3(w * 0.82, 0.055, d * 0.17), "3a2d42")
		s.box(root, Vector3(side * w * 0.38, 0.55, 0), Vector3(w * 0.071, 0.052, d * 0.213), "463046")
		s.box(root, Vector3(side * w * 0.376, 0.255, 0), Vector3(0.05, 0.412, d * 0.69), "926642")
		s.box(root, Vector3(side * w * 0.342, 0.491, -d * 0.327), Vector3(0.132, 0.087, 0.092), bronze)
	s.box(root, Vector3(0, 0.409, d * 0.35), Vector3(0.133, 0.162, 0.05), bronze)
	var lid := Node3D.new()
	root.add_child(lid)
	lid.position = Vector3(0, 0.5, -d * 0.325)
	lid.rotation.x = -0.15
	s.box(lid, Vector3(0, d * 0.315, 0), Vector3(w, d * 0.64, 0.105), lacquer)
	s.box(lid, Vector3(0, d * 0.315, 0.055), Vector3(w * 0.866, d * 0.53, 0.032), "674c33")
	s.box(lid, Vector3(0, d * 0.315, 0.071), Vector3(w * 0.814, d * 0.486, 0.024), "332537")
	s.box(lid, Vector3(0, d * 0.664, 0), Vector3(0.117, 0.086, 0.057), bronze)


static func desk(s: Shapes, root: Node3D, w: float, d: float, jade: String, air: VoxelAmbience) -> void:
	var surface := Vector3(0, 1.245, -0.15 * d)
	# A narrow drawer just below the lip of the writing surface.
	s.box(root, Vector3(0, 0.924, 0.083 * d), Vector3(w * 0.74, 0.228, 0.127), "2b1c1c")
	s.box(root, Vector3(0, 0.919, 0.083 * d + 0.068), Vector3(w * 0.27, 0.135, 0.03), "513732")
	s.box(root, Vector3(0, 0.923, 0.083 * d + 0.101), Vector3(0.089, 0.067, 0.043), "bc934d")
	s.box(root, surface + Vector3.UP * 0.015, Vector3(w * 0.384, 0.027, d * 0.5), "dccb9c")
	for col: int in 5:
		for i: int in 6 - col:
			var mark := Vector3(w * 0.127 - 0.122 * col, 0.037, -d * 0.167 + i * 0.089)
			s.box(root, surface + mark, Vector3(0.063, 0.015, 0.052), "332a29")
	s.box(root, surface + Vector3(0.362, 0.035, 0.262), Vector3(0.088, 0.014, 0.09), "a33628")
	var rack := surface + Vector3(w * 0.3, 0, 0)
	for i: int in 3:
		var brush := rack + Vector3(0.114 * i, 0.153, 0)
		s.box(root, brush, Vector3(0.044, 0.044, 0.535), "d4ab6a")
		s.box(root, brush + Vector3.BACK * 0.285, Vector3(0.059, 0.054, 0.113), "291c1b")
	for z: float in [-0.183, 0.154]:
		s.box(root, rack + Vector3(0.119, 0.065, z), Vector3(0.435, 0.13, 0.073), jade)
		for i: int in 4:
			s.box(root, rack + Vector3(i * 0.114 - 0.057, 0.137, z), Vector3(0.054, 0.07, 0.073), jade)
	var ink := surface + Vector3(-w * 0.281, 0.05, -0.13)
	s.box(root, ink, Vector3(0.407, 0.099, 0.371), "575051")
	s.box(root, ink + Vector3.UP * 0.05, Vector3(0.301, 0.022, 0.256), "100f15")
	var cup := surface + Vector3(-w * 0.41, 0.008, 0.231)
	s.box(root, cup + Vector3.UP * 0.092, Vector3(0.211, 0.19, 0.211), "c3d3bc")
	s.box(root, cup + Vector3.UP * 0.19, Vector3(0.162, 0.012, 0.162), "77432e")
	if air != null:
		air.smoke(root, cup + Vector3.UP * 0.21, "bcb4a6", 3, 0.068)
