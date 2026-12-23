extends RefCounted

## DECISIONS「同伴不堵门」: whoever goes along with the player never shuts them in. Three halves:
## at every doorway between two rooms of one map, from either side, and wherever a way from another map
## lands the player, where a companion comes to stand leaves the room open (worked out over the ground,
## not walked); led into a room with one door, they are walked round on the way out; and where one does
## stand in the way (a throat, a save from before, one told to wait there), leaning on them walks through —
## two of them side by side too, and one who has the player wedged against a wall.

const SaveCheck := preload("res://tests/support/save_check.gd")

## The lattice a body's circle is tried on, a little smaller than the body so that touching a wall
## is no hit.
const STEP: float = 8.0
const FIT_RADIUS: float = 16.7
const BODIES_APART: float = 33.7
## Two bodies this far apart are clear of each other.
const PARTED: float = 34.5
## How far past the edge of a room its zone is told the player came in, and where across it.
const CROSSED_PX: float = 6.6
const ACROSS: Array[float] = [-0.95, -0.5, 0.0, 0.5, 0.95]
## A wider way than this is no doorway.
const DOORWAY_PX: float = 166.0
## Whoever comes in with the player walks no further than this from the doorway to stand by them (round a
## wall's end or a hedge at most, not all the way round a building).
const WALKS_IN_PX: float = 420.0
## A walk out past one person leaned on takes about 0.8 s: less and they were let past at once, more and
## it took the full second's push (world time by physics frames, whatever the machine).
const LEANED_FROM: float = 0.7
const LEANED_TO: float = 1.2
## World time each physics frame of a walk: the suites hold the session's _process.
const FRAME_SECONDS: float = 1.0 / 60.0

## Rooms with one door a companion is led into by the story, each with the room it opens from, who
## comes along and the door that is shut there.
const LED: Array[Array] = [
	[&"niling.corridor", &"niling.cell_shitou", &"niling.cell_huo.huo_zheng.1", &"niling.cell_shitou.door"],
	[&"guanbei.palace_yard", &"guanbei.drill", &"guanbei.drill.guo_cheng.1", &""],
	[&"fanfang.shield_yard", &"fanfang.hall", &"guanbei.market.luca.1", &""],
	[&"cloud.biaoju_yard", &"cloud.biaoju_account", &"cloud.biaoju_account.wen_luxue.1", &""],
]
const SHITOU: StringName = &"niling.cell_shitou.shitou.1"
## An ordinary man at his own work: 雪亭镇's 店小二.
const WAITER: StringName = &"snow.inn.main_floor.inn.waiter.1"
## Where leaning found nobody: [from, into, where the two stand past the doorway (the way in, across it),
## where the player stands]. Two side by side, whom the walk meets in turn; a gap between one of them and a
## wall, where the walk meets the wall alone; and one standing off a wall the player slides along, who is
## to the side of the way held and a little behind (the other of the two out of the way).
const WEDGED: Array[Array] = [
	[&"niling.yard", &"niling.store", Vector2(72, -17), Vector2(72, 17), Vector2(128, 0)],
	[&"niling.counting", &"niling.alchemy", Vector2(56, -27), Vector2(56, 19), Vector2(104, 0)],
	[&"niling.side_door", &"niling.goods_path", Vector2(46, 53), Vector2(97, 8), Vector2(46, 87)],
	[&"goathill.cavern1", &"goathill.cavern4", Vector2(48, -49), Vector2(48, 300), Vector2(80, -124)],
	[&"snow.inn_2f", &"snow.e_room", Vector2(99, -11), Vector2(99, 300), Vector2(144, -20)],
]
## Those rooms and the emperor's study, whose door is shut from whichever side one enters.
const NEVER_SHUT: Array[StringName] = [&"niling.cell_shitou", &"guanbei.drill", &"guanbei.side_hall", &"fanfang.hall", &"cloud.biaoju_account", &"imperial.study"]

var _count: int = 0
var _failures: Array[String] = []
var _leans: int = 0
## Where the lattice's cell (0, 0) is: the doorway or the landing looked at.
var _origin: Vector2 = Vector2.ZERO


func _check(condition: bool, label: String) -> void:
	_count += 1
	if not condition:
		_failures.append(label)


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var session: WorldSessionController = await SaveCheck.new_session(tree)
	_send_everybody_else_away(session)
	for led: Array in LED:
		await _in_and_out(tree, session, led)
	await _from_one_to_the_other(tree, session)
	session = await _in_the_way(tree, session)
	await _side_by_side(tree, session)
	await _two_come_after(tree, session)
	await _walks_in_all_the_same(tree, session)
	await _every_doorway(tree, session)
	session.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures.duplicate()}


