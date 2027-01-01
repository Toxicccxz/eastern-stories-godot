class_name SharedUiMessageLog
extends RefCounted
## The HUD's messages: the log (消息) in ES2's colours, the toasts and when they are held
## back, lines kept for after a fight, a room's text on arrival, and a panel's Feedback
## copied into the log. Code moved from SharedGameplayUI as it was; the HUD is `_ui`.
##
## Every line goes into 消息. The bottom left's toasts keep the game's own messages
## (DECISIONS「说话和交互」): what NPCs say shows over their heads (append_speech()) and a
## room's text at the top (describe_new_zone()), while the feel shows them there.


var _ui: SharedGameplayUI
## Lines the world printed while a fight ran that read best after its result
## (killer_reward()'s quest reward): shown with show_combat_result().
var _after_fight_lines: Array[ColoredLine] = []
## Zone whose description was last written to the log; entering another zone
## writes the new one, as ES2 printed a room on arrival.
var _described_zone_id: StringName = &""
var business_feedback: String = ""
## The open panel shows its own lines (an NPC's panel, 打听): no toasts while it is open.
var _panel_shows_lines: bool = false

# The HUD's authorities, read as SharedGameplayUI reads them.
var _session: WorldSessionController:
	get: return _ui._session
var _presentation_layout: SharedGameplayLayout:
	get: return _ui._presentation_layout


func _init(ui: SharedGameplayUI) -> void:
	_ui = ui


func show_combat_result(text: String) -> void:
	_append(_colored([text]), false, false, tr("战斗"))
	# The result's first line as a toast, not a modal input blocker on compact HUDs.
	_presentation_layout.toasts.push(text.get_slice("\n", 0))
	_ui.world_title.tooltip_text = text
	if not _after_fight_lines.is_empty():
		var lines: Array[ColoredLine] = _after_fight_lines.duplicate()
		_after_fight_lines.clear()
		append_colored_lines(lines)


## Lines for the log once the running fight's result is shown (at once outside a fight).
func append_after_fight(lines: Array[ColoredLine]) -> void:
	if _session != null and _session.is_initialized() and _session.combat_encounter_coordinator().has_active_encounter():
		_after_fight_lines.append_array(lines)
	else:
		append_colored_lines(lines)


## `alert`: the lines are warnings ES2 prints in bright red (HIR).
func append_log_lines(lines: Array[String], alert: bool = false) -> void:
	append_colored_lines(_colored(lines, alert))


static func _colored(lines: Array[String], alert: bool = false) -> Array[ColoredLine]:
	var colored: Array[ColoredLine] = []
	for line: String in lines:
		colored.append(ColoredLine.new(line, ColoredLine.HIR if alert else ColoredLine.PLAIN))
	return colored


## Lines in the colours ES2 prints them in: in 消息, and as toasts while no panel or
## fight shows its own lines.
func append_colored_lines(lines: Array[ColoredLine]) -> void:
	_append(lines, true)


func append_journal(entry: JournalLog.Fresh, next: String = "") -> void:
	var lines := JournalLog.told_lines(entry, next if ObjectiveHints.shown else "")
	if GrowthWatch.announces(entry.chain, entry.entry):
		append_quest(lines)
	else:
		append_colored_lines(lines)


## The log keeps the full account. When the growth scrolls are on, do not
## also toast the same quest summary and destination over the conversation.
func append_quest(lines: Array[ColoredLine]) -> void:
	_append(lines, not is_instance_valid(_ui.growth_moments) or GameContent.catalog().pacing().feel.growth_moment_seconds <= 0.0)


## What an NPC says (its bubble shows it): in 消息; a toast only while the feel shows no
## bubbles. `read`: the lines are read in the dialogue box, and lit here as they are there.
func append_speech(lines: Array[ColoredLine], read: bool = false) -> void:
	_append(lines, not GameContent.catalog().pacing().feel.shows_bubbles(), read, tr("交谈"))


## What the player reads in the dialogue box without an NPC's act behind it (打听's answer): in
## 消息 as append_colored_lines() puts it, lit for the names the next steps lead to.
func append_read_lines(lines: Array[ColoredLine]) -> void:
	_append(lines, true, true, tr("交谈"))


