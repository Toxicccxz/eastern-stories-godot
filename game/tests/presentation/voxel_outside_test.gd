extends RefCounted

## 地图外面 (DECISIONS「地图外面」): past the map's edge there is the land far below and the mist
## at the map's foot, not a flat colour. The footprint the mist hugs, what each map's config asks
## for, where in the land's picture a place lies, and the layers on live maps — a road, a room,
## a cave — following the eye. Presentation only: the 2D map is not asked anything here.
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const Still := preload("res://tests/runtime/snow_south_road_test.gd")
var assertions: int = 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	_test_footprint()
	_test_configs()
	_test_land_under()
	_test_sides()
	_test_shallow_sides()
	_test_drift()
	var session: WorldSessionController = Work.create_session(tree)
	session.configure_npc_ambience_random_source(Still.Still.new())
	await _frames(tree, 4)
	await _test_road(tree, session)
	await _test_room(tree, session)
	await _test_cave(tree, session)
	await _test_pit(tree, session)
	await _test_boughs(tree, session)
	session.free()
	await _frames(tree, 2)
	return {"assertions": assertions, "failures": failures}


## One texel a patch: 0 on the land, rising with the distance, full at REACH patches and beyond.
func _test_footprint() -> void:
	var patches: Dictionary[Vector2i, bool] = {}
	for y: int in range(-2, 2):
		for x: int in range(3, 9):
			patches[Vector2i(x, y)] = true
	var footprint: Dictionary = VoxelOutside._footprint(patches)
	var origin: Vector2 = footprint["origin"]
	var size: Vector2 = footprint["size"]
	var image: Image = footprint["image"]
	var margin: int = VoxelOutside.REACH + 2
	_check(origin == Vector2(3 - margin, -2 - margin) and size == Vector2(6 + margin * 2, 4 + margin * 2), "the footprint's picture reaches past the land on every side: %s %s" % [origin, size])
	var on_land: bool = true
	for patch: Vector2i in patches:
		on_land = on_land and image.get_pixel(patch.x - int(origin.x), patch.y - int(origin.y)).r == 0.0
	_check(on_land, "every patch of the land is 0 in its footprint")
	var rising: bool = true
	var last: float = 0.0
	for step: int in range(1, VoxelOutside.REACH + 1):
		var here: float = image.get_pixel(8 + step - int(origin.x), 0 - int(origin.y)).r
		rising = rising and here > last
		last = here
	_check(rising and last >= 0.99, "the footprint rises patch by patch away from the land, full at its reach: %.2f" % last)
	_check(image.get_pixel(0, 0).r >= 0.99, "far from the land the footprint is full")
	var one_off: float = image.get_pixel(9 - int(origin.x), 0 - int(origin.y)).r * VoxelOutside.REACH
	_check(absf(one_off - 1.0) < 0.1, "a patch beside the land is one patch away: %.2f" % one_off)
	var room: Dictionary[Vector2i, String] = {Vector2i(8, 8): "floor_wood", Vector2i(24, 8): "floor_wood", Vector2i(40, 8): "floor_wood", Vector2i(-8, -8): "blocked"}
	var under: Dictionary[Vector2i, bool] = VoxelOutside.patches_of(room)
	_check(under.size() == 3 and under.has(Vector2i(0, 0)) and under.has(Vector2i(1, 0)) and under.has(Vector2i(-1, -1)), "a room's footprint is the patches under its cells: %s" % [under.keys()])


## Every map's voxel config says nothing ("land") or "mist"; the underground ones say "mist".
func _test_configs() -> void:
	_check(VoxelOutside.kind_of({}) == "land" and VoxelOutside.kind_of({"outside": "mist"}) == "mist", "a map shows the land below unless its config says mist")
	var kinds: Dictionary[String, String] = {}
	var unknown: Array[String] = []
	for region: String in DirAccess.get_directories_at("res://data"):
		var folder: String = "res://data/%s/voxel" % region
		if not DirAccess.dir_exists_absolute(folder):
			continue
		for file: String in DirAccess.get_files_at(folder):
			if not file.ends_with(".json"):
				continue
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(file)))
			if not parsed is Dictionary or not (parsed as Dictionary).has("indoor"):
				continue
			var kind: String = String((parsed as Dictionary).get("outside", "land"))
			kinds["%s/%s" % [region, file.get_basename()]] = kind
			if not kind in VoxelOutside.KINDS:
				unknown.append("%s/%s: %s" % [region, file, kind])
	_check(kinds.size() > 150 and unknown.is_empty(), "every map's \"outside\" is one the view knows: %s" % [unknown])
	var dark: Array[String] = []
	for map: String in ["oldpine/cave", "oldpine/caves", "goathill/caverns", "green/cave", "snow/cellar", "city/cellar", "niling/dungeon", "chuenyu/prison", "imperial/well_tunnel", "sanyen/tunnels", "village/icecave", "village/seal_chamber", "death/realm", "death/inn1_house"]:
		if kinds.get(map, "") != "mist":
			dark.append(map)
	_check(dark.is_empty(), "no land shows under a cave, a cellar, the lake's ice or the 阴间: %s" % [dark])
	var open: Array[String] = []
	for map: String in ["snow/outdoor", "snow/inn", "city/main", "guanbei/steppe", "lancheng/terrace", "oldpine/tree", "choyin/summit"]:
		if kinds.get(map, "") != "land":
			open.append(map)
	_check(open.is_empty(), "the land shows under the towns, their rooms and the heights: %s" % [open])


