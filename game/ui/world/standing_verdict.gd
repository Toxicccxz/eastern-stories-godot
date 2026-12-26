class_name StandingVerdict
extends Container

const Desk := preload("res://ui/common/desk_art.gd")

## The 声望 page's paper (DECISIONS「声望页」): what the chosen house thinks of the player. From
## the left: the face of whoever speaks for the house (once the player has met them; before
## that the house's crest), its name in the body type over its layer's stamp and where it is,
## then its sentences — the ones that hold now, in authored order, never a number. The paper is
## the house's kind: plain for a 门派, an official's ruled sheet for 交情, black with gold for a
## 秘密. A notch on its top edge points at the banner it speaks for.

const PAD: float = 16.0
const EDGE: float = 6.0
const SEAL: float = 34.0
const FACE_MOST: float = 256.0
const FACE_LEAST: float = 64.0
const HEAD_SHARE: float = 0.24
const HEAD_LEAST: float = 170.0
const HEAD_MOST: float = 280.0
## Under this width the sentences go under the name instead of beside it.
const ACROSS_LEAST: float = 620.0
const TITLE_SIZES: Array[int] = [GameTheme.PIXEL_SIZE, GameTheme.BODY_SIZE]
const NOTCH: float = 13.0
const WRITE_STEP: float = 0.07
const WRITE: float = 0.2

var face: TextureRect
var title: Label
var place: Label
var scroll: ScrollContainer
var lines: VBoxContainer
## Where the notch stands along the top edge (the chosen banner's middle), in this control's own x.
var point_at: float = -1.0:
	set(value):
		point_at = value
		queue_redraw()
var _house: FactionDefinition
var _member: bool = false
var _stamp := Rect2()
var _face_at := Rect2()
var _rule: float = -1.0
var _writing: Array[Tween] = []


func _init() -> void:
	name = "Verdict"
	face = TextureRect.new()
	face.name = "Face"
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_SCALE
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(face)
	title = Label.new()
	title.name = "Title"
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(title)
	place = Label.new()
	place.name = "Place"
	place.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	place.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(place)
	scroll = ScrollContainer.new()
	scroll.name = "LinesScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_to_group(PadSupport.SCROLL_GROUP)
	add_child(scroll)
	lines = VBoxContainer.new()
	lines.name = "Lines"
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.add_theme_constant_override("separation", 8)
	scroll.add_child(lines)


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_arrange()


func finish_writing() -> void:
	if _writing.is_empty():
		return
	for tween: Tween in _writing:
		if tween.is_valid():
			tween.kill()
	_writing.clear()
	for row: Control in lines.get_children():
		row.modulate.a = 1.0
	for part: Control in [face, title, place]:
		part.modulate.a = 1.0


## Puts up `house`: `sentences` what it thinks now (as authored), `picture` the face of who
## speaks for it (null: not met, or nobody), `member` whether the player is of the house.
## `moving`: the sentences write themselves in one after the other.
func show_house(house: FactionDefinition, sentences: Array[String], picture: Texture2D, member: bool, moving: bool) -> void:
	_house = house
	_member = member
	face.texture = picture
	face.visible = picture != null
	title.text = ShownText.of(tr(house.name))
	place.text = ShownText.of(tr(house.place))
	var ink: Color = _ink()
	title.add_theme_color_override("font_color", UiPalette.GOLD if _secret() else UiPalette.INK)
	place.add_theme_color_override("font_color", UiPalette.MUTED if _secret() else UiPalette.INK_SOFT)
	for child: Node in lines.get_children():
		lines.remove_child(child)
		child.queue_free()
	for index: int in sentences.size():
		var row := HBoxContainer.new()
		row.name = "Row%d" % index
		row.add_theme_constant_override("separation", 10)
		var dot := Dot.new()
		dot.colour = UiPalette.GOLD if _secret() else UiPalette.LACQUER
		row.add_child(dot)
		var label := Label.new()
		label.name = "Line"
		label.text = ShownText.of(tr(sentences[index]))
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.add_theme_color_override("font_color", ink)
		row.add_child(label)
		lines.add_child(row)
		if moving:
			row.modulate.a = 0.0
			var tween: Tween = row.create_tween()
			tween.tween_interval(0.1 + WRITE_STEP * float(mini(index, 12)))
			tween.tween_property(row, "modulate:a", 1.0, WRITE)
			_writing.append(tween)
	scroll.scroll_vertical = 0
	if moving:
		for part: Control in [face, title, place]:
			part.modulate.a = 0.0
			var tween: Tween = part.create_tween()
			tween.tween_property(part, "modulate:a", 1.0, 0.16)
			_writing.append(tween)
	else:
		for part: Control in [face, title, place]:
			part.modulate.a = 1.0
	queue_sort()
	queue_redraw()


