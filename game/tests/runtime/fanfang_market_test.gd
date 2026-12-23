extends "res://tests/runtime/snow_passersby_test.gd"

## 番坊's trade stays on the one street. The four vendors can go inside at
## night. Their shutters and the inn are reached from the same market.
const MAP: StringName = &"fanfang.bazaar"
const WEST: StringName = &"fanfang.bazaar_west"
const EAST: StringName = &"fanfang.bazaar_east"
const DOCK: StringName = &"fanfang.bazaar_west.dock_arrival"
const LODGE: StringName = &"fanfang.bazaar_east.lodge"
const WARES: Dictionary[String, Array] = {
	"glass": ["beads"], "carpet": ["carpet"], "spice": ["pepper", "bread"], "copper": ["kettle", "shield"]
}


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	var session := await _session(tree, SEED)
	session.wait_until_phase([&"morning"])
	var map := await _enter(tree, session, WEST, DOCK)
	_check(map != null and map.traffic.book != null, "market on foot from the dock")
	if map != null and map.traffic.book != null:
		_paths(map)
		await _market(tree, session, map)
		await _beds(tree, session, map)
	session.free()
	await tree.process_frame
	TestDay.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _market(tree: SceneTree, session: WorldSessionController, map: WorldMapController) -> void:
	var traffic := map.traffic
	var carpet := NpcLifeBook.entry(&"native.npc.carpet_merchant")
	_check(carpet.pose == "sit_ground" and carpet.night_home, "sits on his carpets, stands to go home")
	for pose: String in ["sit", "lie"]:
		_check(NpcLifeBook.parse({"mode": "work", "pose": pose}) == null, "no moving stool or bed")
	traffic.advance(0.1)
	_check(_said(_recent(map.hud()), "彩光"), "beads at the west end")
	_check(await MapPlaces.drive_to_zone(tree, map, EAST), "walk to the coppersmith")
	traffic.advance(0.1)
	_check(_said(_recent(map.hud()), "满架的铜盘"), "kettle and plates ring together")
	var rows := map.hud().log_lines().size()
	var sacks := map.resolve_spawn_marker(traffic.book.exchanges[0].second).global_position
	_check(await MapPlaces.drive(tree, map, MapPlaces.spot(map, EAST, sacks + Vector2.UP * 56.0)), "by the open sacks")
	traffic.advance(5.0)
	traffic.advance(2.0)
	_check(traffic._heard.has(0) and map.hud().log_lines().size() == rows, "one conversation, no repeated clang")
	_check(traffic.book.limit <= 6 and not traffic.feet.is_empty(), "small port")
	for phase: StringName in [&"morning", &"evening", &"night", &"midnight", &"dawn"]:
		_check(map.place_player(WEST, MapPlaces.zone_spot(map, WEST)), "clear all shop thresholds")
		if phase != session.day_phase_id():
			session.wait_until_phase([phase])
		map.npc_idle.judge_night()
		await _settle(tree)
		traffic.advance(0.1)
		var shut := phase in [&"night", &"midnight"]
		if shut:
			_check(traffic.feet.is_empty() and traffic._heard_calls.is_empty(), "no more cargo or hawking at " + phase)
		for shop: String in WARES:
			var door := map.service(StringName("fanfang.door." + shop)) as KnockService
			_check(door != null and door.keeper() != null, "a keeper for " + shop)
			if door == null or door.keeper() == null:
				continue
			var counter := _vendor(map, door.keeper())
			_check(counter != null and counter.npc_present() != shut and door.keeper_allows() == shut, shop + " at " + phase)
			if shut:
				var spot := MapPlaces.spot(map, door.definition.zone_id, door.anchor(), door.definition.reach)
				_check(await MapPlaces.drive(tree, map, spot) and door.in_reach(), "walk to the shutters at " + shop)
				_check(not MapPlaces.first_blocked(map, spot, door.anchor()).is_finite(), "clear of wares at " + shop)
				door.interact()
				_check(door.last_line.begins_with("你叩了叩门板"), "an answer at " + shop)
				door.interact()
				_check(door.last_line == "你又叩了两下。里头没有人再应。", "no repeat")
			elif counter != null:
				_check(counter.sellable_keys() == WARES[shop], "original stock " + shop)
		if phase == &"night":
			await _hear(tree, session, map, &"fanfang.bazaar_east.innkeeper.1", &"ghost-hat-sword")
			await _hear(tree, session, map, &"fanfang.bazaar_east.innkeeper.1", &"shield-sword")
			await _round_trip(tree, session, "after closing")
	await _hear(tree, session, map, &"fanfang.bazaar_east.spice_merchant.1", &"ghost-hat-sword")
	await _hear(tree, session, map, &"fanfang.bazaar_east.copper_merchant.1", &"shield-sword")


func _hear(tree: SceneTree, session: WorldSessionController, map: WorldMapController, point: StringName, skill: StringName) -> void:
	var npc := MapPlaces.npc_at(session, point)
	var at := map.npc_rest_position(npc.character_id)
	var spot := MapPlaces.spot(map, EAST, at, 66.0)
	_check(await MapPlaces.drive(tree, map, spot) and map.select_npc(npc.character_id), "reach " + point)
	var catalog := GameContent.catalog()
	var line := catalog.hearsay_for(skill)[1]
	_check(map.ask_selected(line.topic).any(func(text: String) -> bool: return text.contains(line.say)), "original hearsay from " + point)
	var state := session.player_runtime().state
	var told := CodexContent._school_told(state, catalog, catalog.skill(skill), skill)
	_check(CombatInsights.hearsay_keys_heard(state, skill) == [line.key] and told.size() == 1 and told[0].contains(npc.definition().short_name()), "one entry, spoken by someone met: %s" % [told])


func _beds(tree: SceneTree, session: WorldSessionController, map: WorldMapController) -> void:
	var ui := map.hud()
	_check(await MapPlaces.drive(tree, map, MapPlaces.service_spot(map, LODGE)), "reach the hostel")
	var before := _value(session)
	await _use(tree, map, LODGE, EAST)
	_check(not ui.is_asking() and _value(session) == before and _said(_recent(ui), "还在楼上晒"), "daytime quote only")
	session.wait_until_phase([&"evening"])
	await _use(tree, map, LODGE, EAST, false)
	_check(await _choose(tree, ui, "「不住。」"), "decline at dusk")
	_close_box(ui)
	_check(_value(session) == before and session.day_phase_id() == &"evening", "no charge or sleep")
	_check(before < 30, "traveller starts short of the price")
	await _use(tree, map, LODGE, EAST, false)
	_check(await _choose(tree, ui, "「住。」"), "ask for a bed without thirty wen")
	_close_box(ui)
	_check(_value(session) == before and session.day_phase_id() == &"evening" and _said(_recent(ui), "先别拿牌"), "no advance or partial payment")
	Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.COIN, 100, &"000-fanfang-coins")
	for phase: StringName in [&"evening", &"night", &"midnight"]:
		if phase != session.day_phase_id():
			session.wait_until_phase([phase])
		before = _value(session)
		await _use(tree, map, LODGE, EAST, false)
		_check(await _choose(tree, ui, "「住。」"), "take a bunk at " + phase)
		_close_box(ui)
		await _settle(tree)
		_check(session.day_phase_id() == &"dawn" and _value(session) == before - 30 and _said(_recent(ui), "交还给掌柜"), "30 wen until dawn at " + phase)
		_check(session.active_map_id() == MAP and map.service(LODGE).in_reach(), "back at the same door")
