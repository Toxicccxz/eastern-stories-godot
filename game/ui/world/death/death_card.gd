extends Control
## The river at 鬼门关. Keep the text and the live buttons on the UI pixel grid.
## Only the painting scales with the viewport. Keys and pad can act immediately.

const Scene := preload("res://ui/world/death/death_scene.gd")
const Art := preload("res://ui/common/settings_book_art.gd")
const Ink := preload("res://ui/common/new_game_ink.gd")
const Book := preload("res://ui/world/quest_book_art.gd")
const GOLD := Color("f6c988")
const IVORY := Color("f3ead7")
const MUTED := Color("a1becb")
const WARNING := Color("ffa582")
const BUTTON_HEIGHT := 50.0
const ACTION_DELAY := 2.38


class Report:
	var stats: Dictionary[String, String] = {}
	var skills: PackedStringArray = []
	var disabled: String
	var place: String
	var belongings: String
	var warning: String
	var waits: String

	func has_losses() -> bool:
		return not stats.is_empty() or not skills.is_empty() or not disabled.is_empty()

	func text() -> String:
		var lines := PackedStringArray([TranslationServer.translate("你死了。")])
		for key: String in stats:
			lines.append(key + " " + stats[key])
		lines.append_array(skills)
		for line: String in [disabled, place, belongings, warning, waits]:
			if not line.is_empty():
				lines.append(line)
		return "\n".join(lines)


var proceed := Button.new()
var autosave := Button.new()
var scroll := ScrollContainer.new()
var _scene := Scene.new()
var _actions := Control.new()
var _columns := GridContainer.new()
var summary: String
var _compact: bool


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_scene)
	_scene.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	scroll.name = "DeathScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_to_group(PadSupport.SCROLL_GROUP)
	add_child(scroll)
	_columns.size_flags_horizontal = SIZE_EXPAND_FILL
	_columns.size_flags_vertical = SIZE_SHRINK_CENTER
	_columns.add_theme_constant_override("v_separation", 14)
	var middle := VBoxContainer.new()
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.size_flags_vertical = SIZE_EXPAND_FILL
	middle.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(middle)
	middle.add_child(_columns)
	add_child(_actions)
	_actions.draw.connect(_focus_marks)
	proceed.name = "Continue"
	# TRANSLATORS: accept death and go on to 阴间, instead of reloading an autosave.
	proceed.text = "前往阴间"
	autosave.name = "ToAutosave"
	autosave.text = "回到上次自动存档"
	for button: Button in [proceed, autosave]:
		_actions.add_child(button)
		# Do not let a click on the fading map pick a still invisible destination.
		button.mouse_filter = MOUSE_FILTER_IGNORE
		button.focus_entered.connect(_focus.bind(button))
		button.focus_exited.connect(_actions.queue_redraw)
	resized.connect(_layout)
	var tween := create_tween().set_parallel()
	for part: Control in [scroll, _actions]:
		part.modulate.a = 0
		tween.tween_property(part, "modulate:a", 1.0, 0.7).set_delay(ACTION_DELAY if part == _actions else 1.98).set_trans(Tween.TRANS_SINE)
	for button: Button in [proceed, autosave]:
		tween.tween_callback(button.set_mouse_filter.bind(MOUSE_FILTER_STOP)).set_delay(ACTION_DELAY + 0.22)
	_sound("res://assets/audio/ambience/wind_howl.ogg", AudioBuses.AMBIENCE, -16, .75)
	_sound("res://assets/audio/streets/temple_bell.wav", AudioBuses.EFFECTS, -10, .56)


