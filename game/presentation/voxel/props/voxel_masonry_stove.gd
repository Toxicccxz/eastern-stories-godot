extends RefCounted

## Brick range. The opening, tiled cheeks and ash lip stay inside the
## stove's footprint. A broad iron rim supports either gruel or bamboo.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Tableware = preload("res://presentation/voxel/props/voxel_tableware.gd")

var s: Shapes
var root: Node3D
var rng: RandomNumberGenerator


func _init(shapes: Shapes, parent: Node3D) -> void:
	s = shapes
	root = parent
	rng = Shapes.spot_rng(parent.position, 167)


func build(w: float, d: float, look: Dictionary, air: VoxelAmbience) -> void:
	var brick := String(look.get("brick", "995434"))
	s.box(root, Vector3(0, 0.41, -0.14), Vector3(w * 0.94, 0.82, d - 0.37), "47302a")
	var front := d * 0.5 - 0.18
	for side: int in [-1, 1]:
		for row: int in 5:
			var gap: float = [0.0, 0.37, 0.37, 0.27, 0.0][row]
			var run := w * 0.48 - gap
			var count := maxi(1, roundi(run / 0.53) + row % 2)
			var dx := run / count
			for i: int in count:
				var x := side * (gap + (i + 0.5) * dx)
				var stone := Vector3(x, row * 0.17 + 0.085, 0)
				s.box(root, stone, Vector3(dx - 0.011, 0.162, front * 2.0), Shapes.tinted(brick, rng, 0.107))
			s.box(root, Vector3(side * w * 0.474, row * 0.17 + 0.085, 0), Vector3(0.056, 0.162, d - 0.134), Shapes.tinted(brick, rng, 0.09))
		s.box(root, Vector3(side * w * 0.25, 0.91, 0), Vector3(w * 0.494, 0.124, d - 0.05), "59473f" if side == -1 else "66544b")
	_fireback(w, d)
	_fire(front, air)
	var r := minf(w * 0.3, d * 0.381)
	_disc(0.97, r * 0.88, 0.149, "201f27")
	_disc(1.11, r, 0.16, "35343a")
	_disc(1.27, r * 1.07, 0.054, "575651")
	for side: int in [-1, 1]:
		for dz: float in [-0.1, 0.1]:
			s.box(root, Vector3(side * r * 1.12, 1.24, dz), Vector3(0.22, 0.067, 0.064), "393536")
		s.box(root, Vector3(side * (r * 1.12 + 0.11), 1.24, 0), Vector3(0.062, 0.067, 0.264), "565253")
	if look.get("steamer", false):
		_bamboo(r, air)
	else:
		_porridge(r, String(look.get("gruel", "edbd5a")), air)
	for layer: int in 4:
		var p := Vector3(-w * 0.39, 1.032 + layer * 0.068, d * 0.32)
		s.box(root, p, Vector3(0.277, 0.12, 0.277), "8db4a9")
		s.box(root, p + Vector3.UP * 0.055, Vector3(0.316, 0.045, 0.316), "daece0")
		s.box(root, p + Vector3.UP * 0.079, Vector3(0.258, 0.01, 0.258), "65948f")


## A stepped fireback with the darker, soot-stained bricks facing the pot.
func _fireback(w: float, d: float) -> void:
	var brick := ["52443c", "625049", "755441", "674938", "564035"]
	var z := -d * 0.5 + 0.076
	for row: int in 12:
		var width := w * (0.84 - maxf(row - 7.0, 0.0) * 0.109)
		var count := maxi(2, roundi(width / 0.6) + row % 2)
		var dx := width / count
		for i: int in count:
			var at := Vector3((i + 0.5) * dx - width * 0.5, 1.068 + row * 0.192, z)
			var tone: String = brick[rng.randi_range(0, brick.size() - 1)]
			s.box(root, at, Vector3(dx - 0.011, 0.19, 0.142), tone)
		if row in [7, 11]:
			s.box(root, Vector3(0, 1.146 + row * 0.192, z + 0.009), Vector3(width + 0.15, 0.078, 0.168), "302c2e")
	# Two hanging scoops on iron pins, their bowls facing outward.
	for side: int in [-1, 1]:
		var pin := Vector3(side * w * 0.338, 2.363, z + 0.132)
		var shaft := 0.55 if side == 1 else 0.71
		s.box(root, pin, Vector3(0.093, 0.087, 0.176), "25292b")
		s.box(root, pin + Vector3.DOWN * shaft * 0.5, Vector3(0.063, shaft, 0.056), "c78449")
		var bowl := pin + Vector3.DOWN * shaft
		s.box(root, bowl, Vector3(0.233, 0.274, 0.092), "a18b6b")
		s.box(root, bowl + Vector3.BACK * 0.05, Vector3(0.167, 0.21, 0.03), "65584c")


