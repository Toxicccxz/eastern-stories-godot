class_name WorldMapNpcLife
extends RefCounted
## What NPCs do on their own: the heart beat (heal_up, waking), chat and act lines,
## greetings, drinking, wandering (random_move), stealing and a master's later answer to
## 拜师. Code moved from WorldMapController as it was; the map is `_map`.

var _map: WorldMapController
var npc_heartbeat: NpcHeartbeat
var ambience: NpcAmbience
## steal.c between main() and compelete_steal(): {item, sp, dp} by thief.
var pending_steals: Dictionary[StringName, Dictionary] = {}
## make_stage() between its call_outs: {making: NpcMaking, stage: int} by maker. Not saved,
## as call_outs are not.
var makings: Dictionary[StringName, Dictionary] = {}
## A passed test still being told blow by blow (it was struck whole): {service:
## TeacherService, result: NpcApprenticeTrial.Result, told: int} by master. Not saved.
var trials: Dictionary[StringName, Dictionary] = {}
var walker: WorldNpcWalker
## Who is walking to a passage to leave by it for another map (a shop's door): {portal,
## spot (where the walk ends; INF: no walk)} by character ID. Not saved: a save takes the
## walk's end on this map, a spot where a body may stand.
var departures: Dictionary[StringName, Dictionary] = {}
## The player's place as the NPCs' init() last saw it; another one is an arrival.
var arrival_zone_id: StringName = &""
## Where the player was before that arrival: the door they came in by (close.c's door).
var came_from_zone_id: StringName = &""
## Native (主线 A; DECISIONS「剧情演出」): the NPC whose scene (NpcHooks calls marked `scene`)
## holds the player now, and the one the camera looks at (whoever spoke last); "" between
## scenes. Not saved: a scene begins anew as the player comes in.
var scene_npc_id: StringName = &""
var scene_focus_id: StringName = &""
## Who stays where they stand while a settled run's time is caught up (the one teaching;
## WorldSettledRest.pay()).
var kept_id: StringName = &""
## The scene's calls judged for the player as it began (indices into its NPC's calls): the lines
## it tells, and the ones its counter counts.
var _scene_calls: Dictionary[int, bool] = {}
## Whose scene waits for them to come to (DECISIONS「昏着的人不开演出」): they lay unconscious as the
## player came in. Not saved: coming in again (a Continue too) looks at them anew.
var _scenes_waiting: Dictionary[StringName, bool] = {}
## Whose scene or told story a line is being said of ("" none): the player reads it in the
## dialogue box (DECISIONS「对话框」), what only sets the mood stays over people's heads.
var teller: StringName = &""
## Native (过场演出 房间动作; DECISIONS「房间动作当过场」): a room's own command is being told as a
## scene (ScriptedAct.scene: ActService) — the player stands and reads its lines in the dialogue
## box, as an NPC's scene holds them; ACT_TELLER is whose story those lines are (nobody's id).
## Its steps were all settled as the command ran: this is only the telling. Not saved.
const ACT_TELLER: StringName = &"room_act_scene"
var act_scene: bool = false
## The dialogue box has no page of it left (read out, or shut): it is over once what it shows is.
var _act_scene_read: bool = false
## The room Continue put the player back in, until its first arrival note: its people were
## met before the save, so a save right after Continue writes what was loaded.
var restored_zone_id: StringName = &""
## Greetings waiting for the player to come near (DECISIONS「说话和交互」): whether each
## one harms, by character ID. Set as the player comes into the room (or the NPC into
## theirs), started once they stand by it; leaving the room forgets them. Not saved.
var approach_greetings: Dictionary[StringName, bool] = {}

# The map's authorities, read as the controller reads them.
var session: WorldSessionController:
	get: return _map.session
var _initialized: bool:
	get: return _map.is_map_initialized()
var _player: WorldPlayerRuntimeState:
	get: return _map.player_runtime()
var _inventory: InventoryState:
	get: return _map.inventory_state()
var _liquids: LiquidCollection:
	get: return _map.liquid_collection()
var _item_index: WorldItemInstanceIndex:
	get: return _map.item_instance_index()


func _init(controller: WorldMapController) -> void:
	_map = controller


## One step of NPC heart_beat time (NpcHeartbeat); the session decides when it flows.
func advance_npc_heartbeat(delta: float) -> void:
	if not _initialized or session == null:
		return
	if npc_heartbeat == null:
		npc_heartbeat = NpcHeartbeat.new(session.npc_recovery_random_source())
	_map.combat_lifecycle.fall_below_zero()
	_map.corpses.advance_pending_dissolves(delta)
	_map.corpses.advance_decay()
	for npc: NpcRuntimeState in npc_heartbeat.advance(delta, _map.npcs.npc_runtimes()):
		_woke(npc)
	_begin_waiting_scenes()
	# What the NPCs' conditions show their room (drunk.c, slumber_drug.c).
	for character_id: StringName in npc_heartbeat.room_lines:
		var seen: NpcRuntimeState = _map.npcs.find_resident_npc(character_id)
		if seen == null or not player_hears(seen):
			continue
		var lines: Array[String] = []
		for template: String in npc_heartbeat.room_lines[character_id]:
			lines.append(tr(template).format({"name": tr(seen.definition().display_name)}))
		_map.hud().append_log_lines(lines)
	# zombie.c's heal_up() does more than heal.
	for character_id: StringName in npc_heartbeat.heal_ups:
		var raised: NpcRuntimeState = _map.npcs.find_resident_npc(character_id)
		if raised != null and raised.definition().raising() != null:
			_map.spells.raised_heal_up(raised, npc_heartbeat.heal_ups[character_id])
	_advance_ambience(delta)


## feature/damage.c revive() called on an NPC lying unconscious (heart_sense.c's
## target->revive()): it wakes now, its revive call_out gone. `told`: its line goes to
## the log (a fight tells it on the battle panel instead).
func revive(npc: NpcRuntimeState, told: bool = true) -> void:
	if npc == null or npc.life_status != CharacterRuntimeLifeStatus.Value.UNCONSCIOUS:
		return
	npc.set_revive_in_ms(0)
	npc.set_life_status(CharacterRuntimeLifeStatus.Value.ACTIVE)
	if npc_heartbeat != null:
		npc_heartbeat.forget_revive(npc.character_id)
	_woke(npc, told)


## An NPC woke: its body stands up, and combatd.c announce("revive") is heard in its room.
func _woke(npc: NpcRuntimeState, told: bool = true) -> void:
	_revive_growth(npc)
	var body: WorldCharacterBody2D = _map.npcs.runtime_body_for_character(npc.character_id)
	if body != null:
		body.refresh_runtime_state()
	if told and player_hears(npc):
		_map.hud().append_log_lines([tr("%s慢慢睁开眼睛，清醒了过来。") % tr(npc.definition().display_name)])


## oldman.c revive(): combat_exp + combat_exp / 3 + 10, then reset(): the pills again, and
## the potential gained since the last reset a third each to apply/attack, apply/dodge and
## apply/damage (learned_points grows by what it spent).
func _revive_growth(npc: NpcRuntimeState) -> void:
	var hooks: NpcHooks = npc.definition().hooks()
	if hooks == null or not hooks.has_revive():
		return
	hooks.revive_growth(npc.character_state)
	npc.pills_left = -1


## npc.c chat() and random_move(), and greetings, on NPC heart_beat time (NpcAmbience).
func _advance_ambience(delta: float) -> void:
	npc_ambience().set_random(session.npc_ambience_random_source())
	_note_bellicosity()
	_map.hostilities.run_pending_player_berserk()
	# A fight began: the world stands still from here. A greeting still waiting for the
	# player to come near is late now (ES2's had long been said): it is forgotten.
	if not _map.gameplay_open():
		approach_greetings.clear()
		return
	_note_player_arrival()
	_greet_on_approach()
	for character_id: StringName in ambience.due_greetings(delta):
		_greet(_map.npcs.find_resident_npc(character_id))
	for due: Array in ambience.due_own_calls(delta):
		_own_call(_map.npcs.find_resident_npc(due[0]), due[1])
	_advance_scene()
	for character_id: StringName in ambience.due_calls(delta, NpcAmbience.STEAL):
		_steal_step(_map.npcs.find_resident_npc(character_id))
	for character_id: StringName in ambience.due_calls(delta, NpcAmbience.RECRUIT):
		_answer_apprentice(_map.npcs.find_resident_npc(character_id))
	for character_id: StringName in ambience.due_calls(delta, NpcAmbience.MAKE):
		_make_stage(character_id)
	for character_id: StringName in ambience.due_calls(delta, NpcAmbience.TRIAL):
		_trial_step(character_id)
	for character_id: StringName in ambience.due_calls(delta, WorldMapPatrols.SENTENCE):
		_map.patrols.pass_sentence(_map.npcs.find_resident_npc(character_id))
	_map.thefts.advance(delta)
	_advance_chants(delta)
	for character_id: StringName in ambience.due_calls(delta, WorldMapSpells.DISPELL):
		_map.spells.dispell(_map.npcs.find_resident_npc(character_id))
	for beat: int in ambience.due_beats(delta):
		if beat > 0:
			# char.c heart_beat() falls before it chats, on each of several beats too.
			_map.combat_lifecycle.fall_below_zero()
		for npc: NpcRuntimeState in _map.npcs.residents.duplicate():
			# A constable's delivery took the player to another map in this beat: this one stops.
			if session.active_map() != _map:
				return
			if _chats(npc):
				# A mood's chat (oldliu.c killhim()) holds its own chance.
				_act(npc, ambience.chat(npc.chat_talk(), npc.chat_chance if npc.mood() == null else -1))
	_map.npc_idle.advance(delta)
	npc_walker().advance(delta)
	finish_departures(true)


## Those walking out by a passage (departures) go through it: once at it (`arrived_only`),
## or all now (nobody watches this map any more: its walks are at their ends). One that is
## not at the walk's end (a fight stopped it, it was called home) or cannot go now (it fell,
## the door shut) stays where it is and wanders again later.
func finish_departures(arrived_only: bool) -> void:
	for character_id: StringName in departures.keys():
		if arrived_only and npc_walker().is_walking(character_id):
			continue
		var portal: PortalDefinition = departures[character_id]["portal"]
		var spot: Vector2 = departures[character_id]["spot"]
		departures.erase(character_id)
		var npc: NpcRuntimeState = _map.npcs.find_resident_npc(character_id)
		var body: Node2D = _map.npcs.runtime_body_for_character(character_id)
		if (
			npc == null or session == null or npc.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE
			or npc.relationship.is_fighting() or not departure_open(npc, portal)
			or (spot.is_finite() and (body == null or body.global_position.distance_to(spot) > 4.0))
		):
			continue
		session.move_npc_through(npc, _map, portal)


