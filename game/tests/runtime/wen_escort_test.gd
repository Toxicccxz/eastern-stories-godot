extends RefCounted

## 师娘彩蛋第二批 Z3 (计划 build/plans/师娘彩蛋_第二批_计划.md §3.4–§3.5, owner 2026-12-05「开始做 Z3」;
## DECISIONS「温家坟与孤灯照人眠」): after 「长亭送人远」, 温芦雪 asks to be taken to the 温 family's
## grave by 老松林 to burn the page of the eighth move, hidden from 陈剑秋 — asked first (「温家坟」),
## she follows every way (no 车马行), 「回去」 sends her back to wait; at 饮风客栈 she says to ask at
## the counter; the counter by day asks to wait for dark, without her says to fetch her; at night
## the waiter has one room left: 留下 (one room: 「孤灯照人眠」 in 「长亭送人远」's place, her old red
## tassel) or 告辞 (the corridor outside her door: 「长亭送人远」 kept); at dawn the grave on the
## forest path south of 雪亭镇: the page burnt (留下) or given (告辞), and she goes home alone.
## Afterwards: her greeting in the 账房, 陈剑秋's thanks (土地庙, he thinks), her answer across
## the yard when he spots the hand she taught at the inn, her topics, the
## 茶博士's and the 趟子手's hearsay, the 绮云 card at the end. The line 温家坟.
## TEST-ONLY fixtures, each marked where used: Z2's marks (taught in wen_luxue_test), the player's
## family, skills and experience, the clock put into a phase, the ambience source, where the
## player stands.

const MapPlaces := preload("res://tests/support/map_places.gd")
const FollowerWalk := preload("res://tests/support/follower_walk.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const WEN: StringName = &"native.npc.wen_luxue"
const JIANQIU: StringName = &"cloud.npc.b_header"
const RUNNER: StringName = &"cloud.npc.bfighter"
const TEA: StringName = &"cloud.npc.tea_waiter"
const COUNTER: StringName = &"snow.inn.counter"
const GRAVE: StringName = &"oldpine.outdoor.wen_grave"
const INN: StringName = &"snow.inn.main_floor"
const GRAVE_ZONE: StringName = &"oldpine.outdoor.north_approach"
const ACCOUNT: StringName = &"cloud.biaoju_account"
const QUEST: StringName = &"region.biaoju_escort"
const SPRING: StringName = &"spring-blade"
const TAUGHT: String = "学了长亭送人远"
const LAMP: String = "学了孤灯照人眠"
const TOLD: String = "温芦雪说了温家坟"
const AGREED: String = "答应了温芦雪"
const STAYED: String = "客栈留下了"
const LEFT: String = "客栈告辞了"
const VISITED: String = "温家坟去过了"
const AGAIN: String = "温芦雪又见过"
const THANKED: String = "陈剑秋谢过"
const ASKED_HAND: String = "陈剑秋问过这一手"
const TASSEL: StringName = &"native:cloud/red_tassel"
const PAGE: StringName = &"native:cloud/blade_page"

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_data()
	var session: WorldSessionController = await _session(tree)
	await _test_leave(tree, session)
	session.free()
	await tree.process_frame
	session = await _session(tree)
	await _test_stay(tree, session)
	session.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures.duplicate()}


