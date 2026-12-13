class_name FocusZones
extends RefCounted
## Applies FocusZone at each press (DECISIONS「手柄焦点区」). PadSupport hands it every control
## that takes the focus; it listens on that control's gui_input, which Godot emits before the
## control's own handling and before the viewport's focus search, and key or pad presses do not
## bubble to parents. Only ui_up/down/left/right/cancel presses are looked at: clicks, the wheel
## and touch stay as they are.

const SIDES: Dictionary = {
	&"ui_up": SIDE_TOP,
	&"ui_down": SIDE_BOTTOM,
	&"ui_left": SIDE_LEFT,
	&"ui_right": SIDE_RIGHT,
}


## `control` took the focus: listen on it once; every zone around it remembers it.
func focus_moved(control: Control) -> void:
	if control == null:
		return
	var listen: Callable = _on_input.bind(control)
	if not control.gui_input.is_connected(listen):
		control.gui_input.connect(listen)
	var node: Node = control
	while node != null:
		var zone: FocusZone = FocusZone.of(node)
		if zone != null:
			zone.remember(control)
		node = node.get_parent()


func _on_input(event: InputEvent, control: Control) -> void:
	if not is_instance_valid(control) or not control.is_inside_tree() or not control.has_focus():
		return
	var viewport: Viewport = control.get_viewport()
	if viewport == null or viewport.is_input_handled():
		return
	if event.is_action_pressed(&"ui_cancel", false, true):
		# Typing into a box: B / Esc ends the typing first, the next one steps back. A box ends it
		# itself only on a key, so a pad's B ends it here.
		var line := control as LineEdit
		var text := control as TextEdit
		if (line != null and line.is_editing()) or (text != null and text.is_editing()):
			if not event is InputEventKey:
				if line != null:
					line.unedit()
				else:
					text.unedit()
				viewport.set_input_as_handled()
			return
		# The viewport, not the control: a step back may take the control out of the tree.
		if _step_back(control):
			viewport.set_input_as_handled()
		return
	for action: StringName in SIDES:
		if event.is_action_pressed(action, true, true):
			var side: Side = SIDES[action]
			if _move(control, side):
				viewport.set_input_as_handled()
			return


## A direction press: inside the zone it goes on as Godot (or BEAM) would; leaving it, the
## zone's exit or nothing. True when it used the press up.
func _move(control: Control, side: Side) -> bool:
	if not control.get_focus_neighbor(side).is_empty() or owns_arrow(control, side):
		return false
	var container: Control = FocusZone.container_of(control)
	if container == null:
		return false
	var engine: Control = control.find_valid_focus_neighbor(side)
	# Never onto the control holding the focus owner (a line's companion inside the line): go on
	# from that control's own neighbour instead.
	var through: bool = false
	for hop: int in 4:
		if engine == null or not engine.is_ancestor_of(control):
			break
		engine = engine.find_valid_focus_neighbor(side)
		through = true
	while container != null:
		var zone: FocusZone = FocusZone.of(container)
		var target: Control = engine
		if zone.step == FocusZone.Step.BEAM:
			target = FocusNav.step(control, side, container)
		if target != null and container.is_ancestor_of(target):
			if zone.step == FocusZone.Step.BEAM or through:
				FocusNav.give(target)
				return true
			return false # Godot moves there itself.
		if side in zone.passes:
			container = FocusZone.container_of(container.get_parent())
			continue
		var exit: Callable = zone.exits.get(side, Callable())
		if exit.is_valid():
			var to := exit.call() as Control
			if to != null and to != control:
				FocusNav.give(to)
		return true
	# Passed out of the outermost zone: Godot's own move.
	if through and engine != null:
		FocusNav.give(engine)
		return true
	return false


## B: the innermost zone with a place to step back to takes the focus there.
func _step_back(control: Control) -> bool:
	var container: Control = FocusZone.container_of(control)
	while container != null:
		var zone: FocusZone = FocusZone.of(container)
		if zone.back.is_valid():
			var to := zone.back.call() as Control
			if to != null and to != control and FocusNav.can_focus(to):
				FocusNav.give(to)
				return true
		container = FocusZone.container_of(container.get_parent())
	return false


## Whether `control` handles a press toward `side` itself (a slider on its axis, a number box's
## ←/→, a text box being typed into, a list or a tree, FocusZone.OWN_ARROWS).
static func owns_arrow(control: Control, side: Side) -> bool:
	var across: bool = side == SIDE_LEFT or side == SIDE_RIGHT
	if control.has_meta(FocusZone.OWN_ARROWS):
		var own: Variant = control.get_meta(FocusZone.OWN_ARROWS)
		return own is bool and own or own is Array and side in own
	if control is HSlider:
		return across and (control as Slider).editable
	if control is VSlider:
		return not across and (control as Slider).editable
	if control is ItemList or control is Tree or control is TextEdit:
		return true
	if control is TabBar:
		return across
	var line := control as LineEdit
	if line != null:
		return across and (line.is_editing() or line.get_parent() is SpinBox or line.has_meta(PadSupport.STEP_META))
	return false

