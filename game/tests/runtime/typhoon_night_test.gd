extends RefCounted

## 师娘彩蛋 番坊 G3 (计划 build/plans/师娘彩蛋_番坊_计划.md §4.3 第 3–5 条, §4.4, owner 2026-12-07「都照推荐」;
## DECISIONS「台风夜与待月」): the typhoon night after 「待潮」. Not the visit she taught it: coming into
## the 研刀房 again, the wind rising, she has something to say (静有话说); at her 研石 she shows the
## letter home she writes every year and asks the player to wait at the 码头 with her the typhoon
## night and not to tell 早川 — through the one choice (and its confirm): not agreed, nothing is
## lost and she asks again. Agreed, the nights she is at the west jetty's head, not at her 研石; the
## boat does not come, and the jetty takes them into the boatmen's 船屋 (a map of its own, she there
## only that night). Under the lamp she looks at the letter a long time, and the choice: bar the door
## and stay (the lamp out, dawn, a moon in a gap of the cloud, her 小研石, the move named 「待月」 in
## 「待潮」's place, the letter unsent) or walk her back (dawn outside the 研刀房, the 油纸, 「待潮」 kept);
## the door before an answer takes them back out with nothing chosen. Afterwards 早川 says one line,
## the same either way, and her 「信」 answers 「没寄」 or 「明年还等」. Nothing of it reads or writes a
## mark of chapter 7. TEST-ONLY fixtures, each marked where used: the marks of G2 (taught in
## shizu_test), the player's family, skills and experience, chapter 7's marks a 鬼笠馆 disciple holds,
## the clock put into a phase, where the player stands, the calls started as an arrival starts them,
## the ambience source.

const MapPlaces := preload("res://tests/support/map_places.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const Shizu := preload("res://tests/runtime/shizu_test.gd")
const SHIZU: StringName = &"native.npc.shizu"
const MASTER: StringName = &"fanfang.npc.ronin_master"
const GHOST: StringName = &"ghost-hat-sword"
const FAMILY: StringName = &"family.ghost_hat_ronin"
const QUEST: StringName = &"region.typhoon_night"
const ROOM: StringName = &"fanfang.whetstone_room"
const DOJO: StringName = &"fanfang.dojo"
const DOCK: StringName = &"fanfang.dock"
const SHED: StringName = &"fanfang.boathouse_room"
const SPOT: StringName = &"fanfang.whetstone_room.shizu.1"
const STONE: StringName = &"fanfang.whetstone_room.whetstone"
const JETTY: StringName = &"fanfang.dock.west_jetty"
const LAMP: StringName = &"fanfang.boathouse_room.lamp"
const DOOR: StringName = &"fanfang.boathouse_room.door"
const TALK: String = "静有话说"
const AGREED: String = "答应了静"
const NOBOAT: String = "船没来"
const STAYED: String = "船屋留下了"
const LEFT: String = "船屋告辞了"
const MOON: String = "学了待月"
const TIDE: String = "学了待潮"
const HEARD: String = "早川说过静的话"
const PEBBLE: StringName = &"native:fanfang/small_whetstone"
const PAPER: StringName = &"native:fanfang/oil_paper"
const AFTERTASTE: String = "静说你的刀，收得回来了。"
## Chapter 7's marks (番坊 A–D): what a 鬼笠馆 disciple holds, and what nothing of the night may name.
const CHAPTER7: Array[String] = ["安敦说了铜牒", "站了浪人", "早川见过你", "过了一刀", "铜牒到手", "争地过了", "站了大秦人", "早川拒了你", "大秦人留下了", "鬼笠馆的弟子"]

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_data()
	var session: WorldSessionController = await _session(tree)
	await _test_stay(tree, session)
	session.free()
	await tree.process_frame
	session = await _session(tree)
	await _test_leave(tree, session)
	session.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures.duplicate()}


