extends Node2D

## 江山武学卷. The paper and hills are recorded by the panels only when resized.
## This layer above the controls draws the rods, and the cover while they unroll.
const Ink := preload("res://ui/common/new_game_ink.gd")
const Paper := preload("res://ui/common/settings_book_art.gd")
const BRASS := Color("bf9158")
const PEN := Color("392819")
const TAN := Color("e3ca98")
const JADE := Color("28584d")
const MARGIN := 20

var _body: HBoxContainer
var _opening: Tween
var _turn: Tween
var _roll: float = 1.0


func bind_panels(body: HBoxContainer, tree: PanelContainer, card: PanelContainer, steps: PanelContainer) -> void:
	_body = body
	body.item_rect_changed.connect(queue_redraw)
	_panel(steps, 19, 8, 19, Color("523224"))
	_panel(tree, MARGIN, 14, MARGIN)
	_panel(card, MARGIN, 16, 28)
	steps.draw.connect(_banner.bind(steps))
	tree.draw.connect(_paper.bind(tree, false))
	card.draw.connect(_paper.bind(card, true))


func unroll() -> void:
	if _opening:
		_opening.kill()
	_opening = create_tween()
	_opening.tween_method(_unroll, 0.0, 1.0, 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _unroll(amount: float) -> void:
	_roll = amount
	queue_redraw()


func turn_card(scroll: ScrollContainer) -> void:
	if _turn:
		_turn.kill()
	_turn = create_tween().set_parallel()
	_turn.tween_property(scroll, "modulate:a", 1.0, 0.26).from(0.12)
	_turn.tween_property(scroll, "position:x", MARGIN, 0.34).from(MARGIN + 26).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var centre: float = _body.size.x * 0.5
	var h: float = _body.size.y
	var y: float = _body.position.y
	for side: int in [-1, 1]:
		var x: float = roundf(centre + side * (centre - 8) * _roll)
		if _roll < 1.0:
			var start: float = 0.0 if side < 0 else x
			draw_rect(Rect2(start, y, centre - (centre - 8) * _roll, h), Color(UiPalette.EBONY, minf(1.0, (1 - _roll) * 12)))
		draw_rect(Rect2(x - 7, y, 14, h), Color("69351f"))
		draw_rect(Rect2(x - 5, y, 9, h), Color("a96935"))
		draw_rect(Rect2(x - 3, y, 3, h), Color("e5b071"))
		draw_rect(Rect2(x + 2, y, 2, h), Color("89471d"))
		for end: float in [y - 2, y + h - 24]:
			draw_rect(Rect2(x - 9, end, 18, 26), Color("462a1a"))
			draw_rect(Rect2(x - 7, end + 3, 14, 20), Color("92613b"))
			for band: int in [5, 18]:
				draw_rect(Rect2(x - 9, end + band, 18, 3), Color("e2b969"))


static func _panel(panel: PanelContainer, left: int, vertical: int, right: int, fill: Color = Color.TRANSPARENT) -> void:
	var box := Paper.box(fill, Color.TRANSPARENT, 0, left)
	box.content_margin_top = vertical
	box.content_margin_bottom = vertical
	box.content_margin_right = right
	panel.add_theme_stylebox_override("panel", box)
	panel.resized.connect(panel.queue_redraw)


static func _banner(c: PanelContainer) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, c.size).grow(-2), Color("b0824a"), false, 1)
	for x: float in [7.0, c.size.x - 7]:
		Ink.diamond(c, Vector2(x, c.size.y / 2), 4, BRASS)


