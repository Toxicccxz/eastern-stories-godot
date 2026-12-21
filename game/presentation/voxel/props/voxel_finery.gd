extends RefCounted

## Small things underfoot, batched with the floor furnishings.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")


## The ribs are exposed below the silk. Pleated, two-tone leaves and a
## scalloped gilt edge surround the bamboo pin, with ribbons trailing behind.
static func fan(s: Shapes, root: Node3D, data: Dictionary, w: float, d: float) -> void:
	var silk := String(data.get("silk", "f49ea4"))
	var ribbon := String(data.get("ribbon", "be3e46"))
	var shade := Color(silk).darkened(0.19).to_html(false)
	var radius := minf(w * 0.51, d * 0.64)
	var pivot := Vector3(0, 0.03, radius * 0.24)
	for i: int in range(-7, 8):
		var angle := i * 0.175
		var axis := Vector3(sin(angle), 0, -cos(angle)) * radius
		var turn := Vector3(0, -angle, 0)
		var rib := "69322a" if absi(i) == 7 else "bc7952"
		s.tilted_box(root, pivot + axis * 0.49, Vector3(radius * 0.04, 0.025, radius * 0.96), rib, turn)
		if i == 7:
			continue
		var fold := angle + 0.0875
		axis = Vector3(sin(fold), 0, -cos(fold)) * radius
		turn.y = -fold
		var high := pivot + Vector3.UP * (0.012 if i % 2 == 0 else 0.006)
		s.tilted_box(root, high + axis * 0.57, Vector3(radius * 0.124, 0.017, radius * 0.28), shade, turn)
		s.tilted_box(root, high + axis * 0.84, Vector3(radius * 0.171, 0.026, radius * 0.28), silk if i % 2 == 0 else shade, turn)
		s.tilted_box(root, high + axis * 0.954, Vector3(radius * 0.172, 0.03, radius * 0.036), "efc377", turn)
	s.box(root, pivot, Vector3(0.09, 0.078, 0.09), "ecc25c")
	for side: float in [-1.0, 1.0]:
		for i: int in 8:
			var bend := side * (i * 0.037 + sin(i * 0.81) * 0.09)
			var at := pivot + Vector3(bend, -0.01 + 0.006 * sin(i), i * 0.061) * radius
			s.box(root, at, Vector3(radius * 0.115, 0.025, radius * 0.091), ribbon if i < 7 else "e5aa57")


## A cut flower let into a square floor tile. Dark channels outline the
## four petals. Quarter-turn symmetry keeps the edging aligned to the joints.
static func inlay(s: Shapes, root: Node3D, data: Dictionary, w: float, d: float) -> void:
	var stone := String(data.get("stone", "284d44"))
	var petal := String(data.get("petal", "8aab8c"))
	var cell := minf(w, d) / 11.0
	s.box(root, Vector3.UP * 0.017, Vector3(cell, 0.025, cell), petal)
	for quarter: int in 4:
		var angle := quarter * PI * 0.5
		var axis := Vector3(sin(angle), 0, -cos(angle)) * cell
		var turn := Vector3(0, -angle, 0)
		s.tilted_box(root, axis * 2.5 + Vector3.UP * 0.012, Vector3(cell * 1.5, 0.022, cell * 4.5), stone, turn)
		s.tilted_box(root, axis * 3 + Vector3.UP * 0.013, Vector3(cell * 3, 0.022, cell * 2), stone, turn)
		s.tilted_box(root, axis * 2.8 + Vector3.UP * 0.025, Vector3(cell, 0.006, cell * 2.8), petal, turn)
		s.tilted_box(root, axis * 3 + Vector3.UP * 0.026, Vector3(cell * 2.5, 0.006, cell), petal, turn)


## A stone octagon let into the floor. Each course spans its full width,
## leaving the joints of the surrounding paving visible in the corners.
static func trigrams(s: Shapes, root: Node3D, data: Dictionary) -> void:
	var r := float(data["radius"])
	var stone := String(data["stone"])
	var paint := String(data["paint"])
	var edge := String(data["inlay"])
	var step := r / 24.5
	for row: int in range(-24, 25):
		var half := mini(24, 34 - absi(row))
		var at := Vector3(0, 0, row * step)
		s.box(root, at, Vector3(step * (2 * half + 1), 0.078, step), paint)
		if absi(row) == 24:
			continue
		for side: int in [-1, 1]:
			s.box(root, at + Vector3(side * (half - 1) * step, 0.039, 0), Vector3(step, 0.008, step), edge)
		var colour := edge if absi(row) == 23 else stone
		s.box(root, at + Vector3.UP * 0.04, Vector3(step * (2 * half - 3), 0.007, step), colour)
	# 先天: from south (page top), clockwise. The lowest line is nearest
	# the centre; the bits of each gua run from inside to outside.
	const SIGNS := [7, 6, 2, 4, 0, 1, 5, 3]
	for i: int in 8:
		var a := PI * 0.25 * i
		var turn := Vector3(0, -a, 0)
		var out := Vector3(sin(a), 0, -cos(a))
		var along := Vector3(cos(a), 0, sin(a))
		for line: int in 3:
			var point := out * (15 + line * 2.5) * step + Vector3.UP * 0.05
			if (SIGNS[i] >> line) & 1:
				s.tilted_box(root, point, Vector3(10 * step, 0.012, step), paint, turn)
			else:
				for side: int in [-1, 1]:
					s.tilted_box(root, point + along * side * 3 * step, Vector3(4 * step, 0.012, step), paint, turn)
	# Interlock the two teardrops in horizontal runs of square tesserae.
	var shell := "e6dbc0"
	for row: int in range(-10, 11):
		var reach := floori(sqrt(10.5 * 10.5 - row * row))
		var bend := floori(sqrt(25 - pow(absi(row) - 5, 2))) * signi(row)
		var at := Vector3(0, 0.05, row * step)
		for side: int in [-1, 1]:
			var width := reach + 0.5 - side * bend
			var centre := at + Vector3.RIGHT * (bend + side * width * 0.5) * step
			s.box(root, centre, Vector3(width * step, 0.012, step), paint if side < 0 else shell)
	for side: int in [-1, 1]:
		s.box(root, Vector3(0, 0.059, side * 5 * step), Vector3(3 * step, 0.009, 3 * step), shell if side > 0 else paint)
