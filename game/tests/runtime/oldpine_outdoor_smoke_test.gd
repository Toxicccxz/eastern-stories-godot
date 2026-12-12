extends RefCounted

const WorldCounts := preload("res://tests/support/world_counts.gd")
const HistoricalCombat := preload("res://tests/support/historical_world_combat_fixture.gd")

const SCENE_PATH: String = "res://scenes/world/oldpine/oldpine_world_session.tscn"
const MAIN_SCENE_PATH: String = (
	"res://scenes/application/application_shell.tscn"
)
const ScriptedRandomScript := preload(
	"res://tests/support/scripted_combat_random_source.gd"
)
const ControllerType := preload(
	"res://runtime/world/world_map_controller.gd"
)
const SpawnMarkerType := preload(
	"res://runtime/world/world_spawn_marker_2d.gd"
)
const CharacterBodyType := preload(
	"res://runtime/world/world_character_body_2d.gd"
)
const NpcRandomType := preload(
	"res://runtime/npcs/godot_npc_initialization_random_source.gd"
)

class MaximumCombatRandomSource extends CombatRandomSource:
	var _calls: int = 0

	func next_below(exclusive_upper_bound: int) -> int:
		_calls += 1
		return exclusive_upper_bound - 1 if exclusive_upper_bound > 0 else -1

	func call_count() -> int:
		return _calls

var _assertion_count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_random_boundaries()
	_test_main_scene_configuration()
	await _test_scene_spawn_and_authored_data(tree)
	await _test_projection_authority_and_committed_status(tree)
	await _test_zone_movement_and_same_location(tree)
	await _test_selection_inspect_attack_and_no_aggression(tree)
	await _test_blocked_death_remains_partial(tree)
	await _test_source_player_cloth_death(tree)
	await _test_lifecycle_death_corpse_and_continued_map(tree)
	await _test_fresh_scene_reset_boundary(tree)
	return {
		"assertions": _assertion_count,
		"failures": _failures.duplicate(),
	}


func _test_random_boundaries() -> void:
	var left: NpcRandomType = (
		NpcRandomType.new(12345, true)
	)
	var right: NpcRandomType = (
		NpcRandomType.new(12345, true)
	)
	for bound: int in [1, 4, 21, 30]:
		var draw: int = left.next_below(bound)
		_assert_eq(draw, right.next_below(bound), "equal NPC seeds preserve deterministic stream")
		_assert_true(draw >= 0 and draw < bound, "NPC RNG honors exclusive bound")
	_assert_eq(left.next_below(0), -1, "NPC RNG rejects zero bound")
	_assert_eq(left.next_below(-1), -1, "NPC RNG rejects negative bound")
	_assert_true(
		left.get_script() != GodotCombatRandomSource.new(12345, true).get_script(),
		"NPC initialization and combat RNG adapters have distinct types",
	)


func _test_main_scene_configuration() -> void:
	var configured: String = String(
		ProjectSettings.get_setting("application/run/main_scene", "")
	)
	if configured.begins_with("uid://"):
		configured = ResourceUID.get_id_path(ResourceUID.text_to_id(configured))
	_assert_eq(
		configured,
		MAIN_SCENE_PATH,
		"ApplicationShell is the persisted development main scene",
	)


func _test_scene_spawn_and_authored_data(tree: SceneTree) -> void:
	var controller: ControllerType = _instantiate_scene(tree)
	_assert_true(controller != null, "Old Pine scene loads and instantiates")
	if controller == null:
		return
	await tree.physics_frame
	_assert_true(controller.player_runtime() != null, "world player runtime initializes")
	_assert_eq(controller.npc_runtimes().size(), WorldCounts.of("map_npcs", "oldpine.outdoor"), "forest map initializes three scouts, Tall, Fat and the remainder's 14 (five summoned absent; the keep's hall and its four are their own map since the remap)")
	_assert_eq(controller.session.world_map_of(OldPineWorldDefinitions.GORGE_MAP_ID).npc_runtimes().size(), 5, "gorge map initializes the five lake serpents")
	_assert_eq(controller.session.world_npcs().size(), WorldCounts.number("technical_npcs"), "the forest's, the keep hall's four, six butterflies, five serpents, 黑衣人, 金银花蛇 and the 黑衣道士 off the stage initialize across the Old Pine maps")
	_assert_eq(controller.map_character_state().ordered_active_characters().size(), 14, "forest map-local collection owns its 14 present NPCs (the keep's hall is its own map since the remap)")
	_assert_true(not HistoricalCombat.cadence_running(controller), "passive authored bandits do not autostart cadence")
	_assert_true(controller.find_children("ResetButton", "Button", true, false).is_empty(), "persisted Old Pine hierarchy excludes obsolete Reset control")
	_assert_true(controller.session.shared_ui() != null, "world HUD initializes")
	# The world edge and forest obstacles are terrain tiles now, not StaticBody2D shapes.
	# The slope's south end is a way on since 路乙 (DECISIONS「老松岭南坡」): the pines close its sides, and the map's edge beyond the way down.
	_assert_true(not TerrainProbe.blocks_at(controller, Vector2(450.0, 1112.0)) and TerrainProbe.blocks_at(controller, Vector2(300.0, 1112.0)) and TerrainProbe.blocks_at(controller, Vector2(700.0, 1112.0)), "the slope runs on south between the pines")
	_assert_true(TerrainProbe.blocks_at(controller, Vector2(450.0, 1260.0)), "the pines close the map beyond the way down to the south slope")
	_assert_true(controller.player_body.test_move(Transform2D(0.0, Vector2(450.0, 1112.0)), Vector2(-200.0, 0.0)), "the pines physically bound the slope's west side")
	_assert_eq(TerrainProbe.terrain_at(controller, Vector2(-100.0, -200.0)), "forest", "forest obstacle is drawn between the approach and the clearing")
	_assert_true(controller.player_body.test_move(Transform2D(0.0, Vector2(60.0, 400.0)), Vector2(-150.0, 0.0)), "forest obstacle physically bounds the clearing's west edge")
	# The 2D camera follows the player until the map's voxel view, a frame later, takes over.
	var voxel_view: WorldVoxelView = controller.get_node_or_null("MapView") as WorldVoxelView
	_assert_true((controller.get_node("Characters/Player/Camera2D") as Camera2D).enabled != (voxel_view != null and voxel_view._active), "player Camera2D is active unless the voxel view took over")
	for zone_name: String in ["CentralClearingZone", "SlopeZone", "NorthApproachZone", "EastBridgeZone"]:
		var zone: Area2D = controller.get_node_or_null("Zones/%s" % zone_name) as Area2D
		_assert_true(zone != null, "%s persists" % zone_name)
		_assert_true(zone.get_node_or_null("CollisionShape2D") is CollisionShape2D, "%s has persistent collision" % zone_name)
		_assert_eq(zone.get_signal_connection_list("body_entered").size(), 1, "%s has one persistent adapter signal" % zone_name)
	var spawn: NpcSpawnDefinition = TestContent.spawn(TestContent.SPATH1_BANDIT_SPAWN_ID)
	var point_ids: Array[StringName] = spawn.spawn_point_ids()
	var marker_names: Array[String] = ["Spath1Bandit01", "Spath1Bandit02", "Spath1Bandit03"]
	var npcs: Array[NpcRuntimeState] = controller.npc_runtimes()
	var item_ids: Array[StringName] = []
	for index: int in range(3):
		var marker: SpawnMarkerType = controller.get_node(
			"SpawnPoints/%s" % marker_names[index]
		) as SpawnMarkerType
		_assert_eq(marker.spawn_point_id, point_ids[index], "ordered spawn ID resolves to exact persistent marker")
		_assert_eq(npcs[index].spawn_point_id, point_ids[index], "runtime spawn order matches definition order")
		_assert_eq(OldPineTestMap.bodies(controller, ["Bandit01", "Bandit02", "Bandit03"])[index].global_position, marker.global_position, "bandit body starts at authored Marker2D")
		_assert_eq(npcs[index].definition_id, TestContent.BANDIT_NPC_ID, "visible bandit resolves exact authored definition")
		_assert_eq(npcs[index].definition().display_name, "土匪探哨", "authored display name has no arena identity leak")
		_assert_eq(npcs[index].age, 19, "world runtime retains authored age")
		_assert_eq(npcs[index].character_state.gender, CharacterState.GENDER_MALE, "world runtime retains authored gender")
		_assert_eq(npcs[index].loadout_items().size(), 2, "each bandit owns sword and silver instance")
		for item: ItemInstance in npcs[index].loadout_items():
			_assert_false(item_ids.has(item.item_instance_id), "each bandit item instance ID is unique")
			item_ids.append(item.item_instance_id)
		_assert_eq(OldPineTestMap.bodies(controller, ["Bandit01", "Bandit02", "Bandit03"])[index].get_signal_connection_list("selection_requested").size(), 1, "each bandit selection signal persists once")
	var description: String = npcs[0].definition().description
	_assert_eq(description, "这人满脸匪气，一付百无聊赖的模样，令人望而生厌。\n", "inspect description is exact bandit.c authored text")
	_assert_true(controller.npc_random_source() != controller.combat_random_source(), "NPC initialization and combat use distinct RNG instances")
	_assert_eq(controller.player_runtime().world_location().zone_id, OldPineWorldDefinitions.CENTRAL_CLEARING_ZONE_ID, "player logical start is central clearing")
	_assert_eq(controller.player_body.global_position, (controller.get_node("SpawnPoints/PlayerStart") as Marker2D).global_position, "player physical start comes from Marker2D")
	controller.queue_free()
	await tree.process_frame


