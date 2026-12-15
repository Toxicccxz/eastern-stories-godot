extends RefCounted

## 系统页「歇脚帖」(DECISIONS「系统页」): what the page says of the journey and of the slots — a
## slot may hold another character's save, and the lines that speak of "the last save" count this
## journey's alone; the pause's five rows as plaques and as the buttons they were once they go
## home; the paper's slips (whose, the 本程 seal, which light up under 存档 and 读档) whole on a
## big window, on 1280×720 and on the lowest page there is; the opening; and the real shell:
## the rows worn while the pause shows the menu, the question before another character's save is
## written over. TEST-ONLY fixtures, marked where used.

const SHELL: PackedScene = preload("res://scenes/application/application_shell.tscn")
const ShellTests := preload("res://tests/application/application_shell_test.gd")
## The page's size in the menu at 1920×1080, on a 2560×1440 screen, at 1280×720, and at
## 1280×720 with the tabs on two rows (ru).
const BIG_PAGE := Vector2(1324, 634)
const OWNER_PAGE := Vector2(1164, 544)
const SMALL_PAGE := Vector2(844, 364)
const LOWEST_PAGE := Vector2(844, 322)
const NARROW_PAGE := Vector2(540, 544)
const NOW: int = 1796472000
const RUN: StringName = &"run-here"
const AUTO: StringName = &"auto"
const SLOT_1: StringName = &"slot-1"
const SLOT_2: StringName = &"slot-2"
const SLOT_3: StringName = &"slot-3"

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_words()
	await _test_plaques(tree)
	await _test_paper(tree)
	await _test_opening(tree)
	await _test_in_the_shell(tree)
	return {"assertions": _count, "failures": _failures.duplicate()}


# --- what the page says ---


func _test_words() -> void:
	var overview: ApplicationPauseOverview = _overview()
	var ids: Array[StringName] = []
	for row: GameSaveSlotSummary in overview.rows():
		ids.append(row.slot_id)
	_check(ids == [AUTO, SLOT_1, SLOT_2, SLOT_3], "the slips' order: the autosave, then the player's three: %s" % [ids])
	var rows: Array[GameSaveSlotSummary] = overview.rows()
	_check(overview.mine(rows[0]) and overview.mine(rows[1]) and not overview.mine(rows[2]) and not overview.mine(rows[3]), "this journey's saves are told from another character's and from an empty slot")
	_check(overview.saves() == 3 and overview.others() == 1, "three saves, one of them another character's")
	_check(overview.last_save() == rows[1], "the last save is this journey's newest, not the newest file")
	_check(overview.save_line() == "上次存档：3 分钟前", "存档's line: " + overview.save_line())
	_check(overview.load_line() == "3 份存档，1 份是别的角色", "读档's line: " + overview.load_line())
	_check(overview.resume_line() == "回到江湖" and overview.return_line() == "没存的进度会丢", "继续's and 返回主菜单's lines")
	_check(overview.when(rows[0]) == "2 小时前", "a save of today says how long ago: " + overview.when(rows[0]))
	var day: String = overview.when(rows[2])
	_check(day.length() == 10 and day.count("-") == 2 and not day.contains("前"), "a save days old says its day: " + day)
	_check(overview.slip_who(rows[2]) == "沈青梧（鬼魂）" and overview.slip_who(rows[1]) == "凌雪", "a slip names its own save's character, a ghost as one")
	_check(overview.slip_title(rows[1]) == "手动存档 1" and overview.slip_title(rows[3]) == "手动存档 3（空）", "a slip's title: the slot, or what is wrong with it")
	_check(overview.slip_place(rows[2]) == ApplicationSlotText.place(rows[2].zone_id) and not overview.slip_place(rows[2]).is_empty(), "and where its save stands")
	_check(overview.who() == "凌雪" and overview.played() == "1:05" and overview.next() == "眼下没有要紧事。", "the journey: who, how long, and a line of its own with no objective")
	overview.objective = "去雪亭镇的饮风客栈。"
	_check(overview.next() == "去雪亭镇的饮风客栈。", "the objective when there is one")
	_check(ApplicationPauseOverview.saves_to(rows[1]) and ApplicationPauseOverview.saves_to(rows[3]) and not ApplicationPauseOverview.saves_to(rows[0]), "存档 writes to the player's three, used or empty, not to the autosave")
	_check(ApplicationPauseOverview.loads_from(rows[0]) and ApplicationPauseOverview.loads_from(rows[2]) and not ApplicationPauseOverview.loads_from(rows[3]), "读档 reads whatever looks whole, another character's too")
	# No saves at all.
	var bare := ApplicationPauseOverview.new()
	bare.run_id = RUN
	bare.set_rows([_empty(SLOT_1), _empty(SLOT_2), _empty(SLOT_3), _empty(AUTO)])
	_check(bare.save_line() == "这一程还没存过" and bare.load_line() == "还没有存档" and bare.last_save() == null, "no saves: both lines say so")
	# Only this journey's.
	var own := ApplicationPauseOverview.new()
	own.run_id = RUN
	own.now_unix = NOW
	own.set_rows([_save(SLOT_1, RUN, "凌雪", 30), _save(AUTO, RUN, "凌雪", 4000), _empty(SLOT_2)])
	_check(own.load_line() == "2 份存档" and own.save_line() == "上次存档：不到一分钟前", "only this journey's saves: no word of other characters")
	# Only another character's, and a file that cannot be read.
	var theirs := ApplicationPauseOverview.new()
	theirs.run_id = RUN
	theirs.now_unix = NOW
	var broken := GameSaveSlotSummary.new(SLOT_3, GameSaveSlotSummary.State.UNREADABLE)
	theirs.set_rows([_save(SLOT_1, &"run-there", "沈青梧", 600), broken])
	_check(theirs.save_line() == "这一程还没存过" and theirs.load_line() == "1 份存档，1 份是别的角色", "another character's save is no save of this journey; an unreadable file is none at all")
	_check(theirs.slip_title(broken) == "手动存档 3（无法读取）" and not ApplicationPauseOverview.loads_from(broken), "an unreadable slot says so")
	var nameless := ApplicationPauseOverview.new()
	nameless.set_rows([_save(SLOT_1, &"", "凌雪", 60)])
	_check(not nameless.mine(nameless.rows()[0]), "a journey without a run (no session) owns no save")


