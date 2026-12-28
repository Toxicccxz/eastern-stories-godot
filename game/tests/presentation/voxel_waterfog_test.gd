extends RefCounted

## 水烟阁 in the fixed-angle voxel view: the 青石官道 from 雪亭镇 under the maples, the white stone
## stairs and their railings, the white pavilion on the cliff, the platform before 水烟阁 on its
## peak, the hall's three sandalwood gateways, the main hall, the side halls, the kitchen and the
## servants' rooms, 聆啸厅 and its terrace upstairs, the west path along the gorge to 葬剑亭. The 2D
## maps still decide every way through: the walk comes west from 雪亭镇, climbs the five flights to
## the platform, goes in and up the white stone stairs to 聆啸厅 and across to the east side hall,
## comes down and out again and takes the west path to 葬剑亭. Every stretch of the way can be
## walked round a body standing in it without touching it (the ways are sized for the voxel view).
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const Still := preload("res://tests/runtime/snow_south_road_test.gd")
const Existing := preload("res://tests/presentation/voxel_gameplay_test.gd")
const SCENES: Array[String] = ["waterfog_mountain", "waterfog_pavilion", "waterfog_upstairs", "waterfog_terrace"]
const MAPS: Array[StringName] = [&"waterfog.mountain", &"waterfog.pavilion", &"waterfog.upstairs", &"waterfog.terrace"]
## The climb from the road to the platform, and the west path to 葬剑亭.
const CLIMB: Array[StringName] = [&"waterfog.sroad1", &"waterfog.sroad2", &"waterfog.sroad3", &"waterfog.stair1", &"waterfog.stair2",
	&"waterfog.stair3", &"waterfog.stair4", &"waterfog.clifftop", &"waterfog.stair5", &"waterfog.frontyard"]
const WEST: Array[StringName] = [&"waterfog.frontyard", &"waterfog.wpath1", &"waterfog.wpath2", &"waterfog.wpath3", &"waterfog.wpath4",
	&"waterfog.wpath5", &"waterfog.swordtomb"]
var assertions: int = 0
var failures: Array[String] = []
var _seen: Dictionary[StringName, bool] = {}


func run_all(tree: SceneTree) -> Dictionary:
	var furnishings := Existing.new()
	for scene: String in SCENES:
		furnishings._check_furnishings(load("res://scenes/world/waterfog/%s.tscn" % scene) as PackedScene, scene)
	assertions += furnishings.assertions
	failures.append_array(furnishings.failures)
	var session: WorldSessionController = Work.create_session(tree)
	session.configure_npc_ambience_random_source(Still.Still.new())
	await _frames(tree, 4)
	_check_snow_seam()
	var snow := MapPlaces.enter(session, &"snow.sroad5", &"snow.sroad5.waterfog_return")
	_check(snow != null, "on 雪亭镇's sroad5")
	if snow != null:
		await _frames(tree, 4)
		_check(await MapPlaces.take_passage(tree, snow, &"snow.sroad5.west"), "west out of 雪亭镇 onto the 青石官道")
		await _frames(tree, 6)
		var mountain := session.active_map() as WorldMapController
		_check(mountain != null and mountain.map_id() == &"waterfog.mountain", "on 水烟阁's mountain")
		if mountain != null and mountain.map_id() == &"waterfog.mountain":
			await _check_mountain(tree, session, mountain)
			await _walk(tree, session, mountain)
	var missing: Array[StringName] = []
	for map_id: StringName in MAPS:
		if not _seen.has(map_id):
			missing.append(map_id)
	_check(missing.is_empty(), "every map of 水烟阁 was seen in the voxel view: missing %s" % [missing])
	session.free()
	await _frames(tree, 2)
	return {"assertions": assertions, "failures": failures}


## 雪亭镇's side of the seam (the 青石官道's own map since 路甲): the 官道 runs on west past the way out,
## maples begin by it.
func _check_snow_seam() -> void:
	var snow: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/snow/voxel/highway.json"))
	_check(snow.get("exit_trails", {}).has("snow.sroad5.west"), "雪亭镇's sroad5 runs on west toward 水烟阁 past its way out")
	var maples: bool = false
	for area: Dictionary in snow.get("flora", {}).get("areas", []):
		var r: Array = area.get("rect", area.get("rects", [[0, 0, 0, 0]])[0])
		maples = maples or Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]).has_point(Vector2(300, 400)) and "maple" in area.get("tree_types", [])
	_check(maples, "雪亭镇's west end has the first maples of 水烟阁's slopes")


