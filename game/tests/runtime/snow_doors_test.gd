extends "res://tests/runtime/city_doors_test.gd"

## 雪亭镇 has five street doors without portals. The other four houses are roofscape.
const OUTDOOR: StringName = &"snow.outdoor"
const DAY_HINTS: Dictionary[StringName, String] = {
	&"snow.door.tiles": "狗拴着",
	&"snow.door.west": "饮风客栈",
	&"snow.door.cart": "轱辘",
	&"snow.door.lime": "雪亭驿",
	&"snow.door.stove": "坐车",
}


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	var session: WorldSessionController = await _session(tree)
	session.wait_until_phase([&"morning"])
	var map: WorldMapController = await _enter(tree, session, &"snow.square", &"snow.square.inn_entry")
	_check(map != null, "outside 饮风客栈")
	if map != null:
		await _street_doors(tree, session, map)
	session.free()
	await tree.process_frame
	TestDay.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _street_doors(tree: SceneTree, session: WorldSessionController, map: WorldMapController) -> void:
	var spots: Dictionary[StringName, Vector2] = {}
	for entry: ServiceDefinition in GameContent.catalog().services_for_map(OUTDOOR):
		if entry.kind != &"knock":
			continue
		var id: StringName = entry.service_id
		var door: KnockService = map.service(id) as KnockService
		_check(DAY_HINTS.has(id) and door != null and door.keeper() == null and not entry.knock.serves(), "a home, no shop: " + id)
		if door == null or not DAY_HINTS.has(id):
			continue
		_hours(session, entry)
		var zone: StringName = entry.zone_id
		_check(map.place_player(zone, MapPlaces.zone_spot(map, zone)), "start in the street at " + id)
		await _settle(tree)
		_check(not door.in_reach(), "no knock from mid-street at " + id)
		var near: Vector2 = MapPlaces.spot(map, zone, door.anchor(), entry.reach)
		_check(await MapPlaces.drive(tree, map, near), "walk to " + id)
		if not near.is_finite():
			continue
		# The southern tiled house is set back a little from the road. Up to the street edge
		# a hand meets neither wall nor fence, even between the gatepost and the wattle.
		var street: Rect2 = MapPlaces.zone_rect(map, zone).grow(-1)
		var edge: Vector2 = door.anchor().clamp(street.position, street.end)
		_check(not MapPlaces.first_blocked(map, near, edge).is_finite(), "clear approach to " + id)
		_check(door.context_title() == entry.display_name + " · 叩门", "a knock is offered at " + id)
		door.interact()
		_check(door.last_line.contains(DAY_HINTS[id]), "day at %s: %s" % [id, door.last_line])
		door.interact()
		_check(door.last_line == "你又叩了两下。门里没有人再应。", "no second answer at " + id)
		spots[id] = near
	_check(spots.size() == DAY_HINTS.size(), "only the five street-facing homes")
	session.wait_until_phase([&"night"])
	for id: StringName in spots:
		var door: KnockService = map.service(id) as KnockService
		_check(map.place_player(door.definition.zone_id, spots[id]) and door.in_reach(), "return after dark to " + id)
		door.interact()
		_check(door.last_line.begins_with("你叩了叩门。") and not door.last_line.contains(DAY_HINTS[id]), "night at %s: %s" % [id, door.last_line])


func _hours(session: WorldSessionController, entry: ServiceDefinition) -> void:
	var lines: Array[String] = []
	for phase: DayPhaseDefinition in session.day_clock().phases():
		var answer: DoorAnswerTable.Answer = DoorAnswerTable.pick(entry.knock.own, phase.phase_id, session.quest_condition_test())
		var line: String = DoorAnswerTable.line(answer, entry.service_id, phase.phase_id)
		_check(not line.is_empty(), "%s has a local answer at %s" % [entry.service_id, phase.phase_id])
		if not lines.has(line):
			lines.append(line)
	_check(lines.size() >= 4, "early, day, dusk and night at " + entry.service_id)
