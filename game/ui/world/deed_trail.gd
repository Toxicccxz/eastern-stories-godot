class_name DeedTrail
extends Control
## The 历练 as a road (角色页重做): one brush line from left to right, each thing done a mark on
## it — the oldest at the left, the newest at the right and the largest — and past the newest the
## line runs on in dashes: the road is not over. What ends something (a story seen through, an
## errand done, someone of note beaten, a book read through) is a small vermilion seal; where one
## has been is an ink dot; a bout won and 内力 reached are rings. A mark's words stand over and
## under the line in turn (each a StatCell: its whole line on the mouse and the keys). The road
## shows as many of the newest marks as its width has room for with their words whole; the rest
## is a count before them.

const HEIGHT: float = 84.0
const STEP_MOST: float = 168.0
## The least room a mark takes: under it the road shows fewer of them.
const STEP_LEAST: float = 104.0
const PAD: float = 6.0
## The least gap between two lines of words in one row.
const LABEL_GAP: float = 10.0
const SEALED: Array[String] = ["chain", "quest", "defeat", "book"]
const Folio := preload("res://ui/world/character_folio.gd")

## Oldest first: {"kind": String, "text": String}.
var deeds: Array[Dictionary] = []
var cells: Array[StatCell] = []
## The line before the oldest mark: how many more there were (a muted label), "" none.
var more: Label
## The road's name at its head (the page's heading), null none.
var heading: Label
## Every reward given, the marks on the road among them.
var total: int = 0
## How many of `deeds` (the newest) the road's width shows.
var shown: int = 0
## How far the marks have been struck as the page opens (0..1, oldest first).
var struck: float = 1.0:
	set(value):
		if not is_equal_approx(struck, value):
			struck = value
			queue_redraw()
var _signature: String = "-"


func _init() -> void:
	name = "DeedTrail"
	custom_minimum_size.y = HEIGHT
	more = Label.new()
	more.name = "More"
	more.theme_type_variation = &"MutedLabel"
	more.add_theme_color_override("font_color", UiPalette.INK_SOFT)
	more.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	more.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	more.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(more)


## The page's heading stands at the road's head.
func set_heading(label: Label) -> void:
	heading = label
	heading.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(heading)


## `lines` oldest first ({"kind", "text"}); `all_given` every reward given (the ones not on the
## road are counted before it).
func show_deeds(lines: Array[Dictionary], all_given: int) -> void:
	var signature: String = "%s|%d|%s" % [lines, all_given, TranslationServer.get_locale()]
	if signature == _signature:
		return
	_signature = signature
	deeds = lines
	total = all_given
	for cell: StatCell in cells:
		remove_child(cell)
		cell.queue_free()
	cells.clear()
	for index: int in deeds.size():
		var cell := StatCell.new("Deed%d" % index)
		cell.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
		cell.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cell.clip_text = true
		cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.show_stat(String(deeds[index]["text"]), String(deeds[index]["text"]))
		cell.add_theme_color_override("font_color", HudArt.PEN if index < deeds.size() - 1 else HudArt.RED)
		cell.draw.connect(Folio.focus.bind(cell))
		add_child(cell)
		cells.append(cell)
	_place()


## The words shown, oldest first (tests and the log's checks).
func lines() -> PackedStringArray:
	var out := PackedStringArray()
	for index: int in range(deeds.size() - shown, deeds.size()):
		out.append(String(deeds[index]["text"]))
	return out


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_place()


func _lead() -> float:
	return PAD + (heading.get_minimum_size().x + 14.0 if heading != null else 0.0) + (more.get_minimum_size().x + 12.0 if more.visible else 0.0)


func _step() -> float:
	return minf(maxf(STEP_MOST, _asked_step()), (size.x - _lead() - PAD * 2.0) / float(maxi(shown, 1)))


## The step at which the longest words among the marks shown stand whole: the words of a row
## are two marks apart.
func _asked_step() -> float:
	var most: float = 0.0
	for index: int in range(maxi(0, cells.size() - shown), cells.size()):
		most = maxf(most, StatCell.text_width(cells[index]) + 6.0 + LABEL_GAP)
	return ceilf(most * 0.5)


## Where mark `index` (of `deeds`) stands on the line.
func mark_at(index: int) -> Vector2:
	return Vector2(_lead() + _step() * (float(index - (deeds.size() - shown)) + 0.5), size.y * 0.5)