func _check_mountain(tree: SceneTree, session: WorldSessionController, map: WorldMapController) -> void:
	var view: WorldVoxelView = _view_of(map)
	await _check_map(tree, session, map, "水烟阁's mountain")
	var kinds: Array[String] = _kinds(view)
	for kind: String in ["stair_flight", "balustrade", "pavilion_post", "pavilion_roof", "stele", "censer", "stone_lantern", "gateway",
			"boundary_stone", "cloud_sea", "far_peak", "stuck_swords", "flagpole", "tree"]:
		_check(kind in kinds, "the mountain has its %s" % kind)
	var steles: int = 0
	var turtle: bool = false
	for node: Node in map.get_node("Furnishings").get_children():
		var look: Dictionary = node.get_meta("look")
		if look["kind"] == "stele":
			steles += 1
			turtle = turtle or look.get("turtle", false)
	_check(steles == 2 and turtle, "虹谷's tablet by the path and 葬剑亭's monolith on its tortoise (wpath2.c, swordtomb.c)")
	var hall: Dictionary = view.layout.get("buildings", [{}])[0]
	_check(String(hall.get("roof", "")).ends_with(":gloss") and String((hall.get("signboard", {}) as Dictionary).get("text", "")) == "水烟阁",
		"水烟阁 under its glazed roof, its name over the gate (frontyard.c: 琉璃色的屋瓦)")
	var terrace: bool = false
	for mass: Dictionary in hall.get("masses", []):
		terrace = terrace or mass.get("roof_form", "") == "terrace" and int(mass.get("rocks", 0)) == 5
	_check(terrace, "聆啸厅's terrace over the gate with its five grey-green stones (forehall.c)")
	var row: int = 0
	var stray: int = 0
	for prop: Dictionary in view.layout.get("props", []):
		if prop["kind"] == "tree" and prop.get("species", "") == "maple":
			row += 1 if (prop["at"] as Array)[1] == 792 else 0
			stray += 0 if (prop["at"] as Array)[1] == 792 else 1
	_check(row >= 5 and stray == 0, "wpath1's row of maples (小径的北边整齐地种著一排枫树), no other maple props")
	# 美术规划 §1: 枫红 only along the 官道; elsewhere the mountain's pines, and no blossom.
	var flora: Dictionary = view.layout.get("flora", {})
	var road_flora: Dictionary = view.geometry._flora_at(Vector2(1632, 2064))
	var peak_flora: Dictionary = view.geometry._flora_at(Vector2(1024, 840))
	_check("maple" in road_flora.get("tree_types", []) and view.geometry._ground_style(Vector2(1632, 2064), "forest").get("colors", [""])[0] == "6e4a30",
		"the maple woods and their red leaves along the 官道 (sroad1.c: 山上茂密的枫树林)")
	_check(not "maple" in peak_flora.get("tree_types", []) and not "maple" in flora.get("cliff_tree_types", []) and view.geometry._ground_style(Vector2(1024, 840), "forest").get("colors", [""])[0] != "6e4a30",
		"no maples or red leaves over the rest of the mountain")
	var blossom: bool = float(flora.get("blossom_trees", 0.35)) > 0.0 or "blossom" in flora.get("tree_types", [])
	for area: Dictionary in flora.get("areas", []):
		blossom = blossom or float(area.get("blossom_trees", flora.get("blossom_trees", 0.35))) > 0.0 or "blossom" in area.get("tree_types", [])
	_check(not blossom, "no blossom trees on 水烟阁's mountain: 雪亭镇 keeps them")
	_check(view.geometry.cliffs != null and view.geometry.cliffs.holes().size() > 300, "水烟阁 stands on its peak, deep chasms round it (eaststair.c: 孤立于独峰之上)")
	_check(not view.geometry.cliffs.config.get("lifts", []).is_empty() and float(view.geometry.cliffs.config.get("south_rise", 1.0)) > 1.0,
		"rock south of the ways rises slowly: the ways stay in view")
	var ambience: VoxelAmbience = view.geometry.ambience
	_check(ambience._falling.size() > 60, "maple leaves drift down")
	_check(ambience._drifting.size() >= 4, "mist drifts in the gorge and round the peak")
	_check(ambience._birds.size() >= 8, "hawks over the gorge, swallows round the eaves")
	_check(ambience._swaying.size() >= 8, "wind bells stir under the eaves")
	_check(ambience._puffs.size() >= 6, "incense smoke from the censer, smoke from the kitchen")
	_check(view.lighting.flickering.size() >= 10, "stone lanterns light the climb at night")
	_check(view.lighting.carried != null, "a soft light goes with the player at night")
	_check_perch(view,map)
	_check(map.place_player(&"waterfog.clifftop",Vector2(1290,1132)), "at the stone pavilion beside the watcher")
	await _frames(tree,6)
	_check_tiger(view)
	var gate: Node3D = view.arrows.get(&"waterfog.frontyard.north")
	_check(gate != null and gate.get_meta("direction") == Vector2.UP, "the arrow at the gate points in, north")
	var button := session.shared_ui().find_child("ViewSide", true, false) as VoxelViewSideButton
	for left: bool in [true, false]:
		_click(tree, button)
		await tree.create_timer(WorldVoxelView.VIEW_ROTATION_SECONDS + 0.05).timeout
		_check(map.place_player(&"waterfog.frontyard", Vector2(944, 800)), "onto the platform's white stone")
		await _frames(tree, 2)
		var start: Vector2 = map.player_body.global_position
		Input.action_press("move_right")
		await _frames(tree, 8)
		MapPlaces.release()
		var moved: Vector2 = map.view_ground.basis_xform(map.player_body.global_position - start)
		_check(view.left_view == left and moved.x > 4 and absf(moved.y) < 2, "D walks screen-right on the platform from the %s side" % ("left" if left else "right"))
	_check(map.place_player(&"waterfog.sroad1", Vector2(1712, 2064)), "back at the road's east end")
	await _frames(tree, 2)


