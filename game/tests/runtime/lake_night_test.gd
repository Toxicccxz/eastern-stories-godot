extends RefCounted

## 师娘彩蛋 花紫会 H3 (计划 build/plans/师娘彩蛋_花紫会_计划.md §3.4 第 4–6 场, owner 2026-12-07「继续」;
## DECISIONS「湖心那一夜」): the night on the lake after 「解缆」. Not that same night: by day at the well
## 七娘 asks the one who learned it to pole her out one night (七娘约了湖心); the night they come, the
## boat's 船缆 takes them out to 翠柳湖's middle (a map of its own, she there only that night); by the
## lamp she drops the year's spoilt knots, begins the old rule and does not finish it, and the choice:
## 系缆 (the lamp outside, dawn, a 红绳结, the move named 「系缆」 in 「解缆」's place) or 解缆 (back to the
## south shore that night, her mother's old 络子, the move keeps its name); the pole before an answer
## takes them back with nothing chosen. Afterwards: at the well her hands stop over the knot, or the
## boat has a new line; whichever 陆得财 sits in 乔阴 says the same line on either side of the 福林大街
## split, and to one whose 花紫会 line is broken. Nothing of the night reads or writes the line's marks.
## TEST-ONLY fixtures, each marked where used: the marks of H2 (taught in qiniang_test), the player's
## family, skills and experience, the 花紫会 line's marks (StoryFixtures), the clock put into a phase,
## where the player stands, the calls started as an arrival starts them, the ambience source.

## The greeting that tries to take the player off its map (TEST-ONLY, in _test_leave_broken_line).
const EXPECTED_ERRORS: Dictionary = {"greeting cannot move the player off its map": 1}
const MapPlaces := preload("res://tests/support/map_places.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const Qiniang := preload("res://tests/runtime/qiniang_test.gd")
const QINIANG: StringName = &"native.npc.qiniang"
const MASTER: StringName = &"common.npc.beggar.master"
const LU_HOME: StringName = &"native.npc.lu_decai_home"
const SPICY: StringName = &"spicyclaw"
const QUEST: StringName = &"region.lake_night"
const MOORING: StringName = &"choyin.wupeng_boat.mooring"
const LAMP: StringName = &"choyin.huxin_boat.lamp"
const POLE: StringName = &"choyin.huxin_boat.pole"
const WELL: StringName = &"choyin.s_street1"
const STREET: StringName = &"choyin.n_street1"
const BOAT: StringName = &"choyin.wupeng_boat"
const LAKE: StringName = &"choyin.huxin_boat"
const TAUGHT: String = "学了解缆"
const ASKED: String = "七娘约了湖心"
const MOORED: String = "学了系缆"
const STAYED: String = "湖心留下了"
const LEFT: String = "湖心告辞了"
const HEARD: String = "陆得财说过七娘的结"
const KNOT: StringName = &"native:choyin/red_cord_knot"
const LUOZI: StringName = &"native:choyin/old_luozi"
const AFTERTASTE: String = "七娘的结，近来打得紧。"

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_data()
	var session: WorldSessionController = await _session(tree)
	await _test_stay(tree, session)
	session.free()
	await tree.process_frame
	session = await _session(tree)
	await _test_leave_broken_line(tree, session)
	session.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures.duplicate()}