# --- the plaques ---


func _test_plaques(tree: SceneTree) -> void:
	var host: Control = _host(tree, BIG_PAGE)
	var page := SystemPage.new()
	host.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rows: Array[Button] = _pause_rows(page)
	var save_row: BoxContainer = rows[1].get_parent() as BoxContainer
	var actions: BoxContainer = rows[0].get_parent() as BoxContainer
	await _frames(tree)
	_check(not page.adopted() and not page.paper_shown() and is_equal_approx(page.column.size.x, SystemPage.COLUMN_ALONE) and absf(page.column.get_global_rect().get_center().x - host.get_global_rect().get_center().x) < 1.0, "not filled: the column alone, in the middle: %s" % page.column.get_global_rect())
	page.adopt(rows[0], rows[1], rows[2], rows[3], rows[4])
	page.fill(_overview())
	await _frames(tree)
	_check(page.adopted() and page.paper_shown() and page.tall(), "a big window: the paper beside the column, tall plaques")
	var styles: Array[StringName] = []
	for button: Button in rows:
		styles.append(button.theme_type_variation)
	_check(styles == [&"PlaquePrimaryBig", &"PlaqueBig", &"PlaqueBig", &"PlaqueBig", &"PlaqueBig"], "继续 is the lacquered plaque, the others wood: %s" % [styles])
	_check(save_row.vertical and rows[1].get_global_rect().end.y <= rows[2].get_global_rect().position.y, "存档 stands over 读档")
	var notes: Array[String] = []
	var whole: bool = true
	for index: int in rows.size():
		var mark: PlaqueMark = page.mark(index)
		notes.append(mark.shown_note())
		var face := Rect2(Vector2.ZERO, rows[index].size)
		whole = whole and is_equal_approx(rows[index].size.y, GameTheme.PLAQUE_TALL) and face.encloses(mark.box()) and face.has_point(mark.note_at()) and mark.box().end.x < GameTheme.PLAQUE_PAD_BIG.x and rows[index].alignment == HORIZONTAL_ALIGNMENT_LEFT
		whole = whole and mark.note_at().y + GameTheme.BODY_SIZE <= rows[index].size.y and is_equal_approx(rows[index].size.x, page.column.size.x)
	_check(notes == ["回到江湖", "上次存档：3 分钟前", "3 份存档，1 份是别的角色", "窗口 · 简体中文", "没存的进度会丢"], "each row says how things stand: %s" % [notes])
	_check(whole, "each plaque is %d high, its picture and its line inside it" % int(GameTheme.PLAQUE_TALL))
	_check(page.column.get_global_rect().end.x <= page.paper.get_global_rect().position.x and host.get_global_rect().encloses(page.paper.get_global_rect()) and rows[4].get_global_rect().end.y <= host.get_global_rect().end.y, "the column and the paper side by side, whole on the page")
	# The slips light up under the row that can use them.
	rows[1].grab_focus()
	_check(page.paper.lit() == SystemPaper.Lit.SAVE, "存档 under the hand lights the slips it can write")
	rows[2].grab_focus()
	_check(page.paper.lit() == SystemPaper.Lit.LOAD, "读档 lights the slips it can read")
	rows[3].grab_focus()
	_check(page.paper.lit() == SystemPaper.Lit.NONE, "another row lights none")
	rows[1].disabled = true
	rows[1].focus_mode = Control.FOCUS_ALL
	rows[1].grab_focus()
	_check(page.paper.lit() == SystemPaper.Lit.NONE, "a 存档 that is switched off (no saving here) lights none")
	rows[1].disabled = false
	rows[0].grab_focus()
	# A name too long for the title's letters (a language with long words): the plain ones.
	rows[4].text = "返回主菜单返回主菜单返回主菜单返回主菜单返回主菜单"
	page.queue_sort()
	await _frames(tree)
	_check(rows[4].theme_type_variation == &"PlaquePlain" and rows[0].theme_type_variation == &"PlaquePrimaryPlain" and is_equal_approx(rows[4].size.y, GameTheme.PLAQUE_TALL) and page.mark(4).shown_note() == "没存的进度会丢", "a name too long for the big letters: every plaque in the plain ones, as high, its line kept")
	rows[4].text = "返回主菜单"
	# 1280×720: low plaques, the name alone.
	host.size = SMALL_PAGE
	await _frames(tree)
	var low: bool = true
	for index: int in rows.size():
		low = low and is_equal_approx(rows[index].size.y, GameTheme.PLAQUE_LOW) and page.mark(index).shown_note().is_empty() and Rect2(Vector2.ZERO, rows[index].size).encloses(page.mark(index).box())
	_check(not page.tall() and page.paper_shown() and low and rows[0].theme_type_variation == &"PlaquePrimaryLow" and rows[2].theme_type_variation == &"PlaqueLow", "1280×720: low plaques with the name alone, the paper still beside them")
	_check(rows[4].get_global_rect().end.y <= host.get_global_rect().end.y and host.get_global_rect().encloses(page.paper.get_global_rect()), "and all of it on the page")
	# Too narrow for the paper.
	host.size = NARROW_PAGE
	await _frames(tree)
	_check(not page.paper_shown() and not page.paper.visible and absf(page.column.get_global_rect().get_center().x - host.get_global_rect().get_center().x) < 1.0, "a page too narrow for the paper: the column alone, in the middle")
	host.size = BIG_PAGE
	await _frames(tree)
	# The rows go home as the buttons they were.
	page.release()
	var plain: bool = true
	for index: int in rows.size():
		plain = plain and PlaqueMark.of(rows[index]) == null and rows[index].theme_type_variation == (&"PrimaryButton" if index == 0 else &"") and rows[index].alignment == HORIZONTAL_ALIGNMENT_CENTER and is_equal_approx(rows[index].modulate.a, 1.0)
	_check(plain and not page.adopted(), "released: the buttons as they were, nothing left on them")
	_check(not save_row.vertical and save_row.get_theme_constant("separation") == 12 and actions.get_theme_constant("separation") == 16 and not save_row.has_meta(SystemPage.WORE_GAP) and not actions.has_meta(SystemPage.WORE_GAP), "存档 and 读档 side by side again, the gaps as they were")
	rows[1].grab_focus()
	_check(page.paper.lit() == SystemPaper.Lit.NONE, "and the page no longer listens to them")
	# Dressed again, then stripped without the page (the shell, when the page is gone).
	page.adopt(rows[0], rows[1], rows[2], rows[3], rows[4])
	await _frames(tree)
	SystemPage.strip(rows)
	_check(PlaqueMark.of(rows[0]) == null and rows[0].theme_type_variation == &"PrimaryButton" and not save_row.vertical and actions.get_theme_constant("separation") == 16, "stripped without the page: the same")
	host.queue_free()
	await tree.process_frame


