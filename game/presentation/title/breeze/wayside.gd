extends Node3D

## Small landmarks along the title trail, in metres. Each one keeps its own
## batches so the camera can pass it and the trail can reuse it intact.
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")


static func make(kind: StringName, seed_value: int) -> Node3D:
	var prop := Node3D.new()
	var s := Shapes.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	match kind:
		&"fence":
			_fence(s, prop, rng)
		&"sign":
			_sign(s, prop)
		&"rocks", &"flowers":
			_stones(s, prop, rng, kind == &"flowers")
	s.pool_plain_colours()
	s.flush()
	return prop


static func _fence(s: Shapes, prop: Node3D, rng: RandomNumberGenerator) -> void:
	for z: float in [-1.0, 0.0, 1.0]:
		var high := rng.randf_range(0.59, 0.67)
		s.box(prop, Vector3(0, high * 0.5, z), Vector3(0.092, high, 0.093), "75513d")
		s.box(prop, Vector3(0, high, z), Vector3(0.085, 0.025, 0.08), "bc9160")
		s.box(prop, Vector3(0, 0.08, z), Vector3(0.108, 0.16, 0.11), "4a4031")
		# Two turns of hemp at each joint.
		for y: float in [0.245, 0.51]:
			for dy: float in [-0.014, 0.014]:
				s.box(prop, Vector3(0.027, y + dy, z), Vector3(0.155, 0.018, 0.108), "bd9864")
	for y: float in [0.245, 0.51]:
		s.box(prop, Vector3(0.07, y, 0), Vector3(0.052, 0.079, 2.21), "896748")
		s.box(prop, Vector3(0.07, y + 0.04, 0), Vector3(0.049, 0.012, 2.18), "b18963")


static func _sign(s: Shapes, prop: Node3D) -> void:
	s.box(prop, Vector3(0, 0.89, 0), Vector3(0.115, 1.78, 0.116), "69422b")
	s.box(prop, Vector3(0, 0.14, 0), Vector3(0.17, 0.28, 0.17), "595457")
	s.box(prop, Vector3(0.23, 1.662, 0), Vector3(0.78, 0.088, 0.093), "8d603b")
	s.tilted_box(prop, Vector3(0.156, 1.52, 0), Vector3(0.054, 0.38, 0.055), "6e4932", Vector3(0, 0, -0.87))
	for side: float in [-1.0, 1.0]:
		var y := 0.91 + side * 0.113
		s.box(prop, Vector3(0, y, 0.083), Vector3(0.71, 0.17, 0.055), "af8051")
		for i: int in 3:
			s.box(prop, Vector3(side * (0.37 + i * 0.03), y, 0.083), Vector3(0.03, 0.133 - i * 0.045, 0.055), "af8051")
		for j: int in 4:
			var x := side * (0.205 + j * 0.02)
			for top: float in [-1.0, 1.0]:
				s.box(prop, Vector3(x, y + top * (3 - j) * 0.014, 0.119), Vector3(0.026, 0.023, 0.012), "59341c")
		for nail: float in [-0.12, 0.12]:
			s.box(prop, Vector3(nail, y, 0.117), Vector3(0.025, 0.025, 0.016), "463325")
	# Red paper, dark bamboo caps and a tassel.
	var hook := Vector3(0.51, 1.656, 0)
	s.box(prop, hook, Vector3(0.036, 0.12, 0.114), "39312a")
	s.box(prop, hook + Vector3.DOWN * 0.116, Vector3(0.015, 0.14, 0.015), "533622")
	var lamp := hook + Vector3.DOWN * 0.31
	s.box(prop, lamp, Vector3(0.176, 0.266, 0.176), "a3281d")
	s.box(prop, lamp, Vector3(0.202, 0.193, 0.202), "cd4024")
	for side: float in [-1.0, 1.0]:
		s.box(prop, lamp + Vector3.UP * 0.139 * side, Vector3(0.157, 0.028, 0.157), "482b21")
		s.box(prop, lamp + Vector3.UP * 0.11 * side, Vector3(0.18, 0.016, 0.18), "e4a342")
	s.box(prop, lamp + Vector3.DOWN * 0.216, Vector3(0.037, 0.13, 0.037), "96261d")


static func _stones(s: Shapes, prop: Node3D, rng: RandomNumberGenerator, bloom: bool) -> void:
	var variant := rng.randi_range(0, 7)
	for i: int in 5:
		var radius := 0.0 if i == 0 else 0.32
		var width := 0.55 if i == 0 else rng.randf_range(0.18, 0.33)
		var high := width * rng.randf_range(0.59, 0.89) * (0.65 if bloom else 1.0)
		var angle := i * 1.55 + rng.randf_range(-0.3, 0.3)
		var foot := Vector3(radius * sin(angle), 0, radius * cos(angle))
		var stone := Shapes.tinted("60626a", rng, 0.14)
		s.shard(prop, foot + Vector3.UP * high * 0.21, Vector3(width * 1.2, high, width * 0.93), stone, variant, angle)
		# Broken crown with lichen catching only on one side of the stone.
		for n: int in 4:
			var crest := foot + Vector3((n % 2 - 0.5) * width * 0.5, high * 0.68, (n / 2.0 - 0.75) * width * 0.41)
			var tilt := Vector3(rng.randf_range(-0.31, 0.28), angle * 0.08, rng.randf_range(-0.33, 0.27))
			var cap := Vector3(width * 0.63, high * rng.randf_range(0.26, 0.64), width * 0.49)
			s.tilted_box(prop, crest, cap, Shapes.tinted(stone, rng, 0.13), tilt)
			if n == 1 or n == 3:
				var moss := crest + Basis.from_euler(tilt) * Vector3(0.04, cap.y * 0.5, 0.013)
				s.tilted_box(prop, moss, Vector3(cap.x * 0.67, 0.027, cap.z * 0.69), "748339", tilt)
		for j: int in 3:
			var tilt := rng.randf_range(-0.57, 0.57)
			var h := rng.randf_range(0.14, 0.32)
			var at := foot * 1.28 + Vector3(-sin(tilt) * h * 0.5, h * 0.4, 0.042 * j)
			s.tilted_box(prop, at, Vector3(0.024, h, 0.022), "a5b338" if j == 1 else "71812d", Vector3(0, 0, tilt))
		if bloom and i > 0:
			var stem := rng.randf_range(0.34, 0.54)
			var head := foot + Vector3.UP * stem
			s.box(prop, head - Vector3.UP * stem * 0.5, Vector3(0.014, stem, 0.014), "647937")
			for petal: int in 5:
				var offset := Vector3.RIGHT.rotated(Vector3.BACK, angle + petal * TAU / 5.0) * 0.043
				s.box(prop, head + offset, Vector3(0.046, 0.049, 0.04), "ffe3d8" if i % 2 else "f89e9b")
			s.box(prop, head, Vector3(0.041, 0.046, 0.056), "f8ae3c")
