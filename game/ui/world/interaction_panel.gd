class_name InteractionPanel
extends Container

## The interaction popup (DECISIONS「说话和交互」,「交互窗口」,「一笔」): one mounted scroll, unrolled
## from its left (ScrollSheet). A person stands at the left, whole, before hills in a wet wash,
## their name written over them (one without a picture: the name written down the paper, the
## scroll narrower); beside them a column of words for 查看 and for everything the thing offers
## (SharedUiNearby.options_for()), its bookmarks: a stroke of ink on the one whose page shows,
## one the rules refuse now faded (why is written on 查看); at the right that page: 查看 (how the
## thing is now, what looking at it shows, what is seen on it, what it sells, what can be asked)
## or what a bookmark opened (打听, a shop, 给予, a question), its title over a brush line.
## Something that is not a person (a thing on the floor, a corpse, a landmark) is a small slip
## of paper alone: its turning model, its name, what looking at it shows, its actions as
## strokes under that.
## SharedGameplayLayout puts what opens while the popup shows into page_mount(); closing the
## page (返回, B, 查看's bookmark) shows 查看 again. Choosing a bookmark emits `chosen`. Keys
## and pad start on the first bookmark that can be done.
## A page's foot (给予's list of gifts and 确认给予, a corpse's 全部拿走) stands in foot_mount(),
## at the paper's lower edge, while the page's lines roll over it.
## A place that does one thing (a 当铺's counter, a 钱庄, a board: `single`) has no 查看: its
## name is written down the scroll, its one bookmark's page is all the paper shows.

signal chosen(option: InteractionOption)
## 查看's bookmark pressed while a page shows: the page closes.
signal look_asked
## The popup's own 关闭 / 返回 pressed.
signal close_asked

enum Form { PERSON, BANNER, SLIP }

## The person's picture, sized by its own minimum (`fit`): ResponsivePanelLayout rewrites every
## control's custom minimum size from what it first saw, which would undo the fit.
class PortraitRect extends Control:
	var fit := Vector2.ZERO
	var texture: Texture2D:
		set(value):
			texture = value
			queue_redraw()

	func _get_minimum_size() -> Vector2:
		return fit

	func _draw() -> void:
		if texture != null:
			draw_texture_rect(texture, Rect2(Vector2((size.x - fit.x) / 2.0, size.y - fit.y), fit), false)


## A bookmark: a word in the column beside the page, on a stroke of ink while its page shows;
## or, on a slip, an action on a stroke of its own.
class Bookmark extends Button:
	## The word on it, in the shown language.
	var label: String = "":
		set(value):
			label = value
			set_meta(&"brush_words", value)
			queue_redraw()
	## The place's own service (购买, 当铺 …): its word in vermilion.
	var accent: bool = false
	## On a slip: an action's stroke, not a word of the column.
	var plaque: bool = false:
		set(value):
			plaque = value
			queue_redraw()

	func _init() -> void:
		toggle_mode = true
		action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
		var none := StyleBoxEmpty.new()
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, none)
		for change: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited, button_down, button_up]:
			change.connect(queue_redraw)
		toggled.connect(func(_on: bool) -> void: queue_redraw())

	## The room its word needs (a Button's own minimum is not the script's to give).
	func wanted() -> Vector2:
		var wide: float = get_theme_default_font().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_default_font_size()).x
		return Vector2(maxf(wide + 38.0, 104.0), 40.0) if plaque else Vector2(wide + 44.0, 24.0)

	func _draw() -> void:
		var font: Font = get_theme_default_font()
		var px: int = get_theme_default_font_size()
		var fade: float = 0.45 if disabled else 1.0
		if plaque:
			# The first thing to do with it in vermilion, the rest in tea.
			var first: bool = accent or get_index() <= 1
			var role: BrushLook.Role = BrushLook.Role.MAIN if first else BrushLook.Role.SIDE
			var state: String = "disabled" if disabled else ("pressed" if button_pressed or get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED] else ("hover" if is_hovered() else "normal"))
			if button_pressed:
				# Its page is the one shown.
				role = BrushLook.Role.TAB
			(BrushLook.of(role, true)[state] as BrushBox).paint(get_canvas_item(), Rect2(Vector2.ZERO, size), self, null, _span(font, px, Vector2.ZERO))
			_word(font, px, Rect2(Vector2.ZERO, size), Color(UiPalette.INK_SOFT, 0.75) if disabled else (UiPalette.LIGHT_TEXT if first or button_pressed else UiPalette.INK))
			return
		(BrushLook.of(BrushLook.Role.TAB, true)["pressed" if button_pressed else ("hover" if is_hovered() and not disabled else "normal")] as BrushBox).paint(get_canvas_item(), Rect2(Vector2(2.0, 0.0), size - Vector2(6.0, 0.0)), self, null, _span(font, px, Vector2(2.0, 0.0)))
		_word(font, px, Rect2(Vector2.ZERO, size), Color(UiPalette.LIGHT_TEXT if button_pressed else (UiPalette.LACQUER if accent else UiPalette.INK), fade))

	## Where the word stands, from `at`.
	func _span(font: Font, px: int, at: Vector2) -> Vector2:
		var wide: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var from: float = maxf((size.x - wide) * 0.5, 4.0) - at.x
		return Vector2(from, from + wide)

	func _word(font: Font, px: int, room: Rect2, colour: Color) -> void:
		var wide: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var at := Vector2(room.position.x + maxf((room.size.x - wide) * 0.5, 4.0), room.position.y + (room.size.y - font.get_ascent(px) - font.get_descent(px)) * 0.5 + font.get_ascent(px))
		draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, maxf(room.size.x - 8.0, 1.0), px, colour)


## Where a page is written: its title over a brush line. On a slip it is the slip itself, paper
## between two rods, its content clipped to it while it unrolls; else it lies on the scroll.
class Sheet extends Control:
	## Its margins round the paper itself (the rods and the shadow): left, top, right, bottom.
	const ROOM := Vector4(8.0, 14.0, 12.0, 18.0)
	## The line's height from the paper's top (< 0 none) and its inset from the sides.
	var rule_at: float = -1.0
	var inset: float = 26.0
	## 0 … 1 as a page turns in: the line is written with it.
	var turn: float = 1.0
	## A page that can cost a life: its line in vermilion.
	var grave: bool = false
	## A slip: its own paper is drawn.
	var slip: bool = true
	## How wide the page is (the control is narrower while the page is written in).
	var wide: float = 0.0

	func paper() -> Rect2:
		return Rect2(ROOM.x, ROOM.y, maxf(wide, 0.0), maxf(size.y - ROOM.y - ROOM.w, 0.0))

	func _draw() -> void:
		var sheet: Rect2 = paper()
		if sheet.size.y < 8.0:
			return
		if slip:
			ScrollSheet.shadow(self, Rect2(sheet.position, sheet.size))
			ScrollSheet.paper(self, sheet, 57)
			for edge: float in [sheet.position.x + 5.0, sheet.end.x - 6.0]:
				draw_rect(Rect2(edge, sheet.position.y, 1.0, sheet.size.y), Color(UiPalette.PAPER_SIDE, 0.55))
			ScrollSheet.bar(self, Rect2(sheet.position.x - 6.0, sheet.position.y - 7.0, sheet.size.x + 12.0, 11.0))
			ScrollSheet.bar(self, Rect2(sheet.position.x - 6.0, sheet.end.y - 4.0, sheet.size.x + 12.0, 11.0))
		if rule_at >= 0.0 and rule_at < sheet.size.y - 12.0:
			Brush.line(get_canvas_item(), Vector2(sheet.position.x + inset, sheet.position.y + rule_at), sheet.size.x - inset * 2.0, UiPalette.LACQUER if grave else UiPalette.STROKE_INK, turn, 17)


## A page's foot at the paper's lower edge: a thin rule over what stands in it.
class Foot extends VBoxContainer:
	func _draw() -> void:
		draw_rect(Rect2(0.0, -7.0, size.x, 1.0), Color(UiPalette.PAPER_SIDE, 0.7))


