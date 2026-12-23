extends "res://tests/runtime/city_doors_test.gd"

## Cross the seam from either side. These are stall-side actions, never a
## second cast to block the lane or a new roll on coming out of a shop.
const MAP: StringName = &"fanfang.bazaar"
const WEST: StringName = &"fanfang.bazaar_west"
const EAST: StringName = &"fanfang.bazaar_east"


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	var table := GameContent.catalog().road_table_for_map(MAP)
	_check(table != null and table.by_street() and table.one_in == 3 and table.happenings.size() == 2, "two daytime crossings")
	var seed: int = 1
	while RoadHappenings.draw(seed, MAP, 1, 0, 3) != 0:
		seed += 1
	for beads: bool in [true, false]:
		for help: bool in [true, false]:
			var session := await _session(tree, seed)
			await _visit(tree, session, beads, help)
			session.free()
			await tree.process_frame
	TestDay.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _visit(tree: SceneTree, session: WorldSessionController, beads: bool, help: bool) -> void:
	var zone := WEST if beads else EAST
	var other := EAST if beads else WEST
	var what := "beads" if beads else "handle"
	var key := "fanfang.bazaar/" + what
	var id := StringName(String(zone) + "." + what)
	var state := session.player_runtime().state
	session.wait_until_phase([&"midnight"])
	var map := await _enter(tree, session, zone, &"fanfang.bazaar_west.dock_arrival" if beads else &"fanfang.bazaar_east.temple_return")
	_check(map != null and session.walk_into_street(other) == null, "no draw at midnight")
	if map == null:
		return
	session.wait_until_phase([&"morning"])
	await _settle(tree)
	for marks: Array in [["过了一刀"], ["站了大秦人", "铜牒到手"]]:
		for mark: String in marks:
			state.marks[mark] = 1
		_check(session.walk_into_street(other) == null, "chapter seven has priority")
		for mark: String in marks:
			state.marks.erase(mark)
	_check(session.walk_into_street(&"fanfang.bazaar_north") == null and session.walk_into_street(&"fanfang.bazaar_slope") == null and not state.roads.has("fanfang.bazaar#rolls"), "no draw on arrival or in the side lanes")
	_check(await MapPlaces.drive_to_zone(tree, map, other), "cross the market")
	_check(RoadHappenings.is_on(state, key) and session.walk_into_street(other) == null, "one draw per phase " + key)
	var act := map.service(id) as ActService
	_check(act != null and act.offers_player_given(map.acts.facts()) and not act.in_reach(), "glint across the market, no remote action " + key)
	_check(await MapPlaces.drive(tree, map, MapPlaces.service_spot(map, id)), "walk back to " + key)
	await _settle(tree)
	_check(act != null and act.in_reach() and act.offers_player(), "may help at " + key)
	if help:
		if beads:
			await _round_trip(tree, session, "beads underfoot")
		act.interact()
		await _settle(tree)
		_check(not act.offers_player() and _said(_recent(map.hud()), "蓝光一闪" if beads else "钉子就吃牢"), "help once " + key)
	_check(not _carried(session, &"native:fanfang/hu_bread").is_empty() == (beads and help), "only the glass merchant gives bread")
	session.wait_until_phase([&"noon"])
	_check(await MapPlaces.drive_to_zone(tree, map, other), "walk away")
	_check(RoadHappenings.is_over(state, key) and state.roads.get("fanfang.bazaar#rolls") == 1, "retired without another roll")
	var after := StringName(String(id) + "_after")
	var later := map.service(after) as ActService
	_check(later != null and later.offers_player_given(map.acts.facts()) and not later.in_reach(), "glint across the market, no remote action " + key)
	_check(await MapPlaces.drive(tree, map, MapPlaces.spot(map, zone, later.anchor(), later.definition.reach)), "walk up to " + after)
	await _settle(tree)
	_check(later.in_reach() and later.offers_player(), "after the crowd leaves " + key)
	later.interact()
	await _settle(tree)
	var thanked := "挤了挤眼" if beads else "一滴水"
	var passed := "半颗蓝珠子" if beads else "敲成了月亮"
	_check(_said(_recent(map.hud()), thanked if help else passed) and not later.offers_player(), "one aftermath for " + key)
