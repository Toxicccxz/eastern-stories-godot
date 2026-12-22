extends RefCounted

## Low remains of a deserted camp, drawn in the prop's ordinary static batch.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")


## The area's centre stays free for the reader. The fallen scout is curled
## to one side of it, knees together, holding a torn report to his chest.
static func scout(s: Shapes, root: Node3D, data: Dictionary) -> void:
	var offset: Array = data.get("offset", [0, 0])
	var cloth := String(data.get("cloth", "774042"))
	var trim := String(data.get("trim", "bd9251"))
	var skin := String(data.get("skin", "b3aaa0"))
	var dark := s.color(cloth).darkened(0.34).to_html(false)
	var saved := s.frame
	var at := VoxelMapGeometry.point(Vector2(offset[0], offset[1]))
	var body := saved.translated_local(at)
	s.frame = body
	# Padded coat, overlapping lapels and a brass belt clasp.
	s.box(root, Vector3(0, 0.21, -0.045), Vector3(0.55, 0.39, 0.61), cloth)
	s.box(root, Vector3(0, 0.20, 0.25), Vector3(0.61, 0.38, 0.22), dark)
	s.box(root, Vector3(0, 0.20, 0.325), Vector3(0.62, 0.39, 0.036), trim)
	s.box(root, Vector3(0, 0.22, 0.147), Vector3(0.57, 0.41, 0.115), "32282d")
	s.box(root, Vector3(-0.028, 0.43, 0.147), Vector3(0.125, 0.035, 0.086), trim)
	for side: float in [-1.0, 1.0]:
		s.tilted_box(root, Vector3(side * 0.098, 0.406, -0.217), Vector3(0.10, 0.036, 0.33), "ddd1ae", Vector3(0, -side * 0.64, 0))
		# Bent knees, close wraps on the shins, soles turned to the side.
		var hip := side * 0.135
		var shift := 0.053 * side
		s.tilted_box(root, Vector3(hip + 0.081, 0.228, 0.39 + shift), Vector3(0.202, 0.22, 0.303), "3d3d49", Vector3(-0.39, 0.68, 0))
		s.tilted_box(root, Vector3(hip + 0.118, 0.166, 0.59 + shift), Vector3(0.193, 0.207, 0.34), "31333f", Vector3(0.49, -0.44, 0))
		s.tilted_box(root, Vector3(hip + 0.146, 0.194, 0.549 + shift), Vector3(0.201, 0.215, 0.049), "85857e", Vector3(0.49, -0.44, 0))
		s.box(root, Vector3(hip + 0.081, 0.133, 0.745 + shift), Vector3(0.233, 0.25, 0.164), "211f26")
		s.box(root, Vector3(hip + 0.081, 0.133, 0.823 + shift), Vector3(0.24, 0.26, 0.029), "524339")
		# Sleeves and the dull gold bindings on each shoulder.
		s.box(root, Vector3(side * 0.341, 0.18, -0.10), Vector3(0.206, 0.29, 0.39), cloth)
		s.box(root, Vector3(side * 0.35, 0.183, -0.24), Vector3(0.213, 0.302, 0.06), trim)
		var reach := 0.055 - side * 0.067
		s.tilted_box(root, Vector3(side * 0.296, 0.37, reach), Vector3(0.321, 0.151, 0.165), dark, Vector3(0, 0, -side * 0.66))
		s.tilted_box(root, Vector3(side * 0.193, 0.447, reach), Vector3(0.094, 0.156, 0.178), "373439", Vector3(0, 0, -side * 0.66))
		s.box(root, Vector3(side * 0.107, 0.487, reach), Vector3(0.135, 0.105, 0.108), skin)
	# Head turned back towards the north. Closed eyes, frost on the topknot.
	s.frame = body * Transform3D(Basis.from_euler(Vector3(-0.22, 0.13, -0.28)), Vector3(0.024, 0.234, -0.546))
	_head(s, root, skin, trim)
	s.frame = body * Transform3D(Basis(Vector3.UP, -0.21), Vector3(0.037, 0.445, -0.105))
	_report(s, root)
	s.frame = saved


