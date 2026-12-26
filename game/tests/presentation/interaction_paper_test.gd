extends RefCounted

## 交互窗口 (DECISIONS「交互窗口」): the popup's paper by itself. What stands on paper is in
## ink and goes back as it was; a ledger line shows its button's text off paper and draws
## itself on it, opening while it is read; the popup takes one of three forms from its subject;
## 查看 is the first bookmark, a refused one's reason is listed on it; a fight's question page
## names the two; a long title takes two lines and no more.

var assertions: int = 0
var failures: Array[String] = []

const LONG_TITLE: String = "天邪派第十六代弟子「镇国大将军」「一剑光寒十九州」「千里不留行的那一位」严廷殷严大将军"


func check(value: bool, message: String) -> void:
	assertions += 1
	if not value:
		failures.append(message)


func run_all(tree: SceneTree) -> Dictionary:
	_test_ink()
	await _test_ledger_row(tree)
	await _test_panel(tree)
	return {"assertions": assertions, "failures": failures}


func _test_ink() -> void:
	check(PaperTheme.ink_for(UiPalette.GOLD) == UiPalette.LACQUER and PaperTheme.ink_for(UiPalette.BONE) == UiPalette.INK and PaperTheme.ink_for(UiPalette.INK_SOFT) == UiPalette.INK_SOFT, "gold is a seal's red on paper, bone is ink, what reads already stays")
	check(PaperTheme.ink_for(UiPalette.WARNING) == UiPalette.INK_WORSE and PaperTheme.ink_for(UiPalette.LORE) == UiPalette.INK_LORE, "a pale warning and the pale tea get their inks")
	var page := VBoxContainer.new()
	var gold := Label.new()
	gold.add_theme_color_override("font_color", UiPalette.GOLD)
	page.add_child(gold)
	var plain := Label.new()
	page.add_child(plain)
	var button := Button.new()
	page.add_child(button)
	var danger := Button.new()
	danger.theme_type_variation = &"DangerButton"
	page.add_child(danger)
	var check_box := CheckBox.new()
	page.add_child(check_box)
	PaperTheme.dress(page)
	check(gold.get_theme_color("font_color") == UiPalette.LACQUER and not plain.has_theme_color_override("font_color"), "dressed: the gold line in red, a line without a colour of its own left to the theme")
	check(button.theme_type_variation == &"PaperButton" and danger.theme_type_variation == &"DangerButton" and check_box.theme_type_variation.is_empty(), "a plain button is a plaque; lacquer and a check box stay")
	PaperTheme.dress(page)
	check(gold.get_theme_color("font_color") == UiPalette.LACQUER, "dressed twice: the same")
	# The page changes a colour while on paper: that one is its own again.
	gold.add_theme_color_override("font_color", UiPalette.MUTED)
	PaperTheme.undress(page)
	check(gold.get_theme_color("font_color") == UiPalette.MUTED and button.theme_type_variation.is_empty(), "undressed: what the page set since stays, the plaque is a button again")
	gold.add_theme_color_override("font_color", UiPalette.GOLD)
	PaperTheme.dress(page)
	PaperTheme.undress(page)
	check(gold.get_theme_color("font_color") == UiPalette.GOLD and not gold.has_meta(PaperTheme.INKED), "undressed: gold again")
	var theme: PaperTheme = PaperTheme.shared()
	check(theme.get_color("font_color", "Label") == UiPalette.INK and (theme.get_stylebox("pressed", &"RowButton") as BrushBox).tint == UiPalette.STROKE_INK and theme.get_color("font_color", &"RowButton") == UiPalette.INK and theme.get_color("font_pressed_color", &"RowButton") == UiPalette.LIGHT_TEXT, "the paper's theme: ink words; a chosen line light words on a stroke of ink")
	page.free()


