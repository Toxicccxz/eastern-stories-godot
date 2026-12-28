extends RefCounted

## 关北 A in the fixed-angle voxel view (four maps): the military road out of the valley's east
## gate — the gate's stone back with 严廷殷's flag, pale cliffs falling back to the steppe, the
## boundary stone, 槐阳城's earth wall across the north; the city — rammed-earth walls and gate
## tower, the caravan yard with its kneeling camels, the mud-brick shopfronts of the street, the
## 王府's faded red gate; the 马市 — the pen and its ponies, the tethered pair, the camel pen, the
## 酒肆's flag; the 酒肆 — the sunk hearth, the counter, the mud walls. Its own colours: grass
## where 天驼关 has none, earth where it has yellow stone. The 2D maps decide every way through.
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const Still := preload("res://tests/runtime/snow_south_road_test.gd")
const Existing := preload("res://tests/presentation/voxel_gameplay_test.gd")
const SCENES: Array[String] = ["guanbei_gorge", "guanbei_town", "guanbei_market", "guanbei_inn", "guanbei_palace_court", "guanbei_palace", "guanbei_camp", "guanbei_steppe", "guanbei_worksite", "guanbei_barrow"]
const MAPS: Array[StringName] = [&"guanbei.gorge", &"guanbei.town", &"guanbei.horse_market", &"guanbei.inn", &"guanbei.palace_court", &"guanbei.palace", &"guanbei.yurt_camp", &"guanbei.steppe", &"guanbei.worksite", &"guanbei.barrow"]
## Maps that are no rooms: no lived-in life expected.
const NO_ROOMS: Array[StringName] = [&"guanbei.gorge", &"guanbei.town", &"guanbei.horse_market", &"guanbei.yurt_camp", &"guanbei.steppe", &"guanbei.worksite", &"guanbei.barrow"]
## Where a test may put the player on each map (TEST-ONLY).
const ENTRIES: Dictionary[StringName, Array] = {
	&"guanbei.gorge": [&"guanbei.gate_road", &"guanbei.gate_road.pass_arrival"],
	&"guanbei.town": [&"guanbei.gate", &"guanbei.gate.gorge_arrival"],
	&"guanbei.horse_market": [&"guanbei.market", &"guanbei.market.street_arrival"],
	&"guanbei.inn": [&"guanbei.inn_hall", &"guanbei.inn_hall.market_entry"],
	&"guanbei.palace_court": [&"guanbei.palace_yard", &"guanbei.palace_yard.gate_arrival"],
	&"guanbei.palace": [&"guanbei.palace_hall", &"guanbei.palace_hall.yard_entry"],
	&"guanbei.yurt_camp": [&"guanbei.camp", &"guanbei.camp.market_arrival"],
	&"guanbei.steppe": [&"guanbei.steppe_road", &"guanbei.steppe_road.camp_arrival"],
	&"guanbei.worksite": [&"guanbei.fence_gate", &"guanbei.fence_gate.steppe_arrival"],
	&"guanbei.barrow": [&"guanbei.barrow_mouth", &"guanbei.barrow_mouth.worksite_arrival"]}
var assertions: int = 0
var failures: Array[String] = []
var _seen: Dictionary[StringName, bool] = {}


func run_all(tree: SceneTree) -> Dictionary:
	var furnishings := Existing.new()
	for scene: String in SCENES:
		furnishings._check_furnishings(load("res://scenes/world/guanbei/%s.tscn" % scene) as PackedScene, scene)
	assertions += furnishings.assertions
	failures.append_array(furnishings.failures)
	_check_own_colours()
	var session: WorldSessionController = Work.create_session(tree)
	session.configure_npc_ambience_random_source(Still.Still.new())
	await _frames(tree, 4)
	for map_id: StringName in MAPS:
		var entry: Array = ENTRIES[map_id]
		var map := MapPlaces.enter(session, entry[0], entry[1]) # TEST-ONLY: each map as it is drawn
		await _frames(tree, 4)
		_check(map != null and map.projected_view, "%s in its voxel view" % map_id)
		if map == null:
			continue
		await _check_map(tree, session, map, String(map_id))
		match map_id:
			&"guanbei.gorge": await _check_gorge(tree, map)
			&"guanbei.town": await _check_town(tree, session, map)
			&"guanbei.horse_market": await _check_market(tree, map)
			&"guanbei.inn": await _check_inn(tree, map)
			&"guanbei.palace_court": await _check_court(tree, map)
			&"guanbei.palace": await _check_palace(tree, map)
			&"guanbei.yurt_camp": await _check_camp(tree, map)
			&"guanbei.steppe": await _check_steppe(tree, map)
			&"guanbei.worksite": await _check_worksite(tree, session, map)
			&"guanbei.barrow": await _check_barrow(tree, map)
	var missing: Array[StringName] = []
	for map_id: StringName in MAPS:
		if not _seen.has(map_id):
			missing.append(map_id)
	_check(missing.is_empty(), "every map of 关北 A–C was seen in the voxel view: missing %s" % [missing])
	session.free()
	await _frames(tree, 2)
	return {"assertions": assertions, "failures": failures}


