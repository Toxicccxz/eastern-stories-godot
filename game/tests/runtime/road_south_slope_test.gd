extends RefCounted

## 路乙「老松岭南坡」(计划 build/plans/路_计划.md §3 §4; DECISIONS「老松岭南坡」): the way ES2 half-built
## between 老松岭's slope (spath4.c) and 乔阴's 北门 (n_gate.c) is a map of its own, open from the start,
## walked both ways. Its happenings, each met and each left: 柴税 (paid, a word from one who paid 常老大's
## toll, or a fight; the 樵夫 tells of the pool — left, his load lies by the road and then he is back),
## the lamps on the bund by night and their new-turned earth by day (shouted off, watched out or fought;
## the bundle dug, kept, handed to 乔阴's 巡捕 or asked back by the two men), the old farmer burning paper
## (heard: a 见闻 on 志怪甲's chain; passed: cold ashes). The pool behind the thicket is found by the
## water's sound; 拳掌 practised under its falls goes half as much again; the 荒龛's tassel is only read.

const MapPlaces := preload("res://tests/support/map_places.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const Finance := preload("res://tests/runtime/snow_finance_test.gd")
const RealFight := preload("res://tests/support/real_fight.gd")
const Arrival := preload("res://tests/support/story_arrival.gd")
const SLOPE: StringName = &"oldpine.south_slope"
const PINES: StringName = &"oldpine.south_slope.pines"
const POOL: StringName = &"oldpine.south_slope.pool"
const TERRACES: StringName = &"oldpine.south_slope.terraces"
const FOOT: StringName = &"oldpine.south_slope.foot"
const UPPER: StringName = &"oldpine.outdoor.slope"
const GATE: StringName = &"choyin.n_gate"
const WOODCUTTER: StringName = &"snow.npc.woodcutter"
const BANDIT: StringName = &"oldpine.npc.bandit"
const DIGGER: StringName = &"native.npc.slope_digger"
const OLD_FARMER: StringName = &"snow.npc.old_farmer"
const FARMER: StringName = &"snow.npc.farmer"
const BUNDLE: StringName = &"native:oldpine/oilcloth_bundle"
const TOLL: String = "oldpine.south_slope/toll"
const LAMPS: String = "oldpine.south_slope/lamps"
const EARTH: String = "oldpine.south_slope/earth"
const PAPER: String = "oldpine.south_slope/paper"
const NIGHT: Array[StringName] = [&"night", &"midnight"]

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_data()
	_test_table()
	for test: Callable in [_test_both_ends, _test_toll_paid, _test_toll_left, _test_toll_word, _test_toll_fought, _test_toll_struck, _test_lamps_shouted, _test_lamps_watched, _test_lamps_fought, _test_lamps_by_daylight, _test_earth_by_day, _test_paper, _test_pool_and_falls]:
		var session: WorldSessionController = await _session(tree)
		await test.call(tree, session)
		session.free()
		await tree.process_frame
	return {"assertions": _count, "failures": _failures.duplicate()}


func _test_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	for zone_id: StringName in [PINES, POOL, TERRACES, FOOT]:
		_check(catalog.zone(zone_id) != null and catalog.zone(zone_id).map_id == SLOPE, "%s is the south slope's" % zone_id)
	_check(catalog.room(&"native:oldpine/south_pines").short == "松林坡道" and catalog.room(&"native:oldpine/south_foot").short == "北门外", "its rooms are native")
	_check(catalog.room(&"es2:d/oldpine/spath4").long.contains("这是一条笔直的坡道，北高南低") and catalog.room(&"es2:d/oldpine/spath4").exits().keys() == ["south"], "spath4.c's own text and its one exit as they were (its way to the 北门 is commented out there)")
	var down: PortalDefinition = catalog.portal(&"oldpine.spath4.south")
	var up: PortalDefinition = catalog.portal(&"oldpine.south_slope.north")
	_check(down != null and down.destination_zone_id == PINES and up != null and up.destination_zone_id == UPPER, "老松岭's slope and the south slope lead to each other")
	var out: PortalDefinition = catalog.portal(&"oldpine.south_slope.south")
	var back: PortalDefinition = catalog.portal(&"choyin.n_gate.north")
	_check(out != null and out.destination_zone_id == GATE and back != null and back.destination_zone_id == FOOT, "the slope's foot and 乔阴's 北门 lead to each other")
	var thicket: DoorDefinition = catalog.door(&"oldpine.south_slope.thicket")
	_check(thicket != null and thicket.found_by == "南坡的潭子" and not thicket.operable, "the thicket is a way found, worked by no hand")
	var spots: Array[PracticeSpotDefinition] = catalog.practice_spots_for_map(SLOPE)
	_check(spots.size() == 1 and spots[0].percent == 150 and spots[0].zone_id == POOL and spots[0].skill_ids == [&"unarmed"] and spots[0].kinds == [&"practice"], "the falls: 拳掌 practised, half as much again")
	_check(catalog.npc(DIGGER) != null and catalog.npc(DIGGER).legacy_source_path.begins_with("native:"), "the men with lanterns are native")
	_check(catalog.npc(OLD_FARMER) != null and catalog.npc(OLD_FARMER).legacy_source_path == "d/snow/npc/old_farmer.c", "the 老农夫 is ES2's (d/snow/npc/old_farmer.c, placed nowhere there)")
	_check(catalog.item(BUNDLE) != null and catalog.item(BUNDLE).value == 60, "the bundle sells for 六十文")
	var waypost: WorldLandmarkDefinition = catalog.landmark(&"oldpine.outdoor.landmark.clearing_waypost")
	_check(waypost != null and waypost.description_for({}).contains("往南，下坡道，去乔阴县城。"), "the clearing's waypost names 乔阴")


## The table by its rule alone: what a walk onto the slope may draw by day and by night, and what leaving does.
func _test_table() -> void:
	var table: RoadHappeningTable = GameContent.catalog().road_table_for_map(SLOPE)
	_check(table != null and table.one_in == 3 and table.happenings.size() == 4, "the slope's table: about one walk in three")
	if table == null:
		return
	_check(table.happening(&"lamps").when != null and table.happening(&"earth").when != null and table.happening(&"toll").when == null and table.happening(&"paper").when != null, "the lamps by night, their earth and the old farmer by day (天黑以前进城去); 柴税 any hour")
	_check(table.happening(&"toll").passes == ["柴担还在路边", "樵夫回来了"] and table.happening(&"lamps").passes == ["田埂上埋了东西", "田埂的坑空了"] and table.happening(&"earth").passes == ["田埂的坑空了"] and table.happening(&"paper").passes == ["土地龛前的纸灰"], "what leaving each does, by marks")
	var nothing: Callable = func(_entry: JournalEntryDefinition) -> bool: return false
	# 柴税 left: the load by the road, then the 樵夫 back.
	var left := CharacterState.new()
	left.roads[TOLL] = 1
	var first: RoadHappenings.Result = RoadHappenings.walk_in(left, table, 1, nothing)
	_check(first.stays == &"toll" and first.passed == "柴担还在路边", "柴税 left: the load lies by the road the next time")
	var second: RoadHappenings.Result = RoadHappenings.walk_in(left, table, 1, nothing)
	_check(second.ended == &"toll" and second.passed == "樵夫回来了" and RoadHappenings.is_over(left, TOLL), "and the time after he is back")
	# The lamps left: the earth, then the empty hole.
	var night := CharacterState.new()
	night.roads[LAMPS] = 1
	first = RoadHappenings.walk_in(night, table, 1, nothing)
	second = RoadHappenings.walk_in(night, table, 1, nothing)
	_check(first.stays == &"lamps" and first.passed == "田埂上埋了东西" and second.ended == &"lamps" and second.passed == "田埂的坑空了", "the lamps left: new-turned earth, then an empty hole")
	# The earth found by day and left: the hole at once; and the paper: cold ashes.
	var day := CharacterState.new()
	day.roads[EARTH] = 1
	first = RoadHappenings.walk_in(day, table, 1, nothing)
	_check(first.ended == &"earth" and first.passed == "田埂的坑空了", "the earth left by day: an empty hole the next time")
	var ash := CharacterState.new()
	ash.roads[PAPER] = 1
	first = RoadHappenings.walk_in(ash, table, 1, nothing)
	_check(first.ended == &"paper" and first.passed == "土地龛前的纸灰", "the old farmer passed by: cold ashes the next time")


## 空地 → 下坡道 → 南坡 → 北门, and back up: on foot both ways, the walk onto the slope drawing its table.
func _test_both_ends(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var upper: WorldMapController = await _enter(tree, session, UPPER, &"oldpine.outdoor.slope.south_return")
	_check(upper != null and session.active_map_id() == &"oldpine.outdoor", "TEST-ONLY: at the foot of 老松岭's slope")
	_check(await MapPlaces.take_passage(tree, upper, &"oldpine.spath4.south") and session.active_map_id() == SLOPE and session.player_runtime().world_location().zone_id == PINES, "south off the slope onto the south slope")
	_check(int(state.roads.get("oldpine.south_slope#rolls", 0)) == 1, "walking onto it drew once: %s" % [state.roads])
	var slope: WorldMapController = session.active_map() as WorldMapController
	_check(_count_in(session, TERRACES, FARMER) == 2, "two of sroad2.c's 农夫 in the fields")
	var thicket: WorldDoor = slope.door(&"oldpine.south_slope.thicket")
	_check(thicket != null and not thicket.is_open(), "the thicket stands shut")
	state.roads.clear() # TEST-ONLY: a quiet road for the walk
	_check(slope.place_player(FOOT, slope.resolve_spawn_marker(&"oldpine.south_slope.foot.south_entry").global_position), "TEST-ONLY: at the slope's foot")
	await _settle(tree)
	_check(await MapPlaces.take_passage(tree, slope, &"oldpine.south_slope.south") and session.active_map_id() == &"choyin.town" and session.player_runtime().world_location().zone_id == GATE, "south under 乔阴's 北门")
	var town: WorldMapController = session.active_map() as WorldMapController
	_check(town.runtime_player_body().global_position.distance_to(town.resolve_spawn_marker(&"choyin.n_gate.slope_arrival").global_position) < 48.0, "set down inside the arch")
	_check(await MapPlaces.take_passage(tree, town, &"choyin.n_gate.north") and session.active_map_id() == SLOPE and session.player_runtime().world_location().zone_id == FOOT, "and north out of it again")
	slope = session.active_map() as WorldMapController
	_check(slope.place_player(PINES, slope.resolve_spawn_marker(&"oldpine.south_slope.pines.north_entry").global_position), "TEST-ONLY: at the slope's top")
	await _settle(tree)
	_check(await MapPlaces.take_passage(tree, slope, &"oldpine.south_slope.north") and session.active_map_id() == &"oldpine.outdoor" and session.player_runtime().world_location().zone_id == UPPER, "north up onto 老松岭's slope")


## 柴税 paid: thirty 文, the two go, he tells of the pool and its way is found; afterwards he works the bend.
func _test_toll_paid(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	state.roads[TOLL] = 1 # TEST-ONLY: the walk that drew it
	var slope: WorldMapController = await _enter(tree, session, PINES, &"oldpine.south_slope.pines.north_entry")
	_check(_first(session, PINES, WOODCUTTER) != null and _count_in(session, PINES, BANDIT) == 2, "the 樵夫 and two 探哨 at the first bend")
	var thicket: WorldDoor = slope.door(&"oldpine.south_slope.thicket")
	await _use(tree, slope, &"oldpine.south_slope.toll", PINES, false)
	await _asked(tree, ui)
	_check(_said(_recent(ui, 8), "三十文") and ui.is_asking() and _index(ui, "「这三十文我替他给。」") >= 0 and _index(ui, "「常老大那里") < 0, "the tax asked; no word to say for one who never paid 常老大")
	_check(_value(session) < 30, "a new character has not thirty 文")
	_check(await _choose(tree, ui, "「这三十文我替他给。」"), "paying offered")
	_close_box(ui)
	_check(_said(_recent(ui, 4), "凑不出三十文") and _count_in(session, PINES, BANDIT) == 2 and not state.marks.has("替樵夫给了柴税"), "too poor: said, nothing settled")
	Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.COIN, 80, &"000-test-slope-coins") # TEST-ONLY
	await _use(tree, slope, &"oldpine.south_slope.toll", PINES, false)
	_check(await _choose(tree, ui, "「这三十文我替他给。」"), "asked again")
	_close_box(ui)
	_check(_value(session) == 50, "thirty 文 paid, once")
	_check(state.marks.get("替樵夫给了柴税", 0) == 1 and _count_in(session, PINES, BANDIT) == 0, "paid: the two go up into the trees")
	_check(state.marks.get("樵夫谢过了", 0) == 1 and state.marks.get("南坡的潭子", 0) == 1 and _said(_recent(ui, 10), "顺着水声往东钻"), "he tells of the pool: %s" % [_recent(ui, 6)])
	await _settle(tree)
	_check(thicket != null and thicket.is_open(), "told of it, the way through the thicket is found")
	session.record_journal()
	_check(state.journal.has("oldpine.south_slope.pool/told"), "on the 见闻")
	# Settled, it ends as the player leaves; he is at his work at the bend from then on.
	await _enter(tree, session, UPPER, &"oldpine.outdoor.slope.south_return")
	_check(RoadHappenings.is_over(state, TOLL), "leaving the slope ends it")
	slope = await _enter(tree, session, PINES, &"oldpine.south_slope.pines.north_entry")
	_check(_first(session, PINES, WOODCUTTER) != null and _count_in(session, PINES, BANDIT) == 0, "the 樵夫 at the bend afterwards, nobody else")
	await _use(tree, slope, &"oldpine.south_slope.toll", PINES)
	_check(_said(_recent(ui, 3), "第二个拐角"), "he says where again")


## 柴税 walked away from: his load by the road and nobody by it, then the 樵夫 back at his work.
func _test_toll_left(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var slope: WorldMapController = await _enter(tree, session, PINES, &"oldpine.south_slope.pines.north_entry")
	_check(_first(session, PINES, WOODCUTTER) != null and _count_in(session, PINES, BANDIT) == 0, "a quiet day: the 樵夫 at his work at the first bend, nobody else")
	await _use(tree, slope, &"oldpine.south_slope.toll", PINES)
	_check(_said(_recent(ui, 3), "就是拐得多") and not state.marks.has("南坡的潭子"), "he tells the way, nothing of the pool")
	state.roads[TOLL] = 1 # TEST-ONLY: the walk that drew it
	await _enter(tree, session, UPPER, &"oldpine.outdoor.slope.south_return")
	slope = await _enter(tree, session, PINES, &"oldpine.south_slope.pines.north_entry")
	_check(_first(session, PINES, WOODCUTTER) != null and _count_in(session, PINES, BANDIT) == 2, "the scene: him and two 探哨")
	# Walked away from once: the load by the road, nobody by it.
	var result: RoadHappenings.Result = session.walk_onto_road(SLOPE)
	_check(result != null and result.stays == &"toll" and state.marks.get("柴担还在路边", 0) == 1, "left: the load lies by the road")
	await _enter(tree, session, UPPER, &"oldpine.outdoor.slope.south_return")
	slope = await _enter(tree, session, PINES, &"oldpine.south_slope.pines.north_entry")
	session.record_journal()
	_check(_first(session, PINES, WOODCUTTER) == null and _count_in(session, PINES, BANDIT) == 0, "nobody at the bend")
	_check(not RoadHappenings.is_over(state, TOLL) and state.roads.get(TOLL, 0) > 0, "and it is not over yet: %s / %s" % [state.roads, state.marks.keys()])
	var talk: ActService = slope.service(&"oldpine.south_slope.toll") as ActService
	var load: ActService = slope.service(&"oldpine.south_slope.load") as ActService
	_check(talk != null and not talk.offers_player() and load != null and load.offers_player(), "only the load to look at")
	await _use(tree, slope, &"oldpine.south_slope.load", PINES)
	_check(_said(_recent(ui, 3), "没有人来收"), "the load, as it was left")
	result = session.walk_onto_road(SLOPE)
	_check(result != null and result.ended == &"toll" and state.marks.get("樵夫回来了", 0) == 1, "the time after, he is back: %s" % [state.roads])
	await _enter(tree, session, UPPER, &"oldpine.outdoor.slope.south_return")
	slope = await _enter(tree, session, PINES, &"oldpine.south_slope.pines.north_entry")
	load = slope.service(&"oldpine.south_slope.load") as ActService
	_check(_first(session, PINES, WOODCUTTER) != null and load != null and not load.offers_player(), "the 樵夫 at his work, the load gone")
	await _use(tree, slope, &"oldpine.south_slope.toll", PINES)
	_check(_said(_recent(ui, 4), "那天你也在这坡上") and not state.marks.has("南坡的潭子"), "he says so, and tells nothing of the pool: %s" % [_recent(ui, 4)])


## A word from one who paid 常老大's toll at the keep's gate.
func _test_toll_word(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	state.roads[TOLL] = 1
	state.marks["老松寨的过路钱"] = 1 # TEST-ONLY: 第一章's toll paid at the keep's gate
	var slope: WorldMapController = await _enter(tree, session, PINES, &"oldpine.south_slope.pines.north_entry")
	_check(_count_in(session, PINES, BANDIT) == 2, "the scene")
	var before: int = ui.log_lines().size()
	await _use(tree, slope, &"oldpine.south_slope.toll", PINES, false)
	_check(await _choose(tree, ui, "「常老大那里"), "the word offered to one who paid 常老大")
	_close_box(ui)
	session.record_journal()
	_check(state.marks.get("说了一句放了樵夫", 0) == 1 and _count_in(session, PINES, BANDIT) == 0 and state.marks.get("南坡的潭子", 0) == 1 and _said(ui.log_lines().slice(before), "给你这个面子"), "let go for a word")
	_check(not state.marks.has("跟柴税的喽啰动了手"), "no fight")


## 柴税 fought: the two beaten with real numbers, the 樵夫 thanks all the same.
func _test_toll_fought(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	state.roads[TOLL] = 1
	var slope: WorldMapController = await _enter(tree, session, PINES, &"oldpine.south_slope.pines.north_entry")
	RealFight.ready_player(session, Arrival.exploring(&"main.chapter2"))
	await _use(tree, slope, &"oldpine.south_slope.toll", PINES, false)
	_check(await _choose(tree, ui, "「把手从他身上拿开。」"), "the fight offered")
	_close_box(ui)
	for second: int in 4:
		if session.combat_encounter_coordinator().has_active_encounter():
			break
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
	_check(session.combat_encounter_coordinator().has_active_encounter() and _against(session, slope, BANDIT) == 2, "both fall on the player at once (进门一起上): %d" % _against(session, slope, BANDIT))
	var steps: int = RealFight.fight_out(session)
	await _settle(tree)
	session.advance_npc_heartbeat(1.0)
	await _settle(tree)
	session.record_journal()
	_check(steps < RealFight.MAX_STEPS and RealFight.player_stands(session), "fought out, the player standing (%d steps)" % steps)
	_check(state.marks.get("跟柴税的喽啰动了手", 0) == 1 and state.marks.get("柴税的喽啰倒了", 0) == 1 and _count_in(session, PINES, BANDIT) == 0, "both down: 柴税的喽啰倒了 (%s)" % [state.marks.keys()])
	await _use(tree, slope, &"oldpine.south_slope.toll", PINES)
	_check(state.marks.get("樵夫谢过了", 0) == 1 and state.marks.get("南坡的潭子", 0) == 1, "the 樵夫 thanks, and tells of the pool")


## 柴税, the two fallen on unasked (攻击, not the scene's word): beaten all the same. The slope left before
## the 樵夫 is spoken to: he thanks the next time (复查: the thanks was lost, the beating not known).
func _test_toll_struck(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	state.roads[TOLL] = 1
	var slope: WorldMapController = await _enter(tree, session, PINES, &"oldpine.south_slope.pines.north_entry")
	var woodcutter: NpcRuntimeState = _first(session, PINES, WOODCUTTER)
	_check(woodcutter != null and GameContent.catalog().spawn(woodcutter.spawn_id).stays and not slope.npc_life.random_move(woodcutter), "the 樵夫 keeps to his bend: his chat's random_move() does nothing here")
	_check(not GameContent.catalog().spawn(&"snow.herbshop_house.herbshop.woodcutter").stays if GameContent.catalog().spawn(&"snow.herbshop_house.herbshop.woodcutter") != null else true, "ES2's own spawns wander as they did")
	RealFight.ready_player(session, Arrival.exploring(&"main.chapter2"))
	for round: int in 2:
		var bandit: NpcRuntimeState = _standing(session, PINES, BANDIT)
		if bandit == null:
			break
		var beside: Vector2 = MapPlaces.spot(slope, PINES, slope.npcs.runtime_body_for_character(bandit.character_id).global_position, 64.0)
		_check(beside.is_finite() and slope.place_player(PINES, beside), "TEST-ONLY: beside a 探哨")
		await tree.physics_frame
		slope.select_npc(bandit.character_id)
		_check(slope.attack_selected().outcome == CombatSliceInitiationResult.Outcome.COMPLETED, "fallen on unasked")
		var steps: int = RealFight.fight_out(session, true)
		await _settle(tree)
		_check(steps < RealFight.MAX_STEPS and RealFight.player_stands(session), "fought out (%d steps)" % steps)
	session.record_journal()
	_check(not state.marks.has("跟柴税的喽啰动了手") and state.marks.get("柴税的喽啰倒了", 0) == 1 and _standing(session, PINES, BANDIT) == null, "both down without the scene's word: %s" % [state.marks.keys()])
	await _enter(tree, session, UPPER, &"oldpine.outdoor.slope.south_return")
	_check(RoadHappenings.is_over(state, TOLL) and not state.marks.has("樵夫谢过了"), "beaten: over as the slope is left, the 樵夫 not yet spoken to")
	slope = await _enter(tree, session, PINES, &"oldpine.south_slope.pines.north_entry")
	await _use(tree, slope, &"oldpine.south_slope.toll", PINES)
	_check(state.marks.get("樵夫谢过了", 0) == 1 and state.marks.get("南坡的潭子", 0) == 1, "he thanks the next time, and tells of the pool")


## The lamps, shouted off: the bundle dug and kept; the two come back for it by night and are given it.
func _test_lamps_shouted(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	_night(session)
	state.roads[LAMPS] = 1
	var slope: WorldMapController = await _enter(tree, session, TERRACES, &"oldpine.south_slope.terraces.farmer.2")
	_check(_count_in(session, TERRACES, DIGGER) == 2, "two men with lanterns on the bund by night")
	var earth: ActService = slope.service(&"oldpine.south_slope.fresh_earth") as ActService
	_check(earth != null and not earth.offers_player(), "nothing to dig while they are at it")
	await _use(tree, slope, &"oldpine.south_slope.lamps", TERRACES, false)
	_check(await _choose(tree, ui, "大喝一声。"), "shouting offered")
	_close_box(ui)
	await _settle(tree)
	_check(state.marks.get("喝走了埋东西的", 0) == 1 and _count_in(session, TERRACES, DIGGER) == 0, "shouted at, they run")
	session.record_journal()
	_check(earth.offers_player(), "the earth they left can be dug")
	await _use(tree, slope, &"oldpine.south_slope.fresh_earth", TERRACES)
	_check(state.marks.get("挖了油布包", 0) == 1 and not _carried(session, BUNDLE).is_empty(), "dug: the bundle in hand")
	await _use(tree, slope, &"oldpine.south_slope.fresh_earth", TERRACES)
	_check(_said(_recent(ui, 2), "里头已经空了"), "dug once")
	# Kept: over as the player leaves; they are back the next night.
	await _enter(tree, session, UPPER, &"oldpine.outdoor.slope.south_return")
	_check(RoadHappenings.is_over(state, LAMPS), "leaving the slope ends it")
	_night(session)
	slope = await _enter(tree, session, TERRACES, &"oldpine.south_slope.terraces.farmer.2")
	_check(_count_in(session, TERRACES, DIGGER) == 2, "kept: the two are back by night, looking")
	await _use(tree, slope, &"oldpine.south_slope.lamps", TERRACES, false)
	_check(_said(_recent(ui, 4), "东西是你拿的"), "they ask")
	_check(await _choose(tree, ui, "把油布包还给他们。"), "giving it back offered to one who carries it")
	_close_box(ui)
	await _settle(tree)
	_check(state.marks.get("寻包的人了结", 0) == 1 and _carried(session, BUNDLE).is_empty() and _count_in(session, TERRACES, DIGGER) == 0, "given back: they go, the bundle with them")


## The lamps, watched out: dug afterwards and handed to 乔阴's 巡捕; nobody comes looking.
func _test_lamps_watched(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	_night(session)
	state.roads[LAMPS] = 1
	var slope: WorldMapController = await _enter(tree, session, TERRACES, &"oldpine.south_slope.terraces.farmer.2")
	await _use(tree, slope, &"oldpine.south_slope.lamps", TERRACES, false)
	_check(await _choose(tree, ui, "伏在田埂后头"), "watching offered")
	_close_box(ui)
	await _settle(tree)
	_check(state.marks.get("看着埋完了", 0) == 1 and _count_in(session, TERRACES, DIGGER) == 0 and _said(_recent(ui, 4), "过了这阵风头再来取"), "watched: they finish and go")
	await _use(tree, slope, &"oldpine.south_slope.fresh_earth", TERRACES)
	var bundle: StringName = _carried(session, BUNDLE)
	_check(not bundle.is_empty(), "dug afterwards")
	var town: WorldMapController = await _enter(tree, session, GATE, &"choyin.n_gate.slope_arrival")
	_check(RoadHappenings.is_over(state, LAMPS), "over as the slope is left")
	var police: NpcRuntimeState = town.find_resident_npc(&"choyin.n_gate.yamen_po.1.character")
	_check(police != null and town.select_npc(police.character_id), "乔阴's 巡捕 at the 北门")
	if police == null:
		return
	var given: ItemHandlingResult = town.give_to_selected(bundle)
	_close_box(ui)
	_check(given != null and given.done() and state.marks.get("交了油布包", 0) == 1 and _carried(session, BUNDLE).is_empty() and _said(_recent(ui, 8), "县衙记着"), "handed in: 县衙记着 (%s)" % [_recent(ui, 3)])
	_night(session)
	await _enter(tree, session, TERRACES, &"oldpine.south_slope.terraces.farmer.2")
	_check(_count_in(session, TERRACES, DIGGER) == 0, "handed in: nobody comes looking")


## The lamps, gone at: both fall on the player, beaten they leave their spade; the earth shows at once,
## is dug, and nobody comes looking for it afterwards.
func _test_lamps_fought(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	_night(session)
	state.roads[LAMPS] = 1
	var slope: WorldMapController = await _enter(tree, session, TERRACES, &"oldpine.south_slope.terraces.farmer.2")
	_check(not _prop_on(slope, "mound"), "no mound while they are still digging")
	RealFight.ready_player(session, Arrival.exploring(&"main.chapter2"))
	await _use(tree, slope, &"oldpine.south_slope.lamps", TERRACES, false)
	_check(await _choose(tree, ui, "上去动手。"), "going at them offered")
	_close_box(ui)
	for second: int in 4:
		if session.combat_encounter_coordinator().has_active_encounter():
			break
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
	_check(session.combat_encounter_coordinator().has_active_encounter() and _against(session, slope, DIGGER) == 2, "both fall on the player: %d" % _against(session, slope, DIGGER))
	var steps: int = RealFight.fight_out(session)
	await _settle(tree)
	session.advance_npc_heartbeat(1.0)
	await _settle(tree)
	session.record_journal()
	_check(steps < RealFight.MAX_STEPS and RealFight.player_stands(session) and state.marks.get("埋东西的倒了", 0) == 1 and _count_in(session, TERRACES, DIGGER) == 0, "beaten, they run (%d steps)" % steps)
	_check(_prop_on(slope, "mound"), "the new-turned earth shows as the mark is set, not a walk later")
	var earth: ActService = slope.service(&"oldpine.south_slope.fresh_earth") as ActService
	_check(earth != null and earth.offers_player(), "and can be dug")
	await _use(tree, slope, &"oldpine.south_slope.fresh_earth", TERRACES)
	_check(not _carried(session, BUNDLE).is_empty(), "dug: the bundle in hand")
	await _enter(tree, session, UPPER, &"oldpine.outdoor.slope.south_return")
	_night(session)
	await _enter(tree, session, TERRACES, &"oldpine.south_slope.terraces.farmer.2")
	_check(_count_in(session, TERRACES, DIGGER) == 0, "the beaten two do not come looking")


## The lamps drawn by night and outstayed: with the daylight the two are gone (not beaten) and the earth is there.
func _test_lamps_by_daylight(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	_night(session)
	state.roads[LAMPS] = 1
	var slope: WorldMapController = await _enter(tree, session, TERRACES, &"oldpine.south_slope.terraces.farmer.2")
	var earth: ActService = slope.service(&"oldpine.south_slope.fresh_earth") as ActService
	_check(_count_in(session, TERRACES, DIGGER) == 2 and earth != null and not earth.offers_player(), "by night: the two, nothing to dig")
	session.wait_until_phase([&"noon"])
	await _settle(tree)
	session.record_journal()
	_check(_count_in(session, TERRACES, DIGGER) == 0 and not state.marks.has("埋东西的倒了"), "by daylight they are gone, and nobody was beaten")
	_check(earth.offers_player(), "what they buried is there to dig")
	await _use(tree, slope, &"oldpine.south_slope.fresh_earth", TERRACES)
	_check(state.marks.get("挖了油布包", 0) == 1 and not _carried(session, BUNDLE).is_empty(), "dug by day")


## The same thing found by day: only the earth, dug at once.
func _test_earth_by_day(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	session.wait_until_phase([&"noon"])
	state.roads[EARTH] = 1
	var slope: WorldMapController = await _enter(tree, session, TERRACES, &"oldpine.south_slope.terraces.farmer.2")
	_check(_count_in(session, TERRACES, DIGGER) == 0, "by day nobody on the bund")
	var lamps: ActService = slope.service(&"oldpine.south_slope.lamps") as ActService
	_check(lamps != null and not lamps.offers_player(), "and nobody to look at")
	await _use(tree, slope, &"oldpine.south_slope.fresh_earth", TERRACES)
	_check(state.marks.get("挖了油布包", 0) == 1 and not _carried(session, BUNDLE).is_empty() and _said(_recent(ui, 5), "麻绳捆了三道"), "the new-turned earth dug: the bundle")
	# Sold instead of handed in: they come for it, it cannot be given back, and they are fought.
	_check(_take(session, BUNDLE), "TEST-ONLY: the bundle sold")
	await _enter(tree, session, UPPER, &"oldpine.outdoor.slope.south_return")
	_night(session)
	slope = await _enter(tree, session, TERRACES, &"oldpine.south_slope.terraces.farmer.2")
	_check(_count_in(session, TERRACES, DIGGER) == 2, "the two come looking all the same")
	RealFight.ready_player(session, Arrival.exploring(&"main.chapter2"))
	await _use(tree, slope, &"oldpine.south_slope.lamps", TERRACES, false)
	await _asked(tree, ui)
	_check(ui.is_asking() and _index(ui, "「没见过什么东西。」") >= 0 and _index(ui, "把油布包还给他们。") < 0, "nothing to give back")
	_check(await _choose(tree, ui, "「没见过什么东西。」"), "denying offered")
	_close_box(ui)
	for second: int in 4:
		if session.combat_encounter_coordinator().has_active_encounter():
			break
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
	_check(session.combat_encounter_coordinator().has_active_encounter() and _against(session, slope, DIGGER) == 2, "denied, both fall on the player: %d" % _against(session, slope, DIGGER))
	var steps: int = RealFight.fight_out(session)
	await _settle(tree)
	session.advance_npc_heartbeat(1.0)
	await _settle(tree)
	session.record_journal()
	_check(steps < RealFight.MAX_STEPS and RealFight.player_stands(session) and state.marks.get("寻包的人倒了", 0) == 1 and _count_in(session, TERRACES, DIGGER) == 0, "fought out: 寻包的人倒了 (%d steps)" % steps)


## The old farmer burning paper: only heard; a 见闻 on 志怪甲's chain, no quest begun.
func _test_paper(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var slope: WorldMapController = await _enter(tree, session, FOOT, &"oldpine.south_slope.foot.south_entry")
	_check(_first(session, FOOT, OLD_FARMER) == null, "a quiet day: nobody before the 土地龛")
	_check(slope.select_landmark(&"oldpine.south_slope.landmark.earth_god") and slope.inspect_selected() and ui.inspection_text.text.contains("烧过纸的黑印子"), "the 土地龛 on a quiet day")
	ui.dismiss_current_panel()
	state.roads[PAPER] = 1
	await _enter(tree, session, GATE, &"choyin.n_gate.slope_arrival")
	slope = await _enter(tree, session, FOOT, &"oldpine.south_slope.foot.south_entry")
	_check(_first(session, FOOT, OLD_FARMER) != null, "the old farmer before the 土地龛")
	_check(slope.select_landmark(&"oldpine.south_slope.landmark.earth_god") and slope.inspect_selected() and ui.inspection_text.text.contains("还冒着烟"), "the ash still smoking")
	ui.dismiss_current_panel()
	await _use(tree, slope, &"oldpine.south_slope.paper", FOOT)
	_check(state.marks.get("听了烧纸老农的话", 0) == 1 and _said(_recent(ui, 8), "没见他出来"), "heard: 只见他带着兵从这北门进去，没见他出来")
	session.record_journal()
	_check(state.journal.has("choyin.general/farmer") and not state.quests.keys().any(func(key: String) -> bool: return key.contains("general")), "a 见闻 on 火龙将军's chain; no quest of it begun, no arrow: %s" % [state.quests.keys()])
	await _use(tree, slope, &"oldpine.south_slope.paper", FOOT)
	_check(_said(_recent(ui, 2), "天黑以前进城去"), "afterwards only his warning")
	await _enter(tree, session, GATE, &"choyin.n_gate.slope_arrival")
	_check(RoadHappenings.is_over(state, PAPER), "over as the slope is left")
	await _enter(tree, session, FOOT, &"oldpine.south_slope.foot.south_entry")
	_check(_first(session, FOOT, OLD_FARMER) == null, "and he is gone home")


## The pool: found by the water's sound; 拳掌 under the falls; the 荒龛's tassel read, and read again
## by one who knows whose it was.
func _test_pool_and_falls(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var slope: WorldMapController = await _enter(tree, session, PINES, &"oldpine.south_slope.pines.north_entry")
	var thicket: WorldDoor = slope.door(&"oldpine.south_slope.thicket")
	var sound: Vector2 = MapPlaces.spot(slope, PINES, Vector2(1900, 1400))
	_check(slope.place_player(PINES, sound), "TEST-ONLY: at the second bend")
	await _settle(tree)
	_check(slope.select_landmark(&"oldpine.south_slope.landmark.water_sound"), "the water's sound can be followed")
	var found: FindWayLandmarkPolicy.Result = slope.traverse_selected_portal() as FindWayLandmarkPolicy.Result
	_check(found != null and found.used and found.found and state.marks.get("南坡的潭子", 0) == 1 and thicket != null and thicket.is_open(), "followed: the way through the thicket")
	_check(await MapPlaces.drive_to_zone(tree, slope, POOL), "walked through the thicket to the pool")
	session.record_journal()
	_check(state.journal.has("oldpine.south_slope.pool/told") and state.journal.has("oldpine.south_slope.pool/found"), "found: on the 见闻")
	# Under the falls.
	_check(slope.place_player(POOL, slope.resolve_spawn_marker(&"oldpine.south_slope.pool.falls").global_position), "TEST-ONLY: under the falls")
	await _settle(tree)
	var spot: PracticeSpotDefinition = session.practice_spot(&"practice", &"unarmed")
	_check(spot != null and spot.percent == 150, "拳掌 under the falls: half as much again")
	_check(session.practice_spot(&"practice", &"sword") == null and session.practice_spot(&"exercise") == null, "nothing else")
	_check(slope.place_player(POOL, MapPlaces.spot(slope, POOL, Vector2(2330, 1040))) and session.practice_spot(&"practice", &"unarmed") == null, "not from the shore")
	_check(slope.place_player(POOL, slope.resolve_spawn_marker(&"oldpine.south_slope.pool.falls").global_position), "TEST-ONLY: back under it")
	await _settle(tree)
	state.skills.set_raw_level(&"unarmed", 30) # TEST-ONLY: one with a fist to practise
	state.skills.set_raw_level(&"liuh-ken", 30)
	state.skills.map_skill(&"unarmed", &"liuh-ken")
	state.vitality = CharacterResourceState.new(state.vitality.maximum, state.vitality.maximum, state.vitality.maximum)
	var before: int = ui.log_lines().size()
	var result: PracticeResult = session.martial_arts().practice(&"unarmed")
	_check(result != null and result.success, "柳家拳 practised under the falls")
	_check(result != null and PracticeSpotDefinition.adds(result.improvement_amount, 150), "enough gained for half as much again to show")
	_check(state.marks.get("瀑下练掌", 0) == 1 and _said(ui.log_lines().slice(before), "每一掌的劲都比平日匀"), "the first time is told")
	session.record_journal()
	_check(state.journal.has("oldpine.south_slope.pool/falls"), "and written down: the chain ends")
	# Water from the pool.
	state.recovery.water = 0
	var water: WaterService = slope.service(&"oldpine.south_slope.pool.water") as WaterService
	_check(water != null and slope.place_player(POOL, MapPlaces.service_spot(slope, &"oldpine.south_slope.pool.water")), "TEST-ONLY: at the pool's edge")
	await _settle(tree)
	_check(water != null and water.available(), "the pool's water can be drunk and drawn")
	# The 荒龛.
	_check(slope.place_player(PINES, MapPlaces.spot(slope, PINES, Vector2(790, 1990))), "TEST-ONLY: at the third bend")
	await _settle(tree)
	_check(slope.select_landmark(&"oldpine.south_slope.landmark.old_niche") and slope.inspect_selected() and ui.inspection_text.text.contains("不知是谁丢在这里的") and state.marks.get("看过荒龛的白缨", 0) == 1, "the 荒龛: 不知是谁丢在这里的")
	ui.dismiss_current_panel()
	session.record_journal()
	_check(state.journal.has("oldpine.south_slope.tassel/seen") and not state.journal.has("oldpine.south_slope.tassel/whose"), "seen: on the 见闻")
	state.marks["陈显祖认了"] = 1 # TEST-ONLY: 第五章, 陈显祖 has owned to being the deserter
	_check(slope.select_landmark(&"oldpine.south_slope.landmark.old_niche") and slope.inspect_selected() and ui.inspection_text.text.contains("走到半路跑了的那一个"), "read again by one who knows")
	ui.dismiss_current_panel()
	session.record_journal()
	_check(state.journal.has("oldpine.south_slope.tassel/whose"), "and written down as a guess")


## How many of `definition_id` the fight under way has against the player.
func _against(session: WorldSessionController, map: WorldMapController, definition_id: StringName) -> int:
	var found: int = 0
	if session.combat_encounter_coordinator().has_active_encounter():
		for participant: CombatParticipant in session.combat_encounter_coordinator().active_encounter().participants():
			var npc: NpcRuntimeState = map.npcs.find_resident_npc(participant.participant_id)
			if npc != null and npc.definition().definition_id == definition_id:
				found += 1
	return found


## The lines before a choice read out, so that the choice stands asked (its options are offered only then).
func _asked(tree: SceneTree, ui: SharedGameplayUI) -> void:
	if not ui.is_asking():
		_close_box(ui)
		await _settle(tree)


## Whether the map's staged prop of `kind` (a Furnishing with `present` / `until`) is on the stage now.
func _prop_on(map: WorldMapController, kind: String) -> bool:
	var furnishings: Node = map.get_node_or_null("Furnishings")
	if furnishings == null:
		return false
	for node: Node in furnishings.get_children():
		var look: Dictionary = node.get_meta("look", {})
		if String(look.get("kind", "")) == kind and WorldStoryPresence.is_staged_look(look):
			return not bool(node.get_meta("staged_off", false))
	return false


## One of `definition_id` in the zone still on its feet.
func _standing(session: WorldSessionController, zone_id: StringName, definition_id: StringName) -> NpcRuntimeState:
	var map: WorldMapController = session.world_map_of(MapPlaces.map_of(zone_id))
	if map == null:
		return null
	for npc: NpcRuntimeState in map.resident_npcs():
		if (
			npc.exists_in_map and npc.world_location().zone_id == zone_id and npc.definition().definition_id == definition_id
			and npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and not npc.has_flag(NpcDefinition.FLAG_GONE)
		):
			return npc
	return null


func _night(session: WorldSessionController) -> void:
	if not NIGHT.has(session.day_phase_id()):
		session.wait_until_phase([&"night"])


## TEST-ONLY: one carried item of `definition_id` gone (sold).
func _take(session: WorldSessionController, definition_id: StringName) -> bool:
	var item_id: StringName = _carried(session, definition_id)
	if item_id.is_empty():
		return false
	var context: MoneyInventoryContext = Finance.session_context(session)
	var removal: ItemLifecycleResult = ItemLifecycleService.destroy_item(context.inventory, context.stacks, item_id, ItemLifecycleResult.ChildDisposition.REQUIRE_LEAF, context.owner)
	return removal.succeeded and context.index.forget_destroyed_snapshots(removal.removed_instance_ids, context.inventory) and _carried(session, definition_id).is_empty()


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
	session.configure_source_entry("路乙", CharacterState.GENDER_MALE)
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
