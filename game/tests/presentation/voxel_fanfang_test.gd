extends RefCounted

## 番坊 A in the fixed-angle voxel view (four maps): the 海崖道 — a bare headland with the sea god's
## niche, the road cut into a dark sea cliff with the sea far below (a cliff `sink` with the sea at
## its foot) running out to the sky (`water.open_sea`), gulls and spray; the port — the stone
## quay, two jetties, three flat-bottomed boats, the derrick and the crates, the tax table, the
## boatmen's lean-to; the bazaar — the stalls of glass, carpets, spice and copper, flat-roofed
## 胡商 houses and tiled ones, the black 拜火祠 smoking at the street's end, 铁盾会's gate with its
## two great shields, the lane sloping south; the 市舶司 — the desk, the notices, the seized goods,
## the yard; 番坊 B's three: 铁盾会's sanded yard with the shield racks, the hacked posts and the
## 会首's hut with its carpet; the 拜火祠's black hall with the fire on its altar, the shaft of day
## down the smoke-hole; 日陀罗寺's banyan, bell and Buddha. Its own colours: sea blue-grey and dark
## basalt where 关北 has dust and grass. The 2D maps decide every way through.
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const Still := preload("res://tests/runtime/snow_south_road_test.gd")
const Existing := preload("res://tests/presentation/voxel_gameplay_test.gd")
const SCENES: Array[String] = ["fanfang_cliff_road", "fanfang_port", "fanfang_bazaar", "fanfang_customs", "fanfang_shield_hall", "fanfang_fire_temple", "fanfang_lama_temple", "fanfang_ronin_hall"]
const MAPS: Array[StringName] = [&"fanfang.cliff_road", &"fanfang.port", &"fanfang.bazaar", &"fanfang.customs", &"fanfang.shield_hall", &"fanfang.fire_temple", &"fanfang.lama_temple", &"fanfang.ronin_hall"]
## Maps that are no rooms: no lived-in life expected.
const NO_ROOMS: Array[StringName] = [&"fanfang.cliff_road", &"fanfang.port", &"fanfang.bazaar"]
## Where a test may put the player on each map (TEST-ONLY).
const ENTRIES: Dictionary[StringName, Array] = {
	&"fanfang.cliff_road": [&"fanfang.cliff_top", &"fanfang.cliff_top.valley_arrival"],
	&"fanfang.port": [&"fanfang.dock", &"fanfang.dock.cliff_arrival"],
	&"fanfang.bazaar": [&"fanfang.bazaar_west", &"fanfang.bazaar_west.dock_arrival"],
	&"fanfang.customs": [&"fanfang.office", &"fanfang.office.street_entry"],
	&"fanfang.shield_hall": [&"fanfang.shield_yard", &"fanfang.shield_yard.gate_arrival"],
	&"fanfang.fire_temple": [&"fanfang.fire_hall", &"fanfang.fire_hall.street_entry"],
	&"fanfang.lama_temple": [&"fanfang.temple_yard", &"fanfang.temple_yard.slope_arrival"],
	&"fanfang.ronin_hall": [&"fanfang.gate_yard", &"fanfang.gate_yard.temple_arrival"]}
var assertions: int = 0
var failures: Array[String] = []
var _seen: Dictionary[StringName, bool] = {}


func run_all(tree: SceneTree) -> Dictionary:
	var furnishings := Existing.new()
	for scene: String in SCENES:
		furnishings._check_furnishings(load("res://scenes/world/fanfang/%s.tscn" % scene) as PackedScene, scene)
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
			&"fanfang.cliff_road": await _check_cliff_road(tree, map)
			&"fanfang.port": await _check_port(tree, map)
			&"fanfang.bazaar": await _check_bazaar(tree, map)
			&"fanfang.customs": await _check_customs(tree, map)
			&"fanfang.shield_hall": await _check_shield_hall(tree, map)
			&"fanfang.fire_temple": await _check_fire_temple(tree, map)
			&"fanfang.lama_temple": await _check_lama_temple(tree, map)
			&"fanfang.ronin_hall": await _check_ronin_hall(tree, map)
	var missing: Array[StringName] = []
	for map_id: StringName in MAPS:
		if not _seen.has(map_id):
			missing.append(map_id)
	_check(missing.is_empty(), "every map of 番坊 was seen in the voxel view: missing %s" % [missing])
	session.free()
	await _frames(tree, 2)
	return {"assertions": assertions, "failures": failures}