func _test_ledger_row(tree: SceneTree) -> void:
	var holder := VBoxContainer.new()
	holder.size = Vector2(400, 300)
	tree.root.add_child(holder)
	var row := LedgerRow.new()
	row.text = "铁锤 · 3两银子 · 买一把"
	row.title = "铁锤"
	row.figure = "3两银子"
	row.act = "买一把"
	row.custom_minimum_size.y = 44
	holder.add_child(row)
	var other := LedgerRow.new()
	other.title = "长剑"
	other.act = "买一把"
	holder.add_child(other)
	var beside := Button.new()
	beside.text = "连续请教"
	row.add_child(beside)
	row.companions = [beside]
	await tree.process_frame
	check(row.theme_type_variation == &"RowButton" and not row.has_theme_stylebox_override("normal") and row.text == "铁锤 · 3两银子 · 买一把" and beside.visible, "off paper: a list row with its text, its companion shown")
	row.ledger = true
	other.ledger = true
	await tree.process_frame
	check(row.has_theme_stylebox_override("normal") and row.get_theme_color("font_color").a == 0.0 and row.text == "铁锤 · 3两银子 · 买一把", "on paper: it draws itself, the text kept for who reads it")
	check(not row.read() and is_equal_approx(row.custom_minimum_size.y, LedgerRow.LINE) and not beside.visible, "not read: one line tall, the companion away")
	row.grab_focus()
	for i: int in 30:
		row._process(0.02)
	var opened: float = row._opened()
	check(row.read() and opened >= LedgerRow.OPENED and is_equal_approx(row.custom_minimum_size.y, LedgerRow.LINE + opened) and beside.visible, "read: it opens under itself, the companion shows: %.0f" % row.custom_minimum_size.y)
	check(beside.position.y >= LedgerRow.LINE + LedgerRow.NOTE_ROOM and beside.position.y + beside.size.y <= row.custom_minimum_size.y, "the companion stands at the foot, under the note's lines: %s" % beside.position)
	# Its own words do not make the line wider on paper (a long name in another language).
	check(row.get_combined_minimum_size().x < 40.0, "on paper the button's text asks for no width: %.0f" % row.get_combined_minimum_size().x)
	# An aside the foot has room for stands beside the plates; a longer one gets its own line.
	row.aside = "身上已有 1"
	row._process(0.02)
	check(not row._aside_over and is_equal_approx(row._opened(), opened), "a short aside: beside the plates")
	row.aside = "学习进度 0 · 耗精 22 · 这一行在别的语言里长得多，牌子旁边放不下"
	for i: int in 30:
		row._process(0.02)
	check(row._aside_over and is_equal_approx(row._opened(), opened + LedgerRow.ASIDE_LINE) and is_equal_approx(row.custom_minimum_size.y, LedgerRow.LINE + row._opened()), "a long aside: its own line over the plates, the line taller by it")
	row.aside = ""
	row._process(0.02)
	# The keys go between the line and a companion at its foot; off paper those ways are let go.
	check(row.get_node_or_null(row.focus_neighbor_right) == beside and beside.get_node_or_null(beside.focus_neighbor_left) == row, "right of the line is its companion, left of it the line")
	# DECISIONS「手柄焦点区」: → from the rightmost companion stops (not back into the line around it).
	check(beside.get_node_or_null(beside.focus_neighbor_right) == beside, "right of the companion: nowhere")
	# The focus promised to a companion of a closed line: the line takes it, opens, hands it on.
	other.grab_focus()
	for i: int in 30:
		row._process(0.02)
		other._process(0.02)
	check(not beside.visible, "closed: the companion away")
	row.focus_companion(beside)
	check(row.has_focus(), "the line takes the focus first")
	for i: int in 30:
		row._process(0.02)
		other._process(0.02)
	check(beside.visible and beside.has_focus() and row.read(), "opened: the companion has the focus")
	row.grab_focus()
	beside.grab_focus()
	row._process(0.02)
	check(row.read() and beside.visible, "the focus on its companion keeps it open")
	other.grab_focus()
	for i: int in 30:
		row._process(0.02)
		other._process(0.02)
	check(not row.read() and other.read() and is_equal_approx(row.custom_minimum_size.y, LedgerRow.LINE) and other.custom_minimum_size.y > LedgerRow.LINE, "the next line read: this one closes, that one opens")
	other.disabled = true
	check(not other.read(), "a line that cannot be pressed does not open")
	# A teacher's route, with the same available width as the Russian page at 720p.
	var route := LedgerRow.new()
	route.theme = GameTheme.shared()
	route.title = "Кулак семьи Лю — ступенью выше"
	route.figure = "до ур. 20"
	route.note = "Основы рукопашного боя 16 · Кулак семьи Лю 16"
	route.act = "Открыть лист"
	route.aside = "Потенциал: около 89"
	route.ledger = true
	tree.root.add_child(route)
	route.size.x = 215.0
	route.wrap_caption()
	route.grab_focus()
	for i: int in 30:
		route._process(0.02)
	var figure_width := route.get_theme_default_font().get_string_size(route.figure, HORIZONTAL_ALIGNMENT_LEFT, -1, route.get_theme_default_font_size()).x
	check(route._title_lines != null and route._title_lines.get_line_count() > 1 and route._last_width + figure_width <= route.size.x, "the long title wraps clear of the target level")
	check(route.custom_minimum_size.y > LedgerRow.LINE + route._opened() and route.custom_minimum_size.y <= 187.0, "the open route fits above the teacher's reply")
	route.aside = "Только упражнения, без Потенциала"
	route.wrap_caption()
	route._process(0.02)
	check(route._aside_lines != null and route._aside_lines.get_line_count() == 2 and route.custom_minimum_size.y <= 187.0, "the practice cost gets two lines above the plate")
	route.size.x = 480.0
	# Give the aside at the foot a frame to move beside its plate again.
	for i: int in 3:
		await tree.process_frame
	check(route._title_lines == null and route._aside_lines == null and is_equal_approx(route.custom_minimum_size.y, LedgerRow.LINE + route._opened()), "the wider road fits on a single line again")
	route.queue_free()
	row.ledger = false
	check(not row.has_theme_stylebox_override("normal") and is_equal_approx(row.custom_minimum_size.y, row.plain_height) and beside.visible, "off paper again: the row it was")
	check(row.focus_neighbor_right.is_empty() and beside.focus_neighbor_left.is_empty() and beside.focus_neighbor_right.is_empty() and row.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING, "and the paper's ways between them are let go")
	holder.queue_free()
	await tree.process_frame