func _test_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var quest: StoryQuestDefinition = catalog.story_quest(QUEST)
	_check(quest != null and quest.line == StoryQuestDefinition.LINE_REGION, "温家坟: a 地区 line")
	var ids: Array = [] if quest == null else quest.steps.map(func(step: StoryQuestDefinition.Step) -> StringName: return step.step_id)
	_check(ids == [&"ask", &"inn", &"grave"] and quest.step(&"inn").is_branch() and quest.step(&"inn").options.size() == 2, "the inn (a choice of two), then the grave: %s" % [ids])
	var counter: ServiceDefinition = catalog.service(COUNTER)
	_check(counter != null and counter.map_id == &"snow.inn" and counter.act.acts.size() == 3, "the counter at 饮风客栈: the night, waiting for it, without her")
	_check(counter.act.acts[0].phase == ([&"night", &"midnight"] as Array[StringName]) and not counter.act.acts[1].ask.is_empty(), "by night at once, by day asking to wait")
	var grave: ServiceDefinition = catalog.service(GRAVE)
	_check(grave != null and grave.map_id == &"oldpine.outdoor" and grave.act.acts.size() == 6, "the grave on 老松林's north path: two afterwards, burnt, given, too early, a stranger's grave")
	_check(_branch_says(grave, 4, "赶的是清早") and _branch_says(grave, 5, "温氏"), "before the inn: at dawn, after a night in 雪亭镇; to anyone: a small grave")
	for item_id: StringName in [TASSEL, PAGE]:
		_check(catalog.item(item_id) != null, "%s (its look: item_looks_test)" % item_id)
	var wen: NpcDefinition = catalog.npc(WEN)
	_check(wen.hooks().follows_every_way and wen.hooks().refuses_coach.contains("{npc}") and wen.hooks().moods.has("going") and wen.hooks().moods.has("home"), "she follows every way, and no 车马行 takes her")
	_check(_says(catalog.npc(JIANQIU), "多亏你"), "陈剑秋's thanks, in his calls")
	for call: NpcHooks.Call in catalog.npc(JIANQIU).hooks().calls:
		if call.act.not_mark != ASKED_HAND:
			continue
		var facts := ScriptedAct.Facts.new()
		facts.npc_zone = &"cloud.biaoju"
		facts.marks[STAYED] = 1
		facts.marks[VISITED] = 1
		facts.marks[THANKED] = 1
		var state := CharacterState.new()
		state.marks = facts.marks
		facts.holds = func(entry: JournalEntryDefinition) -> bool: return JournalLog.holds(entry, state, {}, {})
		_check(not call.act.applies_to(&"", &"", facts), "no answer from an empty 账房")
		facts.standing_in = func(npc: StringName, zone: StringName) -> bool: return npc == WEN and zone == ACCOUNT
		_check(call.act.applies_to(&"", &"", facts), "she can still answer if he already gave thanks")
		for closed: String in ["陈剑秋关了分局", "振远旧账查到底", "振远的线断了"]:
			facts.marks[closed] = 1
			_check(not call.act.applies_to(&"", &"", facts), closed + ": no lighthearted exchange")
			facts.marks.erase(closed)
		facts.marks[ASKED_HAND] = 1
		_check(not call.act.applies_to(&"", &"", facts), "he asks only once")
		facts.marks.erase(ASKED_HAND)
		facts.marks.erase(VISITED)
		_check(not call.act.applies_to(&"", &"", facts), "no question before the grave")
	var blade: SkillDefinition = catalog.skill(SPRING)
	_check(blade.perform_functions.has(&"lonelylamp") and blade.perform_when.get(&"lonelylamp").key == LAMP, "「孤灯照人眠」: its mark its condition")
	var lamp := LonelylampPerform.new()
	_check(lamp.on_earned_hand and lamp.counters_target and lamp.number_keys.is_empty(), "「孤灯照人眠」 is 「长亭送人远」: only the hand 连 wins, striking with the counter, its numbers")
	var told_left: String = _told(catalog.epilogue(&"ending"), [LEFT])
	var told_stayed: String = _told(catalog.epilogue(&"ending"), [STAYED])
	_check(told_left.contains("红穗子") and told_left.contains("一个人去") and not told_left.contains("晚一天"), "the 绮云 card, 告辞: the tassel on the blade")
	_check(told_stayed.contains("刀柄上空着") and not told_stayed.contains("一个人去"), "the 绮云 card, 留下: the hilt bare")


