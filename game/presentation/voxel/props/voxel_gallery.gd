extends RefCounted

## Small courtyard structures. Each piece is drawn in its local frame, with
## the positive Z side facing out from the wall.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
var _s: Shapes
var _root: Node3D
var _data: Dictionary
var _rng: RandomNumberGenerator


func _init(shapes: Shapes, parent: Node3D, data: Dictionary) -> void:
	_s = shapes
	_root = parent
	_data = data
	_rng = Shapes.spot_rng(parent.position, 271)


func _box(at: Vector3, size: Vector3, color: String) -> void:
	_s.box(_root, at, size, color)


## An open well. Keep the lip inside the stair trigger. The two sides next
## to the surviving upright are scored where the hauling rope ran over them.
func shaft(w: float, d: float) -> void:
	var stone: Array = _data["stone"]
	var half := minf(w, d) * 0.5
	var wood := String(_data["wood"])
	_box(Vector3(0, -1.16, 0), Vector3(w, 0.1, d), "0c0d17")
	for side: int in 4:
		var turn := Basis(Vector3.UP, side * PI / 2)
		var across := turn.x.abs()
		var deep := turn.z.abs()
		for row: int in 8:
			var level := 0.32 - row * 0.19
			var reach := half - 0.102
			for part: int in 3:
				var block := reach * 2 / 3
				var p := turn * Vector3(-half + block * (part + 0.5), level, reach)
				var tone := Color(stone[(row + side * 2 + part) % stone.size()]).darkened(clampf(0.1 + row * 0.127, 0, 0.94))
				_box(p, across * (block - 0.006) + deep * 0.204 + Vector3.UP * 0.188, tone.to_html(false))
		# The dark bed under the cap shows only in the grooves.
		_box(turn * Vector3(-0.12, 0.42, half - 0.12), across * (2 * half - 0.24) + deep * 0.24 + Vector3.UP * 0.07, "414449")
		var length := (half * 2 - 0.24) / 18
		for i: int in 18:
			var worn := side % 2 == 0 and i in [6, 7, 11, 14]
			var height := 0.038 if worn else 0.12 + (i / 5 % 2) * 0.012
			var p := turn * Vector3(-half + length * (i + 0.5), 0.445 + height * 0.5, half - 0.12)
			_box(p, across * (length - (0.008 if i % 6 == 0 else 0.0)) + deep * 0.25 + Vector3.UP * height,
				"919389" if worn else String(stone[(side + i / 6) % stone.size()]))
			if _rng.randf() < 0.29:
				_box(p + deep * 0.008 + Vector3.UP * (height / 2), across * 0.058 + deep * 0.112 + Vector3.UP * 0.012, "78835c")
		var corner := half - 0.31
		_box(turn * Vector3(corner, 0.23, corner), Vector3(0.23, 0.52, 0.23), "52585b")
	for i: int in 5:
		var p := Vector3(0.01, 0.31 - i * 0.3, 0.34 - half)
		var iron := "918979" if i < 2 else "3a322e"
		_box(p, Vector3(0.54, 0.052, 0.064), iron)
		for x: float in [-0.24, 0.24]:
			_box(p + Vector3(x, 0, -0.084), Vector3(0.056, 0.052, 0.17), iron)
		if i < 2:
			_box(p + Vector3(0, 0.028, 0.013), Vector3(0.36, 0.008, 0.042), "e5d5b3:gloss")
	var post := Vector3(0.145 - half, 0, 0.135 - half)
	_box(post + Vector3.UP * 0.97, Vector3(0.218, 1.48, 0.205), wood)
	for x: int in 5:
		var end := 1.696 + _rng.randf_range(0.0, 0.169)
		_box(post + Vector3((x - 2) * 0.042, end - 0.098, 0), Vector3(0.04, 0.196, 0.188), "916541")
	for y: float in [0.62, 1.37]:
		_box(post + Vector3.UP * y, Vector3(0.239, 0.09, 0.23), "4d4034")
	_box(post + Vector3(0, 1.51, 0), Vector3(0.224, 0.098, 0.105), "281f21")


