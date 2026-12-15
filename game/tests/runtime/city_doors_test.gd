extends RefCounted

## 京师·门 (计划 build/plans/京师活起来_计划.md §2; DECISIONS「叩门」「临街柜台」「城里的事」「京师·门」): every shut
## door of 京师's streets answers a knock, by the kind of house and the hour; the thirteen signed shops
## each have somebody at the door (a shop page, a bowl of tea, a bed for the night, the pawnshop's
## counter; the smithy under 兵部's seal); at night the keepers are indoors, their doors answer
## 「打烊了」, the 药铺 sells through its door and the two lodging houses still take guests; and the
## streets have three happenings of their own, drawn by the street: the new bill at the 东二门, the
## quarrel over a seal on the 天桥, the cutpurse on the street north of the gaol.

const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const MapPlaces := preload("res://tests/support/map_places.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const Finance := preload("res://tests/runtime/snow_finance_test.gd")
const CITY: StringName = &"city.main"
const N: String = "native.npc.city_"
const SHOPS: Array[String] = ["sundry", "sauce", "drug", "noodle", "book", "cake", "smithy", "tea_south", "pawn", "brush"]
const KEEPERS: Array[String] = ["tea_host", "tea_granny", "sundry_keeper", "carters_boy", "sauce_keeper", "drug_keeper", "noodle_man", "book_keeper", "cake_woman", "inn_boy", "pawn_clerk", "brush_keeper"]
const HOMERS: Array[String] = ["sundry_keeper", "sauce_keeper", "drug_keeper", "noodle_man", "book_keeper", "cake_woman", "pawn_clerk", "brush_keeper"]
const BILL: String = "city.main/bill"
const SEAL: String = "city.main/seal"
const THIEF: String = "city.main/thief"

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use() # TEST-ONLY: the day at the game's length, so waiting for night passes real hours of it
	_test_data()
	for test: Callable in [_test_day, _test_night, _test_street_draw, _test_bill, _test_seal, _test_thief, _test_keep, _test_late_return, _test_south_gate]:
		var session: WorldSessionController = await _session(tree)
		await test.call(tree, session)
		session.free()
		await tree.process_frame
	await _test_route(tree)
	TestDay.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _test_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var knocks: Array[ServiceDefinition] = []
	for service: ServiceDefinition in catalog.services_for_map(CITY):
		if service.kind == &"knock":
			knocks.append(service)
			_check(catalog.door_answers(service.knock.answers_id) != null and catalog.zone(service.zone_id).map_id == CITY, "%s has its table" % service.service_id)
	_check(knocks.size() == 26, "26 doors answer a knock (14 houses, the temple's two, 10 shops): %d" % knocks.size())
	for table_id: StringName in [&"door.house", &"door.shop", &"door.temple"]:
		var table: DoorAnswerTable = catalog.door_answers(table_id)
		_check(table != null and not table.again_say.is_empty() and table.answers.size() >= 2 and table.answers[-1].phases.is_empty() and table.answers[-1].when == null, "%s: an answer for every hour" % table_id)
	for key: String in KEEPERS:
		var npc: NpcDefinition = catalog.npc(StringName(N + key))
		_check(npc != null and npc.legacy_source_path.begins_with("native:") and npc.hooks().always_kept, "%s is native and never killed" % key)
		var entry: NpcLifeBook.Entry = NpcLifeBook.entry(StringName(N + key))
		_check(entry != null and entry.night_home == HOMERS.has(key), "%s: home at night %s" % [key, HOMERS.has(key)])
	for shop: String in SHOPS:
		var door: ServiceDefinition = catalog.service(StringName("city.door." + shop))
		_check(door != null and (door.keeper_spawn_id.is_empty() == (shop in ["smithy", "tea_south"])), "%s: a keeper's door (smithy sealed, tea outside all night)" % shop)
	_check(catalog.service(&"city.door.drug").knock.serves() and not catalog.service(&"city.door.book").knock.serves(), "the 药铺 sells through its door; the 书铺 does not")
	_check(catalog.service(&"city.street12.hockshop").kind == &"hockshop" and catalog.service(&"city.street12.hockshop").keeper_spawn_id == &"native.city.street12.pawn_clerk", "the 当铺's counter is the 朝奉's")
	_check(catalog.vendor(&"native.vendor.city_drug_keeper").goods_keys().size() == 2 and catalog.vendor(&"native.vendor.city_book_keeper").goods_keys().size() == 4, "the 药铺's two drugs, the 书铺's three books and 邸报")
	var gate: RoomDefinition = catalog.room(&"es2:d/city/westdoor1")
	_check(gate.long.contains("护国寺") and not gate.long.contains("大相国寺"), "westdoor1.c names the temple 护国寺, as the three streets round it do")
	var table: RoadHappeningTable = catalog.road_table_for_map(CITY)
	_check(table != null and table.by_street() and table.one_in == 3 and table.happenings.size() == 3, "京师's table: three, by the street, one in three")
	if table != null:
		_check(table.happening(&"bill").at == &"city.eastdoor2" and table.happening(&"seal").at == &"city.bridge" and table.happening(&"thief").at == &"city.street13", "each has its place")
	for id: StringName in [&"city.npc.trader2", &"city.npc.trader3"]:
		var placed: bool = false
		for spawn: NpcSpawnDefinition in catalog.spawns_for_map(CITY):
			placed = placed or spawn.npc_definition_id == id
		_check(catalog.npc(id) != null and placed, "%s stands in the city" % id)
	_check(catalog.item(&"es2:d/city/npc/obj/hu-blade") != null, "trader3.c's 胡刀 came with him")
	var wager: NpcWager = catalog.npc(&"cloud.npc.judge").dealings().wager
	_check(wager.lose_below == 6 and wager.out_of == 10 and wager.payout == 2, "绮云镇's 宝官: the house wins six in ten")


## By day: the keepers at their doors, a house answers and then says no more, a kept door is not
## there to knock at, a bowl of tea is two 文, the shop page opens at the keeper, the 当铺's counter is open,
## the lodging houses wait for dark.
func _test_day(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	session.wait_until_phase([&"morning"])
	var map: WorldMapController = await _enter(tree, session, &"city.westdoor1", &"city.westdoor1.teahouse_return")
	_check(map != null and session.active_map_id() == CITY and session.day_phase_id() == &"morning", "in 京师 of a morning")
	if map == null:
		return
	for key: String in KEEPERS:
		_check(_keeper(session, key) != null, "%s is out at the door" % key)
	# A house.
	var house: KnockService = map.service(&"city.door.h31") as KnockService
	_check(house != null and map.place_player(&"city.westdoor1", MapPlaces.service_spot(map, &"city.door.h31")), "TEST-ONLY: at a house's door")
	await _settle(tree)
	_check(house != null and house.in_reach() and house.context_title() == "人家 · 叩门", "the door offers a knock: %s" % ("" if house == null else house.context_title()))
	if house == null:
		return
	var before: int = ui.log_lines().size()
	house.interact()
	var first: String = house.last_line
	_check(first.begins_with("你叩了叩门。") and ui.log_lines().size() == before + 1 and ui.log_lines()[-1] == first, "somebody answers: %s" % first)
	house.interact()
	_check(house.last_line == "你又叩了两下。门里没有人再应。", "a second knock in the same hour gets no more")
	# The temple.
	var temple: KnockService = map.service(&"city.door.temple_gate") as KnockService
	_check(temple != null and map.place_player(&"city.street15", MapPlaces.service_spot(map, &"city.door.temple_gate")), "TEST-ONLY: at the 山门")
	await _settle(tree)
	if temple != null:
		temple.interact()
		_check(temple.last_line.begins_with("你叩了叩寺门。"), "the temple answers as a temple: %s" % temple.last_line)
	# The smithy: nobody's door, its own answer; the seal read.
	var smithy: KnockService = map.service(&"city.door.smithy") as KnockService
	_check(smithy != null and map.place_player(&"city.street13", MapPlaces.service_spot(map, &"city.door.smithy")), "TEST-ONLY: at the 铁匠铺")
	await _settle(tree)
	if smithy != null:
		smithy.interact()
		_check(smithy.last_line.contains("炉子封了，人在营里"), "the smithy says why it is shut: %s" % smithy.last_line)
		state.marks["庾子建下狱"] = 1 # TEST-ONLY: 第九章 done
		smithy._answered_phase = &"" # TEST-ONLY: another hour
		smithy.interact()
		_check(smithy.last_line.contains("人还没放回来"), "and after 庾子建 fell: %s" % smithy.last_line)
		_check(map.select_landmark(&"city.street13.landmark.seal") and map.inspect_selected() and ui.inspection_text.text.contains("撕了一半"), "the seal, half torn")
		ui.dismiss_current_panel()
		state.marks.erase("庾子建下狱")
		_check(map.select_landmark(&"city.street13.landmark.seal") and map.inspect_selected() and ui.inspection_text.text.contains("奉兵部令，匠役入营"), "the seal as 兵部 put it")
		ui.dismiss_current_panel()
	# A kept door by day: its keeper is out, there is no knocking.
	var drug_door: KnockService = map.service(&"city.door.drug") as KnockService
	_check(drug_door != null and map.place_player(&"city.street14", MapPlaces.service_spot(map, &"city.door.drug")), "TEST-ONLY: at the 药铺's door")
	await _settle(tree)
	_check(drug_door != null and not drug_door.in_reach() and drug_door.context_title().is_empty(), "the keeper is out: the door is not knocked at")
	# The keeper's shop page.
	var drug: NpcRuntimeState = _keeper(session, "drug_keeper")
	var vendor: VendorService = _vendor(map, drug)
	_check(vendor != null and drug != null and map.place_player(&"city.street14", MapPlaces.spot(map, &"city.street14", map.runtime_body_for_character(drug.character_id).global_position + Vector2(0, -40), 64.0)), "TEST-ONLY: by the 药铺掌柜")
	await _settle(tree)
	_check(vendor != null and vendor.in_reach(), "he sells at his door")
	# Tea.
	Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.COIN, 400, &"000-test-city-coins") # TEST-ONLY
	var coins: int = _value(session)
	state.recovery.water = 0
	map = await _enter(tree, session, &"city.teahouse", &"city.teahouse.entry")
	await _use(tree, map, &"city.westdoor1.tea", &"city.teahouse", false)
	_check(await _choose(tree, ui, "大碗茶"), "choose the two-wen bowl")
	_close_box(ui)
	map = await _enter(tree, session, &"city.street12", &"city.street12.pawn_clerk.1")
	_check(state.recovery.water == 30 and _value(session) == coins - 2 and _said(_recent(ui, 6), "茉莉花茶"), "两文 a bowl at the 西一门")
	state.recovery.water = 0
	await _use(tree, map, &"city.street12.tea", &"city.street12")
	_check(state.recovery.water == 30 and _value(session) == coins - 4 and _said(_recent(ui, 6), "凉茶发苦"), "and at the 南街's crock")
	# The pawnshop's counter.
	var pawn: HockshopService = map.service(&"city.street12.hockshop") as HockshopService
	_check(pawn != null and map.place_player(&"city.street12", MapPlaces.service_spot(map, &"city.street12.hockshop")), "TEST-ONLY: at the 当铺")
	await _settle(tree)
	_check(pawn != null and pawn.in_reach(), "the 朝奉 is out: the counter is open")
	# Lodging waits for dark.
	await _use(tree, map, &"city.northdoor.lodge", &"city.street16")
	_check(_said(_recent(ui, 4), "天黑了再来") and _value(session) == coins - 4, "the 车马大店 by day: come back after dark")


## At night: the keepers indoors, their doors answer, the 药铺 sells through its door, the 当铺 is shut,
## the two lodging houses take a guest till dawn.
func _test_night(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	_check(session.wait_until_phase([&"night"]) and session.day_phase_id() == &"night", "night falls (%s)" % session.day_phase_id())
	var map: WorldMapController = await _enter(tree, session, &"city.street14", &"city.street14.drug_keeper.1")
	if map == null:
		_check(false, "in 京师 at night")
		return
	map.npc_idle.judge_night()
	await _settle(tree)
	for key: String in KEEPERS:
		_check((_keeper(session, key) == null) == HOMERS.has(key), "%s at night: %s" % [key, "indoors" if HOMERS.has(key) else "still out"])
	# Every door has a standing spot on the 2D map even with the gate guards in place.
	for entry: ServiceDefinition in GameContent.catalog().services_for_map(CITY):
		if entry.kind != &"knock":
			continue
		var shut: KnockService = map.service(entry.service_id) as KnockService
		var spot: Vector2 = MapPlaces.spot(map, entry.zone_id, shut.anchor(), entry.reach)
		_check(spot.is_finite() and map.place_player(entry.zone_id, spot) and shut.in_reach(), "%s reachable at night" % entry.service_id)
	# A shop's door.
	var book: KnockService = map.service(&"city.door.book") as KnockService
	_check(book != null and map.place_player(&"city.xiangguo_gate", MapPlaces.service_spot(map, &"city.door.book")), "TEST-ONLY: at the 书铺's door")
	await _settle(tree)
	_check(book != null and book.in_reach() and book.context_title() == "书铺 · 叩门", "the 书铺's door is there to knock at")
	if book != null:
		book.interact()
		_check(book.last_line.begins_with("你叩了叩门板。"), "shut for the night: %s" % book.last_line)
	# The 药铺 through its door.
	var door: KnockService = map.service(&"city.door.drug") as KnockService
	_check(door != null and map.place_player(&"city.street14", MapPlaces.service_spot(map, &"city.door.drug")), "TEST-ONLY: at the 药铺's door")
	await _settle(tree)
	var vendor: VendorService = null if door == null else _vendor(map, door.keeper())
	_check(door != null and door.in_reach() and vendor != null and not vendor.npc_present(), "the 药铺掌柜 is indoors")
	if door != null and vendor != null:
		Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.SILVER, 10, &"000-night-drug")
		door.interact()
		await _settle(tree)
		_check(door.last_line.contains("药铺掌柜") and vendor.through == door and vendor.in_reach() and vendor.panel.visible, "he sells through the door: %s" % door.last_line)
		var purchase: VendorPurchaseResult = vendor.request_purchase("蛇药")
		_check(purchase.delivered and not _carried(session, &"es2:obj/drug/snake_drug").is_empty(), "bought medicine through the door")
		ui.dismiss_current_panel()
		await _settle(tree)
	# The 当铺.
	var pawn: HockshopService = map.service(&"city.street12.hockshop") as HockshopService
	_check(pawn != null and map.place_player(&"city.street12", MapPlaces.service_spot(map, &"city.street12.hockshop")), "TEST-ONLY: at the 当铺")
	await _settle(tree)
	_check(pawn != null and not pawn.in_reach(), "the 朝奉 is indoors: no counter")
	# The night market keeps the tea stand open.
	var tea: ActService = map.service(&"city.street12.tea") as ActService
	_check(tea != null and map.place_player(&"city.street12", MapPlaces.service_spot(map, &"city.street12.tea")), "TEST-ONLY: at the crock")
	await _settle(tree)
	_check(tea != null and not tea.context_title().is_empty(), "tea still offered through the night")
	# A bed for the night.
	Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.COIN, 200, &"000-test-city-coins") # TEST-ONLY
	var coins: int = _value(session)
	await _use(tree, map, &"city.northdoor.lodge", &"city.street16", false)
	_check(await _choose(tree, ui, "「住。」"), "住 offered at the 车马大店")
	_close_box(ui)
	await _settle(tree)
	_check(_value(session) == coins - 30 and session.day_phase_id() == &"dawn" and _said(_recent(ui, 6), "牲口先醒了"), "三十文, slept till 微曦 (%s)" % session.day_phase_id())
	_check(state != null, "awake")
	session.wait_until_phase([&"midnight"])
	coins = _value(session)
	map = await _enter(tree, session, &"city.inn", &"city.inn.entry")
	await _use(tree, map, &"city.westdoor2.lodge", &"city.inn", false)
	_check(await _choose(tree, ui, "「住。」"), "the inn still takes guests at midnight")
	_close_box(ui)
	await _settle(tree)
	_check(_value(session) == coins - 100 and session.day_phase_id() == &"dawn", "one tael for the upstairs room until dawn")


