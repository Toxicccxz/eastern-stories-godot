class_name BrushLook
extends RefCounted

## Which stroke a button of each kind wears (DECISIONS「一笔」), on paper and on what is dark:
##   MAIN    the thing to do: a stroke of vermilion
##   DANGER  a choice that loses something: dark red
##   SIDE    any other: tea on paper, light wood on dark
##   QUIET   取消, 关闭, 返回: a thin line under the word
##   ROW     a line of a list; TAB a page's tab: bare until chosen, then ink (paper on dark)
##   TOGGLE  a choice that stays: SIDE until chosen, then ink
## GameTheme and PaperTheme give them to their variations; a page with a ground of its own
## dresses its buttons itself.

enum Role { MAIN, DANGER, SIDE, QUIET, ROW, TAB, TOGGLE }

const PAD := Vector4(16, 7, 16, 8)
const ROW_PAD := Vector4(30, 8, 12, 8)
const TAB_PAD := Vector4(12, 7, 12, 8)
const LIST_PAD := Vector4(16, 7, 34, 8)
const STATES: Array[String] = ["normal", "hover", "pressed", "hover_pressed", "disabled"]

static var _made: Dictionary[int, Dictionary] = {}
static var _ruled: Dictionary[int, BrushBox] = {}


## `target` (a Button, or a Theme for its `type`) wears `role`.
static func dress(target: Object, role: Role, paper: bool, pad: Vector4 = PAD, type: StringName = &"Button") -> void:
	var look: Dictionary = of(role, paper, pad)
	for key: String in look:
		if look[key] is StyleBox:
			_box(target, type, key, look[key])
		else:
			for name: String in ([key, key.replace("font_", "icon_")] if role == Role.TAB and key != "font_color" and key.ends_with("_color") else [key]):
				_colour(target, type, name, look[key])
			if role == Role.TAB and key == "font_color":
				_colour(target, type, "icon_normal_color", look[key])
	_colour(target, type, "font_shadow_color", Color.TRANSPARENT)
	if target is Theme:
		(target as Theme).set_font_size("font_size", type, GameTheme.BODY_SIZE)


## A drop-down list: a stroke with room for its arrow.
static func dress_list(target: Object, paper: bool, pad: Vector4 = LIST_PAD, type: StringName = &"OptionButton") -> void:
	dress(target, Role.SIDE, paper, pad, type)
	for state: String in STATES:
		var box: BrushBox = (of(Role.SIDE, paper, pad)[state] as BrushBox).duplicate()
		box.tail = 12.0
		_box(target, type, state, box)


## The lines of a ledger: ROW with a thin rule under each one not chosen.
static func dress_ruled(target: Object, paper: bool, pad: Vector4 = ROW_PAD, type: StringName = &"Button") -> void:
	dress(target, Role.ROW, paper, pad, type)
	for state: String in ["normal", "hover", "disabled"]:
		_box(target, type, state, ruled(paper, pad, state))


static func ruled(paper: bool, pad: Vector4, state: String) -> BrushBox:
	var box: BrushBox = of(Role.ROW, paper, pad)[state]
	if "pressed" in state:
		return box
	var key: int = hash([paper, pad, state])
	if not _ruled.has(key):
		_ruled[key] = box.duplicate()
		_ruled[key].rule = Color(UiPalette.PAPER_SIDE, 0.4) if paper else Color(UiPalette.LIGHT_TEXT, 0.13)
	return _ruled[key]


## The box of a control that draws itself: chosen or not, for BrushBox.paint().
static func worn(role: Role, paper: bool, on: bool, pad: Vector4 = PAD) -> BrushBox:
	return of(role, paper, pad)["pressed" if on else "normal"]


static func _box(target: Object, type: StringName, state: String, box: StyleBox) -> void:
	if target is Theme:
		(target as Theme).set_stylebox(state, type, box)
	else:
		(target as Control).add_theme_stylebox_override(state, box)


static func _colour(target: Object, type: StringName, name: String, colour: Color) -> void:
	if target is Theme:
		(target as Theme).set_color(name, type, colour)
	else:
		(target as Control).add_theme_color_override(name, colour)


## The boxes and letters of `role`, by the theme's own names.
static func of(role: Role, paper: bool, pad: Vector4 = PAD) -> Dictionary:
	var key: int = hash([role, paper, pad])
	if not _made.has(key):
		_made[key] = _make(role, paper, pad)
	return _made[key]


