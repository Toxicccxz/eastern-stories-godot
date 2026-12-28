extends RefCounted

## 乔阴县城 in the fixed-angle voxel view: the stone arch of the 北门 with its two lions, the
## 福林大街 between 老姚布庄 and the three-storey tavern to the ring round the 树王坟 (the great
## stump and its hole, the little brick shrine, the stele, steps on four sides), the standing
## lion before the shut 西门, the 东门's iron lion, the market, 福林楼 three storeys high, the
## square's great well and vendors, 翠柳湖 with its willows, lilies and red carp under the zigzag
## bridge to the 曼雩台's posted pillars, the 承安街's shops, the 县府衙门's lions and drum, the
## rebuilt 南门, the 火龙将军庙's terrace over the road, the lake road, the peach woods; the
## yamen's courts, the general's terrace, the tavern's floors, the stump's hollow, the beast's
## cave, the marsh and 桐柏山, the furnace, 姑射山, the crown, the cliff cave, the 云台, the 寒谷,
## the tavern's hall and the hermit's 草堂. The ways are wide enough to pass a body standing in
## them; the 2D maps decide every way through.
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const Still := preload("res://tests/runtime/snow_south_road_test.gd")
const Existing := preload("res://tests/presentation/voxel_gameplay_test.gd")
const CALMED: Array[StringName] = [&"choyin.npc.shadow", &"choyin.npc.lion", &"choyin.npc.serpent", &"choyin.npc.ghost"]
const SCENES: Array[String] = ["choyin_town", "choyin_yamen", "choyin_altar", "choyin_hotel_2f", "choyin_hotel_3f", "choyin_tree_hollow",
	"choyin_lion_cave", "choyin_east", "choyin_furnace", "choyin_guye", "choyin_crown", "choyin_cliff_cave", "choyin_summit", "choyin_valley",
	"hotel_house", "club_house", "gu_cottage"]
const MAPS: Array[StringName] = [&"choyin.town", &"choyin.yamen_compound", &"choyin.temple_altar", &"choyin.hotel_2f", &"choyin.hotel_3f",
	&"choyin.tree_hollow", &"choyin.lion_cave", &"choyin.east", &"choyin.furnace", &"choyin.guye", &"choyin.crown", &"choyin.cliff_cave",
	&"choyin.summit", &"choyin.valley", &"choyin.hotel_house", &"choyin.club_house", &"choyin.gu_cottage"]
## Keys of age and use on a building (voxel_facade.gd and the older facade keys).
const AGE: Array[String] = ["damp", "stains", "patches", "cracks", "foot_weeds", "roof_weeds", "soot", "notices"]
## Maps that are no rooms (caves, hills, the crown, the valley): no lived-in life expected.
const NO_ROOMS: Array[StringName] = [&"choyin.town", &"choyin.tree_hollow", &"choyin.lion_cave", &"choyin.east", &"choyin.furnace",
	&"choyin.guye", &"choyin.crown", &"choyin.cliff_cave", &"choyin.summit", &"choyin.valley"]
## Where a test may put the player on each map (TEST-ONLY).
const ENTRIES: Dictionary[StringName, Array] = {
	&"choyin.yamen_compound": [&"choyin.yamen", &"choyin.yamen.hall_entry"],
	&"choyin.temple_altar": [&"choyin.altar", &"choyin.altar.stairs_arrival"],
	&"choyin.hotel_2f": [&"choyin.hotel2", &"choyin.hotel2.stairs_arrival"],
	&"choyin.hotel_3f": [&"choyin.hotel3", &"choyin.hotel3.stairs_arrival"],
	&"choyin.tree_hollow": [&"choyin.tomb1", &"choyin.tomb1.hole_arrival"],
	&"choyin.lion_cave": [&"choyin.lionroom", &"choyin.lionroom.fall_arrival"],
	&"choyin.east": [&"choyin.solidpath1", &"choyin.solidpath1.gate_arrival"],
	&"choyin.furnace": [&"choyin.stove", &"choyin.stove.platform_arrival"],
	&"choyin.guye": [&"choyin.spath", &"choyin.spath.gate_arrival"],
	&"choyin.crown": [&"choyin.craneroom", &"choyin.craneroom.climb_arrival"],
	&"choyin.cliff_cave": [&"choyin.halfhole", &"choyin.halfhole.vine_arrival"],
	&"choyin.summit": [&"choyin.platform", &"choyin.platform.crane_arrival"],
	&"choyin.valley": [&"choyin.hollow", &"choyin.hollow.fall_arrival"],
	&"choyin.hotel_house": [&"choyin.hotel1", &"choyin.hotel1.stairs_return"],
	&"choyin.club_house": [&"choyin.club", &"choyin.club.fence_entry"],
	&"choyin.gu_cottage": [&"choyin.cottage_clearing", &"choyin.cottage_clearing.path_arrival"]}
## The ways a body may stand in: each stretch between neighbouring rooms can be walked round it.
const TOWN_WAYS: Array = [
	[&"choyin.n_gate", &"choyin.n_street1", &"choyin.n_street2", &"choyin.n_street3", &"choyin.tree_tomb", &"choyin.s_street3",
		&"choyin.s_street2", &"choyin.s_street1"],
	[&"choyin.tree_tomb", &"choyin.w_street3", &"choyin.w_street2", &"choyin.w_street1"],
	[&"choyin.n_street3", &"choyin.nw_street", &"choyin.w_street4"],
	[&"choyin.tree_tomb", &"choyin.e_street1", &"choyin.e_gate"],
	[&"choyin.s_street1", &"choyin.s_street4", &"choyin.s_street5", &"choyin.crossroad", &"choyin.court1"],
	[&"choyin.crossroad", &"choyin.s_gate", &"choyin.dragon_temple", &"choyin.sw_road1"],
	[&"choyin.s_street1", &"choyin.bridge1", &"choyin.bridge2", &"choyin.bridge3", &"choyin.bridge4", &"choyin.bridge5", &"choyin.entrance"]]
const EAST_WAYS: Array = [
	[&"choyin.solidpath1", &"choyin.solidpath2", &"choyin.cloudpool"],
	[&"choyin.solidpath1", &"choyin.rockpath2", &"choyin.rockpath1", &"choyin.rockyu", &"choyin.tongbhill"],
	[&"choyin.rockyu", &"choyin.fence"]]
const GUYE_WAYS: Array = [[&"choyin.spath", &"choyin.rockroad", &"choyin.guyehill"]]
const VALLEY_WAYS: Array = [[&"choyin.hollow", &"choyin.hollow1", &"choyin.hollow2", &"choyin.hollow3"]]
var assertions: int = 0
var failures: Array[String] = []
var _seen: Dictionary[StringName, bool] = {}


