extends RefCounted

## 路甲 (DECISIONS「路上的事」「练功的地方」): the rule of a map's road happenings, its saved
## state, its condition and its data checks; a practice spot's reading and scaling.

var _assertions: int = 0
var _failures: Array[String] = []

const MAP: StringName = &"t.road"


func run_all() -> Dictionary[String, Variant]:
	_test_table_record()
	_test_walk_in_sequence()
	_test_passes()
	_test_leaving()
	_test_when_gates_the_draw()
	_test_about_one_in_three()
	_test_draws_are_its_own_stream()
	_test_condition_and_looks()
	_test_saved()
	_test_builder_checks()
	_test_practice_spot()
	_test_spot_scales_the_formulas()
	_test_street_table()
	_test_door_answers()
	return {"assertions": _assertions, "failures": _failures.duplicate()}


func _table(record: Dictionary = {}) -> RoadHappeningTable:
	var errors: Array[String] = []
	var full: Dictionary = {
		"id": "t.road.table", "map": String(MAP), "one_in": 1, "legacy_source": "native: test",
		"happenings": [{"id": "cart", "over": {"any": [{"mark": "helped"}, {"mark": "left"}]}}],
	}
	full.merge(record, true)
	var table: RoadHappeningTable = RoadHappeningTable.from_record(ContentRecordReader.new(full, "t", errors))
	_eq(errors, [], "the table reads")
	return table


func _holds_for(state: CharacterState) -> Callable:
	return func(condition: JournalEntryDefinition) -> bool:
		return JournalLog.holds(condition, state, {}, {})


func _test_table_record() -> void:
	var table: RoadHappeningTable = _table()
	_eq([table.map_id, table.one_in, table.happenings.size(), table.happening(&"cart") != null, table.happening(&"none")], [MAP, 1, 1, true, null], "a table of one")
	_eq(RoadHappeningTable.key_of(MAP, &"cart"), "t.road/cart", "the key a condition names")
	var errors: Array[String] = []
	RoadHappeningTable.from_record(ContentRecordReader.new({"id": "t", "map": "m", "one_in": 0, "legacy_source": "native", "happenings": []}, "t", errors))
	_eq(errors.size(), 2, "one_in below 1 and an empty table are refused: %s" % [errors])
	errors.clear()
	RoadHappeningTable.from_record(ContentRecordReader.new({"id": "t", "map": "m", "one_in": 3, "legacy_source": "native", "happenings": [{"id": "a"}, {"id": "a"}]}, "t", errors))
	_eq(errors.size(), 1, "a happening named twice is refused: %s" % [errors])


## Drawn, under way until settled, ended on the walk-in after, and that walk-in brings nothing.
func _test_walk_in_sequence() -> void:
	var table: RoadHappeningTable = _table({"happenings": [{"id": "cart", "over": {"mark": "helped"}, "passes": ["cart_gone", "cart_wreck"]}, {"id": "pedlar", "over": {"mark": "paid"}}]})
	var state := CharacterState.new()
	var holds: Callable = _holds_for(state)
	var first: RoadHappenings.Result = RoadHappenings.walk_in(state, table, 7, holds)
	_eq(first.began != &"", true, "one in one: the first walk-in brings something")
	var began: StringName = first.began
	var key: String = RoadHappeningTable.key_of(MAP, began)
	_eq([RoadHappenings.now(state, MAP), RoadHappenings.is_on(state, key), RoadHappenings.is_over(state, key)], [began, true, false], "it is what happens on the map")
	state.marks["helped" if began == &"cart" else "paid"] = 1
	var second: RoadHappenings.Result = RoadHappenings.walk_in(state, table, 7, holds)
	_eq([second.ended, second.began, second.passed], [began, &"", ""], "settled: it ends as the player comes again, and nothing new comes that time")
	_eq([RoadHappenings.now(state, MAP), RoadHappenings.is_on(state, key), RoadHappenings.is_over(state, key)], [&"", false, true], "over")
	var third: RoadHappenings.Result = RoadHappenings.walk_in(state, table, 7, holds)
	_eq(third.began != &"" and third.began != began, true, "then the other one: an ended happening is never drawn again (%s)" % third.began)
	state.marks["helped"] = 1
	state.marks["paid"] = 1
	RoadHappenings.walk_in(state, table, 7, holds)
	for walk: int in 5:
		_eq(RoadHappenings.walk_in(state, table, 7, holds).began, &"", "both over: the road is quiet")
	_eq(RoadHappenings.walk_in(null, table, 7, holds).began, &"", "nobody walks: nothing")
	_eq(RoadHappenings.walk_in(state, null, 7, holds).began, &"", "no table: nothing")