func _test_projection_authority_and_committed_status(tree: SceneTree) -> void:
	var controller: ControllerType = _instantiate_scene(tree)
	await tree.physics_frame
	var participants: Array[CombatSliceCharacterBinding] = controller.combat_lifecycle.build_participants()
	_assert_eq(participants.size(), 15, "current projection contains player plus the forest map's 14 live NPCs (the keep's hall is its own map since the remap)")
	var player_binding: CombatSliceCharacterBinding = participants[0]
	var player: WorldPlayerRuntimeState = controller.player_runtime()
	_assert_true(player_binding.state == player.state, "player projection aliases live CharacterState")
	_assert_true(player_binding.relationship == player.relationship, "player projection aliases live relationship")
	_assert_true(player_binding.busy == player.busy, "player projection aliases live busy state")
	_assert_true(player_binding.armor == player.armor, "player projection aliases live ArmorState")
	for index: int in range(3):
		var npc: NpcRuntimeState = controller.npc_runtimes()[index]
		var binding: CombatSliceCharacterBinding = participants[index + 1]
		_assert_true(binding.state == npc.character_state, "NPC projection aliases live CharacterState")
		_assert_true(binding.relationship == npc.relationship, "NPC projection aliases live relationship")
		_assert_true(binding.busy == npc.busy, "NPC projection aliases live busy state")
		_assert_true(binding.armor == npc.armor, "NPC projection aliases live ArmorState")
		var primary: EquippedWeaponRef = npc.character_state.equipment.primary_weapon()
		_assert_true(binding.content.is_verified_primary(primary), "bandit content verifies current equipped short sword")
		_assert_eq(binding.content.projected_apply_damage(primary), TestContent.item(TestContent.SHORT_SWORD_ITEM_ID).weapon_damage, "bandit projection uses authored short-sword damage")
	var unequipped_npc: NpcRuntimeState = controller.npc_runtimes()[2]
	var removed_primary: EquippedWeaponRef = unequipped_npc.character_state.equipment.primary_weapon()
	_assert_true(unequipped_npc.character_state.equipment.unwield(removed_primary.instance_id).succeeded, "fixture unwields current bandit short sword")
	var unequipped_projection: Array[CombatSliceCharacterBinding] = controller.combat_lifecycle.build_participants()
	var unequipped_binding: CombatSliceCharacterBinding = unequipped_projection[3]
	_assert_true(unequipped_npc.character_state.equipment.primary_weapon() == null, "live EquipmentState owns the unwield result")
	_assert_false(unequipped_binding.content.is_verified_primary(unequipped_npc.character_state.equipment.primary_weapon()), "authored definition cannot override missing live primary equipment")
	_assert_eq(unequipped_binding.content.projected_apply_damage(unequipped_npc.character_state.equipment.primary_weapon()), 0, "unwielded bandit injects no short-sword apply damage")
	var original_player_location: StringName = player_binding.location_id
	controller.player_body.set_world_location(controller.resolve_location(
		OldPineWorldDefinitions.SLOPE_ZONE_ID, OldPineWorldDefinitions.SLOPE_ZONE_ID,
	))
	var refreshed: Array[CombatSliceCharacterBinding] = controller.combat_lifecycle.build_participants()
	_assert_eq(player_binding.location_id, original_player_location, "old projection is an ephemeral snapshot")
	_assert_eq(refreshed[0].location_id, OldPineWorldDefinitions.SLOPE_ZONE_ID, "fresh projection reads current world location")
	player.state.vitality.current = -1
	_assert_eq(player.state.life_threshold(), CharacterState.LifeThreshold.UNCONSCIOUS, "resource threshold evidence is unconscious")
	_assert_eq(player.life_status, CharacterRuntimeLifeStatus.Value.ACTIVE, "threshold evidence does not commit world status")
	var move_start: Vector2 = controller.player_body.position
	MapRoute.press_action(controller.player_body, &"move_right")
	controller.player_body._physics_process(1.0 / 30.0)
	MapPlaces.release()
	_assert_true(controller.player_body.position != move_start, "committed ACTIVE status still governs movement")
	player.set_life_status(CharacterRuntimeLifeStatus.Value.UNCONSCIOUS)
	move_start = controller.player_body.position
	MapRoute.press_action(controller.player_body, &"move_right")
	controller.player_body._physics_process(1.0 / 30.0)
	MapPlaces.release()
	_assert_eq(controller.player_body.position, move_start, "committed non-ACTIVE status blocks movement")
	var victim: NpcRuntimeState = controller.npc_runtimes()[0]
	# BF3: chard.c copies stored query_weight/query_max_encumbrance. A raw
	# strength edit alone does not mutate feature/move.c's stored body fields.
	var expected_body_weight: int = victim.body_weight
	var expected_capacity: int = victim.maximum_encumbrance
	victim.character_state.attributes.strength = 30
	OldPineTestMap.body(controller, "Bandit01").set_world_location(controller.resolve_location(
		OldPineWorldDefinitions.NORTH_APPROACH_ZONE_ID, OldPineWorldDefinitions.NORTH_APPROACH_ZONE_ID,
	))
	participants = controller.combat_lifecycle.build_participants()
	var victim_binding: CombatSliceCharacterBinding = participants[1]
	var destination: InventoryTransferDestination = controller.combat_lifecycle._world_destination_for(victim.character_id)
	var context: DeathContext = controller.combat_lifecycle._death_context_for(victim_binding, player_binding, destination)
	_assert_eq(context.victim_display_name, "土匪探哨", "death context uses authored bandit display name")
	_assert_eq(context.victim_gender, CharacterState.GENDER_MALE, "death context uses current gender")
	_assert_eq(context.victim_age, 19, "death context uses authored age")
	_assert_eq(context.victim_body_own_weight, expected_body_weight, "death context copies established NPC body weight")
	_assert_eq(context.victim_maximum_encumbrance, expected_capacity, "death context copies established NPC capacity")
	_assert_true(context.victim_owner.equipment_state == victim.character_state.equipment, "death context aliases current EquipmentState")
	_assert_true(context.victim_owner.armor_state == victim.armor, "death context aliases current ArmorState")
	_assert_eq(context.victim_environment.endpoint.endpoint_id, OldPineWorldDefinitions.NORTH_APPROACH_ZONE_ID, "death context reads current logical world destination")
	var mismatched_context: DeathContext = DeathContext.new(
		victim.character_id,
		false,
		false,
		destination,
		ItemLifecycleOwnerContext.new(victim.character_id, EquipmentState.new(), victim.armor),
		"土匪探哨",
		CharacterState.GENDER_MALE,
		19,
		CharacterDerivedValues.human_weight(30),
		CharacterDerivedValues.maximum_encumbrance(30),
	)
	var rejected: CombatSliceDeathExecutionResult = CombatSliceDeathAdapter.new().execute(
		victim_binding,
		player_binding,
		controller.inventory_state(),
		controller.stack_collection(),
		&"audit.mismatched-corpse",
		destination,
		[],
		DeathRewearPolicyRegistry.new(),
		mismatched_context,
	)
	_assert_true(rejected.death_inventory_result == null, "world death override rejects a shadow EquipmentState authority")
	_assert_false(controller.inventory_state().is_registered(&"audit.mismatched-corpse"), "rejected death override mutates no inventory")
	controller.queue_free()
	await tree.process_frame


