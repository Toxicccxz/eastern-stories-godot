extends RefCounted

## A shaft through the cut in the terrain, a mound of old clay and
## a windlass. The original furnishing supplies the entire blocked footprint.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
var s: Shapes
var root: Node3D
var rng: RandomNumberGenerator


func _init(shapes: Shapes, parent: Node3D) -> void:
	s = shapes
	root = parent
	rng = Shapes.spot_rng(root.position, 43)


func _span(into: Node3D, a: Vector3, b: Vector3, size: float, hue: String) -> void:
	var line := b - a
	var angles := Vector3(-atan2(line.y, Vector2(line.x, line.z).length()), atan2(line.x, line.z), 0)
	s.tilted_box(into, (a + b) * 0.5, Vector3(size, size, line.length()), hue, angles)


## Yellow soil above a thin pale compacted stratum. The near lip is broken
## low; a bench left against the far wall catches chips from the next cut.
func trench(w: float, d: float, depth: float, strata: Array, lined: bool = false) -> void:
	var deep := depth > 1.6
	var side := -1.0 if deep else 1.0
	s.box(root, Vector3(0, -depth - 0.06, 0), Vector3(w, 0.12, d), "4a352a")
	for wall: int in 4:
		var across := wall < 2
		var normal := Vector3.BACK if across else Vector3.RIGHT
		normal *= -1 if wall % 2 == 0 else 1
		var along := normal.cross(Vector3.UP)
		var length := w if across else d
		var half := (d if across else w) * 0.5
		var count := maxi(4, roundi(length / 0.34))
		var step := length / count
		for i: int in count:
			var centre := normal * half + along * ((i + 0.5) * step - length * 0.5)
			var rim := rng.randf_range(0.06, 0.24) + (0.15 if wall == 0 else 0.0)
			var seam := -depth * 0.32 + 0.084 * sin(i * 0.83 + wall)
			var courses := [rim, -0.12, seam, seam - rng.randf_range(0.12, 0.23), -depth]
			for layer: int in 4:
				var base: float = courses[layer + 1]
				var top: float = courses[layer]
				var width := rng.randf_range(0.44, 0.56) + layer * 0.047
				var hue := Shapes.tinted(strata[layer], rng, 0.072)
				var at := centre - normal * (width / 2) + Vector3.UP * ((top + base) / 2)
				var box := Vector3(step + 0.012, top - base, width)
				s.box(root, at, box if across else Vector3(box.z, box.y, box.x), hue)
			if rng.randf() < 0.56:
				var chip := centre - normal * rng.randf_range(0.12, 0.32)
				s.box(root, chip + Vector3.UP * rim, Vector3(0.19, rng.randf_range(0.12, 0.31), 0.24), strata[0])
			if rng.randf() < 0.46:
				# Old clay breaks away in plates. Loose soil collects along the toe.
				var ledge := centre - normal * 0.70
				s.box(root, ledge + Vector3.UP * (seam - 0.29), Vector3(0.25, 0.086, 0.28), strata[3])
				for k: int in 3:
					var piece := ledge - normal * rng.randf_range(0.09, 0.61) + along * rng.randf_range(-0.25, 0.25)
					s.box(root, piece - Vector3.UP * depth, Vector3(0.25, rng.randf_range(0.11, 0.34), 0.21), ["645142", "776354", "524036"][k])
	# Tip the scraped-off loess into uneven banks at opposite corners.
	for sign_x: int in [-1, 1]:
		var corner := Vector3(sign_x * (w / 2 - 0.35), 0, sign_x * side * (d / 2 - 0.35))
		for j: int in 18:
			var spill := Vector3(rng.randf_range(-0.53, 0.53), 0, rng.randf_range(-0.46, 0.46))
			var rise := (0.9 - spill.length()) * rng.randf_range(0.50, 0.95)
			s.box(root, corner + spill + Vector3.UP * rise / 2, Vector3(0.26, rise, 0.26), Shapes.tinted(strata[0], rng, 0.085))
	var shelf := Vector3(side * (w / 2 - 0.97), -depth * 0.64, -d / 2 + 0.95)
	s.box(root, shelf - Vector3.UP * depth * 0.19, Vector3(1.36, depth * 0.38, 1.07), strata[3])
	for i: int in 27:
		var chip := Vector3(rng.randf_range(-0.42, 0.42), 0.034, rng.randf_range(-0.32, 0.43))
		s.box(root, shelf + chip, Vector3(0.16, 0.11, 0.13), strata[2] if i % 3 else "9b4630")
	# A rim of fired clay in one cut, splinters of lacquered wood in the other.
	if deep:
		for i: int in 9:
			var a := i * PI / 5
			var shard := shelf + Vector3(0.23 * cos(a), 0.08, 0.23 * sin(a))
			s.box(root, shard, Vector3(0.126, 0.14, 0.13), "af5e34")
			s.box(root, shard + Vector3.UP * 0.079, Vector3(0.144, 0.05, 0.15), "dc9656")
	else:
		for k: int in 4:
			var board := shelf + Vector3(0.03 * k, 0.078, 0.11 * k)
			s.box(root, board, Vector3(0.8 - 0.095 * k, 0.11, 0.105), "723121")
			s.box(root, board + Vector3(-0.17, 0.059, 0), Vector3(0.03, 0.016, 0.104), "bd8745")
	# Worn rails, the poles standing proud of the soil and lashed with hemp.
	var foot := Vector3((-1.0 if lined else -side) * w * 0.19, -depth, 0.42)
	var tip := Vector3(foot.x, 0.94, -d / 2 + 0.28)
	for edge: float in [-0.35, 0.35]:
		var shift := Vector3.RIGHT * edge
		_span(root, foot + shift, tip + shift, 0.097, "825437")
		for tie: int in 3:
			s.box(root, tip.lerp(foot, 0.06 + tie * 0.027) + shift, Vector3(0.132, 0.046, 0.141), "d5a35f")
	var rungs := roundi(foot.distance_to(tip) / 0.35)
	for rung: int in range(1, rungs):
		var at := foot.lerp(tip, float(rung) / rungs)
		s.box(root, at, Vector3(0.86, 0.069, 0.098), "9d6339" if rung % 3 else "c49558")
	# The deeper cut needs shoring, and a rope for the men below.
	if deep:
		for x: float in [-0.75, 0.0, 0.75]:
			s.box(root, Vector3(x, -depth / 2, d / 2 - 0.76), Vector3(0.143, depth + 0.84, 0.16), "633720")
		for board: int in 5:
			s.box(root, Vector3(0, -depth + 0.19 + board * 0.382, d / 2 - 0.67),
				Vector3(2.37, 0.292, 0.12), "875335" if board % 2 else "683b28")
		var post := Vector3(side * (w / 2 - 0.28), 0.8, -0.94)
		s.box(root, post - Vector3.UP * 0.41, Vector3(0.115, 0.9, 0.115), "6c4630")
		var hook := post - Vector3.RIGHT * side * 0.68
		_span(root, post, hook, 0.086, "915d35")
		_span(root, post - Vector3.UP * 0.33, hook.lerp(post, 0.27), 0.067, "704029")
		_span(root, hook, hook - Vector3.UP * 0.64, 0.035, "bd8548")
		var lantern := hook - Vector3.UP * 0.79
		s.box(root, lantern, Vector3(0.25, 0.29, 0.25), "ffb969:glow")
		for y: float in [-0.16, 0.16]:
			s.box(root, lantern + Vector3.UP * y, Vector3(0.33, 0.048, 0.33), "4e3326")
		var lamp := OmniLight3D.new()
		lamp.position = lantern
		lamp.light_color = Color("ffb563")
		lamp.omni_range = 3.45
		lamp.set_meta("night_energy", 2.3)
		lamp.set_meta("day_energy", 0.0)
		root.add_child(lamp)
	else:
		_basket(root, Vector3(-0.36, 0.26, d / 2 - 0.21))
	# A pick stuck in the bank.
	var head := Vector3(side * w * 0.31, 0.19, d / 2 - 0.27)
	_span(root, head, head + Vector3(side * 0.25, 1.05, -0.45), 0.076, "975731")
	s.box(root, head, Vector3(0.52, 0.11, 0.115), "393740")
	s.box(root, head - Vector3.RIGHT * side * 0.25, Vector3(0.094, 0.12, 0.21), "a2a4a3:gloss")
	if lined:
		_lining(w, d, depth)


