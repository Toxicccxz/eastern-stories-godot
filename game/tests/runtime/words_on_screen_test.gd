extends RefCounted

## What the game says reaches the player (DECISIONS「长话进对话框」): what is more than a glance takes in, or
## would be off the screen before it is read, is read in the dialogue box page by page, whoever or
## whatever says it; every page and bubble stands whole on the screen in a 1280×720 window at both
## interface sizes; what one person says next waits for what they said before; no time passes for a
## bubble under the menu; nothing is said under another's name; what a place does by itself never stops
## the world. Played: 南危水 on the stair, 莉维娅 at the cliff, the ice casket, the lakeside at nightfall, the
## ledger of 逆灵宫, the vote of the 虹台 and the ending after it, a night at the inn of 京师, the arrows of a 夹道.
const Chapter2 := preload("res://tests/runtime/story_chapter2_test.gd")
const Chapter4 := preload("res://tests/runtime/story_chapter4_test.gd")
const Cliff := preload("res://tests/runtime/cliff_night_test.gd")
const FinaleA := preload("res://tests/runtime/story_finale_a_test.gd")
const Assembly := preload("res://tests/runtime/faction_assembly_b_test.gd")
const Niling := preload("res://tests/runtime/faction_niling_a_test.gd")
const Doors := preload("res://tests/runtime/city_doors_test.gd")
const Finance := preload("res://tests/runtime/snow_finance_test.gd")

## The interface's own pixels in a 1280×720 window at 界面大小 100 % and at the largest it gives there.
const VIEWS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(960, 540)]
const LANGUAGES: Array[String] = ["zh_CN", "en", "ja", "ko", "ru", "es_ES", "pt_BR"]
## 汉字 a page holds whatever the view: a line no longer needs no measuring.
const SHORT: int = 60

var assertions: int = 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	var size: Vector2i = tree.root.size
	var factor: float = tree.root.content_scale_factor
	_check_rule()
	await _check_waiter(tree)
	_check_who_says_it()
	await _check_every_line(tree)
	_check_hovers(tree)
	for scene: Callable in [_nan, _livia, _casket, _lakeside, _ledger, _assembly, _lodging, _unasked]:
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
	await _check_words_apart(tree, session, body, waiter)
	await _check_stack_apart(tree, hud, waiter)
	_see(tree, VIEWS[0])
	# In a fight they are gone; what is said to the player then waits for its screens to go.
	bubbles.say(waiter, ["店小二说道：客官，楼上请。"])
	map.npc_kills_player(waiter)
	if _check(session.combat_encounter_coordinator().has_active_encounter(), "a fight begins"):
		await _frames(tree, 2)
		_check(bubbles.text_of(id).is_empty(), "a fight clears them")
	session.free()
	await tree.process_frame


