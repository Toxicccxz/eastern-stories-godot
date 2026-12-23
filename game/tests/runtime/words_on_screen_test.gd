extends RefCounted

## What the game says reaches the player (DECISIONS「长话进对话框」): what is more than a glance takes in, or
## would be off the screen before it is read, is read in the dialogue box page by page, whoever or
## whatever says it; every page and bubble stands whole on the screen in a 1280×720 window at both
## interface sizes; what one person says next waits for what they said before; no time passes for a
## bubble under the menu. Played: 南危水 on the stair, 莉维娅 at the cliff, the ice casket, the lakeside at
## nightfall, the ledger of 逆灵宫, the vote of the 虹台 and the ending after it.
const Chapter2 := preload("res://tests/runtime/story_chapter2_test.gd")
const Chapter4 := preload("res://tests/runtime/story_chapter4_test.gd")
const Cliff := preload("res://tests/runtime/cliff_night_test.gd")
const FinaleA := preload("res://tests/runtime/story_finale_a_test.gd")
const Assembly := preload("res://tests/runtime/faction_assembly_b_test.gd")
const Niling := preload("res://tests/runtime/faction_niling_a_test.gd")

## The interface's own pixels in a 1280×720 window at 界面大小 100 % and at the largest it gives there.
const VIEWS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(960, 540)]
const LANGUAGES: Array[String] = ["zh_CN", "en", "ja", "ko", "ru", "es_ES", "pt_BR"]

var assertions: int = 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	var size: Vector2i = tree.root.size
	var factor: float = tree.root.content_scale_factor
	_check_rule()
	await _check_waiter(tree)
	await _check_every_line(tree)
	for scene: Callable in [_nan, _livia, _casket, _lakeside, _ledger, _assembly]:
		await scene.call(tree)
	TestFeel.restore()
	tree.root.content_scale_factor = factor
	tree.root.size = size
	return {"assertions": assertions, "failures": failures}


# --- the rule ---------------------------------------------------------------------------


func _check_rule() -> void:
	var feel: FeelDefinition = TestFeel.production
	var short: Array[String] = ["客官里边请。", "店小二擦了擦桌子。", "茶马上来。"]
	_check(not feel.reads_in_box(short), "three short lines: a glance")
	short.append("您慢坐。")
	_check(feel.reads_in_box(short), "a fourth line: read")
	_check(not feel.reads_in_box(["字".repeat(60)]) and feel.reads_in_box(["字".repeat(61)]), "sixty characters: a glance, one more is read")
	_check(not feel.reads_in_box(["a".repeat(120)]) and feel.reads_in_box(["a".repeat(121)]), "a letter is half as wide as a 汉字")
	_check(not FeelDefinition.new().reads_in_box(short), "the feel off: nothing is read in the box by itself")
	_check(FeelDefinition.wide_characters("ab一。") == 3 and FeelDefinition.wide_characters("") == 0, "widths: %d" % FeelDefinition.wide_characters("ab一。"))


# --- bubbles ----------------------------------------------------------------------------