## Every doorway between two rooms of one map, from either side: the player comes through it at five
## places, a companion takes their spot, and what the player could walk to from the door is still theirs;
## the spot is one the companion gets to without a long way round.
## And every way from another map: the same from where it lands them.
func _every_doorway(tree: SceneTree, session: WorldSessionController) -> void:
	for npc: NpcRuntimeState in session.world_npcs():
		session.world_map_of(npc.world_location().map_id).npcs.leave_for_good(npc) # Nobody's body in the measure.
	# Each map is left again before its 3D view is up: with it built at once this takes a minute more.
	TestFeel.use_shipped()
	var crossings: int = 0
	var landings: int = 0
	var shut: Array[String] = []
	var shut_landing: Array[String] = []
	var far_round: Array[String] = []
	var blind: Array[StringName] = []
	var measured: Dictionary[StringName, bool] = {}
	for map: WorldMapController in session.world_maps():
		var edges: Array[Array] = _edges(map)
		if not await _onto(tree, session, map):
			_check(false, "the player onto %s" % map.map_id())
			continue
		for door: WorldDoor in map.static_nodes().doors:
			map.set_door_open(door.door_id, true)
		await tree.physics_frame
		await tree.physics_frame
		var stood: Vector2 = map.player_body.global_position
		for edge: Array in edges:
			for doorway: Array in _doorways(map, edge):
				var room: WorldPhysicalZoneArea2D = edge[0]
				measured[room.zone_id] = true
				_origin = doorway[0]
				var free: Dictionary[Vector2i, bool] = _free_round(map, edge[3])
				# Where the way out bends off at once, from the middle of the doorway itself.
				var at_door: Array[Vector2i] = _cells_before(free, float(doorway[1]), edge[3])
				if at_door.is_empty() and free.has(Vector2i.ZERO):
					at_door = [Vector2i.ZERO]
				if at_door.is_empty():
					blind.append(room.zone_id)
				var alone: Dictionary[Vector2i, bool] = _reached(free, at_door, Vector2.INF)
				for share: float in ACROSS:
					map.player_body.global_position = (doorway[0] as Vector2) + (edge[3] as Vector2) * CROSSED_PX + _along(edge) * share * float(doorway[1]) / 2.0
					if not room.contains_center(map.player_body.global_position):
						continue
					crossings += 1
					var spot: Vector2 = map.npc_walker().follower_spot(&"nobody", map.location_for_zone(room.zone_id))
					if _cut_off(alone, _reached(free, at_door, spot), room, spot):
						shut.append("%s at %s" % [room.zone_id, Vector2i(doorway[0])])
						_check(not NEVER_SHUT.has(room.zone_id), "%s: a companion at %s shuts in who came by %s" % [room.zone_id, spot, map.player_body.global_position])
					var walk: float = _walk_length(map, spot)
					if walk > WALKS_IN_PX:
						far_round.append("%s at %s: %.0f px" % [room.zone_id, Vector2i(doorway[0]), walk])
		for portal: PortalDefinition in GameContent.catalog().portals():
			if portal.destination_map_id != map.map_id() or portal.source_map_id == map.map_id():
				continue
			landings += 1
			var room: WorldPhysicalZoneArea2D = map.physical_zone(portal.destination_zone_id)
			_origin = map.resolve_spawn_marker(portal.destination_spawn_point_id).global_position
			map.player_body.global_position = _origin
			var spot: Vector2 = map.npc_walker().follower_spot(&"nobody", map.location_for_zone(room.zone_id))
			var free: Dictionary[Vector2i, bool] = _free_round(map, Vector2.ZERO)
			var here: Array[Vector2i] = [Vector2i.ZERO]
			if _cut_off(_reached(free, here, Vector2.INF), _reached(free, here, spot), room, spot):
				shut_landing.append(String(portal.portal_id))
		map.player_body.global_position = stood
		map.player_body.placed()
	TestFeel.restore()
	_check(crossings > 2000 and NEVER_SHUT.all(func(zone_id: StringName) -> bool: return measured.has(zone_id)), "every doorway tried: %d crossings" % crossings)
	# What is left (fourteen, at six doorways): two throats where nearly any spot close by is in the way, and the
	# edge of four doorways one can go round. Leaning gets one through.
	_check(shut.size() * 200 <= crossings, "%d of %d crossings leave a companion in the way: %s" % [shut.size(), crossings, shut])
	_check(landings > 300 and shut_landing.is_empty(), "%d of %d ways from another map leave a companion in the way: %s" % [shut_landing.size(), landings, shut_landing])
	_check(far_round.is_empty(), "nobody runs a long way round to stand by the player: %s" % [far_round])
	_check(blind.is_empty(), "doorways with no ground to go by: %s" % [blind])