func _append(
	lines: Array[ColoredLine], toast: bool, lit: bool = false, tag: String = "",
	place: String = "", description: String = "",
) -> void:
	var stack: MessageToasts = _presentation_layout.toasts
	refresh_toasts()
	# Lit only where the dialogue box shows: with the feel off nothing is read there.
	var lights: bool = lit and GameContent.catalog().pacing().feel.shows_dialogue_box()
	var found: Array[String] = []
	if lights:
		found = _ui.key_terms()
	for line: ColoredLine in lines:
		if not line.text.is_empty():
			line.text = ShownText.of(line.text)
			var entry := MessageLedger.Entry.new()
			entry.line = line.text
			entry.color = line.color
			entry.spans = KeySpans.find(line.text, line.keys, found) if lights else []
			entry.tag = tag if not tag.is_empty() else tr("消息")
			entry.place = place
			entry.description = description
			_ui.combat_log.append(entry)
			if toast:
				# A message of several lines (god.c's 朱鸿雪沉思了一会儿，说道： / 请在…) is shown whole.
				stack.push(line.text.replace("\n", " "), SharedGameplayUI.ES2_COLORS.get(line.color, MessageToasts.PLAIN_TEXT), SharedGameplayUI.ES2_COLORS.has(line.color))


## The lit places kept with each line, oldest first.
func log_spans() -> Array[Array]:
	var spans: Array[Array] = []
	for entry: MessageLedger.Entry in _ui.combat_log.entries:
		spans.append(entry.spans)
	return spans


## The bottom left's toasts (MessageToasts).
func toasts() -> MessageToasts:
	return _presentation_layout.toasts


func refresh_toasts() -> void:
	if not _presentation_layout.frame.visible:
		_panel_shows_lines = false
	var stack := _presentation_layout.toasts
	stack.set_suppressed(_toasts_suppressed())
	# A tall stack can cover a standalone question or the feet of someone on 查看.
	# Keep it paused, including on pages beside the portrait, until the frame closes.
	var portrait: bool = _ui.interaction_open() and _ui.interaction_panel.form() == InteractionPanel.Form.PERSON
	stack.visible = not stack.is_suppressed() and not portrait and not _presentation_layout._frame_content is QuestionSlip


## SharedGameplayLayout opened a panel: one that shows its own lines says so after.
func panel_opened() -> void:
	_panel_shows_lines = false
	refresh_toasts()


## A panel that shows its own lines (打听, a teacher, a shop: dialogue stays in its
## panel) or a fight shows them then. Other panels (背包, 拾取, 角色) let toasts through.
func _toasts_suppressed() -> bool:
	return (_presentation_layout.frame.visible and _panel_shows_lines) or _ui.dialogue_box.hosting() or (
		_session != null and _session.is_initialized() and _session.combat_encounter_coordinator().has_active_encounter()
	)


func log_lines() -> Array[String]:
	var lines: Array[String] = []
	for entry: MessageLedger.Entry in _ui.combat_log.entries:
		lines.append(entry.line)
	return lines


## The log emptied, its lines and their colours together. Nothing in play calls it: a suite that
## plays several chapters on one session starts each on an empty log, as the chapter's own suite
## does (the log keeps only the last MAX_LOG_LINES, and a suite reads what was said after a line).
func clear() -> void:
	_ui.combat_log.clear()


## ES2 room text keeps the MUD's hard line breaks; the UI wraps it itself.
static func room_prose(text: String) -> String:
	return text.strip_edges().replace("\n", "")


## The room's text now, if the player came into it since it was last described: what
## happens there on arrival (the player's berserk) reads after it, as ES2's move()
## looks before init()'s call_out()s.
func describe_arrival() -> void:
	describe_new_zone()


## The player came into the room they left (a 迷阵 exit back to itself): ES2 shows
## the room again, as on any move.
func describe_again() -> void:
	_described_zone_id = &""
	describe_new_zone()


## The last described room's title and description in the language shown now ([] when none):
## the room panel at the top reads them again when the language changes.
func described_room_texts() -> PackedStringArray:
	var zone: ZoneDefinition = GameContent.catalog().zone(_described_zone_id)
	if zone == null:
		return PackedStringArray()
	return PackedStringArray([tr(zone.display_name), room_prose(tr(_ui.card.room_description(zone))) + sky_line(zone)])


