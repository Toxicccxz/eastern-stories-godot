extends RefCounted

## 京师 in the fixed-angle voxel view (d/city): the 青石 驿道 from 玉螺湖村 between its two woods to
## the old red 北门; the city of packed dark roofs inside its grey walls, the streets of worn stone;
## 护国道 past 护国寺's ochre walls, the 钱庄 and the 武器店; down the axis the altar square, the
## 紫禁城's vermilion wall and gold roofs between 神武门 in its chains and 午门 between its lions, the
## 校武场's yellow earth, the 天桥's stalls and lanterns; the 西街 and its 太白酒楼, the 东街 between
## the palace wall and the 尚书府's; the 南街, the 监狱 and 刑场 walled shut, the 南门. Five outer
## gates shut, each its own. Inside: the 钱庄 swept clean, the 武器店's red brick and blades, the new
## 绸缎庄 half empty, the old 鞋店's boots, the empty house, the gilt 太白酒楼 and its 雅座, the 镖局's
## yard, the 尚书府's rooms and garden, the wall top, the cell under the altar. The 2D maps decide
## every way through: each is walked past the furniture.
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const Existing := preload("res://tests/presentation/voxel_gameplay_test.gd")
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const Still := preload("res://tests/runtime/snow_south_road_test.gd")
## How much of a house's floor its furniture covers at least (美术规划 §2: 地面边缘要满).
const COVERED: float = 0.11
## The marks of age and use a building's data can carry (voxel_facade.gd).
const AGE: Array[String] = ["damp", "stains", "patches", "cracks", "foot_weeds", "roof_weeds", "soot", "notices"]
const SCENES: Array[String] = ["city_main", "city_upstairs", "city_cellar", "bank_house", "biaoju_house", "boots_house", "cloth_house", "jiulou_house", "weapon_house", "shangshu", "tea_hall", "inn_hall", "inn_upstairs"]
const MAPS: Array[StringName] = [&"city.main", &"city.upstairs", &"city.wall_top", &"city.cellar", &"city.bank_house", &"city.biaoju_house", &"city.boots_house",
	&"city.cloth_house", &"city.house1_house", &"city.jiulou_house", &"city.weapon_house", &"city.shangshu", &"city.tea_hall", &"city.inn_hall", &"city.inn_upstairs", &"city.huguo_hall", &"city.jail_hall"]
## Maps that are no rooms of a house: no lived-in life expected (the wall top, the cell: 石室不上生活层).
const NO_ROOMS: Array[StringName] = [&"city.main", &"city.wall_top", &"city.cellar"]
## house1.c: 这是一间什麽也没有的空房间 — the one room left bare.
const BARE: Array[StringName] = [&"city.house1_house", &"city.wall_top", &"city.cellar"]
const ENTRIES: Dictionary[StringName, Array] = {
	&"city.huguo_hall": [&"city.huguo", &"city.huguo.entry"],
	&"city.jail_hall": [&"city.jail", &"city.jail.entry"],
	&"city.tea_hall": [&"city.teahouse", &"city.teahouse.entry"],
	&"city.inn_hall": [&"city.inn", &"city.inn.entry"],
	&"city.inn_upstairs": [&"city.guestroom", &"city.guestroom.stairs_arrival"],
	&"city.main": [&"city.nroad2", &"city.nroad2.village_arrival"],
	&"city.upstairs": [&"city.jiulou_2", &"city.jiulou_2.stairs_arrival"],
	&"city.wall_top": [&"city.wall", &"city.wall.climb_arrival"],
	&"city.cellar": [&"city.midao1", &"city.midao1.stairs_arrival"],
	&"city.bank_house": [&"city.bank", &"city.bank.street8_entry"],
	&"city.biaoju_house": [&"city.biaoju", &"city.biaoju.street1_entry"],
	&"city.boots_house": [&"city.boots", &"city.boots.street11_entry"],
	&"city.cloth_house": [&"city.cloth", &"city.cloth.street6_entry"],
	&"city.house1_house": [&"city.house1", &"city.house1.street11_entry"],
	&"city.jiulou_house": [&"city.jiulou", &"city.jiulou.street5_entry"],
	&"city.weapon_house": [&"city.weapon", &"city.weapon.street9_entry"],
	&"city.shangshu": [&"city.shangshu.yuan", &"city.shangshu.yuan.gate_entry"]}
var assertions: int = 0
var failures: Array[String] = []
var _seen: Dictionary[StringName, bool] = {}


func run_all(tree: SceneTree) -> Dictionary:
	var furnishings := Existing.new()
	for scene: String in SCENES:
		furnishings._check_furnishings(load("res://scenes/world/city/%s.tscn" % scene) as PackedScene, scene)
	assertions += furnishings.assertions
	failures.append_array(furnishings.failures)
	_check_own_colours()
	var session: WorldSessionController = Work.create_session(tree)
	session.configure_npc_ambience_random_source(Still.Still.new())
	await _frames(tree, 4)
	for map_id: StringName in MAPS:
		var entry: Array = ENTRIES[map_id]
		Shapes.keep_flushed = map_id == &"city.main"
		var map := MapPlaces.enter(session, entry[0], entry[1]) # TEST-ONLY: each map as it is drawn
		await _frames(tree, 4)
		Shapes.keep_flushed = false
		_check(map != null and map.projected_view, "%s in its voxel view" % map_id)
		if map == null:
			Shapes.flushed.clear()
			continue
		for npc: NpcRuntimeState in map.npc_runtimes(): # TEST-ONLY: nobody on these maps starts a fight
			npc.character_state.attributes.bellicosity = 0
		await _check_map(tree, session, map, String(map_id))
		match map_id:
			&"city.main":
				await _check_main(tree, session, map)
				Shapes.flushed.clear()
			&"city.jail_hall", &"city.inn_upstairs":
				var lamp := _view_of(map).geometry.find_child("OilLamp", true, false) as OmniLight3D
				_check(lamp != null and lamp.get_meta("night_energy") > lamp.get_meta("day_energy"),
					"%s: the desk wick casts a local light, brighter at night" % map_id)
			&"city.huguo_hall":
				var kinds := _kinds(_view_of(map))
				_check("censer" in kinds and "temple_bell" in kinds and "buddha" in kinds,
					"护国寺: the open incense bowl in the bell court, the Buddha beyond it")
			&"city.bank_house": _check_bank(map)
			&"city.weapon_house": _check_weapon(map)
			&"city.cloth_house": _check_cloth(map)
			&"city.boots_house": _check_boots(map)
			&"city.house1_house": _check_empty(map)
			&"city.jiulou_house", &"city.upstairs": _check_tavern(map)
			&"city.biaoju_house": _check_escort(map)
			&"city.shangshu": await _check_shangshu(tree, map)
			&"city.wall_top": _check_wall_top(map)
			&"city.cellar": await _check_cellar(tree, map)
	var missing: Array[StringName] = []
	for map_id: StringName in MAPS:
		if not _seen.has(map_id):
			missing.append(map_id)
	_check(missing.is_empty(), "every map of 京师 was seen in the voxel view: missing %s" % [missing])
	session.free()
	await _frames(tree, 2)
	return {"assertions": assertions, "failures": failures}


