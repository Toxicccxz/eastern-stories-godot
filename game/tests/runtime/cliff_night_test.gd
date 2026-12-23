extends RefCounted

## 师娘彩蛋 番坊 T3 (计划 build/plans/师娘彩蛋_番坊_计划.md §3.3 第 3–5 条, §3.4, owner 2026-12-07「都照推荐」;
## DECISIONS「崖上那一夜与敛翼」): the night on the 海崖 after 「展翼」. Coming into the 盾坊 again she has
## something to say (莉维娅有话说); at her bench she shows her husband's cracked shield, which she will
## throw off the cliff into the sea, and asks the player to come up with her after dark and not to
## tell 安敦 — through the one choice (and its confirm): not agreed, nothing is lost and she asks
## again. Agreed, the nights she is up on the cliff top (a map of its own up a track off the 海崖道,
## open to anyone at any hour), not at her bench; among the ten shields she has set up facing west
## she throws the cracked one into the sea, the wind rises, and by the hut's fire basin the choice:
## pull the door to and stay (the fire out, dawn, the tenth shield's eagle repainted with its wings
## folded, her eagle-quill brush, the move named 「敛翼」 in 「展翼」's place) or keep a fire outside
## till dawn (a piece of the old shield, 「展翼」 kept); the track down before an answer leaves it all
## to come back to. Afterwards 安敦 says one line, about the eagle or the paint, and her 「鹰」 answers 「收着的
## 翅膀，也是鹰」 or 「崖上那十面，我明年不漆了」. Nothing of it reads or writes a mark of chapter 7.
## TEST-ONLY fixtures, each marked where used: the marks of T2 (taught in livia_test), the player's
## family, skills and experience, chapter 7's marks a 铁盾会 disciple holds, the clock put into a
## phase, where the player stands, the calls started as an arrival starts them, the ambience source.

