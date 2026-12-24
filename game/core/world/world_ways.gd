class_name WorldWays
extends RefCounted

## The world as someone on foot meets it, for WorldRoute (DECISIONS「箭头指走得通的路」): every map
## cut into the parts one crosses without being stopped (the yard behind a hall that only the
## hall's back door leads to is a part of its own), and the ways from one part to another: a
## passage, a landmark's way, a room's command that carries one off, and the few steps on the
## same ground that a rule or a door a clue finds stands in. Read from the catalog once, which
## keeps it (ContentCatalog.ways()); it knows nothing of who walks (WorldRoute.Walker).


## One way out of a part.
class Way:
	extends RefCounted
	var from_zone: StringName
	var to_zone: StringName
	var from_map: StringName
	var to_map: StringName
	var to_part: int
	## What is taken: a passage, or a room's command; neither when one just walks on.
	var portal: PortalDefinition
	var service: ServiceDefinition
	## The exit rules there that are a gate (ZoneExitRuleDefinition.gate).
	var gates: Array[ZoneExitRuleDefinition] = []
	## The mark of the clue that finds the door in the way; "" when there is none.
	var found_by: String = ""
	## A landmark's way or a room's command: one finds it by looking about, not by walking on.
	var hidden: bool = false


## zone ID -> its part.
var _part_of: Dictionary[StringName, int] = {}
## map ID -> its parts (Array[int]).
var _parts_of_map: Dictionary[StringName, Array] = {}
## Every part's ways out (Array[Way]), by part.
var _ways: Array[Array] = []


func _init(catalog: ContentCatalog) -> void:
	var gates: Dictionary[String, Array] = {}
	for rule: ZoneExitRuleDefinition in catalog.exit_rules():
		if rule.gate:
			_at(gates, _pair(rule.from_zone_id, rule.to_zone_id)).append(rule)
	var clues: Dictionary[String, String] = {}
	for door: DoorDefinition in catalog.doors():
		if not door.found_by.is_empty():
			var sides: Array[StringName] = door.zone_ids()
			clues[_pair(sides[0], sides[1])] = door.found_by
			clues[_pair(sides[1], sides[0])] = door.found_by
	var beside: Dictionary[StringName, Array] = _neighbours(catalog)
	_cut(catalog, beside, gates, clues)
	for zone_id: StringName in beside:
		for next: StringName in beside[zone_id]:
			if _part_of[zone_id] != _part_of[next]:
				_add(catalog, _way(catalog, zone_id, next, gates, clues))
	var landmarks: Dictionary[StringName, bool] = {}
	for landmark: WorldLandmarkDefinition in catalog.landmarks():
		for portal_id: StringName in landmark.portal_ids():
			landmarks[portal_id] = true
	for portal: PortalDefinition in catalog.portals():
		var way: Way = _way(catalog, portal.source_zone_id, portal.destination_zone_id, gates, clues)
		way.portal = portal
		way.hidden = landmarks.has(portal.portal_id)
		_add(catalog, way)
	for service: ServiceDefinition in catalog.services():
		for there: StringName in destinations(catalog, service):
			var way: Way = _way(catalog, service.zone_id, there, {}, {})
			way.service = service
			way.hidden = true
			_add(catalog, way)


## The part `zone_id` lies in; -1 for no zone.
func part_of(zone_id: StringName) -> int:
	return _part_of.get(zone_id, -1)


## The parts of `map_id`: only `zone_id`'s when it is one of that map's.
func parts(map_id: StringName, zone_id: StringName = &"") -> Array[int]:
	var result: Array[int] = []
	result.assign(_parts_of_map.get(map_id, []))
	var part: int = part_of(zone_id)
	if result.has(part):
		result.assign([part])
	return result


## Every way out of `part`.
func ways_from(part: int) -> Array:
	return _ways[part]


## Where a room's command may carry the player: the zone of each branch's first MOVE step, once.
static func destinations(catalog: ContentCatalog, service: ServiceDefinition) -> Array[StringName]:
	var result: Array[StringName] = []
	if service == null or service.act == null:
		return result
	for act: ScriptedAct in service.act.acts:
		var there: StringName = act.moves_to()
		if not there.is_empty() and not result.has(there) and catalog.zone(there) != null:
			result.append(there)
	return result


