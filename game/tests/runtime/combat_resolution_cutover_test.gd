extends "res://tests/runtime/battle_presentation_test.gd"

const Multi := preload("res://tests/support/cxr7_session_fixture.gd")
## The failed lifecycle it provokes: the fight aborts once and says why.
const EXPECTED_ERRORS: Dictionary = {"aborted: failure=LIFECYCLE_FAILED": 1}

class MaximumRandom extends CombatRandomSource:
	var calls: int = 0
	func next_below(bound: int) -> int:
		calls += 1
		return bound - 1 if bound > 0 else -1

## Test-only failures at the existing typed world-return boundaries. No runtime
## fault flags, replacement gate owner, or fake terminal result in production.
class CompletionSession extends WorldSessionController:
	var reject_thaw: bool = false
	var thaw_calls: int = 0
	var resolving_at_thaw: bool = false
	func thaw_world_after_encounter(id: StringName) -> bool:
		thaw_calls += 1
		var encounter: CombatEncounter = combat_encounter_coordinator().active_encounter()
		resolving_at_thaw = encounter.phase == CombatEncounterLifecycle.Value.RESOLVING and encounter.terminal_result == null
		return false if reject_thaw else super.thaw_world_after_encounter(id)

class CompletionGate extends WorldSimulationGate:
	var reject_release: bool = false
	var release_calls: int = 0
	func release(id: StringName) -> bool:
		release_calls += 1
		return false if reject_release else super.release(id)

class ReverseBoundary extends CombatOpportunityBoundary:
	var observed: CombatSchedulerEvent
	var required: CombatSliceOpportunityResult
	func inspect(bindings: Array[CombatSliceCharacterBinding], event: CombatSchedulerEvent = null, _tactical: CombatTacticalExecutionResult = null) -> bool:
		if event == null:
			return true
		observed = event
		required = CombatSliceOpportunityExecutor.inspect_lifecycle(bindings[0])
		return false

func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	# combatd.c's own numbers, draw for draw (DECISIONS「战斗数值」: the modern knobs are
	# pinned by combat_power_rules_test; this suite is the ES2 ruler).
	var pacing: PacingDefinition = Es2Pacing.use()
	await _entry(tree)
	await _multi_death(tree)
	await _failure(tree)
	await _spar(tree)
	await _player_terminal(tree)
	_reverse_chain_boundary()
	await _spar_mortal_wound(tree)
	await _completion_return(tree)
	Es2Pacing.restore(pacing)
	return {"assertions": _assertions, "failures": _failures.duplicate()}