static func _make(role: Role, paper: bool, pad: Vector4) -> Dictionary:
	var pen: Color = UiPalette.INK if paper else UiPalette.BUTTON_TEXT
	var line: Color = UiPalette.INK if paper else UiPalette.LIGHT_TEXT
	var pale: Color = UiPalette.LIGHT_TEXT
	var look: Dictionary = {"focus": StyleBoxEmpty.new()}
	match role:
		Role.MAIN, Role.DANGER:
			var red: Color = UiPalette.LACQUER if role == Role.MAIN else UiPalette.DANGER
			_action(look, red, line, pad, paper)
			_letters(look, pale, pale, paper)
		Role.SIDE:
			_action(look, UiPalette.STROKE_TEA if paper else UiPalette.STROKE_WOOD, line, pad, paper)
			_letters(look, pen, pen if paper else pale, paper)
		Role.QUIET:
			for state: String in STATES:
				var box: BrushBox = BrushBox.make(BrushBox.Mark.LINE, line, line, pad)
				box.wash = Color(UiPalette.STROKE_WASH, 0.8) if paper else Color(UiPalette.LIGHT_TEXT, 0.16)
				box.tail = 34.0
				box.foot = -3.0
				box.spread = Vector4(2, -1, 6, -3)
				box.held = "pressed" in state
				look[state] = box
			_letters(look, pen, pen if paper else pale, paper)
		Role.ROW, Role.TAB:
			for state: String in STATES:
				var picked: bool = "pressed" in state
				var box: BrushBox = BrushBox.make(BrushBox.Mark.STROKE if picked else BrushBox.Mark.NONE, UiPalette.STROKE_INK if paper else UiPalette.STROKE_PAPER, line, pad)
				box.chosen = picked
				if not picked:
					box.wash = Color(UiPalette.STROKE_WASH, 0.6) if paper else Color(UiPalette.LIGHT_TEXT, 0.14)
				box.foot = -2.0 if role == Role.ROW else 0.0
				box.tail = 44.0 if role == Role.ROW else 26.0
				box.spread = Vector4(2, -1, 4, -1) if role == Role.ROW else Vector4(3, 1, 7, 1)
				look[state] = box
			_letters(look, UiPalette.INK if paper else (UiPalette.BONE if role == Role.ROW else UiPalette.MUTED), pen if paper else pale, paper)
			look["font_pressed_color"] = pale if paper else UiPalette.INK
			look["font_hover_pressed_color"] = look["font_pressed_color"]
		Role.TOGGLE:
			_action(look, UiPalette.STROKE_TEA if paper else UiPalette.STROKE_WOOD, line, pad, paper)
			_letters(look, pen, pen if paper else pale, paper)
			for state: String in ["pressed", "hover_pressed"]:
				var box: BrushBox = BrushBox.make(BrushBox.Mark.STROKE, UiPalette.STROKE_INK if paper else UiPalette.STROKE_PAPER, line, pad)
				box.chosen = true
				look[state] = box
			look["font_pressed_color"] = pale if paper else UiPalette.INK
			look["font_hover_pressed_color"] = look["font_pressed_color"]
	return look


## A stroke that is pressed: lighter under the pointer, darker held, a trace of itself when off.
static func _action(look: Dictionary, colour: Color, line: Color, pad: Vector4, paper: bool) -> void:
	for state: String in STATES:
		var tone: Color = colour
		if state == "hover":
			tone = colour.lightened(0.07)
		elif "pressed" in state:
			tone = colour.darkened(0.2)
		elif state == "disabled":
			tone = Color(UiPalette.SEPIA, 0.24) if paper else Color(UiPalette.LIGHT_TEXT, 0.1)
		var box: BrushBox = BrushBox.make(BrushBox.Mark.STROKE, tone, line, pad)
		box.held = "pressed" in state
		look[state] = box


static func _letters(look: Dictionary, rest: Color, lit: Color, paper: bool) -> void:
	look["font_color"] = rest
	for state: String in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		look[state] = lit
	look["font_disabled_color"] = Color(UiPalette.INK_SOFT, 0.75) if paper else Color(UiPalette.MUTED, 0.75)