## 店小二 says one thing after another: each is up long enough to be read, chat never cuts in, a 喝令
## does; the menu stops their time; a fight clears them; none is ever cut by the screen's edge.
func _check_waiter(tree: SceneTree) -> void:
	TestFeel.use()
	var session: WorldSessionController = await Chapter2.new()._session(tree)
	TestFeel.use()
	var hud: SharedGameplayUI = session.shared_ui()
	var bubbles: WorldSpeechBubbles = hud.speech_bubbles
	var map: WorldMapController = session.active_map() as WorldMapController
	var waiter: NpcRuntimeState = MapPlaces.npc_at(session, &"snow.inn.main_floor.inn.waiter.1")
	if not _check(waiter != null, "the waiter is in"):
		session.free()
		return
	var id: StringName = waiter.character_id
	map.place_player(&"snow.inn.main_floor", MapPlaces.spot(map, &"snow.inn.main_floor", map.runtime_body_for_character(id).global_position + Vector2(0, 60)))
	await _frames(tree, 3)
	bubbles.forget(id)
	bubbles.say(waiter, ["店小二说道：今天天气不错。"], false, true)
	bubbles.say(waiter, ["店小二说道：客官，楼上请。"])
	_check(bubbles.text_of(id) == "客官，楼上请。", "what he says to the player comes at once over chat")
	bubbles.say(waiter, ["店小二说道：楼梯在东边。"])
	bubbles.say(waiter, ["店小二说道：今天天气不错。"], false, true)
	_check(bubbles.text_of(id) == "客官，楼上请。", "the next line waits")
	hud.menu.open(GameMenu.Tab.CHARACTER)
	await _frames(tree, 2)
	_pass(bubbles, 30.0)
	_check(bubbles.text_of(id) == "客官，楼上请。" and not bubbles.panel_of(id).visible, "half a minute in the menu: nothing passed him by")
	hud.close_menu()
	await _frames(tree, 2)
	_pass(bubbles, 0.5)
	_check(bubbles.text_of(id) == "客官，楼上请。", "not read yet")
	_pass(bubbles, 1.6)
	_check(bubbles.text_of(id) == "楼梯在东边。", "read, the next comes: %s" % bubbles.text_of(id))
	_pass(bubbles, 2.6)
	_check(bubbles.text_of(id).is_empty(), "then nothing: the chat line was only in 消息: %s" % bubbles.text_of(id))
	bubbles.say(waiter, ["店小二说道：客官，楼上请。"])
	bubbles.say(waiter, ["店小二喝道：站住！"], true)
	_check(bubbles.text_of(id) == "站住！", "a 喝令 waits for nothing")
	# The longest a bubble gets (more is read in the box), whole on the screen wherever he stands:
	# by the player, and at the foot of what the screen shows.
	var body: Node2D = map.runtime_body_for_character(id)
	var stood: Vector2 = body.global_position
	for view: Vector2i in VIEWS:
		_see(tree, view)
		await _frames(tree, 2)
		for down: float in [0.0, 400.0]:
			body.global_position = stood + Vector2(0, down) # TEST-ONLY: only where the bubble goes
			bubbles.forget(id)
			bubbles.say(waiter, ["字".repeat(60)])
			await _frames(tree, 2)
			var rect := Rect2(bubbles.panel_of(id).position, bubbles.panel_of(id).size)
			_check(bubbles.panel_of(id).visible and tree.root.get_visible_rect().encloses(rect), "a full bubble at %s, he %d px down: %s" % [view, down, rect])
	body.global_position = stood
	_see(tree, VIEWS[0])
	# In a fight they are gone; what is said to the player then waits for its screens to go.
	bubbles.say(waiter, ["店小二说道：客官，楼上请。"])
	map.npc_kills_player(waiter)
	if _check(session.combat_encounter_coordinator().has_active_encounter(), "a fight begins"):
		await _frames(tree, 2)
		_check(bubbles.text_of(id).is_empty(), "a fight clears them")
	session.free()
	await tree.process_frame


func _pass(bubbles: WorldSpeechBubbles, seconds: float) -> void:
	var left: float = seconds
	while left > 0.0:
		bubbles._process(0.05)
		left -= 0.05


# --- every line there is -------------------------------------------------------------------


## Every line an act may say, in each language: its pages have at most PAGE_ROWS rows, lose no word
## and stand up as long as they take to read; and every chat line's bubble fits the small view.
func _check_every_line(tree: SceneTree) -> void:
	TestFeel.use()
	var session: WorldSessionController = await Chapter2.new()._session(tree)
	TestFeel.use()
	var box: WorldDialogueBox = session.shared_ui().dialogue_box
	var bubbles: WorldSpeechBubbles = session.shared_ui().speech_bubbles
	var lines: Array[String] = _told_lines()
	var chats: Array[String] = _chat_lines()
	_check(lines.size() > 2000 and chats.size() > 300, "the content's lines: %d told, %d chat" % [lines.size(), chats.size()])
	var feel: FeelDefinition = TestFeel.production
	var service := LocalizationService.new()
	for language: String in LANGUAGES:
		if not _check(service.apply(language), "%s is there" % language):
			continue
		for view: Vector2i in VIEWS:
			_see(tree, view)
			await _frames(tree, 2)
			var over: Array[String] = []
			var lost: Array[String] = []
			var hurried: Array[String] = []
			for line: String in lines:
				var shown: String = ShownText.of(NpcTalk.line(line))
				var parts: Array[String] = box._parts(shown)
				if _bare("".join(parts)) != _bare(shown):
					lost.append(shown.left(40))
				for part: String in parts:
					if box._rows(part) > WorldDialogueBox.PAGE_ROWS or part.is_empty():
						over.append(part.left(40))
					var read: String = WorldDialogueBox._read_language(part)
					var needed: float = WorldDialogueBox._read_length(part) * float(_per_character(feel, read))
					if feel.dialogue_read_seconds(WorldDialogueBox._read_length(part), read) + 0.001 < needed:
						hurried.append(part.left(40))
			_check(over.is_empty(), "%s at %s: every page at most %d rows: %s" % [language, view, WorldDialogueBox.PAGE_ROWS, over.slice(0, 3)])
			_check(lost.is_empty(), "%s at %s: no word lost between pages: %s" % [language, view, lost.slice(0, 3)])
			_check(hurried.is_empty(), "%s at %s: each page stays as long as it takes to read: %s" % [language, view, hurried.slice(0, 3)])
		var tall: Array[String] = []
		for chat: String in chats:
			var said := WorldSpeechBubbles.Said.new()
			said.text = WorldSpeechBubbles.bubble_text(NpcTalk.line(chat))
			if said.text.is_empty():
				continue
			bubbles._show(&"probe", said, [])
			var size: Vector2 = bubbles.panel_of(&"probe").get_combined_minimum_size()
			if size.x > 400.0 or size.y > 300.0:
				tall.append("%s %s" % [size, said.text.left(30)])
			bubbles.panel_of(&"probe").free()
			bubbles._bubbles.erase(&"probe")
		_check(tall.is_empty(), "%s: every chat line's bubble fits: %s" % [language, tall.slice(0, 3)])
	service.apply("zh_CN")
	service.release()
	session.free()
	await tree.process_frame


