class_name CombatEncounterResolution
extends CombatOpportunityBoundary

enum Failure { NONE, INCOMPLETE_ATTACK_CHAIN, OPPORTUNITY_FAILED, LIFECYCLE_FAILED, WORLD_COMPLETION_FAILED, PARTICIPANT_STATE_INVALID }

## Outcomes that would repeat every round if the fight went on: abort instead.
const FAILED_OPPORTUNITIES: Array[int] = [
	CombatSliceOpportunityResult.Outcome.INVALID_INPUT,
	CombatSliceOpportunityResult.Outcome.OPPONENT_SELECTION_FAILED,
	CombatSliceOpportunityResult.Outcome.FIGHT_DECISION_FAILED,
]

var _session: WorldSessionController
var _encounter: CombatEncounter
var _failure: Failure = Failure.NONE
var _result: CombatEncounterResult
var _lifecycles: Array[CombatSliceLifecycleResult] = []
var _announcements: Array[CombatLifecycleAnnouncement] = []
var _failed_special: SpecialReport
var _departure: StringName
## NPCs that walked out (go.c in a fight): character ID -> the zone they went to.
var _walked_out: Dictionary[StringName, StringName] = {}
## The fight ended because a side's last one walked out (not because nobody fought on).
var _ended_by_walking: bool = false
## DECISIONS「了结 / 放过」: one the player's side was killing fell, and its blow waits on
## the player's choice. Fallen ID -> [[the one who held, whether it was among its enemies],
## ...]: the player and those they called (BattlePace.after_knockout ASK).
var _held: Dictionary[StringName, Array] = {}
var _revive_remainder_ms: Dictionary[StringName, float] = {}
## Each holder's kill marks and enemies in their order before it held anyone (those held
## since kept in their places), so what is given back stands where it stood.
var _orders: Dictionary[StringName, Array] = {}
## combatd.c's winner_msg in a spar: whose blow ended it, and on whom (A2's 切磋首胜).
var _spar_winner: StringName = &""
var _spar_loser: StringName = &""
## 战斗拍数 D: a lesson's rounds, and the scheduler's count of rounds completed (set_lesson()).
var _lesson_rounds: int = 0
var _lesson_rounds_completed: Callable = Callable()
## 师娘彩蛋 花紫会 H2: (bindings) -> bool, true once a lesson with a goal is passed or failed
## before its rounds ran out (set_lesson()); invalid for a lesson of three rounds to show.
var _lesson_over: Callable = Callable()

var failure: Failure:
	get: return _failure
var result: CombatEncounterResult:
	get: return null if _result == null else _result.duplicate_snapshot()
## The special whose attack did not finish, when that failed the fight.
var failed_special: SpecialReport:
	get: return _failed_special
## The room a spell took the player to as they left the fight (dun.c), or empty.
var departure: StringName:
	get: return _departure

func _init(session: WorldSessionController, encounter: CombatEncounter) -> void:
	_session = session
	_encounter = encounter


## 战斗拍数 D: a lesson ends once `rounds` rounds completed (`rounds_completed` the scheduler's
## count); without it a lesson runs until a side stops. 师娘彩蛋 花紫会 H2: or once `over`
## ((bindings) -> bool) says its goal was passed or failed.
func set_lesson(rounds: int, rounds_completed: Callable, over: Callable = Callable()) -> void:
	_lesson_rounds = rounds
	_lesson_rounds_completed = rounds_completed
	_lesson_over = over

## The NPCs that walked out of this fight and where to (character ID -> zone).
func walked_out() -> Dictionary[StringName, StringName]:
	return _walked_out.duplicate()

## Whether the result came because a side's last one walked out.
func ended_by_walking() -> bool:
	return _ended_by_walking

## A spar's winner: who landed the blow that ended it, or whose chant won it (empty: nobody).
func spar_winner() -> StringName:
	return _spar_winner

func lifecycles() -> Array[CombatSliceLifecycleResult]:
	return _lifecycles.duplicate()

func fail(value: Failure) -> void:
	if _failure == Failure.NONE:
		_failure = value

func accept_tactical(value: CombatTacticalExecutionResult) -> void:
	if _failure != Failure.NONE or _result != null or _encounter.phase != CombatEncounterLifecycle.Value.ACTIVE:
		return
	if value == null or value.outcome != CombatTacticalExecutionResult.Outcome.DISENGAGED:
		return
	if _encounter.mode not in [CombatEncounterMode.Value.LETHAL, CombatEncounterMode.Value.SPAR, CombatEncounterMode.Value.LESSON]:
		return
	_departure = value.departure
	_result = CombatEncounterResult.new(_encounter.encounter_id, _encounter.mode,
		CombatEncounterResultKind.Value.FLED, [], [], [_session.player_runtime().character_id])