func describe_new_zone() -> void:
	var zone: ZoneDefinition = _ui.card.current_zone()
	if zone == null or zone.zone_id == _described_zone_id:
		return
	var previous: ZoneDefinition = GameContent.catalog().zone(_described_zone_id)
	_described_zone_id = zone.zone_id
	# Owner: neighbouring rooms of one name (黄土小径, 雪亭镇街道) are one place; walking on
	# into the next tells nothing new (观察 still reads its text). A `distinct` room (the
	# hall of 老松寨, cave5) has its own say.
	if (previous != null and previous.map_id == zone.map_id and previous.display_name == zone.display_name
			and not previous.distinct and not zone.distinct and GameContent.catalog().zones_adjacent(previous.zone_id, zone.zone_id)):
		return
	var title: String = tr(zone.display_name)
	var description: String = room_prose(tr(_ui.card.room_description(zone))) + sky_line(zone)
	# TRANSLATORS: a room's title and its description, as the log shows them on arrival.
	var line: String = tr("【{title}】{description}").format({"title": title, "description": description})
	var seconds: float = GameContent.catalog().pacing().feel.room_text_seconds(description)
	var overlay := seconds > 0.0 and is_instance_valid(_ui.view_overlay)
	_append(_colored([line]), not overlay, false, tr("行迹"), ShownText.of(title), ShownText.of(description))
	if overlay:
		# The overlay joins the session a frame late (the first arrival of a game).
		if _ui.view_overlay.is_inside_tree():
			_ui.view_overlay.show_room(title, description, seconds)
		else:
			_ui.view_overlay.show_room.call_deferred(title, description, seconds)


## look.c: NATURE_D->outdoor_room_description() after an outdoor room's text (set("outdoors")),
## the phase's desc_msg with its 。; nothing indoors (DECISIONS「昼夜」). Then the cloud's line
## (natured.c's weather_msg, DECISIONS「天气」) with its own 。, while the pacing's sky_weather
## is on and the catalog has the lines.
func sky_line(zone: ZoneDefinition) -> String:
	if zone == null or _session == null or not WorldMapController.zone_outdoors(zone.zone_id):
		return ""
	var phase: DayPhaseDefinition = _session.day_clock().phase()
	if phase == null:
		return ""
	# TRANSLATORS: natured.c's line on the sky after an outdoor room's text; {sky} is day_phases.json desc_msg, then one of its sky_levels.
	var line: String = tr("{sky}。").format({"sky": tr(phase.desc_msg)})
	var levels: Array[String] = GameContent.catalog().sky_levels()
	var level: int = _session.sky_level()
	if GameContent.catalog().pacing().sky_weather and level >= 0 and level < levels.size():
		line += tr("{sky}。").format({"sky": tr(levels[level])})
	return line


## natured.c update_day_phase(): message("outdoor:vision", time_msg) to whoever is outdoors as
## a phase begins; one line, in the log and as a toast, nothing indoors.
func note_day_phase(phase: DayPhaseDefinition) -> void:
	var zone: ZoneDefinition = _ui.card.current_zone()
	if zone == null or not WorldMapController.zone_outdoors(zone.zone_id):
		return
	_append(_colored([tr(phase.time_msg)]), true)
	var map: WorldMapController = _ui.session().active_map() as WorldMapController
	if map == null or map.traffic.book == null:
		return
	var cue: Dictionary = map.traffic.book.chimes.get(String(phase.phase_id), {})
	if not cue.is_empty():
		_append(_colored([tr(cue.text)]), true)
		var sound := AudioStreamPlayer.new()
		sound.stream = load("res://assets/audio/streets/%s.wav" % cue.sound)
		sound.bus = AudioBuses.EFFECTS
		sound.volume_db = -9
		_ui.add_child(sound)
		sound.finished.connect(sound.queue_free)
		sound.play()


## Opens a panel that shows its own lines: toasts stay off while it is open.
func open_panel_with_lines(title: String, content: Control, validate: Callable = Callable()) -> void:
	_presentation_layout.open_panel(title, content, validate)
	_panel_shows_lines = _presentation_layout._content == content
	refresh_toasts()


## The menu on its 任务 page, which holds the log.
func open_messages() -> void:
	if _session.portable_inventory_available():
		var first: bool = not _ui.menu.is_presented()
		_ui.menu.open(GameMenu.Tab.JOURNAL)
		_ui.quest_page.show_log()
		if first:
			_ui.quest_page.play_open()


## A shown panel's Feedback label (the frame's, or the menu's page: 随身补给) into the log.
func collect_feedback() -> void:
	var labels: Array[Node] = []
	if _presentation_layout.frame.visible:
		labels.append_array(_presentation_layout.mount.find_children("*", "Label", true, false))
	if _ui.menu != null and _ui.menu.is_presented():
		labels.append_array(_ui.menu.pages[_ui.menu.current_tab()].find_children("*", "Label", true, false))
	if labels.is_empty(): return
	var lines: Array[String] = []
	for node: Node in labels:
		var label := node as Label
		# A fixed feedback holds its source text and translates itself: the log takes what it shows.
		if label.name == "Feedback" and not label.text.is_empty(): lines.append(label.atr(label.text) if label.can_auto_translate() else label.text)
	var text := "\n".join(lines)
	if not text.is_empty() and text != business_feedback:
		business_feedback = text
		append_log_lines(lines)
