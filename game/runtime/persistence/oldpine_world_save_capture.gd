class_name OldPineWorldSaveCapture
extends RefCounted

const Values := preload("res://core/persistence/game_save_value_types.gd")
const Result := preload(
	"res://runtime/persistence/oldpine_world_capture_result.gd"
)

var _failure_path: String = ""
var _failure_detail: String = ""


func capture(
	session: WorldSessionController,
	storage_profile: StringName,
	saved_at_utc: String,
	build_commit: Values.OptionalText = null,
	slot_id: StringName = GameSaveSnapshot.DEFAULT_SLOT_ID,
	checked: bool = true,
) -> OldPineWorldCaptureResult:
	_failure_path = ""
	_failure_detail = ""
	if (
		session == null
		or not session.is_inside_tree()
		or not session.is_initialized()
		or session.player_runtime() == null
		or session.world_maps().is_empty()
		or session.active_map() == null
		or session.item_id_allocator() == null
		or saved_at_utc.is_empty()
	):
		return Result.failure(Result.Outcome.INVALID_SESSION, "session")

	# 快结算: a save holds the world as it stands after the time already rested.
	session.settle_debts(true)
	var player: WorldPlayerRuntimeState = session.player_runtime()
	if player.body_facts == null:
		return Result.failure(
			Result.Outcome.UNREPRESENTED_CHARACTER_STATE,
			"player.body_facts", "missing body authority",
		)
	var player_character: Values.CharacterStateSnapshot = _character_snapshot(
		player.state,
		"player.character",
	)
	if player_character == null:
		return _character_failure()

	var equipment_sources: Array[NativeCharacterEquipmentSource] = [
		NativeCharacterEquipmentSource.new(
			player.character_id,
			player.state.equipment,
		),
	]
	var armor_sources: Array[NativeCharacterArmorSource] = [
		NativeCharacterArmorSource.new(player.character_id, player.armor),
	]
	var saved_people: Dictionary[StringName, bool] = {player.character_id: true}
	for npc: NpcRuntimeState in session.world_npcs():
		if OldPineSaveEligibility.left_out(npc):
			continue
		saved_people[npc.character_id] = true
		equipment_sources.append(
			NativeCharacterEquipmentSource.new(
				npc.character_id,
				npc.character_state.equipment,
			)
		)
		armor_sources.append(
			NativeCharacterArmorSource.new(npc.character_id, npc.armor)
		)
	var item_capture: NativeItemSnapshotCaptureResult = (
		NativeItemPersistenceComposition.capture(
			session.inventory_state(),
			session.stack_collection(),
			session.item_instance_index(),
			equipment_sources,
			armor_sources,
			GameContent.catalog().native_item_projections(),
			session.food_collection(),
			session.liquid_collection(),
		)
	)
	if not item_capture.succeeded:
		var validation: NativeItemStateValidationResult = (
			item_capture.validation_result
		)
		return Result.failure(
			Result.Outcome.ITEM_CAPTURE_FAILED,
			"items",
			"outcome=%d subject=%s related=%s" % [
				validation.outcome,
				String(validation.subject_id),
				String(validation.related_id),
			],
		)

	var player_body: WorldCharacterBody2D = (
		session.active_map().runtime_player_body()
	)
	if player_body == null or player_body.character_id != player.character_id:
		return Result.failure(
			Result.Outcome.BODY_BINDING_MISSING,
			"player.map_position",
		)
	if not MapPlacementValidator.is_valid_character_position(session.active_map(), player.world_location().zone_id, player_body.global_position):
		return Result.failure(Result.Outcome.INVALID_CAPTURED_SNAPSHOT, "player.map_position", "position outside saved zone or inside obstacle")
	var player_snapshot: Values.PlayerRuntimeSnapshot = (
		Values.PlayerRuntimeSnapshot.new(
			player.character_id,
			player_character,
			_life_text(player.life_status),
			player.exists_in_world,
			player.combat_available,
			_location_snapshot(player.world_location()),
			_position_snapshot(player_body.global_position),
			Values.PlayerIdentitySnapshot.new(player.facts.display_name, player.facts.title, player.facts.age, player.facts.race_id),
			Values.PlayerBodySnapshot.new(player.body_facts.body_weight, player.maximum_encumbrance),
			true,
		)
	)
	# The player's set_temp() flags (owner): a quest chain's steps survive Continue.
	player_snapshot.temps = player.saved_temps()
	# A busy that stands is saved as it is (owner, 2026-10-17): Save never waits on it.
	player_snapshot.busy_value = player.busy.busy_value
	player_snapshot.busy_interrupt = player.busy.interrupt_threshold

	var npc_snapshots: Array[Values.NpcSpawnStateSnapshot] = []
	for npc: NpcRuntimeState in session.world_npcs():
		if OldPineSaveEligibility.left_out(npc):
			continue
		var character: Values.CharacterStateSnapshot = _character_snapshot(
			npc.character_state,
			"npc_spawn_states[%s].character" % String(npc.character_id),
		)
		if character == null:
			return _character_failure()
		var npc_map: WorldMapController = session.world_map_of(npc.world_location().map_id)
		var body: WorldCharacterBody2D = null if npc_map == null else npc_map.runtime_body_for_character(
			npc.character_id
		)
		if body == null or body.character_id != npc.character_id:
			return Result.failure(
				Result.Outcome.BODY_BINDING_MISSING,
				"npc_spawn_states[%s].map_position" % String(npc.character_id),
			)
		# One on its way out by a door is saved through it (WorldSessionController.departure_projection()).
		var saved_location: WorldLocationState = npc.world_location()
		var saved_position: Vector2 = npc_map.npc_rest_position(npc.character_id)
		var projected: Array = session.departure_projection(npc, npc_map)
		if not projected.is_empty():
			saved_location = projected[0]
			saved_position = projected[1]
		# Saved only where Continue lets it stand (one gone in by a door at night stands in its
		# footprint): the nearest such spot (MapPlacementValidator, the one check both ends use).
		saved_position = _placed(
			session.world_map_of(saved_location.map_id), saved_location.zone_id, saved_position,
			MapPlacementValidator.is_valid_character_position, MapPlacementValidator.nearest_character_position,
			"npc %s" % String(npc.character_id),
		)
		var live_loadout_ids: Array[StringName] = []
		for item: ItemInstance in npc.loadout_items():
			if session.inventory_state().is_registered(item.item_instance_id):
				live_loadout_ids.append(item.item_instance_id)
		var npc_snapshot := Values.NpcSpawnStateSnapshot.new(
			npc.spawn_id,
			npc.spawn_point_id,
			npc.definition_id,
			npc.character_id,
			npc.exists_in_map,
			_life_text(npc.life_status),
			npc.combat_available,
			character,
			npc.age,
			npc.body_weight,
			npc.maximum_encumbrance,
			_location_snapshot(saved_location),
			_position_snapshot(saved_position),
			live_loadout_ids,
			npc.revive_in_ms,
			true,
		)
		# Its memory (owner, 乔阴 B): the flags as they stand, a changed chat chance, its pills,
		# how often a thief was caught.
		npc_snapshot.flags = npc.memory_flags()
		npc_snapshot.combat_chat_chance = npc.combat_chat_chance
		npc_snapshot.chat_chance = npc.chat_chance
		npc_snapshot.pills_left = npc.pills_left
		npc_snapshot.times_caught = npc.times_caught
		npc_snapshot.busy_value = npc.busy.busy_value
		npc_snapshot.busy_interrupt = npc.busy.interrupt_threshold
		# Its chant under way (owner, 乔阴 C): the next stage and the time till it.
		var chanting: bool = npc.chant_stage >= 0 and npc.exists_in_map and npc.life_status != CharacterRuntimeLifeStatus.Value.DEAD
		npc_snapshot.chant_stage = npc.chant_stage if chanting else -1
		npc_snapshot.chant_left_ms = maxi(0, roundi(npc.chant_left * 1000.0)) if chanting else 0
		npc_snapshots.append(npc_snapshot)

	var corpse_snapshots: Array[Values.CorpseSnapshot] = []
	var corpse_maps: Array[WorldMapController] = []
	var corpses: Array[CorpseState] = []
	for map: WorldMapController in session.world_maps():
		for corpse: CorpseState in map.corpse_states():
			corpse_maps.append(map)
			corpses.append(corpse)
	for index: int in corpses.size():
		var corpse: CorpseState = corpses[index]
		var view: CombatSliceCorpseView = corpse_maps[index].corpse_view_for(
			corpse.corpse_item_instance_id
		)
		var location: WorldLocationState = corpse_maps[index].corpse_world_location(
			corpse.corpse_item_instance_id
		)
		if view == null or location == null:
			return Result.failure(
				Result.Outcome.CORPSE_BINDING_MISSING,
				"corpses[%s]" % String(corpse.corpse_item_instance_id),
			)
		var worn: Array[Values.CorpseWornItemSnapshot] = []
		for armor_type: StringName in corpse.occupied_worn_slots():
			worn.append(
				Values.CorpseWornItemSnapshot.new(
					armor_type,
					corpse.worn_item_in_slot(armor_type),
				)
			)
		var corpse_map: WorldMapController = corpse_maps[index]
		corpse_snapshots.append(
			Values.CorpseSnapshot.new(
				corpse.corpse_item_instance_id,
				corpse.victim_character_id,
				corpse.victim_display_name,
				corpse.victim_gender,
				corpse.victim_age,
				corpse.decay_stage,
				corpse.maximum_contents_encumbrance,
				worn,
				_location_snapshot(location),
				_position_snapshot(_placed(
					corpse_maps[index], location.zone_id, view.global_position,
					MapPlacementValidator.is_valid_corpse_position, MapPlacementValidator.nearest_corpse_position,
					"corpse %s" % String(corpse.corpse_item_instance_id),
				)),
			)
		)
		# Its age, while corpses decay (with corpse_rot_seconds 0 it would change nothing).
		if corpse_map != null and GameContent.catalog().pacing().corpse_rot_seconds > 0:
			corpse_snapshots[-1].age_ms = corpse_map.corpses.age_ms(corpse)

	# The note each note maze shows (默认, 乔阴 C: the 字条 the player read).
	var maze_notes: Dictionary[StringName, int] = {}
	for map: WorldMapController in session.world_maps():
		maze_notes.merge(map.mazes.shown())
	var floor_snapshots: Array[Values.FloorItemSnapshot] = []
	for map: WorldMapController in session.world_maps():
		for item_id: StringName in map.dropped_item_ids():
			var view: WorldFloorItemView = map.floor_item_view(item_id)
			var location: WorldLocationState = map.dropped_item_location(item_id)
			if view == null or location == null:
				return Result.failure(Result.Outcome.INVALID_CAPTURED_SNAPSHOT, "floor_items.%s" % String(item_id), "dropped item without a view")
			var lies: Vector2 = _placed(
				map, location.zone_id, view.global_position,
				MapPlacementValidator.is_valid_character_position, MapPlacementValidator.nearest_character_position,
				"floor item %s" % String(item_id),
			)
			floor_snapshots.append(Values.FloorItemSnapshot.new(item_id, _location_snapshot(location), _position_snapshot(lies)))

	# Whom the save leaves out takes along what they carry.
	var items: NativeItemStateSnapshot = item_capture.take_snapshot()
	var gone: Dictionary[StringName, bool] = items.held_by_nobody(saved_people)
	if not gone.is_empty():
		items = items.without(gone)

	var snapshot: GameSaveSnapshot = GameSaveSnapshot.new(
		Values.GameSaveMetadata.new(
			GameSaveSnapshot.FORMAT_ID,
			GameSaveSnapshot.CURRENT_SCHEMA_VERSION,
			saved_at_utc,
			Values.OptionalText.none() if build_commit == null else build_commit,
			storage_profile,
			slot_id,
		),
		GameSaveSnapshot.SESSION_KIND_OLDPINE,
		session.item_id_allocator().snapshot(),
		player_snapshot,
		npc_snapshots,
		corpse_snapshots,
		items,
		session.combat_random_source().capture_random_state(),
		session.npc_random_source().capture_random_state(),
		session.world_interaction_random_source().capture_random_state(),
		session.world_content_revision(),
		true,
	).with_floor_items(floor_snapshots).with_maze_notes(maze_notes).with_away_ms(session.away_owed_by_map()).with_day_seconds(session.day_clock().day_seconds()).with_sky(session.sky_state().level(), session.sky_state().minutes_left()).with_summary(session.played_seconds(), objective_of(session.player_runtime().state))
	# The autosave checks on its own thread (GameAutosave); the world goes on meanwhile. So
	# does a Save in play (OldPineSessionLoadCoordinator.save_current_aside()).
	if not checked:
		return Result.success(snapshot, true)
	return check(snapshot)


