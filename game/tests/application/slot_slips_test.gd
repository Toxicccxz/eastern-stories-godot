extends RefCounted

## 存档栏「帖上直接点」(DECISIONS「存档栏」): a slot is saved to and read from its slip. The
## panel alone on a sheet of its own (the title's 读取存档: the slips one under another in the
## slots' order, the stops over them, where the keys go, a window as small as 853×480 with
## seven rows); over a page's paper (the slips stay where they lay, two across; 返回 on the
## heading's line; a question's prompt on a note over the asked slip and home again; the sheet
## taking over when the paper is put away); and the real shell: the pause's plaques stay
## under the list, a save is written on its slip and stamped 已存 with no box to press away,
## the questions are asked on the slips, the title's list lies beside its menu.
## TEST-ONLY fixtures, marked where used.

const SHELL: PackedScene = preload("res://scenes/application/application_shell.tscn")
const ShellTests := preload("res://tests/application/application_shell_test.gd")
const NOW: int = 1796472000
const RUN: StringName = &"run-here"
const AUTO: StringName = GameSaveSnapshot.AUTO_SLOT_ID
const SLOT_1: StringName = &"slot-1"
const SLOT_2: StringName = &"slot-2"
const SLOT_3: StringName = &"slot-3"

class SlotFiles extends ShellTests.MemoryFiles:
	var refuse_writes: bool = false

	func write_bytes(path: String, bytes: PackedByteArray) -> int:
		return ERR_FILE_CANT_WRITE if refuse_writes else super.write_bytes(path, bytes)


var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	await _test_sheet(tree)
	await _test_on_a_page(tree)
	await _test_in_the_shell(tree)
	return {"assertions": _count, "failures": _failures.duplicate()}


# --- a sheet of the panel's own ---