func _completion_return(tree: SceneTree) -> void:
	# Same actual LETHAL ordinary-attack -> death/corpse -> completion route for
	# thaw failure, release failure and success. Only failure boundaries differ.
	for fault: int in 3:
		var session: WorldSessionController = SessionScene.instantiate()
		session.set_script(CompletionSession)
		tree.root.add_child(session)
		session.set_process(false)
		var map: WorldMapController = session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID)
		map.set_process(false)
		var gate: WorldSimulationGate = session.world_simulation_gate()
		# Change implementation before acquiring; preserve the EXACT bound object.
		gate.set_script(CompletionGate)
		(session as CompletionSession).reject_thaw = fault == 0
		(gate as CompletionGate).reject_release = fault == 1
		Multi.register_probes(session)
		var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
		var player: WorldPlayerRuntimeState = session.player_runtime()
		var npc: NpcRuntimeState = map.npc_runtimes()[0]
		npc.set_world_location(player.world_location())
		OldPineTestMap.body(map, "Bandit01").global_position = map.player_body.global_position
		player.state.attributes.courage = 100000
		player.state.skills.set_raw_level(&"sword", 1000)
		player.state.progression.combat_experience = 1000000
		player.state.vitality = CharacterResourceState.new(100000, 100000, 100000)
		npc.character_state.vitality = CharacterResourceState.new(1, 1, 220)
		var random := MaximumRandom.new()
		session.configure_combat_random_source(random)
		map.select_npc(npc.character_id)
		_check(map.attack_selected().outcome == CombatSliceInitiationResult.Outcome.COMPLETED, "return fixture actual production LETHAL entry")
		var encounter: CombatEncounter = coordinator.active_encounter()
		var scheduler: CombatEncounterScheduler = coordinator.active_scheduler()
		var tactics: CombatTacticalRuntime = scheduler.player_tactics()
		var request := CombatTacticalRequest.new(&"pending-return", encounter.encounter_id, player.character_id, &"qa.probe", CombatTacticalRequest.Category.MARTIAL_SPECIAL, npc.character_id)
		player.busy.start_busy(1) # Queue waits; next ordinary cycle may kill, no tactical retry.
		_check(coordinator.submit_player_action(request).accepted(), "pending completion queue accepted")
		var ui: BattlePresentationController = session.get_node("BattlePresentationLayer/BattleSurface")
		ui.refresh_projection()
		_check(ui.visible, "Battle visible before completion")
		var advanced: CombatSchedulerAdvanceResult = coordinator.advance_scheduler(1000)
		_check(not advanced.events().is_empty() and random.calls > 0, "real ordinary chain consumes RNG before terminal")
		_check(npc.life_status == CharacterRuntimeLifeStatus.Value.DEAD and map.corpse_states().size() == 1, "real lifecycle and corpse committed exactly once")
		_check(coordinator.resolution().result != null and coordinator.resolution().result.kind == CombatEncounterResultKind.Value.VICTORY, "authoritative valid terminal result derived")
		_check(coordinator.resolution().failure == CombatEncounterResolution.Failure.NONE, "world-return failure is not a second lifecycle failure")
		_check((session as CompletionSession).resolving_at_thaw, "terminal not published before thaw")
		_check((session as CompletionSession).thaw_calls == 1 and (gate as CompletionGate).release_calls == (0 if fault == 0 else 1), "exact ordered thaw/release attempts")
		var receipt: CombatEncounterCompletionResult = coordinator.last_completion()
		var expected: int = [CombatEncounterCompletionResult.Outcome.WORLD_THAW_FAILED, CombatEncounterCompletionResult.Outcome.WORLD_GATE_RELEASE_FAILED, CombatEncounterCompletionResult.Outcome.COMPLETED][fault]
		_check(receipt != null and receipt.outcome == expected, "distinct typed world-return result")
		_check(encounter.queued_player_action() == null and tactics.events()[-1].kind == CombatTacticalEvent.Kind.CANCELLED, "completion cancels queue once without executing it")
		_check(tactics.events().size() == 4, "requested + accepted + queued + one cancellation only")
		var corpse: CorpseState = map.corpse_states()[0]
		var sword: StringName = npc.loadout_items()[0].item_instance_id
		var parent: ContainmentEndpoint = session.inventory_state().direct_parent(sword)
		_check(parent.same_identity(ContainmentEndpoint.new(ContainmentEndpoint.Kind.ITEM, corpse.corpse_item_instance_id)), "exact item transferred into actual corpse before return")
		var calls: int = random.calls
		var events: int = scheduler.events().size()
		var core_events: int = encounter.events().size()
		var lifecycle_count: int = coordinator.resolution().lifecycles().size()
		var vitality: int = player.state.vitality.current
		var force: int = player.state.recovery.inner_force.current
		var experience: int = player.state.progression.combat_experience
		ui.refresh_projection()
		if fault < 2:
			_check(encounter.phase == CombatEncounterLifecycle.Value.RESOLVING and encounter.terminal_result == null, "failed return remains resolving, never false completed")
			_check(coordinator.active_encounter() == encounter and coordinator.active_scheduler() == scheduler, "failed return retains exact orchestration authorities")
			_check(session.world_simulation_gate() == gate and gate.freeze_owner_id() == encounter.encounter_id, "same authoritative gate retains encounter owner")
			_check(map._freeze_owner == (encounter.encounter_id if fault == 0 else &""), "release failure after local thaw still held by global gate")
			_check(ui.visible and ui.current_projection().completion_outcome == expected and ui.hud.notice.contains("战斗无法正常结束") and ui.hud.report.text.contains("战斗无法正常结束"), "visible read-only failure surface")
			_check(OldPineSaveEligibility.inspect(session).outcome == OldPineSaveEligibilityResult.Outcome.ACTIVE_COMBAT_ENCOUNTER, "failed return Save blocked by retained encounter")
			_check(session.handoff_to(OldPineWorldDefinitions.CAVE_MAP_ID, OldPineWorldDefinitions.WATERFALL_PASSAGE_ZONE_ID, OldPineWorldDefinitions.WATERFALL_PASSAGE_ZONE_ID, OldPineWorldDefinitions.CAVE_VINE_LANDING_SPAWN_POINT_ID).outcome == OldPineMapHandoffResult.Outcome.WORLD_SIMULATION_FROZEN, "failed return traversal blocked")
			_check(not coordinator.start(encounter.accepted_trigger()).succeeded(), "no new encounter over failed return")
			_check(not coordinator.submit_player_action(request).accepted() and not coordinator.player_can_target(npc.character_id), "no tactical or target input after failure")
			_check(not Multi.finish(session) and coordinator.complete(coordinator.resolution().result) == receipt, "FLED and repeated completion cannot bypass or retry failure")
		else:
			_check(encounter.phase == CombatEncounterLifecycle.Value.COMPLETED and encounter.terminal_result.kind == CombatEncounterResultKind.Value.VICTORY, "success commits authoritative Victory")
			_check(coordinator.active_encounter() == null and coordinator.active_scheduler() == null and gate.is_open(), "success clears owners only after release")
			_check(not ui.visible and not ui.current_projection().active, "success closes Battle")
			_check(OldPineSaveEligibility.inspect(session).allowed(), "success restores ordinary Save eligibility")
			var feedback: CombatCompletedFeedback = coordinator.completed_feedback()
			_check(feedback != null and feedback.encounter_id == encounter.encounter_id, "successful completion retains typed event values only")
			var terminal: CombatSchedulerEvent = scheduler.events().back()
			_check(feedback.ordinary_after(terminal.progression_order - 1).size() == 1, "terminal ordinary event survives scheduler release")
			_check(ui.log_panel._text.get_parsed_text().contains("结果") and ui.log_panel._text.get_parsed_text().contains("（-"), "killing blow and its damage reach retained full log after parent completion")
			_check(ui.feedback_reader().last_consumed_order == tactics.events().back().progression_order, "terminal and completion cancellation consumed in exact order")
			var log_before: String = ui.log_panel._text.get_parsed_text()
			ui.refresh_projection()
			_check(ui.log_panel._text.get_parsed_text() == log_before, "repeated inactive UI refresh neither clears nor duplicates terminal log")
			_check(session.shared_ui().world_title.tooltip_text.contains("结果"), "terminal hit also reaches player-visible world result Details")
			var copy: Array[CombatSchedulerEvent] = feedback.ordinary_after(0)
			copy.clear()
			_check(feedback.ordinary_after(0).size() == scheduler.events().size(), "completed feedback collection defensive")
			var fresh_reader := BattleFeedbackReader.new()
			var fallback := BattlePresentationProjection.new(encounter.encounter_id)
			_check(not fresh_reader.read_new(coordinator, fallback).is_empty() and fresh_reader.read_new(coordinator, fallback).is_empty(), "late reader receives terminal once without live scheduler")
			ui._reported_completion_id = &"" # Isolated first-UI-frame presentation fixture.
			ui._projection = BattlePresentationProjection.new()
			ui._reader = BattleFeedbackReader.new()
			ui.refresh_projection()
			var late_log: String = ui.log_panel._text.get_parsed_text()
			_check(late_log.contains("结果"), "completion before first UI projection still delivers terminal event")
			_check(late_log.contains("你") and not late_log.contains(String(player.character_id)) and not late_log.contains(String(npc.character_id)), "and tells it with names and 你, never ids: %s" % late_log)
			var independent: WorldSessionController = _new_session(tree)
			_check(independent.combat_encounter_coordinator().completed_feedback() == null, "completed feedback is not shared across Sessions")
			independent.free()
		for index: int in 3:
			coordinator.advance_scheduler(1000)
			scheduler.advance(1000, true, encounter.encounter_id, session.encounter_combat_bindings(encounter), random, session.encounter_skill_effect_registry(), coordinator.resolution())
		_check(random.calls == calls and scheduler.events().size() == events, "repeated frames/direct retained scheduler consume no RNG or combat")
		_check(encounter.events().size() == core_events and tactics.events().size() == 4, "no repeat transition/cancellation")
		_check(coordinator.resolution().lifecycles().size() == lifecycle_count and map.corpse_states().size() == 1 and map.corpse_states()[0] == corpse, "no lifecycle retry or duplicated corpse")
		_check(session.inventory_state().direct_parent(sword).same_identity(parent), "no inventory retry")
		_check(player.state.vitality.current == vitality and player.state.recovery.inner_force.current == force and player.state.progression.combat_experience == experience, "no post-completion resource/progression mutation")
		_check((session as CompletionSession).thaw_calls == 1 and (gate as CompletionGate).release_calls == (0 if fault == 0 else 1), "no automatic world-return retry")
		# Actual physics processing and input, separate from the typed boundary assertions.
		await _settle(tree, 2)
		var position_before: Vector2 = map.player_body.global_position
		Input.action_press("move_left")
		await _settle(tree, 5)
		Input.action_release("move_left")
		_check(map.player_body.global_position == position_before if fault < 2 else map.player_body.global_position != position_before, "movement frozen on failure / restored on success")
		session.free()
		await _settle(tree, 2)