## Words do not cover words: with the room's text at the top and two toasts at the foot, what he says stands
## clear of them and of the status card wherever he is seen himself, by him; where he is behind one of them it
## comes out from its edge.
func _check_words_apart(tree: SceneTree, session: WorldSessionController, body: Node2D, waiter: NpcRuntimeState) -> void:
	var hud: SharedGameplayUI = session.shared_ui()
	var map: WorldMapController = session.active_map() as WorldMapController
	var bubbles: WorldSpeechBubbles = hud.speech_bubbles
	var toasts: MessageToasts = hud._presentation_layout.toasts
	var stood: Vector2 = body.global_position
	# The card at its tallest: a 目标 that leads into danger, and what to do first.
	var state: CharacterState = session.player_runtime().state
	var asked: Dictionary = state.quests.duplicate()
	state.journal["snow.newcomer/woke"] = 1
	for step: String in ["main.prologue/waiter", "main.prologue/square"]:
		state.quests[step] = 1 # TEST-ONLY: the two steps walked.
	hud.refresh_exploration()
	for _frame: int in 240: # The scroll that tells of the new step is not what is measured here.
		hud.growth_moments.take_in()
		await tree.process_frame
		if _frame > 30 and not hud.growth_moments.paper_rect().has_area():
			break
	for view: Vector2i in VIEWS:
		_see(tree, view)
		hud.refresh_exploration()
		await _frames(tree, 2)
		hud.view_overlay.show_room("饮风客栈", "字".repeat(90), 600.0)
		toasts.clear()
		for index: int in 2:
			toasts.push("字".repeat(40))
		await _frames(tree, 90)
		var words: Array[Rect2] = hud.word_rects()
		_check(words.size() == 3, "the card, the room's text and the toasts are up in %s: %s" % [view, words])
		var screen: Rect2 = tree.root.get_visible_rect()
		# A person as drawn in this view, and how near their words are to them.
		var tall: float = map.screen_position(stood).y - map.screen_position(stood, 90.0).y
		var near: float = tall
		var seen: int = 0
		var behind: int = 0
		var covered: Array[String] = []
		var lost: Array[String] = []
		for across: int in range(-9, 10):
			for down: int in range(-5, 6):
				body.global_position = stood + Vector2(across, down) * 48.0 # TEST-ONLY: only where the bubble goes
				var him := Rect2(map.screen_position(body.global_position) - Vector2(tall * 0.3, tall), Vector2(tall * 0.6, tall))
				var head := Rect2(him.position, him.size * Vector2(1.0, 0.5))
				var hidden: bool = words.any(func(rect: Rect2) -> bool: return rect.encloses(head))
				if not screen.encloses(him) or (not hidden and words.any(func(rect: Rect2) -> bool: return rect.intersects(him))):
					continue
				bubbles.forget(waiter.character_id)
				bubbles.say(waiter, ["店小二说道：这位小姑娘，进来喝几盅小店的红酒吧，这几天才从窖子里开封的哟。"])
				await _frames(tree, 2)
				var panel: PanelContainer = bubbles.panel_of(waiter.character_id)
				var rect := Rect2(panel.position, panel.size)
				var clear: bool = screen.encloses(rect) and not words.any(func(other: Rect2) -> bool: return other.intersects(rect))
				if hidden:
					behind += 1
					if not clear:
						lost.append("he behind at %s, it at %s" % [him.position.round(), rect])
					continue
				seen += 1
				if not clear or not rect.grow(near).intersects(him):
					covered.append("he at %s, it at %s" % [him.position.round(), rect])
		_check(seen >= 30 and covered.size() * 12 <= seen, "in %s, of %d places his words are covered in %d: %s" % [view, seen, covered.size(), covered.slice(0, 4)])
		_check(behind >= 3 and lost.is_empty(), "in %s, of %d places behind them his words are covered in %d: %s" % [view, behind, lost.size(), lost.slice(0, 4)])
	bubbles.forget(waiter.character_id)
	toasts.clear()
	body.global_position = stood
	state.quests.assign(asked)
	hud.refresh_exploration()


## DECISIONS「左下角的消息让开别的字」: the dialogue box lifts the messages at the bottom left; in a small
## window too they never cover the status card, nor a place's name that came out under it as the player
## arrived, nor the slip one wakes to. What had no room is read once there is, and all of it is in 消息.
func _check_stack_apart(tree: SceneTree, hud: SharedGameplayUI, waiter: NpcRuntimeState) -> void:
	var toasts: MessageToasts = hud.toasts()
	var box: WorldDialogueBox = hud.dialogue_box
	var overlay: WorldViewOverlay = hud.view_overlay
	for view: Vector2i in VIEWS:
		_see(tree, view)
		overlay.show_room("", "", 0.0)
		toasts.clear()
		await _frames(tree, 3)
		var from: int = hud.log_lines().size()
		var told: Array[String] = ["先来的" + "字".repeat(57), "后来的" + "字".repeat(57)]
		hud.append_log_lines(told)
		await _frames(tree, 60) # 1 s: neither is read yet
		_check(toasts.shown_texts() == told, "at %s: two long messages stand: %s" % [view, toasts.shown_texts().map(func(text: String) -> String: return text.left(3))])
		box.say("店小二", ["店小二说道：客官，楼上请。"], WorldDialogueBox.PAGED_ACT, waiter)
		await _frames(tree, 30)
		_check(box.is_open() and box.bust_shown(true) and toasts.lift > 0.0, "at %s: the box is open, the player's bust on it" % view)
		_check(not toasts.shown_texts().is_empty() and toasts.shown_texts().back() == told[1], "at %s: the newest message is still up: %s" % [view, toasts.shown_texts().size()])
		for wakes: bool in [false, true]:
			if wakes:
				hud.life_overlay._notice = "慢慢地你终於又有了知觉...." # TEST-ONLY: as one wakes with words to read
				hud.life_overlay._notice_remaining = 3.0
			else:
				overlay._show_banner(3.0)
			var over: Array[String] = []
			var named: int = 0
			for frame: int in 240:
				await tree.process_frame
				var stack: Rect2 = toasts.standing_rect()
				var name: Rect2 = hud.life_overlay.notice_rect() if wakes else overlay.banner_rect()
				named += 1 if name.has_area() else 0
				# One on its way out fades for a third of a second where it stood.
				if not name.has_area() or frame > 20:
					for other: Rect2 in [hud.card_rect(), name, box.panel().get_global_rect()]:
						if other.has_area() and other.intersects(stack):
							over.append("frame %d: %s over %s" % [frame, stack, other])
			var what: String = "the slip one wakes to" if wakes else "the place's name"
			_check(named > 120, "at %s: %s was up meanwhile: %d frames" % [view, what, named])
			_check(over.is_empty(), "at %s, %s up: %d frames with the messages over other words: %s" % [view, what, over.size(), over.slice(0, 3)])
		box.close()
		var read: Array[String] = []
		for frame: int in 60 * 12:
			await tree.process_frame
			for text: String in toasts.shown_texts():
				if not read.has(text):
					read.append(text)
		_check(read.has(told[0]) and read.has(told[1]), "at %s: both are up again for whoever had not read them: %s" % [view, read.map(func(text: String) -> String: return text.left(3))])
		_check(hud.log_lines().slice(from).has(told[0]) and hud.log_lines().slice(from).has(told[1]), "at %s: and in 消息" % view)
	toasts.clear()


