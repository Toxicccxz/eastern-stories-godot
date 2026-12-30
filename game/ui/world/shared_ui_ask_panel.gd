class_name SharedUiAskPanel
extends RefCounted
## The 打听 panel (ask.c): the topics, the answer, 接话 beside the NPC and its own
## commands (跪下受戒). Code moved from SharedGameplayUI as it was; the HUD is `_ui`.

# TRANSLATORS: asked before 跪下受戒 (daemon/class/bonze/master.c do_kneel()): {npc} the master, {prefixes} the characters a 法名 begins with (空明圆净虚悟方渡慧法), {first} the first character of the player's name, {example} one 法名 it could make.
const ORDINATION_WARNING: String = "跪下受戒就是剃度出家：{npc}会剃去你的头发，你从此是僧人。\n你的名字会改成法名：「{prefixes}」中随机一字，加上你名字的第一个字「{first}」（例如「{example}」），原来的名字从此不再使用。\n确定要跪下受戒吗？"

## Asked from the interaction popup, the topics and the answer stay on its paper
## (DECISIONS「交互窗口」); false: the popup closes and the dialogue box holds them, as
## DECISIONS「对话框」 first had it.
const ON_PAPER: bool = true
## On paper the answer shows this many lines at most; a longer one scrolls in its place.
const ANSWER_LINES: int = 4


## The 打听 panel. On the popup's paper its answer stands at the paper's foot (page_foot), so
## the topic asked (the focus) and the answer both stay in view however long the list
## (DECISIONS「手柄焦点区」); off it, under the topics as before.
class AskPage extends VBoxContainer:
	var answer: AnswerScroll
	var on_paper: bool = false

	func page_foot() -> Control:
		return answer if on_paper else null

	## Back from the paper's foot (it comes last): its place before 告辞 again.
	func hosted_in_popup(hosted: bool) -> void:
		if not hosted and answer != null and answer.get_parent() == self:
			move_child(answer, maxi(get_child_count() - 2, 0))


## The answer in its own scroll: as tall as it is, on paper `lines` lines at most (0: no
## cap); the right stick scrolls a longer one (PadSupport.SCROLL_GROUP).
class AnswerScroll extends Container:
	var scroll: ScrollContainer
	var box: Control
	var text: DialogueText
	var lines: int = 0

	func _init(answer_box: Control, answer_text: DialogueText) -> void:
		name = "AnswerScroll"
		box = answer_box
		text = answer_text
		scroll = ScrollContainer.new()
		scroll.name = "Scroll"
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.focus_mode = Control.FOCUS_NONE
		scroll.add_to_group(PadSupport.SCROLL_GROUP)
		# Its bar as the paper's own (it only scrolls on paper).
		GameTheme.tint_scroll(scroll, Color(UiPalette.PAPER_SIDE, 0.25), UiPalette.SEPIA)
		var groove := StyleBoxFlat.new()
		groove.bg_color = Color(UiPalette.PAPER_SIDE, 0.25)
		groove.content_margin_left = 3.0
		groove.content_margin_right = 2.0
		scroll.get_v_scroll_bar().add_theme_stylebox_override("scroll", groove)
		add_child(scroll)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(box)
		box.minimum_size_changed.connect(update_minimum_size)

	func _get_minimum_size() -> Vector2:
		var tall: float = box.get_combined_minimum_size().y
		if lines > 0 and text.line_count() > lines:
			tall += text.height_of_rows(lines) - text.get_combined_minimum_size().y
		return Vector2(0.0, tall)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_SORT_CHILDREN:
			fit_child_in_rect(scroll, Rect2(Vector2.ZERO, size))


## What an answer stands in: a red bar at its left (打听's answer, a teacher's reply on 请教).
static func answer_bar() -> StyleBoxFlat:
	var bar := StyleBoxFlat.new()
	bar.draw_center = false
	bar.border_color = UiPalette.LACQUER
	bar.border_width_left = 3
	bar.content_margin_left = 12
	return bar


