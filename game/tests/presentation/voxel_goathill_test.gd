extends RefCounted

## 野羊山 in the fixed-angle voxel view: the mountain road with its cliffs, the caverns and
## the little 土地庙. The 2D maps still decide every way through: the road is walked from the
## gully to the canyon, the caves end to end, and the temple up to 黄霸, past the blocked
## furniture the layout added (the look-out's fire and plunder, the shrine, altar and burner).
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const Still := preload("res://tests/runtime/snow_south_road_test.gd")
const Existing := preload("res://tests/presentation/voxel_gameplay_test.gd")
const Crawler := preload("res://presentation/voxel/actors/voxel_crawler.gd")
const BANDITS: Array[StringName] = [&"goathill.npc.bandit", &"goathill.npc.bandit_leader"]
var assertions: int = 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	var furnishings := Existing.new()
	# The caverns' things are rock or flat on the floor: no blocked furniture there.
	for scene: String in ["goathill_mountain", "temple_house"]:
		furnishings._check_furnishings(load("res://scenes/world/goathill/%s.tscn" % scene) as PackedScene, scene)
	assertions += furnishings.assertions
	failures.append_array(furnishings.failures)
	# TEST-ONLY: the corner's bandits leave the walker alone (goathill_test fights them).
	var aggressive: Dictionary = {}
	for id: StringName in BANDITS:
		var npc: NpcDefinition = GameContent.catalog().npc(id)
		aggressive[id] = [npc.attitude, npc.has_capability(NpcDefinition.CAPABILITY_AGGRESSIVE_ON_PLAYER_PRESENCE)]
		npc.attitude = NpcDefinition.Attitude.PEACEFUL
		npc._capability_ids.erase(NpcDefinition.CAPABILITY_AGGRESSIVE_ON_PLAYER_PRESENCE)
	var session: WorldSessionController = Work.create_session(tree)
	session.configure_npc_ambience_random_source(Still.Still.new())
	await _frames(tree, 4)
	var mountain := MapPlaces.enter(session, &"goathill.mroad1", &"goathill.mroad1.snow_entry")
	_check(mountain != null, "on 野羊山's mroad1")
	if mountain != null:
		await _frames(tree, 4)
		await _check_mountain(tree, session, mountain)
		await _check_caverns(tree, session, mountain)
		await _check_temple(tree, session)
	# The shared definitions as they were, for any suite run after this one in the process.
	for id: StringName in BANDITS:
		var npc: NpcDefinition = GameContent.catalog().npc(id)
		npc.attitude = aggressive[id][0]
		if aggressive[id][1] and not npc.has_capability(NpcDefinition.CAPABILITY_AGGRESSIVE_ON_PLAYER_PRESENCE):
			npc._capability_ids.append(NpcDefinition.CAPABILITY_AGGRESSIVE_ON_PLAYER_PRESENCE)
	session.free()
	await _frames(tree, 2)
	return {"assertions": assertions, "failures": failures}


