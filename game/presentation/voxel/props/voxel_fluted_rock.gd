extends RefCounted

## The durable ribs of an outcrop weather at different rates. A profile
## across the ribs gives a split summit, a projecting cap or a narrow fin.
## Local -Z is the old windward face. A vein keeps its course through all
## the beds even when today's wind blows from somewhere else.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const PROFILES := {
	"split": [23, 46, 71, 81, 83, 79, 48, 88, 100, 99, 94, 68, 31],
	"shelf": [79, 85, 89, 89, 91, 95, 96, 100, 99, 98, 95, 88, 85],
	"spire": [17, 34, 59, 73, 84, 90, 98, 100, 93, 67, 42, 50, 25],
}

var _shapes: Shapes
var _root: Node3D
var _size: Vector3
var _x: float
var _width: float


static func build(s: Shapes, root: Node3D, size: Vector3, stone: Array, moss: String, crown: String) -> void:
	# Each pillar can fade on its own. Keep the ribs in one local batch.
	s.compact[root] = true
	var cut := new()
	cut._shapes = s
	cut._root = root
	cut._size = size
	cut._carve(stone, s.color(moss), crown)


func _carve(stone: Array, moss: Color, crown: String) -> void:
	var rng := Shapes.spot_rng(_root.position, 684)
	var profile: Array = PROFILES.get(crown, PROFILES["spire"])
	var rib := 1.0 / profile.size()
	var turn := -1.0 if rng.randf() < 0.5 else 1.0
	var tilt := rng.randf_range(-0.085, 0.085)
	var fault := rng.randf_range(0.29, 0.52)
	var tuft := rng.randi_range(3, 9)
	var groove := rng.randi_range(1, 3)
	var chalk := _shapes.color(stone[-1])
	var foot := _shapes.color(stone[0]).lerp(moss, 0.47).darkened(0.24)
	var shale := _shapes.color(stone[mini(2, stone.size() - 1)]).darkened(0.29)
	var base := Shapes.spot_rng(_root.position, 685)
	var waist := base.randf_range(0.72, 0.84) if crown != "shelf" else 0.91
	var lean := (1.0 - waist) * base.randf_range(-0.27, 0.27)
	var shoulder := base.randf_range(0.12, 0.21)
	for i: int in profile.size():
		var axis := ((i + 0.5) * rib - 0.5) * turn
		_x = axis
		_width = rib
		var relief := sqrt(1.0 - 4.0 * _x * _x)
		var top := float(profile[i]) * 0.01
		if top < 1.0:
			top = minf(1.0, top + rng.randf_range(-0.045, 0.045))
		var fluted := i == groove
		if fluted:
			groove += rng.randi_range(2, 4)
		var face := _shapes.color(stone[rng.randi_range(0, stone.size() - 1)])
		var recess := rng.randf_range(0.09, 0.18) if fluted else 0.0
		var north := -(rng.randf_range(0.36, 0.45) - recess) * relief
		var south := (rng.randf_range(0.32, 0.40) - recess * 0.49) * relief
		# Deep cuts run down to a bed of darker stone. The shale seam
		# steps across the face, displaced on the far side of the split.
		var drift := 2.0 * _x * tilt + rng.randf_range(-0.014, 0.014)
		var seam := fault + snappedf(drift, 0.026)
		if crown == "split" and i < 6:
			seam -= 0.054
		var shade := face.darkened(0.22 if fluted else 0.06)
		# Two harder beds flare out below the shaft. One breaks into
		# little projecting steps where the rock has shed along the grain.
		var toe := clampf(shoulder - drift + base.randf_range(-0.035, 0.035), 0.073, minf(seam - 0.015, top))
		var heel := toe * base.randf_range(0.41, 0.72)
		var edge := relief * base.randf_range(0.41, 0.49)
		var patina := moss.lerp(chalk, base.randf_range(0.08, 0.27))
		var damp := absi(i - tuft) <= 2 or (i < 4 and base.randf() < 0.54)
		_bed(0.0, heel, -edge, edge, foot.lerp(shade, base.randf_range(0.12, 0.59)))
		_bed(heel, heel + 0.017, -edge * 0.92, edge, patina if damp else shale)
		_width = rib * (0.54 + 0.46 * waist)
		_x = axis * (0.54 + 0.46 * waist)
		_bed(heel + 0.017, toe, north, south + 0.053, shade.lerp(foot, 0.46))
		_width = rib * waist
		_x = axis * waist + lean * 0.48
		north *= 0.81
		south *= 0.80
		var ledge := minf(top, 0.75 + drift)
		if crown == "shelf":
			ledge = minf(0.70, 0.67 + drift)
		var overhang := crown == "shelf" and (i <= 1 or i >= profile.size() - 2)
		if overhang:
			# The softer bed has worn clean through at the lip.
			_bed(toe, toe + 0.05, north, south, shade)
		else:
			_bed(toe, minf(seam, top), north, south + 0.05, shade)
			var joint := seam + rng.randf_range(0.013, 0.038)
			_bed(seam, minf(joint, top), north + 0.02, south - 0.04, shale)
			_x = axis * waist + lean
			_bed(joint, ledge, north, south, shade.lerp(chalk, 0.16))
			if absi(i - tuft) <= 3 and top > joint:
				_x = axis * waist + lean * 0.48
				_moss(rng, seam, south, moss, absi(i - tuft))
		if top <= ledge:
			continue
		_width = rib * (waist + 0.06)
		_x = axis * (waist + 0.06) + lean * 0.48
		var lip := 0.47 * relief if crown == "shelf" else south * 0.87
		var peak := minf(top, ledge + 0.028)
		_bed(ledge, peak, north, lip, shale.lerp(shade, 0.42))
		var ridge := maxf(peak, top - rng.randf_range(0.026, 0.081))
		_bed(peak, ridge, north * 0.92, lip, face)
		var tip := chalk.lerp(face, 0.36)
		if absi(i - tuft) < 3:
			_bed(ridge, top, north * 0.68, lip * 0.29, tip)
			_bed(ridge, top, lip * 0.29, lip * 0.81, patina)
		else:
			_bed(ridge, top, north * 0.68, lip * rng.randf_range(0.38, 0.89), tip)
	_scree(base, foot, shale, chalk, moss)


