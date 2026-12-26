extends RefCounted
## The menu window (owner, 2026-10-15; DECISIONS「菜单窗口」): seven tabs in
## place of the HUD's panels; the keys C, K, I, J, Q, E and L; the menu's questions over it;
## 系统 is the shell's pause and holds its buttons; under the other tabs the tree runs and world time is held.
## Its pages in the theme (界面重做 2).

const SHELL_SCENE: PackedScene = preload("res://scenes/application/application_shell.tscn")
const ShellTests := preload("res://tests/application/application_shell_test.gd")

var _assertions: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	await _test_first_open_starts_at_the_top(tree)
	await _test_tabs_and_keys(tree)
	await _test_interrupted_turns(tree)
	await _test_system_is_the_pause(tree)
	await _test_pages_dressed(tree)
	await _test_short_canvas(tree)
	return {"assertions": _assertions, "failures": _failures.duplicate()}


## The first time the window shows, its page is sorted after the focus landed on the
## first row, and the scroll that followed the focus stayed past the top: 布衣's name and
## its buttons were cut off (project review, 2026-10-17). Every opening starts at the top
## with the focused row whole, the first, after a tab switch, and after closing.
func _test_first_open_starts_at_the_top(tree: SceneTree) -> void:
	var session: WorldSessionController = load("res://scenes/world/oldpine/oldpine_world_session.tscn").instantiate()
	_check(session.configure_source_entry("背包", CharacterState.GENDER_MALE), "source setup")
	tree.root.add_child(session)
	await tree.process_frame
	await tree.process_frame
	var ui: SharedGameplayUI = session.shared_ui()
	var menu: GameMenu = ui.menu
	for opening: String in ["the first opening", "after a tab switch", "after closing"]:
		if opening == "after a tab switch":
			await _key(tree, KEY_E)
			await _frames(tree, 4)
			await _key(tree, KEY_Q)
		else:
			await _key(tree, KEY_I)
		await _frames(tree, 4)
		var scroll: ScrollContainer = menu._page_scroll
		var focused: Control = tree.root.gui_get_focus_owner()
		var rows: Node = menu.pages[GameMenu.Tab.INVENTORY].find_child("PlayerInventoryRows", true, false)
		var row: Control = null if rows == null or rows.get_child_count() == 0 else rows.get_child(0) as Control
		_check(menu.current_tab() == GameMenu.Tab.INVENTORY and row != null and focused != null and (row == focused or row.is_ancestor_of(focused)), "%s: 背包 with the focus on its first row" % opening)
		if row == null or focused == null:
			continue
		var view: Rect2 = scroll.get_global_rect()
		_check(scroll.scroll_vertical == 0, "%s: the page starts at the top (scrolled %d)" % [opening, scroll.scroll_vertical])
		_check(view.encloses(row.get_global_rect()) and view.encloses(focused.get_global_rect()), "%s: the row and its buttons are whole: %s in %s" % [opening, row.get_global_rect(), view])
		if opening == "after a tab switch":
			await _key(tree, KEY_I)
			await _frames(tree, 4)
	session.queue_free()
	await tree.process_frame


