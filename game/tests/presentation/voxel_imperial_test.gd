extends RefCounted

## 第九章 A in the fixed-angle voxel view: inside the 午门 — the walled courts behind the 铁门, red walls
## under gold coping, the 御道 through them, the 金水河 under its five marble bridges and the bronze
## lions, the 太和门 on its terrace with its guards; the 太和殿 square — the 御道, the rows of bronze
## vats, the sundial, the tortoise, the hall on its three marble tiers beyond the north wall; the
## 太和殿 — the files of dragon pillars, the seven-step dais; and 相国府 in 京师, plain and swept, its
## cabbages and its hen. Red, gold and white for the 皇城, set against the city's grey. The 2D maps decide
## every way through.
const Person = preload("res://presentation/voxel/actors/voxel_person.gd")
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const Still := preload("res://tests/runtime/snow_south_road_test.gd")
const Existing := preload("res://tests/presentation/voxel_gameplay_test.gd")
const SCENES: Array[String] = ["imperial/imperial_meridian", "imperial/imperial_square", "imperial/imperial_throne_hall", "city/city_xiangguo", "imperial/imperial_guard_camp", "imperial/imperial_lanes", "imperial/imperial_garden", "imperial/imperial_cold_palace", "imperial/imperial_well_tunnel", "imperial/imperial_yangxin_hall"]
const MAPS: Array[StringName] = [&"imperial.meridian", &"imperial.court_square", &"imperial.taihe_hall", &"city.xiangguo", &"imperial.guard_camp", &"imperial.lanes", &"imperial.yuhua_garden", &"imperial.cold_palace", &"imperial.well_tunnel", &"imperial.yangxin_hall"]
## Maps that are no rooms: no lived-in life expected.
const NO_ROOMS: Array[StringName] = [&"imperial.meridian", &"imperial.court_square", &"imperial.lanes", &"imperial.yuhua_garden", &"imperial.well_tunnel"]
## Where a test may put the player on each map (TEST-ONLY).
const ENTRIES: Dictionary[StringName, Array] = {
	&"imperial.meridian": [&"imperial.gate_court", &"imperial.gate_court.wumen_arrival"],
	&"imperial.court_square": [&"imperial.square", &"imperial.square.gate_arrival"],
	&"imperial.taihe_hall": [&"imperial.throne_hall", &"imperial.throne_hall.square_entry"],
	&"city.xiangguo": [&"city.xiangguo_yard", &"city.xiangguo_yard.gate_arrival"],
	&"imperial.guard_camp": [&"imperial.guard_yard", &"imperial.guard_yard.gate_arrival"],
	&"imperial.lanes": [&"imperial.lanes_south", &"imperial.lanes_south.square_arrival"],
	&"imperial.yuhua_garden": [&"imperial.garden", &"imperial.garden.lanes_arrival"],
	&"imperial.cold_palace": [&"imperial.cold_yard", &"imperial.cold_yard.garden_arrival"],
	&"imperial.well_tunnel": [&"imperial.well_bottom", &"imperial.well_bottom.well_arrival"],
	&"imperial.yangxin_hall": [&"imperial.yangxin_yard", &"imperial.yangxin_yard.gate_arrival"]}
var assertions: int = 0
var failures: Array[String] = []
var _seen: Dictionary[StringName, bool] = {}