## The top of an older masonry passage, exposed as the bank is dug back.
## The last two courses step in to take the weight of the broken lintel.
func _lining(w: float, d: float, depth: float) -> void:
	var back := Vector3(w * 0.10, -depth, -d / 2 + 0.80)
	var course := (depth - 0.20) / 6.0
	var stone := ["394347", "40515a", "58676b", "64777b", "728080", "89908a"]
	s.box(root, back + Vector3.UP * (course * 3), Vector3(1.94, course * 6, 0.10), "10101b")
	for side: int in [-1, 1]:
		for row: int in 6:
			var inset := maxf(row - 3, 0) * 0.15
			var shift := Vector3(side * (1.01 - inset * 0.5), (row + 0.5) * course, 0.16)
			var face := rng.randf_range(0.50, 0.62)
			s.box(root, back + shift, Vector3(0.51 + inset, course - 0.021, face), Shapes.tinted(stone[row], rng))
			var edge := back + shift + Vector3(side * (0.173 + inset * 0.5), 0.06, face * 0.5)
			s.box(root, edge, Vector3(0.131, 0.144, 0.065), stone[row - 1 if row > 0 else 0])
	_lintel(back + Vector3(0, course * 6, 0.14), stone)
	for row: int in 3:
		for tile: int in 3:
			var step := Vector3((tile - 1) * 0.42, 0.04 * row, 0.29 + row * 0.43)
			s.box(root, back + step, Vector3(0.41, 0.15 + step.y * 2, 0.42), stone[(row + tile) % 3])
	# Braced shoring with a lopped end and three turns of rope at each joint.
	var stave := w / 2 - 0.77
	var joint := Vector3(stave, 0.85, -d / 2 + 0.77)
	_span(root, Vector3(stave, -depth, joint.z), joint, 0.17, "77422a")
	_span(root, joint - Vector3.UP * 0.78, joint + Vector3.BACK * 0.67, 0.108, "995832")
	s.box(root, joint + Vector3.BACK * 0.24, Vector3(0.19, 0.19, 1.12), "6e3924")
	for i: int in 3:
		s.box(root, joint - Vector3.UP * (0.094 + i * 0.051), Vector3(0.22, 0.037, 0.22), "c8985b")
	# The front support sheared at the bank, exposing the passage below.
	var stump := Vector3(stave, 0, -joint.z)
	s.box(root, stump - Vector3.UP * (depth * 0.5), Vector3(0.17, depth + 0.19, 0.17), "60381f")
	for i: int in 3:
		var splinter := 0.136 - i * 0.031
		s.box(root, stump + Vector3(i * 0.055 - 0.055, 0.08 + splinter * 0.5, 0), Vector3(0.054, splinter, 0.16), "c28650")
		s.box(root, joint + Vector3(0, i * 0.06 - 0.06, 0.78 + splinter * 0.5), Vector3(0.182, 0.06, splinter), "d39656")
	# Fragment of a painted beam on the lip. Islands of vermilion survive
	# under the cracked dark finish, down to the last exposed splinters.
	var log_at := Vector3(0.72, 0.22, d / 2 - 0.23)
	s.box(root, log_at - Vector3.UP * 0.20, Vector3(1.49, 0.29, 0.29), "885336")
	for i: int in 4:
		var offset := Vector3(i * 0.05, (i % 2) * 0.119, floori(i / 2.0) * 0.135)
		s.box(root, log_at + offset, Vector3(1.65 - i * 0.17, 0.126, 0.14), "5e3526" if i % 2 else "47251d")
	for i: int in 11:
		var x := rng.randf_range(-0.41, 0.56)
		s.box(root, log_at + Vector3(x, 0.181, 0.066), Vector3(rng.randf_range(0.05, 0.17), 0.016, 0.15), "a03925" if i % 3 else "bc6831")
	s.box(root, log_at + Vector3(0.23, 0.065, 0.07), Vector3(0.082, 0.27, 0.298), "ae8248")