## A small heading inside a page: its words, a thin line after them.
class Caption extends Control:
	var text: String = "":
		set(value):
			text = value
			update_minimum_size()
			queue_redraw()

	func _get_minimum_size() -> Vector2:
		return Vector2(0.0, 26.0)

	func _draw() -> void:
		var font: Font = get_theme_default_font()
		var px: int = get_theme_default_font_size()
		var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(font, Vector2(0.0, font.get_ascent(px) + 2.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiPalette.INK_SOFT)
		draw_rect(Rect2(wide + 10.0, 14.0, maxf(size.x - wide - 10.0, 0.0), 1.0), Color(UiPalette.PAPER_SIDE, 0.7))


## A thing on the paper: its small picture (when `icons` has one) and its name on a pale stroke;
## with no name, the picture alone in a square.
class Chip extends Control:
	var item: StringName = &""
	var text: String = ""
	var icons: ItemIcons

	func _get_minimum_size() -> Vector2:
		if text.is_empty():
			return Vector2(40.0, 40.0)
		var wide: float = get_theme_default_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_default_font_size()).x
		return Vector2((38.0 if _picture() != null else 14.0) + wide + 18.0, 32.0)

	func _picture() -> Texture2D:
		return null if icons == null or item.is_empty() else icons.icon(item)

	func _draw() -> void:
		var box := Rect2(Vector2.ZERO, size)
		var picture: Texture2D = _picture()
		if text.is_empty():
			draw_rect(box, Color(UiPalette.STROKE_WASH, 0.55))
			if picture != null:
				draw_texture_rect(picture, box.grow(-3.0), false)
			return
		Brush.stroke(get_canvas_item(), box, Color(UiPalette.STROKE_WASH, 0.75), 1.0, Brush.seed_of(text), 14.0, false, Vector2(10.0, box.size.x - 10.0))
		if picture != null:
			draw_texture_rect(picture, Rect2(6.0, 2.0, 28.0, 28.0), false)
		var font: Font = get_theme_default_font()
		var px: int = get_theme_default_font_size()
		draw_string(font, Vector2(38.0 if picture != null else 14.0, (size.y - font.get_ascent(px) - font.get_descent(px)) * 0.5 + font.get_ascent(px)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiPalette.INK)


## Two who may fight, on a fight's question page: their names in the brush hand, a red seal
## between them, what each holds under the name.
class Versus extends Control:
	var left: String = ""
	var right: String = ""
	## What each holds: [item definition id, shown name], or [] for bare hands.
	var left_holds: Array = []
	var right_holds: Array = []
	var icons: ItemIcons
	## The seal's word and the words for bare hands, in the shown language.
	var seal: String = ""
	var bare: String = ""

	func _get_minimum_size() -> Vector2:
		return Vector2(0.0, 112.0)

	func _draw() -> void:
		var font: Font = get_theme_default_font()
		var px: int = get_theme_default_font_size()
		var middle: float = size.x * 0.5
		var names: Array[String] = [left, right]
		var holds: Array[Array] = [left_holds, right_holds]
		for side: int in 2:
			var centre: float = middle * 0.5 if side == 0 else middle * 1.5
			var room: float = middle - 60.0
			var hand: Font = InteractionPanel.name_font(names[side])
			var big := InteractionPanel.name_size(names[side], room, 40)
			var y := roundf(34.0 + (hand.get_ascent(big) - hand.get_descent(big)) * 0.5)
			draw_string(hand, Vector2(centre - room * 0.5, y), names[side], HORIZONTAL_ALIGNMENT_CENTER, room, big, UiPalette.INK)
			var word: String = bare if holds[side].is_empty() else String(holds[side][1])
			var picture: Texture2D = null if icons == null or holds[side].is_empty() else icons.icon(holds[side][0])
			var from: float = 36.0 if picture != null else 12.0
			var chip_wide: float = minf(from + font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 12.0, middle - 16.0)
			var chip := Rect2(centre - chip_wide * 0.5, 62.0, chip_wide, 32.0)
			Brush.stroke(get_canvas_item(), chip.grow_individual(2.0, 0.0, 6.0, 0.0), Color(UiPalette.STROKE_WASH, 0.75), 1.0, Brush.seed_of(word) + side, 14.0, false, Vector2(8.0, chip_wide - 8.0))
			if picture != null:
				draw_texture_rect(picture, Rect2(chip.position + Vector2(3.0, 2.0), Vector2(28.0, 28.0)), false)
			draw_string(font, Vector2(chip.position.x + from, chip.position.y + (32.0 - font.get_ascent(px) - font.get_descent(px)) * 0.5 + font.get_ascent(px)), word, HORIZONTAL_ALIGNMENT_LEFT, chip_wide - from, px, UiPalette.INK)
		draw_circle(Vector2(middle, 34.0), 20.0, UiPalette.LACQUER)
		draw_arc(Vector2(middle, 34.0), 16.0, 0.0, TAU, 24, Color(UiPalette.BONE, 0.6), 1.0)
		var seal_wide: float = font.get_string_size(seal, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(font, Vector2(middle - seal_wide * 0.5, 34.0 - (font.get_ascent(px) + font.get_descent(px)) * 0.5 + font.get_ascent(px)), seal, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiPalette.BONE)
		draw_rect(Rect2(0.0, size.y - 6.0, size.x, 1.0), Color(UiPalette.PAPER_SIDE, 0.7))


const LOOK: String = "查看"
## The lines of how the thing is now (a seal's red on paper) and what it is to the player.
const STATUS_COLOR: Color = UiPalette.LACQUER
const REASON_COLOR: Color = UiPalette.INK_SOFT
## The scroll's rods stand this far in from the window's sides, its paper this far down (their
## knobs reach past it), and its brocade is this wide.
const ROD_ROOM: float = 14.0
const KNOB_ROOM: float = 16.0
const TRIM: float = 14.0
## From the window's side to what stands on the paper, and from its top and foot.
const EDGE: float = 24.0
const EDGE_TOP: float = KNOB_ROOM + TRIM
## The name's band at the scroll's top left.
const NAME_BAND: float = 50.0
## The column a person stands in, and the narrower one of a name written down the paper.
const SIDE: float = 232.0
## The least the paper keeps of the window's width: a picture that would leave it less (a
## small or narrow window, where the picture's whole pixels are large) does not stand.
const PAPER_LEAST: float = 300.0
## Try to leave this much writing space inside the margins for long actions and status lines.
const TEXT_ROOM: float = 320.0
## reveal() lets go once what it follows has not grown for this long (longer than a written
## line takes to fill).
const REVEAL_STILL: float = 0.8
## A page can mark lines that should be shown whole when focus moves
## to the line or one of its buttons.
const WHOLE_ROW := &"whole_paper_row"
const SIDE_BANNER: float = 92.0
## From one letter to the next of a name written down the paper.
const NAME_DOWN: float = 46.0
## A bookmark's height and the step from one to the next; as close as CLOSE_STEP when many.
const MARK_HEIGHT: float = 36.0
const MARK_STEP: float = 45.0
const CLOSE_STEP: float = 28.0
## The first bookmark under the paper's top (level with the page's line), and how far the page
## stands from the column.
const MARKS_TOP: float = 54.0
const MARKS_GAP: float = 4.0
## The narrower window of one without a picture, and a slip's width.
const BANNER_WIDTH: float = 700.0
const SLIP_WIDTH: float = 500.0
## The paper's title and rule, and the text's inset from the paper's sides and foot.
const HEAD: float = 68.0
const INSET: float = 26.0
const FOOT: float = 22.0
## A scroll no taller than this (1280×720 at 大) keeps less paper over its title and under its
## page: the rods and the trim take more of it than of a tall one.
const LOW: float = 440.0
const LOW_HEAD: float = 54.0
const LOW_FOOT: float = 10.0
## A slip's plaques: their height, and from one row of them to the next.
const PLAQUE_TALL: float = 40.0
const PLAQUE_STEP: float = 48.0
## A slip's turning model.
const MODEL: int = 96
const OPEN_SECONDS: float = 0.42
const TURN_SECONDS: float = 0.26

var icons: ItemIcons:
	set(value):
		icons = value
		if icons != null and not icons.icon_ready.is_connected(_on_icon):
			icons.icon_ready.connect(_on_icon)

var _form: Form = Form.PERSON
var _name: String = ""
var _name_px: int = 44
## A slip's item (its turning model; "" none) and the line under its name.
var _item: StringName = &""
var _kind: String = ""
var _marks: Control
var _look_mark: Bookmark
var _sheet: Sheet
var _heading: Label
var _kind_label: Label
var _page_scroll: ScrollContainer
var _page: VBoxContainer
var _status: VBoxContainer
var _about: VBoxContainer
var _look: VBoxContainer
var _look_text: Label
var _seen: VBoxContainer
var _sold: VBoxContainer
var _topics: VBoxContainer
var _refused: VBoxContainer
var _versus: Versus
## Where the details live, never shown here: looking at the thing opens them, which the
## frame takes as "back to 查看" (their text is copied into _look_text).
var _held: Control
var _mount: VBoxContainer
var _foot: Foot
## The thing does one thing and has no 查看 (set before set_subject()).
var single: bool = false
var _portrait: PortraitRect
var _badge: PanelContainer
var _badge_text: Label
var _close: Button
var _model: ItemModelView
## What the bookmarks offer now ("label:reason|…"): unchanged, nothing is rebuilt.
var _signature: String = ""
## The picture stands in its column (it has one, and the window has room for it and the paper).
var _stands: bool = false
## What reveal() keeps in view, its page bounds and the view height, and how long they held.
var _revealed: Control
var _revealed_layout: Vector4 = Vector4.ZERO
var _revealed_still: float = 0.0
var _page_space: Rect2
var _row_insets := Vector2.ZERO
var _options: Array[InteractionOption] = []
var _buttons: Array[Bookmark] = []
## The bookmark whose page shows ("" on 查看).
var _current: String = ""
## 查看 shows the details (the thing was looked at); else the lines about it.
var _looked: bool = false
## Set when a page opens (show_page()): a chosen bookmark that opened none is not marked.
var _page_opened: bool = false
## The paper's length now and the one it grows or shrinks to (< 0: not laid out yet).
var _length: float = -1.0
var _wanted: float = 0.0
## Seconds since the popup opened and since its page last turned.
var _open_t: float = 10.0
var _turn_t: float = 10.0
## The scroll as last laid out (PERSON, BANNER: the window's room it takes) and how far it is
## open; what it was last drawn as; the hills behind the person; where the name is written.
var _board := Rect2()
var _opened: float = 1.0
var _drawn := Vector4.ZERO
var _hills := Rect2()
var _signed := Rect2()
## The scroll itself: drawn again only when it opens or changes its size.
var _scroll_art: Control
## Whose focus changes the page follows (kept to let go of it on leaving the tree).
var _viewport: Viewport


func _init() -> void:
	name = "InteractionPanel"
	# The frame keeps one size (SharedGameplayLayout.HOST_SHARE): the paper scrolls itself.
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll_art = Control.new()
	_scroll_art.name = "Scroll"
	_scroll_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll_art.draw.connect(_draw_scroll)
	add_child(_scroll_art)
	_marks = Control.new()
	_marks.name = "Options"
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_marks)
	_look_mark = Bookmark.new()
	_look_mark.name = "Look"
	_look_mark.pressed.connect(_choose_look)
	_marks.add_child(_look_mark)
	_sheet = Sheet.new()
	_sheet.name = "Paper"
	_sheet.clip_contents = true
	_sheet.theme = PaperTheme.shared()
	add_child(_sheet)
	_heading = Label.new()
	_heading.name = "Heading"
	_heading.theme_type_variation = &"HeadingLabel"
	_heading.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_heading.clip_text = true
	_heading.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	_sheet.add_child(_heading)
	_kind_label = Label.new()
	_kind_label.name = "Kind"
	_kind_label.theme_type_variation = &"MutedLabel"
	_kind_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	# A long title and nickname take a second line; past that an ellipsis, the whole in the hover.
	_kind_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_kind_label.max_lines_visible = 2
	_kind_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_kind_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_sheet.add_child(_kind_label)
	_page = VBoxContainer.new()
	_page.name = "Page"
	_page.add_theme_constant_override("separation", 8)
	_page_scroll = _scroll("PageScroll", _page)
	# The right stick scrolls a long page (a teacher's list) as it does the frame.
	_page_scroll.add_to_group(PadSupport.SCROLL_GROUP)
	GameTheme.tint_scroll(_page_scroll, Color(UiPalette.PAPER_SIDE, 0.25), UiPalette.SEPIA)
	# A flat groove has no width of its own: its margins give the bar one.
	var groove := StyleBoxFlat.new()
	groove.bg_color = Color(UiPalette.PAPER_SIDE, 0.25)
	groove.content_margin_left = 3.0
	groove.content_margin_right = 2.0
	_page_scroll.get_v_scroll_bar().add_theme_stylebox_override("scroll", groove)
	_sheet.add_child(_page_scroll)
	_page.minimum_size_changed.connect(queue_sort)
	_foot = Foot.new()
	_foot.name = "Foot"
	_foot.add_theme_constant_override("separation", 6)
	_foot.hide()
	_foot.minimum_size_changed.connect(queue_sort)
	_sheet.add_child(_foot)
	_status = _box(_page, "Status")
	_about = _box(_page, "About")
	_look = _box(_page, "Look")
	_look_text = Label.new()
	_look_text.name = "LookText"
	_look_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_look_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_look.add_child(_look_text)
	_seen = _box(_page, "Seen")
	_sold = _box(_page, "Sold")
	_topics = _box(_page, "Topics")
	_refused = _box(_page, "Refused")
	_held = Control.new()
	_held.name = "Held"
	_held.hide()
	_page.add_child(_held)
	_versus = Versus.new()
	_versus.name = "Versus"
	_versus.hide()
	_page.add_child(_versus)
	_mount = _box(_page, "Mount")
	_portrait = PortraitRect.new()
	_portrait.name = "Portrait"
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.hide()
	add_child(_portrait)
	_badge = PanelContainer.new()
	_badge.name = "Badge"
	_badge.mouse_filter = Control.MOUSE_FILTER_STOP
	_badge.hide()
	add_child(_badge)
	_badge_text = Label.new()
	_badge_text.name = "Word"
	_badge_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_badge_text.add_theme_color_override("font_color", UiPalette.LIGHT_TEXT)
	_badge_text.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	_badge.add_child(_badge_text)
	_close = Button.new()
	_close.name = "Close"
	_close.text = "关闭"
	_close.theme = PaperTheme.shared()
	_close.theme_type_variation = &"QuietButton"
	_close.focus_mode = Control.FOCUS_NONE
	_close.pressed.connect(func() -> void: close_asked.emit())
	InputGlyphs.decorate(_close, &"ui_cancel")
	add_child(_close)
	# The D-pad stays in the page, its foot and the bookmarks (DECISIONS「手柄焦点区」): ← from
	# the page is its own bookmark, ↓ past its end the foot (a slip's plaques), → from a bookmark
	# and ↑ from the foot the line last read; every other edge stops.
	FocusZone.mark(_page_scroll, {SIDE_LEFT: _page_left, SIDE_BOTTOM: _page_down})
	FocusZone.mark(_foot, {SIDE_TOP: _page_entry, SIDE_BOTTOM: _plaque_entry})
	FocusZone.mark(_marks, {SIDE_RIGHT: _marks_right, SIDE_TOP: _marks_up})


func _ready() -> void:
	_dress_heading()
	show_look()
	# Reflow can move a focused button outside the paper without changing focus.
	resized.connect(_reveal_focus)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_ENTER_TREE:
			_viewport = get_viewport()
			if not _viewport.gui_focus_changed.is_connected(_on_focus_changed):
				_viewport.gui_focus_changed.connect(_on_focus_changed)
		NOTIFICATION_EXIT_TREE:
			if _viewport != null and _viewport.gui_focus_changed.is_connected(_on_focus_changed):
				_viewport.gui_focus_changed.disconnect(_on_focus_changed)
			_viewport = null
		NOTIFICATION_SORT_CHILDREN:
			_arrange()
		NOTIFICATION_TRANSLATION_CHANGED:
			if is_node_ready():
				# The bookmarks keep their place (and the focus): only their words are read
				# again. The notification also comes when the popup moves into its frame.
				_dress_heading()
				_reword()
				_show_finds()
				queue_sort()


## The face `value`, a name or a page's title, is written in: the brush hand where it has the
## letters.
static func name_font(value: String) -> Font:
	return GameTheme.brush_font() if GameTheme.brush_writes(value) else GameTheme.text_font()


## The size for `value` in `width`: `most` in the brush hand, smaller when it is long; else short
## names at double size, long ones on the same grid as the body text.
static func name_size(value: String, width: float, most: int = 44) -> int:
	if GameTheme.brush_writes(value):
		var px: int = most
		while px > 24 and GameTheme.brush_font().get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
			px -= 2
		return px
	var wide := GameTheme.text_font().get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, GameTheme.PIXEL_SIZE).x
	return GameTheme.PIXEL_SIZE if wide <= width else GameTheme.BODY_SIZE