func run_all(tree: SceneTree) -> Dictionary:
	var furnishings := Existing.new()
	for scene: String in SCENES:
		furnishings._check_furnishings(load("res://scenes/world/%s.tscn" % scene) as PackedScene, scene)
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
		var kinds: Array[String] = _kinds(_view_of(map))
		match map_id:
			&"imperial.meridian":
				_check_bridge_court(_view_of(map))
				_check(kinds.count("stone_lion") == 2 and kinds.count("bronze_vat") == 4 and kinds.count("canal") == 6 and kinds.count("marble_bridge") == 5 and kinds.count("lantern_post") == 4, "inside the 午门: the bronze lions, the vats, the 金水河 in six stretches, five marble bridges, four palace lanterns: %s" % [kinds])
				_check(_terrace_tiers(_view_of(map)) == [1], "the 太和门 stands on its terrace beyond the court's north wall")
			&"imperial.court_square":
				_check(kinds.count("bronze_vat") == 20 and "sundial" in kinds and "bronze_tortoise" in kinds, "the square: the rows of bronze vats, the sundial, the tortoise: %s" % [kinds])
				_check_vat_flight(_view_of(map))
				_check(_terrace_tiers(_view_of(map)) == [3], "the 太和殿 stands on three marble tiers beyond the square's north wall")
				# The maples on the beds outside the walls give way before the walker: each is
				# kept as the trees set down by hand are, for whoever asks what its leaves
				# stand before (the battle's lens).
				var maples: int = 0
				var kept: int = 0
				for occluder: Dictionary in _view_of(map).geometry.occluders:
					var node: Node3D = occluder["node"]
					if node.get_parent() == _view_of(map).geometry and VoxelCrown.drum(node).size.x > 0.0:
						maples += 1
						kept += int(node in _view_of(map).geometry.crowned)
				_check(maples >= 4 and kept == maples, "the maples on the beds outside the square are kept with the map's trees (%d of %d)" % [kept, maples])
			&"imperial.taihe_hall":
				_check(kinds.count("dragon_pillar") == 12 and "throne_dais" in kinds, "the 太和殿: 十几根金漆的柱子 and the seven-step dais")
				_check_hall_finish(_view_of(map))
			&"city.xiangguo":
				_check("herb_bed" in kinds and "writing_desk" in kinds and "bedding" in kinds, "相国府: cabbages, the desk, the couch")
			&"imperial.lanes":
				_check(kinds.count("gate_cheek") == 10 and kinds.count("red_door") == 5 and kinds.count("wall_lantern") == 13 and kinds.count("bronze_vat") == 6 and kinds.count("gateway") == 2 and kinds.count("lantern_post") == 2, "the 西长街: five side gates between their cheeks, the lanterns on their hooks, the cracked vats and the 养心门's two, the 垂花门 and the 养心门: %s" % [kinds])
				_check(_view_of(map).geometry.find_children("CandleMoth","Node3D",true,false).size()==2, "two intact lanterns shelter moths")
				var geometry: VoxelMapGeometry = _view_of(map).geometry
				for left: bool in [true, false]:
					geometry.set_view_side(left)
					var lit: int = 0
					var dark_hooks: int = 0
					for hung: Dictionary in geometry.mounted_props:
						if hung.has("light") and (hung["light"] as Node3D).is_visible_in_tree() and (hung["light"] as Node3D).get_child_count() == 1:
							lit += 1
							dark_hooks += 0 if (hung["node"] as Node3D).visible else 1
					_check(lit == 6 and dark_hooks > 0, "the lit lanterns of a wall cut away (%s view) leave their pools on the ground, where the watch sees further: %d lit, %d without their hooks" % ["left" if left else "right", lit, dark_hooks])
			&"imperial.yuhua_garden":
				_check_garden(_view_of(map))
				_check(kinds.count("rockery") == 8 and kinds.count("tree") == 8 and kinds.count("lantern_post") == 2 and "wisteria_trellis" in kinds and kinds.count("post") == 8 and kinds.count("camellia_bed") == 2 and "incense_burner" in kinds, "the 御花园: the Taihu rocks, the old cypresses, the trellis on its posts, the peony terraces, the burner, two lanterns: %s" % [kinds])
				_check(_view_of(map).layout.get("buildings", []).size() == 1, "the small hall stands beyond the garden's north wall")
			&"imperial.cold_palace":
				_check_sewing_room(_view_of(map),kinds)
			&"imperial.well_tunnel":
				_check_tunnel(_view_of(map),kinds)
			&"imperial.yangxin_hall":
				_check("grand_chair" in kinds and "chest_stack" in kinds and kinds.count("writing_desk") == 2, "the 养心殿: the throne, the memorials, the 御案 and the camphor chest")
			&"imperial.guard_camp":
				_check(kinds.count("training_post") == 2 and "weapon_rack" in kinds, "the 侍卫营: the posts and the racks")
	var missing: Array[StringName] = []
	for map_id: StringName in MAPS:
		if not _seen.has(map_id):
			missing.append(map_id)
	_check(missing.is_empty(), "every map of 第九章 A was seen in the voxel view: missing %s" % [missing])
	session.free()
	await _frames(tree, 2)
	return {"assertions": assertions, "failures": failures}


