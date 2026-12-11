class_name LedgerRow
extends Button

## A line of a ledger on paper (the interaction popup's 购买 and 请教, DECISIONS「交互窗口」):
## a name, a row of dots, a figure at the right end. The line read (under the focus or the
## pointer) opens under itself: its small picture, a note in a few lines, a word at the left
## of its foot and, at the right, what pressing it does on a lacquer plate. Pressing the line
## does it. Off paper (`ledger` false) it is the plain list row it was, its `text` shown.
## `companions` are controls that keep it open while one of them has the focus or the pointer
## (连续请教 beside a skill's line); they show only while it is open.

## The closed line's height, and how much opens under it.
const LINE: float = 32.0
const OPENED: float = 90.0
## A line more when the foot has no room for the aside beside the plates.
const ASIDE_LINE: float = 28.0
## The note's two lines, and the foot's plates when no companion is taller.
const NOTE_ROOM: float = 56.0
const FOOT_TALL: float = 34.0
const OPEN_SECONDS: float = 0.2

var ledger: bool = false:
	set(value):
		if ledger == value:
			return
		ledger = value
		_dress()
var title: String = ""
var figure: String = ""
var note: String = ""
var aside: String = ""
var act: String = ""
## The item pictured on the opened line ("" none).
var item: StringName = &""
var icons: ItemIcons
var companions: Array[Control] = []
## The row's height off paper.
var plain_height: float = 44.0
## 0 … 1: how far the line has opened.
var _open: float = 0.0
## Where the act's plate ends (before the companions at the foot).
var _plate_end: float = 0.0
## The aside has its own line over the plates (no room beside them).
var _aside_over: bool = false
## A companion the focus is handed to once the line has opened (focus_companion()).
var _hand_on: Control


func _init() -> void:
	theme_type_variation = &"RowButton"
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	mouse_entered.connect(_pointed)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


## On paper the line draws itself: the button's own box and text are let go.
func _dress() -> void:
	var states: Array[String] = ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]
	var colours: Array[String] = ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]
	# The button's own words are not shown on paper: they do not make the line wider either
	# (trimming, not clip_text: ResponsivePanelLayout turns that one off on every button).
	text_overrun_behavior = TextServer.OVERRUN_TRIM_CHAR if ledger else TextServer.OVERRUN_NO_TRIMMING
	if ledger:
		var none := StyleBoxEmpty.new()
		for state: String in states:
			add_theme_stylebox_override(state, none)
		for colour: String in colours:
			add_theme_color_override(colour, Color(0, 0, 0, 0))
	else:
		for state: String in states:
			remove_theme_stylebox_override(state)
		for colour: String in colours:
			remove_theme_color_override(colour)
		_open = 0.0
		custom_minimum_size.y = plain_height
		tooltip_text = ""
		focus_neighbor_right = NodePath()
		for companion: Control in companions:
			if is_instance_valid(companion):
				companion.focus_neighbor_left = NodePath()
				companion.show()
	queue_redraw()


## Whether the line is the one read now.
func read() -> bool:
	if not ledger or disabled:
		return false
	if has_focus():
		return true
	for companion: Control in companions:
		if is_instance_valid(companion) and companion.has_focus():
			return true
	return false


## The focus for `companion`, which shows only while the line is open: off paper (or shown
## already) it takes it; on paper the line takes it now and hands it on once it has opened.
func focus_companion(companion: Control) -> void:
	if not ledger or companion.is_visible_in_tree():
		companion.grab_focus()
	elif not disabled and focus_mode != Control.FOCUS_NONE:
		_hand_on = companion
		grab_focus()


## The pointer reads the line: it takes the focus, so one line is open at a time.
func _pointed() -> void:
	if ledger and not disabled and focus_mode != Control.FOCUS_NONE:
		grab_focus()


## The line's height now. A Button's minimum is its own (the script's _get_minimum_size() is
## not asked), so the line keeps it as its custom minimum, set again each frame:
## ResponsivePanelLayout writes minimums back as it first saw them.
func _tall() -> float:
	return LINE + _opened() * _eased()


## How much opens: the note's lines, the aside's own line when it has one, and the foot.
func _opened() -> float:
	return maxf(OPENED, NOTE_ROOM + (ASIDE_LINE if _aside_over else 0.0) + _foot_tall())


## The foot's height: the act's plate, or the tallest companion standing there.
func _foot_tall() -> float:
	var tall: float = FOOT_TALL
	for companion: Control in companions:
		if is_instance_valid(companion) and companion.get_parent() == self:
			tall = maxf(tall, companion.get_combined_minimum_size().y + 4.0)
	return tall


func _eased() -> float:
	return 1.0 - pow(1.0 - _open, 3.0)