func _pass(bubbles: WorldSpeechBubbles, seconds: float) -> void:
	var left: float = seconds
	while left > 0.0:
		bubbles._process(0.05)
		left -= 0.05


# --- every line there is -------------------------------------------------------------------


## Every line there is, in each language: its pages have at most PAGE_ROWS rows, lose no word and
## stand up as long as they take to read; and every chat line's bubble fits the small view.
func _check_every_line(tree: SceneTree) -> void:
	TestFeel.use()
	var session: WorldSessionController = await Chapter2.new()._session(tree)
	TestFeel.use()
	var box: WorldDialogueBox = session.shared_ui().dialogue_box
	var bubbles: WorldSpeechBubbles = session.shared_ui().speech_bubbles
	var lines: Array[String] = _told_lines()
	var chats: Array[String] = _chat_lines()
	_check(lines.size() > 4000 and chats.size() > 300, "the content's lines: %d told, %d chat" % [lines.size(), chats.size()])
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
				# One short line stands on a page of its own in any view: not measured.
				var short: bool = FeelDefinition.wide_characters(shown) <= SHORT and not shown.strip_edges().contains("\n")
				var parts: Array[String] = [shown]
				if not short:
					parts = box._parts(shown)
				if _bare("".join(parts)) != _bare(shown):
					lost.append(shown.left(40))
				for part: String in parts:
					if part.is_empty() or (not short and box._rows(part) > WorldDialogueBox.PAGE_ROWS):
						over.append(part.left(40))
					var read: String = WorldDialogueBox._read_language(part)
					var needed: float = WorldDialogueBox._read_length(part) * float(_per_character(feel, read))
					if feel.dialogue_read_seconds(WorldDialogueBox._read_length(part), read) + 0.001 < needed:
						hurried.append(part.left(40))
			_check(box._rows("字".repeat(SHORT)) <= WorldDialogueBox.PAGE_ROWS, "%s at %s: %d characters take one page" % [language, view, SHORT])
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


## DECISIONS「绝招和疗伤说明白」: what a special move says when pointed at in a fight is there whole in the
## small window, in every language: in lines, no word lost, and not so many of them that over the orders' row
## they would hide the whole fight.
func _check_hovers(tree: SceneTree) -> void:
	var button := BattleActionPanel.OrderButton.new()
	button.theme = GameTheme.shared()
	tree.root.add_child(button)
	var battle := BattleActionPresentationCatalog.new()
	var service := LocalizationService.new()
	for language: String in LANGUAGES:
		service.apply(language)
		var cut: Array[String] = []
		for function_id: StringName in SpecialFunctions.PERFORMS:
			var said: String = battle.tooltip_for(CombatPerformTacticalPolicy.action_id_for(function_id))
			var hover: Label = button._make_custom_tooltip(said) as Label
			button.add_child(hover)
			var size: Vector2 = hover.get_combined_minimum_size()
			if said.is_empty() or size.x > FocusTip.HOVER_WIDTH + 1.0 or size.y > VIEWS[1].y * 0.6 or _bare(hover.text) != _bare(said):
				cut.append("%s %s %s" % [function_id, size, hover.text])
			hover.free()
		_check(cut.is_empty(), "%s: every move's words whole on the screen: %s" % [language, cut.slice(0, 2)])
	service.apply("zh_CN")
	service.release()
	button.free()


