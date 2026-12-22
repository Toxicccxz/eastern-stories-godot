extends RefCounted

## The live panel drives a real encounter. Opening a log, changing the preferred
## tactics, and switching control modes must never themselves order an attack.
var _assertions: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	var turns: bool = BattlePace.manual_turns
	var pace: int = BattlePace.speed
	var opening: int = BattlePace.opening
	BattlePace.manual_turns = true
	BattlePace.opening = BattlePace.Opening.OFF
	var lab := BattleLabFight.new(tree)
	var spec: Dictionary = {
		"player": {"family": "family.fonxan", "level": 32},
		"foes": [{"family": "family.celestial", "level": 23, "count": 5}],
		"allies": [{"family": "family.fonxan_north", "level": 22, "count": 2}],
		"seed": 17, "place": "choyin.taolin",
	}
	var started: bool = await lab.setup(spec) and lab.start_live()
	_check(started, lab.error)
	if started:
		var ui: BattlePresentationController = lab.session.get_node("BattlePresentationLayer/BattleSurface")
		await _exercise(tree, ui)
	await lab.close()
	_check(BattlePace.speed == pace, "the temporary speed ended with this fight")
	BattlePace.manual_turns = turns
	BattlePace.opening = opening
	BattlePace.speed = pace
	return {"assertions": _assertions, "failures": _failures}


func _exercise(tree: SceneTree, ui: BattlePresentationController) -> void:
	for frame: int in 180:
		if ui.awaits_move():
			break
		await tree.process_frame
	var panel: BattleActionPanel = ui.action_panel
	var bar: BattleFlowBar = ui.flow_bar
	_check(ui.awaits_move() and bar.shown and panel.flow_button.visible, "the opening waits for input")
	await _translated_layout(tree, ui)
	_check(bar._picks.size() == 8 and bar._ids[0] == ui.current_projection().player_id, "the real eight-fighter order, player first")
	var initial: StringName = ui.current_projection().focused_target_id
	for i: int in bar._picks.size():
		if not bar._picks[i].disabled and bar._ids[i] != initial:
			bar._picks[i].pressed.emit()
			break
	ui.refresh_projection()
	_check(ui.current_projection().focused_target_id != initial, "an enemy portrait changes the target")
	var stance: int = ui.current_projection().stance
	var left: int = ui.current_projection().player_beats.remaining
	bar._strategies[CombatStance.Value.EVADE].pressed.emit()
	ui._speed_button.pressed.emit()
	_check(ui._flow.strategy == CombatStance.Value.EVADE and ui.current_projection().stance == stance and ui.current_projection().player_beats.remaining == left, "tactics are free and independent of stance")
	panel.flow_button.pressed.emit()
	_check(ui._flow.running and BattlePace.manual_turns, "the scheduler still requires a legal player order")
	ui.log_button.pressed.emit()
	for frame: int in 6:
		await tree.process_frame
	_check(ui.log_panel.visible and ui.current_projection().waiting and ui.current_projection().player_beats.remaining == left, "the log holds play")
	ui.log_panel.close_log()
	if panel.exert_menu.is_visible_in_tree():
		var popup: PopupMenu = panel.exert_menu.get_popup()
		popup.popup()
		ui._follow_flow()
		_check(ui._flow.waiting and not ui.awaits_move(), "an open exertion menu holds an automatic order")
		popup.hide()
	for frame: int in 90:
		await tree.process_frame
		if not ui._flow.waiting:
			break
	_check(not ui._flow.waiting and ui._flow.running, "a normal order was accepted")
	panel.flow_button.pressed.emit()
	for frame: int in 360:
		await tree.process_frame
		if ui.awaits_move() and not ui._flow.running:
			break
	_check(ui.awaits_move() and not ui._flow.running and not ui._flow.takeover, "takeover at the next legal beat")
	ui._mode_button.pressed.emit()
	_check(ui._flow.manual and not ui._flow.running, "manual mode remains stopped")
	_check(not bar._strategy_label.visible and not bar._strategies[0].visible and not bar._cycle.visible, "step mode hides both the auto preferences and their caption")
	var key := InputEventKey.new()
	key.keycode = KEY_1
	key.pressed = true
	ui._unhandled_input(key)
	_check(not ui._flow.waiting and not ui._flow.running, "a numbered command orders exactly one move")
	for frame: int in 360:
		await tree.process_frame
		if ui.awaits_move():
			break
	_check(ui.awaits_move() and not ui._flow.running and ui._flow.manual, "step mode asks again")


