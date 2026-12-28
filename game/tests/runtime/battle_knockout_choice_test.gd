extends RefCounted

## 了结 / 放过 the player's way (review 2026-11-12, 战斗表现层; DECISIONS「了结 / 放过」「战斗界面 · 图画」):
## in 手动, with the real buttons (mouse clicks), keys (Q / E) and pad (D-pad, A) — never a
## private function or an emitted signal. One against one: the question is told and its
## buttons pulse as the fight comes to wait on it, the focus goes to 「放过」 and the pad walks
## to 了结. One against two: a move goes on while one still stands; one passed over for another
## target can be picked again (Q / E, plates), the mark goes when he comes to, and with nobody
## left to strike his panel comes back; a target change refused says why in the strip. 自动:
## the strip's 克 / 被克 is the resolver's verdict. After a load the arena's and seals' sounds
## (BattleSounds.current) are the loaded session's. In 青石村; TEST-ONLY fixtures are marked.
const Sof := preload("res://tests/runtime/spare_or_finish_test.gd")
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const Specials := preload("res://tests/runtime/combat_specials_test.gd")
const Transaction := preload("res://tests/runtime/oldpine_save_load_transaction_test.gd")
const QUARRYMAN: StringName = &"green.npc.worker2"
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const HOST_SCENE: PackedScene = preload("res://scenes/runtime/oldpine_game_runtime_host.tscn")

var _count: int = 0
var _failures: Array[String] = []
## The helpers of spare_or_finish_test (its checks are counted with these).
var _sof := Sof.new()


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var knockout_before: int = BattlePace.after_knockout
	var manual_before: bool = BattlePace.manual_turns
	var session: WorldSessionController = Work.create_session(tree)
	await tree.process_frame
	session.set_process(false)
	session.configure_npc_ambience_random_source(SouthRoad.Still.new()) # TEST-ONLY: nobody chats or wanders
	_check(session.handoff_to(&"green.village", &"green.path6", &"green.path6", &"green.path6.snow_entry").succeeded(), "TEST-ONLY: into the village")
	await tree.physics_frame
	await tree.physics_frame
	Sof._strong(session.player_runtime().state)
	BattlePace.after_knockout = BattlePace.AfterKnockout.ASK
	await _test_alone(tree, session)
	await _test_confirm_rhythm(tree, session, &"green.npc.worker1", false)
	await _test_confirm_rhythm(tree, session, &"green.npc.oldman2", true)
	await _test_click_then_keys(tree, session)
	await _test_key_twice(tree, session)
	await _test_two(tree, session)
	await _test_auto_verdict(tree, session)
	await _test_lies_until_seen(tree, session)
	BattlePace.manual_turns = manual_before
	BattlePace.after_knockout = knockout_before
	session.free()
	await tree.process_frame
	await _test_sounds_after_load(tree)
	BattlePace.manual_turns = manual_before
	BattlePace.after_knockout = knockout_before
	_count += _sof._count
	_failures.append_array(_sof._failures)
	return {"assertions": _count, "failures": _failures}


