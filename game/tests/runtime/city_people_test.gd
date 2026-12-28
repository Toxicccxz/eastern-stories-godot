extends RefCounted

## 京师·人: walk the painted paths, exercise the street actions against the real map,
## and compare the world stream either side of a complete timetable.
const Places := preload("res://tests/support/map_places.gd")
const City := preload("res://tests/runtime/city_doors_test.gd")
const Finance := preload("res://tests/runtime/snow_finance_test.gd")
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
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
		_pass_by_player(map, book)
		_street_crossings(map, book)
		_replay(tree, session, traffic)
		await _clock(tree, map, traffic)
		await _play(tree, session, map)
		await _outlooks(tree, session, city)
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
			if not map.static_nodes().walkable_tile(here) or map._zone_at(here) == null:
				check(false, "%s blocked at %s" % [route.key, here])
				break
		check(true, "walkable %s" % route.key)
	for pair: StreetSchedule.Exchange in book.exchanges:
		check(map.npcs.npc_at_point(pair.first) != null and map.npcs.npc_at_point(pair.second) != null, "two speakers at %s" % pair.first)


## The bend by the bridge wall, a patrol walking abreast and the front
## and rear bearers of a chair all need clearance at each body.
func _pass_by_player(map: WorldMapController, book: StreetSchedule) -> void:
	var original := map.player_body.global_position
	var tested := 0
	for route: StreetSchedule.Route in book.routes:
		match route.key:
			"crossing_day":
				var centre := Places.zone_centre(map, &"city.bridge")
				var bend := 0
				for i: int in route.points.size():
					if route.points[i].distance_to(centre) < route.points[bend].distance_to(centre):
						bend = i
				_cross(map, route, route.distances[bend], false)
				_cross(map, route, route.distances[bend], true)
			"patrol_always":
				_cross(map, route, route.distances[1] - 24.0, false)
			"chair_east_day":
				_cross(map, route, (route.distances[3] + route.distances[4]) / 2.0, false)
			_:
				continue
		tested += 1
	check(tested == 3, "three kinds of passing traffic")
	map.player_body.global_position = original


func _cross(map: WorldMapController, route: StreetSchedule.Route, at: float, moving: bool) -> void:
	var foot := WorldMapTraffic.Foot.new()
	foot.body = Node2D.new()
	map.add_child(foot.body)
	var closest := INF
	var longest := 0.0
	for offset: int in range(-140, 141):
		var walk := StreetSchedule.Walker.new()
		walk.route = route
		walk.role = route.roles[0]
		walk.place(at + offset)
		var player := route.point(at)
		if moving:
			player.x += clampf(float(offset) + 18.0, -50.0, 50.0)
		map.player_body.global_position = player
		var before := foot.body.global_position
		map.traffic._move(foot, walk)
		var spread := walk.role.offset_px().rotated(-foot.turned)
		for point: Vector2 in [foot.body.global_position + spread, foot.body.global_position - spread]:
			closest = minf(closest, player.distance_to(point))
		if offset > -140:
			longest = maxf(longest, before.distance_to(foot.body.global_position))
	check(closest >= MapPlacementValidator.CHARACTER_FOOTPRINT.x and longest < 8.0, "%s passing, moving %s, closest %.2f, longest step %.2f" % [route.key, moving, closest, longest])
	foot.body.free()


## Replay the actual timetable at the crossing below the pillar and the
## two-way escort route. Check the people on both sides of a shoulder pole.
func _street_crossings(map: WorldMapController, book: StreetSchedule) -> void:
	var traffic := WorldMapTraffic.new(map)
	traffic.book = book
	traffic._seed = 11293
	traffic._phase = &"morning"
	var original := map.player_body.global_position
	for sample: Array in [[Vector2(1300, 3732), 13.3], [Vector2(1512, 2352), 40.47]]:
		var player: Vector2 = sample[0]
		map.player_body.global_position = player
		var closest := INF
		var basket := INF
		for frame: int in 181:
			traffic._refresh(360.0 + sample[1] + (frame - 90) / 60.0, 1.0 / 60.0)
			var others := PackedVector2Array()
			for foot: WorldMapTraffic.Foot in traffic.feet.values():
				var at := foot.body.global_position
				if at.distance_to(player) > 260.0:
					continue
				for other: Vector2 in others:
					closest = minf(closest, at.distance_to(other))
				others.append(at)
				if not foot.walker.role.load_kind.is_empty():
					for sign_z: float in [-1.0, 1.0]:
						var load_at := StreetSchedule.Role.BASKET * Vector2(1.0, sign_z)
						basket = minf(basket, player.distance_to(at + load_at.rotated(-foot.turned)))
		check(is_finite(closest) and closest >= 18.0, "oncoming walkers keep room at %s (%.1f)" % [player, closest])
		if sample[1] == 13.3:
			check(is_finite(basket) and basket >= 20.0, "both baskets clear the player (%.1f)" % basket)
		traffic.leave()
	map.player_body.global_position = original


func _replay(tree: SceneTree, session: WorldSessionController, traffic: WorldMapTraffic) -> void:
	# At an exact game second, Continue gathers the same walkers with the same voices.
	session.wait_until_phase([&"noon"])
	traffic.advance(0.0)
	var snapshot: GameSaveSnapshot = City.Work.capture(session)
	check(snapshot != null, "save at the bridge")
	if snapshot == null:
		return
	var restored: OldPineWorldRestoreResult = OldPineWorldRestoreService.build_candidate(snapshot, tree.root)
	check(restored.succeeded(), "restore at the bridge")
	if not restored.succeeded():
		return
	var fresh: WorldSessionController = restored.candidate
	check(fresh.activate_restore_candidate(), "activate at the bridge")
	var replay: WorldMapTraffic = (fresh.active_map() as WorldMapController).traffic
	check(replay.feet.size() == traffic.feet.size() and not replay.feet.is_empty(), "same group on Continue")
	for id: StringName in traffic.feet:
		var foot: WorldMapTraffic.Foot = replay.feet.get(id)
		check(foot != null and foot.walker.line == traffic.feet[id].walker.line and foot.body.global_position == traffic.feet[id].body.global_position, "same voice and position on Continue: %s" % id)
	fresh.free()