## Leaving the map: a settled happening ends there, and the next walk-in brings nothing; one not
## settled stays.
func _test_leaving() -> void:
	var table: RoadHappeningTable = _table({"happenings": [{"id": "cart", "over": {"mark": "helped"}, "passes": ["cart_gone"]}, {"id": "pedlar", "over": {"mark": "paid"}}]})
	var state := CharacterState.new()
	var holds: Callable = _holds_for(state)
	_eq(RoadHappenings.leave(state, table, holds), &"", "nothing under way: nothing ends")
	var began: StringName = RoadHappenings.walk_in(state, table, 7, holds).began
	var key: String = RoadHappeningTable.key_of(MAP, began)
	_eq([RoadHappenings.leave(state, table, holds), RoadHappenings.is_on(state, key)], [&"", true], "not settled: it stays as the player leaves")
	state.marks["helped" if began == &"cart" else "paid"] = 1
	var rolls: int = int(state.roads["t.road#rolls"])
	_eq([RoadHappenings.leave(state, table, holds), RoadHappenings.is_on(state, key), RoadHappenings.is_over(state, key), RoadHappenings.now(state, MAP)], [began, false, true, &""], "settled: it ends as the player leaves")
	var rest: RoadHappenings.Result = RoadHappenings.walk_in(state, table, 7, holds)
	_eq([rest.began, rest.ended, rest.passed, int(state.roads["t.road#rolls"]), state.roads.has("t.road#rest")], [&"", &"", "", rolls, false], "the walk-in after it brings nothing and draws nothing")
	var next: RoadHappenings.Result = RoadHappenings.walk_in(state, table, 7, holds)
	_eq(next.began != &"" and next.began != began, true, "then the road draws again (%s)" % next.began)
	_eq([RoadHappenings.leave(null, table, holds), RoadHappenings.leave(state, null, holds)], [&"", &""], "nobody, or no table: nothing")
	# The spot's line is only for a gain the place made larger.
	_eq([PracticeSpotDefinition.adds(1, 150), PracticeSpotDefinition.adds(3, 150), PracticeSpotDefinition.adds(36, 150), PracticeSpotDefinition.adds(36, 100), PracticeSpotDefinition.adds(0, 150)], [false, true, true, false, false], "a gain of 1 at 150% is the formula's own")


## Walked away from: each later walk-in leaves the next mark, the last one ending it.
func _test_passes() -> void:
	var table: RoadHappeningTable = _table({"happenings": [{"id": "cart", "over": {"mark": "helped"}, "passes": ["cart_gone", "cart_wreck"]}]})
	var state := CharacterState.new()
	var holds: Callable = _holds_for(state)
	_eq(RoadHappenings.walk_in(state, table, 1, holds).began, &"cart", "drawn")
	var second: RoadHappenings.Result = RoadHappenings.walk_in(state, table, 1, holds)
	_eq([second.passed, second.stays, second.ended, state.marks.get("cart_gone", 0)], ["cart_gone", &"cart", &"", 1], "not settled: the first pass's mark, and it stays")
	_eq(RoadHappenings.is_on(state, "t.road/cart"), true, "still under way")
	var third: RoadHappenings.Result = RoadHappenings.walk_in(state, table, 1, holds)
	_eq([third.passed, third.stays, third.ended, state.marks.get("cart_wreck", 0)], ["cart_wreck", &"", &"cart", 1], "the last pass ends it")
	_eq([RoadHappenings.is_on(state, "t.road/cart"), RoadHappenings.is_over(state, "t.road/cart")], [false, true], "over")
	# With no passes the walk-in after it ends it.
	var plain: RoadHappeningTable = _table({"happenings": [{"id": "cart", "over": {"mark": "helped"}}]})
	var other := CharacterState.new()
	RoadHappenings.walk_in(other, plain, 1, _holds_for(other))
	var after: RoadHappenings.Result = RoadHappenings.walk_in(other, plain, 1, _holds_for(other))
	_eq([after.ended, after.passed], [&"cart", ""], "no passes: gone the next time")
	# A table that lost the happening under way (content changed): it ends.
	var lost := CharacterState.new()
	lost.roads["t.road/old"] = 1
	_eq(RoadHappenings.walk_in(lost, plain, 1, _holds_for(lost)).ended, &"old", "one the table no longer has ends")