## Those who turn on the player's side: roar.c's kill_ob()s (the player), an NPC's
## ask_for_help() and its soldier's invocation() (CombatJoin). One already in the fight
## now kills its targets; one in the room but not in it comes in on the side against the
## player, killing its targets, each fighting it back (an NPC killed back by a soldier
## kills it back). Then the soldiers the player called come in on the player's side. A
## spar goes on to the death. Someone who cannot fight here (gone, not available) stays out.
func admit(bindings: Array[CombatSliceCharacterBinding], tactical: CombatTacticalExecutionResult) -> void:
	if _failure != Failure.NONE or _result != null or _encounter.phase != CombatEncounterLifecycle.Value.ACTIVE or tactical == null:
		return
	# 战斗拍数 D: nobody joins a lesson, and it never turns lethal.
	if _encounter.mode == CombatEncounterMode.Value.LESSON:
		return
	var player_id: StringName = _session.player_runtime().character_id
	var player: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(bindings, player_id)
	var player_participant: CombatParticipant = _encounter.participant_for(player_id)
	if player == null or player_participant == null:
		return
	var enemy_side: StringName = &""
	for side_id: StringName in _encounter.side_ids():
		if side_id != player_participant.side_id:
			enemy_side = side_id
			break
	var map: WorldMapController = _session.active_map() as WorldMapController
	var coordinator: CombatEncounterCoordinator = _session.combat_encounter_coordinator()
	var joins: Array[CombatJoin] = []
	for joiner_id: StringName in tactical.joiners:
		joins.append(CombatJoin.new(joiner_id, [player_id]))
	joins.append_array(tactical.joins)
	var warnings: Array[String] = []
	var turned: bool = false
	for join: CombatJoin in joins:
		if _admit_join(bindings, join, player_id, enemy_side, map):
			turned = true
			if join.target_ids.has(player_id):
				warnings.append(coordinator.kill_warning_name(join.joiner_id))
	coordinator.note_warnings(warnings)
	var allied: bool = false
	for ally_id: StringName in tactical.allies:
		allied = _admit_ally(bindings, ally_id, player, player_participant.side_id, map) or allied
	if turned or allied:
		_encounter.escalate_to_lethal()


## One join: whether its kill_ob()s were made (and it is in the fight now).
func _admit_join(
	bindings: Array[CombatSliceCharacterBinding], join: CombatJoin, player_id: StringName, enemy_side: StringName,
	map: WorldMapController,
) -> bool:
	var targets: Array[CombatSliceCharacterBinding] = []
	for target_id: StringName in join.target_ids:
		var target: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(bindings, target_id)
		if target != null:
			targets.append(target)
	if targets.is_empty():
		return false
	var binding: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(bindings, join.joiner_id)
	if binding != null:
		for target: CombatSliceCharacterBinding in targets:
			binding.relationship.mark_lethal_target(target.character_id)
			if join.killed_back and target.character_id != player_id:
				target.relationship.mark_lethal_target(binding.character_id)
		return true
	binding = null if map == null else map.combat_binding_for(join.joiner_id)
	var authority: CombatEncounterAuthorityBinding = _session.resolve_encounter_binding(join.joiner_id)
	if binding == null or authority == null or enemy_side.is_empty() or not _session.encounter_participant_is_available(join.joiner_id):
		return false
	var saved: Array[Array] = [[binding.relationship.opponent_ids(), binding.relationship.lethal_target_ids()]]
	for target: CombatSliceCharacterBinding in targets:
		saved.append([target.relationship.opponent_ids(), target.relationship.lethal_target_ids()])
	var engaged: bool = true
	for target: CombatSliceCharacterBinding in targets:
		# The player only fights back (fight_ob()); an NPC kills back when the joiner's
		# invocation() says so.
		var mutual: bool = join.killed_back and target.character_id != player_id
		var receipt: CombatSliceInitiationResult = (
			CombatSliceOpportunityExecutor.initiate_lethal_combat(binding, target) if mutual
			else CombatSliceOpportunityExecutor.initiate_directed_kill(binding, target)
		)
		engaged = engaged and receipt.outcome == CombatSliceInitiationResult.Outcome.COMPLETED
	if not engaged or not _encounter.admit(CombatParticipant.new(join.joiner_id, enemy_side, authority)):
		_restore(binding.relationship, saved[0][0], saved[0][1])
		for index: int in targets.size():
			_restore(targets[index].relationship, saved[index + 1][0], saved[index + 1][1])
		return false
	bindings.append(binding)
	return true


## heaven_soldier.c invocation() for the player: the soldier kill_ob()s each of the
## player's enemies that is living() (from the last, `while(i--)`), each of them an NPC
## that kill_ob()s it back, and it comes in on the player's side. False (nothing
## changed) when it cannot fight here or nobody of theirs stands.
func _admit_ally(
	bindings: Array[CombatSliceCharacterBinding], ally_id: StringName, player: CombatSliceCharacterBinding,
	side_id: StringName, map: WorldMapController,
) -> bool:
	if CombatSliceProjectionBuilder.find_binding(bindings, ally_id) != null:
		return false
	var binding: CombatSliceCharacterBinding = null if map == null else map.combat_binding_for(ally_id)
	var authority: CombatEncounterAuthorityBinding = _session.resolve_encounter_binding(ally_id)
	if binding == null or authority == null or not _session.encounter_participant_is_available(ally_id):
		return false
	var enemies: Array[CombatSliceCharacterBinding] = []
	for enemy_id: StringName in player.relationship.opponent_ids():
		var enemy: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(bindings, enemy_id)
		if (
			enemy != null and enemy.exists_in_encounter and enemy.combat_available
			and enemy.life_status == CombatSliceLifeStatus.Value.ACTIVE and _encounter.is_hostile(player.character_id, enemy_id)
		):
			enemies.append(enemy)
	enemies.reverse()
	if enemies.is_empty():
		return false
	var saved: Array[Array] = [[binding.relationship.opponent_ids(), binding.relationship.lethal_target_ids()]]
	for enemy: CombatSliceCharacterBinding in enemies:
		saved.append([enemy.relationship.opponent_ids(), enemy.relationship.lethal_target_ids()])
	var engaged: bool = true
	for enemy: CombatSliceCharacterBinding in enemies:
		engaged = engaged and CombatSliceOpportunityExecutor.initiate_lethal_combat(binding, enemy).outcome == CombatSliceInitiationResult.Outcome.COMPLETED
	if not engaged or not _encounter.admit(CombatParticipant.new(ally_id, side_id, authority)):
		_restore(binding.relationship, saved[0][0], saved[0][1])
		for index: int in enemies.size():
			_restore(enemies[index].relationship, saved[index + 1][0], saved[index + 1][1])
		return false
	bindings.append(binding)
	return true