# --- the paper ---


func _test_paper(tree: SceneTree) -> void:
	var host: Control = _host(tree, BIG_PAGE)
	var page := SystemPage.new()
	host.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rows: Array[Button] = _pause_rows(page)
	page.adopt(rows[0], rows[1], rows[2], rows[3], rows[4])
	var overview: ApplicationPauseOverview = _overview()
	overview.objective = "去雪亭镇的饮风客栈。"
	page.fill(overview)
	await _frames(tree)
	var paper: SystemPaper = page.paper
	_check(paper.slip_count() == 4 and paper.across() == 2 and paper.tier() == SystemPaper.Tier.FOUR, "a big window: four slips, two across, four lines each")
	_check(paper.slip_lines(1) == PackedStringArray(["手动存档 1", "凌雪", ApplicationSlotText.place(_zone(&"snow.inn")), "1:05 · 3 分钟前"]), "a slip: the slot, who, where, how long and how long ago: %s" % [paper.slip_lines(1)])
	_check(paper.slip_lines(2)[1] == "沈青梧（鬼魂）" and paper.slip_lines(2)[2] == ApplicationSlotText.place(_zone(&"lancheng.street")), "another character's slip names that character and their place")
	_check(paper.slip_lines(3) == PackedStringArray(["手动存档 3（空）"]), "an empty slot: one line")
	_check(paper.slip_mine(0) and paper.slip_mine(1) and not paper.slip_mine(2) and not paper.slip_mine(3), "the 本程 seal: this journey's saves alone")
	_check(paper.seals_beside_titles() and paper.seal_text() == "本程" and paper.heading_shown() and paper.heading_text() == "存档栏", "the seal beside the title, the heading over the slips")
	var text: String = paper.shown_text()
	_check(text.begins_with("凌雪\n所在 ") and text.contains("\n时长 1:05\n眼下 去雪亭镇的饮风客栈。\n") and text.contains("自动存档 | 凌雪 | ") and text.contains("  [本程]") and text.count("[本程]") == 2, "the paper read out: " + text)
	_check(_slips_whole(paper), "the slips whole on the paper, none over another: %s" % [_slip_rects(paper)])
	var face: Rect2 = paper.face_rect()
	_check(face.size.x >= SystemPaper.FACE_MIN and is_equal_approx(face.size.x, face.size.y) and face.end.y < paper.rule_y() and paper.rule_y() < paper.slip_rect(0).position.y, "the face, the rule under the journey, the slips under the rule")
	_check(SystemPaper.picture_of(_zone(&"snow.inn")) != null and SystemPaper.picture_of(_zone(&"lancheng.street")) != null and SystemPaper.picture_of(_zone(&"snow.inn")) != SystemPaper.picture_of(_zone(&"lancheng.street")) and SystemPaper.picture_of(&"no.such.zone") == null, "a slip's picture: the 沙盘's miniature of its place; none for a place unknown")
	# Which slips each row lights.
	paper.light(SystemPaper.Lit.SAVE)
	_check(not paper.slip_lit(0) and paper.slip_lit(1) and paper.slip_lit(2) and paper.slip_lit(3), "存档 lights the player's three (the empty one and another character's too), not the autosave")
	paper.light(SystemPaper.Lit.LOAD)
	_check(paper.slip_lit(0) and paper.slip_lit(1) and paper.slip_lit(2) and not paper.slip_lit(3), "读档 lights every save, not the empty slot")
	paper.light(SystemPaper.Lit.NONE)
	_check(not paper.slip_lit(1), "none lit otherwise")
	# The owner's screen.
	host.size = OWNER_PAGE
	await _frames(tree)
	_check(paper.across() == 2 and paper.tier() <= SystemPaper.Tier.THREE and _slips_whole(paper), "2560×1440: two across, three lines or more, whole")
	# 1280×720: one under the other, a line each; the place last, the first to be cut.
	host.size = SMALL_PAGE
	await _frames(tree)
	_check(paper.across() == 1 and paper.tier() == SystemPaper.Tier.ONE and _slips_whole(paper), "1280×720: the slips one under another, a line each, whole: %s" % [_slip_rects(paper)])
	_check(paper.slip_lines(1) == PackedStringArray(["手动存档 1", "凌雪 · 3 分钟前 · " + ApplicationSlotText.place(_zone(&"snow.inn"))]), "their line: who, how long ago, then where: %s" % [paper.slip_lines(1)])
	_check(paper.next_shown() and paper.heading_shown(), "the journey keeps its 眼下 and the heading while the slips fit")
	# The lowest page with every slot there is: the journey gives way, the slips stay whole.
	var full: ApplicationPauseOverview = _overview()
	full.objective = overview.objective
	var six: Array[GameSaveSlotSummary] = full.rows().duplicate()
	six.append(_save(GameSaveSnapshot.KEEP_SLOT_ID, RUN, "凌雪", 90000))
	six.append(_save(GameSaveSnapshot.DEATH_SLOT_ID, RUN, "凌雪", 5000))
	full.set_rows(six)
	page.fill(full)
	host.size = LOWEST_PAGE
	await _frames(tree)
	_check(paper.slip_count() == 6 and _slips_whole(paper), "the lowest page, six slips: every one whole on the paper: %s" % [_slip_rects(paper)])
	_check(not paper.next_shown() and not paper.shown_text().contains("眼下"), "the journey leaves its 眼下 to the 任务 page to make their room")
	_check(full.rows()[4].slot_id == GameSaveSnapshot.KEEP_SLOT_ID and full.rows()[5].slot_id == GameSaveSnapshot.DEATH_SLOT_ID, "the two the game keeps come last")
	host.size = BIG_PAGE
	await _frames(tree)
	_check(paper.slip_count() == 6 and paper.across() == 2 and _slips_whole(paper) and paper.next_shown(), "six slips on a big window: three rows of two, whole")
	host.queue_free()
	await tree.process_frame


