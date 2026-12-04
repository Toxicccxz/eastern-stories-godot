class_name TipSkipChip
extends PanelContainer

## 长按跳过 (owner 2026-12-03; DECISIONS「新手提示」, 引导步): while a guide holds the game, a
## small plate says how to pass this one step: hold the cancel key or button, or press and hold
## the plate itself (mouse, touch). A bar under the line fills as it is held (TipCoach counts).

## TRANSLATORS: under a tutorial step that holds the game: holding {ui_cancel} (Esc, a pad's B) skips this one step.
const LINE: String = "按住 {ui_cancel} 跳过这一步"
const BAR_HEIGHT: float = 4.0

## The bar under the line, `share` of it filled.
class Bar extends Control:
	var share: float = 0.0:
		set(value):
			share = clampf(value, 0.0, 1.0)
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(UiPalette.BONE, 0.16))
		if share > 0.0:
			draw_rect(Rect2(0.0, 0.0, size.x * share, size.y), UiPalette.LANTERN)

var _line: RichTextLabel
var _bar: Bar
## The plate is pressed (mouse or touch) and held.
var _pressed: bool = false


func _init() -> void:
	name = "TipSkipChip"
	theme_type_variation = &"ToastPanel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", 4)
	add_child(rows)
	_line = RichTextLabel.new()
	_line.name = "SkipLine"
	_line.bbcode_enabled = false
	_line.fit_content = true
	_line.scroll_active = false
	_line.autowrap_mode = TextServer.AUTOWRAP_OFF
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_line.add_theme_font_size_override("normal_font_size", GameTheme.text_size(14))
	_line.add_theme_color_override("default_color", UiPalette.MUTED)
	rows.add_child(_line)
	_bar = Bar.new()
	_bar.name = "SkipBar"
	_bar.custom_minimum_size = Vector2(0.0, BAR_HEIGHT)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(_bar)
	gui_input.connect(_on_input)
	mouse_exited.connect(func() -> void: _pressed = false)
	visibility_changed.connect(func() -> void: _pressed = false)


func _enter_tree() -> void:
	var devices: InputDevices = InputDevices.shared()
	if not devices.changed.is_connected(redraw):
		devices.changed.connect(redraw)
	redraw()


func _exit_tree() -> void:
	var devices: InputDevices = InputDevices.shared()
	if devices.changed.is_connected(redraw):
		devices.changed.disconnect(redraw)


## The line in the shown language, its button as the input in use shows it.
func redraw() -> void:
	if _line != null:
		TipText.fill(_line, tr(LINE))
		reset_size()


## The line as read (tests).
func shown_text() -> String:
	return TipText.written(tr(LINE))


## How much of the hold is done (0 to 1).
func show_progress(share: float) -> void:
	_bar.share = share


func progress() -> float:
	return _bar.share


## The plate is pressed and held now.
func pressed_down() -> bool:
	return _pressed and visible


func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_pressed = event.is_pressed()
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		redraw()