func _check_garden(view: WorldVoxelView) -> void:
	var crowns := view.geometry.find_children("CypressCrown","MeshInstance3D",true,false)
	var revealed := 0
	for mesh: MeshInstance3D in crowns:
		if view.occlusion.surfaces.any(func(entry: Dictionary) -> bool: return entry["node"]==mesh):
			revealed += 1
	_check(revealed==8, "all eight cypresses give way over a walker: %d" % revealed)
	var cover := 0
	for look: Dictionary in _looks(view.map):
		if look.get("cover",false) and look.get("occludes",false):
			cover += 1
	_check(cover==16, "the eight trees and eight rocks hide one from the watch but open to the camera")
	var actors: Dictionary = view.layout["actors"]
	var maid := Person.new()
	maid.configure(PersonLooks.resolve(actors,"native.npc.palace_maid"))
	view.add_child(maid)
	var twig := maid.find_child("FallenTwig",true,false) as Node3D
	for i: int in 58:
		maid._process(1.0/60.0)
	_check(twig!=null and twig.visible and twig.position.y < 0.16 and maid.torso.rotation.x>0.85,
		"when she bends down the twig is still on the ground")
	for i: int in 54:
		maid._process(1.0/60.0)
	_check(twig!=null and twig.visible and twig.position.y>0.5, "the hand carries the twig across to the basket")
	for i: int in 53:
		maid._process(1.0/60.0)
	_check(twig!=null and not twig.visible and is_zero_approx(maid.torso.rotation.x), "she puts it away and straightens")
	maid.free()
	var patrol := Person.new()
	patrol.configure(PersonLooks.resolve(actors,"native.npc.night_guard_garden"))
	view.add_child(patrol)
	patrol.walking = true
	patrol._process(0.1)
	var lamp := patrol.find_child("HandLamp",true,false) as Node3D
	_check(lamp!=null and lamp.visible and lamp.find_children("*","OmniLight3D",true,false).size()==1,
		"the watchman's light goes with his hand")
	patrol.fighting = true
	patrol._process(0.1)
	_check(lamp!=null and not lamp.visible, "the lamp is put away in a fight")
	patrol.free()


