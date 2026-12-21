extends RefCounted

## Dripstone built up in square layers. The skirt is wider than the tip
## and a darker broken rib runs down one side of each fold.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const INSETS: Array[float] = [0.15, 0.0, 0.054, 0.18]
var _s: Shapes
var _root: Node3D
var _rock: Array
var _rng: RandomNumberGenerator


func _init(shapes: Shapes, parent: Node3D, colors: Array) -> void:
	_s = shapes
	_root = parent
	_rock = colors
	_rng = Shapes.spot_rng(parent.position, 716)


## Concentric ridges grow around a high, split core. The shorter
## shoulders and the moss use the same contour as the standing rock.
func pillar(w: float, d: float, height: float, moss: Array) -> void:
	var crust := VoxelCellSurface.new()
	var pitch := minf(w, d) / 19.0
	crust.cell_size = pitch
	var radii := Vector2(w, d) / (2.0 * pitch)
	var phase := _rng.randf() * TAU
	for x: int in range(-floori(radii.x), ceili(radii.x)):
		for z: int in range(-floori(radii.y), ceili(radii.y)):
			var p := Vector2(x, z) / radii
			var seam := p.angle() * 7.0 + phase
			var fold := cos(seam) * 0.072 + sin(2.7 * seam) * 0.05
			var rim := p.length() + fold
			if rim >= 0.97:
				continue
			var core := 1.0 - smoothstep(0.36, 0.94, rim)
			var split := absf(p.x + p.y * 0.46 - 0.19)
			var high := 0.16 + 0.77 * core + fold * 0.48 - p.y * 0.12
			high -= 0.28 * (1.0 - smoothstep(0.0, 0.13, split))
			var top := maxi(1, roundi(high * height / pitch))
			var coat := roundi(2.0 + 2.7 * sin(seam) + p.x * 3.0 - 1.8 * rim)
			for y: int in top:
				var band := int(floorf((y + 0.4 * x - sin(z * 0.63)) * 0.27))
				var mineral := _s.color(_rock[posmod(band, _rock.size())])
				if y + coat >= top:
					mineral = _s.color(moss[_rng.randi_range(0, moss.size() - 1)])
				elif (y + floori(p.x * 6.0)) % 9 == 1:
					mineral = mineral.lightened(0.12)
				var shade := 0.08 + fold - 0.13 * p.x + _rng.randf_range(-0.04, 0.033)
				crust.cells[Vector3i(x, y, z)] = mineral.darkened(shade)
	var stone := MeshInstance3D.new()
	stone.mesh = crust.mesh()
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.roughness = 0.94
	stone.material_override = finish
	_root.add_child(stone)


func cluster(w: float, d: float, height: float, count: int) -> void:
	var phase := _rng.randf() * TAU
	for i: int in count:
		var a := phase + i * 2.4
		var base := Vector3(cos(a) * w, -0.12, sin(a) * d) * (0.32 if i else 0.06)
		var scale := _rng.randf_range(0.29, 0.79) if i else 1.0
		var radius := minf(w, d) * (0.12 + scale * 0.18)
		_rib(base, height * scale, radius)


## The back of each projecting slab sinks into the cliff. Shorter teeth
## gather in the lee of the deeper folds. Moss grows over the wet edge.
func shelf(w: float, d: float, height: float, count: int, moss: Array, water: VoxelAmbience) -> void:
	if count <= 0:
		return
	var step := w / count
	var phase := _rng.randf() * TAU
	for i: int in count:
		var wave := sin(i * 1.1 + phase) - 0.53 * absf(2.0 * i / count - 1.0)
		var lip := d * (0.37 + 0.09 * wave + _rng.randf_range(-0.05, 0.05))
		var base := Vector3((i + 0.5) * step - w * 0.5, height + wave * 0.1, lip)
		var depth := d * 0.52 + lip
		for k: int in 4:
			var rise := 0.19 + (0.24 + wave * 0.15 if k == 3 else 0.0)
			var inset := INSETS[k] * depth + _rng.randf_range(-0.046, 0.056)
			var pt := base + Vector3(0.0, k * 0.19 - 0.21 + rise * 0.5, -(depth + inset) * 0.5)
			var tone := String(_rock[mini(k % 3, _rock.size() - 1)])
			_s.box(_root, pt, Vector3(step, rise, depth - inset), Shapes.tinted(tone, _rng))
		var length := minf(_rng.randf_range(0.43, 1.42), maxf(0.16, _root.position.y + base.y - 0.36))
		var tip := _rib(base - Vector3.BACK * 0.1, -length, minf(0.21, step * 0.66))
		if water != null and i == floori(count * 0.5):
			var floor_y := 0.043 - _root.position.y
			if tip.y > floor_y:
				water.drip(_root, Vector3(tip.x, floor_y, tip.z), tip.y - floor_y)
		if not moss.is_empty() and wave > -0.56:
			var crown := base + Vector3(0, 0.805 + wave * 0.15, -depth * 0.33)
			_s.box(_root, crown, Vector3(step, 0.13, depth * 0.39), String(moss[0]))
			var stem := base + Vector3(step * 0.25, 0.38, 0.043)
			_s.box(_root, stem - Vector3.BACK * depth * 0.1, Vector3(step * 0.47, 0.13, depth * 0.29), String(moss[0]))
			for j: int in _rng.randi_range(5, 17):
				stem += Vector3(_rng.randf_range(-0.033, 0.033), -0.089, 0.003)
				_s.box(_root, stem, Vector3(0.052, 0.109, 0.052), String(moss[0]))
				if _rng.randf() < 0.72:
					var leaf := stem + Vector3(-0.059 if j % 2 else 0.059, -0.028, 0.026)
					_s.box(_root, leaf, Vector3(0.088, 0.117, 0.046), String(moss[_rng.randi_range(0, moss.size() - 1)]))


func _rib(base: Vector3, length: float, radius: float) -> Vector3:
	var n := maxi(3, ceili(absf(length) / 0.127))
	var drift := _rng.randf_range(-0.57, 0.57) * radius
	var tip := base
	for i: int in n:
		var t := float(i) / n
		var r := radius * (0.083 + pow(1.0 - t, 1.57))
		var tone := clampi(roundi(t * _rock.size()), 0, _rock.size() - 1)
		tip = base + Vector3(snappedf(t * drift, 0.027), length * (i + 0.5) / n, r * 0.13)
		var h := absf(length) / n
		_s.box(_root, tip, Vector3(r * 2.0, h, r * 1.17), String(_rock[tone]))
		var edge := tip + Vector3(-r * 0.21, 0, r * 0.24)
		_s.box(_root, edge, Vector3(r * 0.87, h * 1.01, r * 1.55), String(_rock[mini(tone + 1, _rock.size() - 1)]))
	return tip + Vector3.UP * length / (2.0 * n)
