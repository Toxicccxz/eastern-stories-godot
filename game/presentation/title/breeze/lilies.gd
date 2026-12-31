extends Node3D

## The lilies and red koi around the bridge piers on 翠柳湖 (d/choyin/bridge3.c).
## The whole ring turns with the bridge. Each quadrant shares the same
## seven meshes of pads, buds and duckweed, all anchored at water level.
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const WATER := -0.62
const QUADRANTS := 4
const BED_VARIANTS := 7
const LEAVES: Array[String] = ["397857", "608744", "467f51", "81a859", "417d63"]
const SHOALS: Array[Vector2] = [Vector2(4.84, 10.5), Vector2(4.41, 11.3), Vector2(-3.6, 17.0), Vector2(5.6, 29.0)]

var _beds: Array[Node3D] = []
var _fish: Array[Node3D] = []
var _tails: Array[Node3D] = []
var _radius: float


func _init(radius: float) -> void:
	_radius = radius
	position.y = WATER
	var s := Shapes.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 730
	for i: int in BED_VARIANTS:
		var bed := _group(self)
		_beds.append(bed)
		for patch: int in 3:
			var bank := -1.0 if patch == 1 else 1.0
			var x := rng.randf_range(6.4, 9.8) if patch == 2 else rng.randf_range(3.78, 5.27)
			var at := Vector3(bank * x, 0.0, rng.randf_range(-1.64, 1.64))
			_cluster(s, bed, at, rng)
		s.frame = Transform3D.IDENTITY
	for i: int in SHOALS.size() * QUADRANTS:
		_koi(s, i % 2 == 0)
	s.pool_plain_colours()
	s.flush()
	for i: int in range(BED_VARIANTS, BED_VARIANTS * QUADRANTS):
		var copy := _beds[i % BED_VARIANTS].duplicate() as Node3D
		add_child(copy)
		_beds.append(copy)
	for i: int in _beds.size():
		_beds[i].rotation.y = -TAU * i / _beds.size()
		_beds[i].position = -radius * _beds[i].basis.x


static func _group(parent: Node3D) -> Node3D:
	var node := Node3D.new()
	node.set_meta("no_shadow", true)
	parent.add_child(node)
	return node


static func _cluster(s: Shapes, bed: Node3D, at: Vector3, rng: RandomNumberGenerator) -> void:
	var count := rng.randi_range(4, 9)
	var blooms := rng.randi_range(0, 2)
	var turn := rng.randf() * TAU
	for i: int in count:
		var offset := Vector3.BACK.rotated(Vector3.UP, turn + i * 2.4) * (0.4 * sqrt(float(i)))
		offset.x *= 0.82
		offset.y = 0.033 + 0.002 * i
		s.frame = Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at + offset)
		var width := rng.randf_range(0.36, 0.68)
		var tint := LEAVES[rng.randi_range(0, LEAVES.size() - 1)]
		# A deep notch points towards the stem. Pick out one raised rim in the sunset.
		for j: int in range(-3, 4):
			var span := width * sqrt(1.0 - j * j / 12.25)
			var bite := width * 0.43 if j == 0 else 0.0
			s.box(bed, Vector3(-bite * 0.5, 0, j * width / 7.0), Vector3(span - bite, 0.025, width / 7.0), tint)
		s.box(bed, Vector3(0, 0.016, width * 0.40), Vector3(width * 0.42, 0.012, 0.036), "a3ba67")
		if i < blooms:
			_blossom(s, bed, rng.randf_range(0.085, 0.19), i == 1)
	for i: int in count * 3:
		var radius := rng.randf_range(0.67, 1.57)
		var offset := Vector3.BACK.rotated(Vector3.UP, rng.randf() * TAU) * radius
		var size := rng.randf_range(0.045, 0.108)
		s.frame = Transform3D(Basis(Vector3.UP, i * 1.7), at + offset)
		s.box(bed, Vector3.UP * 0.011, Vector3(size, 0.013, size * 0.76), "90a958" if i % 3 else "b6c773")


static func _blossom(s: Shapes, bed: Node3D, height: float, bud: bool) -> void:
	s.box(bed, Vector3.UP * height * 0.5, Vector3(0.021, height, 0.021), "6d8c47")
	for i: int in (6 if bud else 14):
		var outer := i < 8 and not bud
		var a := TAU * i / (8.0 if outer else 6.0)
		var slope := 0.97 if outer else (0.17 if bud else 0.48)
		var stem := Vector3(sin(a), 0, cos(a))
		var p := Vector3.UP * height + stem * 0.037
		var edge := stem * sin(slope) + Vector3.UP * cos(slope)
		var angles := Vector3(slope, a, 0)
		var tint := "eb7390" if outer or bud else "ffcfce"
		s.tilted_box(bed, p + edge * 0.073, Vector3(0.082, 0.145, 0.044), tint, angles)
		s.tilted_box(bed, p + edge * 0.155, Vector3(0.05, 0.048, 0.031), "ffbcce" if outer or bud else "fff5e3", angles)
	if not bud:
		s.box(bed, Vector3.UP * (height + 0.139), Vector3(0.085, 0.083, 0.085), "ffc865")


## The water is opaque, so show the carp as narrow scarlet backs just breaking
## its surface. Their fins pass beneath the higher pads and white blossoms.
func _koi(s: Shapes, spotted: bool) -> void:
	var body := _group(self)
	var tail := _group(body)
	_fish.append(body)
	_tails.append(tail)
	tail.position.z = -0.139
	s.box(body, Vector3.ZERO, Vector3(0.128, 0.018, 0.305), "d34938")
	s.box(body, Vector3(0, 0, 0.174), Vector3(0.095, 0.017, 0.088), "f9733c")
	s.box(body, Vector3(0.016, 0.012, 0.063), Vector3(0.106, 0.012, 0.075), "ffe1bc" if spotted else "f68a44")
	s.box(tail, Vector3(0, 0, -0.057), Vector3(0.067, 0.012, 0.142), "df6143")
	for side: float in [-1.0, 1.0]:
		s.tilted_box(body, Vector3(side * 0.077, 0, 0.047), Vector3(0.07, 0.01, 0.054), "f4a468", Vector3(0, side * 0.65, 0))
		s.tilted_box(tail, Vector3(side * 0.035, 0, -0.149), Vector3(0.047, 0.01, 0.113), "ee8560", Vector3(0, -side * 0.54, 0))


func drift(seconds: float) -> void:
	for i: int in _beds.size():
		_beds[i].position.y = 0.005 * sin(seconds * 1.71 + i * 1.36)
	for i: int in _fish.size():
		var pool := SHOALS[i % SHOALS.size()]
		var quadrant := floorf(float(i) / SHOALS.size())
		var yaw := -TAU * quadrant / QUADRANTS - pool.y / _radius
		var a := seconds * (0.54 + 0.04 * i) + i * 1.64
		var beat := sin(7.3 * seconds + i * 1.33)
		var body := _fish[i]
		body.position = Vector3(pool.x - _radius + cos(a), 0.003, 0.87 * sin(a)).rotated(Vector3.UP, yaw)
		body.rotation.y = yaw + atan2(-sin(a), 0.87 * cos(a)) + beat * 0.09
		_tails[i].rotation.y = beat * 0.48
