class_name SlotListPanel
extends Control

## The slot list (现代基线 A; DECISIONS「存档位」, 「存档栏」): a save is saved to and read from
## its slip. The shell (ApplicationShellController) says which rows there are and makes
## what it will of the choice; this panel puts them on a SystemPaper and lays one button over
## each slip (a stop: it has the row's words and takes the hand, the paper draws).
##
## Over the pause's 系统 page the slips are the page's own (`on`): everything but the paper
## steps back, and the slips are picked where they lie. Anywhere else (the title's 读取存档, a
## pause without the page or too narrow for its paper) the panel brings a sheet of its own, the
## slips one under another, in from the right.
##
## A question about a slip (覆盖, 读取) is answered on it: ask_on() takes the shell's prompt
## onto a note pinned over the slip's words, and gives it back.

signal chosen(index: int)
signal cancelled

## The sheet of its own: no wider, no higher, this far from the screen's right edge.
const SHEET_WIDE: float = 600.0
const SHEET_SHARE: float = 0.42
const SHEET_HIGH: float = 700.0
const SHEET_EDGE: float = 56.0
const SHEET_LEAST: Vector2 = Vector2(300.0, 240.0)
const OPEN_SECONDS: float = 0.22
const SLIDE: float = 90.0
## How far everything round the page's paper steps back, and the title round the sheet.
const SHADE: float = 0.62
const SHADE_SHEET: float = 0.5
## The note a question is asked on: no narrower, and this far inside the screen.
const NOTE_LEAST: float = 300.0
const BACK_SIZE: Vector2 = Vector2(104.0, 34.0)
## On the page's paper 返回 stands on the heading's line: a lower plaque.
const BACK_SIZE_LOW: Vector2 = Vector2(96.0, 28.0)
const BACK_LOW_MARGINS: Vector2 = Vector2(2.0, 5.0)

var _title: String = ""
var _buttons: Array[Button] = []
var _back: Button
## The paper the slips lie on now: the page's, or `_sheet`.
var _paper: SystemPaper
var _sheet: SystemPaper
var _hosted: bool = false
var _came: float = 1.0
## The note and what it holds: the prompt, where it came from, how it was set there.
var _note: PanelContainer
var _prompt: ConfirmPrompt
var _prompt_home: Node
var _prompt_at: int = -1
var _prompt_was: Array = []
var _asked: int = -1
## What the stops were last laid to (the paper moves and resizes with the window).
var _laid: Array[Rect2] = []
var _wired_columns: int = 0


func _init() -> void:
	name = "SlotListPanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet = SystemPaper.new()
	_sheet.name = "Sheet"
	_sheet.slips_only = true
	_sheet.visible = false
	add_child(_sheet)
	_back = Button.new()
	_back.name = "SlotBack"
	_back.text = "返回"
	_back.theme = PaperTheme.shared()
	_back.theme_type_variation = &"PaperButton"
	_back.pressed.connect(func() -> void: cancelled.emit())
	add_child(_back)
	InputGlyphs.decorate(_back, &"ui_cancel")
	_note = PanelContainer.new()
	_note.name = "SlipNote"
	_note.theme = PaperTheme.shared()
	_note.add_theme_stylebox_override("panel", _note_box())
	_note.visible = false
	add_child(_note)
	_paper = _sheet
	visibility_changed.connect(_on_visibility_changed)


static func _note_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = UiPalette.PAPER_WASH
	box.border_color = UiPalette.LACQUER
	box.set_border_width_all(2)
	box.border_width_left = 4
	box.shadow_color = Color(UiPalette.OUTLINE, 0.3)
	box.shadow_size = 3
	box.shadow_offset = Vector2(2.0, 3.0)
	box.content_margin_left = 16
	box.content_margin_right = 12
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box