var _ui: SharedGameplayUI
var _ask_panel: VBoxContainer
var _ask_heading: Label
## Out of the dialogue box (the frame has its own 关闭).
var _ask_leave: Button
var _ask_topics: HFlowContainer
var _ask_relay: HFlowContainer
## The NPC's own commands the player can use beside it now (跪下受戒).
var _ask_verbs: HFlowContainer
var _ask_answer: DialogueText
## The answer's place: a red bar at its left (on paper it is written out at the paper's foot).
var _ask_answer_box: PanelContainer
var _ask_answer_scroll: AnswerScroll
## The topics are on the popup's paper (DECISIONS「交互窗口」): lines in two columns, ink
## for how each stands, the answer written at the paper's foot.
var _on_paper: bool = false
## The topics are on the dialogue box's scroll: strokes, their letters in the same inks.
var _boxed: bool = false
var _writing: Tween

# The HUD's authorities, read as SharedGameplayUI reads them.
var _session: WorldSessionController:
	get: return _ui._session
var _presentation_layout: SharedGameplayLayout:
	get: return _ui._presentation_layout
var _player: WorldPlayerRuntimeState:
	get: return _ui._player


func _init(ui: SharedGameplayUI) -> void:
	_ui = ui


## ask.c without a topic: "你可以打听这些事情：" and the list; each topic asks, and
## the answer shows under the list (on the popup's paper at its foot; and in the log).
func open_ask() -> void:
	var map := _session.active_map() as WorldMapController
	if map == null or not _session.portable_inventory_available() or not map.can_ask_selected():
		return
	if _ask_panel == null:
		_ask_panel = AskPage.new()
		_ask_panel.name = "AskPanel"
		_ask_panel.add_theme_constant_override("separation", 10)
		_ask_heading = Label.new()
		_ask_heading.text = "你可以打听这些事情："
		_ask_panel.add_child(_ask_heading)
		_ask_topics = HFlowContainer.new()
		_ask_topics.name = "Topics"
		_ask_topics.add_theme_constant_override("h_separation", 8)
		_ask_topics.add_theme_constant_override("v_separation", 8)
		_ask_panel.add_child(_ask_topics)
		# say.c beside the NPC for what its relay_say() answers (owner: a 接话 button).
		_ask_relay = HFlowContainer.new()
		_ask_relay.name = "Relay"
		_ask_relay.add_theme_constant_override("h_separation", 8)
		_ask_relay.add_theme_constant_override("v_separation", 8)
		_ask_panel.add_child(_ask_relay)
		_ask_verbs = HFlowContainer.new()
		_ask_verbs.name = "Verbs"
		_ask_verbs.add_theme_constant_override("h_separation", 8)
		_ask_verbs.add_theme_constant_override("v_separation", 8)
		_ask_panel.add_child(_ask_verbs)
		_ask_answer_box = PanelContainer.new()
		_ask_answer_box.name = "AnswerBox"
		_ask_answer_box.add_theme_stylebox_override("panel", answer_bar())
		_ask_answer = DialogueText.new()
		_ask_answer.name = "Answer"
		_ask_answer.font_size = GameTheme.text_size(WorldDialogueBox.TEXT_SIZE)
		_ask_answer.color = WorldDialogueBox.TEXT_COLOR
		_ask_answer.key_color = WorldDialogueBox.KEY_COLOR
		_ask_answer.flare = WorldDialogueBox.KEY_FLARE
		_ask_answer.halo = WorldDialogueBox.KEY_HALO
		_ask_answer_box.add_child(_ask_answer)
		_ask_answer_scroll = AnswerScroll.new(_ask_answer_box, _ask_answer)
		_ask_panel.add_child(_ask_answer_scroll)
		(_ask_panel as AskPage).answer = _ask_answer_scroll
		_ask_leave = Button.new()
		_ask_leave.name = "Leave"
		# TRANSLATORS: leaves the conversation in the dialogue box.
		_ask_leave.text = "告辞"
		_ask_leave.theme_type_variation = &"QuietButton"
		_ask_leave.custom_minimum_size = Vector2(80, 40)
		_ask_leave.size_flags_horizontal = Control.SIZE_SHRINK_END
		_ask_leave.pressed.connect(func() -> void: _ui.dialogue_box.close())
		InputGlyphs.decorate(_ask_leave, &"ui_cancel")
		_ask_panel.add_child(_ask_leave)
		_ask_panel.hide()
		_presentation_layout.holding.add_child(_ask_panel)
	for child: Node in _ask_topics.get_children():
		child.queue_free()
	# In the popup the conversation stays on its paper (DECISIONS「交互窗口」); elsewhere it is
	# the dialogue box's (DECISIONS「对话框」).
	_on_paper = ON_PAPER and _ui.interaction_open()
	_boxed = GameContent.catalog().pacing().feel.shows_dialogue_box() and not _on_paper
	(_ask_panel as AskPage).on_paper = _on_paper
	_ask_answer_scroll.lines = ANSWER_LINES if _on_paper else 0
	# On paper the topics are a list's lines, close under one another (the panel layout would
	# space a flow's rows by itself otherwise).
	if _on_paper:
		_ask_topics.set_meta(&"own_separation", true)
	elif _ask_topics.has_meta(&"own_separation"):
		_ask_topics.remove_meta(&"own_separation")
	_ask_topics.add_theme_constant_override("h_separation", 12 if _on_paper else 8)
	_ask_topics.add_theme_constant_override("v_separation", 0 if _on_paper else 8)
	# DECISIONS「打听话题」: only topics it answers in its own words; those that lead somewhere
	# first, in gold; those heard already last, dimmed (still asked).
	for row: Array in map.shown_topics_selected():
		var topic: String = row[0]
		var button := Button.new()
		button.name = "Topic"
		button.text = ShownText.label(ShownText.topic(topic))
		# In the shown language already: Japanese 娘, a daughter, is also the source of 母親.
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.set_meta(&"topic", topic)
		button.theme_type_variation = &"RowButton" if _on_paper else &"ChipButton"
		button.custom_minimum_size = Vector2(190, 34) if _on_paper else Vector2(80, 40)
		if _on_paper:
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.pressed.connect(_ask_topic.bind(topic))
		_style_topic(button, row[1], _on_paper or _boxed)
		_ask_topics.add_child(button)
	for child: Node in _ask_relay.get_children():
		child.queue_free()
	for phrase: String in map.relay_phrases_selected():
		var say := Button.new()
		say.name = "Relay"
		# TRANSLATORS: say a line beside the NPC that it answers ({line}: 必有妖孽).
		say.text = tr("接话：{line}").format({"line": tr(phrase)})
		say.set_meta(&"phrase", phrase)
		say.theme_type_variation = &"ChipButton"
		say.custom_minimum_size = Vector2(80, 40)
		say.pressed.connect(_say_beside.bind(phrase))
		_ask_relay.add_child(say)
	_ask_relay.visible = not map.relay_phrases_selected().is_empty()
	_refresh_ask_verbs(map)
	_ask_answer.text = ""
	_ask_heading.visible = not _boxed and not _on_paper
	_show_answer(false)
	_ask_leave.visible = _boxed
	if _boxed:
		# Out of the popup: the box is the conversation (DECISIONS「对话框」).
		_presentation_layout.close_frame(false)
		_ui.dialogue_box.host(tr(_ui.selection.selected_target.definition().display_name), _ask_panel, _ui.selection.selected_target)
		# The topics' prompt is the player's turn, not the NPC's words.
		_ui.dialogue_box.answer_as_written([tr("你可以打听这些事情：")])
		FocusNav.give(FocusNav.first_focusable(_ask_panel, true))
		return
	_ui.message_log.open_panel_with_lines(tr("打听 · %s") % tr(_ui.selection.selected_target.definition().display_name), _ask_panel, _ui.selection.selected_npc_askable)
	_presentation_layout.refresh_rows()