func _test_zone_movement_and_same_location(tree: SceneTree) -> void:
	var controller: ControllerType = _instantiate_scene(tree)
	await tree.physics_frame
	var state: CharacterState = controller.player_runtime().state
	var vitality_before: Array[int] = [state.vitality.current, state.vitality.effective, state.vitality.maximum]
	var start_position: Vector2 = controller.player_body.position
	# The bandit slope (spath1) lies south of the clearing, as clearing.c and spath1.c describe it
	# (DECISIONS「老松林按原文方位排布」).
	controller.player_body.position = Vector2(450.0, 585.0)
	await tree.physics_frame
	for _frame: int in range(12):
		MapRoute.press_action(controller.player_body, &"move_down")
		await tree.physics_frame
	MapPlaces.release()
	await tree.physics_frame
	_assert_true(controller.player_body.position != start_position, "CharacterBody2D moves continuously through physical space")
	_assert_eq(controller.player_runtime().world_location().zone_id, OldPineWorldDefinitions.SLOPE_ZONE_ID, "Area2D transition updates typed logical zone")
	_assert_eq(controller.player_runtime().world_location().combat_location_id, OldPineWorldDefinitions.SLOPE_ZONE_ID, "zone supplies stable combat location ID")
	_assert_true(controller.player_runtime().state == state, "zone transition never replaces CharacterState authority")
	_assert_eq([state.vitality.current, state.vitality.effective, state.vitality.maximum], vitality_before, "zone transition does not mutate CharacterState resources")
	var target: NpcRuntimeState = controller.npc_runtimes()[1]
	_assert_true(controller.player_runtime().world_location().shares_combat_location(target.world_location()), "player and bandit share combat location in the slope")
	controller.player_body.set_world_location(controller.resolve_location(
		OldPineWorldDefinitions.CENTRAL_CLEARING_ZONE_ID, OldPineWorldDefinitions.CENTRAL_CLEARING_ZONE_ID,
	))
	_assert_false(controller.player_runtime().world_location().shares_combat_location(target.world_location()), "logical zone change makes same-location false without distance comparison")
	controller.player_body.set_world_location(controller.resolve_location(
		OldPineWorldDefinitions.SLOPE_ZONE_ID, OldPineWorldDefinitions.SLOPE_ZONE_ID,
	))
	_assert_eq(controller.player_runtime().world_location().zone_id, OldPineWorldDefinitions.SLOPE_ZONE_ID, "typed logical location changes central to slope")
	controller.player_body.set_world_location(controller.resolve_location(
		OldPineWorldDefinitions.CENTRAL_CLEARING_ZONE_ID, OldPineWorldDefinitions.CENTRAL_CLEARING_ZONE_ID,
	))
	_assert_eq(controller.player_runtime().world_location().zone_id, OldPineWorldDefinitions.CENTRAL_CLEARING_ZONE_ID, "typed logical location changes slope to central")
	# West out of the clearing along the path from Snow, then off it until the pines stop the walk.
	controller.player_body.position = Vector2(100.0, 262.0)
	await tree.physics_frame
	_assert_true(await MapRoute.drive(tree, controller, controller.player_body, Vector2(-250.0, 0.0)), "the path leads west out of the clearing")
	MapRoute.press_action(controller.player_body, &"move_left")
	var last_x: float = INF
	for _step: int in range(1200):
		controller.player_body._physics_process(1.0 / 60.0)
		if is_equal_approx(controller.player_body.position.x, last_x):
			break
		last_x = controller.player_body.position.x
	MapPlaces.release()
	_assert_true(controller.player_body.position.x < 0.0, "player walks west out of the clearing through the continuous map")
	# The path turns north there; the pines beside it hold the body.
	var west_side: Array[String] = []
	for dy: float in [-16.0, 0.0, 16.0]:
		west_side.append(TerrainProbe.terrain_at(controller, controller.player_body.position + Vector2(-25.0, dy)))
	_assert_true(west_side.has("forest"), "the forest edge west of npath stops the walk (x=%s, %s)" % [controller.player_body.position.x, west_side])
	_assert_true(controller.player_body.test_move(controller.player_body.global_transform, Vector2(-32, 0)), "the forest edge keeps holding")
	controller.queue_free()
	await tree.process_frame


