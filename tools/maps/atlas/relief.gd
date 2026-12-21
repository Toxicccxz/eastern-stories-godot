extends RefCounted

## One place built on the atlas terrain. Use the very same zone centroid as
## bake_atlas.gd, so the scene, the pins and the road ends have one origin.
const PAVING := ["street", "path", "town_ground", "floor_yard", "floor_wood"]
const TREES := {
	"peach": ["bc4656", "ee8986", "e86472", "f7bbaa", "718932"],
	"blossom": ["b72343", "e14b57", "e77668", "f5b38e", "b14927"],
	"pine": ["124538", "1f5942", "28654a", "356f45", "124b43"],
}
var parts: Array = []
var anchor: Vector2
var scale: float
var level: float
var bottom: float = -INF
var _rise: float
var _trees: String
var _tiles: Dictionary[Vector2i, String] = {}
var _buildings: Array = []
var _mid := Vector2.ZERO
var _rng := RandomNumberGenerator.new()
var _bounds := Rect2()
var _local: Dictionary[int, Vector2] = {}
var _kinds: Dictionary[int, String] = {}
var _noise := FastNoiseLite.new()
var _sites: Array[int] = []
var _paving: Array[int] = []
var _stride: int
var _tile_size: Vector2i


func _init(scene: String, pos: Vector2, style: Dictionary) -> void:
	anchor = pos
	scale = style["scale"]
	level = style["height"]
	_rise = style.get("rise", 0.0)
	_trees = style["trees"]
	_rng.seed = scene.hash()
	_noise.frequency = 0.08
	var map: WorldMapController = load(scene).instantiate()
	var zones := map.physical_zones()
	for zone: WorldPhysicalZoneArea2D in zones:
		_mid += zone.global_rect().get_center()
	_mid /= zones.size()
	var view := map.get_node("MapView") as WorldVoxelView
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(view.layout_path))
	_buildings = config.get("buildings", [])
	for building: Dictionary in _buildings:
		var r: Array = building["rect"]
		var a := Vector2(r[0], r[1])
		var z := Vector2(r[2], r[3])
		var footprint := Rect2((a - _mid) * scale / VoxelMapGeometry.UNIT, (z - a) * scale / VoxelMapGeometry.UNIT)
		building["footprint"] = footprint
		_bounds = _bounds.merge(footprint)
	for layer: TileMapLayer in map.find_children("*", "TileMapLayer", true, false):
		_tile_size = layer.tile_set.tile_size
		for cell: Vector2i in layer.get_used_cells():
			var data: TileData = layer.get_cell_tile_data(cell)
			if data != null:
				var point: Vector2 = layer.to_global(layer.map_to_local(cell))
				_tiles[Vector2i(point)] = data.get_custom_data("terrain")
				_bounds = _bounds.expand((point - _mid) * scale / VoxelMapGeometry.UNIT)
	map.free()


func height(local: Vector2) -> float:
	return roundf(clampf(level + (local.x - local.y) * _rise, level - 18.0, level + 18.0) / 2.0) * 2.0


