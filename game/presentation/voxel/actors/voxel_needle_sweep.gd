extends RefCounted

## Pine needles slide into a small windrow. A few dry leaves tumble over
## them. Contact is measured in the same space as the brush, at the feet.
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const HEAP := Vector3(-1.21, 0.04, 0.84)
var _loose: Array[Node3D] = []
var _caught: Array[float] = []
var _stroke := 0
var _last := 1.0


func _init(s: Shapes, floor_node: Node3D, colors: Array) -> void:
	for i: int in 25:
		var angle := i * 2.4
		var radius := 0.058 * sqrt(float(i))
		var offset := Vector3(cos(angle) * radius, 0.08 - radius * 0.27, sin(angle) * radius * 1.37)
		s.tilted_box(floor_node, HEAP + offset, Vector3(0.19, 0.035, 0.045),
			colors[i % colors.size()], Vector3(0, angle * 0.61, 0.21 * sin(angle)))
	for i: int in 10:
		var piece := Node3D.new()
		if i == 0:
			piece.name = "PineNeedle"
		floor_node.add_child(piece)
		_loose.append(piece)
		_caught.append(-1.0)
		var size := Vector3(0.18, 0.027, 0.034)
		if i % 4 == 3:
			size = Vector3(0.124, 0.03, 0.081)
		s.box(piece, Vector3.ZERO, size, colors[i % colors.size()])


func stroke(t: float, tip: Vector3) -> void:
	# The lifted return clears the stones. Wind blows the next few in
	# from different angles, without consuming the game's random stream.
	if t < _last:
		_stroke += 1
		_caught.fill(-1.0)
	_last = t
	for i: int in _loose.size():
		var leaf := _loose[i]
		var angle := 2.4 * i + _stroke * 1.71
		var start := Vector3(-0.09 - 0.053 * i + 0.048 * sin(angle), 0.035, 1.0 + 0.105 * cos(angle))
		if _caught[i] < 0.0 and t < 0.54 and tip.x <= start.x + 0.1:
			_caught[i] = t
		var light := i % 4 == 3
		var u := 0.0
		if _caught[i] >= 0.0:
			u = clampf((t - _caught[i]) / (0.32 if light else 0.23 + 0.026 * cos(angle)), 0.0, 1.0)
		var fall := 1.0 - smoothstep(0.012 * i, 0.21 + 0.012 * i, t)
		var loft := 4.0 * u * (1.0 - u)
		var end := HEAP + Vector3(0.23 * cos(angle), 0.064, 0.25 * sin(angle))
		leaf.position = start.lerp(end, u * (1.7 - 0.7 * u)) + Vector3(0.36, 0.28, -0.17) * fall
		leaf.position.y += loft * (0.3 if light else 0.045 + 0.035 * sin(angle))
		leaf.rotation = Vector3(loft * 0.62, angle + u * 2.34, loft * (1.55 if light else 0.24))
		leaf.scale = Vector3.ONE * maxf(0.01, (1.0 - fall) * (1.0 - smoothstep(0.79, 0.98, t)))