func _test_panel(tree: SceneTree) -> void:
	var panel := InteractionPanel.new()
	panel.size = Vector2(880, 500)
	tree.root.add_child(panel)
	await tree.process_frame
	var pressed: Array[String] = []
	# What the HUD does with a chosen option: 攻击 asks first, on a page.
	panel.chosen.connect(func(option: InteractionOption) -> void:
		pressed.append(option.label)
		if option.label == "攻击":
			panel.show_page("请确认"))
	var options: Array[InteractionOption] = [
		InteractionOption.new("购买", Callable(), "", true),
		InteractionOption.new("切磋", Callable(), "", false, "他伤得太重。"),
		InteractionOption.new("攻击", Callable()),
	]
	# One without a picture: the name hangs on a cloth.
	panel.set_portrait(null)
	panel.set_subject("野狗", true, &"", "")
	panel.show_look(true)
	panel.set_look("", "野狗")
	panel.show_thing(["稳赢：它远不是你的对手。"], ["一条野狗。"], options)
	await tree.process_frame
	check(panel.form() == InteractionPanel.Form.BANNER and panel.portrait() == null, "no picture: the name down the scroll")
	check(panel.shown() == [["购买", ""], ["切磋", "他伤得太重。"], ["攻击", ""]], "the bookmarks, 查看 not among them: %s" % [panel.shown()])
	var look: Button = panel.button_of("查看")
	check(look != null and look.button_pressed and panel.current().is_empty() and not panel.page_shown(), "查看 is a bookmark, the marked one on opening")
	check(panel.look_text().contains("一条野狗。") and panel.look_text().contains("稳赢"), "查看: the lines about it: %s" % panel.look_text())
	check(panel.finds_text()[3].contains("切磋：他伤得太重。") and panel.button_of("切磋").disabled and panel.button_of("切磋").tooltip_text == "他伤得太重。", "what cannot be done now is greyed, its reason on 查看 and the hover: %s" % [panel.finds_text()])
	check(not panel.press("切磋") and pressed.is_empty(), "a greyed bookmark is not pressed")
	check(panel.press("攻击") and pressed == ["攻击"] and panel.current() == "攻击", "a bookmark pressed: its option chosen")
	# Its page: titled with the bookmark's word, the two named over its question.
	var heading: Label = panel.find_child("Heading", true, false) as Label
	check(panel.page_shown() and heading.text == "攻击" and panel.button_of("攻击").button_pressed and not look.button_pressed, "the page is titled with its bookmark's word, that bookmark marked: %s" % heading.text)
	panel.show_versus("凌雪", [], "野狗", [], true)
	check(panel.versus_shown() == ["凌雪", "野狗"], "a fight's question names the two")
	panel.look_asked.connect(func() -> void: panel.show_look())
	look.pressed.emit()
	check(not panel.page_shown() and panel.versus_shown().is_empty() and look.button_pressed, "查看's bookmark: back on 查看, the two gone with the page")
	# What looking found.
	var topics: Array[String] = ["兵器屋", "春风快意刀"]
	var seen: Array[Array] = [[&"", "布衣"]]
	var sold: Array[StringName] = []
	panel.set_finds(seen, sold, topics)
	var finds: Array[String] = panel.finds_text()
	check(finds[0].contains("布衣") and finds[1].is_empty() and finds[2].contains("兵器屋") and finds[2].contains("春风快意刀"), "查看 lists what is seen on them and what can be asked; nothing sold, no line: %s" % [finds])
	# A long title: two lines at most, the whole in the hover.
	panel.set_subject("严廷殷", true, &"", LONG_TITLE)
	panel.show_look(true)
	panel.show_thing([], ["他是个将军。"], options)
	for i: int in 3:
		await tree.process_frame
	var kind: Label = panel.find_child("Kind", true, false) as Label
	check(kind.visible and kind.text == LONG_TITLE and kind.tooltip_text == LONG_TITLE and kind.max_lines_visible == 2 and kind.get_line_count() >= 2, "a long title wraps, two lines shown, the whole in the hover: %d lines" % kind.get_line_count())
	# A picture the window has no room for beside the paper (its whole pixels larger than the
	# popup: a small window) does not stand; the paper stays in the window, with its width.
	var picture := ImageTexture.create_from_image(Image.create(PersonPortraits.FULL_SIZE.x, PersonPortraits.FULL_SIZE.y, false, Image.FORMAT_RGBA8))
	panel.set_subject("柳淳风", true, &"", LONG_TITLE)
	panel.set_portrait(picture)
	panel.show_look(true)
	panel.show_thing([], ["他是个将军。"], options)
	for i: int in 3:
		await tree.process_frame
	var sheet: Control = panel.find_child("Paper", true, false) as Control
	var huge: bool = panel.portrait_size().x + InteractionPanel.PAPER_LEAST > panel.size.x
	check(huge and panel.portrait() == null and panel.form() == InteractionPanel.Form.PERSON, "a picture larger than the window leaves: %s in %s" % [panel.portrait_size(), panel.size])
	check(sheet.size.x >= InteractionPanel.PAPER_LEAST - 40.0 and sheet.position.x >= 0.0 and sheet.position.x + sheet.size.x <= panel.size.x + 1.0, "the paper keeps its width, inside the window: %s" % sheet.get_rect())
	panel.set_portrait(null)
	# An answer written under a long list (打听 with many topics): the page scrolls until the
	# answer's end shows, though the paper is still growing and the answer has no height yet
	# when it is asked for.
	panel.show_thing([], ["他是个将军。"], options)
	await tree.process_frame
	panel.press("攻击")
	await tree.process_frame
	var asked := VBoxContainer.new()
	for i: int in 14:
		var topic := Button.new()
		topic.text = "话题 %d" % i
		topic.custom_minimum_size.y = 40.0
		asked.add_child(topic)
	var answer := Label.new()
	answer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	answer.hide()
	asked.add_child(answer)
	panel.page_mount().add_child(asked)
	for i: int in 30:
		await tree.process_frame
	var area: ScrollContainer = panel.page_area() as ScrollContainer
	check(area != null and area.scroll_vertical == 0, "the list from its top")
	var first := asked.get_child(0) as Button
	first.grab_focus()
	for i: int in 3:
		await tree.process_frame
	area.scroll_vertical = 50
	for i: int in 3:
		await tree.process_frame
	check(area.scroll_vertical == 50, "the reader can scroll down immediately after focusing the first topic")
	# Resize after the initial focus tracking has stopped, as when a page grows under the focus.
	var choice := asked.get_child(4) as Button
	var full: Vector2 = panel.size
	first.custom_minimum_size.y = full.y
	choice.grab_focus()
	for i: int in 65:
		await tree.process_frame
	check(area.get_global_rect().grow(1).encloses(choice.get_global_rect()), "focused choice visible before resizing")
	panel.size.y -= 120.0
	for i: int in 65:
		await tree.process_frame
	check(choice.has_focus() and area.get_global_rect().grow(1).encloses(choice.get_global_rect()), "shrinking keeps the focused choice on the page")
	# The text above the choice takes fewer lines when the paper widens.
	first.custom_minimum_size.y = 40.0
	panel.size = full
	for i: int in 65:
		await tree.process_frame
	check(choice.has_focus() and area.get_global_rect().grow(1).encloses(choice.get_global_rect()), "the focused choice stays visible when the rows above shrink")
	area.scroll_vertical = 0
	for i: int in 5:
		await tree.process_frame
	check(area.scroll_vertical == 0, "after the resize the reader can scroll away from the focus")
	choice.release_focus()
	answer.text = "他接过信，看了很久，又折好还给你。".repeat(9)
	answer.show()
	# Written out letter by letter, as 打听's answer is: the label grows a line at a time.
	answer.visible_ratio = 0.0
	answer.create_tween().tween_property(answer, "visible_ratio", 1.0, 1.0)
	panel.reveal(answer)
	for i: int in 150:
		await tree.process_frame
	check(area.scroll_vertical > 0 and answer.size.y > 60.0 and answer.get_global_rect().end.y <= area.get_global_rect().end.y + 1.0, "the answer's end in view: scrolled %d, answer %s in %s" % [area.scroll_vertical, answer.get_global_rect(), area.get_global_rect()])
	# Written and still: the page is the reader's again.
	area.scroll_vertical = 0
	for i: int in 5:
		await tree.process_frame
	check(area.scroll_vertical == 0, "the reader scrolls back up: %d" % area.scroll_vertical)
	asked.queue_free()
	panel.show_look(true)
	await tree.process_frame
	# A thing: a slip, its actions plaques at its foot.
	panel.set_subject("桃符纸", false, &"", "杂物")
	panel.show_look(true)
	var take: Array[InteractionOption] = [InteractionOption.new("拾取", Callable())]
	panel.show_thing([], ["这是道士们用来画符的符纸。"], take)
	for i: int in 40:
		panel._process(0.05)
	await tree.process_frame
	var pick: Button = panel.button_of("拾取")
	check(panel.form() == InteractionPanel.Form.SLIP and pick != null and pick.visible and not look.visible, "a thing is a slip: its action a plaque, no 查看 bookmark")
	# Plaques that do not fit one row (three actions, long words in another language) wrap:
	# every one shown and inside the panel, none under 关闭.
	var turns: Array[InteractionOption] = []
	for word: String in ["Turn the dial clockwise", "Turn the dial counterclockwise", "Press the dial down"]:
		var turn := InteractionOption.new(word, Callable())
		turn.accent = true
		turns.append(turn)
	panel.show_thing([], ["一个凸起。"], turns)
	for i: int in 40:
		panel._process(0.05)
	await tree.process_frame
	await tree.process_frame
	var close: Control = panel.find_child("Close", true, false) as Control
	var plaques: Array[Button] = []
	for word: String in ["Turn the dial clockwise", "Turn the dial counterclockwise", "Press the dial down"]:
		plaques.append(panel.button_of(word))
	var rows_seen: Dictionary[float, bool] = {}
	var all_fit: bool = true
	for plaque: Button in plaques:
		rows_seen[plaque.position.y] = true
		all_fit = all_fit and plaque.visible and plaque.modulate.a == 1.0 and Rect2(Vector2.ZERO, panel.size).encloses(plaque.get_rect()) and not plaque.get_rect().intersects(close.get_rect())
	check(all_fit and rows_seen.size() >= 2, "three long plaques wrap into rows, all shown: %s" % [plaques.map(func(plaque: Button) -> Rect2: return plaque.get_rect())])
	check(not plaques[0].get_rect().intersects(plaques[1].get_rect()) and not plaques[1].get_rect().intersects(plaques[2].get_rect()), "none over another")
	panel.queue_free()
	await tree.process_frame
