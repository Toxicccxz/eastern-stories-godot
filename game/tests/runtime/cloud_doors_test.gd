extends "res://tests/runtime/city_doors_test.gd"

## 绮云早市. Walk from the street to each painted door, including the narrow gap between
## the ferry bench and the cargo. The distant manor and 场院前厅 have no street service.
const CLOUD: StringName = &"cloud.outdoor"
const DAY_HINTS: Dictionary[StringName, String] = {
	&"cloud.door.boatman": "船夫",
	&"cloud.door.cargo": "茶篓",
	&"cloud.door.east": "石狮子",
	&"cloud.door.drying": "香茗坊",
}


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	var session: WorldSessionController = await _session(tree)
	session.wait_until_phase([&"morning"])
	var map: WorldMapController = await _enter(tree, session, &"cloud.dukou", &"cloud.dukou.river_return")
	_check(map != null, "arrive at the north bank")
	if map != null:
		await _doors(tree, session, map)
	session.free()
	await tree.process_frame
	TestDay.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _doors(tree: SceneTree, session: WorldSessionController, map: WorldMapController) -> void:
	var spots: Dictionary[StringName, Vector2] = {}
	for entry: ServiceDefinition in GameContent.catalog().services_for_map(CLOUD):
		if entry.kind != &"knock":
			continue
		var id: StringName = entry.service_id
		var door: KnockService = map.service(id) as KnockService
		_check(DAY_HINTS.has(id) and door != null and door.keeper() == null, "a shut door, no shop: " + id)
		if door == null or not DAY_HINTS.has(id):
			continue
		_check_hours(session, entry)
		var near: Vector2 = MapPlaces.spot(map, entry.zone_id, door.anchor(), entry.reach)
		_check(near.is_finite() and map.place_player(entry.zone_id, MapPlaces.zone_spot(map, entry.zone_id)), "approach " + id)
		if not near.is_finite():
			continue
		await _settle(tree)
		_check(not door.in_reach(), "no knock from mid-street at " + id)
		_check(await MapPlaces.drive(tree, map, near), "walk to " + id)
		_check(door.context_title() == entry.display_name + " · 叩门", "the door offers a knock: " + id)
		door.interact()
		_check(door.last_line.contains(DAY_HINTS[id]), "day at %s: %s" % [id, door.last_line])
		door.interact()
		_check(door.last_line == "你又叩了两下。门里没有人再应。", "no second answer from " + id)
		spots[id] = near
	_check(spots.size() == DAY_HINTS.size(), "all four street doors")
	session.wait_until_phase([&"night"])
	for id: StringName in spots:
		var door: KnockService = map.service(id) as KnockService
		_check(map.place_player(door.definition.zone_id, spots[id]) and door.in_reach(), "return after dark to " + id)
		door.interact()
		_check(door.last_line.begins_with("你叩了叩门。") and not door.last_line.contains(DAY_HINTS[id]), "night at %s: %s" % [id, door.last_line])


func _check_hours(session: WorldSessionController, entry: ServiceDefinition) -> void:
	var lines: Array[String] = []
	for phase: DayPhaseDefinition in session.day_clock().phases():
		var answer: DoorAnswerTable.Answer = DoorAnswerTable.pick(entry.knock.own, phase.phase_id, session.quest_condition_test())
		var line: String = DoorAnswerTable.line(answer, entry.service_id, phase.phase_id)
		_check(not line.is_empty(), "%s has a local answer at %s" % [entry.service_id, phase.phase_id])
		if not lines.has(line):
			lines.append(line)
	_check(lines.size() >= 4, "early, day, evening and night at " + entry.service_id)