## Shows `rows`, each [text, enabled], for `slots` (the same rows as their files read):
## `headings[i]` stands for row i's slot name where it is not empty. `saving`: they are chosen
## to save in, else to read. `on`: the 系统 page's paper to choose them on (null: a sheet of
## the panel's own). A press answers chosen(its index).
func present(title: String, rows: Array[Array], slots: Array[GameSaveSlotSummary], headings: Array[String], saving: bool, on: SystemPaper = null) -> void:
	_title = title
	for button: Button in _buttons:
		remove_child(button)
		button.queue_free()
	_buttons.clear()
	var usable: Array[bool] = []
	for index: int in rows.size():
		var button := Button.new()
		button.name = "Slot%d" % index
		button.text = String(rows[index][0])
		button.disabled = not bool(rows[index][1])
		usable.append(not button.disabled)
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		# The paper draws the slip, the hand's place on it too: the stop itself shows nothing
		# and is as small as its slip (its words would hold it higher than a slip of one line).
		button.flat = true
		button.clip_text = true
		button.self_modulate = Color(1, 1, 1, 0)
		button.add_theme_font_size_override("font_size", 1)
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button.set_meta(TitleMenuFx.NO_ARROW, true)
		button.pressed.connect(func() -> void: chosen.emit(index))
		button.focus_entered.connect(_point.bind(index))
		button.gui_input.connect(_hover.bind(button))
		add_child(button)
		_buttons.append(button)
	move_child(_back, -1)
	move_child(_note, -1)
	_leave_paper()
	_hosted = on != null and on.is_visible_in_tree()
	_paper = on if _hosted else _sheet
	if not _hosted:
		_sheet.sheet_title = title
		var words := ApplicationPauseOverview.new()
		if on != null and on.overview() != null:
			words.run_id = on.overview().run_id
		_sheet.fill(words)
	_sheet.visible = not _hosted
	_dress_back()
	_paper.choose(slots, headings, usable, SystemPaper.Purpose.SAVE if saving else SystemPaper.Purpose.LOAD)
	_came = 0.0 if SystemPage.moving() else 1.0
	_laid.clear()
	_lay()
	queue_redraw()


func buttons() -> Array[Button]:
	return _buttons


func back_button() -> Button:
	return _back


func title() -> String:
	return _title


## The paper the slips are chosen on.
func paper() -> SystemPaper:
	return _paper


## Whether they are the 系统 page's own slips.
func hosted() -> bool:
	return _hosted


## The note a question is asked on.
func note() -> Control:
	return _note


## The slip a question is asked about (-1: none).
func asked() -> int:
	return _asked


## A question about slip `index` is answered on it: `prompt` comes onto the note (-1: it
## goes home). The shell asks with it after this (the prompt is put away for the move).
func ask_on(index: int, prompt: ConfirmPrompt) -> void:
	if index == _asked and (index < 0 or _prompt == prompt):
		return
	if _prompt != null:
		_prompt.dismiss()
		PaperTheme.undress(_note)
		_prompt.message_min_height = float(_prompt_was[0])
		_prompt.centered = bool(_prompt_was[1])
		ResponsivePanelLayout.reparent_content(_prompt, _prompt_home)
		_prompt_home.move_child(_prompt, _prompt_at)
		_prompt = null
	_asked = index
	_note.visible = index >= 0
	_paper.ask(index)
	if index < 0 or prompt == null:
		_asked = -1
		return
	prompt.dismiss()
	_prompt = prompt
	_prompt_home = prompt.get_parent()
	_prompt_at = prompt.get_index()
	_prompt_was = [prompt.message_min_height, prompt.centered]
	ResponsivePanelLayout.reparent_content(prompt, _note)
	prompt.message_min_height = 0.0
	prompt.centered = false
	_laid.clear()


## The words on the note are the dark window's: in ink once they are set.
func dress_note() -> void:
	if _prompt != null:
		PaperTheme.dress(_note)
		_laid.clear()


## The stops' neighbours (DECISIONS「存档栏」, 「手柄焦点区」): the slips as they lie, one
## under another or two across. Vertical moves prefer the same column in the next usable row.
## Horizontal moves never cross a row boundary. Past the slips'
## edge the hand stops, but for the side 返回 stands on: above them on the page's paper (its
## heading's line), under them on a sheet of the panel's own. Tab goes round.
func wire_focus() -> void:
	var at_place: Array[Button] = _by_place()
	var open: Array[int] = []
	for place: int in at_place.size():
		if not at_place[place].disabled:
			open.append(place)
	var columns: int = _paper.across()
	_wired_columns = columns
	var back_above: bool = not _paper.slips_only
	var stops: Array[Control] = []
	for place: int in open:
		stops.append(at_place[place])
	stops.append(_back)
	for at: int in stops.size():
		var stop: Control = stops[at]
		stop.focus_mode = Control.FOCUS_ALL
		stop.focus_previous = stop.get_path_to(stops[(at - 1 + stops.size()) % stops.size()])
		stop.focus_next = stop.get_path_to(stops[(at + 1) % stops.size()])
		var up: Control = stop
		var down: Control = stop
		var left: Control = stop
		var right: Control = stop
		if stop == _back:
			if open.is_empty():
				pass
			elif back_above:
				# 返回 stands at the heading's right end: down to the top slip under it.
				down = at_place[_top_open(open, columns)]
			else:
				up = stops[open.size() - 1]
		else:
			var place: int = open[at]
			up = _next_row(at_place, place, -columns)
			down = _next_row(at_place, place, columns)
			if up == null:
				up = _back if back_above else stop
			if down == null:
				down = stop if back_above else _back
			if columns == 2:
				if place % 2 == 1 and open.has(place - 1):
					left = at_place[place - 1]
				elif place % 2 == 0 and open.has(place + 1):
					right = at_place[place + 1]
		stop.focus_neighbor_top = stop.get_path_to(up)
		stop.focus_neighbor_bottom = stop.get_path_to(down)
		stop.focus_neighbor_left = stop.get_path_to(left)
		stop.focus_neighbor_right = stop.get_path_to(right)