## go.c in a fight: the NPC left the room, so it and everyone here stop fighting each
## other for good (as everyone does here when a fight ends: ES2's remove_all_enemy() and
## clean_up_enemy() kept the killer marks); the fight goes on without it, it counts for
## no side, and it is in the room it went to at once (whatever reaches the room, roar.c,
## ask_for_help(), no longer finds it). Its body walks there once the fight is over.
func depart(bindings: Array[CombatSliceCharacterBinding], character_id: StringName, zone_id: StringName) -> void:
	if _failure != Failure.NONE or _result != null or _encounter.phase != CombatEncounterLifecycle.Value.ACTIVE:
		return
	var leaver: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(bindings, character_id)
	if leaver == null or _session.player_runtime().character_id == character_id:
		return
	for other: CombatSliceCharacterBinding in bindings:
		if other == leaver:
			continue
		other.relationship.remove_lethal_relation(character_id)
		leaver.relationship.remove_lethal_relation(other.character_id)
	leaver.relationship.set_guarding(false)
	_walked_out[character_id] = zone_id
	var map: WorldMapController = _session.active_map() as WorldMapController
	var npc: NpcRuntimeState = null if map == null else map.find_resident_npc(character_id)
	if npc != null:
		# A room on another map (out by a shop's door, the shop its own map since the remap):
		# it is there already too, its body goes through once the fight is over.
		var there: WorldLocationState = map.location_for_zone(zone_id)
		var elsewhere: WorldMapController = _session.world_map_of_zone(zone_id) if there == null else null
		npc.set_world_location(there if elsewhere == null else elsewhere.location_for_zone(zone_id))


## Those still here: an NPC that walked out is in no side's count.
func _present(bindings: Array[CombatSliceCharacterBinding]) -> Array[CombatSliceCharacterBinding]:
	var here: Array[CombatSliceCharacterBinding] = []
	for binding: CombatSliceCharacterBinding in bindings:
		if not _walked_out.has(binding.character_id):
			here.append(binding)
	return here


## A relationship back as it was (an admission that could not be completed).
static func _restore(state: CombatRelationshipState, opponents: Array, lethal: Array) -> void:
	for target_id: StringName in state.lethal_target_ids():
		if not lethal.has(target_id):
			state.remove_lethal_relation(target_id)
	for target_id: StringName in state.opponent_ids():
		if not opponents.has(target_id):
			state.remove_opponent(target_id)


func take_announcements() -> Array[CombatLifecycleAnnouncement]:
	var taken: Array[CombatLifecycleAnnouncement] = _announcements.duplicate()
	_announcements.clear()
	return taken


