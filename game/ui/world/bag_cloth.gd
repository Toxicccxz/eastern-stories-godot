class_name BagCloth
extends Container
## The 背包's page (背包页, DECISIONS「背包页」): a wooden case for everything carried. On
## it, from the left: the sections as patches down a rail, the things carried as a list on a
## darker patch with the 钱袋 under it, the thing read on a paper tag hung from a nail (BagTag),
## and what one has on beside one's own picture (BagFigure), which goes where the page is too
## narrow for it. The cloth is laid out as the page opens and the things come onto it; a thing
## put on flies from the tag to its place on the body, one taken off back again.
## The page lays its parts out itself; PlayerInventoryPanel fills them and owns what they do.

const Ink := preload("res://ui/common/new_game_ink.gd")

## From the case's edge to its contents.
const PAD := Vector2(30.0, 26.0)
const GAP: float = 18.0
const RAIL_GAP: float = 6.0
const RAIL_SEPARATION: float = 6.0
## The list's share of the page's width, within these.
const LIST_SHARE: float = 0.25
const LIST_LEAST: float = 190.0
const LIST_MOST: float = 336.0
const PURSE_HIGH: float = 44.0
## The tag's width: never narrower, never wider.
const TAG_LEAST: float = 250.0
const TAG_MOST: float = 390.0
## The tag's width beside a list that took the room its names ask (the short canvas: no body):
## wide enough for the thing to stand beside its name on it (BagTag.ACROSS_LEAST_WIDE).
const TAG_BESIDE: float = 340.0
## The body's column.
const FIGURE_SHARE: float = 0.25
const FIGURE_LEAST: float = 236.0
const FIGURE_MOST: float = 318.0
## The least the page stands at (the menu's page scrolls under it).
const LEAST_HIGH: float = 340.0
## The page opening (seconds): the cloth unfolds a little past its size and back, then what
## lies on it comes, the rows one after another. Switching tabs or with the menu's fade
## off (the suites), everything is there at once.
const OPEN_CLOTH: float = 0.34
const OPEN_PARTS := Vector2(0.2, 0.4)
const OPEN_ROW_STEP: float = 0.018
const OPEN_ROW: float = 0.14
## The rows that come one after another; those after them come with the last of these.
const OPEN_ROWS_APART: int = 24
const OPEN_DONE: float = 1.4
## A thing's flight between the tag and its place (seconds), and how high it arcs.
const FLIGHT: float = 0.42
const FLIGHT_ARC: float = 70.0

## The rail went short or long: its patches are written anew (PlayerInventoryPanel).
signal rail_changed

var rail: VBoxContainer
var list_scroll: ScrollContainer
var rows: VBoxContainer
var empty_label: Label
var purse: Button
## 负重 at the end of the 钱袋's row, where the page has no room for the body (which has it at
## its foot).
var burden_note: Label
var tag: BagTag
var figure: BagFigure

## The page is too low for the rail's patches at two lines each: they are written on one.
var rail_short: bool = false
## The menu's short canvas (DECISIONS「小屏菜单排法」): no body, whatever room the list and the
## rail happen to leave (their widths go with the language and the counts: at that size the
## body would come and go with them).
var bare: bool = false

## The rail's height with its patches at two lines.
var _rail_long: float = 0.0
## Seconds since the page opened.
var _opened: float = 10.0
var _list_rect := Rect2()
var _over: Flight