## A torn sheet leaves jagged strips along its top glue line. The strips
## move separately from the muntins, which stay rigid against the wall.
func window(w: float, ambience: VoxelAmbience) -> void:
	var wood := String(_data["frame"])
	var paper := Color(_data["paper"])
	var tear := float(_data["torn"])
	var count := maxi(2, roundi(w / 1.12))
	var pitch := (w - 0.13) / count
	const BASE := 0.88
	const RISE := 1.76
	var center := BASE + RISE / 2
	_box(Vector3(0, center, 0.046), Vector3(w, RISE + 0.28, 0.105), wood)
	_box(Vector3(0, center, 0.118), Vector3(w - 0.15, RISE, 0.055), "312c2e" if tear > 0.0 else "826851")
	for i: int in count:
		var left := i * pitch - (w - 0.13) * 0.5
		var x := left + pitch / 2
		var tint := paper.darkened(_rng.randf_range(0.0, 0.19))
		var hole := _rng.randf() < tear
		var bite := _rng.randi_range(2, 5)
		for j: int in 7:
			var gap := maxi(0, 5 - absi(j - bite) * 2 + _rng.randi_range(-1, 1)) if hole else 0
			var top := (2 + _rng.randi_range(0, 2)) * RISE / 10 if gap > 0 else RISE
			var strip := left + (j + 0.5) * pitch / 7
			var lower := RISE - top - RISE * gap / 10
			_box(Vector3(strip, BASE + RISE - top / 2, 0.152), Vector3(pitch / 7.0, top, 0.019), tint.to_html(false))
			if lower > 0.01:
				_box(Vector3(strip, BASE + lower / 2, 0.152), Vector3(pitch / 7.0, lower, 0.019), tint.darkened(0.08).to_html(false))
			if gap > 1 and j % 2 == 1:
				var flap := Node3D.new()
				flap.name = "LoosePaper"
				_root.add_child(flap)
				flap.position = Vector3(strip, BASE + RISE - top, 0.192)
				var hang := _rng.randf_range(0.125, 0.33)
				_s.box(flap, Vector3(0, -hang / 2, 0.04), Vector3(pitch * 0.119, hang, 0.024), paper.to_html(false))
				_s.box(flap, Vector3(0.027, -hang, 0.05), Vector3(0.05, 0.078, 0.019), tint.to_html(false))
				if ambience != null:
					ambience.sway(flap, _rng.randf() * TAU, _rng.randf_range(0.14, 0.33))
		for side: int in [-1, 1]:
			var post := x + side * (pitch * 0.5 - 0.033)
			_box(Vector3(post, center, 0.188), Vector3(0.061, RISE + 0.11, 0.114), wood)
			for y: float in [BASE + 0.11, BASE + RISE - 0.11]:
				_box(Vector3(post, y, 0.25), Vector3(0.062, 0.073, 0.024), "b4884f")
		for j: int in 3:
			var keep := not hole or _rng.randf() > 0.36
			var high := RISE if keep else RISE * 0.29
			_box(Vector3(x + (j - 1) * pitch / 4, BASE + high / 2, 0.175), Vector3(0.038, high, 0.034), "684032")
		for ratio: float in [0.12, 0.24, 0.76, 0.88]:
			_box(Vector3(x, BASE + RISE * ratio, 0.182), Vector3(pitch - 0.07, 0.039, 0.043), wood)
	for y: float in [BASE - 0.071, BASE + RISE + 0.071]:
		_box(Vector3(0, y, 0.18), Vector3(w + 0.1, 0.14, 0.246), wood)
		_box(Vector3(0, y + 0.076, 0.226), Vector3(w + 0.17, 0.048, 0.261), "a67653")
	if tear == 0.0:
		# The intact inner sashes still have a pair of neatly tied cotton drapes.
		_box(Vector3(0, 2.93, 0.36), Vector3(w + 0.58, 0.055, 0.055), "533025")
		for side: int in [-1, 1]:
			var edge := (w * 0.5 + 0.12) * side
			_box(Vector3(edge + 0.18 * side, 2.93, 0.36), Vector3.ONE * 0.117, "bc8544")
			for fold: int in 6:
				var shade := String(["35555a", "4b7271", "6d8f82"][fold % 3])
				var z := 0.36 + (fold % 3) * 0.033 + fold * 0.004
				for j: int in 19:
					var spread := absf(j - 12) / 12.0
					var x := edge - side * (fold * (0.032 + 0.126 * spread * spread) - 0.04)
					var hem := j in [12, 17] or j == 2 and fold % 2 == 0
					_box(Vector3(x, 2.89 - j * 0.122, z), Vector3(0.17, 0.122, 0.047), "ccaa68" if hem else shade)
			_box(Vector3(edge - side * 0.162, 1.267, 0.483), Vector3(0.051, 0.31, 0.05), "c59662")
			_box(Vector3(edge - side * 0.162, 1.083, 0.483), Vector3(0.084, 0.147, 0.078), "98412c")
	else:
		# Faded paint in squares below the paper, with patches of bare wood.
		for i: int in count:
			var x := (i - (count - 1) * 0.5) * pitch
			_box(Vector3(x, 0.455, 0.083), Vector3(pitch - 0.04, 0.567, 0.165), "813d2e")
			_box(Vector3(x, 0.439, 0.168), Vector3(pitch - 0.19, 0.431, 0.026), "613126")
			_box(Vector3(x, 0.427, 0.181), Vector3(pitch - 0.27, 0.344, 0.017), "944733")
			for j: int in 5:
				_box(Vector3(x + _rng.randf_range(-0.28, 0.28), _rng.randf_range(0.28, 0.452), 0.193), Vector3(0.086, 0.053, 0.02), "b28159")


