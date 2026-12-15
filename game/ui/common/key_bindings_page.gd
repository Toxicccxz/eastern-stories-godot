class_name KeyBindingsPage
extends ColorRect

## 按键一览 (owner 2026-11-12「按推荐做」; DECISIONS「按键」): every action the player uses
## with its keys and its pad buttons, read from the InputMap as it stands; read-only (the
## rebinding screen is a pre-release item, a pad's own remapping is Steam Input's). Opened from
## 设置; 返回, Esc or B closes it and the focus goes back where it came from.

signal closed

## [label, actions]: one row each, the keys and buttons of all its actions together.
const ROWS: Array[Array] = [
	["走路", [&"move_up", &"move_left", &"move_down", &"move_right"]],
	["交互 · 继续", [&"interact"]],
	["确认", [&"ui_accept"]],
	["返回 · 取消", [&"ui_cancel"]],
	["换目标", [&"nearby_focus", &"menu_tab_previous"]],
	["观察", [&"look_around"]],
	["切换视角", [&"view_side"]],
	["菜单", [&"menu_open"]],
	["菜单翻页", [&"menu_tab_previous", &"menu_tab_next"]],
	["角色", [&"menu_character"]],
	["武学", [&"menu_martial_arts"]],
	["背包", [&"menu_inventory"]],
	["任务", [&"menu_journal"]],
	["地图", [&"menu_map"]],
	["地图：移动", [&"map_pan"]],
	["地图：缩放", [&"map_zoom_out", &"map_zoom_in"]],
	["地图：回到所在", [&"map_here"]],
	["地图：全图 / 近看", [&"map_overview"]],
	["暂停（系统）", [&"pause_game"]],
	["滚动长文", [&"scroll_up", &"scroll_down"]],
	["战斗：换目标", [&"battle_target_previous", &"battle_target_next"]],
	["战斗：记录", [&"battle_log"]],
	["战斗：收回指令", [&"battle_back"]],
]

const Art := preload("res://ui/common/settings_book_art.gd")
const HALF := 12
const KEY_START := 176
const PAD_START := 409

var back_button: Button
var _return_focus: Control
var _stage: Control
var _bindings: Dictionary[String, Array] = {}
var _arrival: Tween


func _init() -> void:
	name = "KeyBindingsPage"
	color = Color.TRANSPARENT
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = GameTheme.shared()
	visible = false
	_stage = Art.layer(self, Rect2(Vector2.ZERO, Art.PAGE))
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stage.draw.connect(Art.paper.bind(_stage, 640.0))
	back_button = Button.new()
	back_button.name = "Back"
	back_button.text = "返回"
	back_button.pressed.connect(close)
	_stage.add_child(back_button)
	Art.button(back_button, Rect2(979, 599, 203, 43), true)
	InputGlyphs.decorate(back_button, &"ui_cancel")
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		back_button.set_focus_neighbor(side, NodePath("."))
	back_button.focus_next = NodePath(".")
	back_button.focus_previous = NodePath(".")


func fit(safe: Rect2) -> void:
	Art.fit(_stage, safe)


## Build the spread when it opens, using the current keyboard layout and last pad.
func open(return_focus: Control = null) -> void:
	_return_focus = return_focus
	_fill()
	show()
	back_button.grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	if is_instance_valid(_return_focus) and _return_focus.is_visible_in_tree():
		_return_focus.grab_focus()
	_return_focus = null
	closed.emit()


func row_text(label: String) -> Array[String]:
	var result: Array[String] = []
	result.assign(_bindings.get(label, []))
	return result


func _fill() -> void:
	if _arrival:
		_arrival.kill()
	_bindings.clear()
	for child: Node in _stage.get_children():
		if child != back_button:
			_stage.remove_child(child)
			child.queue_free()
	Art.label(_stage, "按键一览", Rect2(95, 64, 476, 63), 52, UiPalette.INK, true)
	var note: Label = Art.label(_stage, "", Rect2(677, 59, 514, 80), 16, Art.DIM)
	note.add_theme_constant_override("line_spacing", 0)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# TRANSLATORS: under 按键一览's title (DECISIONS「按键」).
	note.text = "字母键按键盘上的位置算，这里写的是你的键盘在那个位置印的字。暂时不能改键；手柄可以在 Steam 的控制器设置里改。"
	for px: int in [16, 15, 14, 13, 12]:
		note.add_theme_font_size_override("font_size", px)
		if note.get_line_count() * note.get_line_height() <= note.size.y:
			break
	var style: int = InputDevices.shared().pad_style
	_arrival = create_tween().set_parallel()
	_arrival.tween_property(_stage, "modulate:a", 1.0, 0.22).from(0.0)
	for side: int in 2:
		var page: Control = Art.layer(_stage, Rect2(92 + side * 581, 138, 514, 494), _rules)
		Art.label(page, "动作", Rect2(5, 0, 165, 33), 19, Art.RED)
		Art.label(page, "键盘", Rect2(KEY_START, 0, 221, 33), 19, Art.RED)
		Art.label(page, "手柄", Rect2(PAD_START, 0, 105, 33), 19, Art.RED)
		for i: int in range(side * HALF, mini(ROWS.size(), (side + 1) * HALF)):
			var row: Control = Art.layer(page, Rect2(0, 37 + 38 * (i % HALF), 514, 38))
			_row(row, ROWS[i], style)
		_arrival.tween_property(page, "position:y", 138.0, 0.46).from(164.0).set_delay(side * 0.09).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		_arrival.tween_property(page, "modulate:a", 1.0, 0.28).from(0.0).set_delay(side * 0.09)