## From 返回, prefer the right-hand slip of the first usable row.
func _top_open(open: Array[int], columns: int) -> int:
	var first: int = open[0]
	return first + 1 if columns == 2 and first % 2 == 0 and open.has(first + 1) else first


## The stop keys and a pad start on: the first slip that can be picked, as they lie.
func first_stop() -> Control:
	for button: Button in _by_place():
		if not button.disabled:
			return button
	return _back


## The stops in the order their slips lie.
func _by_place() -> Array[Button]:
	var at_place: Array[Button] = []
	at_place.resize(_buttons.size())
	for index: int in _buttons.size():
		at_place[_paper.place_of(index)] = _buttons[index]
	return at_place


## Skip empty rows, including the missing right half of an odd final row.
func _next_row(at_place: Array[Button], place: int, step: int) -> Control:
	var column: int = place % absi(step)
	var row: int = place - column + step
	while row >= 0 and row < at_place.size():
		var at: int = row + column
		if at < at_place.size() and not at_place[at].disabled:
			return at_place[at]
		if absi(step) == 2:
			var other: int = row + 1 - column
			if other < at_place.size() and not at_place[other].disabled:
				return at_place[other]
		row += step
	return null


func _point(index: int) -> void:
	if _asked < 0:
		_paper.point(index)


## Keep the highlighted slip and the one Enter would activate together. A stationary
## pointer must not steal focus while the sheet slides in or a prompt closes.
func _hover(event: InputEvent, button: Button) -> void:
	if event is InputEventMouseMotion and not event.relative.is_zero_approx() and not button.disabled and not button.has_focus():
		button.grab_focus()


## A save is being written to `slot_id` (&"": none is): seen on its slip.
func write(slot_id: StringName) -> void:
	if is_instance_valid(_paper):
		_paper.write(slot_id)


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		ask_on(-1, null)
		_leave_paper()
		_sheet.visible = false
		_hosted = false
		_paper = _sheet


## The slips say the slots as they are again.
func _leave_paper() -> void:
	if _paper != null and is_instance_valid(_paper):
		_paper.write(&"")
		_paper.rest()


func _process(delta: float) -> void:
	if not visible:
		return
	# The page's paper was put away under the list (a window made narrow): the sheet takes
	# its rows over.
	if _hosted and (not is_instance_valid(_paper) or not _paper.is_visible_in_tree()):
		_take_over()
	if _came < 1.0:
		_came = minf(_came + delta / OPEN_SECONDS, 1.0)
		_laid.clear()
		queue_redraw()
	_lay()
	# The note's words find their lines a frame after they are set: measured as they stand.
	if _asked >= 0:
		_lay_note(paper_rect())
	var focused: Control = get_viewport().gui_get_focus_owner()
	if _asked < 0 and focused == _back:
		_paper.point(-1)


func _take_over() -> void:
	var slots: Array[GameSaveSlotSummary] = []
	var headings: Array[String] = []
	var usable: Array[bool] = []
	var saving: bool = true
	var writing: StringName = &""
	var pointed: int = -1
	if is_instance_valid(_paper):
		writing = _paper.writing()
		pointed = _paper.pointed()
		saving = _paper.purpose() == SystemPaper.Purpose.SAVE
		for index: int in _paper.slip_count():
			slots.append(_paper.slip_row(index))
			headings.append(_paper.choice_heading(index))
			usable.append(_paper.slip_usable(index))
		var words := ApplicationPauseOverview.new()
		if _paper.overview() != null:
			words.run_id = _paper.overview().run_id
		_sheet.fill(words)
		_paper.write(&"")
		_paper.rest()
	_hosted = false
	_paper = _sheet
	_sheet.sheet_title = _title
	_sheet.visible = true
	_dress_back()
	_sheet.choose(slots, headings, usable, SystemPaper.Purpose.SAVE if saving else SystemPaper.Purpose.LOAD)
	_sheet.ask(_asked)
	_sheet.point(pointed)
	_sheet.write(writing)
	_wired_columns = 0
	_laid.clear()