## 美术规划 §1 关北: 夯土黄褐、毡白、草原灰绿到秋金 — grass where 天驼关 has none, a higher paler sky, its
## own flora file with four colours of each kind; the dusk red, the night cold.
func _check_own_colours() -> void:
	var gorge: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/guanbei/voxel/gorge.json"))
	var pass_layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/canyon/voxel/pass.json"))
	var grass := Color(String(gorge["ground"]["grass"]["colors"][0]))
	var pass_grass := Color(String(pass_layout["ground"]["grass"]["colors"][0])) if (pass_layout["ground"] as Dictionary).has("grass") else Color.WHITE
	_check(grass.g > grass.r and grass.g > grass.b + 0.15 and grass.g - grass.r > pass_grass.g - pass_grass.r, "the steppe's turf is grey-green, greener than the pass's straw (the 石林's meadow): %s vs %s" % [grass.to_html(false), pass_grass.to_html(false)])
	var ours := Color(String(gorge["cliffs"]["strata"][0]))
	var theirs := Color(String(pass_layout["cliffs"]["strata"][0]))
	_check(ours.r + ours.g + ours.b > theirs.r + theirs.g + theirs.b + 0.2, "the cliffs beyond the gate are paler than the pass's yellow stone: %s vs %s" % [ours.to_html(false), theirs.to_html(false)])
	var flora: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/guanbei/voxel/flora.json"))
	var canyon_flora: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/canyon/voxel/flora.json"))
	var kinds: int = 0
	for key: String in ["crown_colors", "bark_colors", "grass_colors", "flower_colors"]:
		var value: Variant = flora.get(key)
		kinds += 1 if (value is Array and (value as Array).size() >= 4) or (value is Dictionary and (value as Dictionary).size() >= 4) else 0
	_check(kinds == 4 and flora["grass_colors"] != canyon_flora["grass_colors"] and "poplar" in flora["crown_colors"] and not ("mountain_pine" in flora["crown_colors"]), "the region's flora: four colours each, its own — gold poplars, no mountain pines")
	var light: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/guanbei/voxel/light.json"))
	var canyon_light: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/canyon/voxel/light.json"))
	var frames: int = 0
	for key: String in ["sky", "ambient", "sun"]:
		frames += (light["outdoor"][key] as Dictionary).size()
	var day := Color(String(light["outdoor"]["sky"]["day"]))
	var canyon_day := Color(String(canyon_light["outdoor"]["sky"]["day"]))
	_check(frames == 15 and Color(String(light["outdoor"]["sky"]["dusk"])).r > 0.8 and Color(String(light["outdoor"]["sky"]["night"])).b > Color(String(light["outdoor"]["sky"]["night"])).r and day.r + day.g + day.b > canyon_day.r + canyon_day.g + canyon_day.b, "the region's light: five frames, the sky higher and paler than the pass's, dusk red, night cold")
	_check((light["outdoor"] as Dictionary).has("overcast") and Color(String(light["outdoor"]["overcast"]["sky"])).r > Color(String(canyon_light["outdoor"]["overcast"]["sky"])).r, "its own overcast, a brighter dust-grey than the pass's")


