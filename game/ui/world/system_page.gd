class_name SystemPage
extends Container

## The menu's 系统 page (the pause), 「歇脚帖」 (DECISIONS「系统页」): at the left the pause's five
## rows as plaques — a small picture, the row's name, a line of how things stand now (上次存档：
## 3 分钟前) — and at the right a paper: the journey being played and a slip for each save slot
## (SystemPaper).
##
## The rows are the shell's own buttons: it moves its column into `column` while the game is
## paused (ApplicationShellController._render_pause_surface), hands the five to adopt() to be
## dressed as plaques, and what the page says to fill(). Everything they do is the shell's.
##
## A window too low for a line under each name (1280×720) shows low plaques with the name
## alone; a page too narrow for the paper, or one the shell has not filled, shows the column
## alone, in the middle.

const SIDE: float = 20.0
## The room over the column beside the paper.
const TOP: float = 4.0
const BETWEEN: float = 36.0
const COLUMN_SHARE: float = 0.34
const COLUMN_MIN: float = 280.0
const COLUMN_MAX: float = 440.0
## Without the paper the column is this wide, in the middle (the page as it was).
const COLUMN_ALONE: float = 400.0
## The paper needs this much width beside the column.
const PAPER_MIN: float = 300.0
## A page at least this high holds tall plaques (a name and a line).
const TALL_FROM: float = 500.0
const GAP_TALL: int = 10
const GAP_LOW: int = 6
## The opening (「手感」 on): the rows come in from the left one after another, the paper rises,
## the slips are dealt.
const ROW_EACH: float = 0.06
const ROW_SECONDS: float = 0.3
const ROW_FROM: float = -60.0
const PAPER_AFTER: float = 0.12
const PAPER_SECONDS: float = 0.35
const PAPER_RISE: float = 16.0
const SLIPS_AFTER: float = 0.3
## Kept on a row's box while its rows are dressed: the gap it had.
const WORE_GAP: StringName = &"plaque_wore_gap"

## The pause's column is hosted here (GameMenu.system_mount).
var column: VBoxContainer
var paper: SystemPaper
var _rows: Array[Button] = []
var _marks: Array[PlaqueMark] = []
var _save_row: BoxContainer
var _actions: BoxContainer
var _overview: ApplicationPauseOverview
var _clock: float = INF
var _was_shown: bool = false


func _init() -> void:
	name = "SystemPage"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	column = VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	paper = SystemPaper.new()
	add_child(paper)
	set_process(false)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_READY:
			# Ticking only while it opens (it may have begun to as it entered the tree, shown).
			set_process(opening())
		NOTIFICATION_SORT_CHILDREN:
			_arrange()
		NOTIFICATION_VISIBILITY_CHANGED:
			_shown_changed()
		NOTIFICATION_TRANSLATION_CHANGED:
			_write_notes()
			queue_sort()


func _get_minimum_size() -> Vector2:
	return Vector2(0.0, column.get_combined_minimum_size().y if column != null else 0.0)


# --- the shell's side ---


## The pause's five buttons, now on this page: dressed as plaques, 存档 and 读档 one over the
## other.
func adopt(resume: Button, save: Button, load_from: Button, settings: Button, back: Button) -> void:
	release()
	_rows = [resume, save, load_from, settings, back]
	var kinds: Array[PlaqueMark.Kind] = [PlaqueMark.Kind.RESUME, PlaqueMark.Kind.SAVE, PlaqueMark.Kind.LOAD, PlaqueMark.Kind.SETTINGS, PlaqueMark.Kind.RETURN]
	for index: int in _rows.size():
		_marks.append(PlaqueMark.dress(_rows[index], kinds[index], index == 0))
	_save_row = save.get_parent() as BoxContainer
	if _save_row != null and _save_row != resume.get_parent():
		_save_row.set_meta(WORE_GAP, _save_row.get_theme_constant("separation"))
		_save_row.vertical = true
	else:
		_save_row = null
	_actions = resume.get_parent() as BoxContainer
	if _actions != null:
		_actions.set_meta(WORE_GAP, _actions.get_theme_constant("separation"))
	for button: Button in [save, load_from]:
		button.focus_entered.connect(_light)
		button.focus_exited.connect(_light)
		button.mouse_entered.connect(_light)
		button.mouse_exited.connect(_light)
	_write_notes()
	# Already visible: the settings book is giving the pause buttons back.
	if is_visible_in_tree():
		_settle()
		MenuMotion.returned_to(self)
	queue_sort()


## The buttons as they were before adopt() (the shell takes its column back).
func release() -> void:
	for button: Button in _rows:
		if not is_instance_valid(button):
			continue
		for event: Signal in [button.focus_entered, button.focus_exited, button.mouse_entered, button.mouse_exited]:
			if event.is_connected(_light):
				event.disconnect(_light)
	strip(_rows)
	_rows.clear()
	_marks.clear()
	_save_row = null
	_actions = null
	paper.light(SystemPaper.Lit.NONE)


## `rows` as the buttons they were, whatever page dressed them (the shell calls this when the
## page is gone before its rows came home).
static func strip(rows: Array[Button]) -> void:
	for button: Button in rows:
		if not is_instance_valid(button):
			continue
		PlaqueMark.undress(button)
		button.position.x = 0.0
		button.modulate.a = 1.0
		var box: BoxContainer = button.get_parent() as BoxContainer
		if box != null and box.has_meta(WORE_GAP):
			box.add_theme_constant_override("separation", int(box.get_meta(WORE_GAP)))
			box.remove_meta(WORE_GAP)
			# 存档 and 读档 stand side by side again in their own row.
			if box.vertical and box.get_child_count() == 2:
				box.vertical = false