## How far it is to walk from where the player stands to a spot (INF: nobody gets there).
func _walk_length(map: WorldMapController, spot: Vector2) -> float:
	var path: PackedVector2Array = map.npc_walker().path_across(map.player_body, spot)
	if path.is_empty():
		return INF
	var length: float = 0.0
	var from: Vector2 = map.player_body.global_position
	for at: Vector2 in path:
		length += from.distance_to(at)
		from = at
	return length


## Into the room behind the player and out again, with nobody leaned on.
func _in_and_out(tree: SceneTree, session: WorldSessionController, led: Array) -> void:
	var outside: StringName = led[0]
	var inside: StringName = led[1]
	var map: WorldMapController = await _go_to(tree, session, outside, inside)
	_check(_solid_at_home(session, led[2]), "%s, not come along yet, on their own spot: as solid as anyone" % led[2])
	var npc: NpcRuntimeState = await _bring(tree, session, map, led[2])
	if not (led[3] as StringName).is_empty():
		map.set_door_open(led[3], true)
	var body: WorldCharacterBody2D = map.runtime_body_for_character(npc.character_id)
	_leans = 0
	map.player_body.leaned_on.connect(_on_lean)
	_check(await _walk_to(tree, session, map, inside) and await _comes_after(tree, session, map, npc, inside), "%s comes into %s: at %s in %s, the player at %s" % [led[2], inside, body.global_position, npc.world_location().zone_id, map.player_body.global_position])
	_check(await _walk_to(tree, session, map, outside) and _leans == 0, "out of %s again past %s at %s, the player at %s, leaned %d times" % [inside, led[2], body.global_position, map.player_body.global_position, _leans])
	map.player_body.leaned_on.disconnect(_on_lean)
	npc.set_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER, false)


func _solid_at_home(session: WorldSessionController, point_id: StringName) -> bool:
	for map: WorldMapController in session.world_maps():
		for npc: NpcRuntimeState in map.npc_runtimes():
			if npc.spawn_point_id == point_id:
				var body: WorldCharacterBody2D = map.runtime_body_for_character(npc.character_id)
				return not npc.has_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER) and not map.npc_life.lets_past(body) and not map.npc_life.off_their_place(body)
	return false


## TEST-ONLY: only those who come along are left in the world, so nobody sets on the player.
func _send_everybody_else_away(session: WorldSessionController) -> void:
	var stay: Array[StringName] = [SHITOU, WAITER]
	for led: Array in LED:
		stay.append(led[2])
	for map: WorldMapController in session.world_maps():
		for npc: NpcRuntimeState in map.npc_runtimes().duplicate():
			if not stay.has(npc.spawn_point_id):
				map.npcs.leave_for_good(npc)


func _on_lean(_other: WorldCharacterBody2D) -> void:
	_leans += 1


## Between a man at his own work and a companion, a key held toward the one and then, never letting go, the
## key toward the other: the push does not stay with the man, who lets nobody past and is behind now.
func _from_one_to_the_other(tree: SceneTree, session: WorldSessionController) -> void:
	TestFeel.use()
	var map: WorldMapController = session.world_map_of(&"snow.inn")
	_check(await _onto(tree, session, map), "the player onto snow.inn")
	var waiter: NpcRuntimeState = MapPlaces.npc_at(session, WAITER)
	var inside: StringName = waiter.world_location().zone_id
	var between: Vector2 = map.runtime_body_for_character(waiter.character_id).global_position + Vector2(23, 26)
	var huo: NpcRuntimeState = await _bring(tree, session, map, &"niling.cell_huo.huo_zheng.1")
	var body: WorldCharacterBody2D = map.runtime_body_for_character(huo.character_id)
	_put(map, huo, inside, between + Vector2(34.5, 0))
	_check(map.place_player(inside, between), "the player between the 店小二 and 霍铮, touching both")
	await tree.physics_frame
	await tree.physics_frame
	for frame: int in 30:
		MapRoute.press_toward(map.player_body, Vector2.UP)
		await tree.physics_frame
	_check(map.player_body.global_position.distance_to(between) < 4.0 and not map.player_body.is_passing(body), "held up by the 店小二")
	var took: float = -1.0
	for frame: int in 120:
		MapRoute.press_toward(map.player_body, Vector2.RIGHT)
		await tree.physics_frame
		if map.player_body.is_passing(body):
			took = frame / 60.0
			break
	MapPlaces.release()
	_check(took > 0.0 and took < LEANED_TO, "then on to 霍铮, who lets one past: %.2f s" % took)
	huo.set_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER, false)
	await tree.physics_frame
	TestFeel.restore()