func _fire(z: float, air: VoxelAmbience) -> void:
	s.box(root, Vector3(0, 0.39, z - 0.09), Vector3(0.73, 0.48, 0.054), "2f1c14")
	s.box(root, Vector3(0, 0.33, z - 0.052), Vector3(0.66, 0.26, 0.043), "b53917:glow")
	s.box(root, Vector3(0, 0.11, z), Vector3(0.96, 0.16, 0.3), "493937")
	for i: int in 5:
		var pos := Vector3((i - 2) * 0.129, 0.232, z + rng.randf_range(0.034, 0.07))
		s.box(root, pos, Vector3(0.113, 0.096, 0.165), "352325")
		s.box(root, pos + Vector3.UP * 0.041, Vector3(0.089, 0.034, 0.14), "e4571a:glow")
		var flame := Node3D.new()
		root.add_child(flame)
		flame.position = pos + Vector3(0, 0.052, -0.043)
		var h := rng.randf_range(0.13, 0.26)
		s.box(flame, Vector3.UP * h * 0.5, Vector3(0.098, h, 0.054), "ff881e:glow")
		s.box(flame, Vector3(0.011, h * 0.29, 0.038), Vector3(0.052, h * 0.53, 0.03), "ffde62:glow")
		if air != null:
			air.flame(flame)
	var fire := OmniLight3D.new()
	fire.position = Vector3(0, 0.45, z + 0.34)
	fire.light_color = Color("ff923f")
	fire.omni_range = 2.92
	fire.set_meta("day_energy", 0.64)
	fire.set_meta("night_energy", 1.34)
	fire.set_meta("flicker", 0.13)
	root.add_child(fire)


func _disc(y: float, radius: float, h: float, tone: String) -> void:
	var dz := radius * 2.0 / 11
	for i: int in range(-5, 6):
		var x := roundf(sqrt(30.25 - i * i)) * dz
		s.box(root, Vector3(0, y + h * 0.5, i * dz), Vector3(2.0 * x, h, dz), tone)


func _bamboo(r: float, air: VoxelAmbience) -> void:
	for i: int in 3:
		_disc(1.32 + i * 0.216, r, 0.19, ["bd753e", "cc8e4c", "db9e55"][i])
		_disc(1.51 + i * 0.216, r * 1.036, 0.032, "82442c")
	_disc(1.97, r * 1.05, 0.064, "eca95c")
	var dx := 2.0 * r / 11
	for i: int in range(-5, 6):
		var half := floori(sqrt(29.0 - i * i))
		for j: int in range(-half, half + 1):
			var cross := posmod(j + i, 4) < 2
			var p := Vector3(i * dx, 2.049, j * dx)
			s.box(root, p, Vector3(dx, 0.041, dx), "e4b363" if cross else "cb883b")
	for side: int in [-1, 1]:
		s.box(root, Vector3(side * 0.144, 2.117, 0), Vector3(0.054, 0.13, 0.086), "7c4026")
		if air != null:
			Tableware.steam(root, Vector3(side * r * 0.86, 1.92, 0.19 * side), 0.88, 1.35 + side * 0.34)
	s.box(root, Vector3(0, 2.18, 0), Vector3(0.334, 0.066, 0.09), "ab6129")


func _porridge(r: float, gruel: String, air: VoxelAmbience) -> void:
	_disc(1.322, r * 0.88, 0.014, gruel)
	for i: int in 46:
		var angle := 2.4 * i
		var at := Vector3(cos(angle), 0, sin(angle)) * r * sqrt(float(i) / 46) * 0.78
		s.box(root, at + Vector3.UP * 1.347, Vector3(0.051, 0.026, 0.034), "ffe5a3" if i % 4 else "c88736")
	s.box(root, Vector3(0.275, 1.36, -0.185), Vector3(0.201, 0.068, 0.228), "784328")
	s.tilted_box(root, Vector3(0.49, 1.652, -0.185), Vector3(0.072, 0.756, 0.071), "b2783c", Vector3(0, 0, -0.54))
	if air != null:
		air.bubbles(root, Vector3.UP * 1.329, r * 0.68, "fff3c0", 5)
		Tableware.steam(root, Vector3.UP * 1.36, 1.72, 1.61)
