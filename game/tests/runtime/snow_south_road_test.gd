extends RefCounted

## Snow's south road and shops (4B): sroad2-5, the school (书院), the smithy, the
## herbshop, the post office and the Hockshop storage room are zones of the
## outdoor map (since the remap: the school, smithy, herbshop, post office and storage
## room are maps of their own, walked into through their doors). Their NPCs come from the
## importer; the herbshop and the smithy sell through vendor services (the smith
## at his own buy_object() price), and what they sell can be sold at the Hockshop.
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const Finance := preload("res://tests/runtime/snow_finance_test.gd")
const NEW_ZONES: Array[StringName] = [&"snow.sroad2", &"snow.sroad3", &"snow.sroad4", &"snow.sroad5", &"snow.school",
	&"snow.smithy", &"snow.herbshop", &"snow.postoffice", &"snow.hockshop2"]
## The map each of them lies on since the remap (sroad3–5: the 青石官道, its own map since 路甲).
const MAP_OF: Dictionary[StringName, StringName] = {
	&"snow.sroad2": &"snow.outdoor", &"snow.sroad3": &"snow.highway", &"snow.sroad4": &"snow.highway", &"snow.sroad5": &"snow.highway",
	&"snow.school": &"snow.academy", &"snow.smithy": &"snow.smithy_house", &"snow.herbshop": &"snow.herbshop_house",
	&"snow.postoffice": &"snow.postoffice_house", &"snow.hockshop2": &"snow.hockshop_house",
}

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	# ES2's NPC numbers and combatd.c's own curve (DECISIONS「战斗数值」: this suite pins the LPC).
	var pacing_es2: PacingDefinition = Es2Pacing.use()
	var session: WorldSessionController = Work.create_session(tree)
	await tree.process_frame
	_test_rooms_and_text()
	_test_every_zone_is_reachable_on_tiles(session)
	_test_authored_facts(session)
	await _test_walk_the_south_road(tree, session)
	session.free()
	await tree.process_frame
	await _test_shops(tree)
	Es2Pacing.restore(pacing_es2)
	return {"assertions": _count, "failures": _failures}


func _test_rooms_and_text() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	for zone_id: StringName in NEW_ZONES:
		var zone: ZoneDefinition = catalog.zone(zone_id)
		var room: RoomDefinition = catalog.room(StringName("es2:d/snow/" + String(zone_id).get_slice(".", 1)))
		_check(zone != null and zone.map_id == MAP_OF[zone_id] and zone.room_ids() == [room.room_id], "%s is one ES2 room on its map (%s)" % [zone_id, MAP_OF[zone_id]])
	_check(catalog.room(&"es2:d/snow/sroad3").short == "青石官道" and catalog.room(&"es2:d/snow/school").short == "书院", "room titles verbatim")
	_check(catalog.room(&"es2:d/snow/hockshop2").long.begins_with("这里是丰登当铺的储藏室"), "room text verbatim")
	# sroad4 south-west leads to 天驼关's clifftop (天驼关 A); sroad5 west leads to 水烟阁.
	_check(catalog.room(&"es2:d/snow/sroad4").exits().get("southwest") == &"es2:d/canyon/road" and catalog.portal(&"snow.sroad4.southwest").destination_zone_id == &"canyon.road", "sroad4 south-west leads to the 碎石小路")
	_check(catalog.room(&"es2:d/snow/sroad5").exits().get("west") == &"es2:d/waterfog/sroad1" and catalog.portal(&"snow.sroad5.west") != null and catalog.portal(&"snow.sroad5.west").destination_zone_id == &"waterfog.sroad1", "sroad5 west leads to 水烟阁's 青石官道 (sroad1)")
	# herbshop1.c (药铺密室) has no entrance anywhere in the mudlib.
	_check(catalog.room(&"es2:d/snow/herbshop1") == null, "the herbshop's secret room is not migrated")


