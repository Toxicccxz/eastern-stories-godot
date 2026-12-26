extends RefCounted

## One place built on the atlas terrain. Use the very same zone centroid as
## bake_atlas.gd, so the scene, the pins and the road ends have one origin.
const PAVING := {
	"street": "bfa981", "path": "ae7742", "town_ground": "bfa981",
	"floor_yard": "e5e0c6", "floor_wood": "9c7449", "cave_floor": "514856",
	"forest_floor": "89613a", "bridge": "baab89", "riverbank": "b3a47a",
	"water": "307f89", "shallow_water": "509a93", "deep_water": "275b77",
	"stone_clearing": "8e958a", "grass_clearing": "89a15d",
}
const TREES := {
	"peach": ["bc4656", "ee8986", "e86472", "f7bbaa", "718932"],
	"blossom": ["b72343", "e14b57", "e77668", "f5b38e", "b14927"],
	"plum": ["9d2538", "d64059", "ee5668", "f4acac", "f8d9c3"],
	"pine": ["124538", "1f5942", "28654a", "356f45", "124b43"],
	"maple": ["ac2915", "df4114", "ff912d", "cc611e", "7c2e1a"],
	"autumn": ["8a5625", "d39730", "a77532", "a34324", "617037"],
	"willow": ["497e4b", "56862b", "819e32", "297052", "99a453"],
	"bamboo": ["226051", "41722a", "398552", "799035", "789551"],
}
var parts: Array = []
var anchor: Vector2
var scale: float
var level: float
var bottom: float = -INF
var _rise: float
var _trees: String
var _crag := Color.TRANSPARENT
var _props: Array = []
var _riverside: bool
var _ravine := Rect2()
var _clearings: bool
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
	_riverside = style.get("riverside", false)
	_clearings = style.get("clearings", false)
	if style.has("crag"):
		_crag = Color(style["crag"])
	_rng.seed = scene.hash()
	_noise.frequency = 0.08
	var map: WorldMapController = load(scene).instantiate()
	var zones := map.physical_zones()
	for zone: WorldPhysicalZoneArea2D in zones:
		_mid += zone.global_rect().get_center()
	_mid /= zones.size()
	var view := map.get_node("MapView") as WorldVoxelView
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(view.layout_path))
	# A landmark seen in the distance is already drawn at its own place.
	var distant: Array = style.get("distant", [])
	for prop: Dictionary in config.get("props", []):
		if prop["kind"] not in distant:
			_props.append(prop)
		if style.get("ravine", false) and prop["kind"] == "overpass":
			var at := (Vector2(prop["at"][0], prop["at"][1]) - _mid) * scale / VoxelMapGeometry.UNIT
			var size := _span(prop)
			_ravine = Rect2(at - size * 0.5, size)
	var furnishings := map.get_node_or_null("Furnishings")
	if furnishings:
		for item: Node2D in furnishings.get_children():
			if item.has_meta("look"):
				_props.append(VoxelMapGeometry.furnishing(item))
	if "buildings" not in distant:
		_buildings = config.get("buildings", [])
	# A cutaway courtyard has rooms instead of exterior building models.
	# Recover the hall footprints from the actual zones and their floors.
	for layer: TileMapLayer in map.find_children("*", "TileMapLayer", true, false):
		_tile_size = layer.tile_set.tile_size
		for cell: Vector2i in layer.get_used_cells():
			var data: TileData = layer.get_cell_tile_data(cell)
			if data != null:
				var point: Vector2 = layer.to_global(layer.map_to_local(cell))
				_tiles[Vector2i(point)] = data.get_custom_data("terrain")
				_bounds = _bounds.expand((point - _mid) * scale / VoxelMapGeometry.UNIT)
	if style.has("halls"):
		for zone: WorldPhysicalZoneArea2D in zones:
			var room: Rect2 = zone.global_rect()
			if _tile_at(room.get_center()) not in ["floor_wood", "floor_shop"]:
				continue
			var hall: Dictionary = style["halls"].duplicate()
			room = room.grow(-minf(28.0, minf(room.size.x, room.size.y) * 0.18))
			hall["rect"] = [room.position.x, room.position.y, room.end.x, room.end.y]
			_buildings.append(hall)
	for building: Dictionary in _buildings:
		var r: Array = building["rect"]
		var a := Vector2(r[0], r[1])
		var z := Vector2(r[2], r[3])
		var footprint := Rect2((a - _mid) * scale / VoxelMapGeometry.UNIT, (z - a) * scale / VoxelMapGeometry.UNIT)
		building["footprint"] = footprint
		_bounds = _bounds.merge(footprint)
	map.free()