## The zones one walks into from each zone, on the same map (ContentCatalog.zones_adjacent()). Two
## places that a passage of the map's own joins are two pieces of ground (青石小路 and 忘情谷外): the
## passage is the way between them. Rooms of one name are not taken apart (the 迷阵, the 竹林): which
## of their ways to take is the player's to find, and the arrow stands straight over where it leads.
static func _neighbours(catalog: ContentCatalog) -> Dictionary[StringName, Array]:
	var beside: Dictionary[StringName, Array] = {}
	for zone: ZoneDefinition in catalog.zones():
		beside[zone.zone_id] = []
	for zone: ZoneDefinition in catalog.zones():
		var others: Array[StringName] = zone.link_ids()
		for room_id: StringName in zone.room_ids():
			var room: RoomDefinition = catalog.room(room_id)
			if room == null:
				continue
			for target: StringName in room.exits().values():
				var there: ZoneDefinition = catalog.zone_of_room(target)
				if there != null:
					others.append(there.zone_id)
		for other: StringName in others:
			if other == zone.zone_id or not beside.has(other) or catalog.zone(other).map_id != zone.map_id:
				continue
			if not beside[zone.zone_id].has(other):
				beside[zone.zone_id].append(other)
			if not beside[other].has(zone.zone_id):
				beside[other].append(zone.zone_id)
	for portal: PortalDefinition in catalog.portals():
		var here: ZoneDefinition = catalog.zone(portal.source_zone_id)
		var there: ZoneDefinition = catalog.zone(portal.destination_zone_id)
		if here.map_id == there.map_id and here.display_name != there.display_name:
			beside[here.zone_id].erase(there.zone_id)
			beside[there.zone_id].erase(here.zone_id)
	return beside


## Zones one walks between both ways with nothing in the way are one part.
func _cut(catalog: ContentCatalog, beside: Dictionary[StringName, Array], gates: Dictionary[String, Array], clues: Dictionary[String, String]) -> void:
	for zone: ZoneDefinition in catalog.zones():
		if _part_of.has(zone.zone_id):
			continue
		var part: int = _ways.size()
		_ways.append([])
		if not _parts_of_map.has(zone.map_id):
			_parts_of_map[zone.map_id] = []
		_parts_of_map[zone.map_id].append(part)
		var open: Array[StringName] = [zone.zone_id]
		_part_of[zone.zone_id] = part
		while not open.is_empty():
			var here: StringName = open.pop_back()
			for next: StringName in beside[here]:
				var there_and_back: Array[String] = [_pair(here, next), _pair(next, here)]
				if _part_of.has(next) or there_and_back.any(func(pair: String) -> bool: return gates.has(pair) or clues.has(pair)):
					continue
				_part_of[next] = part
				open.append(next)


func _way(catalog: ContentCatalog, from_zone: StringName, to_zone: StringName, gates: Dictionary[String, Array], clues: Dictionary[String, String]) -> Way:
	var way := Way.new()
	way.from_zone = from_zone
	way.to_zone = to_zone
	way.from_map = catalog.zone(from_zone).map_id
	way.to_map = catalog.zone(to_zone).map_id
	way.to_part = part_of(to_zone)
	way.gates.assign(gates.get(_pair(from_zone, to_zone), []))
	way.found_by = clues.get(_pair(from_zone, to_zone), "")
	return way


## A way that ends where it began, and one nobody is ever let through, is none.
func _add(catalog: ContentCatalog, way: Way) -> void:
	var from_part: int = part_of(way.from_zone)
	if from_part == way.to_part or way.gates.any(func(rule: ZoneExitRuleDefinition) -> bool: return rule.condition == ZoneExitRuleDefinition.Condition.ALWAYS):
		return
	_ways[from_part].append(way)


static func _pair(from_zone: StringName, to_zone: StringName) -> String:
	return "%s>%s" % [from_zone, to_zone]


static func _at(table: Dictionary[String, Array], key: String) -> Array:
	if not table.has(key):
		table[key] = []
	return table[key]