func _check_mountain(tree: SceneTree, session: WorldSessionController, map: WorldMapController) -> void:
	var view := map.get_node("MapView") as WorldVoxelView
	_check(map.projected_view and view.camera.current, "the mountain road uses its voxel view")
	_check(view.geometry.unknown_kinds.is_empty(), "every mountain prop kind is drawn: %s" % [view.geometry.unknown_kinds])
	_check_access_and_saves(session, map, view)
	_check_loess(view, "mountain road")
	var loess := view.geometry.find_child("Loess*", true, false) as MeshInstance3D
	if loess != null:
		var surface := loess.material_override as ShaderMaterial
		_check(surface.get_shader_parameter("map_style") == VoxelMapFinish.STYLES.find("rough")
			and surface.get_shader_parameter("finish_contact_map") is Texture2D,
			"the mountain's continuous silt keeps its tracks and takes the same local wear as the stones")
	var plumes := view.geometry.find_child("Plumes*", true, false) as MultiMeshInstance3D
	_check(plumes != null and plumes.multimesh != null and plumes.multimesh.mesh != null and plumes.multimesh.instance_count > 0,
		"the long grass on the mountain has instanced seed heads")
	var crag := view.geometry.find_child("SplitCrag", true, false) as MeshInstance3D
	_check(crag != null and crag.mesh != null and crag.get_parent_node_3d() in view.occlusion.roots, "飞火崖 stands over the canyon and can reveal the walker")
	var cliffs: VoxelCliffs = view.geometry.cliffs
	_check(cliffs != null and cliffs.heights.size() > 500 and cliffs.face_count > 1000, "the cliffs stand as raised rock")
	var occluding: bool = false
	for entry: Dictionary in view.geometry.occluders:
		occluding = occluding or entry["node"] == cliffs.root
	_check(occluding, "the raised rock fades locally around the people behind it")
	var walkable_rock: Array[Vector2i] = []
	for cell: Vector2i in cliffs.heights:
		if cliffs.distances.get(cell, INF) == 0.0:
			walkable_rock.append(cell)
	_check(walkable_rock.is_empty(), "no open cell is raised into rock: %s" % [walkable_rock.slice(0, 4)])
	var land: VoxelLandmass = view.geometry.landmass
	var supported: bool = true
	for node: Node in map.find_children("*", "WorldPhysicalZoneArea2D", true, false):
		var rect: Rect2 = (node as WorldPhysicalZoneArea2D).global_rect()
		for y: int in range(floori(rect.position.y), ceili(rect.end.y), 16):
			for x: int in range(floori(rect.position.x), ceili(rect.end.x), 16):
				supported = supported and land.contains(Vector2(x, y))
	_check(supported, "every room of the road stands on the finite landmass")
	_check(not land.contains(Vector2(1500, 2300)), "rock far from the road is trimmed away: the ridge floats")
	for row: Array in [[&"goathill.mroad1.south", Vector2.DOWN], [&"goathill.mroad3.east", Vector2.RIGHT], [&"goathill.canyon3.east", Vector2.RIGHT]]:
		var arrow: Node3D = view.arrows.get(row[0])
		_check(arrow != null and arrow.get_meta("direction") == row[1], "the exit arrow of %s points out of its room: %s" % [row[0], arrow.get_meta("direction") if arrow != null else null])
	_check(view.geometry.ambience._birds.size() >= 5 and view.geometry.ambience._puffs.size() >= 6, "birds wheel overhead and the look-out's fire smokes")
	var arrow: Node3D = view.arrows.get(&"goathill.mroad1.south")
	var heights: Array[float] = []
	for _step: int in range(3):
		heights.append(arrow.position.y if arrow != null else 0.0)
		await _frames(tree, 12)
	# Unless the quest marker leads out that way: then its red arrow stands there instead (DECISIONS「箭头」).
	var quest_way: bool = view.quest_marker != null and view.quest_marker.get_meta("way", &"") == &"goathill.mroad1.south"
	_check(arrow != null and (arrow.visible or quest_way) and heights[0] != heights[1] and heights[1] != heights[2], "the arrow by the near exit shows and bobs: %s, quest way %s" % [heights, quest_way])
	var road: Array[StringName] = [&"goathill.mroad2", &"goathill.mroad3", &"goathill.mroad4", &"goathill.mroad5", &"goathill.slope1", &"goathill.mroad6", &"goathill.canyon1", &"goathill.canyon2", &"goathill.canyon3"]
	for zone: StringName in road:
		if zone == &"goathill.canyon1":
			await _check_span(tree, map, view)
		_check(await MapPlaces.drive_to_zone(tree, map, zone), "walk the road into " + String(zone))
	# The look-out's things block where the layout says, and leave room to walk round the fire.
	var grid: WorldNpcWalker.Grid = MapRoute.grid(map, [])
	_check(grid._astar.is_point_solid(grid.cell_of(Vector2(1088, 1248))), "the look-out's fire is a blocked box")
	_check(await MapPlaces.drive(tree, map, MapPlaces.spot(map, &"goathill.slope1", Vector2(1160, 1256), 24.0)), "walk round to the far side of the fire")
	_check(await MapPlaces.drive_to_zone(tree, map, &"goathill.mroad5"), "back along the narrow road")
	var button := session.shared_ui().find_child("ViewSide", true, false) as VoxelViewSideButton
	for left: bool in [true, false]:
		_click(tree, button.get_global_rect().get_center())
		await tree.create_timer(WorldVoxelView.VIEW_ROTATION_SECONDS + 0.05).timeout
		var start: Vector2 = map.player_body.global_position
		Input.action_press("move_right")
		await _frames(tree, 8)
		MapPlaces.release()
		var moved: Vector2 = map.view_ground.basis_xform(map.player_body.global_position - start)
		_check(view.left_view == left and moved.x > 4 and absf(moved.y) < 2, "D walks screen-right on the mountain from the %s side" % ("left" if left else "right"))
		_check(map.place_player(&"goathill.mroad5", start), "back to the road")
		await _frames(tree, 2)


