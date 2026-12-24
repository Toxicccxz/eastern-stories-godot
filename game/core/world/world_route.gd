class_name WorldRoute
extends RefCounted

## The way from one place to another as one who knows the roads would lead it, over the ways of
## WorldWays: through passages, landmarks and the room commands that carry the player to another
## map (铁链崖's 铁索 down to 黄石隘口), from the very part of the map they stand on. Native
## (任务系统; DECISIONS「任务系统」「箭头指走得通的路」): the quest marker stands over the first of these
## ways, and the 沙盘 lights the same road.
## Pure: it reads the catalog and moves nothing.


## What a hop weighs in guided(). A passage counts one, so the fewest maps win among open roads.
const PLAIN_HOP: int = 1
## More for a map a 指路 leads through that its player has not walked: one keeps to the roads one knows,
## unless these lead nowhere or a long way round.
const UNWALKED_HOP: int = 10
## A landmark's way or a room's command onto a map this walker has been on, a gate that lets one
## through each time for the asking (尚书府's porter): never taken for a plain road, but it goes.
const KNOWN_HOP: int = 100
## A gate that lets this walker in only once something is done (a mark, more experience) is gone
## round where another road goes, and else led to: what it wants is told there.
const GATE_HOP: int = 300
## A landmark's way or a room's command they have not taken, a door whose clue is not found yet.
const HIDDEN_HOP: int = 1000
## A command that would not carry this walker anywhere now, a gate that is not for the likes of them.
const BARRED_HOP: int = 1000000
## 放弃: only for one who cannot get out any other way.
const GIVE_UP_HOP: int = 1000000000


## One hop of the way: a portal, or an act service (one of the two is set). It may lead to another
## part of the same map.
class Step:
	extends RefCounted
	var from_map: StringName
	var to_map: StringName
	var portal: PortalDefinition
	var service: ServiceDefinition

	## The zone the way is taken from.
	func zone_id() -> StringName:
		return portal.source_zone_id if portal != null else service.zone_id


## Who walks it: what the gates, the clues' doors and the rooms' commands answer them now. The
## running map makes one (WorldMapActs.walker()); without one guided() leads anyone who may one
## day walk there, every gate open and every command working.
class Walker:
	extends RefCounted
	var leaver := ZoneExitRuleDefinition.Leaver.new()
	var class_id: StringName = &""
	## The maps they have been on (CharacterState.visited_maps).
	var been: Dictionary[String, int] = {}
	## What the commands look at.
	var facts := ScriptedAct.Facts.new()
	## (zone ID, ScriptedAct.Facts) -> void: that room's flags and who stands in it, for its commands.
	var look_into: Callable = Callable()
	## (ZoneExitRuleDefinition) -> bool: whether one it names is there to stop them; none: always.
	var guarded: Callable = Callable()
	var _carried: Dictionary[StringName, StringName] = {}

	func knows(mark: String) -> bool:
		return int(leaver.marks.get(mark, 0)) != 0

	func refused_by(rule: ZoneExitRuleDefinition) -> bool:
		return rule.refuses(leaver, not guarded.is_valid() or bool(guarded.call(rule)))

	## The zone `service`'s command would put them in now; "" when it would not move them.
	func carried_to(service: ServiceDefinition) -> StringName:
		if not _carried.has(service.service_id):
			if look_into.is_valid():
				look_into.call(service.zone_id, facts)
			var act: ScriptedAct = service.act.act_for(leaver.gender, class_id, facts)
			_carried[service.service_id] = &"" if act == null else act.moves_to()
		return _carried[service.service_id]