func _check_tiger(view: WorldVoxelView) -> void:
	const Tiger = preload("res://presentation/voxel/actors/voxel_tiger.gd")
	var found := false
	for id: StringName in view.actors:
		var actor := view.actors[id]
		if actor.get_child_count()==0:
			continue
		var tiger := actor.get_child(0) as Tiger
		if tiger==null:
			continue
		found = true
		var before := tiger.muzzle()
		tiger.scale = Vector3.ONE
		_check(before.is_equal_approx(tiger.muzzle()),"resetting the battle pose preserves the tiger's size")
		var face := view.camera.unproject_position(tiger.muzzle())
		_check(view.pick_at(face)==id,"the projected head selects the real 天邪虎")
	_check(found,"the beast beside the watcher has its own body")


func _check_perch(view: WorldVoxelView, map: WorldMapController) -> void:
	const Magpie = preload("res://presentation/voxel/props/voxel_rail_magpie.gd")
	var air := view.geometry.ambience
	var bird: Magpie
	for candidate: Node in view.geometry.find_children("RailMagpie","Node3D",true,false):
		var cap := air.to_local((candidate as Node3D).global_position)
		if map.point_in_zone(Vector2(1072,cap.z*VoxelMapGeometry.UNIT),&"waterfog.stair1"):
			bird = candidate as Magpie
			break
	_check(bird!=null,"a bird rests on the carved railing")
	if bird==null:
		return
	var clock := air.clock
	var camera := air.camera
	var night := air.night
	var observer := air.observer
	air.camera = null
	var start := air.to_local(bird.global_position)
	# Take the middle of the stairs, not the blocked ground under the cap.
	var tread := Vector2(1072,start.z*VoxelMapGeometry.UNIT)
	_check(map.place_player(&"waterfog.stair1",tread),"walk up the centre below the perched bird")
	air.observer = map.player_body.global_position
	air.night = 1.0
	bird._process(0.0)
	_check(bird.perched,"roosting after dusk")
	air.night = 0.0
	var destination := bird.last
	bird._process(0.0)
	air.clock += 0.5*bird.duration
	bird._process(0.0)
	_check(not bird.perched and bird.position.y>bird.first.y+0.8,"the walker sends it up over the rail")
	air.clock += bird.duration
	bird._process(0.0)
	_check(bird.perched and bird.position.is_equal_approx(destination),"it lands on a different post")
	air.clock = clock
	air.camera = camera
	air.night = night
	air.observer = observer


