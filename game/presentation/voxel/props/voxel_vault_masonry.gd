extends RefCounted

## Brickwork in local coordinates. +Z faces the open space, y=0 is the floor.
## Arches are stepped courses, with individual projecting headers and a stone key.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const CandleMoth = preload("res://presentation/voxel/props/voxel_candle_moth.gd")
var _s: Shapes
var _root: Node3D
var _look: Dictionary
var _rng: RandomNumberGenerator
var _stones: Array


func _init(shapes: Shapes, parent: Node3D, data: Dictionary) -> void:
	_s = shapes
	_root = parent
	_look = data
	_rng = Shapes.spot_rng(parent.position, int(data.get("seed", 137)))
	_stones = data.get("colors", ["53585b", "465255", "686a66", "686566", "4a5353", "655659"])


func _pick() -> String:
	return String(_stones[_rng.randi_range(0, _stones.size() - 1)])


func _box(at: Vector3, size: Vector3, tint: String) -> void:
	_s.box(_root, at, size, tint)


## Fine root hairs, salts and little clusters of wet moss in the joints.
func _fringe(at: Vector3, length: float, green: bool) -> void:
	var stain := "516139" if green else "67503c"
	for j: int in _rng.randi_range(3, 7):
		var tip := at + Vector3(_rng.randf_range(-0.19, 0.19), 0, _rng.randf_range(-0.04, 0.04))
		var step := _rng.randf_range(0.025, length * 0.23)
		for k: int in _rng.randi_range(2, 5):
			var width := 0.075 if green else 0.026
			_box(tip - Vector3.UP * step / 2, Vector3(width, step + 0.013, width), stain)
			tip += Vector3(_rng.randf_range(-0.018, 0.018), -step, 0.008)
			if green and _rng.randf() < 0.64:
				_box(tip, Vector3(0.104, 0.05, 0.084), "718548:gloss")


func arch(w: float, d: float) -> void:
	_root.name = "BrickArch"
	var spring := float(_look.get("spring", 1.82))
	var half := float(_look.get("opening", 2.0)) / 2
	var rise := float(_look.get("rise", 1.08))
	var span := w * 0.5 - half
	var count := maxi(4, roundi(spring / 0.195))
	for sign_x: int in [-1, 1]:
		var post := Vector3((half + span * 0.5) * sign_x, 0, 0)
		for row: int in count:
			var h := spring / count
			var tone := _pick()
			if row < 2:
				tone = Color(tone).darkened(0.28).to_html(false) + ":gloss"
			_box(post + Vector3.UP * (row + 0.5) * h, Vector3(span, h - 0.008, d + _rng.randf_range(0, 0.094)), tone)
		for y: float in [0.25, spring - 0.105]:
			_box(post + Vector3.UP * y, Vector3(span + 0.104, 0.187, d + 0.28), "827665")
			_box(post + Vector3.UP * (y + 0.103), Vector3(span + 0.135, 0.046, d + 0.31), "a4997f")
		# The horizontal reach grows towards the crown.
		var last := half
		for level: int in 7:
			var f := (level + 1) / 7.0
			var edge := maxf(0.112, half * sqrt(1.0 - f * f))
			var y := spring + level * rise / 7.0
			var width := half + span - edge
			_box(Vector3(sign_x * (edge + width / 2), y + rise / 14, 0), Vector3(width, rise / 7.0, d), _pick())
			for face: int in [-1, 1]:
				var trim := last - edge + 0.337
				var boss := Vector3(sign_x * (edge + trim / 2), y + rise / 14, face * (d / 2 + 0.068))
				_box(boss, Vector3(trim, rise / 7.0, 0.17), _pick())
				_box(boss + Vector3(sign_x * (trim / 2 + 0.066), 0, 0), Vector3(0.117, rise / 7.0, 0.106), "94856e")
			last = edge
	_box(Vector3(0, spring + rise, 0), Vector3(0.29, 0.39, d + 0.392), "b8a286")
	for i: int in 11:
		var cap := Vector3((i - 5) * w / 11, spring + rise + 0.16 - 0.022 * absi(i - 5), 0)
		for course: int in 5:
			var z := (course - 2) * (d + 0.122) / 5.0
			var seat := cap + Vector3(0, _rng.randf_range(-0.02, 0.025), z)
			_box(seat, Vector3(w / 11 - 0.013, 0.3, (d + 0.122) / 5 - 0.012), _pick())
			if _rng.randf() < 0.3:
				var moss := seat + Vector3(0.067, 0.151, 0.046)
				_box(moss, Vector3(0.161, 0.024, 0.078), "737443" if i % 2 == 0 else "8c7b58")
		if _rng.randf() < 0.47:
			_fringe(cap + Vector3(0, 0.13, d * 0.5 + 0.082), 0.65, i % 3 != 0)