## 720p and 1080p with large UI both leave a 960 x 540 logical canvas.
func _translated_layout(tree: SceneTree, ui: BattlePresentationController) -> void:
	var language := LocalizationService.new()
	var previous: SafeAreaCapability = ui._safe._capability
	var screen := preload("res://tests/presentation/fake_safe_area_capability.gd").new()
	var ring: BattleCounterRing = ui.action_panel.ring
	for locale: String in ["zh_CN", "en", "ru"]:
		language.apply(locale)
		_check(language.active_code() == locale, locale + " loaded")
		# 960 x 540 twice: a window that small (touch-sized controls), and the desktop's 1280 x 720
		# drawn at 界面缩放 4/3 (mouse-sized: the one the scene's share is measured on).
		for sized: Array in [[Rect2(0, 0, 960, 540), 1.0], [Rect2(0, 0, 960, 540), 4.0 / 3.0], [Rect2(0, 0, 1440, 810), 1.0]]:
			var view: Rect2 = sized[0]
			screen.metrics = SafeAreaMetrics.new(view, view, false, false, sized[1])
			ui._safe.set_capability(screen)
			ui.refresh_projection()
			for i: int in 4:
				await tree.process_frame
			# (A short screen's rows stand nearer its top and bottom edge than the shell's padding.)
			var room: Rect2 = ui._content_rect(screen.metrics).grow(1)
			_check_scene_share(ui, screen.metrics, locale)
			# Closed up 连战选招 is one button in the strip's row; else the bar's three.
			var buttons: Array[Button] = [ui._mode_button, ui._speed_button, ui.action_panel.flow_button]
			if ui.action_panel._compact:
				buttons.append(ui.flow_bar._cycle)
			else:
				buttons.append_array(ui.flow_bar._strategies)
			_check_groups(ui, room, locale)
			for button: Button in buttons:
				var font: Font = button.get_theme_font("font")
				var px: int = button.get_theme_font_size("font_size")
				var ink: float = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
				var pad: float = button.get_theme_stylebox("normal").get_minimum_size().x
				_check(button.is_visible_in_tree() and ink + pad <= button.size.x and room.encloses(button.get_global_rect()), "%s: %s fits with its rims on %s" % [locale, button.text, view.size])
			if ui.action_panel._compact:
				_check(not ring.is_visible_in_tree(), locale + ": closed up there is no counter ring (the move's card says it)")
			else:
				_check(room.encloses(ring.get_global_rect()) and ring._small_width(TranslationServer.translate("守势")) <= ring._seal_width, locale + " guard stance fits the counter seal")
			for tag: StringName in CombatMoveTags.ALL:
				_check(ring._small_width(CombatMoveTags.label(tag)) <= ring._seal_width, "%s: full %s tag" % [locale, tag])
			var foe: BattleParticipantCard = ui._panel_card(1)
			var mine: BattleParticipantCard = ui._panel_card(0)
			for label: Label in [mine._title, mine._secondary, mine._powers, foe._title, foe._intent]:
				_check(label.size.y >= label.get_line_height() * label.get_line_count(), "%s: banner has room for every line of %s on %s" % [locale, label.text, view.size])
			var edge: float = foe.stamps.position.x + foe.stamps.first_rect().end.x
			_check(edge < foe._content.position.x, "enemy seals clear the resource and intent rows")
			var orders: Control = ui.action_panel._orders.get_parent()
			for button: Button in [ui.action_panel.yield_button, ui.action_panel.manual_button]:
				_check(not orders.is_ancestor_of(button) or orders.get_global_rect().grow(1).encloses(button.get_global_rect()), "%s: %s fits the order row on %s" % [locale, button.text, view.size])
	language.release()
	ui._safe.set_capability(previous)
	ui.refresh_projection()


