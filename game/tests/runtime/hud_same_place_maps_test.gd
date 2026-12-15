extends RefCounted

## Every look-only landmark with an action at its place, on every map (DECISIONS「同一处的动作和
## 查看」; hud_same_place_test walks 铁索 itself): the player stands where the action is offered
## and by the landmark, facing each way; wherever both are in reach, E / A goes to the action.
## The pairs are found on the loaded maps as SharedUiNearby finds them (a room's service point or
## a door's wall within SAME_PLACE of the landmark's area); tools/tests/test_same_place_pairs.py
## pins the same list from the scenes. A pair whose action is not offered to a new player (a
## story's mark, a locked door) is listed and counted; it yields once offered.

const MapPlaces := preload("res://tests/support/map_places.gd")
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const FACINGS: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
## The pairs on the maps (tools/tests/test_same_place_pairs.py's PINNED).
const PAIRS: int = 40
## Those a new player finds both in reach: each must give E to the action.
const CHECKED: int = 32

var _count: int = 0
var _failures: Array[String] = []


func _check(value: bool, message: String) -> void:
	_count += 1
	if not value:
		_failures.append(message)


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var session: WorldSessionController = Work.create_session(tree)
	await tree.process_frame
	await tree.process_frame
	session.set_process(false) # TEST-ONLY: nobody wanders while the player is placed
	session.configure_npc_ambience_random_source(SouthRoad.Still.new()) # TEST-ONLY
	var hud: SharedGameplayUI = session.shared_ui()
	var pairs: int = 0
	var checked: int = 0
	var report: PackedStringArray = []
	var map_ids: Array[StringName] = []
	for definition: MapDefinition in GameContent.catalog().maps():
		var scene: String = FileAccess.get_file_as_string(definition.scene_path)
		if scene.contains("world_landmark_area_2d.gd") and (scene.contains("world_service_point.gd") or scene.contains("world_door.gd")):
			map_ids.append(definition.map_id)
	map_ids.sort()
	for map_id: StringName in map_ids:
		await MapPlaces.until_built(tree, session)
		_calm(session)
		var map: WorldMapController = _enter(session, map_id)
		await MapPlaces.until_built(tree, session)
		await tree.physics_frame
		await tree.physics_frame
		_check(map != null and map.map_id() == map_id, "entered %s" % map_id)
		if map == null:
			continue
		_full(session.player_runtime())
		for pair: Array in _pairs(map):
			pairs += 1
			var outcome: String = await _stand_by(tree, hud, map, pair[0], pair[1], pair[2])
			# 京师·门: E knocks on the sealed smithy. The 北门 sign has no competing
			# action by day because the 杂货铺 keeper is still at the counter.
			if pair[2] == &"city.door.smithy":
				_check(outcome == "ok", "the seal yields to knocking: " + outcome)
			if pair[2] == &"city.door.sundry":
				_check(outcome.begins_with("action not offered") and not map.service(pair[2]).keeper_allows(), "the 北门 shop is open: " + outcome)
			if outcome == "ok":
				checked += 1
			report.append("%s %s ↔ %s: %s" % [map_id, pair[0], pair[2], outcome])
	print("SAME PLACE PAIRS:\n  " + "\n  ".join(report))
	_check(pairs == PAIRS, "%d pairs on the maps (pinned %d)" % [pairs, PAIRS])
	for line: String in report:
		_check(not line.contains(": WRONG"), line)
	# Other cases include 关北's palace gate (opened from inside, only 叩门 beside the drums), the
	# gorge's water (offered with something to fill), the knife marks' thicket (opened by the
	# marks' own 顺着刀痕走), and two where both are actions (衣柜, 蒸笼: nearest first, Tab).
	_check(checked == CHECKED, "pairs checked with both in reach: %d of %d (pinned %d)" % [checked, pairs, CHECKED])
	session.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures}


## [landmark id, "service"/"door", its id] for each pair on `map`.
func _pairs(map: WorldMapController) -> Array[Array]:
	var found: Array[Array] = []
	var landmark_ids: Array = map.landmark_areas.keys()
	landmark_ids.sort()
	for landmark_id: StringName in landmark_ids:
		var area: Area2D = map.landmark_areas[landmark_id]
		for service: WorldService in map.service_nodes:
			if not service is NpcService and WorldMapSelection.distance_to_area(area, service.anchor()) <= SharedUiNearby.SAME_PLACE:
				found.append([landmark_id, "service", service.service_id()])
		for door_id: StringName in map.doors_by_id:
			if WorldMapSelection.distance_to_area(area, map.doors_by_id[door_id].wall_shape().global_position) <= SharedUiNearby.SAME_PLACE:
				found.append([landmark_id, "door", door_id])
	return found