func _tile_at(px: Vector2) -> String:
	var cell := Vector2i((px / Vector2(_tile_size)).floor())
	return _tiles.get(cell * _tile_size + _tile_size / 2, "")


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
			var tile: String = _tile_at(px)
			if _clearings and tile in ["rock", "grass"]:
				tile = "stone_clearing" if tile == "rock" else "grass_clearing"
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
		# Open water belongs to the river or the sea. The quays, boats and
		# bridge deck are on the discovery layer, never part of the base.
		if _riverside and kind in ["deep_water", "water", "shallow_water"]:
			raw[idx] = -12.0 + 4.0 * n
			continue
		if _ravine.has_area() and (kind == "bridge" or kind not in PAVING):
			# Hollow the gorge under the span, tapering past the sides instead
			# of cutting out the rectangular bounds of the source chasm.
			var offset := (local - _ravine.get_center()).abs() - _ravine.size * 0.5
			var reach := offset.maxf(0.0).length() + n * 4.0
			if reach < 16.0:
				raw[idx] = lerpf(minf(raw[idx], 6.0 + n * 8.0), raw[idx], smoothstep(1.5, 16.0, reach))
				continue
		if kind in PAVING or kind == "building":
			flat[idx] = 1
			_paving.append(idx)
		elif kind in ["shop_front", "wall_wood", "wall", "shutter", "blocked"]:
			flat[idx] = 1
		elif _crag.a > 0.0 and kind in ["cliff", "rock"] and d < 6.5 + n * 5.0:
			_kinds[idx] = "crag"
		elif _trees == "bamboo" and kind == "forest" and d > 2.0 and d < 12.0 and _rng.randf() < 0.38:
			_kinds[idx] = "tree"
		elif _trees != "none" and d >= 3.0 and _rng.randf() < (0.13 if d < 6.0 else 0.045) + n * 0.095:
			_kinds[idx] = "tree"
		else:
			_kinds[idx] = "meadow"
		_sites.append(idx)


func clear_view(raw: PackedFloat32Array, flat: PackedByteArray, count: int, block: float) -> void:
	for idx: int in _paving:
		var y: float = height(_local[idx])
		for step: int in range(1, mini(50, count - maxi(idx / count, idx % count))):
			var ahead: int = idx + step * (count + 1)
			if flat[ahead] == 0:
				var d: float = step * block * 1.414
				raw[ahead] = minf(raw[ahead], y + 0.48 * d)


