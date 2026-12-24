class_name BattleProjectionBuilder
extends RefCounted

## Sole read adapter. UI descendants receive values, never Session/Core references.
## `strengths`: character id -> BattleStrength, the 战前预判 the panel read once for each
## enemy when the fight began (DECISIONS「战斗界面」); left out, no card shows one.
static func build(session: WorldSessionController, strengths: Dictionary[StringName, BattleStrength] = {}, flow: CombatBattleFlow = null) -> BattlePresentationProjection:
	if session == null or not session.is_initialized():
		return BattlePresentationProjection.new()
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	var encounter: CombatEncounter = coordinator.active_encounter()
	if not coordinator.has_active_encounter() or encounter.phase not in [
		CombatEncounterLifecycle.Value.ACTIVE, CombatEncounterLifecycle.Value.RESOLVING,
	]:
		return BattlePresentationProjection.new()
	var player_id: StringName = session.player_runtime().character_id
	var participants: Array[BattleParticipantProjection] = []
	# This runs every frame of a fight: the bindings and the player's moves are derived once
	# for everything below (CombatEncounterRead), the rules and the catalog fetched once.
	var read: CombatEncounterRead = coordinator.read()
	if flow != null:
		flow.update(coordinator, read)
	var bindings: Array[CombatSliceCharacterBinding] = read.bindings()
	var catalog: ContentCatalog = GameContent.catalog()
	var decisions: CombatDecisionRules = catalog.pacing().decision_rules()
	var player_state: CharacterState = session.player_runtime().state
	var running: bool = coordinator.round_running()
	var held: Array[StringName] = coordinator.held_victims()
	for participant: CombatParticipant in encounter.participants():
		# go.c: one who walked out of the fight is no longer in it.
		if coordinator.walked_out_of_active_fight(participant.participant_id):
			continue
		for binding: CombatSliceCharacterBinding in bindings:
			if binding.character_id != participant.participant_id:
				continue
			var state: CharacterState = binding.state
			var shown := BattleParticipantProjection.new(
				binding.character_id, session.encounter_display_name(binding.character_id),
				participant.side_id, encounter.is_hostile(player_id, binding.character_id),
				encounter.current_target_for(binding.character_id),
				_resource(state.vitality), _resource(state.essence), _resource(state.spirit),
				_internal(state.recovery.inner_force), _internal(state.recovery.mana),
				_internal(state.recovery.atman), binding.busy.busy_value, binding.life_status,
				state.life_threshold(), binding.exists_in_encounter and binding.combat_available,
				coordinator.player_can_target(binding.character_id, read),
				state.gender, state.skills.mapped_skill(&"dodge"), state.attributes.force_factor,
				_knockout(session, binding.character_id) if held.has(binding.character_id) else null,
			)
			if binding.character_id != player_id:
				var move: CombatActionDefinition = read.next_move(binding.character_id)
				shown.next_move_tag = &"" if move == null else move.tag
				shown.next_move_guard = coordinator.next_move_guards(binding.character_id)
				shown.next_move_known = MoveRecognition.recognised(player_state, move, decisions, catalog)
				shown.telegraph = coordinator.pending_special_label(binding.character_id)
				if shown.telegraph.is_empty():
					shown.telegraph = coordinator.planned_perform_label(binding.character_id)
				var plan: CombatNpcBeatPlan = coordinator.beat_plan(binding.character_id)
				if plan != null:
					shown.beat_plan_tags = plan.tags()
					shown.beat_plan_confirmed = plan.confirmed_count()
			# 战斗拍数 B: the beats as they stand now (the round to come between rounds).
			shown.beats = read.beats_now(binding.character_id)
			shown.round_running = running
			shown.close = coordinator.skeleton_close(binding.character_id)
			shown.weapon_skill = state.equipment.primary_weapon_skill_type()
			shown.school = state.skills.mapped_skill(shown.weapon_skill if not shown.weapon_skill.is_empty() else &"unarmed")
			if binding.character_id != player_id and shown.hostile_to_player:
				var skeleton: CombatSchoolSkeleton = read.skeleton(binding.character_id)
				var school: SkillDefinition = null if skeleton == null else catalog.skill(skeleton.skill_id)
				if school != null and MoveRecognition.style_known(player_state, school, decisions, catalog):
					shown.style_word = skeleton.style_word
			shown.conditions = state.conditions.sorted_condition_ids()
			shown.show_mana = catalog.stat_shown(&"mana", state)
			shown.show_atman = catalog.stat_shown(&"atman", state)
			shown.show_enforce = catalog.stat_shown(&"enforce", state)
			var strength: BattleStrength = strengths.get(binding.character_id)
			if strength != null and shown.hostile_to_player:
				shown.strength = strength.verdict
				shown.strength_line = strength.line
			participants.append(shown)
			break
	var scheduler: CombatEncounterScheduler = coordinator.active_scheduler()
	var tactical: CombatTacticalRuntime = null if scheduler == null else scheduler.player_tactics()
	var actions: Array[CombatTacticalActionInfo] = []
	if tactical != null:
		actions = coordinator.action_infos(read)
	# The 加力 row only while enforce.c can act: the player's own active fight, conscious.
	var enforce_limit: int = -1
	if session.martial_arts().in_own_fight() and not player_state.skills.mapped_skill(EnforceService.BASIC_FORCE).is_empty():
		enforce_limit = session.martial_arts().enforce_limit()
	# One held for 了结 / 放过 is nobody's target, whatever the fight last named.
	var current: StringName = encounter.current_target_for(player_id)
	if held.has(current):
		current = &""
	var projection := BattlePresentationProjection.new(
		encounter.encounter_id, encounter.mode, player_id, current,
		participants, actions,
		encounter.queued_player_action(),
		CombatQueuedAction.Status.EMPTY if tactical == null else tactical.queue_status(),
		-1 if coordinator.last_completion() == null else coordinator.last_completion().outcome,
		enforce_limit,
	)
	# 战斗决策层 1B: the player's turn, moves and stance (only in the player's own fight).
	if tactical != null:
		var rules: CombatDecisionRules = coordinator.decision_rules()
		projection.round_number = scheduler.rounds_completed() + 1
		projection.beat_order = scheduler.beat_order()
		projection.moves = read.player_moves()
		projection.chosen_action_id = coordinator.player_choice()
		projection.waiting = coordinator.waiting_for_player(read)
		projection.turns_offered = rules.player_turns
		projection.manual = coordinator.manual_turns()
		projection.stances_offered = rules.has_stances()
		projection.stance = coordinator.stance()
		projection.locked_moves = read.locked_moves()
		projection.beat_rules = coordinator.beat_rules()
		# 战斗拍数 B: the chips, the costs, the target's next move for the strip and the ring.
		projection.player_beats = read.beats_now(player_id)
		projection.last_round_beats = coordinator.round_beats_of(player_id)
		projection.round_running = running
		projection.unaffordable_moves = read.unaffordable_moves()
		for move: CombatActionDefinition in projection.moves:
			# The first move of an ID says its cost, as CombatEncounterCoordinator.move_cost().
			if not projection.move_costs.has(move.action_id):
				projection.move_costs[move.action_id] = read.move_cost(move)
		for info: CombatTacticalActionInfo in actions:
			projection.action_costs[info.action_id] = coordinator.action_cost(info)
			projection.action_beats[info.action_id] = coordinator.action_beats(info)
		var own: CombatSchoolSkeleton = read.skeleton(player_id)
		projection.player_earn = &"" if own == null else own.earn
		projection.player_chain_last = read.chain_last_move(player_id)
		projection.hold_offered = read.hold_offered()
		if projection.hold_offered:
			projection.hold_reason = read.hold_reason()
			projection.hold_cost = projection.beat_rules.cost_of_action(CombatBeatRules.COST_HOLD) if projection.beat_rules != null else 1
		if current.is_empty() and held.is_empty() and projection.queued_action() == null:
			var first: BattleParticipantProjection = projection.participant(scheduler.player_blow_target(bindings))
			if first != null and first.targetable:
				projection.opening_target_id = first.participant_id
		var target: BattleParticipantProjection = projection.participant(projection.focused_target_id)
		if target != null and target.next_move_known and not target.next_move_guard:
			projection.opponent_tag = target.next_move_tag
	return projection


