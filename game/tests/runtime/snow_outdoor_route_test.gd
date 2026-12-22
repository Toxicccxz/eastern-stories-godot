extends RefCounted

const WorldCounts := preload("res://tests/support/world_counts.gd")
const Entry := preload("res://tests/qa/nge3_snow_route.gd")
var _count: int = 0
var _failures: Array[String] = []

class RejectPreparation:
	extends WorldResidentMapController
	var marker: WorldSpawnMarker2D = WorldSpawnMarker2D.new()
	func map_id() -> StringName:
		return &"test.reject"
	func resolve_location(_zone: StringName, _combat: StringName) -> WorldLocationState:
		return WorldLocationState.new(&"snow", map_id(), &"test.zone", &"test.zone")
	func resolve_spawn_marker(_id: StringName) -> WorldSpawnMarker2D:
		return marker
	func spawn_matches_zone(_id: StringName, _zone: StringName) -> bool:
		return true
	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE and is_instance_valid(marker):
			marker.free()


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var unbound: WorldMapController = WorldMapController.new()
	_check(not unbound.complete_activation(), "uninitialized activation fails closed before Player access")
	_check(not unbound.prepare_for_activation(SnowWorldDefinitions.BIRTH_SPAWN_ID), "uninitialized preparation fails closed before scene access")
	unbound.free()
	var entry: Entry = (load("res://tests/qa/nge3_snow_route.tscn") as PackedScene).instantiate()
	tree.root.add_child(entry)
	_check(entry._initialized, "two-map QA composition initializes")
	if not entry._initialized:
		entry.free()
		return {"assertions": _count, "failures": _failures}
	var player: WorldPlayerRuntimeState = entry._player
	var identities: Array[Object] = [player, player.state, player.state.equipment, player.armor, entry.birth.inventory, entry.birth.stacks, entry.birth.item_index, entry.allocator, entry.npc_random, entry.combat_random, entry.world_random, entry._world_simulation_gate]
	for zone: ZoneDefinition in GameContent.catalog().zones_for_map(&"snow.outdoor"):
		_check(zone.is_valid() and zone.combat_location_id == zone.zone_id, "valid authored zone and combat identity")
	var expected_exits: Dictionary[String, String] = {
		"square:north":"/d/snow/mstreet1", "square:west":"/d/snow/inn", "square:south":"/d/snow/sroad1", "square:east":"/d/snow/temple",
		"sroad1:north":"/d/snow/square", "sroad1:east":"/d/snow/eroad1", "sroad1:west":"/d/snow/sroad2", "sroad1:south":"/u/cloud/dragonhill/nroad",
		"eroad1:west":"/d/snow/sroad1", "eroad1:east":"/d/snow/eroad2", "eroad1:north":"/d/snow/temple",
		"eroad2:west":"/d/snow/eroad1", "eroad2:east":"/d/snow/eroad3",
		"eroad3:west":"/d/snow/eroad2", "eroad3:east":"/d/temple/sroad", "eroad3:south":"/d/oldpine/npath1",
	}
	for key: String in expected_exits:
		var room: RoomDefinition = GameContent.catalog().room(StringName("es2:d/snow/" + key.get_slice(":", 0)))
		_check(room.exits().get(key.get_slice(":", 1)) == StringName("es2:" + expected_exits[key].trim_prefix("/")), "original LPC exit exact: " + key)
	var portals: Array[PortalDefinition] = GameContent.catalog().portals_for_map(&"snow.outdoor")
	var portal_ids: Array[StringName] = []
	for portal: PortalDefinition in portals:
		portal_ids.append(portal.portal_id)
	_check(portal_ids == WorldCounts.ids("snow_outdoor_portals") and portal_ids[0] == SnowWorldDefinitions.INN_RETURN_PORTAL_ID and portal_ids[1] == SnowOldPineConnectionDefinitions.SOUTH_PORTAL_ID, "the west Inn door and the south road to Old Pine first; all of Snow's outdoor portals (world_counts.json)")
	_check(GameContent.catalog().portal(&"eroad3:south") == null, "Old Pine not a native portal")
	_check(entry.inn.resident_npcs().size() == WorldCounts.of("snow_route", "inn_npcs") and entry.outdoor.resident_npcs().size() == WorldCounts.of("snow_route", "outdoor_npcs"), "only the authored NPCs, no dummies (world_counts.json)")
	_check(entry.outdoor.find_children("*", "CharacterBody2D", true, false).size() == WorldCounts.of("snow_route", "outdoor_npcs") + 1, "outdoor Player body plus one per authored NPC")
	_check(entry.inn.resolve_spawn_marker(SnowWorldDefinitions.BIRTH_SPAWN_ID).position != entry.inn.resolve_spawn_marker(SnowWorldDefinitions.INN_RETURN_SPAWN_ID).position, "return marker is not fresh birth")
	_continuity(entry, identities)
	var source: WorldLocationState = player.world_location()
	var invalids: Array[OldPineMapHandoffResult] = [
		entry.handoff_to(&"unknown", &"snow.square", &"snow.square", SnowWorldDefinitions.SQUARE_ENTRY_SPAWN_ID),
		entry.handoff_to(&"snow.outdoor", &"snow.square", &"snow.square", &"missing"),
		entry.handoff_to(&"snow.outdoor", &"snow.eroad1", &"snow.eroad1", SnowWorldDefinitions.SQUARE_ENTRY_SPAWN_ID),
		entry.handoff_to(&"snow.outdoor", &"snow.square", &"wrong", SnowWorldDefinitions.SQUARE_ENTRY_SPAWN_ID),
	]
	var outcomes: Array[int] = [OldPineMapHandoffResult.Outcome.UNKNOWN_DESTINATION_MAP, OldPineMapHandoffResult.Outcome.DESTINATION_MARKER_MISSING, OldPineMapHandoffResult.Outcome.DESTINATION_LOCATION_INVALID, OldPineMapHandoffResult.Outcome.DESTINATION_LOCATION_INVALID]
	for index: int in range(invalids.size()):
		_check(invalids[index].outcome == outcomes[index] and not invalids[index].location_committed, "invalid destination fails before mutation")
	player.set_world_location(WorldLocationState.new(&"snow", &"snow.inn", &"bad", &"bad"))
	_check(_to_square(entry).outcome == OldPineMapHandoffResult.Outcome.SOURCE_LOCATION_INVALID, "invalid source rejected")
	player.set_world_location(source)
	entry._world_simulation_gate.acquire(&"test.freeze")
	_check(_to_square(entry).outcome == OldPineMapHandoffResult.Outcome.WORLD_SIMULATION_FROZEN, "frozen world refuses handoff")
	entry._world_simulation_gate.release(&"test.freeze")
	var rejected: RejectPreparation = RejectPreparation.new()
	_check(entry.register_resident_map(rejected), "failure seam registered")
	_check(entry.handoff_to(&"test.reject", &"test.zone", &"test.zone", &"marker").outcome == OldPineMapHandoffResult.Outcome.DESTINATION_PREPARATION_FAILED, "preparation failure retains source")
	entry._resident_maps.erase(rejected.map_id())
	rejected.free()
	_check(entry.active_map() == entry.inn and entry.active_map_child_count() == 1 and player.world_location().same_location(source), "failures preserve source containment/location")
	_continuity(entry, identities)
	_check(_to_square(entry).succeeded(), "shared explicit boundary Inn to Square")
	_check(entry.outdoor.traffic.book == null, "standalone travel has no session clock to run a street timetable")
	_check(not entry.inn.is_inside_tree() and not entry.inn.player_body.player_controlled and not (entry.inn.player_body.get_node("Camera2D") as Camera2D).enabled, "inactive Inn detached/input/camera off")
	_check(entry.outdoor.player_body.position == entry.outdoor.resolve_spawn_marker(SnowWorldDefinitions.SQUARE_ENTRY_SPAWN_ID).position, "Square authored entry marker")
	_check(not entry.outdoor.accept_zone_presence(entry.outdoor.physical_zone(&"snow.eroad3")), "remote nonadjacent zone cannot be selected")
	_continuity(entry, identities)
	# A return must preserve deliberately changed state, not merely match defaults.
	player.state.recovery.food = 123
	player.state.recovery.water = 234
	player.state.progression.combat_experience = 7
	_check(entry.handoff_to(SnowWorldDefinitions.INN_MAP_ID, SnowWorldDefinitions.MAIN_FLOOR_ZONE_ID, SnowWorldDefinitions.MAIN_FLOOR_ZONE_ID, SnowWorldDefinitions.INN_RETURN_SPAWN_ID).succeeded(), "Square to Inn boundary")
	_check(entry.inn.player_body.position == entry.inn.resolve_spawn_marker(SnowWorldDefinitions.INN_RETURN_SPAWN_ID).position and entry.inn.player_body.position != Vector2.ZERO, "return east marker, not origin")
	_check(player.state.recovery.food == 123 and player.state.recovery.water == 234 and player.state.progression.combat_experience == 7 and entry.allocator.next_dynamic_sequence == 1, "return never rebirth/refill/reallocate")
	_continuity(entry, identities)
	entry.free()
	await tree.process_frame
	# Separate clean birth fixture exercises physical input/Area transitions end to end.
	entry = (load("res://tests/qa/nge3_snow_route.tscn") as PackedScene).instantiate()
	tree.root.add_child(entry)
	await tree.physics_frame
	_check(await _take(tree, entry, entry.inn, &"snow.inn.east"), "real physics east doorway triggers handoff")
	_check(entry.active_map_id() == &"snow.outdoor", "the doorway leads onto the square")
	# Through the middle of each room in turn, with the move keys. No position/zone setters in this route.
	_check(await MapPlaces.drive_through(tree, entry.outdoor, [&"snow.square", &"snow.sroad1"]), "walk south off the square")
	_check(entry._player.world_location().zone_id == &"snow.sroad1", "physical south turn")
	_check(await MapPlaces.drive_through(tree, entry.outdoor, [&"snow.eroad1", &"snow.eroad2", &"snow.eroad3"]), "walk up the path east")
	_check(entry._player.world_location().zone_id == &"snow.eroad3", "all east road Areas traversed")
	# This fixture has no Old Pine: its way south is a passage that leads nowhere.
	_check(await MapPlaces.drive(tree, entry.outdoor, MapPlaces.passage_spot(entry.outdoor, &"snow.eroad3.south")), "walk onto the way south")
	_check(entry._player.world_location().zone_id == &"snow.eroad3" and entry.active_map_id() == &"snow.outdoor", "Old Pine's unconfigured passage: no transition")
	_check(await MapPlaces.drive_through(tree, entry.outdoor, [&"snow.eroad2", &"snow.eroad1", &"snow.sroad1", &"snow.square"]), "walk back to the square")
	_check(await _take(tree, entry, entry.outdoor, &"snow.square.west"), "real west trigger returns to Inn")
	_check(entry.active_map_id() == &"snow.inn", "back in the Inn")
	await tree.process_frame
	_check(entry.zone_history == [&"snow.inn.main_floor", &"snow.square", &"snow.sroad1", &"snow.eroad1", &"snow.eroad2", &"snow.eroad3", &"snow.eroad2", &"snow.eroad1", &"snow.sroad1", &"snow.square", &"snow.inn.main_floor"], "complete physical zone order, no extra map load: " + str(entry.zone_history))
	_check(entry._player.state.recovery.food == 400 and entry._player.state.recovery.water == 400 and entry._player.state.progression.combat_experience == 0, "walking consumes no invented food/RNG/progression")
	_check(entry.allocator.next_dynamic_sequence == 1 and entry.birth.inventory.registered_item_ids().size() == WorldCounts.of("snow_route", "items"), "one cloth plus the NPC loadouts and the floor items, still exact on round trip (world_counts.json)")
	_check(entry.inn.initialization_count() == 1 and entry.outdoor.initialization_count() == 1, "no scene reinitialization during physical route")
	# Spawning Snow's NPCs drew this many times (world_counts.json); walking draws nothing.
	var spawn_draws: GodotNpcInitializationRandomSource = GodotNpcInitializationRandomSource.new(21, true)
	for draw: int in range(WorldCounts.of("snow_route", "draws")):
		spawn_draws.next_below(10)
	_check(entry.combat_random.capture_random_state().state == GodotCombatRandomSource.new(22, true).capture_random_state().state and entry.world_random.capture_random_state().state == GodotWorldInteractionRandomSource.new(23, true).capture_random_state().state and entry.npc_random.capture_random_state().state == spawn_draws.capture_random_state().state, "route consumes zero gameplay RNG")
	entry.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures}