## The road out: the gate's back with its flag, ruts, the boundary stone, the city wall north.
func _check_gorge(tree: SceneTree, map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	for kind: String in ["stele", "trail", "cart_wheel", "bones", "far_peak", "far_ground", "cairn", "standing_rock", "torch"]:
		_check(kind in kinds, "the road has its %s" % kind)
	var flagged: bool = false
	var earth: int = 0
	for building: Dictionary in view.layout.get("buildings", []):
		flagged = flagged or (building.get("hanging_flag", {}) as Dictionary).get("text", "") == "严"
		earth += 1 if building.get("construction", "") == "earth" else 0
	_check(flagged and earth == 1, "严廷殷's flag on the gate's back; the city's earth wall across the north")
	var cliffs: VoxelCliffs = view.geometry.cliffs
	_check(cliffs != null and cliffs.heights.size() > 400, "the pale cliffs stand either side of the road")
	var areas: Array = (view.layout.get("cliffs", {}) as Dictionary).get("areas", [])
	_check(areas.size() == 3 and float(areas[0]["high"]) > 4.0 and float(areas[2]["high"]) < 1.5, "the cliffs fall back toward the steppe: high in the gorge, low banks at the stone")
	_check(view.geometry.terrain_cells.get(Vector2i(520, 408), "") == "path" and view.geometry.terrain_cells.get(Vector2i(392, 296), "") == "grass", "the road runs on through grass at the boundary: %s %s" % [view.geometry.terrain_cells.get(Vector2i(520, 408), ""), view.geometry.terrain_cells.get(Vector2i(392, 296), "")])
	_check(view.geometry.ambience._puffs.size() >= 2 or view.geometry.ambience._motes.size() >= 20, "风沙道: sand on the wind")
	for row: Array in [[&"guanbei.boundary.north", Vector2.UP], [&"guanbei.gate_road.south", Vector2.DOWN]]:
		var arrow: Node3D = view.arrows.get(row[0])
		_check(arrow != null and arrow.get_meta("direction") == row[1], "the exit arrow of %s points out of its room" % row[0])
	_check(await MapPlaces.drive_through(tree, map, [&"guanbei.dust_road", &"guanbei.boundary"]), "walk from the gate up to the stone")
	_check(await MapPlaces.drive(tree, map, MapPlaces.spot(map, &"guanbei.boundary", Vector2(600, 320), 48.0)), "and up to the stone itself")
	_check(kinds.count("cairn") == 1 and "cart" in kinds, "one trail marker and the broken vehicle on their original footprints")
	_check(view.geometry.find_child("RaisedGrille", true, false) != null and view.geometry.find_child("GateGallery", true, false) != null, "the valley grille and painted city gallery frame separate exits")
	var high := 0.0
	var bank := 0.0
	for cell: Vector2i in cliffs.heights:
		if cell.y > 1320:
			high = maxf(high, cliffs.height(cell))
		elif cell.y < 384:
			bank = maxf(bank, cliffs.height(cell))
	_check(high > 3.5 and bank > 0.0 and bank < 1.5, "the built rock actually recedes at the steppe")
	_check_burrows(map, view)


func _check_burrows(map: WorldMapController, view: WorldVoxelView) -> void:
	const Burrows := preload("res://presentation/voxel/props/voxel_ground_squirrels.gd")
	var pair := view.geometry.find_child("GroundSquirrels", true, false) as Burrows
	_check(pair != null and pair.squirrels.size() == 2, "two foragers by the cairn")
	if pair == null or pair.squirrels.size() != 2:
		return
	var air := pair.air
	var observer := air.observer
	var camera := air.camera
	var clock := air.clock
	var night := air.night
	air.camera = null
	air.night = 0.0
	air.observer = Vector2.INF
	pair._process(0.0)
	air.clock += 12.0
	pair._process(0.0)
	var first := pair.squirrels[0]
	var second := pair.squirrels[1]
	var site := air.to_local(pair.to_global(first.feeding))
	air.observer = MapPlaces.spot(map, &"guanbei.dust_road", Vector2(site.x, site.z)*VoxelMapGeometry.UNIT, 48.0)
	_check(air.observer.is_finite() and first.visible and second.visible, "the verge is approachable")
	pair._process(0.0)
	air.clock += 0.22
	pair._process(0.0)
	_check(first.running and not second.running, "the nearer one bolts first")
	air.clock += 2.0
	pair._process(0.0)
	_check(first.hidden and second.hidden, "both have reached their burrows")
	air.observer = Vector2.INF
	pair._process(0.0)
	air.clock += 12.0
	pair._process(0.0)
	_check(first.position.is_equal_approx(first.feeding) and second.position.is_equal_approx(second.feeding), "quiet road, back to feeding")
	air.night = 1.0
	pair._process(0.0)
	air.clock += 2.0
	pair._process(0.0)
	_check(first.hidden and second.hidden, "underground at night even with a clear road")
	air.observer = observer
	air.night = night
	air.camera = camera
	air.clock = clock


## The city: earth walls and the gate tower, the yard, the shopfronts, the 王府's shut gate.
func _check_town(tree: SceneTree, session: WorldSessionController, map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	for kind: String in ["camel", "notice_post", "cart", "haystack", "stone_blocks", "banner", "animal_hide", "drying_rack", "anvil", "firewood", "far_peak"]:
		_check(kind in kinds, "the city has its %s" % kind)
	_check(kinds.count("camel") == 2 and kinds.count("banner") >= 4, "two camels kneeling in the yard, banners on the gate and the 王府")
	var earth: int = 0
	var roofs: Dictionary[String, String] = {}
	var palace_door: bool = false
	var signs: Array[String] = []
	for building: Dictionary in view.layout.get("buildings", []):
		earth += 1 if building.get("construction", "") == "earth" else 0
		palace_door = palace_door or "guanbei.palace_front.north" in building.get("portals", [])
		if building.has("signboard"):
			var sign_text := String(building["signboard"]["text"])
			signs.append(sign_text)
			if building.get("stepped_tiles", false):
				roofs[sign_text] = String(building.get("roof_tiles", ""))
	_check(earth >= 7 and palace_door and signs == ["铁", "皮货", "马具", "槐阳王府"], "earth walls, three shop signs and the palace gate: %s" % [signs])
	_check(roofs == {"铁":"iron_sheet", "皮货":"bark", "马具":"felt", "槐阳王府":"glazed_pan"}, "distinct stepped roofs for the three trades and the palace")
	_check_caravan(view, map)
	_check(view.geometry.cliffs == null, "no cliffs in the town")
	# The street 320 wide (two bodies abreast with room to spare) from the gate yard to the 王府.
	var narrow: Array[String] = []
	for row: Array in [["the gate yard", 464, 944, 1248], ["the street's south end", 560, 848, 1180], ["the street's middle", 560, 848, 832], ["the street's north end", 560, 848, 480], ["the 王府's forecourt", 496, 912, 300]]:
		var open: bool = true
		for x: int in range(int(row[1]) + 8, int(row[2]), 16):
			open = open and not TerrainProbe.blocks_at(map, Vector2(x, int(row[3])))
		if not open:
			narrow.append(String(row[0]))
	_check(narrow.is_empty(), "the ways are wide enough: narrow at %s" % [narrow])
	# 关北立面 (voxel_facade.gd keys): the smith known by his forge, the saddler by his hooks, the
	# 王府 by its faded red gate; the earth walls blasted pale at the foot.
	var smithy: Dictionary = _building(view.layout, [352, 880, 544, 1200])
	_check(smithy.get("soot", {}).get("door", false) and smithy.has("door_glow") and _hung(smithy, "tool_hooks", "east") == 2, "铁匠铺: the lintel sooted, the forge's light within, hooks either side of its east door")
	var furrier: Dictionary = _building(view.layout, [352, 480, 544, 800])
	var saddler: Dictionary = _building(view.layout, [864, 880, 1056, 1200])
	_check(furrier.get("windows", {}).get("style", "") == "shutters" and _hung(saddler, "tool_hooks", "west") == 2, "皮货铺's shutters; 马具铺's hooks either side of its west door")
	var palace: Dictionary = _building(view.layout, [448, 0, 960, 192])
	var look: Dictionary = view.layout.get("door_looks", {}).get("guanbei.palace.gate", {})
	var yard: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/guanbei/voxel/palace_court.json"))
	_check(look.get("kind", "") == "old_gate" and look.get("open", false) and int(look.get("size", [160])[0]) < 128 and String(look.get("studs", "")) != "" and Color(String(look.get("leaf", "000000"))).v > 0.6
		and not palace.has("gate") and int(palace.get("steps", {}).get("count", 0)) == 2 and palace.get("eave_tiles", false),
		"palace_front: 朱漆的大门褪得发白，门钉倒是黑亮的 — the 王府大门 a door look (pale red leaves, dark studs, swung open once let in, narrowed to the doorway), the gate house's own leaves gone, two steps, 瓦当")
	_check(yard.get("door_looks", {}).get("guanbei.palace.gate", {}) == look, "the same 王府大门 on the 王府's own map")
	_check(view.shutters.has(&"guanbei.palace.gate") and view.opened.has(&"guanbei.palace.gate") and view.opened[&"guanbei.palace.gate"].visible != view.shutters[&"guanbei.palace.gate"].visible,
		"the 王府大门 has its shut look and its open one, one of them shown")
	var pale: int = 0
	var marked: int = 0
	for building: Dictionary in view.layout["buildings"]:
		var damp: Dictionary = building.get("damp", {}) if building.get("damp") is Dictionary else {}
		pale += 1 if building.get("construction", "") == "earth" and Color(String(damp.get("color", "000000"))).v > 0.7 else 0
		var marks: int = 0
		for key: String in ["damp", "stains", "patches", "cracks", "foot_weeds", "roof_weeds", "soot"]:
			marks += 1 if building.has(key) else 0
		marked += 1 if marks >= 2 else 0
	_check(pale >= 7 and marked == 9, "the earth walls sand-blasted pale at the foot (%d), every building old two ways or more (%d)" % [pale, marked])
	var forge: bool = false
	for node: Node in view.geometry.find_children("*", "OmniLight3D", true, false):
		var light := node as OmniLight3D
		forge = forge or (light.light_color.is_equal_approx(Color("ff6a2a")) and float(light.get_meta("night_energy", 0.0)) > float(light.get_meta("day_energy", 0.0)))
	_check(forge, "the forge glows within, more by night than by day")
	_check(await MapPlaces.drive_through(tree, map, [&"guanbei.street", &"guanbei.palace_front"]), "walk from the gate up the street to the 王府's front")
	_check(await MapPlaces.drive(tree, map, MapPlaces.service_spot(map, &"guanbei.gate.notice")), "and back down to the notice")
	var button := session.shared_ui().find_child("ViewSide", true, false) as VoxelViewSideButton
	_check(map.place_player(&"guanbei.street", MapPlaces.zone_spot(map, &"guanbei.street")), "TEST-ONLY: on the street")
	await _frames(tree, 2)
	for left: bool in [true, false]:
		_click(tree, button)
		await tree.create_timer(WorldVoxelView.VIEW_ROTATION_SECONDS + 0.05).timeout
		var start: Vector2 = map.player_body.global_position
		Input.action_press("move_right")
		await _frames(tree, 8)
		MapPlaces.release()
		var moved: Vector2 = map.view_ground.basis_xform(map.player_body.global_position - start)
		_check(view.left_view == left and moved.x > 4 and absf(moved.y) < 2, "D walks screen-right on the street from the %s side" % ("left" if left else "right"))
		_check(map.place_player(&"guanbei.street", start), "back on the street")
		await _frames(tree, 2)


func _check_caravan(view: WorldVoxelView, map: WorldMapController) -> void:
	var loose: Node3D
	for row: Dictionary in view.geometry.staged_props:
		if row.look.kind == "sheepskin":
			loose = row.node
	_check(loose != null and not loose.visible, "no fallen fleece before the caravan unloads")
	if loose != null:
		var state := map.session.player_runtime().state
		state.roads["guanbei.town/hides"] = 1 # TEST-ONLY: the gate draw
		view.restage()
		_check(loose.visible, "the white fleece is visible by the rope")
		state.marks["踩住了驼队的羊皮"] = 1
		view.restage()
		_check(not loose.visible, "the driver takes the fleece back")
		state.marks.erase("踩住了驼队的羊皮")
		state.roads.erase("guanbei.town/hides")
	var drums := 0
	var saddles := 0
	for look: Dictionary in _looks(map):
		drums += 1 if look.kind == "stone_blocks" and look.get("drum", false) else 0
		saddles += (look.get("saddles", []) as Array).size()
	_check(drums == 2 and saddles == 3, "stone drums guard the door, three saddles line the street")
	_check(view.geometry.find_children("Fleece*", "Node3D", true, false).size() == 2, "a pair of pelts on the rack")
	var packer := view.geometry.find_child("CartPacker", true, false) as Node3D
	_check(packer != null, "a trader working in the cart")
	if packer != null:
		var air := view.geometry.ambience
		var saved := air.night
		air.night = 1.0
		packer.call("_process", 0.0)
		_check(not packer.visible, "the trader has finished for the night")
		air.night = saved
		packer.call("_process", 0.0)
	var irons := view.geometry.trade_props.irons
	_check(irons.size() == 1, "the smith's anvil carries the hot shoe")
	if irons.is_empty():
		return
	const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
	var worker := Person.new()
	worker.configure({"prop":"hammer"})
	worker.activity("hammer", "stand")
	worker.irons = irons
	view.geometry.add_child(worker)
	var shoe := irons[0]
	worker.global_position = shoe.global_position + Vector3(0.32,-1.04,-1.6)
	shoe._process(1.0)
	worker._forge(0.5)
	worker._forge(0.68)
	_check(shoe.is_processing(), "a downstroke on the shoe scatters scale")
	shoe._process(1.0)
	worker._forge(0.5)
	worker.working = false
	worker._process(0.03)
	worker.working = true
	worker._forge(0.68)
	_check(not shoe.is_processing(), "turning to greet the player cancels a pending blow")
	worker.position.z -= 3.0
	worker._forge(0.5)
	worker._forge(0.68)
	_check(not shoe.is_processing(), "a hammer out of reach cannot strike")
	worker.take_guard("hammer")
	worker._process(0.1)
	var edge := worker.strike_edge()
	_check(edge.size() == 3 and edge[0] == worker._sledge and (edge[2] as Vector3).y < -1.0, "combat trails follow the actual sledge head")
	worker.free()


## The 马市: the pen's rails and ponies, the tethered pair, the camel pen, the 酒肆's wine flag.
func _check_market(tree: SceneTree, map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	for kind: String in ["horse", "camel", "fence", "steelyard", "haystack", "cart", "sacks", "straw_patch", "bedroll"]:
		_check(kind in kinds, "the market has its %s" % kind)
	_check(kinds.count("horse") == 5 and kinds.count("camel") == 2 and kinds.count("fence") == 5, "five ponies (three in the pen, two tethered), two camels, five rails")
	_check_livestock(view)
	var ground := view.geometry.ground
	_check(not ground._hoof_depth.is_empty() and ground._trodden.size()>ground._hoof_depth.size(), "indented hoof pairs are local to wider worn trails")
	_check(view.geometry.find_children("YurtFelt", "MeshInstance3D", true, false).size()==3, "three felt roofs beyond the 东门")
	var flagged: bool = false
	for building: Dictionary in view.layout.get("buildings", []):
		flagged = flagged or (building.get("hanging_flag", {}) as Dictionary).get("text", "") == "酒"
	_check(flagged, "the 酒肆's wine flag over its door (native:guanbei/market: 挑着一面酒旗)")
	var inn: Dictionary = _building(view.layout, [480, 128, 800, 320])
	_check(inn.get("stepped_tiles", false) and inn.get("ballast", false) and inn.get("roof_tiles")=="thatch", "pressed straw and timber on the 酒肆")
	_check(inn.has("door_glow") and inn.get("soot", {}).get("door", false) and _hung(inn, "straw_cape", "south") == 1 and _hung(inn, "hat", "south") == 1 and float(inn.get("patches", 0.0)) > 0.0,
		"关北立面: the hearth's light within the 酒肆, its lintel sooted, a straw cape and a hat by the door, the mud wall mended")
	_check(await MapPlaces.drive(tree, map, MapPlaces.spot(map, &"guanbei.market", Vector2(980, 790), 56.0)), "walk round the pen's south side to 卢卡's corner")
	_check(await MapPlaces.drive(tree, map, MapPlaces.spot(map, &"guanbei.market", Vector2(640, 440), 48.0)), "and up to the 酒肆's door")


func _check_livestock(view: WorldVoxelView) -> void:
	const Livestock = preload("res://presentation/voxel/props/voxel_livestock.gd")
	var horses := view.geometry.find_children("SteppePony", "Node3D", true, false)
	var camels := view.geometry.find_children("PackCamel", "Node3D", true, false)
	_check(horses.size()==5 and camels.size()==2, "the animals are built on the existing furnishings")
	var tied := 0
	var posts := view.geometry.town.hitching_posts
	for node: Node in horses:
		var horse := node as Livestock
		# Compare the same instant with the visitor on either flank.
		var left := horse._place * Vector3.LEFT
		var right := horse._place * Vector3.RIGHT
		horse.pose(2.0, Vector2(left.x,left.z)*VoxelMapGeometry.UNIT)
		var turn := horse.neck.rotation.y
		horse.pose(2.0, Vector2(right.x,right.z)*VoxelMapGeometry.UNIT)
		_check(turn<0 and horse.neck.rotation.y>0, "the pony turns towards the visitor")
		if not horse._rope.is_empty():
			tied += 1
			var strand: Transform3D = horse._rope.back().transform
			var end := horse._place * (strand.origin - strand.basis.z*0.5)
			_check(posts.size()==1 and end.distance_to(posts[0])<0.01, "the moving halter ends at the actual post")
	_check(tied==2, "only the two sold ponies wear leads")
	for node: Node in camels:
		var camel := node as Livestock
		var bite := 0.0
		for beat: int in 24:
			camel.pose(beat*0.25, Vector2.INF)
			bite = maxf(bite,camel.jaw.rotation.x)
		_check(bite>0.1, "a resting camel chews its cud")


## The 酒肆: the sunk hearth and its pot, the counter, benches, skins on the mud walls, lived in.
func _check_inn(tree: SceneTree, map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	for kind: String in ["cauldron", "counter", "chopping_block", "table", "bench_seat", "crocks", "meat_rack", "animal_hide", "meat_hooks", "window", "glow"]:
		_check(kind in kinds, "the 酒肆 has its %s" % kind)
	var fire := view.geometry.find_child("Cookfire",true,false) as MultiMeshInstance3D
	_check(fire!=null and fire.multimesh!=null and fire.multimesh.instance_count>0, "the suspended cauldron has a live hearth")
	var earth: int = 0
	for look: Dictionary in view.geometry.wall_looks:
		earth += 1 if look.get("style", "") == "earth" else 0
	_check(earth >= 2, "both rooms walled in rammed earth: %d" % earth)
	var life: VoxelLife = view.geometry.life
	_check(life.worn_cells.get(&"guanbei.inn_hall", 0) > 0 and life.hung.get(&"guanbei.inn_hall", 0) >= 1, "the hall lived in: the floor worn, things hung on its walls")
	var pieces: int = 0
	for look: Dictionary in _looks(map):
		pieces += 1 if look["kind"] in ["wine_jars", "sacks", "crocks", "clutter", "baskets", "chest_stack"] else 0
	_check(pieces >= 4, "the painter's lived-in pieces in the hall and the back room: %d" % pieces)
	_check(await MapPlaces.drive_through(tree, map, [&"guanbei.inn_back", &"guanbei.inn_hall"]), "walk into the back room and out")
	var keeper: WorldCharacterBody2D = map.runtime_body_for_spawn_point(&"guanbei.inn_hall.hu_sanniang.1")
	_check(keeper != null, "胡三娘 is behind her counter")
	if keeper != null:
		var near: Vector2 = MapPlaces.spot(map, &"guanbei.inn_hall", keeper.global_position + Vector2(-60, 0), 64.0)
		_check(await MapPlaces.drive(tree, map, near) and map.player_body.global_position.distance_to(keeper.global_position) < 96.0, "up to her past the hearth")


## The 王府's court: the screen wall, the swept yard, the posts with their hacked shoulders.
func _check_court(tree: SceneTree, map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var finish := view.geometry.finish
	_check(finish != null and finish.style == VoxelMapFinish.STYLES.find("clear")
		and finish.local_style == VoxelMapFinish.STYLES.find("rough") and view._tone != null
		and view.layout["finish"]["local"]["zones"] == ["guanbei.drill"] and finish.local_wear > finish.wear,
		"the practice ground takes the wear, the swept court keeps its own stone")
	var kinds: Array[String] = _kinds(view)
	for kind: String in ["screen_wall", "training_post", "weapon_rack", "stakes", "water_vat", "post", "fence", "stone_blocks"]:
		_check(kind in kinds, "the court has its %s" % kind)
	_check(kinds.count("training_post") == 3 and kinds.count("post") >= 2, "three posts to hack, two flag poles")
	var earth: int = 0
	for look: Dictionary in view.geometry.wall_looks:
		earth += 1 if look.get("style", "") == "earth" else 0
	_check(earth >= 1, "rammed-earth walls round the yards")
	_check(await MapPlaces.drive_through(tree, map, [&"guanbei.drill", &"guanbei.palace_yard"]), "walk from the gate round the screen wall to the drill yard and back")
	_check(await MapPlaces.drive(tree, map, MapPlaces.passage_spot(map, &"guanbei.palace_yard.north") + Vector2(0, 60)), "and up to the hall's steps")


## The 王府's hall: the chair and its skin, the rack, the benches; the side hall's desk and map.
func _check_palace(tree: SceneTree, map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	for kind: String in ["grand_chair", "weapon_rack", "bench_seat", "table", "brazier", "writing_desk", "chest_stack"]:
		_check(kind in kinds, "the 王府 has its %s" % kind)
	_check(kinds.count("bench_seat") == 3 and kinds.count("brazier") == 2, "three benches for the waiting, a brazier in each room")
	var life: VoxelLife = view.geometry.life
	_check(life.worn_cells.get(&"guanbei.palace_hall", 0) > 0, "the hall's brick worn from the door to the dais")
	_check(await MapPlaces.drive_through(tree, map, [&"guanbei.side_hall", &"guanbei.palace_hall"]), "walk into the side hall and back")
	var prince: WorldCharacterBody2D = map.runtime_body_for_spawn_point(&"guanbei.palace_hall.cheng_shuo.1")
	_check(prince != null, "程朔 sits on his chair")
	if prince != null:
		var near: Vector2 = MapPlaces.spot(map, &"guanbei.palace_hall", prince.global_position + Vector2(0, 60), 64.0)
		_check(await MapPlaces.drive(tree, map, near) and map.player_body.global_position.distance_to(prince.global_position) < 96.0, "up to him before the dais")


## The camp (关北 C; 美术规划 §1 关北: 毡白与烟灰): five yurts each its own felt and flap, the fire, the
## sheep in their pen and loose, the herdsmen's dog, the city's wall behind.
func _check_camp(tree: SceneTree, map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	for kind: String in ["yurt", "campfire", "fence", "firewood", "crocks", "drying_rack", "wine_jars", "rug", "trail", "glow", "far_peak", "far_ground"]:
		_check(kind in kinds, "the camp has its %s" % kind)
	_check(kinds.count("yurt") == 5 and kinds.count("glow") >= 6, "five yurts, each lit from within at night, the fire too")
	var felts: Dictionary = {}
	for look: Dictionary in _looks(map):
		if look["kind"] == "yurt":
			_check(look.get("occludes", false), "a walker behind any felt roof can be seen")
			felts[String(look.get("felt", ""))] = true
	_check(felts.size() == 5, "no two yurts the same felt: %d" % felts.size())
	_check_felt_roofs(view)
	var cover := view.geometry.foliage.sward
	_check(cover != null and not cover._bare.is_empty(), "worn ground at the felt doors")
	for node: Node2D in map.get_node("Furnishings").get_children():
		if node.get_meta("look")["kind"] == "campfire":
			_check(cover != null and cover._distance(node.global_position, cover._bare) < -48.0, "grass trodden short around the fire")
	_check(not view.geometry.ambience._falling.is_empty(), "sparks above the coals")
	var sheep: int = 0
	var dog: int = 0
	for critter: Node3D in view.geometry.critters:
		sheep += 1 if String(critter.get("kind")) == "sheep" else 0
		dog += 1 if String(critter.get("kind")) == "dog" else 0
	_check(sheep == 7 and dog == 1, "seven sheep and the dog loose on the grass: %d %d" % [sheep, dog])
	_check(view.geometry.terrain_cells.get(Vector2i(616, 488), "") == "path" and view.geometry.terrain_cells.get(Vector2i(440, 440), "") == "grass", "the cart road through the grass: %s %s" % [view.geometry.terrain_cells.get(Vector2i(616, 488), ""), view.geometry.terrain_cells.get(Vector2i(440, 440), "")])
	_check(await MapPlaces.drive_through(tree, map, [&"guanbei.camp_east", &"guanbei.camp"]), "walk to the east mouth and back")
	_check(await MapPlaces.drive(tree, map, MapPlaces.service_spot(map, &"guanbei.camp.fire")), "and up to the fire")


## The felt shares the revealing surface of the wall. Check the upper
## dome only: the door flap can still fold and the lower wall can bow.
func _check_felt_roofs(view: WorldVoxelView) -> void:
	var count := 0
	for entry: Dictionary in view.occlusion.surfaces:
		var cloth := entry["node"] as MeshInstance3D
		if cloth == null or cloth.name != &"YurtFelt":
			continue
		count += 1
		var bounds := cloth.mesh.get_aabb()
		var faces := cloth.mesh.get_faces()
		var levels: Dictionary = {}
		var stepped := true
		var open := true
		for i: int in range(0, faces.size(), 3):
			var a := faces[i]
			var b := faces[i+1]
			var c := faces[i+2]
			if minf(a.y, minf(b.y, c.y)) < bounds.end.y - bounds.size.x * 0.25:
				continue
			var normal := (c-a).cross(b-a).normalized()
			if normal.y > 0.999:
				levels[roundi(a.y*100)] = true
			else:
				stepped = stepped and maxf(absf(normal.x), absf(normal.z)) > 0.999
			open = open and Geometry3D.ray_intersects_triangle(Vector3.UP*(bounds.end.y+1.0), Vector3.DOWN, a, b, c) == null
		_check(stepped and levels.size() >= 6 and open, "felt steps around an open smoke hole")
	_check(count == 5, "all five felt roofs can reveal the walker behind them")


## The steppe: grass to the sky, the 敖包 with its branches, sheep, the 工地's dust east.
func _check_steppe(tree: SceneTree, map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	for kind: String in ["cairn", "banner", "boulder", "dead_log", "bush", "bones", "trail", "far_ground", "far_peak", "paper_slip"]:
		_check(kind in kinds, "the steppe has its %s" % kind)
	_check((view.layout.get("buildings", []) as Array).is_empty(), "nothing built on the steppe")
	var sheep: int = 0
	for critter: Node3D in view.geometry.critters:
		sheep += 1 if String(critter.get("kind")) == "sheep" else 0
	_check(sheep == 11, "eleven sheep along the road and up the rise: %d" % sheep)
	_check(view.wind.direction.x < 0 and view.geometry.foliage.sward != null and view.geometry.ambience._flags.size() >= 4, "east wind across the meadow and the 敖包's ribbons")
	var ewe := view.geometry.critters.front() as VoxelMapGeometry.Critter
	_check(ewe.observer.is_equal_approx(map.player_body.global_position), "a sheep sees the walker's map position")
	var here := Vector2(ewe.position.x, ewe.position.z)*ewe.UNIT
	ewe.observer = here + Vector2.RIGHT*56.0
	ewe._graze(0.01)
	_check(ewe._watch > 0.0 and ewe._target == ewe.position, "an approaching walker gives the animal pause")
	ewe._graze(3.0)
	ewe._graze(0.01)
	_check(ewe._watch == 0.0, "standing still does not startle the sheep again")
	ewe.observer = map.player_body.global_position
	ewe._graze(0.01)
	_check(not ewe._noticed, "the animal settles after the walker leaves")
	var dust: Array = (view.layout.get("ambience", {}) as Dictionary).get("dust", [])
	_check(dust.size() == 2 and int(dust[0]["count"]) >= 30, "the 工地's dust stands on the eastern horizon")
	var mote: Dictionary = view.geometry.ambience._motes.front()
	var before: float = mote["u"]
	await _frames(tree, 3)
	_check(view.geometry.ambience.guiding_wind.x < 0 and float(mote["u"]) != before, "the dust drifts west even without a guiding wind")
	_check(await MapPlaces.drive_through(tree, map, [&"guanbei.cairn", &"guanbei.steppe_road", &"guanbei.rise", &"guanbei.steppe_road"]), "walk up to the 敖包, down to the rise and back")


## The 工地: the fence and its gate, white tents under the 兵部's flags, the sheds, the posts, the
## pits and the windlass; the riders' look seats them (mount).
func _check_worksite(tree: SceneTree, session: WorldSessionController, map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	for kind: String in ["fence", "post", "shackle_post", "campfire", "dig_pit", "derrick", "mound", "baskets", "banner", "torch", "cart_wheel", "water_vat", "bench", "glow", "trail", "tracks", "far_peak"]:
		_check(kind in kinds, "the 工地 has its %s" % kind)
	_check(kinds.count("shackle_post") == 4 and kinds.count("dig_pit") == 2 and kinds.count("banner") == 2, "four posts before the sheds, two pits, two white banners")
	var cloth: int = 0
	var thatch: int = 0
	for building: Dictionary in view.layout.get("buildings", []):
		cloth += 1 if building.get("construction", "") == "cloth" else 0
		thatch += 1 if building.get("roof_tiles", "") == "thatch" else 0
	_check(cloth == 3 and thatch == 2, "three canvas tents, two thatched sheds")
	_check("muster_roll" in kinds, "the register is at the inspection point")
	_check_yard_work(view,map)
	var mended: int = 0
	for building: Dictionary in view.layout.get("buildings", []):
		mended += 1 if building.get("roof_tiles", "") == "thatch" and float(building.get("patches", 0.0)) > 0.2 and float(building.get("cracks", 0.0)) > 0.0 else 0
	_check(mended == 2, "关北立面: both sheds' board walls mended and cracked (the tents are cloth: no wall keys)")
	var rider: Dictionary = (view.layout.get("actors", {}) as Dictionary).get("native.npc.huaiyang_rider", {})
	_check(rider.has("mount"), "the riders sit a horse in the view (owner Q3: the view only)")
	var summoned: Array[NpcRuntimeState] = map.summon(&"guanbei.fence_gate.riders") # TEST-ONLY: the riders in, to see them seated
	await _frames(tree, 3)
	const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
	var mounted: int = 0
	for npc: NpcRuntimeState in summoned:
		var actor: Node3D = view.actors.get(npc.character_id)
		if actor != null:
			for child: Node in actor.get_children():
				mounted += 1 if child is Person and (child as Person).saddle > 0.0 else 0
	_check(summoned.size() == 6 and mounted == 6, "six riders, each on a pony: %d %d" % [summoned.size(), mounted])
	for npc: NpcRuntimeState in summoned:
		map.npcs.leave_for_good(npc) # TEST-ONLY: and gone again
	await _frames(tree, 2)
	_check(await MapPlaces.drive_through(tree, map, [&"guanbei.tents", &"guanbei.sheds", &"guanbei.diggings"]), "walk through the gate past the tents and the sheds into the diggings")
	_check(await MapPlaces.drive(tree, map, MapPlaces.service_spot(map, &"guanbei.sheds.shackles")), "and back to the posts")
	var marks := session.player_runtime().state.marks
	var old_mark: Variant = marks.get("踏平了工地")
	marks["踏平了工地"] = 1
	WorldStoryPresence.stage_props(session,map)
	var empty := 0
	for row: Dictionary in view.geometry.staged_props:
		var rig := row["node"] as Node3D
		if row["look"]["kind"]=="derrick" and rig.is_visible_in_tree():
			_check(rig.find_child("SoilWinder",true,false)==null,"nobody works the shaft after the raid")
			empty += 1
	_check(empty==1,"only the empty rig remains after the raid")
	if old_mark==null:
		marks.erase("踏平了工地")
	else:
		marks["踏平了工地"] = old_mark
	WorldStoryPresence.stage_props(session,map)


func _check_yard_work(view: WorldVoxelView, map: WorldMapController) -> void:
	var profiles: Array[String] = []
	for building: Dictionary in view.layout["buildings"]:
		var profile := "%s/%s" % [building["roof_tiles"],building["roof_form"]]
		if profile not in profiles:
			profiles.append(profile)
	_check(profiles.size()==5, "different cuts of cloth or thatch distinguish all five shelters")
	var mouths := 0
	for node: Node in map.get_node("Furnishings").get_children():
		var look: Dictionary = node.get_meta("look")
		if look.kind in ["dig_pit","derrick"] and view.geometry.ground_kind((node as Node2D).global_position).is_empty():
			mouths += 1
	_check(mouths==3, "two ladder pits and the shaft cut through the ground at the blocked furnishings")
	const Town := preload("res://presentation/voxel/props/voxel_town.gd")
	var worker := view.geometry.find_child("SoilWinder",true,false) as Town.SoilWinder
	_check(worker!=null,"a hand at the crank before the raid")
	if worker!=null:
		var rig := worker.rig
		rig.pose(0.0,0.0)
		var low: float = rig.basket.global_position.y
		var grip: Vector3 = rig.pose(4.3,0.0)
		_check(grip.is_finite() and rig.basket.global_position.y > low+1.5 and rig.payload.visible, "the crank raises a full basket")
		rig.pose(5.52,0.0)
		_check(not rig.payload.visible and rig.dust.visible, "soil tips out before the basket descends")
		var air := view.geometry.ambience
		var old := air.night
		air.night = 1.0
		worker.call("_process",0.0)
		_check(not worker.visible,"the windlass is unattended after sunset")
		air.night = old
		worker.call("_process",0.0)
	const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
	var men := 0
	for npc: NpcRuntimeState in map.npc_runtimes():
		if not String(npc.spawn_point_id).begins_with("guanbei.sheds.corvee."):
			continue
		var actor: Node3D = view.actors.get(npc.character_id)
		if actor==null or actor.get_child_count()==0:
			continue
		var man := actor.get_child(0) as Person
		if man!=null and "cangue" in man.drawn and "prop:pick" not in man.drawn:
			men += 1
	_check(men==8, "the eight men by the posts wear their wooden collars and put down their picks")


## The 古冢口: the pit and its windlass, the stone door with its piers, the covered cart.
func _check_barrow(tree: SceneTree, map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	for kind: String in ["dig_pit", "derrick", "lumber", "cart", "mound", "carved_wall", "gate_pier", "rock_pile", "bones", "torch", "glow", "bedroll", "far_peak"]:
		_check(kind in kinds, "the 古冢口 has its %s" % kind)
	var lined: bool = false
	var covered: bool = false
	for look: Dictionary in _looks(map):
		lined = lined or (look["kind"] == "dig_pit" and look.get("lined", false))
		covered = covered or (look["kind"] == "cart" and look.get("covered", false))
	_check(lined and covered, "the pit lined with stone at the bottom, the cart under its cloth")
	_check(view.geometry.find_child("StoneSeal", true, false) != null, "a sealed lintel, without an exit through the door")
	_check(view.geometry.find_child("SoilBasket", true, false) != null and view.geometry.find_child("SoilWinder", true, false) == null, "the last load hangs from an unattended hoist")
	_check_wagon(map, view)
	_check_rooks(view)
	_check(await MapPlaces.drive_through(tree, map, [&"guanbei.stone_door", &"guanbei.barrow_mouth", &"guanbei.cart_stand", &"guanbei.barrow_mouth"]), "walk to the door, down to the cart and back")


## The cart is abandoned in a raid. After the night rescue the cart has
## gone on to the steppe. The same patch is blocked in both outcomes.
func _check_wagon(map: WorldMapController, view: WorldVoxelView) -> void:
	const Livestock = preload("res://presentation/voxel/props/voxel_livestock.gd")
	var mule := view.geometry.find_child("DraughtMule", true, false) as Livestock
	var cases: Node3D
	for row: Dictionary in view.geometry.staged_props:
		if row["look"]["kind"] == "cargo":
			cases = row["node"]
	_check(mule != null and cases != null, "both appearances come from the cart furnishing")
	if mule == null or cases == null:
		return
	var marks := map.player_runtime().state.marks
	var before := marks.duplicate()
	marks.erase("救了一半")
	marks["踏平了工地"] = 1
	WorldStoryPresence.stage_props(map.session, map)
	_check(mule.is_visible_in_tree() and not cases.is_visible_in_tree(), "the abandoned wagon and its mule")
	var angle := 0.0
	for side: int in [-1, 1]:
		var guest := mule._place * (Vector3.RIGHT * side)
		mule.pose(2.0, Vector2(guest.x, guest.z) * VoxelMapGeometry.UNIT)
		angle += side * mule.neck.rotation.y
	_check(angle > 0.8, "the mule follows someone moving from one flank to the other")
	marks.erase("踏平了工地")
	marks["救了一半"] = 1
	WorldStoryPresence.stage_props(map.session, map)
	_check(not mule.is_visible_in_tree() and cases.is_visible_in_tree(), "after the quiet rescue only the discarded load remains")
	marks.assign(before)
	WorldStoryPresence.stage_props(map.session, map)


func _check_rooks(view: WorldVoxelView) -> void:
	const Flock = preload("res://presentation/voxel/props/voxel_grain_sparrows.gd")
	var posts := view.geometry.find_children("Rook", "Node3D", true, false)
	_check(posts.size() == 2, "the two rooks have separate landing posts")
	for node: Node in posts:
		var flock := node as Flock
		var bird := flock.birds[0]
		var air := flock.air
		var observer := air.observer
		var camera := air.camera
		var night := air.night
		var clock := air.clock
		air.camera = null
		air.night = 0.0
		air.observer = Vector2.INF
		flock._process(0.0)
		air.clock += 12.0
		flock._process(0.0)
		var p := air.to_local(flock.to_global(bird.spot))
		air.observer = Vector2(p.x, p.z) * VoxelMapGeometry.UNIT
		flock._process(0.0)
		air.clock += 0.46
		flock._process(0.0)
		_check(bird.flying and bird.position.y > bird.spot.y, "a footstep flushes the bird")
		air.clock += 2.0
		flock._process(0.0)
		_check(bird.perched and bird.position.is_equal_approx(bird.sack), "the rook lands on its own pier")
		air.observer = observer
		air.camera = camera
		air.night = night
		air.clock = clock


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
	for door_id: StringName in map.doors_by_id: # TEST-ONLY: the 王府大门 open for the walk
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
	for left: bool in [true, false]:
		view.set_view_side(left, true)
		for night: bool in [true, false]:
			view.set_night(night, true)
			view._process(0.1)
	_check(GameSaveJsonCodec.encode(Work.capture(session)).text == saved, "%s: light, view side, wind, dust and flames leave the save and RNG unchanged" % map.map_id())
	session.set_process(true)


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
