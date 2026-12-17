class_name QuestionSlip
extends ConfirmPrompt

## 山水问帖. Only the standalone question wears paper. The very same buttons
## can be borrowed by the interaction page or the dialogue box on the next line.
const Roll := preload("res://ui/world/martial_scroll.gd")
const Ink := preload("res://ui/common/new_game_ink.gd")
const Art := preload("res://ui/common/settings_book_art.gd")
const RED := UiPalette.LACQUER

var _head := HBoxContainer.new()
var _title := Label.new()
var _seal := Control.new()
var _answers := VBoxContainer.new()
var _answer_theme := Theme.new()
var _frame: PanelContainer
var _motion: Tween
var _rule := 0.0
var _center := 0.0


func _init() -> void:
	super()
	_head.alignment = BoxContainer.ALIGNMENT_CENTER
	_head.custom_minimum_size.y = 44
	_head.draw.connect(_rules)
	_head.hide()
	add_child(_head)
	move_child(_head, 0)
	_title.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.resized.connect(_head.queue_redraw)
	_head.add_child(_title)
	_seal.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	_seal.custom_minimum_size = Vector2(28, 28)
	_seal.size_flags_vertical = SIZE_SHRINK_CENTER
	_seal.mouse_filter = MOUSE_FILTER_IGNORE
	_seal.draw.connect(_stamp)
	_head.add_child(_seal)
	_answers.add_theme_constant_override("separation", 7)
	_answers.hide()
	add_child(_answers)
	move_child(_answers, _actions.get_index())
	_make_theme()