func _test_selection_inspect_attack_and_no_aggression(tree: SceneTree) -> void:
	var controller: ControllerType = _instantiate_scene(tree)
	await tree.physics_frame
	var scripted: ScriptedCombatRandomSource = ScriptedRandomScript.new([0, 0, 0])
	controller.session.configure_combat_random_source(scripted)
	for _frame: int in range(4):
		await tree.process_frame
	_assert_true(HistoricalCombat.tick(controller).is_empty(), "NPCs outside player presence execute no automatic aggression")
	_assert_eq(scripted.call_count(), 0, "three idle NPCs consume zero combat RNG")
	for npc: NpcRuntimeState in controller.npc_runtimes():
		_assert_false(npc.relationship.is_fighting(), "out-of-range bandit remains out of combat before explicit Attack")
	var bandit2: NpcRuntimeState = controller.npc_runtimes()[1]
	# Staged across the slope (x 192..704), south of the clearing.
	controller.player_body.global_position = Vector2(250.0, 750.0)
	OldPineTestMap.body(controller, "Bandit01").global_position = Vector2(400.0, 750.0)
	OldPineTestMap.body(controller, "Bandit02").global_position = Vector2(500.0, 750.0)
	OldPineTestMap.body(controller, "Bandit03").global_position = Vector2(600.0, 750.0)
	var camera: Camera2D = controller.get_node("Characters/Player/Camera2D") as Camera2D
	camera.enabled = true
	camera.make_current()
	camera.reset_smoothing()
	await tree.physics_frame
	await tree.physics_frame
	# A click selects nothing (owner, 2026-10-11): the HUD's nearby groups select.
	await _click_body_through_viewport(OldPineTestMap.body(controller, "Bandit01"), tree)
	_assert_true(controller.selected_character_id() != controller.npc_runtimes()[0].character_id, "real picking selects nothing")
	await _click_body_through_viewport(OldPineTestMap.body(controller, "Bandit03"), tree)
	_assert_true(controller.selected_character_id() != controller.npc_runtimes()[2].character_id, "a second click selects nothing either")
	_assert_true(controller.select_npc(bandit2.character_id), "a nearby group's button selects its NPC")
	_assert_eq(controller.selected_character_id(), bandit2.character_id, "the selection is the exact second CharacterId")
	_assert_eq(controller.session.shared_ui().selected_target_text(), "土匪探哨", "HUD follows the current stable target")
	_assert_true(controller.inspect_selected(), "Inspect accepts selected live bandit")
	_assert_true(controller.session.shared_ui().inspection_display().contains("土匪探哨"), "Inspect shows authored name")
	_assert_true(controller.session.shared_ui().inspection_display().contains("满脸匪气"), "Inspect shows authored long description")
	_assert_eq(scripted.call_count(), 0, "Inspect consumes no combat RNG")
	for npc: NpcRuntimeState in controller.npc_runtimes():
		_assert_false(npc.relationship.is_fighting(), "Inspect mutates no combat relationship")
	controller.player_body.set_world_location(controller.resolve_location(
		OldPineWorldDefinitions.SLOPE_ZONE_ID, OldPineWorldDefinitions.SLOPE_ZONE_ID,
	))
	# TEST-ONLY: the cadence fixture's fight is bandit 2 alone (进门一起上 would bring bandits 1 and 3).
	var aside: Array[NpcRuntimeState] = OldPineTestMap.stand_aside(controller, OldPineWorldDefinitions.SLOPE_ZONE_ID, [bandit2.character_id])
	var initiation: CombatSliceInitiationResult = controller.attack_selected()
	_assert_eq(initiation.outcome, CombatSliceInitiationResult.Outcome.COMPLETED, "explicit Attack delegates to closed lethal initiation")
	_assert_true(controller.player_runtime().relationship.has_lethal_target(bandit2.character_id), "player lethal relation targets selected bandit only")
	_assert_true(bandit2.relationship.has_lethal_target(controller.player_runtime().character_id), "selected bandit gains reciprocal lethal relation")
	_assert_false(controller.npc_runtimes()[0].relationship.is_fighting(), "bandit 1 remains idle")
	_assert_false(controller.npc_runtimes()[2].relationship.is_fighting(), "bandit 3 remains idle")
	_assert_eq(scripted.call_count(), 0, "Attack initiation executes no combat opportunity RNG")
	_assert_false(not HistoricalCombat.cadence_running(controller), "successful explicit Attack starts one map cadence timer")
	HistoricalCombat.set_running(controller, true)
	var repeated: CombatSliceInitiationResult = controller.attack_selected()
	_assert_eq(repeated.outcome, CombatSliceInitiationResult.Outcome.COMPLETED, "repeated Attack remains idempotently accepted")
	_assert_eq(controller.player_runtime().relationship.opponent_ids().size(), 1, "repeated Attack does not duplicate player opponent")
	_assert_eq(bandit2.relationship.opponent_ids().size(), 1, "repeated Attack does not duplicate NPC opponent")
	controller.player_body.set_world_location(controller.resolve_location(
		OldPineWorldDefinitions.CENTRAL_CLEARING_ZONE_ID, OldPineWorldDefinitions.CENTRAL_CLEARING_ZONE_ID,
	))
	var cleanup_results: Array[CombatSliceOpportunityResult] = HistoricalCombat.tick(controller)
	_assert_eq(cleanup_results.size(), 2, "both fighting sides receive one cleanup opportunity after zone exit")
	_assert_false(controller.player_runtime().relationship.has_opponent(bandit2.character_id), "closed availability removes player opponent after zone exit")
	_assert_false(bandit2.relationship.has_opponent(controller.player_runtime().character_id), "closed availability removes reciprocal opponent after zone exit")
	_assert_true(controller.player_runtime().relationship.has_lethal_target(bandit2.character_id), "zone cleanup preserves player lethal marker")
	_assert_true(bandit2.relationship.has_lethal_target(controller.player_runtime().character_id), "zone cleanup preserves reciprocal lethal marker")
	_assert_eq(scripted.call_count(), 0, "different-location cleanup consumes zero combat RNG")
	controller.player_body.set_world_location(controller.resolve_location(
		OldPineWorldDefinitions.SLOPE_ZONE_ID, OldPineWorldDefinitions.SLOPE_ZONE_ID,
	))
	_assert_false(controller.player_runtime().relationship.is_fighting(), "returning to same zone does not invent combat restart")
	HistoricalCombat.set_running(controller, false)
	OldPineTestMap.rejoin(aside)
	controller.queue_free()
	await tree.process_frame