static func _paper(c: PanelContainer, card: bool) -> void:
	var w: float = c.size.x
	var h: float = c.size.y
	if w < 100 or h < 100:
		return
	var rect := Rect2(Vector2.ZERO, c.size)
	Ink.grad(c, rect, Color("f4e1ba") if card else Color("efdab1"), Color("f9eecf"), true)
	Ink.grad(c, Rect2(0, 0, 24, h), Color("78471c44"), Color("78471c00"))
	Ink.grad(c, Rect2(w - 22, 0, 22, h), Color("78471c00"), Color("78471c44"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 517
	for i: int in int(w * h / 90):
		c.draw_rect(Rect2(rng.randi_range(0, int(w) - 4), rng.randi_range(0, int(h) - 2), rng.randi_range(1, 4), 1), Color("804b1f18"))
	if not card:
		_hills(c, w, h)
		c.draw_rect(Rect2(0, 5, w, h - 10), Color("a97947"), false, 1)
	else:
		c.draw_rect(rect.grow(-5), Color("9f713e"), false, 1)
		c.draw_rect(Rect2(-3, 0, 5, h), Color("7b3b24"))
		c.draw_rect(Rect2(-1, 0, 1, h), Color("dcad6b"))


## The rule takes the gap below the whole heading, even when the title wraps.
static func divider(height: int) -> Control:
	var rule := Control.new()
	rule.name = "Divider"
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.custom_minimum_size.y = height
	rule.draw.connect(_rule.bind(rule))
	rule.resized.connect(rule.queue_redraw)
	return rule


static func _rule(c: Control) -> void:
	var y := floorf(c.size.y * 0.5)
	c.draw_line(Vector2(6, y), Vector2(c.size.x - 6, y), BRASS)
	for x: float in [6.0, c.size.x - 6]:
		Ink.diamond(c, Vector2(x, y), 4, UiPalette.LACQUER)


## The seal scrolls with the label so it never overlays the text below.
static func kind_label(label: Label) -> void:
	lettering(label, UiPalette.LACQUER)
	var margin := StyleBoxEmpty.new()
	margin.content_margin_right = 44
	label.custom_minimum_size.y = 32
	label.add_theme_stylebox_override("normal", margin)
	label.draw.connect(_seal.bind(label))
	label.resized.connect(label.queue_redraw)


static func _seal(label: Label) -> void:
	label.draw_set_transform(Vector2(label.size.x - 38, 3), -0.10, Vector2.ONE * 0.74)
	Ink.chop(label)
	label.draw_set_transform(Vector2.ZERO)


static func _hills(c: Control, w: float, h: float) -> void:
	var shades: Array[Color] = [Color("ccb992"), Color("a2ab90"), Color("709185"), Color("416760"), Color("294a42")]
	for y: int in range(-32, 33, 2):
		var span: float = floorf(sqrt(1090 - y * y) / 2) * 2
		c.draw_rect(Rect2(w - 129 - span, h - 132 + y, span * 2, 2), Color("c55332"))
	for j: int in 12:
		c.draw_rect(Rect2(w - 240 + j * 27 % 147, h - 147 + j * 17 % 42, 30 + j * 4, 2 + j % 3), Color("fae9cb95"))
	var noise := FastNoiseLite.new()
	noise.frequency = 0.009
	for k: int in shades.size():
		noise.seed = 63 + k * 8
		for x: int in range(10, int(w) - 3, 3):
			var strength: float = smoothstep(w * 0.39, w * 0.98, x)
			var high: float = (48 + strength * 92) * (1 - k * 0.18) * (0.89 + noise.get_noise_1d(x) * 0.55 + sin(x * 0.029 + k * 4) * 0.17)
			var top: float = h - floorf(high / 2) * 2 - 6
			c.draw_rect(Rect2(x, top, 3, h - 6 - top), shades[k])
			if k >= 2 and (x * 37 + int(top) * 13) % 29 < 5:
				for n: int in 5:
					c.draw_rect(Rect2(x - n, top - 9 + n * 2, n * 2 + 1, 2), shades[k])
		if k < 4:
			Ink.grad(c, Rect2(11, h - 90 + k * 16, w - 15, 74 - k * 16), Color("ffe9bc00"), Color("fff2d29c"), true)
	for i: int in 3:
		var bird := Vector2(w - 258 + i * 24, h - 118 + sin(i * 4.0) * 11)
		for side: int in [-1, 1]:
			for j: int in 4:
				c.draw_rect(Rect2(bird + Vector2(j * side * 2, -j), Vector2(3, 2)), Color("6e6347"))


static func heading(label: Label, px: int) -> void:
	var brush: bool = MessageGrammar.shows_chinese() and GameTheme.brush_hand
	label.add_theme_font_override("font", GameTheme.brush_font() if brush else GameTheme.text_font())
	lettering(label, PEN, px if brush else 23)


static func lettering(label: Label, color: Color = PEN, px: int = 17) -> void:
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", px)


static func button(btn: Button, fill: Color = TAN) -> void:
	for key: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		var pressed: bool = "pressed" in key
		var col: Color = UiPalette.LACQUER if btn.toggle_mode and pressed else fill
		var box := Paper.box(col.lightened(0.09) if "hover" in key else col, col.darkened(0.23), 1, 11)
		box.content_margin_top = 6
		box.content_margin_bottom = 6
		box.border_width_bottom = 3
		var ink: Color = PEN if col == TAN else UiPalette.LIGHT_TEXT
		if key == "disabled":
			ink = ink.lerp(col, 0.47)
		btn.add_theme_stylebox_override(key, box)
		btn.add_theme_color_override("font_color" if key == "normal" else "font_" + key + "_color", ink)
	btn.add_theme_color_override("font_focus_color", PEN if fill == TAN else UiPalette.LIGHT_TEXT)
	btn.add_theme_font_size_override("font_size", 19 if btn.toggle_mode else 17)
	Paper.rim(btn)


static func number(spin: SpinBox) -> void:
	var edit: LineEdit = spin.get_line_edit()
	edit.add_theme_stylebox_override("normal", Paper.box(Color("e7ce9f"), BRASS, 1, 8))
	edit.add_theme_color_override("font_color", PEN)
	edit.add_theme_font_size_override("font_size", 17)
	spin.self_modulate = Color("6b412c")


static func scroll_bar(bar: ScrollBar) -> void:
	bar.add_theme_stylebox_override("scroll", Paper.box(Color("b68b5740"), Color.TRANSPARENT, 0, 3))
	bar.add_theme_stylebox_override("grabber", Paper.box(Color("a77b47"), Color.TRANSPARENT, 0, 3))