## Whether the way an NPC set out by is still open to it: the passage open, it still in the
## room it leaves, no door shut across it since (a save projects it through only then).
func departure_open(npc: NpcRuntimeState, portal: PortalDefinition) -> bool:
	return (
		_map.is_portal_open(portal.portal_id) and npc.world_location().zone_id == portal.source_zone_id
		and not _door_closed_between(portal.source_zone_id, portal.destination_zone_id)
	)


## The player kept pushing into someone (A5). Anyone offering goods,
## teaching or quests keeps their place. Others follow their idle rules.
func step_aside(body: WorldCharacterBody2D) -> bool:
	var npc: NpcRuntimeState = _map.npcs.find_resident_npc(body.character_id)
	if npc == null or npc_walker().is_walking(npc.character_id):
		return false
	for service: WorldService in _map.service_nodes:
		if (service is NpcService and (service as NpcService).npc == npc) or service.keeper() == npc:
			return false
	return _map.npc_idle.step_aside(npc, body)


## Whether someone the player leans on lets them through where they stand, no step aside (DECISIONS
## 「同伴不堵门」: in a doorway a step only shuts its other half): one who goes along with them, one
## who did and was told to wait off their own spot, one lying senseless. Nobody in a fight.
func lets_past(body: WorldCharacterBody2D) -> bool:
	var npc: NpcRuntimeState = _map.npcs.find_resident_npc(body.character_id)
	if npc == null or not npc.exists_in_map or npc.relationship.is_fighting():
		return false
	if npc.life_status == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS or npc.has_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER):
		return true
	var hooks: NpcHooks = npc.definition().hooks()
	return hooks != null and hooks.follows_every_way and off_their_place(body)


## Whether the story, a scene or their own feet left someone standing somewhere other than their
## own spot: they may be in a doorway the map keeps clear. One in a fight stays where they are.
func off_their_place(body: WorldCharacterBody2D) -> bool:
	var npc: NpcRuntimeState = _map.npcs.find_resident_npc(body.character_id)
	if npc == null or not npc.exists_in_map or npc.relationship.is_fighting():
		return false
	var marker: WorldSpawnMarker2D = _map.resolve_spawn_marker(npc.spawn_point_id)
	return marker == null or marker.global_position.distance_to(body.global_position) > MapPlacementValidator.CHARACTER_FOOTPRINT.x


## The NPCs' chat, greetings and call_outs, made on first use (a request may come
## before the first beat).
func npc_ambience() -> NpcAmbience:
	if ambience == null:
		ambience = NpcAmbience.new(session.npc_ambience_random_source())
	return ambience


## The player went to another map (a completed handoff): its NPCs' call_outs (a theft)
## would come due while they are away and find nobody (steal_it()), so they go now: the map's
## time stands still until the player is back; a master's answer to 拜师 is said to the empty
## room now (DECISIONS 茅山 B). A deactivation that is rolled back (a failed handoff or
## Continue) keeps them.
func player_left() -> void:
	_map.npc_idle.player_left()
	_map.npc_idle.clear()
	# A scene cannot follow the player off the map.
	end_scene()
	_end_passing_moods()
	# make_stage() tells and hands to the giver wherever they are (tell_object(), move(who)):
	# leaving, the player hears the rest at once and gets the thing (DECISIONS 晚月庄 C).
	finish_work(true)
	# A master's answer to 拜师 still to come is said to the room the player left (a refusal
	# ends the request: DECISIONS 山烟寺 C), as on one map; gone, it would leave it pending.
	if ambience != null:
		for npc: NpcRuntimeState in _map.npcs.residents:
			if ambience.has_call(npc.character_id, NpcAmbience.RECRUIT):
				_answer_apprentice(npc)
		ambience.clear_calls()
	pending_steals.clear()
	_map.thefts.player_left()
	_map.patrols.player_left()


## 别的地图时间补算 (DECISIONS): `seconds` of this map's NPC heart beat while the player was
## on another map, at once, before anything comes to look (WorldSessionController
## catch_up_map()). Each NPC heals, ails, wears busy and its timed applies down and wakes as
## its beats would have, on a cadence of its own drawn from `seed` and its ID (so the order
## of the NPCs changes nothing, and the session's streams are not drawn); one a condition
## leaves below zero falls as on this map's beat, and its remaining time follows. A raised
## corpse whose heal_up() comes has no master here to feed it: it is dispelled
## (zombie.c dispell()). The NPCs' own call_outs still standing come due: an NPC dissolving
## a corpse (the player's own ones went as they left, player_left()). Nobody hears any of it.
## Then its wanderers and constables are where their moves took them (_wander(); `arrivals`:
## one may come in through a door onto the player's map, the neighbour pulse).
func catch_up(seconds: float, seed: int, arrivals: bool = false) -> void:
	if not _initialized or session == null or not is_finite(seconds) or seconds <= 0.0:
		return
	_map.corpses.advance_pending_dissolves(seconds)
	var npcs: Array[NpcRuntimeState] = _map.npcs.npc_runtimes()
	npcs.sort_custom(func(a: NpcRuntimeState, b: NpcRuntimeState) -> bool: return String(a.character_id) < String(b.character_id))
	for npc: NpcRuntimeState in npcs:
		var away: NpcHeartbeat = NpcHeartbeat.new(GodotRecoveryCadenceRandomSource.new(hash([seed, String(npc.character_id)]), true))
		var ceiling: NpcHealCeiling = npc.definition().heal_ceiling()
		var before: Array[int] = ceiling.snapshot(npc.character_state)
		var left: float = seconds
		while left > 0.0 and npc.exists_in_map and npc.life_status != CharacterRuntimeLifeStatus.Value.DEAD:
			var done: NpcHeartbeat.CatchUp = away.catch_up(npc, left)
			if done.woke:
				_woke(npc, false)
			if done.heal_ups > 0 and npc.definition().raising() != null:
				_map.spells.dispell(npc)
				break
			if done.fell:
				var corpses: Array[CorpseState] = _map.corpses.corpse_states()
				_map.combat_lifecycle.fall_below_zero()
				# One that died there has lain dead for the rest of the time (DECISIONS「尸体腐烂」).
				for corpse: CorpseState in _map.corpses.corpse_states():
					if not corpses.has(corpse):
						_map.corpses.set_age(corpse.corpse_item_instance_id, roundi(done.left * 1000.0))
				if npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE:
					break
			if done.left <= 0.0 or (done.left >= left and not done.fell):
				break
			left = done.left
		# No further than as made (NpcHealCeiling: clean_up() reloaded it so).
		ceiling.hold(npc.character_state, before)
		if npc_heartbeat != null:
			npc_heartbeat.forget_revive(npc.character_id)
	# Its corpses decay by their age, unheard (DECISIONS「尸体腐烂」): those that died in the
	# time caught up too.
	_map.corpses.advance_decay()
	_wander(seconds, seed, arrivals)


## 别的地图时间补算 B (DECISIONS): where the map's wanderers and constables went while the
## player was away. Their chat beats are drawn as npc.c chat() draws them (NpcAmbience.chat(),
## on a stream of the catch-up's own), up to pacing.json away_wander_moves moves: a
## random_move() by NpcRandomMove's rule (home and next door, no shut door, through a
## building's door onto its map), a constable's patrol() along its beat, turning at its ends.
## It walks no path: it stands on a free spot of the room the moves end in. A way onto the
## player's map is not taken, but with `arrivals` (the neighbour pulse) it comes in through
## that door, seen as go.c's 走了过来. ES2 (away_wander_moves 0): a healed
## NPC's heart beat stops where no player is, and it stays where it stood.
func _wander(seconds: float, seed: int, arrivals: bool) -> void:
	var pacing: PacingDefinition = GameContent.catalog().pacing()
	var most: int = pacing.away_wander_moves
	var beats: int = int(seconds / pacing.heart_beat_seconds)
	if most <= 0 or beats <= 0 or session == null:
		return
	var catalog: ContentCatalog = GameContent.catalog()
	var npcs: Array[NpcRuntimeState] = _map.npcs.npc_runtimes()
	npcs.sort_custom(func(a: NpcRuntimeState, b: NpcRuntimeState) -> bool: return String(a.character_id) < String(b.character_id))
	for npc: NpcRuntimeState in npcs:
		if not _wanders(npc):
			continue
		# The world clock too: pulses owing the same thirty seconds draw on, not the same again.
		var random: WorldInteractionRandomSource = GodotWorldInteractionRandomSource.new(hash([seed, String(npc.character_id), "walk", session.away_times().clock_ms()]), true)
		var chat: NpcAmbience = NpcAmbience.new(random)
		var talk: NpcTalk = npc.chat_talk()
		var chance: int = npc.chat_chance if npc.mood() == null else -1
		var patrol: NpcPatrol = npc.definition().dealings().patrol
		var spawn: NpcSpawnDefinition = catalog.spawn(npc.spawn_id)
		var zone_id: StringName = npc.world_location().zone_id
		var back: bool = npc.has_flag(WorldMapPatrols.FLAG_BACK)
		var moves: int = 0
		var arrival: PortalDefinition = null
		for _beat: int in beats:
			if moves >= most:
				break
			var entry: Variant = chat.chat(talk, chance)
			if not entry is StringName:
				continue
			if entry == NpcTalk.PATROL and patrol != null:
				var next: StringName = patrol.next_zone(zone_id, back)
				if next.is_empty():
					back = not back
					next = patrol.next_zone(zone_id, back)
				if not next.is_empty():
					zone_id = next
					moves += 1
			elif entry == NpcTalk.RANDOM_MOVE and spawn != null and not spawn.stays:
				var move: NpcRandomMove.Move = NpcRandomMove.choose(catalog, zone_id, spawn.zone_id, random, session.door_closed_between, true)
				if move == null or not _way_open(move, zone_id):
					continue
				if catalog.zone(move.to_zone_id).map_id == session.active_map_id():
					if arrivals:
						arrival = catalog.portal(move.portal_id)
						break
					continue
				zone_id = move.to_zone_id
				moves += 1
		var at: WorldMapController = _map
		var placed: bool = moves > 0 and session.place_away(npc, _map, zone_id, random)
		if placed:
			at = session.world_map_of_zone(zone_id)
		# A constable turns only where it got to.
		if patrol != null and placed:
			if back:
				npc.set_flag(WorldMapPatrols.FLAG_BACK, true)
			else:
				npc.clear_flag(WorldMapPatrols.FLAG_BACK)
		# In by the door from the room it stands in now (where its moves left it).
		if arrival != null and npc.world_location().zone_id == arrival.source_zone_id:
			session.arrive_away(npc, at, arrival)


## Whether a move's way is open now: through a building's door, the passage open, onto a map
## of this world (as _depart() asks).
func _way_open(move: NpcRandomMove.Move, from_zone_id: StringName) -> bool:
	if move.portal_id.is_empty():
		return true
	var portal: PortalDefinition = GameContent.catalog().portal(move.portal_id)
	var there: WorldMapController = session.world_map_of_zone(from_zone_id)
	return (
		portal != null and there != null and there.is_portal_open(portal.portal_id)
		and session.world_map_of(portal.destination_map_id) != null
	)