## The rafter tails carry a single sloping roof. Breaks run downhill across
## several courses, exposing the battens and the ends of the previous row.
func eaves(w: float, d: float) -> void:
	var tiles: Array = _data["tiles"]
	var battens := String(_data["battens"])
	var moss := String(_data["moss"])
	var width := maxi(4, roundi(w / 0.32))
	var depth := maxi(3, roundi(d / 0.28))
	var pitch := w / width
	var step := d / depth
	var wear := float(_data["wear"])
	var damage := _rng.randi_range(3, width - 2) if width > 5 else 1
	var rise := 0.101
	for i: int in depth:
		var y := (depth - 1 - i) * rise
		var z := -d * 0.5 + step * (i + 0.5)
		_box(Vector3(0, y - 0.196, z), Vector3(w - 0.22, 0.112, step * 0.45), battens)
	for i: int in width:
		var x := -w / 2 + (i + 0.5) * pitch
		var lost := maxf(0.0, 3.8 - absf(i - damage) * 0.82) * wear
		var short := floori(lost + _rng.randf() * wear)
		var end := depth - short
		var shade := String(tiles[_rng.randi() % tiles.size()])
		if i % 2 == 0:
			var gap := step * maxf(0.0, short - 1)
			var length := d - gap - 0.15
			var y := (depth - 1) * rise * 0.5 - 0.312 + gap * 0.18
			_s.tilted_box(_root, Vector3(x, y, -gap / 2), Vector3(0.153, 0.167, length * 1.056), battens, Vector3(atan2(rise, step), 0, 0))
			_box(Vector3(x, -0.314 + gap * 0.36, d / 2 - gap - 0.078), Vector3(0.145, 0.148, 0.064), "b08158")
		for j: int in end:
			var y := (depth - 1 - j) * rise
			var z := -d * 0.5 + (j + 0.5) * step
			var color := Color(shade).lightened(_rng.randf_range(0, 0.065)).to_html(false)
			_box(Vector3(x, y - 0.041, z), Vector3(pitch + 0.002, 0.16, step + 0.02), color)
			_box(Vector3(x - pitch * 0.42, y + 0.064, z + 0.021), Vector3(pitch * 0.33, 0.088, step + 0.058), shade)
			if _rng.randf() < 0.068 + lost * 0.12:
				for bit: int in _rng.randi_range(2, 6):
					_box(Vector3(x + _rng.randf_range(-0.105, 0.065), y + 0.043, z + _rng.randf_range(-0.09, 0.089)),
						Vector3(0.097, _rng.randf_range(0.018, 0.094), 0.114), moss if bit % 3 else "99954b")
		if short == 0:
			_box(Vector3(x - pitch * 0.42, -0.016, d / 2 + 0.065), Vector3(0.17, 0.189, 0.069), shade)
			_box(Vector3(x - pitch * 0.42, -0.018, d / 2 + 0.104), Vector3(0.082, 0.073, 0.013), "ab8554")
	_box(Vector3(0, (depth - 1) * rise + 0.109, -d / 2), Vector3(w + 0.089, 0.173, 0.3), String(tiles[0]))
	_box(Vector3(0, (depth - 1) * rise + 0.227, -d / 2), Vector3(w + 0.114, 0.089, 0.19), String(tiles[1]))
	_box(Vector3(0, -0.4, d * 0.19), Vector3(w - 0.17, 0.24, 0.19), "57342b")
	for k: int in 3:
		var x := (k - 1) * w * 0.4
		for tier: int in 3:
			_box(Vector3(x, -0.82 + tier * 0.134, 0.11 + tier * 0.065), Vector3(0.245 + tier * 0.21, 0.14, 0.556 + tier * 0.14), "506254" if tier == 1 else "864533")
			_box(Vector3(x, -0.807 + tier * 0.134, 0.403 + tier * 0.132), Vector3(0.102, 0.074, 0.032), "b5834a")


