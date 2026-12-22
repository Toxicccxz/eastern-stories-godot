extends RefCounted

## The settings book and its wider binding table share the same leaves and controls.
const Ink := preload("res://ui/common/new_game_ink.gd")
const RED := UiPalette.LACQUER
const DIM := Color("765838")
const PAGE := Vector2(1280, 720)
## The pixel face's dots in a line. On a stage whose scale is not a whole step, 18 and 36 are not
## even (DECISIONS「字号与屏幕」): its texts keep the size asked for them here (`ASKED`) and
## set_text() picks the even one nearest it for the screen the stage is on.
const FACE_DOTS: float = 12.0
const ASKED := &"asked_px"
## The width a text's icon, arrow or margins take from its control.
const TAKEN := &"taken_width"


static func fit(stage: Control, safe: Rect2) -> void:
	var ratio: float = minf(safe.size.x / PAGE.x, safe.size.y / PAGE.y)
	stage.scale = Vector2.ONE * ratio
	stage.position = (safe.get_center() - PAGE * ratio * 0.5).round()
	sharpen(stage)


## The text on `stage` is made at the size it is shown at, the stage's scale included, instead of
## stretched to it. Godot hands the switch only to what is showing, so it is thrown again
## whenever a page, or a part of one, comes up.
static func sharpen(stage: CanvasItem) -> void:
	stage.oversampling_with_scale = CanvasItem.OVERSAMPLING_WITH_SCALE_DISABLED
	stage.oversampling_with_scale = CanvasItem.OVERSAMPLING_WITH_SCALE_ENABLED


static func place(item: Control, rect: Rect2) -> void:
	item.position = rect.position
	item.size = rect.size


static func layer(parent: Control, rect: Rect2, paint: Callable = Callable()) -> Control:
	var part := Control.new()
	part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(part)
	place(part, rect)
	if paint.is_valid():
		part.draw.connect(paint.bind(part))
	return part


static func lettering(label: Label, rect: Rect2, px: int, color: Color, brush: bool = false) -> void:
	var hand: bool = brush and TranslationServer.get_locale().begins_with("zh") and GameTheme.brush_hand
	label.add_theme_font_override("font", GameTheme.brush_font() if hand else GameTheme.text_font())
	label.add_theme_font_size_override("font_size", mini(px, 36) if brush and not hand else px)
	label.set_meta(ASKED, 0 if hand else label.get_theme_font_size("font_size"))
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.clip_text = true
	place(label, rect)


static func label(parent: Control, text: String, rect: Rect2, px: int, color: Color, brush: bool = false) -> Label:
	var item := Label.new()
	parent.add_child(item)
	item.text = text
	lettering(item, rect, px, color, brush)
	return item


## For names printed on a keycap, column or tab in the current language.
static func fitted(value: String, width: float, px: int) -> int:
	var font: Font = GameTheme.text_font()
	while px > 12 and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	return px


## Screen pixels to one unit of `item`: the window's scale and the stage's together.
static func grain(item: CanvasItem) -> float:
	if not item.is_inside_tree():
		return 1.0
	return (item.get_viewport().get_final_transform() * item.get_global_transform_with_canvas()).get_scale().x


## How many screen pixels a dot of a text of `px` takes, a whole number and two at least; 0 on a
## screen so small that such a text would be far larger than what was asked for.
static func _dot(px: int, per_unit: float) -> int:
	var dot: int = maxi(2, roundi(px * per_unit / FACE_DOTS))
	return dot if dot * FACE_DOTS / per_unit <= px * 1.4 else 0


## The size nearest `px` that draws a dot of the face as a whole number of screen pixels,
## `per_unit` screen pixels to a unit.
static func whole(px: int, per_unit: float) -> int:
	var dot: int = _dot(px, per_unit)
	return roundi(dot * FACE_DOTS / per_unit) if dot > 0 else px


## The largest whole() size from `px` down that `value` fits `width` at; none: fitted().
static func crisp(value: String, width: float, px: int, per_unit: float) -> int:
	for dot: int in range(_dot(px, per_unit), 1, -1):
		var size: int = roundi(dot * FACE_DOTS / per_unit)
		if GameTheme.text_font().get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= width:
			return size
	return fitted(value, width, px)


## Every text under `stage`, sized for the screen it is on: after the stage's scale, the language
## or the words change.
static func set_text(stage: Control) -> void:
	for item: Node in stage.find_children("*", "Control", true, false):
		if int(item.get_meta(ASKED, 0)) > 0:
			size_text(item as Control)


## One text: a line fits its control's width (a list's longest entry decides), a wrapped one its
## height, which it is never enlarged for.
static func size_text(item: Control) -> void:
	var px: int = item.get_meta(ASKED)
	var per_unit: float = grain(item)
	var label := item as Label
	if label != null and label.autowrap_mode != TextServer.AUTOWRAP_OFF:
		var size: int = whole(px, per_unit)
		if size > px * 1.2:
			size = px
		label.add_theme_font_size_override("font_size", size)
		while size > 12 and label.get_line_count() * label.get_line_height() > label.size.y:
			size -= 1
			label.add_theme_font_size_override("font_size", size)
		return
	var words := PackedStringArray()
	if item is OptionButton:
		for index: int in (item as OptionButton).item_count:
			words.append(item.tr((item as OptionButton).get_item_text(index)))
	else:
		words.append(item.tr(String(item.get("text"))))
	var size: int = px
	for index: int in words.size():
		var fit: int = crisp(words[index], item.size.x - float(item.get_meta(TAKEN, 0)), px, per_unit)
		size = fit if index == 0 else mini(size, fit)
	item.add_theme_font_size_override("font_size", size)