## "ok" when, at some spot, both were in reach and E went to the action every way the player
## faced; "WRONG" when E went to 查看 with the action in reach; otherwise why it was not checked.
func _stand_by(tree: SceneTree, hud: SharedGameplayUI, map: WorldMapController, landmark_id: StringName, kind: String, act_id: StringName) -> String:
	var landmark: WorldLandmarkDefinition = GameContent.catalog().landmark(landmark_id)
	var area: Area2D = map.landmark_areas[landmark_id]
	# [zone, spot]: where the action is used, by the landmark in the action's zone, by the
	# landmark in its own zone.
	var spots: Array[Array] = []
	var act_zone: StringName = landmark.zone_id
	if kind == "service":
		act_zone = (map.service(act_id) as WorldService).definition.zone_id
		spots.append([act_zone, MapPlaces.service_spot(map, act_id)])
	else:
		var zones: Array[StringName] = GameContent.catalog().door(act_id).zone_ids()
		act_zone = landmark.zone_id if zones.has(landmark.zone_id) else zones[0]
		spots.append([act_zone, MapPlaces.door_spot(map, act_id, act_zone)])
	spots.append([act_zone, MapPlaces.spot(map, act_zone, area.global_position, 64.0)])
	spots.append([landmark.zone_id, MapPlaces.spot(map, landmark.zone_id, area.global_position, 64.0)])
	var body: WorldCharacterBody2D = map.runtime_player_body()
	var both: bool = false
	var action_seen: bool = false
	var look_seen: bool = false
	var acts_itself: bool = false
	for spot: Array in spots:
		var at: Vector2 = spot[1]
		if not at.is_finite() or not map.place_player(spot[0], at):
			continue
		await tree.physics_frame
		await tree.physics_frame
		_calm(map.session)
		for facing: Vector2 in FACINGS:
			body.facing = facing
			hud.refresh_exploration()
			var action: WorldNearbyThing = hud.nearby.find(act_id)
			var look: WorldNearbyThing = hud.nearby.find(landmark_id)
			action_seen = action_seen or action != null
			look_seen = look_seen or look != null
			if action == null or look == null:
				continue
			if hud.nearby.direct(look) == null:
				acts_itself = true
				continue
			both = true
			# E may go to someone standing nearer; never to 查看 with the action there.
			var target: WorldNearbyThing = hud.nearby.target()
			if target != null and target.id == landmark_id:
				return "WRONG (E goes to 查看 at %s facing %s)" % [at, facing]
	if both:
		return "ok"
	if acts_itself:
		return "both are actions (nearest first, Tab)"
	if not action_seen:
		return "action not offered to a new player (%s)" % _why_not(map, kind, act_id)
	return "landmark not in reach with the action" if not look_seen else "not both in reach at once"


## The map at its entry (the zone its entry spawn is named in), else the middle of its first room.
static func _enter(session: WorldSessionController, map_id: StringName) -> WorldMapController:
	var spawn: String = String(GameContent.catalog().map(map_id).entry_spawn_id)
	var entry: StringName = &""
	var first: ZoneDefinition = null
	for zone: ZoneDefinition in GameContent.catalog().zones():
		if zone.map_id != map_id:
			continue
		if first == null:
			first = zone
		if spawn.begins_with(String(zone.zone_id) + ".") and String(zone.zone_id).length() > String(entry).length():
			entry = zone.zone_id
	if not entry.is_empty():
		var result: OldPineMapHandoffResult = session.handoff_to(map_id, entry, entry, StringName(spawn))
		if result.succeeded():
			return session.active_map() as WorldMapController
		print("SAME PLACE: %s entry refused: %s (held by %s)" % [map_id, OldPineMapHandoffResult.Outcome.keys()[result._outcome], session._world_simulation_gate.freeze_owner_id()])
	if first == null:
		return null
	var resident: WorldMapController = session.resident_map(map_id) as WorldMapController
	if resident == null or resident.physical_zone(first.zone_id) == null:
		return null
	var middle: Vector2 = resident.physical_zone(first.zone_id).global_rect().get_center()
	return session.active_map() as WorldMapController if session.handoff_to_point(map_id, first.zone_id, first.zone_id, middle).succeeded() else null


## Why the action is not offered where the player stands last.
static func _why_not(map: WorldMapController, kind: String, act_id: StringName) -> String:
	var at: Vector2 = map.runtime_player_body().global_position
	var zone: StringName = map.player_runtime().world_location().zone_id
	if kind == "door":
		var door: DoorDefinition = GameContent.catalog().door(act_id)
		return "door operable %s, open %s, zones %s, player in %s, %d px" % [door.operable, map.doors_by_id[act_id].is_open(), door.zone_ids(), zone, roundi(at.distance_to(map.doors_by_id[act_id].wall_shape().global_position))]
	var service: WorldService = map.service(act_id)
	return "%s, its zone %s, player in %s, %d px of %d, can act %s, verb '%s'" % [service.get_class() if service.get_script() == null else service.get_script().get_global_name(), service.definition.zone_id, zone, roundi(at.distance_to(service.anchor())), service.definition.reach, map.can_act(service.requires_idle()), service.verb()]


## A fight someone on the map picked as the player arrived ends where it stands (TEST-ONLY:
## this suite only stands the player by things).
static func _calm(session: WorldSessionController) -> void:
	if session.combat_encounter_coordinator().has_active_encounter():
		session.combat_encounter_coordinator().stop_where_it_stands()


static func _full(player: WorldPlayerRuntimeState) -> void:
	player.state.essence.current = player.state.essence.maximum # TEST-ONLY
	player.state.vitality.current = player.state.vitality.maximum
	player.state.spirit.current = player.state.spirit.maximum