## A Session without a shell: the menu opens on its own and pauses nothing.
func _test_tabs_and_keys(tree: SceneTree) -> void:
	var session: WorldSessionController = load("res://scenes/world/oldpine/oldpine_world_session.tscn").instantiate()
	_check(session.configure_source_entry("菜单", CharacterState.GENDER_FEMALE), "source setup")
	tree.root.add_child(session)
	await tree.process_frame
	await tree.process_frame
	var ui: SharedGameplayUI = session.shared_ui()
	var menu: GameMenu = ui.menu
	var layout: SharedGameplayLayout = ui._presentation_layout
	var titles: Array[String] = []
	for button: Button in menu.tab_buttons:
		titles.append(button.text)
	_check(titles == ["角色", "武学", "背包", "任务", "地图", "声望", "百科", "系统"], "the eight tabs in order: %s" % [titles])
	_check(not menu.is_presented() and layout.menu_button.is_visible_in_tree() and layout.bar.find_child("Navigation", true, false) == null, "the HUD keeps one 菜单 entry, no row of panels")
	_check(layout.bar.find_child("PlaceChip", true, false) == null, "the card names no place: the room's text shows at the top (DECISIONS「说话和交互」)")

	await _key(tree, KEY_C)
	_check(menu.is_presented() and menu.current_tab() == GameMenu.Tab.CHARACTER and ui.character_sheet.is_visible_in_tree(), "C opens 角色")
	_check(ui.character_sheet_text().contains("菜单") and ui.character_sheet_text().contains("综合评价"), "角色 shows score.c's sheet: " + ui.character_sheet_text().left(80))
	_check(not tree.paused and session.world_simulation_gate().is_open(), "角色 leaves the world running")
	await _key(tree, KEY_E)
	_check(menu.current_tab() == GameMenu.Tab.MARTIAL_ARTS and ui.martial_arts_page().is_visible_in_tree(), "E: the next tab, 武学")
	await _key(tree, KEY_Q)
	await _key(tree, KEY_Q)
	_check(menu.current_tab() == GameMenu.Tab.SYSTEM and menu.system_mount.is_visible_in_tree() and not tree.paused, "Q wraps to 系统 (no shell: nothing to pause)")
	await _key(tree, KEY_I)
	_check(menu.current_tab() == GameMenu.Tab.INVENTORY and ui.inventory_is_open() and ui.inventory_rows().size() == 1, "I: 背包 with the cloth")
	var bag: PlayerInventoryPanel = ui.inventory_panel
	_check(bag.section_bar.is_visible_in_tree() and bag.purse_button.is_visible_in_tree() and bag.burden_label.is_visible_in_tree(), "背包 shows its sections, the 钱袋 and 负重")
	_check(bag.selected_item() == ui.inventory_rows()[0].item_instance_id and bag.inspection_display().begins_with("布衣"), "背包 opens reading its first row, no 观察 to press")
	await _key(tree, KEY_J)
	_check(menu.current_tab() == GameMenu.Tab.JOURNAL and not ui.inventory_is_open(), "J: 任务; the 背包 no longer counts as open")
	# 任务系统: 朱鸿雪's lines stand under the 差事 column only while she gave a task.
	_check(ui.quest_page.task_lines().is_empty() and not ui.quest_page.shown_text().contains("你现在的任务") and not ui.combat_log.is_visible_in_tree(), "任务: no quest.c lines without a task; the log waits behind its row")
	ui.quest_page.show_log()
	await _frames(tree, 2)
	_check(ui.quest_page.chosen() == QuestPage.KEY_LOG and ui.combat_log.is_visible_in_tree(), "消息记录: its row shows the log")
	await _key(tree, KEY_J)
	_check(not menu.is_presented(), "the shown tab's key closes the menu")
	# 声望 (DECISIONS「声望页」): the menu fills the page from the player; keys start on the chosen
	# house's banner, and going along the beam chooses the next house.
	var known: CharacterState = session.player_runtime().state
	known.marks["程不平写了信"] = 1
	known.marks["进了逆灵宫"] = 1
	menu.present(GameMenu.Tab.STANDING)
	await _frames(tree, 4)
	var standing: StandingPage = ui.standing_page
	_check(standing.is_visible_in_tree() and standing.banners.size() == 2 and standing.chosen() == &"court", "声望: a banner for each house that has something to say, the first chosen (%s)" % [standing.house_ids()])
	_check(tree.root.gui_get_focus_owner() == standing.banner(&"court"), "声望: keys start on the chosen banner (%s)" % tree.root.gui_get_focus_owner())
	await _key(tree, KEY_RIGHT)
	await _frames(tree, 2)
	_check(standing.chosen() == &"niling" and tree.root.gui_get_focus_owner() == standing.banner(&"niling") and standing.shown_text().contains("你进过那座黑砖道观。"), "声望: right along the beam chooses the next house")
	known.marks.erase("程不平写了信")
	known.marks.erase("进了逆灵宫")
	ui.dismiss_current_panel()
	_check(not menu.is_presented(), "Back closes 声望")

	ui.open_martial_arts()
	ui.ask_first("确定吗？", "确定", func() -> void: pass)
	_check(ui.is_asking() and menu.is_presented() and layout.frame.get_parent() == menu.root and layout.barrier.get_parent() == menu.root, "the menu's question shows over it")
	ui.confirm_prompt.cancel_button.pressed.emit()
	_check(not layout.frame.visible and menu.is_presented() and menu.current_tab() == GameMenu.Tab.MARTIAL_ARTS, "取消 goes back to the page")
	ui.open_look()
	_check(not menu.is_presented() and layout.frame.visible and layout._content == layout.room and layout.frame.get_parent() == layout.overlay, "观察 replaces the menu; the frame is home")
	ui.dismiss_current_panel()
	ui.open_supplies()
	_check(menu.is_presented() and menu.current_tab() == GameMenu.Tab.INVENTORY and bag.current_section() == InventorySections.Section.SUPPLIES, "补给 is 背包's 补给 section")
	bag.show_section(InventorySections.Section.ALL)
	ui.dismiss_current_panel()
	_check(not menu.is_presented(), "Back with only the menu open closes it")
	await _key(tree, KEY_L)
	_check(layout.frame.visible and layout._content == layout.room, "L is 观察")
	await _test_room_note(tree, ui)

	# World time stands still while the menu is open (owner, 2026-10-15); the player's
	# actions still work and their own busy wears down.
	var cadence: PlayerRecoveryCadence = session.player_recovery_cadence()
	var runtime: WorldPlayerRuntimeState = session.player_runtime()
	ui.open_character()
	var before: float = cadence.accumulated_seconds
	session._process(1.5)
	_check(session.world_time_held() and cadence.accumulated_seconds == before, "the open menu holds world time: the heart beat waits")
	runtime.busy.start_busy(2)
	for beat: int in 3:
		session._process(2.0)
	_check(not runtime.busy.is_busy(), "the player's own busy still wears down under the menu")
	var held_at: float = cadence.accumulated_seconds
	var vitality_before: int = runtime.state.vitality.current
	runtime.busy.start_busy(1)
	session._process(9.0)
	_check(not runtime.busy.is_busy() and cadence.accumulated_seconds < 2.0 and runtime.state.vitality.current == vitality_before, "a long frame under the menu spends only busy's beat: %.2f -> %.2f" % [held_at, cadence.accumulated_seconds])
	runtime.set_life_status(CharacterRuntimeLifeStatus.Value.UNCONSCIOUS) # TEST-ONLY
	_check(not session.world_time_held(), "a player who cannot act holds no time, menu or not")
	runtime.set_life_status(CharacterRuntimeLifeStatus.Value.ACTIVE)
	before = cadence.accumulated_seconds
	ui.menu.show_tab(GameMenu.Tab.MARTIAL_ARTS)
	session.martial_arts().exercise(30)
	_check(ui.log_lines().back() == "你必须先用 enable 选择你要用的内功心法。", "a 武学 action still answers under the held time")
	ui.menu.close()
	session._process(1.5)
	_check(not session.world_time_held() and cadence.accumulated_seconds != before, "the menu closed: world time runs again")

	menu.begin_pause_view(true)
	var shown: Array[int] = []
	for tab: int in menu.tab_buttons.size():
		if menu.tab_buttons[tab].visible:
			shown.append(tab)
	_check(shown == [GameMenu.Tab.SYSTEM] and menu.fight_hint.visible, "in a fight the pause shows only 系统")
	await _key(tree, KEY_Q)
	_check(menu.current_tab() == GameMenu.Tab.SYSTEM, "and Q/E stay there")
	menu.end_pause_view()
	_check(not menu.is_presented() and not menu.system_only(), "the pause ends, the menu closes")
	session.queue_free()
	await tree.process_frame