func _dress_heading() -> void:
	_heading.add_theme_font_override("font", name_font(_heading.text))
	_heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_heading.add_theme_color_override("font_color", UiPalette.INK)
	_look_mark.label = tr(LOOK)


## Who or what the popup is about: `person` an NPC (shown standing when set_portrait() gives
## a picture, else the name written there); anything else is a slip, `item` its item definition
## for the turning model ("" none). `kind` is the line under the name on 查看 (a person's
## whole title, a thing's kind). A new popup: the paper unrolls again.
func set_subject(shown_name: String, person: bool, item: StringName = &"", kind: String = "") -> void:
	_name = shown_name
	_item = item if not person else &""
	_kind = kind
	_form = Form.SLIP if not person else (Form.PERSON if _portrait.texture != null else Form.BANNER)
	# A place that does one thing, named in a language that is not written upright: its name and
	# one bookmark would leave the scroll bare, so it is a slip, its name over the page.
	if _form == Form.BANNER and single and not _upright():
		_form = Form.SLIP
	_length = -1.0
	_open_t = 0.0
	_turn_t = 10.0
	_show_model()
	_place_marks()
	_refresh_head()
	queue_sort()


## The person's whole picture (null: none, the name is written where they would stand; a thing
## has none).
func set_portrait(picture: Texture2D) -> void:
	_portrait.texture = picture
	_portrait.visible = picture != null
	if _form != Form.SLIP:
		_form = Form.PERSON if picture != null else Form.BANNER
	_fit_portrait()
	queue_sort()


