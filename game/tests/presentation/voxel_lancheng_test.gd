extends RefCounted

## 第十章 A in the fixed-angle voxel view: the 寻风地带 — the 幻影道's polished yellow walls and the
## incense mist on its floor; the high field of wind-worn white pillars, waist-high grass and mist in
## streaks; three sheltered hollows; the 逆灵宫's black altar and banners; the 兵部's dead camp. Warm white
## stone, never a flat grey; the grass and the mist lean with the map's guiding wind (WorldMapWinds), and
## still in the calm. The 2D map decides every way through; the view changes nothing in the save.
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const Still := preload("res://tests/runtime/snow_south_road_test.gd")
const Existing := preload("res://tests/presentation/voxel_gameplay_test.gd")
const Imperial := preload("res://tests/presentation/voxel_imperial_test.gd")
const Chimes := preload("res://presentation/voxel/props/voxel_chimes.gd")
const SCENES: Array[String] = ["lancheng/lancheng_wilds", "canyon/canyon_bamboo", "lancheng/lancheng_street", "lancheng/lancheng_pavilion", "lancheng/lancheng_terrace"]
var assertions: int = 0
var failures: Array[String] = []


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
	var state: CharacterState = session.player_runtime().state
	state.marks["皇城一章"] = 1 # TEST-ONLY: the diviners on their altar
	state.marks["风眼在北"] = 1 # TEST-ONLY: the north route blowing
	var map: WorldMapController = MapPlaces.enter(session, &"lancheng.stone_field", &"lancheng.wind.fork") # TEST-ONLY
	await _frames(tree, 4)
	_check(map != null and map.projected_view, "the 寻风地带 in its voxel view")
	if map != null:
		var shared := Imperial.new()
		var view: WorldVoxelView = map.get_node("MapView") as WorldVoxelView
		# The 皇城 suite's checks, but for a wild map (no rooms to be lived in: 野外, as its NO_ROOMS).
		_check(map.projected_view and view.camera.current, "the 寻风地带 uses its voxel view")
		_check(view.geometry.unknown_kinds.is_empty(), "every prop kind is drawn: %s" % [view.geometry.unknown_kinds])
		_check(view.geometry.find_children("*", "OmniLight3D", true, false).size() > 0, "a light for the night (the 迷香, the altar's ember, the moon in the hollow)")
		_check_wilds_glows(view)
		var passages: int = 0
		for node: Node in map.find_children("*", "Area2D", true, false):
			if node is WorldPassageArea2D:
				passages += 1
		_check(view.arrows.size() == view.entrances.size() + map.doors_by_id.size() and view.entrances.size() == passages, "every way out has its bobbing arrow")
		await shared._check_access_and_saves(tree, session, map, view)
		assertions += shared.assertions
		failures.append_array(shared.failures)
		var kinds: Array[String] = shared._kinds(view)
		_check(kinds.count("standing_rock") >= 12 and kinds.count("lean_to") == 3 and kinds.count("banner") == 3 and kinds.count("trail") == 4, "the pillars, the dead camp's three tents, the altar's banners and the fallen flag, four trails: %s" % [kinds])
		_check("frozen_scout" in kinds and "cold_stove" in kinds, "the scout and the cold pot remain at the dead camp")
		var air := view.geometry.ambience
		_check(kinds.count("polished_seam") == 2 and air.walker_materials.size() >= 2, "both gold walls take the walker's shadow")
		var strips := air._flags.filter(func(flag: Dictionary) -> bool: return flag["guided"])
		_check(strips.size() >= 4, "the tent's strips can flap along the guiding wind")
		# The grass and the mist lean with the wind; still in the calm.
		map.winds.wind().veer_percent = 0 # TEST-ONLY: steady gusts (restored below)
		map.winds.tick(0.1)
		var chaff := air._chaff
		var airborne := false
		for frame: int in 40:
			view._process(0.05)
			if chaff != null and not chaff._seeds.is_empty():
				airborne = true
		_check(airborne, "gusts shake seeds out of the meadow")
		var shown: Vector2 = view.geometry.ambience.guiding_wind
		_check(shown.length() > 0.5 and shown.dot(map.winds.vector()) > 0.8, "the mist follows the wind: %s (rule %s)" % [shown, map.winds.vector()])
		var gust_dir: Vector2 = view.geometry.foliage.material.get_shader_parameter("gust_dir")
		_check(gust_dir.dot(map.winds.vector()) > 0.8, "the grass leans along it: %s" % gust_dir)
		map.runtime_player_body().global_position = map.resolve_spawn_marker(&"lancheng.wind.north_calm").global_position # TEST-ONLY: in the calm
		map.winds.tick(map.winds.wind().gust_ms / 1000.0)
		for frame: int in 80:
			view._process(0.05)
		_check(view.geometry.ambience.guiding_wind.length() < 0.1 and float(view.geometry.foliage.material.get_shader_parameter("gust")) < 0.2, "still in the calm: the grass stands up")
		_check(chaff != null and chaff._seeds.is_empty(), "in a lull all airborne seeds settle")
		map.winds.wind().veer_percent = 15
	# 第十章 B: the 白石街 and the 风铃阁; C: the 云台.
	for entry: Array in [[&"lancheng.white_gate", &"lancheng.white_gate.arrival"], [&"lancheng.bell_hall", &"lancheng.bell_hall.street_arrival"], [&"lancheng.deck", &"lancheng.deck.stair_arrival"]]:
		var town: WorldMapController = MapPlaces.enter(session, entry[0], entry[1]) # TEST-ONLY
		await _frames(tree, 4)
		if town == null:
			_check(false, "%s in its voxel view" % entry[0])
			continue
		var shared := Imperial.new()
		var view: WorldVoxelView = town.get_node("MapView") as WorldVoxelView
		var place: String = String(town.map_id())
		_check(town.projected_view and view.camera.current, "%s uses its voxel view" % place)
		_check(view.geometry.unknown_kinds.is_empty(), "every prop kind in %s is drawn: %s" % [place, view.geometry.unknown_kinds])
		_check(view.geometry.find_children("*", "OmniLight3D", true, false).size() > 0, "%s has a light for the night" % place)
		var passages: int = 0
		for node: Node in town.find_children("*", "Area2D", true, false):
			if node is WorldPassageArea2D:
				passages += 1
		_check(view.arrows.size() == view.entrances.size() + town.doors_by_id.size() and view.entrances.size() == passages, "every way out of %s has its bobbing arrow" % place)
		await shared._check_access_and_saves(tree, session, town, view)
		assertions += shared.assertions
		failures.append_array(shared.failures)
		var kinds: Array[String] = shared._kinds(view)
		var air: VoxelAmbience = view.geometry.ambience
		var travel: Vector2 = air._travel
		await _frames(tree, 3)
		_check(not air._veils.is_empty() and not air._travel.is_equal_approx(travel), "%s moves above the clouds" % place)
		var count := 0
		for node: Node in view.geometry.find_children("*", "MultiMeshInstance3D", true, false):
			if node is Chimes.Strand:
				count += (node as Chimes.Strand).multimesh.instance_count
		_check(count > 0, "bells on the cords in %s" % place)
		if town.map_id() == &"lancheng.street":
			_check(count>150 and view.geometry.find_children("SweptSlate*", "MeshInstance3D", true, false).is_empty(), "the street and both gallery courses carry working chimes on solid eaves: %d" % count)
			_check(view.layout.get("buildings", []).size() == 10 and "gate_frame" in kinds and kinds.count("lantern_string") >= 6 and "anvil" in kinds and "well" in kinds, "the 白石街: ten buildings (the 风铃阁's front among them), the 白石门's arch, bells strung across, the anvil, the 萧家 well: %s" % [kinds])
			var smoke: Array = view.layout.get("buildings", []).filter(func(building: Dictionary) -> bool: return building.get("chimney", false) or building.get("smoke", false))
			_check(smoke.is_empty(), "不食人间烟火: no chimney, no smoke on any roof")
		elif town.map_id() == &"lancheng.terrace":
			_check(kinds.count("whirl") == 2 and kinds.count("cloud_sea") == 5 and kinds.count("far_peak") >= 3 and kinds.count("stone_lantern") == 4, "the 云台: the whirl with 旋芒 and its calm ring (one staged off), cloud below and on every side, far peaks, the lanterns: %s" % [kinds])
			_check(air._drifting.size() >= 3 and air._gulls.size() == 3, "receding peaks and three cranes")
			for prop: Dictionary in view.layout["props"]:
				if prop["kind"] == "lantern_string":
					var posts: Array = prop.get("posts", [])
					_check(posts.size() == 2 and view.geometry.fixtures.ties.has(posts[0]) and view.geometry.fixtures.ties.has(posts[1]), "both ends tied to the actual lanterns")
			var spinning: Array = view.geometry.ambience.get("_spinning")
			_check(spinning.size() == 2, "the whirl and the sword in it turn: %d" % spinning.size())
			_check_whirl_light(view)
		else:
			var rooms: Dictionary = town.get_node("RoomLife").get_meta("rooms", {}) if town.has_node("RoomLife") else {}
			_check(not rooms.is_empty(), "the 风铃阁 says what its rooms are used for")
			_check(count > 120 and "bookcase" in kinds, "a canopy of chimes and the quiet room's books")
			var lit_or_dark := 0
			for entry_state: Dictionary in view.geometry.staged_props:
				if entry_state["look"]["kind"] == "temple_bell" and entry_state["node"].visible:
					lit_or_dark += 1
			_check(lit_or_dark == 10, "one visible bell per trust mark")
			_check(kinds.count("temple_bell") == 20 and kinds.count("lantern_string") == 4, "the 十铃架 (each bell dark and bright) and the strings of small bells: %s" % [kinds])
	session.free()
	await _frames(tree, 2)
	return {"assertions": assertions, "failures": failures}


