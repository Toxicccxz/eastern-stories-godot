class_name WorldMapNpcIdle
extends RefCounted
## Native (NPC 活起来; DECISIONS「街上的人会动」): what the people of the map the player is on do
## while nothing else moves them — each by its NpcLifeBook entry: strolls about its own room
## (wander, work), looks along the way and back (post), or stays put (still). One the player
## comes near (pacing's npc_idle stop_reach_px), or has selected, finishes its few steps and turns
## to them. One that attacks on sight or takes a toll never strolls: it looks about at its spot.
## Only the body's place inside its zone changes, never its zone: rooms, room moves
## (random_move), reach rules and every ES2 random stream stay as they are; its own stream
## draws the strolls. Ticked on NPC heart_beat time (world time: still in a fight and
## while the world is held), only on the active map.
## Night (D; DECISIONS「夜里冷清」): the street's idle folk (entries with `night` "home") go indoors
## while the day's phase is one of npc_idle's night_phases — one in sight walks to the map's nearest
## way out (a passage, a door) and is gone there, one out of sight is simply gone — and come out
## at dawn (out of the nearest way out and back to their spot, if the spot is in sight). As the
## player comes onto a map (judge_night()) it is so at once. Busy or with the player, one waits.
## Their absence is the NPC's own (withdraw(), saved as any absent one); nothing else is kept.

## One at work faces a piece of furniture (the anvil, the counter, a table) this near the edge
## of its body (pixels), else keeps the way it came.
const WORK_FACES_PX: float = 40.0

## How far a post's look turns from its own facing (radians, either way; a body faces in
## eighths).
const POST_LOOK: float = PI / 4.0

## Body meta: true while the person attends to the player (its gesture stops).
const ATTENDING: StringName = &"npc_attending"

var _map: WorldMapController
## {home: Vector2, zone: StringName, facing: Vector2, wait: float, turned: bool, met: bool}
## by character ID: where the person stands in its room and the way it faces there (its first
## place and facing in that room), the seconds to its next stroll or look, whether a post
## looks away now, and whether it has turned to the player. Not saved: a save keeps the body
## where it stands.
var _people: Dictionary[StringName, Dictionary] = {}
var random: RandomNumberGenerator = RandomNumberGenerator.new()
## NpcLifeBook's entry by NPC definition ID (null: none), looked up once: the loop runs every tick.
var _entries: Dictionary[StringName, NpcLifeBook.Entry] = {}
## Night (D): who is on the way indoors, by character ID: true walking to a way out, false with
## no way to walk (gone once out of sight). Not saved: a save takes the walk's end.
var _leaving: Dictionary[StringName, bool] = {}
## Night (D): whether one of the street's idle folk set off (to a way out, or out of one) this tick:
## one a tick, so dusk costs no frame many grids and paths.
var _set_off: bool = false
## No one comes out on a spot the player stands this near (they wait till the player moves on).
const SPOT_CLEAR_PX: float = 48.0
## A move to lodging changes the resident map in the save. Use a fixed 2D distance
## (thirty tiles) to decide whether to walk to the exit, independent of either camera.
const LODGING_WALK_PX: float = 960.0


func _init(map: WorldMapController) -> void:
	_map = map
	random.seed = 0x6e70636c