## A sapling rooted in the joint between a wall and its steps.
func shoot(ambience: VoxelAmbience) -> void:
	var leaves: Array = _data["leaves"]
	var height := float(_data["height"])
	var wood := String(_data["stem"])
	var tip := Vector3.ZERO
	for i: int in 9:
		var end := tip + Vector3(_rng.randf_range(-0.14, 0.17), height / 9, _rng.randf_range(0.014, 0.133))
		_branch(tip, end, 0.138 - i * 0.011, wood)
		tip = end
		if i < 2:
			continue
		var far := tip + Vector3((-1 if i % 2 == 0 else 1) * height * _rng.randf_range(0.14, 0.39), height * 0.081, _rng.randf_range(0.04, 0.49))
		var elbow := tip.lerp(far, 0.55) - Vector3.UP * 0.112
		_branch(tip, elbow, 0.064, wood)
		_branch(elbow, far, 0.043, wood)
		var spray := Node3D.new()
		_root.add_child(spray)
		spray.position = far
		var radius := height * _rng.randf_range(0.087, 0.172)
		for j: int in 18:
			var at := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.27, 0.29), _rng.randf_range(-0.85, 0.87)) * radius
			at.y -= at.length_squared() * 0.44
			var index := clampi(roundi(at.y * 6 + _rng.randf_range(0.8, 2.4)), 0, leaves.size() - 1)
			_s.box(spray, at, Vector3(0.14, 0.09, 0.137) * _rng.randf_range(0.64, 1.52), String(leaves[index]))
		ambience.sway(spray, _rng.randf_range(0, TAU), 0.12)


func _branch(a: Vector3, b: Vector3, width: float, wood: String) -> void:
	var count := maxi(2, ceili(a.distance_to(b) / width))
	for i: int in count:
		var p := a.lerp(b, float(i) / count)
		_box(p, Vector3.ONE * width * 1.14, wood)
