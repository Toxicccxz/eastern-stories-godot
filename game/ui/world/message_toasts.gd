class_name MessageToasts
extends Control

## The scene's messages at the HUD's bottom left (owner, 2026-10-06): a new one rises
## from below and pushes the older one up; with more than two the oldest drifts up and
## fades out. Each fades out the same way once it has been read for a while. The host
## suppresses them while a panel or a fight shows its own lines (dialogue stays in its
## panel); what comes then is not toasted, and every line stays in 消息. The stack keeps
## between its foot (the dialogue box lifts it) and what hangs over its column (keep_under()):
## where there is no room for all, the oldest go first and a new one waits (DECISIONS
## 「左下角的消息让开别的字」). The toasts are a fixed pool of nodes, so reflows and messages
## never add or free any.

## How many toasts show at once.
const SHOWN: int = 2
## One more than SHOWN: the one fading out while a new one rises.
const POOL: int = SHOWN + 1
const GAP: float = 8.0
## How far a toast rises as it comes in and as it fades out.
const RISE: float = 18.0
## How quickly positions and alpha follow their targets (1/s).
const EASE: float = 14.0
## Messages that come together still come in one after another.
const SPACING_SECONDS: float = 0.3
## A shown toast is read at least this long before a newer one pushes it out, and as long as its
## characters (as wide as a 汉字) take to read (DECISIONS「长话进对话框」).
const MIN_SHOWN_SECONDS: float = 1.2
const READ_SECONDS: float = 0.4
const READ_PER_CHARACTER: float = 0.1
## Waiting messages beyond this are dropped, oldest first (消息 keeps them).
const MAX_WAITING: int = 4
## How long a toast stays: a short line LINGER_MIN, longer by length up to LINGER_MAX.
const LINGER_MIN: float = 6.0
const LINGER_MAX: float = 14.0
const LINGER_PER_CHARACTER: float = 0.08
const PLAIN_TEXT: Color = SharedGameplayUI.PLAIN_LOG_COLOR
const ACCENT: Color = UiPalette.GOLD
## Dark enough for every ES2 colour a line comes in (SharedGameplayUI.ES2_COLORS).
const GROUND := Color("3e2718fc")
const GROUND_FOOT := Color("4a2e1cef")


## One message: its text and colour (`colored`: an ES2 colour, not the plain text one).
class Entry:
	extends RefCounted
	var text: String = ""
	var color: Color = PLAIN_TEXT
	var colored: bool = false


class Toast:
	extends RefCounted
	var panel: PanelContainer
	var label: Label
	var row: HBoxContainer
	var entry: Entry
	var y: float = 0.0
	var alpha: float = 0.0
	var age: float = 0.0
	## Seconds it takes to read, and seconds it stays.
	var read: float = 0.0
	var linger: float = 0.0
	var leaving: bool = false
	## Where it rises to as it fades out.
	var leave_to: float = INF


var _pool: Array[Toast] = []
## Oldest first; a leaving one stays here until it has faded.
var _shown: Array[Toast] = []
var _waiting: Array[Entry] = []
var _cooldown: float = 0.0
var _suppressed: bool = false
var _max_lines: int = 3
var _width: float = 420.0
var _latest: Entry
## How far above the foot of the area the stack stands (the dialogue box is under it).
var lift: float = 0.0
## How high in the area it may reach (keep_under()).
var ceiling: float = 0.0
## A scene has the screen (DECISIONS「过场黑边」): no time passes for the toasts and what comes
## waits, to be read once the scene is over (the host fades them meanwhile).
var held: bool = false


func _init() -> void:
	name = "MessageToasts"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index: int in POOL:
		var toast := Toast.new()
		toast.panel = PanelContainer.new()
		toast.panel.name = "Toast%d" % index
		toast.panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		toast.panel.theme = GameTheme.shared()
		toast.panel.add_theme_stylebox_override("panel", HudArt.margins(41, 7, 15, 8))
		toast.panel.draw.connect(_draw_toast.bind(toast))
		var row := HBoxContainer.new()
		toast.row = row
		row.name = "Row"
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		toast.panel.add_child(row)
		toast.label = Label.new()
		toast.label.name = "Text"
		toast.label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		toast.label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		toast.label.add_theme_font_size_override("font_size", GameTheme.text_size(16))
		# The lines come in the shown language already.
		toast.label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		toast.label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(toast.label)
		toast.panel.hide()
		add_child(toast.panel)
		_pool.append(toast)


## Where the toasts sit: `area` is the safe content rect in the parent's coordinates;
## they keep to its left edge and bottom, `width` wide, at most `max_lines` lines each.
func place(area: Rect2, width: float, max_lines: int) -> void:
	position = area.position
	size = area.size
	_max_lines = maxi(1, max_lines)
	_width = minf(width, area.size.x)
	for toast: Toast in _pool:
		toast.panel.custom_minimum_size.x = _width
		toast.panel.size.x = _width
		toast.label.max_lines_visible = _max_lines
		_fit_label(toast)
	_layout(0.0, true)