func _reverse_chain_boundary() -> void:
	var fixture: RefCounted = preload("res://tests/runtime/combat_slice_opportunity_integration_test.gd").new()
	var pair: Array[CombatSliceCharacterBinding] = fixture._initiated_pair()
	pair[0].state.skills.set_raw_level(&"sword", 20)
	pair[0].state.vitality.current = 20
	pair[1].relationship.set_guarding(true)
	var candidates: Array[CombatTriggerCandidate] = []
	var participants: Array[CombatParticipant] = []
	for index: int in 2:
		var binding: CombatSliceCharacterBinding = pair[index]
		var side := StringName("side%d" % index)
		candidates.append(CombatTriggerCandidate.new(binding.character_id, side))
		participants.append(CombatParticipant.new(binding.character_id, side, CombatEncounterAuthorityBinding.new(binding.character_id, binding.state, binding.relationship, binding.busy, binding.armor)))
	var location := WorldLocationState.new(&"r", &"m", &"z", &"c")
	var trigger := CombatTrigger.new(&"reverse", CombatTriggerCause.Value.PLAYER_LETHAL_ATTACK, CombatEncounterMode.Value.LETHAL, pair[0].character_id, candidates, location)
	var hostilities: Array[CombatDirectedHostility] = [CombatDirectedHostility.new(&"side0", &"side1"), CombatDirectedHostility.new(&"side1", &"side0")]
	var encounter := CombatEncounter.new(&"reverse", trigger, participants, hostilities)
	_check(encounter.activate(), "reverse boundary fixture activation")
	var scheduler := CombatEncounterScheduler.new(encounter, CombatSchedulerConfig.new(1))
	var boundary := ReverseBoundary.new()
	# LPC-derived audited sequence, without legacy random-opponent selection draw.
	var random := preload("res://tests/support/scripted_combat_random_source.gd").new([0, 0, 0, 0, 51, 0, 0, 0, 10, 10, 0, 0, 0, 0, 0])
	var registry := SkillImprovementEffectRegistry.new()
	registry.register_legacy_defaults()
	var receipt: CombatSchedulerAdvanceResult = scheduler.advance(1000, true, encounter.encounter_id, pair, random, registry, boundary)
	_check(receipt.events().size() == 1, "outer barrier prevents next actor and next cycle in large delta")
	_check(boundary.observed.resolution.chain_result.outcome == CombatAttackChainResult.Outcome.REVERSE_COMPLETE, "boundary sees completed forward and reverse")
	_check(pair[0].state.vitality.current == -1, "audited reverse damage 21 crosses current20 to -1")
	_check(boundary.required != null and boundary.required.outcome == CombatSliceOpportunityResult.Outcome.LIFECYCLE_REQUIRED_UNCONSCIOUS, "threshold only consumed after full reverse chain")
	_check(random.call_count() == 15, "exact shared forward/reverse RNG count; no post-boundary draw")