## Every sentence on the paper, as shown.
func sentences() -> Array[String]:
	var result: Array[String] = []
	for row: Node in lines.get_children():
		if not row.is_queued_for_deletion():
			result.append((row.get_node("Line") as Label).text)
	return result


## Whether the sentences stand beside the name (a wide paper) or under it.
func across() -> bool:
	return size.x >= ACROSS_LEAST


func _secret() -> bool:
	return _house != null and _house.layer == FactionDefinition.LAYER_SECRET


func _ink() -> Color:
	return UiPalette.BONE if _secret() else UiPalette.INK


func _paper() -> Color:
	if _secret():
		return UiPalette.PAPER_SECRET
	if _house != null and _house.layer == FactionDefinition.LAYER_TIE:
		return UiPalette.PAPER_OFFICIAL
	return UiPalette.PAPER


## The face's side: the largest whole multiple of the picture that the paper's height holds.
func _face_side() -> float:
	var room: float = clampf(size.y - PAD * 2.0, FACE_LEAST, FACE_MOST)
	var scale: float = maxf(get_viewport_transform().get_scale().x, 0.01) if is_inside_tree() else 1.0
	var fitted: float = PersonPortraits.fitted(PersonPortraits.BUST_SIZE, Vector2(room, room) * scale, scale).x
	return clampf(fitted, FACE_LEAST, room)