## 战斗拍数 D: 打听 opened straight on `topic` (请教打法 on a school's guide): the conversation
## as open_ask() makes it, the topic asked at once.
func open_ask_topic(topic: String) -> void:
	open_ask()
	var map := _session.active_map() as WorldMapController
	# Asked at once, over the topics' prompt still typing out (no confirm: a guide's topic).
	if _shown() and map != null and map.ask_topics_selected().has(topic):
		_ask_now(topic)


## The language changed with the panel open (Settings, the world paused): its topics, the
## speaker and the prompt read again in the new language; nothing is asked again.
func relabel() -> void:
	if not _shown():
		return
	for button: Node in _ask_topics.get_children():
		if button.has_meta(&"topic"):
			(button as Button).text = ShownText.label(ShownText.topic(String(button.get_meta(&"topic"))))
	for say: Node in _ask_relay.get_children():
		if say.has_meta(&"phrase"):
			(say as Button).text = tr("接话：{line}").format({"line": tr(String(say.get_meta(&"phrase")))})
	var target: NpcRuntimeState = _ui.selection.selected_target
	if _ui.dialogue_box.hosted() == _ask_panel and target != null:
		_ui.dialogue_box.host(tr(target.definition().display_name), _ask_panel, target)
		_ui.dialogue_box.answer_as_written([tr("你可以打听这些事情：")])


