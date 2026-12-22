extends RefCounted

## Wind-worn limestone. A passage through the narrow side of a stack
## shares the strata of the two cheeks. Its centre is a fraction of height.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const LAYERS := 14


static func build(s: Shapes, root: Node3D, size: Vector2, look: Dictionary) -> void:
	var rng := Shapes.spot_rng(root.position, 861)
	var stone: Array = look.get("colors", ["69817c", "819694", "546862", "a6b8ad"])
	var channel := clampi(roundi(float(look["channel"]) * LAYERS), 4, LAYERS - 4)
	var step := float(look.get("height", 2.0)) / LAYERS
	var radius := minf(size.x, size.y) * 0.5
	var lean := rng.randf_range(-0.32, 0.32)
	var offset := rng.randf_range(-0.15, 0.15)
	var phase := rng.randf_range(0.0, TAU)
	# The wind channels turn independently of the rectangular stone bases.
	s.tilted_box(root, Vector3.UP * 0.07, Vector3(size.x, 0.14, size.y) * 0.95, String(stone[2]), Vector3(0, -root.rotation.y, 0))
	for i: int in LAYERS:
		var t := float(i) / LAYERS
		var width := 0.76 + 0.18 * sin(t * 8.0 + phase) + rng.randf_range(-0.07, 0.07)
		var rise := (i + 0.5) * step
		var x := radius * (lean * t + 0.14 * sin(t * 5.6 + phase))
		var y := 0.12 + rise
		var rim := absi(channel - i)
		var dye := String(stone[rng.randi_range(0, 1) if i > 1 else 2])
		if rim <= 2:
			var neck := float([0.39, 0.34, 0.21][rim])
			for side: float in [-1.0, 1.0]:
				var inner := offset + side * neck
				var edge := side * rng.randf_range(0.76, 1.01)
				var at := Vector3(x + (edge + inner) * radius * 0.5, y, 0.0)
				var span := Vector3(absf(edge - inner) * radius, step, radius * rng.randf_range(0.5, 0.85))
				_stratum(s, root, at, span, dye, stone, rng)
		else:
			if i == LAYERS - 1:
				width *= 0.62
			var depth := radius * (0.56 if rim == 3 else rng.randf_range(0.78, 1.25))
			_stratum(s, root, Vector3(x, y, 0.0), Vector3(width * radius * 2, step, depth), dye, stone, rng)
	# Small fern on the exposed foot.
	var foot := Vector3(-0.23 * radius, 0.15, 0.68 * radius)
	s.box(root, foot, Vector3(0.32, 0.068, 0.18), "4c6446")
	for i: int in 6:
		var a := i * 2.4 + phase
		var tip := foot + Vector3(cos(a), 0.8, -sin(a)) * 0.082
		s.tilted_box(root, tip, Vector3(0.25, 0.041, 0.076), "769354" if i % 2 else "537445", Vector3(0, a, 0.52 + 0.11 * i))


static func _stratum(s: Shapes, root: Node3D, at: Vector3, span: Vector3, dye: String, stone: Array, rng: RandomNumberGenerator) -> void:
	s.box(root, at, span, dye)
	var face := at + Vector3(span.x * rng.randf_range(-0.16, 0.16), 0, span.z * 0.5)
	var width := span.x * rng.randf_range(0.38, 0.66)
	s.box(root, face, Vector3(width, span.y, 0.09), dye)
	if rng.randf() < 0.28:
		s.box(root, face + Vector3(0.0, span.y * 0.25, 0.046), Vector3(width * 0.72, 0.024, 0.018), String(stone[3]))
