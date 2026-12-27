extends RefCounted

## 卧龙岗 and 绮云镇 in the fixed-angle voxel view: the road over the ridge, the town gate, the
## markets and the crossroad's 古槐, the shops and houses, 香茗坊 and its upper floor, the tea
## field, 张家花园 and the ferry landing on 泓水. The 2D maps still decide every way through: the
## walk comes down from 雪亭镇 over the ridge, through the markets to the crossroad, up into the tea
## house and down again, into the escort agency and the gaming house, and on to the landing and
## the garden, past the furniture the layout added.
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const Still := preload("res://tests/runtime/snow_south_road_test.gd")
const Existing := preload("res://tests/presentation/voxel_gameplay_test.gd")
const Flyer := preload("res://presentation/voxel/actors/voxel_flyer.gd")
const CALMED: Array[StringName] = [&"cloud.npc.gangster", &"cloud.npc.thief", &"snow.npc.crazy_dog"]
const SCENES: Array[String] = ["cloud_outdoor", "cloud_tearoom_upstairs", "cloud_jiyuan_upstairs", "cloud_duchang_upstairs", "biaoju_house",
	"bookstore_house", "butchery_house", "drugstore_house", "duchang_house", "yard_house", "jiyuan_house", "rich_house", "marry_house",
	"monky_house", "tailory_house", "tearoom_house", "weapony_house", "zaihuoy_house"]
const MAPS: Array[StringName] = [&"cloud.outdoor", &"cloud.tearoom_upstairs", &"cloud.jiyuan_upstairs", &"cloud.duchang_upstairs",
	&"cloud.biaoju_house", &"cloud.bookstore_house", &"cloud.butchery_house", &"cloud.drugstore_house", &"cloud.duchang_house",
	&"cloud.yard_house", &"cloud.jiyuan_house", &"cloud.rich_house", &"cloud.marry_house", &"cloud.monky_house", &"cloud.tailory_house",
	&"cloud.tearoom_house", &"cloud.weapony_house", &"cloud.zaihuoy_house"]
## The rooms the walk does not pass through, each entered at its own way in.
const OTHERS: Array[StringName] = [&"cloud.bookstore", &"cloud.butchery", &"cloud.drugstore", &"cloud.woodboxy", &"cloud.jiyuan", &"cloud.jiyuan2",
	&"cloud.duchang2", &"cloud.rich", &"cloud.marry_room", &"cloud.monky", &"cloud.tailory", &"cloud.weapony", &"cloud.zaihuoy"]
## Keys of age and use on a building (voxel_facade.gd and the older facade keys).
const AGE: Array[String] = ["damp", "stains", "patches", "cracks", "foot_weeds", "roof_weeds", "soot", "notices"]
var assertions: int = 0
var failures: Array[String] = []
var _seen: Dictionary[StringName, bool] = {}


func run_all(tree: SceneTree) -> Dictionary:
	var furnishings := Existing.new()
	for scene: String in SCENES:
		furnishings._check_furnishings(load("res://scenes/world/cloud/%s.tscn" % scene) as PackedScene, scene)
	assertions += furnishings.assertions
	failures.append_array(furnishings.failures)
	# TEST-ONLY: the ridge's robbers and the garden's thief leave the walker alone (cloud_test meets them).
	var kept: Dictionary = {}
	for id: StringName in CALMED:
		var npc: NpcDefinition = GameContent.catalog().npc(id)
		kept[id] = [npc.attitude, npc._capability_ids.duplicate()]
		npc.attitude = NpcDefinition.Attitude.PEACEFUL
		npc._capability_ids.clear()
	var session: WorldSessionController = Work.create_session(tree)
	session.configure_npc_ambience_random_source(Still.Still.new())
	await _frames(tree, 4)
	_check_snow_seam()
	var snow := MapPlaces.enter(session, &"snow.sroad1", &"snow.sroad1.cloud_return")
	_check(snow != null, "on 雪亭镇's south road")
	if snow != null:
		await _frames(tree, 4)
		_check(await MapPlaces.take_passage(tree, snow, &"snow.sroad1.south"), "south out of 雪亭镇 toward 卧龙岗")
		await _frames(tree, 6)
		var outdoor := session.active_map() as WorldMapController
		_check(outdoor != null and outdoor.map_id() == &"cloud.outdoor", "on the 黄土路 below 卧龙岗")
		if outdoor != null and outdoor.map_id() == &"cloud.outdoor":
			await _check_town(tree, session, outdoor)
			await _walk_the_town(tree, session)
	for zone: StringName in OTHERS:
		await _check_room(tree, session, zone)
	var missing: Array[StringName] = []
	for map_id: StringName in MAPS:
		if not _seen.has(map_id):
			missing.append(map_id)
	_check(missing.is_empty(), "every map of 卧龙岗 and 绮云镇 was seen in the voxel view: missing %s" % [missing])
	for id: StringName in CALMED:
		var npc: NpcDefinition = GameContent.catalog().npc(id)
		npc.attitude = kept[id][0]
		npc._capability_ids.assign(kept[id][1])
	session.free()
	await _frames(tree, 2)
	return {"assertions": assertions, "failures": failures}