func _test_when_gates_the_draw() -> void:
	var table: RoadHappeningTable = _table({"happenings": [{"id": "runaway", "when": {"mark": "chapter5"}, "over": {"mark": "hid"}}]})
	var state := CharacterState.new()
	for walk: int in 4:
		_eq(RoadHappenings.walk_in(state, table, 3, _holds_for(state)).began, &"", "its `when` does not hold: never drawn")
	_eq(state.roads.get("t.road#rolls", 0), 4, "each empty walk-in was a draw")
	state.marks["chapter5"] = 1
	_eq(RoadHappenings.walk_in(state, table, 3, _holds_for(state)).began, &"runaway", "once it holds, it may come")
	# One whose `over` holds already (settled some other way) is not drawn.
	var done := CharacterState.new()
	done.marks["chapter5"] = 1
	done.marks["hid"] = 1
	_eq(RoadHappenings.walk_in(done, table, 3, _holds_for(done)).began, &"", "already settled: not drawn")


## About one walk-in in three brings something, over many seeds; the same seed, the same road.
func _test_about_one_in_three() -> void:
	var table: RoadHappeningTable = _table({"one_in": 3})
	var hits: int = 0
	var trips: int = 3000
	for seed: int in trips:
		var state := CharacterState.new()
		if RoadHappenings.walk_in(state, table, seed * 7919 + 13, _holds_for(state)).began != &"":
			hits += 1
	_eq(hits > trips * 28 / 100 and hits < trips * 39 / 100, true, "about one first trip in three: %d of %d" % [hits, trips])
	# One player's trips: the draws of one seed, in order.
	var walker := CharacterState.new()
	var quiet: RoadHappeningTable = _table({"one_in": 3, "happenings": [{"id": "never", "when": {"mark": "nobody has this"}}]})
	var drawn: int = 0
	for walk: int in 3000:
		if RoadHappenings.draw(99, MAP, walk + 1, 0, 3) == 0:
			drawn += 1
		RoadHappenings.walk_in(walker, quiet, 99, _holds_for(walker))
	_eq(drawn > 840 and drawn < 1170, true, "about one of a player's trips in three: %d of 3000" % drawn)
	_eq(walker.roads, {"t.road#rolls": 3000} as Dictionary[String, int], "an empty road keeps only its count of draws")
	var again_a := CharacterState.new()
	var again_b := CharacterState.new()
	var trail_a: Array[StringName] = []
	var trail_b: Array[StringName] = []
	for walk: int in 12:
		trail_a.append(RoadHappenings.walk_in(again_a, table, 4242, _holds_for(again_a)).began)
		trail_b.append(RoadHappenings.walk_in(again_b, table, 4242, _holds_for(again_b)).began)
	_eq(trail_a, trail_b, "the same seed draws the same road")


