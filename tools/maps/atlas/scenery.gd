extends RefCounted

## Voxel scenery for the gaps on the atlas. Terrain uses the land's own grid
## so a peak can hide a road. Plant trees only after the last slope is cut.
const LEAVES: Dictionary = {
	"peach": ["c54068", "e48983", "fcb4a3", "d9626e", "919e39"],
	"maple": ["962016", "be3516", "dc6618", "b1280f", "cc831c"],
	"pine": ["0c4939", "1a5934", "26663b", "0d4337", "316b3a"],
}

var colours: Dictionary[int, Color] = {}
var parts: Array = []
var _plants: Dictionary[int, String] = {}
var _rng := RandomNumberGenerator.new()
var _grain := FastNoiseLite.new()
var _centre: Vector2
var _block: float
var _count: int
var _distance: PackedFloat32Array
var _gap: PackedFloat32Array


func _init(centre: Vector2, block: float, count: int, distance: PackedFloat32Array, gap: PackedFloat32Array) -> void:
	_centre = centre
	_block = block
	_count = count
	_distance = distance
	_gap = gap
	_grain.frequency = 0.09
	_rng.seed = 361


func paint(patch: Dictionary, at: Vector2, raw: PackedFloat32Array) -> void:
	var kind: String = patch["kind"]
	var radius: float = patch["radius"]
	var peak: float = patch.get("height", 0.0)
	var origin := Vector2i(((at - _centre) / _block).round()) + Vector2i.ONE * (_count / 2)
	var span: int = ceili(radius * 1.3 / _block)
	for z: int in range(-span, span + 1):
		for x: int in range(-span, span + 1):
			var cell := origin + Vector2i(x, z)
			if cell.x < 0 or cell.y < 0 or cell.x >= _count or cell.y >= _count:
				continue
			var index: int = cell.y * _count + cell.x
			if _distance[index] < 1.5 or _gap[index] < 5.0 or raw[index] < -2.0:
				continue
			var local := Vector2(x, z) * _block
			var pos: Vector2 = at + local
			var noise: float = _grain.get_noise_2d(pos.x, pos.y)
			var r: float = local.length() / radius + noise * 0.16
			if r >= 1.25:
				continue
			var y: float = raw[index]
			var colour := Color("6c9845")
			var plant: String = ""
			match kind:
				"peak", "cascade":
					var ledge: float = 1.0 - smoothstep(0.18, 1.12, r)
					y = peak * ledge
					colour = Color("284a50").lerp(Color("62897d"), ledge)
					if kind == "cascade":
						var front: float = (local.x + local.y) * 0.707
						var across: float = absf(local.x - local.y) * 0.707
						if front > 0.0 and front > across * 0.45 - 4.0:
							y = 0.0
							colour = Color("117988").lerp(Color("58c7b4"), r)
						elif across < 5.0 and front > -4.0:
							y = peak
					if y > 1.0 and (noise > 0.2 or r < 0.24):
						colour = Color("1b5745").lerp(Color("689943"), ledge)
						if _rng.randf() < 0.085:
							plant = "pine"
				"fields":
					var row: int = posmod(z, 8)
					y = maxf(0.0, floorf(float(span - z) / 8.0) * 2.0 - 2.0)
					colour = Color("ba8b32") if posmod(z, 16) < 8 else Color("92a438")
					if row == 0 or posmod(x, 17) == 0 or r > 0.88:
						colour = Color("536b2e")
					elif x % 2 == 0:
						colour = colour.lightened(0.15)
					if r > 0.85 and _rng.randf() < 0.045:
						plant = "pine"
					if x == 0 and z == 0 and patch.get("farmhouse", false):
						plant = "farmhouse"
				_:
					colour = Color("265b37") if kind == "pine" else Color("798e36")
					if _rng.randf() < 0.16:
						plant = kind
			# Feather the outer skirt back into the valley, keeping the road clear.
			raw[index] = lerpf(y, raw[index], smoothstep(0.76, 1.25, r))
			if r < 1.0:
				colours[index] = colour.lightened(noise * 0.16)
				_plants[index] = plant
	if kind == "cascade":
		_falls(_centre + Vector2(origin - Vector2i.ONE * (_count / 2)) * _block, peak)