## The last standing splinters against the flanks, then loose pieces in
## the corners of the footprint. A little turf collects on the lower lips.
func _scree(rng: RandomNumberGenerator, foot: Color, shale: Color, chalk: Color, moss: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var high := rng.randi_range(1, 3)
		for i: int in 5:
			var z := (i - 2) * 0.181 + rng.randf_range(-0.03, 0.03)
			var depth := rng.randf_range(0.076, 0.10)
			var lip := rng.randf_range(0.06, 0.13) if i == 0 or i == 4 else rng.randf_range(0.14, 0.23)
			var h := rng.randf_range(0.035, 0.106) + maxf(0.0, 0.20 - 0.129 * absi(i - high))
			var rim := rng.randf_range(0.451, 0.499)
			_width = lip
			_x = side * (rim - lip * 0.5)
			_bed(0.0, h * 0.73, z - depth, z + depth, foot.lerp(shale, rng.randf()))
			_width *= 0.83
			_x -= side * lip * 0.085
			_bed(h * 0.73, h, z - depth * 0.83, z + depth * 0.85, shale.lerp(chalk, rng.randf_range(0.19, 0.68)))
			if i == high or rng.randf() < 0.37:
				_bed(h, h + 0.016, z - depth * 0.34, z + depth * 0.73, moss.lightened(0.11))


## Moss trails down the sheltered face with broken patches below it.
func _moss(rng: RandomNumberGenerator, seam: float, front: float, moss: Color, distance: int) -> void:
	var length := minf(seam * 0.68, rng.randf_range(0.16, 0.31) / (distance + 1))
	var start := seam - length
	_bed(start, seam, front + 0.05, front + 0.078, moss.darkened(0.14))
	_bed(seam, seam + 0.022, front - 0.046, front + 0.084, moss.lightened(0.15))
	if start > 0.24:
		_bed(start - 0.073, start - 0.042, front + 0.05, front + 0.067, moss)


## Each rib occupies one column of the original prop's footprint.
func _bed(bottom: float, top: float, back: float, front: float, tint: Color) -> void:
	if top <= bottom:
		return
	var at := Vector3(_x, (bottom + top) * 0.5, (back + front) * 0.5)
	var span := Vector3(_width, top - bottom, front - back)
	_shapes.box(_root, at * _size, span * _size, tint.to_html(false))