func _check_loess(view: WorldVoxelView, place: String) -> void:
	var patch := view.geometry.find_child("Loess*", true, false) as MeshInstance3D
	_check(patch != null and patch.mesh != null and patch.mesh.get_surface_count() > 0, "weathered ground on the " + place)
	var wet := view.geometry.wet
	if wet != null and patch != null:
		var material := patch.material_override as ShaderMaterial
		for rain: float in [1.0, 0.0]:
			wet.advance(INF, rain, null, view.lighting)
			_check(material != null and is_equal_approx(float(material.get_shader_parameter("wet")), rain),
				"the earth soaks and dries with the rest of the ground")


func _check_span(tree: SceneTree, map: WorldMapController, view: WorldVoxelView) -> void:
	var span := view.geometry.find_child("StoneSpan", true, false) as MeshInstance3D
	_check(span != null and span.mesh != null, "the stone beam spans the canyon mouth")
	if span == null or span.mesh == null:
		return
	# Follow the actual beam to the open ground beneath it, on the way up the road.
	var centre := Vector2(span.global_position.x, span.global_position.z) * VoxelMapGeometry.UNIT
	var under := MapPlaces.spot(map, &"goathill.canyon1", centre, VoxelMapGeometry.UNIT)
	_check(await MapPlaces.drive(tree, map, under), "walk under the stone beam")
	var bounds := span.global_transform * span.mesh.get_aabb()
	var faces := span.mesh.get_faces()
	for left: bool in [true, false]:
		view.set_view_side(left, true)
		var side := "left" if left else "right"
		# Standing directly underneath need not hide the player. Project the near
		# shoulder of the beam back to chest height along the orthographic sightline.
		var toward := view.camera.global_basis.z
		var sample := bounds.get_center()
		sample.y = bounds.end.y - bounds.size.y * 0.25
		sample.x += signf(toward.x) * bounds.size.x * 0.30
		var aim := sample - toward * ((sample.y - 1.0) / toward.y)
		var target := Vector2(aim.x, aim.z) * VoxelMapGeometry.UNIT
		_check(await MapPlaces.drive(tree, map, MapPlaces.spot(map, &"goathill.canyon1", target, VoxelMapGeometry.UNIT)),
			"walk behind the beam from the " + side)
		await _frames(tree, 2)
		# Check the solid triangles from the actual stop, not just the bounding
		# box, which also encloses the air under the span.
		var chest := VoxelMapGeometry.point(map.player_body.global_position, 1.0)
		var origin := span.to_local(chest)
		var ray := span.global_basis.inverse() * view.camera.global_basis.z
		var blocked := false
		for i: int in range(0, faces.size(), 3):
			if Geometry3D.ray_intersects_triangle(origin, ray, faces[i], faces[i+1], faces[i+2]) != null:
				blocked = true
				break
		_check(blocked, "the beam crosses the walker's sightline from the %s at %s" % [side, map.player_body.global_position])
		var actor: Node3D = view.actors.get(map.player_body.character_id)
		var revealed := false
		for point: Vector4 in view.occlusion.subjects:
			if point.w > 0.0 and Vector3(point.x, point.y, point.z).distance_to(chest) < 0.1:
				revealed = true
		_check(actor != null and actor.is_visible_in_tree() and revealed, "the walker has a local opening under the span from the " + side)
		var material := span.material_override as ShaderMaterial
		_check(view.left_view == left and span.is_visible_in_tree() and material in view.occlusion.materials.values()
			and Vector3(material.get_shader_parameter("toward_eye")).is_equal_approx(view.camera.global_basis.z),
			"the beam stays up and its reveal follows the camera from the " + side)