func _to_square(entry: Entry) -> OldPineMapHandoffResult:
	return entry.handoff_to(&"snow.outdoor", &"snow.square", &"snow.square", SnowWorldDefinitions.SQUARE_ENTRY_SPAWN_ID)


func _continuity(entry: Entry, ids: Array[Object]) -> void:
	for map: WorldResidentMapController in [entry.inn, entry.outdoor]:
		var actual: Array[Object] = [map._player, map._player.state, map._player.state.equipment, map._player.armor, map._inventory, map._stacks, map._item_index, map._item_id_allocator, map._npc_random, map._combat_random, map._world_interaction_random, map._world_simulation_gate]
		for index: int in range(ids.size()):
			_check(actual[index] == ids[index], "exact authority reference " + str(index))
	_check(entry.active_map_child_count() == 1 and entry.resident_map_count() == 2, "two residents / one active")


## Walks onto the passage with the move keys; the location stays valid and one map stays active
## while the boundary is crossed.
func _take(tree: SceneTree, entry: Entry, map: WorldMapController, portal_id: StringName) -> bool:
	var watch: Callable = func() -> void:
		if not entry._player.world_location().is_valid() or entry.active_map_child_count() != 1:
			_failures.append("invalid location/map during physical boundary crossing")
	var taken: bool = await MapPlaces.take_passage(tree, map, portal_id, 600, watch)
	for _frame: int in range(2):
		await tree.physics_frame
		watch.call()
	return taken


func _check(value: bool, label: String) -> void:
	_count += 1
	if not value:
		_failures.append("NGE3: " + label)