## 美术规划 §1 番坊: 海蓝灰、盐白、胡商的红黄 — the sea grey-blue, the cliffs dark basalt where 关北's
## are pale dust, a wet bright sky, its own flora (stunted pines leaning inland, no poplars).
func _check_own_colours() -> void:
	var road: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/fanfang/voxel/cliff_road.json"))
	var gorge: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/guanbei/voxel/gorge.json"))
	var sea := Color(String(road["water"]["kinds"]["deep_water"]["colors"][1]))
	_check(sea.b > sea.r + 0.1 and sea.g > sea.r, "the sea is grey-blue: %s" % sea.to_html(false))
	var ours := Color(String(road["cliffs"]["strata"][0]))
	var theirs := Color(String(gorge["cliffs"]["strata"][0]))
	_check(ours.r + ours.g + ours.b < theirs.r + theirs.g + theirs.b - 0.6, "the sea cliffs are dark basalt beside 关北's pale dust: %s vs %s" % [ours.to_html(false), theirs.to_html(false)])
	var flora: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/fanfang/voxel/flora.json"))
	var guanbei_flora: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/guanbei/voxel/flora.json"))
	var kinds: int = 0
	for key: String in ["crown_colors", "bark_colors", "grass_colors", "flower_colors"]:
		var value: Variant = flora.get(key)
		kinds += 1 if (value is Array and (value as Array).size() >= 4) or (value is Dictionary and (value as Dictionary).size() >= 4) else 0
	_check(kinds == 4 and flora["grass_colors"] != guanbei_flora["grass_colors"] and "stunted_pine" in flora["crown_colors"] and not ("poplar" in flora["crown_colors"]), "the region's flora: four colours each, its own — stunted pines, no poplars")
	var light: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/fanfang/voxel/light.json"))
	var frames: int = 0
	for key: String in ["sky", "ambient", "sun"]:
		frames += (light["outdoor"][key] as Dictionary).size()
	var day := Color(String(light["outdoor"]["sky"]["day"]))
	var night := Color(String(light["outdoor"]["sky"]["night"]))
	_check(frames == 15 and day.b > day.r and Color(String(light["outdoor"]["sky"]["dusk"])).r > 0.8 and night.b > night.r and (light["outdoor"] as Dictionary).has("overcast"), "the region's light: five frames, a sea-blue day, dusk orange, night blue, its own overcast")