func _check_caverns(tree: SceneTree, session: WorldSessionController, mountain: WorldMapController) -> void:
	_check(await MapPlaces.drive_to_zone(tree, mountain, &"goathill.canyon3"), "to the cave mouth")
	_check(await MapPlaces.take_passage(tree, mountain, &"goathill.canyon3.east"), "into the caverns by the original portal")
	await _frames(tree, 4)
	var map := session.active_map() as WorldMapController
	var view := map.get_node("MapView") as WorldVoxelView
	_check(map.map_id() == &"goathill.caverns" and map.projected_view and view.camera.current, "the caverns take over the voxel camera")
	_check(view.geometry.unknown_kinds.is_empty(), "every cave prop kind is drawn: %s" % [view.geometry.unknown_kinds])
	_check(view.lighting.carried != null and view.geometry.cliffs != null, "a light goes with the player among the cave walls")
	_check(view.lighting.carried != null and not view.lighting.carried.shadow_enabled, "the carried light casts no moving shadow")
	var shine := view.geometry.ground.bank_shine
	_check(shine > 0.0 and shine < 1.0, "the wet caverns retain a little reflected light")
	for part: String in ["Limestone*", "ViscousSlime", "SeepPool"]:
		var patch := view.geometry.find_child(part, true, false) as MeshInstance3D
		var surface := patch.material_override as ShaderMaterial if patch != null else null
		_check(surface != null and is_equal_approx(surface.get_shader_parameter("bank_shine"), shine),
			"the cave finish reaches %s under the moving lamp" % part)
	_check_access_and_saves(session, map, view)
	var shelf := view.geometry.find_child("KarstShelf", true, false) as MeshInstance3D
	_check(shelf != null and shelf.mesh != null and shelf.mesh.get_surface_count() > 0 and shelf.get_parent_node_3d() in view.occlusion.roots,
		"the overhanging limestone joins the local reveal around the walker")
	if shelf != null:
		var surface := shelf.material_override as ShaderMaterial
		_check(surface != null and float(surface.get_shader_parameter("surface_roughness"))<0.6,
			"the wet rock keeps its glints when the local reveal replaces its material")
	await _check_slime(tree, map, view)
	await _check_leeches(tree, map, view)
	_check(await MapPlaces.drive_to_zone(tree, map, &"goathill.cavern2"), "into the chamber with the dripping sound")
	await _check_drip(tree, map, view)
	for zone: StringName in [&"goathill.cavern3", &"goathill.cavern2", &"goathill.cavern1", &"goathill.cavern4", &"goathill.cavern1"]:
		_check(await MapPlaces.drive_to_zone(tree, map, zone), "walk the caves into " + String(zone))
	_check(await MapPlaces.take_passage(tree, map, &"goathill.cavern1.west"), "out to the canyon again")
	await _frames(tree, 4)
	_check(session.active_map() == mountain and mountain.projected_view, "the mountain view comes back")


func _check_drip(tree: SceneTree, map: WorldMapController, view: WorldVoxelView) -> void:
	var pool := view.geometry.find_child("SeepPool", true, false) as MeshInstance3D
	_check(pool != null and pool.mesh != null, "the dripping passage has a pool")
	if pool == null:
		return
	var centre := Vector2(pool.global_position.x, pool.global_position.z)*VoxelMapGeometry.UNIT
	var spot := MapPlaces.spot(map, &"goathill.cavern2", centre, 32.0)
	_check(await MapPlaces.drive(tree, map, spot), "walk to the sound of the water")
	for entry: Dictionary in view.geometry.ambience._drops:
		if entry.get("pool") != pool.material_override:
			continue
		var drop: MeshInstance3D = entry["drop"]
		var water: ShaderMaterial = entry["pool"]
		_check(water in view.geometry.ambience.liquid_surfaces, "the pool takes reflections from the same scene as the residue")
		for i: int in ceili(float(entry["period"])*60.0)+3:
			var falling := drop.visible
			await tree.process_frame
			if falling and not drop.visible:
				_check(drop.global_position.distance_to(pool.global_position)<0.01
					and float(water.get_shader_parameter("impact"))<0.05, "the ripple begins at the drop's landing")
				return
	_check(false, "a drop reaches the pool in a full cycle")