func _test_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var quest: StoryQuestDefinition = catalog.story_quest(QUEST)
	_check(quest != null and quest.line == StoryQuestDefinition.LINE_REGION, "湖心那一夜: a 地区 line")
	var ids: Array = [] if quest == null else quest.steps.map(func(step: StoryQuestDefinition.Step) -> StringName: return step.step_id)
	_check(ids == [&"answer"] and quest.step(&"answer").is_branch() and quest.step(&"answer").options.size() == 2, "one answer, a choice of two: %s" % [ids])
	var lake: NpcSpawnDefinition = catalog.spawn(&"native.huxin_boat.qiniang")
	_check(lake != null and lake.map_id == &"choyin.huxin" and lake.zone_id == LAKE and lake.staged and lake.present != null, "on the lake's middle only while her night is to come")
	var invite: NpcHooks.Call = null
	for call: NpcHooks.Call in catalog.npc(QINIANG).hooks().calls:
		if call.act.not_mark == ASKED:
			invite = call
	_check(invite != null and _names_zone(invite.act.when, WELL), "she asks at the well (by day), never on the boat the night she taught it")
	var asked: Dictionary = {}
	for call: Dictionary in _record("res://data/native/npcs.json", "npcs", QINIANG).get("calls", []):
		if call.get("not_mark") == ASKED:
			asked = call
	_check(JSON.stringify(asked.get("when", {})).contains("\"family.huazi\""), "as H2's gate: only one still of 花紫会")
	_check(JSON.stringify(_record("res://data/native/spawns.json", "spawns", &"native.huxin_boat.qiniang").get("present", {})).contains("\"dawn\""), "she stays on the lake through the dawn her 系缆 lines are said in")
	# The aftertaste: the same call on whichever 陆得财 sits in 乔阴.
	var said: Array[String] = []
	for npc_id: StringName in [MASTER, LU_HOME]:
		var lines: Array[String] = []
		for call: NpcHooks.Call in catalog.npc(npc_id).hooks().calls:
			if call.act.not_mark == HEARD:
				for step: ScriptedAct.Step in call.act.steps:
					if step.line != null:
						lines.append(step.line.text)
		said.append("\n".join(lines))
	_check(not said[0].is_empty() and said[0] == said[1] and said[0].contains(AFTERTASTE), "both 陆得财 of 乔阴 say the same: %s" % [said])
	var calls: Array[Dictionary] = []
	for where: Array in [["res://data/common/npcs.json", MASTER], ["res://data/native/npcs.json", LU_HOME]]:
		for call: Dictionary in _record(where[0], "npcs", where[1]).get("calls", []):
			if call.get("not_mark") == HEARD:
				calls.append(call)
	_check(calls.size() == 2 and calls[0] == calls[1], "the two 陆得财's call is one record, written twice (when, after, steps): %s" % [calls])
	# Her items: plain things, nothing to wear or wield, nothing to sell.
	for item_id: StringName in [KNOT, LUOZI]:
		var item: ItemContentDefinition = catalog.item(item_id)
		_check(item != null and item.value == 0 and item.weapon_definition() == null and item.armor_definition() == null, "%s: a plain thing" % item_id)
		_check(not VoxelItemLook.look(item_id).is_empty(), "%s has a look" % item_id)
	# Nothing of the night reads or writes the 花紫会 line's marks.
	var named: Array[String] = []
	for service_id: StringName in [MOORING, LAMP, POLE]:
		_marks_in(_record("res://data/choyin/world.json", "services", service_id), named)
	_marks_in(_record("res://data/story/region_lake_night.json", "quests", QUEST), named)
	_marks_in(_record("res://data/native/spawns.json", "spawns", &"native.huxin_boat.qiniang"), named)
	_check(not named.is_empty() and named.all(func(mark: String) -> bool: return Qiniang.HERS.has(mark)), "the night's marks are hers: %s" % [named])


