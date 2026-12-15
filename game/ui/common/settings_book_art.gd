extends RefCounted

## The settings book and its wider binding table share the same leaves and controls.
const Ink := preload("res://ui/common/new_game_ink.gd")
const RED := UiPalette.LACQUER
const DIM := Color("765838")
const PAGE := Vector2(1280, 720)


static func fit(stage: Control, safe: Rect2) -> void:
	var ratio: float = minf(safe.size.x / PAGE.x, safe.size.y / PAGE.y)
	stage.scale = Vector2.ONE * ratio
	stage.position = (safe.get_center() - PAGE * ratio * 0.5).round()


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
	item.add_theme_font_size_override("font_size", 20)
	item.clip_text = true
	rim(item)
	place(item, rect)


static func backdrop(c: Control) -> void:
	Ink.grad(c, Rect2(Vector2.ZERO, c.size), Color("201e1cce"), Color("201209ee"), true)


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
	c.draw_rect(sheet.grow(17), Color("241b13"))
	c.draw_rect(sheet.grow(15), Color("2a4948"))
	c.draw_rect(sheet.grow(11), Color("c8a469"), false, 2)
	for y: int in range(37, 680, 8):
		for x: int in [45, 1233]:
			c.draw_rect(Rect2(x, y, 3, 3), Color("537575"))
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


static func landscape(c: Control) -> void:
	var shades: Array[Color] = [Color("b6ad8b"), Color("7e8c80"), Color("4d6c63"), Color("2a4541")]
	for y: int in range(-36, 37, 2):
		var half: float = floorf(sqrt(37 * 37 - y * y) / 2) * 2
		c.draw_rect(Rect2(276 - half, 58 + y, half * 2, 2), Color("b6462a"))
	var noise := FastNoiseLite.new()
	noise.frequency = 0.009
	for k: int in 4:
		noise.seed = 119 + 5 * k
		for x: int in range(0, 389, 3):
			var peak: float = noise.get_noise_1d(x) * 0.23 + sin(x * 0.029 + k * 4) * 0.12
			var top: float = floorf(201 * (0.48 + k * 0.145 + peak) / 2) * 2
			c.draw_rect(Rect2(x, top, 3, maxf(0, 201 - top)), shades[k])
			if k == 2 and x % 9 == 0:
				for n: int in 5:
					c.draw_rect(Rect2(x - n, top - 10 + n * 2, n * 2 + 1, 2), shades[k])
		if k < 3:
			Ink.grad(c, Rect2(0, 201 * (0.45 + k * 0.145), 389, 52), Color("ffffff00"), Color("f8eac7bd"), true)
	c.draw_set_transform(Vector2(124, 128), 0, Vector2.ONE * 2)
	c.draw_rect(Rect2(-1, -31, 2, 32), shades[3])
	for k: int in 3:
		var edge: int = 8 + k * 2
		var y: int = -23 + k * 8
		for j: int in 5:
			var width: float = 2 + floorf((edge - 2) * j / 4.0)
			c.draw_rect(Rect2(-width, y + j, width * 2, 1), shades[3])
		c.draw_rect(Rect2(-edge - 2, y + 3, 2, 2), shades[3])
		c.draw_rect(Rect2(edge, y + 3, 2, 2), shades[3])
		c.draw_rect(Rect2(-edge + 4, y + 4, edge * 2 - 8, 5 if k < 2 else 18), shades[3])
		for x: int in [-3, 1]:
			c.draw_rect(Rect2(x, y + 5, 2, 2), UiPalette.LANTERN)
	c.draw_set_transform(Vector2.ZERO)


static func turn(c: Control) -> void:
	Ink.grad(c, Rect2(Vector2.ZERO, c.size), Color("f8efce00"), Color("efe1c3be"))
	Ink.grad(c, Rect2(c.size.x - 20, 0, 20, c.size.y), Color("fff7d966"), Color("76502d55"))
