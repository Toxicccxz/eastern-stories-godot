extends RefCounted

## 京师·人: walk the painted paths, exercise the street actions against the real map,
## and compare the world stream either side of a complete timetable.
const Places := preload("res://tests/support/map_places.gd")
const City := preload("res://tests/runtime/city_doors_test.gd")
const Finance := preload("res://tests/runtime/snow_finance_test.gd")
var count: int = 0
var failures: Array[String] = []


func check(ok: bool, note: String) -> void:
	count += 1
	if not ok:
		failures.append(note)


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	var city := City.new()
	var session: WorldSessionController = await city._session(tree, 11293)
	var map: WorldMapController = await city._enter(tree, session, &"city.bridge", &"city.bridge.vendor.1")
	var traffic: WorldMapTraffic = map.traffic
	var book: StreetSchedule = traffic.book
	check(book != null, "painted street timetable")
	if book != null:
		_paths(map, book)
		_clock(map, traffic)
		await _play(tree, session, map)
	session.free()
	await tree.process_frame
	TestDay.restore()
	return {"assertions": count, "failures": failures}


func _paths(map: WorldMapController, book: StreetSchedule) -> void:
	var ids: Dictionary = {}
	for route: StreetSchedule.Route in book.routes:
		check(not ids.has(route.key) and route.speed > 0 and route.interval > 0 and route.length > 0 and not route.roles.is_empty(), route.key)
		ids[route.key] = true
		for role: StreetSchedule.Role in route.roles:
			check(not PersonLooks.card(role.card).is_empty() and not role.lines.is_empty(), role.card)
		for step: int in range(0, ceili(route.length), 8):
			var here: Vector2 = route.point(step)
			if TerrainProbe.blocks_at(map, here) or map._zone_at(here) == null:
				check(false, "%s blocked at %s" % [route.key, here])
				break
		check(true, "walkable %s" % route.key)
	for pair: StreetSchedule.Exchange in book.exchanges:
		check(map.npcs.npc_at_point(pair.first) != null and map.npcs.npc_at_point(pair.second) != null, "two speakers at %s" % pair.first)


func _clock(map: WorldMapController, traffic: WorldMapTraffic) -> void:
	var source: WorldInteractionRandomSource = map.world_interaction_random_source()
	var before: RandomStreamSnapshot = source.capture_random_state()
	var book: StreetSchedule = traffic.book
	var dawn: int = 0
	var noon: int = 0
	var night: int = 0
	var city: int = 0
	var bridge: Vector2 = Places.zone_centre(map, &"city.bridge")
	for t: int in 120:
		for phase: StringName in [&"dawn", &"noon", &"night", &"midnight"]:
			var sample: Array[StreetSchedule.Walker] = book.walkers(phase, t, before.seed)
			for walker: StreetSchedule.Walker in sample:
				if phase == &"midnight":
					check(walker.route.loop, "only patrols after midnight")
				if phase == &"noon":
					city += walker.role.bodies
				var gap: Vector2 = walker.at - bridge
				if absf(gap.x - gap.y) < 965 and absf(gap.x + gap.y) < 830:
					match phase:
						&"dawn": dawn += walker.role.bodies
						&"noon": noon += walker.role.bodies
						&"night": night += walker.role.bodies
	print("street density at bridge dawn/day/night, total day: ", [dawn/120.0, noon/120.0, night/120.0, city/120.0])
	check(dawn > noon and night > noon, "the two markets are busier")
	check(noon >= 4*120 and noon <= 6*120, "B at the bridge")
	var saved: Array[StreetSchedule.Walker] = book.walkers(&"morning", 14.75, before.seed)
	var replay: Array[StreetSchedule.Walker] = book.walkers(&"morning", 14.75, before.seed)
	check(saved.size() == replay.size() and not saved.is_empty(), "stable cast")
	for i: int in saved.size():
		check(saved[i].at == replay[i].at and saved[i].id == replay[i].id and saved[i].line == replay[i].line, "clock + seed, same street")
	check(before.state == source.capture_random_state().state, "no draw")
	traffic.advance(0.0)
	var bodies: int = 0
	for foot: WorldMapTraffic.Foot in traffic.feet.values():
		bodies += foot.walker.role.bodies
		check(map.runtime_body_for_character(foot.walker.id) == null and map.npcs.find_resident_npc(foot.walker.id) == null, "not a resident")
	check(bodies > 0 and bodies <= book.limit, "body cap")
	var foot: WorldMapTraffic.Foot = traffic.feet.values()[0]
	var id: StringName = foot.walker.id
	var spot: Vector2 = foot.body.global_position
	var zone: WorldPhysicalZoneArea2D = map._zone_at(spot)
	if zone != null:
		check(map.place_player(zone.zone_id, Places.spot(map, zone.zone_id, spot)), "beside a passer")
		traffic.address(id, true)
		check(foot.running and not map.session.combat_encounter_coordinator().has_active_encounter(), "attacked passer runs without combat")
		for step: int in 60:
			if not traffic.feet.has(id):
				break
			traffic._flee(foot, 0.1)
		check(not traffic.feet.has(id), "left street")


func _play(tree: SceneTree, session: WorldSessionController, map: WorldMapController) -> void:
	var traffic: WorldMapTraffic = map.traffic
	var artist: NpcRuntimeState = map.npcs.npc_at_point(traffic.book.show.point)
	var at: Vector2 = map.runtime_body_for_character(artist.character_id).global_position
	check(map.place_player(&"city.bridge", Places.spot(map, &"city.bridge", at)), "at the performer")
	var state: CharacterState = session.player_runtime().state
	var skill: SkillDefinition = GameContent.catalog().skill(traffic.book.show.skill)
	check(skill.action_set() != null and not skill.action_set().actions().is_empty(), "a real school")
	traffic.watch(artist)
	check(traffic.artist == artist, "artist starts")
	check(map.place_player(&"city.bridge", Places.spot(map, &"city.bridge", Places.zone_centre(map, &"city.bridge") + Vector2(120,60))), "walk away")
	traffic.advance(9.0)
	check(traffic.artist == null and not state.marks.has(traffic.book.show.mark), "leaving early sees no move")
	map.place_player(&"city.bridge", Places.spot(map, &"city.bridge", at))
	for i: int in 2:
		traffic.watch(artist)
		traffic.advance(traffic.duration + 0.1)
		for action: CombatActionDefinition in skill.action_set().actions():
			check(MoveRecognition.times_seen(state, action.action_id) == 1, "one observation only: %s" % action.action_id)
	Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.COIN, 10, &"000-test-show")
	var city := City.new()
	var money: int = city._value(session)
	traffic.tip(artist)
	check(city._value(session) == money - 5, "five wen for the line")
	await city._round_trip(tree, session, "after watching the street performer")
	for phase: StringName in [&"evening", &"night", &"midnight", &"dawn"]:
		session.wait_until_phase([phase])
		for key: StringName in [&"city.bridge.soup.1", &"city.bridge.nuts.1"]:
			var npc: NpcRuntimeState = map.npcs.npc_at_point(key)
			check(npc != null and npc.exists_in_map == (phase != &"dawn"), "night shop %s at %s" % [key,phase])
	for issue: String in city._failures:
		check(false, issue)