func _per_character(feel: FeelDefinition, language: String) -> float:
	return (feel.dialogue_read_seconds(30, language) - feel.dialogue_read_seconds(20, language)) / 10.0


func _bare(text: String) -> String:
	return text.replace("\n", "").replace(" ", "").replace("　", "").replace(KoreanText.WORD_JOINER, "")


## Every line of every act: an NPC's own (greeting, call, offer), a room's, a thing's.
func _told_lines() -> Array[String]:
	var lines: Dictionary[String, bool] = {}
	var catalog: ContentCatalog = GameContent.catalog()
	for npc: NpcDefinition in catalog.npcs():
		if npc.hooks() != null:
			for call: NpcHooks.Call in npc.hooks().calls:
				_lines_of(call.act.steps, lines)
			for offer: Variant in npc.hooks().offers:
				_lines_of(offer.act.steps, lines)
		for act: ScriptedAct in npc.talk().greeting_choices():
			_lines_of(act.steps, lines)
	for map: MapDefinition in catalog.maps():
		for service: ServiceDefinition in catalog.services_for_map(map.map_id):
			if service.act != null:
				for act: ScriptedAct in service.act.acts:
					_lines_of(act.steps, lines)
	for item: ItemContentDefinition in catalog.items():
		if item.act != null:
			for act: ScriptedAct in item.act.acts:
				_lines_of(act.steps, lines)
	return lines.keys()


func _lines_of(steps: Array[ScriptedAct.Step], lines: Dictionary[String, bool]) -> void:
	for step: ScriptedAct.Step in steps:
		if step.kind == ScriptedAct.Kind.LINE:
			lines[step.line.text] = true
		for line: NpcLine in step.lines:
			lines[line.text] = true
		for option: ScriptedAct.Option in step.options:
			_lines_of(option.steps, lines)
		_lines_of(step.when_true, lines)
		_lines_of(step.when_false, lines)


func _chat_lines() -> Array[String]:
	var lines: Dictionary[String, bool] = {}
	for npc: NpcDefinition in GameContent.catalog().npcs():
		for entry: Variant in npc.talk()._chat_entries:
			if entry is String or entry is ColoredLine:
				lines[entry if entry is String else entry.text] = true
	return lines.keys()


# --- played -------------------------------------------------------------------------------


## 南危水 owns up on the stair (his own call, once the player is near).
func _nan(tree: SceneTree) -> void:
	TestFeel.restore()
	var suite := Chapter2.new()
	var session: WorldSessionController = await suite._session(tree)
	StoryFixtures.chapter1_done(session, true)
	session.record_journal()
	var upstairs: WorldMapController = MapPlaces.enter(session, &"waterfog.west_2f", &"waterfog.west_2f.stairs_arrival")
	await suite._settle(tree)
	var nan: NpcRuntimeState = MapPlaces.npc_at(session, &"waterfog.forehall.elder5.1")
	TestFeel.use()
	var from: int = session.shared_ui().combat_log.entries.size()
	upstairs.place_player(&"waterfog.forehall", upstairs.runtime_body_for_character(nan.character_id).global_position + Vector2(0, 60))
	session.set_process(true)
	for frame: int in 600:
		if session.shared_ui().dialogue_box.is_open():
			break
		await tree.process_frame
	await _read_whole(tree, session, from, "南危水", 5)
	session.free()
	await tree.process_frame