## The draws read the seed and the saved count only: a walk-in made after a Continue is the one
## that would have been made without it.
func _test_draws_are_its_own_stream() -> void:
	var table: RoadHappeningTable = _table({"one_in": 3, "happenings": [{"id": "a", "over": {"mark": "x"}}, {"id": "b", "over": {"mark": "y"}}]})
	var straight := CharacterState.new()
	var resumed := CharacterState.new()
	var straight_trail: Array[String] = []
	var resumed_trail: Array[String] = []
	for walk: int in 20:
		straight_trail.append(JSON.stringify(_walk(straight, table)))
		# The other player's road goes through a copy each time, as a save and a load would.
		var copy := CharacterState.new()
		copy.roads = resumed.roads.duplicate()
		copy.marks = resumed.marks.duplicate()
		resumed = copy
		resumed_trail.append(JSON.stringify(_walk(resumed, table)))
	_eq(resumed_trail, straight_trail, "a road picked up from its saved state goes on as it would have")
	_eq(RoadHappenings.draw(5, MAP, 1, 0, 1), 0, "a draw below one is 0")
	_eq(RoadHappenings.draw(5, MAP, 1, 0, 0), 0, "and below zero")


func _walk(state: CharacterState, table: RoadHappeningTable) -> Array:
	var result: RoadHappenings.Result = RoadHappenings.walk_in(state, table, 31337, _holds_for(state))
	return [String(result.began), String(result.ended), String(result.stays), result.passed]


func _test_condition_and_looks() -> void:
	var errors: Array[String] = []
	var condition := JournalEntryDefinition.new()
	JournalEntryDefinition.read_when(ContentRecordReader.new({"when": {"happening": "t.road/cart"}}, "t", errors), condition, "when")
	_eq([errors, condition.when, condition.key], [[], JournalEntryDefinition.When.HAPPENING, "t.road/cart"], "a `happening` condition reads")
	var state := CharacterState.new()
	_eq(JournalLog.holds(condition, state, {}, {}), false, "not under way")
	state.roads["t.road/cart"] = 1
	_eq(JournalLog.holds(condition, state, {}, {}), true, "under way")
	state.roads.erase("t.road/cart")
	state.roads["t.road/cart#over"] = 1
	_eq(JournalLog.holds(condition, state, {}, {}), false, "over is not under way")
	var negated := JournalEntryDefinition.new()
	JournalEntryDefinition.read_when(ContentRecordReader.new({"when": {"all": [{"not": {"happening": "t.road/cart"}}, {"mark": "m"}]}}, "t", errors), negated, "when")
	state.marks["m"] = 1
	_eq([errors, JournalLog.holds(negated, state, {}, {})], [[], true], "it joins the other conditions")
	# A landmark's or a room's look for a happening under way.
	var look: WorldLandmarkDefinition.Look = WorldLandmarkDefinition.Look.read(ContentRecordReader.new({"happening": "t.road/cart", "long": "车还歪在路边。"}, "t.look", errors))
	_eq([errors, look.shows({}, {}), look.shows({}, {"t.road/cart": 2} as Dictionary[String, int])], [[], false, true], "a look for the happening")
	var both: WorldLandmarkDefinition.Look = WorldLandmarkDefinition.Look.read(ContentRecordReader.new({"marks": ["m"], "happening": "t.road/cart", "long": "x"}, "t.look", errors))
	_eq([both.shows({"m": 1} as Dictionary[String, int], {}), both.shows({}, {"t.road/cart": 1} as Dictionary[String, int]), both.shows({"m": 1} as Dictionary[String, int], {"t.road/cart": 1} as Dictionary[String, int])], [false, false, true], "marks and a happening: both")
	WorldLandmarkDefinition.Look.read(ContentRecordReader.new({"long": "x"}, "t.look", errors))
	_eq(errors.size(), 1, "a look for nothing is refused: %s" % [errors])