## The surviving haunch of a barrel vault. Course by course the arch reaches
## further in from the side wall. Breaks in the top rows expose the bond.
func haunch(w: float, d: float) -> void:
	_s.compact[_root] = true
	var spring := float(_look.get("spring", 2.06))
	var rise := float(_look.get("rise", 1.98))
	var courses := 10
	var count := maxi(3, roundi(w / 0.59))
	var pitch := w / count
	var pier := float(_look.get("pier", 0.53))
	# Across the bay, only the strengthened strip of a ruined vault survives
	# to its full reach. Its neighbours break away at different courses.
	var rib := -1
	if count >= 5 and _look.has("rib"):
		rib = clampi(roundi(float(_look["rib"]) * (count - 1)), 2, count - 3)
	for i: int in count:
		var x := (i + 0.5) * pitch - w / 2
		var pillar := i == 0 or i == count - 1
		var stagger := 0 if pillar else _rng.randi_range(0, 1)
		var bound := rib >= 0 and absi(i - rib) <= 1
		if rib >= 0:
			stagger = 0 if bound else mini(5, absi(i - rib) + _rng.randi_range(-2, 0))
		var ledge := pier if pillar else 0.13
		for row: int in 11:
			var h := spring / 11
			var t := _pick()
			if row < 2 or _rng.randf() < 0.18:
				t = Color(t).darkened(0.29).to_html(false) + ":gloss"
			var depth := ledge + _rng.randf_range(-0.027, 0.038)
			_box(Vector3(x, (row + 0.5) * h, depth / 2), Vector3(pitch - 0.009, h - 0.008, depth), t)
		for j: int in [0, 1]:
			_box(Vector3(x, 0.21 if j == 0 else spring, ledge / 2), Vector3(pitch, 0.218, ledge + 0.196), _pick())
		if i % 3 == 0:
			_fringe(Vector3(x, spring + 0.058, ledge + 0.1), 0.87, true)
		var reach := 0.0
		var y := spring
		for row: int in courses - stagger:
			var theta := (row + 1.0) * PI / (2 * courses)
			var last := reach
			reach = ledge + d * (1.0 - cos(theta))
			var crown := spring + rise * sin(theta)
			var thickness := 0.48 if bound else (0.41 if pillar else 0.28)
			var tile := Vector3(x, y + thickness / 2, (reach + last) / 2)
			var width := reach - last + 0.042
			var h := crown - y + thickness
			var tone := _pick() if not pillar else "705446"
			if bound and i != rib:
				tone = "664238" if row % 3 else "84503c"
			_box(tile + Vector3.UP * (crown - y) / 2, Vector3(pitch - 0.009, h, width), tone)
			# Lime crust, isolated on the upward faces. Retain the curved
			# silhouette on the exposed side of the arch as well as below it.
			var cap := Vector3(x, crown + thickness, tile.z)
			if bound and i != rib:
				var trim := "926c4b" if row % 3 else "684338"
				_box(cap, Vector3(pitch + 0.011, 0.091, width), trim)
				_box(cap + Vector3.UP * 0.052, Vector3(pitch * 0.67, 0.082, width - 0.026), tone)
				if row > 4 and _rng.randf() < 0.68:
					var flake := cap + Vector3(_rng.randf_range(-0.16, 0.16), 0.099, 0)
					_box(flake, Vector3(0.244, 0.032, width * 0.43), "6e6a47")
					_box(flake + Vector3(0.04, 0.019, 0.061), Vector3(0.169, 0.035, 0.126), "758043")
			elif pillar:
				_box(cap, Vector3(pitch + 0.015, 0.096, width), "837157" if row % 3 else "6e6455")
			elif _rng.randf() < 0.39:
				_box(cap, Vector3(pitch * 0.5, 0.024, width * 0.63), "656948" if i % 2 else "797369")
			if row > 4 and _rng.randf() < 0.17:
				_fringe(Vector3(x, y + 0.048, reach), 0.91, i % 2 == 0)
			y = crown
		if bound and i == rib:
			_bind_rib(Vector3(x, y + 0.48, reach), pitch)
		elif rib >= 0 and stagger >= 2:
			var scar := Vector3(x, y, reach)
			_box(scar + Vector3(0, 0.092, 0.055), Vector3(pitch * 0.72, 0.178, 0.122), "85705b")
			_fringe(scar + Vector3(0, 0.041, 0.088), _rng.randf_range(0.43, 1.57), i % 3 == 0)