func inspect(
	bindings: Array[CombatSliceCharacterBinding], event: CombatSchedulerEvent = null,
	tactical: CombatTacticalExecutionResult = null,
) -> bool:
	if _failure != Failure.NONE or _result != null:
		return false
	if event != null and event.resolution != null and event.resolution.outcome == CombatSliceOpportunityResult.Outcome.ATTACK_CHAIN_INCOMPLETE:
		fail(Failure.INCOMPLETE_ATTACK_CHAIN)
		return false
	var special: SpecialReport = _special_of(event, tactical)
	if special != null and not special.is_complete():
		_failed_special = special
		fail(Failure.INCOMPLETE_ATTACK_CHAIN)
		return false
	if event != null and event.resolution != null and event.resolution.outcome in FAILED_OPPORTUNITIES:
		fail(Failure.OPPORTUNITY_FAILED)
		return false
	_note_spar_winner(event, special)
	for victim: CombatSliceCharacterBinding in bindings:
		if (not victim.exists_in_encounter and victim.life_status != CombatSliceLifeStatus.Value.DEAD) or (victim.life_status == CombatSliceLifeStatus.Value.ACTIVE and not victim.combat_available):
			fail(Failure.PARTICIPANT_STATE_INVALID)
			return false
		var map: WorldMapController = _session.active_map() as WorldMapController
		# DECISIONS「主线卡死点」: one the story keeps only falls; struck again lying there, whoever
		# struck stops (else a fight on someone who cannot die would never end).
		if map != null and map.keep_alive(victim):
			_keep(bindings, victim)
		var required: CombatSliceOpportunityResult = CombatSliceOpportunityExecutor.inspect_lifecycle(victim)
		if required == null:
			continue
		# char.c heart_beat falls or dies whatever the fight: an armed spar's
		# wound can kill (combatd.c wounds on `is_killing || weapon`).
		var hitter: StringName = special.last_hitter(victim.character_id) if special != null else last_hitter(event, victim.character_id)
		var receipt: CombatSliceLifecycleResult = null if map == null else map.execute_encounter_lifecycle(victim, required, bindings, hitter)
		_lifecycles.append(receipt)
		if receipt == null or not receipt.completed():
			fail(Failure.LIFECYCLE_FAILED)
			return false
		# damage.c unconcious() and die(): announce() tells the room.
		if receipt.outcome == CombatSliceLifecycleResult.Outcome.UNCONSCIOUS_COMPLETE:
			_announcements.append(CombatLifecycleAnnouncement.new(victim.character_id, CombatLifecycleAnnouncement.UNCONSCIOUS))
			_hold(bindings, victim)
		elif receipt.outcome == CombatSliceLifecycleResult.Outcome.DEATH_COMPLETE:
			_announcements.append(CombatLifecycleAnnouncement.new(victim.character_id, CombatLifecycleAnnouncement.DEAD))
			_drop(victim.character_id)
	# A player who fell (or died) cannot choose: the fight goes on as ES2's.
	if not _held.is_empty():
		var me: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(bindings, _session.player_runtime().character_id)
		if me == null or me.life_status != CombatSliceLifeStatus.Value.ACTIVE:
			for victim_id: StringName in _held.keys():
				_resume(bindings, victim_id)
	_derive_result(_present(bindings))
	return _result == null


## DECISIONS「了结 / 放过」: `victim` fell, and the player, standing, or one standing they
## called (WorldMapNpcs.summoner_of()) was killing it: they stop (remove_killer()),
## remembering where it stood among their enemies, until the player finishes or spares it,
## or it comes to. The fight goes on meanwhile. Not with 击倒后 at 直接了结 (ES2: the next
## blow kills), nor for one of the player's own side; one of theirs lying down keeps its
## mark (it strikes nobody), and with nobody standing to strike there is nothing to ask.
func _hold(bindings: Array[CombatSliceCharacterBinding], victim: CombatSliceCharacterBinding) -> void:
	if _encounter.mode == CombatEncounterMode.Value.LETHAL and _keep(bindings, victim):
		return
	if BattlePace.after_knockout != BattlePace.AfterKnockout.ASK or _encounter.mode != CombatEncounterMode.Value.LETHAL:
		return
	var player_id: StringName = _session.player_runtime().character_id
	var player: CombatParticipant = _encounter.participant_for(player_id)
	var fallen: CombatParticipant = _encounter.participant_for(victim.character_id)
	var me: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(bindings, player_id)
	if player == null or fallen == null or me == null or fallen.side_id == player.side_id or me.life_status != CombatSliceLifeStatus.Value.ACTIVE:
		return
	var holders: Array = []
	for binding: CombatSliceCharacterBinding in bindings:
		if _plays_for_player(binding.character_id, player) and _standing(binding) and binding.relationship.has_lethal_target(victim.character_id):
			holders.append([binding.character_id, binding.relationship.has_opponent(victim.character_id)])
	if holders.is_empty():
		return
	for holder: Array in holders:
		var relationship: CombatRelationshipState = CombatSliceProjectionBuilder.find_binding(bindings, holder[0]).relationship
		_remember_order(holder[0], relationship)
		relationship.remove_lethal_relation(victim.character_id)
	_held[victim.character_id] = holders
	_revive_remainder_ms.erase(victim.character_id)


## DECISIONS「主线卡死点」: `victim` fell and a story step still hangs on them (StoryKeeps): whoever
## was killing them stops (remove_killer()), with nothing to choose — no 了结, whatever 击倒后 says.
## One the player's side was killing is spared as by 放过 (its `spared` hooks: a mood, a mark) and
## the battle says why. True when they are kept.
func _keep(bindings: Array[CombatSliceCharacterBinding], victim: CombatSliceCharacterBinding) -> bool:
	var map: WorldMapController = _session.active_map() as WorldMapController
	if map == null or not map.story_keeps(victim.character_id):
		return false
	var player: CombatParticipant = _encounter.participant_for(_session.player_runtime().character_id)
	var by_player: bool = false
	for binding: CombatSliceCharacterBinding in bindings:
		if binding.relationship.has_lethal_target(victim.character_id):
			by_player = by_player or (player != null and _plays_for_player(binding.character_id, player))
			binding.relationship.remove_lethal_relation(victim.character_id)
	if by_player:
		_announcements.append(CombatLifecycleAnnouncement.new(victim.character_id, CombatLifecycleAnnouncement.KEPT))
		_session.npc_spared(_session.resident_npc(victim.character_id))
	return true


