extends RefCounted

## For the suites that ask whether a world can still be saved (DECISIONS「存档只为要紧的事拒收」):
## the world taken, written, read back and stood up again, and people killed without a fight.

const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")

const PROFILE: StringName = &"test"
const TAKEN_AT: String = "2026-12-23T00:00:00Z"


## A New Game in the public world, its clock in the suite's hands.
static func new_session(tree: SceneTree) -> WorldSessionController:
	var session: WorldSessionController = (load("res://scenes/world/oldpine/oldpine_world_session.tscn") as PackedScene).instantiate()
	session.configure_source_entry("凌雪", CharacterState.GENDER_FEMALE)
	session.deterministic_combat_seed = true
	session.deterministic_npc_seed = true
	session.deterministic_world_interaction_seed = true
	tree.root.add_child(session)
	for frame: int in 4:
		await tree.process_frame
	session.set_process(false)
	session.configure_npc_ambience_random_source(SouthRoad.Still.new()) # TEST-ONLY: nobody chats or wanders
	return session


## What refuses a save of the session's world now, "" for nothing: may it be saved, is it taken, is
## what was written read back as a whole save, with nothing even noted.
static func refusal(session: WorldSessionController) -> String:
	var asked: OldPineSaveEligibilityResult = OldPineSaveEligibility.inspect(session)
	if not asked.allowed():
		return "blocked: %s %s %s" % [OldPineSaveEligibilityResult.Outcome.find_key(asked.outcome), asked.subject_id, asked.detail]
	var taken: OldPineWorldCaptureResult = OldPineWorldSaveCapture.new().capture(session, PROFILE, TAKEN_AT)
	if not taken.succeeded():
		return "taken: %s %s %s" % [OldPineWorldCaptureResult.Outcome.find_key(taken.outcome), taken.path, taken.detail]
	var read: GameSaveResult = written_and_read(taken.snapshot)
	if not read.succeeded():
		return "written and read: %s %s %s" % [GameSaveResult.Outcome.find_key(read.outcome), read.path, read.detail]
	var checked: OldPineWorldRestoreResult = OldPineWorldRestoreComposition.prepare(read.snapshot)
	if checked.outcome != OldPineWorldRestoreResult.Outcome.SUCCESS:
		return "checked: %s %s %s" % [OldPineWorldRestoreResult.Outcome.find_key(checked.outcome), checked.path, checked.detail]
	return "" if checked.preparation.notes.is_empty() else "noted: %s" % [checked.preparation.notes]


static func written_and_read(snapshot: GameSaveSnapshot) -> GameSaveResult:
	var written: GameSaveResult = GameSaveJsonCodec.encode(snapshot)
	return written if not written.succeeded() else GameSaveJsonCodec.decode(written.text)


## Continue from a save of `session`'s world: the new session, or null when it does not stand
## (then `why`'s one entry says what refused it). `instead` of the old one, which is gone before the new
## one's first moment as in the game (OldPineSessionLoadCoordinator._swap_in()): side by side, the bodies
## of the two worlds push each other about.
static func come_back(tree: SceneTree, session: WorldSessionController, why: Array[String], instead: bool = false) -> WorldSessionController:
	var taken: OldPineWorldCaptureResult = OldPineWorldSaveCapture.new().capture(session, PROFILE, TAKEN_AT)
	if not taken.succeeded():
		why.append("taken: %s %s" % [taken.path, taken.detail])
		return null
	var read: GameSaveResult = written_and_read(taken.snapshot)
	if not read.succeeded():
		why.append("written and read: %s %s" % [read.path, read.detail])
		return null
	var built: OldPineWorldRestoreResult = OldPineWorldRestoreService.build_candidate(read.snapshot, tree.root)
	if instead and built.succeeded():
		session.free()
	if not built.succeeded() or not built.candidate.activate_restore_candidate():
		why.append("built: %s %s" % [built.path, built.detail])
		if built.candidate != null:
			built.candidate.free()
		return null
	built.candidate.set_process(false)
	await tree.process_frame
	return built.candidate


## TEST-ONLY: a mortal wound of the player's; the map's next beat (fall_below_zero()) lets them die.
## False for one who is not up and about here, or whom the story keeps from dying.
static func wound(session: WorldSessionController, npc: NpcRuntimeState) -> bool:
	if not npc.exists_in_map or npc.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE:
		return false
	for map: WorldMapController in session.world_maps():
		if map.npcs.find_resident_npc(npc.character_id) != null and map.story_keeps(npc.character_id):
			return false
	npc.relationship.set("_last_damage_from_id", session.player_runtime().character_id)
	npc.character_state.vitality.effective = -1
	npc.character_state.vitality.current = -1
	return true


static func corpse_of(session: WorldSessionController, victim_id: StringName) -> CorpseState:
	for map: WorldMapController in session.world_maps():
		for corpse: CorpseState in map.corpse_states():
			if corpse.victim_character_id == victim_id:
				return corpse
	return null


static func bodies(session: WorldSessionController) -> int:
	var found: int = 0
	for map: WorldMapController in session.world_maps():
		found += map.corpse_states().size()
	return found


static func last_lifecycle(map: WorldMapController) -> String:
	var results: Array[CombatSliceLifecycleResult] = map.combat_lifecycle.last_lifecycle_results()
	return "no result" if results.is_empty() else str(CombatSliceLifecycleResult.Outcome.find_key(results.back().outcome))