func _init() -> void:
	name = "BagCloth"
	rail = VBoxContainer.new()
	rail.name = "PlayerInventorySections"
	rail.add_theme_constant_override("separation", int(RAIL_SEPARATION))
	add_child(rail)
	list_scroll = ScrollContainer.new()
	list_scroll.name = "PlayerInventoryScroll"
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_scroll.follow_focus = true
	GameTheme.tint_scroll(list_scroll, UiPalette.PAPER_WASH, UiPalette.WOOD)
	add_child(list_scroll)
	rows = VBoxContainer.new()
	rows.name = "PlayerInventoryRows"
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 2)
	list_scroll.add_child(rows)
	empty_label = Label.new()
	empty_label.name = "PlayerInventoryEmptyLabel"
	empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	empty_label.add_theme_color_override("font_color", Color(UiPalette.BAG_INK, 0.8))
	add_child(empty_label)
	purse = Button.new()
	purse.name = "PlayerInventoryPurse"
	purse.theme_type_variation = &"BagRowButton"
	purse.toggle_mode = true
	purse.alignment = HORIZONTAL_ALIGNMENT_LEFT
	purse.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	purse.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(purse)
	burden_note = Label.new()
	burden_note.name = "PlayerInventoryBurdenNote"
	burden_note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	burden_note.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	burden_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	burden_note.add_theme_color_override("font_color", Color(UiPalette.BAG_INK, 0.9))
	add_child(burden_note)
	tag = BagTag.new()
	add_child(tag)
	figure = BagFigure.new()
	add_child(figure)
	_over = Flight.new()
	add_child(_over)
	set_process(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_arrange()
	elif what == NOTIFICATION_VISIBILITY_CHANGED:
		if is_visible_in_tree():
			_open()
		elif _over != null:
			# Closed mid-flight: nothing is left in the air for the next opening.
			_over.stop()
			set_process(false)


func _get_minimum_size() -> Vector2:
	return Vector2(0.0, LEAST_HIGH)


func set_bare(on: bool) -> void:
	if on == bare:
		return
	bare = on
	queue_sort()


func _arrange() -> void:
	if rail == null:
		return
	var wide: float = size.x
	var high: float = size.y
	var left: float = PAD.x
	var right: float = wide - PAD.x
	var top: float = PAD.y
	var bottom: float = high - PAD.y
	var purse_high: float = maxf(PURSE_HIGH, purse.get_combined_minimum_size().y)
	var body_high: float = maxf(60.0, bottom - top - purse_high - 8.0)
	if not rail_short:
		_rail_long = rail.get_combined_minimum_size().y
	if (body_high < _rail_long) != rail_short:
		rail_short = not rail_short
		rail.add_theme_constant_override("separation", 3 if rail_short else int(RAIL_SEPARATION))
		# Written anew, the rail asks for another size: the page is laid out again.
		rail_changed.emit()
	var list_wide: float = clampf(floorf(wide * LIST_SHARE), LIST_LEAST, LIST_MOST)
	var rail_wide: float = rail.get_combined_minimum_size().x
	if bare:
		# No body to keep room for: the list is as wide as its longest name asks (English and
		# Russian names are long), as far as a tag of TAG_BESIDE leaves it.
		var room: float = right - TAG_BESIDE - GAP - (left + rail_wide + RAIL_GAP)
		list_wide = clampf(_names_ask(rail_wide), list_wide, maxf(list_wide, room))
	fit_child_in_rect(rail, Rect2(left, top, rail_wide, body_high))
	_list_rect = Rect2(left + rail_wide + RAIL_GAP, top, list_wide, body_high)
	fit_child_in_rect(list_scroll, _list_rect)
	fit_child_in_rect(empty_label, Rect2(_list_rect.position + Vector2(10, 8), Vector2(list_wide - 20.0, body_high - 16.0)))
	# The body where there is room for it beside a tag of its least width.
	var from: float = _list_rect.end.x + GAP
	var figure_wide: float = clampf(floorf(wide * FIGURE_SHARE), FIGURE_LEAST, FIGURE_MOST)
	var with_figure: bool = not bare and right - figure_wide - GAP - from >= TAG_LEAST and bottom - top >= figure.least_high()
	figure.visible = with_figure
	# Without the body, its 负重 stands at the end of the 钱袋's row.
	burden_note.visible = not with_figure and not burden_note.text.is_empty()
	var note_wide: float = burden_note.get_combined_minimum_size().x + 10.0 if burden_note.visible else 0.0
	fit_child_in_rect(purse, Rect2(left, bottom - purse_high, _list_rect.end.x - left - note_wide, purse_high))
	if burden_note.visible:
		fit_child_in_rect(burden_note, Rect2(_list_rect.end.x - note_wide + 10.0, bottom - purse_high, note_wide - 10.0, purse_high))
	var to: float = right
	if with_figure:
		fit_child_in_rect(figure, Rect2(right - figure_wide, top - 2.0, figure_wide, bottom - top + 4.0))
		to = right - figure_wide - GAP
	var tag_wide: float = clampf(to - from, 80.0, TAG_MOST)
	fit_child_in_rect(tag, Rect2(floorf((from + to - tag_wide) * 0.5), 8.0, tag_wide, high - 14.0))
	fit_child_in_rect(_over, Rect2(Vector2.ZERO, size))
	_show_opening()
	queue_redraw()


## The width at which the list's longest name and the 钱袋's line (which runs under the rail
## too, with 负重 at its end) stand whole.
func _names_ask(rail_wide: float) -> float:
	var most: float = 0.0
	for row: Node in rows.get_children():
		if row is Button and not row.is_queued_for_deletion():
			most = maxf(most, _asked(row))
	most += list_scroll.get_v_scroll_bar().get_combined_minimum_size().x
	var note: float = burden_note.get_combined_minimum_size().x + 10.0 if not burden_note.text.is_empty() else 0.0
	return ceilf(maxf(most, _asked(purse) + note - rail_wide - RAIL_GAP))


## A row's width with its whole name on one line.
static func _asked(button: Button) -> float:
	var wide: float = button.get_theme_font(&"font").get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size(&"font_size")).x
	wide += button.get_theme_stylebox(&"normal").get_minimum_size().x
	var icon_most: int = button.get_theme_constant(&"icon_max_width")
	if icon_most > 0 or button.icon != null:
		wide += float(icon_most if icon_most > 0 else button.icon.get_width()) + float(button.get_theme_constant(&"h_separation"))
	return wide + 2.0