## Where a companion does stand in the doorway (as every save made before this had them), leaning on
## them walks through: here, and after Continue; one told to wait there too, two in a row, one lying
## senseless. On their own spot, or before they ever came along, they are as solid as anyone.
func _in_the_way(tree: SceneTree, session: WorldSessionController) -> WorldSessionController:
	var outside: StringName = &"niling.corridor"
	var inside: StringName = &"niling.cell_shitou"
	var map: WorldMapController = await _go_to(tree, session, outside, inside)
	map.set_door_open(&"niling.cell_shitou.door", true)
	var huo: NpcRuntimeState = await _bring(tree, session, map, &"niling.cell_huo.huo_zheng.1")
	var door: Array = _door_between(map, outside, inside)
	var inward: Vector2 = door[1]
	var in_line: Vector2 = (door[0] as Vector2) + inward * 60.0
	var body: WorldCharacterBody2D = map.runtime_body_for_character(huo.character_id)
	# As the player has it: the walk eases and rounds corners.
	TestFeel.use()
	await _stand(tree, map, inside, (door[0] as Vector2) + inward * 110.0)
	_put(map, huo, inside, in_line)
	await tree.physics_frame
	var took: float = await _out_by(tree, session, map, door, outside, 3.0)
	_check(took > LEANED_FROM and took < LEANED_TO, "leaning on 霍铮 in the doorway walks through him: %.2f s" % took)
	_check(body.global_position == in_line and map.player_body.get_collision_exceptions().is_empty() and not map.player_body.is_passing(body), "he has not moved, and is solid once the two are apart")

	# The same from a save made shut in, and from one made half way through him: the two overlap as the
	# world comes back.
	for apart: float in [50.0, 12.0]:
		var stood: Vector2 = in_line + inward * apart
		_check(map.place_player(inside, stood), "the player %d px from 霍铮" % apart)
		await tree.physics_frame
		await tree.physics_frame
		var why: Array[String] = []
		var again: WorldSessionController = await SaveCheck.come_back(tree, session, why, true)
		_check(again != null, "the save made %d px from him comes back: %s" % [apart, why])
		if again == null:
			TestFeel.restore()
			return await SaveCheck.new_session(tree) if not is_instance_valid(session) else session
		session = again
		map = session.active_map() as WorldMapController
		map.set_door_open(&"niling.cell_shitou.door", true)
		huo = MapPlaces.npc_at(session, &"niling.cell_huo.huo_zheng.1")
		body = map.runtime_body_for_character(huo.character_id)
		await tree.physics_frame
		# Half way through him the two come back solid: the player is pushed off him, no further than that.
		var pushed: float = map.player_body.global_position.distance_to(stood)
		_check(body.global_position.distance_to(in_line) < 1.0 and pushed < maxf(PARTED - apart, 1.0) and session.player_runtime().world_location().zone_id == inside, "Continue: both where they stood (%s, %s)" % [body.global_position - in_line, map.player_body.global_position - stood])
		var refused: String = SaveCheck.refusal(session)
		_check(refused.is_empty(), "and the journey can be saved from there: %s" % refused)
		took = await _out_by(tree, session, map, door, outside, 3.0)
		_check(took > LEANED_FROM and took < LEANED_TO, "out after Continue, %d px from him: %.2f s" % [apart, took])

	# Told to wait there (「等我」 clears the following): off his own spot he still lets one by.
	huo.set_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER, false)
	await _stand(tree, map, inside, (door[0] as Vector2) + inward * 110.0)
	took = await _out_by(tree, session, map, door, outside, 3.0)
	_check(took > LEANED_FROM and took < LEANED_TO, "one told to wait in the doorway: %.2f s" % took)
	huo.set_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER, true)

	# 石头 too (he goes along since 霍铮 came to his cell), one behind the other.
	var shitou: NpcRuntimeState = MapPlaces.npc_at(session, SHITOU)
	_put(map, shitou, inside, in_line + inward * 36.0)
	await _stand(tree, map, inside, in_line + inward * 80.0)
	took = await _out_by(tree, session, map, door, outside, 4.0)
	_check(took > 0.0 and took < 2.4 and map.player_body.get_collision_exceptions().is_empty(), "two of them in a row: %.2f s" % took)

	# In a fight nobody lets one by (TEST-ONLY: at odds with somebody).
	_check(map.npc_life.lets_past(body), "霍铮 going along lets one past")
	huo.relationship.add_opponent(&"somebody")
	_check(not map.npc_life.lets_past(body) and not map.npc_life.off_their_place(body), "in a fight he does not")
	_put(map, shitou, inside, in_line + inward * 500.0)
	await _stand(tree, map, inside, in_line + inward * 50.0)
	took = await _out_by(tree, session, map, door, outside, 2.0)
	_check(took < 0.0, "he is as solid as a wall then, two seconds of pushing: %.2f s" % took)
	huo.relationship.remove_opponent(&"somebody")

	# Someone who never goes along, at their own spot as solid as a wall, stepped over when they lie senseless.
	var waiter: NpcRuntimeState = MapPlaces.npc_at(session, WAITER)
	var inn: WorldMapController = session.world_map_of(&"snow.inn")
	var at_work: WorldCharacterBody2D = inn.runtime_body_for_character(waiter.character_id)
	_check(_solid_at_home(session, WAITER), "the 店小二 at his work: solid")
	waiter.set_life_status(CharacterRuntimeLifeStatus.Value.UNCONSCIOUS) # TEST-ONLY: knocked out
	_check(inn.npc_life.lets_past(at_work), "lying senseless he is stepped over")
	waiter.set_life_status(CharacterRuntimeLifeStatus.Value.ACTIVE)
	# Left in the doorway by a scene, he is no companion: a lean does nothing, a full second's push does.
	_put(map, huo, inside, in_line + inward * 400.0)
	_put(map, shitou, inside, in_line + inward * 500.0)
	await _bring(tree, session, map, WAITER)
	waiter.set_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER, false)
	_put(map, waiter, inside, in_line)
	await _stand(tree, map, inside, (door[0] as Vector2) + inward * 110.0)
	at_work = map.runtime_body_for_character(waiter.character_id)
	_check(not map.npc_life.lets_past(at_work) and map.npc_life.off_their_place(at_work), "off his own spot, no companion")
	took = await _out_by(tree, session, map, door, outside, 4.0)
	_check(took > WorldCharacterBody2D.LEAN_SECONDS + 0.6 and took < 2.6, "through him after a full push: %.2f s" % took)
	map.npcs.leave_for_good(waiter)
	TestFeel.restore()
	return session


