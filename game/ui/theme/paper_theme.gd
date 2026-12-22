class_name PaperTheme
extends Theme

## What stands on paper (the interaction popup's pages, DECISIONS「交互窗口」): the game's
## theme with its words in ink. Set on the paper's node, it answers before GameTheme for what
## it names and leaves the rest to it: the buttons keep their lacquer and bronze, a plain
## one is a wooden plaque (PaperButton: iron is cold on paper; dress() gives it); text is ink, a quiet line sepia, a warning a seal's red; a list row is a line of the ledger (a
## thin rule under it, a wash when read, a red bar at its left once chosen); the focus rim is
## red, a lantern's yellow being lost on paper.
## dress() rewrites the light colours a page set on its own labels for the dark window (gold,
## bone, a pale warning) in ink, undress() puts them back when the page leaves the paper.

## Marks a label dress() rewrote: [the colour it had, the ink it got].
const INKED: StringName = &"paper_ink"
## Marks a plain button dress() made a plaque.
const PLAQUED: StringName = &"paper_plaque"

static var _shared: PaperTheme


static func shared() -> PaperTheme:
	if _shared == null:
		_shared = PaperTheme.new()
	return _shared


func _init() -> void:
	set_color("font_color", "Label", UiPalette.INK)
	set_color("default_color", "RichTextLabel", UiPalette.INK)
	_label(&"HeadingLabel", UiPalette.INK)
	_label(&"MutedLabel", UiPalette.INK_SOFT)
	_label(&"SmallLabel", UiPalette.INK_SOFT)
	_label(&"WarningLabel", UiPalette.INK_WORSE)
	_label(&"PaperLabel", UiPalette.INK)
	var rim: PixelBox = UiBlocks.rim(UiPalette.LACQUER)
	set_stylebox("focus", "Button", rim)
	var pad := Vector4(30, 8, 12, 8)
	set_type_variation(&"RowButton", &"Button")
	set_stylebox("normal", &"RowButton", _row(Color(0, 0, 0, 0), pad, false))
	set_stylebox("disabled", &"RowButton", _row(Color(0, 0, 0, 0), pad, false))
	set_stylebox("hover", &"RowButton", _row(Color(UiPalette.PAPER_WASH, 0.55), pad, false))
	for state: String in ["pressed", "hover_pressed"]:
		set_stylebox(state, &"RowButton", _row(UiPalette.PAPER_WASH, pad, true))
	set_stylebox("focus", &"RowButton", rim)
	for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
		set_color(state, &"RowButton", UiPalette.INK)
	set_color("font_pressed_color", &"RowButton", UiPalette.LACQUER)
	set_color("font_hover_pressed_color", &"RowButton", UiPalette.LACQUER)
	set_color("font_disabled_color", &"RowButton", Color(UiPalette.INK_SOFT, 0.7))
	set_color("font_shadow_color", &"RowButton", Color(0, 0, 0, 0))
	# A plain button: a wooden plaque.
	set_type_variation(&"PaperButton", &"Button")
	set_stylebox("normal", &"PaperButton", plaque(UiPalette.WOOD, UiPalette.WOOD_SIDE))
	set_stylebox("hover", &"PaperButton", plaque(UiPalette.PLANK, UiPalette.WOOD_SIDE))
	set_stylebox("pressed", &"PaperButton", plaque(UiPalette.WOOD_SIDE, UiPalette.SIDE_DARK, true))
	set_stylebox("hover_pressed", &"PaperButton", plaque(UiPalette.WOOD_SIDE, UiPalette.SIDE_DARK, true))
	set_stylebox("disabled", &"PaperButton", plaque(Color(UiPalette.SEPIA, 0.45), Color(UiPalette.SEPIA, 0.6)))
	set_stylebox("focus", &"PaperButton", rim)
	for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		set_color(state, &"PaperButton", UiPalette.LIGHT_TEXT)
	set_color("font_disabled_color", &"PaperButton", Color(UiPalette.LIGHT_TEXT, 0.6))
	# A number typed on paper: a paler tile, ink.
	var field := StyleBoxFlat.new()
	field.bg_color = UiPalette.PAPER_TILE
	field.border_color = UiPalette.PAPER_SIDE
	field.set_border_width_all(1)
	field.content_margin_left = 8
	field.content_margin_right = 8
	field.content_margin_top = 4
	field.content_margin_bottom = 4
	for state: String in ["normal", "read_only"]:
		set_stylebox(state, "LineEdit", field)
	set_stylebox("focus", "LineEdit", rim)
	set_color("font_color", "LineEdit", UiPalette.INK)
	set_color("font_uneditable_color", "LineEdit", UiPalette.INK_SOFT)
	set_color("caret_color", "LineEdit", UiPalette.INK)
	set_color("font_selected_color", "LineEdit", UiPalette.LIGHT_TEXT)
	set_color("selection_color", "LineEdit", UiPalette.LACQUER)
	# A choice made on paper (钱庄's currencies): the same tile, its arrow in ink.
	var chosen: StyleBoxFlat = field.duplicate()
	chosen.border_color = UiPalette.INK_SOFT
	for state: String in ["normal", "disabled"]:
		set_stylebox(state, "OptionButton", field)
	for state: String in ["hover", "pressed", "hover_pressed"]:
		set_stylebox(state, "OptionButton", chosen)
	set_stylebox("focus", "OptionButton", rim)
	for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		set_color(state, "OptionButton", UiPalette.INK)
	set_color("font_disabled_color", "OptionButton", Color(UiPalette.INK_SOFT, 0.7))
	set_constant("modulate_arrow", "OptionButton", 1)
	GameTheme.spin_colours(self, UiPalette.INK_SOFT, UiPalette.LACQUER, Color(UiPalette.INK_SOFT, 0.4))