## Where a thing other than the player is saved: where it is when `valid` (a MapPlacementValidator
## check) holds there, else the nearest spot `nearest` finds, else where it is (Continue moves it
## too, or leaves it; it never refuses the save for it). A shift is logged; the world is not touched.
static func _placed(map: WorldMapController, zone_id: StringName, position: Vector2, valid: Callable, nearest: Callable, what: String) -> Vector2:
	if map == null or bool(valid.call(map, zone_id, position)):
		return position
	var spot: Vector2 = nearest.call(map, zone_id, position)
	if not spot.is_finite():
		push_warning("save: %s at %s in %s has no spot Continue accepts near it; saved where it is" % [what, position, zone_id])
		return position
	push_warning("save: %s at %s in %s saved at %s, the nearest spot Continue accepts" % [what, position, zone_id, spot])
	return spot


## The checks a captured `snapshot` passes before it is written: the save's own rules and a
## restore's. Touches no node, so it may run on a worker thread.
static func check(snapshot: GameSaveSnapshot) -> OldPineWorldCaptureResult:
	var root_validation: GameSaveResult = GameSaveSnapshotValidator.validate(snapshot)
	if not root_validation.succeeded():
		return Result.failure(
			Result.Outcome.INVALID_CAPTURED_SNAPSHOT,
			root_validation.path,
			root_validation.detail,
		)
	var complete_validation: OldPineWorldRestoreResult = (
		OldPineWorldRestoreComposition.validate(snapshot)
	)
	if complete_validation.outcome != OldPineWorldRestoreResult.Outcome.SUCCESS:
		return Result.failure(
			Result.Outcome.INVALID_CAPTURED_SNAPSHOT,
			complete_validation.path,
			complete_validation.detail,
		)
	return Result.success(snapshot)


