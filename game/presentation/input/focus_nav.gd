class_name FocusNav
extends RefCounted
## Where keyboard or pad focus lands when a panel opens (owner, gamepad support), and
## whether a remembered control can take it back when the panel closes.


## The first control under `root` (tree order) that can take focus now, or null.
## `skip_text`: not a text box either (a panel opens on a button, not into typing).
static func first_focusable(root: Node, skip_text: bool = false) -> Control:
	if root == null or root.is_queued_for_deletion():
		return null
	var control := root as Control
	# Text is read, not stopped on (the 任务 log scrolls with the right stick; a StatCell is
	# walked to, a page does not open on it).
	if control != null and can_focus(control) and not control is RichTextLabel and not control is Label and not (skip_text and control is LineEdit):
		return control
	# Internal children too: a SpinBox's LineEdit is one.
	for child: Node in root.get_children(true):
		if child is ScrollBar or child is Window or (child is CanvasItem and not (child as CanvasItem).visible):
			continue
		var found: Control = first_focusable(child, skip_text)
		if found != null:
			return found
	return null


## Whether `control` can take focus now: in the tree, shown, focusable, not greyed.
static func can_focus(control: Control) -> bool:
	if not is_instance_valid(control) or not control.is_inside_tree() or not control.is_visible_in_tree():
		return false
	# FOCUS_ACCESSIBILITY (a MenuButton's default in 4.7) takes no key or pad focus.
	if control.focus_mode != Control.FOCUS_CLICK and control.focus_mode != Control.FOCUS_ALL:
		return false
	return not (control is BaseButton and (control as BaseButton).disabled)


## Gives `control` the focus when it can take it; false otherwise. On a pad a text box
## is not typed into until A (its D-pad moves on, or steps a number: PadSupport).
static func give(control: Control) -> bool:
	if not can_focus(control):
		return false
	control.grab_focus()
	if control is LineEdit and InputDevices.shared().is_gamepad():
		(control as LineEdit).unedit()
	return true


## The child places from `root` down to `control` (rows being freed do not count).
static func place_of(root: Node, control: Node) -> PackedInt32Array:
	var place := PackedInt32Array()
	var node: Node = control
	while node != null and node != root:
		var parent: Node = node.get_parent()
		if parent == null:
			return PackedInt32Array()
		place.insert(0, _live_children(parent).find(node))
		node = parent
	return place


## The focusable control nearest the same place under `root` (a rebuilt list's row at the
## same index, or the last row when the list got shorter), else null.
static func at_place(root: Node, place: PackedInt32Array) -> Control:
	var trail: Array[Node] = [root]
	var node: Node = root
	for index: int in place:
		var children: Array[Node] = _live_children(node)
		if children.is_empty():
			break
		node = children[clampi(index, 0, children.size() - 1)]
		trail.append(node)
	for step: int in range(trail.size() - 1, -1, -1):
		var found: Control = first_focusable(trail[step])
		if found != null:
			return found
	return null


static func _live_children(node: Node) -> Array[Node]:
	var live: Array[Node] = []
	for child: Node in node.get_children(true):
		if not child.is_queued_for_deletion():
			live.append(child)
	return live


## The control a WeakRef holds, or null.
static func held(ref: WeakRef) -> Control:
	return null if ref == null else ref.get_ref() as Control


## `control`'s press toward `side` goes nowhere (a list's end; DECISIONS「手柄焦点区」).
static func stop(control: Control, side: Side) -> void:
	control.set_focus_neighbor(side, control.get_path_to(control))


## Links `controls` (null, hidden and click-only ones skipped) one after another: ↑/↓
## (`vertical`) or ←/→ to the one before and after, the ends stop; Tab goes the same way and
## past the ends on through the page.
static func chain(controls: Array, vertical: bool = true) -> void:
	var live: Array[Control] = _live_controls(controls)
	var before: Side = SIDE_TOP if vertical else SIDE_LEFT
	var after: Side = SIDE_BOTTOM if vertical else SIDE_RIGHT
	for index: int in live.size():
		var control: Control = live[index]
		var previous: Control = live[index - 1] if index > 0 else control
		var next: Control = live[index + 1] if index + 1 < live.size() else control
		control.set_focus_neighbor(before, control.get_path_to(previous))
		control.set_focus_neighbor(after, control.get_path_to(next))
		# Tab walks the chain; past its ends it goes on through the page as before.
		control.focus_previous = control.get_path_to(previous) if previous != control else NodePath()
		control.focus_next = control.get_path_to(next) if next != control else NodePath()