func _label(name: StringName, colour: Color) -> void:
	set_type_variation(name, &"Label")
	set_color("font_color", name, colour)


## A plaque: a block of `face`, a lighter edge over it and its `side` under it (sunk: no side).
static func plaque(face: Color, side: Color, sunk: bool = false) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = face
	box.border_color = side
	box.border_width_bottom = 0 if sunk else 4
	box.border_width_top = 4 if sunk else 0
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 8 if sunk else 5
	box.content_margin_bottom = 5 if sunk else 8
	return box


## A ledger's line: `wash` behind it, a thin rule under it, a red bar at its left once chosen.
static func _row(wash: Color, pad: Vector4, chosen: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = wash
	box.draw_center = wash.a > 0.0
	box.border_color = UiPalette.LACQUER if chosen else Color(UiPalette.PAPER_SIDE, 0.5)
	box.border_width_bottom = 0 if chosen else 1
	box.border_width_left = 4 if chosen else 0
	box.content_margin_left = pad.x
	box.content_margin_top = pad.y
	box.content_margin_right = pad.z
	box.content_margin_bottom = pad.w
	return box


## The ink for a colour chosen for the dark window; itself when it reads on paper already.
static func ink_for(colour: Color) -> Color:
	if colour.get_luminance() < 0.42 or colour.a < 0.05:
		return colour
	if colour.is_equal_approx(UiPalette.GOLD) or colour.is_equal_approx(UiPalette.LANTERN):
		return UiPalette.LACQUER
	if colour.r > colour.g + 0.18 and colour.r > colour.b + 0.18:
		return UiPalette.INK_WORSE
	if colour.is_equal_approx(UiPalette.LORE) or (colour.g > colour.r + 0.08 and colour.g >= colour.b):
		return UiPalette.INK_LORE
	if colour.is_equal_approx(UiPalette.BONE) or colour.is_equal_approx(UiPalette.LIGHT_TEXT):
		return UiPalette.INK
	return UiPalette.INK_SOFT


## Every label under `root` (not a button's own) whose colour was set for the dark window is
## written in ink; one dressed before and unchanged since is left alone.
static func dress(root: Node) -> void:
	for label: Control in _labels(root):
		var key: StringName = &"default_color" if label is RichTextLabel else &"font_color"
		if not label.has_theme_color_override(key):
			continue
		var now: Color = label.get_theme_color(key)
		if label.has_meta(INKED) and (label.get_meta(INKED) as Array)[1] == now:
			continue
		var ink: Color = ink_for(now)
		if ink != now:
			label.set_meta(INKED, [now, ink])
			label.add_theme_color_override(key, ink)
	for button: Button in _plain_buttons(root):
		if button.theme_type_variation.is_empty():
			button.theme_type_variation = &"PaperButton"
			button.set_meta(PLAQUED, true)


## The colours dress() rewrote under `root` as they were (one the page changed since stays).
static func undress(root: Node) -> void:
	for label: Control in _labels(root):
		if not label.has_meta(INKED):
			continue
		var key: StringName = &"default_color" if label is RichTextLabel else &"font_color"
		var pair: Array = label.get_meta(INKED)
		if label.has_theme_color_override(key) and label.get_theme_color(key) == pair[1]:
			label.add_theme_color_override(key, pair[0])
		label.remove_meta(INKED)
	for button: Button in _plain_buttons(root):
		if button.has_meta(PLAQUED):
			if button.theme_type_variation == &"PaperButton":
				button.theme_type_variation = &""
			button.remove_meta(PLAQUED)


## The buttons under `root` that are Button itself (not a check box, a list of options, a
## control that draws itself).
static func _plain_buttons(root: Node) -> Array[Button]:
	var found: Array[Button] = []
	if not is_instance_valid(root):
		return found
	for node: Node in root.find_children("*", "Button", true, false):
		if node.get_class() == "Button" and not node is LedgerRow and not (node as Button).flat:
			found.append(node as Button)
	return found


static func _labels(root: Node) -> Array[Control]:
	var found: Array[Control] = []
	if not is_instance_valid(root):
		return found
	var nodes: Array[Node] = root.find_children("*", "Control", true, false)
	nodes.append(root)
	for node: Node in nodes:
		if (node is Label or node is RichTextLabel) and not node.get_parent() is BaseButton:
			found.append(node as Control)
	return found
