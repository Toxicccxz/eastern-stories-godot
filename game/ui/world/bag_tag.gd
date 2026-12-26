class_name BagTag
extends Container
## The thing read in the 背包 (背包页, DECISIONS「背包页」): a paper tag hung by a string from a
## peg in the case — the thing itself turning on a wash of darker paper, its name, what kind
## of thing it is, its numbers as small tiles (against what is on: ▲ better, ▼ worse), what is
## said of it, and what can be done with it. The tag is as long as what it says, to the foot of
## the page at most (then it scrolls); it swings a little when another thing is hung on it.
## On a low page (a 1280×720 window) the thing stands beside its name instead of over it, so
## what can be done with it is still in sight.
## PlayerInventoryPanel fills it.

## The paper inside the tag's own rectangle, and the writing inside the paper.
const PAPER_SIDE: float = 6.0
const PAPER_TOP: float = 30.0
const WRITING_SIDE: float = 20.0
const WRITING_TOP: float = 24.0
const WRITING_FOOT: float = 18.0
const CORNER: float = 22.0
## The turning thing: its side, by the tag's width and height, within these.
const MODEL_LEAST: float = 96.0
const MODEL_MOST: float = 260.0
const MODEL_OF_WIDE: float = 0.62
const MODEL_OF_HIGH: float = 0.36
## A tag with less room than this down it, and at least this much across its writing, has the
## thing beside its name; the thing's side is then within these.
const ACROSS_UNDER: float = 450.0
const ACROSS_LEAST_WIDE: float = 260.0
const ACROSS_MODEL := Vector2(72.0, 112.0)
const ACROSS_GAP: float = 14.0
## The swing when another thing is hung: its first speed (radians a second), the string's pull
## and what stills it.
const SWING_PUSH: float = 0.5
const SWING_PULL: float = 90.0
const SWING_DRAG: float = 7.0
## The longest step the swing is moved by: a frame longer than this (a window asleep) would
## throw the tag round instead of settling it.
const SWING_STEP: float = 1.0 / 30.0

var scroll: ScrollContainer
var body: VBoxContainer
## The thing beside its name on a low page (empty and hidden otherwise).
var head: HBoxContainer
## The name, the kind and the tiles: under the thing, or beside it.
var names: VBoxContainer
var model_mount: CenterContainer
var model_view: ItemModelView
var title: Label
var kind: Label
var tiles: Tiles
var compare: Label
var text: RichTextLabel
var actions: VBoxContainer
var feedback: Label

var _paper := Rect2()
var _swing: float = 0.0
var _swing_speed: float = 0.0


func _init() -> void:
	name = "InspectWell"
	scroll = ScrollContainer.new()
	scroll.name = "PlayerInventoryDetailScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	GameTheme.tint_scroll(scroll, Color(UiPalette.PAPER_SIDE, 0.35), UiPalette.SEPIA)
	add_child(scroll)
	body = VBoxContainer.new()
	body.name = "Detail"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	# The tag is as long as its writing: a line that wraps anew makes it another length.
	body.minimum_size_changed.connect(queue_sort)
	scroll.add_child(body)
	head = HBoxContainer.new()
	head.name = "Head"
	head.visible = false
	head.add_theme_constant_override("separation", int(ACROSS_GAP))
	body.add_child(head)
	model_mount = CenterContainer.new()
	model_mount.name = "ItemModelMount"
	model_mount.visible = false
	model_mount.draw.connect(_draw_wash)
	body.add_child(model_mount)
	model_view = ItemModelView.new(int(MODEL_MOST))
	model_mount.add_child(model_view)
	names = VBoxContainer.new()
	names.name = "Names"
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	names.add_theme_constant_override("separation", 6)
	body.add_child(names)
	title = _line(names, "PlayerInventoryItemTitle", UiPalette.INK)
	kind = _line(names, "Kind", UiPalette.SEPIA)
	kind.draw.connect(_draw_rule)
	tiles = Tiles.new()
	names.add_child(tiles)
	compare = _line(body, "PlayerInventoryCompare", UiPalette.SEPIA)
	compare.visible = false
	text = RichTextLabel.new()
	text.name = "PlayerInventoryInspectText"
	text.fit_content = true
	text.scroll_active = false
	text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.add_theme_color_override("default_color", UiPalette.UMBER)
	body.add_child(text)
	actions = VBoxContainer.new()
	actions.name = "PlayerInventoryActions"
	actions.add_theme_constant_override("separation", 10)
	body.add_child(actions)
	feedback = _line(body, "PlayerInventoryUseFeedback", UiPalette.UMBER)
	set_process(false)