## Links rows of controls (each an Array; null and hidden ones skipped, empty rows dropped):
## ←/→ within a row, ↑/↓ to the row above or below at the same place (its last when shorter);
## the ends stop, or go round with `wrap`. Tab walks them in reading order, and past the ends
## on through the page.
static func wire_rows(rows: Array, wrap: bool = false) -> void:
	var lines: Array[Array] = []
	for row: Variant in rows:
		var live: Array[Control] = _live_controls(row as Array)
		if not live.is_empty():
			lines.append(live)
	var reading: Array[Control] = []
	for line: Array in lines:
		for control: Control in line:
			reading.append(control)
	for line_index: int in lines.size():
		var line: Array = lines[line_index]
		for index: int in line.size():
			var control: Control = line[index]
			var left: Control = line[index - 1] if index > 0 else (line[-1] if wrap else control)
			var right: Control = line[index + 1] if index + 1 < line.size() else (line[0] if wrap else control)
			var up_line: Array = lines[line_index - 1] if line_index > 0 else (lines[-1] if wrap else [])
			var down_line: Array = lines[line_index + 1] if line_index + 1 < lines.size() else (lines[0] if wrap else [])
			var up: Control = up_line[mini(index, up_line.size() - 1)] if not up_line.is_empty() else control
			var down: Control = down_line[mini(index, down_line.size() - 1)] if not down_line.is_empty() else control
			control.set_focus_neighbor(SIDE_LEFT, control.get_path_to(left))
			control.set_focus_neighbor(SIDE_RIGHT, control.get_path_to(right))
			control.set_focus_neighbor(SIDE_TOP, control.get_path_to(up))
			control.set_focus_neighbor(SIDE_BOTTOM, control.get_path_to(down))
			var at: int = reading.find(control)
			var before: Control = reading[at - 1] if at > 0 else (reading[-1] if wrap else null)
			var after: Control = reading[at + 1] if at + 1 < reading.size() else (reading[0] if wrap else null)
			control.focus_previous = control.get_path_to(before) if before != null else NodePath()
			control.focus_next = control.get_path_to(after) if after != null else NodePath()


static func _live_controls(controls: Array) -> Array[Control]:
	var live: Array[Control] = []
	for item: Variant in controls:
		var control := item as Control
		if control != null and is_instance_valid(control) and control.is_visible_in_tree() and control.focus_mode == Control.FOCUS_ALL:
			live.append(control)
	return live


## The focusable control under `root` nearest straight toward `side` from `from` (FocusZone's
## BEAM): those past `from`'s middle that share some of its height (or width) win by
## distance, unless (↑/↓ only) one within 45° is less than half as far (a star of cells
## under a row);
## else those within 45° by distance + 2 × the offset; else null. Clipped ones count (a
## scrolled grid), hidden and greyed ones do not.
static func step(from: Control, side: Side, root: Control) -> Control:
	var origin: Rect2 = from.get_global_rect()
	var centre: Vector2 = origin.get_center()
	var across_axis: bool = side == SIDE_LEFT or side == SIDE_RIGHT
	var toward: float = -1.0 if side == SIDE_LEFT or side == SIDE_TOP else 1.0
	var in_line: Control = null
	var in_line_along: float = INF
	var in_line_score: float = INF
	var cone: Control = null
	var cone_along: float = INF
	var cone_score: float = INF
	for control: Control in _focusables(root):
		if control == from:
			continue
		var rect: Rect2 = control.get_global_rect()
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			continue
		var offset: Vector2 = rect.get_center() - centre
		var along: float = (offset.x if across_axis else offset.y) * toward
		var aside: float = absf(offset.y if across_axis else offset.x)
		if along <= 1.0:
			continue
		var shares: bool
		if across_axis:
			shares = rect.position.y < origin.end.y - 1.0 and rect.end.y > origin.position.y + 1.0
		else:
			shares = rect.position.x < origin.end.x - 1.0 and rect.end.x > origin.position.x + 1.0
		if shares:
			var score: float = along + aside * 0.01
			if score < in_line_score:
				in_line = control
				in_line_score = score
				in_line_along = along
		elif aside <= along:
			var score: float = along + aside * 2.0
			if score < cone_score:
				cone = control
				cone_score = score
				cone_along = along
	# Rows line up, columns often do not: only ↑/↓ take a much nearer one off the line.
	if in_line != null and (cone == null or across_axis or cone_along * 2.0 >= in_line_along):
		return in_line
	return cone


static func _focusables(root: Node) -> Array[Control]:
	var found: Array[Control] = []
	_collect_focusables(root, found)
	return found


static func _collect_focusables(node: Node, found: Array[Control]) -> void:
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	var control := node as Control
	if control != null and control.focus_mode == Control.FOCUS_ALL and can_focus(control):
		found.append(control)
	for child: Node in node.get_children(true):
		if not child is ScrollBar and not child is Window:
			_collect_focusables(child, found)