func _test_sheet(tree: SceneTree) -> void:
	var host: Control = _host(tree, Vector2(1440, 810))
	var panel := SlotListPanel.new()
	host.add_child(panel)
	# TEST-ONLY: the list's rows in the shell's order (the player's three, then the autosave):
	# 凌雪's save, an empty slot, 沈青梧's, the autosave.
	var slots: Array[GameSaveSlotSummary] = [_save(SLOT_1, RUN, "凌雪", 180), _empty(SLOT_2), _save(SLOT_3, &"run-there", "沈青梧", 86400), _save(AUTO, RUN, "凌雪", 7500)]
	slots[0].objective = "去雪亭镇的饮风客栈。"
	var picked: Array[int] = []
	var cancelled: Array[bool] = []
	panel.chosen.connect(func(index: int) -> void: picked.append(index))
	panel.cancelled.connect(func() -> void: cancelled.append(true))
	panel.present("读取存档", _rows(slots, [true, false, true, true]), slots, _no_headings(slots), false)
	panel.show()
	await _frames(tree)
	var paper: SystemPaper = panel.paper()
	var buttons: Array[Button] = panel.buttons()
	_check(not panel.hosted() and paper.slips_only and paper.is_visible_in_tree() and paper.sheet_title == "读取存档" and panel.title() == "读取存档", "without a page: a sheet of the panel's own, under the list's name")
	_check(buttons.size() == 4 and buttons[0].text == ApplicationSlotText.row(slots[0]) and buttons[1].disabled and not buttons[3].disabled, "a stop a row, with the row's words; one that cannot be read is switched off")
	_check(paper.across() == 1 and paper.place_of(3) == 0 and paper.place_of(0) == 1 and paper.place_of(2) == 3, "the slips one under another in the slots' own order: the autosave first")
	_check(Rect2(Vector2.ZERO, host.size).encloses(paper.get_global_rect()) and _slips_whole(paper) and _stops_on_slips(panel), "the sheet inside the screen, its slips whole, each stop over its slip: %s" % [paper.get_global_rect()])
	_check(paper.slip_lit(0) and not paper.slip_lit(1) and paper.slip_lit(3) and paper.choosing() and paper.purpose() == SystemPaper.Purpose.LOAD, "the slips that can be read are lit")
	_check(paper.slip_lines(0).size() == 5 and paper.slip_lines(0)[4] == "目标：去雪亭镇的饮风客栈。" and paper.slip_lines(3).size() == 4, "a sheet's slip says what its save was about to do, when it has room and there is one: %s" % [paper.slip_lines(0)])
	_check(not paper.slip_mine(0) and paper.slip_lines(2)[1] == "沈青梧", "no journey at the title: no slip is this journey's; each names its character")
	# Where the keys go: down the sheet to 返回 at its foot; the hand stops at either end.
	panel.wire_focus()
	_check(panel.first_stop() == buttons[3], "keys and pad start on the first slip that can be picked, as they lie")
	_check(_next(buttons[3], SIDE_BOTTOM) == buttons[0] and _next(buttons[0], SIDE_BOTTOM) == buttons[2] and _next(buttons[2], SIDE_BOTTOM) == panel.back_button() and _next(panel.back_button(), SIDE_BOTTOM) == panel.back_button(), "down: the autosave, slot 1, slot 3 (the empty one is passed), 返回, and there it stops")
	_check(_next(buttons[0], SIDE_TOP) == buttons[3] and _next(buttons[3], SIDE_TOP) == buttons[3] and _next(panel.back_button(), SIDE_TOP) == buttons[2] and (buttons[1].focus_mode == Control.FOCUS_NONE or buttons[1].disabled), "up the same way, stopping at the top; a slip switched off is no stop")
	_check(_next(buttons[0], SIDE_LEFT) == buttons[0] and _next(buttons[0], SIDE_RIGHT) == buttons[0] and _next(panel.back_button(), SIDE_LEFT) == panel.back_button(), "one under another: sideways stays")
	buttons[0].grab_focus()
	await _frames(tree)
	_check(paper.pointed() == 0, "the slip under the hand is the focused stop's")
	panel.back_button().grab_focus()
	await _frames(tree)
	_check(paper.pointed() == -1, "on 返回 no slip is under the hand")
	buttons[2].pressed.emit()
	panel.back_button().pressed.emit()
	_check(picked == [2] and cancelled.size() == 1, "a press answers its row; 返回 answers 返回")
	# To save in: the autosave's slip says why it is not picked.
	panel.present("存档", _rows(slots, [true, true, true, false]), slots, _no_headings(slots), true)
	await _frames(tree)
	_check(paper.heading_text() == "存到哪一格？" and paper.slip_lines(3).has("游戏自己写") and paper.refusal(0).is_empty() and not paper.slip_lit(3) and paper.slip_lit(1), "to save in: the player's three are lit; the autosave's slip says the game writes it")
	# Seven rows on the smallest window (853×480, the interface at 150% on 1280×720).
	host.size = Vector2(853, 480)
	var seven: Array[GameSaveSlotSummary] = [_save(SLOT_1, RUN, "凌雪", 180), _empty(SLOT_2), _save(SLOT_3, &"run-there", "沈青梧", 86400), _save(AUTO, RUN, "凌雪", 7500), _save(GameSaveSnapshot.KEEP_SLOT_ID, RUN, "凌雪", 9000), _save(GameSaveSnapshot.DEATH_SLOT_ID, RUN, "凌雪", 9900), _save(AUTO, RUN, "凌雪", 20000)]
	var headings: Array[String] = _no_headings(seven)
	headings[6] = "上一份自动存档"
	panel.present("读取存档", _rows(seven, [true, false, true, true, true, true, true]), seven, headings, false)
	await _frames(tree)
	_check(Rect2(Vector2.ZERO, host.size).encloses(paper.get_global_rect()) and _slips_whole(paper) and _stops_on_slips(panel), "seven rows at 853×480: the sheet inside the screen, every slip whole: %s %s" % [paper.get_global_rect(), paper.slip_rect(6)])
	_check(paper.place_of(3) == 0 and paper.place_of(6) == 1 and paper.place_of(0) == 2 and paper.place_of(4) == 5 and paper.place_of(5) == 6, "the autosave, the one before it, the player's three, then the two the game keeps")
	_check(paper.slip_title(6) == "上一份自动存档" and paper.slip_lines(6)[0] == "上一份自动存档" and paper.slip_title(3) == "自动存档", "the older autosave's slip under its own name")
	var back: Rect2 = panel.back_button().get_global_rect()
	var clear: bool = paper.get_global_rect().encloses(back)
	for index: int in paper.slip_count():
		clear = clear and not back.intersects(buttons_rect(panel, index))
	_check(clear, "返回 at the sheet's foot, clear of the slips: %s" % [back])
	var short_paper := SystemPaper.new()
	host.add_child(short_paper)
	short_paper.size = Vector2(380, 262)
	short_paper.fill(_overview())
	panel.present("读取存档", _rows(seven, [true, false, true, true, true, true, true]), seven, headings, false, short_paper)
	await _frames(tree)
	_check(_slips_whole(short_paper) and _stops_on_slips(panel) and not panel.back_button().get_global_rect().intersects(buttons_rect(panel, 3)), "all seven rows fit even on a short system page")
	panel.hide()
	await _frames(tree)
	_check(not paper.choosing() and not paper.is_visible_in_tree(), "put away: the sheet with it")
	host.queue_free()
	await tree.process_frame