## Two of them in the doorway side by side, or one who has the player against a wall: eight keys, held as a
## hand holds them, still get out.
func _side_by_side(tree: SceneTree, session: WorldSessionController) -> void:
	TestFeel.use()
	for wedged: Array in WEDGED:
		var outside: StringName = wedged[0]
		var inside: StringName = wedged[1]
		var map: WorldMapController = await _go_to(tree, session, outside, inside)
		for each: WorldDoor in map.static_nodes().doors:
			map.set_door_open(each.door_id, true)
		var door: Array = _door_between(map, outside, inside)
		var inward: Vector2 = door[1]
		var past := func(offset: Vector2) -> Vector2:
			return (door[0] as Vector2) + inward * offset.x + inward.orthogonal() * offset.y
		var two: Array[NpcRuntimeState] = [await _bring(tree, session, map, &"niling.cell_huo.huo_zheng.1"), await _bring(tree, session, map, SHITOU)]
		for index: int in 2:
			_put(map, two[index], inside, past.call(wedged[2 + index]))
		_check(map.place_player(inside, past.call(wedged[4])), "%s: the player at %s" % [inside, past.call(wedged[4])])
		await tree.physics_frame
		await tree.physics_frame
		var took: float = await _out_by_keys(tree, session, map, door, outside)
		_check(took > 0.0 and took < 3.0, "%s: out past two at %s and %s in %.2f s, the player at %s" % [inside, past.call(wedged[2]), past.call(wedged[3]), took, map.player_body.global_position])
	TestFeel.restore()