## 莉维娅 and the shields in the cliff hut: a room's own act, spoken by her after a `by`.
func _livia(tree: SceneTree) -> void:
	TestFeel.restore()
	var suite := Cliff.new()
	var session: WorldSessionController = await suite._session(tree)
	suite._grown(session)
	for mark: String in [suite.TALK, suite.AGREED]:
		session.player_runtime().state.marks[mark] = 1
	suite._set_phase(session, &"night")
	var top: WorldMapController = await suite._up(tree, session)
	if not _check(top != null, "up the cliff"):
		session.free()
		return
	top.place_player(suite.TOP, MapPlaces.service_spot(top, suite.SHIELDS))
	await suite._settle(tree)
	TestFeel.use()
	var from: int = session.shared_ui().combat_log.entries.size()
	(top.service(suite.SHIELDS) as ActService).interact()
	await _read_whole(tree, session, from, "莉维娅", 5)
	session.free()
	await tree.process_frame


## 蓝筱薇 dances in the player's place and the ice casket opens.
func _casket(tree: SceneTree) -> void:
	TestFeel.restore()
	var suite := Chapter4.new()
	var session: WorldSessionController = await suite._session(tree, CharacterState.GENDER_MALE)
	StoryFixtures.chapter3_rescued(session)
	session.record_journal()
	var secret: WorldMapController = MapPlaces.enter(session, &"latemoon.miroom", &"latemoon.miroom.dance_arrival")
	await suite._settle(tree)
	secret.place_player(&"latemoon.miroom", MapPlaces.service_spot(secret, &"latemoon.miroom.proxy_dance"))
	await suite._settle(tree)
	TestFeel.use()
	var from: int = session.shared_ui().combat_log.entries.size()
	(secret.service(&"latemoon.miroom.proxy_dance") as ActService).interact()
	await _read_whole(tree, session, from, "the casket", 4)
	session.free()
	await tree.process_frame


## 终章: the player waits by the lake for the night, and is told who came and where they stand.
func _lakeside(tree: SceneTree) -> void:
	TestFeel.restore()
	var suite := FinaleA.new()
	var session: WorldSessionController = await suite._session(tree)
	suite._ledger(session, "self", "expose", false, ["霍铮回了寨", "关北的骑兵欠你一阵", "大秦人留下了", "冯策随你下湖", "宝衣给了安妮儿", "替南危水保密"])
	for mark: String in ["跟了北宗", "晚月庄依了庄规", "前夜倒戈", "赫造基被拿下了"]:
		session.player_runtime().state.marks[mark] = 1
	var lake: WorldMapController = await suite._to_lake(tree, session)
	await suite._beats(tree, session, 8)
	session.day_clock().set_day_seconds(43200)
	lake.place_player(&"village.lakeside", MapPlaces.service_spot(lake, &"village.lakeside.wait"))
	await suite._settle(tree)
	(lake.service(&"village.lakeside.wait") as ActService).interact()
	await suite._settle(tree)
	TestFeel.use()
	var hud: SharedGameplayUI = session.shared_ui()
	var from: int = hud.combat_log.entries.size()
	hud.confirm_prompt.confirm_button.pressed.emit()
	await _read_whole(tree, session, from, "the lakeside", 9)
	session.free()
	await tree.process_frame


## The clerk asleep over the ledger of 逆灵宫: seven lines nobody says, and what is found.
func _ledger(tree: SceneTree) -> void:
	TestFeel.restore()
	var suite := Niling.new()
	var session: WorldSessionController = await suite._session(tree)
	await suite._chased(tree, session, true)
	session.player_runtime().state.marks["后殿外听到了"] = 1
	(session.active_map() as WorldMapController).give_new_item_to_player(suite.CROWN)
	session.wear_player_item(suite._carried(session, suite.CROWN))
	session.wait_until_phase([&"midnight"])
	var hall: WorldMapController = MapPlaces.enter(session, &"niling.counting", &"niling.counting.ledger.1")
	await suite._settle(tree)
	hall.place_player(&"niling.counting", MapPlaces.service_spot(hall, &"niling.counting.desk"))
	await suite._settle(tree)
	TestFeel.use()
	var from: int = session.shared_ui().combat_log.entries.size()
	(hall.service(&"niling.counting.desk") as ActService).interact()
	await _read_whole(tree, session, from, "the ledger", 7)
	session.free()
	await tree.process_frame