## Review 2026-11-19 (high): one who orders moves by pressing the confirm key at a steady rhythm
## (pad A, or Enter) must not spare or finish the one who falls with the next press — the focus
## goes to 「放过」 as he falls, but neither button takes the confirm key until the question has
## been told and the feel's knockout_choice_guard_ms has passed (a mouse click is never held).
## The fight runs on its own clock with the feel on, and he falls to a real blow. After the
## guard the key works: one more press spares him.
func _test_confirm_rhythm(tree: SceneTree, session: WorldSessionController, npc_id: StringName, pad: bool) -> void:
	var pacing: PacingDefinition = GameContent.catalog().pacing()
	var feel_before: FeelDefinition = pacing.feel
	TestFeel.use()
	var npc: NpcRuntimeState = null
	for each: WorldMapController in session.world_maps():
		if npc == null:
			npc = _sof._first(each, npc_id)
	_check(npc != null, "%s standing" % npc_id)
	if npc == null:
		pacing.feel = feel_before
		return
	var map: WorldMapController = await _sof._beside(tree, session, npc)
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	npc.character_state.vitality = CharacterResourceState.new(25, 100000, 100000) # TEST-ONLY: the first blows fell him, none kills him
	BattlePace.manual_turns = true
	map.select_npc(npc.character_id)
	_check(map.attack_selected().outcome == CombatSliceInitiationResult.Outcome.COMPLETED, "the player attacks %s (手动, the feel on)" % npc.definition().display_name)
	var ui: BattlePresentationController = _ui(session)
	session.set_process(true)
	var device: String = "pad A" if pad else "Enter"
	# The confirm key every 40 frames (0.67 s at 60 fps), wherever the focus is, until he has
	# fallen and the next press has come (with the pad, on the very frame he falls: the worst case).
	var fell_at: int = -1
	var presses_after: int = 0
	for frame: int in range(1, 1800):
		await tree.process_frame
		if fell_at < 0 and coordinator.held_victims().has(npc.character_id):
			fell_at = frame
		if not coordinator.has_active_encounter() or presses_after >= 1:
			break
		if frame % 40 != 0 and not (pad and fell_at >= 0):
			continue
		if pad:
			await _pad(tree, JOY_BUTTON_A)
		else:
			await _key(tree, KEY_ENTER)
		if fell_at >= 0:
			presses_after += 1
	_check(fell_at >= 0, "%s: he really falls to the blows %s ordered" % [device, device])
	_check(presses_after == 1 and coordinator.held_victims() == [npc.character_id] and npc.life_status == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS, "%s: the press after he fell spared or finished nobody (held %s)" % [device, coordinator.held_victims()])
	var card: Plate = _plate(ui)
	_check(card != null and card.participant_id() == npc.character_id and tree.root.gui_get_focus_owner() == card.spare_button, "%s: the focus on 放过" % device)
	if card == null:
		_end_fight(coordinator) # TEST-ONLY: the fight closed, so the next part starts clean
		pacing.feel = feel_before
		session.set_process(false)
		await _settle(tree, session)
		return
	if pad:
		# A mouse click is never held back, even before the guard has passed.
		_check(not ui._confirm_ready() and _told_count(ui) == 0, "pad A: still within the guard, the question not told yet")
		_click(tree, card.spare_button)
		await tree.process_frame
		_check(not coordinator.held_victims().has(npc.character_id), "a click on 放过 within the guard: 放过")
		# The question withdrawn with the choice: not told in the closing pause.
		for _frame: int in 150:
			await tree.process_frame
		_check(_told_count(ui) == 0 and not ui._holding(), "the question is never told after the choice (told %d)" % _told_count(ui))
	else:
		# The key is taken once the question has been told and the guard has passed.
		var waited: int = 0
		while not ui._confirm_ready() and waited < 300:
			await tree.process_frame
			waited += 1
		var told: bool = false
		for line: BattleNarrationLine in ui._told:
			told = told or line.text == BattlePresentationController.CHOOSE_FIRST
		_check(ui._confirm_ready() and told and coordinator.held_victims() == [npc.character_id], "Enter: the question told and the guard passed before the key is taken (%d frames)" % waited)
		await _key(tree, KEY_ENTER)
		_check(not coordinator.held_victims().has(npc.character_id), "Enter after the guard: 放过")
	for _frame: int in 30:
		await tree.process_frame
	_check(not coordinator.has_active_encounter() and npc.life_status == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS, "%s: the fight is over, he lives" % device)
	for _frame: int in 120:
		await tree.process_frame
	session.set_process(false)
	pacing.feel = feel_before
	await _settle(tree, session)


## Two down in one room, nobody standing (TEST-ONLY: the second comes to the first one's help,
## both knocked out), the feel on, in 手动. `room` holds both. Returns [the first attacked, the
## second] (empty: the room could not be set up; the fight, if any, closed).
func _two_down(tree: SceneTree, session: WorldSessionController, room: StringName, first_id: StringName, second_id: StringName) -> Array:
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var map_of: WorldMapController = session.world_map_of(room)
	var first: NpcRuntimeState = null if map_of == null else _sof._first(map_of, first_id)
	var second: NpcRuntimeState = null if map_of == null else _sof._first(map_of, second_id)
	_check(first != null and second != null, "%s and %s standing in %s" % [first_id, second_id, room])
	if first == null or second == null:
		return []
	var map: WorldMapController = await _sof._beside(tree, session, first)
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	BattlePace.manual_turns = true
	map.select_npc(first.character_id)
	_check(map.attack_selected().outcome == CombatSliceInitiationResult.Outcome.COMPLETED, "the player attacks %s (手动, the feel on)" % first.definition().display_name)
	var joins: Array[CombatJoin] = [CombatJoin.new(second.character_id, [player.character_id] as Array[StringName])]
	coordinator.resolution().admit(session.encounter_combat_bindings(coordinator.active_encounter()), CombatTacticalExecutionResult.new(CombatTacticalExecutionResult.Outcome.APPLIED).with_joins(joins)) # TEST-ONLY: comes to the first one's help
	player.relationship.mark_lethal_target(second.character_id) # TEST-ONLY: as if the player had 攻击 them too
	await _frames(tree, 3)
	_sof._fell(coordinator, first)
	_sof._fell(coordinator, second)
	await _frames(tree, 2)
	if coordinator.held_victims().size() != 2:
		_check(false, "both down and held: %s" % [coordinator.held_victims()])
		_end_fight(coordinator)
		await _settle(tree, session)
		return []
	return [first, second]