func dress(ground: PackedFloat32Array, gap: PackedFloat32Array, block: float, water_level: float) -> void:
	for idx: int in _sites:
		var kind: String = _kinds[idx]
		var p: Vector2 = anchor + _local[idx]
		var y: float = ground[idx]
		if y <= water_level:
			continue
		if kind in PAVING:
			bottom = maxf(bottom, (_local[idx].x + _local[idx].y) * 0.4631 - y * 0.7557)
			var stone := Color(PAVING[kind])
			_box(p, y - 0.85, block, 2.65, block, stone.darkened(_rng.randf_range(0.0, 0.15)))
		elif kind == "crag" and gap[idx] > 3.0:
			var h := maxf(0.6, roundf(_noise.get_noise_2dv(_local[idx]) * 6.0 + 4.0))
			if _hides_paving(idx, ground, block):
				h = 0.8
			_box(p, y + h * 0.5 - 1.0, block, h + 2.0, block, _crag.lightened(_rng.randf_range(0.0, 0.16)))
		elif kind == "tree" and gap[idx] > 5.0 and not _hides_paving(idx, ground, block):
			_tree(p, y)
	for building: Dictionary in _buildings:
		_house(building)
	for prop: Dictionary in _props:
		if prop.has("at") and prop.get("atlas", true) and not prop.has("present"):
			_landmark(prop, water_level)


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
	if not pine and _trees == "bamboo":
		for i: int in 3:
			var cane := p + Vector2(_rng.randfn(0, 0.8), _rng.randfn(0, 0.8))
			var tall := s * _rng.randf_range(4.0, 8.0)
			_box(cane, base + tall * 0.5, 0.38, tall, 0.38, Color("656c2d"))
			_box(cane, base + tall, 1.5, 2.8, 1.5, colour.lightened(i * 0.07))
		return
	var h: float = (9.0 if pine else 5.4) * s
	_box(p, base + h * 0.48, 0.8, h, 0.8, Color("613b2b"))
	for i: int in 4:
		var w: float = (5.6 - i * 1.18 if pine else 4.0 - i * 0.55) * s
		var q := p + Vector2(_rng.randfn(0, 0.6), _rng.randfn(0, 0.6)) * s
		_box(q, base + h * (0.53 + 0.17 * i), w, s * 1.85, w, colour.lightened(i * 0.065))