func _test_saved() -> void:
	var root: Dictionary = JSON.parse_string(GameSaveJsonCodec.encode(GameSaveTestFixture.substantial()).text)
	_eq(root["player"]["character"].has("roads"), false, "a road never walked is not written")
	root["player"]["character"]["roads"] = {"snow.highway#rolls": "4", "snow.highway/cart": "2", "snow.highway/pedlar#over": "1"}
	var decoded: GameSaveResult = GameSaveJsonCodec.decode(JSON.stringify(root))
	_eq(decoded.snapshot != null, true, "saved roads read: %s" % decoded.detail)
	if decoded.snapshot == null:
		return
	var roads: Dictionary[String, int] = decoded.snapshot.player.character.roads
	_eq(roads, {"snow.highway#rolls": 4, "snow.highway/cart": 2, "snow.highway/pedlar#over": 1} as Dictionary[String, int], "the same roads")
	var again: Dictionary = JSON.parse_string(GameSaveJsonCodec.encode(decoded.snapshot).text)
	_eq(again["player"]["character"]["roads"], root["player"]["character"]["roads"], "written again as read")
	_eq(decoded.snapshot.player.character.duplicate_snapshot().roads, roads, "a copy keeps them")
	var restored: CharacterState = CharacterStateSnapshotRestorer.restore(decoded.snapshot.player.character, EquipmentState.new())
	_eq(restored != null and restored.roads == roads, true, "restored onto the character")
	root["player"]["character"]["roads"] = {"snow.highway#rolls": "0"}
	_eq(GameSaveJsonCodec.decode(JSON.stringify(root)).snapshot, null, "a count of zero is no saved road: refused")


func _test_builder_checks() -> void:
	var builder := ContentCatalogBuilder.new()
	builder.add_document({
		"road_happenings": [
			{"id": "t.table", "map": "nowhere", "one_in": 3, "legacy_source": "native", "happenings": [
				{"id": "a", "when": {"happening": "nowhere/b"}, "over": {"happening": "nowhere/a"}},
				{"id": "b", "over": {"happening": "nowhere/none"}, "passes": [""]},
			]},
			{"id": "t.table2", "map": "nowhere", "one_in": 3, "legacy_source": "native", "happenings": [{"id": "c"}]},
		],
		"practice_spots": [
			{"id": "t.spot", "zone": "no.zone", "point": "p", "radius": 80, "kinds": ["exercise"], "percent": 150, "name": "亭", "mark": "m", "first_line": "x", "legacy_source": "native"},
			{"id": "t.spot2", "zone": "no.zone", "point": "p", "radius": 0, "kinds": ["dance"], "skills": ["sword"], "percent": 100, "name": "亭", "mark": "m", "first_line": "x", "legacy_source": "native"},
		],
	}, "t")
	_eq(builder.build(), null, "nothing is built")
	for expected: String in [
		"t.road_happenings[0].map: unknown map 'nowhere'",
		"t.road_happenings[1].map: unknown map 'nowhere'",
		"t.road_happenings[0].happenings.a: a happening's when and over cannot ask whether it is under way",
		"t.road_happenings[0].happenings.b.over.happening: no road happening 'nowhere/none'",
		"t.road_happenings[0].happenings[1].passes[0]: expected a non-empty string",
		"t.practice_spots[0].zone: unknown zone 'no.zone'",
		"t.practice_spots[1].radius: must be positive",
		"t.practice_spots[1].percent: a practice spot gives more than the formula: above 100",
	]:
		_eq(builder.errors().has(expected), true, "reported: %s (%s)" % [expected, builder.errors()])
	_eq(builder.errors().any(func(error: String) -> bool: return error.contains("kinds: expected some of")), true, "an unknown kind of training is reported")
	_eq(builder.errors().has("t.road_happenings[0].happenings.a.when.happening: no road happening 'nowhere/b'"), false, "a happening may wait on another of the tables")