func _check_groups(ui: BattlePresentationController, room: Rect2, locale: String) -> void:
	var bar: BattleFlowBar = ui.flow_bar
	var panel: BattleActionPanel = ui.action_panel
	var p: BattlePresentationProjection = ui.current_projection()
	if panel._compact:
		_check_one_row(ui, room, locale)
	else:
		var heading: Label = bar._strategy_label
		_check(bar.visible and not bar.lent() and bar._seal.get_parent() == bar and panel.strip_row.get_parent() == panel.decision_area and panel._left_word.get_index() == 0 and panel._left_word.visible, locale + ": the full layout keeps the bar a row of its own, the count before the slots")
		_check(heading.is_visible_in_tree() and heading.text == heading.tr("连战选招") + "\n" + heading.tr("不耗拍"), locale + ": free automatic move selection identified")
		_check(heading.size.y >= 2 * heading.get_line_height() and room.encloses(heading.get_global_rect()), locale + ": both lines of the auto caption fit")
		var reason: Label = bar._reason
		_check(reason.size.y >= reason.get_line_count() * reason.get_line_height() and reason.get_line_count() <= 2, "%s: opening instructions fit beside the eight portraits (%s at %d × %d px)" % [locale, reason.size, reason.get_line_count(), reason.get_line_height()])
	var price: int = p.beat_rules.cost_of_action(CombatBeatRules.COST_STANCE)
	for value: int in panel.stance_buttons:
		var stance: Button = panel.stance_buttons[value]
		var strategy: Button = bar._strategies[value]
		_check(strategy.text != stance.tr(stance.text) and strategy.focus_mode == Control.FOCUS_CLICK, locale + ": the automatic and physical options have distinct words and focus")
		_check(strategy.button_pressed == (value == ui._flow.strategy) and stance.button_pressed == (value == p.stance), locale + ": each group shows its own choice")
		var caption: Label = stance.get_node("Cost")
		var held: String = caption.tr("当前姿态") if panel._compact else caption.tr("当前")
		var expected: String = held if value == p.stance else caption.tr("耗%d拍") % price
		var ink: float = caption.get_theme_font("font").get_string_size(caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, caption.get_theme_font_size("font_size")).x
		if panel._compact:
			# Closed up (DECISIONS「小屏战斗排法」): the stance held is the lacquer one, the price lozenges.
			var pips: int = int(stance.get_meta(BattleActionPanel.PIPS, 0))
			_check(not caption.is_visible_in_tree() and caption.text == expected and pips == (0 if value == p.stance else price) and room.encloses(stance.get_global_rect()), "%s: closed up, stance %s shows its change price as %d lozenge(s)" % [locale, stance.text, pips])
		else:
			_check(caption.is_visible_in_tree() and caption.text == expected and ink <= caption.size.x and room.encloses(caption.get_global_rect()), "%s: stance caption '%s' fits and shows the current stance or actual change price" % [locale, caption.text])


## DECISIONS「小屏战斗场景过半」: on a short screen the scene has more than 55% of the height.
## The head is one line (the kill warning has none of its own: the title's hover keeps it), the
## rows stand SHORT_EDGE from the top and bottom edge, the slots' groove is lower. The full
## layout keeps the shell's padding and the warning pinned.
func _check_scene_share(ui: BattlePresentationController, metrics: SafeAreaMetrics, locale: String) -> void:
	var view: Rect2 = metrics.viewport_rect()
	var rows: Rect2 = ui._content.get_global_rect()
	var scene := ui._content.get_node("CardArea") as Control
	var warned: bool = not ui._warning.text.is_empty()
	_check(warned, locale + ": this fight has its kill warning")
	if not ui.action_panel._compact:
		_check(ui.target_hints.get_parent() == ui._tools and ui.target_hints.is_visible_in_tree(), locale + ": the full layout keeps the 换目标 hint under the tools")
		_check(rows.is_equal_approx(metrics.content_rect()) and ui._warning.is_visible_in_tree() == warned, "%s: the full layout keeps the shell's padding and the warning pinned" % locale)
		_check(is_equal_approx(ui.action_panel.chips.custom_minimum_size.y, BattleBeatChips.CHIP.y + BattleBeatChips.PAD.y * 2.0 + 2.0), locale + ": the full layout's groove as it was")
		return
	_check(not ui._warning.visible and ui._title.tooltip_text.contains(ui._warning.tooltip_text), locale + ": closed up the kill warning has no line of its own; the title's hover keeps it")
	if locale == "zh_CN":
		_check(ui.log_panel._text.get_parsed_text().contains(ui._warning.tooltip_text.get_slice("\n", 0)), "and the log opens with it")
	if metrics.touch_sized():
		_check(rows.is_equal_approx(metrics.content_rect()), locale + ": a touch-sized screen keeps the shell's padding")
		return
	var edge: float = BattlePresentationController.SHORT_EDGE
	_check(is_equal_approx(rows.position.y, view.position.y + edge) and is_equal_approx(rows.end.y, view.end.y - edge) and is_equal_approx(rows.position.x, metrics.content_rect().position.x) and is_equal_approx(rows.size.x, metrics.content_rect().size.x), "%s: closed up the rows stand %d from the top and bottom edge, the sides as they were: %s" % [locale, int(edge), rows])
	_check(ui._header.size.y <= BattlePresentationController.SHORT_TITLE_LINE and ui._title.get_minimum_size().y <= BattlePresentationController.SHORT_TITLE_LINE, "%s: the head is one line (%d high, the title asks %d)" % [locale, int(ui._header.size.y), int(ui._title.get_minimum_size().y)])
	_check(ui._title.get_theme_font_size("font_size") >= GameTheme.BODY_SIZE, locale + ": the title in no face under the body's")
	# Several foes: the 换目标 hint is not a second line under the tools (it held the head open).
	var slot: Control = ui._flank_slots[1]
	var foe: BattleParticipantCard = ui._panel_card(1)
	_check(not ui.target_hints.shown_hints().is_empty() and ui.target_hints.get_parent() == slot, locale + ": closed up the 换目标 hint stands in the other side's slot")
	_check(ui.target_hints.get_global_rect().position.y >= foe.get_global_rect().end.y and ui.target_hints.get_global_rect().end.y <= slot.get_global_rect().end.y + 0.5 and view.encloses(ui.target_hints.get_global_rect()) and ui.target_hints.get_line_count() == 1, "%s: under its panel, inside the scene, one line: %s under %s" % [locale, ui.target_hints.get_global_rect(), foe.get_global_rect()])
	_check(scene.size.y >= view.size.y * 0.55, "%s: the scene has %d of %d (%.1f%%)" % [locale, int(scene.size.y), int(view.size.y), scene.size.y * 100.0 / view.size.y])
	_check(ui.action_panel.get_global_rect().end.y <= view.end.y - edge + 0.5 and ui.action_panel.strip_row.size.y <= BattleBeatChips.COMPACT_CHIP.y + BattleBeatChips.COMPACT_PAD.y * 2.0 + 2.0, "%s: the panel inside the screen, its strip no higher than the slots' groove (%d)" % [locale, int(ui.action_panel.strip_row.size.y)])