## `rects` (on the screen) hang from the top: the stack keeps below those over its own column — the
## status card, and in a small window what stands under the card (a place's name, a room's text).
func keep_under(rects: Array[Rect2]) -> void:
	var column := Rect2(global_position, Vector2(_width, size.y))
	ceiling = 0.0
	for rect: Rect2 in rects:
		if rect.has_area() and rect.intersects(column):
			ceiling = maxf(ceiling, rect.end.y - column.position.y + GAP)


## A message for the toasts; dropped while they are suppressed, unless a scene holds them (it
## waits for after the scene then, as the rest that came in it).
func push(text: String, color: Color = PLAIN_TEXT, colored: bool = false) -> void:
	if (_suppressed and not held) or text.strip_edges().is_empty():
		return
	var entry := Entry.new()
	entry.text = ShownText.of(text)
	entry.color = color
	entry.colored = colored
	_latest = entry
	_waiting.append(entry)
	while _waiting.size() > MAX_WAITING:
		_waiting.pop_front()


## While a panel or a fight shows its own lines: no toasts, and the ones showing go.
func set_suppressed(on: bool) -> void:
	if on == _suppressed:
		return
	_suppressed = on
	visible = not on
	# A scene's question (its answers in the dialogue box) takes none of what the scene gathered.
	if on and not held:
		clear()


func is_suppressed() -> bool:
	return _suppressed


func clear() -> void:
	_waiting.clear()
	for toast: Toast in _shown:
		toast.panel.hide()
	_shown.clear()
	_latest = null


## Whether messages are still to come in: one pushed now stands behind them, and goes with them if a fight or
## a panel comes first.
func has_waiting() -> bool:
	return not _waiting.is_empty()


## The newest message taken (showing or still waiting), or null.
func latest() -> Entry:
	return _latest


func latest_text() -> String:
	return "" if _latest == null else _latest.text


## The texts showing now, oldest first, without the one fading out.
func shown_texts() -> Array[String]:
	var texts: Array[String] = []
	for toast: Toast in _shown:
		if not toast.leaving:
			texts.append(toast.entry.text)
	return texts


## Where they are on the screen, the one fading out with them (empty with none).
func standing_rect() -> Rect2:
	var all := Rect2()
	if _suppressed or modulate.a <= 0.0 or not is_visible_in_tree():
		return all
	for toast: Toast in _shown:
		var rect: Rect2 = toast.panel.get_global_rect()
		all = all.merge(rect) if all.has_area() else rect
	return all


func _process(delta: float) -> void:
	# Hidden (the pause menu, the HUD put away): no time passes for them, so each is
	# still read for its full time once they show again.
	if _suppressed or held or not is_visible_in_tree():
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	for toast: Toast in _shown:
		toast.age += delta
	_make_room()
	if not _waiting.is_empty() and _cooldown <= 0.0 and _room_for_next():
		_show(_waiting.pop_front())
		_cooldown = SPACING_SECONDS
	# They go in order: only the oldest standing one fades out by time.
	var oldest: Toast = _oldest_standing()
	if oldest != null and oldest.age >= oldest.linger:
		oldest.leaving = true
	_layout(delta, false)


## The next message may come in: those it takes the place of have been read long enough, and over the
## dialogue box there is room for it at all.
func _room_for_next() -> bool:
	var toast: Toast = _idle_toast()
	if toast == null:
		# One is still fading out: in a moment.
		return false
	_dress(toast, _waiting.front())
	var height: float = _height(toast)
	if lift > 0.0 and height > _room():
		return false
	return _crowded_out(height).all(func(standing: Toast) -> bool: return standing.age >= standing.read)


## From the ceiling to the stack's foot.
func _room() -> float:
	return size.y - RISE - lift - ceiling


## The standing toasts there is no place for, newest first: past SHOWN, or not fitting under the ceiling;
## `next`: the height of one about to come in under them. The newest of all stays whatever the room,
## unless it stands on the dialogue box.
func _crowded_out(next: float = 0.0) -> Array[Toast]:
	var out: Array[Toast] = []
	var standing: int = 0
	var room: float = _room()
	if next > 0.0:
		standing = 1
		room -= next + GAP
	for index: int in range(_shown.size() - 1, -1, -1):
		var toast: Toast = _shown[index]
		if toast.leaving:
			continue
		standing += 1
		var height: float = _height(toast)
		if standing > SHOWN or (height > room and (standing > 1 or lift > 0.0)):
			out.append(toast)
		room -= height + GAP
	return out