## Two of them behind the player where no spot near is clear of the way in: each finds one of their own
## further on, not the same pixel.
func _two_come_after(tree: SceneTree, session: WorldSessionController) -> void:
	for ways: Array in [[&"lancheng.bellsmith", &"lancheng.white_street"], [&"lancheng.xiao_house", &"lancheng.white_street"]]:
		var inside: StringName = ways[1]
		var map: WorldMapController = await _go_to(tree, session, ways[0], inside)
		var door: Array = _door_between(map, ways[0], inside)
		var two: Array[NpcRuntimeState] = [await _bring(tree, session, map, &"niling.cell_huo.huo_zheng.1"), await _bring(tree, session, map, SHITOU)]
		for frame: int in 60:
			MapRoute.press_toward(map.player_body, door[1])
			session.advance_npc_heartbeat(FRAME_SECONDS)
			await tree.physics_frame
		MapPlaces.release()
		_check(await _comes_after(tree, session, map, two[0], inside) and await _comes_after(tree, session, map, two[1], inside), "both come into %s, the player at %s" % [inside, map.player_body.global_position])
		var apart: float = map.runtime_body_for_character(two[0].character_id).global_position.distance_to(map.runtime_body_for_character(two[1].character_id).global_position)
		_check(apart >= MapPlacementValidator.CHARACTER_FOOTPRINT.x, "%s: they stand %.1f px from each other" % [inside, apart])
		for npc: NpcRuntimeState in two:
			npc.set_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER, false)


## Where the spot clear of the way in has no way to it (another ledge of the same room), they walk to a free
## one beside the player: nobody is set down in front of the player's eyes.
func _walks_in_all_the_same(tree: SceneTree, session: WorldSessionController) -> void:
	var outside: StringName = &"goathill.canyon1"
	var inside: StringName = &"goathill.canyon2"
	var map: WorldMapController = await _go_to(tree, session, outside, inside)
	var door: Array = _door_between(map, outside, inside)
	for back: float in [60.0, 61.0, 62.0, 63.0]:
		await _stand(tree, map, outside, (door[0] as Vector2) - (door[1] as Vector2) * back)
		var npc: NpcRuntimeState = await _bring(tree, session, map, &"niling.cell_huo.huo_zheng.1")
		var body: WorldCharacterBody2D = map.runtime_body_for_character(npc.character_id)
		var last: Vector2 = body.global_position
		var most: float = 0.0
		for frame: int in 240:
			if frame < 40:
				MapRoute.press_toward(map.player_body, door[1])
			else:
				MapPlaces.release()
			session.advance_npc_heartbeat(FRAME_SECONDS)
			await tree.physics_frame
			most = maxf(most, body.global_position.distance_to(last))
			last = body.global_position
		_check(npc.world_location().zone_id == inside and most < 20.0, "from %.0f px he walks into %s, %.0f px at most in a frame (in %s)" % [back, inside, most, npc.world_location().zone_id])
		npc.set_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER, false)


# --- walking ----------------------------------------------------------------------------------


## The player in `outside`, before the door into `inside`.
func _go_to(tree: SceneTree, session: WorldSessionController, outside: StringName, inside: StringName) -> WorldMapController:
	var map: WorldMapController = session.world_map_of(MapPlaces.map_of(outside))
	await _onto(tree, session, map)
	var door: Array = _door_between(map, outside, inside)
	await _stand(tree, map, outside, (door[0] as Vector2) - (door[1] as Vector2) * 100.0)
	return map


## The player on the free spot nearest `point`.
func _stand(tree: SceneTree, map: WorldMapController, zone_id: StringName, point: Vector2) -> void:
	_check(map.place_player(zone_id, MapPlacementValidator.nearest_character_position(map, zone_id, point)), "the player at %s in %s" % [point, zone_id])
	await tree.physics_frame
	await tree.physics_frame


## Somebody of another place beside the player, following them (TEST-ONLY: no story played).
func _bring(tree: SceneTree, session: WorldSessionController, map: WorldMapController, point_id: StringName) -> NpcRuntimeState:
	var npc: NpcRuntimeState = MapPlaces.npc_at(session, point_id)
	npc.set_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER, true)
	for other: WorldMapController in session.world_maps():
		if other != map and other.find_resident_npc(npc.character_id) != null:
			session.bring_npc_onto(npc, other, map, session.player_runtime().world_location().zone_id)
	_check(map.npcs.bring_beside_player(npc), "%s beside the player" % point_id)
	await tree.physics_frame
	await tree.physics_frame
	return npc


func _put(map: WorldMapController, npc: NpcRuntimeState, zone_id: StringName, point: Vector2) -> void:
	map.npc_walker().cancel(npc.character_id)
	map.runtime_body_for_character(npc.character_id).global_position = point
	npc.set_world_location(map.location_for_zone(zone_id))


## The player walks into `zone_id` as a player does, the world going on meanwhile.
func _walk_to(tree: SceneTree, session: WorldSessionController, map: WorldMapController, zone_id: StringName) -> bool:
	var tick: Callable = func() -> void: session.advance_npc_heartbeat(FRAME_SECONDS)
	tree.physics_frame.connect(tick)
	var there: bool = await MapPlaces.drive_to_zone(tree, map, zone_id)
	tree.physics_frame.disconnect(tick)
	return there and session.player_runtime().world_location().zone_id == zone_id