## The player, or one on their side who fights for them: one they called (a soldier, a 阴鬼卒,
## their zombie, the 王府's riders), one following them (郭承, 卢卡: FLAG_FOLLOWS_PLAYER) or one
## standing its ground beside them where they are (the 湖畔's sword-bearer:
## NpcHooks.fights_beside_here). Owner 2026-11-19 (DECISIONS「了结 / 放过」Q2): the followers and
## those helpers hold for the choice as the summons do.
func _plays_for_player(character_id: StringName, player: CombatParticipant) -> bool:
	if character_id == player.participant_id:
		return true
	var participant: CombatParticipant = _encounter.participant_for(character_id)
	var map: WorldMapController = _session.active_map() as WorldMapController
	if participant == null or participant.side_id != player.side_id or map == null:
		return false
	if map.summoner_of(character_id) == player.participant_id:
		return true
	var npc: NpcRuntimeState = map.find_resident_npc(character_id)
	if npc == null:
		return false
	var hooks: NpcHooks = npc.definition().hooks()
	return npc.has_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER) or (hooks != null and hooks.fights_beside_here)


## Those the player's side holds its blow on, in the fight's order.
func held() -> Array[StringName]:
	var ids: Array[StringName] = []
	for participant: CombatParticipant in _encounter.participants():
		if _held.has(participant.participant_id):
			ids.append(participant.participant_id)
	return ids


## Whether the player themself was killing `victim_id` when it fell.
func player_held(victim_id: StringName) -> bool:
	for holder: Array in _held.get(victim_id, []):
		if holder[0] == _session.player_runtime().character_id:
			return true
	return false


## 了结: the held kill_ob()s are back, each where it stood; the next blow kills (ES2).
func finish(bindings: Array[CombatSliceCharacterBinding], victim_id: StringName) -> bool:
	if not _held.has(victim_id) or _result != null:
		return false
	_resume(bindings, victim_id)
	return true


## 放过: the player's side no longer kills it (remove_killer() stands): those who held let it be,
## and so does any other who fights for the player (one lying down that kept its mark, to wake
## and strike it). It lies where it fell and comes to on its own time, after the fight; with
## nobody else to fight, the fight is over at the next look.
func spare(bindings: Array[CombatSliceCharacterBinding], victim_id: StringName) -> bool:
	if not _held.has(victim_id) or _result != null:
		return false
	var player: CombatParticipant = _encounter.participant_for(_session.player_runtime().character_id)
	for binding: CombatSliceCharacterBinding in bindings:
		if player != null and _plays_for_player(binding.character_id, player) and binding.relationship.has_lethal_target(victim_id):
			binding.relationship.remove_lethal_relation(victim_id)
	_drop(victim_id)
	_announcements.append(CombatLifecycleAnnouncement.new(victim_id, CombatLifecycleAnnouncement.SPARED))
	# A2: a bounty's outlaw spared is taken to the 驿站 and paid for (WorldBounties).
	_session.bounties().outlaw_spared(_session.resident_npc(victim_id))
	# 主线 A: one whose hooks say so changes (NpcHooks `spared`: a mood, a mark).
	_session.npc_spared(_session.resident_npc(victim_id))
	return true


func _resume(bindings: Array[CombatSliceCharacterBinding], victim_id: StringName) -> void:
	for holder: Array in _held.get(victim_id, []):
		var binding: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(bindings, holder[0])
		var order: Array = _orders.get(holder[0], [[], []])
		if binding != null:
			binding.relationship.restore_lethal_target(victim_id, _before(order[0], victim_id), _before(order[1], victim_id) if holder[1] else null)
	_drop(victim_id)


## Held no more (given back, spared, dead): a holder that holds nobody now forgets its order.
func _drop(victim_id: StringName) -> void:
	var holders: Array = _held.get(victim_id, [])
	_held.erase(victim_id)
	_revive_remainder_ms.erase(victim_id)
	for holder: Array in holders:
		var still: bool = false
		for others: Array in _held.values():
			still = still or others.any(func(other: Array) -> bool: return other[0] == holder[0])
		if not still:
			_orders.erase(holder[0])


## The holder's kill marks and enemies in their order now, those it holds already kept
## where they stood.
func _remember_order(holder_id: StringName, relationship: CombatRelationshipState) -> void:
	var order: Array = _orders.get(holder_id, [[], []])
	_orders[holder_id] = [_merged(order[0], relationship.lethal_target_ids()), _merged(order[1], relationship.opponent_ids())]


## `known` with each of `now` not in it placed after the one before it in `now`.
static func _merged(known: Array, now: Array[StringName]) -> Array:
	var merged: Array = known.duplicate()
	for index: int in now.size():
		if merged.has(now[index]):
			continue
		merged.insert(0 if index == 0 else merged.find(now[index - 1]) + 1, now[index])
	return merged


## The ones that stood before `id` in `order`.
static func _before(order: Array, id: StringName) -> Array[StringName]:
	var before: Array[StringName] = []
	before.assign(order.slice(0, maxi(order.find(id), 0)))
	return before


## Fight seconds until the first held one's revive call_out comes due (0 when one is due).
func next_revive_seconds() -> float:
	var map: WorldMapController = _session.active_map() as WorldMapController
	var soonest: float = INF
	for victim_id: StringName in held():
		var npc: NpcRuntimeState = null if map == null else map.find_resident_npc(victim_id)
		if npc == null or npc.life_status != CharacterRuntimeLifeStatus.Value.UNCONSCIOUS:
			return 0.0
		soonest = minf(soonest, maxf(0.0, float(npc.revive_in_ms) - _revive_remainder_ms.get(victim_id, 0.0)) / 1000.0)
	return soonest


