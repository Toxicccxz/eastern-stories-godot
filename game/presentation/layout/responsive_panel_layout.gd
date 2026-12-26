class_name ResponsivePanelLayout
extends Node

signal dismiss_requested

var blocks_touch_gameplay: bool = false
## A panel drawn over another one (the shared frame's question over the menu) is the top
## one whatever the group's tree order.
var raised: bool = false
## The size the panel keeps whatever its content, within the area (the interaction popup:
## owner, 2026-10-17); zero: it fits its content.
var fixed_size: Vector2 = Vector2.ZERO
## On a touch screen the panel's buttons grow to touch size and its text to 20 at least; false
## keeps it as authored (the title's menu: its lettered rows are big enough to tap).
var touch_sized: bool = true
## Metadata on a control that keeps its authored width (see _prepare_controls).
const KEEPS_WIDTH: StringName = &"keeps_width"
## Metadata on a control that sets its own minimum size as it goes (the game menu's tabs: a
## name or only a picture): it is left as it is.
const OWN_MINIMUM: StringName = &"own_minimum"
## The least text size where the window is compact or played by touch.
const TOUCH_FONT_SIZE: int = 20


static func top_interaction_panel(tree: SceneTree) -> ResponsivePanelLayout:
	var result: ResponsivePanelLayout
	for node: Node in tree.get_nodes_in_group(&"touch_interaction_panels"):
		var layout: ResponsivePanelLayout = node as ResponsivePanelLayout
		if layout != null and layout.blocks_touch_gameplay and is_instance_valid(layout.panel) and layout.panel.is_visible_in_tree() and (result == null or layout.raised or not result.raised):
			result = layout
	return result

var panel: PanelContainer
var scroll: ScrollContainer
var content: Control
var _available: Rect2
var _preferred_width: float = 520.0
var _centered: bool = true
var _touch: bool = false
var _queued: bool = false
var _minimums: Dictionary[Control, Vector2] = {}
var _font_sizes: Dictionary[Control, int] = {}


func initialize(target: PanelContainer) -> void:
	add_to_group(&"touch_interaction_panels")
	panel = target
	panel.custom_minimum_size = Vector2.ZERO
	content = panel.get_child(0) as Control
	scroll = ScrollContainer.new()
	scroll.name = "ResponsiveScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.add_to_group(PadSupport.SCROLL_GROUP)
	panel.add_child(scroll)
	reparent_content(content, scroll)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.minimum_size_changed.connect(queue_layout)
	panel.visibility_changed.connect(restyle_dynamic_content)
	_prepare_controls(content)


func apply(metrics: SafeAreaMetrics, rect: Rect2, centered: bool = false, preferred_width: float = 520.0) -> void:
	_available = rect
	_centered = centered
	_preferred_width = preferred_width
	_touch = touch_sized and metrics.touch_sized()
	_prepare_controls(content)
	queue_layout()