func _check_leeches(tree: SceneTree, map: WorldMapController, view: WorldVoxelView) -> void:
	var leeches: Dictionary[StringName, Crawler] = {}
	for npc: NpcRuntimeState in map.npc_runtimes():
		var actor: Node3D = view.actors.get(npc.character_id)
		if npc.exists_in_map and actor != null and actor.get_child_count() > 0:
			var figure := actor.get_child(0) as Crawler
			if figure != null and figure.leech and not figure._segments.is_empty():
				leeches[npc.character_id] = figure
	_check(leeches.size() == 13, "the thirteen cave residents have rock leech bodies: %d" % leeches.size())
	var target := map.runtime_body_for_spawn_point(&"goathill.cavern1.worm.1")
	var other := map.runtime_body_for_spawn_point(&"goathill.cavern1.worm.2")
	if target == null or other == null or not leeches.has(target.character_id) or not leeches.has(other.character_id):
		_check(false, "both leeches by the entrance have living figures")
		return
	# Compare the heads in their own space, independent of the NPCs' places and facing.
	var first := leeches[target.character_id]
	var second := leeches[other.character_id]
	var head := first._segments[0].position
	var neighbour := second._segments[0].position
	await _frames(tree, 10)
	var stroke := first._segments[0].position - head
	var beside := second._segments[0].position - neighbour
	_check(not stroke.is_zero_approx() and not beside.is_zero_approx() and not stroke.is_equal_approx(beside),
		"the two leeches at the entrance writhe out of step")
	var approach := target.global_position.move_toward(MapPlaces.zone_centre(map, &"goathill.cavern1"), 40.0)
	_check(await MapPlaces.drive(tree, map, MapPlaces.spot(map, &"goathill.cavern1", approach, 24.0)), "walk up to a rock leech")
	await _frames(tree, 24)
	_check(first.proximity > second.proximity and first._segments[0].position.y > head.y,
		"the nearer leech lifts its head as the walker approaches")
	var middle := first._segments[first._segments.size()/2]
	var at := view.camera.unproject_position(middle.global_position)
	_check(view.pick_at(at) == target.character_id and view.labels[target.character_id].visible, "the moving body is named and pickable")
	for left: bool in [true, false]:
		view.set_view_side(left, true)
		for end: Node3D in [first._sucker,first._segments.back()]:
			var tip := view.camera.unproject_position(end.global_position)
			_check(first.pick_distance(view.camera,tip)<0.01 and view.pick_at(tip)==target.character_id, "pick the head and tail from either side")
	var raised := first._sucker.position.y
	first.set_downed(true)
	var resting := first._sucker.transform
	first._process(0.2)
	_check(resting.origin.y < raised and is_equal_approx(first._segments[0].position.y,Crawler.RINGS[0]*0.35)
		and first._sucker.transform == resting, "a downed leech lowers its head and stays still")
	first.set_downed(false)
	_click(tree, at)
	_check(map.hud().interaction_open() and map.selected_character_id() == target.character_id, "clicking the leech opens its inspection")
	if map.hud().interaction_open():
		map.hud().dismiss_current_panel()


func _check_slime(tree: SceneTree, map: WorldMapController, view: WorldVoxelView) -> void:
	var entrance := MapPlaces.zone_rect(map, &"goathill.cavern1")
	for patch: MeshInstance3D in view.geometry.find_children("ViscousSlime", "MeshInstance3D", true, false):
		var centre := Vector2(patch.global_position.x, patch.global_position.z)*VoxelMapGeometry.UNIT
		if not entrance.has_point(centre):
			continue
		var film := patch.material_override as ShaderMaterial
		if film == null or patch.mesh == null or patch.mesh.get_surface_count() == 0:
			_check(false, "the entrance slime has visible blocks")
			return
		var normals: PackedVector3Array = patch.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
		var tops := 0
		var sides := 0
		for normal: Vector3 in normals:
			if normal.y > 0.999:
				tops += 1
			elif maxf(absf(normal.x),absf(normal.z)) > 0.999:
				sides += 1
		_check(tops > 0 and sides > 0 and tops+sides == normals.size(),
			"the residue has flat tops and upright voxel edges, even at the thin ends")
		var spot := MapPlaces.spot(map, &"goathill.cavern1", centre, 12.0)
		await MapPlaces.drive(tree, map, spot)
		await _frames(tree, 2)
		var actual := map.player_body.global_position
		_check(actual.distance_to(centre) < 16.0, "walk onto the slime at %s via %s, reached %s" % [centre,spot,actual])
		var foot := map.player_body.global_position/VoxelMapGeometry.UNIT
		_check(Vector2(film.get_shader_parameter("walker")).is_equal_approx(foot), "the slime yields under the walker's actual feet")
		var light := Vector3(film.get_shader_parameter("lamp"))
		_check(light.x > light.z and light.z > 0.0, "the moving lamp gives the wet surface a warm highlight")
		view.geometry.ambience.light_liquids(null)
		_check(Vector3(film.get_shader_parameter("lamp")).is_zero_approx(), "removing the lamp leaves no baked-in warm light")
		view.geometry.ambience.light_liquids(view.lighting.carried)
		return
	_check(false, "a patch of viscous slime lies in the entrance chamber")