## Whether the NPC's own chat may move it while nobody looks: standing, free, with chat, not
## called, raised or following the player, not on its way out by a door. One who holds still
## for whoever comes to them (NpcHooks calls_hold: the two 无常 at 鬼门关) keeps their room: a
## ghost arrives to be told to stand before 白无常, and nobody is there to walk after him
## (DECISIONS「无常守着鬼门关」; in sight they wander as before, npc.c random_move()).
func _wanders(npc: NpcRuntimeState) -> bool:
	var hooks: NpcHooks = npc.definition().hooks()
	return (
		npc.exists_in_map and npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE
		and not (hooks != null and hooks.calls_hold)
		and not npc.relationship.is_fighting() and not npc.busy.is_busy()
		and npc.chat_talk() != null and npc.chat_talk().has_chat()
		and npc.definition().raising() == null and _map.npcs.summoner_of(npc.character_id).is_empty()
		and not follows_every_way(npc) and not departures.has(npc.character_id) and npc.character_id != kept_id
		and not (_player != null and _player.led_by == npc.character_id)
	)


func wanders(npc: NpcRuntimeState) -> bool:
	return _wanders(npc)


## Something here is under way that comes to the player in world time: a call due, a thing being
## made, a test or a scene being told, a theft (theirs or an NPC's), someone walking out. Not a
## greeting still to be given (approach_greetings): it waits for the player to come near.
func awaits_player() -> bool:
	return (
		not scene_npc_id.is_empty() or act_scene or not makings.is_empty()
		or not trials.is_empty() or not pending_steals.is_empty() or _map.thefts.is_stealing()
		or (ambience != null and ambience.has_calls())
	)


## room.c valid_leave() for a door between two zones of this map (NpcRandomMove).
func door_closed_between(from_zone_id: StringName, to_zone_id: StringName) -> bool:
	return _door_closed_between(from_zone_id, to_zone_id)


## Whether time away could change this map (DECISIONS「别的地图时间补算」): an NPC not still
## (NpcHeartbeat.is_still()) or a corpse being dissolved. One that could not owes no time:
## catching it up would change nothing and draw nothing, so the save leaves it out.
func owes_time() -> bool:
	if _map.corpses.has_pending_dissolves():
		return true
	for npc: NpcRuntimeState in _map.npcs.residents:
		if not NpcHeartbeat.is_still(npc):
			return true
	return false


## Past pacing.json away_catch_up_limit_seconds (DECISIONS「别的地图时间补算」): the rest of
## the time comes to what it would given time enough. Every NPC awake (a lying one wakes),
## not busy, its timed applies and conditions over, healed as far as time away heals it
## (NpcHealCeiling); a raised corpse dispelled; an NPC's own call_outs come due. New Game
## settles every map once: the world ran before the player came into it.
func settle() -> void:
	if not _initialized or session == null:
		return
	_map.corpses.advance_pending_dissolves(INF)
	for npc: NpcRuntimeState in _map.npcs.npc_runtimes():
		if not npc.exists_in_map or npc.life_status == CharacterRuntimeLifeStatus.Value.DEAD:
			continue
		if npc.definition().raising() != null:
			_map.spells.dispell(npc)
			continue
		var character: CharacterState = npc.character_state
		while npc.busy.is_busy():
			npc.busy.advance()
		for entry: CharacterTimedApplies.Entry in character.timed_applies.entries():
			character.timed_applies.advance(entry.remaining_ms)
		character.conditions.clear()
		character.recovery.water = 0
		character.recovery.food = 0
		npc.definition().heal_ceiling().fill(character, NpcHeartbeat.skills_of(character))
		if npc.life_status == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS:
			npc.set_revive_in_ms(0)
			npc.set_life_status(CharacterRuntimeLifeStatus.Value.ACTIVE)
			if npc_heartbeat != null:
				npc_heartbeat.forget_revive(npc.character_id)
			_woke(npc, false)


## What the player waits for from this map's NPCs, done at once: a making's rest told and the
## thing handed over, a test's rest told and its deed recorded (ES2 told a test in one command).
## `tellings`: a making that gives nothing (a story, 黄石隘口) is told to its end too; without
## it such a telling goes on as it was. Leaving the map does all of it; a Save the player asks
## for, and the 决战前 save, what a save would lose (holds_work(); DECISIONS「自动存档」).
func finish_work(tellings: bool) -> void:
	for character_id: StringName in makings.keys():
		if not tellings and (makings[character_id]["making"] as NpcMaking).gives.is_empty():
			continue
		while makings.has(character_id):
			_make_stage(character_id)
	for character_id: StringName in trials.keys():
		while trials.has(character_id):
			_trial_step(character_id)


## Whether a save now would lose something the player is owed: a making that gives a thing
## (its temp mark is saved, the call_out is not) or a test whose deed is still to come. A
## telling that gives nothing loses only its last lines.
func holds_work() -> bool:
	if not trials.is_empty():
		return true
	for pending: Dictionary in makings.values():
		if not (pending["making"] as NpcMaking).gives.is_empty():
			return true
	return false


## shaowei.c accept_object(): call_out("make_stage", every, who, 0).
func start_making(npc: NpcRuntimeState, making: NpcMaking) -> void:
	if npc == null or making == null:
		return
	makings[npc.character_id] = {"making": making, "stage": 0}
	npc_ambience().start_call(npc.character_id, making.every, NpcAmbience.MAKE)


## make_stage(who, stage): the stage's line to the player (read only while conscious,
## damage.c block_msg), then the next call_out, or with the last line the thing made,
## given to the player where they are. A maker killed meanwhile took its call_out along
## (destruct); one lying unconscious still makes it.
func _make_stage(character_id: StringName) -> void:
	var pending: Dictionary = makings.get(character_id, {})
	if pending.is_empty():
		return
	var npc: NpcRuntimeState = _map.npcs.find_resident_npc(character_id)
	if npc == null or not npc.exists_in_map or npc.life_status == CharacterRuntimeLifeStatus.Value.DEAD:
		makings.erase(character_id)
		return
	var making: NpcMaking = pending["making"]
	var stage: int = pending["stage"]
	var here: WorldMapController = session.active_map() as WorldMapController
	var hud: SharedGameplayUI = _map.hud()
	if _player.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and hud != null:
		var told: ColoredLine = making.lines[stage].colored(npc.definition().display_name, "")
		teller = character_id
		hud.npc_says(npc, [told], [told.text])
		teller = &""
	stage += 1
	if stage < making.lines.size():
		pending["stage"] = stage
		npc_ambience().start_call(character_id, making.every, NpcAmbience.MAKE)
		return
	makings.erase(character_id)
	if making.gives.is_empty():
		return
	var giver: WorldMapController = here if here != null else _map
	var gift: StringName = giver.give_new_item_to_player(making.gives)
	var content: ItemContentDefinition = GameContent.catalog().item(making.gives)
	var at_feet: String = "" if gift.is_empty() or content == null else giver.floor_items.at_feet_line(gift, content)
	if not at_feet.is_empty() and hud != null:
		hud.append_log_lines([at_feet])
	if hud != null and hud.inventory_is_open():
		hud.show_inventory(session.player_inventory_rows())


## What the player waits for from this map's NPCs (DECISIONS「响应性」), as the HUD shows
## it: a test's blows, and a told sequence (a making's lines, the lines of NpcHooks calls
## marked `hurry`) with 继续 to bring its next line now.
func waits() -> Array[WorldWait]:
	var shown: Array[WorldWait] = []
	if _player == null or ambience == null:
		return shown
	for character_id: StringName in trials:
		var result: NpcApprenticeTrial.Result = trials[character_id]["result"]
		var told: int = trials[character_id]["told"]
		var master: NpcRuntimeState = _map.npcs.find_resident_npc(character_id)
		if master != null and not result.steps.is_empty():
			# TRANSLATORS: the HUD while a master's test (三招, 三鞭) is told blow by blow: {npc} the master, {n} the blows told, {total} all of them.
			shown.append(WorldWait.new(tr("{npc}的测试：第 {n} / {total} 招").format({
				"npc": tr(master.definition().display_name), "n": told, "total": result.steps.size(),
			}), float(told) / result.steps.size()))
	for character_id: StringName in makings:
		var npc: NpcRuntimeState = _map.npcs.find_resident_npc(character_id)
		var making: NpcMaking = makings[character_id]["making"]
		# make_stage() tells the giver wherever they are.
		if npc != null and ambience.has_call(character_id, NpcAmbience.MAKE):
			shown.append(_told(npc, makings[character_id]["stage"], making.lines.size(), ambience.hurry_call.bind(character_id, NpcAmbience.MAKE)))
	for npc: NpcRuntimeState in _map.npcs.residents:
		var hooks: NpcHooks = npc.definition().hooks()
		if hooks == null or not player_shares_zone(npc):
			continue
		var told: Array[int] = []
		var waiting: Array[int] = []
		for index: int in hooks.calls.size():
			var call: NpcHooks.Call = hooks.calls[index]
			# A scene's lines are the ones judged for the player as it began (封山 B: a scene with a
			# line for either holder of the book tells one of the two, and counts one).
			if call.scene and npc.character_id == scene_npc_id and not _scene_calls.has(index):
				continue
			if call.hurry and (call.act.ghost_state < 0 or (call.act.ghost_state == 1) == _player.state.ghost):
				told.append(index)
				if ambience.has_call(npc.character_id, NpcAmbience.own_call(index)):
					waiting.append(index)
		if not waiting.is_empty():
			shown.append(_told(npc, told.size() - waiting.size(), told.size(), ambience.hurry_own_calls.bind(npc.character_id, waiting)))
	return shown


## A told sequence: {npc} and how many of its lines were told.
func _told(npc: NpcRuntimeState, done: int, total: int, hurry: Callable) -> WorldWait:
	# TRANSLATORS: the HUD while an NPC tells something line by line (a story, a making, a gargoyle's questions): {npc} the NPC, {n} the lines told, {total} all of them. 继续 brings the next line now.
	var text: String = tr("{npc}：第 {n} / {total} 句").format({"npc": tr(npc.definition().display_name), "n": done, "total": total})
	var wait := WorldWait.new(text, float(done) / maxi(total, 1), hurry)
	wait.teller = npc.character_id
	return wait


## A passed test (TeacherService.take_trial(), its first blow told) is told on, a blow
## `spacing` seconds after the last; `tell` (result, index) tells one blow.
func start_trial(npc: NpcRuntimeState, tell: Callable, result: NpcApprenticeTrial.Result, spacing: float) -> void:
	trials[npc.character_id] = {"tell": tell, "result": result, "told": 1}
	npc_ambience().start_call(npc.character_id, spacing, NpcAmbience.TRIAL)