## The 告辞 way: asked twice (first what, then the confirm), she follows to 雪亭镇; the counter by
## day asks to wait for dark; the corridor; at dawn the grave, the page given; she goes home alone.
func _test_leave(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var catalog: ContentCatalog = GameContent.catalog()
	_taught(session)
	var yard: WorldMapController = await _at_wen(tree, session)
	var wen: NpcRuntimeState = _first(session, ACCOUNT, WEN)
	session.record_journal()
	var next: StoryQuestDefinition.Step = StoryQuestLog.current_step(state, catalog.story_quest(QUEST))
	_check(next != null and next.step_id == &"ask" and not state.marks.has(AGREED), "knowing the move gives a lead without accepting the errand")
	_check(wen != null, "she sits in the 账房")
	if wen == null:
		return
	_check(_topics(yard, wen).has("温家坟"), "「温家坟」 to ask of once she taught 「长亭送人远」")
	_check(not wen.definition().talk().confirm_applies("温家坟", state.marks), "the first time, not asked: she tells what it is")
	_check(_said(_ask(yard, wen, "温家坟"), "别告诉他我去了哪儿") and state.marks.get(TOLD, 0) == 1 and not state.marks.has(AGREED), "「温家坟」: the page, and 陈剑秋 is not to know")
	_check(wen.definition().talk().confirm_applies("温家坟", state.marks) and wen.definition().talk().ask_confirm("温家坟").contains("别告诉陈剑秋") and wen.definition().talk().ask_confirm("温家坟").contains("雪亭镇住一宿"), "asked again: the confirm, hiding it from him, a night in 雪亭镇")
	_check(_said(_ask(yard, wen, "温家坟"), "进香") and state.marks.get(AGREED, 0) == 1 and wen.has_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER), "agreed: she takes her blade and follows")
	_check(not wen.definition().talk().confirm_applies("温家坟", state.marks), "not asked again")
	session.record_journal()
	_check(state.quests.has("%s#started" % QUEST) and StoryQuestLog.current_step(state, catalog.story_quest(QUEST)).step_id == &"inn", "the line begins: the inn")
	# She remembers how her mother named her on the road out of town, before the page at the grave.
	var road: WorldMapController = await _go_with(tree, session, &"cloud.dragonhill.nroad")
	_check(road != null, "on the road with her: %s" % FollowerWalk.failure)
	if road == null:
		return
	await _beats(tree, session)
	_check(state.marks.get("温芦雪说了第六招", 0) == 1 and _said(_recent(ui, 16), "芦雪碎人影"), "the sixth move and her name")
	# To 雪亭镇's inn, she behind; her word at the door.
	var inn: WorldMapController = await _go_with(tree, session, INN)
	_check(inn != null and _first(session, INN, WEN) != null, "at 饮风客栈, she came along: %s" % FollowerWalk.failure)
	if inn == null:
		return
	await _beats(tree, session)
	_check(state.marks.get("温芦雪说了住店", 0) == 1 and _said(_recent(ui, 12), "去柜台问问"), "in the inn: ask at the counter")
	_check(inn.place_player(INN, MapPlaces.service_spot(inn, COUNTER)), "TEST-ONLY: at the counter")
	await _settle(tree)
	var counter: ActService = inn.service(COUNTER) as ActService
	_set_phase(session, &"noon") # TEST-ONLY: day
	counter.interact()
	await _settle(tree)
	_check(ui.is_asking() and ui.confirm_prompt.message.text.contains("等到天黑"), "by day: wait for dark?")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	_close_box(ui)
	_check(session.day_clock().phase().phase_id == &"night", "the clock went on to the night (%s)" % session.day_clock().phase().phase_id)
	_check(_said(_recent(ui, 16), "只剩北边一间房了"), "the waiter: one room left")
	_check(ui.is_asking() and _index(ui, "一间就一间") >= 0 and _index(ui, "我在门外守着") >= 0, "she waits for them to speak: one room, or the corridor")
	ui.confirm_prompt.choice_buttons[_index(ui, "我在门外守着")].pressed.emit()
	await _settle(tree)
	_check(ui.is_asking() and ui.confirm_prompt.message.text == "要在温芦雪门外守一夜吗？\n两种选择都不影响武学强度和门派关系。", "guarding her door: no hint of what she will do with the page")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	_close_box(ui)
	await _settle(tree)
	_check(state.marks.get(LEFT, 0) == 1 and not state.marks.has(STAYED) and not state.marks.has(LAMP), "告辞: the corridor")
	_check(not _said(_recent(ui, 28), "头两个字") and not _said(_recent(ui, 28), "还叫我师娘"), "no private name on the watch outside")
	_check(session.day_clock().phase().phase_id == &"dawn", "till dawn (%s)" % session.day_clock().phase().phase_id)
	_check(not _carries(session, TASSEL), "no tassel")
	session.record_journal()
	_check(state.quests.has("%s/inn/leave" % QUEST) and StoryQuestLog.current_step(state, catalog.story_quest(QUEST)).step_id == &"grave", "next: the grave")
	_check(wen.has_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER), "she still follows")
	_check(_said(_ask(inn, _first(session, INN, WEN), "温家坟"), "直接去温家坟"), "past the inn, no second night suggested")
	# South to 老松林, she behind; the grave.
	var forest: WorldMapController = await _go_with(tree, session, GRAVE_ZONE)
	_check(forest != null and _first(session, GRAVE_ZONE, WEN) != null, "on 老松林's north path, she came along: %s" % FollowerWalk.failure)
	if forest == null:
		return
	_check(forest.place_player(GRAVE_ZONE, MapPlaces.service_spot(forest, GRAVE)), "TEST-ONLY: at the grave")
	await _settle(tree)
	(forest.service(GRAVE) as ActService).interact()
	await _settle(tree)
	_close_box(ui)
	await _settle(tree)
	_check(state.marks.get(VISITED, 0) == 1 and _said(_recent(ui, 20), "替温家收着"), "the grave: the page given, not burnt")
	_check(_carries(session, PAGE) and not _carries(session, TASSEL), "the page, not the tassel")
	_check(catalog.skill(SPRING).performs(&"longpavilion", state) and not catalog.skill(SPRING).performs(&"lonelylamp", state), "「长亭送人远」 still theirs")
	session.record_journal()
	_check(state.quests.has("%s#done" % QUEST), "the line is done")
	await _beats(tree, session)
	_check(not wen.has_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER) and wen.world_location().zone_id == ACCOUNT, "she went home alone, to the 账房 (%s)" % wen.world_location().zone_id)
	# The grave afterwards.
	(forest.service(GRAVE) as ActService).interact()
	await _settle(tree)
	_check(_said(_recent(ui, 8), "拔得干干净净"), "the grave afterwards: weeded")
	_close_box(ui)
	# 陈剑秋, at the 镖局's counter: thanks, for the 土地庙.
	var bureau: WorldMapController = MapPlaces.enter(session, &"cloud.biaoju", &"cloud.biaoju.eroad2_entry")
	await _beats(tree, session)
	_check(state.marks.get(THANKED, 0) == 1 and _said(_recent(ui, 12), "土地庙那条路不太平"), "陈剑秋: 「内人说这一趟多亏你。」")
	_check(not state.marks.has(ASKED_HAND) and not _said(_recent(ui, 12), "这一手，谁教你的"), "guarding the door: thanks alone")
	var runner: NpcRuntimeState = _first(session, &"cloud.biaoju", RUNNER)
	_check(_said(_ask(bureau, runner, "师娘"), "红穗子还在") and CombatInsights.has_heard(state, "hearsay/spring-blade/6"), "the 趟子手 on 「师娘」: the tassel still there (into the 见识录)")
	# Her greeting in the 账房, and her topics.
	yard = await _at_wen(tree, session)
	await _beats(tree, session)
	_check(state.marks.get(AGAIN, 0) == 1 and _said(_recent(ui, 12), "收好了没有") and _said(_recent(ui, 12), "红穗子捋了一捋"), "in the 账房: the tassel still on her blade, she asks for the page")
	_check(_topics(yard, wen).has("刀谱") and not _topics(yard, wen).has("红穗子") and not _topics(yard, wen).has("孤灯照人眠"), "「刀谱」 to ask of, not 「红穗子」")
	_check(_said(_ask(yard, wen, "刀谱"), "你收着"), "「刀谱」: you keep it")
	_check(_said(_ask(yard, wen, "陈剑秋"), "多跪了一会儿"), "陈剑秋, 告辞: she knelt a while longer at the 土地庙")
	# The 茶博士 heard of the 进香.
	var tearoom: WorldMapController = MapPlaces.enter(session, &"cloud.tearoom", &"cloud.tearoom.stairs_return")
	await _settle(tree)
	_check(_said(_ask(tearoom, _first(session, &"cloud.tearoom", TEA), "温芦雪"), "土地庙进香") and CombatInsights.has_heard(state, "hearsay/spring-blade/5"), "the 茶博士 on 「温芦雪」: the 进香 (into the 见识录)")