func _check_wilds_glows(view: WorldVoxelView) -> void:
	var fills := 0
	for prop: Dictionary in view.layout["props"]:
		if prop["kind"] != "glow":
			continue
		var pos: Array = prop["at"]
		var at := VoxelMapGeometry.point(Vector2(pos[0], pos[1]), float(prop.get("height", 1.2)))
		var reflects := bool(prop.get("wet_streak", true))
		if not reflects:
			fills += 1
		var lit := view.lighting.lamps.any(func(lamp: Light3D) -> bool: return lamp.global_position.is_equal_approx(at))
		_check(lit and _has_streak(view, at) == reflects, "the glow at %s lights the mist and respects its reflection setting" % [pos])
	_check(fills > 0, "the mist has fill light without lamp streaks")


func _check_whirl_light(view: WorldVoxelView) -> void:
	for entry: Dictionary in view.geometry.staged_props:
		var look: Dictionary = entry["look"]
		if look["kind"] != "whirl" or look.get("calm", false):
			continue
		var whirl := entry["node"] as Node3D
		for lamp: OmniLight3D in whirl.find_children("*", "OmniLight3D", true, false):
			_check(lamp in view.lighting.lamps and not _has_streak(view, lamp.global_position),
				"旋芒 lights the whirl without leaving a fixed reflection on the stone")
			return
	_check(false, "the turning sword has its own light")