## Interrupt the opening, step through several pages in one frame, then close mid-turn.
func _test_interrupted_turns(tree: SceneTree) -> void:
	var session: WorldSessionController = load("res://scenes/world/oldpine/oldpine_world_session.tscn").instantiate()
	_check(session.configure_source_entry("切页", CharacterState.GENDER_MALE), "source setup for menu motion")
	tree.root.add_child(session)
	await _frames(tree, 2)
	var ui: SharedGameplayUI = session.shared_ui()
	var menu: GameMenu = ui.menu
	TestFeel.use()
	menu.open(GameMenu.Tab.CHARACTER)
	_check(ui.character_sheet.portrait.unrolled < 1.0 and menu.root.modulate.a == 0.0, "from the world: the opening plays")
	menu.step_tab(1)
	var arts: MartialArtsPage = ui.martial_arts_page()
	_check(menu.root.modulate.a == 1.0 and arts._scroll._roll == 1.0 and arts.chart_view._reveal == 1.0, "the first step finishes the opening and shows the whole chart")
	_check(menu._page_rows.modulate.a > 0.8 and menu._page_rows.modulate.a < 1.0 and not MenuMotion.switching(arts), "a light turn, already accepting input")
	menu.step_tab(1)
	var bag: BagCloth = ui.inventory_panel.cloth
	_check(bag.tag.modulate.a == 1.0 and bag.list_scroll.modulate.a == 1.0 and menu._page_rows.modulate.a == 1.0, "rapid steps: the bag and its contents stand still")
	menu.step_tab(-1)
	menu.step_tab(-1)
	_check(ui.character_sheet.seal.struck == 1.0 and ui.character_sheet.portrait.unrolled == 1.0, "returning to the character does not replay the seal")
	menu.step_tab(-1)
	_check(not menu.system_page.opening() and BrushBox.hand_of(menu.tab_buttons[GameMenu.Tab.SYSTEM]).direction == -1, "wrapping left to system: plaques ready, brush follows")
	menu.step_tab(1)
	_check(BrushBox.hand_of(menu.tab_buttons[GameMenu.Tab.CHARACTER]).direction == 1, "wrapping right writes from the left")
	await _frames(tree, 12)
	_check(ui.character_sheet.is_ancestor_of(tree.root.gui_get_focus_owner()) and menu._page_rows.modulate.a == 1.0, "focus and ink stay on the last page")
	menu.show_tab(GameMenu.Tab.INVENTORY)
	menu.close()
	_check(not menu.visible and menu._page_rows.modulate.a == 1.0 and menu._page_rows._turn == null, "closing mid-turn releases the menu immediately")
	menu.open(GameMenu.Tab.INVENTORY)
	_check(bag.tag.modulate.a == 0.0, "a fresh opening lays out the cloth again")
	await _frames(tree, 2)
	await _key(tree, KEY_DOWN)
	_check(bag.tag.modulate.a == 1.0 and bag.list_scroll.modulate.a == 1.0 and menu.root.modulate.a == 1.0, "reading before the bag opens finishes it immediately")
	menu.close()
	menu.open(GameMenu.Tab.MARTIAL_ARTS)
	await _frames(tree, 2)
	_check(arts._scroll._roll < 1.0 and arts.chart_view._reveal < 1.0, "initial focus leaves the martial opening playing")
	await _key(tree, KEY_RIGHT)
	_check(arts._scroll._roll == 1.0 and arts.chart_view._reveal == 1.0, "real navigation uncovers the martial page")
	menu.close()
	TestFeel.restore()
	menu.open(GameMenu.Tab.CHARACTER)
	menu.step_tab(1)
	_check(menu._page_rows.modulate.a == 1.0 and menu._page_rows._turn == null, "feel off: no page tween")
	menu.close()
	session.queue_free()
	await tree.process_frame


