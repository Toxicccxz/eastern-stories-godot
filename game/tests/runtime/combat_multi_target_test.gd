extends "res://tests/runtime/battle_presentation_test.gd"

const Multi := preload("res://tests/support/cxr7_session_fixture.gd")
const TC := CombatTargetResult.Code


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	# 战斗拍数 A: this suite pins ES2's busy count-down and one opportunity a participant a
	# round; the round at ES2's one beat (the modern beats are DECISIONS「战斗拍数」's).
	var production_pacing: PacingDefinition = GameContent.catalog().pacing()
	GameContent.catalog().set_pacing(production_pacing.copy().with_beats(CombatBeatRules.classic()))
	await _targets(tree)
	await _modes(tree)
	await _target_ui(tree)
	await _disconnected_candidates(tree)
	GameContent.catalog().set_pacing(production_pacing)
	return {"assertions": _assertions, "failures": _failures.duplicate()}

func _disconnected_candidates(tree: SceneTree) -> void:
	for mode: int in [CombatEncounterMode.Value.LETHAL, CombatEncounterMode.Value.SPAR]:
		var session: WorldSessionController = SessionScene.instantiate()
		tree.root.add_child(session)
		session.set_process(false)
		var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
		var cause: int = CombatTriggerCause.Value.PLAYER_LETHAL_ATTACK if mode == CombatEncounterMode.Value.LETHAL else CombatTriggerCause.Value.PLAYER_SPAR
		var prepared: CombatTrigger = Multi.trigger(session, mode, cause)
		var player: WorldPlayerRuntimeState = session.player_runtime()
		var a: NpcRuntimeState = session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).npc_runtimes()[0]
		var b: NpcRuntimeState = session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).npc_runtimes()[1]
		if mode == CombatEncounterMode.Value.LETHAL:
			player.relationship.mark_lethal_target(a.character_id)
		player.relationship.remove_opponent(b.character_id)
		b.relationship.remove_opponent(player.character_id)
		var candidates: Array[CombatTriggerCandidate] = [CombatTriggerCandidate.new(player.character_id, &"player"), CombatTriggerCandidate.new(a.character_id, &"enemy"), CombatTriggerCandidate.new(b.character_id, &"enemy")]
		var trigger := CombatTrigger.new(&"disconnected", cause, mode, player.character_id, candidates, prepared.source_location)
		var random := Setup.CountingRandom.new()
		session.configure_combat_random_source(random)
		_check(coordinator.start(trigger).outcome == CombatEncounterStartResult.Outcome.RELATIONSHIP_TOPOLOGY_MISSING, "isolated same-side candidate rejected before activation")
		_check(not coordinator.has_active_encounter() and coordinator.active_scheduler() == null and session.world_simulation_gate().is_open(), "rejection leaves no frozen authority")
		_check(random.calls == 0 and not b.relationship.is_fighting() and player.relationship.has_opponent(a.character_id), "topology validation no RNG or invented relationship")
		# Directed incoming edge is sufficient; validation must not require or add
		# reciprocal lethal relationships. SPAR requires reciprocal ordinary edges.
		b.relationship.add_opponent(player.character_id)
		if mode == CombatEncounterMode.Value.SPAR:
			player.relationship.add_opponent(b.character_id)
		_check(coordinator.start(trigger).succeeded(), "connected three-participant topology accepted")
		_check(random.calls == 0 and (mode != CombatEncounterMode.Value.LETHAL or not player.relationship.has_opponent(b.character_id)), "acceptance preserves directed relationship semantics")
		session.free()
		await _settle(tree, 2)