func _spar_mortal_wound(tree: SceneTree) -> void:
	var session: WorldSessionController = _new_session(tree)
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	_check(coordinator.start(Multi.trigger(session, CombatEncounterMode.Value.SPAR, CombatTriggerCause.Value.PLAYER_SPAR, &"mortal-spar")).succeeded(), "mortal SPAR setup")
	var npc: NpcRuntimeState = session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).npc_runtimes()[0]
	npc.character_state.vitality.effective = -1
	var rounds: int = 0
	while coordinator.has_active_encounter() and rounds < 100:
		coordinator.advance_scheduler(1.0)
		rounds += 1
	# char.c heart_beat: eff_kee < 0 dies, spar or not (an armed spar's wound).
	_check(npc.life_status == CharacterRuntimeLifeStatus.Value.DEAD, "a mortal wound in a spar kills")
	_check(session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).corpse_states().size() == 1, "the dead leave a corpse")
	_check(not coordinator.has_active_encounter() and session.world_simulation_gate().is_open(), "the spar ends and the world returns")
	_check(CombatEncounterCoordinator.take_aborted_total() == 0, "no abort")
	session.free()
	await _settle(tree, 2)

func _new_session(tree: SceneTree) -> WorldSessionController:
	var session: WorldSessionController = SessionScene.instantiate()
	tree.root.add_child(session)
	session.set_process(false)
	session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).set_process(false)
	return session