## DECISIONS「战斗一排」: closed up the bar is no row of its own. Its stamp heads the strip's
## row, which runs the panel's whole width; the sentence at rest stands whole (the count and
## the turn order give it their room); 连战选招 is one button naming the preference held.
func _check_one_row(ui: BattlePresentationController, room: Rect2, locale: String) -> void:
	var bar: BattleFlowBar = ui.flow_bar
	var panel: BattleActionPanel = ui.action_panel
	var row: HBoxContainer = panel.strip_row
	_check(bar.shown and not bar.visible and bar.lent(), locale + ": closed up the bar is not a row of its own")
	_check(row.is_visible_in_tree() and row.get_parent() == panel._rows.get_parent() and row.get_global_rect().position.x <= panel.stance_column.get_global_rect().position.x + 1.0 and row.get_global_rect().end.x >= panel.flow_button.get_global_rect().end.x - 1.0, locale + ": the one row runs over the stances and the seal")
	_check(bar._seal.get_parent() == row and bar._seal.get_index() == 0 and bar._seal.is_visible_in_tree() and bar._stamp.get_minimum_size().x <= bar._seal.size.x, "%s: the stamp %s heads the row, whole" % [locale, bar._stamp.text])
	_check(panel.chips.get_index() < panel._left_word.get_index() and panel._left_word.get_index() < panel.strip_text.get_index(), locale + ": the slots, then the count, then the sentence")
	var words: Label = panel.strip_text
	var ink: float = words.get_theme_font("font").get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, words.get_theme_font_size("font_size")).x
	_check(not words.text.is_empty() and ink <= words.size.x + 0.5, "%s: the sentence at rest stands whole (%s: %d in %d; count %s, order %s)" % [locale, words.text, int(ink), int(words.size.x), panel._left_word.visible, bar._order.visible])
	_check(words.get_theme_font_size("font_size") >= GameTheme.BODY_SIZE, locale + ": the sentence is not drawn small")
	var cycle: Button = bar._cycle
	_check(cycle.get_parent() == row and cycle.is_visible_in_tree() and cycle.text == bar._strategies[ui._flow.strategy].text and cycle.tooltip_text.begins_with(cycle.tr("连战选招")) and cycle.focus_mode == Control.FOCUS_CLICK, locale + ": one button names the automatic preference held, its hint says what it is")
	_check(not bar._strategy_label.is_visible_in_tree() and not bar._strategies[0].is_visible_in_tree() and not bar._reason.is_visible_in_tree(), locale + ": the three buttons, their caption and the bar's own line are not shown")
	for piece: Control in [bar._seal, panel.chips, cycle, panel.manual_button]:
		_check(room.encloses(piece.get_global_rect()) and row.get_global_rect().grow(1).encloses(piece.get_global_rect()), "%s: %s stands in the row" % [locale, piece.name])
	# A press takes the next preference, and costs nothing.
	var held: int = ui._flow.strategy
	var left: int = ui.current_projection().player_beats.remaining
	cycle.pressed.emit()
	_check(ui._flow.strategy == (held + 1) % 3 and cycle.text == bar._strategies[ui._flow.strategy].text and ui.current_projection().player_beats.remaining == left, locale + ": a press takes the next preference, no beat spent")
	ui._prefer(held)


func _check(ok: bool, message: String) -> void:
	_assertions += 1
	if not ok:
		_failures.append(message)