## The revive call_out of each held one runs on the fight's clock (owner: the others lying
## in a fight wake after it): one whose time comes before the player chose comes to, and
## the fight goes on as ES2's (the held kill_ob()s back first). One that died or woke
## otherwise is held no more.
func advance_held(delta_seconds: float, bindings: Array[CombatSliceCharacterBinding]) -> void:
	if _held.is_empty() or _failure != Failure.NONE or _result != null or delta_seconds < 0.0:
		return
	var map: WorldMapController = _session.active_map() as WorldMapController
	for victim_id: StringName in held():
		var npc: NpcRuntimeState = null if map == null else map.find_resident_npc(victim_id)
		if npc == null or npc.life_status == CharacterRuntimeLifeStatus.Value.DEAD:
			_drop(victim_id)
			continue
		if npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE:
			_resume(bindings, victim_id)
			continue
		var elapsed: float = _revive_remainder_ms.get(victim_id, 0.0) + delta_seconds * 1000.0
		var whole: int = int(elapsed)
		_revive_remainder_ms[victim_id] = elapsed - whole
		npc.set_revive_in_ms(npc.revive_in_ms - whole)
		if npc.revive_in_ms > 0:
			continue
		_resume(bindings, victim_id)
		map.npc_life.revive(npc, false)
		# combatd.c announce(ob, "revive").
		_announcements.append(CombatLifecycleAnnouncement.new(victim_id, CombatLifecycleAnnouncement.REVIVE))

## What a special file did since the last check: a timed apply's remove_effect()
## (the event) or the player's perform (the tactical result).
static func _special_of(event: CombatSchedulerEvent, tactical: CombatTacticalExecutionResult) -> SpecialReport:
	if event != null and event.special != null:
		return event.special
	if event != null and event.chat != null and event.chat.special() != null:
		return event.chat.special()
	return null if tactical == null else tactical.special


## damage.c last_damage_from: who hit the victim last in this opportunity (the
## riposte comes after the forward blow), NPC chat (a spell) or special (its
## attacks), or empty when nobody did.
## The blow that ended a spar (combatd.c: a friendly hit that drew kee stops both, and the
## hitter wins): its attacker and victim are kept.
## NpcHooks.spar_won_mark (native, DECISIONS「第九章 A」): the player who won the spar against
## `loser` gets its mark, and a way that mark finds opens (the 校武场's bouts, one after another).
func _mark_spar_won(loser: NpcRuntimeState) -> void:
	var hooks: NpcHooks = null if loser == null else loser.definition().hooks()
	var player := _session.player_runtime()
	if hooks == null or hooks.spar_won_mark.is_empty() or player == null or player.state == null:
		return
	player.state.marks[hooks.spar_won_mark] = 1
	var map: WorldMapController = _session.active_map() as WorldMapController
	if map != null:
		map.open_found_ways(hooks.spar_won_mark)


## NpcHooks.spar_over_mark (native, DECISIONS「师娘彩蛋 A」): the player whose spar with `other`
## a blow ended — theirs or the NPC's — gets its mark (何守拙: 过了招, whoever touched whom).
func _mark_spar_over(other: NpcRuntimeState) -> void:
	var hooks: NpcHooks = null if other == null else other.definition().hooks()
	var player := _session.player_runtime()
	if hooks == null or hooks.spar_over_mark.is_empty() or player == null or player.state == null:
		return
	player.state.marks[hooks.spar_over_mark] = 1


## A special's attacks (the player's 逐 / 点, 缺's due blow, an NPC chat special) end a spar
## the same way an ordinary opportunity does: each forward blow and riposte, in order.
func _note_spar_winner(event: CombatSchedulerEvent, special: SpecialReport) -> void:
	_note_chant(event)
	if _encounter.mode != CombatEncounterMode.Value.SPAR:
		return
	# 步玄 A (DECISIONS「打着念」): a fight chant's last line won it for the NPC.
	if event != null and event.chat != null and event.chat.ends_spar():
		_spar_winner = event.actor_id
		_spar_loser = &""
		return
	if event != null and event.resolution != null:
		_note_spar_blows(event.resolution.forward_result, event.resolution.chain_result)
	if special != null:
		for attack: SpecialAttack in special.attacks():
			_note_spar_blows(attack.forward, attack.chain)


## NpcHooks.fight_chant (步玄 A; DECISIONS「打着念」): a line's mark is set on the player as it is said.
func _note_chant(event: CombatSchedulerEvent) -> void:
	if event == null or event.chat == null or event.chat.chant_mark().is_empty():
		return
	var player := _session.player_runtime()
	if player != null and player.state != null:
		player.state.marks[event.chat.chant_mark()] = 1


func _note_spar_blows(forward: CombatSingleAttackExecutionResult, chain: CombatAttackChainResult) -> void:
	if forward != null and forward.post_relationship_result != null and forward.post_relationship_result.winner_selection_reached:
		_spar_winner = forward.attacker_id
		_spar_loser = forward.victim_id
	if chain != null and chain.reverse_execution_reached and chain.reverse_relationship_result != null and chain.reverse_relationship_result.winner_selection_reached:
		_spar_winner = chain.reverse_attacker_id
		_spar_loser = chain.reverse_victim_id


