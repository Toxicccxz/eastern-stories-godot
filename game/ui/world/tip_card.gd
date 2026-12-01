class_name TipCard
extends PanelContainer

## One 新手提示 as shown (TipCoach; DECISIONS「新手提示」): a small board at the screen's
## bottom right, 新手提示 over the line, the buttons it names drawn inline as the input in use
## shows them (InputGlyphs: keys as key caps, a pad's as its buttons; on touch none). A click
## on it means "got it" (`dismissed`).

signal dismissed

## The board's width (logical pixels); the line wraps inside it.
const WIDTH: float = 360.0

var _heading: Label
var _line: RichTextLabel
## The tip's text as given (already in the shown language), redrawn when the input changes.
var _text: String = ""


func _init() -> void:
	name = "TipCard"
	theme_type_variation = &"ToastPanel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(WIDTH, 0)
	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", 2)
	add_child(rows)
	_heading = Label.new()
	_heading.name = "TipHeading"
	_heading.text = "新手提示"
	_heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heading.add_theme_color_override("font_color", UiPalette.GOLD)
	_heading.add_theme_font_size_override("font_size", GameTheme.text_size(14))
	rows.add_child(_heading)
	_line = RichTextLabel.new()
	_line.name = "TipLine"
	_line.bbcode_enabled = false
	_line.fit_content = true
	_line.scroll_active = false
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Already in the shown language (TipCoach translates the hint).
	_line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_line.add_theme_font_size_override("normal_font_size", GameTheme.text_size(16))
	_line.add_theme_color_override("default_color", UiPalette.BONE)
	rows.add_child(_line)
	gui_input.connect(_on_input)


func _enter_tree() -> void:
	var devices: InputDevices = InputDevices.shared()
	if not devices.changed.is_connected(_redraw):
		devices.changed.connect(_redraw)


func _exit_tree() -> void:
	var devices: InputDevices = InputDevices.shared()
	if devices.changed.is_connected(_redraw):
		devices.changed.disconnect(_redraw)


## Shows `text` (in the shown language; `{action}` drawn as that action's button).
func show_text(text: String) -> void:
	_text = text
	_redraw()


## The line as read: each button by its name in brackets (tests).
func shown_text() -> String:
	return TipText.written(_text)


func _redraw() -> void:
	if _line == null:
		return
	_line.clear()
	for part: String in TipDefinition.token_split(_text):
		if part.begins_with("{") and part.ends_with("}"):
			for glyph: InputGlyphs.Glyph in TipText.glyphs_of(part.substr(1, part.length() - 2)):
				var texture: InputGlyphTexture = InputGlyphTexture.of(glyph)
				_line.add_image(texture, texture.get_width(), texture.get_height(), Color.WHITE, INLINE_ALIGNMENT_CENTER)
				_line.add_text(" ")
		else:
			_line.add_text(part)


func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		dismissed.emit()