func _test_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var quest: StoryQuestDefinition = catalog.story_quest(QUEST)
	_check(quest != null and quest.line == StoryQuestDefinition.LINE_REGION, "台风夜: a 地区 line")
	var ids: Array = [] if quest == null else quest.steps.map(func(step: StoryQuestDefinition.Step) -> StringName: return step.step_id)
	_check(ids == [&"jetty", &"answer"] and quest.step(&"answer").is_branch() and quest.step(&"answer").options.size() == 2, "jetty, then answer: a choice of two: %s" % [ids])
	for spawn_id: StringName in [&"native.dock.shizu", &"native.boathouse.shizu"]:
		var spawn: NpcSpawnDefinition = catalog.spawn(spawn_id)
		_check(spawn != null and spawn.staged and spawn.present != null, "%s: there only while her night is to come" % spawn_id)
	_check(catalog.spawn(&"native.boathouse.shizu").map_id == &"fanfang.boathouse" and catalog.spawn(&"native.dock.shizu").zone_id == DOCK, "the 船屋 a map of its own; the jetty on the 码头")
	_check(JSON.stringify(_record("res://data/fanfang/spawns.json", "spawns", "native.whetstone_room.shizu").get("until", {})).contains(AGREED), "her 研石 empty the nights she waits at the 码头")
	_check(catalog.zone(SHED) != null and catalog.zone(SHED).map_id == &"fanfang.boathouse" and catalog.room(&"native:fanfang/boathouse") != null, "the 船屋: one room, its own map")
	# 「待月」: 「待潮」 by another name; one player has one of the two.
	var skill: SkillDefinition = catalog.skill(GHOST)
	var moon: PerformFunction = SpecialFunctions.perform(&"wait_moon")
	_check(moon is WaitMoonPerform and moon is WaitTidePerform and moon.label == "「待月」" and moon.holds_till_blow and moon.number_keys.is_empty(), "「待月」: 「待潮」 under another name")
	_check(skill.perform_functions.has(&"wait_moon") and catalog.pacing().beat_rules().cost_of_action(&"perform/wait_moon") == 1, "鬼笠刀法 lists it; one hand")
	_check(skill.performs(&"wait_tide", _learned([TIDE])) and not skill.performs(&"wait_moon", _learned([TIDE])), "taught 「待潮」 only: 「待潮」")
	_check(not skill.performs(&"wait_tide", _learned([TIDE, MOON])) and skill.performs(&"wait_moon", _learned([TIDE, MOON])), "the night stayed: 「待月」 in its place, never both")
	_check(not skill.performs(&"wait_tide", _learned([])) and not skill.performs(&"wait_moon", _learned([])), "neither without her")
	var family: FamilyDefinition = catalog.family(FAMILY)
	var her_guide: FamilyDefinition.SchoolGuide = null
	for guide: FamilyDefinition.SchoolGuide in ([] if family == null else family.guides):
		if guide.npc_id == SHIZU:
			her_guide = guide
	_check(her_guide != null and her_guide.at_zone == ROOM and not her_guide.refuse_elsewhere.is_empty(), "her 喂招 only in the 研刀房 (she is on the jetty and in the 船屋 this night)")
	# Her things: plain, nothing to wear or wield, nothing to sell.
	for item_id: StringName in [PEBBLE, PAPER]:
		var item: ItemContentDefinition = catalog.item(item_id)
		_check(item != null and item.value == 0 and item.weapon_definition() == null and item.armor_definition() == null, "%s: a plain thing" % item_id)
		_check(not VoxelItemLook.look(item_id).is_empty(), "%s has a look" % item_id)
	# 早川: one call, the same either way, his own mark; nothing else of his changed.
	var calls: Array[Dictionary] = []
	for call: Dictionary in _record("res://data/fanfang/npcs.json", "npcs", String(MASTER)).get("calls", []):
		if JSON.stringify(call).contains("静"):
			calls.append(call)
	_check(calls.size() == 1 and calls[0].get("not_mark") == HEARD and JSON.stringify(calls[0].get("when")).contains(STAYED) and JSON.stringify(calls[0].get("when")).contains(LEFT), "早川's one call, on either side of the night")
	_check(not calls.is_empty() and JSON.stringify(calls[0].get("steps")).contains(AFTERTASTE), "his line: 「%s」" % AFTERTASTE)
	var master: Dictionary = _record("res://data/fanfang/npcs.json", "npcs", String(MASTER))
	master["calls"] = (master.get("calls", []) as Array).filter(func(call: Dictionary) -> bool: return not JSON.stringify(call).contains("静"))
	_check(not JSON.stringify(master).contains("静"), "早川's record otherwise names no 静")
	# Nothing of the night reads or writes chapter 7's marks: its marks are hers.
	var named: Array[String] = []
	for service_id: String in [String(STONE), String(JETTY), String(LAMP), String(DOOR)]:
		_marks_in(_record("res://data/fanfang/world.json", "services", service_id), named)
	_marks_in(_record("res://data/story/region_typhoon_night.json", "quests", String(QUEST)), named)
	for spawn_id: String in ["native.whetstone_room.shizu", "native.dock.shizu", "native.boathouse.shizu"]:
		_marks_in(_record("res://data/fanfang/spawns.json", "spawns", spawn_id), named)
	_marks_in(_record("res://data/fanfang/npcs.json", "npcs", String(SHIZU)), named)
	_marks_in(calls, named)
	_check(named.size() >= 20 and named.all(func(mark: String) -> bool: return Shizu.HERS.has(mark)), "the night's marks are hers: %s" % [named])
	_check(named.all(func(mark: String) -> bool: return not CHAPTER7.has(mark)), "none of chapter 7's")