## Painted walkable tiles join the square to every zone of the map (doors are tiles
## too: their bodies open and close).
func _test_every_zone_is_reachable_on_tiles(session: WorldSessionController) -> void:
	var map: WorldMapController = session.world_map_of(&"snow.outdoor")
	var layers: Array[TileMapLayer] = TerrainProbe.layers(map)
	var walkable: Dictionary[Vector2i, bool] = {}
	var blocked: Dictionary[Vector2i, bool] = {}
	for layer: TileMapLayer in layers:
		for cell: Vector2i in layer.get_used_cells():
			if layer.get_cell_tile_data(cell).get_collision_polygons_count(0) > 0:
				blocked[cell] = true
			else:
				walkable[cell] = true
	var start: Vector2i = layers[0].local_to_map(Vector2.ZERO)
	var reached: Dictionary[Vector2i, bool] = {start: true}
	var frontier: Array[Vector2i] = [start]
	while not frontier.is_empty():
		var cell: Vector2i = frontier.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + step
			if walkable.has(next) and not blocked.has(next) and not reached.has(next):
				reached[next] = true
				frontier.append(next)
	for zone: WorldPhysicalZoneArea2D in map.find_children("*", "WorldPhysicalZoneArea2D", true, false):
		var center: Vector2 = zone.position + (zone.get_node("CollisionShape2D") as Node2D).position
		_check(reached.has(layers[0].local_to_map(center)), "%s is joined to the square on the tiles" % zone.zone_id)


func _test_authored_facts(session: WorldSessionController) -> void:
	var outdoor: WorldMapController = session.world_map_of(&"snow.outdoor")
	var road: WorldMapController = session.world_map_of(&"snow.highway")
	# The dog's presence circle (the native "same room") reaches no player standing in sroad3 or sroad5.
	var spawn: NpcSpawnDefinition = GameContent.catalog().spawn(&"snow.highway.sroad4.crazy_dog")
	var dog_at: Vector2 = road.resolve_spawn_marker(&"snow.sroad4.crazy_dog.1").global_position
	for zone_id: StringName in [&"snow.sroad3", &"snow.sroad5"]:
		var reach: Rect2 = _zone_rect(road, zone_id).grow(17.0)
		var nearest: Vector2 = dog_at.clamp(reach.position, reach.end)
		_check(dog_at.distance_to(nearest) > spawn.presence_radius, "疯狗 cannot notice a player in %s (%.0f px)" % [zone_id, dog_at.distance_to(nearest)])
	for point: int in [1, 2]:
		var farmer: NpcRuntimeState = outdoor.find_resident_npc(StringName("snow.sroad2.farmer.%d.character" % point))
		_check(farmer != null and farmer.definition().attitude == NpcDefinition.Attitude.FRIENDLY and farmer.armor.occupied_slots().size() == 2, "farmer %d wears raincoat and sandals" % point)
		_check(farmer != null and farmer.armor.aggregate_numeric_modifiers().armor == 2 and farmer.armor.aggregate_numeric_modifiers().personality == -1, "蓑衣: armor 2, personality -1")
	var dog: NpcRuntimeState = road.find_resident_npc(&"snow.sroad4.crazy_dog.1.character")
	_check(dog != null and dog.definition().race_id == &"beast" and dog.definition().has_capability(NpcDefinition.CAPABILITY_AGGRESSIVE_ON_PLAYER_PRESENCE), "疯狗 is an aggressive beast")
	_check(dog != null and dog.definition().authored_combat_facts().verbs() == [&"bite", &"claw"] and dog.character_state.progression.combat_experience == 100, "疯狗 bites and claws, 100 exp")
	var teacher: NpcRuntimeState = _find(session, &"snow.school.teacher.1.character")
	_check(teacher != null and teacher.definition().short_name() == "教书先生 魏无极" and teacher.character_state.skills.raw_level(&"literate") == 60, "魏无极: title and literate 60")
	var woodcutter: NpcRuntimeState = _find(session, &"snow.herbshop.woodcutter.1.character")
	_check(woodcutter != null and woodcutter.character_state.equipment.primary_weapon_skill_type() == &"axe" and woodcutter.character_state.equipment.is_secondary_hand_empty(), "樵夫 wields the lumber axe")
	var officer: NpcRuntimeState = _find(session, &"snow.postoffice.post_officer.1.character")
	_check(officer != null and officer.definition().short_name() == "雪亭驿长 杜宽" and officer.world_location().zone_id == &"snow.postoffice", "杜宽 in the post office")
	# The herbalist and the smith sell from their bodies (4E).
	for row: Array in [[&"snow.herbshop.herbalist.1.character", &"snow.herbshop"], [&"snow.smithy.smith.1.character", &"snow.smithy"]]:
		var keeper: NpcRuntimeState = _find(session, row[0])
		_check(keeper != null and keeper.world_location().zone_id == row[1] and not keeper.definition().dealings().vendor_id.is_empty(), "%s keeps the shop" % row[0])