## A topic chip as its standing shows it: LEADS gold, LORE a quiet brown (seen, never louder than
## the gold), SPENT muted, FRESH as the theme has it.
## On paper the same in ink: LEADS a seal's red, LORE a dark brown, SPENT sepia.
static func _style_topic(button: Button, standing: NpcInquiry.Standing, on_paper: bool = false) -> void:
	button.set_meta(&"standing", standing)
	for state: StringName in [&"font_color", &"font_hover_color", &"font_focus_color"]:
		button.remove_theme_color_override(state)
		match standing:
			NpcInquiry.Standing.LEADS:
				button.add_theme_color_override(state, UiPalette.LACQUER if on_paper else UiPalette.GOLD)
			NpcInquiry.Standing.LORE:
				button.add_theme_color_override(state, UiPalette.INK_LORE if on_paper else UiPalette.LORE)
			NpcInquiry.Standing.SPENT:
				button.add_theme_color_override(state, UiPalette.SEPIA if on_paper else UiPalette.MUTED)


## After an answer the chips stay where they are (the one pressed keeps its place under the
## cursor); each shows how it stands now. The order is made again on the next 打听.
func _restyle_topics(map: WorldMapController) -> void:
	var npc: NpcRuntimeState = map.selected_npc()
	if npc == null or _ask_topics == null:
		return
	for child: Node in _ask_topics.get_children():
		if child.has_meta(&"topic") and not child.is_queued_for_deletion():
			_style_topic(child as Button, map.selection.topic_standing(npc, String(child.get_meta(&"topic"))), _on_paper or _boxed)


## How the shown topics stand, as [topic, NpcInquiry.Standing] (tests and the walk).
func ask_topic_standings() -> Array[Array]:
	var result: Array[Array] = []
	if _ask_topics != null and _shown():
		for child: Node in _ask_topics.get_children():
			if child.has_meta(&"topic") and not child.is_queued_for_deletion():
				result.append([String(child.get_meta(&"topic")), child.get_meta(&"standing")])
	return result


## The 打听 panel shows (in the dialogue box, or the shared frame).
func _shown() -> bool:
	return _ask_panel != null and (_presentation_layout._content == _ask_panel or _ui.dialogue_box.hosted() == _ask_panel)


## The 打听 panel while it shows (in the dialogue box or on the popup's paper), else null.
func shown_panel() -> Control:
	return _ask_panel if _shown() else null


func ask_topics_shown() -> Array[String]:
	var result: Array[String] = []
	if _ask_topics != null and _shown():
		for child: Node in _ask_topics.get_children():
			if not child.is_queued_for_deletion():
				result.append((child as Button).text)
	return result


func ask_answer_text() -> String:
	return "" if _ask_answer == null else _ask_answer.text


## A clue on the current sheet, even while the words are still appearing.
func has_lit_answer() -> bool:
	return _on_paper and _shown() and _ask_answer.is_visible_in_tree() and not _ask_answer.spans.is_empty()


func answer_rect() -> Rect2:
	return _ask_answer_scroll.scroll.get_global_rect() if has_lit_answer() else Rect2()


## Teach a word only once it can actually be read. A long answer may need scrolling first.
func lit_rect() -> Rect2:
	if not has_lit_answer() or (_ask_answer.visible_characters >= 0 and _ask_answer.visible_characters < _ask_answer.text.length()):
		return Rect2()
	var window: Rect2 = answer_rect()
	for index: int in _ask_answer.spans.size():
		var word: Rect2 = _ask_answer.span_rect(index)
		if word.has_area() and window.encloses(word):
			return word
	return Rect2()