## A grown 鬼笠馆 disciple who learned 「待潮」: back in the 研刀房 she has something to say; at the 研石,
## not agreed first (nothing lost, asked again), then agreed. By day the jetty is empty; at night she
## waits there, the boat does not come, into the 船屋: the door barred, the lamp out, dawn, the moon,
## the 小研石 and 「待月」; 早川's line, her 「信」.
func _test_stay(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var catalog: ContentCatalog = GameContent.catalog()
	_grown(session)
	var line_marks: Array[String] = _line_marks(state)
	_set_phase(session, &"morning") # TEST-ONLY
	var hall: WorldMapController = await _hall(tree, session)
	var shizu: NpcRuntimeState = MapPlaces.npc_at(session, SPOT)
	_check(shizu != null, "by day at her 研石")
	if shizu == null:
		return
	await _greet(tree, hall, shizu)
	_check(state.marks.get(TALK, 0) == 1 and _said(_recent(ui, 8), "起风了") and _said(_recent(ui, 8), "有件事"), "coming in again: the wind rising, something to say")
	session.record_journal()
	var quest: StoryQuestDefinition = catalog.story_quest(QUEST)
	_check(not StoryQuestLog.is_started(state, quest), "her invitation alone does not start the quest")
	# At the 研石: the letter; not agreed.
	await _use(tree, hall, STONE, ROOM)
	_check(_said(_recent(ui, 20), "寄回倭国") and _said(_recent(ui, 20), "别告诉早川"), "the letter home; tell 早川 nothing")
	_check(ui.is_asking() and _index(ui, "答应她") >= 0 and _index(ui, "容我想想") >= 0, "she asks: agree, or not")
	ui.confirm_prompt.choice_buttons[_index(ui, "容我想想")].pressed.emit()
	await _settle(tree)
	_close_box(ui)
	session.record_journal()
	_check(not state.marks.has(AGREED) and _said(_recent(ui, 6), "慢慢想") and not StoryQuestLog.is_started(state, quest), "time to think: no promise or open quest")
	# Again: agreed, through the one confirm.
	await _use(tree, hall, STONE, ROOM)
	_check(ui.is_asking() and _index(ui, "答应她") >= 0, "the 研石 again: she asks again")
	ui.confirm_prompt.choice_buttons[_index(ui, "答应她")].pressed.emit()
	await _settle(tree)
	_check(ui.is_asking() and ui.confirm_prompt.message.text.contains("替她瞒着早川") and not ui.confirm_prompt.message.text.contains("不会知道"), "a promise of secrecy without predicting its outcome")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	_close_box(ui)
	_check(state.marks.get(AGREED, 0) == 1 and _said(_recent(ui, 6), "码头西边的栈桥头"), "agreed: the west jetty's head, the typhoon night")
	session.record_journal()
	_check(StoryQuestLog.is_active(state, quest) and StoryQuestLog.current_step(state, quest).step_id == &"jetty", "next: the night at the 码头")
	_check(_said(_ask(hall, shizu, "信"), "栈桥头"), "「信」 now: where she will be")
	_check(quest.step(&"jetty").objective.contains("入夜") and quest.step(&"jetty").target.zone_id == DOCK, "the jetty after dark, no weather gate")
	# By day the jetty is a jetty.
	var port: WorldMapController = await _port(tree, session)
	await _use(tree, port, JETTY, DOCK)
	_check(session.active_map_id() == &"fanfang.port" and _said(_recent(ui, 4), "栈桥头空着"), "by day: nobody on the jetty")
	# The night: she is at the jetty, not at her 研石.
	_check(session.wait_until_phase([&"night"]), "night")
	port = await _port(tree, session)
	_check(_first(session, DOCK, SHIZU) != null, "at night she waits on the west jetty")
	var waiting: NpcRuntimeState = _first(session, DOCK, SHIZU)
	if waiting != null and port.select_npc(waiting.character_id):
		var guide: FamilyDefinition.SchoolGuide = port.selection.selected_guide()
		_check(guide != null and guide.at_zone == ROOM and port.selection.lesson_refusal(waiting, guide) == guide.refuse_elsewhere, "on the jetty her 喂招 is refused: only in the 研刀房")
	var shed: WorldMapController = await _in_shed(tree, session)
	_check(shed != null, "the boat not come: into the 船屋")
	if shed == null:
		return
	_check(_said(_recent(ui, 24), "今年不来了") and state.marks.get(NOBOAT, 0) == 1, "「今年不来了」")
	session.record_journal()
	var answer: StoryQuestDefinition.Step = StoryQuestLog.current_step(state, quest)
	_check(answer.step_id == &"answer" and answer.objective.contains("风灯") and answer.target_for(state.marks).zone_id == SHED, "now sit at the lamp inside the 船屋")
	# (The 码头 is judged again only when the player next comes onto it: her jetty marker is off then.)
	_check(_first(session, SHED, SHIZU) != null, "she is in the 船屋 with them")
	await _use(tree, shed, LAMP, SHED)
	_check(_said(_recent(ui, 30), "写给我娘的") and _said(_recent(ui, 30), "她看了很久"), "the letter looked at a long time")
	_check(ui.is_asking() and _index(ui, "闩上门") >= 0 and _index(ui, "冒雨送她回馆") >= 0, "she asks: stay or go")
	ui.confirm_prompt.choice_buttons[_index(ui, "闩上门")].pressed.emit()
	await _settle(tree)
	_check(ui.is_asking() and ui.confirm_prompt.message.text == "闩上船屋的门，让静靠着你的肩等风停吗？\n两种选择都不影响武学强度和门派关系。", "stay: the closeness is clear, the outcome is not revealed")
	_check(not _said(_recent(ui, 30), "靠在你肩上"), "still waiting for consent")
	TestFeel.use()
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	await MapPlaces.until_built(tree, session)
	await _settle(tree)
	var faces: Dictionary[String, Texture2D] = {}
	var pages: Array[String] = TestFeel.read_pages(ui.dialogue_box, faces)
	TestFeel.restore()
	_check(_said(pages, "让我靠一会儿") and _said(pages, "还有一句，没写进去"), "the boathouse and the unfinished letter are still readable on the quay")
	var serious: Texture2D = PersonPortraits.bust(String(SHIZU) + ".night")
	var smile: Texture2D = PersonPortraits.texture(String(SHIZU) + ".night", "bust_smile")
	_check(serious != null and faces.get("让我靠一会儿，好么？") == serious, "静 asks for a shoulder without a smile")
	_check(smile != null and faces.get("来这儿二十年，头一回有人陪我等风停。") == smile, "she relaxes after putting the letter away and leaning on the player")
	_check(faces.get("这一封，先不寄了。……还有一句，没写进去。") == PersonPortraits.bust(String(SHIZU), "smile"), "her usual clothes on the last line at dawn")
	_check(state.marks.get(STAYED, 0) == 1 and state.marks.get(MOON, 0) == 1 and not state.marks.has(LEFT), "stayed")
	_check(_said(_recent(ui, 30), "让我靠一会儿") and _said(_recent(ui, 30), "靠在你肩上") and _said(_recent(ui, 30), "头一回有人陪我等风停"), "静 asks for a shoulder and tells of the years she waited alone")
	_check(_said(_recent(ui, 30), "风灯晃了两晃，灭了") and _said(_recent(ui, 30), "一点淡淡的月亮") and session.day_clock().phase().phase_id == &"dawn", "the lamp out; dawn, a moon in the cloud (%s)" % session.day_clock().phase().phase_id)
	_check(_said(_recent(ui, 30), "还有一句，没写进去"), "she still has something to write to her mother")
	_check(_carries(session, PEBBLE) and not _carries(session, PAPER), "the 小研石, not the 油纸")
	_check(catalog.skill(GHOST).performs(&"wait_moon", state) and not catalog.skill(GHOST).performs(&"wait_tide", state), "「待月」 is theirs in 「待潮」's place")
	_check(session.active_map_id() == &"fanfang.port" and session.player_runtime().world_location().zone_id == DOCK, "out on the 码头 at dawn")
	session.record_journal()
	_check(state.quests.has("%s/answer/stay" % QUEST) and state.quests.has("%s#done" % QUEST), "the line is done, the staying way")
	_check(_line_marks(state) == line_marks, "chapter 7's marks untouched")
	await _use(tree, session.active_map() as WorldMapController, JETTY, DOCK)
	_check(session.active_map_id() == &"fanfang.port" and _said(_recent(ui, 4), "旧缆"), "the jetty afterwards: a jetty")
	# The day: her 研石, her 「信」, and 早川.
	_set_phase(session, &"morning") # TEST-ONLY
	hall = await _hall(tree, session)
	shizu = MapPlaces.npc_at(session, SPOT)
	_check(shizu != null, "the next day: at her 研石 as ever")
	if shizu == null:
		return
	_check(_said(_ask(hall, shizu, "信"), "没寄。") and _said(_ask(hall, shizu, "待月"), "和待潮是一招"), "「信」: 「没寄」; 「待月」 hers")
	await _use(tree, hall, STONE, ROOM)
	_check(_said(_recent(ui, 4), "粗石开刃") and not ui.is_asking(), "the 研石 after: their own honing, nothing asked")
	await _master(tree, session, hall)


## A grown 鬼笠馆 disciple who agreed (TEST-ONLY: her two marks): the door of the 船屋 before an answer
## takes them out with nothing chosen and her back on the jetty; in again, 告辞: back to 鬼笠馆, dawn
## outside the 研刀房, the 油纸, 「待潮」 kept; 早川's line, the same; her 「信」.
func _test_leave(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var catalog: ContentCatalog = GameContent.catalog()
	_grown(session)
	for mark: String in [TALK, AGREED]:
		state.marks[mark] = 1 # TEST-ONLY: told and agreed at the 研石 (walked in _test_stay)
	var line_marks: Array[String] = _line_marks(state)
	_set_phase(session, &"night") # TEST-ONLY
	await _port(tree, session)
	var shed: WorldMapController = await _in_shed(tree, session)
	_check(shed != null, "into the 船屋")
	if shed == null:
		return
	session.record_journal()
	# The door first: out, nothing chosen, she back on the jetty.
	await _use(tree, shed, DOOR, SHED)
	await MapPlaces.until_built(tree, session)
	await _settle(tree)
	await _beats(tree, session)
	_check(_said(_recent(ui, 10), "你要走") and session.active_map_id() == &"fanfang.port", "the door first: 「风这么大，你要走？」 and out on the 码头")
	_check(not state.marks.has(NOBOAT) and not state.marks.has(STAYED) and not state.marks.has(LEFT), "nothing chosen")
	_check(_first(session, DOCK, SHIZU) != null, "she waits on the jetty again")
	session.record_journal()
	var answer: StoryQuestDefinition.Step = StoryQuestLog.current_step(state, catalog.story_quest(QUEST))
	_check(answer.step_id == &"answer" and answer.target_for(state.marks).zone_id == DOCK, "leaving the shed puts the marker back on the jetty")
	# In again: 告辞.
	shed = await _in_shed(tree, session)
	session.record_journal()
	answer = StoryQuestLog.current_step(state, catalog.story_quest(QUEST))
	_check(shed != null and _first(session, SHED, SHIZU) != null and answer.target_for(state.marks).zone_id == SHED, "in again with her, the marker follows")
	if shed == null:
		return
	await _use(tree, shed, LAMP, SHED)
	_check(ui.is_asking() and _index(ui, "冒雨送她回馆") >= 0, "her question")
	ui.confirm_prompt.choice_buttons[_index(ui, "冒雨送她回馆")].pressed.emit()
	await _settle(tree)
	_check(ui.is_asking() and ui.confirm_prompt.message.text == "冒雨送静回鬼笠馆吗？\n两种选择都不影响武学强度和门派关系。", "leave: equal stakes, no spoilers")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	_close_box(ui)
	await MapPlaces.until_built(tree, session)
	await _settle(tree)
	_check(state.marks.get(LEFT, 0) == 1 and not state.marks.has(STAYED) and not state.marks.has(MOON), "告辞: nothing of the night")
	_check(_said(_recent(ui, 30), "早川坐在门外") and _said(_recent(ui, 30), "听了一夜雨") and _said(_recent(ui, 30), "明年再寄"), "walked her back, sat out till dawn, 「信，我明年再寄」")
	_check(not _said(_recent(ui, 30), "让我靠一会儿") and not _said(_recent(ui, 30), "靠在你肩上"), "her request and the shared wait belong to the barred door alone")
	_check(_carries(session, PAPER) and not _carries(session, PEBBLE), "the 油纸, not the 小研石")
	_check(catalog.skill(GHOST).performs(&"wait_tide", state) and not catalog.skill(GHOST).performs(&"wait_moon", state), "「待潮」 still theirs, not 「待月」")
	_check(session.active_map_id() == &"fanfang.ronin_hall" and session.player_runtime().world_location().zone_id == DOJO and session.day_clock().phase().phase_id == &"dawn", "dawn on the 板地 outside the 研刀房")
	_check(MapPlaces.npc_at(session, SPOT) != null, "she is at her 研石")
	session.record_journal()
	_check(state.quests.has("%s/answer/leave" % QUEST) and state.quests.has("%s#done" % QUEST), "the line is done, the leaving way")
	_check(_line_marks(state) == line_marks, "chapter 7's marks untouched")
	var hall: WorldMapController = session.active_map() as WorldMapController
	hall.place_player(ROOM, MapPlaces.zone_spot(hall, ROOM)) # TEST-ONLY: walked in from the 板地
	await _beats(tree, session)
	_check(_said(_ask(hall, MapPlaces.npc_at(session, SPOT), "信"), "明年还等。"), "「信」: 「明年还等」")
	# The same dawn 早川 says nothing of her yet (the 告辞 ends on his 板地): the day after he does.
	var master: NpcRuntimeState = _first(session, DOJO, MASTER)
	if master != null:
		await _stand_by(tree, hall, session.player_runtime(), master)
		await _greet(tree, hall, master)
	_check(master != null and not state.marks.has(HEARD) and not _said(_recent(ui, 8), AFTERTASTE), "the same dawn: 早川 says nothing of her yet")
	_set_phase(session, &"morning") # TEST-ONLY
	hall = await _hall(tree, session)
	await _master(tree, session, hall)
	# By day in the 船屋 (TEST-ONLY: as a save made there would load), nobody: the door still takes them out.
	_set_phase(session, &"noon") # TEST-ONLY
	var by_day: WorldMapController = MapPlaces.enter(session, SHED, &"fanfang.boathouse_room.arrival")
	await MapPlaces.until_built(tree, session)
	await _beats(tree, session)
	_check(by_day != null and _first(session, SHED, SHIZU) == null, "the 船屋 by day: nobody")
	if by_day == null:
		return
	await _use(tree, by_day, LAMP, SHED)
	_check(_said(_recent(ui, 4), "灯芯短了一截") and not ui.is_asking(), "the lamp by day: a lamp")
	await _use(tree, by_day, DOOR, SHED)
	await MapPlaces.until_built(tree, session)
	await _settle(tree)
	_check(session.active_map_id() == &"fanfang.port" and _said(_recent(ui, 6), "回到码头上"), "the door, any other time: back out on the 码头")


## 早川 on the 板地: his one line, once (TEST-ONLY: his call started as an arrival starts it).
func _master(tree: SceneTree, session: WorldSessionController, hall: WorldMapController) -> void:
	var ui: SharedGameplayUI = session.shared_ui()
	var state: CharacterState = session.player_runtime().state
	var master: NpcRuntimeState = _first(session, DOJO, MASTER)
	_check(master != null, "早川 on the 板地")
	if master == null:
		return
	await _stand_by(tree, hall, session.player_runtime(), master)
	await _greet(tree, hall, master)
	_check(state.marks.get(HEARD, 0) == 1 and _said(_recent(ui, 8), AFTERTASTE), "早川: 「%s」" % AFTERTASTE)
	var heard: int = ui.log_lines().size()
	await _greet(tree, hall, master)
	_check(not _said(ui.log_lines().slice(heard), AFTERTASTE), "said once")


## G2's marks by hand (TEST-ONLY: taught in shizu_test): grown, of 鬼笠馆, 鬼笠刀法 at 40, 「待潮」 learned;
## and chapter 7's marks a 鬼笠馆 disciple holds (stood with the 浪人, passed 早川's cut).
func _grown(session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	state.family = FamilyState.new(FAMILY, 2) # TEST-ONLY
	state.progression.combat_experience = 50000 # TEST-ONLY
	state.skills.set_raw_level(&"sword", 40) # TEST-ONLY
	state.skills.set_raw_level(GHOST, 40) # TEST-ONLY
	state.skills.map_skill(&"sword", GHOST)
	for mark: String in ["静看过你", "静要喂招", "静点了头", TIDE, "安敦说了铜牒", "站了浪人", "早川见过你", "过了一刀", "鬼笠馆的弟子"]:
		state.marks[mark] = 1 # TEST-ONLY


## The marks the player holds that are not hers (sorted): what the night must not touch.
func _line_marks(state: CharacterState) -> Array[String]:
	var marks: Array[String] = []
	for mark: String in state.marks:
		if not Shizu.HERS.has(mark):
			marks.append(mark)
	marks.sort()
	return marks


func _learned(marks: Array[String]) -> CharacterState:
	var state := CharacterState.new()
	for mark: String in marks:
		state.marks[mark] = 1 # TEST-ONLY
	return state


## In the 研刀房 (TEST-ONLY: taken to 鬼笠馆's gate yard, then placed in the room).
func _hall(tree: SceneTree, session: WorldSessionController) -> WorldMapController:
	var hall: WorldMapController = MapPlaces.enter(session, &"fanfang.gate_yard", &"fanfang.gate_yard.temple_arrival")
	await MapPlaces.until_built(tree, session)
	await _settle(tree)
	if hall != null:
		hall.place_player(ROOM, MapPlaces.zone_spot(hall, ROOM))
	await _beats(tree, session)
	return hall


## On the 码头 (TEST-ONLY: taken there down the cliff steps).
func _port(tree: SceneTree, session: WorldSessionController) -> WorldMapController:
	var map: WorldMapController = MapPlaces.enter(session, DOCK, &"fanfang.dock.cliff_arrival")
	await MapPlaces.until_built(tree, session)
	await _beats(tree, session)
	return map


## The west jetty's act at night: into the 船屋. Its map, or null.
func _in_shed(tree: SceneTree, session: WorldSessionController) -> WorldMapController:
	var port: WorldMapController = session.active_map() as WorldMapController
	if port == null or port.map_id() != &"fanfang.port":
		port = await _port(tree, session)
	await _use(tree, port, JETTY, DOCK)
	await MapPlaces.until_built(tree, session)
	await _beats(tree, session)
	var map: WorldMapController = session.active_map() as WorldMapController
	return map if map != null and map.map_id() == &"fanfang.boathouse" and session.player_runtime().world_location().zone_id == SHED else null


## An act used (TEST-ONLY: the player set at it), its lines read.
func _use(tree: SceneTree, map: WorldMapController, service_id: StringName, zone_id: StringName) -> void:
	var act: ActService = null if map == null else map.service(service_id) as ActService
	_check(act != null and map.place_player(zone_id, MapPlaces.service_spot(map, service_id)), "TEST-ONLY: at %s" % service_id)
	await _settle(tree)
	if act != null:
		act.interact()
	await _settle(tree)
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
		for offset: Vector2 in [Vector2(-40, 0), Vector2(0, 40), Vector2(40, 0), Vector2(0, -40), Vector2(-32, 32), Vector2(32, 32)]:
			if map.place_player(npc.world_location().zone_id, body.global_position + offset):
				placed = true
				break
	_check(placed, "standing beside %s" % npc.definition().display_name)
	await tree.physics_frame
	await tree.process_frame
	player.set_world_location(map.location_for_zone(npc.world_location().zone_id))


## The record of `id` in the data file's `list`.
func _record(path: String, list: String, id: String) -> Dictionary:
	for record: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(path))[list]:
		if record.get("id") == id:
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
	session.configure_source_entry("研刀房", CharacterState.GENDER_FEMALE)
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
		_failures.append("typhoon_night: " + message)