func _test_practice_spot() -> void:
	var errors: Array[String] = []
	var spot: PracticeSpotDefinition = PracticeSpotDefinition.from_record(ContentRecordReader.new({
		"id": "t.pavilion", "zone": "t.zone", "point": "t.zone.pavilion", "radius": 96, "kinds": ["exercise"], "phases": ["dawn"],
		"percent": 150, "name": "路亭", "mark": "路亭晨坐", "first_line": "天光从东边漫过来。", "legacy_source": "native: test",
	}, "t", errors))
	_eq(errors, [], "a spot reads")
	_eq([spot.helps(&"exercise", &"", &"dawn"), spot.helps(&"exercise", &"", &"noon"), spot.helps(&"meditate", &"", &"dawn")], [true, false, false], "its kind, in its hour")
	var sword: PracticeSpotDefinition = PracticeSpotDefinition.from_record(ContentRecordReader.new({
		"id": "t.yard", "zone": "t.zone", "point": "p", "radius": 96, "kinds": ["practice"], "skills": ["sword"],
		"percent": 200, "name": "场", "mark": "m", "first_line": "x", "legacy_source": "native: test",
	}, "t", errors))
	_eq([errors, sword.helps(&"practice", &"sword", &"night"), sword.helps(&"practice", &"blade", &"night")], [[], true, false], "a practice spot for one skill, at any hour")
	var placed: PracticeSpotDefinition = spot.with_map(&"t.map")
	_eq([placed.map_id, placed.zone_id, placed.point_id, placed.radius, placed.percent, placed.kinds, placed.phases, placed.mark], [&"t.map", &"t.zone", &"t.zone.pavilion", 96, 150, [&"exercise"] as Array[StringName], [&"dawn"] as Array[StringName], "路亭晨坐"], "placed on its zone's map")
	_eq([PracticeSpotDefinition.scaled(10, 150), PracticeSpotDefinition.scaled(1, 150), PracticeSpotDefinition.scaled(3, 150), PracticeSpotDefinition.scaled(0, 150), PracticeSpotDefinition.scaled(10, 100), PracticeSpotDefinition.scaled(10, 50)], [15, 1, 4, 0, 10, 10], "the percent of a gain, never less than it was, nothing out of nothing")


## exercise.c, meditate.c, respirate.c and practice.c keep their formulas: the spot's percent scales
## what they give, and 100 is ES2.
func _test_spot_scales_the_formulas() -> void:
	var plain: CultivationResult = CultivationService.exercise(_cultivator(), 60, false, 0, true, 1)
	var at_spot: CultivationResult = CultivationService.exercise(_cultivator(), 60, false, 0, true, 1, 150)
	_eq(plain.calculated_gain > 1, true, "the formula gives something: %d" % plain.calculated_gain)
	_eq(at_spot.calculated_gain, PracticeSpotDefinition.scaled(plain.calculated_gain, 150), "exercise at a spot: 150%% of %d" % plain.calculated_gain)
	_eq(CultivationService.exercise(_cultivator(), 60, false, 0, true, 6, 150).calculated_gain, PracticeSpotDefinition.scaled(plain.calculated_gain * 6, 150), "after the pacing multiplier")
	_eq(CultivationService.exercise(_cultivator(), 60, false, 0, true, 1, 100).calculated_gain, plain.calculated_gain, "100 is ES2")
	var meditate: CultivationResult = CultivationService.meditate(_cultivator(), 60, false, 0, true)
	_eq(CultivationService.meditate(_cultivator(), 60, false, 0, true, 150).calculated_gain, PracticeSpotDefinition.scaled(meditate.calculated_gain, 150), "meditate at a spot")
	var respirate: CultivationResult = CultivationService.respirate(_cultivator(), 60, false, 0, true)
	_eq(CultivationService.respirate(_cultivator(), 60, false, 0, true, 150).calculated_gain, PracticeSpotDefinition.scaled(respirate.calculated_gain, 150), "respirate at a spot")
	_eq(meditate.calculated_gain > 1 and respirate.calculated_gain > 1, true, "both give something")