func advance(delta: float) -> void:
	var tuning: NpcIdleTuning = GameContent.catalog().pacing().npc_idle
	if not tuning.enabled or not is_finite(delta) or delta <= 0.0:
		return
	var session: WorldSessionController = _map.session
	if session == null or session.active_map() != _map or _map.player_body == null:
		return
	var walker: WorldNpcWalker = _map.npc_life.npc_walker()
	var selected: StringName = _map.selection.selected_character_id()
	# A room's stroll ground is made one step a tick (a grid or its cells: a few ms each).
	var prepared: bool = false
	var night: bool = _night_now(tuning)
	_set_off = false
	var pacing: PacingDefinition = GameContent.catalog().pacing()
	# A walk through the door can transfer the resident to another map.
	for npc: NpcRuntimeState in _map.npcs.residents.duplicate():
		var entry: NpcLifeBook.Entry = _entry(npc.definition().definition_id)
		var body: WorldCharacterBody2D = _map.npcs.runtime_body_for_character(npc.character_id)
		# Indoors, and nothing in force sends it in now (judge_night() found the player on its spot).
		if body != null and not npc.exists_in_map and _up(npc) and _night_spawn(npc) != null and not goes_home_at_night(_night_spawn(npc), pacing):
			_come_out(npc, walker, false)
			continue
		if entry == null or body == null:
			continue
		# 过场演出 B: one a scene directs turns and walks as the scene says, until it is over.
		if _map.staging.directed(npc.character_id) or not WorldMapStaging.mood_pose(npc).is_empty():
			continue
		if tuning.night_home and entry.night_home:
			var spawn: NpcSpawnDefinition = GameContent.catalog().spawn(npc.spawn_id)
			if _ordinary(spawn):
				var lodging: bool = not spawn.night_zone.is_empty() and npc.world_location().zone_id == spawn.night_zone
				if (lodging or spawn.map_id == _map.map_id()) and _night_step(npc, body, not night if lodging else night, selected, tuning, walker, not spawn.night_zone.is_empty()):
					continue
		if not npc.exists_in_map:
			continue
		var zone_id: StringName = npc.world_location().zone_id
		var person: Dictionary = _people.get(npc.character_id, {})
		# A room move (its rules) or another walk is under way: its own spot is where it ends.
		if walker.is_walking(npc.character_id) and not walker.is_strolling(npc.character_id):
			_people.erase(npc.character_id)
			continue
		if person.is_empty() or person["zone"] != zone_id:
			person = {
				"home": _home(npc, body, zone_id), "zone": zone_id, "facing": body.facing,
				"wait": tuning.pause_seconds(random.randf()), "turned": false, "met": false,
			}
			_people[npc.character_id] = person
		if not _free(npc):
			if walker.is_strolling(npc.character_id):
				walker.cancel(npc.character_id)
			continue
		var near: bool = (
			npc.character_id == selected
			or body.global_position.distance_to(_map.player_body.global_position) <= float(tuning.stop_reach_px)
		)
		# The voxel person puts its work down while it attends to the player.
		body.set_meta(ATTENDING, near)
		if near:
			# One under way finishes its few steps (they end on open ground) before it turns: stopped
			# half-way it could stand across a narrow way (a plank bridge) the player is on.
			if not walker.is_strolling(npc.character_id):
				body.face_toward(_map.player_body.global_position)
			person["met"] = true
			# Back at its work once the player goes: it turns to the furniture again.
			person["settled"] = false
			person["wait"] = tuning.pause_seconds(random.randf())
			continue
		if person["met"]:
			# The player went on: one that stays put faces its own way again.
			person["met"] = false
			if (not entry.moves() or _keeps_watch(npc)) and entry.gesture == "":
				_face(body, person["facing"])
				person["turned"] = false
		if walker.is_strolling(npc.character_id):
			person["settled"] = false
			continue
		if not person.get("settled", false):
			# At its work again: it turns to what it works at.
			person["settled"] = true
			if entry.gesture != "":
				var at: Vector2 = _work_point(body.global_position, _map.physical_zone(zone_id))
				if at.is_finite():
					body.face_toward(at)
		person["wait"] = float(person["wait"]) - delta
		if float(person["wait"]) > 0.0:
			continue
		person["wait"] = tuning.pause_seconds(random.randf())
		# One that attacks on sight (or takes a toll) keeps its spot and looks about: strolling would
		# carry its notice where ES2's room put none (a new player's road past 疯狗, 老松林's
		# bandits the owner keeps avoidable).
		var mode: NpcLifeBook.Mode = NpcLifeBook.Mode.POST if entry.moves() and _keeps_watch(npc) else entry.mode
		if entry.moves() and mode != NpcLifeBook.Mode.POST and not walker.ground_ready(_map.physical_zone(zone_id)):
			if not prepared:
				walker.prepare_ground(_map.physical_zone(zone_id))
				prepared = true
			person["wait"] = 0.0
			continue
		match mode:
			NpcLifeBook.Mode.POST:
				var turned: bool = not bool(person["turned"])
				person["turned"] = turned
				var facing: Vector2 = person["facing"]
				_face(body, facing.rotated(POST_LOOK * (1.0 if random.randf() < 0.5 else -1.0)) if turned else facing)
			NpcLifeBook.Mode.WANDER, NpcLifeBook.Mode.WORK:
				# A short reach (a smith by the forge) takes short steps.
				var reach: float = float(entry.reach(tuning.home_radius_px))
				walker.stroll(
					npc.character_id, body, _map.physical_zone(zone_id), person["home"],
					reach, minf(float(tuning.stroll_min_px), reach*0.5),
					float(tuning.stroll_max_px), float(tuning.speed_px), random.randf,
				)