## Up the five flights to the platform; in, up the white stone stairs to 聆啸厅 and across to
## the east side hall; down and out; the west path to 葬剑亭. Every stretch can be walked round a
## body standing in it.
func _walk(tree: SceneTree, session: WorldSessionController, mountain: WorldMapController) -> void:
	_check_passing(mountain, CLIMB)
	_check_passing(mountain, WEST)
	for zone: StringName in CLIMB.slice(1):
		_check(await MapPlaces.drive_to_zone(tree, mountain, zone), "walk up into " + String(zone))
	for zone: StringName in [&"waterfog.entrance", &"waterfog.westhall", &"waterfog.weststair", &"waterfog.west_2f", &"waterfog.forehall", &"waterfog.east_2f"]:
		var there: WorldMapController = await MapPlaces.go_to(tree, session, zone)
		_check(there != null and there.projected_view, "on foot to %s, in its voxel view" % zone)
		if there == null:
			return
		if not _seen.has(there.map_id()):
			await _check_map(tree, session, there, String(zone))
			_check_interior(there)
		if zone == &"waterfog.weststair":
			_check_passing(there, [&"waterfog.entrance", &"waterfog.westhall", &"waterfog.weststair", &"waterfog.storage", &"waterfog.servroom"])
			_check_passing(there, [&"waterfog.entrance", &"waterfog.easthall", &"waterfog.eaststair", &"waterfog.kitchen"])
			_check_passing(there, [&"waterfog.entrance", &"waterfog.guildhall"])
		if zone == &"waterfog.east_2f":
			_check_passing(there, [&"waterfog.west_2f", &"waterfog.forehall", &"waterfog.east_2f"])
	var back: WorldMapController = await MapPlaces.go_to(tree, session, &"waterfog.frontyard")
	_check(back != null and back.map_id() == &"waterfog.mountain", "down the east stairs and out of the gate")
	if back == null:
		return
	for zone: StringName in WEST.slice(1):
		_check(await MapPlaces.drive_to_zone(tree, back, zone), "the west path into " + String(zone))
	_check(await MapPlaces.take_passage(tree, back, &"waterfog.swordtomb.south"), "south from 葬剑亭 to the bare 虹台")
	await MapPlaces.until_built(tree, session)
	var terrace := session.active_map() as WorldMapController
	if terrace == null or terrace.map_id() != &"waterfog.terrace":
		return
	await _check_map(tree, session, terrace, "虹台")
	var bare := 0
	var raised := 0
	for entry: Dictionary in _view_of(terrace).geometry.staged_props:
		var look: Dictionary = entry["look"]
		if look.get("kind") == "flag_seat" and (entry["node"] as Node3D).visible:
			if look.has("cloth"):
				raised += 1
			else:
				bare += 1
	_check(bare == 9 and raised == 0, "nine bare poles and no faction cloth before the assembly")