## 京师·门 (DECISIONS「城里的事」): a town's table is drawn by the street — a phase of the day one
## walk-in at most, only what is near the street walked into and out of sight, nothing used up
## where nothing could begin, and the one under way waits while its place is in sight.
func _test_street_table() -> void:
	var table: RoadHappeningTable = _table({"zones": ["s.a", "s.b", "s.c", "s.d"], "happenings": [
		{"id": "bill", "at": "s.d", "near": ["s.b", "s.c"], "over": {"mark": "read"}, "passes": ["torn"]},
		{"id": "thief", "at": "s.a", "near": ["s.c"], "over": {"mark": "caught"}}]})
	_eq([table.by_street(), table.happening(&"bill").at, table.happening(&"bill").near], [true, &"s.d", [&"s.b", &"s.c"]], "a street table reads its streets, places and nears")
	var errors: Array[String] = []
	RoadHappeningTable.from_record(ContentRecordReader.new({"id": "t", "map": "m", "one_in": 3, "zones": ["s.a"], "legacy_source": "native", "happenings": [{"id": "a"}]}, "t", errors))
	_eq(errors.size(), 1, "a street table's happening without a place is refused: %s" % [errors])
	errors.clear()
	RoadHappeningTable.from_record(ContentRecordReader.new({"id": "t", "map": "m", "one_in": 3, "legacy_source": "native", "happenings": [{"id": "a", "at": "s.a"}]}, "t", errors))
	_eq(errors.size(), 1, "a place on a table drawn by the map is refused: %s" % [errors])
	var state := CharacterState.new()
	var holds: Callable = _holds_for(state)
	var none: Array[StringName] = []
	_eq(RoadHappenings.street_step(state, table, 7, holds, 2, &"s.x", none), null, "a zone that is no street of the table: no walk-in")
	_eq(RoadHappenings.street_step(state, table, 7, holds, 2, &"s.d", none), null, "a street nothing is near: no walk-in")
	_eq(state.roads, {}, "and nothing used up")
	var protected_zones: Array[StringName] = [&"s.d"]
	_eq(RoadHappenings.street_step(state, table, 7, holds, 2, &"s.b", protected_zones), null, "the only one near has its place in sight: no walk-in")
	var first: RoadHappenings.Result = RoadHappenings.street_step(state, table, 7, holds, 2, &"s.b", none)
	_eq([first != null and first.began == &"bill", int(state.roads.get("t.road#phase", 0))], [true, 3], "walking into a street it is near, its place out of sight: it begins, and the phase is used")
	_eq(RoadHappenings.street_step(state, table, 7, holds, 2, &"s.c", none), null, "the same phase of the day: no second walk-in")
	_eq(RoadHappenings.street_step(state, table, 7, holds, 3, &"s.c", protected_zones), null, "the next phase, its place in sight: it waits")
	_eq(RoadHappenings.street_step(state, table, 7, holds, 3, &"s.d", none), null, "nor on its own street")
	_eq(int(state.roads.get("t.road#phase", 0)), 3, "a wait uses no phase")
	var second: RoadHappenings.Result = RoadHappenings.street_step(state, table, 7, holds, 3, &"s.a", none)
	_eq([second != null and second.ended == &"bill", second != null and second.passed == "torn", state.marks.has("torn")], [true, true, true], "walked away from: the next phase's walk-in elsewhere leaves its mark and ends it")
	var third: RoadHappenings.Result = RoadHappenings.street_step(state, table, 7, holds, 4, &"s.c", none)
	_eq(third != null and third.began == &"thief", true, "then the other, from a street it is near")
	state.marks["caught"] = 1
	_eq(RoadHappenings.leave(state, table, holds), &"thief", "settled, it ends as the player leaves the map")
	var after: RoadHappenings.Result = RoadHappenings.street_step(state, table, 7, holds, 5, &"s.c", none)
	_eq([after != null and after.began.is_empty(), state.roads.has("t.road#rest")], [true, false], "the walk-in after it brings nothing")
	# Even a fresh phase cannot restart a finished happening.
	RoadHappenings.phase_changed(state)
	_eq(RoadHappenings.street_step(state, table, 7, holds, 5, &"s.c", none), null, "everything over: no walk-in is left")