func _check_tunnel(view: WorldVoxelView, kinds: Array[String]) -> void:
	const Mouse = preload("res://presentation/voxel/props/voxel_field_mouse.gd")
	const Seep = preload("res://presentation/voxel/props/voxel_seep.gd")
	const Moth = preload("res://presentation/voxel/props/voxel_candle_moth.gd")
	var scene := view.geometry
	for entrance: Array in [[&"imperial.well_bottom.up","Rungs"], [&"imperial.cellar_end.up","CappedSteps"]]:
		var way: StringName = entrance[0]
		var passage: WorldPassageArea2D = view.entrances[way]["passage"]
		var origin := VoxelMapGeometry.point(view.map.to_local(passage.global_rect().get_center()))
		var prop := scene.find_child(entrance[1],true,false) as Node3D
		_check(prop != null and prop.position.is_equal_approx(origin), "the stairs are at their own 2D landing: %s" % way)
	_check("broken_bucket" in kinds and kinds.count("fallen_bricks") == 2 and kinds.has("torn_cord"),
		"the rotten bucket, both piles of broken bricks and the torn cord")
	_check(scene.find_child("Wick",true,false) != null, "one of the candle ends is still alight")
	var moth := scene.find_child("CandleMoth",true,false) as Moth
	_check(moth != null, "a moth rests beside the candle")
	if moth != null:
		var air := scene.ambience
		var observer := air.observer
		var now := air.clock
		var perch := air.to_local(moth.global_position)
		air.observer = Vector2(perch.x,perch.z) * VoxelMapGeometry.UNIT
		for i: int in 16:
			air.clock += 0.05
			moth._process(0.05)
		_check(moth._body.position.y > 0.4, "the moth rises when the player comes close")
		for i: int in 70:
			air.clock += 0.05
			moth._process(0.05)
		_check(moth._body.position.is_zero_approx(), "the moth settles even if the player lingers")
		air.clock = now
		air.observer = observer
	var seep := scene.find_child("Seep",true,false) as Seep
	_check(seep != null, "water seeps through the brickwork")
	if seep != null:
		var drops := (seep.get_child(0) as MultiMeshInstance3D).multimesh
		var least := drops.instance_count
		var most := 0
		for i: int in 120:
			seep._process(0.05)
			least = mini(least, drops.visible_instance_count)
			most = maxi(most, drops.visible_instance_count)
		_check(least > 0 and most > least, "the splash subsides, leaving the damp bricks")
		seep._age = seep._impact + Seep.SPREAD
		seep._process(0.0)
		_check(drops.visible_instance_count > least, "wet stone catches light after the spray has fallen")
		seep._process(Seep.GLINT - Seep.SPREAD + 0.01)
		_check(drops.visible_instance_count == least, "the brief glints disappear before the next drop")
	var mouse := scene.find_child("FieldMouse",true,false) as Mouse
	_check(mouse != null, "the rubble shelters a mouse")
	if mouse != null:
		var air := scene.ambience
		var observer := air.observer
		var now := air.clock
		var site := air.to_local(mouse.to_global(mouse._forage))
		air.observer = Vector2(site.x,site.z) * VoxelMapGeometry.UNIT
		for i: int in 25:
			air.clock += 0.06
			mouse._process(0.06)
		_check(not mouse._body.visible, "a footstep sends the mouse into the bricks")
		air.observer = Vector2(1024,1024)
		for i: int in 90:
			air.clock += 0.06
			mouse._process(0.06)
		_check(mouse._body.visible and mouse._along == 1.0, "it forages again only once the way is clear")
		air.observer = observer
		air.clock = now


func _check_sewing_room(view: WorldVoxelView, kinds: Array[String]) -> void:
	var scene := view.geometry
	var way: StringName = &"imperial.cold_yard.down"
	var opening := (view.entrances[way]["passage"] as WorldPassageArea2D).global_rect()
	var clear := true
	for cell: Vector2i in VoxelMapGeometry.cells_within(opening):
		if not scene.ground_kind(Vector2(cell)).is_empty():
			clear = false
	_check(clear and kinds.count("dry_shaft") == 1 and not scene.ground_kind(opening.get_center()+Vector2.RIGHT*48).is_empty(),
		"the mouth cuts all the stairs out of the paving and leaves ground at the landing")
	var mouth := VoxelMapGeometry.point(opening.get_center())
	_check(is_nan(scene._leaf_lands(mouth)) and is_finite(scene._leaf_lands(mouth + Vector3.RIGHT * 1.5)),
		"falling leaves settle on the path but do not float over the well")
	view._bob_arrows(0.0)
	_check((view.arrows[way] as Node3D).position.y > 1.6, "the exit arrow clears the broken windlass and the rungs")
	_check(scene.find_child("LoosePaper",true,false) != null and kinds.has("gallery_eaves"),
		"loose paper in the casements beneath the tiled eaves")
	var lamp := scene.find_child("OilLamp",true,false) as OmniLight3D
	_check(kinds.count("embroidery_frame") == 1 and lamp != null and lamp.get_meta("night_energy") > lamp.get_meta("day_energy"),
		"at night the oil lamp lights the unfinished embroidery")
	var woman := Person.new()
	woman.configure(PersonLooks.resolve(view.layout["actors"],"native.npc.zhong_momo"))
	var life := NpcLifeBook.entry(&"native.npc.zhong_momo")
	woman.activity(life.gesture,life.pose)
	view.add_child(woman)
	var work := woman.find_child("Needlework",true,false) as Node3D
	var needle := woman.find_child("Needle",true,false) as Node3D
	var silk := woman.find_child("SilkThread",true,false) as Node3D
	woman.clock = 0.0
	woman._process(0.01)
	_check(work != null and work.visible and needle != null and silk != null, "the seated figure holds her needle and thread")
	if needle != null and silk != null:
		var low := needle.position.y
		var slack := silk.transform.basis.z.length()
		woman.clock = 0.93
		woman._process(0.01)
		_check(needle.position.y > low + 0.18 and silk.transform.basis.z.length() > slack,
			"the silk draws out as the sewing hand rises")
	woman.fighting = true
	woman._process(0.1)
	_check(work != null and not work.visible, "the sewing pose gives way to combat")
	woman.free()