func _test_blocked_death_remains_partial(tree: SceneTree) -> void:
	var controller: ControllerType = _instantiate_scene(tree)
	await tree.physics_frame
	var victim: NpcRuntimeState = controller.npc_runtimes()[1]
	controller.player_body.set_world_location(controller.resolve_location(
		OldPineWorldDefinitions.SLOPE_ZONE_ID, OldPineWorldDefinitions.SLOPE_ZONE_ID,
	))
	controller.select_npc(victim.character_id)
	# TEST-ONLY: the partial-death fight is bandit 2 alone (进门一起上 would bring the slope's others).
	var aside: Array[NpcRuntimeState] = OldPineTestMap.stand_aside(controller, OldPineWorldDefinitions.SLOPE_ZONE_ID, [victim.character_id])
	controller.attack_selected()
	HistoricalCombat.set_running(controller, false)
	var unknown_item: ItemInstance = ItemInstance.new(&"audit.unknown-item", &"audit.unknown-definition")
	_assert_true(controller.inventory_state().register_item(unknown_item, 1), "partial-death fixture registers unknown direct item")
	var victim_destination: InventoryTransferDestination = InventoryTransferDestination.new(
		ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, victim.character_id),
		true,
		true,
		victim.maximum_encumbrance,
	)
	_assert_true(InventoryTransferService.new().transfer(controller.inventory_state(), unknown_item.item_instance_id, victim_destination).succeeded, "partial-death fixture places unknown item in victim inventory")
	controller.player_runtime().busy.start_busy(1)
	victim.character_state.vitality.current = -1
	victim.character_state.vitality.effective = -1
	HistoricalCombat.tick(controller)
	var lifecycles: Array[CombatSliceLifecycleResult] = controller.last_lifecycle_results()
	_assert_eq(lifecycles.size(), 1, "blocked death produces one lifecycle result")
	if not lifecycles.is_empty():
		_assert_eq(lifecycles[0].outcome, CombatSliceLifecycleResult.Outcome.DEATH_INVENTORY_BLOCKED, "uncovered direct item blocks death inventory")
		_assert_eq(lifecycles[0].death_inventory_result.outcome, DeathInventoryResult.Outcome.INVALID_ITEM_FACTS, "uncovered direct item retains strict fact validation")
	_assert_eq(victim.life_status, CharacterRuntimeLifeStatus.Value.ACTIVE, "blocked death does not commit world DEAD")
	_assert_true(victim.exists_in_map, "blocked death does not commit world nonexistence")
	_assert_true(OldPineTestMap.body(controller, "Bandit02").visible, "blocked death keeps NPC body visible")
	_assert_true(OldPineTestMap.body(controller, "Bandit02").input_pickable, "blocked death keeps NPC body pickable")
	_assert_true(controller.lifecycle_is_pending(), "blocked death raises the closed scene-level lifecycle gate")
	var corpse_count: int = controller.corpse_states().size()
	_assert_true(HistoricalCombat.tick(controller).is_empty(), "blocked lifecycle character is not restarted from the beginning")
	_assert_eq(controller.corpse_states().size(), corpse_count, "blocked lifecycle retry gate prevents duplicate corpse creation")
	OldPineTestMap.rejoin(aside)
	controller.queue_free()
	await tree.process_frame