# --- over a page's paper ---


func _test_on_a_page(tree: SceneTree) -> void:
	var host: Control = _host(tree, Vector2(1440, 810))
	var paper := SystemPaper.new()
	host.add_child(paper)
	paper.position = Vector2(560, 110)
	paper.size = Vector2(808, 634)
	paper.fill(_overview())
	var panel := SlotListPanel.new()
	host.add_child(panel)
	await _frames(tree)
	var lay: Array[Rect2] = [paper.slip_rect(0), paper.slip_rect(1), paper.slip_rect(2), paper.slip_rect(3)]
	_check(paper.across() == 2 and paper.heading_text() == "存档栏" and not paper.choosing(), "the page's paper at rest: the slots as read, two across")
	# TEST-ONLY: the list's rows as the shell has them to save in (the player's three, then
	# the autosave): 凌雪's, 沈青梧's, an empty slot, the autosave.
	var slots: Array[GameSaveSlotSummary] = [paper.slip_row(1), paper.slip_row(2), paper.slip_row(3), paper.slip_row(0)]
	panel.present("存档", _rows(slots, [true, true, true, false]), slots, _no_headings(slots), true, paper)
	panel.show()
	await _frames(tree)
	var buttons: Array[Button] = panel.buttons()
	_check(panel.hosted() and panel.paper() == paper and paper.choosing() and paper.heading_text() == "存到哪一格？" and not paper.slips_only, "on the page: its own slips are chosen from, under the question")
	_check(paper.slip_rect(3) == lay[0] and paper.slip_rect(0) == lay[1] and paper.slip_rect(1) == lay[2] and paper.slip_rect(2) == lay[3], "the slips stay where they lay, whatever the list's order")
	_check(_stops_on_slips(panel) and paper.slip_lit(0) and paper.slip_lit(2) and not paper.slip_lit(3) and paper.slip_mine(0) and not paper.slip_mine(1), "each stop over its slip; the three lit; the 本程 mark as before")
	var back: Rect2 = panel.back_button().get_global_rect()
	_check(paper.get_global_rect().encloses(back) and back.end.y <= paper.get_global_rect().position.y + lay[0].position.y and back.position.y >= paper.get_global_rect().position.y + paper.rule_y(), "返回 on the heading's line, over the slips: %s" % [back])
	# Where the keys go: the slips two across.
	panel.wire_focus()
	_check(panel.first_stop() == buttons[0], "the hand starts on slot 1: the autosave's slip is no stop")
	_check(_next(buttons[0], SIDE_BOTTOM) == buttons[2] and _next(buttons[2], SIDE_TOP) == buttons[0] and _next(buttons[0], SIDE_TOP) == panel.back_button() and _next(buttons[2], SIDE_BOTTOM) == buttons[2], "up and down stay in the column; over its top 返回 (above the slips), under its foot the hand stops")
	_check(_next(panel.back_button(), SIDE_BOTTOM) == buttons[0] and _next(panel.back_button(), SIDE_TOP) == panel.back_button(), "from 返回 down to the slip under it (slot 1, the right column's top); up it stays")
	_check(_next(buttons[1], SIDE_RIGHT) == buttons[2] and _next(buttons[2], SIDE_LEFT) == buttons[1] and _next(buttons[0], SIDE_RIGHT) == buttons[0] and _next(buttons[0], SIDE_LEFT) == buttons[0], "sideways stays in the row, stopping at an edge or disabled slip")
	_check(_next(buttons[1], SIDE_TOP) == buttons[0], "over slot 2 lies the autosave: move up to slot 1 instead")
	# A question about slot 2 (another character's): the prompt comes onto a note over the
	# slip's words, and goes home as it was.
	var home := VBoxContainer.new()
	host.add_child(home)
	var before := Label.new()
	home.add_child(before)
	var prompt := ConfirmPrompt.new()
	prompt.message_min_height = 76.0
	prompt.centered = true
	home.add_child(prompt)
	panel.ask_on(1, prompt)
	prompt.ask("这是另一位角色的存档。覆盖它？", "覆盖", "取消", ApplicationSlotText.row(slots[1]).get_slice("\n", 0), true)
	panel.dress_note()
	await _frames(tree, 4)
	var note: Rect2 = panel.note().get_global_rect()
	var slip: Rect2 = buttons_rect(panel, 1)
	_check(prompt.get_parent() == panel.note() and panel.note().visible and panel.asked() == 1 and paper.asked() == 1 and prompt.is_asking(), "the question is asked on the slip")
	_check(is_equal_approx(note.end.x, slip.end.x) and is_equal_approx(note.position.y, slip.position.y) and note.size.x >= SlotListPanel.NOTE_LEAST and note.size.y >= slip.size.y - 0.5 and Rect2(Vector2.ZERO, host.size).encloses(note), "the note over the slip's words, from its right edge: %s on %s" % [note, slip])
	_check(prompt.detail.text.contains("沈青梧") and not prompt.centered and is_zero_approx(prompt.message_min_height), "it keeps the line that names the save; its words from the left")
	_check(prompt.detail.get_theme_color("font_color") == PaperTheme.ink_for(ConfirmPrompt.DETAIL_COLOR) and prompt.cancel_button.theme_type_variation == &"QuietButton" and prompt.confirm_button.theme_type_variation == &"DangerButton", "in ink on the note; 取消 a thin line, 覆盖 still the dear choice")
	buttons[0].grab_focus()
	_check(paper.pointed() != 0 or paper.asked() == 1, "while it is asked the slip stays the asked one")
	panel.ask_on(-1, prompt)
	_check(prompt.get_parent() == home and prompt.get_index() == 1 and prompt.centered and is_equal_approx(prompt.message_min_height, 76.0) and prompt.detail.max_lines_visible == -1 and not prompt.is_asking() and not panel.note().visible and paper.asked() == -1 and panel.asked() == -1, "answered: the prompt is home as it was")
	_check(prompt.detail.get_theme_color("font_color") == ConfirmPrompt.DETAIL_COLOR and prompt.cancel_button.theme_type_variation == &"QuietButton", "and wears the dark window's colours again")
	# A save written on its slip, and stamped.
	panel.write(SLOT_3)
	_check(paper.writing() == SLOT_3, "a save being written is seen on its slip")
	panel.write(&"")
	paper.stamp(SLOT_3)
	_check(paper.writing() == &"" and paper.stamped() == SLOT_3 and paper.stamp_text() == "已存" and paper.slip_rect(2).grow(10.0).encloses(paper.stamp_rect(2)) and paper.stamp_rect(2).size.y > 12.0, "已存 lies on the slip: %s in %s" % [paper.stamp_rect(2), paper.slip_rect(2)])
	# A low page (1280×720): a slip a line high; the note grows down the paper, inside the screen.
	host.size = Vector2(1280, 720)
	paper.position = Vector2(620, 150)
	paper.size = Vector2(420, 364)
	await _frames(tree)
	_check(paper.across() == 1 and paper.tier() == SystemPaper.Tier.ONE and _slips_whole(paper) and _stops_on_slips(panel), "1280×720: the slips one under another, a line each, the stops on them")
	_check(_next(buttons[0], SIDE_BOTTOM) == buttons[1] and _next(buttons[1], SIDE_LEFT) == buttons[1], "resizing rewires the stops to one column")
	panel.ask_on(2, prompt)
	prompt.ask("覆盖这一位的存档？", "覆盖", "取消", ApplicationSlotText.row(slots[2]), true)
	panel.dress_note()
	await _frames(tree, 4)
	note = panel.note().get_global_rect()
	_check(Rect2(Vector2.ZERO, host.size).encloses(note) and note.size.y >= panel.note().get_combined_minimum_size().y - 0.5 and note.size.y > buttons_rect(panel, 2).size.y, "the note is as high as its words need, past the slip, inside the screen: %s" % [note])
	_check(paper.stamp_rect(2).size.y <= paper.slip_rect(2).size.y, "已存 as small as a slip of one line")
	panel.ask_on(-1, prompt)
	# The last slip's note would leave the paper growing down: it is moved up by as much as
	# keeps it on; the first slip's grows down from the slip's own top.
	var last: Rect2 = buttons_rect(panel, 2)
	_check(paper.place_of(2) == 3 and absf(note.end.y - (paper.get_global_rect().end.y - 8.0)) < 1.5 and note.position.y < last.position.y and note.end.y >= last.end.y - 8.0, "the last slip's note stays on the paper: %s on %s" % [note, last])
	panel.ask_on(-1, prompt)
	panel.ask_on(3, prompt)
	prompt.ask("读取这份存档？", "读取", "取消", ApplicationSlotText.row(slots[3]).get_slice("\n", 0), true)
	panel.dress_note()
	await _frames(tree, 4)
	note = panel.note().get_global_rect()
	_check(paper.place_of(3) == 0 and absf(note.position.y - buttons_rect(panel, 3).position.y) < 1.0 and note.end.y <= paper.get_global_rect().end.y, "the first slip's note has the paper under it: it grows down: %s" % [note])
	panel.ask_on(-1, prompt)
	# The paper is put away under the list (the window made narrow): the sheet takes over.
	buttons[1].grab_focus()
	paper.hide()
	await _frames(tree)
	_check(panel.paper().pointed() == 1 and _next(buttons[2], SIDE_BOTTOM) == panel.back_button(), "sheet takeover keeps the selection and moves 返回 to the foot")
	_check(not panel.hosted() and panel.paper() != paper and panel.paper().slips_only and panel.paper().choosing() and panel.paper().slip_count() == 4 and panel.paper().slip_row(0) == slots[0] and not paper.choosing() and _stops_on_slips(panel), "the page's paper gone: the same rows on a sheet of the panel's own")
	_check(panel.paper().slip_mine(0) and not panel.paper().slip_mine(1), "the sheet still tells this journey's saves")
	_check(paper.stamped() == &"", "a paper put away loses its stamp")
	paper.show()
	panel.present("存档", _rows(slots, [true, true, true, false]), slots, _no_headings(slots), true, paper)
	paper.stamp(SLOT_3)
	await _frames(tree)
	panel.hide()
	await _frames(tree)
	_check(not paper.choosing() and paper.heading_text() == "存档栏" and paper.slip_rect(0).position.y < paper.slip_rect(1).position.y and paper.slip_row(0).slot_id == AUTO and paper.stamped() == SLOT_3 and not panel.hosted(), "put away: the slips say the slots as they are again; 已存 stays until the paper is")
	host.queue_free()
	await tree.process_frame