## Review 2026-11-19 (finding of the fresh review): the first of two chosen by a click before any
## question was told — the keys must come to work for the second (asked afresh, guarded afresh),
## not stay dead for good.
func _test_click_then_keys(tree: SceneTree, session: WorldSessionController) -> void:
	var pacing: PacingDefinition = GameContent.catalog().pacing()
	var feel_before: FeelDefinition = pacing.feel
	TestFeel.use()
	var both: Array = await _two_down(tree, session, &"green.shop0_house", &"green.npc.woman1", &"green.npc.shen")
	if both.is_empty():
		pacing.feel = feel_before
		return
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	var ui: BattlePresentationController = _ui(session)
	var card: Plate = _plate(ui)
	_check(card != null and card.choice_row.visible and not ui._confirm_ready() and _told_count(ui) == 0, "the first's panel; the question not told yet")
	if card == null:
		_end_fight(coordinator)
		pacing.feel = feel_before
		await _settle(tree, session)
		return
	_click(tree, card.spare_button)
	await _frames(tree, 2)
	_check(coordinator.held_victims().size() == 1, "a click spares the first")
	var waited: int = await _until_ready(tree, ui)
	card = _plate(ui)
	_check(ui._confirm_ready() and _told_count(ui) >= 1 and card != null and coordinator.held_victims().has(card.participant_id()) and tree.root.gui_get_focus_owner() == card.spare_button, "the second asked afresh; the keys work for him (%d frames)" % waited)
	await _key(tree, KEY_ENTER)
	_check(coordinator.held_victims().is_empty(), "Enter spares the second")
	coordinator.advance_scheduler(0.0)
	await _frames(tree, 2)
	_check(not coordinator.has_active_encounter(), "nobody left: the fight is over")
	for _frame: int in 180:
		if not ui._holding():
			break
		await tree.process_frame
	pacing.feel = feel_before
	await _settle(tree, session)


## Review 2026-11-19 (finding of the fresh review): the key that spares the first of two must not
## spare the second at once (a double press, or one still pressing to order moves): after a choice
## the next one waiting is asked and guarded afresh.
func _test_key_twice(tree: SceneTree, session: WorldSessionController) -> void:
	var pacing: PacingDefinition = GameContent.catalog().pacing()
	var feel_before: FeelDefinition = pacing.feel
	TestFeel.use()
	var both: Array = await _two_down(tree, session, &"green.house0_house", &"green.npc.woman1", &"green.npc.woman2")
	if both.is_empty():
		pacing.feel = feel_before
		return
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	var ui: BattlePresentationController = _ui(session)
	var waited: int = await _until_ready(tree, ui)
	_check(ui._confirm_ready(), "the first asked; the keys work (%d frames)" % waited)
	await _key(tree, KEY_ENTER)
	_check(coordinator.held_victims().size() == 1, "Enter spares the first")
	await _key(tree, KEY_ENTER)
	_check(coordinator.held_victims().size() == 1, "Enter again at once: the second is not spared by it")
	waited = await _until_ready(tree, ui)
	_check(ui._confirm_ready() and waited >= 10, "the second asked and guarded afresh (%d frames)" % waited)
	await _key(tree, KEY_ENTER)
	_check(coordinator.held_victims().is_empty(), "then Enter spares the second")
	coordinator.advance_scheduler(0.0)
	await _frames(tree, 2)
	_check(not coordinator.has_active_encounter(), "nobody left: the fight is over")
	for _frame: int in 180:
		if not ui._holding():
			break
		await tree.process_frame
	pacing.feel = feel_before
	await _settle(tree, session)