## Keep a few silhouettes at atlas scale. Read both furnishings and non-blocking
## props from the scene and paint them only on the explored place's layer.
func _landmark(prop: Dictionary, water_level: float) -> void:
	var local: Vector2 = (Vector2(prop["at"][0], prop["at"][1]) - _mid) * scale / VoxelMapGeometry.UNIT
	var p: Vector2 = anchor + local
	var y := height(local)
	match prop["kind"]:
		"tree":
			if prop.get("species") in ["plum", "peach"] and prop.has("colors"):
				_box(p, y + 2.0, 0.7, 4.0, 0.7, Color("6d4133"))
				for i: int in 4:
					var q := p + Vector2.from_angle(i * 2.4) * 1.6
					_box(q, y + 3.8 + i * 0.6, 2.9, 1.9, 2.9, Color(prop["colors"][-1 - i % prop["colors"].size()]))
		"gate_tower", "gateway", "gate_frame", "moon_gate":
			_gate(p, y, prop)
		"compound_wall", "city_wall":
			var size := _span(prop).maxf(0.85)
			var stone: bool = prop["kind"] == "city_wall"
			var h: float = prop.get("height", 2.4) * (1.3 if stone else 0.86)
			var wall := Color(prop.get("wall", prop.get("colors", ["858273"])[0]))
			_box(p, y + h * 0.5 - 0.5, size.x, h + 1.0, size.y, wall)
			_box(p, y + h, size.x + 0.4, 0.6, size.y + 0.4, Color(prop.get("roof", "454b4e")))
			if stone:
				var axis := Vector2.RIGHT if size.x >= size.y else Vector2.DOWN
				var n := maxi(2, roundi(size.dot(axis) / 2.5))
				for i: int in n:
					_box(p + axis * size * ((i + 0.5) / n - 0.5), y + h + 0.65, 1.3, 1.1, 1.3, wall)
		"pagoda":
			if prop.has("tiers"):
				var tiers: int = prop["tiers"]
				var high: float = prop["height"] * 2.6
				var colours: Array = prop["colors"]
				for i: int in tiers:
					var w := 4.1 - 2.7 * i / tiers
					var top := y + high * (i + 1) / tiers
					_box(p, top - high / (2.0 * tiers), w, high / tiers, w, Color(colours[0]))
					_box(p, top - 0.6, w + 1.6, 0.95, w + 1.6, Color(colours[1]))
					_box(p, top, w + 0.8, 0.7, w + 0.8, Color(colours[1]).lightened(0.1))
				_box(p, y + high + 1.45, 1.0, 3.1, 1.0, Color(colours[2]))
		"overpass":
			var size := _span(prop)
			bottom = maxf(bottom, (local.x + local.y + size.y / 2.0) * 0.4631 - y * 0.7557)
			var h: float = prop.get("elevation", 1.2)
			var rail := Color(prop.get("rail", "53565d"))
			var deck := Color(prop.get("colors", ["906344"])[0])
			var axis := Vector2.RIGHT if size.x > size.y else Vector2.DOWN
			var across := Vector2(axis.y, axis.x)
			var plank := size * across + size * axis / 12.9
			for i: int in range(-6, 7):
				var q := p + axis * size * i / 13.0
				var top := y + h + i * i * (0.045 if prop.get("suspension", false) else -0.025)
				_box(q, top, plank.x, 1.6, plank.y, deck.lightened(0.05 * (i % 2)))
				for side: float in [-1.0, 1.0]:
					var edge := q + across * size * side * 0.47
					var bar := axis * size / 12.0 + across * 0.7
					_box(edge, top + 1.4, bar.x, 1.0, bar.y, rail)
					if i % 3 == 0:
						_box(edge, top + 1.5, 1.0, 2.7, 1.0, rail.lightened(0.2))
		"stall":
			var cloth: Array = prop.get("awning", [])
			if not cloth.is_empty():
				var size := _span(prop)
				_box(p, y + 1.1, size.x, 2.2, size.y, Color("885432"))
				for i: int in 3:
					var q := p + Vector2((i - 1) * size.x / 3.0, 0)
					_box(q, y + 3.0, size.x / 3.0 + 0.2, 0.9, size.y + 0.9, Color(cloth[i % cloth.size()]))
		"yurt":
			var width := _span(prop).x * 1.5
			var felt := Color(prop["felt"])
			var band := Color(prop["band"])
			for i: int in 5:
				var w := width * (1.0 - maxf(i - 1, 0) * 0.22)
				for axis: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
					var size := Vector2.ONE * w - axis * w * 0.38
					_box(p, y + 1.1 + i * 1.12, size.x, 2.2, size.y, band if i == 1 else felt)
			_box(p + Vector2.DOWN * width * 0.5, y + 1.5, 1.9, 3.0, 0.8, Color("734532"))
			_box(p, y + 6.6, 1.7, 0.6, 1.7, band)
		"horse", "camel":
			var coat := Color(prop.get("coat", "aa6e38"))
			_box(p, y + 1.8, 3.0, 1.4, 1.4, coat)
			for side: float in [-1.0, 1.0]:
				_box(p + Vector2(side, 0), y + 0.7, 0.55, 1.4, 1.2, coat.darkened(0.4))
			_box(p + Vector2(1.4, 0), y + 2.7, 0.9, 1.9, 1.0, coat)
			_box(p + Vector2(2.0, 0), y + 3.5, 1.5, 0.8, 1.0, coat)
			if prop["kind"] == "camel":
				_box(p, y + 2.5, 1.1, 1.3, 1.3, coat)
		"fence":
			if prop.get("style") == "corral":
				var span := _span(prop)
				var axis := Vector2.RIGHT if span.x >= span.y else Vector2.DOWN
				var rail := axis * span + Vector2.ONE * 0.42
				for i: int in 5:
					_box(p + axis * span * (i * 0.25 - 0.5), y + 1.2, 0.65, 2.4, 0.65, Color("69391e"))
				_box(p, y + 1.8, rail.x, 0.5, rail.y, Color("9d6a3d"))
		"cargo":
			if prop.get("shipment", false):
				for i: int in 3:
					var q := p + Vector2(i * 2.3 - 2.3, i % 2)
					_box(q, y + 1.5, 2.3, 3.0, 3.5, Color("945432").lightened(0.1 * i))
					_box(q, y + 3.2, 2.1, 0.5, 3.4, Color("e4b472"))
		"stele":
			if _ravine.has_area() and prop.has("colors"):
				_box(p, y + 3.2, 2.4, 6.4, 1.4, Color(prop["colors"][0]))
				_box(p + Vector2(0, 0.75), y + 3.5, 0.5, 3.9, 0.25, Color(prop.get("letters", "c7a873")))
		"lantern_post":
			if _ravine.has_area() and prop.has("lamp"):
				_box(p, y + 2.9, 0.65, 5.8, 0.65, Color("382e32"))
				_box(p, y + 5.7, 2.2, 2.7, 2.2, Color(prop["lamp"]))
				_box(p, y + 7.4, 3.0, 0.6, 3.0, Color("17232b"))
		"campfire":
			_box(p, y + 0.35, 3.0, 0.7, 3.0, Color("802f1a"))
			_box(p, y + 1.15, 2.1, 1.4, 2.1, Color("fa6212"))
			_box(p, y + 2.2, 1.2, 1.7, 1.2, Color("ffcc4b"))
		"cairn":
			if prop.has("ribbons") and prop.has("colors"):
				for i: int in 6:
					var w := 8.5 - i * 1.1
					_box(p, y + i + 0.5, w, 1.2, w, Color(prop["colors"][i % prop["colors"].size()]))
		"banner", "pole_banner":
			if not prop.has("cloth"):
				return
			var h: float = minf(14.0, prop.get("height", 4.0) * 2.6)
			_box(p, y + h * 0.5, 0.6, h, 0.6, Color("5e4229"))
			_box(p + Vector2(2.3, 0), y + h - 1.5, 4.7, 3, 0.6, Color(prop["cloth"]))
		"mound", "dig_pit":
			if not prop.has("strata"):
				return
			var size := _span(prop)
			var strata: Array = prop["strata"]
			var dug: bool = prop["kind"] == "dig_pit"
			for i: int in 3:
				var w := size * (1.6 - 0.4 * i)
				_box(p, y + 0.6 + i * (0.21 if dug else 1.35), w.x, 1.4, w.y, Color(strata[i]).darkened(0.28 * i if dug else 0.0))
		"derrick":
			var h: float = prop.get("height", 4.6) * 2.9
			for side: float in [-1.0, 1.0]:
				_box(p + Vector2(3.0 * side, 0), y + h * 0.5, 1.2, h, 1.2, Color("55341f"))
			_box(p, y + h, 9.2, 1.2, 1.2, Color("8b522b"))
			_box(p, y + h * 0.68, 0.5, h * 0.56, 0.5, Color("533521"))
			_box(p, y + h * 0.4, 2.3, 1.6, 2.3, Color("71513e"))
		"sky_pillar":
			var h: float = prop["height"] * 2.1
			var ring: Dictionary = prop["paving_ring"]
			for i: int in 32:
				var q := p + Vector2.from_angle(i * TAU / 32.0) * float(ring["outer"]) * scale
				_box(q, y + 0.6, 2.2, 0.55, 2.2, Color(ring["ochre"] if i % 4 == 0 else ring["jade"]))
			_box(p, y + 1.0, 6.0, 2.0, 6.0, Color(ring["inset"]))
			_box(p, y + h * 0.5, 3.1, h, 3.1, Color(prop["colors"][0]))
			for t: float in [0.16, 0.86, 1.0]:
				_box(p, y + t * h, 3.8, 0.9, 3.8, Color(prop["bands"]))
		"pavilion_roof":
			var roof := Color(String(prop["roof"]).get_slice(":", 0))
			var size := Vector2(prop["size"][0], prop["size"][1]) * scale / VoxelMapGeometry.UNIT
			if size.x < 7.0 and size.y < 7.0:
				size *= 1.55
			var h: float = prop["elevation"] * 1.7
			for corner: Vector2 in [Vector2.ONE, -Vector2.ONE, Vector2(1,-1), Vector2(-1,1)]:
				_box(p + corner * size * 0.42, y + h * 0.5 - 1.0, 0.68, h + 2.0, 0.68, Color(prop["timber"]))
			_roof(p, size, y + h, roof, size.x >= size.y)
			if prop.get("double", false):
				_roof(p, size * 0.66, y + h + 3.3, roof, true)
		"great_stump":
			_box(p, y + 1.7, 5.6, 3.4, 5.6, Color(prop["colors"][1]))
			_box(p, y + 3.5, 5.0, 0.5, 5.0, Color(prop["rings"]))
			_box(p, y + 3.8, 2.7, 0.4, 2.7, Color("271e26"))
		"great_tree":
			var h: float = prop["height"] * 1.45
			_box(p, y + h * 0.45, 1.7, h, 1.7, Color("573828"))
			for i: int in 9:
				var q := p + Vector2.from_angle(i * 2.4) * h * (0.25 + sin(i) * 0.08)
				var shade := Color(prop["needles"][i % prop["needles"].size()])
				_box(q, y + h * (0.69 + 0.04 * i), h * 0.46, h * 0.27, h * 0.39, shade)
				_box(q, y + h * (0.83 + 0.04 * i), h * 0.31, h * 0.12, h * 0.24, shade.lightened(0.12))
		"great_pine":
			var h: float = prop["height"] * 1.7
			_box(p, y + h * 0.46, 1.9, h, 1.9, Color("61341e"))
			for i: int in 5:
				var q := p + Vector2.from_angle(i * 2.4) * (4.0 - i * 0.7)
				_box(q, y + h * (0.59 + i * 0.11), 7.6 - 0.5 * i, 3.0, 6.5, Color("114939").lightened(i * 0.052))
		"stone_bridge":
			var span: float = prop["size"][0] * scale / VoxelMapGeometry.UNIT
			var half: float = prop["size"][1] * scale / VoxelMapGeometry.UNIT * 0.5
			for i: int in range(-5, 6):
				var q := p + Vector2(i * 0.1 * span, 0)
				var top := y + 2.4 - i * i * 0.07
				_box(q, top - 1.1, span * 0.11, 2.2, 2.0 * half, Color(prop["colors"][absi(i) % 4]))
				for side: float in [-half, half]:
					_box(q + Vector2(0, side), top + 0.5, span * 0.11, 1.1, 0.44, Color(prop["voussoir"]))
		"waterfall":
			var h: float = prop["top"] * 1.55
			for i: int in range(-5, 6):
				var high := h * (1.04 - 0.022 * i * i) + sin(i * 1.5) * 1.3
				var base := p + Vector2(i * 1.6, -3.3 + absf(i) * 0.4)
				_box(base, y + high * 0.5 - 1.0, 1.7, high + 2.0, 6.0, Color("455753").lightened(0.05 * cos(i)))
				_box(base, y + high, 1.7, 1.0, 5.8, Color("486741"))
			for i: int in 5:
				var q := p + Vector2(i - 2, 0.8)
				_box(q, y + h * 0.5, 1.1, h, 1.6, Color("72c2c3") if i % 2 else Color("d2f0e3"))
				_box(q + Vector2.DOWN, y + 1.15, 1.3, 1.0, 1.4 + sin(i), Color("cfeee5"))
			_box(p + Vector2(0, 3), y + 0.5, 7, 0.8, 6, Color("51a9a3"))
		"cave_mouth":
			var h: float = prop["height"] * 2.3
			for i: int in range(-3, 4):
				var tall := h + 4.0 - absf(i) * 1.1
				_box(p + Vector2(i * 1.5, 0), y + tall * 0.5, 1.55, tall, 3.4, _crag.lightened(0.16))
			_box(p + Vector2(0, 1.8), y + h * 0.5, 4.0, h, 0.9, Color("231e27"))
		"pool":
			_box(p, y + 0.65, 5.0, 0.6, 3.8, Color("459c9d"))
		"stalagmites":
			var h: float = prop["height"] * 3.6
			for i: int in 3:
				var q := p + Vector2(i * 1.8 - 1.8, sin(i * 2.0))
				var tip := h * (1.0 - absi(i - 1) * 0.36)
				_box(q, y + tip * 0.4, 1.8, tip * 0.8, 1.8, Color(prop["colors"][1]))
				_box(q, y + tip * 0.9, 1.0, tip * 0.2, 1.0, Color(prop["colors"][2]))
		"standing_rock":
			if _crag.a > 0.0:
				var h: float = prop["height"] * 2.8
				_box(p, y + h * 0.5, 3.5, h, 3.0, _crag)
				_box(p + Vector2(0.4, 0.0), y + h, 2.6, 1.6, 2.6, _crag.lightened(0.22))
		"iron_chain":
			_box(p, y + 1.5, 3.2, 5.0, 3.2, Color("77452f"))
			for i: int in 6:
				_box(p + Vector2(1.0, i * 0.62), y + 3.6 - i * 0.5, 0.8, 1.0, 0.8, Color("272435") if i % 2 else Color("979898"))
		"jetty":
			var pier := _span(prop)
			_box(p, y + 0.7, pier.x, 1.4, pier.y, Color("96643c"))
			for side: float in [-1.0, 1.0]:
				_box(p + pier * Vector2(side, 1.0) * 0.45, y - 2.0, 0.8, 7.5, 0.8, Color("5b3826"))
		"ferry", "skiff":
			var surface: float = water_level if _riverside else y
			if prop.has("rig"):
				bottom = maxf(bottom, (local.x + local.y + _span(prop).y * 0.5) * 0.4631 - surface * 0.7557)
				_coaster(p, surface, prop)
				return
			var ferry: bool = prop["kind"] == "ferry"
			var hull := Vector2(3.7, 9.5) if ferry else Vector2(6.0, 2.2)
			_box(p, surface + 0.9, hull.x, 1.9, hull.y, Color(prop["colors"][0]))
			if ferry:
				_box(p, surface + 2.8, 3.3, 2.0, 4.2, Color(prop["canopy"][0]))
			else:
				_box(p + Vector2(2, 0), surface + 2.6, 0.8, 1.5, 0.8, Color("ff9539"))
		"notice_post":
			if prop.has("trigram"):
				_box(p, y + 1.7, 0.9, 4.0, 0.9, Color("583c29"))
				_box(p, y + 3.0, 3.3, 2.0, 0.8, Color(prop["paper"]))
				_box(p, y + 4.3, 4.1, 0.7, 1.6, Color(prop["colors"][2]))