## Ambience draws that never reach a chat chance (the waiter's greeting takes its last line).
class Still extends WorldInteractionRandomSource:
	func next_below(bound: int) -> int:
		return bound - 1


## Inn → square → sroad1 → sroad2 (farmers) → the school and back → sroad3 → sroad4, up to
## the crazy dog off the junction's middle, who attacks (set("attitude", "aggressive")).
func _test_walk_the_south_road(tree: SceneTree, session: WorldSessionController) -> void:
	# Nobody chats or wanders on the way (npc.c chat()); the crazy dog stays in sroad4.
	session.configure_npc_ambience_random_source(Still.new())
	await _leave_inn(tree, session)
	var walker: RefCounted = Work.new()
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var map: WorldMapController = session.active_map() as WorldMapController
	_check(await MapPlaces.drive_through(tree, map, [&"snow.square", &"snow.sroad1", &"snow.sroad2"]), "south off the square and west")
	_check(player.world_location().zone_id == &"snow.sroad2", "west of sroad1 is sroad2")
	var street: WorldMapController = map
	_check(await MapPlaces.take_passage(tree, map, &"snow.sroad2.south"), "in at the school's door")
	await tree.physics_frame
	await tree.physics_frame
	_check(session.active_map_id() == &"snow.academy" and player.world_location().zone_id == &"snow.school", "south through the school door")
	_check(await MapPlaces.take_passage(tree, session.active_map() as WorldMapController, &"snow.school.north"), "and out of it again")
	await tree.physics_frame
	await tree.physics_frame
	map = session.active_map() as WorldMapController
	_check(map == street and player.world_location().zone_id == &"snow.sroad2", "back on the road at sroad2")
	# Out of the town's west mouth onto the 青石官道 (its own map, 路甲), and along it to sroad3's west end.
	_check(await MapPlaces.drive_through(tree, map, [&"snow.sroad2"]) and await MapPlaces.take_passage(tree, map, &"snow.sroad2.west"), "out of the town's west mouth")
	await tree.physics_frame
	await tree.physics_frame
	map = session.active_map() as WorldMapController
	_check(map != null and map.map_id() == &"snow.highway", "the 青石官道's own map")
	var highway: Rect2 = MapPlaces.zone_rect(map, &"snow.sroad3")
	_check(await MapPlaces.drive(tree, map, MapPlaces.spot(map, &"snow.sroad3", Vector2(highway.position.x + 40, highway.get_center().y))), "west to the highway's far end")
	_check(player.world_location().zone_id == &"snow.sroad3", "on to the 青石官道")
	await tree.physics_frame
	_check(not session.combat_encounter_coordinator().has_active_encounter(), "the crazy dog does not notice anyone at sroad3's west end")
	_check(walker._failures.is_empty(), "walked: " + str(walker._failures))
	# The dog lurks off the junction's middle (DECISIONS「地图尺寸以体素视角为准」): walked up to, it attacks.
	var dog_at: Vector2 = map.resolve_spawn_marker(&"snow.sroad4.crazy_dog.1").global_position
	await MapPlaces.drive(tree, map, MapPlaces.spot(map, &"snow.sroad4", dog_at + Vector2(0, -170), 40.0))
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	var body: CharacterBody2D = map.runtime_player_body()
	# Up to it, stopping once it is close (a fight is not walked out of).
	for frame: int in 240:
		if coordinator.has_active_encounter():
			break
		if body.global_position.distance_to(dog_at) > 90.0:
			MapRoute.press_toward(body, dog_at - body.global_position)
		else:
			MapPlaces.release()
		await tree.physics_frame
	MapPlaces.release()
	var opponents: Array[StringName] = []
	if coordinator.has_active_encounter():
		for participant: CombatParticipant in coordinator.active_encounter().participants():
			opponents.append(participant.participant_id)
	_check(player.world_location().zone_id == &"snow.sroad4" and opponents.has(&"snow.sroad4.crazy_dog.1.character"), "the crazy dog attacks in sroad4: " + str(opponents))


