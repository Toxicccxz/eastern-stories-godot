class_name SparSummaryPanel
extends CanvasLayer
## The card after a 切磋 (native, owner 2026-11-22「切磋结束后给一个总结界面，显示输赢等等」): the
## outcome as a title (胜 / 负 / 平手), the opponent and the rounds, who landed the blow, and what
## the player gained in it (实战经验, 潜能, the skills that rose or moved on; CombatSparSummary).
## World time stands still under it (like the game's cards) until 继续, A / Enter / E, or B / Esc.
## It changes nothing: the fight's rules have already decided.

## Over the life overlay's cards (20), under the menu (60) and the growth moments (63).
const LAYER: int = 22
const HOLD: StringName = &"spar_summary"
const ScrollArt := preload("res://ui/world/spar_scroll.gd")
const Art := preload("res://ui/common/settings_book_art.gd")
const Book := preload("res://ui/world/quest_book_art.gd")
const HEADER := 75.0
const FOOTER := 98.0

## The suites turn it off (run_suite.gd): a spar in a suite goes on without the card; its own
## suite turns it on.
static var shown_in_play: bool = true

var title: Label
var opponent_line: Label
var blow_line: Label
var gains: VBoxContainer
var continue_button: Button
var scroll: ScrollContainer
var _dim: ColorRect
var _panel: ScrollArt
var _rows: VBoxContainer
var _session: WorldSessionController
var _summary: CombatSparSummary


func configure(session: WorldSessionController) -> void:
	_session = session


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.color = UiPalette.SCRIM_LIGHT
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.theme = GameTheme.shared()
	add_child(_dim)
	_panel = ScrollArt.new()
	_dim.add_child(_panel)
	_panel.name = "Card"
	title = Label.new()
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_panel.page.add_child(title)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_to_group(PadSupport.SCROLL_GROUP)
	_panel.page.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 0)
	scroll.add_child(_rows)
	opponent_line = _line(_rows, Book.TEA)
	blow_line = _line(_rows, ScrollArt.PEN)
	var rule := Control.new()
	rule.custom_minimum_size.y = 24
	_rows.add_child(rule)
	rule.draw.connect(_rule.bind(rule))
	rule.resized.connect(rule.queue_redraw)
	gains = VBoxContainer.new()
	gains.name = "Gains"
	gains.add_theme_constant_override("separation", 0)
	_rows.add_child(gains)
	continue_button = Button.new()
	continue_button.name = "Continue"
	continue_button.text = "继续"
	BrushLook.dress(continue_button, BrushLook.Role.MAIN, true)
	continue_button.custom_minimum_size = Vector2(168, 44)
	continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	continue_button.pressed.connect(close)
	InputGlyphs.decorate(continue_button, &"ui_accept")
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		continue_button.set_focus_neighbor(side, NodePath("."))
	_panel.page.add_child(continue_button)
	_dim.resized.connect(_fit)
	_rows.minimum_size_changed.connect(_fit)
	continue_button.minimum_size_changed.connect(_fit)
	visible = false