func _has_streak(view: WorldVoxelView, at: Vector3) -> bool:
	for streak: Dictionary in view.geometry.wet.lights:
		var origin: Vector3 = streak["at"]
		if origin.is_equal_approx(at):
			return true
	return false


## 美术规划 §1 岚城: the pillars are warm white stone (never a flat grey); the region's light has its five
## frames, a blue-violet night, its own overcast.
func _check_own_colours() -> void:
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/lancheng/voxel/wilds.json"))
	var stone := Color(String(layout["cliffs"]["strata"][0]))
	_check(stone.r > 0.8 and stone.r > stone.b + 0.06, "the 寻风地带's stone is warm white: %s" % stone.to_html(false))
	var light: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/lancheng/voxel/light.json"))
	var frames: int = 0
	for key: String in ["sky", "ambient", "sun"]:
		frames += (light["outdoor"][key] as Dictionary).size()
	var night := Color(String(light["outdoor"]["sky"]["night"]))
	_check(frames == 15 and night.b > night.r and (light["outdoor"] as Dictionary).has("overcast"), "the region's light: five frames, a blue-violet night, its own overcast")


func _frames(tree: SceneTree, count: int) -> void:
	for i: int in count:
		await tree.physics_frame
		await tree.process_frame


func _check(ok: bool, label: String) -> void:
	assertions += 1
	if not ok:
		failures.append(label)