func _entry(tree: SceneTree) -> void:
	var session: WorldSessionController = _new_session(tree)
	var map: WorldMapController = session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID)
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var npc: NpcRuntimeState = map.npc_runtimes()[0]
	var rng := MaximumRandom.new()
	session.configure_combat_random_source(rng)
	_check(map.select_npc(npc.character_id), "select production NPC")
	_check(map.attack_selected().outcome != CombatSliceInitiationResult.Outcome.COMPLETED, "different location rejected")
	_check(not player.relationship.is_fighting() and not npc.relationship.is_fighting() and rng.calls == 0, "failed entry leaves relationships/resources/RNG untouched")
	npc.set_world_location(player.world_location())
	_check(map.attack_selected().outcome == CombatSliceInitiationResult.Outcome.COMPLETED, "production Attack cutover")
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	var encounter: CombatEncounter = coordinator.active_encounter()
	_check(encounter != null and encounter.mode == CombatEncounterMode.Value.LETHAL, "LETHAL encounter")
	_check(encounter.accepted_trigger().cause == CombatTriggerCause.Value.PLAYER_LETHAL_ATTACK, "player cause")
	_check(encounter.participants().size() == 2 and coordinator.action_infos().size() == 2 and coordinator.action_infos()[0].action_id == CombatFleeTacticalPolicy.ACTION_ID and coordinator.action_infos()[1].action_id == CombatSurrenderTacticalPolicy.ACTION_ID, "no proximity sweep / production Flee and 投降 only")
	_check(not session.world_simulation_gate().is_open(), "frozen world")
	_check(OldPineSaveEligibility.inspect(session).outcome == OldPineSaveEligibilityResult.Outcome.ACTIVE_COMBAT_ENCOUNTER, "explicit active Save block")
	player.relationship.clear_opponents_preserving_lethal_targets()
	_check(OldPineSaveEligibility.inspect(session).outcome == OldPineSaveEligibilityResult.Outcome.ACTIVE_COMBAT_ENCOUNTER, "Save block independent of old relationship predicate")
	player.relationship.add_opponent(npc.character_id)
	tree.paused = true
	coordinator.advance_scheduler(500)
	_check(coordinator.active_scheduler().logical_cycle == 0 and rng.calls == 0, "pause has no catch-up/RNG")
	tree.paused = false
	_check(map.attack_selected().outcome != CombatSliceInitiationResult.Outcome.COMPLETED, "no concurrent entry")
	var invalid := CombatEncounterResult.new(encounter.encounter_id, encounter.mode, CombatEncounterResultKind.Value.FLED, [], [], [&"not-a-participant"])
	_check(not coordinator.complete(invalid).succeeded(), "foreign terminal subject rejected")
	_check(encounter.phase == CombatEncounterLifecycle.Value.ACTIVE, "invalid completion cannot enter resolving or cancel queue")
	_check(Multi.finish(session), "controlled FLED remains supported")
	session.free()
	await _settle(tree, 2)
	# Failed coordinator start after source relationship establishment restores exact order.
	session = _new_session(tree)
	map = session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID)
	player = session.player_runtime()
	npc = map.npc_runtimes()[0]
	npc.set_world_location(player.world_location())
	player.relationship.add_opponent(npc.character_id)
	var before: Array[StringName] = player.relationship.opponent_ids()
	var bindings: Array[CombatSliceCharacterBinding] = map.combat_lifecycle.build_participants()
	var receipt: CombatSliceInitiationResult = session.combat_encounter_coordinator().start_production(bindings[0], bindings[1], CombatTriggerCause.Value.NPC_AGGRESSION)
	_check(receipt.outcome == CombatSliceInitiationResult.Outcome.ENCOUNTER_START_FAILED, "mode/cause failure after attempted establishment")
	_check(player.relationship.opponent_ids() == before and player.relationship.lethal_target_ids().is_empty() and not npc.relationship.is_fighting(), "rollback exact prior ordered facts")
	_check(session.world_simulation_gate().is_open(), "rollback no hybrid state")
	player.relationship.clear_opponents_preserving_lethal_targets()
	map.aggression_adapter().enter_player_presence(npc, player, true)
	var aggression: Array[CombatSliceInitiationResult] = map.process_pending_aggression()
	_check(aggression.size() == 1 and aggression[0].outcome == CombatSliceInitiationResult.Outcome.COMPLETED, "real aggression adapter entry")
	_check(session.combat_encounter_coordinator().active_encounter().accepted_trigger().cause == CombatTriggerCause.Value.NPC_AGGRESSION, "aggression enters the encounter")
	session.free()
	await _settle(tree, 2)

