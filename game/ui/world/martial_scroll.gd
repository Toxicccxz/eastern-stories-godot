extends Node2D

## 江山武学卷. The paper and sword sketch are recorded by the panels only when resized.
## This layer above the controls draws the rods, and the cover while they unroll.
const Ink := preload("res://ui/common/new_game_ink.gd")
const Paper := preload("res://ui/common/settings_book_art.gd")
const BRASS := Color("bf9158")
const PEN := Color("392819")
const MARGIN := 20
## Meta on the tree's panel: how much of its foot the moves take (the sketch stands over them).
const FOOT: StringName = &"foot"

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


func unroll(instant: bool) -> void:
	if _opening:
		_opening.kill()
		_opening = null
	if instant:
		_unroll(1.0)
		return
	_opening = create_tween()
	_opening.tween_method(_unroll, 0.0, 1.0, 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _unroll(amount: float) -> void:
	_roll = amount
	queue_redraw()


func turn_card(scroll: ScrollContainer) -> void:
	# The text changes at once. One light turn covers a run of D-pad presses.
	if not scroll.is_visible_in_tree() or MenuMotion.switching(scroll):
		return
	if _turn != null and _turn.is_running():
		settle_card(scroll)
		_turn = create_tween()
		_turn.tween_interval(MenuMotion.SETTLE_SECONDS)
		return
	_turn = create_tween().set_parallel()
	_turn.tween_property(scroll, "modulate:a", 1.0, MenuMotion.SETTLE_SECONDS).from(0.84)
	_turn.tween_property(scroll, "position:x", MARGIN, MenuMotion.SETTLE_SECONDS).from(MARGIN + 8).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)


func settle_card(scroll: ScrollContainer) -> void:
	if _turn == null:
		return
	_turn.kill()
	_turn = null
	scroll.modulate.a = 1.0
	scroll.position.x = MARGIN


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
		_sword_study(c, w, h - float(c.get_meta(FOOT, 0.0)))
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


## A sword form sketched in the margin. Keep only a light watermark on short pages
## where the list of skills may reach the foot of the scroll.
static func _sword_study(c: Control, w: float, h: float) -> void:
	var ratio := minf(1.12, minf(w / 430.0, h / 400.0))
	var density := lerpf(0.09, 0.76, smoothstep(450, 600, h))
	var deep := Color("3b2517", density)
	var wash := Color("7a573a", density * 0.55)
	var silk := Color("ad3925", density)
	c.draw_set_transform(Vector2(w - 215 * ratio - 30, h - 90 * ratio - 24), 0.0, Vector2.ONE * ratio)
	# The tip of the blade carries through into a dry arc with fine split bristles.
	for strand: int in 10:
		var path := PackedVector2Array()
		for i: int in 44:
			var t := i / 43.0
			var radius := 1.0 + (strand - 5) * 0.011 * sin(PI * t)
			var a := lerpf(-2.96 + strand * 0.06, -0.41 - strand * 0.018, t)
			path.append(Vector2(cos(a) * 184, sin(a) * 105) * radius + Vector2(-8, 21 + sin(i * 1.8 + strand) * 0.6))
		c.draw_polyline(path, Color(wash, density * 0.32), 1.3 if strand < 7 else 0.7, true)
	for i: int in 22:
		var dust := Vector2(-163 + (i * 37) % 145, 48 + sin(i * 1.7) * 14)
		c.draw_line(dust, dust + Vector2(15 + i % 7 * 11, -3), wash, 1.0 + i % 3)
	# A low lunge, back foot trailing and both sleeves caught in the turn.
	_mark(c, [-24,11, 10,6, -48,48, -117,62, -128,59, -83,42], deep)
	_mark(c, [1,4, 57,10, 52,48, 71,56, 37,57, 34,29, 4,29], deep)
	_mark(c, [-10,-10, 14,1, -17,37, -61,38, -105,22, -57,22, -96,12, -41,10], wash)
	_mark(c, [-15,-7, 8,-13, 42,25, 23,36, -3,19, -36,32, -74,19, -44,17], deep)
	_mark(c, [-5,-30, -39,-19, -80,-31, -61,-9, -77,-3, -35,2, 4,-12], deep)
	_mark(c, [-14,-22, 6,-38, 37,-32, 19,-10, 8,7, -16,1], deep)
	_mark(c, [20,-34, 58,-24, 95,-27, 90,-19, 67,-15, 49,2, 32,-8], deep)
	_mark(c, [-14,-20, -6,-26, 0,-7, 17,-18, 9,-4, -8,-1], Color("eed9ad", density * 0.7))
	c.draw_circle(Vector2(19,-45), 10, deep)
	c.draw_circle(Vector2(11,-55), 5, deep)
	_mark(c, [25,-49, 31,-42, 27,-42, 26,-37, 19,-38], deep)
	_mark(c, [12,-47, -5,-42, -43,-55, -21,-43, -54,-46, -14,-36, 5,-39], wash)
	_mark(c, [15,-37, -7,-34, -36,-44, -69,-39, -47,-40, -21,-32, -3,-31], silk)
	_mark(c, [-15,-4, 15,-8, 14,-4, -22,3, -54,2], silk)
	c.draw_line(Vector2(82,-22), Vector2(113,-26), deep, 4)
	c.draw_line(Vector2(101,-34), Vector2(104,-16), deep, 4)
	_mark(c, [104,-28, 206,-38, 194,-34, 104,-24], deep)
	c.draw_line(Vector2(86,-21), Vector2(65,-4), silk, 2)
	c.draw_line(Vector2(65,-4), Vector2(40,4), silk, 3)
	c.draw_set_transform(Vector2.ZERO)


static func _mark(c: Control, coords: Array[int], tint: Color) -> void:
	var points := PackedVector2Array()
	for i: int in range(0, coords.size(), 2):
		points.append(Vector2(coords[i], coords[i + 1]))
	c.draw_colored_polygon(points, tint)


static func heading(label: Label, px: int) -> void:
	var brush: bool = MessageGrammar.shows_chinese() and GameTheme.brush_hand
	label.add_theme_font_override("font", GameTheme.brush_font() if brush else GameTheme.text_font())
	lettering(label, PEN, px if brush else GameTheme.BODY_SIZE)


static func lettering(label: Label, color: Color = PEN, px: int = GameTheme.BODY_SIZE) -> void:
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", px)


static func button(btn: Button, role: BrushLook.Role = BrushLook.Role.SIDE) -> void:
	if btn is OptionButton:
		BrushLook.dress_list(btn, true, Vector4(11, 6, 30, 7))
	else:
		BrushLook.dress(btn, BrushLook.Role.TOGGLE if btn.toggle_mode else role, true, Vector4(11, 6, 11, 7))
	btn.add_theme_font_size_override("font_size", GameTheme.BODY_SIZE)


static func number(spin: SpinBox) -> void:
	var edit: LineEdit = spin.get_line_edit()
	edit.add_theme_stylebox_override("normal", Paper.box(Color("e7ce9f"), BRASS, 1, 8))
	edit.add_theme_color_override("font_color", PEN)
	edit.add_theme_font_size_override("font_size", GameTheme.BODY_SIZE)
	GameTheme.spin_colours(spin, PEN, UiPalette.LACQUER, Color(PEN, 0.4))


static func scroll_bar(bar: ScrollBar) -> void:
	bar.add_theme_stylebox_override("scroll", Paper.box(Color("b68b5740"), Color.TRANSPARENT, 0, 3))
	bar.add_theme_stylebox_override("grabber", Paper.box(Color("a77b47"), Color.TRANSPARENT, 0, 3))
