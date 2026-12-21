extends RefCounted

## Hunting trophies and the hearth. All wear is local to the piece.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")


## Cut the outline in locks, parting the pile from the spine and the
## shoulders towards the four paws. The face lies flat between the forepaws.
static func pelt(s: Shapes, root: Node3D, w: float, d: float, look: Dictionary) -> void:
	var fur := String(look.get("fur", "513428"))
	var dark := String(look.get("dark", "2b1d1c"))
	var tips := String(look["guard_hairs"])
	var rng := Shapes.spot_rng(root.position, 228)
	var dx := w / 38.0
	var dz := d / 16.0
	for side: int in [-1, 1]:
		for row: int in 16:
			var z := (row - 7.5) * dz
			var spread := absf(row - 7.5)
			var width := 11 + roundi(4.0 * exp(-pow((spread - 5.5) / 1.46, 2))) + rng.randi_range(-1, 1)
			if spread > 7.0:
				width = rng.randi_range(8, 12)
			for col: int in width:
				var tufts := rng.randf_range(0.038, 0.058)
				var x := (col + 0.5) * dx * side
				var tuft := Vector3(x, tufts, z)
				var shade := dark if col < rng.randi_range(3, 7) else fur
				if col > width - 3 or rng.randf() < 0.08:
					shade = tips
				s.box(root, tuft, Vector3(dx, tufts * 1.8, dz), Shapes.tinted(shade, rng, 0.038))
				if rng.randf() < 0.38:
					var streak := Vector3(side * dx * 0.27, tufts * 0.93, dz * 0.16)
					s.box(root, tuft + streak, Vector3(dx * 1.12, 0.015, dz * 0.31), fur)
		for end: int in [-1, 1]:
			var paw := Vector3(w * 0.429 * side, 0.065, end * d * 0.345)
			# The shoulders taper out to the paws even where the edge is ragged.
			for j: int in 6:
				var wrist := paw - Vector3(side * dx * (5 - j), 0.004, end * dz * (5 - j) * 0.24)
				s.box(root, wrist, Vector3(dx * 1.18, 0.106, dz * (4.14 - j * 0.31)), fur)
				s.box(root, wrist + Vector3(0, 0.054, end * dz * 0.33), Vector3(dx * 0.86, 0.018, dz * 0.48), tips)
			s.box(root, paw, Vector3(2.77 * dx, 0.135, 2.53 * dz), dark)
			for toe: int in 5:
				var pad := paw + Vector3(dx * side * (2.24 - 0.28 * absi(toe - 2)), 0.0, dz * (toe - 2) * 0.62)
				s.box(root, pad, Vector3(dx * 1.58, 0.137, dz * 0.57), fur)
				s.box(root, pad + Vector3(side * dx * 0.99, -0.026, 0), Vector3(dx * 0.68, 0.054, dz * 0.26), "c9ae86")
	# Short round ears, a stepped brow and a blunt pale muzzle.
	var head := Vector3(0, 0.188, d * 0.445)
	s.box(root, head, Vector3(5.82 * dx, 0.351, dz * 3.6), dark)
	s.box(root, head + Vector3.UP * 0.198, Vector3(4.74 * dx, 0.16, dz * 2.89), fur)
	for side: int in [-1, 1]:
		var ear := head + Vector3(side * dx * 2.22, 0.264, -dz * 1.45)
		s.box(root, ear, Vector3(dx * 1.31, 0.229, dz), tips)
		s.box(root, ear + Vector3(0, 0.077, dz * 0.26), Vector3(dx * 0.68, 0.1, dz * 0.52), dark)
		var eye := head + Vector3(side * dx * 1.27, 0.211, dz * 1.71)
		s.box(root, eye, Vector3(dx * 0.78, 0.138, dz * 0.62), "171319")
		s.box(root, eye + Vector3(0, 0.064, -dz * 0.4), Vector3(dx * 1.07, 0.052, dz * 0.43), tips)
		s.box(root, eye + Vector3(0, 0.045, dz * 0.295), Vector3(dx * 0.25, 0.047, dz * 0.16), "a68048")
	s.box(root, head + Vector3(0, 0.049, dz * 2.023), Vector3(dx * 2.22, 0.279, dz * 1.65), "a47347")
	s.box(root, head + Vector3(0, 0.123, dz * 2.70), Vector3(dx * 1.66, 0.177, dz * 0.8), "20191b")


