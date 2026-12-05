class_name DeedTrail
extends Control
## The 历练 as a road (角色页重做): one brush line from left to right, each thing done a mark on
## it — the oldest at the left, the newest at the right and the largest — and past the newest the
## line runs on in dashes: the road is not over. What ends something (a story seen through, an
## errand done, someone of note beaten, a book read through) is a small vermilion seal; where one
## has been is an ink dot; a bout won and 内力 reached are rings. A mark's words stand over and
## under the line in turn (each a StatCell: its whole line on the mouse and the keys).

const HEIGHT: float = 96.0
const STEP_MOST: float = 168.0
const PAD: float = 14.0
const SEALED: Array[String] = ["chain", "quest", "defeat", "book"]

## Oldest first: {"kind": String, "text": String}.
var deeds: Array[Dictionary] = []
var cells: Array[StatCell] = []
## The line before the oldest mark: how many more there were (a muted label), "" none.
var more: Label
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
	more.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	more.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	more.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(more)


## `lines` oldest first ({"kind", "text"}); `more_text` what stands before them ("" nothing).
func show_deeds(lines: Array[Dictionary], more_text: String) -> void:
	var signature: String = str(lines) + more_text
	if signature == _signature:
		return
	_signature = signature
	deeds = lines
	more.text = more_text
	more.visible = not more_text.is_empty()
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
		if index < deeds.size() - 1:
			cell.add_theme_color_override("font_color", UiPalette.MUTED)
		add_child(cell)
		cells.append(cell)
	_place()


## The words shown, oldest first (tests and the log's checks).
func lines() -> PackedStringArray:
	var out := PackedStringArray()
	for deed: Dictionary in deeds:
		out.append(String(deed["text"]))
	return out


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_place()


func _lead() -> float:
	return PAD + (more.get_minimum_size().x + 12.0 if more.visible else 0.0)


func _step() -> float:
	return minf(STEP_MOST, (size.x - _lead() - PAD * 2.0) / float(maxi(deeds.size(), 1)))


## Where mark `index` stands on the line.
func mark_at(index: int) -> Vector2:
	return Vector2(_lead() + _step() * (float(index) + 0.5), size.y * 0.5)


func _place() -> void:
	var step: float = _step()
	more.position = Vector2(PAD, 0)
	more.size = Vector2(more.get_minimum_size().x, size.y)
	for index: int in cells.size():
		var at: Vector2 = mark_at(index)
		var wide: float = maxf(40.0, step * 2.0 - 10.0) if cells.size() > 1 else maxf(40.0, size.x - PAD * 2.0)
		var cell: StatCell = cells[index]
		# As wide as its words, within the room it has.
		wide = minf(wide, StatCell.text_width(cell) + 6.0)
		var left: float = clampf(at.x - wide * 0.5, 0.0, maxf(0.0, size.x - wide))
		cell.size = Vector2(minf(wide, size.x), 22.0)
		cell.position = Vector2(left, at.y - 40.0 if index % 2 == 0 else at.y + 18.0)
	queue_redraw()


func _draw() -> void:
	if size.x <= 0.0:
		return
	var y: float = size.y * 0.5
	var ink := Color(UiPalette.BONE, 0.55)
	var from: float = _lead() - 6.0
	var last: float = mark_at(deeds.size() - 1).x if not deeds.is_empty() else from
	# The stroke: heavier where the brush came down, thinner as it goes.
	var x: float = from
	while x < last:
		var t: float = (x - from) / maxf(1.0, last - from)
		draw_rect(Rect2(x, y - lerpf(1.5, 1.0, t), minf(6.0, last - x), lerpf(3.0, 2.0, t)), ink)
		x += 6.0
	x = last + 10.0
	while x < size.x - PAD:
		draw_rect(Rect2(x, y - 1.0, 6.0, 2.0), Color(UiPalette.BONE, 0.22 * (1.0 - (x - last) / maxf(1.0, size.x - last))))
		x += 14.0
	for index: int in deeds.size():
		var came: float = clampf(struck * float(deeds.size()) - float(index), 0.0, 1.0)
		if came <= 0.0:
			continue
		var at: Vector2 = mark_at(index)
		var newest: bool = index == deeds.size() - 1
		_draw_mark(String(deeds[index]["kind"]), at, newest, came)
		var up: bool = index % 2 == 0
		draw_rect(Rect2(at.x - 1.0, at.y - 18.0 if up else at.y + 10.0, 2.0, 8.0), Color(UiPalette.BONE, 0.3 * came))


func _draw_mark(kind: String, at: Vector2, newest: bool, came: float) -> void:
	var half: float = (11.0 if newest else 8.0) * lerpf(1.8, 1.0, came)
	var box := Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0)
	if SEALED.has(kind):
		draw_rect(box.grow(2.0), Color(0, 0, 0, 0.4 * came))
		draw_rect(box, Color(UiPalette.LACQUER.lightened(0.12 if newest else 0.0), came))
		draw_rect(box.grow(-2.0), Color(UiPalette.BONE, 0.7 * came), false, 1.0)
		var bone := Color(UiPalette.BONE, came)
		var unit: float = half / 8.0
		match kind:
			"book":
				draw_rect(Rect2(at + Vector2(-4, -4) * unit, Vector2(8, 8) * unit), bone, false, 1.5)
				draw_line(at + Vector2(0, -4) * unit, at + Vector2(0, 4) * unit, bone, 1.5)
			"defeat":
				draw_line(at + Vector2(-4, -4) * unit, at + Vector2(4, 4) * unit, bone, 2.0)
				draw_line(at + Vector2(4, -4) * unit, at + Vector2(-4, 4) * unit, bone, 2.0)
			"quest":
				draw_polyline(PackedVector2Array([at + Vector2(-4, 0) * unit, at + Vector2(-1, 3) * unit, at + Vector2(4, -4) * unit]), bone, 2.0)
			_:
				draw_colored_polygon(PackedVector2Array([at + Vector2(0, -4) * unit, at + Vector2(4, 0) * unit, at + Vector2(0, 4) * unit, at + Vector2(-4, 0) * unit]), bone)
	elif kind == "spar" or kind == "force":
		draw_arc(at, half * 0.8, 0.0, TAU, 20, Color(UiPalette.GOLD, came), 2.0)
		if kind == "force":
			draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color(UiPalette.GOLD, came))
	else:
		draw_circle(at, half * (0.75 if kind == "region" else 0.55), Color(UiPalette.BONE, (0.95 if newest else 0.7) * came))
		if kind == "region":
			draw_circle(at, half * 0.3, Color(UiPalette.EBONY, came))