## One of the tag's written lines: centred, wrapped, in `ink`.
func _line(under: Container, node_name: String, ink: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", ink)
	under.add_child(label)
	return label


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_arrange()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_swing = 0.0
		_swing_speed = 0.0
		rotation = 0.0
		set_process(false)


func _arrange() -> void:
	if scroll == null:
		return
	var room: float = size.y - PAPER_TOP - 6.0
	var writing_wide: float = maxf(40.0, size.x - (PAPER_SIDE + WRITING_SIDE) * 2.0)
	# The thing's picture by the tag's size; the name as large as stands on one line.
	var across: bool = room < ACROSS_UNDER and writing_wide >= ACROSS_LEAST_WIDE
	_lay_across(across)
	var side: float = floorf(clampf(minf(writing_wide * MODEL_OF_WIDE / 0.86, room * MODEL_OF_HIGH), MODEL_LEAST, MODEL_MOST))
	if across:
		side = floorf(clampf(room * MODEL_OF_HIGH, ACROSS_MODEL.x, ACROSS_MODEL.y))
	if not is_equal_approx(model_view.custom_minimum_size.x, side) or not is_equal_approx(model_view.custom_minimum_size.y, side):
		model_view.custom_minimum_size = Vector2(side, side)
	_fit_title(writing_wide - (side + ACROSS_GAP + 12.0 if across and model_mount.visible else 0.0))
	var asked: float = body.get_combined_minimum_size().y
	var high: float = clampf(asked + WRITING_TOP + WRITING_FOOT, 120.0, maxf(120.0, room))
	_paper = Rect2(PAPER_SIDE, PAPER_TOP, size.x - PAPER_SIDE * 2.0, high)
	fit_child_in_rect(scroll, Rect2(_paper.position.x + WRITING_SIDE, _paper.position.y + WRITING_TOP, writing_wide, high - WRITING_TOP - WRITING_FOOT))
	pivot_offset = Vector2(size.x * 0.5, 4.0)
	queue_redraw()


## The thing over its name, or (`across`) beside it: the two change places, nothing is made.
func _lay_across(across: bool) -> void:
	if head.visible == across:
		return
	model_mount.get_parent().remove_child(model_mount)
	names.get_parent().remove_child(names)
	if across:
		head.add_child(model_mount)
		head.add_child(names)
	else:
		body.add_child(model_mount)
		body.move_child(model_mount, head.get_index() + 1)
		body.add_child(names)
		body.move_child(names, head.get_index() + 2)
	model_mount.size_flags_vertical = Control.SIZE_SHRINK_CENTER if across else Control.SIZE_FILL
	head.visible = across


## The name twice the body's size while that stands on one line, else the body's. Set where
## the tag is laid out: the menu's layout takes a size it did not see at first off again.
func _fit_title(room: float) -> void:
	var font: Font = title.get_theme_font(&"font")
	var large: int = GameTheme.BODY_SIZE * 2
	var px: int = large if font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, large).x <= room else GameTheme.BODY_SIZE
	if not title.has_theme_font_size_override(&"font_size") or title.get_theme_font_size(&"font_size") != px:
		title.add_theme_font_size_override(&"font_size", px)


## The name changed: its size is chosen again.
func retitle(name_text: String, ink: Color) -> void:
	title.text = name_text
	title.add_theme_color_override("font_color", ink)
	queue_sort()


## Another thing is hung on the tag: it swings and settles (not where the page keeps still).
func swing() -> void:
	# Reading several rows in succession must not kick the tag farther with each one.
	if not is_visible_in_tree() or is_processing() or MenuMotion.switching(self) or GameContent.catalog().pacing().feel.menu_fade_seconds <= 0.0:
		return
	if not is_finite(_swing):
		_swing = 0.0
	_swing_speed = SWING_PUSH
	set_process(true)


func _process(delta: float) -> void:
	delta = minf(delta, SWING_STEP)
	_swing_speed += (-_swing * SWING_PULL - _swing_speed * SWING_DRAG) * delta
	_swing += _swing_speed * delta
	if absf(_swing) < 0.0005 and absf(_swing_speed) < 0.005:
		_swing = 0.0
		_swing_speed = 0.0
		set_process(false)
	rotation = _swing


## Where the turning thing is, in the viewport's own coordinates (a flight starts or ends there).
func model_centre() -> Vector2:
	return model_view.get_global_transform() * (model_view.size * 0.5)


## A count beside the string stays clear of the writing even with the actions scrolled up.
func change_slot() -> Rect2:
	var left: float = size.x * 0.5 + 12.0
	return Rect2(left, 0, size.x - left - CORNER, PAPER_TOP)