static func box(fill: Color, edge: Color, border: int = 1, margin: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(border)
	style.content_margin_left = margin
	style.content_margin_right = margin
	return style


static func rim(button: Button) -> void:
	var outline := box(Color.TRANSPARENT, RED, 2)
	outline.set_expand_margin_all(3)
	button.add_theme_stylebox_override("focus", outline)


static func button(item: Button, rect: Rect2, primary: bool = false) -> void:
	item.set_meta(TitleMenuFx.NO_ARROW, true)
	var base := RED if primary else Color("dac399")
	var edge := UiPalette.LACQUER_SIDE if primary else Color("af8d5b")
	var text := UiPalette.LIGHT_TEXT if primary else UiPalette.INK
	for state: String in ["normal", "pressed", "hover", "hover_pressed", "disabled"]:
		var style := box(base if state == "normal" else base.lightened(0.1), edge, 1, 8)
		if state == "disabled":
			style.bg_color = Color(base, 0.26)
			style.border_color = Color(edge, 0.4)
		if primary:
			style.border_width_bottom = 3
		item.add_theme_stylebox_override(state, style)
		item.add_theme_color_override("font_color" if state == "normal" else "font_" + state + "_color", Color(DIM, 0.65) if state == "disabled" else text)
	item.add_theme_color_override("font_focus_color", text)
	item.add_theme_font_size_override("font_size", GameTheme.BODY_SIZE)
	item.set_meta(ASKED, 20)
	item.set_meta(TAKEN, 20)
	item.clip_text = true
	rim(item)
	place(item, rect)


static func backdrop(c: Control) -> void:
	Ink.grad(c, Rect2(Vector2.ZERO, c.size), Color("4a3221c0"), Color("3a2415dd"), true)


static func line(c: Control, x: float, y: float, width: float, color: Color) -> void:
	c.draw_line(Vector2(x, y), Vector2(x + width, y), color)
	for end: float in [x, x + width]:
		Ink.diamond(c, Vector2(end, y), 3, color)


static func paper(c: Control, split: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 174
	var sheet := Rect2(56, 46, 1168, 622)
	for i: int in 10:
		c.draw_rect(Rect2(60, 59, 1168, 622).grow(i * 2.0), Color(0, 0, 0, 0.037))
	c.draw_rect(sheet.grow(17), Color("4a2f1c"))
	c.draw_rect(sheet.grow(15), Color("85532f"))
	c.draw_rect(sheet.grow(11), Color("c8a469"), false, 2)
	for y: int in range(37, 680, 8):
		for x: int in [45, 1233]:
			c.draw_rect(Rect2(x, y, 3, 3), Color("a9783f"))
	for i: int in 5:
		c.draw_rect(Rect2(52 + i, 50 - i, 1176 - 2 * i, 626 - i), Color("97734f"))
		c.draw_rect(Rect2(53 + i, 50 - i, 1174 - 2 * i, 624 - i), Color("d6b57c"))
	for side: int in 2:
		var left: float = 56 if side == 0 else split
		var right: float = split if side == 0 else 1224
		Ink.grad(c, Rect2(left, 46, right - left, 622), Color("f1dfbd"), Color("fcf2d6") if side == 1 else Color("e6d1aa"), true)
		c.draw_rect(Rect2(left + 13, 59, right - left - 26, 595), Color("bf9a64"), false, 1)
		for x: float in [left + 13, right - 25]:
			for y: int in [59, 642]:
				c.draw_rect(Rect2(x, y, 12, 12), Color("996e37"), false, 2)
				c.draw_rect(Rect2(x + 4, y + 4, 4, 4), Color("996e37"))
	for i: int in 5600:
		var pos := Vector2(rng.randi_range(58, 1220), rng.randi_range(47, 665))
		c.draw_rect(Rect2(pos, Vector2(rng.randi_range(1, 4), rng.randi_range(1, 2))), Color("81440e12") if i % 2 else Color("fff7e337"))
	for side: int in [-1, 1]:
		Ink.grad(c, Rect2(split, 46, side * 41, 622), Color("61391960"), Color("be875500"))
		Ink.grad(c, Rect2(640 + side * 584, 46, -side * 38, 622), Color("91512433"), Color("c69e5c00"))
	c.draw_rect(Rect2(split - 2, 46, 4, 622), Color("70492d"))
	for y: int in range(87, 662, 68):
		for x: int in [-9, 9]:
			c.draw_circle(Vector2(split + x, y), 4, Color("4b351f"))
		c.draw_line(Vector2(split - 10, y), Vector2(split + 10, y), Color("ceb789"), 4)
		c.draw_line(Vector2(split - 9, y - 1), Vector2(split + 9, y - 1), Color("fff3cb"))


static func turn(c: Control) -> void:
	Ink.grad(c, Rect2(Vector2.ZERO, c.size), Color("f8efce00"), Color("efe1c3be"))
	Ink.grad(c, Rect2(c.size.x - 20, 0, 20, c.size.y), Color("fff7d966"), Color("76502d55"))