func _per_character(feel: FeelDefinition, language: String) -> float:
	return (feel.dialogue_read_seconds(30, language) - feel.dialogue_read_seconds(20, language)) / 10.0


func _bare(text: String) -> String:
	return text.replace("\n", "").replace(" ", "").replace("　", "").replace(KoreanText.WORD_JOINER, "")


## Every line somebody may say or do (NpcLine), wherever the content keeps it: what a person greets
## with, answers, tells and makes, the acts of rooms, things, traps and winds, what a way out says.
func _told_lines() -> Array[String]:
	var lines: Dictionary[String, bool] = {}
	var seen: Dictionary[int, bool] = {}
	var catalog: ContentCatalog = GameContent.catalog()
	_lines_in([catalog.npcs(), catalog.items(), catalog.hazards()], lines, seen)
	for map: MapDefinition in catalog.maps():
		_lines_in([catalog.services_for_map(map.map_id), catalog.wind_for_map(map.map_id)], lines, seen)
	return lines.keys()


func _lines_in(value: Variant, lines: Dictionary[String, bool], seen: Dictionary[int, bool]) -> void:
	if value is NpcLine:
		lines[(value as NpcLine).text] = true
	elif value is Array:
		for each: Variant in value:
			if each is Object or each is Array or each is Dictionary:
				_lines_in(each, lines, seen)
	elif value is Dictionary:
		_lines_in((value as Dictionary).values(), lines, seen)
	elif value is RefCounted and not value is Resource and not seen.has((value as RefCounted).get_instance_id()):
		seen[(value as RefCounted).get_instance_id()] = true
		for property: Dictionary in (value as RefCounted).get_property_list():
			if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and property.type in [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY]:
				_lines_in((value as RefCounted).get(property.name), lines, seen)


## Nothing is said under another's name: a line that opens with who says it (「樵夫说道：…」) is told by
## them or by nobody; and what the player says (你朗声道：…, 「知道了。」), told while somebody's name stands on
## the box, is shown whole in every language, not as that person's words.
func _check_who_says_it() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var people: Dictionary[String, bool] = {}
	for npc: NpcDefinition in catalog.npcs():
		people[npc.display_name] = true
	var told: Array[Array] = _lines_with_who()
	_check(told.size() > 2500, "lines told in acts: %d" % told.size())
	var opens := RegEx.create_from_string("^(.{1,12}?)[说喝问答笑叹骂叫喊]?道：")
	var misnamed: Array[String] = []
	var own: Array[Array] = []
	for entry: Array in told:
		var definition: NpcDefinition = null if (entry[0] as StringName).is_empty() else catalog.npc(entry[0])
		var line: NpcLine = entry[1]
		if definition == null or not line.as_written:
			continue
		var text: String = line.text.strip_edges()
		var found: RegExMatch = opens.search(text)
		if found != null and people.has(found.get_string(1)) and found.get_string(1) != definition.display_name:
			misnamed.append("%s, under %s: %s" % [entry[2], definition.display_name, text.left(30)])
		if text.begins_with("你") or text.begins_with("「"):
			own.append([definition.display_name, line, entry[2]])
	_check(misnamed.is_empty(), "said under another's name: %s" % [misnamed.slice(0, 4)])
	_check(own.size() > 20, "lines of the player's own beside somebody: %d" % own.size())
	var service := LocalizationService.new()
	for language: String in ["zh_CN", "zh_Hant", "en", "ja", "ko", "ru", "es_ES", "es_419", "pt_BR"]:
		service.apply(language)
		var lent: Array[String] = []
		for entry: Array in own:
			var shown: String = (entry[1] as NpcLine).colored(entry[0], "").text
			if WorldSpeechBubbles.bubble_text(shown, TranslationServer.translate(entry[0])) != WorldSpeechBubbles.whole(shown):
				lent.append("%s, %s: %s" % [entry[2], entry[0], shown.left(40)])
		_check(lent.is_empty(), "%s: the player's words as another's: %s" % [language, lent.slice(0, 4)])
	service.apply("zh_CN")
	service.release()


