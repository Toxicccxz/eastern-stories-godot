extends RefCounted

const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const Recovery := preload("res://tests/runtime/player_recovery_cadence_test.gd")
const H2 := preload("res://tests/application/hockshop_core_test.gd")
const O := HockshopValuationResult.Outcome
var assertions: int = 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	await physical_tests(tree)
	await panel_tests(tree)
	await equipment_and_error_tests(tree)
	var profile: String = "h3-cold-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	for mode: String in ["write", "read"]:
		var output: Array = []
		var code: int = OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://tests/run_hockshop_cold_process.gd", "--", mode, profile], output, true)
		check(code == 0 and str(output).contains("H3 cold PASS") and not str(output).contains("SCRIPT ERROR"), "cold process " + mode + str(output))
	return {"assertions": assertions, "failures": failures}


func physical_tests(tree: SceneTree) -> void:
	var random: Recovery.RandomSequence = Recovery.RandomSequence.new([5])
	var session: WorldSessionController = Recovery.create_session(tree, random)
	var snow: WorldMapController = session.resident_map(&"snow.outdoor") as WorldMapController
	# Since the remap the pawnshop (and its storage room) is its own map, joined to mstreet3 by the door.
	var shop: WorldMapController = session.resident_map(&"snow.hockshop_house") as WorldMapController
	var ui: HockshopService = shop.service(&"snow.hockshop.counter") as HockshopService
	var walk: Work = Work.new()
	var authorities: Array[Object] = [session.player_runtime(), session.inventory_state(), session.stack_collection(), session.item_instance_index(), session.food_collection(), session.liquid_collection(), session.item_id_allocator(), session.world_simulation_gate(), session.player_recovery_cadence()]
	var rng: Array[int] = Work.rng_state(session)
	var sequence: int = session.item_id_allocator().next_dynamic_sequence
	var snow_zones: int = 0
	for map_id: StringName in [&"snow.inn", &"snow.outdoor", &"snow.highway", &"snow.bank_house", &"snow.smithy_house", &"snow.herbshop_house", &"snow.postoffice_house", &"snow.workplace_house", &"snow.hockshop_house", &"snow.school_compound", &"snow.temple_house", &"snow.academy"]:
		snow_zones += GameContent.catalog().zones_for_map(map_id).size()
	check(snow_zones == 32, "32 Snow zones on the Inn, town, 青石官道 (路甲: sroad3–5 moved onto it) and building maps (the remap spread the old outdoor map's), with 4B's and 4C's rooms")
	check(GameContent.catalog().zone(&"snow.hockshop").map_id == &"snow.hockshop_house" and GameContent.catalog().zone(&"snow.hockshop2").map_id == &"snow.hockshop_house" and GameContent.catalog().zone(&"snow.mstreet3").map_id == &"snow.outdoor" and shop != snow, "remap: the pawnshop and its storage room are on their own map, the street on the town's")
	check(GameContent.catalog().zone(&"snow.hockshop").room_ids() == [&"es2:d/snow/hockshop"], "source metadata")
	check(GameContent.catalog().zones_adjacent(&"snow.hockshop", &"snow.mstreet3") and GameContent.catalog().zones_adjacent(&"snow.mstreet3", &"snow.hockshop"), "two-way local neighbor")
	check(GameContent.catalog().zone(&"snow.hockshop2") != null and GameContent.catalog().portal(&"snow.hockshop2") == null and GameContent.catalog().zones_adjacent(&"snow.hockshop", &"snow.hockshop2"), "4B: the storage room is walked into, no portal")
	# The pawnshop's door stands open for good (DECISIONS「街门常开」): nothing to work, on either map.
	check(snow.door(&"snow.hockshop.door").is_open() and shop.door(&"snow.hockshop.door").is_open() and not snow.open_door(&"snow.hockshop.door") and not ui.in_reach(), "fresh: open on both maps / no remote interaction in Inn")
	await tree.physics_frame
	check(await MapPlaces.take_passage(tree, session.active_map() as WorldMapController, SnowWorldDefinitions.INN_EXIT_PORTAL_ID), "out through the Inn's door")
	check(await MapPlaces.drive_through(tree, snow, [&"snow.square", &"snow.mstreet1", &"snow.mstreet2", &"snow.mstreet3"]), "up the street to the Hockshop")
	check(await MapPlaces.drive(tree, snow, MapPlaces.door_spot(snow, &"snow.hockshop.door", &"snow.mstreet3")), "up to its door")
	var door_wall: CollisionShape2D = MapPlaces.door_wall(snow, &"snow.hockshop.door")
	check(not snow.can_operate_door(&"snow.hockshop.door") and not ui.in_reach(), "the street offers no door to work, and never trade")
	check(door_wall.disabled, "only door collision disabled")
	check(MapPlaces.door_wall(shop, &"snow.hockshop.door").disabled, "the door stands open on the shop's side too (one door on both maps)")
	check(not MapPlacementValidator.is_valid_character_position(shop, &"snow.hockshop", MapPlaces.door_wall(shop, &"snow.hockshop.door").global_position), "open threshold still save-invalid for closed cold restore")
	check(await MapPlaces.take_passage(tree, snow, &"snow.mstreet3.east"), "in through the open door")
	await tree.physics_frame
	await tree.physics_frame
	check(session.active_map() == shop and session.player_runtime().world_location().zone_id == &"snow.hockshop" and not ui.in_reach(), "ordinary Area crossing, doorway not counter")
	var doorway: Vector2 = shop_doorway(shop)
	check(await MapPlaces.drive(tree, shop, MapPlaces.service_spot(shop, &"snow.hockshop.counter")), "up to the counter")
	check(ui.in_reach() and session.active_map() == shop, "counter physical reach")
	check(session.resident_map_count() == GameContent.catalog().maps().size() and session.active_map_child_count() == 1 and shop.resident_npcs().size() == GameContent.catalog().spawns_for_map(shop.map_id()).reduce(func(total: int, spawn: NpcSpawnDefinition) -> int: return total + spawn.quantity, 0) and snow.resident_npcs().size() == GameContent.catalog().spawns_for_map(snow.map_id()).reduce(func(total: int, spawn: NpcSpawnDefinition) -> int: return total + spawn.quantity, 0), "every authored map resident, one active, only authored Snow NPCs")
	var room: Rect2 = MapPlaces.zone_rect(shop, &"snow.hockshop")
	var at_counter: Vector2 = MapPlaces.service_spot(shop, &"snow.hockshop.counter")
	var counter: Vector2 = MapPlaces.first_blocked(shop, ui.point.global_position, room.get_center())
	check(counter.is_finite(), "the counter stands between its service point and the room")
	# The far south floor, clear of the corner, where the pawnshop's lived-in pieces stand (room_life.json).
	for position: Vector2 in [room.get_center(), doorway + Vector2(56, 0), Vector2(room.position.x + 160, room.end.y - 56)]:
		check(MapPlacementValidator.is_valid_character_position(shop, &"snow.hockshop", position), "valid interior " + str(position))
	for position: Vector2 in [Vector2(room.get_center().x, room.position.y + 10), Vector2(room.get_center().x, room.end.y - 10), counter, Vector2(NAN,0)]:
		check(not MapPlacementValidator.is_valid_character_position(shop, &"snow.hockshop", position), "reject wall/counter/void/nonfinite " + str(position))
	# 4B: east through the curtain is the storage room (hockshop2.c), another zone.
	var storage: Rect2 = MapPlaces.zone_rect(shop, &"snow.hockshop2")
	for position: Vector2 in [MapPlaces.zone_spot(shop, &"snow.hockshop2"), MapPlaces.spot(shop, &"snow.hockshop2", Vector2(storage.end.x - 48, storage.get_center().y))]:
		check(not MapPlacementValidator.is_valid_character_position(shop, &"snow.hockshop", position) and MapPlacementValidator.is_valid_character_position(shop, &"snow.hockshop2", position), "storage room, not the shop " + str(position))
	# The street is another map now, so the overlap is made with the storage room (the shop's other zone).
	var storage_zone: Area2D = shop.physical_zone(&"snow.hockshop2")
	var original: Vector2 = storage_zone.position
	storage_zone.position = shop.physical_zone(&"snow.hockshop").position
	check(not MapPlacementValidator.is_valid_character_position(shop, &"snow.hockshop", at_counter), "ambiguous zones reject")
	storage_zone.position = original
	var snapshot: GameSaveSnapshot = Work.capture(session)
	check(snapshot != null, "capture actual entered Hockshop")
	if snapshot != null:
		var encoded: GameSaveResult = GameSaveJsonCodec.encode(snapshot)
		check(encoded.succeeded() and not encoded.text.contains('"door') and not encoded.text.contains("confirmation"), "door/UI not saved")
		var restored: OldPineWorldRestoreResult = OldPineWorldRestoreService.build_candidate(snapshot, tree.root)
		check(restored.succeeded(), "restore Hockshop")
		if restored.succeeded():
			var fresh: WorldSessionController = restored.candidate
			check(fresh.activate_restore_candidate(), "activate Hockshop restore")
			fresh.set_process(false)
			var new_shop: WorldMapController = fresh.active_map() as WorldMapController
			check(new_shop.map_id() == &"snow.hockshop_house" and new_shop.door(&"snow.hockshop.door").is_open() and new_shop.player_body.position == shop.player_body.position and (new_shop.service(&"snow.hockshop.counter") as HockshopService).in_reach(), "exact restore, the door open as it starts, and service")
			check(GameSaveJsonCodec.encode(Work.capture(fresh)).text == encoded.text, "whole snapshot equality / no rewrite")
			shop.player_body.player_controlled = false # isolate two simultaneously loaded test bodies
			(shop.player_body.get_node("CollisionShape2D") as CollisionShape2D).disabled = true # the restored body starts where it stands
			await tree.physics_frame
			check(await MapPlaces.drive(tree, new_shop, MapPlaces.door_spot(new_shop, &"snow.hockshop.door", &"snow.hockshop")), "back to the door inside")
			await tree.physics_frame
			check(await MapPlaces.take_passage(tree, new_shop, &"snow.hockshop.west"), "out onto the street")
			await tree.physics_frame
			await tree.physics_frame
			check(fresh.player_runtime().world_location().zone_id == &"snow.mstreet3", "restored inside not trapped")
			fresh.free()
			(shop.player_body.get_node("CollisionShape2D") as CollisionShape2D).disabled = false
			shop.player_body.player_controlled = true
	check(authorities == [session.player_runtime(), session.inventory_state(), session.stack_collection(), session.item_instance_index(), session.food_collection(), session.liquid_collection(), session.item_id_allocator(), session.world_simulation_gate(), session.player_recovery_cadence()], "all nine authority identities exact")
	check(Work.rng_state(session) == rng and sequence == session.item_id_allocator().next_dynamic_sequence and random.calls == 1, "walk/door zero RNG / allocation / redraw")
	check(await MapPlaces.take_passage(tree, shop, &"snow.hockshop.west"), "out of the pawnshop again")
	await tree.physics_frame
	await tree.physics_frame
	check(session.active_map() == snow and await MapPlaces.drive_through(tree, snow, [&"snow.mstreet3", &"snow.mstreet2", &"snow.mstreet1", &"snow.square"]), "back down the street")
	check(await MapPlaces.take_passage(tree, snow, &"snow.square.west"), "into the Inn's door")
	check(session.active_map_id() == &"snow.inn", "return physically to Inn")
	check(await MapPlaces.take_passage(tree, session.active_map() as WorldMapController, SnowWorldDefinitions.INN_EXIT_PORTAL_ID), "out again")
	check(session.active_map_id() == &"snow.outdoor" and snow.door(&"snow.hockshop.door").is_open() and shop.door(&"snow.hockshop.door").is_open(), "resident reattach retains local open state")
	assertions += walk._count
	failures.append_array(walk._failures)
	session.free()
	await tree.process_frame