func _slip_rects(paper: SystemPaper) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for index: int in paper.slip_count():
		rects.append(paper.slip_rect(index))
	return rects


func _slips_whole(paper: SystemPaper) -> bool:
	var sheet := Rect2(Vector2.ZERO, paper.size)
	var rects: Array[Rect2] = _slip_rects(paper)
	for index: int in rects.size():
		if not sheet.encloses(rects[index]) or rects[index].size.y < SystemPaper.SLIP_LEAST or rects[index].size.x < 100.0:
			return false
		for other: int in index:
			if rects[index].intersects(rects[other]):
				return false
	return not rects.is_empty()


# --- the opening ---


func _test_opening(tree: SceneTree) -> void:
	var host: Control = _host(tree, BIG_PAGE)
	var page := SystemPage.new()
	host.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rows: Array[Button] = _pause_rows(page)
	page.adopt(rows[0], rows[1], rows[2], rows[3], rows[4])
	page.fill(_overview())
	await _frames(tree)
	var feel: FeelDefinition = GameContent.catalog().pacing().feel
	var seconds: float = feel.menu_fade_seconds
	var was_ms: int = feel._menu_fade_ms
	# TEST-ONLY: the feel on, whatever the data says.
	feel._menu_fade_ms = 120
	page.open()
	_check(page.opening() and page.is_processing() and rows[4].modulate.a < 0.05 and rows[0].position.x < 0.0 and page.paper.modulate.a < 0.05, "opened: the rows start at the left, unseen; the paper too")
	page._process(SystemPage.ROW_SECONDS)
	_check(page.opening() and is_equal_approx(rows[0].modulate.a, 1.0) and is_zero_approx(rows[0].position.x) and rows[4].modulate.a < 1.0, "the rows come one after another")
	page._process(page.opening_seconds())
	var rest: bool = true
	for button: Button in rows:
		rest = rest and is_zero_approx(button.position.x) and is_equal_approx(button.modulate.a, 1.0)
	_check(not page.opening() and not page.is_processing() and rest and is_equal_approx(page.paper.modulate.a, 1.0) and is_zero_approx(page.paper.position.y), "then everything rests where it belongs, and the page stops ticking")
	# Hidden mid-way: at rest when it shows again without the feel.
	page.open()
	page.hide()
	_check(not page.opening() and is_equal_approx(rows[4].modulate.a, 1.0), "hidden mid-way: at rest")
	feel._menu_fade_ms = 0
	page.show()
	_check(not page.opening() and not page.is_processing() and is_equal_approx(rows[4].modulate.a, 1.0) and is_zero_approx(rows[4].position.x), "「手感」 off: the page is simply there")
	# A page that enters the tree shown, the feel on (a dev scene, a recording): its opening
	# began as it entered, and it goes on ticking once it is ready.
	feel._menu_fade_ms = 120
	var cold := SystemPage.new()
	var cold_rows: Array[Button] = _pause_rows(cold)
	cold.adopt(cold_rows[0], cold_rows[1], cold_rows[2], cold_rows[3], cold_rows[4])
	cold.fill(_overview())
	host.add_child(cold)
	_check(cold.opening() and cold.is_processing(), "a page added shown opens, and ticks")
	for _frame: int in 120:
		await tree.process_frame
		if not cold.opening():
			break
	_check(not cold.opening() and not cold.is_processing() and is_equal_approx(cold_rows[4].modulate.a, 1.0), "and comes to rest by itself")
	feel._menu_fade_ms = was_ms
	host.queue_free()
	await tree.process_frame


