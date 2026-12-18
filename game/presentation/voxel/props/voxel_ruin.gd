extends RefCounted

## A roof that survived on just two bents. The eaves, stepped rafters
## and perch heights share the same pitches, even where a slope is bare.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
var s: Shapes
var body: Node3D
var wood: String
var dark: String
var cover: String
var rng: RandomNumberGenerator


func _init(shapes: Shapes, holder: Node3D) -> void:
	s = shapes
	body = holder
	rng = Shapes.spot_rng(body.position, 76)


func build(span: Vector2, height: float, data: Dictionary, air: VoxelAmbience) -> void:
	var pan: bool = data["ruined_roof"] == "pan"
	wood = data.get("timber", "694334")
	dark = s.color(wood).darkened(0.35).to_html(false)
	cover = data.get("roof", "525957" if pan else "ad8048")
	var eave := height * (0.78 if pan else 0.68)
	_walls(span, eave, data, pan)
	if pan:
		var perches := _tiles(span.x, span.y, eave)
		if data.has("longtails"):
			const Sparrows = preload("res://presentation/voxel/props/voxel_grain_sparrows.gd")
			Sparrows.roost(s, body, air, perches, int(data["longtails"]))
	else:
		_reeds(span.x, span.y, eave)
	_debris(span, pan)


## The near wall has fallen out, exposing its stone footing and irregular
## courses of rammed earth. The roadside corner has lost the most.
func _walls(span: Vector2, eave: float, data: Dictionary, pan: bool) -> void:
	var bands: Array = data.get("bands", ["ab845a", "996b4b", "b58a64"])
	var wall := String(data.get("wall", "c89961"))
	var base := float(data.get("foundation", 0.3))
	for side: int in 4:
		var front := side == 1
		var out: Vector3 = [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT][side]
		var along := Vector3(absf(out.z), 0, absf(out.x))
		var run := span.x if side < 2 else span.y - 0.38
		var depth := span.y if side < 2 else span.x
		var count := maxi(3, roundi(run / 0.31))
		var pitch := run / count
		for i: int in count:
			var t := (i + 0.5) / count
			var p := along * ((t - 0.5) * run) + out * (depth * 0.5 - 0.104)
			var foundation := base * rng.randf_range(0.59, 1.0)
			var block := along * (pitch - 0.007) + out.abs() * 0.207
			s.box(body, p + Vector3.UP * foundation * 0.5, block + Vector3.UP * foundation, "776956" if i % 2 else "615649")
			var surviving := 0.92 if side == 0 else 1.0 - t
			if front:
				surviving = (1.0 - t if pan else t) * 0.4
			elif side == (3 if pan else 2):
				surviving *= 0.65
			var courses := maxi(0, roundi((eave * surviving - foundation) / 0.24) + rng.randi_range(-1, 1))
			for j: int in courses:
				var at := p + Vector3.UP * (foundation + 0.12 + 0.24 * j)
				var size := block - out.abs() * rng.randf_range(0.018, 0.055) + Vector3.UP * 0.24
				s.box(body, at, size, wall if j % 3 else bands[(j + i) % bands.size()])
			if rng.randf() < 0.36:
				var crown := p + Vector3.UP * (foundation + 0.24 * courses)
				s.box(body, crown, Vector3(0.21, 0.088, 0.22), "687136")
				s.box(body, crown + out * 0.085 + Vector3.UP * 0.052, Vector3(0.12, 0.062, 0.092), "8e9d51")


func _bent(w: float, z: float, y: float) -> void:
	for end: float in [-1.0, 1.0]:
		var foot := Vector3(w * 0.406 * end, 0, z)
		s.box(body, foot + Vector3.UP * y * 0.5, Vector3(0.16, y, 0.17), wood)
		s.box(body, foot + Vector3.UP * (y - 0.185), Vector3(0.214, 0.086, 0.22), dark)
		s.box(body, foot + Vector3.UP * (y - 0.111), Vector3(0.28, 0.078, 0.21), wood)
	s.box(body, Vector3(0, y - 0.05, z), Vector3(w, 0.16, 0.149), dark)