## They go; one that has not been read yet waits to come in again.
func _make_room() -> void:
	for toast: Toast in _crowded_out():
		toast.leaving = true
		if toast.age < toast.read:
			_waiting.push_front(toast.entry)
	while _waiting.size() > MAX_WAITING:
		_waiting.pop_front()


func _oldest_standing() -> Toast:
	for toast: Toast in _shown:
		if not toast.leaving:
			return toast
	return null


func _draw_toast(toast: Toast) -> void:
	var c := toast.panel
	var h := c.size.y
	var area := Rect2(Vector2.ZERO, c.size)
	HudArt.Ink.grad(c, area, GROUND, GROUND_FOOT)
	c.draw_rect(area.grow(-1), Color("c2965d"), false)
	var colored := toast.entry != null and toast.entry.colored
	c.draw_rect(Rect2(3, 3, 28, h - 6), HudArt.RED if colored else Color("937039"))
	c.draw_string(GameTheme.brush_font(), Vector2(2, h / 2 + 8), tr("讯"), HORIZONTAL_ALIGNMENT_CENTER, 30, 21, HudArt.LIGHT)
	HudArt.Ink.diamond(c, Vector2(c.size.x - 9, h / 2), 4, toast.entry.color if colored else ACCENT)


func _show(entry: Entry) -> void:
	var toast: Toast = _idle_toast()
	if toast == null:
		return
	_dress(toast, entry)
	toast.label.add_theme_color_override("font_color", entry.color if entry.colored else PLAIN_TEXT)
	toast.panel.queue_redraw()
	toast.age = 0.0
	toast.read = maxf(MIN_SHOWN_SECONDS, READ_SECONDS + FeelDefinition.wide_characters(entry.text) * READ_PER_CHARACTER)
	toast.linger = clampf(LINGER_MIN + entry.text.length() * LINGER_PER_CHARACTER, LINGER_MIN, LINGER_MAX)
	toast.leaving = false
	toast.leave_to = INF
	toast.alpha = 0.0
	toast.panel.size.y = 0
	toast.panel.modulate.a = 0.0
	toast.panel.show()
	# It comes in from below its place (the stack rests RISE above its foot).
	toast.y = size.y - lift - _height(toast)
	_shown.append(toast)
	_make_room()


## A pooled toast not in use, or null while the last to go still fades out.
func _idle_toast() -> Toast:
	for toast: Toast in _pool:
		if not _shown.has(toast):
			return toast
	return null


func _dress(toast: Toast, entry: Entry) -> void:
	toast.entry = entry
	toast.label.text = entry.text
	_fit_label(toast)


## The label wraps at the toast's width at once, not a frame later.
func _fit_label(toast: Toast) -> void:
	var style: StyleBox = toast.panel.get_theme_stylebox("panel")
	toast.label.size = Vector2(maxf(1.0, _width - style.content_margin_left - style.content_margin_right), 0.0)


func _height(toast: Toast) -> float:
	return toast.panel.get_combined_minimum_size().y


## Stacks the standing toasts up from RISE above the bottom, newest lowest; a leaving
## one rises RISE from where it was, not past the ceiling, and fades. `snap` jumps to the targets
## (a reflow).
func _layout(delta: float, snap: bool) -> void:
	var weight: float = 1.0 if snap else 1.0 - exp(-EASE * delta)
	var bottom: float = size.y - RISE - lift
	var done: Array[Toast] = []
	for index: int in range(_shown.size() - 1, -1, -1):
		var toast: Toast = _shown[index]
		var height: float = _height(toast)
		toast.panel.size.y = height
		if toast.leaving:
			if toast.leave_to == INF:
				toast.leave_to = maxf(toast.y - RISE, minf(toast.y, ceiling))
			toast.y = lerpf(toast.y, toast.leave_to, weight)
			toast.alpha = 0.0 if snap else lerpf(toast.alpha, 0.0, weight)
		else:
			toast.leave_to = INF
			toast.y = lerpf(toast.y, bottom - height, weight)
			toast.alpha = lerpf(toast.alpha, 1.0, weight)
			bottom -= height + GAP
		# Always inside the area: the top of the stack is as far as a toast goes.
		toast.panel.position = Vector2(0.0, clampf(toast.y, 0.0, maxf(0.0, size.y - height)))
		toast.panel.modulate.a = toast.alpha
		toast.row.pivot_offset = Vector2(0, 14)
		toast.row.scale.y = lerpf(0.54, 1.0, 1.0 - pow(1.0 - minf(toast.age / 0.31, 1.0), 3.0))
		if toast.leaving and toast.alpha < 0.02:
			done.append(toast)
	for toast: Toast in done:
		toast.panel.hide()
		_shown.erase(toast)