## The game's shell: 系统 pauses and shows the pause's buttons; leaving it resumes.
func _test_system_is_the_pause(tree: SceneTree) -> void:
	var shell: ApplicationShellController = SHELL_SCENE.instantiate()
	_check(shell.configure_before_start(GameSaveStorageProfile.isolated_test("game-menu"), ShellTests.MemoryFiles.new(), null, ShellTests.MemoryFiles.new()), "shell configures")
	tree.root.add_child(shell)
	await _frames(tree, 3)
	_check(PublicNewGameTestFixture.request(shell), "New Game")
	await _frames(tree, 3)
	if shell.shell_state().mode() == ApplicationShellState.Mode.RESULT:
		PublicNewGameTestFixture.confirm(shell)
		await _frames(tree, 3)
	var session: WorldSessionController = shell.runtime_host().current_session()
	_check(session != null and shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING, "playing")
	if session == null:
		shell.queue_free()
		return
	var ui: SharedGameplayUI = session.shared_ui()
	var menu: GameMenu = ui.menu
	ui.open_character()
	_check(menu.is_presented() and not tree.paused and session.world_time_held() and shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING, "角色 opens with world time held, the tree running")
	await _frames(tree, 2)
	var card: Control = ui._presentation_layout.bar
	_check(card.is_visible_in_tree(), "角色: the status card stays behind the menu")
	TestFeel.use()
	menu.tab_buttons[GameMenu.Tab.SYSTEM].pressed.emit()
	_check(tree.paused and shell.shell_state().mode() == ApplicationShellState.Mode.PAUSED and menu.in_pause_view() and menu.current_tab() == GameMenu.Tab.SYSTEM, "系统 pauses the world")
	_check(not menu.system_page.opening() and shell.resume_button.modulate.a == 1.0, "switching into the real pause skips the long deal")
	await _frames(tree, 2)
	_check(card.is_visible_in_tree() and ui.visible, "系统 (the pause): the status card stays behind the menu, as on the other tabs")
	_check(shell.menu_hosted() and shell.pause_visible() and not shell.pause_panel.visible and menu.system_mount.is_ancestor_of(shell.resume_button), "系统 holds the pause's buttons")
	menu.tab_buttons[GameMenu.Tab.INVENTORY].pressed.emit()
	_check(not tree.paused and session.world_time_held() and shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING and menu.is_presented() and menu.current_tab() == GameMenu.Tab.INVENTORY, "another tab leaves the shell's pause; world time stays held")
	_check(shell.pause_panel.is_ancestor_of(shell.resume_button) and not shell.menu_hosted(), "the buttons go home")
	await _key(tree, KEY_ESCAPE)
	_check(not menu.is_presented() and not tree.paused and not session.world_time_held(), "Esc closes the menu; world time runs")
	await _key(tree, KEY_ESCAPE)
	_check(tree.paused and menu.is_presented() and menu.current_tab() == GameMenu.Tab.SYSTEM and shell.menu_hosted(), "Esc on the open world is the pause: the menu on 系统")
	_check(menu.system_page.opening(), "pausing from the world keeps the deal")
	await _frames(tree, 2)
	_check(shell.get_viewport().gui_get_focus_owner() == shell.resume_button, "继续 has the focus, as in the pause panel")
	await _key(tree, KEY_DOWN)
	_check(not menu.system_page.opening() and shell.save_button.has_focus() and shell.save_button.modulate.a == 1.0, "one down press finishes the deal and reaches the visible save button")
	_check(shell.request_settings_from_pause() and not shell.menu_hosted() and menu.is_presented(), "设置 from 系统: the menu waits under it")
	_check(shell.cancel_settings() and shell.menu_hosted() and menu.current_tab() == GameMenu.Tab.SYSTEM, "back to 系统")
	_check(not menu.system_page.opening() and menu._page_rows.modulate.a >= 0.8 and menu._page_rows.modulate.a < 1.0, "settings returns to the settled pause page")
	TestFeel.restore()
	await _key(tree, KEY_ESCAPE)
	_check(not tree.paused and not menu.is_presented() and shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING, "Esc in the pause resumes and closes")
	await _key(tree, KEY_K)
	_check(menu.is_presented() and menu.current_tab() == GameMenu.Tab.MARTIAL_ARTS and not tree.paused, "K: 武学 over the running world")
	ui.ask_first("确定吗？", "确定", func() -> void: pass)
	await _key(tree, KEY_ESCAPE)
	_check(not ui.is_asking() and menu.is_presented() and menu.current_tab() == GameMenu.Tab.MARTIAL_ARTS and not tree.paused, "Esc on the menu's question drops only the question")
	ui.ask_first("确定吗？", "确定", func() -> void: pass)
	_check(shell.request_pause() and not ui.is_asking() and not ui._presentation_layout.frame.visible and menu.current_tab() == GameMenu.Tab.SYSTEM, "the pause drops a question asked over a gameplay tab")
	await _key(tree, KEY_K)
	_check(not tree.paused and menu.is_presented() and menu.current_tab() == GameMenu.Tab.MARTIAL_ARTS, "K in the pause resumes on 武学")
	shell.resume_button.pressed.emit()
	_check(menu.is_presented() and not tree.paused, "继续 at home does nothing while playing")
	menu.close()
	shell.queue_free()
	await tree.process_frame