## The master's test is still being told.
func trial_running(npc: NpcRuntimeState) -> bool:
	return npc != null and trials.has(npc.character_id)


## The next blow of a test being told (its call_out came due, or the player left the map).
func _trial_step(character_id: StringName) -> void:
	var pending: Dictionary = trials.get(character_id, {})
	if pending.is_empty():
		return
	var tell: Callable = pending["tell"]
	if not tell.is_valid():
		trials.erase(character_id)
		return
	var result: NpcApprenticeTrial.Result = pending["result"]
	var told: int = pending["told"]
	tell.call(result, told)
	told += 1
	pending["told"] = told
	if told >= result.steps.size():
		trials.erase(character_id)
	else:
		npc_ambience().start_call(character_id, GameContent.catalog().pacing().trial_blow_seconds, NpcAmbience.TRIAL)


## Native (主线 第四章; DECISIONS「第四章 宝衣」): the tests an NPC puts an asker through outside
## any 拜师 (NpcHooks.trials: 瑷伦's 三鞭 for the 宝衣) that it offers the player now: it
## stands awake and free to strike, the player holds the trial's marks and lacks its mark,
## and no test of its is being told.
func story_trials_offered(npc: NpcRuntimeState) -> Array[NpcTrial]:
	var offered: Array[NpcTrial] = []
	var hooks: NpcHooks = null if npc == null else npc.definition().hooks()
	if hooks == null or hooks.trials.is_empty() or _player == null:
		return offered
	for trial: NpcTrial in hooks.trials:
		if offers_story_trial(npc, trial):
			offered.append(trial)
	return offered


func offers_story_trial(npc: NpcRuntimeState, trial: NpcTrial) -> bool:
	return (
		npc != null and trial != null and _player != null and npc.exists_in_map
		and npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE
		and npc.combat_available and not npc.relationship.is_fighting()
		and _player.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE
		and _player.world_location().zone_id == npc.world_location().zone_id
		and trial.offered_to(_player.state.marks) and not trial_running(npc)
	)


## Native (练功 五; DECISIONS「小师弟」): the rows of its own an NPC offers the player now
## (NpcHooks.offers): it stands awake and out of any fight, the player stands in its place, no scene
## runs, and the row's act is for the player as they are.
func offers_for(npc: NpcRuntimeState) -> Array[NpcHooks.Offer]:
	var offered: Array[NpcHooks.Offer] = []
	var hooks: NpcHooks = null if npc == null else npc.definition().hooks()
	if hooks == null or hooks.offers.is_empty():
		return offered
	for offer: NpcHooks.Offer in hooks.offers:
		if offers(npc, offer):
			offered.append(offer)
	return offered


## What was of the moment is over (NpcMood.passing; DECISIONS「小师弟」): the mood ends, and one
## standing where the moment took it, in its own room, is on its own spot again.
func _end_passing_moods() -> void:
	for npc: NpcRuntimeState in _map.npcs.residents:
		var mood: NpcMood = npc.mood()
		if mood == null or not mood.passing:
			continue
		npc.end_mood()
		var spawn: NpcSpawnDefinition = GameContent.catalog().spawn(npc.spawn_id)
		var marker: WorldSpawnMarker2D = _map.resolve_spawn_marker(npc.spawn_point_id)
		var body: WorldCharacterBody2D = _map.npcs.runtime_body_for_character(npc.character_id)
		if (
			spawn != null and marker != null and body != null and npc.exists_in_map
			and npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and npc.world_location().zone_id == spawn.zone_id
		):
			body.global_position = marker.global_position


func offers(npc: NpcRuntimeState, offer: NpcHooks.Offer) -> bool:
	if (
		npc == null or offer == null or _player == null or not npc.exists_in_map
		or npc.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE or npc.relationship.is_fighting()
		or _player.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE
		or _player.world_location().zone_id != npc.world_location().zone_id or scene_running()
	):
		return false
	var mood: NpcMood = npc.mood()
	var mood_name: String = "" if mood == null else mood.name
	if (not offer.not_mood.is_empty() and mood_name == offer.not_mood) or (not offer.mood.is_empty() and mood_name != offer.mood):
		return false
	var facts: ScriptedAct.Facts = _map.acts.facts(npc.world_location().zone_id)
	facts.npc_zone = npc.world_location().zone_id
	return offer.act.applies_to(_player.state.gender, _player.state.affiliation.class_id, facts)


## The row taken: its act runs with the NPC as the one acting, on the world's interaction stream; one
## marked `scene` is told as a room's own scene is (begin_act_scene(): its lines in the dialogue box,
## what its steps `do` shown, the player held meanwhile).
func take_offer(npc: NpcRuntimeState, offer: NpcHooks.Offer) -> void:
	if not offers(npc, offer):
		return
	var told: bool = offer.act.scene and begin_act_scene()
	if told:
		scene_focus_id = npc.character_id
	_map.acts.run(offer.act, npc, _map.world_interaction_random_source().legacy_random, npc.world_location().zone_id, true)
	if told:
		var hud: SharedGameplayUI = _map.hud()
		told_act_scene(hud != null and hud.dialogue_box.telling(ACT_TELLER))


## The trial taken: its blows struck now as elon.c's do_accept() strikes them (each a
## do_attack() outside any fight; the player falls on the heart beat that follows), told blow
## by blow trial_blow_ms apart when passed (as a master's test, DECISIONS「响应性」), at once
## with the fall when not. Passed, the player gets its mark and its deed.
func take_story_trial(npc: NpcRuntimeState, trial: NpcTrial) -> NpcApprenticeTrial.Result:
	if not offers_story_trial(npc, trial):
		return NpcApprenticeTrial.Result.new()
	var player: WorldPlayerRuntimeState = _player
	var hud: SharedGameplayUI = _map.hud()
	# NpcTrial.relents_after_falls: the go after enough falls is struck without inner force, once
	# the player has their breath back.
	var relenting: bool = trial.relents(player.state.marks)
	if relenting and player.state.vitality.current < player.state.vitality.maximum:
		if hud != null:
			hud.append_colored_lines([ColoredLine.new(tr(trial.rest_say))])
		return NpcApprenticeTrial.Result.new()
	if relenting and hud != null:
		hud.append_colored_lines([ColoredLine.new(tr(trial.relent_say))])
	var modifiers: CombatRoundModifiers = trial.blow_modifiers(relenting)
	var cast: BattlePresentationProjection = BattleProjectionBuilder.cast_of(_map.session, [npc.character_id])
	var narrator := BattleNarrator.new()
	var attack := func() -> Variant:
		var seen: Array[ColoredLine] = []
		var blow: CombatSliceOpportunityResult = _map.attack_player_outside_fight(npc, modifiers)
		if blow == null:
			return null
		for line: BattleNarrationLine in narrator.attack_chain(blow.forward_result, blow.chain_result, cast, blow.post_action_lines(), blow.reverse_post_action_lines()):
			seen.append(ColoredLine.new(line.text, line.color))
		return seen
	var stands := func() -> bool:
		var location: WorldLocationState = player.world_location()
		return (
			player.state.vitality.current >= 0 and player.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE
			and location != null and location.zone_id == npc.world_location().zone_id
		)
	var passed := func() -> NpcApprenticeship.Outcome:
		player.state.marks[trial.mark] = 1
		_map.open_found_ways(trial.mark)
		return NpcApprenticeship.Outcome.ACKNOWLEDGED
	var result: NpcApprenticeTrial.Result = NpcApprenticeTrial.run(trial.as_rule(), NpcApprenticeship.new(), attack, stands, passed)
	if result.outcome == NpcApprenticeTrial.Outcome.FAILED and trial.relents_after_falls > 0:
		player.state.marks[trial.falls_key()] = int(player.state.marks.get(trial.falls_key(), 0)) + 1
	var spacing: float = GameContent.catalog().pacing().trial_blow_seconds
	# The deed is told once the last blow has been (the 【事迹】 line after her words, not before).
	var deed := func() -> void:
		if _map.session != null and not trial.deed.is_empty():
			_map.session.deeds().report(trial.deed)
	if spacing <= 0.0 or result.outcome != NpcApprenticeTrial.Outcome.PASSED or result.steps.size() < 2:
		if hud != null:
			hud.append_colored_lines(result.lines)
		if result.outcome == NpcApprenticeTrial.Outcome.PASSED:
			deed.call()
		if player.state.life_threshold() != CharacterState.LifeThreshold.ACTIVE:
			_map.player_fall_below_zero()
		return result
	var tell := func(told: NpcApprenticeTrial.Result, index: int) -> void:
		if hud != null and index >= 0 and index < told.steps.size():
			var lines: Array[ColoredLine] = []
			lines.assign(told.steps[index])
			hud.append_colored_lines(lines)
		if index == told.steps.size() - 1:
			deed.call()
	tell.call(result, 0)
	start_trial(npc, tell, result, spacing)
	return result


## sword_soul.c chant(): call_out("chant_sword", 20, 1), and on from there.
func start_chant(npc: NpcRuntimeState) -> void:
	var hooks: NpcHooks = null if npc == null else npc.definition().hooks()
	if hooks == null or not hooks.has_chant():
		return
	npc.chant_stage = 0
	npc.chant_left = hooks.chant_stages[0].after


## The chanters' call_outs on this map's running time (a fight and the player's absence stop
## it, as every NPC call_out's; the chant is kept on the NPC, NpcRuntimeState.chant_stage).
func _advance_chants(delta: float) -> void:
	if not is_finite(delta) or delta < 0.0:
		return
	for npc: NpcRuntimeState in _map.npcs.residents.duplicate():
		if npc.chant_stage < 0:
			continue
		if not npc.exists_in_map or npc.life_status == CharacterRuntimeLifeStatus.Value.DEAD:
			# destruct() took its call_out along.
			npc.chant_stage = -1
			continue
		npc.chant_left -= delta
		if npc.chant_left <= 0.0:
			_chant_stage(npc)


## chant_sword(stage): the stage's say (and its line) where the player hears it, the
## combat_exp it adds, then the next call_out; after the last stage the first comes again
## `repeat_after` seconds later. A chanter killed took its call_out along (destruct()); one
## lying unconscious still chants (command() says nothing then).
func _chant_stage(npc: NpcRuntimeState) -> void:
	var hooks: NpcHooks = npc.definition().hooks()
	if not npc.exists_in_map or npc.life_status == CharacterRuntimeLifeStatus.Value.DEAD or hooks == null or npc.chant_stage >= hooks.chant_stages.size():
		npc.chant_stage = -1
		return
	var stage: NpcHooks.Stage = hooks.chant_stages[npc.chant_stage]
	var name: String = tr(npc.definition().display_name)
	if npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and player_hears(npc):
		var said: String = tr("{npc}说道：{line}").format({"npc": name, "line": tr(stage.say)})
		_map.hud().npc_says(npc, [ColoredLine.new(said)], [said], false, true)
		# What happens with it (narration, not speech) is the game's own message.
		if not stage.line.is_empty():
			_map.hud().append_log_lines([MessageGrammar.fill(tr(stage.line), MessageGrammar.other(npc.character_state.gender), name)])
	npc.character_state.progression.combat_experience += stage.combat_exp
	var next: int = npc.chant_stage + 1
	var wait: float = 0.0
	if next >= hooks.chant_stages.size():
		next = 0
		wait = hooks.chant_repeat_after
	else:
		wait = hooks.chant_stages[next].after
	npc.chant_stage = next
	npc.chant_left = wait


