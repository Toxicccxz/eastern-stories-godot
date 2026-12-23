class_name LedgerRow
extends Button

## A line of a ledger on paper (the interaction popup's 购买 and 请教, DECISIONS「交互窗口」):
## a name, a row of dots, a figure at the right end. The line read (under the focus or the
## pointer) opens under itself: its small picture, a note in a few lines, a word at the left
## of its foot and, at the right, what pressing it does on a stroke of vermilion; its name is
## on a stroke of ink then (DECISIONS「一笔」). Pressing the line does it. Off paper (`ledger` false) it is the plain list row it was, its `text` shown.
## `companions` are controls that keep it open while one of them has the focus or the pointer
## (连续请教 beside a skill's line); they show only while it is open.
## A line that is ticked (给予, `mark` set) has a small box at its left and is a toggle: pressed,
## a red seal comes down in the box and the name is written in red. A line whose thing is gone
## (sold at the 当铺, taken from a corpse) leave()s: a seal on it, then it folds away.

## The closed line's height, and how much opens under it.
const LINE: float = 32.0
const OPENED: float = 90.0
## A line more when the foot has no room for the aside beside the plates.
const ASIDE_LINE: float = 28.0
## The note's two lines, and the foot's plates when no companion is taller.
const NOTE_ROOM: float = 56.0
const FOOT_TALL: float = 34.0
const OPEN_SECONDS: float = 0.2
## How far the name of the line read moves in on its stroke, and the stroke past the name.
const STEP_IN: float = 14.0
const STROKE_PAST: float = 30.0
## A ticked line's box, and where its words begin.
const MARK_BOX: float = 20.0
const MARK_ROOM: float = 30.0
## A leaving line: the seal stands this long, then the line folds for FOLD_SECONDS.
const LEAVE_STANDS: float = 0.55
const FOLD_SECONDS: float = 0.3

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
## The seal's word of a line that is ticked ("" for a line that is pressed, not ticked).
var mark: String = "":
	set(value):
		mark = value
		toggle_mode = not value.is_empty()
		queue_redraw()
## The figure in a quieter ink: nothing can be done with this line's thing.
var dull: bool = false
## The row's height off paper.
var plain_height: float = 44.0
## 0 … 1: how far the line has opened.
var _open: float = 0.0
## Where the act's plate ends (before the companions at the foot).
var _plate_end: float = 0.0
## The aside has its own line over the plates (no room beside them).
var _aside_over: bool = false
## A long heading can wrap above the note, with the figure at the end of its last line.
var _title_lines: TextParagraph
var _aside_lines: TextParagraph
var _wrap_width: float = -1.0
var _heading_height: float = LINE
var _last_width: float = 0.0
## A companion the focus is handed to once the line has opened (focus_companion()).
var _hand_on: Control
## Seconds since the line was ticked, and since it began to leave (< 0: it stays).
var _marked_t: float = 9.0
var _leave_t: float = -1.0
var _leave_word: String = ""
## How often it was pressed, and how far the last press's stroke over the act is written.
var _beats: int = 0
var _struck: float = 1.0


func _init() -> void:
	theme_type_variation = &"RowButton"
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	mouse_entered.connect(_pointed)
	pressed.connect(func() -> void:
		_beats += 1
		_struck = 0.0)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	toggled.connect(func(on: bool) -> void:
		_marked_t = 0.0 if on else 9.0
		queue_redraw())


## An authored description's lines as one paragraph (the line's note wraps it itself): joined
## with a space where the language writes spaces between words.
static func paragraph(text: String) -> String:
	var lines: PackedStringArray = []
	for line: String in ShownText.of(text).strip_edges().split("\n", false):
		lines.append(line.strip_edges())
	return (" " if text.contains(" ") else "").join(lines)


## A carried or lying thing's description as a line's note (its definition's shown text).
static func item_note(item_definition_id: StringName) -> String:
	var content: ItemContentDefinition = GameContent.catalog().item(item_definition_id)
	return "" if content == null else paragraph(content.shown_description())