const MapPlaces := preload("res://tests/support/map_places.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const Livia := preload("res://tests/runtime/livia_test.gd")
const LIVIA: StringName = &"native.npc.livia"
const ANDUN: StringName = &"native.npc.andun"
const SHIELD: StringName = &"shield-sword"
const FAMILY: StringName = &"family.shield_guild"
const QUEST: StringName = &"region.cliff_night"
const WORKSHOP: StringName = &"fanfang.shield_workshop"
const HALL: StringName = &"fanfang.hall"
const PATH: StringName = &"fanfang.cliff_path"
const TOP: StringName = &"fanfang.cliff_hut_room"
const BENCH: StringName = &"fanfang.shield_workshop.bench"
const SHIELDS: StringName = &"fanfang.cliff_hut_room.shields"
const BRAZIER: StringName = &"fanfang.cliff_hut_room.brazier"
const UP: StringName = &"fanfang.cliff_path.up"
const DOWN: StringName = &"fanfang.cliff_hut_room.down"
const TALK: String = "莉维娅有话说"
const AGREED: String = "答应了莉维娅"
const THROWN: String = "盾扔下崖了"
const STAYED: String = "崖上留下了"
const LEFT: String = "崖上告辞了"
const FURL: String = "学了敛翼"
const SPREAD: String = "学了展翼"
const HEARD: String = "安敦说过鹰的话"
const BRUSH: StringName = &"native:fanfang/eagle_brush"
const SHARD: StringName = &"native:fanfang/shield_shard"
const EAGLE: String = "盾娘今年漆的鹰，换了个样子。"
const PAINT: String = "她今年还没来领明年的漆。"
## Chapter 7's marks (番坊 A–D): what a 铁盾会 disciple holds, and what nothing of the night may name.
const CHAPTER7: Array[String] = ["安敦说了铜牒", "站了大秦人", "见了安敦", "铜牒到手", "争地过了", "大秦人留下了", "站了浪人", "过了一刀", "大秦人被清走", "铁盾会的弟子", "鬼笠馆的弟子"]

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_data()
	_test_cut_short()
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
	_check(quest != null and quest.line == StoryQuestDefinition.LINE_REGION, "崖上那一夜: a 地区 line")
	var ids: Array = [] if quest == null else quest.steps.map(func(step: StoryQuestDefinition.Step) -> StringName: return step.step_id)
	_check(ids == [&"shields", &"answer"] and quest.step(&"answer").is_branch() and quest.step(&"answer").options.size() == 2, "shields, then answer: a choice of two: %s" % [ids])
	var spawn: NpcSpawnDefinition = catalog.spawn(&"native.cliff_hut.livia")
	_check(spawn != null and spawn.staged and spawn.present != null and spawn.map_id == &"fanfang.cliff_hut" and spawn.zone_id == TOP, "on the cliff top only while her night is to come")
	_check(JSON.stringify(_record("res://data/fanfang/spawns.json", "spawns", "fanfang.shield_workshop.livia").get("until", {})).contains(AGREED), "her bench empty the nights she is up on the cliff")
	_check(catalog.zone(TOP) != null and catalog.zone(TOP).map_id == &"fanfang.cliff_hut" and catalog.room(&"native:fanfang/cliff_hut") != null, "the cliff top: one room, its own map")
	var up: PortalDefinition = catalog.portal(UP)
	var down: PortalDefinition = catalog.portal(DOWN)
	_check(up != null and up.source_zone_id == PATH and up.destination_zone_id == TOP and down != null and down.source_zone_id == TOP and down.destination_zone_id == PATH, "a track up off the 海崖道 and back down, at any hour")
	# 「敛翼」: 「展翼」 by another name; one player has one of the two.
	var skill: SkillDefinition = catalog.skill(SHIELD)
	var furl: PerformFunction = SpecialFunctions.perform(&"furl")
	var spread: PerformFunction = SpecialFunctions.perform(&"spread")
	_check(furl is FurlPerform and furl is SpreadPerform and furl.label == "「敛翼」" and furl.number_keys.is_empty(), "「敛翼」: 「展翼」 under another name")
	_check(furl.on_earned_hand == spread.on_earned_hand and furl.strikes_with == spread.strikes_with and furl.counts_as == spread.counts_as and furl.on_earned_hand, "the same rules: only the hand 挡 won, a 重's blow, a 守 on the ring")
	_check(furl.hint(catalog) == spread.hint(catalog) and not furl.hint(catalog).is_empty(), "the same hover, the same force")
	_check(skill.perform_functions.has(&"furl") and catalog.pacing().beat_rules().cost_of_action(&"perform/furl") == 1, "铁盾剑法 lists it; one hand")
	_check(skill.performs(&"spread", _learned([SPREAD])) and not skill.performs(&"furl", _learned([SPREAD])), "taught 「展翼」 only: 「展翼」")
	_check(not skill.performs(&"spread", _learned([SPREAD, FURL])) and skill.performs(&"furl", _learned([SPREAD, FURL])), "the night stayed: 「敛翼」 in its place, never both")
	_check(not skill.performs(&"spread", _learned([])) and not skill.performs(&"furl", _learned([])), "neither without her")
	# Her things: plain, nothing to wear or wield, nothing to sell.
	for item_id: StringName in [BRUSH, SHARD]:
		var item: ItemContentDefinition = catalog.item(item_id)
		_check(item != null and item.value == 0 and item.weapon_definition() == null and item.armor_definition() == null, "%s: a plain thing" % item_id)
		_check(not VoxelItemLook.look(item_id).is_empty(), "%s has a look" % item_id)
	# 安敦: two lines sharing a single mark; nothing else of his changed.
	var calls: Array[Dictionary] = []
	for call: Dictionary in _record("res://data/fanfang/npcs.json", "npcs", String(ANDUN)).get("calls", []):
		if call.get("not_mark") == HEARD:
			calls.append(call)
	_check(calls.size() == 2, "安敦 reacts to each ending")
	for call: Dictionary in calls:
		var stayed: bool = JSON.stringify(call.get("when")).contains(STAYED)
		_check(stayed != JSON.stringify(call.get("when")).contains(LEFT) and JSON.stringify(call.get("steps")).contains(EAGLE if stayed else PAINT), "his line follows her choice of wings")
	var andun: Dictionary = _record("res://data/fanfang/npcs.json", "npcs", String(ANDUN))
	andun["calls"] = (andun.get("calls", []) as Array).filter(func(call: Dictionary) -> bool: return call.get("not_mark") != HEARD)
	_check(not JSON.stringify(andun).contains("盾娘") and not JSON.stringify(andun).contains("莉维娅") and not JSON.stringify(andun).contains("鹰"), "安敦's record otherwise names neither her nor the eagles")
	# Nothing of the night reads or writes chapter 7's marks: its marks are hers.
	var named: Array[String] = []
	for service_id: String in [String(BENCH), String(SHIELDS), String(BRAZIER)]:
		_marks_in(_record("res://data/fanfang/world.json", "services", service_id), named)
	# (The quest's `lapses` too is the guild's, as her spawns' `until`: 大秦人被清走.)
	var line: Dictionary = _record("res://data/story/region_cliff_hut.json", "quests", String(QUEST))
	_check((line.get("lapses", {}) as Dictionary).get("when") == {"mark": "大秦人被清走"}, "the line is cut short once the guild is cleared out")
	line.erase("lapses")
	_marks_in(line, named)
	var cliff_spawn: Dictionary = _record("res://data/fanfang/spawns.json", "spawns", "native.cliff_hut.livia")
	# (The cliff's `until` is her bench's: 安敦's 大秦人被清走, the guild's side, not hers.)
	_check(cliff_spawn.get("until") == {"mark": "大秦人被清走"}, "on the cliff only while the guild is: until as at her bench and 安敦's")
	_marks_in(cliff_spawn.get("present", {}), named)
	var bench_spawn: Dictionary = _record("res://data/fanfang/spawns.json", "spawns", "fanfang.shield_workshop.livia")
	# (Her bench's `until` keeps T2's 大秦人被清走, 安敦's: the place's, not hers; the rest is the night's.)
	_marks_in((bench_spawn.get("until", {}) as Dictionary).get("any", []).slice(1), named)
	_marks_in(_record("res://data/fanfang/npcs.json", "npcs", String(LIVIA)), named)
	_marks_in(calls, named)
	_check(named.size() >= 20 and named.all(func(mark: String) -> bool: return Livia.HERS.has(mark)), "the night's marks are hers: %s" % [named])
	_check(named.all(func(mark: String) -> bool: return not CHAPTER7.has(mark)), "none of chapter 7's")


## DECISIONS「主线换个先后也走得通」: the 大秦人 cleared out of 番坊 with her lesson or her night half done: she is
## gone with them, and the 任务 page says so instead of waiting for her; what was done before stays done.
func _test_cut_short() -> void:
	var quests: Array[StoryQuestDefinition] = GameContent.catalog().story_quests()
	for row: Array in [[&"region.shield_workshop", "莉维娅看过你", "学了展翼", "盾坊空了"], [QUEST, "答应了莉维娅", "崖上告辞了", "崖上的事"]]:
		var quest: StoryQuestDefinition = GameContent.catalog().story_quest(row[0])
		var state := CharacterState.new()
		state.marks[row[1]] = 1
		StoryQuestLog.record(state, {}, {}, &"", quests)
		_check(StoryQuestLog.is_started(state, quest) and not StoryQuestLog.is_lapsed(state, quest), "%s: begun, waiting for her" % row[0])
		var finished: CharacterState = CharacterState.new()
		for mark: String in [row[1], row[2], "盾扔下崖了", "大秦人被清走"]:
			finished.marks[mark] = 1
		state.marks["大秦人被清走"] = 1
		StoryQuestLog.record(state, {}, {}, &"", quests)
		_check(StoryQuestLog.is_lapsed(state, quest) and StoryQuestLog.lapsed_text(state, quest).contains(row[3]), "%s: cut short, and says why" % row[0])
		finished.marks.erase("大秦人被清走")
		StoryQuestLog.record(finished, {}, {}, &"", quests)
		finished.marks["大秦人被清走"] = 1
		StoryQuestLog.record(finished, {}, {}, &"", quests)
		_check(StoryQuestLog.is_done(finished, quest) and not StoryQuestLog.is_lapsed(finished, quest), "%s: done before, it stays done" % row[0])


## A grown 铁盾会 disciple who learned 「展翼」: back in the 盾坊 she has something to say; at the bench,
## not agreed first (nothing lost, asked again), then agreed. By day the cliff top is empty; at night
## she is there, the shield goes into the sea, the fire basin: the door pulled to, the fire out,
## dawn, the tenth eagle's wings folded, the brush and 「敛翼」; 安敦's line, her 「鹰」.
func _test_stay(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var catalog: ContentCatalog = GameContent.catalog()
	_grown(session)
	var line_marks: Array[String] = _line_marks(state)
	_set_phase(session, &"morning") # TEST-ONLY
	var hall: WorldMapController = await _workshop(tree, session)
	var livia: NpcRuntimeState = _first(session, WORKSHOP, LIVIA)
	_check(livia != null, "by day at her bench")
	if livia == null:
		return
	await _greet(tree, hall, livia)
	_check(state.marks.get(TALK, 0) == 1 and _said(_recent(ui, 8), "海上风大") and _said(_recent(ui, 8), "有件事"), "coming in again: the wind on the sea, something to say")
	session.record_journal()
	var quest: StoryQuestDefinition = catalog.story_quest(QUEST)
	_check(not StoryQuestLog.is_started(state, quest), "her invitation alone does not start the quest")
	# At the bench: his shield; not agreed.
	await _use(tree, hall, BENCH, WORKSHOP)
	_check(_said(_recent(ui, 24), "我男人的") and _said(_recent(ui, 24), "别告诉安敦"), "her husband's shield; tell 安敦 nothing")
	_check(ui.is_asking() and _index(ui, "答应她") >= 0 and _index(ui, "容我想想") >= 0, "she asks: agree, or not")
	ui.confirm_prompt.choice_buttons[_index(ui, "容我想想")].pressed.emit()
	await _settle(tree)
	_close_box(ui)
	session.record_journal()
	_check(not state.marks.has(AGREED) and _said(_recent(ui, 6), "想好了") and not StoryQuestLog.is_started(state, quest), "time to think: no promise or open quest")
	# Again: agreed, through the one confirm.
	await _use(tree, hall, BENCH, WORKSHOP)
	_check(ui.is_asking() and _index(ui, "答应她") >= 0, "the bench again: she asks again")
	ui.confirm_prompt.choice_buttons[_index(ui, "答应她")].pressed.emit()
	await _settle(tree)
	_check(ui.is_asking() and ui.confirm_prompt.message.text.contains("替她瞒着安敦") and not ui.confirm_prompt.message.text.contains("不会知道"), "a promise of secrecy without predicting its outcome")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	_close_box(ui)
	_check(state.marks.get(AGREED, 0) == 1 and _said(_recent(ui, 6), "海崖道半腰"), "agreed: up the track off the 海崖道, after dark")
	session.record_journal()
	_check(StoryQuestLog.is_active(state, quest) and StoryQuestLog.current_step(state, quest).step_id == &"shields", "next: the night on the cliff")
	_check(_said(_ask(hall, livia, "旧盾"), "天黑以后"), "「旧盾」 now: after dark")
	_check(quest.step(&"shields").objective.contains("十面盾") and quest.step(&"shields").target.zone_id == TOP, "the ten shields after dark")
	# By day the cliff top is open, and empty.
	var top: WorldMapController = await _up(tree, session)
	_check(top != null and _first(session, TOP, LIVIA) == null, "by day: up the track, nobody on the cliff top")
	if top == null:
		return
	await _use(tree, top, SHIELDS, TOP)
	_check(_said(_recent(ui, 4), "她说天黑以后"), "the shields by day: she said after dark")
	# The night: she is on the cliff, not at her bench.
	_check(session.wait_until_phase([&"night"]), "night")
	top = await _up(tree, session)
	_check(top != null and _first(session, TOP, LIVIA) != null, "at night she is up among the shields")
	if top == null:
		return
	await _use(tree, top, SHIELDS, TOP)
	_check(_said(_recent(ui, 30), "十年，十面") and _said(_recent(ui, 30), "扔了出去") and state.marks.get(THROWN, 0) == 1, "ten years, ten shields; the cracked one thrown into the sea")
	session.record_journal()
	var answer: StoryQuestDefinition.Step = StoryQuestLog.current_step(state, quest)
	_check(answer.step_id == &"answer" and answer.objective.contains("入夜") and answer.objective.contains("火盆") and answer.target.zone_id == TOP, "the fire is waiting after dark, even if the player leaves and comes back")
	await _use(tree, top, BRAZIER, TOP)
	_check(_said(_recent(ui, 30), "没有船从西边来") and _said(_recent(ui, 30), "还得给他们漆鹰"), "by the fire: no boat from the west in ten years")
	_check(ui.is_asking() and _index(ui, "掩上门") >= 0 and _index(ui, "到门外替她守火") >= 0, "she asks: stay or go")
	ui.confirm_prompt.choice_buttons[_index(ui, "掩上门")].pressed.emit()
	await _settle(tree)
	_check(ui.is_asking() and ui.confirm_prompt.message.text == "掩上石屋的门，握着莉维娅的手等风停吗？\n两种选择都不影响武学强度和门派关系。", "stay: the closeness is clear, the outcome is not revealed")
	_check(not _said(_recent(ui, 30), "握住了她的手"), "still waiting for consent")
	TestFeel.use()
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	await MapPlaces.until_built(tree, session)
	await _settle(tree)
	var faces: Dictionary[String, Texture2D] = {}
	var pages: Array[String] = TestFeel.read_pages(ui.dialogue_box, faces)
	TestFeel.restore()
	_check(_said(pages, "够咱们俩用了") and _said(pages, "鹰飞了十年") and _said(pages, "她把漆罐收好，先下崖去了"), "reading through dawn, her return to the cliff and the shield changing")
	var serious: Texture2D = PersonPortraits.bust(String(LIVIA) + ".night")
	var smile: Texture2D = PersonPortraits.texture(String(LIVIA) + ".night", "bust_smile")
	_check(serious != null and faces.get("莉维娅把盘在脑后的辫子解下来，蓝布叠好，搁在膝上。") == serious, "莉维娅 is still serious as she undoes her hair")
	_check(smile != null and faces.get("你要去添炭。她摇了摇头，朝你伸出一只手，掌心向上。") == smile and faces.get("今夜这点火，够咱们俩用了。") == smile, "she smiles as she offers her hand")
	_check(faces.get("鹰飞了十年，也该收一收翅膀了。") == PersonPortraits.bust(String(LIVIA)), "back in her work clothes at dawn")
	_check(state.marks.get(STAYED, 0) == 1 and state.marks.get(FURL, 0) == 1 and not state.marks.has(LEFT), "stayed")
	_check(_said(_recent(ui, 30), "朝你伸出一只手") and _said(_recent(ui, 30), "够咱们俩用了") and _said(_recent(ui, 30), "握住了她的手"), "莉维娅 reaches out and chooses to let the signal fire die")
	_check(_said(_recent(ui, 30), "火盆灭了") and _said(_recent(ui, 30), "一笔一笔改成收着的") and session.day_clock().phase().phase_id == &"dawn", "the fire out; at dawn the tenth eagle's wings folded (%s)" % session.day_clock().phase().phase_id)
	_check(_carries(session, BRUSH) and not _carries(session, SHARD), "the brush, not the shard")
	_check(catalog.skill(SHIELD).performs(&"furl", state) and not catalog.skill(SHIELD).performs(&"spread", state), "「敛翼」 is theirs in 「展翼」's place")
	_check(session.active_map_id() == &"fanfang.cliff_hut" and _first(session, TOP, LIVIA) == null, "on the cliff top at dawn; she has gone down")
	_check(_tenth(top, "folded") == false and _tenth(top, "spread") == true, "the tenth shield now shows its wings folded")
	session.record_journal()
	_check(state.quests.has("%s/answer/stay" % QUEST) and state.quests.has("%s#done" % QUEST), "the line is done, the staying way")
	_check(_line_marks(state) == line_marks, "chapter 7's marks untouched")
	await _use(tree, top, SHIELDS, TOP)
	_check(_said(_recent(ui, 4), "两只翅膀收在身侧"), "the shields afterwards: the tenth's wings folded")
	# The day: her bench, her 「鹰」, and 安敦.
	_set_phase(session, &"morning") # TEST-ONLY
	hall = await _workshop(tree, session)
	livia = _first(session, WORKSHOP, LIVIA)
	_check(livia != null, "the next day: at her bench as ever")
	if livia == null:
		return
	_check(_said(_ask(hall, livia, "鹰"), "收着的翅膀，也是鹰") and _said(_ask(hall, livia, "敛翼"), "和展翼是一招") and _said(_ask(hall, livia, "旧盾"), "海收着它"), "「鹰」: 「收着的翅膀，也是鹰」; 「敛翼」 hers; the old shield, gone")
	await _use(tree, hall, BENCH, WORKSHOP)
	_check(_said(_recent(ui, 4), "翅膀收在身侧") and not ui.is_asking(), "the bench after: a shield with its eagle's wings folded, nothing asked")
	await _master(tree, session, hall, EAGLE)


## A grown 铁盾会 disciple who agreed (TEST-ONLY: her two marks): at night on the cliff top, the shield
## thrown, the track down before an answer: nothing chosen; up again, she by the fire; 告辞: a fire kept
## outside till dawn, the shard, 「展翼」 kept; 安敦's line about the paint; her 「鹰」.
func _test_leave(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var catalog: ContentCatalog = GameContent.catalog()
	_grown(session)
	for mark: String in [TALK, AGREED]:
		state.marks[mark] = 1 # TEST-ONLY: told and agreed at the bench (walked in _test_stay)
	var line_marks: Array[String] = _line_marks(state)
	_set_phase(session, &"night") # TEST-ONLY
	var top: WorldMapController = await _up(tree, session)
	_check(top != null and _first(session, TOP, LIVIA) != null, "up the track: she is there")
	if top == null:
		return
	await _use(tree, top, SHIELDS, TOP)
	_check(state.marks.get(THROWN, 0) == 1, "the shield thrown")
	# Down the track before an answer: nothing chosen.
	_check(await MapPlaces.take_passage(tree, top, DOWN), "down the track before an answer")
	await MapPlaces.until_built(tree, session)
	await _beats(tree, session)
	_check(session.active_map_id() == &"fanfang.cliff_road" and not state.marks.has(STAYED) and not state.marks.has(LEFT), "back on the 海崖道, nothing chosen")
	# Up again the same night: she by the fire; 告辞.
	top = await _up(tree, session)
	_check(top != null and _first(session, TOP, LIVIA) != null, "up again, she still there")
	if top == null:
		return
	await _use(tree, top, BRAZIER, TOP)
	_check(ui.is_asking() and _index(ui, "到门外替她守火") >= 0, "her question")
	ui.confirm_prompt.choice_buttons[_index(ui, "到门外替她守火")].pressed.emit()
	await _settle(tree)
	_check(ui.is_asking() and ui.confirm_prompt.message.text == "到石屋外头替莉维娅守火，等到天亮吗？\n两种选择都不影响武学强度和门派关系。", "leave: equal stakes, no spoilers")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	_close_box(ui)
	await MapPlaces.until_built(tree, session)
	await _settle(tree)
	_check(state.marks.get(LEFT, 0) == 1 and not state.marks.has(STAYED) and not state.marks.has(FURL), "告辞: nothing of the night")
	_check(_said(_recent(ui, 30), "守着它坐了一夜") and _said(_recent(ui, 30), "裂下来的一片"), "a fire kept outside all night; 「那面盾裂下来的一片」")
	_check(not _said(_recent(ui, 30), "够咱们俩用了") and not _said(_recent(ui, 30), "握住了她的手"), "the hands by the fire belong to the hut alone")
	_check(_carries(session, SHARD) and not _carries(session, BRUSH), "the shard, not the brush")
	_check(catalog.skill(SHIELD).performs(&"spread", state) and not catalog.skill(SHIELD).performs(&"furl", state), "「展翼」 still theirs, not 「敛翼」")
	_check(session.active_map_id() == &"fanfang.cliff_hut" and session.day_clock().phase().phase_id == &"dawn" and _first(session, TOP, LIVIA) == null, "dawn on the cliff top; she has gone down")
	_check(_tenth(top, "folded") == true and _tenth(top, "spread") == false, "the tenth shield's wings still spread")
	session.record_journal()
	_check(state.quests.has("%s/answer/leave" % QUEST) and state.quests.has("%s#done" % QUEST), "the line is done, the leaving way")
	_check(_line_marks(state) == line_marks, "chapter 7's marks untouched")
	await _use(tree, top, BRAZIER, TOP)
	_check(_said(_recent(ui, 4), "盆底积着冷灰") and not ui.is_asking(), "the fire basin after: a cold basin")
	# The same dawn 安敦 says nothing yet: the day after he does.
	var hall: WorldMapController = await _workshop(tree, session)
	var andun: NpcRuntimeState = _first(session, HALL, ANDUN)
	if andun != null:
		hall.place_player(HALL, MapPlaces.zone_spot(hall, HALL)) # TEST-ONLY: walked into his hall
		await _beats(tree, session)
		await _greet(tree, hall, andun)
	_check(andun != null and not state.marks.has(HEARD) and not _said(_recent(ui, 8), PAINT), "the same dawn: 安敦 says nothing yet")
	_set_phase(session, &"morning") # TEST-ONLY
	hall = await _workshop(tree, session)
	var livia: NpcRuntimeState = _first(session, WORKSHOP, LIVIA)
	_check(livia != null and _said(_ask(hall, livia, "鹰"), "崖上那十面，我明年不漆了"), "「鹰」: 「崖上那十面，我明年不漆了」")
	await _master(tree, session, hall, PAINT)


## 安敦 in his hall: his one line, once (TEST-ONLY: his call started as an arrival starts it).
func _master(tree: SceneTree, session: WorldSessionController, hall: WorldMapController, expected: String) -> void:
	var ui: SharedGameplayUI = session.shared_ui()
	var state: CharacterState = session.player_runtime().state
	var andun: NpcRuntimeState = _first(session, HALL, ANDUN)
	_check(andun != null, "安敦 in his hall")
	if andun == null:
		return
	hall.place_player(HALL, MapPlaces.zone_spot(hall, HALL)) # TEST-ONLY: walked into his hall
	await _beats(tree, session)
	await _greet(tree, hall, andun)
	_check(state.marks.get(HEARD, 0) == 1 and _said(_recent(ui, 8), expected), "安敦: 「%s」" % expected)
	var heard: int = ui.log_lines().size()
	await _greet(tree, hall, andun)
	_check(not _said(ui.log_lines().slice(heard), expected), "said once")


## T2's marks by hand (TEST-ONLY: taught in livia_test): grown, of 铁盾会, 铁盾剑法 at 40, 「展翼」 learned;
## and chapter 7's marks a 铁盾会 disciple holds (stood with the 大秦人, the 争地 passed).
func _grown(session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	state.family = FamilyState.new(FAMILY, 2) # TEST-ONLY
	state.progression.combat_experience = 50000 # TEST-ONLY
	state.skills.set_raw_level(&"sword", 40) # TEST-ONLY
	state.skills.set_raw_level(SHIELD, 40) # TEST-ONLY
	state.skills.map_skill(&"sword", SHIELD)
	for mark: String in ["莉维娅看过你", "莉维娅要喂招", "莉维娅点了头", SPREAD, "见了安敦", "安敦说了铜牒", "站了大秦人", "铜牒到手", "争地过了", "大秦人留下了", "铁盾会的弟子"]:
		state.marks[mark] = 1 # TEST-ONLY


## Whether the tenth shield's look with these `wings` is off the stage now (null: no such look).
func _tenth(map: WorldMapController, wings: String) -> Variant:
	var furnishings: Node = null if map == null else map.get_node_or_null("Furnishings")
	if furnishings == null:
		return null
	for node: Node in furnishings.get_children():
		var look: Dictionary = node.get_meta("look", {})
		if look.get("kind") == "great_shield" and WorldStoryPresence.is_staged_look(look) and String(look.get("wings", "spread")) == wings:
			return bool(node.get_meta("staged_off", false))
	return null


## The marks the player holds that are not hers (sorted): what the night must not touch.
func _line_marks(state: CharacterState) -> Array[String]:
	var marks: Array[String] = []
	for mark: String in state.marks:
		if not Livia.HERS.has(mark):
			marks.append(mark)
	marks.sort()
	return marks


func _learned(marks: Array[String]) -> CharacterState:
	var state := CharacterState.new()
	for mark: String in marks:
		state.marks[mark] = 1 # TEST-ONLY
	return state


## In the 盾坊 (TEST-ONLY: taken to 铁盾会's gate, then placed in the room).
func _workshop(tree: SceneTree, session: WorldSessionController) -> WorldMapController:
	var hall: WorldMapController = MapPlaces.enter(session, &"fanfang.shield_yard", &"fanfang.shield_yard.gate_arrival")
	await MapPlaces.until_built(tree, session)
	await _settle(tree)
	if hall != null:
		hall.place_player(WORKSHOP, MapPlaces.zone_spot(hall, WORKSHOP))
	await _beats(tree, session)
	return hall


## Up the track off the 海崖道 (TEST-ONLY: set at its foot on the road, then walked up). The cliff
## top's map, or null.
func _up(tree: SceneTree, session: WorldSessionController) -> WorldMapController:
	var road: WorldMapController = MapPlaces.enter(session, PATH, &"fanfang.cliff_path.hut_return")
	await MapPlaces.until_built(tree, session)
	await _beats(tree, session)
	if road == null or not await MapPlaces.take_passage(tree, road, UP):
		return null
	await MapPlaces.until_built(tree, session)
	await _beats(tree, session)
	var map: WorldMapController = session.active_map() as WorldMapController
	return map if map != null and map.map_id() == &"fanfang.cliff_hut" and session.player_runtime().world_location().zone_id == TOP else null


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
	session.configure_source_entry("崖上石屋", CharacterState.GENDER_FEMALE)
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
		_failures.append("cliff_night: " + message)