func _test_source_player_cloth_death(tree: SceneTree) -> void:
	var session: WorldSessionController = (load(SCENE_PATH) as PackedScene).instantiate()
	_assert_true(session.configure_source_entry("凌雪", CharacterState.GENDER_FEMALE), "death regression selects real source entry composition")
	session.deterministic_npc_seed = true
	session.deterministic_combat_seed = true
	session.deterministic_world_interaction_seed = true
	tree.root.add_child(session)
	session.set_process(false) # Integration fixture drives scheduler synchronously.
	_assert_eq(session.bootstrap_mode(), WorldSessionController.BootstrapMode.SOURCE_ENTRY, "death regression uses SOURCE_ENTRY, not technical inventory")
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var inventory: InventoryState = session.inventory_state()
	var index: WorldItemInstanceIndex = session.item_instance_index()
	var owner := ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, player.character_id)
	var children: Array[StringName] = inventory.direct_children(owner)
	_assert_eq(children.size(), 1, "source Player starts with exactly one direct cloth item")
	if children.size() != 1:
		session.free()
		return
	var cloth_id: StringName = children[0]
	_assert_eq(index.resolve(cloth_id).item_definition_id, TestContent.CLOTH_ITEM_ID, "birth item has exact source cloth definition")
	_assert_eq(player.armor.item_instance_id_in_slot(&"cloth"), cloth_id, "source cloth is live worn before death")
	_assert_true(TestContent.item(TestContent.CLOTH_ITEM_ID).armor_definition() != null, "source cloth armor comes from the shared catalog")
	var map: WorldMapController = session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID)
	var facts: Array[DeathItemFacts] = map.combat_lifecycle._death_item_facts_for(player.character_id)
	_assert_eq(facts.size(), 1, "production death projection covers exact source inventory")
	if facts.size() != 1:
		session.free()
		return
	_assert_eq(facts[0].item_instance_id, cloth_id, "production fact retains exact live cloth instance ID")
	_assert_eq(facts[0].item_definition_id, &"es2:obj/cloth", "production fact retains cloth definition ID")
	_assert_true(facts[0].has_aligned_armor_definition(), "worn source cloth receives aligned armor facts")
	var armor: ArmorDefinition = facts[0].armor_definition
	_assert_true(armor != null, "production cloth armor fact is non-null")
	if armor != null:
		_assert_eq(armor.item_definition_id, facts[0].item_definition_id, "cloth armor definition aligns with item")
		_assert_eq(armor.armor_type, &"cloth", "cloth armor type matches live slot")
		_assert_eq(armor.numeric_modifiers.armor, 1, "cloth preserves authored armor plus one")
	_test_existing_oldpine_death_facts(map, index)

	# Typed integration setup, not physical-route or live acceptance evidence.
	var portal: PortalDefinition = GameContent.catalog().portal(SnowOldPineConnectionDefinitions.SOUTH_PORTAL_ID)
	_assert_true(session.handoff_to(portal.destination_map_id, portal.destination_zone_id, portal.destination_zone_id, portal.destination_spawn_point_id).succeeded(), "source Session enters production death host")
	var npc: NpcRuntimeState = map.npc_runtimes()[0]
	_assert_true(npc.set_world_location(player.world_location()), "death fixture aligns encounter participants")
	_assert_true(map.select_npc(npc.character_id), "death fixture selects production opponent")
	_assert_eq(map.attack_selected().outcome, CombatSliceInitiationResult.Outcome.COMPLETED, "production lethal encounter starts")
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	var encounter: CombatEncounter = coordinator.active_encounter()
	_assert_true(encounter != null, "Session owns actual encounter before source Player death")
	if encounter == null:
		session.free()
		return
	var items_before: Array[StringName] = inventory.registered_item_ids()
	player.state.vitality.current = -1
	player.state.vitality.effective = -1
	coordinator.advance_scheduler(100)
	var lifecycles: Array[CombatSliceLifecycleResult] = map.last_lifecycle_results()
	_assert_eq(lifecycles.size(), 1, "source Player death runs production lifecycle once")
	if not lifecycles.is_empty():
		_assert_eq(lifecycles[0].outcome, CombatSliceLifecycleResult.Outcome.DEATH_COMPLETE, "source Player death completes instead of DEATH_INVENTORY_BLOCKED")
		var death: DeathInventoryResult = lifecycles[0].death_inventory_result
		_assert_true(death != null, "normal Player death retains inventory result")
		if death != null:
			_assert_eq(death.outcome, DeathInventoryResult.Outcome.COMPLETED, "source cloth no longer causes INVALID_ITEM_FACTS")
			_assert_eq(death.branch, DeathInventoryResult.Branch.NORMAL, "source Player uses existing normal death branch")
			_assert_eq(death.rewear_results.size(), 1, "cloth gets one generic rewear result")
			if not death.rewear_results.is_empty():
				_assert_eq(death.rewear_results[0].outcome, DeathRewearResult.Outcome.WORN_ON_CORPSE, "generic source cloth rewear succeeds on corpse")
	_assert_eq(player.life_status, CharacterRuntimeLifeStatus.Value.DEAD, "source Player commits world DEAD")
	_assert_eq(encounter.phase, CombatEncounterLifecycle.Value.COMPLETED, "source cloth death does not stick encounter in RESOLVING")
	_assert_true(encounter.terminal_result != null and encounter.terminal_result.kind == CombatEncounterResultKind.Value.DEFEAT, "normal terminal Player defeat is published")
	_assert_false(coordinator.has_active_encounter(), "successful source Player death releases active encounter")
	_assert_eq(map.corpse_states().size(), 1, "source Player creates exactly one corpse")
	if map.corpse_states().size() == 1:
		var corpse: CorpseState = map.corpse_states()[0]
		var corpse_owner := ContainmentEndpoint.new(ContainmentEndpoint.Kind.ITEM, corpse.corpse_item_instance_id)
		_assert_eq(corpse.victim_character_id, player.character_id, "corpse belongs to exact source Player")
		_assert_eq(inventory.direct_children(corpse_owner), children, "exact original cloth becomes direct corpse content")
		_assert_eq(corpse.worn_item_in_slot(&"cloth"), cloth_id, "corpse projection records original cloth in cloth slot")
		_assert_true(inventory.direct_children(owner).is_empty(), "successful death empties Player direct inventory")
		_assert_false(player.armor.is_worn(cloth_id), "transfer detaches cloth from live Player ArmorState")
		_assert_true(inventory.is_registered(cloth_id), "source cloth remains live")
		_assert_eq(index.resolve(cloth_id).item_definition_id, TestContent.CLOTH_ITEM_ID, "post-death cloth definition and instance identity preserved")
		var remaining_ids: Array[StringName] = inventory.registered_item_ids()
		remaining_ids.erase(corpse.corpse_item_instance_id)
		_assert_eq(remaining_ids, items_before, "only corpse is added; no duplicated or lost cloth/item")
		coordinator.advance_scheduler(100)
		_assert_eq(map.corpse_states().size(), 1, "later scheduler request creates no second corpse")
		_assert_eq(map.last_lifecycle_results().size(), 1, "completed Player lifecycle is never replayed")
		var capture: OldPineWorldCaptureResult = OldPineWorldSaveCapture.new().capture(session, &"test", "2026-09-30T00:00:00Z")
		_assert_true(capture.snapshot != null, "a corpse wearing the source cloth passes save validation: %s %s" % [capture.path, capture.detail])
	session.free()
	await tree.process_frame