## The 留下 way: agreed, sent back with 「回去」 (the counter without her says to fetch her), asked
## again; at night the room at once; one room: 「孤灯照人眠」 and her tassel; at dawn the page burnt.
func _test_stay(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var catalog: ContentCatalog = GameContent.catalog()
	_taught(session)
	state.marks[TOLD] = 1 # TEST-ONLY: told what it is (the 告辞 way asks it)
	var yard: WorldMapController = await _at_wen(tree, session)
	var wen: NpcRuntimeState = _first(session, ACCOUNT, WEN)
	if wen == null:
		_check(false, "she sits in the 账房")
		return
	_ask(yard, wen, "温家坟")
	_check(state.marks.get(AGREED, 0) == 1 and wen.has_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER), "agreed: she follows")
	_check(_said(_ask(yard, wen, "回去"), "我回账房等着") and not wen.has_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER), "「回去」: she waits in the 账房")
	# The counter without her.
	var inn: WorldMapController = MapPlaces.enter(session, INN, &"snow.inn.main_floor.stairs_return") # TEST-ONLY: alone
	await _settle(tree)
	_check(inn.place_player(INN, MapPlaces.service_spot(inn, COUNTER)), "TEST-ONLY: at the counter, alone")
	await _settle(tree)
	_set_phase(session, &"night") # TEST-ONLY: dark
	(inn.service(COUNTER) as ActService).interact()
	await _settle(tree)
	_check(_said(_recent(ui, 8), "先去把她接来") and not ui.is_asking() and not state.marks.has(STAYED), "without her: fetch her first")
	_close_box(ui)
	# Back for her; she follows again.
	yard = await _at_wen(tree, session)
	wen = _first(session, ACCOUNT, WEN)
	_check(_said(_ask(yard, wen, "温家坟"), "先到雪亭镇住一宿") and wen.has_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER), "asked again: she follows again")
	inn = await _go_with(tree, session, INN)
	_check(inn != null, "at 饮风客栈 with her: %s" % FollowerWalk.failure)
	if inn == null:
		return
	await _beats(tree, session)
	_check(inn.place_player(INN, MapPlaces.service_spot(inn, COUNTER)), "TEST-ONLY: at the counter")
	await _settle(tree)
	_set_phase(session, &"night") # TEST-ONLY: already dark
	TestFeel.use()
	(inn.service(COUNTER) as ActService).interact()
	await _settle(tree)
	var invitation: Array[String] = TestFeel.read_pages(ui.dialogue_box)
	_check(_said(invitation, "只剩北边一间房了") and _said(invitation, "看了你一眼"), "the waiter and 温芦雪 each have a page")
	var usual: Texture2D = PersonPortraits.bust(String(WEN))
	_check(usual != null and ui.dialogue_box.bust_texture(false) == usual, "still dressed for the inn downstairs while she waits")
	_check(ui.is_asking() and _index(ui, "一间就一间") >= 0, "at night: the room at once")
	ui.confirm_prompt.choice_buttons[_index(ui, "一间就一间")].pressed.emit()
	await _settle(tree)
	var asked: String = ui.confirm_prompt.message.text if ui.is_asking() else ""
	_check(asked == "今夜同住一间，私下唤她一声「芦雪」吗？\n两种选择都不影响武学强度和门派关系。", "confirm the room and the familiar address together")
	_check(not _said(_recent(ui, 20), "头两个字"), "the private request waits until confirmed")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	var faces: Dictionary[String, Texture2D] = {}
	var pages: Array[String] = TestFeel.read_pages(ui.dialogue_box, faces)
	TestFeel.restore()
	_check(_said(pages, "第六招，头两个字") and _said(pages, "还叫我师娘"), "her request and her reply both reach the box")
	var private_face: Texture2D = PersonPortraits.bust(String(WEN) + ".night")
	var private_smile: Texture2D = PersonPortraits.texture(String(WEN) + ".night", "bust_smile")
	_check(private_face != null and faces.get("第六招，头两个字。念给我听听。") == private_face and faces.get("「芦雪。」") == private_face, "her private face only upstairs, waiting to hear her name")
	_check(private_smile != null and faces.get("温芦雪轻轻应了一声。") == private_smile and faces.get("昨夜你可没这么叫我。") == private_smile, "her smile after hearing it and before she pins up her hair")
	_check(faces.get("下了这层楼，还叫我师娘。") == usual and PersonPortraits.npc_id(wen, session) == String(WEN), "dressed again at the door; the page outfit left the world alone")
	await _settle(tree)
	_check(state.marks.get(STAYED, 0) == 1 and state.marks.get(LAMP, 0) == 1 and not state.marks.has(LEFT), "留下: 「孤灯照人眠」")
	var night: Array[String] = _recent(ui, 32)
	_check(_said(night, "第六招，头两个字") and _said(night, "「芦雪。」") and _said(night, "昨夜你可没这么叫我") and _said(night, "下了这层楼，还叫我师娘"), "her name in private and her title downstairs")
	_check(_carries(session, TASSEL) and not _carries(session, PAGE), "her tassel")
	_check(session.day_clock().phase().phase_id == &"dawn", "named at dawn (%s)" % session.day_clock().phase().phase_id)
	_check(catalog.skill(SPRING).performs(&"lonelylamp", state) and not catalog.skill(SPRING).performs(&"longpavilion", state), "「孤灯照人眠」 is theirs in 「长亭送人远」's place")
	_check(_said(_ask(inn, _first(session, INN, WEN), "第八招"), "夜里叫它「孤灯照人眠」"), "「第八招」: by night 「孤灯照人眠」")
	_check(_said(_ask(inn, _first(session, INN, WEN), "温家坟"), "直接去温家坟"), "she resumes the way to the grave either way")
	var forest: WorldMapController = await _go_with(tree, session, GRAVE_ZONE)
	_check(forest != null, "on 老松林's north path with her: %s" % FollowerWalk.failure)
	if forest == null:
		return
	_check(forest.place_player(GRAVE_ZONE, MapPlaces.service_spot(forest, GRAVE)), "TEST-ONLY: at the grave")
	await _settle(tree)
	(forest.service(GRAVE) as ActService).interact()
	await _settle(tree)
	_close_box(ui)
	await _settle(tree)
	_check(state.marks.get(VISITED, 0) == 1 and _said(_recent(ui, 20), "现在只有你记得") and not _carries(session, PAGE), "the grave: the page burnt; only you remember")
	session.record_journal()
	_check(state.quests.has("%s/inn/stay" % QUEST) and state.quests.has("%s#done" % QUEST), "the line is done, the 留下 way")
	await _beats(tree, session)
	_check(wen.world_location().zone_id == ACCOUNT, "she went home alone (%s)" % wen.world_location().zone_id)
	(forest.service(GRAVE) as ActService).interact()
	await _settle(tree)
	_check(_said(_recent(ui, 8), "纸灰"), "the grave afterwards, 留下: the ash washed away")
	_close_box(ui)
	var bureau: WorldMapController = MapPlaces.enter(session, &"cloud.biaoju", &"cloud.biaoju.eroad2_entry")
	TestFeel.use()
	await _beats(tree, session)
	var reunion: Array[String] = TestFeel.read_pages(ui.dialogue_box)
	TestFeel.restore()
	_check(_said(reunion, "土地庙那条路不太平") and _said(reunion, "我教的") and _said(reunion, "我哪敢"), "his thanks and her reply through the window reach the box")
	_check(state.marks.get(THANKED, 0) == 1, "陈剑秋 thanks them either way")
	var exchange: Array[String] = _recent(ui, 20)
	_check(state.marks.get(ASKED_HAND, 0) == 1 and _said(exchange, "这一手，谁教你的") and _said(exchange, "算盘先响了一串") and _said(exchange, "我教的。怎么，你有意见") and _said(exchange, "我哪敢"), "he recognizes her hand and she answers across the yard")
	_check(_said(_ask(bureau, _first(session, &"cloud.biaoju", RUNNER), "师娘"), "不该看的不看") and CombatInsights.has_heard(state, "hearsay/spring-blade/7"), "the 趟子手 on 「师娘」: the tassel gone, not to be asked (into the 见识录)")
	yard = await _at_wen(tree, session)
	await _beats(tree, session)
	_check(state.marks.get(AGAIN, 0) == 1 and _said(_recent(ui, 12), "刀柄上空着") and _said(_recent(ui, 12), "从头算了"), "in the 账房: the hilt bare and one bead too many")
	_check(_topics(yard, wen).has("红穗子") and _topics(yard, wen).has("孤灯照人眠"), "「红穗子」「孤灯照人眠」 to ask of")
	_check(_said(_ask(yard, wen, "陈剑秋"), "他什么也不知道"), "陈剑秋, 留下: he knows nothing")
	_check(_said(_ask(yard, wen, "刀谱"), "烧了"), "「刀谱」: burnt")