func _span(prop: Dictionary) -> Vector2:
	var size := Vector2(prop["size"][0], prop["size"][1]) * scale / VoxelMapGeometry.UNIT
	return Vector2(size.y, size.x) if absi(int(prop.get("rotation", 0))) == 90 else size


func _gate(p: Vector2, y: float, prop: Dictionary) -> void:
	var size := _span(prop) if prop.has("size") else Vector2(prop["opening"] * scale / VoxelMapGeometry.UNIT, 1.0)
	var along_x := size.x >= size.y
	var axis := Vector2.RIGHT if along_x else Vector2.DOWN
	size = size.maxf(1.5) + axis * maxf(0.0, 7.0 - size.dot(axis))
	var tower: Dictionary = prop.get("tower", {})
	var wall := Color(prop.get("colors", [prop.get("posts", prop.get("timber", "7a3931"))])[0])
	var h: float = prop.get("height", 3.5) * 1.55
	var pier := size - axis * size * 0.74
	for side: float in [-1.0, 1.0]:
		_box(p + size * axis * 0.37 * side, y + h * 0.5 - 0.5, pier.x, h + 1.0, pier.y, wall)
	_box(p, y + h, size.x, 1.7, size.y, wall)
	if not tower.is_empty():
		_box(p, y + h + 1.9, size.x * 0.87, 2.8, size.y * 0.87, Color("843c2e"))
		h += 3.0
	if prop.has("roof") or tower.has("roof"):
		var roof := Color(String(tower.get("roof", prop.get("roof", ""))).get_slice(":", 0))
		_roof(p, size, y + h + 0.7, roof, along_x)
		if tower.get("double", false):
			_roof(p, size * 0.72, y + h + 4.2, roof, along_x)