## Night (D): as the player comes onto the map (a handoff, Continue, the first map), the street's
## idle folk are where the hour puts them, at once: indoors by night, on their spots by day. One
## indoors whom the rules in force no longer send home (night_home turned off, its `night` "home"
## taken out since the save) is out on its spot too, by night as well (DECISIONS「读档放行回屋的人」).
## By day one of them still out but not where its day puts it (a dusk walk the hours or a map left
## cut short: at a way out, off its room or far from its spot) is back on its spot (_put_back()),
## unless `put_back` is false: Continue restores everyone exactly where the save has them.
func judge_night(put_back: bool = true) -> void:
	var was_leaving: Dictionary[StringName, bool] = _leaving.duplicate()
	_leaving.clear()
	if _map.session == null:
		return
	var pacing: PacingDefinition = GameContent.catalog().pacing()
	var night: bool = pacing.npc_idle.enabled and _night_now(pacing.npc_idle)
	if put_back:
		_map.session.place_lodgers(_map, night)
	for npc: NpcRuntimeState in _map.npcs.residents.duplicate():
		var spawn: NpcSpawnDefinition = _night_spawn(npc)
		if spawn == null or not _up(npc):
			continue
		var kept_in: bool = night and goes_home_at_night(spawn, pacing)
		if kept_in and npc.exists_in_map and _free(npc):
			_go_in(npc)
		elif not kept_in and not npc.exists_in_map:
			# Out already (the hours went by, or nothing sends it in now), on its spot, unless the
			# player stands on it: then the ticks bring it out once they move on.
			_come_out(npc, _map.npc_life.npc_walker(), true)
		elif put_back and not night and npc.exists_in_map:
			_put_back(npc, spawn, was_leaving.has(npc.character_id), pacing.npc_idle)


## Only someone free to stroll here can be asked to yield. Keep the same
## anchor and reach even if the player leans on them a second time.
func step_aside(npc: NpcRuntimeState, body: WorldCharacterBody2D) -> bool:
	var entry := _entry(npc.definition().definition_id)
	if entry == null or not entry.moves() or entry.pose != "stand" or not _free(npc) or _keeps_watch(npc):
		return false
	if _map.staging.directed(npc.character_id) or not WorldMapStaging.mood_pose(npc).is_empty():
		return false
	var zone_id := npc.world_location().zone_id
	var person: Dictionary = _people.get(npc.character_id, {})
	var home: Vector2 = person["home"] if person.get("zone") == zone_id else _home(npc, body, zone_id)
	var reach := entry.reach(GameContent.catalog().pacing().npc_idle.home_radius_px)
	return _map.npc_walker().step_aside(npc.character_id, body, _map.physical_zone(zone_id), _map.player_body.global_position, home, reach)