## Where a place lies on the 沙盘 is the part of the land under it; a window never leaves the picture.
func _test_land_under() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var inside: bool = true
	var spots: Dictionary[StringName, Vector2] = {}
	for cell: AtlasCell in catalog.atlas().cells():
		var at: Vector2 = VoxelOutside.land_under(cell.map_id)
		spots[cell.map_id] = at
		inside = inside and at.x >= VoxelOutside.LAND_INSET.x - 0.001 and at.x <= 1.001 - VoxelOutside.LAND_INSET.x and at.y >= VoxelOutside.LAND_INSET.y - 0.001 and at.y <= 1.001 - VoxelOutside.LAND_INSET.y
	_check(spots.size() > 20 and inside, "every place's window of the land has its middle inside the picture")
	_check(spots[&"snow.outdoor"].distance_to(spots[&"city.main"]) > 0.05, "雪亭镇 and 京师 stand over different land: %s %s" % [spots[&"snow.outdoor"], spots[&"city.main"]])
	var same: Array[String] = []
	var places: Array[StringName] = spots.keys()
	for i: int in places.size():
		for j: int in range(i + 1, places.size()):
			if spots[places[i]].distance_to(spots[places[j]]) < 0.004:
				same.append("%s = %s" % [places[i], places[j]])
	_check(same.is_empty(), "no two places stand over the same land: %s" % [same])
	_check(VoxelOutside.land_under(&"snow.inn") == spots[&"snow.outdoor"], "a room stands over its town's land")
	_check(VoxelOutside.land_under(&"no.such.map") == Vector2(0.5, 0.5), "a map no place holds stands over the picture's middle")
	var land: Texture2D = load(VoxelOutside.LAND)
	var whole: Texture2D = load("res://assets/textures/atlas/land.png")
	_check(land != null and land.get_width() == 2048 and absf(float(land.get_height()) / land.get_width() - float(whole.get_height()) / whole.get_width()) < 0.002, "the small land picture is the 沙盘's land, its shape kept")


## The base under the sides stays one closed mesh; the wear and the ragged foot are their own.
func _test_sides() -> void:
	var cells: Dictionary[Vector2i, String] = {}
	for y: int in 6:
		for x: int in 8:
			cells[Vector2i(8 + x * 16, 8 + y * 16)] = "grass"
	var land := VoxelLandmass.new()
	land.build(cells, [], {"minimum_margin": 16.0, "maximum_margin": 48.0, "depth": 2.4})
	var holder := Node3D.new()
	land.make_base(holder)
	var base := holder.get_node_or_null("LandmassCutaway") as MeshInstance3D
	var wear := holder.get_node_or_null("LandmassWear") as MeshInstance3D
	var foot := holder.get_node_or_null("LandmassFoot") as MeshInstance3D
	_check(base != null and wear != null and foot != null and holder.get_child(0) == base, "the sides are the base, its wear and its foot")
	if base != null and foot != null:
		var lowest: float = 0.0
		for point: Vector3 in base.mesh.get_faces():
			lowest = minf(lowest, point.y)
		_check(is_equal_approx(lowest, -land.depth), "the base ends at the landmass's depth: %.2f" % lowest)
		var highest: float = -INF
		var deepest: float = 0.0
		for point: Vector3 in foot.mesh.get_faces():
			highest = maxf(highest, point.y)
			deepest = minf(deepest, point.y)
		_check(is_equal_approx(highest, -land.depth) and deepest <= -land.depth - 1.5 and deepest >= -land.depth - 3.5, "the foot hangs under the base, a few units at most: %.2f to %.2f" % [highest, deepest])
		var ends: Dictionary[int, bool] = {}
		for point: Vector3 in foot.mesh.get_faces():
			if point.y < -land.depth - 1.4:
				ends[roundi(point.y * 100.0)] = true
		_check(ends.size() >= 3, "the foot ends at different depths from side to side: %s" % [ends.keys()])
		var rims: int = 0
		var colours: PackedColorArray = base.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		var points: PackedVector3Array = base.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var stone: Color = Color("9b8966").lerp(Color("a8a294"), 0.55).srgb_to_linear()
		for i: int in points.size():
			# (A mesh keeps its colours in bytes.)
			if absf(colours[i].r - stone.r) < 0.01 and absf(colours[i].g - stone.g) < 0.01 and absf(colours[i].b - stone.b) < 0.01 and points[i].y <= -0.2 and points[i].y >= -0.55:
				rims += 1
		_check(rims > 50, "a rim of stone runs under the turf all round: %d corners" % rims)
	holder.free()