# --- the real shell ---


func _test_in_the_shell(tree: SceneTree) -> void:
	var files := SlotFiles.new()
	var profile: GameSaveStorageProfile = GameSaveStorageProfile.isolated_test("slot-slips")
	var shell: ApplicationShellController = SHELL.instantiate()
	shell.configure_before_start(profile, files, null, ShellTests.MemoryFiles.new(), null, LanguageCatalog.load_from())
	tree.root.add_child(shell)
	await _frames(tree, 8)
	if shell.request_new_game_from_menu() and shell.shell_state().mode() == ApplicationShellState.Mode.RESULT:
		shell.confirm_current_result()
	shell.runtime_host().opening_card = false
	shell.player_name_edit.text = "凌雪"
	shell.select_new_game_gender(CharacterState.GENDER_FEMALE)
	_check(shell.submit_new_game_setup(), "New Game")
	await _frames(tree, 8)
	var session: WorldSessionController = shell.runtime_host().current_session()
	_check(session != null and shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING, "playing")
	if session == null:
		shell.queue_free()
		return
	var page: SystemPage = session.shared_ui().menu.system_page
	var home: Node = shell.result_prompt.get_parent()
	_check(shell.request_pause() and shell.menu_hosted(), "the pause on 系统")
	await _frames(tree, 4)
	# 存档: the slips of the page.
	_check(shell.request_save_slots() and shell.shell_state().mode() == ApplicationShellState.Mode.SLOT_LIST and shell.slot_panel.visible, "存档 opens the list")
	await _frames(tree, 2)
	var panel: SlotListPanel = shell.slot_panel
	_check(panel.hosted() and panel.paper() == page.paper and page.paper.choosing() and page.paper.heading_text() == "存到哪一格？", "on the page's own paper")
	_check(page.adopted() and PlaqueMark.of(shell.save_button) != null and shell.save_button.disabled and shell.resume_button.disabled and not shell.pause_panel.visible, "the pause's plaques stay under it, switched off")
	_check(tree.root.gui_get_focus_owner() == panel.buttons()[0] and page.paper.pointed() == 0 and page.paper.place_of(0) == 1, "the hand on slot 1, the second slip (the autosave's lies first)")
	_check(shell.choose_slot_row(0) and shell.shell_state().mode() == ApplicationShellState.Mode.SAVING, "an empty slot saves at once")
	_check(not shell.busy_overlay.visible and panel.visible and page.paper.writing() == SLOT_1 and panel.buttons()[1].disabled, "written on its slip: no 正在存档 over the screen, the slips wait")
	await _until(tree, func() -> bool: return shell.shell_state().mode() != ApplicationShellState.Mode.SAVING)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.PAUSED and shell.last_result() != null and shell.last_result().succeeded() and not shell.result_overlay.visible, "saved: the pause goes on, no box to press away")
	_check(files.files.has(profile.for_slot(SLOT_1).canonical_path()), "slot 1's file is written")
	await _frames(tree, 4)
	_check(page.paper.stamped() == SLOT_1 and not page.paper.choosing() and page.paper.writing() == &"" and not panel.visible and shell.menu_hosted() and page.adopted(), "已存 on its slip; the list is put away")
	_check(page.paper.slip_mine(1) and page.paper.slip_row(1).slot_id == SLOT_1 and page.mark(1).note() == "上次存档：不到一分钟前" and not shell.save_button.disabled, "the page says the save just made; its rows take the hand again")
	_check(tree.root.gui_get_focus_owner() == shell.resume_button, "the hand on 继续")
	# Over one's own save: asked on the slip.
	_check(shell.request_save_slots() and shell.choose_slot_row(0), "存档 on slot 1 again")
	await _frames(tree, 2)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.RESULT and shell.result_prompt.is_asking() and shell.result_label.text == "覆盖这一位的存档？" and shell.result_prompt.detail.text.contains("凌雪") and not shell.result_prompt.detail.text.contains("\n"), "asks, naming what it replaces")
	_check(not shell.result_overlay.visible and panel.visible and shell.result_prompt.get_parent() == panel.note() and panel.note().is_visible_in_tree() and page.paper.asked() == 0 and page.adopted(), "on a note over the slip, not in the box")
	_check(page.paper.stamped() == SLOT_1 and not page.paper.shows_stamp(0), "the overwrite question hides the last 已存 stamp on its slip")
	_check(tree.root.gui_get_focus_owner() == shell.cancel_button, "the question starts on 取消")
	_check(shell.dismiss_current_result() and shell.shell_state().mode() == ApplicationShellState.Mode.SLOT_LIST, "取消: the slips again")
	await _frames(tree, 2)
	_check(shell.result_prompt.get_parent() == home and not panel.note().visible and page.paper.asked() == -1 and tree.root.gui_get_focus_owner() == panel.buttons()[0], "the prompt is home; the hand back on the slip it asked about")
	_check(page.paper.shows_stamp(0), "cancelling restores 已存 on the same slip")
	_check(shell.choose_slot_row(0) and shell.confirm_current_result() and shell.shell_state().mode() == ApplicationShellState.Mode.SAVING and not shell.busy_overlay.visible and shell.result_prompt.get_parent() == home, "覆盖: written on the slip")
	await _until(tree, func() -> bool: return shell.shell_state().mode() != ApplicationShellState.Mode.SAVING)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.PAUSED and page.paper.stamped() == SLOT_1 and files.files.has(profile.for_slot(SLOT_1).backup_path()), "saved over it, stamped")
	# TEST-ONLY: a failed overwrite must leave the last good bytes and no success stamp.
	var path: String = profile.for_slot(SLOT_1).canonical_path()
	var original: PackedByteArray = files.files[path].duplicate()
	files.refuse_writes = true
	_check(shell.request_save_slots() and shell.choose_slot_row(0) and shell.confirm_current_result(), "attempt an overwrite on unwritable storage")
	await _until(tree, func() -> bool: return shell.shell_state().mode() != ApplicationShellState.Mode.SAVING)
	files.refuse_writes = false
	_check(shell.result_overlay.visible and not panel.visible and not shell.last_result().succeeded() and not shell.result_label.text.is_empty(), "failed save explains the error in the normal result box")
	_check(page.paper.stamped() == &"" and files.files[path] == original and shell.dismiss_current_result(), "failure leaves the old save intact and no stale stamp")
	# 读档 from the pause.
	_check(shell.request_load_slots() and panel.hosted() and page.paper.heading_text() == "读哪一份？" and page.paper.purpose() == SystemPaper.Purpose.LOAD, "读档: the same slips, to read")
	_check(shell.choose_slot_row(0) and shell.result_prompt.is_asking() and shell.result_label.text.contains("丢失") and shell.result_prompt.get_parent() == panel.note() and not shell.result_overlay.visible, "asks on the slip: what is unsaved is lost")
	_check(shell.dismiss_current_result() and shell.cancel_slots() and shell.shell_state().mode() == ApplicationShellState.Mode.PAUSED and not page.paper.choosing() and page.paper.heading_text() == "存档栏", "取消, 返回: the pause, the slips at rest")
	# Any other question keeps the box.
	_check(shell.request_return_to_main_menu() and shell.result_overlay.visible and shell.result_prompt.get_parent() == home and shell.result_prompt.is_asking() and not panel.visible, "返回主菜单 asks in the box as ever")
	await _frames(tree, 2)
	var slip: QuestionSlip = shell.result_prompt as QuestionSlip
	_check(slip.is_unfolded() and slip.confirm_button.theme_type_variation == &"DangerButton", "on the paper slip, in dark red: what is unsaved is lost")
	_check(shell.dismiss_current_result() and not slip.is_unfolded() and shell.request_save_slots() and shell.choose_slot_row(0) and slip.get_parent() == panel.note(), "取消, then 覆盖: a save slip borrows it")
	await _frames(tree, 2)
	_check(slip.confirm_button.size.x < 146.0 and is_equal_approx(slip.confirm_button.position.y, slip.cancel_button.position.y), "with the plain prompt's buttons, side by side on the slip: %s, %s" % [slip.confirm_button.get_rect(), slip.cancel_button.get_rect()])
	_check(shell.dismiss_current_result() and shell.cancel_slots() and shell.request_return_to_main_menu(), "and 返回主菜单 again")
	await _frames(tree, 2)
	_check(shell.confirm_current_result(), "返回主菜单")
	await _until(tree, func() -> bool: return shell.shell_state().mode() == ApplicationShellState.Mode.MAIN_MENU)
	await _frames(tree, 4)
	# The title: a sheet beside the menu.
	_check(shell.request_load_slots() and shell.shell_state().mode() == ApplicationShellState.Mode.SLOT_LIST, "the title's 读取存档")
	await _frames(tree, 2)
	_check(panel.visible and not panel.hosted() and panel.paper().slips_only and panel.paper().is_visible_in_tree() and panel.paper().sheet_title == "读取存档", "a sheet of its own")
	_check(shell.main_menu_panel.visible and shell.new_game_button.disabled and shell.load_button.disabled, "the menu stays under it, switched off")
	_check(panel.paper().place_of(0) == 1 and tree.root.gui_get_focus_owner() == panel.first_stop() and not panel.paper().slip_mine(0), "the slots' order; the hand on the first that can be read; no journey's mark")
	_check(shell.cancel_slots() and shell.shell_state().mode() == ApplicationShellState.Mode.MAIN_MENU and not panel.visible and not shell.new_game_button.disabled, "返回: the menu takes the hand again")
	shell.queue_free()
	await _frames(tree, 4)