func _multi_death(tree: SceneTree) -> void:
	var session: WorldSessionController = _new_session(tree)
	var map: WorldMapController = session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID)
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var a: NpcRuntimeState = map.npc_runtimes()[0]
	var b: NpcRuntimeState = map.npc_runtimes()[1]
	var trigger: CombatTrigger = Multi.trigger(session, CombatEncounterMode.Value.LETHAL, CombatTriggerCause.Value.PLAYER_LETHAL_ATTACK)
	player.relationship.mark_lethal_target(a.character_id)
	player.relationship.mark_lethal_target(b.character_id)
	a.relationship.mark_lethal_target(player.character_id)
	b.relationship.mark_lethal_target(player.character_id)
	var random := MaximumRandom.new()
	var durable_random: CombatRandomSource = session.combat_random_source()
	session.configure_combat_random_source(random)
	# Deterministic strong actor; these are test values, not authored balance.
	OldPineTestMap.body(map, "Bandit01").global_position = map.player_body.global_position
	OldPineTestMap.body(map, "Bandit02").global_position = map.player_body.global_position
	player.state.attributes.courage = 100000
	player.state.skills.set_raw_level(&"sword", 1000)
	player.state.progression.combat_experience = 1000000
	player.state.vitality = CharacterResourceState.new(100000, 100000, 100000)
	a.character_state.vitality = CharacterResourceState.new(1, 1, 220)
	b.character_state.vitality = CharacterResourceState.new(100000, 100000, 100000)
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	_check(coordinator.start(trigger).succeeded(), "three-participant source relationship establishment")
	var encounter: CombatEncounter = coordinator.active_encounter()
	var scheduler: CombatEncounterScheduler = coordinator.active_scheduler()
	var first: CombatSchedulerAdvanceResult = coordinator.advance_scheduler(1)
	_check(first.events().size() > 0 and first.events()[0].resolution.outcome == CombatSliceOpportunityResult.Outcome.ATTACK_CHAIN_COMPLETE, "full ordinary chain precedes lifecycle")
	_check(a.life_status == CharacterRuntimeLifeStatus.Value.DEAD and not a.exists_in_map, "A death committed at same outer boundary")
	_check(map.corpse_states().size() == 1 and coordinator.has_active_encounter(), "one corpse, B keeps encounter active")
	_check(not coordinator.player_can_target(a.character_id), "dead A no longer targetable")
	var corpse_a: CorpseState = map.corpse_states()[0]
	var sword_id: StringName = a.loadout_items()[0].item_instance_id
	_check(session.inventory_state().is_direct_child(sword_id, ContainmentEndpoint.new(ContainmentEndpoint.Kind.ITEM, corpse_a.corpse_item_instance_id)), "exact A sword in corpse")
	b.character_state.vitality = CharacterResourceState.new(1, 1, 100000)
	var second: CombatSchedulerAdvanceResult = coordinator.advance_scheduler(1000)
	_check(second.events().size() == 1 and second.events()[0].target_id == b.character_id, "large delta retarget B and stops immediately after lethal chain")
	_check(b.life_status == CharacterRuntimeLifeStatus.Value.DEAD and map.corpse_states().size() == 2, "B dies once before result")
	_check(not coordinator.has_active_encounter() and session.world_simulation_gate().is_open(), "world resumes only after all hostiles complete")
	_check(encounter.terminal_result != null and encounter.terminal_result.kind == CombatEncounterResultKind.Value.VICTORY, "collection result Victory")
	var calls: int = random.calls
	coordinator.advance_scheduler(1000)
	scheduler.advance(1000, true, encounter.encounter_id, [], random, SkillImprovementEffectRegistry.new())
	_check(random.calls == calls and map.corpse_states().size() == 2, "terminal monotonic no extra RNG/corpse")
	_check(OldPineSaveEligibility.inspect(session).allowed(), "normal eligibility restored after clean completion")
	# Return from the explicitly synthetic RNG to the preserved production stream
	# before the separate codec/restore test; not a claim of custom-RNG persistence.
	session.configure_combat_random_source(durable_random)
	var captured: OldPineWorldCaptureResult = OldPineWorldSaveCapture.new().capture(session, &"test", "2026-09-07T00:00:00Z")
	_check(captured.succeeded(), "post-combat native snapshot: %s %s" % [captured.path, captured.detail])
	if captured.succeeded():
		var restored: OldPineWorldRestoreResult = OldPineWorldRestoreService.build_candidate(captured.snapshot, tree.root)
		_check(restored.outcome == OldPineWorldRestoreResult.Outcome.SUCCESS, "completed corpse graph restores: %s %s" % [restored.path, restored.detail])
		if restored.candidate != null:
			_check(not restored.candidate.combat_encounter_coordinator().has_active_encounter() and restored.candidate.combat_encounter_coordinator().active_scheduler() == null, "no active combat serialization/reconstruction")
			_check(restored.candidate.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).corpse_states().size() == 2, "restore two corpses without NPC respawn")
			_check(restored.candidate.inventory_state().direct_parent(sword_id).same_identity(session.inventory_state().direct_parent(sword_id)), "exact item semantic ID/parent restored")
			_check(restored.candidate.player_runtime().state != player.state, "new graph, not duplicated active Session authority")
			restored.candidate.free()
	session.free()
	await _settle(tree, 2)