func _targets(tree: SceneTree) -> void:
	var session: WorldSessionController = SessionScene.instantiate()
	tree.root.add_child(session)
	session.set_process(false)
	var random := Setup.CountingRandom.new()
	session.configure_combat_random_source(random)
	Multi.register_probes(session)
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	_check(coordinator.start(Multi.trigger(session, CombatEncounterMode.Value.SCRIPTED, CombatTriggerCause.Value.SCRIPTED)).succeeded(), "three-side encounter")
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var a: NpcRuntimeState = session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).npc_runtimes()[0]
	var b: NpcRuntimeState = session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).npc_runtimes()[1]
	var encounter: CombatEncounter = coordinator.active_encounter()
	var scheduler: CombatEncounterScheduler = coordinator.active_scheduler()
	var intent := BattleIntentAdapter.new(coordinator, player.character_id)
	_check(intent.change_target(encounter.encounter_id, a.character_id).code == TC.CHANGED, "explicit A")
	player.busy.start_busy(2)
	_check(intent.submit(&"qa.probe", a.character_id).accepted(), "queue A")
	var queued: CombatQueuedAction = encounter.queued_player_action()
	var force_before: int = player.state.recovery.inner_force.current
	var vitality: int = a.character_state.vitality.current
	var event_count: int = encounter.events().size()
	_check(intent.change_target(encounter.encounter_id, b.character_id).code == TC.CHANGED, "busy permits B")
	_check(encounter.events().size() == event_count + 1, "one Core event")
	var event: CombatEncounterEvent = encounter.latest_event()
	_check(event.kind == CombatEncounterEventKind.Value.TARGET_CHANGED and event.previous_target_id == a.character_id and event.current_target_id == b.character_id, "typed old/new event")
	_check(encounter.queued_player_action().resolved_target_id == a.character_id, "accepted queue A not current B")
	_check(random.calls == 0 and force_before == player.state.recovery.inner_force.current and vitality == a.character_state.vitality.current and player.busy.busy_value == 2, "receipt no resource/busy/RNG")
	_check(scheduler.logical_cycle == 0 and scheduler.remainder_seconds == 0, "receipt no scheduler time")
	_check(intent.change_target(encounter.encounter_id, b.character_id).code == TC.UNCHANGED and encounter.events().size() == event_count + 1, "same target no duplicate callback/event")
	for invalid: StringName in [&"", &"missing", player.character_id]:
		_check(intent.change_target(encounter.encounter_id, invalid).code == TC.TARGET_UNAVAILABLE, "invalid/self target")
		_check(encounter.current_target_for(player.character_id) == b.character_id, "invalid preserves B")
	_check(intent.change_target(&"stale", a.character_id).code == TC.STALE_ENCOUNTER, "stale encounter")
	_check(coordinator.change_player_target(CombatTargetRequest.new(encounter.encounter_id, a.character_id, b.character_id)).code == TC.INVALID_ACTOR, "NPC cannot issue player selection")
	_check(coordinator.change_player_target(null).code == TC.INVALID_REQUEST, "null request")
	a.set_combat_available(false)
	_check(intent.change_target(encounter.encounter_id, a.character_id).code == TC.TARGET_UNAVAILABLE, "unavailable rejected")
	a.set_combat_available(true)
	player.relationship.remove_opponent(a.character_id)
	_check(intent.change_target(encounter.encounter_id, a.character_id).code == TC.TARGET_UNAVAILABLE, "side topology cannot fabricate exact relationship")
	player.relationship.add_opponent(a.character_id)
	tree.paused = true
	_check(intent.change_target(encounter.encounter_id, a.character_id).code == TC.APPLICATION_BLOCKED, "paused receipt")
	tree.paused = false
	var gate: WorldSimulationGate = coordinator._world_gate
	gate.release(encounter.encounter_id)
	_check(intent.change_target(encounter.encounter_id, a.character_id).code == TC.WORLD_GATE_MISMATCH, "gate mismatch")
	gate.acquire(encounter.encounter_id)
	session._session_swap_suspended = true # Typed runtime boundary negative fixture only.
	_check(intent.change_target(encounter.encounter_id, a.character_id).code == TC.APPLICATION_BLOCKED, "suspended old Session")
	session._session_swap_suspended = false
	var bindings: Array[CombatSliceCharacterBinding] = session.encounter_combat_bindings(encounter)
	_check(scheduler.bindings_match_encounter(bindings), "exact bindings")
	var original: CombatSliceCharacterBinding = bindings[0]
	bindings[0] = CombatSliceCharacterBinding.new(original.character_id, CharacterState.new(), original.relationship, original.busy, original.armor, original.content, original.location_id)
	_check(not scheduler.bindings_match_encounter(bindings), "different authority rejected")
	_check(encounter.queued_player_action().request.request_id == queued.request.request_id and random.calls == 0, "all rejections preserve queue/RNG")
	var projection: BattlePresentationProjection = BattleProjectionBuilder.build(session)
	_check(projection.current_target_id == b.character_id and projection.participants().size() == 3, "current B three participants")
	_check(not projection.participants()[0].targetable and projection.participants()[1].targetable and projection.participants()[2].targetable, "availability is narrow projection")
	var reader := BattleFeedbackReader.new()
	var feedback: Array[BattleFeedbackProjection] = reader.read_new(coordinator, projection)
	# The first target is not told (modern fixes II): QUEUED, then the change to B.
	_check(feedback.size() == 2 and feedback.front().text.begins_with("你准备") and feedback.back().text.contains("目标"), "QUEUED / target B ordered together %s" % str(feedback.map(func(entry: BattleFeedbackProjection) -> String: return entry.text)))
	_check(feedback.size() == 2 and feedback[0].progression_order < feedback[1].progression_order, "shared semantic order")
	_check(reader.read_new(coordinator, projection).is_empty(), "incremental no duplicates")
	var atman_a: int = a.character_state.recovery.atman.current
	var atman_b: int = b.character_state.recovery.atman.current
	coordinator.advance_scheduler(1)
	coordinator.advance_scheduler(1)
	_check(encounter.queued_player_action() != null and player.busy.busy_value == 0, "busy completion does not execute slot early")
	coordinator.advance_scheduler(0)
	_check(a.character_state.recovery.atman.current == atman_a + 1 and b.character_state.recovery.atman.current == atman_b, "QA policy actually executes accepted A, not B")
	_check(player.state.recovery.inner_force.current == force_before - 1, "exact existing QA cost")
	var opportunity: CombatSchedulerAdvanceResult = coordinator.advance_scheduler(1)
	_check(opportunity.events()[0].target_id == b.character_id, "ordinary honors current B")
	b.set_combat_available(false)
	opportunity = coordinator.advance_scheduler(1)
	_check(encounter.current_target_for(player.character_id) == a.character_id and opportunity.events()[0].target_id == a.character_id, "lost B retargets first eligible stable A")
	a.set_combat_available(false)
	opportunity = coordinator.advance_scheduler(1)
	_check(encounter.current_target_for(player.character_id).is_empty() and opportunity.events()[0].skip_reason == CombatSchedulerEvent.SkipReason.TARGET_UNAVAILABLE, "no valid targets clears with typed skip")
	a.set_combat_available(true)
	b.set_combat_available(true)
	_check(intent.submit(&"qa.probe", a.character_id).accepted(), "queue replacement fixture")
	queued = encounter.queued_player_action()
	_check(intent.submit(&"qa.second", b.character_id).accepted(), "replacement retains CXR5")
	_check(intent.cancel(queued.request.request_id).code == Code.STALE_CANCEL, "stale cancel safe")
	_check(encounter.queued_player_action().resolved_target_id == b.character_id, "replacement B unchanged")
	_check(Multi.finish(session), "typed cleanup only")
	session.free()
	await _settle(tree, 2)