func _check_temple(tree: SceneTree, session: WorldSessionController) -> void:
	var mountain := session.active_map() as WorldMapController
	_check(await MapPlaces.drive_to_zone(tree, mountain, &"goathill.mroad3"), "down the road to the temple's crack")
	_check(await MapPlaces.take_passage(tree, mountain, &"goathill.mroad3.east"), "into the 土地庙 by its door")
	await _frames(tree, 4)
	var map := session.active_map() as WorldMapController
	var view := map.get_node("MapView") as WorldVoxelView
	_check(map.map_id() == &"goathill.temple_house" and map.projected_view, "the temple is a voxel interior")
	_check(view.geometry.unknown_kinds.is_empty(), "every temple prop kind is drawn: %s" % [view.geometry.unknown_kinds])
	_check_access_and_saves(session, map, view)
	_check_loess(view, "temple floor")
	var kinds: Array[String] = []
	for node: Node2D in map.get_node("Furnishings").get_children():
		var look: Dictionary = node.get_meta("look")
		kinds.append(String(look["kind"]))
		if look["kind"] == "shrine_niche":
			var silk := false
			for hanging: Dictionary in view.geometry.ambience._swaying:
				var niche := (hanging["node"] as Node3D).get_parent_node_3d()
				if niche in view.occlusion.roots and niche.position.is_equal_approx(VoxelMapGeometry.point(node.global_position)):
					silk = true
			_check(silk, "the painted shrine carries swaying silk at its blocked footprint")
	for kind: String in ["shrine_niche", "altar_table", "incense_burner"]:
		_check(kind in kinds, "the temple has its %s" % kind)
	var hwang: WorldCharacterBody2D = map.runtime_body_for_spawn_point(&"goathill.temple1.bandit_hwang.1")
	_check(hwang != null, "黄霸 is in his temple")
	if hwang != null:
		var near: Vector2 = MapPlaces.spot(map, &"goathill.temple1", hwang.global_position + Vector2(-60, 0), 64.0)
		_check(await MapPlaces.drive(tree, map, near), "walk from the door up to 黄霸 between the furniture")
		_check(map.player_body.global_position.distance_to(hwang.global_position) < 96.0, "within his interaction reach")
	_check(await MapPlaces.take_passage(tree, map, &"goathill.temple1.west"), "out by the temple door")
	await _frames(tree, 4)
	_check(session.active_map_id() == &"goathill.mountain", "back on the mountain road")


## On the 2D map the voxel view never changes: every room has a way to it from where the
## player stands, every NPC a spot within interaction reach on that way, and day, night,
## the view side and the animations leave the save (and gameplay RNG) as they were.
func _check_access_and_saves(session: WorldSessionController, map: WorldMapController, view: WorldVoxelView) -> void:
	var start: Vector2 = map.player_body.global_position
	var cut_off: Array[String] = []
	for zone: ZoneDefinition in GameContent.catalog().zones_for_map(map.map_id()):
		var at: Vector2 = MapPlaces.zone_spot(map, zone.zone_id)
		if not at.is_finite() or MapRoute.path(map, start, at).is_empty():
			cut_off.append(String(zone.zone_id))
	_check(cut_off.is_empty(), "every room of %s can be walked to: cut off %s" % [map.map_id(), cut_off])
	var out_of_reach: Array[String] = []
	for npc: NpcRuntimeState in map.npc_runtimes():
		var body: WorldCharacterBody2D = map.runtime_body_for_character(npc.character_id)
		if body == null:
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
	_check(GameSaveJsonCodec.encode(Work.capture(session)).text == saved, "%s: light, view side, wind, smoke and crawling leave the save and RNG unchanged" % map.map_id())
	session.set_process(true)


func _click(tree: SceneTree, at: Vector2) -> void:
	var click := InputEventMouseButton.new()
	click.position = at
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