## By day, one of the street's idle folk (its entry's `night` "home") on its own room but off it,
## or farther from its spot than its strolls go, is put back on its spot; one that was on its way
## indoors (`leaving`, its walk cut short by the hours: wait_until_phase()) stops walking first.
## Not one that something else has (_free()), nor while the player stands on the spot.
func _put_back(npc: NpcRuntimeState, spawn: NpcSpawnDefinition, leaving: bool, tuning: NpcIdleTuning) -> void:
	var entry: NpcLifeBook.Entry = _entry(npc.definition().definition_id)
	var body: WorldCharacterBody2D = _map.npcs.runtime_body_for_character(npc.character_id)
	var marker: WorldSpawnMarker2D = _map.resolve_spawn_marker(npc.spawn_point_id)
	var walker: WorldNpcWalker = _map.npc_life.npc_walker()
	if entry == null or not entry.night_home or body == null or marker == null or not _free(npc):
		return
	if npc.world_location().zone_id != spawn.zone_id:
		return
	# A room move under way is its own; a walk indoors the hours overtook is not.
	if walker.is_walking(npc.character_id) and not walker.is_strolling(npc.character_id) and not leaving:
		return
	var zone: WorldPhysicalZoneArea2D = _map.physical_zone(spawn.zone_id)
	var reach: float = float(entry.reach(tuning.home_radius_px)) + SPOT_CLEAR_PX
	if not leaving and zone != null and zone.contains_center(body.global_position) and body.global_position.distance_to(marker.global_position) <= reach:
		return
	if _map.player_body != null and _map.player_body.global_position.distance_to(marker.global_position) < SPOT_CLEAR_PX:
		return
	walker.cancel(npc.character_id)
	_people.erase(npc.character_id)
	body.global_position = marker.global_position


## Whether the day's phase now is one of the night's.
func _night_now(tuning: NpcIdleTuning) -> bool:
	return tuning.night_home and _map.session != null and tuning.night_phases.has(_map.session.day_phase_id())


## The spawn of one who may go indoors at night: an ordinary one (not the story's, a summoned,
## drawn or absent-at-first one, whose comings and goings are their own) on its own map (one that
## wandered through a door onto another stays there till its room brings it home), else null.
func _night_spawn(npc: NpcRuntimeState) -> NpcSpawnDefinition:
	var spawn: NpcSpawnDefinition = GameContent.catalog().spawn(npc.spawn_id)
	if not _ordinary(spawn) or spawn.map_id != _map.map_id():
		return null
	return spawn


static func _ordinary(spawn: NpcSpawnDefinition) -> bool:
	return spawn != null and not (spawn.staged or spawn.summoned or spawn.starts_absent or spawn.drawn)


## Whether one of `spawn`'s people, alive, may be off the map `map_id` it is on: one of an
## ordinary spawn on its own map — indoors for the night, under the rules in force when it went
## in. The one rule OldPineSaveEligibility, the save's own check and Continue's check read
## (DECISIONS「夜里冷清」「读档放行回屋的人」): it asks nothing of pacing or of the life entries, so a
## save stays readable when night_home is turned off or a person's `night` "home" taken out; the
## map puts back, as the player comes onto it, one the rules now in force keep out (judge_night()).
## Safe on a worker thread.
static func may_be_indoors(spawn: NpcSpawnDefinition, map_id: StringName) -> bool:
	return _ordinary(spawn) and spawn.map_id == map_id


## Whether the people of `spawn` are of the street's idle folk who go indoors at night under
## `pacing` (its npc_idle on, night_home on, their life entry's `night` "home", an ordinary
## spawn): alive and off the map is where the night leaves them (DECISIONS「夜里冷清」). Safe on a
## worker thread (NpcLifeBook reads its files under a lock).
static func goes_home_at_night(spawn: NpcSpawnDefinition, pacing: PacingDefinition) -> bool:
	if pacing == null or not pacing.npc_idle.enabled or not pacing.npc_idle.night_home or not _ordinary(spawn):
		return false
	var entry: NpcLifeBook.Entry = NpcLifeBook.entry(spawn.npc_definition_id)
	return entry != null and entry.night_home


## Alive, awake and not gone for good.
static func _up(npc: NpcRuntimeState) -> bool:
	return npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and not npc.has_flag(NpcDefinition.FLAG_GONE)