func _arrange() -> void:
	if _house == null:
		return
	var side: float = _face_side()
	_face_at = Rect2(EDGE + PAD, PAD, side, side)
	fit_child_in_rect(face, _face_at)
	var head_x: float = _face_at.end.x + 16.0
	var beside: bool = across()
	var head_wide: float = clampf(size.x * HEAD_SHARE, HEAD_LEAST, HEAD_MOST) if beside else size.x - head_x - PAD - SEAL - 10.0
	head_wide = maxf(head_wide, 60.0)
	# The name as large as its column lets it be written on one line; else small and wrapped,
	# and at the page's own size when the wrapped name would push the column off a low paper (a
	# long name in a language of letters, in a 1280×720 window).
	var font: Font = get_theme_default_font()
	var small: int = get_theme_default_font_size()
	var sizes: Array[int] = []
	for asked: int in TITLE_SIZES:
		if asked + PAD * 2.0 <= size.y * 0.5 and font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, asked).x <= head_wide:
			sizes = [asked]
			break
	if sizes.is_empty():
		sizes = [TITLE_SIZES[-1], small]
	var word: String = tr(FactionDefinition.LAYER_TITLES[_house.layer])
	# What the column needs under it: nothing beside the sentences, a few lines of them otherwise.
	var under: float = PAD if beside else PAD + 10.0 + small * 3.0
	var head_end: float = 0.0
	title.add_theme_font_override("font", font)
	for px: int in sizes:
		title.add_theme_font_size_override("font_size", px)
		var title_high: float = title.get_minimum_size().y
		title.reset_size()
		var wanted: float = font.get_multiline_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, head_wide, px).y
		fit_child_in_rect(title, Rect2(head_x, PAD - 2.0, head_wide, maxf(title_high, wanted)))
		var y: float = PAD - 2.0 + maxf(title_high, wanted) + 6.0
		# The layer's stamp, then where the house is.
		_stamp = Rect2(head_x, y, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x + 12.0, small + 8.0)
		var place_x: float = _stamp.end.x + 10.0
		var place_wide: float = head_x + head_wide - place_x
		if font.get_string_size(place.text, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x > place_wide:
			# A long place goes under the stamp, on the column's whole width.
			place_x = head_x
			place_wide = head_wide
			y = _stamp.end.y + 4.0
		else:
			y = _stamp.position.y + 4.0
		var place_high: float = font.get_multiline_string_size(place.text, HORIZONTAL_ALIGNMENT_LEFT, place_wide, small).y
		fit_child_in_rect(place, Rect2(place_x, y, place_wide, place_high))
		head_end = maxf(_stamp.end.y, y + place_high)
		if head_end + under <= size.y:
			break
	if beside:
		_rule = head_x + head_wide + 8.0
		fit_child_in_rect(scroll, Rect2(_rule + 14.0, PAD + 2.0, size.x - (_rule + 14.0) - PAD - SEAL - 10.0, size.y - PAD * 2.0 - 2.0))
	else:
		_rule = -1.0
		var top: float = head_end + 10.0
		fit_child_in_rect(scroll, Rect2(head_x, top, size.x - head_x - PAD, maxf(20.0, size.y - top - PAD)))
	queue_redraw()


## Where the notch is drawn along the top edge (point_at kept on the paper); -1 with none.
func notch_at() -> float:
	return -1.0 if point_at < 0.0 else clampf(point_at, NOTCH + 2.0, maxf(NOTCH + 2.0, size.x - NOTCH - 2.0))


func _draw() -> void:
	if _house == null or _face_at.size.x < 8.0:
		return
	var at := Rect2(Vector2.ZERO, size)
	var paper: Color = _paper()
	var cloth: Color = Color.html(_house.banner)
	draw_rect(Rect2(at.position + Vector2(5.0, 6.0), at.size), Color(UiPalette.OUTLINE, 0.4))
	if _secret():
		draw_rect(at, paper)
	else:
		Desk.leaf(self, at, paper)
	draw_rect(Rect2(0.0, size.y - 4.0, size.x, 4.0), paper.darkened(0.18))
	if point_at >= 0.0:
		# The banner at either end of a full beam hangs past the paper's corner: the notch stays
		# on the paper, as near it as it can.
		var notch: float = notch_at()
		draw_colored_polygon(PackedVector2Array([Vector2(notch - NOTCH, 1.0), Vector2(notch, -NOTCH + 1.0), Vector2(notch + NOTCH, 1.0)]), paper)
	if _secret():
		draw_rect(at.grow(-5.0), Color(UiPalette.GOLD, 0.55), false, 1.0)
	elif _house.layer == FactionDefinition.LAYER_TIE:
		draw_rect(at.grow(-5.0), Color(UiPalette.LACQUER, 0.7), false, 1.0)
		draw_rect(at.grow(-8.0), Color(UiPalette.LACQUER, 0.7), false, 1.0)

	# The house's colour down the paper's left edge.
	draw_rect(Rect2(0.0, 0.0, EDGE, size.y), cloth)
	# The face's frame; without a face, the house's crest.
	draw_rect(_face_at.grow(5.0), Desk.BRASS, false, 1)
	draw_rect(_face_at.grow(3.0), UiPalette.OUTLINE)
	draw_rect(_face_at, cloth.darkened(0.35))
	var crest: String = tr(_house.crest, "crest")
	var brush: Font = GameTheme.brush_font()
	if face.texture == null:
		draw_circle(_face_at.get_center(), _face_at.size.x * 0.36, cloth.lightened(0.1) if not _secret() else UiPalette.CREST_NIGHT)
		_centred(brush, crest, _face_at.get_center(), GameTheme.brush_size(int(_face_at.size.x * (0.46 if crest.length() <= 1 else 0.3))), UiPalette.GOLD if _secret() else UiPalette.BONE)
	# The corner seal: the house's crest.
	var seal := Rect2(size.x - PAD - SEAL, PAD - 2.0, SEAL, SEAL)
	draw_rect(seal, UiPalette.LACQUER)
	draw_rect(seal.grow(-3.0), Color(UiPalette.BONE, 0.9), false, 1.0)
	_centred(brush, crest, seal.get_center(), GameTheme.brush_size(22 if crest.length() <= 1 else 14), UiPalette.BONE)
	# The layer's stamp: an outline, filled when the player is of the house.
	var font: Font = get_theme_default_font()
	var small: int = get_theme_default_font_size()
	var word: String = tr(FactionDefinition.LAYER_TITLES[_house.layer])
	var stamp_ink: Color = UiPalette.GOLD if _secret() else UiPalette.LACQUER
	if _member:
		draw_rect(_stamp, stamp_ink)
	else:
		draw_rect(_stamp, stamp_ink, false, 2.0)
	draw_string(font, _stamp.position + Vector2(6.0, 4.0 + font.get_ascent(small)), word, HORIZONTAL_ALIGNMENT_LEFT, -1, small, paper if _member else stamp_ink)
	if _rule > 0.0:
		var accent := UiPalette.GOLD if _secret() else cloth
		draw_line(Vector2(_rule, 18), Vector2(_rule, size.y - 18), Color(accent, 0.46))
		for y: float in [18.0, size.y - 18.0]:
			Desk.Ink.diamond(self, Vector2(_rule, y), 4.0, accent)


func _centred(font: Font, text: String, centre: Vector2, px: int, colour: Color) -> void:
	var room: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	draw_string(font, Vector2(centre.x - room.x * 0.5, centre.y - (font.get_ascent(px) + font.get_descent(px)) * 0.5 + font.get_ascent(px)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, colour)


## A sentence's mark: a small square at its first line.
class Dot:
	extends Control
	var colour := Color.WHITE

	func _init() -> void:
		custom_minimum_size = Vector2(8.0, 8.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var line: float = float(get_theme_default_font_size())
		draw_rect(Rect2(2.0, line * 0.5 - 1.0, 5.0, 5.0), colour)