# --- helpers ---


func _next(from: Control, side: Side) -> Control:
	var path: NodePath = from.get_focus_neighbor(side)
	return null if path.is_empty() else from.get_node(path) as Control


## The stop of row `index`, as it lies on the screen.
func buttons_rect(panel: SlotListPanel, index: int) -> Rect2:
	return panel.buttons()[index].get_global_rect()


func _stops_on_slips(panel: SlotListPanel) -> bool:
	var paper: SystemPaper = panel.paper()
	for index: int in panel.buttons().size():
		var slip := Rect2(paper.global_position + paper.slip_rect(index).position, paper.slip_rect(index).size)
		if not buttons_rect(panel, index).is_equal_approx(slip):
			return false
	return not panel.buttons().is_empty()


func _slips_whole(paper: SystemPaper) -> bool:
	var sheet := Rect2(Vector2.ZERO, paper.size)
	for index: int in paper.slip_count():
		var slip: Rect2 = paper.slip_rect(index)
		if not sheet.encloses(slip) or slip.size.y < SystemPaper.SLIP_LEAST or slip.size.x < 100.0:
			return false
		for other: int in index:
			if slip.intersects(paper.slip_rect(other)):
				return false
	return paper.slip_count() > 0


func _rows(slots: Array[GameSaveSlotSummary], usable: Array[bool]) -> Array[Array]:
	var rows: Array[Array] = []
	for index: int in slots.size():
		rows.append([ApplicationSlotText.row(slots[index]), usable[index]])
	return rows