static func _head(s: Shapes, root: Node3D, skin: String, trim: String) -> void:
	s.box(root, Vector3(0, 0.018, 0), Vector3(0.43, 0.38, 0.43), skin)
	s.box(root, Vector3(0, -0.139, -0.027), Vector3(0.463, 0.126, 0.427), "21212a")
	s.box(root, Vector3(0, -0.01, -0.178), Vector3(0.48, 0.42, 0.143), "282830")
	s.box(root, Vector3(0, -0.047, -0.31), Vector3(0.177, 0.191, 0.161), "292932")
	s.box(root, Vector3(0, -0.048, -0.251), Vector3(0.188, 0.201, 0.043), trim)
	s.box(root, Vector3(0.036, 0.049, -0.351), Vector3(0.10, 0.018, 0.048), "c3cacc")
	for side: float in [-1.0, 1.0]:
		s.box(root, Vector3(side * 0.193, 0.133, -0.052), Vector3(0.058, 0.163, 0.153), "373139")
		s.box(root, Vector3(side * 0.09, 0.212, -0.026), Vector3(0.069, 0.015, 0.022), "413843")
	s.box(root, Vector3(0, 0.23, 0.05), Vector3(0.079, 0.081, 0.079), s.color(skin).lightened(0.11).to_html(false))


## Water has spread the ink. A turned corner shows the dark red seal on the reverse.
static func _report(s: Shapes, root: Node3D) -> void:
	s.box(root, Vector3.ZERO, Vector3(0.25, 0.019, 0.285), "ded2a8")
	for i: int in 5:
		var x := 0.05 * (i - 2)
		var end := 0.031 if i % 3 == 1 else 0.063
		s.box(root, Vector3(x, 0, -0.142 - end * 0.5), Vector3(0.05, 0.019, end), "d0c8a6")
		s.box(root, Vector3(x, 0.011, -0.051), Vector3(0.034, 0.004, end + 0.043), "a79e86")
		s.box(root, Vector3(x, 0.014, -0.101 + end), Vector3(0.017, 0.006, end + 0.115), "746d61")
	s.tilted_box(root, Vector3(-0.07, 0.021, 0.068), Vector3(0.136, 0.019, 0.118), "eee4bf", Vector3(0, 0.14, 0))
	s.box(root, Vector3(-0.077, 0.034, 0.073), Vector3(0.076, 0.008, 0.076), "5f2727")
	s.box(root, Vector3(-0.072, 0.039, 0.069), Vector3(0.017, 0.004, 0.048), "d7b086")


## Two broken courses of fieldstones. There is no ash or fuel under the pot.
static func stove(s: Shapes, root: Node3D, data: Dictionary) -> void:
	var stones: Array = data.get("colors", ["5a5048", "6a6058", "4a4038"])
	var iron := s.color(String(data.get("iron", "363036")))
	var size: Array = data.get("size", [32, 32])
	var w := float(size[0]) / VoxelMapGeometry.UNIT
	var d := float(size[1]) / VoxelMapGeometry.UNIT
	var saved := s.frame
	var rng := Shapes.spot_rng(root.position, 137)
	s.frame = saved.scaled_local(Vector3(w, minf(w, d), d))
	for row: int in 2:
		for i: int in range(1, 10):
			var angle := (i - 0.35 * row) * TAU / 10.0
			var radius := 0.36 - row * 0.051 + rng.randf_range(-0.018, 0.018)
			var centre := Vector3(sin(angle) * radius, 0.079 + row * 0.151, cos(angle) * radius)
			var span := Vector3(rng.randf_range(0.199, 0.25), rng.randf_range(0.157, 0.186), 0.229)
			s.tilted_box(root, centre, span, String(stones[rng.randi_range(0, stones.size() - 1)]), Vector3(0, angle, 0))
	_pot(s, root, iron)
	s.frame = saved


static func _pot(s: Shapes, root: Node3D, iron: Color) -> void:
	var soot := iron.darkened(0.56).to_html(false)
	var steel := iron.lightened(0.24).to_html(false)
	# Three steps to a broken, rolled rim. Leave the centre visibly hollow.
	for row: int in 4:
		var r := 0.254 + 0.043 * row
		var y := 0.286 + 0.053 * row
		var color := soot if row == 0 else iron.to_html(false)
		for i: int in range(-6, 7):
			var x := i * r / 6.5
			var z := sqrt(r * r - x * x)
			var bore := r - 0.086
			var rise := z - sqrt(maxf(0.0, bore * bore - x * x)) if row > 0 else z
			if row == 3:
				color = steel if i != -4 else "7b533a"
			for side: float in [-1.0, 1.0]:
				if row == 3 and side > 0.0 and i in [2, 3]:
					continue
				s.box(root, Vector3(x, y, side * (z - rise * 0.5)), Vector3(r / 6.5, 0.057, rise), color)
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.083, 0.083]:
			s.box(root, Vector3(side * 0.405, 0.397, z), Vector3(0.137, 0.044, 0.039), steel)
		s.box(root, Vector3(side * 0.463, 0.397, 0), Vector3(0.037, 0.043, 0.18), iron.to_html(false))