## Buy once in each shop, sell both at the Hockshop, walk into the post office and
## the storage room, and Save/Continue keeps it all exactly.
func _test_shops(tree: SceneTree) -> void:
	var session: WorldSessionController = Work.create_session(tree)
	# TEST-ONLY: nobody chats or wanders on the way, the shopkeepers stay at their counters.
	session.configure_npc_ambience_random_source(Still.new())
	await tree.process_frame
	var money: MoneyInventoryContext = Finance.session_context(session)
	Finance.add_money(money, CurrencyDenomination.Value.SILVER, 25, &"test.4b.silver")
	await _leave_inn(tree, session)
	var walker: RefCounted = Work.new()
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var map: WorldMapController = session.active_map() as WorldMapController
	_check(await MapPlaces.drive_through(tree, map, [&"snow.square", &"snow.mstreet1", &"snow.mstreet2"]), "up the street")
	var street: WorldMapController = map
	_check(await MapPlaces.take_passage(tree, map, &"snow.mstreet2.west"), "west through the smithy's door")
	await tree.physics_frame
	await tree.physics_frame
	var shop: WorldMapController = session.active_map() as WorldMapController
	_check(shop.map_id() == &"snow.smithy_house" and await MapPlaces.drive(tree, shop, MapPlaces.service_spot(shop, &"snow.smithy_house.smithy.smith", &"snow.smithy")), "into the smithy, up to the smith")
	_check(player.world_location().zone_id == &"snow.smithy", "west of mstreet2 is the smithy")
	var smith: VendorService = shop.service(&"snow.smithy_house.smithy.smith") as VendorService
	_check(smith.in_reach() and smith.context_title() == "王铁匠 · 购买", "the smith sells at the forge: " + smith.context_title())
	_check((smith.panel.goods_rows.get_child(0) as Button).text == "铁锤 · 3两银子 · 买一把", "price as vendor.c lists it")
	var hammer: VendorPurchaseResult = smith.request_purchase("铁锤")
	_check(hammer.delivered and hammer.price == 300 and Finance.amount(money, CurrencyDenomination.Value.SILVER) == 22, "a hammer for 300 coins (smith.c buy_object)")
	_check(await MapPlaces.take_passage(tree, shop, &"snow.smithy.east"), "back out of the smithy")
	await tree.physics_frame
	await tree.physics_frame
	_check(session.active_map() == street and await MapPlaces.drive_through(tree, map, [&"snow.mstreet2", &"snow.mstreet3"]), "back out and on up the street")
	_check(await MapPlaces.take_passage(tree, map, &"snow.mstreet3.west"), "west through the herbshop's door")
	await tree.physics_frame
	await tree.physics_frame
	shop = session.active_map() as WorldMapController
	_check(shop.map_id() == &"snow.herbshop_house" and await MapPlaces.drive(tree, shop, MapPlaces.service_spot(shop, &"snow.herbshop_house.herbshop.herbalist", &"snow.herbshop")), "into the herbshop, up to its counter")
	_check(player.world_location().zone_id == &"snow.herbshop", "west of mstreet3 is the herbshop")
	var herbalist: VendorService = shop.service(&"snow.herbshop_house.herbshop.herbalist") as VendorService
	# service_spot() aims 48 px from the herbalist towards the room's middle, which is on his
	# counter: the free spot a path ends on is a step back, so a player steps up to the counter.
	await _close_in(tree, herbalist)
	_check(herbalist.in_reach() and herbalist.panel.goods_rows.get_child_count() == 2 and (herbalist.panel.goods_rows.get_child(0) as Button).text == "金疮药 · 20两银子 · 买一颗" and (herbalist.panel.goods_rows.get_child(1) as Button).text == "蛇药 · 10两银子 · 买一包", "the counter sells 金疮药 and 蛇药")
	var medicine: VendorPurchaseResult = herbalist.request_purchase("medicine")
	_check(medicine.delivered and medicine.price == 2000 and Finance.amount(money, CurrencyDenomination.Value.SILVER) == 2, "金疮药 for its value, 2000 coins")
	_check(await MapPlaces.take_passage(tree, shop, &"snow.herbshop.east"), "back out of the herbshop")
	await tree.physics_frame
	await tree.physics_frame
	_check(session.active_map() == street and await MapPlaces.drive_through(tree, map, [&"snow.mstreet3", &"snow.mstreet4"]) and await MapPlaces.take_passage(tree, map, &"snow.mstreet4.west"), "on up the street and into the post office")
	await tree.physics_frame
	await tree.physics_frame
	_check(session.active_map_id() == &"snow.postoffice_house" and player.world_location().zone_id == &"snow.postoffice", "west of mstreet4 is the post office")
	_check(await MapPlaces.take_passage(tree, session.active_map() as WorldMapController, &"snow.postoffice.east"), "out of the post office")
	await tree.physics_frame
	await tree.physics_frame
	_check(session.active_map() == street and await MapPlaces.drive_through(tree, map, [&"snow.mstreet4", &"snow.mstreet3"]) and await MapPlaces.drive(tree, map, MapPlaces.door_spot(map, &"snow.hockshop.door", &"snow.mstreet3")), "back down to the Hockshop's door")
	_check(map.door(&"snow.hockshop.door").is_open(), "the Hockshop door stands open (DECISIONS「街门常开」)")
	_check(await MapPlaces.take_passage(tree, map, &"snow.mstreet3.east"), "in through the Hockshop's door")
	await tree.physics_frame
	await tree.physics_frame
	shop = session.active_map() as WorldMapController
	_check(shop.map_id() == &"snow.hockshop_house" and await MapPlaces.drive(tree, shop, MapPlaces.service_spot(shop, &"snow.hockshop.counter")), "in, up to the counter")
	_check(player.world_location().zone_id == &"snow.hockshop", "in the Hockshop")
	var hockshop: HockshopService = shop.service(&"snow.hockshop.counter") as HockshopService
	hockshop.interact()
	for row: Array in [[medicine.item_id, 1600], [hammer.item_id, 2]]:
		hockshop.select_item(row[0])
		hockshop.request_confirmation()
		hockshop.confirm_sale()
		_check(hockshop.last_sell != null and hockshop.last_sell.payout.delivered_value == row[1] and not session.inventory_state().is_registered(row[0]), "sold at the Hockshop for %d" % row[1])
	session.shared_ui().dismiss_current_panel()
	await tree.physics_frame
	_check(not hockshop.panel.visible, "the Hockshop panel closes")
	_check(await MapPlaces.drive_to_zone(tree, shop, &"snow.hockshop2"), "round the counter to the curtain")
	_check(player.world_location().zone_id == &"snow.hockshop2", "through the curtain into the storage room")
	_check(walker._failures.is_empty(), "walked: " + str(walker._failures))
	await walker.round_trip(tree, session, Work.capture(session), "4B shops")
	_count += walker._count
	_failures.append_array(walker._failures)
	session.free()
	await tree.process_frame