## As many of the newest marks as the width has room for; the count before them says the rest.
func _fit() -> void:
	shown = deeds.size()
	if size.x <= 0.0:
		# Not laid out yet (a page never shown): every mark.
		more.text = ""
		more.visible = false
		return
	# The count takes room from the marks, and fewer marks make the count longer: until it settles.
	# A mark takes the room its words ask (a long language shows fewer marks, each with its
	# whole line, not more of them cut short); the oldest goes first, one at a time, as it may
	# be the one with the longest words.
	for attempt: int in deeds.size() + 4:
		_count_rest()
		var fits: int = clampi(int((size.x - _lead() - PAD * 2.0) / STEP_LEAST), 1, maxi(deeds.size(), 1))
		if fits < shown:
			shown = fits
		elif shown > 1 and not _words_whole():
			shown -= 1
		else:
			break
	_count_rest()


## Whether the words of every mark shown stand whole: each no wider than two marks are apart
## (the words of a row stand over every other mark), and a row's words side by side on the road.
func _words_whole() -> bool:
	if _asked_step() * float(shown) > size.x - _lead() - PAD * 2.0:
		return false
	var room: float = size.x - maxf(0.0, _lead() - 8.0)
	for row: int in 2:
		var asked: float = -LABEL_GAP
		for index: int in range(cells.size() - shown + row, cells.size(), 2):
			asked += StatCell.text_width(cells[index]) + 6.0 + LABEL_GAP
		if asked > room:
			return false
	return true


func _count_rest() -> void:
	var hidden: int = total - shown
	# TRANSLATORS: the character sheet's 历练 block: {count} more rewards than the lines shown.
	more.text = tr("……还有 {count} 项").format({"count": hidden}) if hidden > 0 else ""
	more.visible = hidden > 0


func _place() -> void:
	_fit()
	var step: float = _step()
	var x: float = PAD
	if heading != null:
		heading.position = Vector2(x, 0)
		heading.size = Vector2(heading.get_minimum_size().x, size.y)
		x += heading.size.x + 14.0
	more.position = Vector2(x, 0)
	more.size = Vector2(more.get_minimum_size().x, size.y)
	var first: int = deeds.size() - shown
	for index: int in first:
		cells[index].visible = false
	# The words stand over and under the line in turn; in each of the two rows a line of words
	# is as wide as its words where the row has the room, centred on its mark, pushed along
	# where the one before it or the road's end is in its way.
	var from: float = maxf(0.0, _lead() - 8.0)
	for row: int in 2:
		var members: Array[int] = []
		for index: int in range(first, cells.size()):
			if (index - first) % 2 == row:
				members.append(index)
		if members.is_empty():
			continue
		# A row's words stand side by side as wide as each is where the row holds them (a long
		# line beside short ones keeps its whole width); an equal share each where it does not.
		var room: float = size.x - from - LABEL_GAP * float(members.size() - 1)
		var asked: float = 0.0
		for index: int in members:
			asked += minf(maxf(40.0, step * 2.0 - LABEL_GAP), StatCell.text_width(cells[index]) + 6.0)
		var most: float = room if asked <= room else maxf(40.0, room / float(members.size()))
		var lefts: Array[float] = []
		var widths: Array[float] = []
		var free: float = from
		for index: int in members:
			var wide: float = minf(minf(most, maxf(40.0, step * 2.0 - LABEL_GAP)), StatCell.text_width(cells[index]) + 6.0)
			var left: float = maxf(mark_at(index).x - wide * 0.5, free)
			lefts.append(left)
			widths.append(wide)
			free = left + wide + LABEL_GAP
		var limit: float = size.x
		for at: int in range(members.size() - 1, -1, -1):
			lefts[at] = maxf(from, minf(lefts[at], limit - widths[at]))
			limit = lefts[at] - LABEL_GAP
		for at: int in members.size():
			var cell: StatCell = cells[members[at]]
			cell.visible = true
			cell.size = Vector2(widths[at], 22.0)
			cell.position = Vector2(roundf(lefts[at]), size.y * 0.5 - 38.0 if row == 0 else size.y * 0.5 + 14.0)
	_link(first)
	queue_redraw()


## The D-pad follows the road (DECISIONS「手柄焦点区」): ←/→ the mark before and after (the ends
## stop), ↑/↓ the nearest of the other row; the rest is the page's.
func _link(first: int) -> void:
	for index: int in range(first, cells.size()):
		var cell: StatCell = cells[index]
		var before: StatCell = cells[index - 1] if index > first else cell
		var after: StatCell = cells[index + 1] if index + 1 < cells.size() else cell
		cell.focus_neighbor_left = cell.get_path_to(before)
		cell.focus_neighbor_right = cell.get_path_to(after)
		var across: StatCell = _nearest_across(index, first)
		var over: bool = (index - first) % 2 == 0
		cell.focus_neighbor_top = NodePath() if over or across == null else cell.get_path_to(across)
		cell.focus_neighbor_bottom = NodePath() if not over or across == null else cell.get_path_to(across)


