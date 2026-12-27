class_name PaperTheme
extends Theme

## What stands on paper (the interaction popup's pages, DECISIONS「交互窗口」): the game's
## theme with its words in ink. Set on the paper's node, it answers before GameTheme for what
## it names and leaves the rest to it: the buttons are strokes for paper (BrushLook: tea for an
## ordinary one, given to a plain Button by dress() as PaperButton), a chosen row ink; text is
## ink, a quiet line sepia, a warning a seal's red; a field's focus rim is red, a lantern's
## yellow being lost on paper.
## dress() rewrites the light colours a page set on its own labels for the dark window (gold,
## bone, a pale warning) in ink, undress() puts them back when the page leaves the paper.

## Marks a label dress() rewrote: [the colour it had, the ink it got].
const INKED: StringName = &"paper_ink"
## Marks a plain button dress() made a PaperButton.
const PLAQUED: StringName = &"paper_plaque"

static var _shared: PaperTheme


static func shared() -> PaperTheme:
	if _shared == null:
		_shared = PaperTheme.new()
	return _shared


func _init() -> void:
	set_color("font_color", "Label", UiPalette.INK)
	# The tooltip keeps the game's dark wooden panel even over the paper.
	set_color("font_color", &"TooltipLabel", UiPalette.BONE)
	set_color("default_color", "RichTextLabel", UiPalette.INK)
	_label(&"HeadingLabel", UiPalette.INK)
	_label(&"MutedLabel", UiPalette.INK_SOFT)
	_label(&"SmallLabel", UiPalette.INK_SOFT)
	_label(&"WarningLabel", UiPalette.INK_WORSE)
	_label(&"PaperLabel", UiPalette.INK)
	var rim: PixelBox = UiBlocks.rim(UiPalette.LACQUER)
	set_stylebox("focus", "Button", rim)
	GameTheme.brush_buttons(self, true)
	# A plain button on paper: a stroke of tea.
	set_type_variation(&"PaperButton", &"Button")
	BrushLook.dress(self, BrushLook.Role.SIDE, true, BrushLook.PAD, &"PaperButton")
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
	BrushLook.dress_list(self, true)
	set_constant("modulate_arrow", "OptionButton", 1)
	GameTheme.spin_colours(self, UiPalette.INK_SOFT, UiPalette.LACQUER, Color(UiPalette.INK_SOFT, 0.4))


func _label(name: StringName, colour: Color) -> void:
	set_type_variation(name, &"Label")
	set_color("font_color", name, colour)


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