## Fit the ground to the streets, not a bounding rectangle. The shoulder
## follows their bends and tapers into the atlas's existing hills.
func sculpt(raw: PackedFloat32Array, flat: PackedByteArray, centre: Vector2, count: int, block: float) -> void:
	_stride = count + 1
	var start := centre - Vector2.ONE * (count / 2) * block
	var lo := Vector2i(((anchor + _bounds.position - start) / block).floor()) - Vector2i.ONE * 64
	var hi := Vector2i(((anchor + _bounds.end - start) / block).ceil()) + Vector2i.ONE * 64
	var dist: Dictionary[int, float] = {}
	lo = lo.maxi(0)
	hi = hi.mini(count)
	for j: int in range(lo.y, hi.y):
		for i: int in range(lo.x, hi.x):
			var idx: int = j * count + i
			var delta: Vector2 = start + Vector2(i, j) * block - anchor
			var px: Vector2 = delta * VoxelMapGeometry.UNIT / scale + _mid
			var cell := Vector2i((px / Vector2(_tile_size)).floor())
			var tile: String = _tiles.get(cell * _tile_size + _tile_size / 2, "")
			for building: Dictionary in _buildings:
				var footprint: Rect2 = building["footprint"]
				if footprint.grow(1.0).has_point(delta):
					tile = "building"
					break
			_local[idx] = delta
			_kinds[idx] = tile
			dist[idx] = 0.0 if tile in PAVING or tile in ["building", "shop_front", "wall_wood", "shutter"] else INF
	for step: int in [1, -1]:
		var indices: Array[int] = dist.keys()
		if step < 0:
			indices.reverse()
		for idx: int in indices:
			var prev: int = idx - step * count
			dist[idx] = minf(dist[idx], minf(dist.get(idx - step, INF), dist.get(prev, INF)) + block)
			dist[idx] = minf(dist[idx], minf(dist.get(prev - 1, INF), dist.get(prev + 1, INF)) + 1.414 * block)
	for idx: int in dist:
		var d: float = dist[idx]
		if d > 90.0 or flat[idx] != 0:
			continue
		var local: Vector2 = _local[idx]
		var n: float = _noise.get_noise_2dv(local)
		var t: float = smoothstep(6.0, 67.0, d + n * minf(8.0, d * 0.4))
		# A foreground ridge must stay below the sight line to the path.
		var target: float = height(local)
		var slope: float = minf(target + d * 0.43, raw[idx])
		var beyond: float = smoothstep(54.0, 90.0, d)
		raw[idx] = lerpf(target, lerpf(slope, raw[idx], beyond), t)
		if d > 23.0 + n * 9.0:
			continue
		var kind: String = _kinds[idx]
		if kind in PAVING or kind == "building":
			flat[idx] = 1
			_paving.append(idx)
		elif kind in ["shop_front", "wall_wood", "wall", "shutter", "blocked"]:
			flat[idx] = 1
		elif d >= 3.0 and _rng.randf() < (0.13 if d < 6.0 else 0.045) + n * 0.095:
			_kinds[idx] = "tree"
		else:
			_kinds[idx] = "meadow"
		_sites.append(idx)


func reserve_sites(margins: PackedFloat32Array) -> void:
	for idx: int in _sites:
		margins[idx] = 0.0


func clear_view(raw: PackedFloat32Array, flat: PackedByteArray, count: int, block: float) -> void:
	for idx: int in _paving:
		var y: float = height(_local[idx])
		for step: int in range(1, mini(50, count - maxi(idx / count, idx % count))):
			var ahead: int = idx + step * (count + 1)
			if flat[ahead] == 0:
				var d: float = step * block * 1.414
				raw[ahead] = minf(raw[ahead], y + 0.48 * d)


func dress(ground: PackedFloat32Array, gap: PackedFloat32Array, block: float) -> void:
	for idx: int in _sites:
		var kind: String = _kinds[idx]
		var p: Vector2 = anchor + _local[idx]
		var y: float = ground[idx]
		if kind in PAVING:
			bottom = maxf(bottom, (_local[idx].x + _local[idx].y) * 0.4631 - y * 0.7557)
			var stone := Color("bfa981")
			if kind == "floor_yard":
				stone = Color("e5e0c6")
			elif kind == "path":
				stone = Color("ae7742")
			elif kind == "floor_wood":
				stone = Color("9c7449")
			_box(p, y - 0.85, block, 2.65, block, stone.darkened(_rng.randf_range(0.0, 0.15)))
		elif kind == "tree" and gap[idx] > 5.0 and not _hides_paving(idx, ground, block):
			_tree(p, y)
	for building: Dictionary in _buildings:
		_house(building)


func _hides_paving(idx: int, ground: PackedFloat32Array, block: float) -> bool:
	for step: int in range(1, 9):
		var back: int = idx - step * _stride
		var kind: String = _kinds.get(back, "")
		if (kind in PAVING or kind == "building") and ground[idx] + 8.0 > ground[back] + step * block * 1.2:
			return true
	return false


func _box(p: Vector2, y: float, w: float, h: float, depth: float, colour: Color) -> void:
	parts.append([Vector3(p.x, y, p.y), Vector3(w, h, depth), colour])


func _tree(p: Vector2, base: float) -> void:
	var palette: Array = TREES[_trees]
	var colour := Color(palette[_rng.randi_range(0, palette.size() - 1)])
	var pine: bool = _trees == "pine" or _rng.randf() < 0.24
	if pine:
		colour = Color(TREES["pine"][_rng.randi_range(0, 4)])
	var s: float = _rng.randf_range(0.6, 1.12)
	var h: float = (9.0 if pine else 5.4) * s
	_box(p, base + h * 0.48, 0.8, h, 0.8, Color("613b2b"))
	for i: int in 4:
		var w: float = (5.6 - i * 1.18 if pine else 4.0 - i * 0.55) * s
		var q := p + Vector2(_rng.randfn(0, 0.6), _rng.randfn(0, 0.6)) * s
		_box(q, base + h * (0.53 + 0.17 * i), w, s * 1.85, w, colour.lightened(i * 0.065))