## The shown mark of the other row whose words stand nearest above or below `index`'s, or null.
func _nearest_across(index: int, first: int) -> StatCell:
	var centre: float = cells[index].position.x + cells[index].size.x * 0.5
	var nearest: StatCell = null
	for other: int in range(first, cells.size()):
		if (other - first) % 2 == (index - first) % 2:
			continue
		var cell: StatCell = cells[other]
		if nearest == null or absf(cell.position.x + cell.size.x * 0.5 - centre) < absf(nearest.position.x + nearest.size.x * 0.5 - centre):
			nearest = cell
	return nearest


func _draw() -> void:
	if size.x <= 0.0:
		return
	var y: float = size.y * 0.5
	var ink := Color(HudArt.JADE, 0.7)
	var from: float = _lead() - 6.0
	var first: int = deeds.size() - shown
	var last: float = mark_at(deeds.size() - 1).x if not deeds.is_empty() else from
	# The stroke: heavier where the brush came down, thinner as it goes.
	var x: float = from
	while x < last:
		var t: float = (x - from) / maxf(1.0, last - from)
		draw_rect(Rect2(x, y - lerpf(1.5, 1.0, t), minf(6.0, last - x), lerpf(3.0, 2.0, t)), ink)
		x += 6.0
	x = last + 14.0
	while x < size.x - PAD:
		draw_rect(Rect2(x, y - 1.0, 6.0, 2.0), Color(HudArt.JADE, 0.55 * (1.0 - (x - last) / maxf(1.0, size.x - last))))
		x += 14.0
	for index: int in range(first, deeds.size()):
		var came: float = clampf(struck * float(shown) - float(index - first), 0.0, 1.0)
		if came <= 0.0:
			continue
		var at: Vector2 = mark_at(index)
		var newest: bool = index == deeds.size() - 1
		_draw_mark(String(deeds[index]["kind"]), at, newest, came)
		var up: bool = (index - first) % 2 == 0
		draw_rect(Rect2(at.x - 1.0, at.y - 16.0 if up else at.y + 10.0, 2.0, 6.0), Color(HudArt.JADE, 0.5 * came))


func _draw_mark(kind: String, at: Vector2, newest: bool, came: float) -> void:
	var half: float = (11.0 if newest else 8.0) * lerpf(1.8, 1.0, came)
	if SEALED.has(kind):
		draw_seal(self, kind, at, half, came, newest)
	elif kind == "spar" or kind == "force":
		draw_circle(at, half * 0.8, Color(HudArt.PAPER, came))
		draw_arc(at, half * 0.8, 0.0, TAU, 20, Color(HudArt.RED if newest else HudArt.JADE, came), 2.0)
		if kind == "force":
			draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color(HudArt.RED, came))
	else:
		draw_circle(at, half * (0.75 if kind == "region" else 0.55), Color(HudArt.RED if newest else HudArt.JADE, came))
		if kind == "region":
			draw_circle(at, half * 0.3, Color(HudArt.PAPER, came))


## A small vermilion seal for what ended something, its sign cut in it (a diamond a story seen
## through, a tick an errand done, a cross someone beaten, a book a book read through): the
## road's own marks, and the ones struck on the 角色 page's scroll.
static func draw_seal(on: CanvasItem, kind: String, at: Vector2, half: float, alpha: float, bright: bool = false) -> void:
	var box := Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0)
	on.draw_rect(box.grow(2.0), Color(0, 0, 0, 0.4 * alpha))
	on.draw_rect(box, Color(UiPalette.LACQUER.lightened(0.12 if bright else 0.0), alpha))
	on.draw_rect(box.grow(-2.0), Color(UiPalette.BONE, 0.7 * alpha), false, 1.0)
	var bone := Color(UiPalette.BONE, alpha)
	var unit: float = half / 8.0
	match kind:
		"book":
			on.draw_rect(Rect2(at + Vector2(-4, -4) * unit, Vector2(8, 8) * unit), bone, false, 1.5)
			on.draw_line(at + Vector2(0, -4) * unit, at + Vector2(0, 4) * unit, bone, 1.5)
		"defeat":
			on.draw_line(at + Vector2(-4, -4) * unit, at + Vector2(4, 4) * unit, bone, 2.0)
			on.draw_line(at + Vector2(4, -4) * unit, at + Vector2(-4, 4) * unit, bone, 2.0)
		"quest":
			on.draw_polyline(PackedVector2Array([at + Vector2(-4, 0) * unit, at + Vector2(-1, 3) * unit, at + Vector2(4, -4) * unit]), bone, 2.0)
		_:
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -4) * unit, at + Vector2(4, 0) * unit, at + Vector2(0, 4) * unit, at + Vector2(-4, 0) * unit]), bone)