## The picture shown now (null for none).
func portrait() -> Texture2D:
	return _portrait.texture if _portrait.visible else null


## The size the picture is shown at (canvas units).
func portrait_size() -> Vector2:
	return _portrait.fit


## How the popup shows its subject now.
func form() -> Form:
	return _form


## The fight forecast's word beside the name (`verdict` a
## CombatForecast.Verdict; "" or -1 none), `line` its sentence as the hover.
func set_badge(word: String, verdict: int, line: String = "") -> void:
	_badge.visible = not word.is_empty() and verdict >= 0 and _form != Form.SLIP
	if _badge.visible:
		_badge_text.text = word
		_badge.theme_type_variation = GameTheme.verdict_plate(verdict)
		_badge.set_meta(&"brush_words", word)
		_badge.tooltip_text = line
	queue_sort()


## The forecast's word shown now ("" none).
func badge_word() -> String:
	return _badge_text.text if _badge.visible else ""


## 查看's finds: what is seen on the person ([item definition id, shown name] each), what
## they sell (item definition ids), what can be asked of them (shown topics).
func set_finds(seen: Array[Array], sold: Array[StringName], topics: Array[String]) -> void:
	var on_them: Array[Control] = []
	for row: Array in seen:
		on_them.append(_chip(row[0], row[1]))
	_fill(_seen, tr("身上看得见的"), on_them)
	var goods: Array[Control] = []
	for id: StringName in sold.slice(0, SOLD_SHOWN):
		goods.append(_chip(id, ""))
	if not sold.is_empty():
		# TRANSLATORS: 查看's line after the pictures of what a keeper sells: %d how many kinds of goods.
		var count: Label = _line(tr("共 %d 样") % sold.size(), &"MutedLabel")
		count.autowrap_mode = TextServer.AUTOWRAP_OFF
		count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		goods.append(count)
	_fill(_sold, tr("卖的东西"), goods)
	var asked: Array[Control] = []
	if not topics.is_empty():
		# TRANSLATORS: joins the topics a person can be asked about on 查看 (兵器屋、春风快意刀).
		var names: Label = _line(tr("、").join(PackedStringArray(topics)))
		names.max_lines_visible = 3
		names.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		asked.append(names)
	_fill(_topics, tr("能打听的事"), asked, true)
	_show_finds()


## How many of a keeper's goods 查看 pictures; the count after them says the rest.
const SOLD_SHOWN: int = 7


## What 查看 lists as seen on the person, sold and askable, as plain text (tests and the walk).
func finds_text() -> Array[String]:
	var found: Array[String] = []
	for box: VBoxContainer in [_seen, _sold, _topics, _refused]:
		var parts: PackedStringArray = []
		if box.visible:
			for node: Node in box.find_children("*", "", true, false):
				if node is Caption:
					parts.append((node as Caption).text)
				elif node is Chip and not (node as Chip).text.is_empty():
					parts.append((node as Chip).text)
				elif node is Label:
					parts.append((node as Label).text)
		found.append(" ".join(parts))
	return found


## A fight's question page: the two who may fight over its question (`holds` what each has in
## hand: [item definition id, shown name], [] for bare hands). Hidden with the page.
func show_versus(me: String, my_holds: Array, them: String, their_holds: Array, grave: bool) -> void:
	_versus.left = me
	_versus.right = them
	_versus.left_holds = my_holds
	_versus.right_holds = their_holds
	_versus.icons = icons
	# TRANSLATORS: the red seal between the two names on a fight's question page (凌雪 对 柳淳风): one character, "versus".
	_versus.seal = tr("对")
	# TRANSLATORS: what one holds on a fight's question page when no weapon is in hand.
	_versus.bare = tr("空手")
	_versus.visible = page_shown()
	_versus.queue_redraw()
	_sheet.grave = grave and page_shown()
	_sheet.queue_redraw()


## The two names over the question now ([] none; tests and the walk).
func versus_shown() -> Array[String]:
	var names: Array[String] = []
	if _versus.visible:
		names.assign([_versus.left, _versus.right])
	return names


## Where 查看's details live (hidden): opening them while the popup shows is its 查看.
func hold_look(details: Control) -> void:
	details.reparent(_held, false)


## The page's place (SharedGameplayLayout puts what opens over the popup there).
func page_mount() -> Control:
	return _mount


## The place of a page's foot, at the paper's lower edge under what scrolls
## (SharedGameplayLayout puts a page's page_foot() there while the page shows).
func foot_mount() -> Control:
	return _foot


## Whether the paper keeps a foot under its page now.
func _foot_shown() -> bool:
	if not _mount.visible:
		return false
	for child: Node in _foot.get_children():
		if child is Control and (child as Control).visible:
			return true
	return false


## The paper shows 查看; its bookmark is the marked one. `fresh`: a new popup (no bookmark
## chosen yet; else the one chosen stays known, its page may come back: 给予 after its question).
func show_look(fresh: bool = false) -> void:
	_row_insets = Vector2.ZERO
	if fresh:
		_current = ""
	if fresh or _mount.visible:
		_page_scroll.scroll_vertical = 0
		_turn_t = 0.0 if not fresh else _turn_t
	_page_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_mount.hide()
	_versus.hide()
	_sheet.grave = false
	_status.visible = _status.get_child_count() > 0
	_about.visible = not _looked and _about.get_child_count() > 0
	_look.visible = _looked
	_show_finds()
	_close.text = "关闭"
	_refresh_head()
	_mark_current()
	queue_sort()


## The paper shows a page titled `title`; the bookmark that opened it is marked. `scrolls`:
## false for a page that keeps itself within the paper (a master's tiles): no bar comes over it.
## A bar takes width, and a page that is shorter when it is narrower (its tiles smaller) would
## call the bar and send it away again without end, in one sort after another.
func show_page(title: String, scrolls: bool = true) -> void:
	_row_insets = Vector2.ZERO
	_page_opened = true
	_page_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if scrolls else ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_page_scroll.scroll_vertical = 0
	_revealed = null
	_turn_t = 0.0
	# A bookmark's page is titled with its word (its question too: 攻击, not 请确认).
	var mark: Bookmark = button_of(_current) as Bookmark
	_heading.text = title if mark == null else mark.label
	for box: VBoxContainer in [_status, _about, _look, _seen, _sold, _topics, _refused]:
		box.hide()
	_versus.hide()
	_sheet.grave = false
	_mount.show()
	_close.text = "返回"
	_refresh_head(title)
	_mark_current()
	dress_page()
	queue_sort()
	# The focus the page is opened on (a question's 取消 under a long text) is kept in view
	# once the page has its size: the scroll's own follow came before the page was sorted.
	_reveal_focus.call_deferred()


## Whether the paper shows a page.
func page_shown() -> bool:
	return _mount.visible


## The page's own light colours (gold, bone, a pale warning) rewritten in ink: what was made
## for the dark window reads on paper. Again after its rows were made anew.
func dress_page() -> void:
	if not page_shown():
		return
	PaperTheme.dress(_mount)
	PaperTheme.dress(_foot)
	for row: Node in _mount.find_children("*", "Button", true, false):
		if row is LedgerRow:
			(row as LedgerRow).icons = icons


## Keeps `control` (on the page) in view while it takes its place and grows: an answer under
## a long list is written letter by letter, a line taller at a time, and the paper lengthens
## with it until it can no more. The page is the reader's again once both stand still.
func reveal(control: Control) -> void:
	_revealed = control
	_revealed_layout = Vector4.ZERO
	_revealed_still = 0.0