## `npc` has followed the player into `zone_id` and stands there.
func _comes_after(tree: SceneTree, session: WorldSessionController, map: WorldMapController, npc: NpcRuntimeState, zone_id: StringName) -> bool:
	for frame: int in 600:
		if npc.world_location().zone_id == zone_id and not map.npc_walker().is_walking(npc.character_id):
			break
		session.advance_npc_heartbeat(FRAME_SECONDS)
		await tree.physics_frame
	# Its collision comes back at the end of the frame its walk ends in.
	await tree.physics_frame
	await tree.physics_frame
	return npc.world_location().zone_id == zone_id and not map.npc_walker().is_walking(npc.character_id)


## Holds the move keys toward the doorway until the player stands in `zone_id` beyond it; the
## seconds it took, or -1.0 when `seconds` were not enough.
func _out_by(tree: SceneTree, session: WorldSessionController, map: WorldMapController, door: Array, zone_id: StringName, seconds: float) -> float:
	var beyond: Vector2 = (door[0] as Vector2) - (door[1] as Vector2) * 40.0
	var took: float = -1.0
	for frame: int in roundi(seconds * 60.0):
		MapRoute.press_toward(map.player_body, beyond - map.player_body.global_position)
		await tree.physics_frame
		if session.player_runtime().world_location().zone_id == zone_id:
			took = frame / 60.0
			break
	# On to the far side of it: apart from whoever stood there.
	for frame: int in 12:
		MapRoute.press_toward(map.player_body, beyond - map.player_body.global_position)
		await tree.physics_frame
	MapPlaces.release()
	await tree.physics_frame
	return took


## The same with eight keys: the way nearest the doorway, changed a few times a second.
func _out_by_keys(tree: SceneTree, session: WorldSessionController, map: WorldMapController, door: Array, zone_id: StringName) -> float:
	var beyond: Vector2 = (door[0] as Vector2) - (door[1] as Vector2) * 40.0
	var held: Vector2 = Vector2.ZERO
	var took: float = -1.0
	for frame: int in 360:
		if frame % 9 == 0:
			held = Vector2.from_angle(snappedf((beyond - map.player_body.global_position).angle(), PI / 4.0))
		MapRoute.press_toward(map.player_body, held)
		await tree.physics_frame
		if session.player_runtime().world_location().zone_id == zone_id:
			took = frame / 60.0
			break
	MapPlaces.release()
	await tree.physics_frame
	return took


func _onto(tree: SceneTree, session: WorldSessionController, map: WorldMapController) -> bool:
	if session.active_map() == map:
		return true
	for zone: WorldPhysicalZoneArea2D in map.physical_zones():
		var at: Vector2 = MapPlacementValidator.nearest_character_position(map, zone.zone_id, MapPlaces.zone_centre(map, zone.zone_id))
		var location: WorldLocationState = map.location_for_zone(zone.zone_id)
		if at.is_finite() and location != null and session.handoff_to_point(map.map_id(), zone.zone_id, location.combat_location_id, at).succeeded():
			await tree.physics_frame
			return true
	return false


# --- the ground -------------------------------------------------------------------------------


## The edges `map`'s rooms share with a neighbour a body can walk in from: [the room entered, one
## end, the other end, the way in].
func _edges(map: WorldMapController) -> Array[Array]:
	var edges: Array[Array] = []
	var zones: Array[WorldPhysicalZoneArea2D] = map.physical_zones()
	for from: WorldPhysicalZoneArea2D in zones:
		for room: WorldPhysicalZoneArea2D in zones:
			if from == room or not GameContent.catalog().zones_adjacent(from.zone_id, room.zone_id):
				continue
			var edge: Array = _shared_edge(from.global_rect(), room.global_rect())
			if not edge.is_empty():
				edges.append([room, edge[0], edge[1], edge[2]])
	return edges


func _shared_edge(from: Rect2, room: Rect2) -> Array:
	var low: Vector2 = from.position.max(room.position)
	var high: Vector2 = from.end.min(room.end)
	if is_equal_approx(low.x, high.x) and high.y - low.y >= 34.0:
		return [low, high, Vector2.RIGHT if is_equal_approx(from.end.x, room.position.x) else Vector2.LEFT]
	if is_equal_approx(low.y, high.y) and high.x - low.x >= 34.0:
		return [low, high, Vector2.DOWN if is_equal_approx(from.end.y, room.position.y) else Vector2.UP]
	return []