## 返回 as high as its place: a sheet's foot has room for the plaque as it is, the heading's
## line on the page's paper for a lower one.
func _dress_back() -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		_back.remove_theme_stylebox_override(state)
		if not _hosted:
			continue
		var low: StyleBoxFlat = PaperTheme.shared().get_stylebox(state, &"PaperButton").duplicate()
		var sunk: bool = low.border_width_top > 0
		low.content_margin_top = BACK_LOW_MARGINS.y if sunk else BACK_LOW_MARGINS.x
		low.content_margin_bottom = BACK_LOW_MARGINS.x if sunk else BACK_LOW_MARGINS.y
		_back.add_theme_stylebox_override(state, low)


## Where the sheet of its own stands when it has come.
func sheet_rect() -> Rect2:
	var wide: float = clampf(size.x * SHEET_SHARE, minf(SHEET_LEAST.x, size.x - 16.0), SHEET_WIDE)
	var high: float = clampf(size.y - 80.0, minf(SHEET_LEAST.y, size.y - 8.0), SHEET_HIGH)
	var edge: float = minf(SHEET_EDGE, (size.x - wide) * 0.5)
	return Rect2(size.x - wide - edge, (size.y - high) * 0.5, wide, high)


## The paper's place in the panel's own measure.
func paper_rect() -> Rect2:
	return Rect2(_paper.global_position - global_position, _paper.size)


## The stops over their slips, 返回 in its place, the note over the slip it asks about.
func _lay() -> void:
	if not _hosted:
		var stands: Rect2 = sheet_rect()
		var eased: float = 1.0 - pow(1.0 - _came, 3.0)
		_sheet.position = stands.position + Vector2((1.0 - eased) * SLIDE, 0.0)
		_sheet.size = stands.size
		_sheet.modulate.a = eased
	var sheet: Rect2 = paper_rect()
	var now: Array[Rect2] = [sheet]
	for index: int in _buttons.size():
		now.append(_paper.slip_rect(index))
	if now == _laid:
		return
	_laid = now
	if not _back.disabled and _wired_columns != _paper.across():
		wire_focus()
	for index: int in _buttons.size():
		var slip: Rect2 = now[index + 1]
		_buttons[index].position = sheet.position + slip.position
		_buttons[index].size = slip.size
	var want: Vector2 = BACK_SIZE_LOW if _hosted else BACK_SIZE
	var back: Rect2 = _paper.back_rect(Vector2(maxf(want.x, _back.get_combined_minimum_size().x), want.y))
	_back.position = sheet.position + back.position
	_back.size = back.size
	_back.modulate.a = 1.0 if _hosted else _sheet.modulate.a
	_lay_note(sheet)
	queue_redraw()


## The note over the asked slip's words; where its words need more room than the slip has, it
## grows down the paper, or up from the slip's foot when the screen ends first.
func _lay_note(sheet: Rect2) -> void:
	if _asked < 0 or _asked >= _buttons.size():
		return
	var slip := Rect2(sheet.position + _paper.slip_rect(_asked).position, _paper.slip_rect(_asked).size)
	var words: Rect2 = _paper.words_rect(_asked)
	words.position += sheet.position
	var wide: float = minf(minf(maxf(words.size.x, NOTE_LEAST), size.x - 16.0), sheet.size.x - 16.0)
	if not is_equal_approx(_note.size.x, wide):
		_note.size = Vector2(wide, _note.size.y)
	var high: float = maxf(_note.get_combined_minimum_size().y, slip.size.y)
	var left: float = clampf(slip.end.x - wide, sheet.position.x + 8.0, sheet.end.x - wide - 8.0)
	# A note higher than its slip grows down; where that would leave the paper it is moved up
	# by as much as keeps it on.
	var top: float = maxf(minf(slip.position.y, minf(sheet.end.y, size.y) - 8.0 - high), 8.0)
	_note.position = Vector2(left, top).round()
	_note.size = Vector2(wide, high)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_laid.clear()


func _draw() -> void:
	if _hosted:
		# Everything but the paper steps back.
		var sheet: Rect2 = paper_rect()
		var shade := Color(UiPalette.SCRIM, SHADE * _came)
		draw_rect(Rect2(0.0, 0.0, size.x, sheet.position.y), shade)
		draw_rect(Rect2(0.0, sheet.end.y, size.x, size.y - sheet.end.y), shade)
		draw_rect(Rect2(0.0, sheet.position.y, sheet.position.x, sheet.size.y), shade)
		draw_rect(Rect2(sheet.end.x, sheet.position.y, size.x - sheet.end.x, sheet.size.y), shade)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(UiPalette.SCRIM, SHADE_SHEET * _came))
