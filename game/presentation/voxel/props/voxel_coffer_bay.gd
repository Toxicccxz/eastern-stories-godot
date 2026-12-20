extends RefCounted

## The underside of a timber ceiling. Local +Z looks into the room.
## Pepper the courses below with worn joints, lime and crumbling red plaster.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")


static func draw(s: Shapes, root: Node3D, data: Dictionary, w: float, d: float) -> void:
	var rng := Shapes.spot_rng(root.position, 583)
	var h := float(data.get("height", 3.23))
	var wood := String(data.get("wood", "683926"))
	var beam := s.color(wood).darkened(0.38).to_html(false)
	var colors: Array = data.get("colors", ["574f4c", "615b53", "50474b", "684f43", "4d4746"])
	s.compact[root] = true
	var count := maxi(3, roundi(w / 0.58))
	var pitch := w / count
	var half := w * 0.5
	# Bond with visible short end bricks, cut to the width of the wall.
	s.box(root, Vector3(0, h * 0.5, 0.023), Vector3(w, h, 0.044), "372e31")
	for row: int in 12:
		var ch := (h - 0.33) / 12.0
		var y := ch * (row + 0.5)
		for i: int in count + (row % 2):
			var lo := maxf(-half, (i - 0.5 * (row % 2)) * pitch - half)
			var hi := minf(half, (i + 1 - 0.5 * (row % 2)) * pitch - half)
			var tint := String(colors[rng.randi_range(0, colors.size()-1)])
			var at := Vector3((lo + hi) / 2, y, rng.randf_range(0.045, 0.081))
			if row < 2:
				tint = s.color(tint).darkened(0.24).to_html(false)
			s.box(root, at, Vector3(hi - lo - 0.012, ch - 0.014, 0.104), tint)
			if rng.randf() < 0.27:
				var clay := "776250" if row > 2 else "676346"
				var start := at + Vector3(0, ch * 0.46, 0.052)
				for j: int in rng.randi_range(2, 5):
					var length := (hi - lo) * rng.randf_range(0.12, 0.63)
					s.box(root, start, Vector3(length, 0.042, 0.023), clay)
					start += Vector3(rng.randf_range(-0.072, 0.056), -0.038, -0.002)
	# The ends of the ceiling boards rot back to different lengths.
	for i: int in count * 2:
		var x := (i + 0.5) * pitch / 2 - half
		var depth := d * rng.randf_range(0.57, 0.94)
		s.box(root, Vector3(x, h - 0.045, depth / 2), Vector3(pitch * 0.5 - 0.012, 0.166, depth), wood if i % 3 else beam)
		for j: int in rng.randi_range(1, 4):
			var strip := Vector3(x + rng.randf_range(-0.063, 0.063), h + 0.044, depth * rng.randf_range(0.22,0.72))
			s.box(root, strip, Vector3(0.029, 0.015, 0.34 * depth), "835135")
	s.box(root, Vector3(0,h-0.26,0.141), Vector3(w,0.25,0.32), beam)
	s.box(root, Vector3(0,h-0.17,0.274), Vector3(w,0.048,0.148), "96633c")
	s.box(root, Vector3(0,h-0.39,0.16), Vector3(w,0.067,0.26), "49594c")
	var bays := maxi(2, roundi(w / 1.6))
	for i: int in bays:
		var x := (i + 0.5) * w / bays - half
		for row: int in 4:
			var depth := 0.22 + d * 0.147 * row
			var brace := Vector3(x, h - 0.763 + row * 0.145, depth / 2 + 0.065)
			s.box(root, brace, Vector3(0.19 + row * 0.063, 0.154, depth), beam if row % 2 else wood)
			s.box(root, brace + Vector3(0, 0, depth/2), Vector3(0.155, 0.086, 0.046), "b4834c" if row == 2 else "3f5048")
		var rafter := Vector3(x, h - 0.187, d * 0.5)
		s.box(root, rafter, Vector3(0.274,0.247,d), beam)
		s.box(root, rafter + Vector3.UP * 0.137, Vector3(0.303,0.074,d + 0.046), wood)
		var end := rafter + Vector3.BACK * d * 0.5
		s.box(root, end, Vector3(0.264,0.204,0.029), "497163")
		s.box(root, end + Vector3.BACK * 0.023, Vector3(0.103,0.121,0.055), "bc925e:gloss")
		# Hemp fibres and salt crystals under the join, away from the opening.
		if i % 2 == 0:
			for k: int in rng.randi_range(2, 6):
				var drop := rng.randf_range(0.12, 0.58)
				var cord := end + Vector3(0.17 + k * 0.037, -0.105 - drop * 0.5, -d * 0.57)
				s.box(root, cord, Vector3(0.024, drop, 0.023), "817245" if k % 2 else "614938")