func _test_existing_oldpine_death_facts(map: WorldMapController, index: WorldItemInstanceIndex) -> void:
	var seen: Array[StringName] = []
	for npc: NpcRuntimeState in map.npc_runtimes():
		for fact: DeathItemFacts in map.combat_lifecycle._death_item_facts_for(npc.character_id):
			_assert_eq(fact.item_definition_id, index.resolve(fact.item_instance_id).item_definition_id, "Old Pine death facts retain exact instance/definition pairing")
			if seen.has(fact.item_definition_id):
				continue
			seen.append(fact.item_definition_id)
			if fact.item_definition_id == TestContent.LEATHER_ITEM_ID:
				_assert_true(fact.has_aligned_armor_definition(), "Old Pine leather retains aligned armor facts")
				if fact.armor_definition != null:
					_assert_eq(fact.armor_definition.armor_type, &"cloth", "leather keeps original cloth slot")
					_assert_eq(fact.armor_definition.numeric_modifiers.armor, 5, "leather keeps armor five")
					_assert_eq(fact.armor_definition.numeric_modifiers.dodge, -2, "leather keeps dodge minus two")
			else:
				var armored: bool = GameContent.catalog().item(fact.item_definition_id).armor_definition() != null
				_assert_true(fact.has_aligned_armor_definition() if armored else fact.armor_definition == null, "Old Pine armor (狼皮披风, 太阴八卦袍) keeps aligned armor facts; weapons/currency have none")
	for definition_id: StringName in [TestContent.LONG_SWORD_ITEM_ID, TestContent.SHORT_SWORD_ITEM_ID, TestContent.SILVER_ITEM_ID, TestContent.LEATHER_ITEM_ID]:
		_assert_true(seen.has(definition_id), "production death fact regression covers " + String(definition_id))


func _test_lifecycle_death_corpse_and_continued_map(tree: SceneTree) -> void:
	var controller: ControllerType = _instantiate_scene(tree)
	await tree.physics_frame
	var bandits: Array[NpcRuntimeState] = controller.npc_runtimes()
	var victim: NpcRuntimeState = bandits[1]
	var expected_body_weight: int = victim.body_weight
	var expected_capacity: int = victim.maximum_encumbrance
	var victim_body: CharacterBodyType = OldPineTestMap.body(controller, "Bandit02")
	victim_body.global_position += Vector2(-24.0, -18.0)
	var death_position: Vector2 = victim_body.global_position
	var sword: ItemInstance = _item_with_definition(victim.loadout_items(), TestContent.SHORT_SWORD_ITEM_ID)
	var silver: ItemInstance = _item_with_definition(victim.loadout_items(), TestContent.SILVER_ITEM_ID)
	controller.player_body.set_world_location(controller.resolve_location(
		OldPineWorldDefinitions.SLOPE_ZONE_ID, OldPineWorldDefinitions.SLOPE_ZONE_ID,
	))
	controller.select_npc(victim.character_id)
	# TEST-ONLY: each fight here is one bandit alone (进门一起上 would bring the slope's others).
	var aside: Array[NpcRuntimeState] = OldPineTestMap.stand_aside(controller, OldPineWorldDefinitions.SLOPE_ZONE_ID, [victim.character_id])
	controller.attack_selected()
	HistoricalCombat.set_running(controller, false)
	controller.player_runtime().busy.start_busy(1)
	victim.character_state.attributes.strength = 30
	victim.character_state.vitality.current = -1
	var first_tick: Array[CombatSliceOpportunityResult] = HistoricalCombat.tick(controller)
	_assert_eq(first_tick.size(), 2, "stable player then selected NPC opportunities ignore idle bandits")
	_assert_eq(HistoricalCombat.last_tick_order(controller), [controller.player_runtime().character_id, victim.character_id], "map cadence order is player then spawn-order fighting NPC")
	_assert_eq(victim.life_status, CharacterRuntimeLifeStatus.Value.UNCONSCIOUS, "threshold commits unconscious only on victim outer opportunity")
	_assert_true(victim.exists_in_map, "unconscious NPC remains world-present")
	var maximum: MaximumCombatRandomSource = MaximumCombatRandomSource.new()
	controller.session.configure_combat_random_source(maximum)
	var observed_quick: bool = false
	for _tick: int in range(24):
		if victim.life_status == CharacterRuntimeLifeStatus.Value.DEAD:
			break
		for opportunity: CombatSliceOpportunityResult in HistoricalCombat.tick(controller):
			if opportunity.forward_result != null and opportunity.forward_result.attack_type == CombatAttackType.Value.QUICK:
				observed_quick = true
	_assert_true(observed_quick, "later closed combat opportunity executes QUICK against unconscious bandit")
	_assert_eq(victim.life_status, CharacterRuntimeLifeStatus.Value.DEAD, "repeated deterministic wounds reach committed bandit death")
	_assert_false(victim.exists_in_map, "dead bandit alone leaves active world runtime")
	_assert_false(victim_body.visible, "dead bandit body is hidden")
	_assert_false(victim_body.input_pickable, "dead bandit body is noninteractive")
	_assert_eq(controller.corpse_states().size(), 1, "one authoritative corpse state remains")
	_assert_eq(controller.get_node("CorpseLayer").get_child_count(), 1, "one corpse view remains in world scene")
	if controller.corpse_states().is_empty() or controller.get_node("CorpseLayer").get_child_count() == 0:
		controller.queue_free()
		await tree.process_frame
		return
	var corpse: CorpseState = controller.corpse_states()[0]
	var view: CombatSliceCorpseView = controller.get_node("CorpseLayer").get_child(0) as CombatSliceCorpseView
	_assert_eq(view.global_position, death_position, "corpse view uses captured physical death Vector2")
	_assert_eq(corpse.maximum_contents_encumbrance, expected_capacity, "successful corpse copies established NPC capacity")
	_assert_eq(controller.inventory_state().own_weight(corpse.corpse_item_instance_id), expected_body_weight, "successful corpse copies established NPC body weight")
	var corpse_endpoint: ContainmentEndpoint = ContainmentEndpoint.new(ContainmentEndpoint.Kind.ITEM, corpse.corpse_item_instance_id)
	_assert_true(controller.inventory_state().is_direct_child(sword.item_instance_id, corpse_endpoint), "short sword transfers into corpse authority")
	_assert_true(controller.inventory_state().is_direct_child(silver.item_instance_id, corpse_endpoint), "silver transfers into corpse authority")
	_assert_eq(controller.stack_collection().stack_state(silver.item_instance_id).amount, 3, "corpse silver preserves authored amount three")
	_assert_true(victim.character_state.equipment.are_both_hands_empty(), "death transfer unwields short sword through closed equipment authority")
	_assert_true(bandits[0].exists_in_map and bandits[2].exists_in_map, "other two bandits remain world-present")
	_assert_true(controller.is_inside_tree(), "NPC death does not reload or end map")
	_assert_true(controller.select_npc(bandits[2].character_id), "remaining bandit stays selectable")
	_assert_true(HistoricalCombat.tick(controller).is_empty(), "dead bandit never respawns or re-enters future cadence")
	_assert_eq(controller.map_character_state().ordered_active_characters().size(), 13, "live forest map quantity naturally falls by one after death (14 present since the remap)")
	controller.player_body.set_world_location(controller.resolve_location(
		OldPineWorldDefinitions.SLOPE_ZONE_ID, OldPineWorldDefinitions.SLOPE_ZONE_ID,
	))
	controller.select_npc(bandits[0].character_id)
	OldPineTestMap.rejoin(aside)
	aside = OldPineTestMap.stand_aside(controller, OldPineWorldDefinitions.SLOPE_ZONE_ID, [bandits[0].character_id])
	var second_initiation: CombatSliceInitiationResult = controller.attack_selected()
	_assert_eq(second_initiation.outcome, CombatSliceInitiationResult.Outcome.COMPLETED, "surviving second bandit can begin a new combat")
	_assert_true(controller.player_runtime().relationship.has_lethal_target(bandits[0].character_id), "second combat targets the new selected bandit")
	HistoricalCombat.set_running(controller, false)
	var before_move: Vector2 = controller.player_body.position
	MapRoute.press_action(controller.player_body, &"move_right")
	controller.player_body._physics_process(1.0 / 30.0)
	MapPlaces.release()
	_assert_true(controller.player_body.position != before_move, "player can continue walking after NPC death")
	OldPineTestMap.rejoin(aside)
	controller.queue_free()
	await tree.process_frame