## Z2's marks by hand (TEST-ONLY: taught in wen_luxue_test): grown, of 振远, the blade at 40,
## 「长亭送人远」 learned.
func _taught(session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	StoryFixtures.zhenyuan_joined(session)
	for skill: String in ["blade", "spring-blade", "parry", "dodge"]:
		state.skills.set_raw_level(StringName(skill), 40) # TEST-ONLY
	state.skills.map_skill(&"blade", SPRING)
	state.skills.map_skill(&"parry", SPRING)
	state.progression.combat_experience = 12000 # TEST-ONLY
	for mark: String in ["见过温芦雪", "温芦雪要喂招", "和温芦雪拆过招", TAUGHT]:
		state.marks[mark] = 1 # TEST-ONLY


## The 账房, beside her (TEST-ONLY: the yard entered, then placed by her).
func _at_wen(tree: SceneTree, session: WorldSessionController) -> WorldMapController:
	var yard: WorldMapController = MapPlaces.enter(session, &"cloud.biaoju_yard", &"cloud.biaoju_yard.hall_arrival")
	await _settle(tree)
	var wen: NpcRuntimeState = _first(session, ACCOUNT, WEN)
	if yard == null or wen == null:
		return yard
	var body: Node2D = yard.runtime_body_for_character(wen.character_id)
	for offset: Vector2 in [Vector2(0, 56), Vector2(56, 0), Vector2(-56, 0), Vector2(0, -56), Vector2(40, 40), Vector2(-40, 40)]:
		if body != null and yard.place_player(ACCOUNT, body.global_position + offset):
			break
	await _settle(tree)
	session.player_runtime().set_world_location(yard.location_for_zone(ACCOUNT))
	return yard


## TEST-ONLY: the player walks to `zone_id` by the rooms' ways, 温芦雪 behind (FollowerWalk).
func _go_with(tree: SceneTree, session: WorldSessionController, zone_id: StringName) -> WorldMapController:
	var map: WorldMapController = await FollowerWalk.go_with(tree, session, zone_id, WEN)
	await _settle(tree)
	return map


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


## Whether the service's branch `index` says `part` in one of its lines.
func _branch_says(service: ServiceDefinition, index: int, part: String) -> bool:
	for step: ScriptedAct.Step in service.act.acts[index].steps:
		if step.line != null and step.line.text.contains(part):
			return true
	return false


## What the ending tells one who holds `marks`.
func _told(epilogue: EpilogueDefinition, marks: Array) -> String:
	var state := CharacterState.new()
	for mark: String in marks:
		state.marks[mark] = 1 # TEST-ONLY
	var temps: Dictionary[String, int] = {}
	var held: Dictionary[StringName, bool] = {}
	var test: Callable = func(condition: JournalEntryDefinition) -> bool: return JournalLog.holds(condition, state, temps, held)
	var lines: Array[String] = []
	for shown: Array in epilogue.shown(test):
		lines.append_array(shown[1])
	return "\n".join(lines)


## Whether one of the NPC's calls says `part`.
func _says(npc: NpcDefinition, part: String) -> bool:
	for call: NpcHooks.Call in npc.hooks().calls:
		for step: ScriptedAct.Step in call.act.steps:
			if step.line != null and step.line.text.contains(part):
				return true
	return false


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
	for page: int in 40:
		if not ui.dialogue_box.is_open():
			return
		ui.dialogue_box.finish_typing()
		if not ui.dialogue_box.advance():
			ui.dialogue_box.close()


func _topics(map: WorldMapController, npc: NpcRuntimeState) -> Array[String]:
	if map == null or npc == null or not map.select_npc(npc.character_id):
		return []
	return map.ask_topics_selected()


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
	session.configure_source_entry("温家坟", CharacterState.GENDER_MALE)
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
		_failures.append("wen escort: " + message)