func _draw() -> void:
	if _paper.size.x < 40.0 or _paper.size.y < 60.0:
		return
	var middle: float = size.x * 0.5
	# The string from the nail to the hole, the tag with its upper corners cut.
	draw_line(Vector2(middle, 5), Vector2(middle - 10.0, _paper.position.y + 14.0), UiPalette.PAPER_SIDE, 1.0)
	draw_line(Vector2(middle, 5), Vector2(middle + 10.0, _paper.position.y + 14.0), UiPalette.PAPER_SIDE, 1.0)
	var shape := PackedVector2Array([
		_paper.position + Vector2(CORNER, 0), Vector2(_paper.end.x - CORNER, _paper.position.y),
		Vector2(_paper.end.x, _paper.position.y + CORNER), _paper.end,
		Vector2(_paper.position.x, _paper.end.y), _paper.position + Vector2(0, CORNER)])
	var shade := PackedVector2Array()
	for point: Vector2 in shape:
		shade.append(point + Vector2(4, 5))
	draw_colored_polygon(shade, Color(0, 0, 0, 0.35))
	draw_colored_polygon(shape, Color("faedcf"))
	var rim := PackedVector2Array()
	for corner: Vector2 in shape:
		rim.append(corner + (_paper.get_center() - corner).sign() * 6.0)
	rim.append(rim[0])
	draw_polyline(rim, Color("bb9059"), 1)
	for side: int in [-1, 1]:
		var tip := Vector2(middle + side * (_paper.size.x * 0.5 - 13), _paper.end.y - 13)
		draw_rect(Rect2(tip - Vector2(3, 3), Vector2(6, 6)), UiPalette.LACQUER, false, 1)
	draw_rect(Rect2(_paper.position.x, _paper.end.y - 4.0, _paper.size.x, 4), UiPalette.PAPER_SIDE)
	draw_rect(Rect2(middle - 4.0, 2, 8, 6), UiPalette.GOLD)
	draw_circle(Vector2(middle, _paper.position.y + 16.0), 5.0, UiPalette.NAIL)
	draw_circle(Vector2(middle, _paper.position.y + 16.0), 3.0, UiPalette.GOLD)
	draw_line(Vector2(middle, 6), Vector2(middle, _paper.position.y + 16), UiPalette.LACQUER, 2)
	draw_circle(Vector2(middle, 6), 4, UiPalette.NAIL)
	draw_circle(Vector2(middle, 5), 2, UiPalette.GOLD)


## A wash of darker paper behind the thing, so a pale one reads.
func _draw_wash() -> void:
	var side: Vector2 = model_view.size
	var wash := Rect2((model_mount.size - side) * 0.5 - Vector2(6, 0), side + Vector2(12, 0)).grow_individual(0, -2, 0, -2)
	model_mount.draw_rect(wash, UiPalette.PAPER_WASH)
	model_mount.draw_rect(wash, Color(UiPalette.PAPER_SIDE, 0.7), false, 1.0)


## A short vermilion rule under the kind's line.
func _draw_rule() -> void:
	if not kind.text.is_empty():
		kind.draw_rect(Rect2(floorf(kind.size.x * 0.5) - 40.0, kind.size.y + 2.0, 80, 1), Color(UiPalette.LACQUER, 0.7))


## The thing's numbers, a small tile each: its name over its value, and beside the value how
## it stands against what is on.
class Tiles:
	extends Control

	const HIGH: float = 48.0
	const WIDE: float = 124.0

	## [name, value, difference (0 none)] each.
	var _cells: Array = []

	func _init() -> void:
		name = "Tiles"
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_cells(cells: Array) -> void:
		_cells = cells
		visible = not cells.is_empty()
		update_minimum_size()
		queue_redraw()

	## The tiles as text (the suites): 伤害 25 ▲11.
	func said() -> Array[String]:
		var lines: Array[String] = []
		for cell: Array in _cells:
			lines.append("%s %s%s" % [cell[0], cell[1], _difference(int(cell[2]))])
		return lines

	func _get_minimum_size() -> Vector2:
		return Vector2(0.0, 0.0 if _cells.is_empty() else HIGH)

	static func _difference(by: int) -> String:
		return "" if by == 0 else (" ▲%d" % by if by > 0 else " ▼%d" % -by) # NO_TRANSLATE

	func _draw() -> void:
		if _cells.is_empty():
			return
		var font: Font = get_theme_font(&"font", &"Label")
		var px: int = GameTheme.BODY_SIZE
		# A tile as wide as its longest word asks (Protección), all of one width, within the tag's.
		var asked: float = WIDE
		for cell: Array in _cells:
			asked = maxf(asked, font.get_string_size(cell[0], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 24.0)
			asked = maxf(asked, font.get_string_size(String(cell[1]) + _difference(int(cell[2])), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 26.0)
		var wide: float = floorf(minf(asked, size.x / float(_cells.size())))
		var left: float = (size.x - wide * float(_cells.size())) * 0.5
		for index: int in _cells.size():
			var cell: Array = _cells[index]
			var rect := Rect2(left + wide * float(index) + 3.0, 0, wide - 6.0, HIGH)
			draw_rect(rect, UiPalette.PAPER_TILE)
			draw_rect(rect, Color(UiPalette.PAPER_SIDE, 0.8), false, 1.0)
			draw_string(font, rect.position + Vector2(8, 19), cell[0], HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 16.0, px, UiPalette.SEPIA)
			var value: String = cell[1]
			draw_string(font, rect.position + Vector2(8, 41), value, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 16.0, px, UiPalette.INK)
			var by: int = int(cell[2])
			if by != 0:
				var at: float = 8.0 + font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 2.0
				draw_string(font, rect.position + Vector2(at, 41), _difference(by), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - at - 4.0, px, UiPalette.INK_BETTER if by > 0 else UiPalette.INK_WORSE)