## 美术规划 §1: 青石灰、深瓦、朱红、少量金 — the region's own light (its slate under cloud) and its
## own few trees, told apart from 乔阴's and 绮云镇's.
func _check_own_colours() -> void:
	var light: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/city/voxel/light.json"))
	var frames: int = 0
	for key: String in ["sky", "ambient", "sun"]:
		frames += (light["outdoor"][key] as Dictionary).size()
	var overcast := Color(String(light["outdoor"]["overcast"]["sky"]))
	_check(frames == 15 and Color(String(light["outdoor"]["sky"]["dusk"])).r > 0.8 and overcast.b >= overcast.r,
		"the region's light: five frames of sky, ambient and sun, dusk gold, cloud a slate grey and never yellow")
	var flora: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/city/voxel/flora.json"))
	var choyin: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/choyin/voxel/flora.json"))
	var kinds: int = 0
	for key: String in ["crown_colors", "bark_colors", "grass_colors", "flower_colors"]:
		var value: Variant = flora.get(key)
		kinds += 1 if (value is Array and (value as Array).size() >= 4) or (value is Dictionary and (value as Dictionary).size() >= 4) else 0
	_check(kinds == 4 and flora["grass_colors"] != choyin["grass_colors"] and "locust" in flora["crown_colors"] and "slender" in flora["crown_colors"],
		"the region's flora: four colours each of crown, bark, grass and flower, its own 槐 and 柏")