## 界面重做 2 (DECISIONS「界面样式」): the window and its tabs in the theme, the HUD's card
## and toasts out of the way while it is open; 角色 in recesses with 历练 under 身份; 武学 in
## two columns of cards (a section with nothing in it gone); 背包's inspection beside the
## list, its actions as chips; 任务's quests as cards and the log in its own; 系统's
## buttons a column in the middle.
func _test_pages_dressed(tree: SceneTree) -> void:
	var session: WorldSessionController = load("res://scenes/world/oldpine/oldpine_world_session.tscn").instantiate()
	_check(session.configure_source_entry("样式", CharacterState.GENDER_FEMALE), "source setup")
	tree.root.add_child(session)
	await _frames(tree, 2)
	var ui: SharedGameplayUI = session.shared_ui()
	var menu: GameMenu = ui.menu
	var layout: SharedGameplayLayout = ui._presentation_layout
	menu.open(GameMenu.Tab.CHARACTER)
	await _frames(tree, 4)
	_check(menu.root.theme == GameTheme.shared() and menu.window.theme_type_variation == &"MenuWindow", "the window is the theme's")
	_check(menu.tab_buttons.all(func(button: Button) -> bool: return button.theme_type_variation == &"TabButton"), "its tabs are tab buttons")
	_check(is_zero_approx(layout.bar.modulate.a) and is_zero_approx(layout.toasts.modulate.a), "the status card and the toasts step back")
	var sheet: CharacterSheet = ui.character_sheet
	var gifts := sheet.find_child("Nature", true, false) as PanelContainer
	var deeds := sheet.find_child("Milestones", true, false) as PanelContainer
	_check(gifts.theme_type_variation == &"WellPanel" and deeds.theme_type_variation == &"WellPanel", "角色's blocks are recesses")
	_check(is_equal_approx(deeds.global_position.x, gifts.global_position.x) and deeds.global_position.y > gifts.global_position.y, "历练 stands under 天赋")
	menu.show_tab(GameMenu.Tab.MARTIAL_ARTS)
	await _frames(tree, 4)
	var arts: MartialArtsPage = ui.martial_arts_page()
	var tree_well: Control = arts.chart_scroll.get_parent().get_parent() as Control
	_check(tree_well is PanelContainer and arts.card is PanelContainer and tree_well.global_position.x < arts.card.global_position.x and is_equal_approx(tree_well.global_position.y, arts.card.global_position.y), "武学: the 武学谱 on the left, the chosen entry's card on the right")
	_check(not arts.cultivation.is_visible_in_tree() or arts.chosen.begins_with("cap:"), "修炼 only on the 内力上限 card")
	_check(menu.window.size == _map_window_size(menu), "every tab as large as 地图")
	menu.show_tab(GameMenu.Tab.INVENTORY)
	await _frames(tree, 4)
	var panel: PlayerInventoryPanel = ui.inventory_panel
	var row: Control = panel.row_container.get_child(0) as Control
	var chips: Array[Node] = panel.action_rows.find_children("*", "Button", true, false)
	_check(row is Button and (row as Button).theme_type_variation == &"BagRowButton" and not chips.is_empty() and chips.all(func(chip: Node) -> bool: return (chip as Button).theme_type_variation == &"ChipButton"), "背包: rows to read, the actions as chips beside them")
	_check(chips.all(func(chip: Node) -> bool: return (chip as Button).text != "观察" and not (chip as Button).text.begins_with("给")), "no 观察 and no 给 in the 背包")
	_check(panel.inspect_well.is_visible_in_tree() and panel.inspect_well.global_position.x >= row.get_global_rect().end.x and not panel.inspection_display().is_empty(), "the item read beside the list")
	var first_chip: Button = chips[0] as Button
	_check(first_chip.get_node_or_null(first_chip.focus_neighbor_left) == row and row.get_node_or_null((row as Button).focus_neighbor_right) == first_chip, "keys and pad: left from an action goes back to the row read, right from the row to its first action")
	var reading: StringName = panel.selected_item()
	panel.section_buttons[panel.current_section()].pressed.emit()
	_check(panel.selected_item() == reading and panel.current_section() == InventorySections.Section.ALL, "the section shown pressed again keeps what is read")
	panel.show_section(InventorySections.Section.QUEST)
	_check(panel.listed_rows().is_empty() and panel.selected_item().is_empty(), "an empty section lists and reads nothing")
	panel.select_item(reading)
	_check(panel.current_section() == InventorySections.Section.ALL and panel.selected_item() == reading and panel.row_buttons[reading].button_pressed, "reading a thing another section lists shows 全部")
	var carried: Array[PlayerInventoryRowProjection] = ui.inventory_rows()
	panel.show_inventory([] as Array[PlayerInventoryRowProjection])
	await _frames(tree, 2)
	_check(panel.empty_label.is_visible_in_tree() and not panel.row_scroll.visible and panel.empty_label.global_position.y < panel.purse_button.global_position.y - 100.0 and panel.inspection_display().is_empty(), "nothing carried: the empty line at the top, the empty list gone, nothing read")
	panel.show_inventory(carried)
	await _frames(tree, 2)
	_check(panel.row_scroll.is_visible_in_tree() and not panel.empty_label.visible, "things again: the list comes back")
	menu.show_tab(GameMenu.Tab.JOURNAL)
	await _frames(tree, 4)
	var wells: Array[Node] = ui.quest_page.find_children("*Well", "PanelContainer", true, false)
	_check(wells.size() == 3 and wells.all(func(well: Node) -> bool: return (well as Control).theme_type_variation == &"WellPanel"), "任务: the index, the chosen thing and the log each in a recess (%d)" % wells.size())
	_check(ui.combat_log.get_parent().get_parent().name == "LogWell", "the log in a recess of its own")
	var state: CharacterState = session.player_runtime().state
	ui.quest_page.fill(state, "", "你现在的任务是杀『宝官』。")
	ui.quest_page.choose(QuestPage.KEY_TASK)
	var task_line: Label = ui.quest_page.detail.get_node_or_null("Line") as Label
	_check(ui.quest_page.task_lines().begins_with("你现在的任务") and ui.quest_page.shown_text().contains("差事\n你现在的任务") and task_line != null and task_line.text.begins_with("你现在的任务"), "朱鸿雪's task: a row of its own under 差事")
	ui.quest_page.set_task_lines("你现在的任务是杀『宝官』。\n你还有一分去完成它。")
	task_line = ui.quest_page.detail.get_node_or_null("Line") as Label
	_check(ui.quest_page.task_lines().ends_with("你还有一分去完成它。") and ui.quest_page.chosen() == QuestPage.KEY_TASK and task_line != null and ui.quest_page.detail.get_child_count() == 3, "its time left moves on where it stands")
	ui.quest_page.fill(state, "", "")
	_check(ui.quest_page.task_lines().is_empty() and ui.quest_page.chosen() != QuestPage.KEY_TASK and not ui.quest_page.shown_text().contains("你现在的任务"), "the task over: its row and its lines go (the refresh compares them)")
	menu.show_tab(GameMenu.Tab.SYSTEM)
	await _frames(tree, 4)
	var mount: Rect2 = menu.system_mount.get_global_rect()
	var window: Rect2 = menu.window.get_global_rect()
	_check(is_equal_approx(mount.size.x, SystemPage.COLUMN_ALONE) and absf(mount.get_center().x - window.get_center().x) < 12.0, "系统 without the shell's pause (nothing to say on the paper): a column in the middle: %s in %s" % [mount, window])
	menu.close()
	await _frames(tree, 2)
	_check(not menu.is_presented() and is_equal_approx(layout.bar.modulate.a, 1.0) and is_equal_approx(layout.toasts.modulate.a, 1.0), "closed: the card and toasts come back")
	session.queue_free()
	await tree.process_frame