## The rim is broken into courses. Recess the water between them, letting
## crusts form in the pockets where the water meets the stone.
static func pool(s: Shapes, root: Node3D, w: float, d: float, look: Dictionary) -> void:
	var rng := Shapes.spot_rng(root.position, 34)
	var rock: Array = look.get("rim", ["504537", "75604c", "6b5642"])
	var scum := String(look["scum"])
	var water := String(look.get("water", "988024"))
	var dx := w / 25.0
	var dz := d / 17.0
	for row: int in range(-8, 9):
		var span := roundi(12.0 * sqrt(1.0 - pow(row / 8.5, 2)))
		for col: int in range(-span, span + 1):
			var p := Vector3(col * dx, 0.042, row * dz)
			var radius := Vector2(col / 12.0, row / 8.0).length()
			if radius > 0.81 + rng.randf_range(-0.07, 0.05):
				var h := rng.randf_range(0.1, 0.23)
				var facing := String(rock[rng.randi_range(0, rock.size() - 1)])
				s.box(root, Vector3(p.x, h * 0.5, p.z), Vector3(dx, h, dz), "32292a")
				s.box(root, p + Vector3.UP * (h - 0.043), Vector3(dx, 0.091, dz), facing)
				if rng.randf() < 0.29:
					s.box(root, p + Vector3.UP * (h + 0.021), Vector3(dx * 0.8, 0.056, dz * 0.6), "92816a")
			else:
				var shade := water
				if radius > 0.59:
					shade = scum if rng.randf() < 0.38 else "65511f"
				s.box(root, p, Vector3(dx, 0.057, dz), Shapes.tinted(shade, rng, 0.043))
				if rng.randf() < 0.075:
					s.box(root, p + Vector3.UP * 0.032, Vector3(dx * 0.95, 0.013, dz * 0.46), scum)
	# A spiral separates the faces, including the almost submerged ones.
	var count := int(look.get("skulls", 9))
	for i: int in count:
		var a := i * 2.4 + 0.48
		var r := sqrt((i + 0.25) / count)
		var pos := Vector3(cos(a) * r * w * 0.31, rng.randf_range(0.074, 0.17), sin(a) * r * d * 0.31)
		var tilt := Vector3(rng.randf_range(-1.14, -0.31), rng.randf_range(-1.33, 1.19), rng.randf_range(-0.7, 0.7))
		var turn := Basis.from_euler(tilt)
		var bone := Shapes.tinted("d8bc83", rng, 0.096)
		s.tilted_box(root, pos, Vector3(0.254, 0.227, 0.263), bone, tilt)
		s.tilted_box(root, pos + turn.y * 0.105, Vector3(0.193, 0.105, 0.191), bone, tilt)
		s.tilted_box(root, pos + turn * Vector3(0, -0.116, 0.091), Vector3(0.163, 0.097, 0.131), "b3996d", tilt)
		for side: int in [-1, 1]:
			var orbit := pos + turn * Vector3(side * 0.066, 0.019, 0.131)
			s.tilted_box(root, orbit, Vector3(0.076, 0.084, 0.022), "30231f", tilt)
		s.tilted_box(root, pos + turn * Vector3(0, -0.064, 0.139), Vector3(0.033, 0.045, 0.043), "57442e", tilt)


## Open iron handles and a bed of cinders under the moving flames.
static func coals(s: Shapes, root: Node3D, w: float, ember: String) -> void:
	var rng := Shapes.spot_rng(root.position, 27)
	for side: int in [-1, 1]:
		var grip := Vector3(side * w * 0.45, 0.74, 0)
		s.box(root, grip, Vector3(0.044, 0.06, w * 0.36), "594c44")
		for end: int in [-1, 1]:
			s.box(root, grip + Vector3(-side * w * 0.049, 0, end * w * 0.156), Vector3(w * 0.12, 0.052, 0.053), "37272a")
		for rivet: int in 4:
			s.box(root, Vector3(w * (rivet - 1.5) * 0.19, 0.68, side * w * 0.375), Vector3(0.052, 0.055, 0.035), "977555")
	for i: int in 30:
		var pos := Vector3(rng.randf_range(-0.244, 0.244) * w, 0.817, rng.randf_range(-0.24, 0.24) * w)
		s.tilted_box(root, pos, Vector3(0.1, 0.076, 0.1), ember if i % 3 else "382425", Vector3(0, i, i * 0.9))
	for i: int in 14:
		var chip := Vector3(rng.randf_range(-0.51, 0.51) * w, 0.035, rng.randf_range(-0.53, 0.53) * w)
		s.box(root, chip, Vector3(0.079, 0.054, 0.065), "40302d" if i % 3 else "948472")