## Earth clings to the broken backs of the capstones. What protrudes
## below them is a band of bronze held to the face by two old studs.
func _lintel(at: Vector3, stone: Array) -> void:
	s.box(root, at + Vector3.UP * 0.084, Vector3(2.65, 0.171, 0.69), stone[0])
	s.box(root, at + Vector3(0, 0.027, 0.36), Vector3(2.47, 0.059, 0.112), stone[3])
	s.box(root, at + Vector3(0, 0.125, 0.351), Vector3(2.49, 0.083, 0.055), "916338")
	for side: int in [-1, 1]:
		var pin := at + Vector3(side * 0.89, 0.111, 0.388)
		s.box(root, pin, Vector3(0.22, 0.19, 0.102), "427875")
		s.box(root, pin + Vector3.BACK * 0.054, Vector3(0.121, 0.106, 0.046), "d09951")
	var x := -1.30
	for i: int in 4:
		var width: float = [0.53, 1.07, 0.35, 0.65][i]
		var slab := at + Vector3(x + width * 0.5, 0.21, rng.randf_range(0.029, 0.102))
		s.box(root, slab, Vector3(width - 0.018, 0.107, 0.74), stone[2 + i % 3])
		s.box(root, slab + Vector3(0, 0.051, 0.27), Vector3(width - 0.083, 0.029, 0.12), stone[5])
		x += width
	for i: int in 20:
		var chip := Vector3(rng.randf_range(-1.22, 1.22), 0.27, rng.randf_range(-0.26, 0.021))
		s.box(root, at + chip, Vector3(0.18, rng.randf_range(0.08, 0.18), 0.19), ["805234", "b77b47", "485854"][i % 3])