func unfold(frame: PanelContainer, title: String) -> void:
	_frame = frame
	_frame.draw.connect(_paper)
	_frame.modulate.a = 0
	_head.show()
	_title.text = title
	Roll.heading(_title, 37)
	_seal.visible = confirm_button.visible and confirm_button.theme_type_variation == &"DangerButton"
	_seal.modulate.a = 0
	centered = true
	add_theme_constant_override("separation", 8)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.add_theme_color_override("font_color", HudArt.FADE)
	Roll.lettering(message, Roll.PEN, 18)
	message.add_theme_constant_override("line_spacing", 6)
	message_min_height = 36 if not confirm_button.visible or detail.visible else 77
	_answers.visible = not confirm_button.visible
	for button: Button in choice_buttons:
		if button.visible:
			button.reparent(_answers, false)
			button.theme = _answer_theme
			button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			button.custom_minimum_size = Vector2(0, 41)
	_actions.set_meta(&"own_separation", true)
	_actions.add_theme_constant_override("h_separation", 18)
	for button: Button in [confirm_button, cancel_button]:
		button.custom_minimum_size = Vector2(146, 46)
	BattleSounds.cue(BattleSounds.BRUSH, 1.28, -16)
	_motion = create_tween().set_parallel()
	_motion.tween_method(_rise, 0.0, 1.0, 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_motion.tween_property(frame, "modulate:a", 1.0, 0.21)
	if _seal.visible:
		_motion.tween_property(_seal, "modulate:a", 1.0, 0.10).set_delay(0.23)
		_motion.tween_method(_press, 1.65, 1.0, 0.16).set_delay(0.23).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var delay := 0.12
	for row: Container in [_answers, _actions]:
		for button: Button in row.get_children():
			if button.visible:
				button.set_meta(TitleMenuFx.NO_ARROW, true)
				button.modulate.a = 0
				_motion.tween_property(button, "modulate:a", 1.0, 0.15).set_delay(delay)
				delay = minf(0.30, delay + 0.035)


## Keep the frame's scroll and safe area. A narrower window gives the prose
## more of the sheet and lets the two wooden buttons flow onto separate rows.
func fit(area: Rect2) -> float:
	_center = area.get_center().y
	var width := minf(area.size.x, 550 if confirm_button.visible else 494)
	var side := clampi(floori((width - 360) * 0.5), 19, 55)
	_frame.add_theme_stylebox_override("panel", HudArt.margins(side, 18, side, 24))
	# Avoid a dangling word on the second line of a short, centred warning.
	var span := width - side * 2
	var font := message.get_theme_font("font")
	var line := font.get_string_size(message.text.get_slice("\n", 0), HORIZONTAL_ALIGNMENT_LEFT, -1, message.get_theme_font_size("font_size")).x
	var inset := floori(span / 10) if line > span and line < span * 1.3 else 0
	message.add_theme_stylebox_override("normal", HudArt.margins(inset, 0, inset, 0))
	return width


## Closing must settle the answer immediately, even mid-animation. Restore
## both the shared window and the original button order before the callback.
func stop() -> void:
	_motion.kill()
	_frame.draw.disconnect(_paper)
	_frame.remove_theme_stylebox_override("panel")
	_frame.modulate.a = 1
	_frame = null
	_head.hide()
	_answers.hide()
	centered = false
	add_theme_constant_override("separation", 12)
	message.remove_theme_stylebox_override("normal")
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	detail.add_theme_color_override("font_color", DETAIL_COLOR)
	message.remove_theme_color_override("font_color")
	message.remove_theme_font_size_override("font_size")
	message.remove_theme_constant_override("line_spacing")
	message_min_height = 0
	_actions.remove_meta(&"own_separation")
	_actions.add_theme_constant_override("h_separation", 12)
	for button: Button in _answers.get_children():
		button.reparent(_actions, false)
		button.theme = null
		button.autowrap_mode = TextServer.AUTOWRAP_OFF
	for index: int in choice_buttons.size():
		_actions.move_child(choice_buttons[index], index + 1)
	for button: Button in _actions.get_children():
		button.custom_minimum_size = Vector2(120, 44)
		button.modulate.a = 1
		button.remove_meta(TitleMenuFx.NO_ARROW)


func _make_theme() -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var hot := state not in ["normal", "disabled"]
		var edge := Color("d7984d") if hot else Color("bc945967")
		var fill := RED.lightened(0.16) if state == "hover" else RED
		var box := Art.box(fill if hot else Color("d4b5765b"), edge, 1, 8)
		if state == "focus":
			box.border_color = HudArt.GOLD
		box.border_width_bottom = 2
		box.content_margin_top = 6
		box.content_margin_bottom = 6
		_answer_theme.set_stylebox(state, &"Button", box)
		var key := "font_color" if state == "normal" else "font_" + state + "_color"
		var ink := HudArt.FADE if state == "disabled" else Roll.PEN
		_answer_theme.set_color(key, &"Button", HudArt.LIGHT if hot else ink)
	_answer_theme.set_font_size(&"font_size", &"Button", GameTheme.BODY_SIZE)
	_answer_theme.set_color(&"font_outline_color", &"Button", Color.TRANSPARENT)


func _rise(amount: float) -> void:
	_frame.position.y = roundf(_center - _frame.size.y * 0.5 + 21 * (1 - amount))
	_rule = amount
	_head.queue_redraw()


func _press(amount: float) -> void:
	_seal.pivot_offset = _seal.size * 0.5
	_seal.scale = Vector2.ONE * amount
	_seal.rotation = -0.10


func _stamp() -> void:
	# TRANSLATORS: one character on a red seal marking a dangerous choice.
	HudArt.seal(_seal, Vector2.ZERO, tr("慎"), 28)


func _rules() -> void:
	var mid := _head.size * 0.5
	var gap := _title.size.x * 0.5 + (41 if _seal.visible else 23)
	var length := maxf(0, mid.x - gap - 7) * _rule
	if length < 1:
		return
	for side: int in [-1, 1]:
		var x := mid.x + side * gap
		Ink.diamond(_head, Vector2(x, mid.y), 3, RED)
		var fade := Color(Roll.BRASS, 0)
		Ink.grad(_head, Rect2(x + 6 if side == 1 else x - length - 6, mid.y, length, 1),
			Roll.BRASS if side == 1 else fade, fade if side == 1 else Roll.BRASS)


func _paper() -> void:
	var w := _frame.size.x
	var h := _frame.size.y
	if w < 40 or h < 40:
		return
	for spread: int in [3, 7, 11]:
		_frame.draw_rect(Rect2(0, 5, w, h).grow(spread), Color("170e0a3b"))
	HudArt.paper(_frame)
	var tint := Color("a2703c")
	_frame.draw_rect(Rect2(Vector2.ZERO, _frame.size).grow(-9), tint, false)
	for x: float in [14.0, w - 14]:
		for y: float in [14.0, h - 14]:
			_frame.draw_rect(Rect2(x - 5, y - 5, 10, 10), tint, false)
			Ink.diamond(_frame, Vector2(x, y), 2.5, RED)
	_hills(w, h)


func _hills(w: float, h: float) -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.018
	var layers := [Color("ccb992"), Color("a2ab90"), Color("709185"), Color("416760")]
	for k: int in layers.size():
		noise.seed = 433 + 51 * k
		var tone: Color = layers[k]
		for x: int in range(10, int(w) - 11, 2):
			var high := smoothstep(w * 0.24, w * 0.5, absf(x - w * 0.5)) * clampf((w - 300) / 165, 0.16, 1.0)
			var crest := 0.87 + noise.get_noise_1d(x) * 0.5 + sin(0.067 * x + k) * 0.12
			var y := h - 10 - roundf((5 + high * 55) * (1 - k * 0.209) * crest)
			_frame.draw_rect(Rect2(x, y, 2, h - 10 - y), tone)
			if k > 1 and high > 0.32 and (int(y) * 7 + x * 11) % 33 < 4:
				for n: int in 4:
					_frame.draw_rect(Rect2(x - n, y - 7 + n * 2, n * 2 + 1, 2), tone)
		if k < 3:
			Ink.grad(_frame, Rect2(10, h - 49 + k * 10, w - 20, 39 - k * 10), Color("ffefc700"), Color("ffefc7ac"), true)