## Observe is a note beside the HUD. The paper stays put as the reader scrolls.
func _test_room_note(tree: SceneTree, ui: SharedGameplayUI) -> void:
	var layout := ui._presentation_layout
	var note := layout.room
	var zone := ui.card.current_zone()
	var original := layout._panel_metrics
	var view := Rect2(0, 0, 960, 540)
	layout._reflow(SafeAreaMetrics.new(view, view, false, false, 1.3333))
	await _frames(tree, 5)
	_check(note.title.text == zone.display_name and note.prose.text.contains(SharedUiMessageLog.room_prose(ui.card.room_description(zone))), "观察 uses the current place and its authored lines")
	_check(not layout._heading_row.visible and note.close_button.has_focus(), "the note has its own close button and no shared heading")
	_check(layout.frame.position.y == 16 and layout.frame.get_rect().end.x == 944 and not layout.frame.get_rect().intersects(layout.bar.get_rect()), "720p: top right, clear of the status card")
	# TEST-ONLY: a long translation, with outdoor sky at the very end.
	note.fill("三叉路口", "路旁有树。".repeat(180), "天色渐晚。")
	layout._apply_frame_width()
	await _frames(tree, 5)
	var button := note.close_button.get_global_rect()
	_check(view.encloses(button) and note.prose.text.ends_with("天色渐晚。") and PadSupport.scroll_target(tree) == note.scroll, "the long description takes the right stick")
	PadSupport.scroll(note.scroll, 10000)
	await _frames(tree, 2)
	_check(note.scroll.scroll_vertical > 0 and button == note.close_button.get_global_rect(), "the close button stays put while reading")
	var narrow := Rect2(0, 0, 480, 320)
	layout._reflow(SafeAreaMetrics.new(narrow, narrow))
	await _frames(tree, 4)
	_check(narrow.encloses(layout.frame.get_rect()) and layout.frame.get_global_rect().encloses(note.close_button.get_global_rect()) and note.close_button.size.y >= 64, "compact screen: paper and touch-sized close stay inside")
	layout._reflow(original)
	note.close_button.pressed.emit()
	await _frames(tree, 20)
	_check(not ui.panel_open(), "the close button folds the note away")
	ui.open_look()
	await _frames(tree, 3)
	_check(note.scroll.scroll_vertical == 0, "reopening starts at the top")
	layout._frame_layout.dismiss_requested.emit()
	ui.ask_first("确定吗？", "确定", func() -> void: pass)
	await _frames(tree, 20)
	var slip := ui.confirm_prompt as QuestionSlip
	_check(ui.is_asking() and layout.frame.visible and layout._content == slip, "a pending fold cannot close a replacement question")
	_check(not layout._heading_row.visible and slip._title.is_visible_in_tree() and slip.cancel_button.has_focus(), "the question keeps its own heading and safe focus")
	ui.confirm_prompt.cancel_button.pressed.emit()