static func last_hitter(event: CombatSchedulerEvent, victim_id: StringName) -> StringName:
	if event != null and event.special != null:
		return event.special.last_hitter(victim_id)
	if event != null and event.chat != null and event.chat.special() != null:
		return event.chat.special().last_hitter(victim_id)
	if event != null and event.chat != null:
		return event.actor_id if event.chat.damaged(victim_id) else &""
	if event == null or event.resolution == null:
		return &""
	var opportunity: CombatSliceOpportunityResult = event.resolution
	var chain: CombatAttackChainResult = opportunity.chain_result
	if chain != null and chain.reverse_execution_reached and chain.reverse_victim_id == victim_id and _hit(chain.reverse_ordinary_result):
		return chain.reverse_attacker_id
	var forward: CombatSingleAttackExecutionResult = opportunity.forward_result
	if forward != null and event.target_id == victim_id and _hit(forward.ordinary_attack_result):
		return event.actor_id
	return &""


static func _hit(ordinary: CombatOrdinaryAttackResult) -> bool:
	return ordinary != null and ordinary.has_base_result and ordinary.base_result.outcome == CombatAttackResult.Outcome.HIT


func _derive_result(bindings: Array[CombatSliceCharacterBinding]) -> void:
	var player_id: StringName = _session.player_runtime().character_id
	var player: CombatParticipant = _encounter.participant_for(player_id)
	if player == null:
		return
	var player_active: bool = false
	var any_hostile_active: bool = false
	var any_fight: bool = false
	var player_binding: CombatSliceCharacterBinding = null
	for binding: CombatSliceCharacterBinding in bindings:
		if binding.character_id == player_id:
			player_binding = binding
	var player_unconscious: bool = (
		player_binding != null and player_binding.exists_in_encounter
		and player_binding.combat_available
		and player_binding.life_status == CombatSliceLifeStatus.Value.UNCONSCIOUS
	)
	var player_being_finished: bool = false
	var winners: Array[StringName] = []
	var losers: Array[StringName] = []
	var subjects: Array[StringName] = []
	for binding: CombatSliceCharacterBinding in bindings:
		var active: bool = binding.exists_in_encounter and binding.life_status == CombatSliceLifeStatus.Value.ACTIVE and binding.combat_available
		if binding.character_id == player_id:
			player_active = active
		if not active:
			subjects.append(binding.character_id)
		var hostile_present: bool = active or (
			_encounter.mode == CombatEncounterMode.Value.LETHAL and binding.exists_in_encounter
			and binding.life_status == CombatSliceLifeStatus.Value.UNCONSCIOUS
			and _side_kills(bindings, player, binding.character_id)
		)
		if hostile_present and (_encounter.is_hostile(player_id, binding.character_id) or _encounter.is_hostile(binding.character_id, player_id)):
			any_hostile_active = true
		for other: CombatSliceCharacterBinding in bindings:
			any_fight = any_fight or binding.relationship.has_opponent(other.character_id)
		# feature/attack.c remove_enemy(): a killer keeps an unconscious victim as
		# its enemy and std/char.c kills it on the next wound. The fight goes on
		# only while the scheduler could actually give that killer the player.
		if (
			active
			and binding.character_id != player_id
			and _encounter.mode == CombatEncounterMode.Value.LETHAL
			and player_unconscious
			and binding.location_id == player_binding.location_id
			and _encounter.is_hostile(binding.character_id, player_id)
			and binding.relationship.has_lethal_target(player_id)
			and binding.relationship.has_opponent(player_id)
		):
			player_being_finished = true
	# 战斗拍数 D: a lesson ends once its rounds ran (the scheduler counts them), or once one side
	# stopped (the player fled or fell to something else, the guide walked out); no blow ends it.
	if _encounter.mode == CombatEncounterMode.Value.LESSON:
		var rounds_done: bool = _lesson_rounds > 0 and _lesson_rounds_completed.is_valid() and int(_lesson_rounds_completed.call()) >= _lesson_rounds
		rounds_done = rounds_done or (_lesson_over.is_valid() and bool(_lesson_over.call(bindings)))
		if not rounds_done and any_fight and player_active and any_hostile_active:
			return
		_result = CombatEncounterResult.new(_encounter.encounter_id, _encounter.mode, CombatEncounterResultKind.Value.LESSON_CONCLUDED, [], [], subjects)
		return
	if _encounter.mode == CombatEncounterMode.Value.SPAR:
		# combatd.c: positive friendly damage removes reciprocal enemies; no HP score.
		if any_fight and player_active and any_hostile_active:
			return
		_result = CombatEncounterResult.new(_encounter.encounter_id, _encounter.mode, CombatEncounterResultKind.Value.SPAR_CONCLUDED, [], [], subjects)
		if _spar_winner == player_id:
			var loser: NpcRuntimeState = _session.resident_npc(_spar_loser)
			var catalog: ContentCatalog = GameContent.catalog()
			if loser == null or not catalog.ladder.win(_session.player_runtime().state, loser.definition().definition_id, catalog):
				_session.progression_rewards().spar_won(loser)
			_mark_spar_won(loser)
		# 师娘彩蛋 A: a spar that a blow ended, won or lost, marks the player with the NPC's word for it.
		if not _spar_winner.is_empty() and not _spar_loser.is_empty():
			_mark_spar_over(_session.resident_npc(_spar_loser if _spar_winner == player_id else _spar_winner))
		return
	# One fallen waits on the player's 了结 / 放过: the fight goes on until they choose.
	if player_active and not _held.is_empty():
		return
	# Nobody standing still fights someone it can strike (roar.c's spar partner who
	# withstood it stops after the first blow, as any spar): the fight is over.
	if (player_active and any_hostile_active and _anyone_engaged(bindings)) or player_being_finished:
		return
	if player_unconscious and _ally_engaged(bindings, player):
		return
	for side: StringName in _encounter.side_ids():
		var side_active: bool = false
		var side_here: bool = false
		for binding: CombatSliceCharacterBinding in bindings:
			if _encounter.participant_for(binding.character_id).side_id == side:
				side_here = true
				side_active = side_active or (binding.exists_in_encounter and binding.life_status == CombatSliceLifeStatus.Value.ACTIVE and binding.combat_available)
		# A side whose every member walked out neither won nor lost.
		if not side_here:
			_ended_by_walking = true
			continue
		if side_active:
			winners.append(side)
		else:
			losers.append(side)
	_result = CombatEncounterResult.new(_encounter.encounter_id, _encounter.mode,
		CombatEncounterResultKind.Value.VICTORY if player_active else CombatEncounterResultKind.Value.DEFEAT,
		winners, losers, subjects)