## The nine 派 vote on the 虹台, every line of it read, the ending only after the last.
func _assembly(tree: SceneTree) -> void:
	TestFeel.restore()
	var suite := Assembly.new()
	var session: WorldSessionController = await suite._session(tree)
	StoryFixtures.assembly_invited(session, "slay", suite.QUIET)
	session.player_runtime().state.marks.erase("卫沧澜出了尚书府")
	var hud: SharedGameplayUI = session.shared_ui()
	var act: ActService = await suite._at_terrace(tree, session)
	TestFeel.use()
	act.interact()
	await suite._settle(tree)
	var from: int = hud.combat_log.entries.size()
	hud.confirm_prompt.confirm_button.pressed.emit()
	await _read_whole(tree, session, from, "the 虹台 opens", 4)
	await _frames(tree, 3)
	for answer: String in ["坐着听唱票", "", "", ""]:
		if hud.epilogue.active() or not hud.is_asking():
			break
		var index: int = suite._index(hud, answer) if not answer.is_empty() else 0
		if not _check(index >= 0, "asked: %s" % answer):
			break
		from = hud.combat_log.entries.size()
		hud.confirm_prompt.choice_buttons[index].pressed.emit()
		await tree.process_frame
		if hud.is_asking() and hud.confirm_prompt.confirm_button.visible:
			hud.confirm_prompt.confirm_button.pressed.emit()
		_check(not hud.epilogue.visible, "the ending waits for what is said before it")
		await _read_whole(tree, session, from, "after %s" % answer, 1)
		await _frames(tree, 3)
	_check(hud.epilogue.active(), "and then the ending is told")
	session.free()
	await tree.process_frame


## The open box read to its end: every line that went into 消息 since `from` as something said was a
## page (`at_least` of them), in its order, and every page stood whole on the screen in each view.
func _read_whole(tree: SceneTree, session: WorldSessionController, from: int, label: String, at_least: int) -> void:
	var hud: SharedGameplayUI = session.shared_ui()
	var box: WorldDialogueBox = hud.dialogue_box
	if not _check(box.is_open(), "%s: read in the dialogue box; 消息: %s" % [label, hud.log_lines().slice(-3)]):
		return
	var read: String = ""
	var pages: int = 0
	var cut: Array[String] = []
	for page: int in 80:
		if not box.is_open() or box.hosting():
			break
		box.finish_typing()
		for view: Vector2i in VIEWS:
			_see(tree, view)
			await tree.process_frame
			var screen: Rect2 = tree.root.get_visible_rect()
			if not screen.encloses(box.panel().get_global_rect()):
				cut.append("%s %s: %s" % [view, box.panel().get_global_rect(), box.line().left(20)])
		read += _bare(box.line()) + "|"
		pages += 1
		box.advance()
	_see(tree, VIEWS[0])
	await tree.process_frame
	_check(cut.is_empty(), "%s: every page whole on the screen: %s" % [label, cut.slice(0, 3)])
	var missed: Array[String] = []
	var told: int = 0
	var at: int = 0
	for entry: MessageLedger.Entry in hud.combat_log.entries.slice(from):
		if entry.tag != "交谈":
			continue
		told += 1
		# Without who says it: the box's name plate says that. A long line's pages stand in a row.
		var said: String = _bare(entry.line)
		var colon: int = said.find("道：")
		if colon >= 0 and colon <= WorldSpeechBubbles.SPEECH_MARK_REACH:
			said = said.substr(colon + 2)
		var found: int = read.replace("|", "").find(said, at)
		if found < 0:
			missed.append(said.left(30))
		else:
			at = found
	_check(missed.is_empty(), "%s: all of it read, in order: missed %s" % [label, missed])
	_check(told >= at_least and pages >= at_least, "%s: %d lines told, %d pages" % [label, told, pages])


## A 1280×720 window whose interface is laid out on `view` (界面大小 only scales it).
func _see(tree: SceneTree, view: Vector2i) -> void:
	tree.root.size = VIEWS[0]
	tree.root.content_scale_factor = float(VIEWS[0].x) / float(view.x)
	if not tree.root.get_visible_rect().size.is_equal_approx(Vector2(view)):
		_check(false, "the view is %s, not %s" % [tree.root.get_visible_rect().size, view])


func _frames(tree: SceneTree, count: int) -> void:
	for frame: int in count:
		await tree.process_frame


func _check(condition: bool, message: String) -> bool:
	assertions += 1
	if not condition:
		failures.append(message)
	return condition