## A red seal pressed `since` seconds ago, drawn on `on` (inside its _draw()): it comes down
## large and settles. Its word shows when it fits the seal (one character in the brush hand; a
## short word smaller), else the seal alone.
static func seal(on: CanvasItem, centre: Vector2, word: String, side: float, since: float, alpha: float = 1.0) -> void:
	if since < 0.0 or alpha <= 0.0:
		return
	var down: float = clampf(since / 0.16, 0.0, 1.0)
	var grown: float = lerpf(2.1, 1.0, down * down)
	var shown: float = clampf(since / 0.07, 0.0, 1.0) * alpha
	on.draw_set_transform(centre, -0.1, Vector2(grown, grown))
	var box := Rect2(-side * 0.5, -side * 0.5, side, side)
	on.draw_rect(box, Color(UiPalette.LACQUER, shown))
	on.draw_rect(box.grow(-2.0), Color(UiPalette.BONE, 0.75 * shown), false, 1.0)
	var brush: Font = GameTheme.brush_font()
	var px: int = GameTheme.brush_size(int(side * 0.7))
	var wide: float = brush.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if wide > side - 6.0 and wide > 0.0:
		px = int(px * (side - 6.0) / wide)
		wide = brush.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if px >= 9 and not word.is_empty():
		on.draw_string(brush, Vector2(-wide * 0.5, -(brush.get_ascent(px) + brush.get_descent(px)) * 0.5 + brush.get_ascent(px)), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(UiPalette.BONE, shown))
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The line's thing is gone: on paper `word` is sealed on it and it folds away, then frees
## itself; elsewhere it goes at once. It takes no more presses and no focus.
func leave(word: String) -> void:
	if _leave_t >= 0.0:
		return
	disabled = true
	focus_mode = Control.FOCUS_NONE
	if not ledger or not is_visible_in_tree():
		if get_parent() != null:
			get_parent().remove_child(self)
		queue_free()
		return
	_leave_word = word
	_leave_t = 0.0
	queue_redraw()


## Whether the line is leaving (it is no longer one of the list).
func leaving() -> bool:
	return _leave_t >= 0.0 or is_queued_for_deletion()


## 0 … 1 as a leaving line folds.
func _fold() -> float:
	return clampf((_leave_t - LEAVE_STANDS) / FOLD_SECONDS, 0.0, 1.0) if _leave_t >= 0.0 else 0.0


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
				_focus_of(companion).focus_neighbor_left = NodePath()
				_focus_of(companion).focus_neighbor_top = NodePath()
				_focus_of(companion).focus_neighbor_right = NodePath()
				companion.show()
	queue_redraw()


## A key or a pad button that comes up from inside a companion (a number box's 确定) is not
## the line's own: only what the line hears while it holds the focus presses it.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse or has_focus() or companions.is_empty():
		return
	accept_event()


## Whether the line is the one read now.
func read() -> bool:
	if not ledger or disabled:
		return false
	if has_focus():
		return true
	for companion: Control in companions:
		if is_instance_valid(companion) and _focus_of(companion).has_focus():
			return true
	return false


## What takes the focus for `companion`: itself, or a number box's own line of text (a
## SpinBox never holds the focus itself).
static func _focus_of(companion: Control) -> Control:
	return (companion as SpinBox).get_line_edit() if companion is SpinBox else companion


## The focus for `companion`, which shows only while the line is open: off paper (or shown
## already) it takes it; on paper the line takes it now and hands it on once it has opened.
func focus_companion(companion: Control) -> void:
	if not ledger or companion.is_visible_in_tree():
		_focus_of(companion).grab_focus()
	elif not disabled and focus_mode != Control.FOCUS_NONE:
		_hand_on = companion
		grab_focus()