## Throw the clay to one side of the heap. Offset the peak from the base
## and let the light-coloured spoil run down just one face.
func spoil(w: float, d: float, height: float, strata: Array, sherds: Array = []) -> void:
	var step := Vector3(w / 11, height / 13, d / 9)
	for i: int in range(-5, 6):
		for j: int in range(-4, 5):
			var tilt := Vector2((i + 0.84) / 6.4, (j - 0.77) / 5.0)
			var profile := 1.0 - tilt.length() + rng.randf_range(-0.086, 0.14)
			var rise := snappedf(clampf(profile, 0.0, 1.0), 1.0 / 13) * height
			if rise == 0.0:
				continue
			var cap := 2 if i > abs(j) * 0.63 + rng.randf_range(-1, 1) else 0
			var core := Vector3(i * step.x, rise / 2, j * step.z)
			s.box(root, core, Vector3(step.x, rise, step.z), Shapes.tinted(strata[cap + 1], rng, 0.068))
			s.box(root, core + Vector3.UP * rise / 2, Vector3(step.x, step.y, step.z), Shapes.tinted(strata[cap], rng, 0.096))

	if not sherds.is_empty():
		_pottery(w, d, height, sherds)


## A painted pot shattered in the dig. Its foot is still embedded in
## the heap. Rings open towards the missing part of the shoulder.
func _pottery(w: float, d: float, height: float, clay: Array) -> void:
	var middle := Vector3(-w * 0.15, height * 0.75, d * 0.09)
	var turn := Basis.from_euler(Vector3(-0.13, 0.6, -0.38))
	for tier: int in 5:
		var radius: float = [0.27, 0.35, 0.37, 0.29, 0.26][tier]
		for i: int in range(tier, 14 - tier):
			var angle := TAU * i / 14.0
			var p := middle + turn * Vector3(radius * sin(angle), tier * 0.113, radius * cos(angle))
			var hue: String = clay[1 if tier == 2 else (2 if tier == 4 or (tier == 1 and i % 3 == 1) else 0)]
			var size := Vector3(radius * 0.44, 0.119, 0.073)
			s.tilted_box(root, p, size, hue, (turn * Basis(Vector3.UP, angle)).get_euler())
	for i: int in 14:
		var angle := rng.randf_range(-1.7, 1.7)
		var at := Vector3(-w * rng.randf_range(0.39, 0.66), 0.075, d * rng.randf_range(-0.6, 0.55))
		var tilt := Vector3(rng.randf_range(-0.21, 0.21), angle, rng.randf_range(-0.19, 0.19))
		s.tilted_box(root, at, Vector3(0.185, 0.059, 0.138), clay[i % 3], tilt)
		if i % 3 == 0:
			s.tilted_box(root, at + Basis.from_euler(tilt).y * 0.035, Vector3(0.171, 0.018, 0.042), clay[1], tilt)