## Steps towards the NPC the service stands on (the longer way first) with the move keys until it
## is in reach or the way is blocked.
func _close_in(tree: SceneTree, service: NpcService) -> void:
	var body: CharacterBody2D = service.map.runtime_player_body()
	for _frame: int in range(60):
		if service.in_reach():
			break
		var delta: Vector2 = service.anchor() - body.global_position
		MapRoute.press_toward(body, Vector2(0.0, signf(delta.y)) if absf(delta.y) >= absf(delta.x) else Vector2(signf(delta.x), 0.0))
		await tree.physics_frame
	MapPlaces.release()
	await tree.physics_frame
	await tree.physics_frame


## A resident NPC on whichever map it stands.
func _find(session: WorldSessionController, character_id: StringName) -> NpcRuntimeState:
	for map: WorldMapController in session.world_maps():
		var npc: NpcRuntimeState = map.find_resident_npc(character_id)
		if npc != null:
			return npc
	return null


func _zone_rect(map: WorldMapController, zone_id: StringName) -> Rect2:
	for zone: WorldPhysicalZoneArea2D in map.find_children("*", "WorldPhysicalZoneArea2D", true, false):
		if zone.zone_id == zone_id:
			var shape: CollisionShape2D = zone.get_node("CollisionShape2D") as CollisionShape2D
			var size: Vector2 = (shape.shape as RectangleShape2D).size
			return Rect2(zone.position + shape.position - size / 2.0, size)
	return Rect2()


func _leave_inn(tree: SceneTree, session: WorldSessionController) -> void:
	for _step: int in range(400):
		MapRoute.press_toward(session.active_map().runtime_player_body(), Vector2.RIGHT)
		await tree.physics_frame
		if session.active_map_id() == &"snow.outdoor":
			break
	MapPlaces.release()
	await tree.physics_frame


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append("4B south road: " + label)