## Walking the streets draws the table: once a phase at most, nothing in sight.
func _test_street_draw(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	session.wait_until_phase([&"morning"])
	var map: WorldMapController = await _enter(tree, session, &"city.eastdoor1", &"city.eastdoor1.guard.1")
	if map == null:
		_check(false, "in 京师")
		return
	_check(not state.roads.has("city.main#rolls") and session.walk_onto_road(CITY) == null, "coming onto the map draws nothing")
	# Into a street nothing is near: no draw, the phase kept.
	_check(session.walk_into_street(&"city.street8") == null and not state.roads.has("city.main#phase"), "a street nothing is near: nothing used")
	# Into one the bill is near, the 东二门 out of sight.
	var result: RoadHappenings.Result = session.walk_into_street(&"city.street11")
	_check(result != null and int(state.roads.get("city.main#rolls", 0)) == 1 and int(state.roads.get("city.main#phase", 0)) > 0, "a street something is near: one draw (%s)" % [state.roads])
	_check(session.walk_into_street(&"city.street12") == null and int(state.roads.get("city.main#rolls", 0)) == 1, "the same phase: no second draw")
	# Nothing is put up on a street in sight: standing on the 天桥, the seal's pitch cannot begin.
	state.roads.clear()
	_check(map.place_player(&"city.bridge", MapPlaces.zone_centre(map, &"city.bridge")), "TEST-ONLY: on the 天桥")
	await _settle(tree)
	for phase: int in 8:
		state.roads.erase("city.main#phase")
		session.walk_into_street(&"city.street12")
	_check(not state.roads.has(SEAL) and not state.roads.has(THIEF), "eight draws on the 天桥: nothing begins in sight (%s)" % [state.roads])


## The new bill: the crowd, the bill read on the wall, read to the old man, his word of the 废园.
func _test_bill(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	state.roads[BILL] = 1 # TEST-ONLY: the walk that drew it
	var map: WorldMapController = await _enter(tree, session, &"city.eastdoor2", &"city.eastdoor2.bill_oldman.1")
	if map == null:
		_check(false, "at the 东二门")
		return
	_check(_first(session, &"city.eastdoor2", StringName(N + "bill_oldman")) != null and _first(session, &"city.eastdoor2", StringName(N + "bill_runner")) != null and _count_in(session, &"city.eastdoor2", StringName(N + "onlooker")) == 3, "the runner, the old man and three onlookers")
	_check(map.select_landmark(&"city.eastdoor2.landmark.notice") and map.inspect_selected() and ui.inspection_text.text.contains("限十日内赴营听用"), "the bill on the wall")
	ui.dismiss_current_panel()
	state.skills.set_raw_level(&"literate", 0)
	await _use(tree, map, &"city.eastdoor2.bill", &"city.eastdoor2", false)
	_close_box(ui)
	await _settle(tree)
	_check(ui.is_asking() and _index(ui, "「我念给你听。」") < 0 or _locked(ui, "「我念给你听。」"), "one who cannot read cannot read it out")
	_check(await _choose(tree, ui, "「你问别人吧。」") and not state.marks.has("念了布告"), "walked away from")
	_close_box(ui)
	state.skills.set_raw_level(&"literate", 5) # TEST-ONLY: reads
	await _use(tree, map, &"city.eastdoor2.bill", &"city.eastdoor2", false)
	_check(await _choose(tree, ui, "「我念给你听。」"), "read out")
	_close_box(ui)
	_check(state.marks.get("念了布告", 0) == 1 and _said(_recent(ui, 12), "草窠里扔了东西"), "the old man's word of the 废园")
	await _use(tree, map, &"city.eastdoor2.bill", &"city.eastdoor2")
	_check(_said(_recent(ui, 3), "墙塌了半截"), "asked again: where it is")
	# Settled, it is over as the player leaves the map; the crowd is gone the next time.
	await _enter(tree, session, &"snow.square", &"")
	_check(RoadHappenings.is_over(state, BILL), "leaving the city ends it")
	map = await _enter(tree, session, &"city.eastdoor2", &"city.eastdoor2.guard.1")
	_check(_first(session, &"city.eastdoor2", StringName(N + "bill_oldman")) == null and _count_in(session, &"city.eastdoor2", StringName(N + "onlooker")) == 0, "the crowd is gone")


## The quarrel: one who reads 篆 buys the seal for a hundred; the pitch stays.
func _test_seal(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	state.roads[SEAL] = 1 # TEST-ONLY: the walk that drew it
	var map: WorldMapController = await _enter(tree, session, &"city.bridge", &"city.bridge.curio_seller.1")
	if map == null:
		_check(false, "on the 天桥")
		return
	var buyer_id := StringName(N + "curio_buyer")
	var seller_id := StringName(N + "curio_seller")
	_check(_first(session, &"city.bridge", seller_id) != null and _first(session, &"city.bridge", buyer_id) != null, "the seller and the buyer")
	Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.COIN, 400, &"000-test-city-coins") # TEST-ONLY
	var coins: int = _value(session)
	state.skills.set_raw_level(&"literate", 5)
	await _use(tree, map, &"city.bridge.quarrel", &"city.bridge", false)
	_close_box(ui)
	await _settle(tree)
	_check(_locked(ui, "「『瑞芝茶庄』的铺印"), "篆 unread: the cheap offer is not theirs to make")
	_check(await _choose(tree, ui, "走开。") and _first(session, &"city.bridge", buyer_id) != null, "walked away: they go on")
	_close_box(ui)
	state.skills.set_raw_level(&"literate", 25) # TEST-ONLY: reads 篆
	await _use(tree, map, &"city.bridge.quarrel", &"city.bridge", false)
	_check(await _choose(tree, ui, "「『瑞芝茶庄』的铺印"), "a hundred for it")
	_close_box(ui)
	await _settle(tree)
	_check(state.marks.get("买了铜印", 0) == 1 and _value(session) == coins - 100 and not _carried(session, &"native:city/bronze_seal").is_empty() and _first(session, &"city.bridge", buyer_id) == null, "the seal bought for a hundred; the buyer gone")
	await _use(tree, map, &"city.bridge.quarrel", &"city.bridge")
	_check(_said(_recent(ui, 3), "鼻烟壶") and _first(session, &"city.bridge", seller_id) != null, "the pitch stays: old things to look at")
	await _enter(tree, session, &"snow.square", &"")
	map = await _enter(tree, session, &"city.bridge", &"city.bridge.vendor.1")
	_check(RoadHappenings.is_over(state, SEAL) and _first(session, &"city.bridge", seller_id) != null and _first(session, &"city.bridge", buyer_id) == null, "over, and he keeps his pitch on the 天桥")


## The cutpurse: stopped, the purse given back; the 举子 by the 笔墨铺 afterwards, a set of 笔墨 at half price.
func _test_thief(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	state.roads[THIEF] = 1 # TEST-ONLY: the walk that drew it
	var map: WorldMapController = await _enter(tree, session, &"city.street13", &"city.street13.scholar.1")
	if map == null:
		_check(false, "on the street north of the gaol")
		return
	var thief_id := StringName(N + "cutpurse")
	var scholar_id := StringName(N + "scholar")
	_check(_first(session, &"city.street13", thief_id) != null and _first(session, &"city.street13", scholar_id) != null and _first(session, &"city.southdoor", scholar_id) == null, "the cutpurse at the alley, the 举子 in the street")
	await _use(tree, map, &"city.street13.scholar", &"city.street13")
	_check(_said(_recent(ui, 4), "我的盘缠"), "he asks after his purse")
	await _use(tree, map, &"city.street13.alley", &"city.street13", false)
	_check(await _choose(tree, ui, "「怀里揣的什么"), "stopped")
	_close_box(ui)
	await _settle(tree)
	_check(not _carried(session, &"native:city/scholar_purse").is_empty() and _first(session, &"city.street13", thief_id) == null, "the purse dropped, the cutpurse gone")
	await _use(tree, map, &"city.street13.scholar", &"city.street13", false)
	_check(await _choose(tree, ui, "「是你的。拿好。」"), "given back")
	_close_box(ui)
	await _settle(tree)
	_check(state.marks.get("还了举子的盘缠", 0) == 1 and _carried(session, &"native:city/scholar_purse").is_empty() and _first(session, &"city.street13", scholar_id) == null, "his purse is his again; he goes south")
	await _enter(tree, session, &"snow.square", &"")
	map = await _enter(tree, session, &"city.southdoor", &"city.southdoor.scholar.1")
	_check(RoadHappenings.is_over(state, THIEF) and _first(session, &"city.southdoor", scholar_id) != null, "afterwards he is by the 笔墨铺")
	Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.COIN, 50, &"000-test-city-coins") # TEST-ONLY
	var coins: int = _value(session)
	await _use(tree, map, &"city.southdoor.scholar", &"city.southdoor", false)
	_check(await _choose(tree, ui, "笔墨（十五文）"), "half price, once")
	_close_box(ui)
	await _settle(tree)
	_check(_value(session) == coins - 15 and not _carried(session, &"native:city/brush_ink").is_empty() and state.marks.get("举子谢过了", 0) == 1, "a set of 笔墨 for 十五文")
	await _use(tree, map, &"city.southdoor.scholar", &"city.southdoor")
	_check(_said(_recent(ui, 3), "放了榜"), "then small talk")


func _round_trip(tree: SceneTree, session: WorldSessionController, note: String) -> void:
	var snapshot: GameSaveSnapshot = Work.capture(session)
	_check(snapshot != null, "save " + note)
	if snapshot == null:
		return
	var restored: OldPineWorldRestoreResult = OldPineWorldRestoreService.build_candidate(snapshot, tree.root)
	_check(restored.succeeded(), "restore " + note)
	if restored.succeeded():
		var fresh: WorldSessionController = restored.candidate
		_check(fresh.activate_restore_candidate(), "activate " + note)
		_check(GameSaveJsonCodec.encode(Work.capture(fresh)).text == GameSaveJsonCodec.encode(snapshot).text, "exact snapshot: " + note)
		fresh.free()


func _intercept(tree: SceneTree, session: WorldSessionController) -> WorldMapController:
	session.wait_until_phase([&"morning"])
	session.player_runtime().state.roads[THIEF] = 1
	session.player_runtime().state.roads["city.main#phase"] = session.day_clock().phase_index() + 1
	var map: WorldMapController = await _enter(tree, session, &"city.street13", &"city.street13.scholar.1")
	await _use(tree, map, &"city.street13.alley", &"city.street13", false)
	_check(await _choose(tree, session.shared_ui(), "「怀里揣的什么"), "stopped in the alley")
	_close_box(session.shared_ui())
	await _settle(tree)
	return map


func _test_keep(tree: SceneTree, session: WorldSessionController) -> void:
	var map: WorldMapController = await _intercept(tree, session)
	var ui: SharedGameplayUI = session.shared_ui()
	var state: CharacterState = session.player_runtime().state
	await _use(tree, map, &"city.street13.scholar", &"city.street13", false)
	_check(await _choose(tree, ui, "「你认错了。"), "keep offered")
	_check(ui.is_asking() and not state.marks.has("留下了举子的盘缠"), "nothing taken for good before confirmation")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	_close_box(ui)
	var purse: StringName = _carried(session, &"native:city/scholar_purse")
	_check(state.marks.has("留下了举子的盘缠") and not purse.is_empty(), "kept after confirmation")
	await _round_trip(tree, session, "kept purse")
	var shop: HockshopService = map.service(&"city.street12.hockshop") as HockshopService
	_check(map.place_player(&"city.street12", MapPlaces.service_spot(map, shop.service_id())), "at the south street counter")
	await _settle(tree)
	var before: int = _value(session)
	shop.interact()
	shop.select_item(purse)
	shop.request_confirmation()
	shop.confirm_sale()
	_check(_value(session) == before + 40 and _carried(session, &"native:city/scholar_purse").is_empty(), "the counter paid exactly forty wen")
	shop.close_panel()
	await _enter(tree, session, &"snow.square", &"")
	map = await _enter(tree, session, &"city.southdoor", &"city.southdoor.scholar.1")
	await _use(tree, map, &"city.southdoor.scholar", &"city.southdoor")
	_check(RoadHappenings.is_over(state, THIEF) and _said(_recent(ui, 4), "低下头接着摆他的书") and not state.marks.has("还了举子的盘缠"), "he remembers even after the sale")
	await _round_trip(tree, session, "sold purse at the south gate")


func _test_late_return(tree: SceneTree, session: WorldSessionController) -> void:
	var map: WorldMapController = await _intercept(tree, session)
	var state: CharacterState = session.player_runtime().state
	await _enter(tree, session, &"snow.square", &"")
	_check(RoadHappenings.is_on(state, THIEF), "leaving before deciding does not settle the purse")
	map = await _enter(tree, session, &"city.eastdoor1", &"city.eastdoor1.guard.1")
	session.wait_until_phase([&"noon"])
	session.walk_into_street(&"city.street8")
	_check(state.marks.has("没管举子的盘缠") and RoadHappenings.is_over(state, THIEF), "the ignored scholar went south")
	await _use(tree, map, &"city.southdoor.scholar", &"city.southdoor", false)
	_check(await _choose(tree, session.shared_ui(), "「是你的。拿好。」"), "still returnable beside the stationer")
	_close_box(session.shared_ui())
	await _settle(tree)
	_check(state.marks.has("还了举子的盘缠") and _carried(session, &"native:city/scholar_purse").is_empty(), "returned late, once")
	await _round_trip(tree, session, "late return")


func _test_south_gate(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	state.roads[THIEF] = 1
	var map: WorldMapController = await _enter(tree, session, &"city.southdoor", &"city.southdoor.scholar.1")
	_check(session.walk_into_street(&"city.southdoor") == null and not state.marks.has("没管举子的盘缠"), "neither books nor scholar pop up underfoot")
	_check(map.place_player(&"city.eastdoor1", MapPlaces.zone_centre(map, &"city.eastdoor1")), "away from both places")
	session.walk_into_street(&"city.eastdoor1")
	_check(_first(session, &"city.southdoor", &"native.npc.city_scholar") != null and state.marks.has("没管举子的盘缠"), "scholar there without changing maps")


## Replay both crossings from one snapshot, so even the session's item IDs and clock match.
func _test_route(tree: SceneTree) -> void:
	var original: Vector2i = tree.root.size
	var baseline: Array[String] = []
	var seed: int = 1
	while RoadHappenings.draw(seed, CITY, 1, 0, 3) != 0:
		seed += 1
	var session: WorldSessionController = await _session(tree, seed)
	session.wait_until_phase([&"morning"])
	var first: WorldMapController = await _enter(tree, session, &"city.wumen", &"city.wumen.guard.1")
	_check(first.place_player(&"city.wumen", Vector2(1096, 2960)), "start at 午门")
	await _settle(tree)
	var initial: GameSaveSnapshot = Work.capture(session)
	session.free()
	await tree.process_frame
	_check(initial != null, "starting save at 午门")
	if initial == null:
		return
	for left: bool in [false, true]:
		tree.root.size = Vector2i(960, 540) if left else Vector2i(1280, 720)
		var restored: OldPineWorldRestoreResult = OldPineWorldRestoreService.build_candidate(initial, tree.root)
		_check(restored.succeeded(), "the same save on each side")
		if not restored.succeeded():
			break
		var replay: WorldSessionController = restored.candidate
		_check(replay.activate_restore_candidate(), "activate route")
		replay.set_process(false)
		replay.configure_npc_ambience_random_source(SouthRoad.Still.new())
		await MapPlaces.until_built(tree, replay)
		var map: WorldMapController = replay.active_map() as WorldMapController
		var view: WorldVoxelView = map.get_node("MapView") as WorldVoxelView
		view.set_view_side(left, true)
		var state: CharacterState = replay.player_runtime().state
		_check(map.place_player(&"city.wumen", Vector2(1096, 2960)), "west end of 午门")
		await _settle(tree)
		_check(await MapPlaces.drive(tree, map, Vector2(1040, 2960)), "walk west into street4")
		_check(replay.player_runtime().world_location().zone_id == &"city.street4", "crossed into street4")
		_check(state.roads.is_empty(), "the scholar is within the protected distance from either side")
		await _settle(tree)
		var west: String = GameSaveJsonCodec.encode(Work.capture(replay)).text
		# Crossing onto the bridge from the west brings a real draw in both views.
		_check(map.place_player(&"city.street12", Vector2(1040, 3696)), "west of the bridge")
		await _settle(tree)
		_check(await MapPlaces.drive(tree, map, Vector2(1110, 3696)), "east onto the bridge")
		_check(int(state.roads.get("city.main#rolls", 0)) == 1, "one roll on the clear approach")
		_check(state.roads.has(BILL), "the seeded draw brings the bill")
		await _settle(tree)
		var bridge: String = GameSaveJsonCodec.encode(Work.capture(replay)).text
		_check(not west.is_empty() and not bridge.is_empty(), "both crossings saved")
		if not left:
			baseline = [west, bridge]
		else:
			_check(baseline == [west, bridge], "same complete saves in both views and window sizes")
		_check(replay.pass_game_time(DayClock.DAY_SECONDS) and not state.roads.has("city.main#phase"), "tomorrow's same hour has a fresh draw")
		replay.free()
		await tree.process_frame
	tree.root.size = original


# ------------------------------------------------------------------------------------------------

func _keeper(session: WorldSessionController, key: String) -> NpcRuntimeState:
	var inside: Dictionary = {"tea_host": &"city.tea_hall", "inn_boy": &"city.inn_hall"}
	var map: WorldMapController = session.world_map_of(inside.get(key, CITY))
	if map == null:
		return null
	for npc: NpcRuntimeState in map.resident_npcs():
		if npc.exists_in_map and NpcDefinition.unnamed_id(npc.definition().definition_id) == StringName(N + key):
			return npc
	return null


func _vendor(map: WorldMapController, npc: NpcRuntimeState) -> VendorService:
	for service: WorldService in map.service_nodes:
		var vendor: VendorService = service as VendorService
		if vendor != null and npc != null and vendor.npc == npc:
			return vendor
	return null


## Whether the option whose text begins with `prefix` is shown locked (not to be taken).
func _locked(ui: SharedGameplayUI, prefix: String) -> bool:
	if not ui.is_asking():
		return false
	for button: Button in ui.confirm_prompt.choice_buttons:
		if button.visible and button.text.begins_with(prefix):
			return button.disabled
	return false


func _choose(tree: SceneTree, ui: SharedGameplayUI, prefix: String) -> bool:
	if not ui.is_asking():
		_close_box(ui)
		await _settle(tree)
	var index: int = _index(ui, prefix)
	if index < 0 or ui.confirm_prompt.choice_buttons[index].disabled:
		return false
	ui.confirm_prompt.choice_buttons[index].pressed.emit()
	await _settle(tree)
	return true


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


func _value(session: WorldSessionController) -> int:
	var total: int = 0
	for row: PlayerInventoryRowProjection in session.player_inventory_rows():
		var denomination: CurrencyDenomination.Value = GameContent.catalog().denomination_of(row.item_definition_id)
		if denomination != CurrencyDenomination.Value.UNSUPPORTED:
			total += row.amount * GameContent.catalog().currency_item(denomination).currency_base_value
	return total


func _enter(tree: SceneTree, session: WorldSessionController, zone_id: StringName, point_id: StringName) -> WorldMapController:
	var map: WorldMapController = MapPlaces.enter(session, zone_id, point_id) if not point_id.is_empty() else await MapPlaces.go_to(tree, session, zone_id)
	await _settle(tree)
	return map


func _use(tree: SceneTree, map: WorldMapController, service_id: StringName, zone_id: StringName, close: bool = true) -> void:
	var act: ActService = null if map == null else map.service(service_id) as ActService
	_check(act != null and map.place_player(zone_id, MapPlaces.service_spot(map, service_id)), "TEST-ONLY: at %s" % service_id)
	await _settle(tree)
	if act != null:
		act.interact()
	await _settle(tree)
	if close:
		_close_box(map.hud())


func _count_in(session: WorldSessionController, zone_id: StringName, definition_id: StringName) -> int:
	var found: int = 0
	var map: WorldMapController = session.world_map_of(MapPlaces.map_of(zone_id))
	if map == null:
		return 0
	for npc: NpcRuntimeState in map.npc_runtimes():
		if NpcDefinition.unnamed_id(npc.definition().definition_id) == definition_id and npc.world_location().zone_id == zone_id and npc.exists_in_map and not npc.has_flag(NpcDefinition.FLAG_GONE):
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


func _session(tree: SceneTree, seed: int = 0) -> WorldSessionController:
	var session: WorldSessionController = (load("res://scenes/world/oldpine/oldpine_world_session.tscn") as PackedScene).instantiate()
	session.configure_source_entry("京师门", CharacterState.GENDER_MALE)
	session.deterministic_combat_seed = true
	session.deterministic_npc_seed = true
	session.deterministic_world_interaction_seed = true
	if seed != 0:
		session.world_interaction_seed = seed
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