func _follow_revealed(delta: float) -> void:
	if _revealed == null:
		return
	if not is_instance_valid(_revealed) or not _revealed.is_visible_in_tree() or not _page_scroll.is_ancestor_of(_revealed):
		_revealed = null
		return
	# Keep the name and cost with 连续请教. When the row itself is too
	# tall, the focused button still has priority.
	var row := _revealed if _revealed.has_meta(WHOLE_ROW) else _revealed.get_parent_control()
	var whole := row != null and row.has_meta(WHOLE_ROW) and row.size.y <= _page_space.size.y
	var target := row if whole else _revealed
	var top: float = target.global_position.y - _page.global_position.y
	var bottom: float = top + target.size.y
	# A reader scrolling the page changes none of these. Let them scroll straight away.
	# The previous row can still be closing below an already open row.
	var layout := Vector4(top, bottom, _page_space.size.y, _page.size.y if whole else 0.0)
	var changed: bool = not layout.is_equal_approx(_revealed_layout)
	if changed:
		_revealed_layout = layout
		var start := _page_scroll.scroll_vertical - int(_row_insets.x)
		# Keep 精 and the rest buttons together whenever they fit on the first page.
		if whole and bottom <= layout.z:
			start = 0
		elif top < start:
			start = floori(top)
		elif bottom > start + layout.z:
			start = ceili(minf(top, bottom - layout.z))
		_set_page_window(start, Vector2.ZERO)
	var still: bool = not changed and is_equal_approx(_length, _wanted)
	if whole and still and _revealed_still == 0.0:
		var start := _page_scroll.scroll_vertical
		if top >= start and bottom <= start + layout.z:
			_fit_rows(start, start + layout.z)
	_revealed_still = _revealed_still + delta if still else 0.0
	if _revealed_still > REVEAL_STILL:
		_revealed = null


## Leave paper where a cut-off row would be. Trim the actual scroll area
## so those fragments can't be clicked. Manual scrolling remains continuous.
func _fit_rows(start: float, end: float) -> void:
	var trim := Vector2.ZERO
	var above := start
	for child: Node in _mount.find_children("*", "Control", true, false):
		var row := child as Control
		if not row.has_meta(WHOLE_ROW) or not row.is_visible_in_tree():
			continue
		var top := row.global_position.y - _page.global_position.y
		var bottom := top + row.size.y
		if top < start and start < bottom:
			above = top
			trim.x = bottom - start
		if top < end and end < bottom:
			trim.y = end - top
	# Use spare space below to recover a whole line above, without losing
	# the focused line or any of its fully visible neighbours.
	if start - above <= trim.y:
		trim.y -= start - above
		trim.x = 0.0
		start = above
	_set_page_window(roundi(start), trim)


func _set_page_window(start: int, insets: Vector2) -> void:
	if insets != _row_insets:
		_row_insets = insets
		_place_page()
		# ScrollContainer updates the range on its next sort. At the bottom
		# of the list the old page length would clamp away the new top inset.
		_page_scroll.get_v_scroll_bar().page = _page_scroll.size.y
	_page_scroll.scroll_vertical = start + int(insets.x)


func _place_page() -> void:
	_page_scroll.position = _page_space.position + Vector2(0, _row_insets.x)
	_page_scroll.size = Vector2(_page_space.size.x, maxf(1.0, _page_space.size.y - _row_insets.x - _row_insets.y))


## The focus moved onto the page: kept in view while it settles (a ledger line opening under it).
func _on_focus_changed(control: Control) -> void:
	if control != null and is_visible_in_tree() and _page.is_ancestor_of(control):
		reveal(control)


func _reveal_focus() -> void:
	if is_inside_tree():
		_on_focus_changed(get_viewport().gui_get_focus_owner())


## The bookmark of the page shown (查看's own on 查看) when it can take the focus, else null.
func _marked() -> Control:
	var marked: Button = button_of(_current) if page_shown() else _look_mark
	return marked if marked != null and FocusNav.can_focus(marked) else null


## ← from the page: its own bookmark (a slip's plaques lie under it: ↓ goes there).
func _page_left() -> Control:
	return null if _form == Form.SLIP else _marked()


## ↓ past the page's end: its foot when something there can be pressed (确认给予), else a
## slip's plaques.
func _page_down() -> Control:
	var foot: Control = _foot_entry()
	return foot if foot != null else _plaque_entry()


## → from a bookmark, ↑ from the foot: the line last read on the page, else its first.
func _page_entry() -> Control:
	return FocusZone.of(_page_scroll).recall(_page_scroll)


func _foot_entry() -> Control:
	return FocusZone.of(_foot).recall(_foot) if _foot.is_visible_in_tree() else null


## A slip's plaque for the page shown, else its first that can be pressed.
func _plaque_entry() -> Control:
	if _form != Form.SLIP:
		return null
	var marked: Control = _marked()
	return marked if marked != null else FocusNav.first_focusable(_marks)


func _marks_right() -> Control:
	return null if _form == Form.SLIP else _page_entry()


## ↑ from a slip's plaques: the foot over them, else the page.
func _marks_up() -> Control:
	if _form != Form.SLIP:
		return null
	var foot: Control = _foot_entry()
	return foot if foot != null else _page_entry()


## LB / RB step the cursor between the bookmarks (on from the page's own), wrapping as the
## menu's tabs do; never pressing one: some act at once (偷窃, 攻击).
func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventJoypadButton or not is_visible_in_tree():
		return
	var step: int = -1 if event.is_action_pressed(&"menu_tab_previous") else (1 if event.is_action_pressed(&"menu_tab_next") else 0)
	var focused: Control = get_viewport().gui_get_focus_owner()
	if step == 0 or focused == null or not is_ancestor_of(focused):
		return
	var marks: Array[Control] = []
	for mark: Bookmark in _buttons:
		if FocusNav.can_focus(mark):
			marks.append(mark)
	if FocusNav.can_focus(_look_mark):
		marks.push_front(_look_mark)
	if marks.is_empty():
		return
	var at: int = marks.find(focused)
	if at < 0:
		at = marks.find(_marked())
		# From the page the first press goes to the next bookmark; with none marked, the first.
		at = at if at >= 0 else (-1 if step > 0 else 0)
	FocusNav.give(marks[posmod(at + step, marks.size())])
	get_viewport().set_input_as_handled()


## A page leaves the paper: its colours as they were.
func undress(page: Control) -> void:
	PaperTheme.undress(page)


## The right column as it stands on the screen (the page scrolls inside it), or null.
func page_area() -> Control:
	return _page_scroll if page_shown() else null


## What looking at the thing showed (the details' text), kept for 查看 while the popup
## shows (a bookmark selects the thing again, which clears the details); "" for none: 查看 then
## shows the lines about it. Its first line, the thing's name (`name`, the paper's title),
## is left out.
func set_look(text: String, name: String = "") -> void:
	_looked = not text.is_empty()
	_look_text.text = ShownText.of(without_name_line(text, name))
	if not page_shown():
		show_look()


## Shows the lines about the thing (`status` in a seal's red, then `about`, which 查看
## shows only without the details) and `options` as bookmarks; makes them anew only when what
## they offer changed.
func show_thing(status: Array[String], about: Array[String], options: Array[InteractionOption]) -> void:
	var changed: bool = _lines(_status, status, STATUS_COLOR)
	changed = _lines(_about, about, REASON_COLOR) or changed
	if changed and not page_shown():
		show_look()
	_options = options
	var parts: PackedStringArray = []
	for option: InteractionOption in options:
		parts.append("%s:%s" % [option.label, option.reason])
	var signature: String = "|".join(parts)
	if signature == _signature:
		return
	_signature = signature
	var focused: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var place: int = _buttons.find(focused as Bookmark) if focused is Bookmark else -1
	var on_look: bool = focused == _look_mark
	for button: Bookmark in _buttons:
		_marks.remove_child(button)
		button.queue_free()
	_buttons.clear()
	for index: int in options.size():
		var option: InteractionOption = options[index]
		var button := Bookmark.new()
		button.name = "Do"
		button.accent = option.accent
		button.disabled = not option.available()
		button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
		# The bookmark's place, not its option: the same ones on another thing are not made anew.
		button.pressed.connect(_choose.bind(index))
		_marks.add_child(button)
		_buttons.append(button)
	_reword()
	_show_finds()
	_place_marks()
	_mark_current()
	queue_sort()
	if on_look:
		FocusNav.give(_look_mark)
	elif place >= 0:
		_focus_row(place)