# --- the real shell ---


func _test_in_the_shell(tree: SceneTree) -> void:
	var files := ShellTests.MemoryFiles.new()
	var profile: GameSaveStorageProfile = GameSaveStorageProfile.isolated_test("system-page")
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
	var menu: GameMenu = session.shared_ui().menu
	var page: SystemPage = menu.system_page
	var buttons: Array[Button] = [shell.resume_button, shell.save_button, shell.pause_load_button, shell.pause_settings_button, shell.return_button]
	var save_row: BoxContainer = shell.save_button.get_parent() as BoxContainer
	_check(not page.adopted() and PlaqueMark.of(shell.resume_button) == null and shell.resume_button.theme_type_variation == &"PrimaryButton" and not save_row.vertical, "before the pause: the pause panel's own buttons")
	_check(shell.request_pause() and shell.menu_hosted(), "the pause shows the menu on 系统")
	await _frames(tree, 4)
	_check(page.adopted() and page.row_button(0) == shell.resume_button and page.row_button(4) == shell.return_button and PlaqueMark.of(shell.save_button) != null and save_row.vertical, "the pause's rows are the page's plaques")
	var overview: ApplicationPauseOverview = page.overview()
	_check(overview != null and overview.who() == "凌雪" and overview.run_id == session.item_id_allocator().scope and overview.run_id != &"" and overview.place() == ApplicationSlotText.place(session.player_runtime().world_location().zone_id), "the page is told of the journey being played: %s at %s" % [overview.who() if overview != null else "", overview.place() if overview != null else ""])
	_check(page.mark(1).note() == overview.save_line() and page.mark(2).note() == overview.load_line() and page.mark(0).note() == "回到江湖", "and its rows say so")
	_check(page.mark(3).note().ends_with("简体中文") and not page.mark(3).note().contains("跟随系统"), "设置 names the language shown, also while it follows the system: " + page.mark(3).note())
	_check(overview.others() == 0 and page.paper.slip_count() >= 4, "a new journey: no other character's save; a slip for each slot")
	# A save of this journey.
	_check(shell.request_save_slots() and page.adopted() and PlaqueMark.of(shell.save_button) != null and save_row.vertical and shell.slot_panel.hosted() and page.paper.choosing(), "the slot list: the rows stay the page's plaques under it; a slot is chosen on the paper's slips (slot_slips_test)")
	_check(shell.choose_slot_row(0), "an empty slot saves at once")
	await _saved(tree, shell)
	_check(shell.last_result() != null and shell.last_result().succeeded(), "saved")
	shell.dismiss_current_result()
	await _frames(tree, 4)
	overview = page.overview()
	_check(shell.menu_hosted() and page.adopted() and page.mark(1).note() == "上次存档：不到一分钟前", "back on 系统: 存档 tells of the save just made: " + page.mark(1).note())
	var mine_at: int = _slip_of(page.paper, SLOT_1)
	_check(mine_at >= 0 and page.paper.slip_mine(mine_at) and page.paper.slip_lines(mine_at)[1].begins_with("凌雪"), "its slip carries the 本程 seal")
	# TEST-ONLY: another character's save in slot 2 (this journey's save under another run and
	# name).
	var data: Dictionary = JSON.parse_string(files.files[profile.for_slot(SLOT_1).canonical_path()].get_string_from_utf8())
	data["item_id_allocator"]["scope"] = "another-run"
	data["player"]["identity"]["display_name"] = "沈青梧"
	files.files[profile.for_slot(SLOT_2).canonical_path()] = JSON.stringify(data).to_utf8_buffer()
	_check(shell.request_resume(), "back in the world")
	await _frames(tree, 2)
	_check(shell.request_pause() and shell.menu_hosted(), "the pause again")
	await _frames(tree, 4)
	overview = page.overview()
	var theirs_at: int = _slip_of(page.paper, SLOT_2)
	_check(overview.others() == 1 and page.mark(2).note() == overview.load_line() and page.mark(2).note().ends_with("1 份是别的角色"), "读档 says one save is another character's: " + page.mark(2).note())
	_check(theirs_at >= 0 and not page.paper.slip_mine(theirs_at) and page.paper.slip_lines(theirs_at)[1].begins_with("沈青梧") and page.paper.slip_mine(_slip_of(page.paper, SLOT_1)), "that slip names its character and carries no seal; this journey's keeps its own")
	_check(page.mark(1).note() == "上次存档：不到一分钟前", "存档's line still counts this journey's saves alone")
	# Writing over another character's save asks so; over one's own, as before.
	_check(shell.request_save_slots() and shell.choose_slot_row(1), "存档 on the other character's slot")
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.RESULT and shell.result_prompt.is_asking() and shell.result_label.text == "这是另一位角色的存档。覆盖它？" and shell.result_prompt.detail.text.contains("沈青梧"), "asks, saying whose it is: " + shell.result_label.text)
	_check(shell.dismiss_current_result() and shell.choose_slot_row(0), "存档 on one's own slot")
	_check(shell.result_prompt.is_asking() and shell.result_label.text == "覆盖这一位的存档？", "asks as it always did: " + shell.result_label.text)
	_check(shell.dismiss_current_result() and shell.cancel_slots() and shell.menu_hosted() and page.adopted(), "返回: 系统 again, the plaques back")
	# Another tab: the rows go home as buttons.
	menu.tab_buttons[GameMenu.Tab.INVENTORY].pressed.emit()
	await _frames(tree, 2)
	var home: bool = true
	for index: int in buttons.size():
		home = home and PlaqueMark.of(buttons[index]) == null and buttons[index].theme_type_variation == (&"PrimaryButton" if index == 0 else &"") and shell.pause_panel.is_ancestor_of(buttons[index])
	_check(home and not page.adopted() and not save_row.vertical, "another tab: the buttons home in the pause panel, as they were")
	menu.close()
	await _frames(tree, 2)
	# Pausing while the autosave is being written does not wait for it: the slips are the ones
	# last read, and follow once the write is done.
	var host: OldPineGameRuntimeHost = shell.runtime_host()
	# TEST-ONLY: suites run with the autosave off (TestDeath); on for this moment.
	TestDeath.use()
	_check(host.autosave().begin(session, Time.get_ticks_msec() + 10_000_000), "an autosave sets off")
	TestDeath.restore()
	_check(shell.request_pause() and shell.menu_hosted() and host.saves_under_way() and shell._pause_rows_owed, "the pause shows at once, the write still under way")
	# The write takes a second or more of real time, however fast the frames go by.
	var until_ms: int = Time.get_ticks_msec() + 60_000
	while (host.saves_under_way() or shell._pause_rows_owed) and Time.get_ticks_msec() < until_ms:
		await tree.process_frame
	await _frames(tree, 2)
	var auto_at: int = _slip_of(page.paper, AUTO)
	_check(not shell._pause_rows_owed and auto_at >= 0 and page.paper.slip_mine(auto_at) and page.paper.slip_row(auto_at).saved_at_utc == host.autosave_row().saved_at_utc, "the write done: the autosave's slip is the one just written")
	_check(page.mark(2).note() == page.overview().load_line() and page.overview().saves() == 3, "and 读档's line counts it: " + page.mark(2).note())
	_check(shell.request_resume(), "back in the world")
	shell.queue_free()
	await _frames(tree, 2)