## Every line of an act with who tells it as it runs (&"" nobody) and where: [npc id, NpcLine, where].
func _lines_with_who() -> Array[Array]:
	var told: Array[Array] = []
	var catalog: ContentCatalog = GameContent.catalog()
	for npc: NpcDefinition in catalog.npcs():
		var id: StringName = NpcDefinition.unnamed_id(npc.definition_id)
		if npc.hooks() != null:
			for call: NpcHooks.Call in npc.hooks().calls:
				_told_by(call.act.steps, id, id, told)
			for offer: Variant in npc.hooks().offers:
				_told_by(offer.act.steps, id, id, told)
		for act: ScriptedAct in npc.talk().greeting_choices():
			_told_by(act.steps, id, id, told)
	for map: MapDefinition in catalog.maps():
		for service: ServiceDefinition in catalog.services_for_map(map.map_id):
			if service.act != null:
				for act: ScriptedAct in service.act.acts:
					_told_by(act.steps, &"", service.service_id, told)
	return told


func _told_by(steps: Array[ScriptedAct.Step], who: StringName, where: StringName, told: Array[Array]) -> void:
	var speaker: StringName = who
	for step: ScriptedAct.Step in steps:
		if step.kind in [ScriptedAct.Kind.BY, ScriptedAct.Kind.COMES]:
			speaker = step.npc_id
		if step.kind == ScriptedAct.Kind.LINE:
			told.append([speaker, step.line, where])
		for line: NpcLine in step.lines + step.bare_lines + step.own_lines:
			told.append([speaker, line, where])
		for option: ScriptedAct.Option in step.options:
			_told_by(option.steps, speaker, where, told)
		_told_by(step.when_true, speaker, where, told)
		_told_by(step.when_false, speaker, where, told)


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
		await _thought_better(tree, hud, index)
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


## An answer that asks to be sure, and 取消: the question is back where it was, in the box if it was there.
func _thought_better(tree: SceneTree, hud: SharedGameplayUI, index: int) -> void:
	var boxed: bool = hud.dialogue_box.hosting()
	var words: String = hud.confirm_prompt.message.text
	hud.confirm_prompt.choice_buttons[index].pressed.emit()
	await tree.process_frame
	if not hud.is_asking() or not hud.confirm_prompt.confirm_button.visible:
		_check(false, "no question to be sure of the answer to 「%s」" % words.left(20))
		return
	hud.confirm_prompt.cancel_button.pressed.emit()
	await tree.process_frame
	_check(hud.is_asking() and hud.confirm_prompt.message.text == words and hud.dialogue_box.hosting() == boxed, "取消: 「%s」 asked again where it was (in the box: %s, now %s)" % [words.left(20), boxed, hud.dialogue_box.hosting()])


## A night at the inn of 京师: he takes the silver and lights the way, then what is heard in the night, then the
## sleep and the morning, in that order.
func _lodging(tree: SceneTree) -> void:
	TestFeel.restore()
	TestDay.use()
	var suite := Doors.new()
	var session: WorldSessionController = await suite._session(tree)
	Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.SILVER, 5, &"000-test-inn") # TEST-ONLY
	session.wait_until_phase([&"night"])
	var inn: WorldMapController = await suite._enter(tree, session, &"city.inn", &"city.inn.entry")
	var hud: SharedGameplayUI = session.shared_ui()
	TestFeel.use()
	var act: ActService = inn.service(&"city.westdoor2.lodge") as ActService
	inn.place_player(&"city.inn", MapPlaces.service_spot(inn, &"city.westdoor2.lodge"))
	await suite._settle(tree)
	act.interact()
	await suite._settle(tree)
	# What he says first is read, up to his question.
	for page: int in 10:
		if hud.is_asking() or not hud.dialogue_box.is_open():
			break
		hud.dialogue_box.finish_typing()
		hud.dialogue_box.advance()
		await suite._settle(tree)
	var index: int = suite._index(hud, "「住。」")
	if _check(index >= 0, "he asks: %s" % [hud.log_lines().slice(-2)]):
		hud.confirm_prompt.choice_buttons[index].pressed.emit()
		await suite._settle(tree)
		var box: WorldDialogueBox = hud.dialogue_box
		var pages: Array[String] = []
		var plates: Array[String] = []
		for page: int in 20:
			if not box.is_open():
				break
			box.finish_typing()
			plates.append(box.speaker())
			pages.append(box.line())
			box.advance()
		var led: int = pages.find_custom(func(page: String) -> bool: return page.contains("领上了楼"))
		var slept: int = pages.find_custom(func(page: String) -> bool: return page.contains("睡到了天亮"))
		var woke: int = pages.find_custom(func(page: String) -> bool: return page.contains("洗脸水"))
		_check(led == 0 and slept == 2 and woke == 3 and plates[1].is_empty(), "up the stairs, the night's talk (nobody's plate over it), the sleep, the morning: %s, %s" % [pages.map(func(page: String) -> String: return page.left(12)), plates])
		_check(session.day_phase_id() == &"dawn", "and it is morning")
	session.free()
	TestDay.turn_off()
	await tree.process_frame