## 雪亭镇's side of the seam: its road runs on south past the way out, the trees change.
func _check_snow_seam() -> void:
	var snow: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/snow/voxel/outdoor.json"))
	_check(snow.get("exit_trails", {}).has("snow.sroad1.south"), "雪亭镇's south road runs on toward 卧龙岗 past its way out")
	var toward_ridge: bool = false
	for area: Dictionary in snow.get("flora", {}).get("areas", []):
		var r: Array = area.get("rect", area.get("rects", [[0, 0, 0, 0]])[0])
		toward_ridge = toward_ridge or Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]).has_point(Vector2(0, 864))
	_check(toward_ridge, "雪亭镇's trees turn toward 卧龙岗's woods at its south end")


func _check_town(tree: SceneTree, session: WorldSessionController, map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	await _check_map(tree, session, map, "卧龙岗 and 绮云镇")
	var kinds: Array[String] = _kinds(view)
	for kind: String in ["great_tree", "notice_post", "gateway", "boundary_stone", "stall", "tea_stall", "tea_bushes", "tea_basket", "drying_rack",
			"water_vat", "firewood", "carry_pole", "lantern_string", "cart", "flagpole", "stone_lion", "pavilion", "rockery", "lotus",
			"moon_gate", "stone_table", "jetty", "ferry", "skiff", "bank_stones", "mooring_post", "fishing_net", "far_shore", "reeds", "bench", "cargo"]:
		_check(kind in kinds, "the town has its %s" % kind)
	var signs: Array[String] = []
	var two_storeys: int = 0
	var forms: Dictionary = {}
	for building: Dictionary in view.layout.get("buildings", []):
		_check(building.get("stepped_tiles", false), "the roof over %s is laid in voxel courses" % [building["rect"]])
		forms[building["roof_form"]] = true
		if building.has("signboard"):
			signs.append(String((building["signboard"] as Dictionary).get("text", "")))
		two_storeys += 1 if building.has("skirt") else 0
	for text: String in ["香茗坊", "振远镖局", "赌", "怡红院", "张府", "红娘庄", "斋院", "药店", "棺材铺", "布庄", "兵器屋", "杂货", "书局"]:
		_check(text in signs, "a shop front shows its board: %s" % text)
	_check(two_storeys >= 2, "香茗坊 and 怡红院 stand two storeys over the street (nwroad1.c, nroad2.c)")
	_check(forms.size() >= 7, "tea houses, shops, homes and landing sheds have distinct silhouettes")
	var street: Dictionary = view.geometry._ground_style(Vector2(1832, 2776), "street")
	var bank: Dictionary = view.geometry._ground_style(Vector2(1800, 3080), "riverbank")
	var cross: Dictionary = view.geometry._ground_style(Vector2(1768, 2440), "street")
	_check(street.get("rough", 0.0) > 0.5 and street.has("drain") and cross.get("rough", 0.0) > 0.5
		and street["lengths"][0] == 1 and street["lengths"][1] > street["depths"][1]
		and cross["depths"][0] == 1 and cross["depths"][1] > cross["lengths"][1],
		"old short and long 青石 laid by eye across the two streets, street %s, crossing %s" % [street, cross])
	_check(bank.get("style", "") == "scree" and bank.get("packed", false), "the 青石道 opens onto a gravel strand at 泓水")
	var ridge: Dictionary = view.geometry._ground_style(Vector2(1000, 216), "path")
	var tea_path: Dictionary = view.geometry._ground_style(Vector2(3256, 2392), "path")
	_check(ridge.get("packed", false) and tea_path.get("packed", false) and ridge.has("verge") and tea_path.has("verge")
		and ridge["colors"] != tea_path["colors"], "separate banks of turf and earth on the ridge and between tea hedges")
	_check(view.geometry.find_child("LocustCrown", true, false) != null, "the 古槐 spreads over the crossroad")
	_check(view.geometry.wet.pools != null and view.geometry.drifts != null, "rain and loose petals settle on the street")
	var shade := view._shade.material_override as ShaderMaterial
	_check(shade.get_shader_parameter("clearing_count") == 4, "sun breaks through over the market, crossroad and tea field")
	_check_stalls(view)
	var racks: int = 0
	var canopy: bool = false
	for prop: Dictionary in view.layout["props"]:
		if prop["kind"] in ["gateway", "flagpole"]:
			_check(prop.get("occludes", false), "the player stays visible through the %s" % prop["kind"])
		if prop["kind"] == "drying_rack" and prop.get("trays", false):
			racks += 1
		if prop["kind"] == "ferry":
			canopy = prop.get("bent_bamboo", false)
	_check(racks >= 4 and canopy, "tea drying on stacked trays and a covered ferry at 泓水")
	for node: Node2D in map.get_node("Furnishings").get_children():
		var look: Dictionary = VoxelMapGeometry.furnishing(node)
		if look["kind"] in ["pole_banner", "stall"]:
			_check(look.get("occludes", false), "a banner or awning at %s reveals the player" % node.position)
	_check_facades(view.layout)
	_check_facade_view(view)
	# 美术规划 §1: 灰青 roofs, none near black; 古槐, willows and bamboo, the blossom is 雪亭镇's.
	var dark: Array[String] = []
	for building: Dictionary in view.layout.get("buildings", []):
		if Color(String(building.get("roof", "50626a"))).get_luminance() < 0.28:
			dark.append(String(building["roof"]))
	_check(dark.is_empty(), "绮云镇's roofs are 灰青, none near black: %s" % [dark])
	var flora: Dictionary = view.layout.get("flora", {})
	var blossom: bool = float(flora.get("blossom_trees", 0.35)) > 0.0 or "blossom" in flora.get("tree_types", [])
	for area: Dictionary in flora.get("areas", []):
		blossom = blossom or float(area.get("blossom_trees", flora.get("blossom_trees", 0.35))) > 0.0 or "blossom" in area.get("tree_types", [])
	_check(not blossom and "locust" in flora.get("tree_types", []) and "willow" in flora.get("tree_types", []) and "bamboo" in flora.get("tree_types", []),
		"no blossom trees in 绮云镇: its 古槐, willows and bamboo instead")
	var tea_house: Dictionary = {}
	for building: Dictionary in view.layout.get("buildings", []):
		if "cloud.nwroad1.east" in building.get("portals", []):
			tea_house = building
	_check(String((tea_house.get("signboard", {}) as Dictionary).get("letters", "")).ends_with(":glow"), "香茗坊's gilt board shines (金字招牌十分晃眼)")
	var water: VoxelWater = view.geometry.water
	_check(water.levels.size() > 2000, "泓水 runs wide past the landing: %d cells" % water.levels.size())
	var swell: bool = false
	for look: Dictionary in water.looks.values():
		swell = swell or float(look.get("swell", 0.0)) > 0.0
	_check(swell, "泓水 is never still (无风亦起浪)")
	var ambience: VoxelAmbience = view.geometry.ambience
	_check(ambience._floating.size() >= 3, "the ferry and the skiffs ride the swell")
	_check(ambience._puffs.size() > 10, "smoke rises from the kitchens and from the far hills")
	_check(ambience._flags.size() >= 3, "flags and banners stir")
	_check(ambience._birds.size() >= 6, "birds over the ridge, the river and the market")
	_check(view.lighting.flickering.size() > 5, "lamp flames waver at night")
	_check(view.geometry.cliffs != null and view.geometry.cliffs.heights.size() > 300, "卧龙岗's ridge rises in rock either side of the road")
	var arrow: Node3D = view.arrows.get(&"cloud.dragonhill.nroad.north")
	_check(arrow != null and arrow.get_meta("direction") == Vector2.UP, "the arrow at the ridge's north end points back to 雪亭镇")
	var button := session.shared_ui().find_child("ViewSide", true, false) as VoxelViewSideButton
	for left: bool in [true, false]:
		_click(tree, button)
		await tree.create_timer(WorldVoxelView.VIEW_ROTATION_SECONDS + 0.05).timeout
		_check(map.place_player(&"cloud.cross", Vector2(1760, 2400)), "onto the crossroad's open flags")
		await _frames(tree, 2)
		var start: Vector2 = map.player_body.global_position
		Input.action_press("move_right")
		await _frames(tree, 8)
		MapPlaces.release()
		var moved: Vector2 = map.view_ground.basis_xform(map.player_body.global_position - start)
		_check(view.left_view == left and moved.x > 4 and absf(moved.y) < 2, "D walks screen-right at the crossroad from the %s side" % ("left" if left else "right"))
	_check(map.place_player(&"cloud.dragonhill.nroad", Vector2(1040, 160)), "back up on the 黄土路")
	await _frames(tree, 2)


func _check_stalls(view: WorldVoxelView) -> void:
	const Market = preload("res://presentation/voxel/props/voxel_market.gd")
	var pouring := false
	var fanning := false
	for child: Node in view.geometry.find_children("StallKeeper", "Node3D", true, false):
		var keeper := child as Market.Keeper
		keeper._work(0.0)
		var initial := keeper.utensil.transform
		keeper._work(1.5)
		if keeper.stream != null:
			var end := keeper.stream.position - keeper.stream.basis.z * 0.5
			pouring = keeper.stream.visible and end.is_equal_approx(keeper.cup)
			keeper._work(4.0)
			pouring = pouring and not keeper.stream.visible
		else:
			keeper._work(2.8)
			fanning = not keeper.utensil.transform.is_equal_approx(initial)
	_check(pouring and fanning, "tea runs into the tasting cup and stops, while the cake seller fans the tray")


## 绮云镇立面细化 (voxel_facade.gd): every shop known at a glance by a mark of its own, from its
## room's text where the text names one, and every building old and lived in. Both views look from
## the south, so the shops whose doors look north (布庄, 书局, 斋院, 赌场) have a 幌杆 (a layout
## look, voxel_fixtures.gd) at their street corners, its banner over the roof.
func _check_facades(layout: Dictionary) -> void:
	var butcher: Dictionary = _building(layout, "cloud.nwroad1.west")
	_check(_hung(butcher, "ox_head") and String(butcher.get("signboard", {}).get("board", "")) == "d8d0bc", "nwroad1.c: 西首铺子外挂着个牛头; butchery.c: 牛骨雕成的招牌")
	var tea_house: Dictionary = _building(layout, "cloud.nwroad1.east")
	_check(tea_house.get("signboard", {}).get("mount", "") == "porch" and tea_house.has("door_glow"), "tearoom.c: 高高悬起的金匾 — hung before the porch, the tea house lit within")
	var herbs: Dictionary = _building(layout, "cloud.nroad1.north")
	_check(herbs.get("blade_sign", {}).get("text", "") == "药" and herbs.get("windows", {}).get("sill", "") == "herbs", "药店: the 药 sign and herbs drying on its sills")
	var arms: Dictionary = _building(layout, "cloud.nroad1.east")
	_check(arms.get("hanging_flag", {}).get("text", "") == "兵" and _hung(arms, "weapon_pegs"), "兵器屋: the 兵 pennant and blades pegged on its wall")
	var brothel: Dictionary = _building(layout, "cloud.eroad1.north")
	_check(brothel.has("door_glow") and brothel.has("couplets") and float(brothel.get("windows", {}).get("share", 0.0)) >= 0.8, "eroad1.c: 春楼 — lit within, its couplets red, every window open")
	var rich: Dictionary = _building(layout, "cloud.eroad3.north")
	_check(int(rich.get("steps", {}).get("count", 0)) == 3 and rich.has("door_stones") and rich.has("ridge_beasts"), "张百万家: three steps, drum stones and ridge beasts at its gate")
	var marry: Dictionary = _building(layout, "cloud.wroad0.north")
	_check(_hung(marry, "double_happiness") and marry.get("couplets", {}).get("lintel", false), "红娘庄: 囍 on its walls, couplets with a 横批")
	var coffins: Dictionary = _building(layout, "cloud.nwroad2.west")
	_check(coffins.get("blade_sign", {}).get("text", "") == "棺材" and String(coffins.get("blade_sign", {}).get("board", "")) == "e8e4d6", "棺材铺: a white sign")
	var grocer: Dictionary = _building(layout, "cloud.nroad2.west")
	var back: int = 0
	for item: Dictionary in grocer.get("wall_hangings", []):
		back += 1 if String(item.get("wall", "")) == "south" else 0
	_check(back >= 4, "wroad2.c: 北面是杂货铺, 不过门不朝这个方向开 — its back wall hung with the household's things")
	_check(_hung(_building(layout, "cloud.nwroad2.south"), "dyed_cloth"), "布庄: dyed cloth drying on its wall onto the market")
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
	for building: Dictionary in layout["buildings"]:
		if not building.get("portals", []).is_empty() or not building.has("wall_hangings"):
			continue
		var kinds: Array = []
		for item: Dictionary in building["wall_hangings"]:
			kinds.append("%s:%s" % [item["kind"], item.get("goods", "")])
		var form: String = "%s %s %s" % [building.get("construction", ""), building.get("roof_form", ""), ",".join(kinds)]
		if seen.has(form):
			alike.append(form)
		seen[form] = true
	_check(seen.size() >= 3 and alike.is_empty(), "the houses and sheds are dressed each its own way: %s" % [alike])


## In the built view: the 幌杆 banners stand over the ridges and the boards hung before the porches
## sit under the porch eaves where the camera sees them.
func _check_facade_view(view: WorldVoxelView) -> void:
	var labels: Dictionary = {}
	for node: Node in view.geometry.find_children("*", "Label3D", true, false):
		labels[(node as Label3D).text] = (labels.get((node as Label3D).text, []) as Array) + [node]
	var low: Array[String] = []
	for text: String in ["布庄", "书", "斋", "赌"]:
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
	_check(hung >= 12 and hidden.is_empty(), "each porch-hung board hangs under the porch's eave: %d hung, hidden %s" % [hung, hidden])
	var warm: bool = false
	for node: Node in view.geometry.find_children("*", "OmniLight3D", true, false):
		var light := node as OmniLight3D
		if light.light_color.is_equal_approx(Color("ffa070")):
			warm = warm or float(light.get_meta("night_energy", 0.0)) > float(light.get_meta("day_energy", 0.0))
	_check(warm, "怡红院's doorway glows, more by night than by day")


func _building(layout: Dictionary, portal: String) -> Dictionary:
	for building: Dictionary in layout["buildings"]:
		if portal in building.get("portals", []):
			return building
	return {}


func _hung(building: Dictionary, kind: String) -> bool:
	for item: Dictionary in building.get("wall_hangings", []):
		if String(item.get("kind", "")) == kind:
			return true
	return false


## Over 卧龙岗 into town, through the markets to the crossroad; up into 香茗坊's upper floor and
## down; into 振远镖局 and the gaming house; on to the ferry landing and 张家花园.
func _walk_the_town(tree: SceneTree, session: WorldSessionController) -> void:
	var map := session.active_map() as WorldMapController
	var road: Array[StringName] = [&"cloud.dragonhill.nhillfoot", &"cloud.dragonhill.hummock", &"cloud.dragonhill.shillfoot", &"cloud.entrance",
		&"cloud.nwroad1", &"cloud.nwroad2", &"cloud.nwroad3", &"cloud.nroad1", &"cloud.nroad2", &"cloud.cross"]
	for zone: StringName in road:
		_check(await MapPlaces.drive_to_zone(tree, map, zone), "walk into " + String(zone))
	# The main street both ways past the shops (their 幌杆 and door stones leave it clear).
	_check(await MapPlaces.drive_through(tree, map, [&"cloud.wroad2", &"cloud.wroad1", &"cloud.wroad0"]), "west along the main street")
	_check(await MapPlaces.drive_through(tree, map, [&"cloud.wroad1", &"cloud.wroad2", &"cloud.cross", &"cloud.eroad1", &"cloud.eroad2", &"cloud.eroad3"]), "and east to the town's end")
	_check(await MapPlaces.drive_to_zone(tree, map, &"cloud.cross"), "back to the crossroad")
	for zone: StringName in [&"cloud.tearoom", &"cloud.tearoom2", &"cloud.biaoju", &"cloud.duchang", &"cloud.dukou", &"cloud.park"]:
		var there: WorldMapController = await MapPlaces.go_to(tree, session, zone)
		_check(there != null and there.projected_view, "on foot to %s, in its voxel view" % zone)
		if there == null:
			return
		if not _seen.has(there.map_id()):
			await _check_map(tree, session, there, String(zone))
		if zone == &"cloud.tearoom":
			var view: WorldVoxelView = _view_of(there)
			_check(view.shutters.has(&"cloud.tearoom.door") and view.arrows.has(&"cloud.tearoom.door"), "the 木雕门 to the tea store has its leaf and arrow")
			_check("tea_baskets" in _kinds(view) and "tea_stove" in _kinds(view), "tea in great baskets behind the door, water on the boil in front")
		if zone == &"cloud.duchang":
			_check("gaming_table" in _kinds(_view_of(there)), "the gaming house's tables")


func _check_room(tree: SceneTree, session: WorldSessionController, zone: StringName) -> void:
	var map_id: StringName = MapPlaces.map_of(zone)
	var spawn: StringName = GameContent.catalog().map(map_id).entry_spawn_id
	var map := MapPlaces.enter(session, zone, spawn)
	if map == null:
		# A room whose map is entered in another of its rooms (the coffin shop behind the yard).
		for other: ZoneDefinition in GameContent.catalog().zones_for_map(map_id):
			map = MapPlaces.enter(session, other.zone_id, spawn)
			if map != null:
				break
	await _frames(tree, 4)
	_check(map != null and map.projected_view, "%s is in the voxel view" % zone)
	if map == null:
		return
	if not _seen.has(map.map_id()):
		await _check_map(tree, session, map, String(zone))
	if map.map_id() == &"cloud.butchery_house":
		var flies: int = 0
		for actor: Node3D in _view_of(map).actors.values():
			flies += 1 if actor.get_child(0) is Flyer else 0
		_check(flies == 6, "the butcher's six flies buzz about as flies: %d" % flies)
		_check("meat_rack" in _kinds(_view_of(map)), "肉架上挂满了血淋淋的生肉")
	if map.map_id() == &"cloud.yard_house":
		var kinds: Array[String] = _kinds(_view_of(map))
		_check("pavilion" in kinds and "swing_frame" in kinds and "thorns" in kinds and "coffin" in kinds and "square_table" in kinds,
			"the overgrown yard's falling pavilion and swing, the coffins, the black-and-gold table")


## What every map must show: its view, every prop kind drawn, a light for the night, an arrow at
## every way out, tall decor standing clear of the walkable ground, every room and NPC still
## reachable, and the save and RNG untouched by the view.
func _check_map(tree: SceneTree, session: WorldSessionController, map: WorldMapController, place: String) -> void:
	_seen[map.map_id()] = true
	var view: WorldVoxelView = _view_of(map)
	_check(map.projected_view and view.camera.current, "%s uses its voxel view" % place)
	if map.map_id() == &"cloud.tearoom_house":
		var side_lights: int = 0
		var north_light: bool = false
		for prop: Dictionary in view.layout["props"]:
			if prop["kind"] != "light_shaft":
				continue
			if absf(float(prop.get("rotation", 0))) > 45.0:
				_check(int(prop.get("rays", 4)) == 0 and not prop.get("floor_patch", true),
					"no streaks across the tea tables when the side walls are cut away")
				side_lights += 1 if float(prop.get("day", 0)) > 0.0 else 0
			else:
				north_light = int(prop.get("rays", 4)) > 0
		_check(side_lights == 3 and north_light, "香茗坊 keeps light from both sides and shafts at the north window")
	_check(view.geometry.unknown_kinds.is_empty(), "every prop kind in %s is drawn: %s" % [place, view.geometry.unknown_kinds])
	_check(view.geometry.find_children("*", "OmniLight3D", true, false).size() > 0, "%s has a light for the night" % place)
	var passages: int = 0
	for node: Node in map.find_children("*", "Area2D", true, false):
		if node is WorldPassageArea2D:
			passages += 1
	_check(view.arrows.size() == view.entrances.size() + map.doors_by_id.size() and view.entrances.size() == passages, "every way out of %s has its bobbing arrow" % place)
	await _check_access_and_saves(tree, session, map, view)


## On the 2D map the voxel view never changes: every room has a way to it from where the
## player stands (through its doors, opened TEST-ONLY for the planning and shut again), every
## NPC a spot within interaction reach on that way, and day, night, the view side and the
## animations leave the save (and gameplay RNG) as they were.
func _check_access_and_saves(tree: SceneTree, session: WorldSessionController, map: WorldMapController, view: WorldVoxelView) -> void:
	var shut: Array[WorldDoor] = []
	for door: WorldDoor in map.doors_by_id.values():
		if not door.is_open():
			door.set_open(true)
			shut.append(door)
	await _frames(tree, 2)
	var start: Vector2 = map.player_body.global_position
	var cut_off: Array[String] = []
	for zone: ZoneDefinition in GameContent.catalog().zones_for_map(map.map_id()):
		var at: Vector2 = MapPlaces.zone_spot(map, zone.zone_id)
		if not at.is_finite() or MapRoute.path(map, start, at).is_empty():
			cut_off.append(String(zone.zone_id))
	_check(cut_off.is_empty(), "every room of %s can be walked to: cut off %s" % [map.map_id(), cut_off])
	var blocked_ways: Array[String] = []
	for node: Node in map.find_children("*", "Area2D", true, false):
		var passage := node as WorldPassageArea2D
		if passage != null and MapRoute.path(map, start, MapPlaces.passage_spot(map, passage.portal_id)).is_empty():
			blocked_ways.append(String(passage.portal_id))
	_check(blocked_ways.is_empty(), "every way out of %s can be walked to past the furniture: %s" % [map.map_id(), blocked_ways])
	var out_of_reach: Array[String] = []
	for npc: NpcRuntimeState in map.npc_runtimes():
		var body: WorldCharacterBody2D = map.runtime_body_for_character(npc.character_id)
		# Flies buzz about the room: they come to the player, not the reverse.
		if body == null or not npc.exists_in_map or npc.definition().definition_id == &"cloud.npc.fly":
			continue
		var reach: float = WorldMapSelection.NEARBY_REACH
		var at: Vector2 = MapPlaces.spot(map, npc.world_location().zone_id, body.global_position, reach)
		if not at.is_finite() or at.distance_to(body.global_position) > reach or MapRoute.path(map, start, at).is_empty():
			out_of_reach.append(String(npc.spawn_point_id))
	_check(out_of_reach.is_empty(), "every NPC of %s can be walked up to within reach: %s" % [map.map_id(), out_of_reach])
	for door: WorldDoor in shut:
		door.set_open(false)
	await _frames(tree, 2)
	session.set_process(false)
	var saved: String = GameSaveJsonCodec.encode(Work.capture(session)).text
	if map.map_id() in [&"cloud.tearoom_house", &"cloud.tearoom_upstairs", &"cloud.tailory_house", &"cloud.duchang_upstairs"]:
		_check_shop_life(map.map_id(), view.geometry)
	for left: bool in [true, false]:
		view.set_view_side(left, true)
		for night: bool in [true, false]:
			view.set_night(night, true)
			view._process(0.1)
	_check(GameSaveJsonCodec.encode(Work.capture(session)).text == saved, "%s: light, view side, water, boats and smoke leave the save and RNG unchanged" % map.map_id())
	session.set_process(true)


## Sample a full cycle, including tables beyond the doorway camera, inside the save/RNG check.
func _check_shop_life(map_id: StringName, geometry: VoxelMapGeometry) -> void:
	const Tea = preload("res://presentation/voxel/props/voxel_tea_house.gd")
	const Weaver = preload("res://presentation/voxel/props/voxel_weaver.gd")
	const Salon = preload("res://presentation/voxel/props/voxel_salon.gd")
	var air := geometry.ambience
	var camera := air.camera
	var clock := air.clock
	var night := air.night
	air.camera = null
	air.night = 0.0
	if map_id == &"cloud.duchang_upstairs":
		var parties := geometry.find_children("DiceParty", "Node3D", true, false)
		_check(parties.size() == 3, "three occupied tables upstairs at the gaming house")
		for party: Salon in parties:
			var before := party.game.throws
			for i: int in 100:
				party._process(0.1)
			_check(party.game.throws > before, "a guest throws without a bet from the player")
	elif map_id == &"cloud.tailory_house":
		var worker := geometry.find_child("Winder", true, false) as Weaver.Winder
		_check(worker != null, "the silk winder at the cutting bench")
		if worker != null:
			var initial := worker.reel.rotation.x
			air.clock += 0.1
			worker._process(0.1)
			var turned := worker.reel.rotation.x
			_check(worker.visible and turned != initial, "the winder turns the reel")
			air.night = 1.0
			air.clock += 0.1
			worker._process(0.1)
			_check(not worker.visible and worker.reel.rotation.x == turned, "the reel stops when the winder leaves")
	else:
		var guests := geometry.find_children("TeaGuest*", "Node3D", true, false)
		var sorter := geometry.find_child("LeafSorter", true, false) as Tea.Grader
		var responding := false
		var tossed := false
		for i: int in 200:
			air.clock += 0.05
			for guest: Tea.Guest in guests:
				guest._process(0.05)
				responding = responding or (guest.visible and guest.listening > 0.5)
			if sorter != null:
				sorter._process(0.05)
				tossed = tossed or (sorter.visible and sorter.flakes[0].position.y > 0.15)
		_check(responding, "%s: a companion responds to a sip" % map_id)
		air.night = 1.0
		var remaining := 0
		for guest: Tea.Guest in guests:
			guest._process(0.0)
			remaining += 1 if guest.visible else 0
		_check(remaining > 0 and remaining < guests.size(), "%s: only some tea tables stay occupied at night" % map_id)
		if map_id == &"cloud.tearoom_house":
			if sorter != null:
				sorter._process(0.0)
			_check(tossed and not sorter.visible, "tea leaves rise off the tray by day, the tea store closes at night")
	air.camera = camera
	air.clock = clock
	air.night = night


func _view_of(map: WorldMapController) -> WorldVoxelView:
	return map.get_node("MapView") as WorldVoxelView


## Every prop kind on a map: its voxel config's and the layout's blocked furniture.
func _kinds(view: WorldVoxelView) -> Array[String]:
	var result: Array[String] = []
	for prop: Dictionary in view.layout.get("props", []):
		result.append(String(prop["kind"]))
	var furnishings: Node = view.map.get_node_or_null("Furnishings")
	if furnishings != null:
		for node: Node in furnishings.get_children():
			result.append(String((node.get_meta("look") as Dictionary)["kind"]))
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