## One tick of the night for one of the street's idle folk: true when it took the tick (the rest
## of the loop leaves it be), false when the day's ways go on (busy, or with the player).
func _night_step(npc: NpcRuntimeState, body: WorldCharacterBody2D, night: bool, selected: StringName, tuning: NpcIdleTuning, walker: WorldNpcWalker, changes_map: bool) -> bool:
	var id: StringName = npc.character_id
	if not night:
		_leaving.erase(id)
		if npc.exists_in_map or not _up(npc):
			return false
		_come_out(npc, walker, false)
		return true
	if not npc.exists_in_map:
		return true
	var nearby: bool = body.global_position.distance_to(_map.player_body.global_position) <= LODGING_WALK_PX if changes_map else _map.in_view(body.global_position)
	if _leaving.has(id):
		# A fight, a scene or a talk stopped it on the way: the day's ways till it is free again.
		if not _free(npc):
			_leaving.erase(id)
			return false
		if bool(_leaving[id]) and walker.is_walking(id):
			return true
		if bool(_leaving[id]) or not nearby:
			_go_in(npc)
		return true
	if not _free(npc) or id == selected or body.global_position.distance_to(_map.player_body.global_position) <= float(tuning.stop_reach_px):
		return false
	if walker.is_strolling(id):
		# Its few steps first.
		return true
	if not nearby:
		_go_in(npc)
		return true
	if _set_off:
		return true
	_set_off = true
	_leaving[id] = false
	for spot: Vector2 in _ways_out(body.global_position):
		if walker.walk_across(id, body, spot):
			_leaving[id] = true
			break
	return true


## Indoors for the night: off the map until dawn.
func _go_in(npc: NpcRuntimeState) -> void:
	var walker: WorldNpcWalker = _map.npc_life.npc_walker()
	walker.cancel(npc.character_id)
	_leaving.erase(npc.character_id)
	_people.erase(npc.character_id)
	var body: WorldCharacterBody2D = _map.npcs.runtime_body_for_character(npc.character_id)
	if body != null:
		body.set_meta(ATTENDING, false)
	var spawn: NpcSpawnDefinition = GameContent.catalog().spawn(npc.spawn_id)
	if spawn != null and not spawn.night_zone.is_empty():
		_map.session.change_lodging(npc, _map, spawn)
	else:
		_map.npcs.withdraw(npc)


## Out again at dawn: on its spot, or (its spot in sight and not `at_once`) out of the nearest way
## out and back to it. Not while the player stands on the spot.
func _come_out(npc: NpcRuntimeState, walker: WorldNpcWalker, at_once: bool) -> void:
	var spawn: NpcSpawnDefinition = _night_spawn(npc)
	var marker: WorldSpawnMarker2D = _map.resolve_spawn_marker(npc.spawn_point_id)
	if spawn == null or marker == null:
		return
	if _map.player_body != null and _map.player_body.global_position.distance_to(marker.global_position) < SPOT_CLEAR_PX:
		return
	var seen: bool = not at_once and _map.in_view(marker.global_position)
	if seen:
		if _set_off:
			return
		_set_off = true
	if not _map.npcs.appear(npc, spawn):
		return
	_people.erase(npc.character_id)
	var body: WorldCharacterBody2D = _map.npcs.runtime_body_for_character(npc.character_id)
	if not seen or body == null:
		return
	for spot: Vector2 in _ways_out(marker.global_position):
		body.global_position = spot
		if walker.walk_across(npc.character_id, body, marker.global_position):
			return
	body.global_position = marker.global_position


## The map's ways out (its passages, its doors), nearest to `point` first, at most three.
func _ways_out(point: Vector2) -> Array[Vector2]:
	var ways: Array[Vector2] = []
	for passage: WorldPassageArea2D in _map.static_nodes().passages:
		ways.append(passage.global_rect().get_center())
	for door: WorldDoor in _map.static_nodes().doors:
		var wall: CollisionShape2D = door.wall_shape()
		if wall != null:
			ways.append(wall.global_position)
	ways.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(point) < b.distance_squared_to(point))
	return ways.slice(0, 3)