## A shallow landmass keeps its bands in order, its base closed and its wear on its own sides.
func _test_shallow_sides() -> void:
	var cells: Dictionary[Vector2i, String] = {}
	for y: int in 6:
		for x: int in 8:
			cells[Vector2i(8 + x * 16, 8 + y * 16)] = "grass"
	for depth: float in [0.8, 1.0, 2.4, 6.0]:
		var land := VoxelLandmass.new()
		land.build(cells, [], {"minimum_margin": 16.0, "maximum_margin": 48.0, "depth": depth})
		var ordered: bool = is_equal_approx(land.depth, depth)
		for at: Vector3 in [Vector3.ZERO, Vector3(3.5, 0.0, -1.0), Vector3(-2.0, 0.0, 6.5), Vector3(11.0, 0.0, 4.0)]:
			for band: int in range(0, VoxelLandmass.FOOT + 2):
				ordered = ordered and land._level(at, band) > land._level(at, band + 1)
		_check(ordered, "at depth %.1f every band of the side lies under the one above" % depth)
		var holder := Node3D.new()
		land.make_base(holder)
		var base := holder.get_node("LandmassCutaway") as MeshInstance3D
		var wear := holder.get_node("LandmassWear") as MeshInstance3D
		_check(_closed(base.mesh), "at depth %.1f the base is one closed mesh" % depth)
		var inside: bool = true
		for point: Vector3 in wear.mesh.get_faces():
			inside = inside and point.y >= -depth - 0.001 and point.y <= -minf(0.22, depth * 0.2) + 0.001
		_check(inside, "at depth %.1f the stains and stones stay under the rim and inside the base" % depth)
		holder.free()


## The wind turns all the time: what it has carried the mist so far stays, and the far layer goes
## under whatever a map shows below itself, never out of the camera's reach.
func _test_drift() -> void:
	var patches: Dictionary[Vector2i, bool] = {Vector2i.ZERO: true}
	var outside := VoxelOutside.new()
	outside.setup(patches, 2.0, Vector2.INF, false)
	var far := outside.get_node("Far") as MeshInstance3D
	_check(not outside.has_land() and not (outside.get_node("Mist") as MeshInstance3D).visible and far.visible, "with no land and no foot there is the far haze alone")
	outside.advance(1.0, Vector3.ZERO, null, Color.GRAY, Vector2(1.0, 0.0), 0.0)
	var first: Vector2 = outside._drift
	outside.advance(1.0, Vector3.ZERO, null, Color.GRAY, Vector2(0.0, 1.0), 0.0)
	var turned: Vector2 = outside._drift
	_check(first.is_equal_approx(Vector2(0.35, 0.0)) and turned.is_equal_approx(Vector2(0.35, 0.35)), "the wind turning carries on from where the mist is: %s then %s" % [first, turned])
	outside.advance(1.0, Vector3.ZERO, null, Color.GRAY, Vector2(0.0, 1.0), 1.0)
	_check(outside._drift.is_equal_approx(Vector2(0.35, 2.1)) and ((far.material_override as ShaderMaterial).get_shader_parameter("drift") as Vector2).is_equal_approx(outside._drift), "a stronger wind carries it faster, and the layers are told how far: %s" % outside._drift)
	var rest: float = far.position.y
	outside.lower(0.0)
	_check(is_equal_approx(rest, -(2.0 + VoxelOutside.FAR_UNDER)) and is_equal_approx(far.position.y, rest), "a map with nothing under it keeps the far layer where it is: %.2f" % rest)
	outside.lower(-16.0)
	_check(is_equal_approx(far.position.y, -16.0 - VoxelOutside.FAR_CLEAR), "under a pit 16 deep the far layer lies below its floor: %.2f" % far.position.y)
	outside.lower(-100.0)
	_check(is_equal_approx(far.position.y, -VoxelOutside.FAR_DEEPEST), "and never further down than the camera reaches: %.2f" % far.position.y)
	outside.free()


