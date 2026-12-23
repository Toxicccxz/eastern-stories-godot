class_name OldPineSaveEligibility
extends RefCounted

const Result := preload(
	"res://runtime/persistence/oldpine_save_eligibility_result.gd"
)


## `npc_work_done`: the check as it will stand once the NPCs' work is finished (a Save the
## player asks for finishes it first, WorldSessionController.finish_npc_work()).
static func inspect(
	session: WorldSessionController,
	npc_work_done: bool = false,
) -> OldPineSaveEligibilityResult:
	if (
		session == null
		or not session.is_inside_tree()
		or not session.is_initialized()
		or session.process_mode == Node.PROCESS_MODE_DISABLED
		or session.active_map() == null
		or session.active_map().process_mode == Node.PROCESS_MODE_DISABLED
		or session.active_map_child_count() != 1
	):
		return Result.block(Result.Outcome.SESSION_NOT_READY)
	if session.is_restore_candidate_staged():
		return Result.block(Result.Outcome.RESTORE_STAGED)
	if session.combat_encounter_coordinator().has_active_encounter() or not session.world_simulation_gate().is_open():
		return Result.block(Result.Outcome.ACTIVE_COMBAT_ENCOUNTER)
	if session.scene_held() or session.reading_act():
		return Result.block(Result.Outcome.SCENE_RUNNING)
	# 终章 C (DECISIONS「结局讲述」): an ending waiting or being told is not saved halfway: its marks are
	# written, and a save taken now would never tell it.
	if session.epilogue_running():
		return Result.block(Result.Outcome.SCENE_RUNNING)
	if session.is_session_swap_suspended():
		return Result.block(Result.Outcome.SESSION_SWAP_ACTIVE)
	# dun.c took the player away; the move to its room comes a frame after the fight.
	if session.is_transitioning() or not session.combat_encounter_coordinator().pending_departure().is_empty() or session.reincarnation_pending():
		return Result.block(Result.Outcome.MAP_HANDOFF_ACTIVE)
	var handoff: OldPineMapHandoffResult = session.last_map_handoff_result()
	if handoff != null and handoff.has_committed_partial_transition():
		return Result.block(Result.Outcome.MAP_HANDOFF_PARTIAL)
	if session.passage_request_pending():
		return Result.block(Result.Outcome.PASSAGE_PENDING)
	# The player cannot act while unconscious or dead (disable_player/ghost);
	# waking up and the way back from death are short and are not saved.
	if session.player_life_flow().is_active():
		return Result.block(
			Result.Outcome.INCOMPLETE_LIFECYCLE,
			session.player_runtime().character_id,
			"player is unconscious or dead",
		)
	# A constable leads the player to the court, or the magistrate is about to sentence them
	# (WorldMapPatrols): short, and not saved.
	if session.player_runtime() != null and session.player_runtime().in_custody():
		return Result.block(Result.Outcome.BUSY, session.player_runtime().character_id, "player is in custody")
	var maps: Array[WorldMapController] = session.world_maps()
	if maps.is_empty():
		return Result.block(Result.Outcome.SESSION_NOT_READY)
	for map: WorldMapController in maps:
		if map.lifecycle_is_pending():
			return Result.block(Result.Outcome.INCOMPLETE_LIFECYCLE, map.map_id(), "a fall or a death here could not be completed")
		if map.aggression_adapter().pending_count() != 0:
			return Result.block(Result.Outcome.PENDING_AGGRESSION)
		for corpse: CorpseState in map.corpse_states():
			if corpse.decay_stage == CorpseState.Stage.FINAL:
				return Result.block(
					Result.Outcome.INCOMPLETE_LIFECYCLE,
					corpse.corpse_item_instance_id,
					"live corpse has reached FINAL without completed destruction",
				)
		# A making or a told test is a call_out, not saved: the thing or the deed would be lost
		# while its temp mark stays (筱薇 takes no second 竹子). A telling that gives nothing
		# (黄石隘口's story) loses only its last lines and blocks nothing.
		if map.npc_life.holds_work() and not npc_work_done:
			return Result.block(Result.Outcome.NPC_WORKING, map.map_id(), "an NPC is making something or telling a test")

	var player: WorldPlayerRuntimeState = session.player_runtime()
	var player_result: OldPineSaveEligibilityResult = _inspect_character(
		player.character_id if player != null else &"",
		player.state if player != null else null,
		player.relationship if player != null else null,
		player.life_status if player != null else -1,
		player.exists_in_world if player != null else false,
	)
	if not player_result.allowed():
		return player_result
	for npc: NpcRuntimeState in session.world_npcs():
		if left_out(npc):
			continue
		# A summoned NPC lives only as long as the fight it came into (SummonedNpc): a save
		# holds none.
		if SummonedNpc.is_summoned(npc.character_id):
			return Result.block(Result.Outcome.ACTIVE_COMBAT_ENCOUNTER, npc.character_id)
		var npc_result: OldPineSaveEligibilityResult = _inspect_character(
			npc.character_id,
			npc.character_state,
			npc.relationship,
			npc.life_status,
			npc.exists_in_map,
			_summoned(npc),
		)
		if not npc_result.allowed():
			return npc_result
	# The capture's own check of where the player stands (OldPineWorldSaveCapture), asked first so
	# that a refusal for it says so and the autosave waits for the player to step on.
	var body: WorldCharacterBody2D = session.active_map().runtime_player_body()
	if body != null and player != null and player.world_location() != null and body.character_id == player.character_id and not MapPlacementValidator.is_valid_character_position(session.active_map(), player.world_location().zone_id, body.global_position):
		return Result.block(Result.Outcome.PLAYER_POSITION, player.character_id, "position outside saved zone or inside obstacle")
	return Result.allow()