func _coaster(p: Vector2, surface: float, prop: Dictionary) -> void:
	var size := _span(prop)
	var dyes := {"ochre": "b37034", "indigo": "315965", "vermilion": "a34634", "fishing": "945932"}
	var dye := Color(dyes[prop["rig"]])
	_box(p, surface + 0.75, size.x, 1.6, size.y, Color("613824"))
	_box(p, surface + 1.6, size.x + 0.5, 0.6, size.y * 0.85, dye)
	_box(p + Vector2(0, size.y * 0.24), surface + 2.5, size.x, 1.7, size.y * 0.33, dye.lightened(0.2))
	if prop["kind"] == "ferry":
		_box(p, surface + 7.3, 0.8, 12.0, 0.8, Color("552e20"))
		_box(p, surface + 9.7, size.x + 2.4, 1.5, 1.2, Color("efc982"))
		_box(p + Vector2(1.5, 0), surface + 12.4, 3.0, 1.6, 0.7, dye)


## Simplify each real footprint to plaster, timber, windows and curved tiled eaves.
func _house(b: Dictionary) -> void:
	var footprint: Rect2 = b["footprint"]
	var local: Vector2 = footprint.get_center()
	var size: Vector2 = footprint.size
	var p: Vector2 = anchor + local
	var base: float = height(local)
	var h: float = b.get("height", 3.0) * 1.65
	var wall := Color(b["wall"] if b.has("wall") else b.get("bands", b.get("brick"))[0])
	if b.get("construction") == "iron_bars":
		for side: float in [-1.0, 1.0]:
			_box(p + Vector2(0, side * size.y * 0.5), base + 1.0, size.x, 2.0, 0.6, wall)
		return
	if b.get("roof_form") == "none":
		if b.get("portals", []).is_empty():
			_box(p, base + h * 0.5, size.x, h, size.y, wall)
		else:
			var axis := Vector2.RIGHT if size.x >= size.y else Vector2.DOWN
			var gap: float = b["doorway_width"] * scale
			var wing := size - axis * (size.dot(axis) + gap) * 0.5
			for side: float in [-1.0, 1.0]:
				_box(p + axis * side * (wing.dot(axis) + gap) * 0.5, base + h * 0.5, wing.x, h, wing.y, wall)
		return
	var roof := Color(String(b["roof"]).get_slice(":", 0))
	if b.get("construction") == "cloth":
		_box(p, base + h * 0.4, size.x, h * 0.8, size.y, wall)
		for i: int in 4:
			_box(p, base + h * 0.8 + i * 0.72, size.x + 0.5, 0.8, size.y * (1.0 - 0.24 * i), roof.lightened(i * 0.06))
	elif b.get("gatehouse", false):
		var along_x: bool = size.x >= size.y
		var axis := Vector2.RIGHT if along_x else Vector2.DOWN
		for side: float in [-1.0, 1.0]:
			var pier := size - axis * size * 0.64
			_box(p + axis * side * size * 0.32, base + h * 0.35 - 1.0, pier.x, h * 0.7 + 2.0, pier.y, wall)
		_box(p, base + h * 0.8, size.x, h * 0.4, size.y, wall.lightened(0.08))
		_roof(p, size, base + h, roof, along_x)
	elif b.has("gate") and size.x > 2.5 * size.y:
		for side: float in [-1.0, 1.0]:
			var wing := p + Vector2(side * size.x * 0.34, 0)
			_box(wing, base + h * 0.4 - 1.0, size.x * 0.32, h * 0.8 + 2.0, size.y, wall)
			_box(wing, base + h * 0.8, size.x * 0.34, 0.8, size.y + 1.0, roof)
			_box(p + Vector2(side * size.x * 0.14, 0), base + h * 0.65, 1.3, h * 1.3, size.y, Color(b.get("posts", b.get("timber", "853e24"))))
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
