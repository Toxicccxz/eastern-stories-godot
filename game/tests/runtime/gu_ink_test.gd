extends RefCounted

## 师娘彩蛋第二批 B2 (计划 build/plans/师娘彩蛋_第二批_计划.md §4.4–§4.5, owner 2026-12-05「开始做 B2」;
## DECISIONS「研墨与藏锋」): the night of ink in 顾停云's 草堂 after 「回锋」 — by day the desk asks to
## wait for dark; at night she sets the inkstone before you and reads; asking, getting up or
## stopping halfway is ink not ground (out to the 桃林's edge till dawn, again another night);
## ground through, the last stroke of 「停」 with her hand on yours, and the choice: 留下, the
## scroll finished at dawn, the stroke named 「藏锋」 (in 「回锋」's place) and her old brush; 告辞,
## the copybook 「回锋」 in the morning. Afterwards: her greeting (not the same morning), her
## topics, the 桃林's note filled in, the desk, 骆云舟's one line at the 县城 gate, the 书生's
## hearsay, the 乔阴 card at the end. The line 一夜的墨.
## TEST-ONLY fixtures, each marked where used: the marks of B1 (taught in gu_tingyun_test), the
## player's family and experience, the clock put into a phase, the ambience source.

const MapPlaces := preload("res://tests/support/map_places.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const GU: StringName = &"native.npc.gu_tingyun"
const LUO: StringName = &"common.npc.scholar.master"
const DESK: StringName = &"choyin.cottage_room.desk"
const NOTE: StringName = &"choyin.taolin.new_note"
const QUEST: StringName = &"region.taolin_ink"
const MYST: StringName = &"mysterrier"
const TAUGHT: String = "学了回锋"
const HIDDEN: String = "学了藏锋"
const GROUND: String = "墨磨好了"
const STAYED: String = "草堂留下了"
const LEFT: String = "草堂告辞了"
const AGAIN: String = "草堂又来过"
const BRUSH: StringName = &"native:choyin/worn_brush"
const COPYBOOK: StringName = &"native:choyin/backstroke_copybook"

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
	_check(quest != null and quest.line == StoryQuestDefinition.LINE_REGION, "一夜的墨: a 地区 line")
	var ids: Array = [] if quest == null else quest.steps.map(func(step: StoryQuestDefinition.Step) -> StringName: return step.step_id)
	_check(ids == [&"grind", &"answer"] and quest.step(&"answer").is_branch() and quest.step(&"answer").options.size() == 2, "grind, then the answer: a choice of two: %s" % [ids])
	var desk: ServiceDefinition = catalog.service(DESK)
	_check(desk != null and desk.map_id == &"choyin.gu_cottage" and desk.act.acts.size() == 7, "the desk in the 草堂: two afterwards, the writing resumed (or waited for), the night (or waited for), nothing")
	_check(desk.act.acts[2].phase == ([&"night", &"midnight"] as Array[StringName]) and not desk.act.acts[3].ask.is_empty() and desk.act.acts[4].phase == ([&"night", &"midnight"] as Array[StringName]) and not desk.act.acts[5].ask.is_empty(), "each by night at once, by day asking to wait")
	var note: ServiceDefinition = catalog.service(NOTE)
	_check(note.act.acts.size() == 3 and note.act.acts[0].when != null, "the note: filled in after the night first")
	for item_id: StringName in [BRUSH, COPYBOOK]:
		_check(catalog.item(item_id) != null, "%s (its look: item_looks_test)" % item_id)
	var luo: NpcDefinition = catalog.npc(LUO)
	_check(_says(luo, "收得比我稳") and _says(luo, "算了，别说"), "骆云舟's one line, in his calls")
	var scholar: NpcDefinition = catalog.npc(&"choyin.npc.scholar")
	var rules: Array[NpcInquiryRule] = scholar.talk().inquiry_rules("桃林")
	_check(rules.size() == 1 and rules[0].hearsay == "hearsay/%s/1" % MYST and rules[0].lines[0].text.contains("《停云》") and rules[0].asker_marks.is_empty(), "the 书生 on 「桃林」: the new note's 楷书, to anyone")
	var told_left: String = _told(catalog.epilogue(&"ending"), [LEFT])
	var told_stayed: String = _told(catalog.epilogue(&"ending"), [STAYED])
	_check(told_left.contains("空着的字已经补上了") and not told_left.contains("少着一支笔"), "the 乔阴 card, 告辞: the note filled in")
	_check(told_stayed.contains("少着一支笔") and not told_stayed.contains("补上了"), "the 乔阴 card, 留下: a brush missing")


## The 告辞 way: by day the desk asks to wait for dark; a question asked halfway is ink not
## ground (to the 桃林's edge till dawn, nothing lost); another night ground through, 告辞, the
## copybook in the morning, 「回锋」 kept; her greeting not that morning, later that day.
func _test_leave(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var catalog: ContentCatalog = GameContent.catalog()
	_grown(session)
	var cottage: WorldMapController = await _at_desk(tree, session)
	session.record_journal()
	_check(StoryQuestLog.current_step(state, catalog.story_quest(QUEST)).step_id == &"grind", "the line begins with 「回锋」: grind her ink")
	var desk: ActService = cottage.service(DESK) as ActService
	_set_phase(session, &"noon") # TEST-ONLY: day
	desk.interact()
	await _settle(tree)
	_check(ui.is_asking() and ui.confirm_prompt.message.text.contains("等到天黑"), "by day: wait for dark?")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	_close_box(ui)
	_check(session.day_clock().phase().phase_id == &"night", "the clock went on to the night (%s)" % session.day_clock().phase().phase_id)
	_check(ui.is_asking() and _index(ui, "接着磨") >= 0 and _index(ui, "问她好了没有") >= 0 and _index(ui, "起身走走") >= 0, "the ink looks thick: go on, ask her, or get up")
	ui.confirm_prompt.choice_buttons[_index(ui, "问她好了没有")].pressed.emit()
	await _settle(tree)
	_close_box(ui)
	await _settle(tree)
	_check(not state.marks.has(GROUND) and _said(_recent(ui, 12), "明晚再来"), "asked: not ground, come back another night")
	_check(session.player_runtime().world_location().zone_id == &"choyin.cottage_clearing" and session.day_clock().phase().phase_id == &"dawn", "out to the clearing till dawn (%s, %s)" % [session.player_runtime().world_location().zone_id, session.day_clock().phase().phase_id])
	# Another night, ground through.
	cottage = await _at_desk(tree, session)
	desk = cottage.service(DESK) as ActService
	_set_phase(session, &"night") # TEST-ONLY: already dark
	desk.interact()
	await _settle(tree)
	_close_box(ui)
	_check(ui.is_asking() and _index(ui, "接着磨") >= 0, "at night: the inkstone at once")
	ui.confirm_prompt.choice_buttons[_index(ui, "接着磨")].pressed.emit()
	await _settle(tree)
	_close_box(ui)
	_check(ui.is_asking() and _index(ui, "加重力道") >= 0 and _index(ui, "松开手腕") >= 0 and _index(ui, "停下来问她") >= 0, "the reflection breaks: press, loosen, or ask")
	ui.confirm_prompt.choice_buttons[_index(ui, "松开手腕")].pressed.emit()
	await _settle(tree)
	_close_box(ui)
	await _settle(tree)
	_check(state.marks.get(GROUND, 0) == 1, "ground through: 「%s」" % GROUND)
	session.record_journal()
	_check(StoryQuestLog.current_step(state, catalog.story_quest(QUEST)).step_id == &"answer", "next: her question")
	_check(ui.is_asking() and _index(ui, "留下") >= 0 and _index(ui, "明天来取") >= 0, "she asks: stay and watch her finish, or come for it tomorrow")
	ui.confirm_prompt.choice_buttons[_index(ui, "明天来取")].pressed.emit()
	await _settle(tree)
	_check(ui.is_asking() and ui.confirm_prompt.message.text == "要先告辞，明早再来取吗？\n两种选择都不影响武学强度和门派关系。", "come back in the morning: the decision without revealing the gift")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	_close_box(ui)
	await _settle(tree)
	_check(state.marks.get(LEFT, 0) == 1 and not state.marks.has(STAYED) and not state.marks.has(HIDDEN), "告辞: nothing of the night")
	_check(_said(_recent(ui, 24), "松开了你的手") and not _said(_recent(ui, 24), "我说的是笔"), "告辞: she lets go without the private exchange")
	_check(_carries(session, COPYBOOK) and not _carries(session, BRUSH), "the copybook, not the brush")
	_check(session.day_clock().phase().phase_id == &"morning", "given in the morning (%s)" % session.day_clock().phase().phase_id)
	_check(catalog.skill(MYST).performs(&"backstroke", state) and not catalog.skill(MYST).performs(&"hiddenstroke", state), "「回锋」 still theirs, not 「藏锋」")
	session.record_journal()
	_check(state.quests.has("%s/answer/leave" % QUEST) and state.quests.has("%s#done" % QUEST), "the line is done, the 告辞 way")
	_check(_desk_says(catalog, 1, "收得很稳"), "the desk afterwards: one 「停」, its last stroke steady")
	# Out and back in the same morning: no greeting yet; later that day, hers.
	cottage.place_player(&"choyin.cottage_clearing", MapPlaces.zone_spot(cottage, &"choyin.cottage_clearing"))
	await _beats(tree, session)
	cottage = await _at_desk(tree, session)
	await _beats(tree, session)
	_check(not state.marks.has(AGAIN), "the same morning: no 'next visit' greeting")
	cottage.place_player(&"choyin.cottage_clearing", MapPlaces.zone_spot(cottage, &"choyin.cottage_clearing"))
	await _beats(tree, session)
	_set_phase(session, &"afternoon") # TEST-ONLY: later that day
	cottage = await _at_desk(tree, session)
	await _beats(tree, session)
	_check(state.marks.get(AGAIN, 0) == 1 and _said(_recent(ui, 12), "帖子临了没有"), "later: 「来了？帖子临了没有。」")
	var gu: NpcRuntimeState = _first(session, &"choyin.cottage_room", GU)
	_check(cottage.select_npc(gu.character_id) and cottage.ask_topics_selected().has("字帖") and not cottage.ask_topics_selected().has("藏锋"), "「字帖」 to ask of, not 「藏锋」")
	_check(_said(_ask(cottage, gu, "骆云舟"), "替我看一眼他的步子"), "骆云舟, 告辞: look at his steps for her")
	# The note on the 桃林's tree: filled in.
	var grove: WorldMapController = MapPlaces.enter(session, &"choyin.taolin", &"choyin.taolin.north_arrival")
	await _settle(tree)
	_check(grove.place_player(&"choyin.taolin", MapPlaces.service_spot(grove, NOTE)), "TEST-ONLY: by the note tree")
	await _settle(tree)
	(grove.service(NOTE) as ActService).interact()
	for frame: int in 30:
		await tree.process_frame
	_check(_said(_recent(ui, 12), "空着的那个字已经有人补上了"), "the note: filled in")
	_close_box(ui)
	await _settle(tree)
	_check(session.active_map_id() == &"choyin.gu_cottage", "and it still leads through")
	# 骆云舟 at the 县城 gate: his one line, once.
	MapPlaces.enter(session, &"choyin.entrance", &"choyin.entrance.grove_return")
	await _beats(tree, session)
	_check(state.marks.get("骆云舟说过收得稳", 0) == 1 and _said(_recent(ui, 12), "收得比我稳"), "骆云舟: 「你这一步收得比我稳。」")


## The 留下 way, at night at once: ground through, 留下, the scroll finished at dawn, 「藏锋」 in
## 「回锋」's place and her old brush.
func _test_stay(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var catalog: ContentCatalog = GameContent.catalog()
	_grown(session)
	var cottage: WorldMapController = await _at_desk(tree, session)
	var desk: ActService = cottage.service(DESK) as ActService
	_set_phase(session, &"night") # TEST-ONLY: already dark
	desk.interact()
	await _settle(tree)
	_close_box(ui)
	# Up and away halfway: ink not ground.
	ui.confirm_prompt.choice_buttons[_index(ui, "起身走走")].pressed.emit()
	await _settle(tree)
	_close_box(ui)
	await _settle(tree)
	_check(not state.marks.has(GROUND) and session.day_clock().phase().phase_id == &"dawn", "got up: not ground, out till dawn")
	cottage = await _at_desk(tree, session)
	desk = cottage.service(DESK) as ActService
	_set_phase(session, &"night") # TEST-ONLY: the next night
	desk.interact()
	await _settle(tree)
	_close_box(ui)
	ui.confirm_prompt.choice_buttons[_index(ui, "接着磨")].pressed.emit()
	await _settle(tree)
	_close_box(ui)
	ui.confirm_prompt.choice_buttons[_index(ui, "加重力道")].pressed.emit()
	await _settle(tree)
	_close_box(ui)
	await _settle(tree)
	_check(not state.marks.has(GROUND) and _said(_recent(ui, 12), "手上少使点劲") and session.day_clock().phase().phase_id == &"dawn", "forcing the ink: she shows how to try again tomorrow")
	cottage = await _at_desk(tree, session)
	desk = cottage.service(DESK) as ActService
	_set_phase(session, &"night") # TEST-ONLY: the next night
	desk.interact()
	await _settle(tree)
	_close_box(ui)
	ui.confirm_prompt.choice_buttons[_index(ui, "接着磨")].pressed.emit()
	await _settle(tree)
	_close_box(ui)
	ui.confirm_prompt.choice_buttons[_index(ui, "松开手腕")].pressed.emit()
	await _settle(tree)
	_close_box(ui)
	# Ground, then turned from her question: the ink stays ground, and sitting down again that
	# night goes straight to the last stroke.
	ui.confirm_prompt.cancel_button.pressed.emit()
	await _settle(tree)
	_close_box(ui)
	_check(state.marks.get(GROUND, 0) == 1 and not state.marks.has(STAYED) and not state.marks.has(LEFT), "turned away: the ink ground, nothing chosen")
	_check(_said(_ask(cottage, _first(session, &"choyin.cottage_room", GU), "研墨"), "还等着你收"), "she has not finished the scroll yet")
	TestFeel.use()
	desk.interact()
	await _settle(tree)
	_check(_said(_recent(ui, 12), "砚里还是那一夜磨的墨") and not _said(_recent(ui, 12), "顾停云砚里"), "again that night: straight to the stroke, told as a line")
	var invitation: Array[String] = TestFeel.read_pages(ui.dialogue_box)
	_check(_said(invitation, "这一笔，你来收") and ui.dialogue_box.hosting(), "her invitation is read before the options")
	ui.confirm_prompt.choice_buttons[_index(ui, "留下")].pressed.emit()
	await _settle(tree)
	_check(ui.is_asking() and ui.confirm_prompt.message.text == "要留下来，握着顾停云的手陪她写完这一幅吗？\n两种选择都不影响武学强度和门派关系。", "stay: the hand offered without giving away the dawn")
	_check(not _said(_recent(ui, 24), "还不松手？"), "the pause and the joke wait for confirmation")
	var gu_at_night: NpcRuntimeState = _first(session, &"choyin.cottage_room", GU)
	var night_portrait: Texture2D = PersonPortraits.bust(PersonPortraits.npc_id(gu_at_night, session))
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	_check(night_portrait != null and ui.dialogue_box.bust_texture(false) == night_portrait, "the first page still shows her as she was at night")
	_check(OldPineSaveEligibility.inspect(session).outcome == OldPineSaveEligibilityResult.Outcome.SCENE_RUNNING, "no save with the brush received but the night still unread")
	var faces: Dictionary[String, Texture2D] = {}
	var pages: Array[String] = TestFeel.read_pages(ui.dialogue_box, faces)
	TestFeel.restore()
	_check(pages.size() >= 6 and pages[1] == "还不松手？" and pages[2].contains("握紧了一点") and pages[3] == "我说的是笔。" and pages[5].contains("天光"), "the joke gets its own pages before dawn")
	var smile: Texture2D = PersonPortraits.texture(String(GU) + ".night", "bust_smile")
	_check(faces.get("还不松手？") == night_portrait and faces.get("你刚要抽手，她却握紧了一点。") == night_portrait, "顾停云 keeps a straight face through the pause")
	_check(smile != null and faces.get("我说的是笔。") == smile, "she looks up smiling only on the punchline")
	_check(faces.get("我写了十年的笔。收着。") == PersonPortraits.bust(String(GU), "smile"), "her day clothes when she hands over the brush")
	_check(_said(pages, "我写了十年的笔") and not ui.dialogue_box.is_open(), "the gift is read to the end")
	await _settle(tree)
	_check(OldPineSaveEligibility.inspect(session).outcome == OldPineSaveEligibilityResult.Outcome.ALLOWED, "saving is available again after reading the night")
	_check(state.marks.get(STAYED, 0) == 1 and state.marks.get(HIDDEN, 0) == 1 and not state.marks.has(LEFT), "留下: 「藏锋」")
	var night: Array[String] = _recent(ui, 24)
	_check(_said(night, "还不松手？") and _said(night, "我说的是笔。") and _said(night, "回握住她的手"), "she means the brush; the player takes her hand in return")
	_check(_carries(session, BRUSH) and not _carries(session, COPYBOOK), "the brush, not the copybook")
	_check(session.day_clock().phase().phase_id == &"dawn", "named at dawn (%s)" % session.day_clock().phase().phase_id)
	_check(catalog.skill(MYST).performs(&"hiddenstroke", state) and not catalog.skill(MYST).performs(&"backstroke", state), "「藏锋」 is theirs in 「回锋」's place")
	session.record_journal()
	_check(state.quests.has("%s/answer/stay" % QUEST) and state.quests.has("%s#done" % QUEST), "the line is done, the 留下 way")
	_check(_desk_says(catalog, 0, "少了一支笔"), "the desk afterwards: a brush missing")
	cottage.place_player(&"choyin.cottage_clearing", MapPlaces.zone_spot(cottage, &"choyin.cottage_clearing"))
	await _beats(tree, session)
	_set_phase(session, &"noon") # TEST-ONLY: later that day
	cottage = await _at_desk(tree, session)
	await _beats(tree, session)
	_check(state.marks.get(AGAIN, 0) == 1 and _said(_recent(ui, 12), "把身旁那张椅子拉了出来") and _said(_recent(ui, 12), "两滴水"), "later: her chair and inkstone speak for her")
	var gu: NpcRuntimeState = _first(session, &"choyin.cottage_room", GU)
	_check(cottage.select_npc(gu.character_id) and cottage.ask_topics_selected().has("藏锋") and cottage.ask_topics_selected().has("秃笔") and not cottage.ask_topics_selected().has("字帖"), "「藏锋」「秃笔」 to ask of, not 「字帖」")
	_check(_said(_ask(cottage, gu, "骆云舟"), "别跟他说"), "骆云舟, 留下: don't tell him")


## B1's marks by hand (TEST-ONLY: taught in gu_tingyun_test): grown, of 步玄, 「回锋」 learned.
func _grown(session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	StoryFixtures.buxuan_joined(session)
	for skill: String in ["dodge", "move", "mysterrier"]:
		state.skills.set_raw_level(StringName(skill), 40) # TEST-ONLY
	state.skills.map_skill(&"dodge", MYST)
	state.skills.map_skill(&"move", MYST)
	state.progression.combat_experience = 12000 # TEST-ONLY
	for mark: String in ["找到草堂", "顾停云说收不住", TAUGHT]:
		state.marks[mark] = 1 # TEST-ONLY


## The 草堂, at its desk (TEST-ONLY: placed there; the clearing first, as one walks in).
func _at_desk(tree: SceneTree, session: WorldSessionController) -> WorldMapController:
	var cottage: WorldMapController = MapPlaces.enter(session, &"choyin.cottage_clearing", &"choyin.cottage_clearing.path_arrival")
	await _settle(tree)
	cottage.place_player(&"choyin.cottage_room", MapPlaces.service_spot(cottage, DESK))
	await _settle(tree)
	session.advance_npc_heartbeat(1.0)
	await _settle(tree)
	return cottage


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


## Whether the desk's afterwards branch `index` says `part`.
func _desk_says(catalog: ContentCatalog, index: int, part: String) -> bool:
	for step: ScriptedAct.Step in catalog.service(DESK).act.acts[index].steps:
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
	session.configure_source_entry("研墨", CharacterState.GENDER_MALE)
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
		_failures.append("gu ink: " + message)