## The nearest point of the furniture of `zone` (the map's Furnishings standing in it and on the
## stage now: position and footprint) within WORK_FACES_PX of a body at `point` (17 px its half
## width), else Vector2.INF.
func _work_point(point: Vector2, zone: WorldPhysicalZoneArea2D) -> Vector2:
	var furnishings: Node = _map.find_child("Furnishings", false, false)
	var best: Vector2 = Vector2.INF
	if furnishings == null:
		return best
	for piece: Node in furnishings.get_children():
		if not (piece is Node2D) or not piece.has_meta("footprint") or bool(piece.get_meta("staged_off", false)):
			continue
		if zone != null and not zone.global_rect().has_point((piece as Node2D).global_position):
			continue
		var size: Vector2 = piece.get_meta("footprint")
		var centre: Vector2 = (piece as Node2D).global_position
		var near: Vector2 = point.clamp(centre - size/2.0, centre + size/2.0)
		var gap: float = near.distance_to(point) - 17.0
		if gap <= WORK_FACES_PX and (not best.is_finite() or near.distance_to(point) < best.distance_to(point)):
			best = near
	return best


func _entry(definition_id: StringName) -> NpcLifeBook.Entry:
	if not _entries.has(definition_id):
		_entries[definition_id] = NpcLifeBook.entry(NpcDefinition.unnamed_id(definition_id))
	return _entries[definition_id]


## The player went to another map (WorldMapNpcLife.player_left()): one on its way indoors at dusk
## is indoors now — the map's walks were finished at the way out as the player left, and nobody
## would send it in from there (a day's return found it stranded at the door).
func player_left() -> void:
	for character_id: StringName in _leaving.keys():
		var npc: NpcRuntimeState = _map.npcs.find_resident_npc(character_id)
		if npc != null and npc.exists_in_map:
			_go_in(npc)
	_leaving.clear()


## Forgets everyone (the map is left, or reset): a post or one that stays put faces its own
## way again, and each starts again from its own spot.
func clear() -> void:
	_leaving.clear()
	for character_id: StringName in _people:
		var body: WorldCharacterBody2D = _map.npcs.runtime_body_for_character(character_id)
		if body != null:
			_face(body, _people[character_id]["facing"])
	_people.clear()


## Where a person strolls about: its spawn marker while in the room it was put in (the spot
## does not drift from visit to visit), else where it came into this room.
func _home(npc: NpcRuntimeState, body: WorldCharacterBody2D, zone_id: StringName) -> Vector2:
	var spawn: NpcSpawnDefinition = GameContent.catalog().spawn(npc.spawn_id)
	var marker: WorldSpawnMarker2D = _map.resolve_spawn_marker(npc.spawn_point_id)
	if spawn != null and spawn.zone_id == zone_id and marker != null:
		return marker.global_position
	return body.global_position


## Whether nothing else has the person now: standing and awake, not fighting or busy, not on
## a patrol, a watch, a scene, a way out or the player's heels, not raised or summoned.
func free_to_leave(npc: NpcRuntimeState) -> bool:
	return _up(npc) and _free(npc)


func _free(npc: NpcRuntimeState) -> bool:
	var life: WorldMapNpcLife = _map.npc_life
	var dealings: NpcDealings = npc.definition().dealings()
	return (
		npc.exists_in_map and npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE
		and not npc.relationship.is_fighting() and not npc.busy.is_busy()
		and dealings.patrol == null and dealings.watch == null
		and npc.definition().raising() == null and _map.npcs.summoner_of(npc.character_id).is_empty()
		and not life.follows_every_way(npc) and not life.departures.has(npc.character_id)
		and life.scene_npc_id != npc.character_id and life.scene_focus_id != npc.character_id
		and not (_map.player_runtime() != null and _map.player_runtime().led_by == npc.character_id)
	)


## Whether the person attacks on sight or takes a toll (its own room's aggression): it does not
## stroll.
static func _keeps_watch(npc: NpcRuntimeState) -> bool:
	var attitude: int = npc.definition().attitude
	return (
		attitude == NpcDefinition.Attitude.AGGRESSIVE or attitude == NpcDefinition.Attitude.KILLER
		or npc.definition().dealings().takes_toll()
	)


static func _face(body: WorldCharacterBody2D, facing: Vector2) -> void:
	if facing != Vector2.ZERO:
		body.face_toward(body.global_position + facing)