func _sound(path: String, bus: StringName, level: float, pitch: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var sound := AudioStreamPlayer.new()
	sound.stream = load(path) as AudioStream
	sound.bus = bus
	sound.volume_db = level
	sound.pitch_scale = pitch
	add_child(sound)
	sound.play()


func _focus(button: Button) -> void:
	_scene.light_gate(button == proceed)
	_actions.queue_redraw()


func _focus_marks() -> void:
	for button: Button in [proceed, autosave]:
		if button.has_focus():
			var bounds := button.get_rect()
			for i: int in range(7, 0, -1):
				_actions.draw_rect(bounds.grow(i), Color("efa856", .022))
			for side: int in [-1, 1]:
				var point := (bounds.get_center() + Vector2(side * (bounds.size.x * .5 + 8), -2)).round()
				Ink.diamond(_actions, point, 5, Color("edb85c"))
				Ink.diamond(_actions, point, 2, Color("fff4c5"))


func _column(parent: Container, gap: int) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = SIZE_EXPAND_FILL
	box.size_flags_vertical = SIZE_SHRINK_CENTER
	box.add_theme_constant_override("separation", gap)
	parent.add_child(box)
	return box


func _line(parent: Container, value: String, tint: Color) -> Label:
	if value.is_empty():
		return null
	var line := Label.new()
	line.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	line.text = value
	line.add_theme_color_override("font_color", tint)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.size_flags_horizontal = SIZE_EXPAND_FILL
	parent.add_child(line)
	return line


func _losses(report: Report) -> void:
	var left := _column(_columns, 5)
	if not report.stats.is_empty():
		var stats := GridContainer.new()
		stats.columns = report.stats.size()
		stats.add_theme_constant_override("v_separation", 6)
		left.add_child(stats)
		for title: String in report.stats:
			_line(stats, title, MUTED)
		for value: String in report.stats.values():
			_line(stats, value, GOLD)
		var rule := HSeparator.new()
		rule.add_theme_constant_override("separation", 9)
		var brass := StyleBoxLine.new()
		brass.color = Color(GOLD, 0.38)
		rule.add_theme_stylebox_override("separator", brass)
		left.add_child(rule)
	for skill: String in report.skills:
		_line(left, skill, IVORY)
	_line(left, report.disabled, MUTED)


func _items(report: Report) -> void:
	var right := _column(_columns, 12)
	if not report.place.is_empty():
		var row := MarginContainer.new()
		row.add_theme_constant_override("margin_left", 24)
		right.add_child(row)
		var name_label := _line(row, report.place, GOLD)
		name_label.draw.connect(_pin.bind(name_label))
	_line(right, report.belongings, IVORY)
	_line(right, report.warning, WARNING)
	_line(right, report.waits, MUTED)


func _pin(label: Label) -> void:
	var font := label.get_theme_font(&"font")
	var width := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size(&"font_size")).x
	var start := maxf(0, (label.size.x - width) * 0.5)
	Book.pin(label, Vector2(start - 15, label.get_line_height(0) * 0.5), GOLD)


func fill(report: Report) -> void:
	var updated := report.text()
	if summary == updated:
		return
	summary = updated
	accessibility_name = summary
	for child: Node in _columns.get_children():
		_columns.remove_child(child)
		child.queue_free()
	if report.has_losses():
		_losses(report)
	if not report.belongings.is_empty():
		_items(report)
	_compact = not report.has_losses() and report.place.is_empty()
	scroll.scroll_vertical = 0
	_layout()


func _layout() -> void:
	var margin := minf(128, floorf(size.x * .116))
	var width := minf(1060, size.x - margin * 2)
	_columns.columns = 2 if width >= 690 and _columns.get_child_count() == 2 else 1
	_columns.add_theme_constant_override("h_separation", roundi(width * .092))
	var available := size.x - 40
	var wide := 0.0
	for button: Button in [proceed, autosave]:
		button.clip_text = false
		if button.visible:
			wide = maxf(wide, button.get_combined_minimum_size().x)
	var stacked := autosave.visible and available < maxf(wide, 200) * 2 + 28
	var paired := autosave.visible and not stacked
	var button_width := floorf(minf(maxf(250, wide), (available - 28) * .5 if paired else available))
	var row_width := button_width * 2 + 28 if paired else button_width
	var height := BUTTON_HEIGHT * 2 + 8 if stacked else BUTTON_HEIGHT
	var top := floorf(minf(size.y, size.x * 9.0 / 16.0) * .47)
	var bottom := size.y - height - floorf(size.y * (.19 if _compact and not stacked else .08))
	top = minf(top, bottom - 72)
	Art.place(scroll, Rect2(floorf((size.x - width) * .5), top, width, maxf(48, bottom - top - 12)))
	Art.place(_actions, Rect2(floorf((size.x - row_width) * .5), bottom, row_width, height))
	for button: Button in [proceed, autosave]:
		button.clip_text = wide > available
		button.size = Vector2(button_width, BUTTON_HEIGHT)
	autosave.position = Vector2(button_width + 28, 0) if paired else Vector2(0, BUTTON_HEIGHT + 8)
	_actions.queue_redraw()