## A master that answers 拜师 later (taolord.c): call_out("do_recruit", seconds).
## It answers what the player just asked: within pacing.json's reaction beat.
func start_apprentice_answer(npc: NpcRuntimeState, seconds: float) -> void:
	npc_ambience().start_reaction(npc.character_id, seconds, NpcAmbience.RECRUIT)


## Its answer is still to come (find_call_out("do_recruit") != -1).
func apprentice_answer_due(npc: NpcRuntimeState) -> bool:
	return ambience != null and ambience.has_call(npc.character_id, NpcAmbience.RECRUIT)


## do_recruit() when its call_out is due: what the master says and its recruit reach the
## player only before it (recruit.c's present(); nobody hears a say), so nothing changes
## otherwise; one lying there unconscious reads nothing. An unconscious master's command()
## does nothing; a dead one's call_out went with it.
func _answer_apprentice(npc: NpcRuntimeState) -> void:
	if npc == null or not npc.exists_in_map or npc.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE:
		return
	if _player.life_status == CharacterRuntimeLifeStatus.Value.DEAD:
		return
	if not player_shares_zone(npc):
		# Said to an empty room: a refusal still ends the request (DECISIONS 山烟寺 C).
		if _player.apprenticeship_request.is_pending_with(npc.definition().definition_id):
			_player.apprenticeship_request.affords = _map.player_can_afford
			_player.apprenticeship_request.answer_unheard(_player.state, npc.definition())
		return
	for service: WorldService in _map.service_nodes:
		if service is TeacherService and (service as TeacherService).npc == npc:
			(service as TeacherService).answer_apprentice(_player.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE)
			return


func npc_walker() -> WorldNpcWalker:
	if walker == null:
		walker = WorldNpcWalker.new(_map)
	return walker


## Owner (水烟阁 C): the first time the player's bellicosity can boil over (a kill, a
## powerup, whatever raised it), they are told once (Berserk.WARNING).
func _note_bellicosity() -> void:
	if _player != null and Berserk.take_warning(_player.state):
		_map.hud().append_log_lines([tr(Berserk.WARNING)], true)


## The NPCs' init() when the player comes into a place: a greeting call_out.
func _note_player_arrival() -> void:
	var zone_id: StringName = &"" if _player == null or not _player.exists_in_world else _player.world_location().zone_id
	if zone_id == arrival_zone_id:
		return
	var left: StringName = arrival_zone_id
	arrival_zone_id = zone_id
	came_from_zone_id = left
	approach_greetings.clear()
	_scenes_waiting.clear()
	# go.c calls follow_me() when the player walks out by an exit: into a neighbouring
	# room. Being moved (reincarnation, a relocation) takes nobody along.
	if not left.is_empty() and not zone_id.is_empty() and GameContent.catalog().zones_adjacent(left, zone_id):
		_followers_follow(left, zone_id)
	for npc: NpcRuntimeState in _map.npcs.residents:
		if (
			npc.world_location().zone_id == zone_id and npc.exists_in_map
			and npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE
			and not npc.relationship.is_fighting()
			and npc.definition().talk().has_greeting()
		):
			_await_greeting(npc)
		if npc.world_location().zone_id == zone_id:
			_start_own_calls(npc)
	var here: Array[NpcRuntimeState] = []
	var welcomed: Dictionary[StringName, bool] = {}
	var resumed: bool = zone_id == restored_zone_id
	restored_zone_id = &""
	for npc: NpcRuntimeState in _map.npcs.residents:
		if npc.world_location().zone_id == zone_id:
			if not resumed:
				meet(npc)
				_welcome(npc, welcomed)
			_consider_stealing(npc)
			_map.patrols.meet(npc)
			here.append(npc)
	# Continue puts the player back where they stood: no init() there (as no greeting), so
	# the berserk roll draws nothing and the restored world is the saved one, draw for draw
	# (the main path's Save → Continue check; a player with 杀气 made it drift).
	if not resumed:
		_map.hostilities.player_init(here)


## go.c's all_inventory(env)->follow_me(me, dir), on this map (owner, polish, A11): who
## follows the player (team.c set_leader()) and stood, conscious, in the room the
## player left walks after them; the player sees go.c's 走了过来。 where it arrives.
## follow_me() waits a second when random(the leader's move skill) beats its own; it goes
## at once here, drawing nothing (a player with move enabled, 火蝠身法, would sometimes be
## followed a second later in ES2). It follows into a neighbouring room however the player
## got there (go.c also runs valid_leave() for it; no follower has a room that refuses it).
func _followers_follow(left_zone_id: StringName, zone_id: StringName) -> void:
	for npc: NpcRuntimeState in _map.npcs.residents.duplicate():
		if (
			not npc.flags().get(NpcDefinition.FLAG_FOLLOWS_PLAYER, false) or not npc.exists_in_map
			or npc.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE or npc.relationship.is_fighting()
			or npc.world_location().zone_id != left_zone_id
		):
			continue
		var body: WorldCharacterBody2D = _map.npcs.runtime_body_for_character(npc.character_id)
		var location: WorldLocationState = _map.location_for_zone(zone_id)
		if body == null or location == null:
			continue
		var spot: Vector2 = npc_walker().follower_spot(npc.character_id, location)
		npc_walker().cancel(npc.character_id)
		# No way through (a door shut behind the player): it stays behind, as go.c's
		# valid_leave() would keep it; one that follows every way (F2) is simply beside them. Where the
		# spot clear of the doorway has no way to it, any free one beside the player will do.
		if (
			not npc_walker().walk_to(npc.character_id, body, _map.physical_zone(left_zone_id), _map.physical_zone(zone_id), spot, _map.player_body.global_position)
			and not npc_walker().walk_to(npc.character_id, body, _map.physical_zone(left_zone_id), _map.physical_zone(zone_id), npc_walker().spot_beside(npc.character_id, location), _map.player_body.global_position)
		):
			if follows_every_way(npc):
				lead_followers(left_zone_id, zone_id)
			continue
		npc.set_world_location(location)
		if player_hears(npc):
			# TRANSLATORS: go.c: someone ({name}) comes into the player's room.
			_map.hud().append_log_lines([tr("{name}走了过来。").format({"name": tr(npc.definition().display_name)})])
		# Its init() for the player and the player's for it come with the others of this
		# room (_note_player_arrival() goes on with it there), once.


## Whether `npc` follows the player every way they lead now (NpcHooks follows_every_way, owner
## 黑松山 plan F2): it follows them, stands conscious and is not fighting.
func follows_every_way(npc: NpcRuntimeState) -> bool:
	var hooks: NpcHooks = npc.definition().hooks()
	return (
		hooks != null and hooks.follows_every_way and npc.has_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER)
		and npc.exists_in_map and npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE
		and not npc.relationship.is_fighting()
	)


## The player took a way on this map that is no walk (a climb, a fall, a jump through a
## passage): who follows them every way and stood in `left_zone_id` comes beside them (走了过来。).
func lead_followers(left_zone_id: StringName, zone_id: StringName) -> void:
	if left_zone_id == zone_id:
		return
	for npc: NpcRuntimeState in _map.npcs.residents.duplicate():
		if follows_every_way(npc) and npc.world_location().zone_id == left_zone_id and _map.npcs.bring_beside_player(npc) and player_hears(npc):
			# TRANSLATORS: go.c: someone ({name}) comes into the player's room.
			_map.hud().append_log_lines([tr("{name}走了过来。").format({"name": tr(npc.definition().display_name)})])


## init()'s greeting call_out (keeper.c, waiter.c): ES2 starts it as the player comes into
## the room; here it starts once the player comes near the NPC (DECISIONS「说话和交互」),
## its wait (and a harmful greeting's second to step aside) counted from then. With the
## feel's speech_reach at 0 it starts at once, as ES2.
func _await_greeting(npc: NpcRuntimeState) -> void:
	if GameContent.catalog().pacing().feel.speech_reach <= 0.0:
		ambience.start_greeting(npc.character_id, npc.definition().talk().greeting_harms())
	else:
		approach_greetings[npc.character_id] = npc.definition().talk().greeting_harms()


## Starts the waiting greetings of those the player now stands by; one gone from the
## player's room is forgotten.
func _greet_on_approach() -> void:
	for character_id: StringName in approach_greetings.keys():
		var npc: NpcRuntimeState = _map.npcs.find_resident_npc(character_id)
		if npc == null or not npc.exists_in_map or not player_shares_zone(npc):
			approach_greetings.erase(character_id)
		elif npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and player_near(npc):
			ambience.start_greeting(character_id, approach_greetings[character_id])
			approach_greetings.erase(character_id)


## The player stands by `npc` and has it on the screen (the feel's speech_reach; 0:
## anywhere in its room, as ES2).
func player_near(npc: NpcRuntimeState) -> bool:
	var reach: float = GameContent.catalog().pacing().feel.speech_reach
	if reach <= 0.0:
		return true
	var body: WorldCharacterBody2D = _map.npcs.runtime_body_for_character(npc.character_id)
	return (
		body != null and _map.player_body != null
		and body.global_position.distance_to(_map.player_body.global_position) <= reach
		and _map.in_view(body.global_position)
	)


## keeper.c and waiter.c greeting(): only if the player is still there (present(),
## which finds one lying unconscious too: what it does is done, its lines go unread);
## the waiter picks one of its lines then (switch(random(3))); a draw past the lines
## (switch(random(4)) with fewer cases) says nothing. d/latemoon's greetings act by
## the player's gender and class (ScriptedAct, WorldMapActs).
func _greet(npc: NpcRuntimeState) -> void:
	if npc == null or not npc.exists_in_map or npc.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE or not player_shares_zone(npc):
		return
	# A greeting's rolls (jiading3.c's random(per)) draw from the NPCs' stream, as its lines do.
	var facts: ScriptedAct.Facts = _map.acts.facts()
	facts.draw = ambience.random().legacy_random
	facts.npc_zone = npc.world_location().zone_id
	var act: ScriptedAct = npc.definition().talk().choose_greeting(_player.state.gender, _player.state.affiliation.class_id, ambience.random().legacy_random, facts)
	if act != null:
		_map.acts.run(act, npc, ambience.random().legacy_random)