## A grown 花紫会 disciple who learned 「解缆」, on the 认了二十三个结 side: asked at the well (not the
## night before), out to the lake, 系缆; at dawn the 红绳结 and 「系缆」; the well, the boat, and the
## 陆得财 who came home to 乔阴.
func _test_stay(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var catalog: ContentCatalog = GameContent.catalog()
	_grown(session)
	StoryFixtures.huazi_found(session)
	StoryFixtures.huazi_letter(session)
	StoryFixtures.huazi_rescued(session)
	StoryFixtures.huazi_settled(session, true)
	var line_marks: Array[String] = _line_marks(state)
	# The night she taught it: on the boat she does not ask.
	_set_phase(session, &"night") # TEST-ONLY: the night of 「解缆」
	var boat: WorldMapController = await _shore(tree, session)
	var qiniang: NpcRuntimeState = _first(session, BOAT, QINIANG)
	_check(qiniang != null, "on her boat by night")
	if qiniang == null:
		return
	await _stand_by(tree, boat, session.player_runtime(), qiniang)
	await _greet(tree, boat, qiniang)
	_check(not state.marks.has(ASKED), "that night on the boat: not asked")
	await _use(tree, boat, MOORING, BOAT)
	_check(session.active_map_id() == &"choyin.wupeng" and _said(_recent(ui, 6), "还是七娘的那个结"), "the 船缆, not asked yet: 「解缆」's line, nowhere to go")
	# By day at the well: asked.
	_check(session.wait_until_phase([&"morning"]), "morning")
	var town: WorldMapController = await _well(tree, session)
	qiniang = _first(session, WELL, QINIANG)
	_check(qiniang != null, "by day at the well")
	if qiniang == null:
		return
	await _stand_by(tree, town, session.player_runtime(), qiniang)
	await _greet(tree, town, qiniang)
	_check(state.marks.get(ASKED, 0) == 1 and _said(_recent(ui, 12), "到湖心去") and _said(_recent(ui, 12), "别跟会里的人说"), "at the well: one night a year, to the lake's middle; tell nobody of the 会: %s" % [_recent(ui, 8)])
	session.record_journal()
	_check(StoryQuestLog.current_step(state, catalog.story_quest(QUEST)) != null and StoryQuestLog.current_step(state, catalog.story_quest(QUEST)).step_id == &"answer", "the line begins: pole her out")
	# By day the boat's line waits for the night.
	boat = await _shore(tree, session)
	await _use(tree, boat, MOORING, BOAT)
	_check(session.active_map_id() == &"choyin.wupeng" and _said(_recent(ui, 6), "夜里来"), "by day: come at night")
	# The night: out to the lake's middle.
	_check(session.wait_until_phase([&"night"]), "night")
	var lake: WorldMapController = await _out(tree, session)
	_check(lake != null, "the 船缆 by her: out on the lake")
	if lake == null:
		return
	_check(_said(_recent(ui, 20), "哪一夜，是我定的"), "「今夜就是那一夜」")
	_check(_first(session, LAKE, QINIANG) != null, "she is out there with them")
	TestFeel.use()
	await _use(tree, lake, LAMP, LAKE, false)
	var faces: Dictionary[String, Texture2D] = {}
	TestFeel.read_pages(ui.dialogue_box, faces)
	var serious: Texture2D = PersonPortraits.bust(String(QINIANG) + ".night")
	var smile: Texture2D = PersonPortraits.texture(String(QINIANG) + ".night", "bust_smile")
	_check(serious != null and faces.get("花紫会有条老规矩：打结的人不嫁人。嫁了谁……") == serious and ui.dialogue_box.bust_texture(false) == serious, "her face grows serious and stays so while she waits for the answer")
	_check(_said(_recent(ui, 30), "打结的人不嫁人。嫁了谁……") and _said(_recent(ui, 30), "她没有说下去"), "the old rule begun, not finished")
	_check(ui.is_asking() and _index(ui, "系缆") >= 0 and _index(ui, "解缆") >= 0, "she asks: 系缆 or 解缆")
	ui.confirm_prompt.choice_buttons[_index(ui, "系缆")].pressed.emit()
	await _settle(tree)
	_check(ui.is_asking() and ui.confirm_prompt.message.text == "系好船缆，和七娘在湖心过夜吗？\n两种选择都不影响武学强度和门派关系。", "系缆: confirm without revealing the move or the outcome")
	_check(not _said(_recent(ui, 30), "我想听自己的"), "七娘 waits for the player's answer")
	ui.confirm_prompt.cancel_button.pressed.emit()
	await _settle(tree)
	_check(ui.dialogue_box.hosted() == ui.confirm_prompt and ui.dialogue_box.bust_texture(false) == serious and not state.marks.has(STAYED), "cancelling the confirmation returns to the same serious face, still undecided")
	ui.confirm_prompt.choice_buttons[_index(ui, "系缆")].pressed.emit()
	await _settle(tree)
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	await MapPlaces.until_built(tree, session)
	await _settle(tree)
	var pages: Array[String] = TestFeel.read_pages(ui.dialogue_box, faces)
	TestFeel.restore()
	_check(faces.get("今夜，我想听自己的。") == serious and smile != null and faces.get("七娘把风灯挂到篷外，掀起篷帘等你。") == smile, "the smile comes when she lifts the curtain, after she has made up her mind")
	_check(faces.get("这个结，我只打过这一回。") == PersonPortraits.bust(String(QINIANG), "smile"), "her usual clothes at dawn")
	_check(_said(pages, "我想听自己的") and _said(pages, "雾里只剩一点灯火") and _said(pages, "这个结，我只打过这一回"), "the boat's return keeps both the night and dawn pages")
	_check(state.marks.get(STAYED, 0) == 1 and state.marks.get(MOORED, 0) == 1 and not state.marks.has(LEFT), "系缆: stayed")
	var night: Array[String] = _recent(ui, 30)
	_check(_said(night, "守了半辈子规矩") and _said(night, "我想听自己的") and _said(night, "掀起篷帘等你"), "七娘 makes a choice of her own and invites the player in")
	_check(_said(night, "雾里只剩一点灯火") and session.day_clock().phase().phase_id == &"dawn", "the lantern in the mist; dawn (%s)" % session.day_clock().phase().phase_id)
	_check(_carries(session, KNOT) and not _carries(session, LUOZI), "the 红绳结, not the 络子")
	_check(catalog.skill(SPICY).performs(&"moor", state) and not catalog.skill(SPICY).performs(&"untie", state), "「系缆」 is theirs in 「解缆」's place")
	_check(session.active_map_id() == &"choyin.wupeng" and session.player_runtime().world_location().zone_id == BOAT, "poled back to the south shore, on the deck")
	_check(_first(session, BOAT, QINIANG) == null, "at dawn she is gone ashore")
	session.record_journal()
	_check(state.quests.has("%s/answer/stay" % QUEST) and state.quests.has("%s#done" % QUEST), "the line is done, the 系缆 way")
	_check(_line_marks(state) == line_marks, "the 花紫会 line's marks untouched")
	await _use(tree, session.active_map() as WorldMapController, MOORING, BOAT)
	_check(_said(_recent(ui, 6), "红绳") and _said(_recent(ui, 6), "歪歪扭扭的结还在"), "the 船缆 afterwards: she kept the player's crooked knot")
	# The next day at the well: nothing said; her hands stop.
	_set_phase(session, &"noon") # TEST-ONLY
	town = await _well(tree, session)
	qiniang = _first(session, WELL, QINIANG)
	_check(qiniang != null, "the next day: at the well as ever")
	if qiniang == null:
		return
	var knot: Array[String] = _ask(town, qiniang, "结")
	_check(_said(knot, "停了一下") and not _said(knot, "换了根新的"), "「结」: her hands stop a moment: %s" % [knot])
	# The 陆得财 who came home (认了二十三个结): the line.
	var lu: NpcRuntimeState = _first(session, STREET, LU_HOME)
	_check(lu != null and _first(session, STREET, MASTER) == null, "认了二十三个结: the 真龙头 sits in 乔阴")
	if lu == null:
		return
	await _stand_by(tree, town, session.player_runtime(), lu)
	await _greet(tree, town, lu)
	_check(state.marks.get(HEARD, 0) == 1 and _said(_recent(ui, 8), AFTERTASTE), "陆得财: 「%s」" % AFTERTASTE)


## A grown 花紫会 disciple whose line broke (the letter to the 官府): the night walked all the same; the
## pole before an answer back with nothing chosen; out again, 解缆: back that night, the old 络子,
## 「解缆」 kept; the boat's new line, the well, and the 陆得财 who never left 乔阴.
func _test_leave_broken_line(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var catalog: ContentCatalog = GameContent.catalog()
	_grown(session)
	for mark: String in ["密信给了官府", "花紫会的线断了"]:
		state.marks[mark] = 1 # TEST-ONLY: the 花紫会 line broken
	var line_marks: Array[String] = _line_marks(state)
	_set_phase(session, &"morning") # TEST-ONLY
	var town: WorldMapController = await _well(tree, session)
	var qiniang: NpcRuntimeState = _first(session, WELL, QINIANG)
	_check(qiniang != null, "by day at the well")
	if qiniang == null:
		return
	await _stand_by(tree, town, session.player_runtime(), qiniang)
	await _greet(tree, town, qiniang)
	_check(state.marks.get(ASKED, 0) == 1, "the line broken, she asks all the same")
	# Out, then back by the pole before an answer: nothing chosen.
	_check(session.wait_until_phase([&"night"]), "night")
	var lake: WorldMapController = await _out(tree, session)
	_check(lake != null, "out on the lake")
	if lake == null:
		return
	await _use(tree, lake, POLE, LAKE)
	await MapPlaces.until_built(tree, session)
	await _settle(tree)
	_check(_said(_recent(ui, 12), "话还没说完") and session.active_map_id() == &"choyin.wupeng", "the pole first: 「话还没说完，就要回去？」 and back")
	_check(not state.marks.has(STAYED) and not state.marks.has(LEFT) and state.marks.get(ASKED, 0) == 1, "nothing chosen; she still asks")
	# A greeting (her own act) still cannot take the player off its map; only a room's act can.
	var on_boat: NpcRuntimeState = _first(session, BOAT, QINIANG)
	var errors: Array[String] = []
	var greeting: ScriptedAct = ScriptedAct.from_record(ContentRecordReader.new({"steps": [{"say": "走。"}, {"move": String(LAKE), "point": "choyin.huxin_boat.arrival"}]}, "test", errors)) # TEST-ONLY
	if on_boat != null and errors.is_empty():
		(session.active_map() as WorldMapController).acts.run(greeting, on_boat, func(_n: int) -> int: return 0)
		await _settle(tree)
		_close_box(ui)
	_check(on_boat != null and errors.is_empty() and session.active_map_id() == &"choyin.wupeng", "a greeting that tries to take them out: refused, still on the shore")
	# Out again (the same night: she is back on her boat), 解缆.
	lake = await _out(tree, session)
	_check(lake != null and _first(session, LAKE, QINIANG) != null, "out again, she with them")
	if lake == null:
		return
	await _use(tree, lake, LAMP, LAKE)
	_check(ui.is_asking() and _index(ui, "解缆") >= 0, "her question")
	ui.confirm_prompt.choice_buttons[_index(ui, "解缆")].pressed.emit()
	await _settle(tree)
	_check(ui.is_asking() and ui.confirm_prompt.message.text == "这就撑船回南岸吗？\n两种选择都不影响武学强度和门派关系。", "解缆: confirm without revealing her gift")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	_close_box(ui)
	await MapPlaces.until_built(tree, session)
	await _settle(tree)
	_check(state.marks.get(LEFT, 0) == 1 and not state.marks.has(STAYED) and not state.marks.has(MOORED), "解缆: nothing of the night")
	_check(not _said(_recent(ui, 30), "我想听自己的") and not _said(_recent(ui, 30), "掀起篷帘等你"), "解缆: no private invitation")
	_check(_carries(session, LUOZI) and not _carries(session, KNOT), "the 络子, not the 红绳结")
	_check(catalog.skill(SPICY).performs(&"untie", state) and not catalog.skill(SPICY).performs(&"moor", state), "「解缆」 still theirs, not 「系缆」")
	_check(session.active_map_id() == &"choyin.wupeng" and [&"night", &"midnight"].has(session.day_clock().phase().phase_id) and _first(session, BOAT, QINIANG) != null, "back on the south shore that night, she on her boat")
	session.record_journal()
	_check(state.quests.has("%s/answer/leave" % QUEST) and state.quests.has("%s#done" % QUEST), "the line is done, the 解缆 way")
	_check(_line_marks(state) == line_marks, "the 花紫会 line's marks untouched")
	await _use(tree, session.active_map() as WorldMapController, MOORING, BOAT)
	_check(_said(_recent(ui, 6), "换了一根新的") and not _said(_recent(ui, 6), "歪歪扭扭"), "the 船缆 afterwards: a new line, no crooked knot")
	# The next day: the well, and 陆得财 (the line broken: the 管事 one, still on 福林大街).
	_check(session.wait_until_phase([&"morning"]), "morning")
	town = await _well(tree, session)
	qiniang = _first(session, WELL, QINIANG)
	_check(qiniang != null, "the next day: at the well as ever")
	if qiniang == null:
		return
	_check(_said(_ask(town, qiniang, "结"), "船缆我换了根新的"), "「结」: 「船缆我换了根新的」")
	var lu: NpcRuntimeState = _first(session, STREET, MASTER)
	_check(lu != null and _first(session, STREET, LU_HOME) == null, "the line broken: the 管事 陆得财 sits in 乔阴")
	if lu == null:
		return
	await _stand_by(tree, town, session.player_runtime(), lu)
	await _greet(tree, town, lu)
	_check(state.marks.get(HEARD, 0) == 1 and _said(_recent(ui, 8), AFTERTASTE), "陆得财, the line broken: 「%s」" % AFTERTASTE)
	# By day on the lake (TEST-ONLY: as a save made there would load), she gone: the pole still takes them back.
	var lake_by_day: WorldMapController = MapPlaces.enter(session, LAKE, &"choyin.huxin_boat.arrival")
	await MapPlaces.until_built(tree, session)
	await _beats(tree, session)
	_check(lake_by_day != null and _first(session, LAKE, QINIANG) == null, "the lake by day: nobody")
	if lake_by_day == null:
		return
	await _use(tree, lake_by_day, POLE, LAKE)
	await MapPlaces.until_built(tree, session)
	await _settle(tree)
	_check(session.active_map_id() == &"choyin.wupeng" and _said(_recent(ui, 8), "往南岸撑了回去"), "the pole, any other time: back to the south shore")


## H2's marks by hand (TEST-ONLY: taught in qiniang_test): grown, of 花紫会, 油流麻香手 at 40, 「解缆」 learned.
func _grown(session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	StoryFixtures.huazi_joined(session)
	state.progression.combat_experience = 50000 # TEST-ONLY
	state.skills.set_raw_level(SPICY, 40) # TEST-ONLY
	state.skills.set_raw_level(&"unarmed", 40) # TEST-ONLY
	state.skills.map_skill(&"unarmed", SPICY)
	for mark: String in ["七娘看过你", "七娘要讨三手", "七娘点了头", TAUGHT]:
		state.marks[mark] = 1 # TEST-ONLY


## The 花紫会 line's marks the player holds (sorted): what the night must not touch.
func _line_marks(state: CharacterState) -> Array[String]:
	var marks: Array[String] = []
	for mark: String in state.marks:
		if not Qiniang.HERS.has(mark) and mark != HEARD:
			marks.append(mark)
	marks.sort()
	return marks


## On the south shore (TEST-ONLY: taken there), the boat's map.
func _shore(tree: SceneTree, session: WorldSessionController) -> WorldMapController:
	var map: WorldMapController = MapPlaces.enter(session, &"choyin.south_shore", &"choyin.south_shore.path_arrival")
	await MapPlaces.until_built(tree, session)
	await _beats(tree, session)
	return map


## By the well (TEST-ONLY: taken to the 西南 road, then placed in the square).
func _well(tree: SceneTree, session: WorldSessionController) -> WorldMapController:
	var town: WorldMapController = MapPlaces.enter(session, &"choyin.sw_road1", &"choyin.sw_road1.shore_return")
	await MapPlaces.until_built(tree, session)
	await _settle(tree)
	if town != null:
		town.place_player(WELL, MapPlaces.zone_spot(town, WELL))
	await _beats(tree, session)
	return town


## The night's 船缆 by her: out to the lake's middle. The lake's map, or null.
func _out(tree: SceneTree, session: WorldSessionController) -> WorldMapController:
	var boat: WorldMapController = await _shore(tree, session)
	if boat == null or _first(session, BOAT, QINIANG) == null:
		return null
	await _use(tree, boat, MOORING, BOAT)
	await MapPlaces.until_built(tree, session)
	await _beats(tree, session)
	var map: WorldMapController = session.active_map() as WorldMapController
	return map if map != null and map.map_id() == &"choyin.huxin" and session.player_runtime().world_location().zone_id == LAKE else null


## An act used (TEST-ONLY: the player set at it), its lines read.
func _use(tree: SceneTree, map: WorldMapController, service_id: StringName, zone_id: StringName, close_box: bool = true) -> void:
	var act: ActService = null if map == null else map.service(service_id) as ActService
	_check(act != null and map.place_player(zone_id, MapPlaces.service_spot(map, service_id)), "TEST-ONLY: at %s" % service_id)
	await _settle(tree)
	if act != null:
		act.interact()
	await _settle(tree)
	if close_box:
		_close_box(map.hud())


## Her (or his) call as an arrival in their place starts it (TEST-ONLY), its beat let run.
func _greet(tree: SceneTree, map: WorldMapController, npc: NpcRuntimeState) -> void:
	map.npc_life._start_own_calls(npc) # TEST-ONLY
	for seconds: float in [0.0, 1.0, 1.0, 1.0]:
		map.npc_life._advance_ambience(seconds) # TEST-ONLY
	await _settle(tree)
	_close_box(map.hud())


## A few NPC heartbeats (arrivals are noted on them, as in play).
func _beats(tree: SceneTree, session: WorldSessionController) -> void:
	for second: int in 3:
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)


## TEST-ONLY: the clock put a minute into `phase_id`.
func _set_phase(session: WorldSessionController, phase_id: StringName) -> void:
	var clock: DayClock = session.day_clock()
	var phases: Array[StringName] = [phase_id]
	clock.set_day_seconds(clock.day_seconds() + clock.seconds_until_phase(phases) + 60)


## The player stands beside `npc` (as a visitor walks up to them).
func _stand_by(tree: SceneTree, map: WorldMapController, player: WorldPlayerRuntimeState, npc: NpcRuntimeState) -> void:
	var body: Node2D = map.runtime_body_for_character(npc.character_id)
	var placed: bool = body != null
	if placed:
		placed = false
		for offset: Vector2 in [Vector2(0, 40), Vector2(40, 0), Vector2(-40, 0), Vector2(0, -40), Vector2(32, 32), Vector2(-32, 32)]:
			if map.place_player(npc.world_location().zone_id, body.global_position + offset):
				placed = true
				break
	_check(placed, "standing beside %s" % npc.definition().display_name)
	await tree.physics_frame
	await tree.process_frame
	player.set_world_location(map.location_for_zone(npc.world_location().zone_id))


## Whether `condition` asks the player to stand in `zone_id` (somewhere in it).
func _names_zone(condition: JournalEntryDefinition, zone_id: StringName) -> bool:
	if condition == null:
		return false
	if condition.when == JournalEntryDefinition.When.ZONE and StringName(condition.key) == zone_id:
		return true
	return condition.parts.any(func(part: JournalEntryDefinition) -> bool: return _names_zone(part, zone_id))


## The record of `id` in the data file's `list`.
func _record(path: String, list: String, id: StringName) -> Dictionary:
	for record: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(path))[list]:
		if record.get("id") == String(id):
			return record
	_check(false, "%s in %s" % [id, path])
	return {}


## Every mark named under a key with "mark" in it, anywhere in `node`.
func _marks_in(node: Variant, into: Array[String]) -> void:
	if node is Dictionary:
		for key: Variant in node:
			var value: Variant = node[key]
			if str(key).contains("mark"):
				if value is String:
					into.append(value)
				elif value is Array:
					for mark: Variant in value:
						if mark is String:
							into.append(mark)
			_marks_in(value, into)
	elif node is Array:
		for value: Variant in node:
			_marks_in(value, into)


func _carries(session: WorldSessionController, item_id: StringName) -> bool:
	var inventory: InventoryState = session.inventory_state()
	var carried := ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, session.player_runtime().character_id)
	for instance_id: StringName in inventory.direct_children(carried):
		var item: ItemInstance = session.item_instance_index().resolve(instance_id)
		if item != null and item.item_definition_id == item_id:
			return true
	return false


func _index(ui: SharedGameplayUI, prefix: String) -> int:
	if not ui.is_asking():
		return -1
	for index: int in ui.confirm_prompt.choice_buttons.size():
		var button: Button = ui.confirm_prompt.choice_buttons[index]
		if button.visible and button.text.begins_with(prefix):
			return index
	return -1


## The dialogue box read to its end and shut (the scene's lines).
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
	session.configure_source_entry("乌篷船", CharacterState.GENDER_FEMALE)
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
		_failures.append("lake_night: " + message)