## The objective the slot list shows: the status card's 目标, whether its row is on or not.
static func objective_of(state: CharacterState) -> String:
	var catalog: ContentCatalog = GameContent.catalog()
	var quest: String = StoryQuestLog.objective(state, catalog.story_quests())
	return quest if not quest.is_empty() else JournalLog.objective(state, catalog.journal_chains())


func _character_snapshot(
	state: CharacterState,
	path: String,
) -> Values.CharacterStateSnapshot:
	if state == null or _has_unrepresented_modifiers(state.attributes):
		_failure_path = path + ".attributes"
		_failure_detail = "unrepresented temporary attribute modifier"
		return null
	var raw_levels: Array[Values.SkillValueSnapshot] = []
	for skill_id: StringName in state.skills.raw_skill_ids():
		raw_levels.append(
			Values.SkillValueSnapshot.new(skill_id, state.skills.raw_level(skill_id))
		)
	var learned: Array[Values.SkillValueSnapshot] = []
	for skill_id: StringName in state.skills.learned_skill_ids():
		learned.append(
			Values.SkillValueSnapshot.new(
				skill_id,
				state.skills.learned_progress(skill_id),
			)
		)
	var mappings: Array[Values.SkillMappingSnapshot] = []
	for use_id: StringName in state.skills.enabled_use_ids():
		mappings.append(
			Values.SkillMappingSnapshot.new(
				use_id,
				state.skills.mapped_skill(use_id),
			)
		)
	var conditions: Array[Values.ConditionSnapshot] = []
	for condition_id: StringName in state.conditions.sorted_condition_ids():
		var payload: ConditionPayload = state.conditions.get_condition(condition_id)
		if payload is DurationConditionPayload:
			var duration: DurationConditionPayload = payload as DurationConditionPayload
			conditions.append(
				Values.ConditionSnapshot.duration(condition_id, duration.remaining)
			)
		elif payload is PoisonConditionPayload:
			var poison: PoisonConditionPayload = payload as PoisonConditionPayload
			conditions.append(
				Values.ConditionSnapshot.poison(
					condition_id,
					poison.damage,
					poison.remaining,
					poison.legacy_message,
				)
			)
		else:
			_failure_path = path + ".conditions[%s]" % String(condition_id)
			_failure_detail = "unsupported typed condition payload"
			return null
	return Values.CharacterStateSnapshot.new(
		state.gender,
		Values.BaseAttributesSnapshot.new(
			state.attributes.strength,
			state.attributes.courage,
			state.attributes.intelligence,
			state.attributes.spirituality,
			state.attributes.composure,
			state.attributes.personality,
			state.attributes.constitution,
			state.attributes.karma,
			state.attributes.force_factor,
			state.attributes.bellicosity,
		),
		_track(state.essence),
		_track(state.vitality),
		_track(state.spirit),
		Values.InternalResourcesSnapshot.new(
			state.recovery.inner_force.current,
			state.recovery.inner_force.maximum,
			state.recovery.mana.current,
			state.recovery.mana.maximum,
			state.recovery.atman.current,
			state.recovery.atman.maximum,
			state.recovery.food,
			state.recovery.water,
		),
		Values.ProgressionSnapshot.new(
			state.progression.combat_experience,
			state.progression.potential,
			state.progression.potential_spent,
			state.progression.score,
			state.progression.kills,
			state.progression.berserk_warned,
			state.progression.gain_carry,
		),
		Values.SkillStateSnapshot.new(
			state.skills.has_skills_mapping(),
			state.skills.has_learned_mapping(),
			raw_levels,
			learned,
			mappings,
			true,
		),
		conditions,
		Values.FamilySnapshot.new(
			state.family.family_id,
			state.family.generation,
		),
		Values.ApprenticeshipSnapshot.new(
			state.apprenticeship.master_teacher_id,
			state.apprenticeship.legacy_master_name,
			state.apprenticeship.betrayer_count,
		),
		state.affiliation,
		true,
	).with_marks(state.marks).with_timed_applies(state.timed_applies.entries()).with_quest(state.quest).with_vendetta(state.vendetta).with_applies(state.applies).with_seen_npcs(state.seen_npcs).with_journal(state.journal, state.known_items).with_known_moves(state.known_moves, state.insights).with_atlas(state.visited_maps, state.waypoint_map, state.waypoint_zone).with_counters(state.counters).with_ghost(state.ghost).with_milestones(state.milestones).with_bounty(state.bounty).with_quests(state.quests).with_deeds(state.deeds).with_asked(state.asked_topics).with_roads(state.roads)


func _character_failure() -> OldPineWorldCaptureResult:
	return Result.failure(
		Result.Outcome.UNREPRESENTED_CHARACTER_STATE,
		_failure_path,
		_failure_detail,
	)


static func _track(value: CharacterResourceState) -> Values.ResourceTrackSnapshot:
	return Values.ResourceTrackSnapshot.new(
		value.current,
		value.effective,
		value.maximum,
	)


static func _location_snapshot(
	value: WorldLocationState,
) -> Values.WorldLocationSnapshot:
	return Values.WorldLocationSnapshot.new(
		value.region_id,
		value.map_id,
		value.zone_id,
		value.combat_location_id,
	)


static func _position_snapshot(value: Vector2) -> Values.MapPositionSnapshot:
	return Values.MapPositionSnapshot.new(value.x, value.y)


static func _life_text(value: int) -> StringName:
	match value:
		CharacterRuntimeLifeStatus.Value.UNCONSCIOUS:
			return &"unconscious"
		CharacterRuntimeLifeStatus.Value.DEAD:
			return &"dead"
	return &"active"


static func _has_unrepresented_modifiers(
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