func _line(parent: Node, ink: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.custom_minimum_size.y = 29
	label.add_theme_color_override("font_color", ink)
	parent.add_child(label)
	return label


func _rule(line: Control) -> void:
	var width := minf(378, line.size.x - 16)
	if width > 0:
		Book.rule(line, roundf((line.size.x - width) * 0.5), 10, width, Color("b08448b3"))


## A short Chinese entry can be set across a dotted line. Longer entries and
## other languages keep the whole localized sentence and wrap in its own order.
func _gain(value: String) -> void:
	var parts := value.split(" ", true, 1)
	var font := GameTheme.text_font()
	if not MessageGrammar.shows_chinese() or parts.size() != 2 or font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x > 275:
		_line(gains, ScrollArt.PEN if parts.size() > 1 else Book.TEA).text = value
		return
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	row.add_theme_constant_override("separation", 0)
	gains.add_child(row)
	var label := _line(row, ScrollArt.PEN)
	label.text = parts[0]
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	var leader := Control.new()
	leader.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(leader)
	leader.draw.connect(_dots.bind(leader))
	leader.resized.connect(leader.queue_redraw)
	var gain := _line(row, ScrollArt.RED if value.contains("→") else ScrollArt.BROWN)
	gain.text = parts[1]
	gain.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.custom_minimum_size.x = 294
	row.draw.connect(_bullet.bind(row))


func _bullet(row: Control) -> void:
	Book.Ink.diamond(row, Vector2(-12, 14), 3, Book.BRASS)


func _dots(leader: Control) -> void:
	for x: int in range(10, int(leader.size.x) - 10, 5):
		leader.draw_rect(Rect2(x, 16, 2, 1), Color("a3794888"))


func _fit() -> void:
	if not visible or _summary == null:
		return
	var screen := _dim.size
	var w := minf(ScrollArt.WIDTH, screen.x - 40)
	var h := minf(screen.y - 40, HEADER + FOOTER + _rows.get_combined_minimum_size().y)
	Art.place(_panel, Rect2(((screen - Vector2(w, h)) * 0.5).round(), Vector2(w, h)))
	_panel.heading(title, _summary.outcome)
	Art.place(scroll, Rect2(20, HEADER, w - 40, maxf(1, h - HEADER - FOOTER)))
	var button := continue_button.get_combined_minimum_size()
	if button.x > 168:
		button.x += 20
	Art.place(continue_button, Rect2(roundf((w - button.x) * 0.5), h - 72, button.x, button.y))


## Puts `summary` up (the last spar's: one that comes while another shows takes its place).
func present(summary: CombatSparSummary) -> void:
	# A fight that began meanwhile has the screen: its card would sit over that fight's.
	var coordinator: CombatEncounterCoordinator = null if _session == null else _session.combat_encounter_coordinator()
	if summary == null or not shown_in_play or _session == null or (coordinator != null and coordinator.has_active_encounter()):
		return
	_summary = summary
	visible = true
	_refresh()
	scroll.scroll_vertical = 0
	_panel.unroll(_dim, title, scroll, continue_button)
	_session.hold_world_time(HOLD)
	continue_button.grab_focus.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and _summary != null:
		_refresh.call_deferred()


func _refresh() -> void:
	if _summary == null:
		return
	title.text = title_text(_summary.outcome)
	title.accessibility_name = title.text
	opponent_line.text = ShownText.of(_opponent_text(_summary))
	blow_line.text = _blow_text(_summary.outcome)
	for child: Node in gains.get_children():
		gains.remove_child(child)
		child.queue_free()
	for line: String in gain_lines(_summary):
		_gain(ShownText.of(line))
	_fit()


func shown() -> bool:
	return visible


func summary() -> CombatSparSummary:
	return _summary if visible else null


func close() -> void:
	if not visible:
		return
	_panel.stop()
	visible = false
	_summary = null
	if continue_button.has_focus():
		continue_button.release_focus()
	if _session != null:
		_session.release_world_time(HOLD)


func _exit_tree() -> void:
	if visible and _session != null:
		_session.release_world_time(HOLD)


## E (the interact key) and B / Esc close it too; Enter / Space / A press 继续. Not while the
## menu or the shell (系统, a question) is over it: those keys are theirs.
func _input(event: InputEvent) -> void:
	if not visible or event.is_echo() or not event.is_pressed() or _covered():
		return
	if event.is_action_pressed(&"ui_cancel") or (event is InputEventKey and event.is_action_pressed(&"interact") and not event.is_action_pressed(&"ui_accept")):
		get_viewport().set_input_as_handled()
		close()


func _covered() -> bool:
	var ui: SharedGameplayUI = null if _session == null else _session.shared_ui()
	if ui != null and ui.menu != null and ui.menu.is_presented():
		return true
	var shell: Node = get_tree().get_first_node_in_group(GameMenu.HOST_GROUP) if is_inside_tree() else null
	return shell != null and shell.has_method(&"world_has_focus") and not shell.world_has_focus()


# TRANSLATORS: the card after a 切磋: its title when the player won / lost / nobody landed the blow.
static func title_text(outcome: int) -> String:
	match outcome:
		CombatSparSummary.Outcome.WON:
			return TranslationServer.translate("切磋 · 胜")
		CombatSparSummary.Outcome.LOST:
			return TranslationServer.translate("切磋 · 负")
	return TranslationServer.translate("切磋 · 平手")


func _opponent_text(summary: CombatSparSummary) -> String:
	var names: PackedStringArray = []
	var map := _session.active_map() as WorldMapController if _session != null else null
	for id: StringName in summary.opponent_ids:
		var npc: NpcRuntimeState = null if map == null else map.find_resident_npc(id)
		if npc != null:
			names.append(TranslationServer.translate(npc.definition().display_name))
	# TRANSLATORS: the card after a 切磋: {who} the opponent(s), joined by 、; {rounds} how many rounds it ran.
	var line: String = TranslationServer.translate("对手：{who}　共 {rounds} 回合") if not names.is_empty() else TranslationServer.translate("共 {rounds} 回合")
	return line.format({"who": TranslationServer.translate("、").join(names), "rounds": maxi(summary.rounds, 1)})


static func _blow_text(outcome: int) -> String:
	match outcome:
		CombatSparSummary.Outcome.WON:
			# TRANSLATORS: the card after a 切磋 the player won (it ends on the first blow that lands).
			return TranslationServer.translate("你先打中了对方，这一场是你赢了。")
		CombatSparSummary.Outcome.LOST:
			# TRANSLATORS: the card after a 切磋 the player lost: a spar costs nothing but the bout; it can be tried again.
			return TranslationServer.translate("对方先打中了你。切磋点到为止，随时可以再来。")
	# TRANSLATORS: the card after a 切磋 that ended before either landed a blow.
	return TranslationServer.translate("谁也没打中谁，双方停了手。")


## The gains, one line each ("这一场没有长进。" when none).
static func gain_lines(summary: CombatSparSummary) -> Array[String]:
	var lines: Array[String] = []
	# TRANSLATORS: the card after a 切磋, its gains: {n} how much.
	if summary.combat_experience_gained > 0:
		lines.append(TranslationServer.translate("实战经验 +{n}").format({"n": summary.combat_experience_gained}))
	if summary.potential_gained > 0:
		lines.append(TranslationServer.translate("潜能 +{n}").format({"n": summary.potential_gained}))
	for gain: CombatSparSummary.SkillGain in summary.skills:
		var skill: SkillDefinition = GameContent.catalog().skill(gain.skill_id)
		var name: String = TranslationServer.translate(skill.display_name) if skill != null else String(gain.skill_id)
		if gain.levelled():
			# TRANSLATORS: the card after a 切磋: a skill rose {before} → {after} levels.
			lines.append(TranslationServer.translate("{skill} {before} → {after} 级").format({"skill": name, "before": gain.level_before, "after": gain.level_after}))
		else:
			# TRANSLATORS: the card after a 切磋: a skill moved on without a level.
			lines.append(TranslationServer.translate("{skill} 有所长进").format({"skill": name}))
	if lines.is_empty():
		# TRANSLATORS: the card after a 切磋 that gave nothing.
		lines.append(TranslationServer.translate("这一场没有长进。"))
	return lines