## Red brick bands terminate in a riveted bronze cramp. The patina remains
## in the recesses, with a few bright facets on the tips of the fasteners.
func _bind_rib(edge: Vector3, pitch: float) -> void:
	var green := "42665e:gloss"
	var metal := "947042:gloss"
	var band := pitch * 3.0
	_box(edge + Vector3(0, 0.099, -0.22), Vector3(band + 0.083, 0.128, 0.466), "473c31")
	_box(edge + Vector3(0, 0.168, -0.21), Vector3(band + 0.101, 0.035, 0.28), green)
	_box(edge + Vector3(0, -0.197, 0.039), Vector3(band + 0.081, 0.56, 0.109), "433931")
	for index: int in [-1, 0, 1]:
		var center := edge + Vector3(pitch * index, -0.195, 0.11)
		_box(center, Vector3(pitch - 0.033, 0.472, 0.096), green)
		_box(center, Vector3(0.29, 0.29, 0.158), "55432f")
		for axis: Vector3 in [Vector3.RIGHT, Vector3.UP]:
			_box(center, Vector3(0.138, 0.138, 0.192) + axis * 0.212, metal)
		_box(center + Vector3.BACK * 0.117, Vector3.ONE * 0.118, "dcac60:gloss")
		_box(center + Vector3(0, 0.401, -0.31), Vector3(0.134, 0.07, 0.139), metal)
		if index != 0:
			_fringe(center + Vector3(0, -0.228, 0.032), 1.28, index == 1)


## A shaft seen in section. The iron loops are set directly into the
## concave brickwork and the sill is the width of the actual passage.
func rungs(w: float, d: float) -> void:
	_root.name = "Rungs"
	var h := float(_look.get("height", 3.6))
	var back := d * 1.33
	var radius := w * 0.5
	for i: int in 16:
		var y := (i + 0.5) * h / 16
		for j: int in range(-4, 5):
			var x := j * 0.37 + (0.083 if i % 2 else -0.083)
			var z := back + maxf(0.0, absf(x) - radius * 0.7) * 0.41
			var thickness := _rng.randf_range(0.394, 0.45)
			var tint := _pick()
			if i < 3 or _rng.randf() < 0.12:
				tint = Color(tint).darkened(0.19).to_html(false) + ":gloss"
			_box(Vector3(x, y, z), Vector3(0.37, h / 16 - 0.008, thickness), tint)
			if i == 15:
				_box(Vector3(x, h + 0.084, z), Vector3(0.37, 0.17, 0.61), "767974")
				_fringe(Vector3(x, h + 0.17, z + 0.317), 0.98, j % 2 != 0)
	# Two rings of cut bricks on corbels above, open along the camera side.
	for i: int in 7:
		var wide: float = [1.23, 1.48, 1.62, 1.71, 1.62, 1.48, 1.26][i]
		var z := back - (6 - i) * 0.391
		for side: int in [-1, 1]:
			var ear := Vector3(side * wide, h, z)
			_box(ear, Vector3(0.53, 0.46, 0.393), _pick())
			_box(ear + Vector3.UP * 0.19, Vector3(0.68, 0.138, 0.4), "7c7c69")
			if i > 0:
				_box(ear - Vector3.UP * 0.36, Vector3(0.48, 0.29, 0.4), _pick())
			if i == 1 or i == 4:
				_fringe(ear + Vector3(side * 0.302, 0.17, 0), 1.21, i == 1)
	for j: int in 6:
		var ledge := Vector3((j - 2.5) * 0.37, h, back - 2.346)
		_box(ledge, Vector3(0.37, 0.428, 0.378), _pick())
		_box(ledge + Vector3.UP * 0.19, Vector3(0.368, 0.132, 0.44), "808072")
	for i: int in 9:
		var center := Vector3(sin(i * 2.0) * 0.026, (i + 0.57) * h / 9, back + 0.51)
		for side: int in [-1, 1]:
			var arm := center + Vector3(side * radius * 0.44, 0, -0.158)
			_box(arm, Vector3(0.078, 0.076, 0.35), "493e32")
			_box(arm + Vector3(0, 0, -0.118), Vector3(0.176, 0.149, 0.121), "764e33")
		_box(center, Vector3(radius * 0.98, 0.078, 0.094), "53483d")
		_box(center + Vector3(0, 0.026, 0.022), Vector3(0.48, 0.042, 0.079), "c7ccd1:gloss")
	# The tail of the old hauling rope, still caught on a rung.
	for j: int in 19:
		var x := 0.6 + sin(j * 0.43) * 0.052
		_box(Vector3(x, h - j * 0.106, back + 0.32), Vector3(0.074, 0.115, 0.082), "8c6547" if j % 2 else "ae895e")
	_fringe(Vector3(0.58, h - 1.93, back + 0.32), 0.52, false)