func run_all(tree: SceneTree) -> Dictionary:
	var furnishings := Existing.new()
	for scene: String in SCENES:
		furnishings._check_furnishings(load("res://scenes/world/choyin/%s.tscn" % scene) as PackedScene, scene)
	assertions += furnishings.assertions
	failures.append_array(furnishings.failures)
	_check_own_colours()
	# TEST-ONLY: the 鬼影, the 护草神兽, the 巨蟒 and the 孤魂野鬼 leave the walker alone (choyin_test meets them).
	var kept: Dictionary = {}
	for id: StringName in CALMED:
		var npc: NpcDefinition = GameContent.catalog().npc(id)
		if npc == null:
			continue
		kept[id] = [npc.attitude, npc._capability_ids.duplicate()]
		npc.attitude = NpcDefinition.Attitude.PEACEFUL
		npc._capability_ids.clear()
	var session: WorldSessionController = Work.create_session(tree)
	session.configure_npc_ambience_random_source(Still.Still.new())
	await _frames(tree, 4)
	_check(session.handoff_to(&"choyin.town", &"choyin.n_gate", &"choyin.n_gate", &"choyin.n_gate.road_arrival").succeeded(), "in at the 北门")
	await _frames(tree, 6)
	var town := session.active_map() as WorldMapController
	_check(town != null and town.map_id() == &"choyin.town", "inside 乔阴县城")
	if town != null and town.map_id() == &"choyin.town":
		await _check_map(tree, session, town, "乔阴县城")
		_check_town(town)
		for way: Array in TOWN_WAYS:
			_check_passing(town, way)
		_check(await MapPlaces.drive_through(tree, town, [&"choyin.n_street1", &"choyin.n_street2", &"choyin.n_street3", &"choyin.tree_tomb",
			&"choyin.s_street3", &"choyin.s_street2", &"choyin.s_street1", &"choyin.bridge1", &"choyin.bridge2", &"choyin.bridge3",
			&"choyin.bridge4", &"choyin.bridge5", &"choyin.entrance"]), "on foot down the 福林大街, over the square and the zigzag bridge to the 曼雩台")
		_check(town.place_player(&"choyin.s_street1", MapPlaces.zone_spot(town, &"choyin.s_street1")), "TEST-ONLY: back on the square")
		_check(await MapPlaces.drive_through(tree, town, [&"choyin.s_street4", &"choyin.s_street5", &"choyin.crossroad", &"choyin.s_gate",
			&"choyin.dragon_temple", &"choyin.sw_road1"]), "along the 承安街 to the 南门 and under the 火龙将军庙 to the lake road")
	for map_id: StringName in ENTRIES:
		var entry: Array = ENTRIES[map_id]
		var map := MapPlaces.enter(session, entry[0], entry[1]) # TEST-ONLY: each map as it is drawn
		await _frames(tree, 4)
		_check(map != null and map.projected_view, "%s in its voxel view" % map_id)
		if map == null:
			continue
		await _check_map(tree, session, map, String(map_id))
		match map_id:
			&"choyin.yamen_compound": _check_yamen(map)
			&"choyin.temple_altar": _check_altar(map)
			&"choyin.hotel_2f": _check_hotel_2f(map)
			&"choyin.hotel_3f": _check_hotel_3f(map)
			&"choyin.tree_hollow": _check_tree_hollow(map)
			&"choyin.lion_cave": _check_lion_cave(map)
			&"choyin.east":
				_check_east(map)
				for way: Array in EAST_WAYS:
					_check_passing(map, way)
			&"choyin.furnace": _check_furnace(map)
			&"choyin.guye":
				_check_guye(map)
				for way: Array in GUYE_WAYS:
					_check_passing(map, way)
			&"choyin.crown": _check_crown(map)
			&"choyin.cliff_cave": _check_cliff_cave(map)
			&"choyin.summit": _check_summit(map)
			&"choyin.valley":
				_check_valley(map)
				for way: Array in VALLEY_WAYS:
					_check_passing(map, way)
			&"choyin.hotel_house": _check_hotel_house(map)
			&"choyin.club_house": _check_club(map)
			&"choyin.gu_cottage": _check_gu_cottage(map)
	var missing: Array[StringName] = []
	for map_id: StringName in MAPS:
		if not _seen.has(map_id):
			missing.append(map_id)
	_check(missing.is_empty(), "every map of 乔阴县城 was seen in the voxel view: missing %s" % [missing])
	session.free()
	await _frames(tree, 2)
	for id: StringName in kept:
		var npc: NpcDefinition = GameContent.catalog().npc(id)
		npc.attitude = kept[id][0]
		npc._capability_ids = kept[id][1]
	return {"assertions": assertions, "failures": failures}


## 美术规划 §1: 砖灰, 瓦灰, 柳绿, 朱红点缀 — grey tiles on every house, willows at the lake, peach
## blossom only in the 桃林, no maples, plums or cherry.
func _check_own_colours() -> void:
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/choyin/voxel/town.json"))
	var flora: Dictionary = layout.get("flora", {})
	var wrong: Array[String] = []
	var peach_areas: int = 0
	for part: Dictionary in [flora] + flora.get("areas", []):
		for species: String in part.get("tree_types", []):
			if species in ["maple", "blossom", "plum", "apricot", "crabapple"]:
				wrong.append(species)
		peach_areas += 1 if "peach" in part.get("tree_types", []) else 0
	_check(wrong.is_empty() and "willow" in flora.get("tree_types", []) and peach_areas == 1 and not "peach" in flora.get("tree_types", []),
		"town: willows (柳绿) everywhere, peach blossom in the 桃林 only, no maples or plums (%s)" % [wrong])
	# 瓦灰 in three tiers (三镇立面分化): new tiles blue-grey, old tiles bleached pale, tiles gone
	# green with moss; every house in one of them, each tier on several, and the walls brick
	# grey, whitewashed or rammed earth.
	var tiers: Dictionary = {"new": 0, "bleached": 0, "mossy": 0}
	var walls: Dictionary = {}
	var forms: Dictionary = {}
	var heights: Dictionary = {}
	for building: Dictionary in layout.get("buildings", []):
		var roof := Color(String(building.get("roof", "000000")).get_slice(":", 0))
		if roof.g > roof.r + 0.03 and roof.g > roof.b:
			tiers["mossy"] += 1
		elif absf(roof.r - roof.g) < 0.08 and roof.r >= 0.42:
			tiers["bleached"] += 1
		elif absf(roof.r - roof.g) < 0.08 and roof.b >= roof.r and roof.r < 0.45:
			tiers["new"] += 1
		walls["whitewash" if building.has("whitewash") else building.get("construction", "plaster")] = true
		forms[building.get("roof_form", "gable")] = true
		heights[snappedf(float(building.get("height", 0.0)), 0.1)] = true
	_check(tiers["new"] + tiers["bleached"] + tiers["mossy"] == layout.get("buildings", []).size() and tiers["new"] >= 6 and tiers["bleached"] >= 6 and tiers["mossy"] >= 6,
		"town: 瓦灰 in three tiers — new, bleached, mossy (%s)" % [tiers])
	_check(walls.has("brick") and walls.has("whitewash") and walls.has("earth") and forms.has("xieshan") and forms.has("hip") and forms.has("shed") and heights.size() >= 8,
		"town: brick, whitewash and earth walls; gable, hip, shed and 歇山 roofs; storeys of many heights (%s, %s, %d)" % [walls.keys(), forms.keys(), heights.size()])
	var terrace_rail := false
	for prop: Dictionary in layout.get("props", []):
		terrace_rail = terrace_rail or prop.get("rail", "") == "a8382a"
	_check(terrace_rail and layout["ground"]["bridge"].get("waterside_rail") == "8e3a2c", "town: 朱红点缀 — the bridge's rails and the terrace's")