## init()'s own call_outs (NpcHooks calls: xiaojuan2.c's messageing and followhim,
## chuenyu.c's kill_ob()): each started anew (remove_call_out()), for a living NPC in the place.
## A scene (native) is not begun by one lying unconscious (DECISIONS「昏着的人不开演出」): every
## line of it would go unsaid (_own_call()) while its `scene_mark` said it was seen. It waits for
## them to come to (_begin_waiting_scenes(), `waking`); the calls that are not the scene's then
## start anew with it, as they do when the player comes in: they are timed against it (吕隼's 拿下
## for a scene cut short, seven seconds on, came due in the middle of the scene otherwise).
func _start_own_calls(npc: NpcRuntimeState, waking: bool = false) -> void:
	var hooks: NpcHooks = npc.definition().hooks()
	if hooks == null or not npc.exists_in_map or npc.life_status == CharacterRuntimeLifeStatus.Value.DEAD:
		return
	var awake: bool = npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE
	var facts: ScriptedAct.Facts = null
	var staged: bool = false
	var others: Array[int] = []
	for index: int in hooks.calls.size():
		var call: NpcHooks.Call = hooks.calls[index]
		if not call.scene and waking:
			others.append(index)
			continue
		if call.scene:
			if not awake:
				_scenes_waiting[npc.character_id] = true
				continue
			# DECISIONS「主线卡死点」: one led in under arrest (or waiting on the sentence) watches no
			# scene: they are taken out again before it could end, and it would not be played again.
			if _player != null and (_player.in_custody() or _player.awaiting_sentence):
				continue
			# A scene's calls are judged now, once (DECISIONS「剧情演出」): the ones for the
			# player come whatever the earlier ones change (a `not_mark` marked by the first).
			if facts == null:
				facts = _map.acts.facts()
				facts.draw = ambience.random().legacy_random
				facts.npc_zone = npc.world_location().zone_id
			if _player == null or not call.act.applies_to(_player.state.gender, _player.state.affiliation.class_id, facts):
				continue
			if not staged and scene_npc_id.is_empty():
				_scene_calls.clear()
				_map.staging.prepare_opening(call.act, npc.world_location().zone_id, npc.character_id)
			staged = true
			if scene_npc_id.is_empty():
				_scene_calls[index] = true
		_start_own_call(npc, index)
	if staged:
		for index: int in others:
			_start_own_call(npc, index)
		_begin_scene(npc)


func _start_own_call(npc: NpcRuntimeState, index: int) -> void:
	var call: NpcHooks.Call = npc.definition().hooks().calls[index]
	if call.reaction:
		npc_ambience().start_reaction(npc.character_id, call.after, NpcAmbience.own_call(index))
	else:
		npc_ambience().start_call(npc.character_id, call.after, NpcAmbience.own_call(index))


## The scenes that could not begin over one lying unconscious as the player came in (_start_own_calls())
## begin once they are on their feet with the player still there and awake, nobody fighting and no
## other scene being told: however they came to (by themselves, 心识's revive(), a wait caught up),
## and not in the moment a caster spent by the spell drops beside them. One knocked down with the
## player already there does not wait: its scene had its turn as they came in.
func _begin_waiting_scenes() -> void:
	if _scenes_waiting.is_empty() or ambience == null or _player == null or scene_running() or _player.relationship.is_fighting():
		return
	for character_id: StringName in _scenes_waiting.keys():
		var npc: NpcRuntimeState = _map.npcs.find_resident_npc(character_id)
		if npc == null or not npc.exists_in_map or npc.life_status == CharacterRuntimeLifeStatus.Value.DEAD:
			_scenes_waiting.erase(character_id)
			continue
		if npc.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE or npc.relationship.is_fighting() or not player_hears(npc):
			continue
		_scenes_waiting.erase(character_id)
		_start_own_calls(npc, true)
		if scene_running():
			return


## One of them comes due: while the player is still there (present(ob)) and it is for them,
## a conscious NPC acts (its line read only by a player awake to it).
func _own_call(npc: NpcRuntimeState, index: int) -> void:
	if npc == null or not npc.exists_in_map or npc.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE or not player_shares_zone(npc):
		return
	var hooks: NpcHooks = npc.definition().hooks()
	if hooks == null or index < 0 or index >= hooks.calls.size():
		return
	var act: ScriptedAct = hooks.calls[index].act
	teller = npc.character_id if hooks.calls[index].hurry else &""
	# A scene's call was judged as the scene began.
	if hooks.calls[index].scene:
		_map.acts.run(act, npc, ambience.random().legacy_random)
		teller = &""
		return
	var facts: ScriptedAct.Facts = _map.acts.facts()
	facts.draw = ambience.random().legacy_random
	facts.npc_zone = npc.world_location().zone_id
	if act.applies_to(_player.state.gender, _player.state.affiliation.class_id, facts):
		_map.acts.run(act, npc, ambience.random().legacy_random)
	teller = &""


# --- scenes (主线 A; DECISIONS「剧情演出」) ---

## The player stands and watches while the NPC's scene calls are still to come: the
## session holds their walking and the HUD takes E as 继续; the camera looks at the NPC.
func _begin_scene(npc: NpcRuntimeState) -> void:
	if not scene_npc_id.is_empty() or npc == null:
		return
	_map.staging.opening()
	scene_npc_id = npc.character_id
	scene_focus_id = npc.character_id
	# Seen once it began: a scene cut short (the player dead, a Continue) is not played again.
	var hooks: NpcHooks = npc.definition().hooks()
	if hooks != null and not hooks.scene_mark.is_empty() and _player != null:
		_player.state.marks[hooks.scene_mark] = 1
		_map.open_found_ways(hooks.scene_mark)
	if session != null:
		session.hold_scene(true)


## Over once none of its scene calls is still to come (said, hurried or cancelled: the NPC
## gone, the player off the map): the camera comes back to the player.
func _advance_scene() -> void:
	if act_scene:
		# A room's own scene: over when its last line is read and what that showed is over. The box
		# shut by anything that told nobody (no page of it is open any more) counts as read: the
		# player is never left held with nothing to read.
		if not _act_scene_read and teller.is_empty() and (_map.hud() == null or not _map.hud().dialogue_box.telling(ACT_TELLER)):
			_act_scene_read = true
		if _act_scene_read and not _map.staging.busy() and not _map.staging.between():
			end_scene()
		return
	if scene_npc_id.is_empty():
		return
	var npc: NpcRuntimeState = _map.npcs.find_resident_npc(scene_npc_id)
	if npc != null and npc.exists_in_map and ambience != null:
		var hooks: NpcHooks = npc.definition().hooks()
		if hooks != null:
			for index: int in hooks.calls.size():
				if hooks.calls[index].scene and ambience.has_call(npc.character_id, NpcAmbience.own_call(index)):
					return
	# 过场演出 B: its last lines are still being read and what they show still plays (someone
	# walking out): the scene holds until that is over.
	if _map.staging.busy():
		return
	end_scene()


## 过场演出 B: the scene's last lines are read and what they showed is over (or a fight cut it
## short): it ends now if none of its calls is still to come, not at the world's next beat.
func scene_settled() -> void:
	_advance_scene()


func end_scene() -> void:
	if scene_npc_id.is_empty() and not act_scene:
		return
	# What the scene showed is let go: everyone back where it stood (WorldMapStaging).
	_map.staging.close()
	_scene_calls.clear()
	scene_npc_id = &""
	scene_focus_id = &""
	var told: bool = act_scene
	if act_scene:
		act_scene = false
		_act_scene_read = false
		teller = &""
	if session != null:
		session.hold_scene(false)
	# A room's scene cut short with lines unread (the map left): they are in 消息; the box does not
	# go on telling them somewhere else.
	if told and _map.hud() != null and _map.hud().dialogue_box.telling(ACT_TELLER):
		_map.hud().dialogue_box.close()


func scene_running() -> bool:
	return not scene_npc_id.is_empty() or act_scene


## 过场演出 房间动作 (DECISIONS「房间动作当过场」): a room's own command begins to be told as a scene —
## from here until told_act_scene() the lines its act says are ACT_TELLER's, read in the dialogue
## box, and the player is held as an NPC's scene holds them. False (nothing begun: the act runs as
## ever, its lines into 消息 and the bubbles) with the feel's dialogue box off, with no HUD to read it
## in, on a map the player is not on, for a player who cannot read (down), or inside another scene.
func begin_act_scene() -> bool:
	if (
		scene_running() or session == null or session.active_map() != _map or _map.hud() == null or _player == null
		or _player.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE
		or not GameContent.catalog().pacing().feel.shows_dialogue_box()
	):
		return false
	_map.staging.opening()
	act_scene = true
	_act_scene_read = false
	teller = ACT_TELLER
	scene_focus_id = &""
	session.hold_scene(true)
	return true


## The command has run: every step is settled and its lines are in the box (or nowhere: it said
## nothing, a fight took them as its opening). What follows is no longer the scene's to tell.
## `reading`: a page of it is open (the HUD's dialogue box); none: it is over as soon as what it
## shows is.
func told_act_scene(reading: bool) -> void:
	if not act_scene:
		return
	teller = &""
	if not reading:
		_act_scene_read = true
	_advance_scene()


## The dialogue box has read out the scene's last line, or was shut on it (a fight, a fall).
func act_scene_read() -> void:
	if act_scene and teller.is_empty():
		_act_scene_read = true
		_advance_scene()


## The scene's next call comes now (过场演出 B: what the last one showed is over). False when
## none is still to come.
func hurry_scene() -> bool:
	if scene_npc_id.is_empty() or ambience == null:
		return false
	var npc: NpcRuntimeState = _map.npcs.find_resident_npc(scene_npc_id)
	var hooks: NpcHooks = null if npc == null else npc.definition().hooks()
	if hooks == null:
		return false
	var waiting: Array[int] = []
	for index: int in hooks.calls.size():
		if hooks.calls[index].scene and ambience.has_call(scene_npc_id, NpcAmbience.own_call(index)):
			waiting.append(index)
	return not waiting.is_empty() and ambience.hurry_own_calls(scene_npc_id, waiting)


## The camera goes to `npc` while a scene runs (an act's lines, its `by`, its `drop`).
func scene_look_at(npc: NpcRuntimeState) -> void:
	if scene_running() and npc != null:
		scene_focus_id = npc.character_id


## The body the scene's camera looks at now, or null (no scene, or the one looked at is gone).
func scene_focus_body() -> Node2D:
	if not scene_running():
		return null
	var npc: NpcRuntimeState = _map.npcs.find_resident_npc(scene_focus_id)
	if npc == null or not npc.exists_in_map:
		npc = _map.npcs.find_resident_npc(scene_npc_id)
	if npc == null or not npc.exists_in_map:
		return null
	var body: WorldCharacterBody2D = _map.npcs.runtime_body_for_character(npc.character_id)
	return body if body != null and is_instance_valid(body) and body.is_inside_tree() else null