## Simplify each real footprint to plaster, timber, windows and curved tiled eaves.
func _house(b: Dictionary) -> void:
	var footprint: Rect2 = b["footprint"]
	var local: Vector2 = footprint.get_center()
	var size: Vector2 = footprint.size
	var p: Vector2 = anchor + local
	var base: float = height(local)
	var h: float = b.get("height", 3.0) * 1.65
	var roof := Color(String(b["roof"]).get_slice(":", 0))
	var wall := Color(String(b["wall"]).get_slice(":", 0))
	if b.has("gate") and size.x > 2.5 * size.y:
		for side: float in [-1.0, 1.0]:
			var wing := p + Vector2(side * size.x * 0.34, 0)
			_box(wing, base + h * 0.4 - 1.0, size.x * 0.32, h * 0.8 + 2.0, size.y, wall)
			_box(wing, base + h * 0.8, size.x * 0.34, 0.8, size.y + 1.0, roof)
			_box(p + Vector2(side * size.x * 0.14, 0), base + h * 0.65, 1.3, h * 1.3, size.y, Color(b["posts"]))
		_box(p, base + h * 1.2, size.x * 0.4, 1.5, size.y, Color(b["timber"]))
		_roof(p, Vector2(size.x * 0.4, size.y), base + h * 1.4, roof, true)
	elif size.x > 20.0 and size.y > 20.0:
		# A deep compound reads as a courtyard between wings.
		for side: float in [-1.0, 1.0]:
			_hall(p + Vector2(side * size.x * 0.36, 0), Vector2(size.x * 0.28, size.y), base, h, roof, wall, false)
			_hall(p + Vector2(0, side * size.y * 0.37), Vector2(size.x * 0.46, size.y * 0.26), base, h, roof, wall, true)
	else:
		_hall(p, size, base, h, roof, wall, b.get("ridge", "x" if size.x >= size.y else "z") == "x")


func _hall(p: Vector2, size: Vector2, base: float, h: float, roof: Color, wall: Color, along_x: bool) -> void:
	var timber := Color("853e24")
	_box(p, base + h * 0.5 - 1.0, size.x, h + 2.0, size.y, wall)
	_box(p, base + 0.4, size.x + 0.6, 1.0, size.y + 0.6, Color("73665b"))
	for side: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
		var axis := Vector2(side.y, side.x)
		var edge: Vector2 = p + side * size * 0.5
		var bays: int = maxi(2, roundi(size.dot(axis) / 3.2))
		for i: int in bays + 1:
			var q := edge + axis * size * (float(i) / bays - 0.5)
			_box(q, base + h / 2.0, 0.55, h, 0.55, timber)
			if i < bays:
				var win := q + axis * size / (2.0 * bays)
				_box(win, base + h * 0.52, 0.4 + 1.3 * axis.x, h * 0.5, 0.4 + 1.3 * axis.y, Color("613922"))
				_box(win + side * 0.25, base + h * 0.54, 0.2 + axis.x, h * 0.31, 0.2 + axis.y, Color("f3af57"))
		_box(edge + side * 0.9, base + h - 1.2, 1.0, 1.5, 1.0, Color("e02c10"))
	_roof(p, size, base + h, roof, along_x)


func _roof(p: Vector2, size: Vector2, y: float, roof: Color, along_x: bool) -> void:
	var axis := Vector2.RIGHT if along_x else Vector2.DOWN
	var cross := Vector2(axis.y, axis.x)
	var width: float = size.dot(cross) + 2.0
	var length: float = size.dot(axis) + 2.0
	var steps: int = clampi(ceili(width * 0.43), 3, 7)
	for i: int in steps:
		var t: float = float(i) / steps
		var span: Vector2 = axis * (length - 2.0 * t) + cross * width * (1.0 - t)
		_box(p, y + i * 0.72, span.x, 0.85, span.y, roof.lightened(0.1 * t))
	var ridge := axis * (length - 0.6) + cross * 0.9
	_box(p, y + steps * 0.72, ridge.x, 0.8, ridge.y, roof.lightened(0.18))
	for sign_: float in [-1.0, 1.0]:
		var end := p + sign_ * axis * (length * 0.5 - 0.3)
		_box(end, y + steps * 0.72 + 0.45, 1.0, 1.25, 1.0, roof)
		for corner: float in [-1.0, 1.0]:
			_box(end + corner * cross * (width * 0.5 - 0.35), y + 0.5, 1.5, 1.1, 1.5, roof)