func _rules(c: Control) -> void:
	Art.line(c, 1, 34, 512, Color(Art.RED, 0.73))
	for i: int in range(0, HALF, 2):
		c.draw_rect(Rect2(0, 38 + 38 * i, 514, 36), Color(Art.DIM, 0.075))


func _row(host: Control, row: Array, style: int) -> void:
	var keys := PackedStringArray()
	var pads: Array[InputGlyphs.Glyph] = []
	var pad_names := PackedStringArray()
	for action: StringName in row[1]:
		for key: String in InputGlyphs.key_names(action):
			if not keys.has(key):
				keys.append(key)
		for pad: InputGlyphs.Glyph in InputGlyphs.pad_glyphs(action, style):
			if not pad_names.has(InputGlyphs.shown_name(pad)):
				pad_names.append(InputGlyphs.shown_name(pad))
				pads.append(pad)
	keys = _collapse(keys, ["Up", "Left", "Down", "Right"], tr("方向键"))
	var caption: String = row[0]
	var text: String = tr(caption)
	var px: int = Art.fitted(text, KEY_START - 10, 18)
	var label: Label = Art.label(host, caption, Rect2(5, 0, KEY_START - 10, 38), px, UiPalette.INK)
	if px <= 12:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_keys(host, keys)
	var names: String = _pad_cell(host, _collapse_pad(pads))
	_bindings[caption] = [" / ".join(keys) if not keys.is_empty() else "—", names]


func _keys(host: Control, keys: PackedStringArray) -> void:
	if keys.is_empty():
		Art.label(host, "—", Rect2(KEY_START + 8, 0, 35, 38), 16, UiPalette.INK)
		return
	var sizes := PackedFloat32Array()
	var width: float = 0
	for key: String in keys:
		var size: float = maxf(26, GameTheme.text_font().get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 16)
		sizes.append(size)
		width += size
	var ratio: float = minf(1.0, (PAD_START - KEY_START - 6.0 - 4.0 * keys.size()) / width)
	var x: float = KEY_START
	for i: int in keys.size():
		var span: float = floorf(sizes[i] * ratio)
		var rect := Rect2(x, 6, span, 25)
		Art.layer(host, rect, _cap)
		var key: Label = Art.label(host, keys[i], rect, Art.fitted(keys[i], span - 4, 16), UiPalette.INK)
		key.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		x += span + 4


func _cap(c: Control) -> void:
	c.draw_rect(Rect2(0, 3, c.size.x, 25), Color("967345"))
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color("fff0c9"))
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Art.Ink.BRASS, false, 1)


## The four arrows (or the D-pad's four) written once, as one name at the end, where all four are there.
static func _collapse(names: PackedStringArray, four: Array[String], one: String) -> PackedStringArray:
	for name: String in four:
		if not names.has(name):
			return names
	var shown := PackedStringArray()
	for name: String in names:
		if not four.has(name):
			shown.append(name)
	shown.append(one)
	return shown


## The D-pad's four arms shown once, as the whole pad, where all four are there.
static func _collapse_pad(glyphs: Array[InputGlyphs.Glyph]) -> Array[InputGlyphs.Glyph]:
	var arms: int = 0
	for glyph: InputGlyphs.Glyph in glyphs:
		arms += 1 if glyph.shape == InputGlyphs.Shape.DPAD else 0
	if arms < 4:
		return glyphs
	var shown: Array[InputGlyphs.Glyph] = []
	for glyph: InputGlyphs.Glyph in glyphs:
		if glyph.shape != InputGlyphs.Shape.DPAD:
			shown.append(glyph)
	shown.append(InputGlyphs.Glyph.new(InputGlyphs.Shape.DPAD, "", InputGlyphs.PLATE, TranslationServer.translate("十字键")))
	return shown


## The pad column: the buttons drawn as the pad shows them, their names in the tooltip.
func _pad_cell(host: Control, glyphs: Array[InputGlyphs.Glyph]) -> String:
	if glyphs.is_empty():
		Art.label(host, "—", Rect2(PAD_START, 0, 35, 38), 16, Art.DIM)
		return "—"
	var cell := HBoxContainer.new()
	cell.add_theme_constant_override("separation", 6)
	var names := PackedStringArray()
	for glyph: InputGlyphs.Glyph in glyphs:
		names.append(InputGlyphs.shown_name(glyph))
		var icon := TextureRect.new()
		icon.texture = InputGlyphTexture.of(glyph)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(icon)
	host.add_child(cell)
	cell.tooltip_text = " / ".join(names)
	Art.place(cell, Rect2(PAD_START, 0, 105, 38))
	if cell.size.x > 105:
		cell.scale = Vector2.ONE * (105 / cell.size.x)
		cell.position.y = 19 * (1.0 - cell.scale.y)
	return cell.tooltip_text


## Esc, B and the system Back close the page, and only the page.
func _input(event: InputEvent) -> void:
	if not visible or event.is_echo() or not event.is_pressed():
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"system_back") or event.is_action_pressed(&"pause_game"):
		get_viewport().set_input_as_handled()
		close()
