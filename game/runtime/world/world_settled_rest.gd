class_name WorldSettledRest
extends RefCounted

## 快结算 (native; DECISIONS「快结算」): a continuous run's own rest in a quiet place is settled at
## once. The player's part is run as ever, beat by beat (WorldSessionController.settle_rest(): heart
## beats with their conditions, hunger and thirst, timed applies, task time, the clock, the rest's
## own judgement); what goes on around them is owed and paid once the run is over (pay()), as for a
## map the player comes back to (「别的地图时间补算」), each room's resets that came due once.
## A place where something could come at the player is not quiet (quiet()): there the rest passes in
## the world as 歇到回满 does, and whatever comes breaks it off. Nothing here is saved: a save pays
## first (settle_debts()).

## World seconds gone by that the player's own map has not seen.
var owed: float = 0.0
## A phase of the day began among them: told once, the last one's. (Who comes and goes with it did
## so at its hour: quiet() is asked again then.)
var phase_turned: bool = false
## Who stays where they stand as the time goes by: the run's teacher (&"" none).
var keeps: StringName = &""
var _session: WorldSessionController
## Rooms whose reset came due meanwhile, each once, reset a few a frame (drain()).
var _rooms: Array[String] = []


func _init(session: WorldSessionController) -> void:
	_session = session


## Nothing here could come at the player or wants world time of its own to go by before them:
## no hazard, nobody's call still to come (a theft, a master's answer, a thing being made, a
## scene), nobody who attacks on sight or may boil over on this map or able to walk onto it, no
## night watch kept, no constable about who wants them, none of the player's own raised or
## following them, the player's own temper in hand.
func quiet() -> bool:
	var map: WorldMapController = _session.active_map() as WorldMapController
	var player: WorldPlayerRuntimeState = _session.player_runtime()
	if (
		map == null or player == null or player.world_location() == null or not map.gameplay_open()
		or not _session.npc_world_time_allowed() or not _session.player_recovery_time_allowed()
		or _session.world_time_held() or _session.presentation_frozen()
		or player.in_custody() or not player.led_by.is_empty() or Berserk.can_lose_control(player.state)
	):
		return false
	var catalog: ContentCatalog = GameContent.catalog()
	var hazard: RoomHazardDefinition = catalog.hazard_in(player.world_location().zone_id)
	if hazard != null and (not hazard.native or catalog.pacing().native_hazards):
		return false
	if map.npc_life.awaits_player() or map.hostilities.stirred() or map.watches.keeping():
		return false
	for npc: NpcRuntimeState in map.npcs.residents:
		if npc.exists_in_map and (map.hostilities.may_attack(npc) or map.patrols.wants_player(npc) or npc.definition().raising() != null or not map.npcs.summoner_of(npc.character_id).is_empty()):
			return false
	for neighbour: WorldMapController in _session.neighbouring_maps(map.map_id()):
		for npc: NpcRuntimeState in neighbour.npcs.residents:
			if neighbour.patrols.wants_player(npc):
				return false
			if neighbour.npc_life.wanders(npc) and neighbour.hostilities.may_attack(npc) and _may_come(npc, map):
				return false
	return true


## Whether `npc`'s wandering could bring it onto `map`: its home, and the rooms next to it
## (NpcRandomMove), or its beat (a patrol goes where it goes).
func _may_come(npc: NpcRuntimeState, map: WorldMapController) -> bool:
	if npc.definition().dealings().patrol != null:
		return true
	var spawn: NpcSpawnDefinition = GameContent.catalog().spawn(npc.spawn_id)
	if spawn == null or spawn.stays:
		return false
	for zone: WorldPhysicalZoneArea2D in map.physical_zones():
		if zone.zone_id == spawn.zone_id or GameContent.catalog().zones_adjacent(spawn.zone_id, zone.zone_id):
			return true
	return false


## The time owed goes by around the player. Nothing is owed afterwards but the rooms' resets
## (drain()).
func pay() -> void:
	if owed <= 0.0:
		return
	var seconds: float = owed
	var turned: bool = phase_turned
	owed = 0.0
	phase_turned = false
	_session.settled_time_passed(seconds, turned, keeps)


func add_rooms(due: Array[String]) -> void:
	for room: String in due:
		if not _rooms.has(room):
			_rooms.append(room)


func rooms_due() -> int:
	return _rooms.size()


## Resets rooms that came due until `budget_usec` is spent (at least one; below 0: all of them).
func drain(budget_usec: int) -> void:
	var began: int = Time.get_ticks_usec()
	while not _rooms.is_empty():
		_session.reset_room(_rooms.pop_front())
		if budget_usec >= 0 and Time.get_ticks_usec() - began >= budget_usec:
			return