func _test_fresh_scene_reset_boundary(tree: SceneTree) -> void:
	var first: ControllerType = _instantiate_scene(tree)
	await tree.physics_frame
	var first_player_state: CharacterState = first.player_runtime().state
	var first_npc_state: CharacterState = first.npc_runtimes()[0].character_state
	var first_npc_random: NpcInitializationRandomSource = first.npc_random_source()
	var first_combat_random: CombatRandomSource = first.combat_random_source()
	var first_player_item_id: StringName = (
		first.player_runtime().state.equipment.primary_weapon().instance_id
	)
	var first_npc_item_ids: Array[StringName] = []
	for first_npc: NpcRuntimeState in first.npc_runtimes():
		for first_item: ItemInstance in first_npc.loadout_items():
			first_npc_item_ids.append(first_item.item_instance_id)
	first.select_npc(first.npc_runtimes()[0].character_id)
	first.queue_free()
	await tree.process_frame
	var reset: ControllerType = _instantiate_scene(tree)
	await tree.physics_frame
	_assert_true(reset.player_runtime().state != first_player_state, "fresh scene owns fresh player CharacterState")
	_assert_true(reset.npc_runtimes()[0].character_state != first_npc_state, "fresh scene owns fresh NPC CharacterState")
	_assert_true(reset.npc_random_source() != first_npc_random, "fresh scene owns fresh NPC RNG")
	_assert_true(reset.combat_random_source() != first_combat_random, "fresh scene owns fresh combat RNG")
	_assert_true(
		reset.player_runtime().state.equipment.primary_weapon().instance_id
		!= first_player_item_id,
		"fresh scene owns a fresh player ItemInstance ID",
	)
	for reset_npc: NpcRuntimeState in reset.npc_runtimes():
		for reset_item: ItemInstance in reset_npc.loadout_items():
			_assert_false(
				first_npc_item_ids.has(reset_item.item_instance_id),
				"fresh scene owns fresh NPC ItemInstance IDs",
			)
	_assert_eq(reset.session.world_npcs().size(), WorldCounts.number("technical_npcs"), "fresh scene reconstructs all Old Pine NPCs")
	_assert_eq(reset.npc_runtimes().size(), WorldCounts.of("map_npcs", "oldpine.outdoor"), "fresh scene reconstructs the forest map's own (the keep's hall is its own map since the remap)")
	_assert_eq(reset.corpse_states().size(), 0, "fresh scene contains no stale corpse authority")
	_assert_false(reset.player_runtime().relationship.is_fighting(), "fresh scene contains no stale player relation")
	for npc: NpcRuntimeState in reset.npc_runtimes():
		_assert_false(npc.relationship.is_fighting(), "fresh NPC contains no stale relationship")
	_assert_eq(OldPineTestMap.body(reset, "Bandit01").get_signal_connection_list("selection_requested").size(), 1, "fresh scene has no duplicate selection signals")
	reset.queue_free()
	await tree.process_frame


func _instantiate_scene(tree: SceneTree) -> ControllerType:
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	if packed == null:
		return null
	var session: WorldSessionController = (
		packed.instantiate() as WorldSessionController
	)
	session.deterministic_npc_seed = true
	session.npc_seed = 77
	session.deterministic_combat_seed = true
	session.combat_seed = 88
	tree.root.add_child(session)
	preload("res://tests/support/historical_world_combat_fixture.gd").install(session)
	return session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID)


func _item_with_definition(
	items: Array[ItemInstance],
	definition_id: StringName,
) -> ItemInstance:
	for item: ItemInstance in items:
		if item.item_definition_id == definition_id:
			return item
	return null


func _click_body_through_viewport(
	body: CharacterBodyType,
	tree: SceneTree,
) -> void:
	var viewport: Viewport = body.get_viewport()
	var screen_position: Vector2 = body.get_global_transform_with_canvas().origin
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = screen_position
	motion.global_position = screen_position
	viewport.push_input(motion, true)
	await tree.physics_frame
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = screen_position
	click.global_position = screen_position
	click.pressed = true
	viewport.push_input(click, true)
	await tree.physics_frame
	click.pressed = false
	viewport.push_input(click, true)
	await tree.process_frame


func _count_tree_nodes(root: Node) -> int:
	var count: int = 1
	for child: Node in root.get_children():
		count += _count_tree_nodes(child)
	return count


func _assert_true(value: bool, message: String) -> void:
	_assertion_count += 1
	if not value:
		_failures.append("FAIL: %s" % message)


func _assert_false(value: bool, message: String) -> void:
	_assert_true(not value, message)


func _assert_eq(actual: Variant, expected: Variant, message: String) -> void:
	_assertion_count += 1
	if actual != expected:
		_failures.append("FAIL: %s (expected %s, got %s)" % [message, expected, actual])