func _along(edge: Array) -> Vector2:
	return ((edge[2] as Vector2) - (edge[1] as Vector2)).normalized()


## The doorways of an edge: [the middle, how far a body's middle can move across it] each.
func _doorways(map: WorldMapController, edge: Array) -> Array[Array]:
	var found: Array[Array] = []
	var fits: Callable = _fits(map)
	var length: float = (edge[1] as Vector2).distance_to(edge[2])
	var began: float = INF
	var at: float = 0.0
	while at <= length + 2.0:
		var open: bool = at <= length and fits.call((edge[1] as Vector2) + _along(edge) * at)
		if open and began == INF:
			began = at
		elif not open and began != INF:
			if at - 2.0 - began <= DOORWAY_PX:
				found.append([(edge[1] as Vector2) + _along(edge) * (began + at - 2.0) / 2.0, at - 2.0 - began])
			began = INF
		at += 2.0
	return found


## [The middle of the doorway from `outside` into `inside`, the way in].
func _door_between(map: WorldMapController, outside: StringName, inside: StringName) -> Array:
	var edge: Array = _shared_edge(map.physical_zone(outside).global_rect(), map.physical_zone(inside).global_rect())
	return [] if edge.is_empty() else [MapPlaces.doorway(map, outside, inside), edge[2]]


## Whether the player's body fits at a point of the map, people left out.
func _fits(map: WorldMapController) -> Callable:
	var query := PhysicsShapeQueryParameters2D.new()
	var circle := CircleShape2D.new()
	circle.radius = FIT_RADIUS
	query.shape = circle
	query.margin = 0.0
	query.collision_mask = map.player_body.collision_mask
	query.collide_with_areas = false
	var people: Array[RID] = [map.player_body.get_rid()]
	for npc: NpcRuntimeState in map.npc_runtimes():
		var body: WorldCharacterBody2D = map.runtime_body_for_character(npc.character_id)
		if body != null:
			people.append(body.get_rid())
	query.exclude = people
	var space: PhysicsDirectSpaceState2D = map.get_world_2d().direct_space_state
	return func(point: Vector2) -> bool:
		query.transform = Transform2D(0.0, point)
		return space.intersect_shape(query, 1).is_empty()


func _at(cell: Vector2i) -> Vector2:
	return _origin + Vector2(cell) * STEP


## The lattice cells round `_origin` a body fits on: from a little before the doorway on (`inward`), or all
## round (ZERO).
func _free_round(map: WorldMapController, inward: Vector2) -> Dictionary[Vector2i, bool]:
	var free: Dictionary[Vector2i, bool] = {}
	var fits: Callable = _fits(map)
	var reach: int = floori(200.0 / STEP)
	for y: int in range(-reach, reach + 1):
		for x: int in range(-reach, reach + 1):
			if (Vector2(x, y) * STEP).dot(inward) >= -56.0 and fits.call(_at(Vector2i(x, y))):
				free[Vector2i(x, y)] = true
	return free


## Those of them just outside a doorway `width` wide.
func _cells_before(free: Dictionary[Vector2i, bool], width: float, inward: Vector2) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell: Vector2i in free:
		var off: Vector2 = Vector2(cell) * STEP
		if off.dot(inward) < -30.0 and absf(off.dot(inward.orthogonal())) <= width / 2.0 + STEP / 2.0:
			cells.append(cell)
	return cells


## What a body gets to from `from` over the lattice with somebody standing at `other`.
func _reached(free: Dictionary[Vector2i, bool], from: Array[Vector2i], other: Vector2) -> Dictionary[Vector2i, bool]:
	var seen: Dictionary[Vector2i, bool] = {}
	var next_cells: Array[Vector2i] = from.duplicate()
	for cell: Vector2i in from:
		seen[cell] = true
	while not next_cells.is_empty():
		var cell: Vector2i = next_cells.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + step
			if free.has(next) and not seen.has(next) and (not other.is_finite() or _at(next).distance_to(other) >= BODIES_APART):
				seen[next] = true
				next_cells.append(next)
	return seen


## Whether most of `room` that could be walked to before no longer can, what the companion stands on
## left out.
func _cut_off(alone: Dictionary[Vector2i, bool], left: Dictionary[Vector2i, bool], room: WorldPhysicalZoneArea2D, spot: Vector2) -> bool:
	var inside: int = 0
	var lost: int = 0
	for cell: Vector2i in alone:
		var point: Vector2 = _at(cell)
		if room.contains_center(point) and point.distance_to(spot) >= BODIES_APART:
			inside += 1
			lost += 0 if left.has(cell) else 1
	return inside >= 6 and lost * 2 > inside