func _ask_topic(topic: String) -> void:
	var map := _session.active_map() as WorldMapController
	# The first press while an answer types out finishes it, as on any page.
	if map == null or _ui.dialogue_box.finish_typing():
		return
	# An ask that turns the NPC on the player (guard.c's 刘老三) is confirmed first
	# (DECISIONS「Ask before an important or deadly choice」).
	var npc: NpcRuntimeState = map.selected_npc()
	var confirm: String = "" if npc == null else npc.definition().talk().ask_confirm(topic)
	# 番坊 D: a question with conditions (confirm_marks / confirm_lacks) is asked only of one it is for.
	if not confirm.is_empty() and map.player_runtime() != null and not npc.definition().talk().confirm_applies(topic, map.player_runtime().state.marks, map.player_runtime().state.family.family_id, map.acts.facts().carried):
		confirm = ""
	if not confirm.is_empty():
		# What the ask closes for good for this player comes under the question (`confirm_warns`).
		var question: String = tr(confirm)
		for warning: String in npc.definition().talk().confirm_warnings(topic, _session.quest_condition_test()):
			question += "\n" + tr(warning)
		# TRANSLATORS: the confirm's choice for asking an NPC a topic it may turn on the player for.
		# On paper the question takes the page: either way the topics come back after it.
		_ui.questions.ask_first(question, tr("问"), _ask_now.bind(topic), map.can_ask_selected, _back_to_paper if _on_paper else Callable(), ShownText.topic(topic))
		return
	_ask_now(topic)


## The topics on the popup's paper again, after a question that took their page.
func _back_to_paper() -> void:
	if _on_paper and not _shown() and _ui.interaction_open():
		open_ask()


func _ask_now(topic: String) -> void:
	var map := _session.active_map() as WorldMapController
	if map != null:
		# Asked after a confirm on paper: the answer is written where any other is.
		_back_to_paper()
		var waiting: Dictionary[String, float] = map.npc_life.npc_ambience().snapshot()
		var lines: Array[String] = map.ask_selected(topic)
		# On paper the answer alone (ask.c's 你向…打听 is what was just pressed), written out.
		_write_out(lines)
		_restyle_topics(map)
		_refresh_ask_verbs(map)
		_presentation_layout.refresh_rows()
		_answered(map, waiting, lines)


## The kneel command of a master whose 剃度 the player asked for (daemon/class/bonze/master.c).
func _refresh_ask_verbs(map: WorldMapController) -> void:
	for child: Node in _ask_verbs.get_children():
		child.queue_free()
	if map.ordination_selected() != null:
		var kneel := Button.new()
		kneel.name = "Kneel"
		kneel.text = tr(NpcOrdination.LABEL)
		kneel.theme_type_variation = &"PrimaryButton"
		kneel.custom_minimum_size = Vector2(80, 40)
		kneel.pressed.connect(_kneel)
		_ask_verbs.add_child(kneel)
	_ask_verbs.visible = map.ordination_selected() != null


## The NPC commands the open 打听 panel offers (as shown).
func ask_verbs_shown() -> Array[String]:
	var result: Array[String] = []
	if _ask_verbs != null and _shown():
		for child: Node in _ask_verbs.get_children():
			if not child.is_queued_for_deletion():
				result.append((child as Button).text)
	return result


## kneel (do_kneel()), asked first: the player's name becomes a 法名 for good (owner).
## 取消 goes back to the 打听 panel.
func _kneel() -> void:
	var map := _session.active_map() as WorldMapController
	var ordination: NpcOrdination = null if map == null else map.ordination_selected()
	if ordination == null:
		# The master was knocked out (or the like) while the panel stood open: the button goes.
		if map != null and _shown():
			_refresh_ask_verbs(map)
		return
	var first: String = _player.facts.display_name.substr(0, 1)
	var text: String = tr(ORDINATION_WARNING).format({
		"npc": tr(_ui.selection.selected_target.definition().display_name), "prefixes": "".join(ordination.prefixes),
		"first": first, "example": ordination.prefixes[0] + first,
	})
	var kneel: Callable = func() -> void:
		_ui.dialogue_box.close()
		map.kneel_selected()
	_ui.questions.ask_first(text, "确定受戒", kneel, func() -> bool: return map.ordination_selected() != null, open_ask)