## Worn stairs below a capstone. Chaff is caught in the bright joint and
## carried down the steps on people's shoes.
func hatch(w: float, d: float) -> void:
	_root.name = "CappedSteps"
	var h := float(_look.get("height", 2.87))
	for i: int in 5:
		var at := Vector3(0, 0.07 + i * 0.108, d * (0.6 - i * 0.25))
		_box(at, Vector3(w + 0.036, 0.236, d * 0.278), _pick())
		_box(at + Vector3(0, 0.073, d * 0.136), Vector3(w + 0.05, 0.072, 0.066), "958570")
		for j: int in _rng.randi_range(3, 9):
			var site := at + Vector3(_rng.randf_range(-0.85, 0.85), 0.134, _rng.randf_range(-0.14, 0.14))
			_s.tilted_box(_root, site, Vector3(0.026, 0.025, _rng.randf_range(0.08, 0.37)), "c79950", Vector3(0, _rng.randf() * PI, 0))
	for side: int in [-1, 1]:
		for j: int in 12:
			_box(Vector3(side * (w / 2 - 0.16), h * (j + 0.5) / 12, -0.29),
				Vector3(0.32, h / 12 - 0.012, d * 0.58), _pick())
	_box(Vector3(0, h / 2, -d * 0.436), Vector3(w, h, d * 0.126), "24242a")
	_box(Vector3(0, h - 0.05, -0.211), Vector3(w + 1.28, 0.24, d * 0.96), "746c5f")
	_box(Vector3(-0.028, h + 0.154, -0.273), Vector3(w + 1.15, 0.236, d * 1.036), "9b8c76")
	_box(Vector3(0, h - 0.22, -0.065), Vector3(w, 0.052, d * 0.61), "ffd489:glow")
	for i: int in 27:
		var x := _rng.randf_range(-1.22, 1.22)
		var z := _rng.randf_range(-0.84, 0.36)
		_s.tilted_box(_root, Vector3(x, h + 0.289, z), Vector3(0.023, 0.023, _rng.randf_range(0.12, 0.48)), "c89854", Vector3(0, _rng.randf() * PI, 0))
	for k: int in 5:
		var stem := Vector3(_rng.randf_range(-0.66, 0.67), h - 0.236, _rng.randf_range(0.03, 0.46))
		for i: int in _rng.randi_range(4, 8):
			var len_y := _rng.randf_range(0.16, 0.67)
			_s.tilted_box(_root, stem + Vector3(_rng.randf_range(-0.08, 0.08), -len_y * 0.4, 0),
				Vector3(0.031, len_y, 0.03), "e4bc6f", Vector3(0.12, 0, _rng.randf_range(-0.42, 0.42)))


## Grease and candle ends pressed into a ledge in the mortar. One live wick.
func tapers(air: VoxelAmbience) -> void:
	var height := float(_look.get("height", 1.23))
	var fire := float(_look.get("flame", 1.0))
	var base := Vector3(0, height, 0)
	_box(base, Vector3(0.81, 0.153, 0.407), _pick())
	_box(base + Vector3(0, -0.081, -0.083), Vector3(0.542, 0.172, 0.318), _pick())
	for i: int in 10:
		var drip := _rng.randf_range(0.038, 0.33)
		var x := _rng.randf_range(-0.31, 0.31)
		_box(base + Vector3(x, 0.085, 0.083), Vector3(0.092, 0.043, 0.248), "ce984f")
		_box(base + Vector3(x, 0.094 - drip / 2, 0.215), Vector3(0.04, drip, 0.041), "dbb573")
	for i: int in range(-1, 2):
		var live := i == 0 and fire > 0
		var length := _rng.randf_range(0.237, 0.51) if live else _rng.randf_range(0.05, 0.178)
		var foot := base + Vector3(i * 0.216, 0.09, 0.024)
		_box(foot + Vector3.UP * length / 2, Vector3(0.129, length, 0.128), "ffdaa5" if live else "c38c61")
		_box(foot + Vector3.UP * length, Vector3(0.027, 0.114, 0.028), "4c2d24")
		if not live:
			continue
		var flame := Node3D.new()
		flame.name = "Wick"
		flame.position = foot + Vector3.UP * (length + 0.038)
		_root.add_child(flame)
		_s.box(flame, Vector3(0, 0.058, 0), Vector3(0.117, 0.107, 0.105), "ff9327:glow")
		_s.box(flame, Vector3(0.012, 0.135, 0), Vector3(0.067, 0.144, 0.065), "fff6a2:glow")
		if air != null:
			air.flame(flame)
			if _look.has("moth"):
				var moth := CandleMoth.new()
				moth.position = base + Vector3(-0.32, 0.152, 0.137)
				_root.add_child(moth)
				moth.build(_s, air, String(_look["moth"]))
		var light := OmniLight3D.new()
		light.position = flame.position + Vector3(0, 0.116, 0.235)
		light.light_color = Color("ffaf56")
		light.omni_range = 4.38
		light.set_meta("flicker", 0.18)
		light.set_meta("day_energy", fire)
		light.set_meta("night_energy", fire * 1.07)
		_root.add_child(light)