## interactive(ob) in the NPC's room: an unconscious player still counts.
func player_shares_zone(npc: NpcRuntimeState) -> bool:
	return (
		_player != null and _player.exists_in_world
		and npc.world_location().map_id == _player.world_location().map_id
		and npc.world_location().zone_id == _player.world_location().zone_id
	)


## What the player reads of an NPC: only in its place, and not while unconscious
## (damage.c unconcious() sets block_msg/all).
func player_hears(npc: NpcRuntimeState) -> bool:
	return player_shares_zone(npc) and _player.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE


## init() of an NPC that comes into the player's place (make_inventory(), move()).
func npc_arrived(npc: NpcRuntimeState) -> void:
	if (
		ambience != null and player_shares_zone(npc)
		and npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE
		and npc.definition().talk().has_greeting()
	):
		_await_greeting(npc)
	if ambience != null and player_shares_zone(npc):
		_start_own_calls(npc)
		meet(npc)
		_consider_stealing(npc)
		_map.patrols.meet(npc)
		_map.hostilities.player_init([npc])


## The player's init() for one who walks into their place, and its own (a constable's catch).
func npc_walked_in(npc: NpcRuntimeState) -> void:
	meet(npc)
	_map.hostilities.player_init([npc])
	_map.patrols.meet(npc)


## The player meets `npc` in their room (游识神通's list).
func meet(npc: NpcRuntimeState) -> void:
	# A ghost is seen only by a ghost (char.c visible()); one not seen is not met.
	if _player != null and _player.exists_in_world and _map.player_sees(npc):
		PlayerEssenceMagic.meet(_player.state, npc, not _map.npcs.summoner_of(npc.character_id).is_empty())


## Recognition is not an ES2 greeting roll. Say it once on entry, even at a gate
## with several guards, without suppressing any of their normal actions.
func _welcome(npc: NpcRuntimeState, welcomed: Dictionary[StringName, bool]) -> void:
	var id: StringName = npc.definition().definition_id
	if welcomed.has(id) or not GameContent.catalog().has_salutation(id):
		return
	if _map.session == null or _map.hud() == null or not npc.exists_in_map or not _map.player_sees(npc):
		return
	if npc.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE or npc.relationship.is_fighting():
		return
	var words: String = GameContent.catalog().greeting_for(id, _player.state, _map.session.quest_condition_test())
	if not words.is_empty():
		welcomed[id] = true
		var said: String = tr("{npc}说道：{line}").format({"npc": tr(npc.definition().display_name), "line": tr(words)})
		_map.hud().npc_says(npc, [ColoredLine.new(said)], [said], false, false, true)


## thief.c init(): a player coming into its place (or it into theirs) is robbed one
## second later when random(kar) < chance_below; a fighting thief always tries.
func _consider_stealing(npc: NpcRuntimeState) -> void:
	var steal: NpcSteal = npc.definition().dealings().steal
	if (
		steal == null or ambience == null or ambience.has_call(npc.character_id, NpcAmbience.STEAL) or pending_steals.has(npc.character_id)
		or not npc.exists_in_map or npc.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE
	):
		return
	if npc.relationship.is_fighting() or steal.starts(_player.state.attributes.karma, ambience.random()):
		ambience.start_call(npc.character_id, NpcSteal.START_DELAY_SECONDS, NpcAmbience.STEAL)


## steal_it() and steal.c main() one second on; compelete_steal() three seconds after.
func _steal_step(npc: NpcRuntimeState) -> void:
	if npc == null:
		return
	var pending: Dictionary = pending_steals.get(npc.character_id, {})
	pending_steals.erase(npc.character_id)
	if pending.is_empty():
		_start_stealing(npc)
	else:
		_complete_stealing(npc, pending)


## steal_it(): only if the player is still there; steal.c main() picks present(what)
## or a random thing the player carries and fixes the odds.
func _start_stealing(npc: NpcRuntimeState) -> void:
	if not npc.exists_in_map or npc.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE or not player_shares_zone(npc):
		return
	if GameContent.catalog().zone_forbids_fighting(npc.world_location().zone_id):
		return
	var steal: NpcSteal = npc.definition().dealings().steal
	# DECISIONS「任务物品不被拿走」: a thief never takes what cannot be dropped (no_drop): it is neither
	# the thing named nor among those picked from (ES2's steal.c takes anything).
	var item_id: StringName = _player_item_with_alias(steal.what)
	if item_id.is_empty():
		var carried: Array[StringName] = []
		for id: StringName in _player_carried_item_ids():
			if not _kept_from_thieves(id):
				carried.append(id)
		if carried.is_empty():
			return
		item_id = carried[ambience.random().legacy_random(carried.size())]
	var thief_fighting: bool = npc.relationship.is_fighting()
	var sp: int = NpcSteal.thief_odds(
		npc.character_state.skills.effective_level(&"stealing"), npc.character_state.attributes.karma,
		npc.times_caught, thief_fighting,
	)
	if thief_fighting:
		npc.busy.start_busy(3)
	var dp: int = NpcSteal.victim_odds(
		_player.state.spirit.current, _inventory.subtree_weight(item_id), _player.relationship.is_fighting(),
		_player.state.equipment.has_weapon_instance(item_id) or _player.armor.is_worn(item_id),
	)
	pending_steals[npc.character_id] = {"item": item_id, "sp": sp, "dp": dp}
	ambience.start_call(npc.character_id, NpcSteal.COMPLETE_DELAY_SECONDS, NpcAmbience.STEAL)


## compelete_steal(): the player must still be there; caught, the two fight (fight_ob).
## Taken, ES2 tells the player nothing; deviation (owner, modern fixes): the player
## reads what is gone, not who took it (one knocked out reads it on waking).
func _complete_stealing(npc: NpcRuntimeState, pending: Dictionary) -> void:
	# A thief killed meanwhile is gone (destructed: no `me` to move anything to).
	if not npc.exists_in_map or npc.life_status == CharacterRuntimeLifeStatus.Value.DEAD or not player_shares_zone(npc):
		return
	var item_id: StringName = pending["item"]
	if not _player_carried_item_ids().has(item_id):
		return
	var conscious: bool = _player.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE
	var outcome: NpcSteal.Outcome = NpcSteal.resolve(pending["sp"], pending["dp"], conscious, ambience.random())
	match outcome:
		NpcSteal.Outcome.TAKEN:
			# ob->move(me); a thing too heavy for the thief stays (its own notice only)
			# and steal.c returns before its last two draws.
			var item_name: String = tr(_item_content(item_id).display_name)
			if not ItemHandlingService.hand_over(npc, item_id, _map.floor_items.item_authorities()):
				return
			NpcSteal.after_taken(pending["sp"], conscious, npc.character_state.attributes.intelligence, ambience.random())
			# TRANSLATORS: a thief took {item} from the player unseen; the player notices it is gone.
			var noticed: String = tr("你忽然觉得身上一轻，{item}不见了！")
			if not conscious:
				# TRANSLATORS: a thief took {item} from the player lying unconscious; read on waking.
				noticed = tr("你昏迷不醒的时候，身上的{item}被人拿走了！")
			_map.hud().append_log_lines([noticed.format({"item": item_name})], true)
			if _map.hud().inventory_is_open():
				_map.hud().show_inventory(session.player_inventory_rows())
		NpcSteal.Outcome.CAUGHT:
			var lines: Array[String] = [
				tr("你一回头，正好发现{npc}的手正抓著你身上的{item}！").format({
					"npc": tr(npc.definition().display_name), "item": tr(_item_content(item_id).display_name),
				}),
				tr("你喝道：「干什麽！」"),
			]
			npc.times_caught += 1
			var participants: Array[CombatSliceCharacterBinding] = _map.combat_lifecycle.build_participants()
			var started: CombatSliceInitiationResult = session.combat_encounter_coordinator().start_production(
				CombatSliceProjectionBuilder.find_binding(participants, _player.character_id),
				CombatSliceProjectionBuilder.find_binding(participants, npc.character_id),
				CombatTriggerCause.Value.PLAYER_SPAR,
			)
			if started.outcome == CombatSliceInitiationResult.Outcome.COMPLETED:
				npc.busy.start_busy(5)
				_map.hostilities.announce_fight(lines)
			else:
				_map.hud().append_log_lines(lines)


## The player's own things (all_inventory(me)), in inventory order.
func _player_carried_item_ids() -> Array[StringName]:
	return _inventory.direct_children(ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, _player.character_id))


## present(alias, me): the first of the player's own things answering to `alias` that a thief may take.
func _player_item_with_alias(alias: StringName) -> StringName:
	for item_id: StringName in _player_carried_item_ids():
		var content: ItemContentDefinition = _item_content(item_id)
		if content != null and content.aliases().has(String(alias)) and not content.no_drop:
			return item_id
	return &""


## Whether a thief leaves `item_id` alone: it cannot be dropped (no_drop).
func _kept_from_thieves(item_id: StringName) -> bool:
	var content: ItemContentDefinition = _item_content(item_id)
	return content != null and content.no_drop


func _item_content(item_id: StringName) -> ItemContentDefinition:
	var item: ItemInstance = _item_index.resolve(item_id)
	return null if item == null else GameContent.catalog().item(item.item_definition_id)


## char.c heart_beat() reaches chat() for a conscious NPC that is neither busy nor
## fighting, and beats while the player is in its place. A walking NPC is still
## making its last move. Deviation: an unconscious NPC says nothing (DECISIONS 4D).
## The player need not be conscious; only what they read is (`_player_hears`).
## A constable on its beat (NpcPatrol) beats wherever the player is on its map (owner,
## 乔阴 A Q1: they patrol the street).
func _chats(npc: NpcRuntimeState) -> bool:
	return (
		npc.exists_in_map and npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE
		and not npc.relationship.is_fighting() and not npc.busy.is_busy()
		and npc.chat_talk().has_chat()
		and (player_shares_zone(npc) or npc.definition().dealings().patrol != null)
		# A stroll about its own room (WorldMapNpcIdle) is no walk: it chats as one standing.
		and (not npc_walker().is_walking(npc.character_id) or npc_walker().is_strolling(npc.character_id))
	)


## One chat entry: a line is read by a player who hears the NPC and stands by it (far off it
## says nothing to them; DECISIONS「说话和交互」); the others act as npc.c's chat() does.
func _act(npc: NpcRuntimeState, entry: Variant) -> void:
	if entry is String:
		if player_hears(npc) and player_near(npc):
			_map.hud().npc_says(npc, [ColoredLine.new(NpcTalk.line(entry))], [NpcTalk.line(entry)], false, true)
			_map.session.chat_heard(npc, NpcTalk.line(entry))
	elif entry is ColoredLine:
		if player_hears(npc) and player_near(npc):
			_map.hud().npc_says(npc, [ColoredLine.new(NpcTalk.line(entry.text), entry.color)], [NpcTalk.line(entry.text)], false, true)
			_map.session.chat_heard(npc, NpcTalk.line(entry.text))
	elif entry is StringName and entry == NpcTalk.RANDOM_MOVE:
		random_move(npc)
	elif entry is StringName and entry == NpcTalk.PATROL:
		_map.patrols.step(npc)
	elif entry is StringName and NpcTalk.COMMANDS.has(entry):
		_command(npc, entry)
	elif entry is NpcDrinkAction:
		_drink(npc, entry)
	elif entry is NpcSpecialAction:
		_special(npc, entry)