func panel_tests(tree: SceneTree) -> void:
	# Fixtures below isolate the scoped UI/core boundary, not physical/live journey evidence.
	# DECISIONS「拿不动就不收钱」: paid whole while the money fits once the sword has gone (3000 out,
	# 114 in), or leaves the player lighter; -1 with a sword of 10 (TEST-ONLY) would not: refused.
	for free_capacity: int in [114,50,20,-2887,-1]:
		var session: WorldSessionController = Recovery.create_session(tree, Recovery.RandomSequence.new([5]))
		var ui: HockshopService = await panel_fixture(tree, session)
		H2.add_item(ui.context(), session.food_collection(), session.liquid_collection(), H2.SHORT, &"h3.sword")
		if free_capacity == -1:
			ui.context().inventory.update_own_weight(&"h3.sword", 10) # TEST-ONLY: light, and 114 of money after
			free_capacity = 114 - 10 - 1
			session.player_runtime()._body_facts = PlayerBodyFacts.new(80000, ui.context().checked_contents_weight() + free_capacity)
			free_capacity = -1
		else:
			session.player_runtime()._body_facts = PlayerBodyFacts.new(80000, ui.context().checked_contents_weight() + free_capacity) # explicit test-only capacity fixture
		ui.interact()
		ui.select_item(&"h3.sword")
		var before: int = session.item_id_allocator().next_dynamic_sequence
		ui.request_value()
		check(ui.last_valuation.source_value == 300 and ui.last_valuation.actual_payout == 240 and ui.panel.feedback.text.contains("240"), "Value uses H2 short300/240")
		check(session.item_id_allocator().next_dynamic_sequence == before, "Value no ID")
		ui.request_confirmation()
		check(ui.last_sell == null and session.inventory_state().is_registered(&"h3.sword") and ui.panel.confirm_button.is_visible_in_tree(), "confirmation before payout")
		ui.confirm_sale()
		if free_capacity == -1:
			check(ui.last_sell.outcome == HockshopSellResult.Outcome.TOO_HEAVY and session.inventory_state().is_registered(&"h3.sword") and ui.visible_ids().has(&"h3.sword"), "too heavy: refused, the sword stays")
			check(ui.panel.feedback.text.contains("拿不动") and session.item_id_allocator().next_dynamic_sequence == before, "too heavy: the reason told, nothing made")
			session.free()
			await tree.process_frame
			continue
		check(ui.last_sell.outcome == HockshopSellResult.Outcome.SOLD and ui.last_sell.payout.delivered_value == 240, "paid whole " + str(free_capacity))
		check(ui.panel.feedback.text.contains("实际收到240文") and not ui.visible_ids().has(&"h3.sword"), "truthful receipt and removed row")
		var after: int = session.item_id_allocator().next_dynamic_sequence
		ui.confirm_sale()
		check(session.item_id_allocator().next_dynamic_sequence == after, "confirmation consumed exactly once")
		session.free()
		await tree.process_frame
	var session: WorldSessionController = Recovery.create_session(tree, Recovery.RandomSequence.new([5]))
	var ui: HockshopService = await panel_fixture(tree, session)
	for row: Array in [[H2.SHORT,&"h3.a",300,240],[H2.SHORT,&"h3.b",300,240],[H2.LONG,&"h3.long",700,560],[H2.LEATHER,&"h3.leather",200,160],[TestContent.DUMPLING_ITEM_ID,&"h3.food",15,12],[TestContent.WINESKIN_ITEM_ID,&"h3.liquid",20,16]]:
		H2.add_item(ui.context(), session.food_collection(), session.liquid_collection(), row[0], row[1])
	ui.interact()
	check(ui.visible_ids().has(&"h3.a") and ui.visible_ids().has(&"h3.b") and ui.item_label(&"h3.a") != ui.item_label(&"h3.b"), "duplicate exact-ID disambiguation")
	for row: Array in [[&"h3.a",300,240],[&"h3.long",700,560],[&"h3.leather",200,160],[&"h3.food",15,12],[&"h3.liquid",20,16]]:
		ui.select_item(row[0]); ui.request_value()
		check(ui.last_valuation.source_value == row[1] and ui.last_valuation.actual_payout == row[2], "literal H2 UI quote " + str(row))
	ui.select_item(&"h3.food"); ui.request_confirmation()
	session.food_collection().state(&"h3.food").consume_portion()
	var sequence: int = session.item_id_allocator().next_dynamic_sequence
	ui.confirm_sale()
	check(ui.last_sell == null and sequence == session.item_id_allocator().next_dynamic_sequence and ui.panel.feedback.text.contains("未执行"), "changed food cancels confirmation/no payout")
	ui.request_value()
	check(ui.last_valuation.outcome == O.WORTHLESS and ui.panel.sell_button.disabled, "bitten food worthless")
	ui.select_item(&"h3.a"); ui.request_confirmation()
	session.inventory_state()._apply_reparent(&"h3.a", ContainmentEndpoint.new(ContainmentEndpoint.Kind.WORLD, &"test"))
	ui.confirm_sale()
	check(ui.last_sell == null and not ui.visible_ids().has(&"h3.a") and session.inventory_state().is_registered(&"h3.b"), "stale moved ID no substitute duplicate")
	ui.close_panel()
	check(not ui.panel.visible, "close panel")
	ui.request_value(); ui.request_confirmation(); ui.confirm_sale()
	check(sequence == session.item_id_allocator().next_dynamic_sequence, "closed service calls inert")
	ui.interact(); tree.paused = true
	await tree.process_frame
	await tree.process_frame
	check(not ui.panel.visible and not ui.in_reach(), "Pause hides and invalidates panel")
	tree.paused = false
	session.free()
	await tree.process_frame