func _modes(tree: SceneTree) -> void:
	for cause: int in CombatTriggerCause.Value.values():
		for mode: int in CombatEncounterMode.Value.values():
			var session: WorldSessionController = SessionScene.instantiate()
			tree.root.add_child(session)
			session.set_process(false)
			var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
			var player: WorldPlayerRuntimeState = session.player_runtime()
			var a: NpcRuntimeState = session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).npc_runtimes()[0]
			var npc_initiator: bool = cause in [CombatTriggerCause.Value.NPC_AGGRESSION, CombatTriggerCause.Value.VENDETTA_HOSTILITY]
			var trigger: CombatTrigger = Multi.trigger(session, mode, cause, &"matrix", npc_initiator)
			if mode == CombatEncounterMode.Value.LETHAL:
				(a.relationship if npc_initiator else player.relationship).mark_lethal_target(player.character_id if npc_initiator else a.character_id)
			# Expected rows derived independently from fight.c, kill.c, combatd start_*.
			var expected: bool = (cause == CombatTriggerCause.Value.SCRIPTED and mode == CombatEncounterMode.Value.SCRIPTED) or (cause == CombatTriggerCause.Value.PLAYER_SPAR and mode == CombatEncounterMode.Value.SPAR) or (cause == CombatTriggerCause.Value.PLAYER_LESSON and mode == CombatEncounterMode.Value.LESSON) or (cause in [CombatTriggerCause.Value.PLAYER_LETHAL_ATTACK, CombatTriggerCause.Value.NPC_AGGRESSION, CombatTriggerCause.Value.VENDETTA_HOSTILITY] and mode == CombatEncounterMode.Value.LETHAL)
			var result: CombatEncounterStartResult = coordinator.start(trigger)
			_check(result.succeeded() == expected, "cause/mode matrix %d/%d" % [cause, mode])
			# 战斗拍数 D: a lesson has 逃跑 but no 投降.
			_check(coordinator.action_infos().size() == (0 if expected and mode == CombatEncounterMode.Value.SCRIPTED else 1 if expected and mode == CombatEncounterMode.Value.LESSON else 2), "Flee and 投降 production registration respects supported mode")
			if expected:
				var encounter: CombatEncounter = coordinator.active_encounter()
				_check(encounter.participant_for(player.character_id).binding.state == player.state and encounter.participant_for(a.character_id).binding.relationship == a.relationship, "mode exact authorities")
				_check(coordinator._world_gate.freeze_owner_id() == encounter.encounter_id, "mode freeze owner")
				# This matrix proves establishment/cadence, not a random friendly conclusion.
				for participant: CombatParticipant in encounter.participants():
					participant.binding.busy.start_busy(1)
				_check(coordinator.advance_scheduler(1).progressed(), "same scheduler works each supported mode")
				_check(coordinator.active_encounter() == encounter and encounter.terminal_result == null, "no invented terminal result")
				_check(BattleProjectionBuilder.build(session).mode == mode, "mode projection")
				_check(Multi.finish(session), "mode typed cleanup")
			else:
				_check(coordinator._world_gate.is_open() and not coordinator.has_active_encounter(), "bad combination has no freeze")
			session.free()
			await _settle(tree, 1)
	# Mixed fight/kill and missing/asymmetric facts are not magically repaired.
	var session: WorldSessionController = SessionScene.instantiate()
	tree.root.add_child(session)
	session.set_process(false)
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var a: NpcRuntimeState = session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).npc_runtimes()[0]
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	var spar: CombatTrigger = Multi.trigger(session, CombatEncounterMode.Value.SPAR, CombatTriggerCause.Value.PLAYER_SPAR)
	a.relationship.mark_lethal_target(player.character_id)
	_check(coordinator.start(spar).outcome == CombatEncounterStartResult.Outcome.MODE_RELATIONSHIP_MISMATCH, "fight non-speaking reverse-kill is not SPAR")
	a.relationship.remove_lethal_relation(player.character_id)
	_check(not coordinator.start(spar).succeeded(), "spar requires reciprocal accepted fight")
	var lethal: CombatTrigger = Multi.trigger(session, CombatEncounterMode.Value.LETHAL, CombatTriggerCause.Value.PLAYER_LETHAL_ATTACK)
	_check(not coordinator.start(lethal).succeeded(), "mode does not fabricate lethal relation")
	var scripted: CombatTrigger = Multi.trigger(session, CombatEncounterMode.Value.SCRIPTED, CombatTriggerCause.Value.SCRIPTED)
	_check(coordinator.start(scripted).succeeded(), "scripted unchanged after failures")
	var e: CombatEncounter = coordinator.active_encounter()
	var bindings: Array[CombatSliceCharacterBinding] = session.encounter_combat_bindings(e)
	_check(not coordinator.active_scheduler().can_target(a.character_id, bindings[2].character_id, bindings), "B to C lacks directed hostility")
	# Same-side eligibility independently uses existing Core side topology.
	var candidates: Array[CombatParticipant] = e.participants()
	var same_side: Array[CombatParticipant] = [candidates[0], CombatParticipant.new(candidates[1].participant_id, candidates[0].side_id, candidates[1].binding), candidates[2]]
	var same_trigger := CombatTrigger.new(&"same", CombatTriggerCause.Value.SCRIPTED, CombatEncounterMode.Value.SCRIPTED, player.character_id, [CombatTriggerCandidate.new(player.character_id, &"A"), CombatTriggerCandidate.new(a.character_id, &"A"), CombatTriggerCandidate.new(candidates[2].participant_id, &"C")], player.world_location(), &"qa")
	var core := CombatEncounter.new(&"same-side", same_trigger, same_side, [CombatDirectedHostility.new(&"A", &"C")])
	_check(core.is_valid() and core.activate(), "same-side fixture itself valid")
	var scheduler := CombatEncounterScheduler.new(core, CombatSchedulerConfig.new(1))
	_check(not scheduler.can_target(player.character_id, a.character_id, bindings), "same-side despite opponent fact rejected")
	_check(Multi.finish(session), "cleanup negative fixture")
	session.free()
	await _settle(tree, 2)