func _failure(tree: SceneTree) -> void:
	var session: WorldSessionController = _new_session(tree)
	Multi.register_probes(session) # Synthetic queue only; never production catalog.
	var map: WorldMapController = session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID)
	var npc: NpcRuntimeState = map.npc_runtimes()[0]
	npc.set_world_location(session.player_runtime().world_location())
	map.select_npc(npc.character_id)
	map.attack_selected()
	var tactics: CombatTacticalRuntime = session.combat_encounter_coordinator().active_scheduler().player_tactics()
	var request := CombatTacticalRequest.new(&"pending-at-failure", session.combat_encounter_coordinator().active_encounter().encounter_id, session.player_runtime().character_id, &"qa.probe", CombatTacticalRequest.Category.MARTIAL_SPECIAL, npc.character_id)
	_check(session.combat_encounter_coordinator().submit_player_action(request).accepted(), "pending queue before lifecycle failure")
	# Existing item index seam: absent facts cause death inventory partial failure.
	map._item_index._items.erase(npc.loadout_items()[0].item_instance_id)
	npc.character_state.vitality.effective = -1
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	var random := MaximumRandom.new()
	session.configure_combat_random_source(random)
	coordinator.advance_scheduler(100)
	_check(coordinator.resolution().failure == CombatEncounterResolution.Failure.LIFECYCLE_FAILED, "partial death typed failure")
	_check(CombatEncounterCoordinator.take_aborted_total() == 1, "the failure aborts the fight once")
	_check(not coordinator.has_active_encounter() and session.world_simulation_gate().is_open(), "the aborted fight releases the world")
	_check(coordinator.last_completion() != null and coordinator.last_completion().terminal_result.kind == CombatEncounterResultKind.Value.ABORTED, "aborted, no false Victory")
	_check(coordinator.last_abort_detail().begins_with("failure=LIFECYCLE_FAILED"), "the abort records its cause")
	_check(not session.player_runtime().relationship.has_opponent(npc.character_id) and not npc.relationship.has_opponent(session.player_runtime().character_id), "both sides disengage")
	_check(not OldPineSaveEligibility.inspect(session).allowed() and map.lifecycle_is_pending(), "a partial death still blocks Save")
	var count: int = map.corpse_states().size()
	coordinator.advance_scheduler(100)
	_check(random.calls == 0 and map.corpse_states().size() == count, "partial mutation never automatically retried")
	_check(not Multi.finish(session), "nothing is left to complete")
	_check(tactics.events()[-1].kind == CombatTacticalEvent.Kind.CANCELLED, "the abort cancels the queued action")
	var event_count: int = tactics.events().size()
	coordinator.advance_scheduler(100)
	_check(tactics.events().size() == event_count, "failure cancellation cannot repeat")
	session.free()
	await _settle(tree, 2)