## The cliff road: the headland and its niche, the cut road, the sea far below and running on.
func _check_cliff_road(tree: SceneTree, map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	for kind: String in ["shrine_niche", "snail_shells", "candles", "rough_steps", "trail", "cairn", "sacks", "bench", "far_peak", "far_ground", "glow"]:
		_check(kind in kinds, "the cliff road has its %s" % kind)
	var cliffs: VoxelCliffs = view.geometry.cliffs
	var sunk: int = 0
	var beyond: int = 0
	var lip := 0.0
	for cell: Vector2i in cliffs.heights:
		if cell.x < 500 and cell.y > 0 and cell.y < 1728:
			lip = maxf(lip, cliffs.heights[cell])
		if cliffs.heights[cell] <= -5.0:
			sunk += 1
			beyond += 1 if cell.x < 0 else 0
	_check(sunk > 2000 and beyond > sunk / 2, "the sea lies far below the road and runs on past the map's edge: %d sunk, %d beyond" % [sunk, beyond])
	_check(lip <= 1.5, "the low stone rim leaves a view of the sea")
	var seas: int = 0
	for cell: Vector2i in view.geometry.water.levels:
		seas += 1 if view.geometry.water.levels[cell] < -4.0 else 0
	_check(seas == sunk, "the sea fills the drop at its foot: %d of %d" % [seas, sunk])
	_check_surf(view)
	_check(view.geometry.landmass.depth > -view.geometry.water.levels.values().min(), "the mist plane under the cliff stays below the sea")
	_check(view.geometry.landmass.sea.size() > 100, "no slab under the open sea, and no cut-away edge toward it: %d patches" % view.geometry.landmass.sea.size())
	_check(view.geometry.terrain_cells.get(Vector2i(648, 360), "") == "path", "the road over the headland: %s" % view.geometry.terrain_cells.get(Vector2i(648, 360), ""))
	for row: Array in [[&"fanfang.cliff_top.north", Vector2.UP], [&"fanfang.cliff_foot.south", Vector2.DOWN]]:
		var arrow: Node3D = view.arrows.get(row[0])
		_check(arrow != null and arrow.get_meta("direction") == row[1], "the exit arrow of %s points out of its room" % row[0])
	_check(await MapPlaces.drive_through(tree, map, [&"fanfang.cliff_path", &"fanfang.cliff_foot"]), "walk down the cliff road to its foot")


## The shallows and the outer bay share a tide. A gull touches the actual
## sea once during the first pass, even where that sea is below a cliff.
func _check_surf(view: WorldVoxelView) -> void:
	var water := view.geometry.water
	var levels := water.levels.values()
	_check(not levels.is_empty() and is_equal_approx(levels.min(), levels.max()), "a single sea level across every chunk and shoal")
	for material: ShaderMaterial in water.materials.values():
		_check(float(material.get_shader_parameter("surf")) > 0.0, "waves break at the water's edge")
	var air := view.geometry.ambience
	_check(air._gulls.size() >= 2, "a flock of gulls")
	if air._gulls.size() < 2:
		return
	var gull := air._gulls[0]
	var other := air._gulls[1]
	var skim := false
	for frame in 120:
		var time := frame * 0.1
		gull.advance(time, 0.35, water)
		other.advance(time, 0.35, water)
		if gull._spray.visible:
			skim = true
			# At the first sampled frame the droplets may have already started falling.
			var sea: float = water.levels[gull._cell]
			_check(absf(gull._spray.position.y - sea) < 0.05 and absf(gull.body.position.y - sea) < 0.18, "the low bird and spray meet at the waterline")
			gull.advance(time + 0.7, 0.35, water)
			_check(not gull._spray.visible, "the splash subsides after the pass")
			_check(not other._spray.visible, "the next gull has its own rhythm")
			break
	_check(skim, "a low pass skims the sea")


## The port: the quay, the jetties and the boats, the derrick and the tax table, the lean-to.
func _check_port(tree: SceneTree, map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var wet := view.geometry.wet
	_check(view.geometry.rain_shelters.size() == 1 and wet.paving_only, "only the lean-to shelters the dock from rain")
	_check(view.geometry.water._shine < 0.3 and view.geometry.ground.bank_shine < 0.3,
		"foam stays bright without turning the sea or the shingle into a mirror")
	for key: String in ["485339:gloss", "60432c:gloss"]:
		var wood := view.geometry.shapes.materials.get(key) as StandardMaterial3D
		_check(wood != null and wood.roughness > 0.5 and wood.metallic < 0.1, "damp timber on the jetty stays matte")
	var kinds: Array[String] = _kinds(view)
	for kind: String in ["jetty", "ferry", "skiff", "mooring_post", "lean_to", "fishing_net", "derrick", "cargo", "steelyard", "cauldron", "hanging_lantern", "torch", "far_peak"]:
		_check(kind in kinds, "the port has its %s" % kind)
	_check(kinds.count("jetty") == 2 and kinds.count("ferry") == 3, "two jetties, three flat-bottomed boats (theme:4: the boats are others')")
	_check_surf(view)
	var shore := view.geometry.waterside
	_check(shore._bows.is_empty() and shore._posts.is_empty(), "all three merchants are tied up to nearby posts")
	_check(view.geometry.ambience._floating.size() == 4, "the skiff and all three merchantmen ride the swell")
	var west := Vector2(616, 1000)
	_check_moorings(view, west)
	var open: int = 0
	for cell: Vector2i in view.geometry.water.levels:
		open += 1 if cell.y > 1152 else 0
	_check(open > 1000 and view.geometry.landmass.sea.size() > 100, "the sea runs on south under the sky: %d cells past the map" % open)
	_check(view.geometry.terrain_cells.get(Vector2i(616, 904), "") == "bridge", "the west jetty is a way over the water")
	_check(await MapPlaces.drive_through(tree, map, [&"fanfang.shed", &"fanfang.dock"]), "walk to the shed and back")
	_check(await MapPlaces.drive(tree, map, MapPlaces.spot(map, &"fanfang.dock", west, 40.0)), "and out to the west jetty's head")


func _check_moorings(view: WorldVoxelView, west: Vector2) -> void:
	const Ship = preload("res://presentation/voxel/props/voxel_merchant_ship.gd")
	var lines := view.geometry.find_children("Mooring", "", true, false)
	_check(lines.size() == 3, "one mooring line per merchant ship")
	var flushed := 0
	for node: Node in lines:
		var line := node as Ship.Mooring
		_check(line != null and line.gull != null, "a gull perches on the spare bitt")
		if line == null or line.gull == null:
			continue
		line.advance(0.0, Vector2.INF, 0.0)
		var post := line.knots[0]
		var eye := line.knots[-1]
		var original := line._hull.position
		line._hull.position.y += 0.12
		line.advance(0.0, Vector2.INF, 0.0)
		_check(line.knots[0] == post and line.knots[-1].is_equal_approx(eye + Vector3.UP * 0.12),
			"the swell lifts the deck end, the shore end stays tied")
		_check(line._perch.position.is_equal_approx(line._hull.transform * line._cap), "the bird rides the bow")
		line._hull.position = original
		line.advance(1.0, west, 0.0)
		flushed += 1 if line.gull.flying else 0
		line.advance(11.0, Vector2.INF, 1.0)
		_check(not line.gull.bird.visible, "no gull over the harbour at night")
		line.advance(0.1, Vector2.INF, 0.0)
		_check(not line.gull.flying and line.gull.bird.position.is_zero_approx(), "return after the walker leaves")
		line.advance(0.0, west, 1.0)
		_check(not line.gull.bird.visible, "no birds startled off the bows at night")
		line.advance(0.0, Vector2.INF, view.geometry.ambience.night)
	_check(flushed == 2, "the walker on the west jetty startles only the two nearby gulls")


func _check_samples(view: WorldVoxelView) -> void:
	const Person = preload("res://presentation/voxel/actors/voxel_person.gd")
	var seen: Array[String] = []
	for actor: Node3D in view.actors.values():
		if actor.get_child_count() == 0:
			continue
		var person := actor.get_child(0) as Person
		if person == null or person._sample == null:
			continue
		var sample := person._sample
		seen.append(sample.kind)
		_check(sample.grip.get_parent() == person.arms[0], "the sample travels with its owner's hand")
		var working := person.working
		var walking := person.walking
		person.walking = false
		person.working = false
		person._process(0.45)
		_check(sample.grip.visible and sample._offer > 0.9, "%s: show the goods or call to a visitor" % sample.kind)
		person.walking = true
		person._process(0.1)
		_check(not sample.grip.visible, "stop the demonstration while moving")
		person.walking = false
		person.fighting = true
		person._process(0.1)
		_check(not sample.grip.visible, "keep the hands free in combat")
		person.fighting = false
		person.working = working
		person.walking = walking
		person._process(0.4)
	seen.sort()
	_check(seen == ["beads", "brocade", "call", "scoop"], "the actual market residents carry the wares: %s" % [seen])


## The bazaar: the four stalls, flat roofs and tiled ones, the 拜火祠's smoke, the shields.
func _check_bazaar(tree: SceneTree, map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	_check_samples(view)
	var kinds: Array[String] = _kinds(view)
	for kind: String in ["stall", "cloth_bolts", "whetstone", "great_shield", "rug", "laundry_line", "hanging_lantern", "torch", "notices", "cart"]:
		_check(kind in kinds, "the bazaar has its %s" % kind)
	_check(not "closed_door" in kinds, "番坊 B: 铁盾会's gate and the 拜火祠's door are no longer shut pictures but ways in")
	var doors: int = 0
	for building: Dictionary in view.layout.get("buildings", []):
		doors += (building.get("portals", []) as Array).size()
	_check(doors == 3, "three buildings open onto the street: the 市舶司, 铁盾会 and the 拜火祠: %d" % doors)
	var goods: Array[String] = []
	for look: Dictionary in _looks(map):
		if look["kind"] == "stall":
			goods.append(String(look.get("goods", "")))
			_check(look.has("drape") and look.get("occludes", false), "%s stall can reveal an actor behind the shade" % look["goods"])
	goods.sort()
	_check(goods == ["cloth", "copper", "glass", "spice"], "four stalls: carpets, copper, glass, spice: %s" % [goods])
	_check(kinds.count("great_shield") == 2, "a great shield either side of 铁盾会's gate")
	var flat: int = 0
	var tiled: int = 0
	var smoking: int = 0
	var black: bool = false
	for building: Dictionary in view.layout.get("buildings", []):
		flat += 1 if building.get("roof_form", "") == "terrace" else 0
		tiled += 1 if building.get("roof_tiles", "") in ["tile", "pan_tiles"] else 0
		smoking += 1 if building.get("smoke", false) else 0
		black = black or (String(building.get("note", "")).begins_with("拜火祠") and Color(String(building.get("wall", "ffffff"))).v < 0.25)
	_check(flat >= 4 and tiled >= 3 and smoking >= 2 and black, "flat-roofed 胡商 houses and tiled ones, the black 拜火祠 and the forge smoking")
	# 番坊立面 (voxel_facade.gd keys): the north row's doors look south and carry each trade's mark;
	# the south row's look north, so their marks sit on the side walls and on poles at the kerb.
	var glass: Dictionary = _building(view.layout, [192, 320, 512, 512])
	var carpets: Dictionary = _building(view.layout, [592, 320, 912, 512])
	var copper: Dictionary = _building(view.layout, [1248, 320, 1568, 512])
	_check((glass.get("doors", []) as Array).size() == 1 and (carpets.get("doors", []) as Array).size() == 1 and (copper.get("doors", []) as Array).size() == 1, "the three shops of the north row open onto the street")
	_check(_hung(glass, "bead_strings", "south") == 2, "bazaar_west: 琉璃珠子一串一串 — bead strings either side of the glass merchant's door")
	_check(_hung(carpets, "dyed_cloth", "south") == 2 and carpets.get("eave_tiles", false), "bazaar_west: 毡毯挂在竹竿上，红的黄的 — rugs hung either side of the carpet merchant's door, 瓦当 on his tiles")
	_check(_hung(copper, "copper_wares", "south") == 2 and copper.get("soot", {}).get("door", false) and copper.has("door_glow"), "bazaar_east: 铜器摊上的壶和盘子 — copper wares either side of the smith's door, the door sooted, the forge within")
	var customs: Dictionary = _building(view.layout, [208, 800, 624, 1072])
	var spice: Dictionary = _building(view.layout, [704, 800, 1024, 992])
	var hostel: Dictionary = _building(view.layout, [1248, 800, 1568, 992])
	_check(_hung(customs, "notices", "east") == 1 and float(customs.get("notices", 0.0)) >= 0.3 and customs.get("eave_tiles", false),
		"bazaar_west: 市舶司 — the 官府's board on its east wall (seen down the gap), notices on the walls, 瓦当 on the grey tiles")
	_check(_hung(spice, "string_hang", "east") == 2 and not spice.has("steps"), "bazaar_slope: strings of peppers and garlic on the spice seller's wall over the lane")
	_check(_hung(hostel, "dyed_cloth", "west") == 1 and hostel.get("roof_weeds", 0.0) > 0.0 and float(hostel.get("patches", 0.0)) > 0.0, "the 胡商客栈: felt hung on its west wall over the lane, the oldest roof and walls of the row")
	var temple: Dictionary = _building(view.layout, [1536, 512, 1760, 800])
	var hall: Dictionary = _building(view.layout, [976, 96, 1296, 288])
	_check(float(temple.get("soot", {}).get("eaves", 0.0)) >= 0.7 and temple.get("soot", {}).get("door", false) and int(temple.get("steps", {}).get("count", 0)) == 2 and Color(String(temple.get("steps", {}).get("color", "ffffff"))).v < 0.3,
		"bazaar_east: 门口冒着烟…火三百年没灭过 — the 拜火祠's door and eaves blackened, two black steps")
	_check(int(hall.get("steps", {}).get("count", 0)) == 2 and float(hall.get("cracks", 0.0)) > 0.0 and float(hall.get("foot_weeds", 0.0)) > 0.0, "bazaar_north: 铁盾会's rough stone cracked and weedy, two steps at its gate")
	var poles: Array[String] = []
	for look: Dictionary in _looks(map):
		if String(look["kind"]) == "pole_banner":
			poles.append(String(look.get("text", "")))
	poles.sort()
	_check(poles == ["客栈", "市舶司"], "the 市舶司's banner and the 客栈's on poles at the kerb (their doors look north), none for the spice seller: %s" % [poles])
	var labels: Dictionary = {}
	for node: Node in view.geometry.find_children("*", "Label3D", true, false):
		labels[(node as Label3D).text] = (labels.get((node as Label3D).text, []) as Array) + [node]
	var low: Array[String] = []
	for text: String in poles:
		var high: bool = false
		for label: Label3D in labels.get(tr(text), []):
			high = high or label.global_position.y > 5.5
		if not high:
			low.append(text)
	_check(low.is_empty(), "each pole holds its banner over the roofs: %s" % [low])
	var marked: int = 0
	for building: Dictionary in view.layout["buildings"]:
		var marks: int = 0
		for key: String in ["damp", "stains", "patches", "cracks", "foot_weeds", "roof_weeds", "soot", "notices"]:
			marks += 1 if building.has(key) else 0
		marked += 1 if marks >= 2 else 0
	_check(marked == 8, "every house on the bazaar is old two ways or more: %d" % marked)
	var forges: int = 0
	for node: Node in view.geometry.find_children("*", "OmniLight3D", true, false):
		var light := node as OmniLight3D
		forges += 1 if light.light_color.is_equal_approx(Color("ff6a2a")) and float(light.get_meta("night_energy", 0.0)) > float(light.get_meta("day_energy", 0.0)) else 0
	_check(forges >= 1, "the coppersmith's forge glows within, more by night than by day")
	_check(view.geometry.ambience._puffs.size() >= 2 or view.geometry.ambience._motes.size() >= 10, "spice dust and smoke on the air")
	_check(await MapPlaces.drive_through(tree, map, [&"fanfang.bazaar_east", &"fanfang.bazaar_north"]), "walk along the street and up the lane to the gate")
	_check(await MapPlaces.drive_through(tree, map, [&"fanfang.bazaar_east", &"fanfang.bazaar_slope"]), "and down the slope towards 日陀罗寺")


## The 市舶司: the desk, the notices, the seized goods, the yard's crates and cart.
func _check_customs(tree: SceneTree, map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	for kind: String in ["table", "chest_stack", "sacks", "side_table", "bench_seat", "notices", "candlestick", "wall_lamp", "cloth_bolts", "cargo", "cart", "iron_chain", "loot_crates", "window"]:
		_check(kind in kinds, "the 市舶司 has its %s" % kind)
	var styles: Array[String] = []
	for look: Dictionary in view.layout.get("wall_looks", []):
		styles.append(String(look.get("style", "")))
	_check(styles.slice(0, 2) == ["plaster", "brick"], "the office plastered, the yard grey brick: %s" % [styles])
	_check(await MapPlaces.drive_through(tree, map, [&"fanfang.yard", &"fanfang.office"]), "walk into the yard and back")
	_check(await MapPlaces.drive(tree, map, MapPlaces.service_spot(map, &"fanfang.office.papers")), "and up to the desk")


## 铁盾会: the sanded yard open to the sky, the shield racks, the hacked posts, the carpet in the hut.
func _check_shield_hall(tree: SceneTree, map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	for kind: String in ["shield_rack", "training_post", "weapon_rack", "water_vat", "bench", "sandbags", "tea_table", "bedding", "great_shield", "chest_stack", "rug", "torch", "banner", "candlestick", "notices", "window", "trail"]:
		_check(kind in kinds, "铁盾会 has its %s" % kind)
	_check(kinds.count("shield_rack") == 4 and kinds.count("training_post") == 3, "two racks each in yard and workshop, three training posts")
	_check(view.layout.get("courtyard", false) and (view.layout.get("light", {}) as Dictionary).has("areas"), "the yard lies open to the sky")
	_check(await MapPlaces.drive_through(tree, map, [&"fanfang.hall", &"fanfang.shield_yard"]), "walk into the 会首's hut and back")


## The 拜火祠: the altar and its fire, the shaft of day, the white kneeling-place; the priest's bare cell.
func _check_fire_temple(tree: SceneTree, map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	for kind: String in ["fire_altar", "light_shaft", "glow", "water_vat", "stone_seat", "wine_jars", "bed", "travel_chest", "lamp_stand", "wall_lamp", "plaques", "paper_charms"]:
		_check(kind in kinds, "the 拜火祠 has its %s" % kind)
	_check(kinds.count("fire_altar") == 1, "one fire, three hundred years")
	var finish := view.geometry.finish
	var ground := view.geometry.shapes.ground_material as ShaderMaterial
	var cell := map.physical_zone(&"fanfang.priest_room").global_rect()
	var centre := cell.get_center() / VoxelMapGeometry.UNIT
	var half := cell.size * (0.5 / VoxelMapGeometry.UNIT)
	_check(finish != null and finish.style == VoxelMapFinish.STYLES.find("ash")
		and finish.dust_sources == ["fire_altar"] and finish.wear > 0.0, "only the altar sheds ash")
	_check(finish != null and finish.bounds.size() == 1
		and finish.bounds[0].is_equal_approx(Vector4(centre.x, centre.y, half.x, half.y))
		and ground.get_shader_parameter("surface_wear") == Vector2(finish.wear, 0.0),
		"the priest's cell is swept clean within the same hall")
	var black: bool = false
	for look: Dictionary in view.layout.get("wall_looks", []):
		black = black or Color(String((look.get("colors", ["ffffff"]) as Array)[0])).v < 0.25
	_check(black, "the hall's walls are black stone")
	_check(view.geometry.find_children("*", "OmniLight3D", true, false).size() >= 2, "the fire lights the hall, the lamp the cell")
	_check(await MapPlaces.drive_through(tree, map, [&"fanfang.priest_room", &"fanfang.fire_hall"]), "walk into the cell and back")
	_check(await MapPlaces.drive(tree, map, MapPlaces.service_spot(map, &"fanfang.fire_hall.questions")), "and up to the fire")


## 日陀罗寺: the banyan over the yard, the bell, the Buddha and his butter lamps.
func _check_lama_temple(tree: SceneTree, map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	for kind: String in ["tree", "prayer_cushion", "temple_bell", "water_vat", "stone_seat", "buddha", "altar_table", "crocks", "candles", "hanging_lantern", "banner_cloth", "window", "trail"]:
		_check(kind in kinds, "日陀罗寺 has its %s" % kind)
	var banyan: bool = false
	for look: Dictionary in _looks(map):
		banyan = banyan or (look["kind"] == "tree" and look.get("species", "") == "banyan")
	_check(banyan, "the tree in the yard is a banyan")
	_check(view.layout.get("courtyard", false) and (view.layout.get("ambience", {}) as Dictionary).has("fall"), "the yard open to the sky, leaves coming down")
	_check(await MapPlaces.drive_through(tree, map, [&"fanfang.shrine", &"fanfang.temple_yard"]), "walk into the shrine and back")


func _check_ronin_hall(tree: SceneTree, map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	var kinds: Array[String] = _kinds(view)
	for kind: String in ["board", "water_vat", "bench", "weapon_rack", "training_post", "chest_stack", "straw_cape", "hanging_lantern", "banner_cloth", "wall_lamp", "window", "scratches", "trail"]:
		_check(kind in kinds, "鬼笠馆 has its %s" % kind)
	var actors: Dictionary = view.layout.get("actors", {})
	var ronin: Dictionary = PersonLooks.resolve(actors, "native.npc.ronin")
	var master: Dictionary = PersonLooks.resolve(actors, "fanfang.npc.ronin_master")
	_check(ronin.get("headwear", "") == "straw_hat" and master.get("headwear", "none") == "none", "the 浪人 wear their 斗笠, 早川 does not (their cards): %s / %s" % [ronin.get("headwear", ""), master.get("headwear", "")])
	_check(view.layout.get("courtyard", false), "the gate yard open to the sky")
	_check(await MapPlaces.drive_through(tree, map, [&"fanfang.dojo", &"fanfang.gate_yard"]), "walk onto the boards and back")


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
	_check(GameSaveJsonCodec.encode(Work.capture(session)).text == saved, "%s: light, view side, wind, dust and smoke leave the save and RNG unchanged" % map.map_id())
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


func _frames(tree: SceneTree, count: int) -> void:
	for i: int in count:
		await tree.physics_frame
		await tree.process_frame


func _check(ok: bool, label: String) -> void:
	assertions += 1
	if not ok:
		failures.append(label)