## The way from `from_map` to `to_map`: the lightest by the weights above, the hops in order (a
## building's door, then the street's way out of town, then the climb down). `from_zone` and
## `to_zone` say which part of either map is meant (none: any). Empty when one walks there, or no
## way leads there. With `known`, only through those maps (the roads the player has walked; `to_map`
## always counts), or by the others as well (UNWALKED_HOP) with `known_only` off. `walker`: who asks.
static func guided(catalog: ContentCatalog, from_map: StringName, to_map: StringName, known: Dictionary[String, int] = {}, from_zone: StringName = &"", to_zone: StringName = &"", walker: Walker = null, known_only: bool = true) -> Array[Step]:
	var result: Array[Step] = []
	if catalog == null or from_map.is_empty() or to_map.is_empty():
		return result
	var ways: WorldWays = catalog.ways()
	var goals: Array[int] = ways.parts(to_map, to_zone)
	var costs: Dictionary[int, int] = {}
	var came_by: Dictionary[int, WorldWays.Way] = {}
	var open: Array[int] = ways.parts(from_map, from_zone)
	for part: int in open:
		costs[part] = 0
	var there: int = -1
	while not open.is_empty() and there < 0:
		var here: int = open[0]
		for part: int in open:
			if costs[part] < costs[here]:
				here = part
		if goals.has(here):
			there = here
			break
		open.erase(here)
		for way: WorldWays.Way in ways.ways_from(here):
			var walked: bool = known.is_empty() or way.to_map == to_map or known.has(String(way.to_map))
			if not walked and known_only:
				continue
			var cost: int = costs[here] + _weight(ways, way, walker) + (0 if walked else UNWALKED_HOP)
			if not costs.has(way.to_part) or cost < costs[way.to_part]:
				costs[way.to_part] = cost
				came_by[way.to_part] = way
				if not open.has(way.to_part):
					open.append(way.to_part)
	while came_by.has(there):
		var way: WorldWays.Way = came_by[there]
		if way.portal != null or way.service != null:
			result.push_front(_step(way.from_map, way.to_map, way.portal, way.service))
		there = ways.part_of(way.from_zone)
	return result


static func _weight(ways: WorldWays, way: WorldWays.Way, walker: Walker) -> int:
	var weight: int = 0 if way.portal == null else PLAIN_HOP
	if way.hidden:
		weight = KNOWN_HOP if walker != null and way.to_map != way.from_map and walker.been.has(String(way.to_map)) else HIDDEN_HOP
	if way.portal != null and way.portal.gives_up:
		weight += GIVE_UP_HOP
	if not way.found_by.is_empty() and (walker == null or not walker.knows(way.found_by)):
		weight += HIDDEN_HOP
	if walker == null:
		return weight
	for rule: ZoneExitRuleDefinition in way.gates:
		if walker.refused_by(rule):
			weight += BARRED_HOP if rule.about_who else KNOWN_HOP if rule.spends else GATE_HOP
	if way.service != null and ways.part_of(walker.carried_to(way.service)) != way.to_part:
		weight += BARRED_HOP
	return weight


## The first step on `from_map` towards `to_map`; null when there or no way.
static func next_step(catalog: ContentCatalog, from_map: StringName, to_map: StringName) -> Step:
	var steps: Array[Step] = guided(catalog, from_map, to_map)
	return null if steps.is_empty() else steps[0]


## Every way off `map_id` onto another map: its portals, then its act services that move the
## player to a zone of another map (each service once, by the first such step).
static func ways_off(catalog: ContentCatalog, map_id: StringName) -> Array[Step]:
	var result: Array[Step] = []
	for portal: PortalDefinition in catalog.portals_for_map(map_id):
		if portal.destination_map_id != map_id:
			result.append(_step(map_id, portal.destination_map_id, portal, null))
	for service: ServiceDefinition in catalog.services_for_map(map_id):
		var there: StringName = moves_to(catalog, service)
		if not there.is_empty() and there != map_id:
			result.append(_step(map_id, there, null, service))
	return result


static func _step(from_map: StringName, to_map: StringName, portal: PortalDefinition, service: ServiceDefinition) -> Step:
	var step := Step.new()
	step.from_map = from_map
	step.to_map = to_map
	step.portal = portal
	step.service = service
	return step


## The map an act service's command moves the player to (its first MOVE step's zone), or "".
static func moves_to(catalog: ContentCatalog, service: ServiceDefinition) -> StringName:
	var there: Array[StringName] = WorldWays.destinations(catalog, service)
	return &"" if there.is_empty() else catalog.zone(there[0]).map_id