## A tipped pannier and the spoil that spilled out when the pole snapped.
func dropped(strata: Array) -> void:
	var tipped := Node3D.new()
	tipped.position = Vector3(-0.1, 0.321, -0.05)
	tipped.rotation = Vector3(0, 0.52, 1.54)
	root.add_child(tipped)
	_basket(tipped, Vector3.ZERO)
	for k: int in 16:
		var at := Vector3(rng.randf_range(-0.73, 0.14), 0.045, rng.randf_range(0.03, 0.57))
		s.box(root, at, Vector3(0.124, rng.randf_range(0.08, 0.18), 0.117), strata[k % 4])


func yoke(strata: Array, broken: bool) -> void:
	# Lash both sides of the basket to each end. A snapped beam lies open in a V.
	for side: float in [-1.0, 1.0]:
		var tub := Vector3(0.0, 0.22, side * 0.75)
		_basket(root, tub)
		for k: int in 9:
			var lump := tub + Vector3((k % 3 - 1) * 0.159, 0.143 + 0.043 * sin(k), (floori(k / 3.0) - 1) * 0.157)
			s.box(root, lump, Vector3(0.17, 0.138, 0.165), strata[k % 4])
		var end := tub + Vector3(0.0, 0.39 if broken else 0.55, 0.0)
		for line: float in [-1.0, 1.0]:
			_span(root, tub + Vector3(line * 0.3, 0.16, 0.0), end, 0.029, "c58947")
		var centre := Vector3(side * 0.19, 0.08, 0.0) if broken else Vector3(0, 0.76, 0)
		_span(root, centre, end.lerp(centre, -0.21), 0.083, "764028")
		for turn: int in 3:
			s.box(root, end.lerp(centre, turn * 0.054), Vector3(0.11, 0.11, 0.042), "e7ae57")


func _basket(into: Node3D, at: Vector3) -> void:
	s.box(into, at - Vector3.UP * 0.164, Vector3(0.44, 0.066, 0.44), "6b4129")
	for layer: int in 5:
		var width := 0.226 + 0.019 * layer
		var centre := at + Vector3.UP * (layer - 2) * 0.078
		for side: float in [-1.0, 1.0]:
			var hue := "bd7b3d" if layer % 2 else "e0a65b"
			s.box(into, centre + Vector3.RIGHT * width * side, Vector3(0.061, 0.083, width * 2), hue)
			s.box(into, centre + Vector3.BACK * width * side, Vector3(width * 2, 0.083, 0.061), hue)
	for x: float in [-0.19, 0.19]:
		for side: float in [-1.0, 1.0]:
			_span(into, at + Vector3(x, 0.21, 0.34 * side), at + Vector3(x, -0.2, 0.25 * side), 0.045, "764126")


