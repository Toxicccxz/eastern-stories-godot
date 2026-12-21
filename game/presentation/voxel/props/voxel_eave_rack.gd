extends RefCounted

## The same split rail can dry printed cotton or bunches of flowers.
## Attach it to the wall, leaving the door and its posts clear.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")


static func drying(s: Shapes, root: Node3D, span: Vector2, h: float, stock: String, air: VoxelAmbience) -> void:
	var cloth := stock == "indigo"
	var rail := Vector3(span.x * (-0.36 if cloth else 0.36), h - 0.41, span.y * 0.5 + 0.38)
	for side: float in [-1.0, 1.0]:
		var cleat := rail + Vector3.RIGHT * (side * 0.93)
		s.box(root, cleat + Vector3(0, 0.17, -0.06), Vector3(0.084, 0.48, 0.085), "604023")
		s.box(root, cleat + Vector3(0, -0.056, -0.13), Vector3(0.113, 0.097, 0.46), "815d35")
		s.box(root, cleat, Vector3(0.071, 0.14, 0.137), "cba86c")
	s.box(root, rail, Vector3(2.23, 0.093, 0.091), "a38b47")
	if cloth:
		_print(s, root, rail, air)
	else:
		for i: int in 4:
			var at := rail + Vector3.RIGHT * ((i - 1.5) * 0.46)
			_bouquet(s, root, at, i)


## A batik diamond and the white selvage on both lengths. Only the
## shorter piece catches the breeze. Its top edge stays on the rail.
static func _print(s: Shapes, root: Node3D, rail: Vector3, air: VoxelAmbience) -> void:
	for i: int in 2:
		var cloth := Node3D.new()
		cloth.position = rail + Vector3.RIGHT * (0.43 if i else -0.36)
		root.add_child(cloth)
		if i and air != null:
			air.sway(cloth, rail.x, 0.049)
		else:
			s.merge(cloth, root)
		var wide := 0.62 if i else 0.799
		var deep := 0.83 if i else 1.18
		var dye := Color("b4533d" if i else "2f5378")
		for k: int in 7:
			var at := Vector3((k - 3) * wide / 7, -deep * 0.5 + 0.06, 0.044 + 0.014 * (k % 3))
			s.box(cloth, at, Vector3(wide / 7, deep, 0.086), dye.lightened(0.094 * (k % 3)).to_html(false))
			s.box(cloth, at + Vector3(0, deep * 0.5 - 0.04, -0.062), Vector3(wide / 7, 0.12, 0.161), dye.lightened(0.24).to_html(false))
			var drop := (k - 3) if i else absi(k - 3)
			s.box(cloth, at + Vector3(0, 0.12 - 0.047 * drop, 0.049), Vector3(wide / 7, 0.067, 0.024), "e8dfb9")
			if not i:
				s.box(cloth, at + Vector3(0, -0.18 + 0.047 * drop, 0.049), Vector3(wide / 7, 0.067, 0.024), "e8dfb9")
		s.box(cloth, Vector3(0, 0.16 - deep, 0.104), Vector3(wide, 0.05, 0.042), "f5eac6")


static func _bouquet(s: Shapes, root: Node3D, tie: Vector3, i: int) -> void:
	var depth := 0.51 + 0.098 * ((i * 2) % 3)
	var flower := Color(["af3546", "daa145", "eee1cb", "c8657d"][i])
	s.box(root, tie + Vector3.DOWN * (depth * 0.38), Vector3(0.084, depth + 0.119, 0.089), "77803c")
	s.box(root, tie + Vector3.DOWN * 0.11, Vector3(0.159, 0.104, 0.126), "c5985c")
	for j: int in range(-1, 2):
		var stem := tie + Vector3(0.082 * j, -depth, 0.05 * ((i + j) % 2))
		s.box(root, stem + Vector3.UP * 0.155, Vector3(0.134, 0.33, 0.107), "536236")
		var bloom := stem + Vector3(0.046 * j, -0.088 * (1 - absi(j)), 0)
		s.box(root, bloom, Vector3(0.154, 0.161, 0.16), flower.darkened(0.13).to_html(false))
		s.box(root, bloom + Vector3(0, -0.058, 0.05), Vector3(0.119, 0.128, 0.138), flower.lightened(0.14 * (j + 1)).to_html(false))


## A tendril crawls up the steps from a trellis. Follow the actual
## course heights so the stems meet even at the shoulder of a hip.
static func trellis(s: Shapes, root: Node3D, steps: PackedVector3Array, air: VoxelAmbience) -> void:
	var vine := steps[0] + Vector3(0, -0.057, -0.355)
	var rail := vine + Vector3(1.94, -0.452, -0.29)
	s.box(root, rail, Vector3(6.45, 0.098, 0.102), "a38141")
	for x: float in [-2.77, -1.91, 0.31, 2.99]:
		var at := rail + Vector3.RIGHT * x
		s.box(root, at + Vector3.BACK * 0.568, Vector3(0.134, 0.166, 1.37), "78623a")
		s.box(root, at, Vector3(0.061, 0.21, 0.188), "cfa96b")
	for i: int in 3:
		var clapper := Node3D.new()
		clapper.position = rail + Vector3.RIGHT * (2.34 + i * 0.182)
		root.add_child(clapper)
		var drop := 0.37 - i * 0.043
		s.box(clapper, Vector3.DOWN * 0.082, Vector3(0.042, 0.173, 0.045), "a95132")
		s.box(clapper, Vector3.DOWN * (0.154 + drop * 0.5), Vector3(0.131, drop, 0.127), "ceaa5a" if i != 1 else "8d9c44")
		s.box(clapper, Vector3.DOWN * (0.085 + drop), Vector3(0.138, 0.04, 0.134), "795327")
		if air != null:
			air.sway(clapper, i * 0.54, 0.125)
	var last := vine + Vector3.DOWN * 0.48
	for i: int in steps.size() + 1:
		var p := vine if i == 0 else steps[i - 1]
		var d := p - last
		s.box(root, last + Vector3.UP * d.y * 0.5, Vector3(0.066, absf(d.y) + 0.075, 0.077), "71812e")
		s.box(root, Vector3(last.x, p.y, last.z + d.z * 0.5), Vector3(0.077, 0.074, absf(d.z) + 0.073), "69843d")
		s.box(root, p - Vector3.RIGHT * d.x * 0.5, Vector3(absf(d.x) + 0.057, 0.071, 0.084), "748e39")
		for sign_x: int in [-1, 1]:
			if sign_x > 0 and i in [3, 7, 9]:
				continue
			var scale := 1.04 + 0.21 * ((i + sign_x + 1) % 3)
			var leaf := p + Vector3(sign_x * 0.202 * scale, 0.051 + (i % 4) * 0.026, sign_x * 0.11)
			var tint := Color(["376925", "85a644", "528533"][(i + sign_x + 1) % 3])
			s.box(root, leaf, Vector3(0.334, 0.089, 0.31) * scale, tint.to_html(false))
			s.box(root, leaf + Vector3.RIGHT * (sign_x * 0.169 * scale), Vector3(0.21, 0.088, 0.197) * scale, tint.darkened(0.14).to_html(false))
			s.box(root, leaf + Vector3.UP * 0.056 * scale, Vector3(0.264, 0.045, 0.077) * scale, tint.lightened(0.18).to_html(false))
		if i in [0, 2, 5, 9]:
			s.box(root, p + Vector3.UP * 0.142, Vector3(0.297, 0.128, 0.129), "eaa031")
			s.box(root, p + Vector3.UP * 0.18, Vector3(0.134, 0.113, 0.276), "ffdc68")
		last = p