func adopted() -> bool:
	return not _rows.is_empty()


## What the page says now: the journey, the slots, the rows' lines.
func fill(overview: ApplicationPauseOverview) -> void:
	_overview = overview
	paper.fill(overview)
	_write_notes()
	queue_sort()


func overview() -> ApplicationPauseOverview:
	return _overview


## The plaque of row `index` (0 继续, 1 存档, 2 读档, 3 设置, 4 返回主菜单); null before adopt().
func mark(index: int) -> PlaqueMark:
	return null if index < 0 or index >= _marks.size() else _marks[index]


func row_button(index: int) -> Button:
	return null if index < 0 or index >= _rows.size() else _rows[index]


func _write_notes() -> void:
	if _overview == null or _marks.size() < 5:
		return
	var lines: Array[String] = [_overview.resume_line(), _overview.save_line(), _overview.load_line(), _overview.settings_line, _overview.return_line()]
	for index: int in _marks.size():
		_marks[index].set_note(lines[index])


## The slips the row under the hand can use light up.
func _light() -> void:
	var which: SystemPaper.Lit = SystemPaper.Lit.NONE
	if _rows.size() == 5:
		for pair: Array in [[_rows[1], SystemPaper.Lit.SAVE], [_rows[2], SystemPaper.Lit.LOAD]]:
			var button: Button = pair[0]
			if is_instance_valid(button) and not button.disabled and (button.has_focus() or button.is_hovered()):
				which = pair[1]
	paper.light(which)


# --- where things stand ---


## Whether the paper stands beside the column: there is something to say on it (the shell
## filled the page) and the room for it.
func paper_shown() -> bool:
	return _overview != null and size.x >= SIDE * 2.0 + COLUMN_MIN + BETWEEN + PAPER_MIN


## Whether the plaques hold a line under their names.
func tall() -> bool:
	return size.y >= TALL_FROM and paper_shown()


func column_wide() -> float:
	if not paper_shown():
		return minf(COLUMN_ALONE, size.x)
	return clampf(size.x * COLUMN_SHARE, COLUMN_MIN, COLUMN_MAX)


## Whether every row's name fits its plaque in the title's letters.
func _names_fit_big(wide: float) -> bool:
	var font: Font = get_theme_default_font()
	var room: float = wide - GameTheme.PLAQUE_PAD_BIG.x - GameTheme.PLAQUE_PAD_BIG.z
	for button: Button in _rows:
		if is_instance_valid(button) and font.get_string_size(KoreanText.without_joiners(tr(button.text)), HORIZONTAL_ALIGNMENT_LEFT, -1, GameTheme.PIXEL_SIZE).x > room:
			return false
	return true


func _arrange() -> void:
	var wide: float = column_wide()
	var is_tall: bool = tall()
	var big: bool = is_tall and _names_fit_big(wide)
	for item: PlaqueMark in _marks:
		if is_instance_valid(item):
			item.set_size_kind(is_tall, big)
	var gap: int = GAP_TALL if is_tall else GAP_LOW
	if adopted():
		if is_instance_valid(_actions):
			_actions.add_theme_constant_override("separation", gap)
		if is_instance_valid(_save_row):
			_save_row.add_theme_constant_override("separation", gap)
	paper.visible = paper_shown()
	if paper.visible:
		fit_child_in_rect(column, Rect2(SIDE, TOP, wide, size.y - TOP))
		var left: float = SIDE + wide + BETWEEN
		fit_child_in_rect(paper, Rect2(left, 0.0, size.x - left - SIDE, size.y))
	else:
		fit_child_in_rect(column, Rect2((size.x - wide) * 0.5, 0.0, wide, size.y))
	_pose()


# --- the opening ---


func _shown_changed() -> void:
	var shown: bool = is_visible_in_tree()
	if shown and not _was_shown:
		open()
	elif not shown:
		_settle()
	_was_shown = shown


## The page comes up: the rows from the left, the paper from below, the slips dealt.
func open() -> void:
	if MenuMotion.switching(self) or not moving():
		_settle()
		return
	_clock = 0.0
	set_process(true)
	_pose()


func finish_opening() -> void:
	if opening():
		_settle()


static func moving() -> bool:
	var catalog: ContentCatalog = GameContent.catalog()
	return catalog != null and catalog.pacing().feel.menu_fade_seconds > 0.0


## How long the opening takes with the rows and slips there are.
func opening_seconds() -> float:
	return maxf(ROW_EACH * 4.0 + ROW_SECONDS, SLIPS_AFTER + SystemPaper.DEAL_EACH * maxi(paper.slip_count() - 1, 0) + SystemPaper.DEAL_SECONDS)


func opening() -> bool:
	return not is_inf(_clock)


func _process(delta: float) -> void:
	_clock += delta
	if _clock >= opening_seconds():
		_settle()
		return
	_pose()


## Everything where it rests.
func _settle() -> void:
	_clock = INF
	set_process(false)
	_pose()


func _pose() -> void:
	var still: bool = is_inf(_clock)
	for index: int in _rows.size():
		var button: Button = _rows[index]
		if not is_instance_valid(button):
			continue
		var came: float = 1.0 if still else ease(clampf((_clock - index * ROW_EACH) / ROW_SECONDS, 0.0, 1.0), 0.3)
		button.position.x = (1.0 - came) * ROW_FROM
		button.modulate.a = came
	var rose: float = 1.0 if still else ease(clampf((_clock - PAPER_AFTER) / PAPER_SECONDS, 0.0, 1.0), 0.3)
	paper.modulate.a = rose
	if paper.visible:
		paper.position.y = (1.0 - rose) * PAPER_RISE
	paper.deal(INF if still else _clock - SLIPS_AFTER)