func _say_beside(phrase: String) -> void:
	var map := _session.active_map() as WorldMapController
	if map != null and not _ui.dialogue_box.finish_typing():
		var waiting: Dictionary[String, float] = map.npc_life.npc_ambience().snapshot()
		var lines: Array[String] = map.say_beside_selected(phrase)
		_write_out(lines)
		_answered(map, waiting, lines)


## The answer: in the dialogue box over the topics, or under them in the frame. World time
## stands still in both: an answer that starts something an NPC goes on with later (大队长's
## story told line by line, a call_out of its own) lets it run (owner Q2, 2026-10-17). The box
## reads the answer out and closes; the popup closes and the answer shows as toasts.
func _answered(map: WorldMapController, waiting: Dictionary[String, float], lines: Array[String]) -> void:
	var started: bool = map.npc_life.npc_ambience().started_since(waiting)
	if _ui.dialogue_box.hosted() == _ask_panel:
		# ask.c's 你向…打听 and say.c's 你说道 are what the player just pressed: the box starts
		# at the answer. With none, that line is all there is, as it stands.
		var answer: Array[String] = lines.slice(1)
		if answer.is_empty():
			_ui.dialogue_box.answer_as_written(lines)
		# Someone who has left (陈显祖's 走吧) is not asked on: the farewell is read and the box goes.
		elif started or not _ui.selection.selected_npc_askable():
			var asked: NpcRuntimeState = map.selected_npc()
			_ui.dialogue_box.tell(_ui.dialogue_box.speaker(), answer, &"" if asked == null else asked.character_id)
		else:
			_ui.dialogue_box.answer(answer)
		return
	if not _ui.interaction_open() or (not started and _ui.selection.selected_npc_askable()):
		return
	# An answer that starts something (a story told on, the one asked walking off) is not for
	# the paper: the popup closes and the box reads it, as it reads what follows.
	var asked: NpcRuntimeState = map.selected_npc()
	_presentation_layout.close_frame()
	if asked != null and GameContent.catalog().pacing().feel.shows_dialogue_box():
		_ui.dialogue_box.say(tr(asked.definition().display_name), lines.slice(1) if lines.size() > 1 else lines, asked.character_id, asked)
		return
	for line: String in lines:
		_presentation_layout.toasts.push(line.replace("\n", " "))


## The answer shown or put away. On paper it stands at the paper's foot, from its first line;
## the page over it grows shorter by it, the line asked (the focus) kept in view.
func _show_answer(shown: bool) -> void:
	_ask_answer_box.visible = shown
	_ask_answer_scroll.visible = shown
	_ask_answer_scroll.scroll.scroll_vertical = 0
	var asked: Control = _ask_panel.get_viewport().gui_get_focus_owner() if _ask_panel.is_inside_tree() else null
	if shown and _on_paper and asked != null and _ask_panel.is_ancestor_of(asked):
		_ui.interaction_panel.reveal(asked)


## The answer comes letter by letter, as a hand writes it (DECISIONS「交互窗口」).
func _write_out(lines: Array[String]) -> void:
	if _writing != null and _writing.is_valid():
		_writing.kill()
	if _on_paper:
		_ask_answer.write_answer(lines.slice(1) if lines.size() > 1 else lines, _ui.key_terms())
	else:
		_ask_answer.text = "\n".join(lines)
	_show_answer(not _ask_answer.text.is_empty() and _ui.dialogue_box.hosted() != _ask_panel)
	_ask_answer.visible_characters = -1
	if not _on_paper or _ask_answer.text.is_empty() or not _ask_answer.is_inside_tree():
		return
	_ask_answer.visible_characters = 0
	_writing = _ask_answer.create_tween()
	_writing.tween_property(_ask_answer, "visible_characters", _ask_answer.text.length(), clampf(_ask_answer.text.length() / 60.0, 0.2, 1.4))


## The 接话 lines the open 打听 panel offers (as shown).
func relay_buttons_shown() -> Array[String]:
	var result: Array[String] = []
	if _ask_relay != null and _shown():
		for child: Node in _ask_relay.get_children():
			if not child.is_queued_for_deletion():
				result.append((child as Button).text)
	return result