func _spar(tree: SceneTree) -> void:
	var session: WorldSessionController = _new_session(tree)
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var npc: NpcRuntimeState = session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).npc_runtimes()[0]
	Multi._unarm(player.state.equipment)
	Multi._unarm(npc.character_state.equipment)
	npc.set_world_location(player.world_location())
	player.relationship.add_opponent(npc.character_id)
	npc.relationship.add_opponent(player.character_id)
	player.state.attributes.courage = 100000
	player.state.skills.set_raw_level(&"sword", 1000)
	player.state.progression.combat_experience = 1000000
	npc.character_state.vitality = CharacterResourceState.new(100000, 100000, 100000)
	var candidates: Array[CombatTriggerCandidate] = [CombatTriggerCandidate.new(player.character_id, &"a"), CombatTriggerCandidate.new(npc.character_id, &"b")]
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	_check(coordinator.start(CombatTrigger.new(&"spar", CombatTriggerCause.Value.PLAYER_SPAR, CombatEncounterMode.Value.SPAR, player.character_id, candidates, player.world_location())).succeeded(), "source-backed SPAR")
	var spar_position: Transform2D = session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).player_body.global_transform
	var random := MaximumRandom.new()
	session.configure_combat_random_source(random)
	coordinator.advance_scheduler(100)
	_check(not coordinator.has_active_encounter(), "friendly positive hit ends SPAR without threshold invention")
	_check(npc.character_state.vitality.current > 0 and npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).corpse_states().is_empty(), "SPAR ends conscious with no corpse")
	_check(coordinator.last_completion() != null and coordinator.last_completion().succeeded(), "SPAR completion receipt")
	_check(coordinator.last_completion() != null and coordinator.last_completion().terminal_result.kind == CombatEncounterResultKind.Value.SPAR_CONCLUDED and session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).player_body.global_transform == spar_position, "ordinary unarmed SPAR concludes at the unchanged world transform")
	if coordinator.has_active_encounter():
		print("SPAR diagnostic: resolution failure=", coordinator.resolution().failure)
		for event: CombatSchedulerEvent in coordinator.active_scheduler().events():
			if event.resolution != null and event.resolution.forward_result != null:
				var ordinary: CombatOrdinaryAttackResult = event.resolution.forward_result.ordinary_attack_result
				if ordinary != null and ordinary.has_base_result:
					print("SPAR diagnostic: base outcome=", ordinary.base_result.outcome, " failure stage=", ordinary.base_result.failure_stage)
	session.free()
	await _settle(tree, 2)

func _player_terminal(tree: SceneTree) -> void:
	for mortal: bool in [false, true]:
		var session: WorldSessionController = _new_session(tree)
		var map: WorldMapController = session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID)
		var player: WorldPlayerRuntimeState = session.player_runtime()
		var npc: NpcRuntimeState = map.npc_runtimes()[0]
		npc.set_world_location(player.world_location())
		map.select_npc(npc.character_id)
		map.attack_selected()
		player.state.vitality.current = -1
		if mortal:
			player.state.vitality.effective = -1
		var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
		var encounter: CombatEncounter = coordinator.active_encounter()
		coordinator.advance_scheduler(100)
		_check(not coordinator.has_active_encounter() and encounter.terminal_result != null and encounter.terminal_result.kind == CombatEncounterResultKind.Value.DEFEAT, "authoritative player defeat")
		# A knocked-out player is finished by the lethal bandit (feature/attack.c).
		var lifecycles: Array[int] = []
		for receipt: CombatSliceLifecycleResult in map.last_lifecycle_results():
			lifecycles.append(receipt.outcome)
		_check(lifecycles == ([CombatSliceLifecycleResult.Outcome.DEATH_COMPLETE] if mortal else [CombatSliceLifecycleResult.Outcome.UNCONSCIOUS_COMPLETE, CombatSliceLifecycleResult.Outcome.DEATH_COMPLETE]), "unconscious then killed, or killed outright")
		_check(player.life_status == CharacterRuntimeLifeStatus.Value.DEAD, "technical fixture keeps the terminal death; no respawn")
		_check(map.corpse_states().size() == 1, "death leaves one corpse")
		_check(map.session.shared_ui().player_vitality_value.text == "%d/%d" % [player.state.vitality.current, player.state.vitality.effective], "returned world HUD refreshes authoritative post-lifecycle resources")
		session.free()
		await _settle(tree, 2)
