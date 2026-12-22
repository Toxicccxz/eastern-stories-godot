extends RefCounted

## Keep the shell's native OptionButtons, sliders and switches as the input targets.
const Art := preload("res://ui/common/settings_book_art.gd")
const Ink := Art.Ink


class SwitchKnob extends ColorRect:
	var _slide: Tween

	func move(on: bool, animate: bool = true) -> void:
		if _slide:
			_slide.kill()
		var x: float = 35.0 if on else 3.0
		if not animate:
			position.x = x
			return
		_slide = create_tween()
		_slide.tween_property(self, "position:x", x, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


static func style(item: Control, height: int) -> void:
	var row: Control = item if item is CheckButton else item.get_parent() as Control
	var rect := Rect2(0, 0, 636, height)
	row.size = rect.size
	if item is CheckButton:
		_check(item as CheckButton)
	elif item is OptionButton:
		Art.lettering(row.get_node("Caption"), Rect2(6, 0, 259, height), 24, UiPalette.INK)
		_option(item as OptionButton, height)
	else:
		Art.lettering(row.get_node("Caption"), Rect2(6, 0, 136, height), 24, UiPalette.INK)
		Art.lettering(row.get_child(2), Rect2(567, 0, 64, height), 24, Art.RED)
		Art.place(item, Rect2(146, 3, 412, height - 6))
		rail(item as HSlider)
	var wash: Control = Art.layer(row, rect, _row.bind(item))
	wash.show_behind_parent = true
	item.focus_entered.connect(wash.queue_redraw)
	item.focus_exited.connect(wash.queue_redraw)
	item.mouse_entered.connect(wash.queue_redraw)
	item.mouse_exited.connect(wash.queue_redraw)


static func _row(c: Control, item: Control) -> void:
	c.draw_line(Vector2(0, c.size.y), c.size, Color(Art.DIM, 0.26))
	if item.has_focus() or item.get_viewport().gui_get_hovered_control() == item:
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(Art.RED, 0.08))
		Ink.diamond(c, Vector2(-7, c.size.y / 2), 5, Art.RED)


static func _option(item: OptionButton, height: int) -> void:
	item.fit_to_longest_item = false
	item.clip_text = true
	item.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var base := Color("ddc79a9c")
	var edge := Color("c4a371")
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var style := Art.box(base if state == "normal" else base.lightened(0.08), edge if state == "normal" else Art.RED, 1, 12)
		style.content_margin_right = 28
		item.add_theme_stylebox_override(state, style)
		item.add_theme_color_override("font_color" if state == "normal" else "font_" + state + "_color", UiPalette.INK)
	item.add_theme_color_override("font_focus_color", UiPalette.INK)
	item.add_theme_constant_override("modulate_arrow", 1)
	item.add_theme_constant_override("arrow_margin", 10)
	item.set_meta(Art.ASKED, 24)
	item.set_meta(Art.TAKEN, 52)
	Art.rim(item)
	Art.place(item, Rect2(273, 5, 359, height - 10))
	var pop: PopupMenu = item.get_popup()
	pop.add_theme_stylebox_override("panel", Art.box(Color("f1dfbb"), edge, 2, 10))
	pop.add_theme_stylebox_override("hover", Art.box(Art.RED, Art.RED, 0, 6))
	pop.add_theme_color_override("font_color", UiPalette.INK)
	pop.add_theme_color_override("font_hover_color", UiPalette.LIGHT_TEXT)
	pop.add_theme_constant_override("v_separation", 10)
	GameTheme.list_marks(pop, Art.RED, UiPalette.LIGHT_TEXT)


static func _check(item: CheckButton) -> void:
	item.set_meta(TitleMenuFx.NO_ARROW, true)
	item.clip_text = true
	item.self_modulate.a = 0
	Art.label(item, item.text, Rect2(6, 0, 554, item.size.y), 24, UiPalette.INK)
	var plate: Control = Art.layer(item, Rect2(566, (item.size.y - 28) / 2, 64, 28), _switch.bind(item))
	var knob := SwitchKnob.new()
	knob.color = UiPalette.LIGHT_TEXT
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(knob)
	Art.place(knob, Rect2(3, 4, 24, 20))
	item.toggled.connect(knob.move)
	item.toggled.connect(func(_on: bool) -> void: plate.queue_redraw())
	# The shell also restores values without emitting toggled.
	item.visibility_changed.connect(func() -> void:
		if item.is_visible_in_tree():
			knob.move(item.button_pressed, false)
			plate.queue_redraw())


static func _switch(c: Control, item: CheckButton) -> void:
	var on: bool = item.button_pressed
	c.draw_rect(Rect2(0, 1, 62, 26), Color("5c3822") if on else Color("92846e"))
	c.draw_rect(Rect2(0, 1, 62, 26), Color("2419075e"), false, 1)
	if on:
		c.draw_polyline(PackedVector2Array([Vector2(9, 13), Vector2(15, 19), Vector2(25, 8)]), UiPalette.LIGHT_TEXT, 3)
	else:
		c.draw_line(Vector2(36, 14), Vector2(52, 14), UiPalette.LIGHT_TEXT, 3)


## The slider drawn as the book's rail and diamond; it stays the input target.
static func rail(item: HSlider) -> void:
	item.self_modulate.a = 0
	var drawn: Control = Art.layer(item, Rect2(Vector2.ZERO, item.size), _rail.bind(item))
	item.resized.connect(func() -> void: drawn.size = item.size)
	item.value_changed.connect(func(_value: float) -> void: drawn.queue_redraw())
	item.visibility_changed.connect(drawn.queue_redraw)
	item.focus_entered.connect(drawn.queue_redraw)
	item.focus_exited.connect(drawn.queue_redraw)


static func _rail(c: Control, item: HSlider) -> void:
	var y: float = floorf(c.size.y / 2)
	var width: float = c.size.x - 14
	var thumb: float = 7 + roundf(width * item.ratio)
	c.draw_rect(Rect2(7, y - 3, width, 6), Color("aa946e"))
	c.draw_rect(Rect2(7, y - 3, thumb - 7, 6), Art.RED)
	for i: int in 11:
		c.draw_rect(Rect2(7 + roundf(width * i / 10.0), y - 7, 1, 14), Color(Art.DIM, 0.6))
	Ink.diamond(c, Vector2(thumb, y), 13 if item.has_focus() else 10, Art.RED)
	Ink.diamond(c, Vector2(thumb, y), 6, UiPalette.LIGHT_TEXT)