func _check_vat_flight(view: WorldVoxelView) -> void:
	const Magpie = preload("res://presentation/voxel/props/voxel_rail_magpie.gd")
	var birds := view.geometry.find_children("RailMagpie","Node3D",true,false)
	_check(birds.size()==2, "two birds use the paired rims in the square")
	if birds.is_empty():
		return
	var air := view.geometry.ambience
	var bird := birds[0] as Magpie
	var other := bird.last
	var old_time := air.clock
	var old_night := air.night
	var old_observer := air.observer
	var old_camera := air.camera
	air.camera = null
	air.night = 0.0
	air.clock += 8.0
	var here := air.to_local(bird.global_position)
	air.observer = Vector2(here.x,here.z)*VoxelMapGeometry.UNIT
	bird._process(0.0)
	_check(not bird.perched and other.distance_to(bird.first)>3.2, "a walker by the first vat flushes the bird to a different vat")
	air.clock += bird.duration+0.1
	bird._process(0.0)
	_check(bird.perched and bird.position.is_equal_approx(other), "the bird lands on the opposite lip")
	air.camera = old_camera
	air.clock = old_time
	air.night = old_night
	air.observer = old_observer


func _check_bridge_court(view: WorldVoxelView) -> void:
	const Nest = preload("res://presentation/voxel/props/voxel_nest_flight.gd")
	var geometry := view.geometry
	_check(view._wash != null and view._wash._outdoor and geometry.indoor,
		"金水桥 takes open-air colour without changing the courtyard's roof and weather rules")
	var nest := geometry.find_child("SwallowNest",true,false) as Nest
	_check(nest!=null and geometry.find_children("CurrentSurface","MeshInstance3D",true,false).size()==6,
		"the swallow has a home above the gate and six stretches of running water")
	if nest==null:
		return
	var air := geometry.ambience
	var old_time := air.clock
	var old_night := air.night
	air.night = 0.0
	# Step just beyond take-off, then to the turn above the nearest channel.
	air.clock = nest.launch+0.05
	nest._process(0.0)
	_check(nest.skimming and nest.pool!=null, "first flight finds the water by the bridge")
	if nest.pool!=null:
		var reach := nest.reach
		nest.reach = 4.6
		for t: float in [0.46,0.54]:
			var crossing := nest.to_global(nest._path(t))
			_check(crossing.y>1.18, "a wide turn clears the stone rail on both sides of the dip")
		nest.reach = reach
	air.clock = nest.launch+nest.duration*0.51
	nest._process(0.0)
	_check(nest.pool!=null and nest.pool.last_touch==air.clock and not nest.skimming, "the passing wing stirs the water once")
	air.night = 1.0
	air.clock += 24.0
	nest._process(0.0)
	air.clock += 18.0
	nest._process(0.0)
	_check(nest.duration==0.0, "the swallow returns and stays in after dusk")
	air.clock = old_time
	air.night = old_night