func plant_at(index: int, pos: Vector2, height: float) -> void:
	var kind: String = _plants[index]
	if kind == "farmhouse":
		_farmhouse(Vector3(pos.x, height, pos.y))
	elif not kind.is_empty():
		_tree(Vector3(pos.x, height, pos.y), kind, _rng.randf_range(0.53, 1.1))


func _box(at: Vector3, size: Vector3, colour: Color) -> void:
	parts.append([at, size, colour])


func _farmhouse(base: Vector3) -> void:
	_box(base + Vector3.UP, Vector3(10, 6, 6), Color("e5b671"))
	_box(base + Vector3(1, 1.5, 3.1), Vector3(2, 4, 0.4), Color("633d29"))
	for i: int in 4:
		_box(base + Vector3.UP * (4.0 + i), Vector3(12 - i, 1.1, 9 - 2 * i), Color("463835").lightened(i * 0.04))
	for i: int in 5:
		_box(base + Vector3(i * 2 - 5, 0.5, 6), Vector3(0.45, 2.2, 0.45), Color("845430"))
	_box(base + Vector3(-1, 1, 6), Vector3(9, 0.4, 0.4), Color("845430"))


func _tree(base: Vector3, kind: String, scale: float) -> void:
	var palette: Array = LEAVES[kind]
	var colour := Color(palette[_rng.randi_range(0, palette.size() - 1)])
	var pine: bool = kind == "pine"
	var h: float = (10.0 if pine else 5.5) * scale
	_box(base + Vector3.UP * h * 0.48, Vector3(0.8 * scale, h, 0.8 * scale), Color("543324"))
	for i: int in 4:
		var width: float = (5.8 - i * 1.24 if pine else 3.6 - i * 0.45) * scale
		var delta := Vector3(_rng.randf_range(-1.1, 1.1), 0.0, _rng.randf_range(-1.1, 1.1)) * scale
		var centre := base + Vector3.UP * h * (0.5 + 0.18 * i) + delta
		var tint := colour.lightened(i * 0.06)
		_box(centre, Vector3(width, 1.9 * scale, width), tint)
		_box(centre + delta, Vector3(width * 0.74, 2.5 * scale, width * 0.72), tint.darkened(0.14))


func _falls(at: Vector2, height: float) -> void:
	# Split the water into a bright veil and a narrow trickle beside it.
	var foot := Vector3(at.x + 1.8, 0.0, at.y + 1.8)
	for i: int in range(-5, 6):
		if i == 3:
			continue
		var base := foot + Vector3(0.62, 0.0, -0.62) * i
		var tint := Color("86d6d9").lerp(Color("f4fff9"), _rng.randf())
		_box(base + Vector3.UP * height * 0.5, Vector3(1.2, height, 1.2), tint)
		_box(base + Vector3(-1.4, height, -1.4), Vector3(3.7, 0.7, 3.7), tint)
		_box(base + Vector3(0.7, 3.0, 0.7), Vector3(1.2, _rng.randf_range(7, 12), 1.2), Color("ccf2ef"))
	for i: int in 26:
		var rock := Vector3(_rng.randf_range(7, 14), 0.3, _rng.randf_range(-1, 7))
		var size: float = _rng.randf_range(1.3, 3.7)
		_box(foot + rock, Vector3(size, size, size), Color("4e7872"))
	for i: int in 80:
		var foam := Vector3(_rng.randfn(2.4, 3.4), _rng.randf_range(0.1, 1.6), _rng.randfn(2.4, 3.4))
		_box(foot + foam, Vector3(1.8, 0.65, 1.2), Color("d6f8e5"))