func _prepare_controls(node: Node) -> void:
	if node is Control:
		var control: Control = node as Control
		if not _minimums.has(control):
			_minimums[control] = control.custom_minimum_size
			var font_key: StringName = &"normal_font_size" if control is RichTextLabel else &"font_size"
			_font_sizes[control] = control.get_theme_font_size(font_key) if control.has_theme_font_size_override(font_key) else -1
		var original: Vector2 = _minimums[control]
		# A flow that sets its own gaps (the game menu's tabs, per language) keeps them.
		if control is FlowContainer and not control.has_meta(&"own_separation"):
			control.add_theme_constant_override("h_separation", 8)
			control.add_theme_constant_override("v_separation", 8)
		# Godot renames sibling rows with duplicate names; identify their stable list parent.
		if control is BoxContainer and control.get_parent().name in ["PlayerInventoryRows", "LootRows"]:
			(control as BoxContainer).vertical = _touch or control.get_parent().name == "LootRows"
		var own: bool = control.has_meta(OWN_MINIMUM)
		if not own:
			control.custom_minimum_size = Vector2(0.0, original.y)
		if control is ScrollContainer and not own:
			control.custom_minimum_size.y = minf(original.y, 120.0) if _touch else original.y
		if control is BaseButton:
			if not own:
				control.custom_minimum_size = Vector2(64.0 if _touch else original.x, maxf(64.0, original.y) if _touch else original.y)
			if control is Button:
				(control as Button).clip_text = false
		# A label that keeps its width stays on one line: wrapping it even for a moment lets a
		# row sort it to nothing (界面重做 3: the frame's title beside its forecast plate).
		if control is Label and not control.get_meta(KEEPS_WIDTH, false):
			(control as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if control is RichTextLabel:
			(control as RichTextLabel).scroll_active = true
		var key: StringName = &"normal_font_size" if control is RichTextLabel else &"font_size"
		if _touch:
			control.add_theme_font_size_override(key, maxi(TOUCH_FONT_SIZE, _font_sizes[control]))
		elif _font_sizes[control] >= 0:
			control.add_theme_font_size_override(key, _font_sizes[control])
		else:
			control.remove_theme_font_size_override(key)
		if control is Label and not own and control.get_parent() is FlowContainer:
			var label: Label = control as Label
			var text_width: float = label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
			control.custom_minimum_size.x = minf(text_width, maxf(64.0, _available.size.x - 80.0))
		# A control whose width is part of the dialog's grid (设置's label/control pairs, which
		# line up in columns) keeps it, unless the dialog is narrower; its label stays on one line.
		if control.get_meta(KEEPS_WIDTH, false):
			var room: float = _available.size.x - 80.0 if _available.size.x > 0.0 else original.x
			control.custom_minimum_size.x = minf(original.x, maxf(64.0, room))
			if control is Label:
				(control as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
	for child: Node in node.get_children():
		if child is Control and not child is ScrollBar:
			_prepare_controls(child)


func queue_layout() -> void:
	if _queued or not is_inside_tree():
		return
	_queued = true
	call_deferred("_layout")


func _layout() -> void:
	_queued = false
	if not is_inside_tree() or not is_instance_valid(panel) or _available.size.x <= 0.0 or _available.size.y <= 0.0:
		return
	_forget_removed_controls()
	# Whole pixels: at a 界面缩放 of 125 / 150% the area is fractional (853.3 wide), and a
	# ScrollContainer only scrolls by whole pixels, so a focused row would stay a fraction
	# of a pixel outside its scroll.
	var area: Vector2 = _available.size.floor()
	var width: float = minf(_preferred_width, area.x) if _centered else area.x
	var height: float = area.y
	if fixed_size != Vector2.ZERO:
		width = minf(fixed_size.x, area.x)
		height = minf(fixed_size.y, area.y)
	elif _centered:
		var margins: float = panel.get_theme_stylebox("panel").get_minimum_size().y
		height = minf(height, ceilf(content.get_combined_minimum_size().y + margins))
	var size := Vector2(floorf(width), floorf(height))
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.position = (_available.position + (_available.size - size) / 2.0).round() if _centered else _available.position.round()
	panel.size = size
	call_deferred("_reveal_focused")


func _reveal_focused() -> void:
	# Reflow can occur after the unchanged Shell focus authority selected its child.
	# Reveal that child; do not select a new focus owner or release gameplay input.
	if not is_inside_tree() or not is_instance_valid(panel):
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null and panel.is_visible_in_tree() and scroll.is_ancestor_of(focused):
		scroll.ensure_control_visible(focused)


## The content's authors gave it new sizes of its own: what was learnt of the old ones goes.
func remeasure() -> void:
	_forget_removed_controls()
	# A compact window's size is ours, not the content's own.
	for control: Control in _font_sizes:
		var key: StringName = &"normal_font_size" if control is RichTextLabel else &"font_size"
		if _touch and control.get_theme_font_size(key) == maxi(TOUCH_FONT_SIZE, _font_sizes[control]):
			if _font_sizes[control] >= 0:
				control.add_theme_font_size_override(key, _font_sizes[control])
			else:
				control.remove_theme_font_size_override(key)
	_minimums.clear()
	_font_sizes.clear()
	restyle_dynamic_content()


func restyle_dynamic_content() -> void:
	_forget_removed_controls()
	_prepare_controls(content)
	queue_layout()


func _forget_removed_controls() -> void:
	# Forget freed row controls without retaining a mutable item or projection model.
	# A typed Dictionary cannot erase a freed Object key: copy only live keys instead.
	var live_minimums: Dictionary[Control, Vector2] = {}
	var live_fonts: Dictionary[Control, int] = {}
	for control: Variant in _minimums.keys():
		if is_instance_valid(control) and (control == content or content.is_ancestor_of(control)):
			live_minimums[control] = _minimums[control]
			live_fonts[control] = _font_sizes[control]
	_minimums = live_minimums
	_font_sizes = live_fonts


static func reparent_content(node: Control, parent: Node) -> void:
	# Engine reparenting through unowned runtime wrappers can clear authored ownership.
	# Preserve the original unique-name scope; wrappers themselves are not authored state.
	var owners: Dictionary[Node, Node] = {}
	var descendants: Array[Node] = node.find_children("*", "", true, false)
	descendants.append(node)
	for child: Node in descendants:
		if child.owner != null:
			owners[child] = child.owner
	node.reparent(parent, false)
	for child: Node in owners:
		child.owner = owners[child]