## 打斗动作: one who comes to before the player has chosen stands on guard again, struck at like anyone and falling
## to the next blow; one to be finished lies there, however long the player takes over the move, until that blow
## has been seen, and only then does what is left of him take his place.
func _test_lies_until_seen(tree: SceneTree, session: WorldSessionController) -> void:
	var pacing: PacingDefinition = GameContent.catalog().pacing()
	var feel_before: FeelDefinition = pacing.feel
	TestFeel.use()
	var npc: NpcRuntimeState = _sof._first(session.world_map_of(&"green.village"), QUARRYMAN)
	_check(npc != null, "a 采石工 standing")
	if npc == null:
		pacing.feel = feel_before
		return
	var map: WorldMapController = await _sof._beside(tree, session, npc)
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	var weak: Callable = func() -> void: npc.character_state.vitality = CharacterResourceState.new(25, 100000, 100000) # TEST-ONLY: the next blows fell him, none kills him
	weak.call()
	BattlePace.manual_turns = true
	map.select_npc(npc.character_id)
	_check(map.attack_selected().outcome == CombatSliceInitiationResult.Outcome.COMPLETED, "the player attacks a 采石工 (手动, the feel on)")
	var ui: BattlePresentationController = _ui(session)
	var show: BattleSceneShow = ui.scene_show
	var view: WorldVoxelView = map.get_node("MapView")
	session.set_process(true)
	await _orders_until(tree, ui, func() -> bool: return show._felled.has(npc.character_id))
	var figure: Person = view.actors[npc.character_id].get_child(0)
	await _frames(tree, 90)
	_check(coordinator.held_victims() == [npc.character_id] and figure.limp > 0.9 and view._lingering.get(npc.character_id, 0.0) == INF, "he falls, and lies there to be asked about (limp %.2f)" % figure.limp)
	npc.set_revive_in_ms(100) # TEST-ONLY: he comes to now
	await _frames(tree, 120)
	_check(npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and not show._felled.has(npc.character_id) and not view._lingering.has(npc.character_id), "he comes to: nobody lying there any more")
	_check(figure.fighting and figure.limp < 0.05 and view.fall_holds.has(npc.character_id), "on his feet and on guard, his next fall waiting on its blow (limp %.2f)" % figure.limp)
	npc.character_state.vitality = CharacterResourceState.new(100000, 100000, 100000) # TEST-ONLY: he stands the next blow
	var manners: Array[StringName] = []
	await _orders_until(tree, ui, func() -> bool:
		for take: BattleDuelTake in show._takes:
			if take.you.id == npc.character_id and not manners.has(take.manner):
				manners.append(take.manner)
		return not manners.is_empty())
	_check(not manners.is_empty() and not manners.has(BattleDuelTake.FINISH), "struck at as one who stands (%s)" % [manners])
	weak.call()
	await _orders_until(tree, ui, func() -> bool: return show._felled.has(npc.character_id))
	await _until_ready(tree, ui)
	await _frames(tree, 60)
	var card: Plate = _plate(ui)
	_check(card != null and card.choice_row.visible, "down again, and asked about")
	if card == null:
		_end_fight(coordinator)
		pacing.feel = feel_before
		return
	_click(tree, card.finish_button)
	await _frames(tree, 480) # (Eight seconds over the next move.)
	_check(figure.limp > 0.9 and not coordinator.held_victims().has(npc.character_id), "了结: he lies there still as the player thinks")
	var actor: Node3D = view.actors[npc.character_id]
	var seen: Dictionary[StringName, bool] = {}
	await _orders_until(tree, ui, func() -> bool:
		var finishing: bool = show._takes.any(func(take: BattleDuelTake) -> bool: return take.manner == BattleDuelTake.FINISH)
		if finishing:
			seen[&"finished"] = true
		if npc.life_status == CharacterRuntimeLifeStatus.Value.DEAD:
			seen[&"dead"] = true
			if not seen.has(&"finished") or finishing:
				seen[&"swapped" if not is_instance_valid(actor) or not actor.visible or _remains(map, view, npc.character_id) else &"lying"] = true
		return seen.has(&"finished") and not finishing)
	_check(seen.has(&"dead") and seen.has(&"lying") and not seen.has(&"swapped"), "dead in the rules, he lies as he fell until the blow has been seen (%s)" % [seen.keys()])
	await _frames(tree, 180)
	_check(_remains(map, view, npc.character_id), "and then what is left of him lies there")
	session.set_process(false)
	pacing.feel = feel_before
	await _settle(tree, session)


## Whether what is left of `id` is drawn.
func _remains(map: WorldMapController, view: WorldVoxelView, id: StringName) -> bool:
	for corpse: CorpseState in map.corpses.corpse_states():
		if corpse.victim_character_id == id and view.objects.has(corpse.corpse_item_instance_id):
			return true
	return false


## The first move that can be pressed is, every 40 frames, until `done` (at most 30 s).
func _orders_until(tree: SceneTree, ui: BattlePresentationController, done: Callable) -> void:
	for frame: int in 1800:
		if done.call():
			return
		if frame % 40 == 0:
			var move: Button = _enabled_move(ui)
			if move != null:
				_click(tree, move)
		await tree.process_frame


## Frames until 了结 / 放过 take the confirm key (at most 300).
func _until_ready(tree: SceneTree, ui: BattlePresentationController) -> int:
	var waited: int = 0
	while not ui._confirm_ready() and waited < 300:
		await tree.process_frame
		waited += 1
	return waited


## TEST-ONLY: whoever is held let be, the fight closed (a part that could not go on).
func _end_fight(coordinator: CombatEncounterCoordinator) -> void:
	for id: StringName in coordinator.held_victims():
		coordinator.spare_downed(id)
	coordinator.advance_scheduler(0.0)