## 负重 as the body's foot says it ("" none): shown here where the body is not.
func show_burden(said: String) -> void:
	if burden_note.text == said:
		return
	burden_note.text = said
	queue_sort()


# --- the page opening ---


func _open() -> void:
	var moving: bool = not MenuMotion.switching(self) and GameContent.catalog().pacing().feel.menu_fade_seconds > 0.0
	_opened = 0.0 if moving else 10.0
	_show_opening()
	queue_redraw()
	if moving:
		tag.swing()
	set_process(moving or _over.flying())


func finish_opening() -> void:
	_opened = 10.0
	_show_opening()
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _opened < OPEN_DONE:
		_opened += delta
		if _opened >= OPEN_DONE:
			# Open: whatever is listed from here on is there at once.
			finish_opening()
		else:
			_show_opening()
			queue_redraw()
	_over.step(delta)
	if _opened >= OPEN_DONE and not _over.flying():
		set_process(false)


func _show_opening() -> void:
	var came: float = _came(OPEN_PARTS)
	for part: Control in [rail, list_scroll, empty_label, purse, burden_note, tag, figure]:
		part.modulate.a = came
	var index: int = 0
	for row: Node in rows.get_children():
		var start: float = OPEN_PARTS.x + OPEN_ROW_STEP * float(mini(index, OPEN_ROWS_APART))
		(row as Control).modulate.a = _came(Vector2(start, start + OPEN_ROW))
		index += 1


## How far `span` (its start and end, seconds) has run since the page opened.
func _came(span: Vector2) -> float:
	return clampf((_opened - span.x) / maxf(0.001, span.y - span.x), 0.0, 1.0)