## The player kills `victim_id`, or one standing on the player's side does (the soldier
## they called finishes an enemy that fell, as a killer does).
func _side_kills(bindings: Array[CombatSliceCharacterBinding], player: CombatParticipant, victim_id: StringName) -> bool:
	if player.binding.relationship.has_lethal_target(victim_id):
		return true
	for ally: CombatSliceCharacterBinding in bindings:
		var participant: CombatParticipant = _encounter.participant_for(ally.character_id)
		if (
			participant != null and participant.side_id == player.side_id and ally.character_id != player.participant_id
			and ally.exists_in_encounter and ally.combat_available and ally.life_status == CombatSliceLifeStatus.Value.ACTIVE
			and ally.relationship.has_lethal_target(victim_id)
		):
			return true
	return false


## One standing on the player's side (the soldier they called) still fights someone of
## the other side, or is fought by one standing: the fight goes on while the player lies
## there, as it does in ES2 around anyone who fell.
func _ally_engaged(bindings: Array[CombatSliceCharacterBinding], player: CombatParticipant) -> bool:
	for ally: CombatSliceCharacterBinding in bindings:
		var side: CombatParticipant = _encounter.participant_for(ally.character_id)
		if side == null or side.side_id != player.side_id or ally.character_id == player.participant_id or not _standing(ally):
			continue
		for other: CombatSliceCharacterBinding in bindings:
			var other_side: CombatParticipant = _encounter.participant_for(other.character_id)
			if other_side == null or other_side.side_id == player.side_id or not other.exists_in_encounter:
				continue
			var downed_victim: bool = other.life_status == CombatSliceLifeStatus.Value.UNCONSCIOUS and ally.relationship.has_lethal_target(other.character_id)
			if ally.relationship.has_opponent(other.character_id) and (_standing(other) or downed_victim):
				return true
			if _standing(other) and other.relationship.has_opponent(ally.character_id):
				return true
	return false


static func _standing(binding: CombatSliceCharacterBinding) -> bool:
	return binding.exists_in_encounter and binding.combat_available and binding.life_status == CombatSliceLifeStatus.Value.ACTIVE


## Someone standing fights someone the scheduler could give it: a standing one, or
## an unconscious one it kills.
static func _anyone_engaged(bindings: Array[CombatSliceCharacterBinding]) -> bool:
	for actor: CombatSliceCharacterBinding in bindings:
		if not actor.exists_in_encounter or actor.life_status != CombatSliceLifeStatus.Value.ACTIVE or not actor.combat_available:
			continue
		for other: CombatSliceCharacterBinding in bindings:
			if other == actor or not other.exists_in_encounter or not actor.relationship.has_opponent(other.character_id):
				continue
			if other.life_status == CombatSliceLifeStatus.Value.ACTIVE or (
				other.life_status == CombatSliceLifeStatus.Value.UNCONSCIOUS and actor.relationship.has_lethal_target(other.character_id)
			):
				return true
	return false


## Abort: every participant stops fighting and stops hunting every other
## participant (remove_killer + remove_enemy both ways), so nobody resumes it.
func disengage_all() -> void:
	for actor: CombatParticipant in _encounter.participants():
		for target: CombatParticipant in _encounter.participants():
			if actor.participant_id != target.participant_id:
				actor.binding.relationship.remove_lethal_relation(target.participant_id)
		actor.binding.relationship.set_guarding(false)


## Completion-only encounter relationship reconciliation, never Save-side cleanup.
func reconcile_relationships() -> void:
	for actor: CombatParticipant in _encounter.participants():
		for target: CombatParticipant in _encounter.participants():
			if actor.participant_id != target.participant_id:
				actor.binding.relationship.remove_lethal_relation(target.participant_id)
		if not actor.binding.relationship.is_fighting():
			actor.binding.relationship.set_guarding(false)