func _test_road(tree: SceneTree, session: WorldSessionController) -> void:
	var map := MapPlaces.enter(session, &"snow.sroad5", &"snow.sroad5.waterfog_return")
	_check(map != null, "on the 青石官道 (its own map, 路甲)")
	if map == null:
		return
	var view: WorldVoxelView = await _built(tree, map)
	var outside: VoxelOutside = view.geometry.outside
	_check(outside != null and outside.has_land(), "the land shows far under the town")
	if outside == null:
		return
	var depth: float = view.geometry.landmass.depth
	var mist := outside.get_node("Mist") as MeshInstance3D
	var far := outside.get_node("Far") as MeshInstance3D
	_check(mist.position.y < -depth and mist.position.y > -depth - 1.0, "the mist lies just under the sides' foot: %.2f" % mist.position.y)
	_check(far.position.y < mist.position.y - 5.0 and _seen_at(view, far.position.y) < view.camera.far, "the far layer lies well under it, inside the camera's reach: %.2f, %.1f of %.1f" % [far.position.y, _seen_at(view, far.position.y), view.camera.far])
	_check(_seen_at(view, -VoxelOutside.FAR_DEEPEST) < view.camera.far, "as deep as it may ever go is still inside the camera's reach: %.1f" % _seen_at(view, -VoxelOutside.FAR_DEEPEST))
	_check(view.geometry.get_node_or_null("LandmassFoot") != null, "the town's landmass has its ragged foot")
	var material := far.material_override as ShaderMaterial
	var eye := Vector3(view._target.x, 0.0, view._target.z)
	_check(Vector3(far.position.x, 0.0, far.position.z).distance_to(eye) <= 0.75 and Vector3(mist.position.x, 0.0, mist.position.z).distance_to(eye) <= 0.75, "both layers lie under the eye")
	_check((material.get_shader_parameter("sky") as Color).is_equal_approx(view.lighting.environment.background_color), "they take the sky's colour of the moment")
	_check((material.get_shader_parameter("land_centre") as Vector2).is_equal_approx(VoxelOutside.land_under(&"snow.highway")), "the land below is the 青石官道's part of the world")
	# The eye walks: the layers follow, the land's picture only a little (that is its distance).
	var before: Vector3 = far.position
	MapPlaces.release()
	await MapPlaces.drive(tree, map, MapPlaces.zone_spot(map, &"snow.sroad4"))
	await _frames(tree, 30)
	var now := Vector3(view._target.x, 0.0, view._target.z)
	_check(far.position.distance_to(before) > 2.0 and Vector3(far.position.x, 0.0, far.position.z).distance_to(now) <= 0.75, "the layers follow the eye along the road: %s to %s" % [before, far.position])
	_check((material.get_shader_parameter("focus") as Vector3).is_equal_approx(view._target), "the land's picture is told where the eye rests")
	view.set_frame("night", true)
	await _frames(tree, 4)
	_check((material.get_shader_parameter("sky") as Color).is_equal_approx(view.lighting.environment.background_color), "by night they take the night's sky")
	view.set_frame("day", true)


func _test_room(tree: SceneTree, session: WorldSessionController) -> void:
	var map := MapPlaces.enter(session, &"snow.inn.main_floor", &"snow.inn.main_floor.player_birth")
	_check(map != null, "in 饮风客栈")
	if map == null:
		return
	var view: WorldVoxelView = await _built(tree, map)
	var outside: VoxelOutside = view.geometry.outside
	_check(view.geometry.landmass == null and outside != null and outside.has_land(), "a room has no landmass and still stands over its town's land")
	if outside != null:
		_check((outside.get_node("Mist") as MeshInstance3D).position.y < -1.0, "the mist lies under the room's floor")