## A finished encounter the panel never projected: who the player is, and the
## names and genders of everyone its retained events mention, for its log.
static func completed_cast(session: WorldSessionController, encounter_id: StringName) -> BattlePresentationProjection:
	var player_id: StringName = session.player_runtime().character_id
	var ids: Array[StringName] = [player_id]
	var feedback: CombatCompletedFeedback = session.combat_encounter_coordinator().completed_feedback()
	if feedback != null and feedback.encounter_id == encounter_id:
		for event: CombatSchedulerEvent in feedback.ordinary_after(0):
			ids.append_array([event.actor_id, event.target_id])
		for ordered: CombatOrderedTargetEvent in feedback.targets_after(0):
			ids.append_array([ordered.event.actor_id, ordered.event.current_target_id])
	return cast_of(session, ids, encounter_id)


## The names, genders and dodge skills the narrator needs for `ids` (the player
## first), with no fight behind them: a do_attack() outside one, as champion.c's test.
static func cast_of(session: WorldSessionController, ids: Array[StringName], encounter_id: StringName = &"") -> BattlePresentationProjection:
	var player_id: StringName = session.player_runtime().character_id
	var participants: Array[BattleParticipantProjection] = []
	var seen: Array[StringName] = []
	for id: StringName in [player_id] + ids:
		if id.is_empty() or id in seen:
			continue
		seen.append(id)
		var none := BattleResourceProjection.new(0, 0, 0)
		participants.append(BattleParticipantProjection.new(
			id, session.encounter_display_name(id), &"", id != player_id, &"",
			none, none, none, none, none, none, 0, 0, 0, false, false, session.encounter_gender(id),
			session.encounter_dodge_skill(id),
		))
	return BattlePresentationProjection.new(encounter_id, -1, player_id, &"", participants)


## One held for 了结 / 放过: when they come to, and what killing them would mean.
static func _knockout(session: WorldSessionController, character_id: StringName) -> BattleKnockoutProjection:
	var map: WorldMapController = session.active_map() as WorldMapController
	var npc: NpcRuntimeState = null if map == null else map.find_resident_npc(character_id)
	if npc == null:
		return BattleKnockoutProjection.new()
	var player: CharacterState = session.player_runtime().state
	var spared: NpcHooks = npc.spared_hooks()
	# The fight's clock in the real seconds the 战斗速度 makes of it; never 0 while it lies there.
	return BattleKnockoutProjection.new(
		maxi(1, ceili(BattlePace.real_seconds(npc.revive_in_ms / 1000.0))),
		PlayerKillerReward.is_quest_target(player, npc.definition()),
		PlayerKillerReward.is_own_master(player, npc.definition()),
		spared != null and spared.spared_leave,
	)


static func _resource(state: CharacterResourceState) -> BattleResourceProjection:
	return BattleResourceProjection.new(state.current, state.effective, state.maximum)


static func _internal(state: CharacterInternalResourceState) -> BattleResourceProjection:
	return BattleResourceProjection.new(state.current, state.maximum, state.maximum)