## What the hall shows inside: the three gateways and the board too wild to read, the black
## chair, the long bed and the kang, the camellias beyond the railings; upstairs the five stones,
## the drops into the tall side halls and the shut door to 春秋水色斋.
func _check_interior(map: WorldMapController) -> void:
	const Chimes = preload("res://presentation/voxel/props/voxel_chimes.gd")
	var view := _view_of(map)
	var kinds := _kinds(view)
	_check(view.layout.get("detailed_people", false), "the hall uses detailed figures")
	_check("cloud_sea" in kinds and "far_peak" in kinds, "the valleys continue past the railings")
	_check(view.geometry.find_child("RailMagpie", true, false) != null, "a magpie can fly between the rail posts")
	var bells := 0
	for node: Node in view.geometry.find_children("*", "MultiMeshInstance3D", true, false):
		if node is Chimes.Strand:
			bells += (node as Chimes.Strand).multimesh.instance_count
	_check(bells > 0, "wind bells hang from the eaves")
	var rain := VoxelWeather.new()
	rain.open_air = view.geometry.open_air
	if map.map_id() == &"waterfog.pavilion":
		_check(view.geometry.open_air.size() == 3, "rain reaches both light wells and the kitchen court")
		for zone: StringName in [&"waterfog.entrance", &"waterfog.guildhall", &"waterfog.kitchen"]:
			_check(rain._sheltered(VoxelMapGeometry.point(map.physical_zone(zone).global_rect().get_center())),
				"the carpet and stove stay dry at %s" % zone)
		var crests: Array[String] = []
		var scrawl: bool = false
		var steamer := false
		for node: Node in map.get_node("Furnishings").get_children():
			var look: Dictionary = node.get_meta("look")
			if look["kind"] == "cauldron":
				steamer = look.get("firebox", false) and look.get("steamer", false)
			if look["kind"] == "gate_frame":
				crests.append(String(look.get("crest", "")))
				scrawl = scrawl or (look.get("plaque", {}) as Dictionary).get("scrawl", false)
		_check(steamer, "the steaming basket sits on the great eastern stove (kitchen.c)")
		_check(crests.size() == 6 and crests.count("tiles") == 2 and crests.count("fret") == 2
				and crests.count("wing") == 2 and scrawl, "entrance.c: three paired gates, with the scrawled plaque")
		for kind: String in ["grand_chair", "long_bed", "kang", "camellia_bed", "balustrade", "firewood", "cauldron", "sign", "stairs", "column"]:
			_check(kind in kinds, "the ground floor has its %s" % kind)
	else:
		var courts := view.geometry.open_air
		var hall := map.physical_zone(&"waterfog.forehall").global_rect().get_center()
		_check(courts.size() == 1 and rain._sheltered(VoxelMapGeometry.point(hall))
				and not rain._sheltered(VoxelMapGeometry.point(courts[0].get_center() * VoxelMapGeometry.UNIT)),
			"only the white southern terrace takes rain, the hall shares its zone but stays dry")
		var channels := 0
		for node: Node in map.get_node("Furnishings").get_children():
			var look: Dictionary = node.get_meta("look")
			if look["kind"] == "strange_stone" and look.has("channel") and look.get("occludes", false):
				channels += 1
		_check(kinds.count("strange_stone") == 5 and channels == 5,
			"聆啸厅's five wind-worn stones reveal a walker behind them (forehall.c)")
		for kind: String in ["drop", "balustrade", "closed_door", "column", "stairwell"]:
			_check(kind in kinds, "the upper floor has its %s" % kind)
	rain.free()


## Each stretch of the way between neighbouring rooms, with a body standing anywhere on it, can
## still be walked round, never touching it (a 5-cell square about the body is solid).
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
	await _check_access_and_saves(tree, session, map, view)


## On the 2D map the voxel view never changes: every room has a way to it from where the
## player stands, every NPC a spot within interaction reach on that way, and day, night, the view
## side and the animations leave the save (and gameplay RNG) as they were.
func _check_access_and_saves(tree: SceneTree, session: WorldSessionController, map: WorldMapController, view: WorldVoxelView) -> void:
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
		if body == null or not npc.exists_in_map:
			continue
		var reach: float = WorldMapSelection.NEARBY_REACH
		var at: Vector2 = MapPlaces.spot(map, npc.world_location().zone_id, body.global_position, reach)
		if not at.is_finite() or at.distance_to(body.global_position) > reach or MapRoute.path(map, start, at).is_empty():
			out_of_reach.append(String(npc.spawn_point_id))
	_check(out_of_reach.is_empty(), "every NPC of %s can be walked up to within reach: %s" % [map.map_id(), out_of_reach])
	session.set_process(false)
	var saved: String = GameSaveJsonCodec.encode(Work.capture(session)).text
	for left: bool in [true, false]:
		view.set_view_side(left, true)
		for night: bool in [true, false]:
			view.set_night(night, true)
			view._process(0.1)
	_check(GameSaveJsonCodec.encode(Work.capture(session)).text == saved, "%s: light, view side, mist, leaves and bells leave the save and RNG unchanged" % map.map_id())
	session.set_process(true)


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