func _process(delta: float) -> void:
	if not ledger:
		return
	var want: float = 1.0 if read() else 0.0
	if not is_equal_approx(_open, want):
		_open = move_toward(_open, want, delta / OPEN_SECONDS)
		queue_redraw()
	if not is_equal_approx(custom_minimum_size.y, _tall()):
		custom_minimum_size.y = _tall()
	var right: float = size.x - 2.0
	for companion: Control in companions:
		if not is_instance_valid(companion):
			continue
		companion.visible = _open > 0.6
		# One that is the line's own child stands at the foot's right end, the plate before it.
		if companion.get_parent() == self:
			var room: Vector2 = companion.get_combined_minimum_size()
			companion.size = room
			companion.position = Vector2(right - room.x, LINE + _opened() - room.y - 4.0)
			right -= room.x + 10.0
			if companion.focus_neighbor_left.is_empty():
				companion.focus_neighbor_left = companion.get_path_to(self)
				focus_neighbor_right = get_path_to(companion)
	# The focus promised to a companion: handed on once the line has opened far enough to show it.
	if _hand_on != null:
		if not is_instance_valid(_hand_on) or not has_focus():
			_hand_on = null
		elif _hand_on.is_visible_in_tree():
			_hand_on.grab_focus()
			_hand_on = null
	if not is_equal_approx(_plate_end, right):
		_plate_end = right
		queue_redraw()
	var over: bool = false
	if not aside.is_empty() and _open > 0.0:
		var font: Font = get_theme_default_font()
		var px: int = get_theme_default_font_size()
		var plate: float = 0.0 if act.is_empty() else font.get_string_size(act, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 28.0
		over = font.get_string_size(aside, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > _plate_end - plate - 12.0 - _left()
	if over != _aside_over:
		_aside_over = over
		queue_redraw()


## Where the opened line's words begin: past its small picture, when it has one.
func _left() -> float:
	return 58.0 if icons != null and not item.is_empty() and icons.icon(item) != null else 0.0


func _draw() -> void:
	if not ledger:
		return
	var font: Font = get_theme_default_font()
	var px: int = get_theme_default_font_size()
	var fade: float = 0.5 if disabled else 1.0
	var base: float = (LINE - font.get_ascent(px) - font.get_descent(px)) * 0.5 + font.get_ascent(px)
	var figure_wide: float = font.get_string_size(figure, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var name_room: float = maxf(size.x - figure_wide - 40.0, 40.0)
	var name_wide: float = minf(font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x, name_room)
	draw_string(font, Vector2(0.0, base), title, HORIZONTAL_ALIGNMENT_LEFT, name_room, px, Color(UiPalette.INK, fade))
	draw_string(font, Vector2(size.x - figure_wide, base), figure, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(UiPalette.INK, fade))
	var dot: float = name_wide + 10.0
	while dot < size.x - figure_wide - 10.0:
		draw_rect(Rect2(dot, base - 3.0, 2.0, 2.0), Color(UiPalette.INK_SOFT, 0.55 * fade))
		dot += 8.0
	var eased: float = _eased()
	if eased <= 0.0:
		return
	# Read: a red stroke under the name, then what opens.
	draw_rect(Rect2(0.0, LINE - 4.0, name_wide * eased, 3.0), UiPalette.LACQUER)
	if eased < 0.55:
		return
	var show: float = clampf((eased - 0.55) / 0.45, 0.0, 1.0)
	var left: float = 0.0
	var picture: Texture2D = null if icons == null or item.is_empty() else icons.icon(item)
	if picture != null:
		var tile := Rect2(0.0, LINE + 2.0, 48.0, 48.0)
		draw_rect(tile, Color(UiPalette.PAPER_TILE, show))
		draw_rect(tile, Color(UiPalette.PAPER_SIDE, show), false, 1.0)
		draw_texture_rect(picture, tile.grow(-3.0), false, Color(1, 1, 1, show))
		left = 58.0
	if not note.is_empty():
		# Two lines of it; what does not fit ends in an ellipsis (the 背包 reads it whole).
		var lines := TextParagraph.new()
		lines.width = size.x - left
		lines.max_lines_visible = 2
		lines.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lines.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		lines.add_string(note, font, px)
		tooltip_text = note if lines.get_line_count() > 2 else ""
		lines.draw(get_canvas_item(), Vector2(left, LINE + 2.0), Color(UiPalette.INK_SOFT, show))
	var foot_tall: float = _foot_tall()
	var foot: float = LINE + _opened() - foot_tall
	var act_wide: float = 0.0 if act.is_empty() else font.get_string_size(act, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 28.0
	if not aside.is_empty() and _aside_over:
		draw_string(font, Vector2(left, foot - ASIDE_LINE + (ASIDE_LINE - font.get_ascent(px) - font.get_descent(px)) * 0.5 + font.get_ascent(px)), aside, HORIZONTAL_ALIGNMENT_LEFT, size.x - left, px, Color(UiPalette.INK_SOFT, show))
	elif not aside.is_empty():
		draw_string(font, Vector2(left, foot + (foot_tall - 4.0 - font.get_ascent(px) - font.get_descent(px)) * 0.5 + font.get_ascent(px)), aside, HORIZONTAL_ALIGNMENT_LEFT, maxf((_plate_end if _plate_end > 0.0 else size.x) - left - act_wide - 12.0, 40.0), px, Color(UiPalette.INK_SOFT, show))
	if not act.is_empty():
		var wide: float = act_wide
		var plate := Rect2((_plate_end if _plate_end > 0.0 else size.x - 2.0) - wide, foot, wide, 30.0)
		# Beside a companion it is as tall as it.
		for companion: Control in companions:
			if is_instance_valid(companion) and companion.get_parent() == self:
				plate.position.y = companion.position.y
				plate.size.y = companion.size.y - 2.0
		draw_rect(Rect2(plate.position + Vector2(2.0, 3.0), plate.size), Color(UiPalette.OUTLINE, 0.45 * show))
		draw_rect(plate, Color(UiPalette.LACQUER, show))
		draw_rect(Rect2(plate.position, Vector2(plate.size.x, 3.0)), Color(UiPalette.LACQUER.lightened(0.16), show))
		draw_rect(Rect2(plate.position.x, plate.end.y - 4.0, plate.size.x, 4.0), Color(UiPalette.LACQUER_SIDE, show))
		draw_string(font, Vector2(plate.position.x + 14.0, plate.position.y + (plate.size.y - 4.0 - font.get_ascent(px) - font.get_descent(px)) * 0.5 + font.get_ascent(px)), act, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(UiPalette.LIGHT_TEXT, show))
	if has_focus():
		draw_rect(Rect2(-6.0, 0.0, size.x + 12.0, size.y), Color(UiPalette.LACQUER, 0.35), false, 1.0)