func _clock(tree: SceneTree, map: WorldMapController, traffic: WorldMapTraffic) -> void:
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
		var ui: SharedGameplayUI = map.hud()
		ui.nearby.refresh()
		check(ui.interact_with(id) and ui.interaction_open(), "the passer's two actions")
		await tree.process_frame # HUD validates the panel and holds the world.
		await tree.process_frame
		var still: Vector2 = foot.body.global_position
		traffic.advance(1.0)
		check(ui.interaction_open() and ui.session().world_time_held() and foot.body.global_position == still, "popup holds the street")
		check(ui.interaction_panel.press("动手"), "startle from the popup")
		check(foot.running and not map.session.combat_encounter_coordinator().has_active_encounter(), "attacked passer runs without combat")
		for step: int in 60:
			if not traffic.feet.has(id):
				break
			traffic._flee(foot, 0.1)
		check(not traffic.feet.has(id), "left street")


## The street performer on the map: one blow to a beat by the fight's own motions, on guard between two, and at
## ease again when it is over.
func _performs(tree: SceneTree, map: WorldMapController, traffic: WorldMapTraffic, artist: NpcRuntimeState) -> void:
	var view: WorldVoxelView = map.get_node_or_null("MapView") as WorldVoxelView
	if view == null or not view.actors.has(artist.character_id):
		check(false, "the bridge and its performer are drawn")
		return
	var figure: Person = view.actors[artist.character_id].get_child(0)
	var looks: Dictionary = {}
	var jump: float = 0.0
	await tree.process_frame
	await tree.process_frame
	var before: Vector3 = figure.hand(0)
	for frame: int in ceili(traffic.book.show.beat*2.0*60.0):
		await tree.process_frame
		looks[figure.fight_pose] = true
		jump = maxf(jump, figure.hand(0).distance_to(before))
		before = figure.hand(0)
	check(figure.fighting and looks.size() > 20 and jump < 0.6, "the performer goes through his moves (%d poses, %.2f in a frame)" % [looks.size(), jump])
	traffic.elapsed = 0.0 # TEST-ONLY: from the start again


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
	await _performs(tree, map, traffic, artist)
	check(map.place_player(&"city.bridge", Places.spot(map, &"city.bridge", Places.zone_centre(map, &"city.bridge") + Vector2(120,60))), "walk away")
	traffic.advance(9.0)
	check(traffic.artist == null and not state.marks.has(traffic.book.show.mark), "leaving early sees no move")
	map.place_player(&"city.bridge", Places.spot(map, &"city.bridge", at))
	for i: int in 2:
		traffic.watch(artist)
		traffic.advance(traffic.duration + 0.1)
		for action: CombatActionDefinition in skill.action_set().actions():
			check(MoveRecognition.times_seen(state, action.action_id) == 1, "one observation only: %s" % action.action_id)
	Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.COIN, 30, &"000-test-show")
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
		if phase == &"night":
			Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.SILVER, 1, &"000-night-market")
			await _buy(tree, session, map, city, &"city.bridge.soup.1", "夜市馄饨", &"native:city/wontons")
			await _buy(tree, session, map, city, &"city.bridge.nuts.1", "糖炒栗子", &"native:city/chestnuts")
	await city._round_trip(tree, session, "after both night stalls close")
	for issue: String in city._failures:
		check(false, issue)


func _buy(tree: SceneTree, session: WorldSessionController, map: WorldMapController, city: City, point: StringName, key: String, item: StringName) -> void:
	var npc: NpcRuntimeState = map.npcs.npc_at_point(point)
	var vendor: VendorService = city._vendor(map, npc)
	check(vendor != null, "a night vendor: " + key)
	if vendor == null:
		return
	var at: Vector2 = map.runtime_body_for_character(npc.character_id).global_position
	check(map.place_player(&"city.bridge", Places.spot(map, &"city.bridge", at)), "by the night stall")
	await city._settle(tree)
	vendor.interact()
	check(vendor.in_reach() and vendor.panel.visible, "night shop is open")
	var money: int = city._value(session)
	var result: VendorPurchaseResult = vendor.request_purchase(key)
	check(result.delivered and not city._carried(session, item).is_empty(), "bought %s: %s" % [key, result.outcome])
	check(city._value(session) == money - result.price, "paid for " + key)
	map.hud().dismiss_current_panel()
	await city._settle(tree)


func _outlooks(tree: SceneTree, session: WorldSessionController, city: City) -> void:
	var ui: SharedGameplayUI = session.shared_ui()
	for zone: StringName in [&"city.jiulou_2", &"snow.sroad5", &"choyin.platform", &"canyon.road"]:
		var spot: WorldOutlook = WorldOutlook.at_zone(zone)
		var map: WorldMapController = await city._enter(tree, session, zone, spot.point)
		check(map != null, "at the lookout: %s" % zone)
		if map == null:
			continue
		ui.nearby.refresh()
		check(ui.interact_with(spot.point), "look out from %s" % zone)
		check(ui.dialogue_box.is_open() and session.world_time_held(), "time stands still")
		if zone == &"snow.sroad5":
			ui.dialogue_box.close()
		else:
			city._close_box(ui)
		check(not session.world_time_held(), "return from %s" % zone)