## 京师·门 (DECISIONS「叩门」): a door answer table — the first answer whose phases and condition
## hold, one wording a door a phase; a knock's own answers and whether one serves.
func _test_door_answers() -> void:
	var errors: Array[String] = []
	var table: DoorAnswerTable = DoorAnswerTable.from_record(ContentRecordReader.new({"id": "door.t", "legacy_source": "native: test", "again_say": "again", "answers": [
		{"phases": ["night", "midnight"], "answers": ["n1", "n2", "n3"]},
		{"when": {"mark": "known"}, "answers": ["friend"]},
		{"answers": ["d1", "d2"]}]}, "t", errors))
	_eq([errors, table.table_id, table.answers.size(), table.again_say], [[], &"door.t", 3, "again"], "a table reads")
	var state := CharacterState.new()
	var holds: Callable = _holds_for(state)
	var night: DoorAnswerTable.Answer = DoorAnswerTable.pick(table.answers, &"night", holds)
	_eq(night != null and night.lines == ["n1", "n2", "n3"], true, "by night, the night's answers")
	var day: DoorAnswerTable.Answer = DoorAnswerTable.pick(table.answers, &"noon", holds)
	_eq(day != null and day.lines == ["d1", "d2"], true, "by day, the rest")
	state.marks["known"] = 1
	_eq(DoorAnswerTable.pick(table.answers, &"noon", holds).lines, ["friend"], "a condition's answer once it holds, the first that fits")
	_eq(DoorAnswerTable.line(night, &"door.a", &"night"), DoorAnswerTable.line(night, &"door.a", &"night"), "one wording a door a phase")
	var said: Dictionary = {}
	for door: int in 40:
		said[DoorAnswerTable.line(night, StringName("door.%d" % door), &"night")] = true
	_eq(said.size(), 3, "and the doors of a street differ")
	errors.clear()
	DoorAnswerTable.from_record(ContentRecordReader.new({"id": "door.bad", "legacy_source": "native", "again_say": "again", "answers": [{"answers": []}]}, "t", errors))
	_eq(errors.is_empty(), false, "an answer with nothing to say is refused")
	errors.clear()
	var knock: KnockDefinition = KnockDefinition.from_record(ContentRecordReader.new({"answers": "door.t", "own": [{"phases": ["night"], "serves": true, "answers": ["open"]}]}, "t", errors))
	_eq([errors, knock.answers_id, knock.own.size(), knock.serves()], [[], &"door.t", 1, true], "a knock: its table, its own answers, whether it serves")
	errors.clear()
	var service: ServiceDefinition = ServiceDefinition.from_record(ContentRecordReader.new({"id": "t.door", "kind": "knock", "zone": "t.zone", "name": "门", "reach": 72, "knock": {"answers": "door.t"}, "legacy_source": "native"}, "t", errors))
	_eq([errors, service != null and service.knock != null], [[], true], "a knock service reads")
	errors.clear()
	ServiceDefinition.from_record(ContentRecordReader.new({"id": "t.door2", "kind": "knock", "zone": "t.zone", "name": "门", "reach": 72, "legacy_source": "native"}, "t", errors))
	_eq(errors.is_empty(), false, "a knock service without its door is refused")
	errors.clear()
	ServiceDefinition.from_record(ContentRecordReader.new({"id": "t.door3", "kind": "knock", "zone": "t.zone", "name": "门", "reach": 72, "knock": {"answers": "door.t", "own": [{"serves": true, "answers": ["open"]}]}, "legacy_source": "native"}, "t", errors))
	_eq(errors.is_empty(), false, "a door somebody sells through needs its keeper")


func _cultivator() -> CharacterState:
	var state := CharacterState.new()
	state.attributes.constitution = 30
	state.attributes.spirituality = 30
	for track: Variant in [state.essence, state.vitality, state.spirit]:
		track.maximum = 200
		track.effective = 200
		track.current = 200
	state.skills.set_raw_level(SkillIds.FORCE, 40)
	state.skills.set_raw_level(SkillIds.FONXAN_FORCE, 40)
	state.skills.map_skill(SkillIds.FORCE, SkillIds.FONXAN_FORCE)
	state.skills.set_raw_level(SkillIds.SPELLS, 40)
	state.skills.set_raw_level(SkillIds.MAGIC, 40)
	return state


func _eq(actual: Variant, expected: Variant, message: String) -> void:
	_assertions += 1
	if actual != expected:
		_failures.append("%s: expected %s, got %s" % [message, expected, actual])