## One against one in 手动: the 采石工 falls; nobody is left to strike, every move dims — the
## strip asks for 了结 / 放过 at once and the buttons pulse, no move pressed; the focus is on
## 「放过」, the D-pad walks to 了结 and back, the moves' up leads to it; A on 放过 spares him.
func _test_alone(tree: SceneTree, session: WorldSessionController) -> void:
	var quarryman: NpcRuntimeState = _sof._first(session.world_map_of(&"green.village"), QUARRYMAN)
	var map: WorldMapController = await _sof._beside(tree, session, quarryman)
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	BattlePace.manual_turns = true
	map.select_npc(quarryman.character_id)
	_check(map.attack_selected().outcome == CombatSliceInitiationResult.Outcome.COMPLETED, "the player attacks a 采石工 (手动)")
	var ui: BattlePresentationController = _ui(session)
	await _frames(tree, 3)
	_check(ui.is_visible_in_tree() and ui.current_projection().manual and ui.current_projection().waiting, "the panel waits for the player's move")
	var move: Button = _enabled_move(ui)
	_check(move != null, "a move to press")
	if move == null:
		return
	# A real click on a move: the beat is chosen (the round would run on it).
	_click(tree, move)
	await _frames(tree, 1)
	_check(not coordinator.player_choice().is_empty(), "a click on a move chooses it")
	_sof._fell(coordinator, quarryman)
	await _frames(tree, 3)
	var card: Plate = _plate(ui)
	_check(coordinator.held_victims() == [quarryman.character_id] and card != null and card.participant_id() == quarryman.character_id and card.choice_row.visible, "he falls and is held; the right panel asks 了结 / 放过")
	if card == null:
		return
	var dimmed: bool = true
	for button: Button in ui.hud.deck.move_buttons.values():
		dimmed = dimmed and button.disabled
	_check(dimmed, "nobody to strike: every move dims")
	_check(_strip_says(ui, BattlePresentationController.CHOOSE_FIRST), "the strip asks at once, no move pressed: " + str(_strip_texts(ui)))
	_check(ui.hud._downed_pulse != null and ui.hud._downed_pulse.is_valid(), "the buttons pulse")
	_check(tree.root.gui_get_focus_owner() == card.spare_button, "the focus is on 放过: %s" % tree.root.gui_get_focus_owner())
	var first: Button = ui.hud.deck.first_move_button()
	_check(first != null and first.get_node_or_null(first.focus_neighbor_top) == card.spare_button, "up from the moves: 放过")
	await _pad(tree, JOY_BUTTON_DPAD_LEFT)
	_check(tree.root.gui_get_focus_owner() == card.finish_button, "the D-pad's left: 了结: %s" % tree.root.gui_get_focus_owner())
	await _pad(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(tree.root.gui_get_focus_owner() == card.spare_button, "right again: 放过")
	await _pad(tree, JOY_BUTTON_A)
	_check(coordinator.held_victims().is_empty(), "A: 放过")
	coordinator.advance_scheduler(0.0)
	_check(not coordinator.has_active_encounter() and quarryman.life_status == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS, "nobody else to fight: over, he lives")
	await _settle(tree, session)


## One against two in 手动 (老公公 calls 老婆婆, ES2's ask_for_help()): he falls while she stands —
## a move goes on (the fight turns it on her), no question asked. A target change the fight
## refuses says why in the strip. E to her passes him over; he comes to: the mark goes; down
## again, his panel is back. Both down: the question, Q / E reach either; 了结 her, and with
## nobody left to strike his panel and its buttons come back; 放过 ends the fight.
func _test_two(tree: SceneTree, session: WorldSessionController) -> void:
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var home: WorldMapController = session.world_map_of(&"green.house2_house")
	var man: NpcRuntimeState = _sof._first(home, &"green.npc.oldman")
	var wife: NpcRuntimeState = _sof._first(home, &"green.npc.oldwoman")
	var map: WorldMapController = await _sof._beside(tree, session, man)
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	BattlePace.manual_turns = true
	map.select_npc(man.character_id)
	_check(map.attack_selected().outcome == CombatSliceInitiationResult.Outcome.COMPLETED, "the player attacks 老公公 (手动)")
	var bindings: Array[CombatSliceCharacterBinding] = session.encounter_combat_bindings(coordinator.active_encounter())
	var chat := CombatNpcChat.new(coordinator._resident_npc, coordinator._npc_wield, coordinator._respect_of).with_villagers(coordinator._npc_wield_item, coordinator._age_of, coordinator._idle_partner)
	var called: CombatNpcChatResult = chat.beat(_sof._binding(bindings, man.character_id), [], [], Specials.Pattern.new([0, 0]), SkillImprovementEffectRegistry.new())
	_check(called != null and called.joins().size() == 1, "TEST-ONLY: ask_for_help() brings 老婆婆")
	if called == null:
		return
	coordinator.resolution().admit(bindings, CombatTacticalExecutionResult.new(CombatTacticalExecutionResult.Outcome.APPLIED).with_joins(called.joins()))
	player.relationship.mark_lethal_target(wife.character_id) # TEST-ONLY: as if the player had 攻击 her too
	var ui: BattlePresentationController = _ui(session)
	await _frames(tree, 3)
	# He falls; she stands.
	_sof._fell(coordinator, man)
	await _frames(tree, 3)
	_check(coordinator.held_victims() == [man.character_id] and wife.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE, "he is held; she stands")
	_check(not _strip_says(ui, BattlePresentationController.CHOOSE_FIRST), "someone still stands: nothing asked")
	var move: Button = _enabled_move(ui)
	_check(move != null, "the moves stay lit")
	if move != null:
		_click(tree, move)
		await _frames(tree, 1)
		_check(not coordinator.player_choice().is_empty() and not _strip_says(ui, BattlePresentationController.CHOOSE_FIRST), "a click on a move goes on (not refused for the one held)")
		var events_from: int = coordinator.active_scheduler().events().size()
		coordinator.advance_scheduler(1.0)
		var at_wife: bool = false
		for event: CombatSchedulerEvent in coordinator.active_scheduler().events().slice(events_from):
			at_wife = at_wife or (event.actor_id == player.character_id and event.target_id == wife.character_id and event.resolution != null)
		_check(at_wife and not _sof._struck(coordinator, man.character_id, events_from), "the fight turned it on her; nobody struck him")
		await _frames(tree, 2)
	# A target change the fight refuses (TEST-ONLY: the session is in a swap while the change is
	# sent): E says why where the player looks, and the panel stays.
	_check(_plate(ui).participant_id() == man.character_id, "his panel (held) on the right")
	var swap := func() -> void: session._session_swap_suspended = true
	var back := func(_result: CombatTargetResult) -> void: session._session_swap_suspended = false
	ui.target_submitting.connect(swap)
	ui.target_received.connect(back)
	await _key(tree, KEY_E)
	ui.target_submitting.disconnect(swap)
	ui.target_received.disconnect(back)
	_check(_strip_says(ui, "换目标：" + BattleFeedbackReader.target_reason(CombatTargetResult.Code.APPLICATION_BLOCKED)) and _plate(ui).participant_id() == man.character_id, "the refusal in the strip; his panel stays: " + str(_strip_texts(ui)))
	await _frames(tree, 2)
	# E: her (the fight's target already); he is passed over.
	await _key(tree, KEY_E)
	await _frames(tree, 2)
	_check(coordinator.active_encounter().current_target_for(player.character_id) == wife.character_id and _plate(ui).participant_id() == wife.character_id and ui._passed_held.has(man.character_id), "E: her, the right panel hers; he is passed over")
	# He comes to: his mark goes.
	man.set_revive_in_ms(300) # TEST-ONLY: a short call_out
	await _round(tree, ui, coordinator)
	_check(man.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and not ui._passed_held.has(man.character_id), "he comes to: his mark goes")
	_sof._fell(coordinator, man)
	await _frames(tree, 3)
	var card: Plate = _plate(ui)
	_check(card != null and card.participant_id() == man.character_id and card.choice_row.visible, "down again: his panel and its buttons")
	# She falls too while his panel still shows, nothing pressed (the focus was on the move last
	# clicked): the question, the focus on his 放过; Q / E reach either.
	_sof._fell(coordinator, wife)
	await _frames(tree, 3)
	_check(coordinator.held_victims().size() == 2 and _strip_says(ui, BattlePresentationController.CHOOSE_FIRST), "both down: the question")
	card = _plate(ui)
	_check(card != null and card.participant_id() == man.character_id and card.choice_row.visible and tree.root.gui_get_focus_owner() == card.spare_button, "his panel asks (it showed before she fell); the focus on its 放过: %s" % tree.root.gui_get_focus_owner())
	await _key(tree, KEY_E)
	await _frames(tree, 2)
	card = _plate(ui)
	_check(card != null and card.participant_id() == wife.character_id and card.choice_row.visible, "E reaches her, held: her buttons")
	await _key(tree, KEY_Q)
	await _frames(tree, 2)
	card = _plate(ui)
	_check(card != null and card.participant_id() == man.character_id and card.choice_row.visible, "Q: him again, his buttons")
	_check(coordinator.active_encounter().current_target_for(player.character_id) == wife.character_id or coordinator.active_encounter().current_target_for(player.character_id).is_empty(), "the fight's target is not changed by showing them")
	await _key(tree, KEY_E)
	await _frames(tree, 2)
	card = _plate(ui)
	_check(card != null and card.participant_id() == wife.character_id, "E: her again")
	if card == null or card.participant_id() != wife.character_id:
		return
	# 了结 her (a click), then the blows (moves clicked) until she dies.
	_click(tree, card.finish_button)
	await _frames(tree, 2)
	_check(coordinator.held_victims() == [man.character_id], "了结 her")
	for _round: int in range(40):
		if wife.life_status == CharacterRuntimeLifeStatus.Value.DEAD or not coordinator.has_active_encounter():
			break
		await _round(tree, ui, coordinator)
	_check(wife.life_status == CharacterRuntimeLifeStatus.Value.DEAD and coordinator.has_active_encounter(), "she dies; the fight waits on him")
	await _frames(tree, 3)
	card = _plate(ui)
	_check(card != null and card.participant_id() == man.character_id and card.choice_row.visible, "nobody left to strike: his panel and buttons are back (not hers, dead): %s" % (&"" if card == null else card.participant_id()))
	if card == null or card.participant_id() != man.character_id:
		return
	_click(tree, card.spare_button)
	await _frames(tree, 1)
	coordinator.advance_scheduler(0.0)
	_check(not coordinator.has_active_encounter() and man.life_status == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS, "放过 him: the fight is over, he lives")
	await _settle(tree, session)


## 自动: whole rounds run between two looks; whatever the strip says of the player's last
## beat, its 克 / 被克 is the ring the resolver read for that blow (CombatAttackCalculation.ring).
func _test_auto_verdict(tree: SceneTree, session: WorldSessionController) -> void:
	BattlePace.manual_turns = false
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var target: NpcRuntimeState = null
	for npc: NpcRuntimeState in session.world_map_of(&"green.village").resident_npcs():
		if target == null and npc.definition().definition_id == QUARRYMAN and npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE:
			target = npc
	_check(target != null, "a 采石工 standing")
	if target == null:
		return
	var map: WorldMapController = await _sof._beside(tree, session, target)
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	target.character_state.vitality = CharacterResourceState.new(50000, 50000, 50000) # TEST-ONLY: he lasts the rounds
	# TEST-ONLY: he comes on every beat (fight(): random(player's cps x 3) < his cor), so the ring has a
	# move of his to read whatever composure this world's new game rolled for the player.
	target.character_state.attributes.courage = 100
	map.select_npc(target.character_id)
	_check(map.attack_selected().outcome == CombatSliceInitiationResult.Outcome.COMPLETED, "the player attacks a 采石工 (自动)")
	var ui: BattlePresentationController = _ui(session)
	await _frames(tree, 2)
	var compared: int = 0
	var verdicts: int = 0
	for _round: int in range(90):
		if not coordinator.has_active_encounter() or (compared >= 10 and verdicts >= 3):
			break
		coordinator.advance_scheduler(1.0)
		await _frames(tree, 1)
		var shown: String = _beat_said(ui)
		var last: CombatAttackResult = _last_player_blow(coordinator, player.character_id)
		if last == null or not shown.begins_with("你出") or shown.contains("你出了"):
			continue
		compared += 1
		var ring: int = last.calculation.ring
		var expected: String = "克！" if ring > 0 else ("被克" if ring < 0 else "")
		if ring != 0:
			verdicts += 1
			_check(shown.contains(" · " + expected), "round %d: the ring said %s; the strip: %s" % [_round, expected, shown])
		else:
			_check(not shown.contains("克"), "round %d: the ring said neither; the strip: %s" % [_round, shown])
	_check(compared >= 10 and verdicts >= 3, "enough beats compared: %d (%d with a verdict)" % [compared, verdicts])
	target.character_state.vitality = CharacterResourceState.new(100, 100, 100) # TEST-ONLY
	BattlePace.after_knockout = BattlePace.AfterKnockout.FINISH
	_sof._run(coordinator)
	BattlePace.after_knockout = BattlePace.AfterKnockout.ASK
	await _settle(tree, session)


## Continue and Load build the session aside and move it into place: the sounds the arena and
## the seals cue (BattleSounds.current) are the loaded session's battle panel's; a load that
## fails keeps the current session's.
func _test_sounds_after_load(tree: SceneTree) -> void:
	var profile := GameSaveStorageProfile.isolated_test("battle-sounds-load-%d" % Time.get_ticks_usec())
	var files := Transaction.MemoryFiles.new()
	var host: OldPineGameRuntimeHost = HOST_SCENE.instantiate()
	_check(host.configure_before_start(profile, files), "a test profile")
	tree.root.add_child(host)
	await tree.process_frame
	var first: WorldSessionController = host.current_session()
	_check(BattleSounds.current == _ui(first).sounds, "a new game: its panel's sounds")
	_check(host.request_save(), "Save")
	await _frames(tree, 2)
	_check(host.last_save_result().succeeded(), "saved")
	_check(host.request_load(), "Load")
	await _frames(tree, 2)
	var loaded: WorldSessionController = host.current_session()
	_check(host.last_load_result().succeeded() and loaded != first, "loaded: another session")
	_check(BattleSounds.current != null and is_instance_valid(BattleSounds.current) and BattleSounds.current == _ui(loaded).sounds, "after the load: the loaded panel's sounds (%s)" % BattleSounds.current)
	var failing := Transaction.FailingActivationCoordinator.new(GameSaveRepository.new(profile, files))
	failing.load_replacing(loaded, host.session_slot, host.staging_slot)
	_check(BattleSounds.current == _ui(loaded).sounds, "a load that fails keeps them")
	BattleSounds.current.played.clear()
	BattleSounds.cue(BattleSounds.SEAL)
	_check(not BattleSounds.current.played.is_empty(), "a cue plays on them")
	host.get_parent().remove_child(host)
	host.free()
	await tree.process_frame


# --- Helpers ------------------------------------------------------------------------

func _ui(session: WorldSessionController) -> BattlePresentationController:
	return session.get_node("BattlePresentationLayer/BattleSurface")


## The first move the player may press now, or null.
func _enabled_move(ui: BattlePresentationController) -> Button:
	for id: StringName in ui.hud.deck.move_order():
		var button: Button = ui.hud.deck.move_buttons[id]
		if button.is_visible_in_tree() and not button.disabled:
			return button
	return null


## One round the player's way: a move clicked (when one waits), the fight advanced.
func _round(tree: SceneTree, ui: BattlePresentationController, coordinator: CombatEncounterCoordinator) -> void:
	var move: Button = _enabled_move(ui)
	if move != null:
		_click(tree, move)
		await _frames(tree, 1)
	coordinator.advance_scheduler(1.0)
	await _frames(tree, 2)


## The player's last blow resolved in the fight (an ordinary attack with its calculation).
func _last_player_blow(coordinator: CombatEncounterCoordinator, player_id: StringName) -> CombatAttackResult:
	var events: Array[CombatSchedulerEvent] = coordinator.active_scheduler().events()
	for index: int in range(events.size() - 1, -1, -1):
		var event: CombatSchedulerEvent = events[index]
		if event.actor_id != player_id or event.resolution == null:
			continue
		var forward: CombatSingleAttackExecutionResult = event.resolution.forward_result
		var ordinary: CombatOrdinaryAttackResult = null if forward == null else forward.ordinary_attack_result
		if ordinary == null or not ordinary.has_base_result:
			return null
		return ordinary.base_result
	return null


## How many times the strip told the 了结 / 放过 question among its last lines.
func _told_count(ui: BattlePresentationController) -> int:
	var count: int = 0
	for line: BattleNarrationLine in ui._told:
		if line.text == BattlePresentationController.CHOOSE_FIRST:
			count += 1
	return count


## What the report told last (it shows one line: the newest), oldest first.
func _strip_texts(ui: BattlePresentationController) -> PackedStringArray:
	var texts := PackedStringArray()
	for line: BattleNarrationLine in ui._told:
		texts.append(line.text)
	return texts


## The other's plate as this suite reads it (TEST-ONLY): who it shows, and their 了结 / 放过
## under it (`choice_row` is shown only while they are asked about).
class Plate extends RefCounted:
	var hud: BattleHud
	var spare_button: Button
	var finish_button: Button
	var choice_row: Control

	func participant_id() -> StringName:
		return hud.theirs.who.participant_id


func _plate(ui: BattlePresentationController) -> Plate:
	if ui.hud.theirs.who == null:
		return null
	var plate := Plate.new()
	plate.hud = ui.hud
	plate.spare_button = ui.hud.spare_button
	plate.finish_button = ui.hud.finish_button
	plate.choice_row = ui.hud.downed
	return plate


## What the player's last beat came to, as the round's record holds it and the beats on the
## player's plate say it when pointed at (BattleWords.beat_line()).
func _beat_said(ui: BattlePresentationController) -> String:
	var projection: BattlePresentationProjection = ui.current_projection()
	var beats: CombatRoundBeats = projection.player_beats
	if beats != null and not beats.spent.is_empty():
		var line: String = BattleWords.beat_line(beats, beats.spent.size() - 1)
		var told: String = (ui.hud.mine._tips[&"beats"] as Control).tooltip_text
		_check(line.is_empty() or told.contains(line), "the plate's beats say the last one: %s in %s" % [line, told])
		return line
	var last: CombatRoundBeats = projection.last_round_beats
	return "" if last == null or last.spent.is_empty() else BattleWords.beat_line(last, last.spent.size() - 1)


func _strip_says(ui: BattlePresentationController, text: String) -> bool:
	for shown: String in _strip_texts(ui):
		if shown.contains(text):
			return true
	return false


func _click(tree: SceneTree, button: Control) -> void:
	var click := InputEventMouseButton.new()
	click.position = button.get_global_rect().get_center()
	click.global_position = click.position
	click.button_index = MOUSE_BUTTON_LEFT
	click.button_mask = MOUSE_BUTTON_MASK_LEFT
	click.pressed = true
	tree.root.push_input(click, true)
	click.pressed = false
	click.button_mask = 0
	tree.root.push_input(click, true)


func _key(tree: SceneTree, keycode: Key) -> void:
	for pressed: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = keycode
		key.physical_keycode = keycode # As the OS sends it: the letter keys are bound by position.
		key.pressed = pressed
		Input.parse_input_event(key)
		await tree.process_frame


func _pad(tree: SceneTree, button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await tree.process_frame
	await tree.process_frame


func _frames(tree: SceneTree, count: int) -> void:
	for _frame: int in count:
		await tree.process_frame


func _settle(tree: SceneTree, session: WorldSessionController) -> void:
	_ui(session).refresh_projection()
	await _frames(tree, 2)
	_check(CombatEncounterCoordinator.take_aborted_total() == 0, "no fight aborted")


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append(label)