## The bookmarks' words and hovers in the shown language, and 查看's list of what the rules
## refuse now with why.
func _reword() -> void:
	var refused: Array[Control] = []
	for index: int in mini(_options.size(), _buttons.size()):
		var option: InteractionOption = _options[index]
		var button: Bookmark = _buttons[index]
		# A service's verb comes in the shown language already.
		button.label = option.label if option.accent else tr(option.label)
		button.tooltip_text = option.hint if option.available() else ShownText.of(option.reason)
		if not option.available() and not option.reason.is_empty():
			# TRANSLATORS: 查看's line for something the rules refuse now: {action} the bookmark (切磋), {reason} why.
			refused.append(_line(tr("{action}：{reason}").format({"action": button.label, "reason": ShownText.of(option.reason)}), &"MutedLabel"))
	_fill(_refused, tr("眼下做不了的"), refused, true)


func _choose(index: int) -> void:
	if index < _options.size() and _options[index].available():
		var before: String = _current
		_current = _options[index].label
		_page_opened = false
		chosen.emit(_options[index])
		# Done at once, or asked first and refused: the page shown (if any) is still the
		# one before.
		if not _page_opened:
			_current = before
	_mark_current()


func _choose_look() -> void:
	if page_shown():
		look_asked.emit()
	_mark_current()


## The bookmarks as [label, reason] (tests and the walk); 查看's own is not among them.
func shown() -> Array[Array]:
	var rows: Array[Array] = []
	for option: InteractionOption in _options:
		rows.append([option.label, option.reason])
	return rows


## Presses the bookmark `label` (source text) when it can be done. False otherwise.
func press(label: String) -> bool:
	if label == LOOK:
		_choose_look()
		return true
	for index: int in _options.size():
		if _options[index].label == label and _options[index].available():
			_choose(index)
			return true
	return false


## The bookmark `label` (source text; 查看 its own), or null.
func button_of(label: String) -> Button:
	if label == LOOK:
		return _look_mark
	for index: int in _options.size():
		if _options[index].label == label and index < _buttons.size():
			return _buttons[index]
	return null


## The bookmark whose page shows (source text), "" on 查看.
func current() -> String:
	return _current if page_shown() else ""


## What 查看 shows now, as plain text (tests and the walk).
func look_text() -> String:
	var parts: PackedStringArray = []
	for box: VBoxContainer in [_status, _about]:
		if box.visible:
			for line: Node in box.get_children():
				parts.append((line as Label).text)
	if _look.visible:
		parts.append(_look_text.text)
	return "\n".join(parts)


## Keys and pad start on the first bookmark that can be done.
func focus_default() -> void:
	_focus_row(0)


## Back from a page: the focus on the bookmark `label` that opened it (else the first).
func focus_row(label: String) -> void:
	var button: Button = button_of(label)
	_focus_row(maxi(_buttons.find(button as Bookmark), 0))


func _focus_row(from: int) -> void:
	var count: int = _buttons.size()
	for step: int in count:
		var button: Bookmark = _buttons[(from + step) % count]
		if not button.disabled and FocusNav.give(button):
			return
	if not FocusNav.give(_look_mark):
		FocusNav.give(_close)


## The bookmark whose page shows is marked (a stroke of ink): 查看's own without a page.
func _mark_current() -> void:
	var marked: Button = button_of(_current) if page_shown() else _look_mark
	_look_mark.set_pressed_no_signal(marked == _look_mark)
	_look_mark.queue_redraw()
	for button: Bookmark in _buttons:
		button.set_pressed_no_signal(button == marked)
		button.queue_redraw()


## `text` without its first line when that line only names the thing (`name`): the paper's
## title says it already.
static func without_name_line(text: String, name: String) -> String:
	if name.is_empty():
		return text
	var first: int = text.find("\n")
	var line: String = (text if first < 0 else text.left(first)).strip_edges()
	if first < 0 or not line.contains(name) or line.contains(String.chr(0x3002)) or line.length() > name.length() + 12:
		return text
	return text.substr(first + 1).strip_edges()


# --- the page's parts ---

## The title over the rule: the page's, 查看 with the subject's title under it; a slip keeps its name
## and says the page after it.
func _refresh_head(page_title: String = "") -> void:
	if _form == Form.SLIP:
		_heading.text = _name
		# A page named as the thing itself (a corpse's, a chest's) says nothing new under it.
		_kind_label.text = _kind if page_title.is_empty() or page_title == _name else page_title
	else:
		if page_title.is_empty():
			# The name is signed at the scroll's top left already.
			_heading.text = tr(LOOK)
		_kind_label.text = _kind if page_title.is_empty() else ""
	_kind_label.visible = not _kind_label.text.is_empty()
	_kind_label.tooltip_text = _kind_label.text


## 查看's finds show under the look, never on a page; what the rules refuse now, last.
func _show_finds() -> void:
	var on_look: bool = not _mount.visible
	for box: VBoxContainer in [_seen, _sold, _topics, _refused]:
		box.visible = on_look and box.get_child_count() > 0 and not box.has_meta(&"empty")


## Makes `box` anew: `caption`, then `parts` side by side (or one under another: `lined`);
## nothing without parts.
func _fill(box: VBoxContainer, caption: String, parts: Array[Control], lined: bool = false) -> void:
	for child: Node in box.get_children():
		box.remove_child(child)
		child.queue_free()
	if parts.is_empty():
		box.set_meta(&"empty", true)
		return
	box.remove_meta(&"empty")
	var head := Caption.new()
	head.name = "Caption"
	head.text = caption
	box.add_child(head)
	var holder: Container = VBoxContainer.new() if lined else HFlowContainer.new()
	holder.name = "Parts"
	if not lined:
		holder.set_meta(&"own_separation", true)
		holder.add_theme_constant_override("h_separation", 8)
		holder.add_theme_constant_override("v_separation", 6)
	box.add_child(holder)
	for part: Control in parts:
		holder.add_child(part)


## A wrapped line on the paper, in the shown language already.
static func _line(text: String, variation: StringName = &"") -> Label:
	var label := Label.new()
	label.name = "Line"
	label.text = text
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.theme_type_variation = variation
	return label


func _chip(item: StringName, text: String) -> Chip:
	var chip := Chip.new()
	chip.name = "Chip"
	chip.item = item
	chip.text = text
	chip.icons = icons
	chip.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	return chip


func _on_icon(_id: StringName, _texture: Texture2D) -> void:
	_redraw_chips(_page)
	_versus.queue_redraw()


func _redraw_chips(node: Node) -> void:
	for child: Node in node.get_children():
		if child is Chip:
			(child as Chip).update_minimum_size()
			(child as Chip).queue_redraw()
		else:
			_redraw_chips(child)


## A slip's turning model: made on the first thing that has one.
func _show_model() -> void:
	if _item.is_empty() or not ItemIcons.drawing():
		if _model != null:
			_model.hide()
		return
	if _model == null:
		_model = ItemModelView.new(MODEL)
		_model.name = "Model"
		_sheet.add_child(_model)
	_model.show_item(_item)
	_model.show()


## A slip that shows the one page of a place that does one thing: no plaque at its foot.
func _bare() -> bool:
	return _form == Form.SLIP and single and _buttons.size() <= 1


## A slip's actions lie on its paper (over it); a person's in a column beside the page.
func _place_marks() -> void:
	var slip: bool = _form == Form.SLIP
	move_child(_marks, _sheet.get_index() + 1 if slip and _marks.get_index() < _sheet.get_index() else (_sheet.get_index() if not slip and _marks.get_index() > _sheet.get_index() else _marks.get_index()))
	_look_mark.visible = not slip and not single
	for button: Bookmark in _buttons:
		button.plaque = slip


func _fit_portrait() -> void:
	if _portrait == null or _portrait.texture == null:
		return
	var scale: float = get_viewport().get_final_transform().get_scale().x if is_inside_tree() else 1.0
	var height: float = maxf(size.y - EDGE_TOP * 2.0 - NAME_BAND - 2.0, float(PersonPortraits.FULL_SIZE.y) / maxf(scale, 0.001))
	var fit: Vector2 = PersonPortraits.fitted(PersonPortraits.FULL_SIZE, Vector2(100000.0, height * scale), scale)
	if fit != _portrait.fit:
		_portrait.fit = fit
		_portrait.update_minimum_size()
		_portrait.queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var moving: bool = false
	if _open_t < OPEN_SECONDS + 0.05:
		_open_t += delta
		moving = true
	if _turn_t < TURN_SECONDS + 0.05:
		_turn_t += delta
		moving = true
	if _length >= 0.0 and not is_equal_approx(_length, _wanted):
		_length = _wanted if absf(_length - _wanted) < 0.5 else lerpf(_length, _wanted, 1.0 - pow(0.001, delta / 0.25))
		moving = true
	if moving:
		_arrange()
	_follow_revealed(delta)