## Open joints between the stones feed a covered gutter. Leave different
## lengths of the iron combs exposed at the crumbled edges of the covers.
func drain(w: float, d: float) -> void:
	var n := maxi(1, roundi(d / 0.91))
	var pitch := d / n
	for i: int in n:
		var site := Vector3(0, 0.072, pitch * (i + 0.5) - d * 0.5)
		var broken := _rng.randf() < 0.34
		_box(site, Vector3(w, 0.039, pitch), "2a2726")
		for side: int in [-1, 1]:
			var edge := site + Vector3(side * w * 0.419, 0.006, 0)
			_box(edge, Vector3(w * 0.172, 0.082, pitch - 0.021), _pick())
		var cut := _rng.randf_range(0.32, 0.67) if broken else _rng.randf_range(0.89, 0.98)
		var lid := site - Vector3(0, -0.028, pitch * (1 - cut) / 2)
		var tone := _pick()
		var tilt := _rng.randf_range(-0.17, 0.17) if broken else _rng.randf_range(-0.027, 0.027)
		_s.tilted_box(_root, lid, Vector3(w * 0.619, 0.052, pitch * cut), tone, Vector3(0, tilt, 0))
		# The rim has been levered up here. A few shards and a flake
		# of old plaster remain on the damp face of the slab.
		var scar := lid + Vector3(w * _rng.randf_range(-0.18, 0.18), 0.027, pitch * cut * 0.36)
		if broken or _rng.randf() < 0.33:
			for j: int in _rng.randi_range(3, 7):
				var at := scar + Vector3(_rng.randf_range(-0.084, 0.084), j * 0.001, -0.035 * j)
				var tint := "8a806c" if j % 4 == 2 else Color(tone).darkened(0.37).to_html(false)
				_box(at, Vector3(_rng.randf_range(0.044, 0.15), 0.009, 0.049), tint)
		if broken:
			for j: int in 4:
				var bar := site + Vector3(w * (j - 1.5) * 0.156, 0.04, pitch * cut / 2)
				_box(bar, Vector3(0.042, 0.038, pitch * (1.0 - cut)), "644f42:gloss")
			_box(site + Vector3(0.031, 0.026, pitch * cut / 2), Vector3(0.28, 0.01, 0.113), "60818a:gloss")
		for j: int in _rng.randi_range(2, 6):
			var x := _rng.randf_range(0.28, 0.72) * (1 if i % 2 else -1)
			var chip := site + Vector3(x, 0.005, _rng.randf_range(-0.29, 0.35))
			var r := _rng.randf_range(0.043, 0.129)
			_box(chip, Vector3(r, r * 0.52, r * 0.71), "969078" if j % 3 else "5c643a")
		# Fan of missing brick faces, with damp moss in the seam.
		if broken:
			var edge := (1.0 if i % 2 else -1.0) * w * 0.68
			for j: int in 17:
				var x := edge * (1 + _rng.randf() * 1.4)
				var spot := site + Vector3(x, 0.022, _rng.randf_range(-0.266, 0.266))
				var size := _rng.randf_range(0.048, 0.144)
				_box(spot, Vector3(size, 0.053, size * 1.24), "766652" if j % 4 else "4a552d")
				if j % 5 == 0:
					_box(spot + Vector3(0.035, 0.038, 0), Vector3(0.082, 0.035, 0.117), "6b743a")