func _check_town(map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	var looks: Array[Dictionary] = _looks(map)
	var gates: Array[String] = []
	var stone_gates: int = 0
	var stair_runs: int = 0
	var lotus: int = 0
	var general_up: bool = false
	for prop: Dictionary in view.layout.get("props", []):
		match String(prop["kind"]):
			"gateway":
				gates.append(String(prop.get("text", "")))
				stone_gates += 1 if prop.get("stone", false) else 0
			"stair_run": stair_runs += 1
			"lotus": lotus += 1
			"deity": general_up = general_up or float(prop.get("elevation", 0.0)) > 3.0 and prop.get("armour", false)
	_check("北门" in gates and "东门" in gates and "西门" in gates and "南门" in gates and stone_gates >= 4,
		"n_gate.c, e_gate.c, w_street1.c, s_gate.c: 石牌楼 at the four gates (%s)" % [gates])
	var stele: bool = false
	var standing: bool = false
	var lions: int = 0
	var stalls: int = 0
	var peach_tree: bool = false
	var drum: bool = false
	var well: bool = false
	var posted: int = 0
	for look: Dictionary in looks:
		match String(look["kind"]):
			"stele": stele = stele or look.get("text", "") == "树王坟"
			"stone_lion":
				lions += 1
				standing = standing or look.get("standing", false) and look.has("mark")
			"stall": stalls += 1
			"tree": peach_tree = peach_tree or look.get("species", "") == "peach"
			"drum": drum = true
			"well": well = look.get("cups", false)
			"column": posted += 1 if look.get("posted", false) else 0
	_check("great_stump" in kinds and "brick_shrine" in kinds and stele, "tree_tomb.c: 一截巨大的树桩, 一间小庙; n_street3.c: 石碑上书「树王坟」")
	_check(kinds.count("stair_flight") == 4, "tree_tomb.c: 东西南北四个方向都有阶梯")
	_check(standing, "w_street1.c: 街道中央立著一尊石狮, 而且是站著的, 额头上刻著一个「□」字")
	_check(lions >= 6, "n_gate.c: 两只石狮; e_gate.c: 一只铁狮; court1.c: 两只巨大的石狮 (%d)" % lions)
	_check(drum, "court1.c: 门口有一面大皮鼓")
	_check(well, "s_street1.c: 广场中央有一口大井, 井旁用绳索绑著几只杯子")
	_check(stalls >= 8, "s_street1.c, s_street3.c, n_street3.c: 各色小贩穿梭来去 — stalls (%d)" % stalls)
	# 美术优化 E: the street faces — a horse at 福林楼, the bookshop's stall, washing and fish drying
	# on the square, dried goods and hides on 承安街, candle ends at the 树王坟 stele.
	_check("tethered_horse" in kinds and kinds.count("carry_pole") >= 4, "s_street2.c: 福林楼前车马 — a horse tied at the post, porters' loads")
	_check("book_stall" in kinds, "w_street1.c: 南边则是一间书肆 — its stall of books on the street")
	_check(kinds.count("drying_rack") >= 3, "s_street1.c: the square — washing and fish hung to dry")
	_check("animal_hide" in kinds and kinds.count("sacks") >= 3, "s_street4.c: 贩卖南北货 — hides and sacks of dried goods under the awnings")
	_check("paper_money" in kinds and kinds.count("candles") >= 3, "n_street3.c: 石台前有块石碑 — candle ends and paper money before it")
	_check("overpass" in kinds and stair_runs == 2 and general_up, "dragon_temple.c: 神像立在横跨道路的一个高台上, 从南北两边的阶梯爬上高台")
	_check("koi" in kinds and lotus >= 6 and view.geometry.water.levels.size() > 1500, "bridge1.c: 翠柳湖 — 睡莲, 浮萍, 艳红锦鲤")
	_check(not "balustrade" in kinds, "曲桥: no hand-placed rail can cross the deck")
	_check_bridge_rails(view)
	_check(posted >= 12 and peach_tree and "paper_slip" in kinds, "entrance.c: 数十根梁柱, 作品贴在这里; taolin.c: 桃树枝上挂了些字条")
	var tall: Dictionary = {}
	for building: Dictionary in view.layout.get("buildings", []):
		if building.get("knock", "") == "choyin.door.rice":
			_check(float(building["rect"][3]) <= MapPlaces.zone_rect(map, &"choyin.s_street3").position.y, "the rice shop ends before the farmer's street stall")
		if building.get("skirts", []).size() >= 2 and float(building.get("height", 0.0)) >= 8.0:
			tall[String(building.get("signboard", {}).get("text", ""))] = true
	_check(tall.has("福林楼") and tall.has("酒"), "s_street2.c: 福林楼; n_street2.c: 一家三层楼的酒馆 — three storeys each (%s)" % [tall.keys()])
	_check("city_wall" in kinds and "far_ground" in kinds, "s_street5.c: 看到南边的城墙; s_gate.c: 往南则是许多房舍与农田")
	_check(view.geometry._ground_style(Vector2(1696, 500), "street").get("style", "") == "slabs", "s_street2.c: 青石官道 — old flags, laid in rows")
	_check(view.lighting.lamps.size() >= 20, "lanterns along the streets for the night")
	_check_facades(view.layout, _looks(map))
	_check_facade_view(view)
	_check_street_finishes(map, view)


func _check_street_finishes(map: WorldMapController, view: WorldVoxelView) -> void:
	var finish := view.geometry.finish
	_check(finish != null and finish.district_map != null and view._tone != null, "乔阴: distinct streets on one map")
	if finish == null or finish.district_map == null or view._tone == null:
		return
	var field := finish.district_map.get_image()
	var area := finish.district_rect
	_check(field.has_mipmaps(), "the air can use a wider transition than the stone")
	var surfaces: Array[ShaderMaterial] = [view.geometry.wet.material, view._tone._paint]
	for surface: ShaderMaterial in surfaces:
		_check(surface.get_shader_parameter("district_map") == finish.district_map
			and surface.get_shader_parameter("district_rect") == area, "pavement and air agree on the location of every district")
	var expected := {&"choyin.tree_tomb": "ash", &"choyin.taolin": "rural", &"choyin.court1": "clear",
		&"choyin.s_gate": "clear", &"choyin.n_street1": "warm"}
	var previous := Vector2.INF
	for id: StringName in [&"choyin.bridge1", &"choyin.bridge2", &"choyin.bridge3", &"choyin.bridge4", &"choyin.bridge5"]:
		expected[id] = "clear"
		var centre := MapPlaces.zone_rect(map, id).get_center()
		if previous.is_finite():
			_check(_street_style(finish, field, previous.lerp(centre, 0.5)) == "clear", "no warm seam at a bend in the bridge")
		previous = centre
	for id: StringName in expected:
		_check(_street_style(finish, field, MapPlaces.zone_rect(map, id).get_center()) == expected[id], "the finish of %s" % id)


func _street_style(finish: VoxelMapFinish, field: Image, point: Vector2) -> String:
	var rect := finish.district_rect
	var uv := (point / VoxelMapGeometry.UNIT - Vector2(rect.x, rect.y)) * Vector2(rect.z, rect.w)
	var style := finish.style
	if Rect2(Vector2.ZERO, Vector2.ONE).has_point(uv):
		var sample := field.get_pixelv(Vector2i(uv * Vector2(field.get_size())))
		for i: int in 3:
			if sample[i] > 0.99:
				style = finish.district_styles[i]
	return VoxelMapFinish.STYLES[style]


## Check rendered rails against the walkable surface, including the two
## open landings and the single-cell jog beside the viewing platform.
func _check_bridge_rails(view: WorldVoxelView) -> void:
	var cells := view.geometry.terrain_cells
	var edges: Dictionary[Vector2i, Vector2i] = {}
	var corners: Dictionary[Vector2i, bool] = {}
	var ground := VoxelGround.new()
	ground.parent = Node3D.new()
	ground.shapes = VoxelGround.Shapes.new()
	ground.rng = RandomNumberGenerator.new()
	ground.rng.seed = 1
	var painted: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in cells:
		if cells[cell] != "bridge":
			continue
		if not painted.has(cell):
			ground.slabs(cell, cells, painted, view.layout["ground"]["bridge"])
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var neighbour := cell + side * 16
			if cells.get(neighbour, "") != "water":
				continue
			var mid := (cell + neighbour) / 2
			var tangent := Vector2i(side.y, -side.x)
			edges[mid] = tangent.abs()
			corners[mid - tangent * 8] = true
			corners[mid + tangent * 8] = true
	var rails: Dictionary[Vector2i, Vector2i] = {}
	var posts: Dictionary[Vector2i, bool] = {}
	var unique := true
	var seat_boards := 0
	for batch: Dictionary in ground.shapes.batches.values():
		for pose: Transform3D in batch["transforms"]:
			var p := Vector2i(roundi(pose.origin.x * VoxelMapGeometry.UNIT), roundi(pose.origin.z * VoxelMapGeometry.UNIT))
			if is_equal_approx(pose.origin.y, 0.85):
				unique = unique and not rails.has(p)
				rails[p] = Vector2i.RIGHT if pose.basis.x.x > pose.basis.z.z else Vector2i.DOWN
			elif is_equal_approx(pose.origin.y, 0.43):
				unique = unique and not posts.has(p)
				posts[p] = true
			elif is_equal_approx(pose.origin.y, 0.44):
				seat_boards += 1
				_check(pose.basis.z.z > pose.basis.x.x, "the viewing seat stays on the east rail without doubling back at the corner")
	ground.parent.free()
	_check(not edges.is_empty() and rails == edges, "曲桥: a rail along every water edge and none across the deck or either landing")
	_check(unique and posts == corners, "曲桥: one post at each joint")
	_check(seat_boards == 15, "曲桥: a continuous seat along the viewing platform")


## 乔阴县城立面细化: each shop's mark in the building data, the 幌杆 of the shops whose doors look
## north in the layout, every building old and lived in, no two houses alike.
func _check_facades(layout: Dictionary, looks: Array[Dictionary]) -> void:
	var tavern: Dictionary = _building(layout, [1872, 400, 2160, 624])
	_check(tavern.get("hanging_flag", {}).get("text", "") == "酒" and tavern.has("door_glow") and tavern.get("signboard", {}).get("mount", "") == "porch",
		"n_street2.c: 三层楼的酒馆 — a 酒 pennant, lit within, its board before the porch")
	var smithy: Dictionary = _building(layout, [1360, 400, 1520, 512])
	_check(smithy.get("soot", {}).get("door", false) and smithy.has("door_glow"), "n_street1.c: 有做粗活的 — the smithy's door sooted, the forge's light within")
	var cloth_shop: Dictionary = _building(layout, [1232, 640, 1520, 880])
	_check(cloth_shop.get("blade_sign", {}).get("text", "") == "布" and _hung(cloth_shop, "dyed_cloth", "south") >= 2 and cloth_shop.get("signboard", {}).get("mount", "") == "porch",
		"n_street2.c: 远近驰名的老姚布庄 — its 布 sign, cloth drying on the wall onto the 石板空地")
	var wine_house: Dictionary = _building(layout, [592, 912, 768, 1136])
	_check(wine_house.get("hanging_flag", {}).get("text", "") == "酒" and wine_house.has("door_glow") and wine_house.has("steps"), "w_street2.c: 北边是一家大酒楼 — a 酒 pennant, steps, lit within")
	var bookshop: Dictionary = _building(layout, [784, 1472, 1024, 1648])
	_check(not bookshop.has("hanging_flag") and bookshop.get("lattice", "") == "fret" and bookshop.get("windows", {}).get("sill", "") == "orchids",
		"w_street1.c: 南边则是一间书肆 — door north: no pennant there, fret windows and orchids on the south wall")
	var dyer: Dictionary = _building(layout, [1040, 1472, 1216, 1648])
	_check(_hung(dyer, "dyed_cloth", "south") >= 2 and dyer.get("damp", {}).has("color"), "w_street2.c: 南边则有一间染坊 — cloth drying on its south wall, the dye up the wall's foot")
	var dried_goods: Dictionary = _building(layout, [800, 1872, 944, 2064])
	_check(dried_goods.get("blade_sign", {}).get("text", "") == "南北货" and _hung(dried_goods, "string_hang", "west") >= 2, "s_street4.c: 贩卖南北货 — its sign square off the door, strings on the wall")
	var potter: Dictionary = _building(layout, [1120, 1872, 1264, 2064])
	_check(potter.get("blade_sign", {}).get("text", "") == "陶" and potter.get("windows", {}).get("sill", "") == "pots", "承安街: the potter's 陶 sign and pots on every sill")
	var tavern_hall: Dictionary = _building(layout, [1856, 1792, 2208, 2048])
	_check(int(tavern_hall.get("steps", {}).get("count", 0)) == 3 and tavern_hall.has("door_stones") and tavern_hall.get("couplets", {}).get("lintel", false) and tavern_hall.has("door_glow"),
		"s_street2.c: 雕梁画栋的福林楼 — three steps, drum stones, couplets with a 横批, lit within")
	var yamen_gate: Dictionary = _building(layout, [528, 1696, 752, 1792])
	var gate_look: Dictionary = layout.get("door_looks", {}).get("choyin.court1.gate", {})
	_check(gate_look.get("kind", "") == "old_gate" and gate_look.get("studs", "") == "d6b25a" and gate_look.get("open", false) and int(gate_look.get("size", [160])[0]) < 120 and not yamen_gate.has("doorway")
		and int(yamen_gate.get("steps", {}).get("count", 0)) == 3 and float(yamen_gate.get("notices", 0.0)) > 0.0 and not yamen_gate.has("cracks") and not yamen_gate.has("patches"),
		"court1.c: 高大的大门; s_gate.c: 修缮勤快 — the 衙门大门's look red with gilt studs (swung open once the drum opens it), the hall's doorway open behind it, three steps, the magistrate's notices, no cracks or mends")
	# The shops whose doors look north hold their names over the roofs on 幌杆 in the layout.
	var poles: Array[String] = []
	for look: Dictionary in looks:
		if String(look["kind"]) == "pole_banner":
			poles.append(String(look.get("text", "")))
	poles.sort()
	_check(poles == ["书", "杂货", "福林楼", "米"], "幌杆 for 书肆, the 西大街's 杂货 and 米店 (doors north) and 福林楼 on the square: %s" % [poles])
	# Old and lived in (美术规划 §2 item 7): two or more marks of age and use on every building.
	var young: Array[String] = []
	for building: Dictionary in layout["buildings"]:
		var marks: int = 0
		for key: String in AGE:
			marks += 1 if building.has(key) else 0
		if marks < 2:
			young.append(String(building.get("note", building["rect"])).left(24))
	_check(young.is_empty(), "every building is old and lived in: %s" % [young])
	# No two of the houses alike: what hangs on their walls and how they are built.
	var seen: Dictionary = {}
	var alike: Array[String] = []
	var houses: int = 0
	for building: Dictionary in layout["buildings"]:
		if building.has("signboard") or building.has("blade_sign") or building.has("ridge_beasts"):
			continue
		houses += 1
		var kinds: Array = []
		for item: Dictionary in building.get("wall_hangings", []):
			kinds.append("%s:%s" % [item["kind"], item.get("goods", "")])
		var form: String = "%s %s %s %s" % [building.get("construction", ""), building.get("roof_form", ""), String(building.get("door_paper", {}).get("kind", "")), ",".join(kinds)]
		if seen.has(form):
			alike.append(form)
		seen[form] = true
	_check(houses >= 12 and alike.is_empty(), "the %d houses are dressed each its own way: %s" % [houses, alike])


## In the built view: the 幌杆 banners stand over the ridges (福林楼's over the square beside its
## nine-unit hall), the boards hung before the porches sit under the porch eaves where the camera
## sees them, and the doorways lit within glow more by night than by day.
func _check_facade_view(view: WorldVoxelView) -> void:
	var labels: Dictionary = {}
	for node: Node in view.geometry.find_children("*", "Label3D", true, false):
		labels[(node as Label3D).text] = (labels.get((node as Label3D).text, []) as Array) + [node]
	var low: Array[String] = []
	for text: String in ["书", "杂货", "米", "福林楼"]:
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
		var seen: bool = false
		for label: Label3D in labels.get(tr(String(board["text"])), []):
			seen = seen or label.global_position.y < 2.8
		if not seen:
			hidden.append(String(board["text"]))
	_check(hung >= 6 and hidden.is_empty(), "each porch-hung board hangs under the porch's eave: %d hung, hidden %s" % [hung, hidden])
	var warm: int = 0
	var forge: bool = false
	for node: Node in view.geometry.find_children("*", "OmniLight3D", true, false):
		var light := node as OmniLight3D
		var brighter: bool = float(light.get_meta("night_energy", 0.0)) > float(light.get_meta("day_energy", 0.0))
		if light.light_color.is_equal_approx(Color("ffb060")) and brighter:
			warm += 1
		if light.light_color.is_equal_approx(Color("ff6a2a")) and brighter:
			forge = true
	_check(warm >= 3 and forge, "the taverns' doorways and the forge glow, more by night than by day (%d warm)" % warm)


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


func _check_yamen(map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	var gavel: bool = false
	for look: Dictionary in _looks(map):
		gavel = gavel or look["kind"] == "writing_desk" and look.get("gavel", false)
	_check(gavel and kinds.count("folding_screen") == 2 and kinds.count("punishment_tools") == 2, "yamen.c: 书案上放着笔, 墨, 纸, 砚, 惊堂木; 两旁各置屏风; 堂下摆着各式刑具")
	var plaque: bool = false
	for prop: Dictionary in view.layout.get("props", []):
		plaque = plaque or prop["kind"] == "sign" and prop.get("text", "") == "明镜高悬"
	_check(plaque, "yamen.c: 正中高悬一匾")
	# The 衙门大门 is one door on both maps: the yard's config carries the town's look for it.
	var gate_look: Dictionary = view.layout.get("door_looks", {}).get("choyin.court1.gate", {})
	var town_look: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/choyin/voxel/town.json")) as Dictionary).get("door_looks", {}).get("choyin.court1.gate", {})
	_check(gate_look.get("kind", "") == "old_gate" and gate_look.get("studs", "") == town_look.get("studs", "x") and gate_look.get("size", []) == town_look.get("size", []) and gate_look.get("open", false),
		"court1.c: 高大的大门 — the same red studded gate seen from the yard as from the street")
	_check(kinds.count("pavilion") >= 2 and view.geometry.water.levels.size() > 10 and "zither_table" in kinds, "yamen_yard.c: 亭榭错落有致; yamen_iner.c: 品茶, 吟诗, 作画之所")


func _check_altar(map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var surface := view.geometry.wet.material
	var contacts := surface.get_shader_parameter("finish_contact_map") as Texture2D
	_check(contacts != null and (surface.get_shader_parameter("settled_dust") as Color).a > 0.0,
		"even with no second district, the altar and incense burner leave ash close to their feet")
	_check(view.geometry.rain_shelters.size() == 1, "the roof over the general still shelters the altar when cut away")
	var beasts: Array[String] = []
	var general: bool = false
	for look: Dictionary in _looks(map):
		if look["kind"] == "beast_statue":
			beasts.append(String(look.get("beast", "")))
		general = general or look["kind"] == "deity" and look.get("armour", false)
	beasts.sort()
	_check(general and beasts == ["bear", "eagle", "leopard", "tiger"], "altar.c: 火龙将军高大威武的神像, 旁边还有虎豹熊鹰四位将军 (%s)" % [beasts])
	_check("balustrade" in _kinds(view) and view.layout.get("low_walls", []).size() == 4, "altar.c: 隔著栏杆可以看见下面的街道 — a parapet, not walls")


func _check_hotel_2f(map: WorldMapController) -> void:
	var kinds: Array[String] = _kinds(_view_of(map))
	_check(kinds.count("square_table") == 6 and kinds.count("window") >= 7 and "zither_table" in kinds, "hotel2.c: 二楼雅座, 从这里可以眺望乔阴县城的市景")
	var view: WorldVoxelView = _view_of(map)
	_check("folding_screen" in kinds and kinds.count("clutter") >= 4, "hotel2.c: 雅座 — a screen, wine and books among the cups")
	var air := view.geometry.ambience
	_check(view.geometry.life.ambience_made.get(&"choyin.hotel2", 0) >= 2
		and air._motes.any(func(m: Dictionary) -> bool: return m["flit"] > 0.0)
		and air._motes.any(func(m: Dictionary) -> bool: return is_zero_approx(m["flit"])),
		"雅座: moths at the lanterns and dust by the windows, in place of kitchen steam")
	# The window shafts supply the afternoon light. A second shaft attached to
	# dust would hang in mid-air when the side wall cuts away.
	var daylight := false
	for material: StandardMaterial3D in view.lighting.hazes:
		var haze: Array = material.get_meta("haze")
		daylight = daylight or haze[0] > 0.0
		_check(is_zero_approx(haze[1]), "雅座: window shafts fade out at night")
	_check(daylight and air._sunbeams.is_empty(), "雅座: afternoon light without a floating side beam")


func _check_hotel_3f(map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	_check(kinds.count("closed_door") == 6 and "weapon_rack" in kinds and kinds.count("travel_chest") == 2, "hotel3.c: 客房, 富商大贾, 武师担任守卫")
	_check(kinds.count("clutter") >= 7 and "pot" in kinds and view.geometry.life.ambience_made.get(&"choyin.hotel3", 0) >= 1, "hotel3.c: each guest's own things outside his door; moths at the corridor's lanterns")
	# His look is his card (人物外观), the map adding nothing over it.
	var guard: Dictionary = PersonLooks.resolve(view.layout.get("actors", {}), "choyin.npc.guard")
	var cloth := Color(String(guard.get("coat", "000000")))
	_check(cloth.b > cloth.r + 0.1 and cloth.b > cloth.g, "hotel3.c: 一个身穿蓝布衣的人: %s" % guard.get("coat", ""))


func _check_tree_hollow(map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	_check(kinds.count("pillar_root") >= 6 and "haystack" in kinds and "light_shaft" in kinds, "tomb1-2.c: 盘根错节的树根, 一堆乾草, the hole above")
	_check(String(view.layout.get("wall_looks", [{}])[0].get("style", "")) == "earth", "tomb1.c: 粗糙的洞壁")
	_check(view.layout.get("items", {}).get("es2:d/choyin/obj/chest", {}).get("kind", "") == "travel_chest", "tomb3.c: 桃木箱")


func _check_lion_cave(map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var eyes: int = 0
	for prop: Dictionary in view.layout.get("props", []):
		eyes += 1 if prop["kind"] == "glow" and String(prop.get("color", "")).begins_with("ff2a") else 0
	_check(eyes == 2 and float(view.layout["light"]["ambient_energy"][0]) < 0.2, "lionroom.c: 洞内黑漆漆的, 在一个角落里有两点红光闪烁")
	_check("bones" in _kinds(view), "the beast's lair")


func _check_east(map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	var marsh: int = 0
	for cell: Vector2i in view.geometry.water.looks:
		marsh += 1 if String(view.geometry.water.looks[cell].get("kind", "")) == "shallow_water" or view.geometry.water.levels[cell] > -0.1 else 0
	_check(marsh > 200 and view.layout["light"].get("areas", []).size() >= 1 and "cloud_sea" in kinds, "cloudpool.c: 云梦大泽八百里, 雾气沼沼")
	var bamboo: int = 0
	var pine_on_rock: bool = false
	for look: Dictionary in _looks(map):
		bamboo += 1 if look["kind"] == "tree" and look.get("species", "") == "bamboo" else 0
	for prop: Dictionary in view.layout.get("props", []):
		pine_on_rock = pine_on_rock or prop["kind"] == "tree" and prop.get("species", "") == "old_pine" and float(prop.get("elevation", 0.0)) > 1.0
	_check(bamboo >= 8 and kinds.count("fence") >= 4, "fence.c: 诺大的一片竹林, 竹篱; rockyu.c: 山坡尽是湘妃竹")
	_check("boulder" in kinds and pine_on_rock and "cave_mouth" in kinds and "flames" in kinds, "tongbhill.c: 一株老松立于巨石之上; 东边山壁天成一洞, 终日烈焰雄雄")
	_check(view.geometry._ground_style(Vector2(768, 1300), "street").get("moss_chance", 0.0) >= 0.4, "rockpath1.c: 铺路的青石, 已快被茅草遮没")
	var thatched: bool = false
	for building: Dictionary in view.layout.get("buildings", []):
		thatched = thatched or building.get("roof_tiles", "") == "thatch"
	_check(thatched, "club.c: 一间由白茅草搭成的草堂")


func _check_furnace(map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	_check("pill_furnace" in _kinds(view) and view.layout.get("ambience", {}).get("lightning", []).size() >= 1, "stove.c: 雷霆不断击向一粒粒仙丹, 炉门好象开着")
	# The 仙丹 lie as their own 背包 picture (item_looks.json's `pill`), no map override; nothing on
	# the floor falls back to a plain box (a look the props files cannot draw would).
	var boxed: Array[StringName] = []
	for id: StringName in view.objects:
		if (view.objects[id] as Node3D).get_node_or_null("Look") == null:
			boxed.append(id)
	_check(not view.layout.get("items", {}).has("es2:d/choyin/obj/tablet") and not view.objects.is_empty() and boxed.is_empty(),
		"stove.c: 仙丹 on the floor lie as pills, none a plain box (%d on the floor, boxed %s)" % [view.objects.size(), boxed])
	_check(view.geometry.cliffs != null and view.geometry.cliffs.face_count > 0, "tongbhill.c: the furnace is inside the cliff")
	var state := map.session.player_runtime().state
	_check_firebox(view, true)
	state.marks["云台说破了"] = 1 # TEST-ONLY: both attendants have left.
	view.restage()
	_check_firebox(view, false)
	state.marks.erase("云台说破了")
	view.restage()


func _check_firebox(view: WorldVoxelView, lit: bool) -> void:
	const Bed = preload("res://presentation/voxel/props/voxel_iron_furnace.gd")
	var visible := 0
	for row: Dictionary in view.geometry.staged_props:
		var piece: Node3D = row["node"]
		if row["look"]["kind"] != "pill_furnace" or not piece.visible:
			continue
		visible += 1
		var bed := piece.find_child("Pills", true, false) as Bed
		var fire := not piece.find_children("*", "OmniLight3D", true, false).is_empty()
		_check(fire == lit and bed != null and bed.is_processing() == lit, "the fire and pills cool once the boys leave")
		if not lit or bed == null:
			continue
		var air := view.geometry.ambience
		var clock := air.clock
		var times := bed._struck.duplicate()
		var storm: Dictionary = air._bolts[0]
		air.clock = (10.0 - float(storm["phase"])) * float(storm["every"]) + 0.02
		air.advance(0.0)
		bed._process(0.0)
		var red := 0
		for at: float in bed._struck:
			if is_equal_approx(at, air.clock):
				red += 1
		_check(red == 1, "a bolt reaches a single pill on the open furnace")
		bed._struck = times
		air.clock = clock
		air.advance(0.0)
	_check(visible == 1, "one furnace at a time")


func _check_guye(map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	var ruined: int = 0
	var remnants: Array[String] = []
	for building: Dictionary in view.layout.get("buildings", []):
		ruined += 1 if building.get("ruined", false) else 0
		remnants.append(String(building.get("ruined_roof", "")))
	_check(ruined == 2, "spath.c: 路旁隐约可见房舍, 皆已破败")
	_check("pan" in remnants and "reed" in remnants, "the two broken roofs keep different materials")
	var broken: bool = false
	var old_tree: bool = false
	for look: Dictionary in _looks(map):
		broken = broken or look["kind"] == "stele" and look.get("broken", false) and look.get("text", "") == "姑射山"
		old_tree = old_tree or look["kind"] == "great_tree" and float(look.get("height", 0.0)) >= 10.0
	_check(broken, "rockroad.c: 山前断碑字迹依稀可辨——「姑射山』")
	_check(old_tree and "vines" in kinds, "guyehill.c: 一株万年古树; 藤蔓错杂")
	_check(view.geometry.find_child("CamphorCrown", true, false) != null, "the climbable tree has a forked camphor crown")
	_check("far_peak" in kinds and kinds.count("cloud_sea") >= 2 and "cave_mouth" in kinds and view.geometry.cliffs != null, "rockroad.c: 云雾缭绕; guyehill.c: 半山腰处, 隐隐可见一洞, 流云出岫")
	_check_roost(map, view)


func _check_roost(map: WorldMapController, view: WorldVoxelView) -> void:
	const Flock := preload("res://presentation/voxel/props/voxel_grain_sparrows.gd")
	var flock := view.geometry.find_child("Longtails", true, false) as Flock
	_check(flock != null and flock.birds.size() == 3, "a small flock below the broken tiles")
	if flock == null or flock.birds.size() != 3:
		return
	var air := flock.air
	var observer := air.observer
	var camera := air.camera
	var clock := air.clock
	var night := air.night
	air.camera = null
	air.night = 0.0
	air.observer = Vector2.INF
	flock._process(0.0)
	air.clock += 12.0
	flock._process(0.0)
	var first := flock.birds[0]
	var yard := air.to_local(flock.to_global(first.spot))
	air.observer = MapPlaces.spot(map, &"choyin.spath", Vector2(yard.x, yard.z) * VoxelMapGeometry.UNIT, 48.0)
	_check(air.observer.is_finite() and first.position.is_equal_approx(first.spot), "the feeding ground is within reach")
	flock._process(0.0)
	air.clock += 0.21
	flock._process(0.0)
	_check(first.flying and not flock.birds[2].flying, "the nearest longtail breaks away first")
	air.clock += 2.0
	flock._process(0.0)
	for bird: Flock.Sparrow in flock.birds:
		_check(bird.sack.y > 1.7 and bird.position.is_equal_approx(bird.sack), "lands up on the roof")
	air.observer = Vector2.INF
	flock._process(0.0)
	air.clock += 12.0
	flock._process(0.0)
	_check(first.position.is_equal_approx(first.spot), "the birds return when the yard is clear")
	air.observer = observer
	air.camera = camera
	air.clock = clock
	air.night = night


func _check_crown(map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	_check("stump" in _kinds(view) and "cloud_sea" in _kinds(view), "craneroom.c: 树冠白雾升腾")
	_check(String(view.layout.get("actors", {}).get("choyin.npc.crane", {}).get("body", "")) == "flyer", "crane.c: 白羽如雪 — the cranes fly")


func _check_cliff_cave(map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	_check("light_shaft" in _kinds(view) and view.layout.get("items", {}).get("es2:d/choyin/obj/goldenrope", {}).get("kind", "") == "rope_coil", "halfhole.c: 四壁空无一物; the 缚仙绳")


func _check_summit(map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	_check("jade_dais" in kinds and "banner" in kinds, "platform.c: 一座精雕细琢的玉台; 台旁置一云幡")
	_check(kinds.count("cloud_sea") >= 2 and kinds.count("glow") >= 3, "platform.c: 祥云朵朵, 瑞彩千条")


func _check_valley(map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	_check("vase_hollow" in _kinds(view) and view.layout.get("items", {}).get("es2:d/choyin/obj/orchid", {}).get("kind", "") == "orchid", "hollow3.c: 一株寒谷幽兰; 山壁天然行成一空穴")
	_check(view.geometry.cliffs != null and float(view.layout["cliffs"].get("rough", 1.0)) <= 0.1, "hollow.c: 两面皆为峭壁, 光滑无物")


func _check_hotel_house(map: WorldMapController) -> void:
	var kinds: Array[String] = _kinds(_view_of(map))
	_check("counter" in kinds and kinds.count("square_table") == 6 and kinds.count("stool") >= 12 and kinds.count("wine_jars") >= 2 and "stairs" in kinds,
		"hotel1.c: 酒楼一楼多半是县城里熟客人, 东北边有一道方梯通往楼上雅座")


func _check_club(map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	var books: bool = false
	for look: Dictionary in _looks(map):
		books = books or look["kind"] == "tea_table" and look.get("books", false)
	_check(books and "couch" in kinds and kinds.count("chair") == 4, "club.c: 室内仅有一竹榻, 一矮几, 四把竹椅; 矮几上摊有书卷")
	var rubbing: bool = false
	for prop: Dictionary in view.layout.get("props", []):
		rubbing = rubbing or prop["kind"] == "sign" and String(prop.get("text", "")).begins_with("书有未曾经我读")
	_check(rubbing and String(view.layout.get("wall_looks", [{}])[0].get("style", "")) == "earth", "club.c: 白茅草搭成; 堂前一幅拓片, 上书: 书有未曾经我读 事无不可对人言")


## 顾停云's 草堂 (师娘彩蛋第二批 B1): peach trees close round the clearing, the pool by the door, the
## writing desk, and on the walls 楷书 only.
func _check_gu_cottage(map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var peach: int = 0
	var desk: bool = false
	for look: Dictionary in _looks(map):
		peach += 1 if look["kind"] == "tree" and look.get("species", "") == "peach" else 0
		desk = desk or look["kind"] == "writing_desk" and look.has("vase")
	var kinds: Array[String] = _kinds(view)
	_check(peach >= 4 and desk and "pool" in kinds and "bookcase" in kinds and "bed" in kinds, "cottage_clearing: 桃树、门边的小水池；cottage: 书案、一架书、一张窄床")
	var scrolls: Array[Dictionary] = []
	for prop: Dictionary in view.layout.get("props", []):
		if prop["kind"] == "wall_scroll":
			scrolls.append(prop)
	_check(scrolls.size() >= 3 and scrolls.all(func(p: Dictionary) -> bool: return p.get("calligraphy", false)), "cottage: 墙上挂的没有一幅狂草，全是楷书")


## Each stretch of the way between neighbouring rooms, with a body standing anywhere on it, can
## still be walked round, never touching it (a 5-cell square about the body is solid).
func _check_passing(map: WorldMapController, zones: Array) -> void:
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


## What every map must show: its view, every prop kind drawn, a light for the night, an arrow at
## every way out, tall decor standing clear of the walkable ground, every room and NPC still
## reachable, and the save and RNG untouched by the view.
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
	for door_id: StringName in map.doors_by_id: # TEST-ONLY: the 柴门 and the 铜钉大门 open for the walk
		map.set_door_open(door_id, true)
	await _check_access_and_saves(tree, session, map, view)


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
	if map.map_id() == &"choyin.town":
		_check_lakeside(view.geometry)
	if map.map_id() in [&"choyin.hotel_house", &"choyin.hotel_2f"]:
		_check_dining(view.geometry, map.map_id() == &"choyin.hotel_2f")
	for left: bool in [true, false]:
		view.set_view_side(left, true)
		for night: bool in [true, false]:
			view.set_night(night, true)
			view._process(0.1)
	_check(GameSaveJsonCodec.encode(Work.capture(session)).text == saved, "%s: light, view side, petals and fumes leave the save and RNG unchanged" % map.map_id())
	session.set_process(true)


func _check_lakeside(geometry: VoxelMapGeometry) -> void:
	const Market = preload("res://presentation/voxel/props/voxel_market.gd")
	const Lily = preload("res://presentation/voxel/props/voxel_water_lily.gd")
	var air := geometry.ambience
	var camera := air.camera
	var night := air.night
	var clock := air.clock
	var observer := air.observer
	air.camera = null
	var hawkers := geometry.find_children("Hawker", "Node3D", true, false)
	_check(hawkers.size() == 3, "fish, sweets and clay toys each have a vendor")
	for vendor: Market.Hawker in hawkers:
		air.night = 0.0
		air.observer = Vector2(vendor.centre.x, vendor.centre.z) * VoxelMapGeometry.UNIT
		for i: int in 24:
			air.clock += 0.05
			vendor._process(0.05)
		_check(vendor.visible and vendor.attention > 0.9, "passing shoppers draw the vendor's attention")
		air.night = 1.0
		vendor._process(0.0)
		_check(not vendor.visible, "the market closes at night")
	var lily := geometry.find_child("Skimmer", true, false) as Lily
	_check(lily != null, "dragonflies perch on the water lilies")
	if lily != null:
		air.night = 0.0
		air.observer = Vector2.INF
		air.clock = lily.start + 6.0
		lily._process(0.05)
		_check(lily.body.position.is_equal_approx(lily.rest), "a dragonfly waits on the blossom")
		air.observer = Vector2(lily.centre.x, lily.centre.z) * VoxelMapGeometry.UNIT
		air.clock += 0.1
		lily._process(0.1)
		air.clock += 1.9
		lily._process(1.9)
		_check(lily.rings.visible and lily.body.position.y < lily.rest.y, "the startled dragonfly dips and leaves a ripple")
		air.clock += 2.0
		lily._process(2.0)
		_check(not lily.rings.visible and lily.body.position.is_equal_approx(lily.rest), "the dragonfly lands and the ripple fades")
	air.clock = clock
	air.camera = camera
	air.observer = observer
	air.night = night


## Inspect even the seats outside the stair camera, between the save snapshots.
func _check_dining(geometry: VoxelMapGeometry, upstairs: bool) -> void:
	const Dining = preload("res://presentation/voxel/props/voxel_dining.gd")
	var air := geometry.ambience
	var camera := air.camera
	var night := air.night
	var clock := air.clock
	air.camera = null
	air.night = 0.0
	if upstairs:
		var player := geometry.find_child("StringPlayer", true, false) as Dining.Musician
		_check(player != null, "a musician sits at the zither in the 雅座")
		if player != null:
			var presses := false
			var releases := false
			for i: int in 80:
				air.clock += 0.05
				player._process(0.05)
				presses = presses or player.arms[0].rotation.x > -1.35
				releases = releases or player.arms[0].rotation.x < -1.43
			_check(player.visible and presses and releases, "the right hand plucks and releases the strings")
	else:
		var diners := geometry.find_children("Diner", "Node3D", true, false)
		var remaining := 0
		for diner: Dining.Diner in diners:
			air.night = 0.0
			var lifted := false
			var swallowed := false
			for i: int in 160:
				air.clock += 0.05
				diner._process(0.05)
				lifted = lifted or (diner.bite.visible and diner.bite.position.y > 1.35)
				swallowed = swallowed or (lifted and not diner.bite.visible)
			_check(diner.visible and swallowed, "a regular takes a bite from the rice bowl")
			air.night = 1.0
			diner._process(0.0)
			remaining += 1 if diner.visible else 0
		_check(remaining > 0 and remaining < diners.size(), "only the late diners stay for supper")
	air.clock = clock
	air.camera = camera
	air.night = night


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


func _frames(tree: SceneTree, count: int) -> void:
	for i: int in count:
		await tree.physics_frame
		await tree.process_frame


func _check(ok: bool, label: String) -> void:
	assertions += 1
	if not ok:
		failures.append(label)