## DECISIONS「小屏菜单排法」: on a short canvas (960×540: 1280×720 at 界面缩放 4/3) the window
## takes nearly all of it; the tabs keep one row whatever the language: their names while those
## fit beside 关闭, else their pictures with the shown page's name only.
func _test_short_canvas(tree: SceneTree) -> void:
	var window: Vector2i = tree.root.size
	var factor: float = tree.root.content_scale_factor
	tree.root.size = Vector2i(1280, 720)
	var session: WorldSessionController = load("res://scenes/world/oldpine/oldpine_world_session.tscn").instantiate()
	_check(session.configure_source_entry("小屏", CharacterState.GENDER_FEMALE), "source setup")
	tree.root.add_child(session)
	await _frames(tree, 4)
	var menu: GameMenu = session.shared_ui().menu
	var language := LocalizationService.new()
	for small: bool in [false, true]:
		var size: String = "960×540" if small else "1280×720"
		tree.root.content_scale_factor = 4.0 / 3.0 if small else 1.0
		await _frames(tree, 3)
		menu.open(GameMenu.Tab.CHARACTER)
		await _frames(tree, 6)
		var canvas: Vector2 = menu.root.get_viewport_rect().size
		var edge: float = menu.window.position.y
		_check(small == (edge < GameMenu.MAP_MARGIN + SafeAreaMetrics.PADDING), "%s: the window keeps %s of the canvas free at its edge (%s of %s)" % [size, "little" if small else "a margin", menu.window.get_rect(), canvas])
		for code: String in ["zh_CN", "en", "ru"]:
			if code == "zh_CN":
				language.release()
			else:
				language.apply(code)
			await _frames(tree, 6)
			var row: Control = menu.tab_row()
			var one_row: bool = row.size.y <= GameMenu.TAB_SIZE.y + 2.0
			var wanted_icons: bool = menu.names_width() > row.size.x + 1.0
			_check(menu.icons_only() == wanted_icons, "%s %s: pictures only when the names do not fit (%s: names %d in %d)" % [size, code, menu.icons_only(), int(menu.names_width()), int(row.size.x)])
			_check(one_row, "%s %s: the tabs keep one row (%s)" % [size, code, row.size])
			_check(menu.close_button.get_global_rect().end.x <= menu.window.get_global_rect().end.x, "%s %s: 关闭 stays inside the window" % [size, code])
			for tab: int in menu.tab_buttons.size():
				var button: Button = menu.tab_buttons[tab]
				if not button.visible:
					continue
				var named: bool = not menu.icons_only() or tab == menu.current_tab()
				_check((button.text == GameMenu.TAB_TITLES[tab]) == named and (button.icon != null) == menu.icons_only() and (button.tooltip_text == GameMenu.TAB_TITLES[tab]) == (not named), "%s %s: tab %d shows %s" % [size, code, tab, "its name" if named else "its picture, its name on hover"])
				_check(button.get_theme_font_size("font_size") >= GameTheme.BODY_SIZE, "%s %s: tab %d is not drawn small" % [size, code, tab])
			await _test_pages_whole(tree, menu, "%s %s" % [size, code])
			if small and code == "ru":
				_check(menu.icons_only(), "960×540 ru: the Russian names do not fit: pictures")
				# The shown page's name follows the page.
				menu.show_tab(GameMenu.Tab.INVENTORY)
				await _frames(tree, 4)
				_check(menu.tab_buttons[GameMenu.Tab.INVENTORY].text == GameMenu.TAB_TITLES[GameMenu.Tab.INVENTORY] and menu.tab_buttons[GameMenu.Tab.CHARACTER].text.is_empty() and menu.tab_row().size.y <= GameMenu.TAB_SIZE.y + 2.0, "960×540 ru: the name moves to the shown page, still one row")
				menu.show_tab(GameMenu.Tab.CHARACTER)
				await _frames(tree, 2)
			if code == "zh_CN":
				_check(not menu.icons_only(), "%s zh: the Chinese names fit: no pictures" % size)
		language.release()
		menu.close()
		await _frames(tree, 2)
	# Shrinking the Russian page used to squeeze the star before the wells stacked.
	# Let the window set the canvas instead of stretching the project's 1280×720.
	var original_scale: Vector2i = tree.root.content_scale_size
	tree.root.content_scale_size = Vector2i.ZERO
	tree.root.size = Vector2i(1920, 1080)
	tree.root.content_scale_factor = 4.0 / 3.0
	language.apply("ru")
	await _frames(tree, 3)
	menu.open(GameMenu.Tab.CHARACTER)
	await _frames(tree, 6)
	await _test_pages_whole(tree, menu, "1440×810 ru")
	var sheet: CharacterSheet = session.shared_ui().character_sheet
	_check(sheet.get_node("Nature").position.x > 0.0, "1920×1080 ru: the star fits beside the scroll")
	_check(not session.shared_ui().martial_arts_page().compact(), "1920×1080: the sheet fits beside the chart")
	for resized: Vector2i in [Vector2i(1600, 900), Vector2i(1536, 864), Vector2i(1366, 768)]:
		tree.root.size = resized
		await _frames(tree, 6)
		_check(absf(menu.root.get_viewport_rect().size.x - resized.x * 0.75) <= 1.0, "%s: checked at standard UI scale" % resized)
		_test_gifts(menu, "%s ru" % resized)
		_check(session.shared_ui().martial_arts_page().compact(), "%s: the chart can use the whole book" % resized)
	tree.root.content_scale_size = original_scale
	language.release()
	menu.close()
	await _frames(tree, 2)
	for tab: int in GameMenu.TAB_TITLES.size():
		var image: Image = MenuTabIcons.image(tab)
		var dots: int = 0
		for y: int in image.get_height():
			for x: int in image.get_width():
				dots += 1 if image.get_pixel(x, y).a > 0.0 else 0
		_check(MenuTabIcons.texture(tab) != null and image.get_size() == Vector2i(MenuTabIcons.SIDE, MenuTabIcons.SIDE) and dots > 20, "page %d has a picture on the pixel grid (%d dots)" % [tab, dots])
	tree.root.content_scale_factor = factor
	tree.root.size = window
	session.queue_free()
	await _frames(tree, 2)


