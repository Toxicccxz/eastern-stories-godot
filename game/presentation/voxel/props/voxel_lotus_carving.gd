extends RefCounted

## Gilt relief on the stepped seat and body. Dimensions at the figure
## are relative to its scale. The plinth follows the footprint instead.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")


static func carve(s: Shapes, root: Node3D, data: Dictionary, w: float, deep: float, k: float, seat: float, gold: Array) -> void:
	var enamel := String(data["lotus_trim"])
	var robe := String(data.get("robe", "b8862e"))
	var dark := Color(robe).darkened(0.37).to_html(false)
	var curls := String(data.get("curls", "2a3a5a"))
	var glaze := Color(curls).lightened(0.13).to_html(false)
	# Gilt beads and a low baluster frieze cut into the lacquer.
	for side: float in [-1.0, 1.0]:
		s.box(root, Vector3(0, 0.24, side * deep * 0.46), Vector3(w * 0.91, 0.071, 0.075), gold[2])
		s.box(root, Vector3(side * w * 0.421, 0.24, 0), Vector3(0.079, 0.074, deep * 0.97), gold[2])
		for i: int in 9:
			var p := Vector3((i - 4) * w * 0.093, 0.276, side * deep * 0.459)
			s.box(root, p, Vector3(0.137, 0.125, 0.149), enamel)
			s.box(root, p + Vector3.UP * 0.069, Vector3(0.085, 0.071, 0.093), gold[1])
		for i: int in 6:
			var p := Vector3(side * w * 0.348, 0.529, (i - 2.5) * deep * 0.129)
			s.box(root, p, Vector3(0.085, 0.183, 0.167), gold[0])
	s.box(root, Vector3(0, 0.614, 0), Vector3(w * 0.705, 0.067, deep * 0.787), gold[2])
	for i: int in 11:
		var x := (i - 5) * w * 0.059
		s.box(root, Vector3(x, 0.525, deep * 0.394), Vector3(w * 0.047, 0.129, 0.055), enamel)
		s.box(root, Vector3(x, 0.534, deep * 0.401), Vector3(0.091, 0.065, 0.061), gold[0])
	# A second, staggered whorl. The tips turn up between the original petals.
	for i: int in 14:
		var a := (i + 0.5) * TAU / 14.0
		var ray := Vector3(w * cos(a), 0, deep * sin(a))
		var at := ray * 0.29 + Vector3.UP * (seat - 0.24 * k)
		var turn := Vector3(0, -a, 0)
		s.tilted_box(root, at, Vector3(0.36, 0.22, 0.43) * k, gold[2], turn)
		s.tilted_box(root, at + Vector3.UP * 0.096 * k, Vector3(0.32, 0.15, 0.337) * k, enamel, turn)
		s.tilted_box(root, at + ray * 0.022 + Vector3.UP * 0.191 * k, Vector3(0.161, 0.13, 0.182) * k, gold[1], turn)
	# The carved folds wrap from the shoulder to the bent knees.
	var saved := s.frame
	s.frame = saved * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * k), Vector3.UP * seat)
	for i: int in 6:
		var fold := Vector3(-0.34 + i * 0.106, 1.513 - i * 0.125, 0.405)
		s.box(root, fold, Vector3(0.21, 0.142, 0.056), dark)
		s.box(root, fold + Vector3(0.084, 0.049, 0.019), Vector3(0.138, 0.075, 0.048), gold[1])
	for side: int in [-1, 1]:
		var elbow := Vector3(side * 0.671, 0.841, 0.115)
		var sleeve: String = robe if side < 0 else String(gold[0])
		s.box(root, elbow, Vector3(0.318, 0.366, 0.36), sleeve)
		s.box(root, elbow + Vector3(0, -0.15, 0.141), Vector3(0.301, 0.103, 0.167), gold[2])
		for i: int in 3:
			var hand := Vector3(side * (0.566 - i * 0.108), 0.657 - i * 0.046, 0.322 + 0.053 * i)
			s.box(root, hand, Vector3(0.147, 0.148, 0.197), gold[0])
			var knee := Vector3(side * 0.857, 0.266 - i * 0.092, 0.108)
			s.box(root, knee, Vector3(0.232, 0.126, 0.813 - i * 0.05), robe if i != 1 else dark)
		# Long ears with a sunken inner edge and rounded, stepped lobes.
		s.box(root, Vector3(side * 0.365, 1.965, 0.066), Vector3(0.081, 0.191, 0.098), gold[2])
		s.box(root, Vector3(side * 0.353, 1.804, 0.062), Vector3(0.116, 0.132, 0.142), gold[1])
		s.box(root, Vector3(side * 0.137, 2.194, 0.303), Vector3(0.197, 0.034, 0.042), gold[2])
		s.box(root, Vector3(side * 0.229, 2.157, 0.304), Vector3(0.059, 0.038, 0.039), gold[2])
	for i: int in 9:
		var at := Vector3((i - 4) * 0.161, 0.254 + 0.048 * cos(i * 1.5), 0.618)
		s.box(root, at, Vector3(0.167, 0.25, 0.077), robe if i % 2 else dark)
		s.box(root, at - Vector3.UP * 0.117, Vector3(0.165, 0.044, 0.096), gold[0])
	s.box(root, Vector3(0, 2.039, 0.336), Vector3(0.079, 0.153, 0.085), gold[0])
	s.box(root, Vector3(0, 1.886, 0.309), Vector3(0.154, 0.037, 0.031), "a65224")
	s.box(root, Vector3(0, 2.263, 0.316), Vector3(0.056, 0.054, 0.037), "c64021")
	for x: int in range(-3, 4):
		for z: int in range(-3, 4):
			var r := maxi(absi(x), absi(z))
			var y := 2.483 if r >= 2 else 2.704
			s.box(root, Vector3(x * 0.105, y, z * 0.105 - 0.02), Vector3(0.089, 0.123, 0.09), curls if (x + z) % 3 else glaze)
			if r == 3:
				s.box(root, Vector3(x * 0.106, 2.381, z * 0.106 - 0.02), Vector3(0.092, 0.097, 0.096), curls)
	s.frame = saved