## A conjured NPC still standing (the 观想虫 of a practice: NpcConjuring) does not stop
## a save; the save leaves it out, and Continue starts without it and without the
## player's set_temp("mind_bug"), as ES2's relogin (DECISIONS 茅山 C). It carries nothing.
## Nor does a raised one (the zombie of 驱尸: NpcRaising), whose master is gone after a
## relogin, so it would dispell (DECISIONS 茅山 A).
## Nor anyone no room placed who is dead: they are forgotten, their corpse is kept. The fight they came
## into forgets them as it ends (WorldMapNpcs.dismiss_summoned()); one a wound or a poison killed with no
## fight on would else stand in the way of every save from then on.
static func left_out(npc: NpcRuntimeState) -> bool:
	if not SummonedNpc.is_summoned(npc.character_id):
		return false
	if npc.life_status == CharacterRuntimeLifeStatus.Value.DEAD:
		return true
	# A2: a bounty's outlaw comes out again when the player walks back in.
	return npc.definition().native_role() == NpcDefinition.ROLE_BOUNTY_TARGET or npc.definition().raising() != null or npc.definition().conjuring() != null


## Alive and off the map is a state its spawn allows: a summoned, drawn or staged one waiting
## for its room or the story, or one of an ordinary spawn indoors for the night on its own map
## (WorldMapNpcIdle.may_be_indoors(): the rule Continue reads too).
static func _summoned(npc: NpcRuntimeState) -> bool:
	var spawn: NpcSpawnDefinition = GameContent.catalog().spawn(npc.spawn_id)
	var location: WorldLocationState = npc.world_location()
	return spawn != null and (spawn.starts_absent or (location != null and WorldMapNpcIdle.may_be_indoors(spawn, location.map_id)))


static func _inspect_character(
	character_id: StringName,
	state: CharacterState,
	relationship: CombatRelationshipState,
	life_status: int,
	exists_in_world: bool,
	may_be_absent: bool = false,
) -> OldPineSaveEligibilityResult:
	if (
		character_id.is_empty()
		or state == null
		or relationship == null
		or not CharacterRuntimeLifeStatus.is_valid(life_status)
	):
		return Result.block(Result.Outcome.SESSION_NOT_READY, character_id)
	if not relationship.opponent_ids().is_empty():
		return Result.block(Result.Outcome.OPPONENT_RELATIONSHIP, character_id)
	if not relationship.lethal_target_ids().is_empty():
		return Result.block(Result.Outcome.LETHAL_MARKER, character_id)
	# A busy that stands does not stop a save: it is saved with the character (owner,
	# 2026-10-17), on any map, the ones left frozen behind included.
	if relationship.guarding:
		return Result.block(Result.Outcome.GUARDING, character_id)
	# A summoned NPC is alive and not in the world until its room calls it in (a drawn
	# one until its room's reset draws it); one of the street's idle folk is indoors by night.
	if (life_status == CharacterRuntimeLifeStatus.Value.DEAD and exists_in_world) or (life_status != CharacterRuntimeLifeStatus.Value.DEAD and not exists_in_world and not may_be_absent):
		return Result.block(
			Result.Outcome.LIFE_EXISTENCE_CONTRADICTION,
			character_id,
		)
	if _has_unrepresented_attribute_modifier(state.attributes):
		return Result.block(
			Result.Outcome.UNREPRESENTED_ATTRIBUTE_MODIFIER,
			character_id,
		)
	return Result.allow()


static func _has_unrepresented_attribute_modifier(
	attributes: CharacterBaseAttributes,
) -> bool:
	return (
		attributes == null
		or attributes.strength_modifier != 0
		or attributes.courage_modifier != 0
		or attributes.intelligence_modifier != 0
		or attributes.spirituality_modifier != 0
		or attributes.composure_modifier != 0
		or attributes.personality_modifier != 0
		or attributes.constitution_modifier != 0
		or attributes.karma_modifier != 0
	)
