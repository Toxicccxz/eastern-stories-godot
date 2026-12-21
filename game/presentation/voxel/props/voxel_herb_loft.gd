extends RefCounted

## Bamboo sieves on a timber staging over a sloping roof. The four
## uprights sit on actual tile courses, not on an interpolated slope.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const RATTAN := ["935b2f", "bb8442", "d8a653", "e6bc72"]
const HERBS := [
	["823724", "b6321b", "e85227", "ed7537"],
	["a26832", "c59457", "e4ba75", "f1d796"],
	["47512a", "7e8b39", "adb343", "889b44"],
]


static func stage(s: Shapes, roof: Node3D, x: float, span: float, high: Vector3, low: Vector3) -> void:
	var y := high.y + 0.34
	var width := (span - 0.34) / 3.0
	var rng := Shapes.spot_rng(roof.position, 115)
	for tile: Vector3 in [high, low]:
		var foot := Vector3(x, tile.y, tile.z)
		var rail := Vector3(x, y, tile.z)
		s.box(roof, rail, Vector3(span, 0.115, 0.126), "805230")
		for i: int in 4:
			var offset := Vector3.RIGHT * ((i - 1.5) * width)
			s.box(roof, foot + offset, Vector3(0.37, 0.21, 0.34), "594537")
			s.box(roof, (foot + rail) * 0.5 + offset, Vector3(0.125, y - foot.y + 0.18, 0.116), "633c21")
			s.box(roof, rail + offset, Vector3(0.155, 0.081, 0.17), "dbac5e")
	for i: int in 3:
		var p := Vector3(x + (i - 1.0) * width, y + 0.101, (high.z + low.z) * 0.5)
		for side: int in [-1, 1]:
			s.box(roof, p + Vector3.RIGHT * side * width * 0.24, Vector3(0.13, 0.09, low.z - high.z + 0.36), "a8763f")
		_sieve(s, roof, p + Vector3.UP * 0.082, width * 0.91, i, rng)


static func _sieve(s: Shapes, roof: Node3D, foot: Vector3, w: float, crop: int, rng: RandomNumberGenerator) -> void:
	var step := w / 13.0
	var colors: Array = HERBS[crop]
	for j: int in 13:
		var half := floori(sqrt(42.25 - (j - 6) * (j - 6)))
		var mid := foot + Vector3.BACK * (j - 6) * step
		s.box(roof, mid, Vector3((2 * half + 1) * step, 0.084, step), RATTAN[j % 2])
		for i: int in range(-half, half + 1):
			var p := mid + Vector3.RIGHT * i * step
			if i * i + (j - 6) * (j - 6) > 30:
				s.box(roof, p + Vector3.UP * 0.079, Vector3(step, 0.152, step), RATTAN[1 + posmod(i + j, 3)])
				continue
			if rng.randf() < 0.17:
				continue
			var color: String = colors[rng.randi_range(0, colors.size() - 1)]
			var width := (0.58 if crop == 0 else 0.95) * step
			var depth := (0.53 if crop == 1 else 0.90) * step
			var height := rng.randf_range(0.045, 0.139)
			s.box(roof, p + Vector3.UP * (0.042 + height * 0.5), Vector3(width, height, depth), color)


## A small double gourd, two chased collars and a pair of silk ties.
static func gourd(s: Shapes, roof: Node3D, foot: Vector3, bronze: String) -> void:
	var stem := foot + Vector3.UP * 0.31
	for i: int in 10:
		var width: float = [0.45, 0.65, 0.85, 0.85, 0.69, 0.41, 0.53, 0.6, 0.42, 0.19][i]
		var p := stem + Vector3.UP * (i + 0.5) * 0.146
		var color := bronze if i in [1, 5, 8] else "498579"
		s.box(roof, p, Vector3(width, 0.146, width * 0.62), color)
		s.box(roof, p, Vector3(width * 0.65, 0.146, width), color)
		if i in [3, 4, 7]:
			s.box(roof, p + Vector3(width * 0.18, 0, width * 0.52), Vector3(0.12, 0.129, 0.06), "9ac09e")
	for side: int in [-1, 1]:
		for i: int in 6:
			var p := stem + Vector3(side * (0.31 + i * 0.109), 0.81 - i * 0.113, 0.16)
			s.box(roof, p, Vector3(0.175, 0.169, 0.136), "a83c23" if i % 2 == 0 else "d25b2d")