static func _ease(x: float) -> float:
	return 1.0 - pow(1.0 - clampf(x, 0.0, 1.0), 3.0)


## The name can be written down the paper letter by letter: a few characters, none of them Latin.
func _upright() -> bool:
	if not GameTheme.brush_writes(_name) or _name.length() > 6:
		return false
	for index: int in _name.length():
		if _name.unicode_at(index) < 0x2E80:
			return false
	return not _name.is_empty()


## Everything in its place: the board, who stands in it, the bookmarks, the paper as long as
## its page needs (growing or shrinking to it), what is on the paper.
func _arrange() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	_fit_portrait()
	var font: Font = get_theme_default_font()
	var px: int = get_theme_default_font_size()
	var open: float = _ease(_open_t / OPEN_SECONDS)
	var slip: bool = _form == Form.SLIP
	# The bookmarks' column: as wide as the longest word.
	var marks_wide: float = 0.0
	if not slip:
		marks_wide = _look_mark.wanted().x
		for button: Bookmark in _buttons:
			marks_wide = maxf(marks_wide, button.wanted().x)
		marks_wide = clampf(marks_wide, 84.0, minf(220.0, size.x * 0.3)) + MARKS_GAP
	var count: int = _buttons.size() + (0 if single else 1)
	var room: Rect2
	var side: float = 0.0
	match _form:
		Form.PERSON:
			room = Rect2(Vector2.ZERO, size)
			var available: float = room.size.x - EDGE * 2.0 - marks_wide
			var most: float = available - PAPER_LEAST
			_stands = _portrait.texture != null and _portrait.fit.x + 24.0 <= most and _portrait.fit.y + EDGE_TOP * 2.0 + NAME_BAND <= room.size.y
			side = maxf(SIDE, _portrait.fit.x + 24.0) if _stands else clampf(most, 0.0, SIDE)
			# Long bookmarks can leave less than a line of actions on the paper. Give it
			# the spare space beside the portrait, keeping the picture and name intact.
			var needed: float = font.get_string_size(_name, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 24.0
			if _stands:
				needed = maxf(needed, _portrait.fit.x + 24.0)
			var spare: float = available - INSET * 2.0 - 2.0 - TEXT_ROOM
			side = minf(side, maxf(needed, spare))
		Form.BANNER:
			side = SIDE_BANNER if _upright() else clampf(font.get_string_size(_name, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 40.0, SIDE_BANNER, 200.0)
			# A name written across takes more room than one hanging down: the window is wider
			# by the difference, so the paper keeps its width in a language without upright names.
			var wide: float = minf(BANNER_WIDTH + side - SIDE_BANNER, size.x)
			room = Rect2((size.x - wide) * 0.5, minf(50.0, size.y * 0.1), wide, size.y - minf(50.0, size.y * 0.1))
		Form.SLIP:
			var wide: float = minf(SLIP_WIDTH, size.x)
			room = Rect2((size.x - wide) * 0.5, 0.0, wide, size.y)
	# The paper: its sides, then its length from what the page needs.
	var paper_x: float = room.position.x + (0.0 if slip else EDGE + side + marks_wide)
	var paper_w: float = maxf(room.end.x - (0.0 if slip else EDGE - 6.0) - paper_x, INSET * 2.0 + 1.0)
	var with_model: bool = slip and _model != null and _model.visible
	var inner: float = paper_w - INSET * 2.0
	var kind_lines: int = 0
	var kind_pitch: float = 24.0
	if _kind_label.visible:
		# Measured, not asked of the label: its own count is the one of its last width.
		var kind_wide: float = maxf(inner - (MODEL + 2.0 if with_model else 0.0), 1.0)
		var kind_font: Font = _kind_label.get_theme_font(&"font")
		var kind_px: int = _kind_label.get_theme_font_size(&"font_size")
		var kind_tall: float = kind_font.get_multiline_string_size(_kind_label.text, HORIZONTAL_ALIGNMENT_LEFT, kind_wide, kind_px).y
		kind_lines = clampi(roundi(kind_tall / maxf(kind_font.get_height(kind_px), 1.0)), 1, 2)
		# A second line takes the label's own pitch (the face's height and the theme's gap).
		kind_pitch = kind_font.get_height(kind_px) + _kind_label.get_theme_constant(&"line_spacing")
	var low: bool = not slip and room.size.y <= LOW
	var top: float = LOW_HEAD if low else HEAD
	# The line under the title keeps its distance from it.
	var under: float = top - (8.0 if low else 16.0)
	var head: float = (MODEL + 22.0) if with_model else (under + 40.0 + kind_pitch * (kind_lines - 1) if kind_lines > 0 else top)
	# A slip's plaques stand in rows at its foot; one that does not fit beside 关闭 starts the
	# next row (三个动作的地标, longer words in another language).
	var plaque_at: Array[Vector2] = []
	var plaque_rows: int = 1
	var plaque_line: float = maxf(inner - _close.get_combined_minimum_size().x - 8.0, 1.0)
	if slip:
		var along: float = 0.0
		for button: Bookmark in _buttons:
			var plaque_wide: float = minf(button.wanted().x, plaque_line)
			if along > 0.0 and along + plaque_wide > plaque_line:
				plaque_rows += 1
				along = 0.0
			plaque_at.append(Vector2(along, (plaque_rows - 1) * PLAQUE_STEP))
			along += plaque_wide + 10.0
	var foot: float = FOOT + PLAQUE_TALL + 14.0 + (plaque_rows - 1) * PLAQUE_STEP if slip else (LOW_FOOT if low else FOOT)
	var longest: float = room.size.y - (0.0 if slip else EDGE_TOP * 2.0)
	var step: float = clampf((longest - MARKS_TOP - 14.0) / maxf(count, 1), CLOSE_STEP, MARK_STEP)
	var shortest: float = minf(maxf(MARKS_TOP + (count - 1) * step + (step - 6.0) + 14.0, 200.0), longest) if not slip else 0.0
	_page_scroll.size.x = inner + 6.0
	# A page's foot keeps its room over the paper's own foot (a slip's plaques).
	_foot.visible = _foot_shown()
	var pinned: float = 0.0
	if _foot.visible:
		_foot.size.x = inner
		pinned = _foot.get_combined_minimum_size().y + 14.0
	var needs: float = head + _page.get_combined_minimum_size().y + pinned + foot
	if _form == Form.BANNER:
		# The scroll is as tall as its page needs, and as the name written down it.
		shortest = minf(maxf(shortest, (NAME_DOWN * _name.length() if _upright() else 0.0) + NAME_BAND + 20.0), longest)
	_wanted = longest if _form == Form.PERSON else clampf(needs, shortest, longest)
	if _length < 0.0:
		_length = _wanted
	var paper_y: float = room.position.y + (maxf((room.size.y - _wanted) * 0.4, 0.0) if slip else EDGE_TOP)
	# A slip unrolls downward; the scroll sideways, what is on it coming as it passes.
	var shown: float = _length * open if slip else _length
	_opened = open
	var margins: Vector4 = Sheet.ROOM
	_sheet.position = Vector2(paper_x - margins.x, paper_y - margins.y)
	var turned: float = _ease(_turn_t / TURN_SECONDS)
	_sheet.wide = paper_w
	_sheet.slip = slip
	# A page is written in from its left.
	_sheet.size = Vector2((paper_w + margins.x + margins.z) * (1.0 if slip else turned), shown + margins.y + margins.w)
	_sheet.inset = INSET
	_sheet.rule_at = head - 10.0
	_sheet.turn = turned
	_sheet.queue_redraw()
	# On the paper.
	var text_x: float = margins.x + INSET
	var name_x: float = text_x
	if with_model:
		_model.position = Vector2(text_x - 6.0, margins.y + 12.0)
		_model.size = Vector2(MODEL, MODEL)
		name_x = text_x + MODEL + 8.0
	_heading.position = Vector2(name_x, margins.y + (3.0 if low else 10.0))
	# 关闭 stands at the scroll's top right, beside the title.
	_heading.size = Vector2(maxf(text_x + inner - name_x - (0.0 if slip else _close.get_combined_minimum_size().x + 12.0), 1.0), 46.0)
	var heading_px := name_size(_heading.text, _heading.size.x, 36 if low else 42)
	if name_font(_heading.text) != _heading.get_theme_font("font"):
		_heading.add_theme_font_override("font", name_font(_heading.text))
	if heading_px != _heading.get_theme_font_size("font_size"):
		_heading.add_theme_font_size_override("font_size", heading_px)
	_kind_label.position = Vector2(name_x, margins.y + under)
	_kind_label.size = Vector2(maxf(text_x + inner - name_x, 1.0), maxf(kind_pitch, 24.0) + kind_pitch * (maxi(kind_lines, 1) - 1))
	_page_space = Rect2(text_x, margins.y + head, inner + 6.0, maxf(_wanted - head - foot - pinned, 1.0))
	_place_page()
	if _foot.visible:
		_foot.position = Vector2(text_x, margins.y + _wanted - foot - pinned + 14.0)
		_foot.size = Vector2(inner, pinned - 14.0)
		_foot.modulate.a = 1.0 if shown >= _wanted - 1.0 else 0.0
	# The bookmarks.
	_marks.position = Vector2.ZERO
	_marks.size = size
	if slip:
		var at := Vector2(paper_x + INSET, paper_y + _wanted - FOOT - PLAQUE_TALL - (plaque_rows - 1) * PLAQUE_STEP)
		var end: float = paper_x + paper_w - INSET
		var close_wide: float = _close.get_combined_minimum_size().x
		for index: int in _buttons.size():
			var button: Bookmark = _buttons[index]
			button.position = at + plaque_at[index]
			button.size = Vector2(minf(button.wanted().x, plaque_line), PLAQUE_TALL)
			# The one page of a place that does one thing has no plaque: it would name the
			# page already shown and do nothing when pressed.
			button.visible = not _bare()
			button.modulate.a = 1.0 if shown >= _wanted - 1.0 else 0.0
		_close.position = Vector2(end - close_wide, paper_y + _wanted - FOOT - 36.0)
		_close.size = Vector2(close_wide, 32.0)
		_close.visible = shown >= _wanted - 1.0
		# With no plaque, 返回 is where keys and pad rest when the page holds nothing to press.
		_close.focus_mode = Control.FOCUS_ALL if _bare() else Control.FOCUS_NONE
		_close.modulate.a = 1.0
		_board = Rect2()
	else:
		var marks: Array[Bookmark] = []
		if not single:
			marks.append(_look_mark)
		marks.append_array(_buttons)
		for index: int in marks.size():
			marks[index].position = Vector2(paper_x - marks_wide, paper_y + MARKS_TOP + index * step)
			marks[index].size = Vector2(marks_wide - MARKS_GAP, minf(MARK_HEIGHT, step - 6.0))
			# Never hidden (the focus is on one from the first frame): each comes as the scroll
			# unrolls past it.
			marks[index].visible = true
			marks[index].modulate.a = 1.0
		_close.focus_mode = Control.FOCUS_NONE
		_close.visible = true
		_board = room
		if _form == Form.BANNER:
			_board.size.y = minf(room.size.y, _length + EDGE_TOP * 2.0)
	# What stands on the scroll at the left.
	_badge.size = _badge.get_combined_minimum_size()
	var close_size: Vector2 = _close.get_combined_minimum_size()
	var badge_wide: float = _badge.size.x + 10.0 if _badge.visible else 0.0
	var signed := Rect2()
	if not slip:
		_close.size = close_size
		_close.position = Vector2(paper_x + paper_w - INSET - close_size.x + 8.0, paper_y + 8.0)
		_hills = Rect2(room.position.x + ROD_ROOM + 2.0, _board.position.y + EDGE_TOP, side + EDGE - ROD_ROOM + 8.0, _board.size.y - EDGE_TOP * 2.0)
		if _form == Form.BANNER and _upright():
			signed = Rect2(room.position.x + EDGE, paper_y + 14.0, side, NAME_DOWN * _name.length())
			_badge.position = Vector2(signed.position.x + (side - _badge.size.x) * 0.5, signed.end.y + 10.0)
		else:
			# Over the column's head: the name may reach over the bookmarks (they begin lower).
			signed = Rect2(room.position.x + EDGE + 4.0, paper_y + 4.0, side + marks_wide - 20.0 - badge_wide, NAME_BAND)
			_name_px = name_size(_name, signed.size.x)
			# On a low scroll the bookmarks begin close under a name that reaches over them.
			if low and signed.position.x + name_font(_name).get_string_size(_name, HORIZONTAL_ALIGNMENT_LEFT, -1, _name_px).x > paper_x - marks_wide:
				_name_px = name_size(_name, signed.size.x, 34)
			var written: float = minf(name_font(_name).get_string_size(_name, HORIZONTAL_ALIGNMENT_LEFT, -1, _name_px).x, signed.size.x)
			_badge.position = Vector2(signed.position.x + written + 10.0, signed.position.y + (NAME_BAND - _badge.size.y) * 0.5)
	if signed != _signed:
		_signed = signed
		_drawn = Vector4.ZERO
	_portrait.visible = _form == Form.PERSON and _stands
	if _portrait.visible:
		_portrait.size = _portrait.fit
		_portrait.position = Vector2(room.position.x + EDGE + (side - _portrait.fit.x) * 0.5, room.end.y - EDGE_TOP - 2.0 - _portrait.fit.y)
	if not slip:
		for part: Control in ([_marks, _portrait, _badge, _sheet, _close] as Array[Control]):
			var from: float = part.position.x + (paper_x - marks_wide if part == _marks else 0.0)
			part.modulate.a = _passed(from)
	else:
		for part: Control in ([_marks, _sheet] as Array[Control]):
			part.modulate.a = 1.0
	var drawn := Vector4(_board.size.x, _board.size.y, _opened, _board.position.x + _board.position.y * 0.001)
	if drawn != _drawn:
		_drawn = drawn
		_scroll_art.position = Vector2.ZERO
		_scroll_art.size = size
		_scroll_art.queue_redraw()


## 0 … 1: how far the scroll has unrolled past `x`.
func _passed(x: float) -> float:
	return 1.0 if _opened >= 1.0 else clampf((_board.position.x + _board.size.x * _opened - x) / 130.0 - 0.3, 0.0, 1.0)


## The scroll as far as it is open, the hills and the name on it.
func _draw_scroll() -> void:
	if _form == Form.SLIP or _board.size.x < 8.0:
		return
	var sheet := Rect2(_board.position + Vector2(ROD_ROOM, KNOB_ROOM), _board.size - Vector2(ROD_ROOM * 2.0, KNOB_ROOM * 2.0))
	sheet.size.x = maxf(sheet.size.x * _opened, 2.0)
	ScrollSheet.draw(_scroll_art, sheet, 51, TRIM, KNOB_ROOM - 5.0)
	var there: float = _passed(_board.position.x + ROD_ROOM + 60.0)
	if there <= 0.0:
		return
	ScrollSheet.wash(_scroll_art, _hills, there * (1.0 if _form == Form.PERSON else 0.8))
	var font: Font = name_font(_name)
	var pen := Color(UiPalette.STROKE_INK, there)
	if _form == Form.BANNER and _upright():
		var px: int = 44
		for index: int in _name.length():
			var wide: float = font.get_string_size(_name[index], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			_scroll_art.draw_string(font, Vector2(_signed.position.x + (_signed.size.x - wide) * 0.5, _signed.position.y + index * NAME_DOWN + (NAME_DOWN - font.get_ascent(px) - font.get_descent(px)) * 0.5 + font.get_ascent(px)).round(), _name[index], HORIZONTAL_ALIGNMENT_LEFT, -1, px, pen)
		return
	var line := TextLine.new()
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.width = _signed.size.x
	line.add_string(_name, font, _name_px)
	line.draw(_scroll_art.get_canvas_item(), Vector2(_signed.position.x, _signed.position.y + (NAME_BAND - line.get_size().y) * 0.5).round(), pen)


## Puts `lines` into `box`; false when it showed them already.
func _lines(box: VBoxContainer, written: Array[String], color: Color) -> bool:
	var lines: Array[String] = []
	for text: String in written:
		lines.append(ShownText.of(text))
	if _texts(box) == lines:
		return false
	for child: Node in box.get_children():
		box.remove_child(child)
		child.queue_free()
	for text: String in lines:
		var label: Label = Label.new()
		label.text = text
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_color_override("font_color", color)
		box.add_child(label)
	return true


## The lines `box` shows.
static func _texts(box: VBoxContainer) -> Array[String]:
	var shown: Array[String] = []
	for child: Node in box.get_children():
		if child is Label:
			shown.append((child as Label).text)
	return shown


## A column that scrolls up and down, `content` filling its width.
static func _scroll(node_name: String, content: Control) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.name = node_name
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	return scroll


static func _box(parent: Node, node_name: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = node_name
	box.add_theme_constant_override("separation", 4)
	parent.add_child(box)
	return box