## Tile valleys run down the gable, with a raised cap over each join.
## One eave is torn back to the ridge. The two front rafter tails remain.
func _tiles(w: float, d: float, eave: float) -> PackedVector3Array:
	var rise := minf(0.124, w * 0.057)
	var pitch := w / 10.0
	var course := d / 10.0
	var front := d * 0.15
	for z: float in [-d * 0.35, front]:
		_bent(w, z, eave)
		s.box(body, Vector3(0, eave + 2 * rise, z), Vector3(0.163, 4.2 * rise, 0.153), wood)
		for side: float in [-1.0, 1.0]:
			for i: int in 5:
				var at := Vector3(side * (i + 0.5) * pitch, eave + (4 - i) * rise, z)
				s.box(body, at, Vector3(pitch + 0.012, 0.164, 0.127), wood)
	var trim := s.color(cover).lightened(0.16).to_html(false)
	for side: float in [-1.0, 1.0]:
		for i: int in 5:
			var x := side * (i + 0.5) * pitch
			var y := eave + (4 - i) * rise + 0.1
			var rows: int = [8, 8, 7, 5, 3][i] if side > 0 else [8, 9, 9, 8, 8][i]
			var end := maxf(front + 0.12, (rows - 5) * course)
			s.box(body, Vector3(x, y - 0.07, (end - d * 0.5) * 0.5), Vector3(0.096, 0.09, end + d * 0.5), dark)
			for j: int in rows:
				var pos := Vector3(x, y, (j - 4.5) * course)
				s.box(body, pos, Vector3(pitch + 0.004, 0.126, course - 0.009), Shapes.tinted(cover, rng, 0.07))
				s.box(body, pos + Vector3(0, 0.076, course * 0.39), Vector3(pitch, 0.063, 0.075), trim if j % 3 == 0 else cover)
	var peak := eave + 4 * rise + 0.2
	s.box(body, Vector3(0, peak, -course), Vector3(0.27, 0.104, course * 8), dark)
	for i: int in 8:
		var at := Vector3(0, peak + 0.097, (i - 4.5) * course)
		s.box(body, at, Vector3(0.22, 0.104, course - 0.008), trim if i % 3 == 0 else cover)
	# Broken rafter, ridge end and a tile rib on the surviving slope.
	return PackedVector3Array([
		Vector3(pitch * 4.5, eave + 0.082, front),
		Vector3(0, peak + 0.149, 2.5 * course),
		Vector3(-pitch * 3.5, eave + rise + 0.2075, 2.89 * course),
	])


## A single pitch of straw over a half-open shed. Two laths still bind
## the bundles. Where bundles slipped, the ties show through the holes.
func _reeds(w: float, d: float, eave: float) -> void:
	const BUNDLES := [2, 3, 2, 5, 5, 4, 5, 6, 7, 6, 6, 7, 5]
	var run := d * 0.098
	var rise := minf(run * 0.54, 0.14)
	var pitch := w / BUNDLES.size()
	_bent(w, -4 * run, eave + 5 * rise)
	_bent(w, run, eave)
	for j: int in 7:
		var z := (j - 4) * run
		var y := eave + (5 - j) * rise
		for i: int in [1, 4, 8, 11]:
			var x := (i - 6) * pitch
			s.box(body, Vector3(x, y, z), Vector3(0.118, 0.19, run + 0.013), wood)
		s.box(body, Vector3(0, y + 0.054, z), Vector3(w, 0.095, 0.102), dark)
		for i: int in BUNDLES.size():
			if j >= BUNDLES[i]:
				continue
			var p := Vector3((i - 6) * pitch, y + 0.148, z + rng.randf_range(-0.034, 0.034))
			s.box(body, p, Vector3(pitch - 0.005, 0.163, run * 1.29), Shapes.tinted(cover, rng, 0.108))
			s.box(body, p + Vector3(0.019, 0.08, 0.033), Vector3(0.064, 0.057, run * 1.32), "ce9b51" if i % 2 else "e5bc6a")
		if j in [0, 3]:
			var bar := Vector3(0.0 if j == 0 else pitch * 1.5, y + 0.29, z)
			s.box(body, bar, Vector3(w if j == 0 else pitch * 10, 0.075, 0.08), wood)
			for x: float in [-pitch * 2, pitch * 5]:
				s.box(body, bar + Vector3(x - bar.x, 0, 0), Vector3(0.075, 0.117, 0.121), "e3c083")


func _debris(span: Vector2, pan: bool) -> void:
	if pan:
		var pot := Vector3(span.x * 0.23, 0, span.y * 0.321)
		s.box(body, pot + Vector3.UP * 0.138, Vector3(0.32, 0.266, 0.32), "90472a")
		s.box(body, pot + Vector3.UP * 0.303, Vector3(0.41, 0.128, 0.41), "b85a31")
		s.box(body, pot + Vector3.UP * 0.382, Vector3(0.29, 0.075, 0.29), "793a29")
		s.box(body, pot + Vector3.UP * 0.425, Vector3(0.185, 0.023, 0.185), "312827")
	else:
		# Splintered bamboo screen, a strip of faded dye cloth left on a nail.
		var corner := Vector3(span.x * 0.33, 0, span.y * 0.24)
		for i: int in 6:
			var p := corner + Vector3.BACK * (i - 2) * 0.117
			var h := rng.randf_range(0.61, 1.18)
			s.box(body, p + Vector3.UP * h * 0.5, Vector3(0.074, h, 0.09), "946739" if i % 2 else "b8894d")
		for y: float in [0.29, 0.56]:
			s.box(body, corner + Vector3(0.046, y, 0.045), Vector3(0.054, 0.063, 0.73), dark)
		s.box(body, corner + Vector3(0.082, 0.44, 0.275), Vector3(0.056, 0.31, 0.21), "923522")
		s.box(body, corner + Vector3(0.089, 0.232, 0.32), Vector3(0.056, 0.132, 0.098), "a94728")
	for i: int in 7:
		var p := Vector3(rng.randf_range(-0.31, 0.0) * span.x, 0.05, rng.randf_range(0.12, 0.34) * span.y)
		s.tilted_box(body, p, Vector3(0.28, 0.086, 0.18), cover if pan else wood, Vector3(0, i * 0.58, 0.13))