## The arrows of the 夹道, in English, where their words are more than a glance: they fly while the player
## walks on, and are said in 消息, the world not stopped for them.
func _unasked(tree: SceneTree) -> void:
	TestFeel.restore()
	var suite := Chapter2.new()
	var session: WorldSessionController = await suite._session(tree)
	session.player_runtime().state.vitality = CharacterResourceState.new(5000, 5000, 5000) # TEST-ONLY: stands a volley
	var castle: WorldMapController = MapPlaces.enter(session, &"chuenyu.west_castle", &"chuenyu.west_castle.wall_arrival")
	await suite._settle(tree)
	castle.place_player(&"chuenyu.trap_castle", MapPlaces.spot(castle, &"chuenyu.trap_castle", MapPlaces.zone_centre(castle, &"chuenyu.trap_castle")))
	await suite._settle(tree)
	TestFeel.use()
	var service := LocalizationService.new()
	service.apply("en")
	var hud: SharedGameplayUI = session.shared_ui()
	var told: Array[String] = []
	for step: ScriptedAct.Step in GameContent.catalog().hazard_in(&"chuenyu.trap_castle").act.steps:
		if step.kind == ScriptedAct.Kind.LINE:
			told.append(NpcTalk.line(step.line.text))
	_check(told.size() == 2 and TestFeel.production.reads_in_box(told), "more than a glance: %s" % [told])
	session.advance_room_hazards(15.1)
	await _frames(tree, 3)
	_check(session.player_runtime().state.vitality.current < 5000 and hud.log_lines().slice(-4).has(ShownText.of(told[1])), "the arrows fly, and are told: %s" % [hud.log_lines().slice(-2)])
	_check(not hud.dialogue_box.is_open() and not session.world_time_held(), "and the world goes on")
	service.apply("zh_CN")
	service.release()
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
	# What stands on the pages with no name over them, for who says a line told there.
	var nameless: String = ""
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
		if box.speaker().is_empty():
			nameless += _bare(box.line())
		pages += 1
		box.advance()
	_see(tree, VIEWS[0])
	await tree.process_frame
	_check(cut.is_empty(), "%s: every page whole on the screen: %s" % [label, cut.slice(0, 3)])
	var missed: Array[String] = []
	var whose: Array[String] = []
	var told: int = 0
	var at: int = 0
	for entry: MessageLedger.Entry in hud.combat_log.entries.slice(from):
		if entry.tag != "交谈":
			continue
		told += 1
		# Without who says it: the box's name plate says that. A long line's pages stand in a row.
		var said: String = _bare(entry.line)
		var whole: String = said
		var colon: int = said.find("道：")
		if colon >= 0 and colon <= WorldSpeechBubbles.SPEECH_MARK_REACH:
			said = said.substr(colon + 2)
		var found: int = read.replace("|", "").find(said, at)
		if found < 0:
			missed.append(said.left(30))
		else:
			at = found
		if nameless.contains(said) and not nameless.contains(whole):
			whose.append(whole.left(30))
	_check(missed.is_empty(), "%s: all of it read, in order: missed %s" % [label, missed])
	_check(whose.is_empty(), "%s: with no name over it a page says who speaks: %s" % [label, whose])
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