## u/cp/chater2.c's command("get all"), ("wear all") and ("wield all"): the player in its
## room sees what it does.
func _command(npc: NpcRuntimeState, command: StringName) -> void:
	var lines: Array[String] = []
	match command:
		NpcTalk.GET_ALL:
			lines = _map.floor_items.npc_get_all(npc)
		NpcTalk.WEAR_ALL:
			lines = _map.npcs.npc_wear_all(npc.character_id)
		NpcTalk.WIELD_ALL:
			lines = _map.npcs.npc_wield_all(npc.character_id)
	if not lines.is_empty() and player_hears(npc):
		_map.hud().append_log_lines(lines)
	if not lines.is_empty() and _map.hud().inventory_is_open() and session != null:
		_map.hud().show_inventory(session.player_inventory_rows())


## npc.c's chat functions outside a fight (安惜迩's exert powerfade): with no enemy
## a perform or a spell refuses; an exert runs. The player in the NPC's place sees
## what it shows.
func _special(npc: NpcRuntimeState, action: NpcSpecialAction) -> void:
	var content: CombatSliceContentProfile = _map.npcs.npc_content(npc)
	var binding: CombatSliceCharacterBinding = WorldCombatBindingAdapter.from_npc(npc, content)
	if binding == null:
		return
	var context := SpecialContext.new(
		CombatNpcChat.side_of(binding, npc), [], ambience.random().legacy_random, GameContent.catalog(), null,
	)
	if not NpcSpecials.run(action, context) or not player_hears(npc):
		return
	var lines: Array[ColoredLine] = []
	for line: VisionLine in context.lines:
		# Out of a fight only exert lines show: $N is the NPC.
		lines.append(ColoredLine.new(MessageGrammar.fill(tr(line.template).strip_edges(), MessageGrammar.other(npc.character_state.gender), tr(npc.definition().display_name)), line.color))
	_map.hud().append_colored_lines(lines)


## drunk.c do_drink(): it drinks, drops the emptied container where it stands,
## or asks for more.
func _drink(npc: NpcRuntimeState, action: NpcDrinkAction) -> void:
	var location: WorldLocationState = npc.world_location()
	var drank: NpcDrinkService.Result = NpcDrinkService.drink(npc, action, WorldMapFloorItems.floor_endpoint(location), _inventory, _item_index, _liquids)
	if drank.outcome == NpcDrinkService.Outcome.AUTHORITY_FAILURE:
		push_error("%s could not drink: its carried liquid is inconsistent" % npc.character_id)
		return
	if not drank.dropped_item_id.is_empty():
		var body: WorldCharacterBody2D = _map.npcs.runtime_body_for_character(npc.character_id)
		_map.floor_items.add_dropped_item_view(drank.dropped_item_id, location, _map.floor_items.at_feet(location, Vector2.ZERO if body == null else body.global_position))
	if player_hears(npc):
		_map.hud().append_log_lines(drank.lines)


## npc.c random_move() through go.c, within the NPC's range (NpcRandomMove). The
## body walks; its place changes now. False when nothing moved.
func random_move(npc: NpcRuntimeState) -> bool:
	var spawn: NpcSpawnDefinition = GameContent.catalog().spawn(npc.spawn_id)
	var from_zone_id: StringName = npc.world_location().zone_id
	if spawn == null or ambience == null or spawn.stays:
		return false
	# NpcHooks calls_hold (owner, 鬼门关 Q2): it stays while its calls for the player run.
	var hooks: NpcHooks = npc.definition().hooks()
	if hooks != null and hooks.calls_hold and ambience.has_own_calls(npc.character_id):
		return false
	if departures.has(npc.character_id):
		return false
	var move: NpcRandomMove.Move = NpcRandomMove.choose(GameContent.catalog(), from_zone_id, spawn.zone_id, ambience.random(), _door_closed_between, true)
	if move == null:
		return false
	var seen: bool = player_hears(npc)
	var body: WorldCharacterBody2D = _map.npcs.runtime_body_for_character(npc.character_id)
	if not move.portal_id.is_empty():
		return _depart(npc, move, body, seen)
	# A way that is a jump on this map (the 地牢's maze: its rooms lie apart) is no walk: the
	# NPC is simply there, as the player is.
	if (
		not npc_walker().walk_into(npc.character_id, body, _map.physical_zone(from_zone_id), _map.physical_zone(move.to_zone_id), ambience.random())
		and not (_jump_between(from_zone_id, move.to_zone_id) and npc_walker().place_into(npc.character_id, body, _map.physical_zone(move.to_zone_id), ambience.random()))
	):
		return false
	npc.set_world_location(_map.location_for_zone(move.to_zone_id))
	if seen:
		_map.hud().append_log_lines([move.leave_line(npc.definition().display_name)])
	# The player's init() for one who walks in.
	if player_shares_zone(npc):
		meet(npc)
		_map.hostilities.player_init([npc])
	return true


## random_move() through a door to another map: the NPC walks to the passage and goes
## through it when it gets there (finish_departures()); where no path leads, it goes at
## once. False when the way is shut or leads to no map of this world.
func _depart(npc: NpcRuntimeState, move: NpcRandomMove.Move, body: WorldCharacterBody2D, seen: bool) -> bool:
	var portal: PortalDefinition = GameContent.catalog().portal(move.portal_id)
	if portal == null or session == null or session.world_map_of(portal.destination_map_id) == null or not _map.is_portal_open(portal.portal_id):
		return false
	var passage: Vector2 = _map.passage_position(portal.portal_id)
	var zone: WorldPhysicalZoneArea2D = _map.physical_zone(portal.source_zone_id)
	var spot: Vector2 = Vector2.INF
	if body != null and zone != null and passage.is_finite():
		# As near the passage as a body may stand (a save takes the walk's end, and a passage
		# or a door's footprint is no place to stand) and walk to.
		var inward: Vector2 = (zone.global_rect().get_center() - passage).normalized()
		for step: int in range(0, 12):
			var near: Vector2 = passage + inward * 8.0 * step
			if MapPlacementValidator.is_valid_character_position(_map, portal.source_zone_id, near) and npc_walker().walk_to(npc.character_id, body, zone, zone, near):
				spot = near
				break
	departures[npc.character_id] = {"portal": portal, "spot": spot}
	if seen:
		_map.hud().append_log_lines([move.leave_line(npc.definition().display_name)])
	if not spot.is_finite():
		finish_departures(false)
	return true


## Whether a passage of this map leads from one zone to the other (a jump, not a walk).
func _jump_between(from_zone_id: StringName, to_zone_id: StringName) -> bool:
	for portal: PortalDefinition in GameContent.catalog().portals_for_map(_map.map_id()):
		if portal.source_zone_id == from_zone_id and portal.destination_zone_id == to_zone_id and portal.destination_map_id == _map.map_id():
			return true
	return false


## random_move() in a fight (go.c): the way the NPC would walk out now, drawn by the
## fight's `draw`, or null when go.c fails.
func walk_out_move(character_id: StringName, draw: Callable) -> NpcRandomMove.Move:
	var npc: NpcRuntimeState = _map.npcs.find_resident_npc(character_id)
	var spawn: NpcSpawnDefinition = null if npc == null else GameContent.catalog().spawn(npc.spawn_id)
	if spawn == null:
		return null
	# Out by a building's door too (a shop is its own map since the remap): its body goes
	# through once the fight is over (walk_out()).
	return NpcRandomMove.choose_with(GameContent.catalog(), npc.world_location().zone_id, spawn.zone_id, draw, _door_closed_between, true)


## After the fight it walked out of (its 落荒而逃 told in the fight, and it was in
## `to_zone_id` from then on): the body walks there from where it stood, or is simply
## there when no path leads in (a doorway, the player in the way). A room on another map
## (a shop's own since the remap) it reaches through the passage that leads there.
## False when the zone has no room for it.
func walk_out(character_id: StringName, to_zone_id: StringName) -> bool:
	var npc: NpcRuntimeState = _map.npcs.find_resident_npc(character_id)
	if npc == null or session == null or not npc.exists_in_map:
		return false
	var random: WorldInteractionRandomSource = npc_ambience().random()
	var body: WorldCharacterBody2D = _map.npcs.runtime_body_for_character(npc.character_id)
	var to: WorldPhysicalZoneArea2D = _map.physical_zone(to_zone_id)
	var from: WorldPhysicalZoneArea2D = to
	for zone: WorldPhysicalZoneArea2D in _map.physical_zones():
		if body != null and zone.global_rect().has_point(body.global_position):
			from = zone
	if to == null:
		return _walk_out_through(npc, to_zone_id, npc.world_location().zone_id if from == null else from.zone_id)
	if not npc_walker().walk_into(npc.character_id, body, from, to, random) and not npc_walker().place_into(npc.character_id, body, to, random):
		return false
	npc.set_world_location(_map.location_for_zone(to_zone_id))
	return true


## walk_out() to a room on another map from `from_zone_id` (where its body stands): through
## an open passage that leads there, the one from that room first, then one from next door,
## else any of this map's (as a walk on one map ends simply there when no path leads in).
func _walk_out_through(npc: NpcRuntimeState, to_zone_id: StringName, from_zone_id: StringName) -> bool:
	var catalog: ContentCatalog = GameContent.catalog()
	var through: PortalDefinition = null
	var best: int = 3
	for portal: PortalDefinition in catalog.portals_for_map(_map.map_id()):
		if portal.destination_zone_id != to_zone_id or portal.destination_map_id == _map.map_id() or not _map.is_portal_open(portal.portal_id):
			continue
		var rank: int = 0 if portal.source_zone_id == from_zone_id else 1 if catalog.zones_adjacent(from_zone_id, portal.source_zone_id) else 2
		if rank < best:
			through = portal
			best = rank
	return through != null and session.move_npc_through(npc, _map, through)


## room.c valid_leave(): a closed door between the two zones stops the move.
func _door_closed_between(from_zone_id: StringName, to_zone_id: StringName) -> bool:
	for door: WorldDoor in _map.doors_by_id.values():
		var definition: DoorDefinition = GameContent.catalog().door(door.door_id)
		if definition != null and definition.zone_ids().has(from_zone_id) and definition.zone_ids().has(to_zone_id) and not door.is_open():
			return true
	return false