func _saved(tree: SceneTree, shell: ApplicationShellController) -> void:
	for _frame: int in 2000:
		await tree.process_frame
		if shell.shell_state().mode() != ApplicationShellState.Mode.SAVING:
			return


func _slip_of(paper: SystemPaper, slot_id: StringName) -> int:
	for index: int in paper.slip_count():
		if paper.slip_row(index).slot_id == slot_id:
			return index
	return -1


# --- fixtures ---


## TEST-ONLY: the journey of 凌雪 (RUN) with four slots: her autosave of two hours ago, her save
## of three minutes ago, 沈青梧's of five days ago (a ghost, in 岚城), and an empty one.
func _overview() -> ApplicationPauseOverview:
	var overview := ApplicationPauseOverview.new()
	overview.display_name = "凌雪"
	overview.gender = CharacterState.GENDER_FEMALE
	overview.zone_id = _zone(&"snow.inn")
	overview.played_seconds = 3900
	overview.run_id = RUN
	overview.settings_line = "窗口 · 简体中文"
	overview.now_unix = NOW
	var other: GameSaveSlotSummary = _save(SLOT_2, &"run-there", "沈青梧", 86400 * 5)
	other.zone_id = _zone(&"lancheng.street")
	other.played_seconds = 45600
	other.ghost = true
	overview.set_rows([_empty(SLOT_3), _save(SLOT_1, RUN, "凌雪", 180), other, _save(AUTO, RUN, "凌雪", 7500)])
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


## TEST-ONLY: the pause's rows as the shell's scene has them (继续; 存档 and 读档 in a row of
## their own; 设置; 返回主菜单), in the page's column.
func _pause_rows(page: SystemPage) -> Array[Button]:
	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 16)
	page.column.add_child(actions)
	var save_row := BoxContainer.new()
	save_row.add_theme_constant_override("separation", 12)
	var rows: Array[Button] = []
	for label: String in ["继续游戏", "存档", "读档", "设置", "返回主菜单"]:
		var button := Button.new()
		button.text = label
		button.custom_minimum_size = Vector2(0, 44)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rows.append(button)
	rows[0].theme_type_variation = &"PrimaryButton"
	actions.add_child(rows[0])
	actions.add_child(save_row)
	save_row.add_child(rows[1])
	save_row.add_child(rows[2])
	actions.add_child(rows[3])
	actions.add_child(rows[4])
	return rows


func _frames(tree: SceneTree, count: int = 3) -> void:
	for _frame: int in count:
		await tree.process_frame


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append(message)