func _target_ui(tree: SceneTree) -> void:
	var original: Vector2i = tree.root.size
	var scale: Vector2i = tree.root.content_scale_size
	tree.root.content_scale_size = Vector2i.ZERO
	tree.root.size = Vector2i(1280, 720)
	var shell: ApplicationShellController = ShellScene.instantiate()
	shell.configure_before_start(GameSaveStorageProfile.isolated_test("cxr7-ui"), Fixtures.MemoryFiles.new(), null, Fixtures.MemoryFiles.new(), Fixtures.FakeWindowCapability.new())
	tree.root.add_child(shell)
	await _settle(tree)
	await _click(tree, shell.new_game_button)
	_check(shell.new_game_setup_panel.visible, "a click opens setup; remaining subject uses technical fixture")
	TechnicalShellFixture.start(shell)
	await _settle(tree, 25)
	var session: WorldSessionController = shell.runtime_host().current_session()
	session.set_process(false)
	Multi.register_probes(session)
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	_check(coordinator.start(Multi.trigger(session, CombatEncounterMode.Value.SCRIPTED, CombatTriggerCause.Value.SCRIPTED)).succeeded(), "UI controlled start")
	var ui: BattlePresentationController = session.get_node("BattlePresentationLayer/BattleSurface")
	await _settle(tree)
	_check(ui._cards.size() == 3 and ui._cards[0].target_button.disabled, "UI collection/self disabled")
	var player: WorldPlayerRuntimeState = session.player_runtime()
	player.busy.start_busy(2)
	var a: StringName = session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).npc_runtimes()[0].character_id
	var b: StringName = session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).npc_runtimes()[1].character_id
	# 战斗演出 E: the target by the keys (Q / E; a name plate on the stage takes a click); the
	# right side panel shows the current target, the left the player.
	for _step: int in 3:
		if ui.current_projection().current_target_id == a:
			break
		await _press(tree, KEY_E)
	_check(ui.current_projection().current_target_id == a, "E picks A while busy")
	await _click(tree, ui.action_panel.first_action_button())
	await _press(tree, KEY_E)
	_check(ui.current_projection().current_target_id == b and ui.current_projection().queued_action().resolved_target_id == a, "picked current B vs queued A")
	# The current target is the right panel (its pole's ends gold), the planned one a tag on its card.
	await _settle(tree)
	_check(_panel(ui, 1) == ui._cards[2] and ui._cards[2]._chrome.current and ui._cards[1]._status.text.contains("已排定目标"), "visibly distinct: B in the right panel, gold; A's card tagged 已排定目标")
	_check(_panel(ui, 0) == ui._cards[0], "the player's card the left panel")
	var first := ui.nameplates.plate(a) as BattleNameplates.Plate
	var second := ui.nameplates.plate(b) as BattleNameplates.Plate
	_check(first.planned and not first.current and first.tooltip_text.contains("已排定目标") and second.current and not second.planned, "the queued target stays marked separately on the field")
	_check(session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).selected_interaction_target() == null, "a target key does not leak to world")
	await _press(tree, KEY_Q)
	_check(ui.current_projection().current_target_id == a, "Q steps back to A")
	_check(first.current and not first.planned and not second.current, "returning to the planned fighter leaves only one selection")
	await _click(tree, ui.log_button)
	await _press(tree, KEY_BACKSPACE)
	_check(not ui.log_panel.visible and ui.visible and not tree.paused, "返回 (Backspace) closes the log first")
	await _press(tree, KEY_ESCAPE)
	_check(tree.paused and shell.pause_visible() and ui.visible, "Esc pauses, not hides")
	await _click(tree, shell.resume_button)
	_check(shell.runtime_host().current_session() == session and ui.current_projection().current_target_id == a, "same Session/target after Resume")
	var safe := FakeSafe.new()
	safe.metrics = _window(Vector2(1280, 720), 1.5)
	(shell.get_node("SafeAreaPresentation") as SafeAreaPresenter).set_capability(safe)
	await _settle(tree)
	_check(ui._content_rect(safe.metrics).encloses(ui._content.get_global_rect()) and safe.metrics.safe_rect().encloses(ui._content_rect(safe.metrics)), "the battle inside a 16:9 screen at 150%")
	# 战斗演出 E: the two side panels (the player; the current target A), B's card not shown.
	_check(not ui._participants.visible, "no row of cards")
	_check(_panel(ui, 0) == ui._cards[0] and _panel(ui, 1) == ui._cards[1] and not ui._cards[2].visible, "the player left, A right, B no card: visible %s" % [ui._cards.map(func(c: BattleParticipantCard) -> bool: return c.visible)])
	for card: BattleParticipantCard in [ui._cards[0], ui._cards[1]]:
		_check(safe.metrics.content_rect().encloses(card.laid_global_rect()), "%s wholly inside the screen: %s" % [card.name, card.laid_global_rect()])
	await _press(tree, KEY_E)
	await _settle(tree)
	_check(ui.current_projection().current_target_id == b and _panel(ui, 1) == ui._cards[2] and not ui._cards[1].visible, "E makes B the target: B's card the right panel, A's not shown")
	_check(Multi.finish(session), "UI cleanup")
	shell.free()
	await _settle(tree, 2)
	tree.root.size = original
	tree.root.content_scale_size = scale


## 战斗演出 E: the card in the side panel (0 left, 1 right), or null.
static func _panel(ui: BattlePresentationController, side: int) -> BattleParticipantCard:
	for child: Node in ui._flank_slots[side].get_children():
		var card := child as BattleParticipantCard
		if card != null and card.visible:
			return card
	return null
