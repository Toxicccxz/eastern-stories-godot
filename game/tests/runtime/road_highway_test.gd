extends RefCounted

## 路甲「青石官道」(计划 build/plans/路_计划.md §2 §4; DECISIONS「青石官道」「路上的事」「练功的地方」): the
## road between 雪亭镇's west mouth, 水烟阁 and 黄石隘口 is a map of its own (snow.highway: sroad3, sroad4,
## sroad5, their ids as they were), walked onto through the town's west mouth; walking onto it draws its
## table, a cart's ride and a scene's move draw nothing. Its three happenings, each met and each left:
## the cart with the broken axle (lifted by one strong enough, or 二十文 for help; the carter by 雪亭驿's
## door afterwards owes one ride; left, two crates fewer and then gone), the man behind the 茶棚's
## woodpile (water, then two soldiers: hidden, he loads stone in 青石村; pointed out, the rope stays and
## the tea seller is cold), the pedlar up the locust (rid of the 疯狗 he keeps a stall and gives one thing
## at half price; left, a shoe under the tree). The 茶棚 sells a bowl of tea for two 文; the 路亭's pillars
## go on the 见闻, and sitting in it at dawn gives half as much again, told the first time.

const MapPlaces := preload("res://tests/support/map_places.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const Finance := preload("res://tests/runtime/snow_finance_test.gd")
const HIGHWAY: StringName = &"snow.highway"
const TOWN: StringName = &"snow.outdoor"
const ROAD: StringName = &"snow.sroad3"
const FORK: StringName = &"snow.sroad4"
const RISE: StringName = &"snow.sroad5"
const CARTER: StringName = &"native.npc.road_carter"
const RUNAWAY: StringName = &"native.npc.road_runaway"
const SOLDIER: StringName = &"native.npc.road_soldier"
const PEDLAR: StringName = &"native.npc.road_pedlar"
const TEA_SELLER: StringName = &"native.npc.tea_seller"
const HELPER: StringName = &"native.npc.runaway_helper"
const DOG: StringName = &"snow.npc.crazy_dog"
const CART: String = "snow.highway/cart"
const MAN: String = "snow.highway/runaway"
const TREED: String = "snow.highway/pedlar"

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_data()
	for test: Callable in [_test_walking_draws, _test_cart_helped, _test_cart_paid_and_left, _test_runaway_hidden, _test_runaway_pointed, _test_pedlar, _test_tea_and_pavilion]:
		var session: WorldSessionController = await _session(tree)
		await test.call(tree, session)
		session.free()
		await tree.process_frame
	return {"assertions": _count, "failures": _failures.duplicate()}


func _test_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	for zone_id: StringName in [ROAD, FORK, RISE]:
		_check(catalog.zone(zone_id) != null and catalog.zone(zone_id).map_id == HIGHWAY, "%s is the highway's" % zone_id)
	_check(catalog.zone(&"snow.sroad2").map_id == TOWN, "sroad2 stays the town's")
	_check(catalog.room(&"es2:d/snow/sroad3").short == "青石官道" and catalog.room(&"es2:d/snow/sroad4").short == "青石官道" and catalog.room(&"es2:d/snow/sroad4").long.contains("疯狗") == false, "ES2's rooms as they were")
	var west: PortalDefinition = catalog.portal(&"snow.sroad2.west")
	var east: PortalDefinition = catalog.portal(&"snow.sroad3.east")
	_check(west != null and west.destination_zone_id == ROAD and east != null and east.destination_zone_id == &"snow.sroad2", "the town's west mouth and the road's east end lead to each other")
	_check(catalog.portal(&"snow.sroad4.southwest").destination_zone_id == &"canyon.road" and catalog.portal(&"canyon.road.northeast").destination_zone_id == FORK, "the gravel to 黄石隘口 and back")
	_check(catalog.portal(&"snow.sroad5.west").destination_zone_id == &"waterfog.sroad1" and catalog.portal(&"waterfog.sroad1.east").destination_zone_id == RISE, "the rise to 水烟阁 and back")
	var table: RoadHappeningTable = catalog.road_table_for_map(HIGHWAY)
	_check(table != null and table.one_in == 3 and table.happenings.size() == 3, "the road's table: three, about one walk in three")
	if table != null:
		_check(table.happening(&"runaway") != null and table.happening(&"runaway").when != null and table.happening(&"cart").when == null, "the man behind the woodpile waits for 第五章; the cart for nothing")
		_check(table.happening(&"cart").passes == ["货车少了箱子", "货车没了"] and table.happening(&"pedlar").passes == ["货郎的鞋"], "what leaving them does, by marks")
	_check(catalog.road_table_for_map(TOWN) == null, "the town has no table")
	var spots: Array[PracticeSpotDefinition] = catalog.practice_spots_for_map(HIGHWAY)
	_check(spots.size() == 1 and spots[0].percent == 150 and spots[0].zone_id == RISE, "the 路亭: half as much again")
	for npc_id: StringName in [CARTER, RUNAWAY, SOLDIER, PEDLAR, TEA_SELLER, HELPER]:
		_check(catalog.npc(npc_id) != null and catalog.npc(npc_id).legacy_source_path.begins_with("native:"), "%s is native" % npc_id)
	_check(catalog.npc(PEDLAR).dealings().vendor_id == &"native.vendor.road_pedlar" and catalog.vendor(&"native.vendor.road_pedlar").goods_keys().size() == 3, "the pedlar's three small things")


## Walking through the town's west mouth draws the table; being set on the road does not.
func _test_walking_draws(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var road: WorldMapController = await _enter(tree, session, ROAD, &"snow.sroad3.town_entry")
	_check(road != null and session.active_map_id() == HIGHWAY and not state.roads.has("snow.highway#rolls"), "set on the road (a scene's move): nothing drawn")
	_check(_first(session, ROAD, TEA_SELLER) != null and _first(session, ROAD, CARTER) == null and _first(session, ROAD, RUNAWAY) == null and _first(session, FORK, PEDLAR) == null, "a quiet road: the tea seller and nobody else of the three")
	_check(_first(session, FORK, DOG) != null, "sroad4.c's 疯狗 where it was")
	_check(await MapPlaces.take_passage(tree, road, &"snow.sroad3.east") and session.active_map_id() == TOWN and session.player_runtime().world_location().zone_id == &"snow.sroad2", "east into the town's mouth")
	_check(not state.roads.has("snow.highway#rolls"), "the town draws nothing")
	var town: WorldMapController = session.active_map() as WorldMapController
	_check(await MapPlaces.take_passage(tree, town, &"snow.sroad2.west") and session.active_map_id() == HIGHWAY and session.player_runtime().world_location().zone_id == ROAD, "west out of the town onto the road")
	_check(int(state.roads.get("snow.highway#rolls", 0)) == 1, "walking onto it drew once: %s" % [state.roads])


## The cart: not lifted by a new character, lifted by a stronger one; the carter by 雪亭驿's door owes a ride.
func _test_cart_helped(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	state.roads[CART] = 1 # TEST-ONLY: the walk that drew it
	var road: WorldMapController = await _enter(tree, session, ROAD, &"snow.sroad3.carter.1")
	_check(_first(session, ROAD, CARTER) != null, "the carter by his cart")
	state.attributes.strength = 30 # TEST-ONLY: a new character's
	await _use(tree, road, &"snow.sroad3.cart", ROAD, false)
	_check(await _choose(tree, ui, "「搭把手"), "搭把手 offered")
	_close_box(ui)
	_check(_said(_recent(ui, 8), "抬不动") and not state.marks.has("帮车夫抬了车") and _first(session, ROAD, CARTER) != null, "抬不动就说抬不动: nothing settled")
	state.attributes.strength = 34 # TEST-ONLY: one who has trained
	await _use(tree, road, &"snow.sroad3.cart", ROAD, false)
	_check(await _choose(tree, ui, "「搭把手"), "asked again")
	_close_box(ui)
	_check(state.marks.get("帮车夫抬了车", 0) == 1 and _said(_recent(ui, 10), "好力气") and _first(session, ROAD, CARTER) == null, "lifted: he drives off")
	var act: ActService = road.service(&"snow.sroad3.cart") as ActService
	_check(act != null and act.context_title().is_empty(), "nothing left to say at the cart")
	# The walk after: it is over; he is by 雪亭驿's door.
	var town: WorldMapController = await _enter(tree, session, &"snow.mstreet4", &"snow.mstreet4.carter.1")
	_check(_first(session, &"snow.mstreet4", CARTER) == null, "not in town while the road still has his cart's day")
	var result: RoadHappenings.Result = session.walk_onto_road(HIGHWAY)
	_check(result != null and result.ended == &"cart" and RoadHappenings.is_over(state, CART), "the next walk onto the road ends it, and brings nothing")
	road = await _enter(tree, session, ROAD, &"snow.sroad3.town_entry")
	town = await _enter(tree, session, &"snow.mstreet4", &"snow.mstreet4.carter.1")
	_check(_first(session, &"snow.mstreet4", CARTER) != null, "the carter by 雪亭驿's door")
	await _use(tree, town, &"snow.mstreet4.carter", &"snow.mstreet4")
	_check(state.marks.get(CoachLines.OWED_RIDE_MARK, 0) == 1 and _said(_recent(ui, 8), "不要钱"), "he owes a ride")
	await _use(tree, town, &"snow.mstreet4.carter", &"snow.mstreet4")
	_check(_said(_recent(ui, 3), "枣木"), "once only: then small talk")
	# The ride owed: no fare, the mark spent, the places passed said.
	var catalog: ContentCatalog = GameContent.catalog()
	state.visited_maps["waterfog.mountain"] = 1 # TEST-ONLY: walked to before
	var ride: CoachLines.Ride = null
	for each: CoachLines.Ride in CoachLines.rides(catalog, state, CoachLines.stop_at(catalog, &"snow.mstreet4.coach")):
		if each.to.map_id == &"waterfog.mountain":
			ride = each
	_check(ride != null and ride.owed and ride.fare == 0 and CoachLines.price_text(catalog, ride) == "分文不取", "the ride to 水烟阁: 分文不取")
	if ride == null:
		return
	_check(CoachLines.places_passed(catalog, ride) == ["青石官道"], "the cart passes the 青石官道: %s" % [CoachLines.places_passed(catalog, ride)])
	var cart: CoachService = town.service(&"snow.mstreet4.coach") as CoachService
	_check(town.place_player(&"snow.mstreet4", MapPlaces.service_spot(town, &"snow.mstreet4.coach")), "TEST-ONLY: at the cart")
	await _settle(tree)
	var coins: int = _value(session)
	var rolls: int = int(state.roads.get("snow.highway#rolls", 0))
	var before: int = ui.log_lines().size()
	_check(cart != null and cart._ride(ride.to) and session.active_map_id() == &"waterfog.mountain", "rode")
	await _settle(tree)
	var lines: Array[String] = ui.log_lines().slice(before)
	_check(_value(session) == coins and not state.marks.has(CoachLines.OWED_RIDE_MARK) and _said(lines, "这一趟不收钱"), "nothing paid, the mark spent: %s" % [lines])
	_check(lines.has("车过青石官道。"), "the stops said: %s" % [lines])
	_check(int(state.roads.get("snow.highway#rolls", 0)) == rolls, "a ride draws nothing on the road it passes")


## 二十文 for help; and the cart nobody helped: two crates fewer, then gone, the tea seller's word on it.
func _test_cart_paid_and_left(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	state.roads[CART] = 1
	var road: WorldMapController = await _enter(tree, session, ROAD, &"snow.sroad3.carter.1")
	# Left once: the next walk finds two crates fewer and him still there.
	await _enter(tree, session, &"snow.sroad2", &"snow.sroad2.highway_return")
	var result: RoadHappenings.Result = session.walk_onto_road(HIGHWAY)
	_check(result != null and result.stays == &"cart" and result.passed == "货车少了箱子" and state.marks.get("货车少了箱子", 0) == 1, "left: two crates fewer the next time")
	road = await _enter(tree, session, ROAD, &"snow.sroad3.carter.1")
	_check(_first(session, ROAD, CARTER) != null, "he is still by it")
	# Too poor for the 二十文: told so, nothing settled.
	await _use(tree, road, &"snow.sroad3.cart", ROAD, false)
	_check(_said(_recent(ui, 6), "顺走两箱"), "he says what the night took")
	_check(await _choose(tree, ui, "「给你二十文"), "二十文 offered")
	_close_box(ui)
	if _value(session) < 20:
		_check(_said(_recent(ui, 4), "凑不出二十文") and not state.marks.has("给了车夫钱"), "too poor: said, nothing settled")
		Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.COIN, 50, &"000-test-road-coins") # TEST-ONLY
		await _use(tree, road, &"snow.sroad3.cart", ROAD, false)
		_check(await _choose(tree, ui, "「给你二十文"), "asked again")
		_close_box(ui)
	var coins: int = _value(session)
	_check(state.marks.get("给了车夫钱", 0) == 1 and _first(session, ROAD, CARTER) == null, "paid: he runs for the town (%d coins left)" % coins)
	# A cart nobody helps at all: gone the third time, and the tea seller says so.
	state.marks.erase("给了车夫钱") # TEST-ONLY: as if never paid
	result = session.walk_onto_road(HIGHWAY)
	_check(result != null and result.ended == &"cart" and result.passed == "货车没了" and state.marks.get("货车没了", 0) == 1, "the time after, the cart is gone")
	road = await _enter(tree, session, ROAD, &"snow.sroad3.tea_seller.1")
	var seller: NpcRuntimeState = _first(session, ROAD, TEA_SELLER)
	_check(seller != null and _said(_ask(road, seller, "货车"), "一袋烟的工夫"), "the tea seller mentions it")


func _test_runaway_hidden(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	state.roads[MAN] = 1
	var road: WorldMapController = await _enter(tree, session, ROAD, &"snow.sroad3.runaway.1")
	_check(_first(session, ROAD, RUNAWAY) != null and _first(session, ROAD, SOLDIER) == null, "the man behind the woodpile; no soldiers yet")
	await _use(tree, road, &"snow.sroad3.woodpile", ROAD, false)
	_check(await _choose(tree, ui, "舀一碗水给他"), "water offered")
	_close_box(ui)
	_check(state.marks.get("给过逃夫水", 0) == 1 and state.marks.get("军士来了", 0) == 1 and _said(_recent(ui, 10), "不是修路"), "he drinks and says one thing")
	await _settle(tree)
	_check(_count_in(session, ROAD, SOLDIER) == 2, "two soldiers come up the road")
	await _use(tree, road, &"snow.sroad3.soldiers", ROAD, false)
	_check(_said(_recent(ui, 4), "看见一个瘸腿的没有"), "the soldiers ask")
	_check(await _choose(tree, ui, "「没看见。」"), "没看见 offered")
	_close_box(ui)
	_check(state.marks.get("瞒过了军士", 0) == 1 and not state.marks.has("指了逃夫"), "hidden")
	_check(_count_in(session, ROAD, SOLDIER) == 0 and _first(session, ROAD, RUNAWAY) == null, "the soldiers go east; he slips into the wood")
	# The tea seller's bowl is free to one who said nothing.
	state.recovery.water = 0
	var coins: int = _value(session)
	await _use(tree, road, &"snow.sroad3.tea", ROAD)
	_check(state.recovery.water == 30 and _value(session) == coins and _said(_recent(ui, 6), "这碗不收钱"), "a free bowl")
	# 青石村, once the road is quiet again.
	var village: WorldMapController = await _enter(tree, session, &"green.station0", &"green.station0.helper.1")
	_check(_first(session, &"green.station0", HELPER) == null, "not while the road's day is still on")
	var result: RoadHappenings.Result = session.walk_onto_road(HIGHWAY)
	_check(result != null and result.ended == &"runaway", "the next walk ends it")
	await _enter(tree, session, ROAD, &"snow.sroad3.town_entry")
	village = await _enter(tree, session, &"green.station0", &"green.station0.helper.1")
	var helper: NpcRuntimeState = _first(session, &"green.station0", HELPER)
	_check(helper != null and _said(_ask(village, helper, "隘口"), "往下挖"), "he loads stone in 青石村, and says what the pass is digging")


func _test_runaway_pointed(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	state.roads[MAN] = 1
	var road: WorldMapController = await _enter(tree, session, ROAD, &"snow.sroad3.runaway.1")
	# Passed by without a word: the soldiers are there the next time anyway.
	var result: RoadHappenings.Result = session.walk_onto_road(HIGHWAY)
	_check(result != null and result.stays == &"runaway" and state.marks.get("军士来了", 0) == 1, "ignored: the soldiers the next time")
	await _enter(tree, session, &"snow.sroad2", &"snow.sroad2.highway_return")
	road = await _enter(tree, session, ROAD, &"snow.sroad3.soldier.1")
	_check(_count_in(session, ROAD, SOLDIER) == 2 and _first(session, ROAD, RUNAWAY) != null, "both soldiers, and him still hiding")
	await _use(tree, road, &"snow.sroad3.woodpile", ROAD)
	_check(_said(_recent(ui, 3), "摇了摇头") and not ui.is_asking(), "no water now: he only shakes his head")
	await _use(tree, road, &"snow.sroad3.soldiers", ROAD, false)
	_check(await _choose(tree, ui, "朝柴垛后面指了指"), "pointing offered")
	_check(ui.is_asking() and ui.confirm_prompt.message.text.contains("要指吗") and not state.marks.has("指了逃夫"), "asked first through the one confirm")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	_close_box(ui)
	_check(state.marks.get("指了逃夫", 0) == 1 and _count_in(session, ROAD, SOLDIER) == 0 and _first(session, ROAD, RUNAWAY) == null, "pointed out: they take him")
	var seller: NpcRuntimeState = _first(session, ROAD, TEA_SELLER)
	_check(seller != null and _said(_ask(road, seller, "茶"), "喝完就走吧"), "the tea seller is cold")
	result = session.walk_onto_road(HIGHWAY)
	_check(result != null and result.ended == &"runaway", "over")
	await _enter(tree, session, ROAD, &"snow.sroad3.town_entry")
	var village: WorldMapController = await _enter(tree, session, &"green.station0", &"green.station0.helper.1")
	_check(village != null and _first(session, &"green.station0", HELPER) == null, "nobody in 青石村")


func _test_pedlar(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	state.roads[TREED] = 1
	var road: WorldMapController = await _enter(tree, session, FORK, &"snow.sroad4.pedlar.1")
	_check(_first(session, FORK, PEDLAR) == null and _first(session, FORK, DOG) != null, "he is up the tree (a stage prop), the dog under it")
	var act: ActService = road.service(&"snow.sroad4.pedlar") as ActService
	_check(act != null, "the tree's act")
	if act == null:
		return
	act.interact()
	await _settle(tree)
	_close_box(ui)
	_check(_said(_recent(ui, 4), "把这畜生弄走") and not state.marks.has("帮了货郎"), "with the dog there: only his plea")
	_clear(road, DOG) # TEST-ONLY: the dog driven off or killed
	await _settle(tree)
	if session.combat_encounter_coordinator().has_active_encounter():
		_check(false, "TEST-ONLY: no fight expected here")
		return
	act.interact()
	await _settle(tree)
	_close_box(ui)
	_check(state.marks.get("帮了货郎", 0) == 1 and _first(session, FORK, PEDLAR) != null and _said(_recent(ui, 8), "算你半价"), "he climbs down and sets up")
	Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.COIN, 50, &"000-test-road-coins") # TEST-ONLY
	var coins: int = _value(session)
	print("DEBUG at=", road.runtime_player_body().global_position, " reach=", act.in_reach())
	await _use(tree, road, &"snow.sroad4.pedlar", FORK, false)
	if not ui.is_asking():
		_close_box(ui)
		await _settle(tree)
	var offered: Array[String] = []
	if ui.is_asking():
		for button: Button in ui.confirm_prompt.choice_buttons:
			if button.visible:
				offered.append(button.text)
	_check(await _choose(tree, ui, "麦芽糖"), "one thing at half price: %s / %s" % [offered, _recent(ui, 4)])
	_close_box(ui)
	_check(_value(session) == coins - 4 and not _carried(session, &"native:snow/malt_candy").is_empty() and state.marks.get("货郎让过价", 0) == 1, "四文 for the 麦芽糖 (half of 八文)")
	await _use(tree, road, &"snow.sroad4.pedlar", FORK, false)
	_check(not ui.is_asking(), "once only")
	_close_box(ui)
	var result: RoadHappenings.Result = session.walk_onto_road(HIGHWAY)
	_check(result != null and result.ended == &"pedlar", "over the next walk")
	await _enter(tree, session, &"snow.sroad2", &"snow.sroad2.highway_return")
	road = await _enter(tree, session, FORK, &"snow.sroad4.pedlar.1")
	_check(_first(session, FORK, PEDLAR) != null, "his stall stays at the 路口")
	# Left alone instead: a shoe, by a mark.
	var other := CharacterState.new()
	other.roads[TREED] = 1
	var table: RoadHappeningTable = GameContent.catalog().road_table_for_map(HIGHWAY)
	var left: RoadHappenings.Result = RoadHappenings.walk_in(other, table, 1, func(_entry: JournalEntryDefinition) -> bool: return false)
	_check(left.ended == &"pedlar" and left.passed == "货郎的鞋" and other.marks.get("货郎的鞋", 0) == 1, "left: only a shoe under the tree the next time")


func _test_tea_and_pavilion(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var road: WorldMapController = await _enter(tree, session, ROAD, &"snow.sroad3.tea_seller.1")
	Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.COIN, 10, &"000-test-road-coins") # TEST-ONLY
	var coins: int = _value(session)
	state.recovery.water = 0
	await _use(tree, road, &"snow.sroad3.tea", ROAD)
	_check(state.recovery.water == 30 and _value(session) == coins - 2 and _said(_recent(ui, 6), "回口有一点甜"), "两文 a bowl")
	state.recovery.water = CharacterRecovery.maximum_water_capacity(session.player_runtime().body_facts.body_weight)
	coins = _value(session)
	await _use(tree, road, &"snow.sroad3.tea", ROAD)
	_check(_value(session) == coins and _said(_recent(ui, 3), "你现在不渴"), "not thirsty: nothing sold")
	# The pillars.
	var rise: WorldMapController = await _enter(tree, session, RISE, &"snow.sroad5.pavilion")
	_check(rise.select_landmark(&"snow.sroad5.landmark.pillars") and rise.inspect_selected() and ui.inspection_text.text.contains("禁兵统领督造此路") and state.marks.get("读过路亭的字", 0) == 1, "the pillars read")
	ui.dismiss_current_panel()
	session.record_journal()
	_check(state.journal.has("snow.highway.pavilion/pillars") and not state.journal.has("snow.highway.pavilion/dawn"), "on the 见闻")
	# Sitting in it: the formula by day, half as much again at dawn, told the first time.
	var clock: DayClock = session.day_clock()
	clock.set_day_seconds(posmod(clock.day_seconds() + clock.seconds_until_phase([&"noon"]) + 60, DayClock.DAY_MINUTES * 60))
	_check(session.practice_spot(&"exercise") == null, "by day the 路亭 is a 路亭")
	clock.set_day_seconds(posmod(clock.day_seconds() + clock.seconds_until_phase([&"dawn"]) + 60, DayClock.DAY_MINUTES * 60))
	var spot: PracticeSpotDefinition = session.practice_spot(&"exercise")
	_check(spot != null and spot.percent == 150, "at dawn it helps")
	_check(rise.place_player(RISE, rise.resolve_spawn_marker(&"snow.sroad5.waterfog_return").global_position) and session.practice_spot(&"exercise") == null, "not down the road from it")
	_check(rise.place_player(RISE, rise.resolve_spawn_marker(&"snow.sroad5.pavilion").global_position), "TEST-ONLY: back in it")
	state.skills.set_raw_level(SkillIds.FORCE, 40) # TEST-ONLY: one who has an inner force to sit with
	state.skills.set_raw_level(&"serpentforce", 40)
	state.skills.map_skill(SkillIds.FORCE, &"serpentforce")
	var before: int = ui.log_lines().size()
	var result: CultivationResult = session.martial_arts().exercise(20)
	_check(result != null and result.success, "运气 in the 路亭")
	if result != null and result.success and result.calculated_gain >= 1:
		_check(state.marks.get("路亭晨坐", 0) == 1 and _said(ui.log_lines().slice(before), "气息比平日顺了许多"), "the first time is told")
		session.record_journal()
		_check(state.journal.has("snow.highway.pavilion/dawn"), "and written down: the chain ends")


## The choice whose text begins with `prefix` taken (the lines before it read first).
func _choose(tree: SceneTree, ui: SharedGameplayUI, prefix: String) -> bool:
	if not ui.is_asking():
		_close_box(ui)
		await _settle(tree)
	var index: int = _index(ui, prefix)
	if index < 0:
		return false
	ui.confirm_prompt.choice_buttons[index].pressed.emit()
	await _settle(tree)
	return true


func _value(session: WorldSessionController) -> int:
	var total: int = 0
	for row: PlayerInventoryRowProjection in session.player_inventory_rows():
		var denomination: CurrencyDenomination.Value = GameContent.catalog().denomination_of(row.item_definition_id)
		if denomination != CurrencyDenomination.Value.UNSUPPORTED:
			total += row.amount * GameContent.catalog().currency_item(denomination).currency_base_value
	return total


func _enter(tree: SceneTree, session: WorldSessionController, zone_id: StringName, point_id: StringName) -> WorldMapController:
	var map: WorldMapController = MapPlaces.enter(session, zone_id, point_id)
	await _settle(tree)
	return map


## An act used (TEST-ONLY: the player set at it); its lines read to the end unless a choice is to be met.
func _use(tree: SceneTree, map: WorldMapController, service_id: StringName, zone_id: StringName, close: bool = true) -> void:
	var act: ActService = null if map == null else map.service(service_id) as ActService
	_check(act != null and map.place_player(zone_id, MapPlaces.service_spot(map, service_id)), "TEST-ONLY: at %s" % service_id)
	await _settle(tree)
	if act != null:
		act.interact()
	await _settle(tree)
	if close:
		_close_box(map.hud())


func _clear(map: WorldMapController, definition_id: StringName) -> void:
	for npc: NpcRuntimeState in map.npc_runtimes():
		if npc.definition().definition_id == definition_id and npc.exists_in_map:
			map.npcs.leave_for_good(npc)


func _count_in(session: WorldSessionController, zone_id: StringName, definition_id: StringName) -> int:
	var found: int = 0
	for map: WorldMapController in session.world_maps():
		for npc: NpcRuntimeState in map.npc_runtimes():
			if npc.definition().definition_id == definition_id and npc.world_location().zone_id == zone_id and npc.exists_in_map and not npc.has_flag(NpcDefinition.FLAG_GONE):
				found += 1
	return found


func _carried(session: WorldSessionController, definition_id: StringName) -> StringName:
	var inventory: InventoryState = session.inventory_state()
	var holder := ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, session.player_runtime().character_id)
	for item_id: StringName in inventory.direct_children(holder):
		var item: ItemInstance = session.item_instance_index().resolve(item_id)
		if item != null and item.item_definition_id == definition_id:
			return item_id
	return &""


func _index(ui: SharedGameplayUI, prefix: String) -> int:
	if not ui.is_asking():
		return -1
	for index: int in ui.confirm_prompt.choice_buttons.size():
		var button: Button = ui.confirm_prompt.choice_buttons[index]
		if button.visible and button.text.begins_with(prefix):
			return index
	return -1


func _close_box(ui: SharedGameplayUI) -> void:
	if ui == null:
		return
	for page: int in 40:
		if not ui.dialogue_box.is_open():
			return
		ui.dialogue_box.finish_typing()
		if not ui.dialogue_box.advance():
			ui.dialogue_box.close()


func _ask(map: WorldMapController, npc: NpcRuntimeState, topic: String) -> Array[String]:
	if map == null or npc == null or not map.select_npc(npc.character_id):
		return []
	var lines: Array[String] = map.ask_selected(topic)
	var ui: SharedGameplayUI = map.hud()
	if ui != null and ui.dialogue_box.is_open():
		ui.dialogue_box.close()
	return lines


func _recent(ui: SharedGameplayUI, count: int = 8) -> Array[String]:
	var lines: Array[String] = ui.log_lines()
	return lines.slice(maxi(0, lines.size() - count))


func _said(lines: Array, part: String) -> bool:
	return lines.any(func(line: String) -> bool: return line.contains(part))


func _first(session: WorldSessionController, zone_id: StringName, definition_id: StringName) -> NpcRuntimeState:
	var map: WorldMapController = session.world_map_of(MapPlaces.map_of(zone_id))
	if map == null:
		return null
	for npc: NpcRuntimeState in map.resident_npcs():
		if npc.exists_in_map and npc.world_location().zone_id == zone_id and NpcDefinition.unnamed_id(npc.definition().definition_id) == definition_id:
			return npc
	return null


func _session(tree: SceneTree) -> WorldSessionController:
	var session: WorldSessionController = (load("res://scenes/world/oldpine/oldpine_world_session.tscn") as PackedScene).instantiate()
	session.configure_source_entry("路甲", CharacterState.GENDER_MALE)
	session.deterministic_combat_seed = true
	session.deterministic_npc_seed = true
	session.deterministic_world_interaction_seed = true
	tree.root.add_child(session)
	for frame: int in 4:
		await tree.process_frame
	session.set_process(false)
	session.configure_npc_ambience_random_source(SouthRoad.Still.new()) # TEST-ONLY: nobody chats or wanders
	return session


func _settle(tree: SceneTree) -> void:
	for frame: int in 4:
		await tree.physics_frame
	await tree.process_frame


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append(message)