## The city: its walls and gates, the axis, the roofs, the widths the voxel view needs, walked.
func _check_main(tree: SceneTree, session: WorldSessionController, map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	for kind: String in ["city_wall", "gate_tower", "compound_wall", "altar_terrace", "stone_lion", "weapon_rack", "stall", "lantern_string", "lantern_post", "pagoda",
			"temple_bell", "incense_burner", "flagpole", "stone_lantern", "training_post", "tethered_horse", "notices", "far_peak", "camellia_bed", "rubble", "reeds"]:
		_check(kind in kinds, "京师 has its %s" % kind)
	# Six gates, each its own (五座城门, each its LPC file, and the 北门) and the palace's two.
	var gates: Array[Dictionary] = []
	for prop: Dictionary in view.layout["props"]:
		if prop["kind"] == "gate_tower":
			gates.append(prop)
	_check(gates.size() == 8, "the 北门, 南门, 东一门, 东二门, 西一门, 西二门 and the palace's 神武门 and 午门: %d" % gates.size())
	var looks: Dictionary = {}
	for gate: Dictionary in gates:
		looks[JSON.stringify([gate.get("height"), gate.get("colors"), gate.get("leaves", ""), gate.get("tower", {}), gate.get("flags", {}), gate.get("plaque", {})])] = true
	_check(looks.size() == gates.size(), "no two gates look alike")
	var north: Dictionary = _gate_at(gates, Vector2(1296, 1056))
	_check(not north.is_empty() and not north.has("leaves") and String(north["plaque"]["text"]) == "京师北门" and Color(String(north["colors"][0])).r > 0.55 and float(north["wear"]) > 0.4,
		"northdoor.c: the 北门 open, old, its gold words 京师北门; street7.c: 大红颜色")
	var south: Dictionary = _gate_at(gates, Vector2(1296, 4328))
	_check(not south.is_empty() and south.has("leaves") and String(south["plaque"]["text"]) == "京师南门" and float(south["height"]) >= float(north["height"]),
		"southdoor.c: 高大的城门正上“京师南门”几个大字, shut")
	var east2: Dictionary = _gate_at(gates, Vector2(2528, 3704))
	_check(not east2.is_empty() and int(east2["flags"]["count"]) >= 3 and east2["notices"].get("fresh", false), "eastdoor2.c: 城门上插着几面旗帜; 一张刚刚粘贴上去的布告")
	var west2: Dictionary = _gate_at(gates, Vector2(64, 3704))
	_check(not west2.is_empty(), "the 西二门 is there")
	for gate: Dictionary in gates:
		if not west2.is_empty() and gate != west2 and Vector2(float(gate["at"][0]), float(gate["at"][1])).y not in [2512.0, 2784.0]:
			_check(float(west2["height"]) < float(gate["height"]), "westdoor2.c: 西二门虽不如京师的其他几个城门高大 (%s)" % [gate["at"]])
	var palace: Dictionary = _gate_at(gates, Vector2(1296, 2512))
	_check(not palace.is_empty() and palace.get("chains", false), "shenwumen.c: 门上缠着大铁链")
	var gold: int = 0
	for building: Dictionary in view.layout["buildings"]:
		gold += 1 if String(building.get("roof", "")).begins_with("d8a830") else 0
	_check(gold >= 1 and not palace.is_empty() and String(palace["tower"]["roof"]).begins_with("d8a830"), "紫禁城's gold roofs over its vermilion wall")
	_check_pan_tiles(view)
	# Each gate's drawn gateway is the 2D way through: open under the arch, solid in the piers.
	for gate: Dictionary in gates:
		var at := Vector2(float(gate["at"][0]), float(gate["at"][1]))
		var along: Vector2 = Vector2(1, 0).rotated(-deg_to_rad(float(gate.get("rotation", 0))))
		var half: float = float(gate["opening"]) / 2.0
		var length: float = float(gate["size"][0]) / 2.0
		var wrong: Array[String] = []
		for step: int in range(-int(length) + 24, int(length) - 23, 16):
			var spot: Vector2 = at + along * step
			if absf(step) >= half + 24.0 and not TerrainProbe.blocks_at(map, spot):
				wrong.append("pier %d" % step)
			elif absf(step) <= half - 24.0 and not gate.has("leaves") and TerrainProbe.blocks_at(map, spot):
				wrong.append("arch %d" % step)
		_check(wrong.is_empty(), "the gate at %s: its piers are solid and its arch is the way through: off at %s" % [gate["at"], wrong])
	var lions: int = 0
	for look: Dictionary in _looks(map):
		lions += 1 if look["kind"] == "stone_lion" else 0
	_check(lions == 2, "wumen.c: 大门的两侧放着一对石狮")
	_check(String(view.layout["ground"]["street"].get("style", "")) == "slabs", "street12.c: 青石铺道 — old flags in rows")
	_check_street_finish(view)
	# Every lamp has something to shine from; the roofs deep in the blocks light no street.
	var bare: Array[String] = []
	for prop: Dictionary in view.layout["props"]:
		if prop["kind"] == "glow" and float(prop.get("day", 0.0)) == 0.0 and Vector2(float(prop["at"][0]), float(prop["at"][1])).distance_to(Vector2(1296, 3700)) > 1.0:
			bare.append(str(prop["at"]))
	_check(bare.is_empty(), "every lamp is a thing you can see, no light from nowhere: %s" % [bare])
	var lights: int = view.geometry.find_children("*", "OmniLight3D", true, false).size()
	_check(lights > 40 and lights < 300, "lamps at the gates, the shops and the night market, not one per back window: %d" % lights)
	# The roofs: the blocks behind the streets are built over, not bare paving; and what is solid
	# by a street looks it (a house, a wall, a raised stoop), not like more of the street.
	var cells: Dictionary[Vector2i, String] = view.geometry.terrain_cells
	var bare_blocks: int = 0
	var blocks: int = 0
	var bare_edges: Array[String] = []
	var edges: int = 0
	# Each cell probed once (the 2D walls), each prop's box worked out once.
	var solid: Dictionary[Vector2i, bool] = {}
	var layers: Array[TileMapLayer] = []
	for layer: TileMapLayer in TerrainProbe.layers(map):
		if layer.collision_enabled and layer.get_parent() == map.get_node("Terrain"):
			layers.append(layer)
	for y: int in range(1112, 4296, 16):
		for x: int in range(104, 2504, 16):
			var hit: bool = false
			for layer: TileMapLayer in layers:
				var data: TileData = layer.get_cell_tile_data(layer.local_to_map(Vector2(x, y) - layer.position))
				hit = hit or (data != null and data.get_collision_polygons_count(0) > 0)
			solid[Vector2i(x, y)] = hit
	_check(solid[Vector2i(1288, 1688)] == false and solid[Vector2i(600, 1400)] == TerrainProbe.blocks_at(map, Vector2(600, 1400)), "the quick probe reads the walls as TerrainProbe does")
	var boxes: Array[Rect2] = []
	for prop: Dictionary in view.layout["props"]:
		if prop.has("size"):
			var size: Array = prop["size"]
			var box := Vector2(float(size[0]), float(size[1]))
			if absi(roundi(float(prop.get("rotation", 0)))) % 180 == 90:
				box = Vector2(box.y, box.x)
			boxes.append(Rect2(Vector2(float(prop["at"][0]), float(prop["at"][1])) - box / 2.0, box))
	for y: int in range(1144, 4256, 16):
		for x: int in range(136, 2464, 16):
			var at := Vector2(x, y)
			if not solid[Vector2i(x, y)]:
				continue
			var edge: bool = false
			for step: Vector2i in [Vector2i(32, 0), Vector2i(-32, 0), Vector2i(0, 32), Vector2i(0, -32)]:
				edge = edge or not solid.get(Vector2i(x, y) + step, true)
			var under: bool = false
			for box: Rect2 in boxes:
				if box.has_point(at):
					under = true
					break
			var is_bare: bool = not view.geometry.ground.covered(Vector2i(x, y)) and not under
			if edge:
				edges += 1
				if is_bare:
					bare_edges.append(str(at))
			elif x % 64 == 8 and y % 64 == 24:
				blocks += 1
				bare_blocks += 1 if is_bare else 0
	_check(blocks > 400 and float(bare_blocks) / blocks < 0.35, "the blocks are roofs and walls, little bare yard: %d of %d bare" % [bare_blocks, blocks])
	_check(edges > 1000 and float(bare_edges.size()) / edges < 0.12, "solid ground by the streets looks solid: %d of %d edge cells bare, e.g. %s" % [bare_edges.size(), edges, bare_edges.slice(0, 8)])
	# The widths the voxel view needs (美术规划 §2).
	var road: int = _run(cells, Vector2i(1288, 600), Vector2i(16, 0), "street")
	_check(road >= 288 and road <= 336, "the 北驿道 as wide as the village's end of it: %d" % road)
	for row: Array in [["护国道", Vector2(600, 1688)], ["南街", Vector2(600, 3704)], ["西街", Vector2(888, 2648)], ["东街", Vector2(1704, 2648)]]:
		var wide: int = _open_run(map, row[1], Vector2(0, 16) if row[0] in ["护国道", "南街"] else Vector2(16, 0))
		_check(wide >= 320, "%s is at least 320 wide: %d" % [row[0], wide])
	for row: Array in [[&"city.nroad2.north", Vector2.UP]]:
		var arrow: Node3D = view.arrows.get(row[0])
		_check(arrow != null and arrow.get_meta("direction") == row[1], "the exit arrow of %s points out of its map" % row[0])
	var trails: Dictionary = view.layout["exit_trails"]
	_check(trails.has("city.nroad2.north"), "the 驿道 runs on north past the map's edge")
	_check_facades(view.layout, _looks(map))
	_check_facade_view(view)
	_check_market(view)
	_check_passing(map, [&"city.nroad2", &"city.nroad1", &"city.northdoor", &"city.street16", &"city.street7"])
	_check_passing(map, [&"city.westdoor1", &"city.street14", &"city.street15", &"city.street7", &"city.street8", &"city.street9", &"city.eastdoor1"])
	_check_passing(map, [&"city.westdoor2", &"city.street13", &"city.street12", &"city.bridge", &"city.street11", &"city.street10", &"city.eastdoor2"])
	_check_passing(map, [&"city.street6", &"city.street5", &"city.street4"])
	_check_passing(map, [&"city.street1", &"city.street2", &"city.street3"])
	_check(await MapPlaces.drive_through(tree, map, [&"city.nroad1", &"city.northdoor", &"city.street16", &"city.street7"]), "walk down the 驿道 through the 北门 to the 十字路口")
	_check(await MapPlaces.drive(tree, map, MapPlaces.spot(map, &"city.jitan", Vector2(1296, 2120), 40.0)), "round the altar")
	_check(await MapPlaces.drive_through(tree, map, [&"city.street8", &"city.street9"]), "east along 护国道")
	# Short of the passage itself (stepping on it would go in).
	_check(await MapPlaces.drive(tree, map, MapPlaces.spot(map, &"city.street9", MapPlaces.passage_spot(map, &"city.street9.north") + Vector2(0, 64), 40.0)), "to the 武器店's door")
	_check(map.place_player(&"city.shenwumen", MapPlaces.zone_spot(map, &"city.shenwumen")), "TEST-ONLY: before 神武门")
	await _frames(tree, 2)
	for leg: Array in [[&"city.street1", &"city.street2", &"city.street3"], [&"city.wumen"], [&"city.jiaowu"], [&"city.bridge"], [&"city.street17", &"city.southdoor"]]:
		var zones: Array[StringName] = []
		zones.assign(leg)
		_check(await MapPlaces.drive_through(tree, map, zones), "down the 东街 between the walls, past 午门, over the 校武场 and the 天桥 to the 南门: %s" % [leg])
	_check(await MapPlaces.drive(tree, map, MapPlaces.service_spot(map, &"city.southdoor.out")), "up to the 南门's 出城")
	var button := session.shared_ui().find_child("ViewSide", true, false) as VoxelViewSideButton
	_check(map.place_player(&"city.street7", MapPlaces.zone_spot(map, &"city.street7")), "TEST-ONLY: back at the 十字路口")
	await _frames(tree, 2)
	for left: bool in [true, false]:
		_click(tree, button)
		await tree.create_timer(WorldVoxelView.VIEW_ROTATION_SECONDS + 0.05).timeout
		var start: Vector2 = map.player_body.global_position
		Input.action_press("move_right")
		await _frames(tree, 8)
		MapPlaces.release()
		var moved: Vector2 = map.view_ground.basis_xform(map.player_body.global_position - start)
		_check(view.left_view == left and moved.x > 4 and absf(moved.y) < 2, "D walks screen-right on the crossing from the %s side" % ("left" if left else "right"))
		_check(map.place_player(&"city.street7", start), "back at the crossing")
		await _frames(tree, 2)


func _check_street_finish(view: WorldVoxelView) -> void:
	var areas: Array = view.lighting.profile.get("areas", [])
	_check(areas.size() == 4, "the market, north and west streets and palace wall keep their local light")
	for area: Dictionary in areas:
		_check(is_zero_approx(float(area.get("bloom", {}).get("day", 0.0))),
			"the street at %s has no daylight halo" % str(area["rect"]))
	var wet := view.geometry.wet
	var stone := view.geometry.shapes.ground_material as ShaderMaterial
	_check(wet != null and stone != null and stone == wet.material and stone.shader == VoxelWetGround.STONE
		and stone.get_shader_parameter("wash"), "the matte street still wears its rain-polished stone")
	if stone == null:
		return
	var wash: Dictionary = view.layout.get("wash", {})
	var wear: Variant = stone.get_shader_parameter("room_wear")
	var paving: Variant = stone.get_shader_parameter("paving_wear")
	_check(wear is float and paving is float and wear > paving and paving >= 0.0
		and stone.get_shader_parameter("paved") is Texture2D
		and is_equal_approx(wear, wash.get("wear", -1.0)) and is_equal_approx(paving, wash.get("paving_wear", -1.0)),
		"street12.c: the swept flags take less dust than the earth beside them")


## The lit strings hang from the real posts and leave the middle open. A
## separate painted yard wall used to hide the wares inside each stall.
func _check_market(view: WorldVoxelView) -> void:
	var goods: Array[String] = []
	var posted: bool = false
	var posts: Dictionary[String, Vector2] = {}
	var covered: Array[Vector2] = []
	var spans: int = 0
	for prop: Dictionary in view.layout["props"]:
		if prop["kind"] == "compound_wall":
			covered.append(Vector2(prop["at"][0], prop["at"][1]))
	for node: Node2D in view.map.get_node("Furnishings").get_children():
		var look: Dictionary = VoxelMapGeometry.furnishing(node)
		if look.has("drape"):
			goods.append(look["goods"])
		elif look.has("papers"):
			posted = look["kind"] == "column" and look["papers"].size() >= 4
		elif look.has("tie"):
			posts[look["tie"]] = node.global_position
		else:
			continue
		_check(look.get("occludes", false) and node.global_position not in covered, "the player can be seen past the %s with no second wall at its foot" % look["kind"])
	goods.sort()
	_check(goods == ["buns", "cakes", "pottery", "toys"] and posted, "bridge.c, caker.c, dumpling_seller.c: papered pillar, hot cakes and buns with the other wares")
	for prop: Dictionary in view.layout["props"]:
		if prop["kind"] != "lantern_string" or not prop.has("posts"):
			continue
		var a: Array = view.geometry.fixtures.ties[prop["posts"][0]]
		var b: Array = view.geometry.fixtures.ties[prop["posts"][1]]
		_check(Vector2(a[0], a[1]) == posts[prop["posts"][0]] and Vector2(b[0], b[1]) == posts[prop["posts"][1]] and (a[0] == b[0] or a[1] == b[1]),
			"the lights follow the market perimeter between the posts: %s" % [prop["posts"]])
		spans += 1
	_check(posts.size() == 4 and spans == 4, "the four edges are hung with lanterns")


## 京师立面细化: each shop's mark in the building data, the 幌杆 of the four shops whose doors look
## north in the layout, the 尚书府's iron gate as a door look on both maps, every building old
## and lived in, no two of the houses alike.
func _check_facades(layout: Dictionary, looks: Array[Dictionary]) -> void:
	var bank: Dictionary = _building(layout, [1552, 1280, 1856, 1520])
	_check(bank.get("hanging_flag", {}).get("coins", false) and int(bank.get("steps", {}).get("count", 0)) == 2 and bank.has("door_stones") and bank.get("signboard", {}).get("mount", "") == "porch"
		and not bank.has("cracks") and not bank.has("patches") and not bank.has("notices"),
		"bank.c: 里里外外都打扫得乾乾净净 — the 钱幌, two steps and drum stones, the board before the porch, nothing mended or torn")
	var weapon: Dictionary = _building(layout, [1920, 1280, 2208, 1520])
	_check(bank.has("ridge_medallion") and weapon.get("roof_form") == "vented_gable" and weapon.get("smoke", false), "moneychanger's pierced coin and vented roof over the weapons")
	_check(bank.get("stepped_tiles", false) and weapon.get("stepped_tiles", false), "both roofs keep their stepped courses")
	_check(String(weapon.get("signboard", {}).get("letters", "")).ends_with(":glow") and _hung(weapon, "weapon_pegs", "south") >= 2 and weapon.get("hanging_flag", {}).get("text", "") == "兵",
		"weapon.c: 金字招牌 — gilt that flashes, blades pegged either side of the door, the 兵 pennant")
	var boots: Dictionary = _building(layout, [1552, 3312, 1856, 3536])
	_check(boots.get("roof_tiles", "") == "pan_tiles" and boots.get("blade_sign", {}).get("text", "") == "鞋" and _hung(boots, "animal_hide", "south") >= 2 and float(boots.get("patches", 0.0)) > 0.2 and float(boots.get("cracks", 0.0)) > 0.0,
		"boots.c: 百年老店, 皮革的气味 — a 鞋 sign, hides on the wall, the oldest shop in the city")
	var silk: Dictionary = _building(layout, [384, 2224, 720, 2432])
	_check(silk.get("blade_sign", {}).get("text", "") == "绸缎" and _hung(silk, "banner_cloth", "east") >= 2 and not silk.has("damp") and not silk.has("patches") and not silk.has("cracks") and not silk.has("notices"),
		"cloth.c: 刚刚开业, 崭新的招牌 — a 绸缎 sign and banners, nothing old on it yet")
	var tavern: Dictionary = _building(layout, [384, 2496, 720, 2800])
	_check(tavern.get("hanging_flag", {}).get("text", "") == "酒" and tavern.has("door_glow") and int(tavern.get("steps", {}).get("count", 0)) == 3 and tavern.has("door_stones") and tavern.get("couplets", {}).get("lintel", false),
		"jiulou.c: 金壁辉煌, 京城的第一大酒楼 — a 酒 pennant, lit within, three steps, drum stones, couplets with a 横批")
	var gate: Dictionary = _building(layout, [2064, 2848, 2208, 2976])
	var gate_look: Dictionary = layout.get("door_looks", {}).get("city.shangshu.gate.door", {})
	var yard: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/city/voxel/shangshu.json"))
	var yard_look: Dictionary = yard.get("door_looks", {}).get("city.shangshu.gate.door", {})
	_check(gate_look.get("kind", "") == "old_gate" and gate_look.get("open", false) and int(gate_look.get("rotation", 0)) == -90 and int(gate_look.get("size", [160])[0]) < 160
		and not gate.has("gate") and int(gate.get("steps", {}).get("count", 0)) == 3 and gate.has("door_stones") and not gate.has("cracks") and not gate.has("patches"),
		"shangshu/gate.c: 官势显赫 — the 大铁门 a door look (iron leaves, swung open once let in), the gate house's own leaves gone, three steps, drum stones, no wear")
	_check(yard_look == gate_look, "the same 大铁门 on the 尚书府's own map: %s" % [yard_look])
	var chancellor: Dictionary = _building(layout, [256, 2880, 352, 3040])
	_check(int(chancellor.get("steps", {}).get("count", 0)) == 1 and float(chancellor.get("couplets", {}).get("faded", 0.0)) >= 0.4 and float(chancellor.get("cracks", 0.0)) > 0.0 and chancellor.get("signboard", {}).get("text", "") == "相国府",
		"xiangguo/gate.c: 寒酸得多, 只有牌匾上的「相国府」 — one step, couplets gone pale, cracks, the board kept")
	var temple: Dictionary = _building(layout, [800, 1424, 992, 1520])
	_check(float(temple.get("soot", {}).get("eaves", 0.0)) > 0.0 and temple.has("steps") and temple.has("door_stones"), "street15.c: 寺内香烟缭绕 — the 山门's eaves sooted by the incense, steps and stones")
	var smithy: Dictionary = _building(layout, [304, 3312, 472, 3504])
	_check(smithy.get("soot", {}).get("door", false) and smithy.has("door_glow"), "the 铁铺: its door sooted, the forge's light within")
	var inn: Dictionary = _building(layout, [144, 3312, 304, 3536])
	_check(inn.get("blade_sign", {}).get("text", "") == "客栈" and inn.has("door_glow") and inn.has("couplets"), "street13.c: 西去的人不时经过这里 — the 客栈's sign, lit within, couplets")
	var pawnshop: Dictionary = _building(layout, [824, 3312, 992, 3504])
	_check(pawnshop.get("blade_sign", {}).get("text", "") == "当" and _hung(pawnshop, "notices", "east") >= 1 and float(pawnshop.get("notices", 0.0)) >= 0.3, "the 当铺: its 当 square off the wall, notices pasted up and boarded")
	# The narrow shops (3.25–4.5 units: a blade sign's arm would spring past the corner) hold a pennant
	# where one can hang clear; none holds a blade sign.
	var wrong: Array[String] = []
	for row: Array in [[[1552, 1128, 1744, 1272], "车马"], [[2224, 1296, 2336, 1488], "酱"], [[648, 3312, 816, 3504], "茶"], [[144, 1296, 248, 1488], ""], [[848, 1128, 1040, 1240], ""]]:
		var shop: Dictionary = _building(layout, row[0])
		if shop.has("blade_sign") or String(shop.get("hanging_flag", {}).get("text", "")) != String(row[1]):
			wrong.append(String(row[1]) + str(row[0]))
	_check(wrong.is_empty(), "the narrow shops: 车马, 酱 and the 西二门街 茶铺 hold a pennant, the 西一门 茶铺 and the 杂货 (walled in either side) only their boards, no blade signs: %s" % [wrong])
	_check(not _building(layout, [280, 1872, 424, 2032]).has("hanging_flag") and not _building(layout, [1552, 4112, 1728, 4240]).has("hanging_flag"),
		"the 药铺's door looks north and the 笔墨铺's hides behind the 南门's tower: no pennant nobody sees")
	# The shops whose doors look north hold their names over the roofs on 幌杆 in the layout; the
	# 车马大店's trough stands at its kerb.
	var poles: Array[String] = []
	var trough: bool = false
	for look: Dictionary in looks:
		if String(look["kind"]) == "pole_banner":
			poles.append(String(look.get("text", "")))
		trough = trough or String(look["kind"]) == "trough"
	poles.sort()
	_check(poles == ["书", "笔墨", "药", "面", "饼"] and trough,
		"幌杆 for 药, 面, 书 and 饼 (doors north) and 笔墨 (its door hidden by the 南门's tower), and the 车马大店's trough: %s" % [poles])
	# Old and lived in (美术规划 §2 item 7): the palace hall alone is spotless; every building the
	# streets see carries two or more marks of age and use, the hidden ones at least their roofs'.
	var marked: int = 0
	var bare: Array[String] = []
	for building: Dictionary in layout["buildings"]:
		if int(building["rect"][0]) == 1152 and int(building["rect"][1]) == 2592:
			continue
		var marks: int = 0
		for key: String in AGE:
			marks += 1 if building.has(key) else 0
		marked += 1 if marks >= 2 else 0
		if marks == 0 and not building.has("ridge_tips") and not building.has("eave_tiles"):
			bare.append(String(building.get("note", building["rect"])).left(24))
	_check(marked >= 50 and bare.is_empty(), "the buildings are old and lived in: %d with two marks or more, bare %s" % [marked, bare])
	# No two of the houses with a door the streets see alike: how they are built, their door's
	# paper, what hangs on their walls.
	var seen: Dictionary = {}
	var alike: Array[String] = []
	var houses: int = 0
	for building: Dictionary in layout["buildings"]:
		if building.has("signboard") or building.has("blade_sign") or building.has("hanging_flag") or building.has("masses") or not (building.has("door_paper") or building.has("wall_hangings")):
			continue
		houses += 1
		var kinds: Array = []
		for item: Dictionary in building.get("wall_hangings", []):
			kinds.append(String(item["kind"]))
		var form: String = "%s %s %s %s" % [building.get("construction", ""), building.get("roof_form", ""), String(building.get("door_paper", {}).get("kind", "")), ",".join(kinds)]
		if seen.has(form):
			alike.append(form)
		seen[form] = true
	_check(houses >= 5 and alike.is_empty(), "the %d houses are dressed each its own way: %s" % [houses, alike])


## Both slopes must face up for backface culling. A reversed run can leave one half of
## a complete-looking roof invisible when seen from the other side of the street.
func _check_pan_tiles(view: WorldVoxelView) -> void:
	_check(view.geometry.find_children("RidgePigeon*", "Node3D", true, false).size() == 3,
		"the inn vent has two pigeons on the cap and one on the exposed side ridge")
	# The main slopes and porch tilework now share the facade's reveal batches.
	_check(view.geometry.find_children("PanTiles*", "MeshInstance3D", true, false).is_empty(), "no curved skin over a stepped roof")
	var revealed: Dictionary = {}
	for entry: Dictionary in view.occlusion.surfaces:
		var batch := entry["node"] as MultiMeshInstance3D
		if batch != null:
			revealed[batch.get_parent_node_3d()] = true
	for house: Dictionary in view.layout["buildings"]:
		if house.get("roof_tiles", "") != "pan_tiles":
			continue
		var rect: Array = house["rect"]
		var centre := VoxelMapGeometry.point(Vector2(rect[0]+rect[2], rect[1]+rect[3])*0.5)
		var base := float(house["height"])
		var half_rise := float(house["rise"])*0.5
		var sides := Vector2.ZERO
		var porch: bool = house.get("porch", "") != "tiled"
		# Headless MultiMesh does not keep a readable copy of its transforms.
		for entry: Dictionary in Shapes.flushed:
			var body := entry["parent"] as Node3D
			if not revealed.has(body) or not body.position.is_equal_approx(centre):
				continue
			for pose: Transform3D in entry["transforms"]:
				var p := pose.origin
				var across := p.x if house.get("ridge","x")=="z" else p.z
				var depth := pose.basis.y.y
				if absf(p.y-depth*0.5-base)<0.01 and absf(across)>0.1:
					var side := 0 if across<0.0 else 1
					sides[side] = maxf(sides[side],depth)
				if p.y>2.8 and absf(p.z)>(rect[3]-rect[1])/(2*VoxelMapGeometry.UNIT)+0.6 and pose.basis.y.y>0.15:
					porch = true
		var correct := minf(sides.x,sides.y)>half_rise
		if house.get("roof_form","")=="shed":
			correct = minf(sides.x,sides.y)>0.0 and absf(sides.x-sides.y)>half_rise
		_check(house.get("stepped_tiles", false) and correct and porch, "roof courses and porch can reveal a walker at %s (depths %s, porch %s)" % [rect,sides,porch])


## In the built view: the 幌杆 banners stand over the ridges, the boards hung before the porches sit
## under the porch eaves where the camera sees them, the doorways lit within glow more by night
## than by day, and the 大铁门 has its shut and its open form.
func _check_facade_view(view: WorldVoxelView) -> void:
	var labels: Dictionary = {}
	for node: Node in view.geometry.find_children("*", "Label3D", true, false):
		labels[(node as Label3D).text] = (labels.get((node as Label3D).text, []) as Array) + [node]
	_check(labels.get(tr("护国寺"), []).size() == 1, "the temple portal carries one board on one frame")
	var low: Array[String] = []
	for text: String in ["药", "面", "书", "饼", "笔墨"]:
		var high: bool = false
		for label: Label3D in labels.get(tr(text), []):
			high = high or label.global_position.y > 5.5
		if not high:
			low.append(text)
	_check(low.is_empty(), "each 幌杆 holds its banner over the roof: %s" % [low])
	var hidden: Array[String] = []
	var hung: int = 0
	for building: Dictionary in view.layout["buildings"]:
		var board: Variant = building.get("signboard", null)
		if not (board is Dictionary and String(board.get("mount", "")) == "porch"):
			continue
		hung += 1
		# (A blade sign with the same word hangs lower, about 2.0: only the porch's band counts.)
		var seen: bool = false
		for label: Label3D in labels.get(tr(String(board["text"])), []):
			seen = seen or (label.global_position.y > 2.05 and label.global_position.y < 2.8)
		if not seen:
			hidden.append(String(board["text"]))
	_check(hung >= 14 and hidden.is_empty(), "each porch-hung board hangs under the porch's eave: %d hung, hidden %s" % [hung, hidden])
	var warm: int = 0
	var forge: bool = false
	for node: Node in view.geometry.find_children("*", "OmniLight3D", true, false):
		var light := node as OmniLight3D
		var brighter: bool = float(light.get_meta("night_energy", 0.0)) > float(light.get_meta("day_energy", 0.0))
		if light.light_color.is_equal_approx(Color("ffb060")) and brighter:
			warm += 1
		if light.light_color.is_equal_approx(Color("ff6a2a")) and brighter:
			forge = true
	_check(warm >= 3 and forge, "太白酒楼, 车马大店 and the 客栈 glow within, the forge too, more by night than by day (%d warm)" % warm)
	# (Shut here; the walks later open it: exactly one of the two forms shows either way.)
	_check(view.shutters.has(&"city.shangshu.gate.door") and view.opened.has(&"city.shangshu.gate.door") and view.opened[&"city.shangshu.gate.door"].visible != view.shutters[&"city.shangshu.gate.door"].visible,
		"the 大铁门 has its shut look and its open one, one of them shown")


func _building(layout: Dictionary, rect: Array) -> Dictionary:
	for building: Dictionary in layout["buildings"]:
		var same: bool = true
		for i: int in 4:
			same = same and int(building["rect"][i]) == int(rect[i])
		if same:
			return building
	return {}


## How many things of `kind` hang on `wall` of a building.
func _hung(building: Dictionary, kind: String, wall: String) -> int:
	var count: int = 0
	for item: Dictionary in building.get("wall_hangings", []):
		if String(item.get("kind", "")) == kind and String(item.get("wall", "south")) == wall:
			count += 1
	return count


## bank.c: 里里外外都打扫得乾乾净净, iron chests, the counter and its sign, the master's books.
func _check_bank(map: WorldMapController) -> void:
	var kinds: Array[String] = _kinds(_view_of(map))
	_check("shop_counter" in kinds and kinds.count("strongbox") == 2 and "bookcase" in kinds and "sign" in kinds, "the 钱庄: its counter, chests, books, the sign")
	_check(_life_of(map, &"city.bank").get("tidy", false), "bank.c: 打扫得乾乾净净")


## weapon.c: 红砖铺地, blades on every wall, the spears in their rack, the counter by the north wall.
## A counter job uses the resident's hands, including when their sword stays
## sheathed. A greeting interrupts work. Walking and combat clear the display.
func _check_goods(view: WorldVoxelView, kind: String) -> void:
	const Person = preload("res://presentation/voxel/actors/voxel_person.gd")
	for actor: Node3D in view.actors.values():
		if actor.get_child_count() == 0:
			continue
		var vendor := actor.get_child(0) as Person
		if vendor == null or vendor._sample == null or vendor._sample.kind != kind:
			continue
		var working := vendor.working
		var walking := vendor.walking
		var fighting := vendor.fighting
		var item := vendor._sample
		vendor.walking = false
		vendor.working = true
		vendor._process(0.5)
		# Counting must not overwrite the arm after the wrist cancelled its pitch.
		var held := vendor.arms[0].basis * item.grip.basis
		_check(item.grip.visible and is_zero_approx(held.z.y), "%s: keep the display level while working" % kind)
		vendor.working = false
		vendor._process(0.5)
		_check(item.grip.visible and item.grip.get_parent() == vendor.arms[0] and item._offer > 0.9, "%s: hold the sample up for the visitor" % kind)
		vendor.walking = true
		vendor._process(0.1)
		_check(not item.grip.visible, "%s: put it down before walking" % kind)
		vendor.walking = false
		vendor.fighting = true
		vendor._process(0.1)
		_check(not item.grip.visible, "%s: put it down before combat" % kind)
		vendor.working = working
		vendor.walking = walking
		vendor.fighting = fighting
		vendor._process(0.8)
		return
	_check(false, "missing resident's sample: %s" % kind)


func _check_weapon(map: WorldMapController) -> void:
	_check_goods(_view_of(map), "edge")
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	var brick := Color(String(view.layout["ground"]["floor_shop"]["stones"][0]))
	_check(brick.r > brick.g + 0.15 and brick.r > brick.b + 0.15, "weapon.c: 红砖铺地")
	_check("window" in kinds and "light_shaft" not in kinds, "the weapons catch window light without beams hanging over the rack when the wall is cut away")
	_check(kinds.count("weapon_rack") >= 3 and "shop_counter" in kinds and kinds.count("armor_stand") == 2, "racks on the walls, the counter, armour")


func _check_cloth(map: WorldMapController) -> void:
	_check_goods(_view_of(map), "silk")
	var kinds: Array[String] = _kinds(_view_of(map))
	_check("cloth_shelf" in kinds and "empty_shelf" in kinds and "cutting_table" in kinds and "cloth_bolts" in kinds, "cloth.c: 刚刚开业, half-stocked, bolts lying about")
	_check(not _life_of(map, &"city.cloth").get("tidy", true), "cloth.c: 凌乱")


func _check_boots(map: WorldMapController) -> void:
	_check_goods(_view_of(map), "boot")
	var boots: int = 0
	for look: Dictionary in _looks(map):
		boots += 1 if look["kind"] == "shelf" and look.get("boots", false) else 0
	_check(boots >= 2, "boots.c: 架子上放满了各式的皮靴: %d shelves of boots" % boots)


## house1.c: 这是一间什麽也没有的空房间.
func _check_empty(map: WorldMapController) -> void:
	_check(_looks(map).is_empty(), "house1.c: nothing in the empty room")
	var life: Dictionary = _view_of(map).layout["life"]["city.house1"]
	_check((life.get("hangings", ["x"]) as Array).is_empty(), "nothing on the walls: only dust and light")


## jiulou.c: 金壁辉煌 — red and gilt, round tables and fine sets; the 雅座 upstairs as rich.
func _check_tavern(map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var wall := Color(String(view.layout["wall_looks"][0]["wall"]))
	_check(wall.r > wall.g * 1.6, "%s: red walls, gilt (金壁辉煌), not 福林楼's" % map.map_id())
	var lamps: int = 0
	for prop: Dictionary in view.layout["props"]:
		lamps += 1 if prop["kind"] == "hanging_lantern" and String(prop.get("paper", "")).begins_with("d8452f") else 0
	_check(lamps >= 4, "red lanterns over the tables: %d" % lamps)


func _check_escort(map: WorldMapController) -> void:
	var kinds: Array[String] = _kinds(_view_of(map))
	_check("flagpole" in kinds and kinds.count("cart") == 2 and kinds.count("weapon_rack") == 2, "the 镖局's yard: its flagpole, two 镖车, racks")


func _check_shangshu(tree: SceneTree, map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var tiger: bool = false
	var roofs: Dictionary = {}
	for look: Dictionary in view.layout["wall_looks"]:
		if look.has("tile_roof"):
			roofs[look["tile_roof"]] = true
	_check(roofs.size() == 6 and view.geometry.cutaway_roofs.size() == 6, "the six houses have different tiled roofs")
	var enclosures := {}
	var translucent_smoke := false
	for entry: Dictionary in view.geometry.cutaway_roofs:
		var panel := entry["node"] as Node3D
		var vent := panel.get_node_or_null(^"Vent")
		if vent != null and vent.get_child_count() > 0:
			var puff := vent.get_child(0) as MeshInstance3D
			var haze := puff.material_override as StandardMaterial3D if puff != null else null
			translucent_smoke = haze != null and haze.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA
		var enclosure: Rect2 = entry["enclosure"]
		enclosures[enclosure] = true
		_check(panel.visible and view._under_canvas(enclosure.get_center()), "a distant room stays under its tiles")
	_check(enclosures.size() == 6, "each roof belongs to a separate room")
	_check(translucent_smoke, "kitchen smoke keeps its translucency when tiles can occlude the player")
	var boards := view.geometry.life.fish_boards
	_check(boards.size() == 1, "chufang.c: a single table for preparing fish")
	if not boards.is_empty():
		var board := boards[0]
		for i: int in 100:
			board.advance(0.05, Vector3.INF)
			if board._stretch > 0.8:
				break
		var reaching := board._stretch
		board.advance(0.05, board._cat.global_position)
		_check(reaching > board._stretch and board._stretch > 0.0, "the cat starts drawing its paw back as a visitor arrives")
		board.advance(0.5, board._cat.global_position)
		_check(is_zero_approx(board._stretch), "the cat has withdrawn its paw")
	var peonies: int = 0
	var snowballs := 0
	for look: Dictionary in _looks(map):
		tiger = tiger or (look["kind"] == "grand_chair" and look.get("hide", "") == "tiger" and Color(String(look.get("fur", "000000"))).v > 0.8)
		snowballs += 1 if look.get("bloom") == "snowball" else 0
		peonies += 1 if look["kind"] == "camellia_bed" and look.get("peony", false) else 0
	_check(tiger, "keting.c: 当中的椅子尤其大，并铺以少见的白虎皮")
	_check(peonies >= 3, "huayuan.c: 洛阳的牡丹: %d beds" % peonies)
	_check(snowballs >= 2, "huayuan.c: white flower clusters separate from the peonies")
	_check("wall_sword" in (view.layout["life"]["city.shangshu.kefang"]["hangings"] as Array), "kefang.c: 墙上则挂了把宝剑")
	_check((view.layout["life"]["city.shangshu.xiaowu"]["ambience"] as Array).is_empty(), "xiaowu.c: 什么也看不见 — nothing stirs in the dark")
	var yard: Dictionary = view.layout["ground"]["floor_yard"]
	_check((yard["stones"] as Array).size() <= 3 and float(yard.get("broken", 1.0)) < 0.05, "yuan.c: 规规整整地用清一色的大青石铺就")
	for door_id: StringName in map.doors_by_id: # TEST-ONLY: the doors open for the walk
		map.set_door_open(door_id, true)
	_check(await MapPlaces.drive_through(tree, map, [&"city.shangshu.road3", &"city.shangshu.huayuan", &"city.shangshu.road4", &"city.shangshu.feiwu"]), "through the garden to the 废屋")
	view._open_roofs()
	for entry: Dictionary in view.geometry.cutaway_roofs:
		var inside := (entry["enclosure"] as Rect2).has_point(map.player_body.global_position)
		_check((entry["node"] as Node3D).visible != inside, "walking into the ruin lifts only its own roof")


func _check_wall_top(map: WorldMapController) -> void:
	var kinds: Array[String] = _kinds(_view_of(map))
	_check(kinds.count("far_ground") == 2, "wall.c: the street below on the north, the busy yards on the south")
	const Lane = preload("res://presentation/voxel/props/voxel_lane.gd")
	var walkers := 0
	for node: Node in _view_of(map).geometry.find_children("*", "Node3D", true, false):
		if node is Lane.Passer:
			walkers += 1
			_check(node.global_position.y < 0.0, "passers-by stay below the wall walk")
	_check(walkers >= 2, "wall.c: 墙里面人来人往")


func _check_cellar(tree: SceneTree, map: WorldMapController) -> void:
	var kinds: Array[String] = _kinds(_view_of(map))
	var life: Node = map.get_node_or_null("RoomLife")
	_check("straw_patch" in kinds and (life == null or (life.get_meta("rooms", {}) as Dictionary).is_empty()), "midao1.c: the old bed, straw; a cell, no lived-in layer")
	var view := _view_of(map)
	var fixtures := view.geometry.fixtures
	var up := &"city.midao1.up"
	var down := &"city.midao1.down"
	_check(fixtures.stairs.has(up) and fixtures.covers.has(down), "both mechanisms follow their own passage")
	if not fixtures.stairs.has(up) or not fixtures.covers.has(down):
		return
	var stair := fixtures.stairs[up]
	var straw := fixtures.covers[down]
	var arrow := view.entrances[down]["node"] as Node3D
	_check(not stair._flight.visible and not straw.uncovered and not arrow.visible, "closed ceiling and undisturbed bed straw")
	var arrival := map.resolve_spawn_marker(&"city.midao1.stone_return")
	_check(map.place_player(&"city.midao1", arrival.global_position), "stand within reach of both clues")
	await _frames(tree, 4)
	for id: StringName in [&"city.midao1.landmark.bed", &"city.midao1.landmark.ceiling"]:
		var glint := view.glints.points[id]
		_check(view.pick_at(view.camera.unproject_position(glint.global_position)) == id, "pick the raised glint for %s" % id)
	_check(map.select_landmark(&"city.midao1.landmark.ceiling"), "can reach the ceiling")
	map.traverse_selected_portal()
	await _frames(tree, 46)
	_check(map.is_portal_open(up) and stair._flight.visible and stair._lid.position.x > 0.0, "the stair unfolds when the stone moves")
	map.session.advance_hidden_passages(3.0)
	await _frames(tree, 35)
	_check(not map.is_portal_open(up) and not stair._flight.visible and not straw.uncovered, "closing the ceiling leaves the straw alone")
	_check(map.select_landmark(&"city.midao1.landmark.bed") and map.inspect_selected(), "can inspect the cot")
	await _frames(tree, 54)
	_check(map.session.shared_ui().details_shown() and not straw.uncovered and not arrow.visible, "the player can finish reading before the straw moves")
	map.session.shared_ui().dismiss_current_panel()
	await _frames(tree, 10)
	_check(straw.is_processing() and not arrow.visible, "closing the page sets the straw moving before the arrow appears")
	await _frames(tree, 56)
	_check(straw.uncovered and not straw.is_processing() and arrow.visible, "inspection parts the straw and shows the passage")


func _life_of(map: WorldMapController, zone: StringName) -> Dictionary:
	var rooms: Dictionary = map.get_node("RoomLife").get_meta("rooms", {}) if map.has_node("RoomLife") else {}
	return rooms.get(String(zone), rooms.get(zone, {}))


func _gate_at(gates: Array[Dictionary], at: Vector2) -> Dictionary:
	for gate: Dictionary in gates:
		if Vector2(float(gate["at"][0]), float(gate["at"][1])).distance_to(at) < 1.0:
			return gate
	return {}


func _near_walkable(map: WorldMapController, at: Vector2) -> bool:
	for offset: Vector2 in [Vector2(36, 0), Vector2(-36, 0), Vector2(0, 36), Vector2(0, -36)]:
		if not TerrainProbe.blocks_at(map, at + offset):
			return true
	return false


func _under_prop(view: WorldVoxelView, at: Vector2) -> bool:
	for prop: Dictionary in view.layout["props"]:
		if not prop.has("size"):
			continue
		var size: Array = prop["size"]
		var box := Vector2(float(size[0]), float(size[1]))
		if absi(roundi(float(prop.get("rotation", 0)))) % 180 == 90:
			box = Vector2(box.y, box.x)
		if Rect2(Vector2(float(prop["at"][0]), float(prop["at"][1])) - box / 2.0, box).has_point(at):
			return true
	return false


func _check_map(tree: SceneTree, session: WorldSessionController, map: WorldMapController, place: String) -> void:
	_seen[map.map_id()] = true
	var view: WorldVoxelView = _view_of(map)
	_check(map.projected_view and view.camera.current, "%s uses its voxel view" % place)
	_check(view.geometry.unknown_kinds.is_empty(), "every prop kind in %s is drawn: %s" % [place, view.geometry.unknown_kinds])
	_check(view.geometry.find_children("*", "OmniLight3D", true, false).size() > 0, "%s has a light for the night" % place)
	var passages: int = 0
	for node: Node in map.find_children("*", "Area2D", true, false):
		if node is WorldPassageArea2D:
			passages += 1
	_check(view.arrows.size() == view.entrances.size() + map.doors_by_id.size() and view.entrances.size() == passages, "every way out of %s has its bobbing arrow" % place)
	var rooms: Dictionary = map.get_node("RoomLife").get_meta("rooms", {}) if map.has_node("RoomLife") else {}
	_check(map.map_id() in NO_ROOMS or not rooms.is_empty(), "%s says what its rooms are used for (lived-in)" % place)
	_check_covered(map, place)
	for door_id: StringName in map.doors_by_id: # TEST-ONLY: the doors open for the walk
		map.set_door_open(door_id, true)
	await _check_access_and_saves(tree, session, map, view)


## A house's floor is furnished to its edges (美术规划 §2), the empty room alone left bare.
func _check_covered(map: WorldMapController, place: String) -> void:
	if map.map_id() in NO_ROOMS or map.map_id() in BARE:
		return
	var floor: float = 0.0
	for zone: ZoneDefinition in GameContent.catalog().zones_for_map(map.map_id()):
		floor += MapPlaces.zone_rect(map, zone.zone_id).grow(-32.0).get_area()
	var taken: float = 0.0
	for node: Node in map.get_node("Furnishings").get_children():
		var box: Vector2 = node.get_meta("footprint")
		taken += box.x * box.y
	_check(taken / floor >= COVERED, "%s: its furniture covers %.0f%% of its floor" % [place, taken / floor * 100.0])


## On the 2D map the voxel view never changes: every room has a way to it from where the
## player stands, every NPC a spot within interaction reach on that way, and day, night, the view
## side and the animations leave the save (and gameplay RNG) as they were.
func _check_access_and_saves(tree: SceneTree, session: WorldSessionController, map: WorldMapController, view: WorldVoxelView) -> void:
	await _frames(tree, 2)
	var starts: Array[Vector2] = [map.player_body.global_position]
	for node: Node in map.find_children("*", "Marker2D", true, false):
		starts.append((node as Node2D).global_position)
	var cut_off: Array[String] = []
	for zone: ZoneDefinition in GameContent.catalog().zones_for_map(map.map_id()):
		if not _walkable_to(map, starts, MapPlaces.zone_spot(map, zone.zone_id)):
			cut_off.append(String(zone.zone_id))
	_check(cut_off.is_empty(), "every room of %s can be walked to: cut off %s" % [map.map_id(), cut_off])
	var blocked_ways: Array[String] = []
	for node: Node in map.find_children("*", "Area2D", true, false):
		var passage := node as WorldPassageArea2D
		if passage != null and not _walkable_to(map, starts, MapPlaces.passage_spot(map, passage.portal_id)):
			blocked_ways.append(String(passage.portal_id))
	_check(blocked_ways.is_empty(), "every way out of %s can be walked to past the furniture: %s" % [map.map_id(), blocked_ways])
	var out_of_reach: Array[String] = []
	for npc: NpcRuntimeState in map.npc_runtimes():
		var body: WorldCharacterBody2D = map.runtime_body_for_character(npc.character_id)
		if body == null or not npc.exists_in_map:
			continue
		var reach: float = WorldMapSelection.NEARBY_REACH
		var at: Vector2 = MapPlaces.spot(map, npc.world_location().zone_id, body.global_position, reach)
		if not at.is_finite() or at.distance_to(body.global_position) > reach or not _walkable_to(map, starts, at):
			out_of_reach.append(String(npc.spawn_point_id))
	_check(out_of_reach.is_empty(), "every NPC of %s can be walked up to within reach: %s" % [map.map_id(), out_of_reach])
	session.set_process(false)
	var saved: String = GameSaveJsonCodec.encode(Work.capture(session)).text
	for left: bool in [true, false]:
		view.set_view_side(left, true)
		for night: bool in [true, false]:
			view.set_night(night, true)
			view._process(0.1)
	_check(GameSaveJsonCodec.encode(Work.capture(session)).text == saved, "%s: light, view side, wind and smoke leave the save and RNG unchanged" % map.map_id())
	session.set_process(true)


## Pixels across the open (walkable) ground through `from`, along `step` (both ways).
func _open_run(map: WorldMapController, from: Vector2, step: Vector2) -> int:
	var count: int = 0
	for way: int in [1, -1]:
		var at: Vector2 = from if way == 1 else from - step
		while not TerrainProbe.blocks_at(map, at) and count < 100:
			count += 1
			at += step * way
	return count * 16


## Pixels across a run of `kind` cells through `from`, along `step` (both ways).
func _run(cells: Dictionary[Vector2i, String], from: Vector2i, step: Vector2i, kind: String) -> int:
	var count: int = 0
	for way: int in [1, -1]:
		var at: Vector2i = from if way == 1 else from - step
		while cells.get(at, "") == kind:
			count += 1
			at += step * way
	return count * 16


## 美术规划 §2 路和空间: a body standing anywhere on the way can be walked round.
func _check_passing(map: WorldMapController, zones: Array[StringName]) -> void:
	var blocked: Array[String] = []
	var stand := Node2D.new()
	map.add_child(stand)
	for i: int in zones.size() - 1:
		var from: Vector2 = MapPlaces.zone_spot(map, zones[i])
		var to: Vector2 = MapPlaces.zone_spot(map, zones[i + 1])
		var way: PackedVector2Array = MapRoute.path(map, from, to)
		if way.is_empty():
			blocked.append("%s-%s: no way" % [zones[i], zones[i + 1]])
			continue
		for step: int in range(4, way.size() - 4, 5):
			stand.global_position = way[step]
			if MapRoute.path(map, from, to, [stand]).is_empty():
				blocked.append("%s-%s at %s" % [zones[i], zones[i + 1], way[step]])
	stand.queue_free()
	_check(blocked.is_empty(), "every stretch on %s can be walked round a body standing in it: %s" % [map.map_id(), blocked])


func _walkable_to(map: WorldMapController, starts: Array[Vector2], to: Vector2) -> bool:
	if not to.is_finite():
		return false
	for start: Vector2 in starts:
		if not MapRoute.path(map, start, to).is_empty():
			return true
	return false


func _view_of(map: WorldMapController) -> WorldVoxelView:
	return map.get_node("MapView") as WorldVoxelView


func _looks(map: WorldMapController) -> Array[Dictionary]:
	var looks: Array[Dictionary] = []
	var furnishings: Node = map.get_node_or_null("Furnishings")
	if furnishings != null:
		for node: Node in furnishings.get_children():
			looks.append(node.get_meta("look"))
	return looks


## Every prop kind on a map: its voxel config's and the layout's blocked furniture.
func _kinds(view: WorldVoxelView) -> Array[String]:
	var result: Array[String] = []
	for prop: Dictionary in view.layout.get("props", []):
		result.append(String(prop["kind"]))
	for look: Dictionary in _looks(view.map):
		result.append(String(look["kind"]))
	return result


func _click(tree: SceneTree, button: Button) -> void:
	var click := InputEventMouseButton.new()
	click.position = button.get_global_rect().get_center()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	tree.root.push_input(click, true)
	click.pressed = false
	tree.root.push_input(click, true)


func _frames(tree: SceneTree, count: int) -> void:
	for i: int in count:
		await tree.physics_frame
		await tree.process_frame


func _check(ok: bool, label: String) -> void:
	assertions += 1
	if not ok:
		failures.append(label)