func _test_cave(tree: SceneTree, session: WorldSessionController) -> void:
	var map := MapPlaces.enter(session, &"oldpine.cave.waterfall_passage", &"oldpine.cave.waterfall_passage.vine_landing")
	_check(map != null, "in the cave behind the waterfall")
	if map == null:
		return
	var view: WorldVoxelView = await _built(tree, map)
	var outside: VoxelOutside = view.geometry.outside
	_check(outside != null and not outside.has_land(), "under a cave there is only the mist, in the cave's own dark")
	if outside != null:
		var sky: Color = (outside.get_node("Far") as MeshInstance3D).material_override.get_shader_parameter("sky")
		_check(sky.is_equal_approx(view.lighting.environment.background_color) and sky.get_luminance() < 0.2, "the mist under the cave takes the cave's dark: %s" % sky)


## A map with a chasm (the 锁云深渊 under 泉玉山's rope bridge): the mist and the far layer leave
## the pit open down to its own floor.
func _test_pit(tree: SceneTree, session: WorldSessionController) -> void:
	var map := MapPlaces.enter(session, &"chuenyu.west_castle", &"chuenyu.west_castle.wall_arrival")
	_check(map != null and map.map_id() == &"chuenyu.main", "on 泉玉山")
	if map == null:
		return
	var view: WorldVoxelView = await _built(tree, map)
	var outside: VoxelOutside = view.geometry.outside
	var floor_at: float = view.geometry.cliffs.lowest()
	_check(floor_at <= -15.0 and view.geometry.lowest <= floor_at, "the chasm's floor is the lowest thing the map shows: %.1f, %.1f" % [floor_at, view.geometry.lowest])
	if outside != null:
		var far := outside.get_node("Far") as MeshInstance3D
		_check(far.position.y <= floor_at - VoxelOutside.FAR_CLEAR + 0.001 and _seen_at(view, far.position.y) < view.camera.far, "the far layer lies under the chasm's floor, still in the camera's reach: %.2f" % far.position.y)
		_check((outside.get_node("Mist") as MeshInstance3D).visible and outside.has_land(), "the mountain keeps its mist and the land below")


## Boughs in the air (the big pine's crown, no landmass's base): no mist at a foot there is not,
## and the far layer under the forest floor the map shows far down.
func _test_boughs(tree: SceneTree, session: WorldSessionController) -> void:
	var map := MapPlaces.enter(session, &"oldpine.tree.canopy", &"oldpine.tree.canopy.tree1_landing")
	_check(map != null, "up the big pine")
	if map == null:
		return
	var view: WorldVoxelView = await _built(tree, map)
	var outside: VoxelOutside = view.geometry.outside
	_check(outside != null and outside.has_land() and view.geometry.lowest <= -13.0, "the crown shows the forest far under itself: %.1f" % view.geometry.lowest)
	if outside != null:
		_check(not (outside.get_node("Mist") as MeshInstance3D).visible, "boughs have no foot for the mist to lie at")
		var far := outside.get_node("Far") as MeshInstance3D
		_check(far.position.y <= view.geometry.lowest - VoxelOutside.FAR_CLEAR + 0.001, "the far layer lies under the forest floor seen from the crown: %.2f" % far.position.y)


## How far along the camera's sight the plane at height `y` is met at the top of the picture
## (the furthest of it the picture shows): inside camera.far or it is cut away.
func _seen_at(view: WorldVoxelView, y: float) -> float:
	var camera: Camera3D = view.camera
	var from: Vector3 = camera.global_position + camera.global_basis.y * camera.size * 0.5
	var sight: Vector3 = -camera.global_basis.z
	return (from.y - y) / -sight.y


## Whether every edge of `mesh` is shared by exactly two triangles.
func _closed(mesh: Mesh) -> bool:
	var points: PackedVector3Array = mesh.get_faces()
	var edges: Dictionary[String, int] = {}
	for i: int in range(0, points.size(), 3):
		for j: int in 3:
			var a: String = str(points[i + j])
			var b: String = str(points[i + (j + 1) % 3])
			var key: String = a + "/" + b if a < b else b + "/" + a
			edges[key] = edges.get(key, 0) + 1
	for count: int in edges.values():
		if count != 2:
			return false
	return not edges.is_empty()


func _built(tree: SceneTree, map: WorldMapController) -> WorldVoxelView:
	var view := map.get_node("MapView") as WorldVoxelView
	for frame: int in 60 * 30:
		if view._built:
			break
		await tree.process_frame
	await _frames(tree, 4)
	return view


func _frames(tree: SceneTree, count: int) -> void:
	for i: int in count:
		await tree.physics_frame
		await tree.process_frame


func _check(ok: bool, label: String) -> void:
	assertions += 1
	if not ok:
		failures.append(label)