func _no_headings(slots: Array[GameSaveSlotSummary]) -> Array[String]:
	var headings: Array[String] = []
	headings.resize(slots.size())
	headings.fill("")
	return headings


## TEST-ONLY: the journey of 凌雪 (RUN) with four slots: her autosave, her save in slot 1,
## 沈青梧's in slot 2, and an empty slot 3.
func _overview() -> ApplicationPauseOverview:
	var overview := ApplicationPauseOverview.new()
	overview.display_name = "凌雪"
	overview.gender = CharacterState.GENDER_FEMALE
	overview.zone_id = _zone(&"snow.inn")
	overview.played_seconds = 3900
	overview.run_id = RUN
	overview.now_unix = NOW
	overview.set_rows([_empty(SLOT_3), _save(SLOT_1, RUN, "凌雪", 180), _save(SLOT_2, &"run-there", "沈青梧", 86400 * 5), _save(AUTO, RUN, "凌雪", 7500)])
	return overview


func _save(slot_id: StringName, run: StringName, who: String, seconds_ago: int) -> GameSaveSlotSummary:
	var row := GameSaveSlotSummary.new(slot_id, GameSaveSlotSummary.State.READY)
	row.run_id = run
	row.display_name = who
	row.zone_id = _zone(&"snow.inn")
	row.saved_at_utc = Time.get_datetime_string_from_unix_time(NOW - seconds_ago) + "Z"
	row.played_seconds = 3900
	return row


func _empty(slot_id: StringName) -> GameSaveSlotSummary:
	return GameSaveSlotSummary.new(slot_id, GameSaveSlotSummary.State.EMPTY)


func _zone(map_id: StringName) -> StringName:
	var zones: Array[ZoneDefinition] = GameContent.catalog().zones_for_map(map_id)
	return &"" if zones.is_empty() else zones[0].zone_id


func _host(tree: SceneTree, size: Vector2) -> Control:
	var host := Control.new()
	host.theme = GameTheme.shared()
	host.size = size
	tree.root.add_child(host)
	return host


func _until(tree: SceneTree, done: Callable, limit: int = 3000) -> void:
	var frames: int = 0
	while not done.call() and frames < limit:
		frames += 1
		await tree.process_frame


func _frames(tree: SceneTree, count: int = 3) -> void:
	for _frame: int in count:
		await tree.process_frame


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append(message)