## The pointer reads the line: it takes the focus, so one line is open at a time.
func _pointed() -> void:
	if ledger and not disabled and focus_mode != Control.FOCUS_NONE:
		grab_focus()


## Called after setting a heading whose full wording matters (a teacher's training routes).
## Keep the usual dotted line when it fits. Otherwise the figure takes a line of its own
## only when it cannot stand beside the last words.
func wrap_caption() -> void:
	if not resized.is_connected(_check_width):
		resized.connect(_check_width)
		theme_changed.connect(wrap_caption)
	_wrap_width = size.x
	_title_lines = null
	_aside_lines = null
	_heading_height = LINE
	queue_redraw()
	var width: float = size.x - _begin()
	if width <= 0.0:
		return
	var font: Font = get_theme_default_font()
	var px: int = get_theme_default_font_size()
	if font.get_string_size(aside, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		_aside_lines = _wrap(aside, width, font, px)
	var number: float = font.get_string_size(figure, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if title.is_empty() or font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 12.0 + number <= width:
		return
	_title_lines = _wrap(title, width, font, px)
	_heading_height = _title_lines.get_size().y + 6.0
	_last_width = _title_lines.get_line_size(_title_lines.get_line_count() - 1).x
	if not figure.is_empty() and _last_width + 8.0 + number > width:
		_heading_height += font.get_height(px)
		_last_width = 0.0
	_heading_height = maxf(_heading_height, LINE)


func _check_width() -> void:
	if not is_equal_approx(_wrap_width, size.x):
		wrap_caption()


static func _wrap(value: String, width: float, font: Font, px: int) -> TextParagraph:
	var lines := TextParagraph.new()
	lines.width = width
	lines.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	lines.add_string(value, font, px)
	return lines


## The line's height now. A Button's minimum is its own (the script's _get_minimum_size() is
## not asked), so the line keeps it as its custom minimum, set again each frame:
## ResponsivePanelLayout writes minimums back as it first saw them.
func _tall() -> float:
	return (_heading_height + _opened() * _eased()) * (1.0 - _fold())


## How much opens: the note's lines, the aside's own line when it has one, and the foot.
## A line with nothing inside (no note, no plate, no picture, nothing beside it: a dance to
## pick) stays one line, its name on the stroke.
func _opened() -> float:
	if note.is_empty() and act.is_empty() and aside.is_empty() and companions.is_empty() and _left() <= _begin():
		return 0.0
	var aside_room: float = ASIDE_LINE if _aside_over else 0.0
	if _aside_lines != null:
		aside_room = _aside_lines.get_size().y + 4.0
	return maxf(OPENED, NOTE_ROOM + aside_room + _foot_tall())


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
	if _leave_t >= 0.0:
		_leave_t += delta
		queue_redraw()
		if _leave_t >= LEAVE_STANDS + FOLD_SECONDS:
			if get_parent() != null:
				get_parent().remove_child(self)
			queue_free()
			return
	if _marked_t < 1.0:
		_marked_t += delta
		queue_redraw()
	if _struck < 1.0:
		_struck = move_toward(_struck, 1.0, delta / BrushBox.WRITE_SECONDS)
		queue_redraw()
	var want: float = 1.0 if read() else 0.0
	if not is_equal_approx(_open, want):
		_open = move_toward(_open, want, delta / OPEN_SECONDS)
		queue_redraw()
	if not is_equal_approx(custom_minimum_size.y, _tall()):
		custom_minimum_size.y = _tall()
	var right: float = size.x - 2.0
	var beyond: Control = self
	for companion: Control in companions:
		if not is_instance_valid(companion):
			continue
		companion.visible = _open > 0.6
		# One that is the line's own child stands at the foot's right end, the plate before it.
		if companion.get_parent() == self:
			var room: Vector2 = companion.get_combined_minimum_size()
			companion.size = room
			companion.position = Vector2(right - room.x, _heading_height + _opened() - room.y - 4.0)
			right -= room.x + 10.0
			# → from the line reaches it; ← and ↑ come back (on a number box ← steps it:
			# PadSupport, so ↑ is the way back there); → goes on to the one right of it, the
			# rightmost stops (DECISIONS「手柄焦点区」: not back into the line around it).
			var held: Control = _focus_of(companion)
			if held.focus_neighbor_left.is_empty():
				held.focus_neighbor_left = held.get_path_to(self)
				held.focus_neighbor_top = held.get_path_to(self)
				held.focus_neighbor_right = held.get_path_to(held if beyond == self else beyond)
				focus_neighbor_right = get_path_to(held)
			beyond = held
	# The focus promised to a companion: handed on once the line has opened far enough to show it.
	if _hand_on != null:
		if not is_instance_valid(_hand_on) or not has_focus():
			_hand_on = null
		elif _hand_on.is_visible_in_tree():
			_focus_of(_hand_on).grab_focus()
			_hand_on = null
	if not is_equal_approx(_plate_end, right):
		_plate_end = right
		queue_redraw()
	var over: bool = false
	if not aside.is_empty() and _open > 0.0:
		var font: Font = get_theme_default_font()
		var px: int = get_theme_default_font_size()
		var plate: float = 0.0 if act.is_empty() else font.get_string_size(act, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 34.0
		over = font.get_string_size(aside, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > _plate_end - plate - 12.0 - _left()
	if over != _aside_over:
		_aside_over = over
		queue_redraw()


## Where the opened line's words begin: past its small picture, when it has one.
func _left() -> float:
	return _begin() + (58.0 if icons != null and not item.is_empty() and icons.icon(item) != null else 0.0)


## Where the line's words begin: past its box, when it is ticked.
func _begin() -> float:
	return MARK_ROOM if not mark.is_empty() else 0.0


func _draw() -> void:
	if not ledger:
		return
	var font: Font = get_theme_default_font()
	var px: int = get_theme_default_font_size()
	var leaves: bool = _leave_t >= 0.0
	var fade: float = (1.0 - _fold()) if leaves else (0.5 if disabled else 1.0)
	var base: float = (LINE - font.get_ascent(px) - font.get_descent(px)) * 0.5 + font.get_ascent(px)
	var begin: float = _begin()
	var ticked: bool = not mark.is_empty() and button_pressed
	if not mark.is_empty():
		var box := Rect2(0.0, (LINE - MARK_BOX) * 0.5, MARK_BOX, MARK_BOX)
		draw_rect(box, Color(UiPalette.PAPER_SIDE, fade), false, 1.0)
		if ticked:
			seal(self, box.get_center(), mark if mark.length() == 1 else "", MARK_BOX + 2.0, _marked_t, fade)
	var figure_wide: float = font.get_string_size(figure, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	# The dots give their room to a name that needs it (a long name beside a long figure).
	var name_whole: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var between: float = size.x - begin - figure_wide
	var name_room: float = maxf(between - (40.0 if name_whole <= between - 40.0 else 12.0), 40.0)
	var name_wide: float = minf(name_whole, name_room)
	var ink := Color(UiPalette.LACQUER if ticked else UiPalette.INK, fade)
	# Read: the name steps in on a stroke of ink; a heading of several lines has one under it.
	var eased: float = 0.0 if leaves else _eased()
	if eased > 0.0 and _title_lines == null:
		var step: float = minf(STEP_IN, maxf(between - name_wide - 6.0, 0.0))
		var stroke := Rect2(begin - 4.0, 1.0, minf(name_wide + step + STROKE_PAST, between - 2.0), LINE - 2.0)
		Brush.stroke(get_canvas_item(), stroke, Color(UiPalette.STROKE_INK, fade), eased, Brush.seed_of(title), 22.0, false, Vector2(step + 4.0, step + 4.0 + name_wide))
		ink = ink.lerp(Color(UiPalette.LIGHT_TEXT, fade), clampf(eased * 2.0 - 0.4, 0.0, 1.0))
		begin += step * eased
	if _title_lines != null:
		_title_lines.draw(get_canvas_item(), Vector2(begin, 0.0), ink)
		name_wide = _last_width
		base = _heading_height - 6.0 - font.get_descent(px)
	else:
		var name_line := TextLine.new()
		name_line.add_string(title, font, px)
		if name_whole > name_room:
			name_line.width = name_room
			name_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_line.draw(get_canvas_item(), Vector2(begin, base - font.get_ascent(px)), ink)
	draw_string(font, Vector2(size.x - figure_wide, base), figure, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(UiPalette.INK_SOFT if dull else UiPalette.INK, fade))
	var dot: float = begin + name_wide + 10.0
	while dot < size.x - figure_wide - 10.0:
		draw_rect(Rect2(dot, base - 3.0, 2.0, 2.0), Color(UiPalette.INK_SOFT, 0.55 * fade))
		dot += 8.0
	if leaves:
		# Its thing is gone: the seal on the line, then nothing of what was open.
		seal(self, Vector2(size.x * 0.6, LINE * 0.5), _leave_word, 34.0, _leave_t, fade)
		return
	if eased <= 0.0:
		return
	begin = _begin()
	if _title_lines != null:
		Brush.line(get_canvas_item(), Vector2(begin, _heading_height - 4.0), size.x - begin, UiPalette.STROKE_INK, eased, Brush.seed_of(title))
	if eased < 0.55 or _opened() <= 0.0:
		return
	var show: float = clampf((eased - 0.55) / 0.45, 0.0, 1.0)
	var left: float = begin
	var picture: Texture2D = null if icons == null or item.is_empty() else icons.icon(item)
	if picture != null:
		var tile := Rect2(begin, _heading_height + 2.0, 48.0, 48.0)
		draw_rect(tile, Color(UiPalette.STROKE_WASH, 0.55 * show))
		draw_texture_rect(picture, tile.grow(-3.0), false, Color(1, 1, 1, show))
		left = begin + 58.0
	if not note.is_empty():
		# Two lines of it; what does not fit ends in an ellipsis (the 背包 reads it whole).
		var lines := TextParagraph.new()
		lines.width = size.x - left
		lines.max_lines_visible = 2
		lines.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lines.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		lines.add_string(note, font, px)
		tooltip_text = note if lines.get_line_count() > 2 else ""
		lines.draw(get_canvas_item(), Vector2(left, _heading_height + 2.0), Color(UiPalette.INK_SOFT, show))
	var foot_tall: float = _foot_tall()
	var foot: float = _heading_height + _opened() - foot_tall
	var act_wide: float = 0.0 if act.is_empty() else font.get_string_size(act, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 34.0
	if _aside_lines != null:
		_aside_lines.draw(get_canvas_item(), Vector2(left, foot - _aside_lines.get_size().y - 4.0), Color(UiPalette.INK_SOFT, show))
	elif not aside.is_empty() and _aside_over:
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
		# What takes a ticked line off again is a stroke of tea, not vermilion.
		var tint := Color(UiPalette.STROKE_TEA if ticked else UiPalette.LACQUER, show)
		var sd: int = Brush.seed_of(title + act)
		var word := Vector2(14.0, 14.0 + font.get_string_size(act, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
		if _struck < 1.0:
			Brush.stroke(get_canvas_item(), plate, tint, 1.0, sd + (_beats - 1) * 5, 12.0, false, word)
		Brush.stroke(get_canvas_item(), plate, tint, minf(show, _struck), sd + _beats * 5, 12.0, false, word)
		draw_string(font, Vector2(plate.position.x + 14.0, plate.position.y + (plate.size.y - font.get_ascent(px) - font.get_descent(px)) * 0.5 + font.get_ascent(px)), act, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(UiPalette.INK if ticked else UiPalette.LIGHT_TEXT, show))