## 剧情总纲 §6 皇城卡 红墙金瓦: the 皇城's walls are the city's vermilion, not its grey; its light has its own
## five frames, a deep blue night for the lanterns.
func _check_own_colours() -> void:
	var court: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/imperial/voxel/meridian.json"))
	var red := Color(String(court["wall_looks"][0]["colors"][0]))
	_check(red.r > 0.55 and red.r > red.g * 2.0, "the 皇城's walls are red: %s" % red.to_html(false))
	var light: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/imperial/voxel/light.json"))
	var frames: int = 0
	for key: String in ["sky", "ambient", "sun"]:
		frames += (light["outdoor"][key] as Dictionary).size()
	_check(frames == 15 and Color(String(light["outdoor"]["sky"]["night"])).b > Color(String(light["outdoor"]["sky"]["night"])).r and (light["outdoor"] as Dictionary).has("overcast"), "the region's light: five frames, a cold night, its own overcast")


func _check_map(tree: SceneTree, session: WorldSessionController, map: WorldMapController, place: String) -> void:
	_seen[map.map_id()] = true
	var view: WorldVoxelView = _view_of(map)
	_check(map.projected_view and view.camera.current, "%s uses its voxel view" % place)
	if view.layout.get("courtyard", false):
		_check_court_finish(view, place)
		for area: Dictionary in view.lighting.profile.get("areas", []):
			_check(float(area.get("fade", 0)) > 0.0, "%s blends light at the threshold" % place)
		for prop: Dictionary in view.layout.get("props", []):
			if prop["kind"] == "light_shaft" and absf(float(prop.get("rotation", 0))) > 45.0:
				_check(int(prop.get("rays", 4)) == 0, "%s has no floating beams when the wall is cut away" % place)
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


## The tiers of each terrace a map's buildings stand on (a building's `platform`).
func _terrace_tiers(view: WorldVoxelView) -> Array[int]:
	var tiers: Array[int] = []
	for building: Dictionary in view.layout.get("buildings", []):
		if building.has("platform"):
			tiers.append(int(building["platform"]["tiers"]))
	return tiers


func _check_court_finish(view: WorldVoxelView, place: String) -> void:
	var geometry := view.geometry
	var finish := geometry.shapes.room_wash
	_check(view._wash != null and geometry.landscape_wash and finish != null and finish.wear > 0.0,
		"%s combines daylight on the court with wear on the walls and furnishings" % place)
	if finish == null:
		return
	if view.map.map_id() not in [&"imperial.cold_palace", &"imperial.guard_camp"]:
		_check(finish.wear <= 0.35, "%s keeps its swept finish" % place)
	var paving := geometry.shapes.ground_material as ShaderMaterial
	_check(geometry.wet != null and paving == geometry.wet.material and paving.shader == VoxelWetGround.STONE
		and paving.get_shader_parameter("wash"), "%s retains its worn paving under the matte finish" % place)
	_check(paving != null and finish.contact != null and paving.get_shader_parameter("floor_contact") == finish.contact
		and is_equal_approx(paving.get_shader_parameter("room_wear"), finish.wear),
		"%s carries the wall and furniture shadows onto the paving" % place)


func _check_hall_finish(view: WorldVoxelView) -> void:
	var finish := view.geometry.shapes.room_wash
	_check(finish != null and finish.wear < 0.2, "the throne room is looked after")
	if finish == null:
		return
	var floor_look := view.geometry.shapes.ground_material as ShaderMaterial
	_check(floor_look != null and is_equal_approx(floor_look.get_shader_parameter("room_wear"), finish.wear)
		and floor_look.get_shader_parameter("floor_contact") == finish.contact, "swept stone keeps the furniture shadows")
	for wall: ShaderMaterial in [finish.low, view.occlusion._surface(finish.high, VoxelOcclusion.PLAIN),
			view.occlusion._surface(finish.high, VoxelOcclusion.SHADER)]:
		_check(is_equal_approx(wall.get_shader_parameter("room_wear"), finish.wear),
			"full, cut-away and see-through walls keep the same finish")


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