## One moving rig. The handle, pay-out of the rope and tipping of the payload
## all follow the same drum. At the lip the sling swings between the posts
## towards the open side, then the basket tips on its two suspension pins.
class Hoist extends RefCounted:
	const CRANK := Vector3(-0.84, -0.166, 0)
	var drum := Node3D.new()
	var pivot := Node3D.new()
	var cord := Node3D.new()
	var sling := Node3D.new()
	var basket := Node3D.new()
	var payload := Node3D.new()
	var dust: Node3D

	func pose(time: float, breeze: float) -> Vector3:
		var t := fposmod(time + 0.43 * sin(time * 0.87), 9.7)
		var lift := smoothstep(0.0, 4.3, t) - smoothstep(6.18, 8.96, t)
		var swing := smoothstep(4.04, 4.69, t) - smoothstep(5.57, 6.17, t)
		var tip := smoothstep(4.5, 5.02, t) - smoothstep(5.32, 5.76, t)
		var travel := (pivot.position.y - 0.67) * lift
		drum.rotation.x = -travel / 0.143
		pivot.rotation = Vector3(-0.256 * swing, 0, 0.023 * sin(time * 3.4) * breeze)
		var length := pivot.position.y + 0.64 - travel
		cord.position.y = -length / 2
		cord.scale.y = length
		sling.position.y = -length
		basket.rotation.x = tip * 1.88
		payload.visible = t < 4.91 or t > 9.43
		dust.visible = t >= 4.86 and t < 5.74
		if dust.visible:
			for i: int in dust.get_child_count():
				var grain := dust.get_child(i) as Node3D
				var age := clampf((t - 4.86 - 0.024 * i) / (0.41 + 0.056 * (i % 4)), 0.0, 1.0)
				grain.visible = age > 0 and age < 1
				grain.position = Vector3(0.22 * sin(i * 2.4) + breeze * age * 0.14, 0.86 - 0.76 * age * age, 0.91 + 0.24 * age)
				grain.scale = Vector3.ONE * (1.0 - smoothstep(0.83, 1.0, age))
		return drum.transform * CRANK


## The brake holds a full basket above the lip. Only the suspended
## end moves in the wind, with the sling, the pot sherd and the clay.
func _suspend(rig: Hoist) -> void:
	var slack := rig.pivot.position.y * 0.34
	rig.cord.position.y = -slack * 0.5
	rig.cord.scale.y = slack
	rig.sling.position.y = -slack
	rig.sling.scale = Vector3(1.16, 1, 1.16)
	# A pin through the drum's cheek, wedged against its support.
	s.box(rig.drum, Vector3(0.275, 0, 0), Vector3(0.062, 0.46, 0.46), "472722")
	s.box(rig.drum, Vector3(0.355, -0.17, 0.132), Vector3(0.31, 0.064, 0.07), "b38042")
	for i: int in 9:
		var clay := Vector3((i % 3 - 1) * 0.174, 0.18 + 0.04 * sin(i), (floori(i / 3.0) - 1) * 0.174)
		s.box(rig.payload, clay, Vector3(0.175, 0.165, 0.175), "ddd0af" if i % 3 else "978470")
	# Slip and red paint on one broken piece of the rim.
	for i: int in 4:
		var sherd := Vector3(0.10 - i * 0.076, 0.32 - i * 0.021, 0.13 - i * 0.037)
		s.box(rig.payload, sherd, Vector3(0.084, 0.22, 0.077), "a84926")
		s.box(rig.payload, sherd + Vector3(0, 0.045, 0.008), Vector3(0.085, 0.042, 0.097), "eabc77")