## The cloth's size as it unfolds: out, a little past, and back.
func _unfolded() -> float:
	var t: float = clampf(_opened / OPEN_CLOTH, 0.0, 1.0)
	return 1.0 + 2.70158 * pow(t - 1.0, 3.0) + 1.70158 * pow(t - 1.0, 2.0)


# --- a thing put on or taken off ---


## `texture` flies from one place on the page to another (both in the viewport's own
## coordinates); `landing` flashes when it gets there. Nothing while the page keeps still.
func fly(texture: Texture2D, from: Vector2, to: Vector2, landing: Control) -> void:
	if texture == null or not is_visible_in_tree() or GameContent.catalog().pacing().feel.menu_fade_seconds <= 0.0:
		return
	var here: Transform2D = get_global_transform().affine_inverse()
	_over.start(texture, here * from, here * to, landing)
	set_process(true)


# --- drawing ---


func _draw() -> void:
	if size.x < 60.0 or size.y < 60.0:
		return
	_draw_case()
	var written: float = _came(OPEN_PARTS)
	if list_scroll.visible or empty_label.visible:
		draw_patch(self, _list_rect.grow(6.0), written)


## A shallow wooden case with cross bars, brass fittings and lined compartments.
func _draw_case() -> void:
	var grown := _unfolded()
	draw_set_transform(size * 0.5, 0.0, Vector2(grown, grown))
	var half := size * 0.5 - Vector2(5, 5)
	var outside := Rect2(-half, half * 2.0)
	draw_rect(Rect2(outside.position + Vector2(3, 5), outside.size), Color("0b0605ba"))
	Ink.grad(self, outside, Color("9a6238"), Color("6b4027"), true)
	draw_rect(outside, UiPalette.OUTLINE, false, 2)
	draw_rect(outside.grow(-3), Color("ca985b"), false, 1)
	var inside := outside.grow(-11)
	draw_boards(self, inside)
	for sign_xy: Vector2 in [Vector2(-1,-1), Vector2(1,-1), Vector2(1,1), Vector2(-1,1)]:
		var p := half * sign_xy
		for axis: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
			var span := Vector2.ONE * 10 + axis * 28
			var strap := Rect2(p - sign_xy * span * 0.5 - span * 0.5, span)
			draw_rect(strap, Color("b37f44"))
			draw_rect(strap, UiPalette.WOOD_SIDE, false, 1)
			draw_circle(strap.get_center() - sign_xy * axis * 10, 2, UiPalette.NAIL)
		Ink.diamond(self, p - sign_xy * 6, 4, UiPalette.NAIL)
		Ink.diamond(self, p - sign_xy * 6, 2, UiPalette.GOLD)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Six boards of honey wood, lighter toward the foot (the bag's tray, the wall behind 声望's banners).
static func draw_boards(on: Control, inside: Rect2) -> void:
	Ink.grad(on, inside, UiPalette.HONEY, UiPalette.HONEY_FOOT, true)
	# Knots and grain are stable when the menu reopens and never use the game's RNG.
	var rng := RandomNumberGenerator.new()
	rng.seed = 719
	for board: int in 6:
		var start := inside.position.y + board * inside.size.y / 6.0
		if board > 0:
			on.draw_line(Vector2(inside.position.x, start), Vector2(inside.end.x, start), Color("7a4f2c90"), 2)
			on.draw_line(Vector2(inside.position.x, start + 1), Vector2(inside.end.x, start + 1), Color("f4d29a70"))
		for i: int in 26:
			var y := start + rng.randf_range(1.0, inside.size.y / 6.0)
			var x := rng.randf_range(inside.position.x, inside.end.x)
			var end := minf(inside.end.x, x + rng.randf_range(15.0, 155.0))
			on.draw_line(Vector2(x, y), Vector2(end, y), Color("fff0c830") if i % 3 == 0 else Color("6a3d1a22"))
	on.draw_rect(inside, UiPalette.WOOD_SIDE, false, 3)


