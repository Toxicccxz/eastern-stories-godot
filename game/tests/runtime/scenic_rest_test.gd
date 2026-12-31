extends RefCounted

const Work := preload("res://tests/runtime/snow_work_income_test.gd")
var _count: int = 0
var _failures: Array[String] = []


func _check(ok: bool, note: String) -> void:
	_count += 1
	if not ok:
		_failures.append(note)


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var session := Work.create_session(tree)
	await tree.process_frame
	var start := session.active_map() as WorldMapController
	_check(not start.begin_scenic_rest(), "the inn is not a scenic spot")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/common/scenic_spots.json"))
	_check(data.spots.size() >= 10, "a variety of places to sit")
	var tested := false
	for key: String in data.spots:
		var spot := ScenicSpot.at_zone(StringName(key))
		var map := MapPlaces.enter(session, spot.zone_id, spot.point)
		_check(map != null and not spot.title.is_empty(), "an existing landmark and caption at " + key)
		if map == null:
			continue
		var seat := map.scenic_position(spot)
		_check(map.place_player(spot.zone_id, seat), "stable, saveable ground at " + key)
		await tree.physics_frame
		await tree.process_frame
		_check(map.scenic_spot() == spot and map.begin_scenic_rest(), "can sit at " + key)
		if map.scenic_rest != null:
			_check(not map.begin_scenic_rest(), "no re-entry " + key)
			_check(not session.world_time_held(), "the world continues " + key)
			if not tested:
				_rest(session.player_runtime(), map)
				tested = true
			map.end_scenic_rest()
			_check(map.player_body.global_position == seat, "no teleports " + key)
	_check(tested, "the award rules ran")
	session.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures}


func _rest(player: WorldPlayerRuntimeState, map: WorldMapController) -> void:
	var state := player.state
	var art := GameContent.catalog().pacing().qinggong
	var before := state.spirit.effective - 12
	state.spirit.current = before
	state.counters[QinggongRules.SPENT] = 500000
	map._advance_scenic_rest(4.99)
	_check(state.spirit.current == before and map.player_body.stamina_reserve() == 0.0, "not yet five seconds")
	player.busy.start_busy(1)
	map._advance_scenic_rest(1.0)
	_check(map.scenic_rest == null and state.spirit.current == before and not map.begin_scenic_rest(), "busy interrupts before reward")
	player.busy.advance()
	_check(map.begin_scenic_rest(), "start again")
	for frame: int in 300:
		map._advance_scenic_rest(1.0 / 60.0)
	_check(state.spirit.current == before + 5 and map.player_body.stamina_fraction() == 1.0, "five seconds for a little spirit and full stamina")
	map._advance_scenic_rest(90.0)
	_check(state.spirit.current == before + 5 and is_equal_approx(map.player_body.stamina_reserve(), 0.2), "one reward, even on a long sit")
	map.end_scenic_rest()
	state.spirit.current = state.spirit.effective - 1
	art.settle(state)
	_check(state.spirit.current == state.spirit.effective and is_equal_approx(map.player_body.stamina_reserve(), 0.2), "no stacking or overhealing")
	var full_seconds := art.duration_ms(state) / 1000.0
	art.advance(state, full_seconds * 0.12, true, false, false)
	_check(is_equal_approx(map.player_body.stamina_reserve(), 0.08) and map.player_body.stamina_fraction() == 1.0, "use reserve first")
	art.advance(state, full_seconds * 0.1, true, false, false)
	_check(map.player_body.stamina_reserve() == 0.0 and is_equal_approx(map.player_body.stamina_fraction(), 0.98), "carry the remainder across the boundary")
	art.advance(state, 10.0, false, false, false)
	_check(map.player_body.stamina_reserve() == 0.0, "ordinary rest does not replenish the reserve")