func hoist(w: float, d: float, h: float, wood: Array, suspended: bool = false) -> Hoist:
	var rig := Hoist.new()
	# Leave a clear square down the middle of the shored shaft.
	s.box(root, Vector3(0, -1.55, 0), Vector3(w, 0.1, d), "1d1415")
	for side: float in [-1.0, 1.0]:
		for j: int in 7:
			var y := 0.005 - j * 0.234
			var plank: String = wood[j % wood.size()] if j < 3 else "402522"
			s.box(root, Vector3((w / 2 - 0.26) * side, y, 0), Vector3(0.50, 0.24, d), plank)
			s.box(root, Vector3(0, y, (d / 2 - 0.25) * side), Vector3(w - 0.97, 0.24, 0.48), plank)
		for plank: int in 2:
			var tone := "a36b3d" if plank else "815030"
			s.box(root, Vector3((w / 2 - 0.13 - plank * 0.255) * side, 0.134, 0), Vector3(0.243, 0.052, d), tone)
			s.box(root, Vector3(0, 0.134, (d / 2 - 0.13 - plank * 0.255) * side), Vector3(w - 1.03, 0.052, 0.24), tone)
		var foot := Vector3(w * 0.37 * side, 0, 0.06)
		var top := Vector3(w * 0.31 * side, h, 0.06)
		_span(root, foot, top, 0.157, wood[0])
		_span(root, Vector3(foot.x, 0, d * 0.45), foot.lerp(top, 0.46), 0.12, wood[1])
		s.box(root, foot + Vector3.UP * 0.33, Vector3(0.215, 0.25, 0.212), "302b29")
		s.box(root, foot + Vector3.UP * 0.39, Vector3(0.228, 0.05, 0.227), "936641")
		for j: int in 3:
			s.box(root, top - Vector3.UP * (0.11 + 0.068 * j), Vector3(0.214, 0.05, 0.214), "d49954")
			s.box(root, foot.lerp(top, 0.45 + j * 0.014), Vector3(0.214, 0.035, 0.223), "bf8744")
	s.box(root, Vector3(0, h - 0.13, 0.046), Vector3(w * 0.93, 0.19, 0.225), wood[2])
	for x: float in [-0.38, 0.38]:
		s.box(root, Vector3(x, 0.54, -0.344), Vector3(0.118, 1.08, 0.126), wood[1])
		s.box(root, Vector3(x, 1.01, -0.344), Vector3(0.154, 0.084, 0.161), "433431")
	rig.drum.name = "HoistDrum"
	rig.drum.position = Vector3(0, 1.082, -0.344)
	root.add_child(rig.drum)
	s.box(rig.drum, Vector3.ZERO, Vector3(1.17, 0.125, 0.125), wood[0])
	s.box(rig.drum, Vector3(-0.57, -0.08, 0), Vector3(0.08, 0.248, 0.088), "b87a40")
	s.box(rig.drum, Vector3(-0.72, -0.166, 0), Vector3(0.37, 0.076, 0.076), "ce9343")
	for k: int in range(-3, 4):
		s.tilted_box(rig.drum, Vector3(0.075 * k, 0, 0), Vector3(0.075, 0.247, 0.247),
			"e8b15c" if k % 2 else "ad7340", Vector3(k * 0.25, 0, 0))
	rig.pivot.position = Vector3(0, h - 0.39, 0.136)
	root.add_child(rig.pivot)
	s.box(root, rig.pivot.position - Vector3.BACK * 0.15, Vector3(0.157, 0.33, 0.32), "32282a")
	_span(root, rig.drum.position - Vector3.BACK * 0.137, rig.pivot.position - Vector3.BACK * 0.3, 0.05, "d59c54")
	rig.pivot.add_child(rig.cord)
	s.box(rig.cord, Vector3.ZERO, Vector3(0.046, 1, 0.046), "f1c178")
	rig.pivot.add_child(rig.sling)
	rig.basket.name = "SoilBasket"
	rig.basket.position = Vector3.DOWN * 0.59
	rig.sling.add_child(rig.basket)
	s.box(rig.sling, Vector3.ZERO, Vector3(0.14, 0.154, 0.14), "714128")
	s.box(rig.sling, Vector3(0, -0.13, 0), Vector3(0.782, 0.061, 0.08), "84542c")
	for side: float in [-1.0, 1.0]:
		var pin := rig.basket.position + Vector3.RIGHT * side * 0.36
		var end := Vector3(pin.x, -0.13, 0)
		s.box(rig.sling, pin, Vector3(0.17, 0.075, 0.075), "6c4026")
		_span(rig.sling, Vector3.ZERO, end, 0.041, "d99e50")
		_span(rig.sling, end, pin, 0.044, "d99e50")
	_basket(rig.basket, Vector3.ZERO)
	rig.basket.add_child(rig.payload)
	if suspended:
		_suspend(rig)
		return rig
	for i: int in 9:
		var at := Vector3((i % 3 - 1) * 0.17, 0.15 + 0.059 * sin(i), (floori(i / 3.0) - 1) * 0.17)
		s.box(rig.payload, at, Vector3(0.18, 0.17, 0.18), "ac8459" if i % 3 else "ddd0ae")
	rig.dust = Node3D.new()
	rig.dust.name = "ShaftDust"
	root.add_child(rig.dust)
	for i: int in 10:
		var grain := Node3D.new()
		rig.dust.add_child(grain)
		s.box(grain, Vector3.ZERO, Vector3.ONE * (0.05 + (i % 3) * 0.026), "d8bd86" if i % 2 else "9c6a44")
	rig.pose(0, 0)
	return rig