func panel_fixture(tree: SceneTree, session: WorldSessionController) -> HockshopService:
	# Existing serializer/boundary setup; NEVER claimed as physical reachability.
	var shop: WorldMapController = MapPlaces.enter(session, &"snow.hockshop", &"snow.hockshop.hockshop_entry")
	shop.player_body.position = MapPlaces.service_spot(shop, &"snow.hockshop.counter")
	session.player_runtime().set_world_location(shop.location_for_zone(&"snow.hockshop"))
	await tree.physics_frame
	return shop.service(&"snow.hockshop.counter") as HockshopService


func equipment_and_error_tests(tree: SceneTree) -> void:
	var session: WorldSessionController = Recovery.create_session(tree, Recovery.RandomSequence.new([5]))
	var ui: HockshopService = await panel_fixture(tree, session)
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var definitions: NativeItemDefinitionProjections = TestContent.projections()
	for id: StringName in [&"h3.weapon1", &"h3.weapon2"]:
		H2.add_item(ui.context(), session.food_collection(), session.liquid_collection(), H2.SHORT, id)
		check(player.state.equipment.wield(EquippedWeaponRef.new(id, definitions.weapon_definition(H2.SHORT)), false).succeeded, "wield real typed fixture")
	ui.interact()
	ui.select_item(&"h3.weapon1"); ui.request_value()
	check(ui.item_label(&"h3.weapon1").contains("主手") and player.state.equipment.has_weapon_instance(&"h3.weapon1"), "Value labels equipped, never detaches")
	ui.request_confirmation()
	check(ui.panel.sale_prompt.message.text.contains("主手") and ui.panel.sale_prompt.message.text.contains("240"), "confirmation identifies equipped item/quote")
	check(ui.panel.sale_prompt.confirm_button.theme_type_variation == &"DangerButton", "卖断 cannot be undone: dark red")
	ui.confirm_sale()
	check(player.state.equipment.is_primary_hand_empty() and not player.state.equipment.is_secondary_hand_empty(), "UI sale no auto promotion")
	check(ui.last_sell.removal.weapon_detached and not ui.visible_ids().has(&"h3.weapon1"), "equipped sale live lifecycle + refresh")
	for slot: StringName in player.armor.occupied_slots():
		player.armor.remove(player.armor.item_instance_id_in_slot(slot))
	H2.add_item(ui.context(), session.food_collection(), session.liquid_collection(), H2.LEATHER, &"h3.leather")
	player.armor._apply_wear(EquippedArmorRef.new(&"h3.leather", definitions.armor_definition(H2.LEATHER)))
	ui.refresh(); ui.select_item(&"h3.leather"); ui.request_confirmation()
	check(ui.panel.sale_prompt.message.text.contains("已穿戴") and ui.panel.sale_prompt.message.text.contains("160"), "worn leather confirmation")
	ui.confirm_sale()
	check(ui.last_sell.payout.delivered_value == 160 and player.armor.aggregate_numeric_modifiers().armor == 0 and player.armor.aggregate_numeric_modifiers().dodge == 0, "worn leather exact removal")
	check(not ui.visible_ids().has(&"h3.leather"), "worn row removed")
	for id: StringName in ui.visible_ids():
		check(GameContent.catalog().denomination_of(session.item_instance_index().resolve(id).item_definition_id) == CurrencyDenomination.Value.UNSUPPORTED, "money omitted from goods")
	check(ui.panel.holdings.text.contains("银") and ui.panel.holdings.text.contains("钱"), "physical silver and coin projected")
	var cloth: StringName = &""
	for id: StringName in ui.visible_ids():
		if session.item_instance_index().resolve(id).item_definition_id == TestContent.CLOTH_ITEM_ID: cloth = id
	ui.select_item(cloth); ui.request_value()
	check(ui.last_valuation.outcome == O.WORTHLESS and ui.panel.sell_button.disabled, "birth cloth visible worthless")
	# A real existing lifecycle failure seam: do not alter H2 or bypass its body.
	player.state.equipment = H2.RefusingEquipment.new()
	player.state.equipment.wield(EquippedWeaponRef.new(&"h3.weapon2", definitions.weapon_definition(H2.SHORT)), false)
	ui.refresh(); ui.select_item(&"h3.weapon2"); ui.request_confirmation(); ui.confirm_sale()
	check(ui.last_sell.outcome == HockshopSellResult.Outcome.AUTHORITY_FAILURE and ui.last_sell.payout.delivered_value == 240, "post-payout authority failure from actual H2")
	check(ui.panel.feedback.text.contains("技术异常") and ui.panel.feedback.text.contains("未回滚") and not ui.panel.feedback.text.contains("卖断完成"), "truthful failure, not success/refund")
	check(ui.visible_ids().has(&"h3.weapon2") and player.state.equipment.has_weapon_instance(&"h3.weapon2"), "failed removal retained live row/equipment")
	var sequence: int = session.item_id_allocator().next_dynamic_sequence
	await tree.process_frame
	await tree.process_frame
	ui.confirm_sale()
	check(sequence == session.item_id_allocator().next_dynamic_sequence, "no automatic or replay retry")
	ui.close_panel(); ui.interact(); ui.select_item(&"h3.weapon2"); ui.request_confirmation()
	var snow: WorldMapController = session.active_map() as WorldMapController
	var at_counter: Vector2 = snow.player_body.position
	snow.player_body.position = MapPlaces.spot(snow, &"snow.hockshop", shop_doorway(snow) + Vector2(48, 0))
	ui.confirm_sale()
	check(sequence == session.item_id_allocator().next_dynamic_sequence and ui.panel.feedback.text.contains("未执行"), "counter distance revalidated before sale")
	await tree.process_frame
	await tree.process_frame
	check(not ui.panel.visible and not ui.in_reach(), "walk-away panel inactive")
	snow.player_body.position = at_counter
	player.busy.start_busy(2)
	check(not ui.in_reach(), "busy blocks ordinary commerce")
	player.busy.advance(); player.busy.advance(); player.busy.advance()
	session.world_simulation_gate().acquire(&"h3.test")
	check(not ui.in_reach(), "frozen gate blocks commerce")
	session.world_simulation_gate().release(&"h3.test")
	ui.interact()
	var metrics: SafeAreaMetrics = SafeAreaMetrics.new(Rect2(0,0,960,540), Rect2(0,0,960,540))
	session.shared_ui()._presentation_layout._reflow(metrics)
	await tree.process_frame
	await tree.process_frame
	check(metrics.content_rect().encloses(session.shared_ui()._presentation_layout.frame.get_global_rect()), "panel bounded by a 960x540 window")
	check(ResponsivePanelLayout.top_interaction_panel(tree) == session.shared_ui()._presentation_layout._frame_layout and ExplorationPresentationBlocker.is_blocked(tree), "existing Back/input panel boundary")
	ui.select_item(&"h3.weapon2"); ui.request_confirmation(); session.shared_ui()._presentation_layout._frame_layout.dismiss_requested.emit()
	check(ui.panel.visible and not ui.panel.confirm_button.is_visible_in_tree(), "Back cancels confirmation first")
	session.shared_ui()._presentation_layout._frame_layout.dismiss_requested.emit()
	check(not ui.panel.visible, "next Back closes panel")
	session.free()
	await tree.process_frame


## The middle of the pawnshop's door onto mstreet3, seen from the shop's own map.
func shop_doorway(shop: WorldMapController) -> Vector2:
	return MapPlaces.passage(shop, &"snow.hockshop.west").global_position


func check(ok: bool, label: String) -> void:
	assertions += 1
	if not ok: failures.append("H3: " + label)