## The sheets the list and the worn things lie on.
static func draw_patch(on: Control, rect: Rect2, shown: float = 1.0) -> void:
	on.draw_rect(Rect2(rect.position + Vector2(2, 4), rect.size), Color(UiPalette.WOOD_SIDE, 0.45 * shown))
	Ink.grad(on, rect, Color(UiPalette.BAG_LINING, shown), Color(UiPalette.BAG_LINING_FOOT, shown), true)
	on.draw_rect(rect, Color(UiPalette.WOOD_SIDE, shown), false, 1)
	on.draw_rect(rect.grow(-4), Color(UiPalette.BAG_EDGE, 0.8 * shown), false, 1)


## A small vermilion seal (what is in hand, what is worn): `mark` on it where the shown
## language writes it in one square character, else the plain stone.
static func draw_seal(on: Control, centre: Vector2, mark: String, half: float = 9.0) -> void:
	on.draw_rect(Rect2(centre - Vector2(half, half), Vector2(half, half) * 2.0), UiPalette.LACQUER)
	on.draw_rect(Rect2(centre - Vector2(half, half), Vector2(half * 2.0, 1)), UiPalette.WARNING)
	if one_square(mark):
		var font: Font = on.get_theme_font(&"font", &"Label")
		on.draw_string(font, centre + Vector2(-half, GameTheme.BODY_SIZE * 0.39), mark, HORIZONTAL_ALIGNMENT_CENTER, half * 2.0, GameTheme.BODY_SIZE, UiPalette.LIGHT_TEXT)
	else:
		on.draw_rect(Rect2(centre - Vector2(2, 2), Vector2(4, 4)), UiPalette.LIGHT_TEXT)


## Whether `mark` is one character of a script written in squares (汉字, かな, 한글): only
## such a mark stands on a seal or in a place of the body.
static func one_square(mark: String) -> bool:
	return mark.length() == 1 and mark.unicode_at(0) >= RankSeal.SQUARE_SCRIPTS


## What flies over the page: a thing's picture on its way, a few sparks behind it.
class Flight:
	extends Control

	var _texture: Texture2D
	var _from := Vector2.ZERO
	var _to := Vector2.ZERO
	var _landing: Control
	var _run: float = 1.0

	func _init() -> void:
		name = "Flight"
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func flying() -> bool:
		return _texture != null

	func start(texture: Texture2D, from: Vector2, to: Vector2, landing: Control) -> void:
		_texture = texture
		_from = from
		_to = to
		_landing = landing
		_run = 0.0
		queue_redraw()

	func stop() -> void:
		_texture = null
		_landing = null
		queue_redraw()

	func step(delta: float) -> void:
		if _texture == null:
			return
		_run += delta / FLIGHT
		if _run >= 1.0:
			_texture = null
			if is_instance_valid(_landing) and _landing.has_method(&"flash"):
				_landing.call(&"flash")
			_landing = null
		queue_redraw()

	func _at(run: float) -> Vector2:
		var eased: float = run * run * (3.0 - 2.0 * run)
		return _from.lerp(_to, eased) + Vector2(0, -FLIGHT_ARC * sin(run * PI))

	func _draw() -> void:
		if _texture == null:
			return
		var run: float = clampf(_run, 0.0, 1.0)
		for ghost: int in 4:
			var back: float = clampf(run - 0.04 * float(ghost + 1), 0.0, 1.0)
			draw_rect(Rect2(_at(back) - Vector2(3, 3), Vector2(6, 6)), Color(UiPalette.LANTERN, 0.5 - 0.1 * float(ghost)))
		# Large where it leaves the tag (or lands on it), small at its place on the body.
		var eased: float = run * run * (3.0 - 2.0 * run)
		var side: float = lerpf(96.0, 40.0, eased) if _landing != null else lerpf(40.0, 96.0, eased)
		draw_texture_rect(_texture, Rect2(_at(run) - Vector2(side, side) * 0.5, Vector2(side, side)), false)