func _key(tree: SceneTree, keycode: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode # As the OS sends it: the letter keys are bound by position.
		event.pressed = pressed
		tree.root.push_input(event)
	await tree.process_frame


func _frames(tree: SceneTree, count: int) -> void:
	for index: int in count:
		await tree.process_frame


## DECISIONS「小屏各页」: no page draws a name in a smaller face where the page has the room to
## give it. 角色: each gift's name and number beside the star (PairCell draws a pair that has no
## room at 12); 百科: each section's tab.
func _test_gifts(menu: GameMenu, at: String) -> void:
	var sheet := menu.pages[GameMenu.Tab.CHARACTER] as CharacterSheet
	var font: Font = GameTheme.text_font()
	for stat_id: StringName in sheet.star.cells:
		var cell := sheet.star.cells[stat_id] as PairCell
		var asked: float = font.get_string_size(cell.pair_name + cell.pair_value, HORIZONTAL_ALIGNMENT_LEFT, -1, GameTheme.BODY_SIZE).x + 2.0 * PairCell.PAD + 8.0
		_check(asked <= cell.size.x + 0.5, "%s: 天赋 %s has its room beside the star (%d in %d)" % [at, stat_id, int(asked), int(cell.size.x)])
	_check(sheet.star.get_global_rect().end.x <= sheet.get_global_rect().end.x + 0.5, "%s: the star stays on the page" % at)
	var gear: Control = sheet.get_node("Gear")
	_check(gear.size.x >= CharacterSheet.GEAR_LEAST - 0.5, "%s: 装备 keeps its least width (%d)" % [at, int(gear.size.x)])


func _test_pages_whole(tree: SceneTree, menu: GameMenu, at: String) -> void:
	_test_gifts(menu, at)
	menu.show_tab(GameMenu.Tab.CODEX)
	await _frames(tree, 4)
	var codex := menu.pages[GameMenu.Tab.CODEX] as CodexPage
	for tab: Button in codex.section_buttons:
		_check(tab.get_theme_font_size("font_size") >= GameTheme.BODY_SIZE, "%s: 百科's tab %s is not drawn small (%d)" % [at, tab.text, tab.get_theme_font_size("font_size")])
	menu.show_tab(GameMenu.Tab.CHARACTER)
	await _frames(tree, 3)


## The window on 地图 (DECISIONS「菜单统一大小」: every tab takes that size).
func _map_window_size(menu: GameMenu) -> Vector2:
	var shown: int = menu.current_tab()
	menu.show_tab(GameMenu.Tab.MAP)
	var size: Vector2 = menu.window.size
	menu.show_tab(shown)
	return size


func _check(value: bool, message: String) -> void:
	_assertions += 1
	if not value:
		_failures.append(message)
