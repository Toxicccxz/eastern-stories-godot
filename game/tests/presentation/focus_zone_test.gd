extends RefCounted

## FocusZone (DECISIONS「手柄焦点区」) with real D-pad presses: a zone's edges stop, an exit
## goes where it says, explicit wiring and controls that use the arrows themselves win, B
## steps back one level (typing ends first), a companion's ↓ goes on past its line, a held
## direction stops at the edge too, BEAM walks a grid straight and reaches clipped controls,
## Tab leaves a chain's ends. The engine facts it rests on are pinned first.

var _count: int = 0
var _failures: Array[String] = []
var _unhandled: Array[StringName] = []


class Spy extends Node:
	var seen: Array[StringName]
	func _unhandled_input(event: InputEvent) -> void:
		for action: StringName in [&"ui_cancel", &"ui_up", &"ui_down"]:
			if event.is_action_pressed(action):
				seen.append(action)


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var pad := PadSupport.new()
	tree.root.add_child(pad)
	var spy := Spy.new()
	spy.seen = _unhandled
	tree.root.add_child(spy)
	await tree.process_frame
	await _test_engine_facts(tree)
	await _test_edges_stop(tree)
	await _test_exits_and_explicit(tree)
	await _test_own_arrows(tree)
	await _test_back(tree)
	await _test_back_ends_typing(tree)
	await _test_companion_down(tree)
	await _test_held_stops(tree)
	await _test_beam(tree)
	await _test_beam_nearer_below(tree)
	await _test_nested_scrolls(tree)
	await _test_recall(tree)
	await _test_wiring_helpers(tree)
	await _test_tab_past_chain(tree)
	spy.queue_free()
	pad.queue_free()
	await tree.process_frame
	InputDevices.shared().set_kind(InputDevices.Kind.KEYBOARD_MOUSE)
	return {"assertions": _count, "failures": _failures.duplicate()}


## Godot (4.7.2, 4.8): the focus owner's gui_input signal runs before its own handling (an accepted
## → leaves a slider as it was) and a press does not bubble to the parent's gui_input.
func _test_engine_facts(tree: SceneTree) -> void:
	var box := _box(tree)
	var parent_saw: Array[bool] = [false]
	box.gui_input.connect(func(event: InputEvent) -> void: parent_saw[0] = parent_saw[0] or event.is_action(&"ui_right"))
	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(200, 20)
	slider.max_value = 10
	slider.value = 5
	box.add_child(slider)
	slider.gui_input.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"ui_right"):
			slider.accept_event())
	await _frames(tree, 2)
	slider.grab_focus()
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(is_equal_approx(slider.value, 5.0), "engine: gui_input runs before the slider steps (%s)" % slider.value)
	_check(not parent_saw[0], "engine: a press does not bubble to the parent's gui_input")
	_check(slider.has_method(&"find_valid_focus_neighbor"), "engine: find_valid_focus_neighbor is there")
	await _free(tree, box)


## A zone of three under a button outside: ↑ from its top and ↓ from its end stay.
func _test_edges_stop(tree: SceneTree) -> void:
	var box := _box(tree)
	var above: Button = _button(box, "Above")
	var zone := VBoxContainer.new()
	box.add_child(zone)
	var rows: Array[Button] = [_button(zone, "A"), _button(zone, "B"), _button(zone, "C")]
	var below: Button = _button(box, "Below")
	FocusZone.mark(zone)
	await _frames(tree, 2)
	rows[0].grab_focus()
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(rows[0].has_focus(), "↑ from the zone's top stays (at %s)" % _focused(tree))
	_check(not _unhandled.has(&"ui_up"), "the stopped press is used up")
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(rows[1].has_focus(), "↓ inside the zone moves on (at %s)" % _focused(tree))
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(rows[2].has_focus(), "↓ from the end stays (at %s)" % _focused(tree))
	# Outside any zone Godot moves as before.
	above.grab_focus()
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(rows[0].has_focus(), "outside a zone the engine moves (at %s)" % _focused(tree))
	below.grab_focus()
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(rows[2].has_focus(), "into a zone from outside works (at %s)" % _focused(tree))
	# A click-only control is no D-pad stop, but still takes the focus when given.
	above.focus_mode = Control.FOCUS_CLICK
	rows[0].grab_focus()
	FocusZone.of(zone).passes = [SIDE_TOP]
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(rows[0].has_focus(), "a click-only button above is skipped (at %s)" % _focused(tree))
	_check(FocusNav.give(above), "FocusNav.give still focuses a click-only button")
	_unhandled.clear()
	await _free(tree, box)


## An exit goes where it says; explicit wiring wins over the zone; passes go to the outer zone.
func _test_exits_and_explicit(tree: SceneTree) -> void:
	var box := _box(tree)
	var above: Button = _button(box, "Above")
	var outer := VBoxContainer.new()
	box.add_child(outer)
	var head: Button = _button(outer, "Head")
	var zone := VBoxContainer.new()
	outer.add_child(zone)
	var rows: Array[Button] = [_button(zone, "A"), _button(zone, "B")]
	FocusZone.mark(outer)
	var inner: FocusZone = FocusZone.mark(zone, {SIDE_BOTTOM: func() -> Control: return head})
	await _frames(tree, 2)
	rows[1].grab_focus()
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(head.has_focus(), "an exit takes the focus where it says (at %s)" % _focused(tree))
	rows[0].grab_focus()
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(rows[0].has_focus(), "a side with no exit stops (at %s)" % _focused(tree))
	inner.passes = [SIDE_TOP]
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(head.has_focus(), "a side that passes moves on inside the outer zone (at %s)" % _focused(tree))
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(head.has_focus(), "and the outer zone's edge stops it (at %s)" % _focused(tree))
	head.focus_neighbor_top = head.get_path_to(above)
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(above.has_focus(), "explicit wiring wins over the zone (at %s)" % _focused(tree))
	await _free(tree, box)


## A slider's ←/→ and a number box's ←/→ are theirs; their ↑/↓ still stop at the zone's edge.
func _test_own_arrows(tree: SceneTree) -> void:
	var box := _box(tree)
	_button(box, "Above")
	var zone := VBoxContainer.new()
	box.add_child(zone)
	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(200, 20)
	slider.max_value = 10
	slider.value = 5
	zone.add_child(slider)
	var spin := SpinBox.new()
	spin.max_value = 99
	spin.value = 3
	zone.add_child(spin)
	_button(box, "Right")
	FocusZone.mark(zone)
	await _frames(tree, 2)
	slider.grab_focus()
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(slider.has_focus() and slider.value > 5.0, "→ on a slider steps it (%s, at %s)" % [slider.value, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(slider.has_focus(), "↑ from the slider at the zone's top stays (at %s)" % _focused(tree))
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(spin.get_line_edit().has_focus(), "↓ reaches the number box (at %s)" % _focused(tree))
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(is_equal_approx(spin.value, 4.0) and spin.get_line_edit().has_focus(), "→ on the number box steps it (%s)" % spin.value)
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(slider.has_focus(), "↑ leaves the number box (at %s)" % _focused(tree))
	await _free(tree, box)


## B steps back one level when a zone says where; otherwise it goes on as before.
func _test_back(tree: SceneTree) -> void:
	var box := _box(tree)
	var node: Button = _button(box, "Node")
	var card := VBoxContainer.new()
	box.add_child(card)
	var action: Button = _button(card, "Action")
	FocusZone.mark(card, {}, func() -> Control: return node)
	await _frames(tree, 2)
	action.grab_focus()
	_unhandled.clear()
	await _press(tree, JOY_BUTTON_B)
	_check(node.has_focus(), "B in the card steps back to its node (at %s)" % _focused(tree))
	_check(not _unhandled.has(&"ui_cancel"), "and the page does not see that B")
	await _press(tree, JOY_BUTTON_B)
	_check(_unhandled.has(&"ui_cancel"), "B on the node goes on (the page closes)")
	_unhandled.clear()
	await _free(tree, box)


## Esc on a number box being typed into, in a zone with a back: the typing ends and the box
## keeps the focus; the next Esc steps back. A pad does not type (A on the box starts no
## typing), so its B steps back at once.
func _test_back_ends_typing(tree: SceneTree) -> void:
	var box := _box(tree)
	var node: Button = _button(box, "Node")
	var card := VBoxContainer.new()
	box.add_child(card)
	var spin := SpinBox.new()
	spin.max_value = 99
	spin.value = 3
	card.add_child(spin)
	FocusZone.mark(card, {}, func() -> Control: return node)
	await _frames(tree, 2)
	var line: LineEdit = spin.get_line_edit()
	line.grab_focus()
	line.edit()
	await tree.process_frame
	_unhandled.clear()
	await _key(tree, KEY_ESCAPE)
	_check(line.has_focus() and not line.is_editing(), "Esc while typing into a box: the typing ends, the box keeps the focus (at %s, editing %s)" % [_focused(tree), line.is_editing()])
	_check(not _unhandled.has(&"ui_cancel"), "Esc while typing: the page does not see it")
	await _key(tree, KEY_ESCAPE)
	_check(node.has_focus() and not _unhandled.has(&"ui_cancel"), "Esc again: the zone's step back, used up (at %s)" % _focused(tree))
	InputDevices.shared().set_kind(InputDevices.Kind.GAMEPAD) # TEST-ONLY: the pad walks onto it
	FocusNav.give(line)
	_unhandled.clear()
	await _press(tree, JOY_BUTTON_A)
	_check(line.has_focus() and not line.is_editing(), "a pad's A on the box starts no typing (editing %s)" % line.is_editing())
	await _press(tree, JOY_BUTTON_B)
	_check(node.has_focus() and not _unhandled.has(&"ui_cancel"), "so the pad's B steps back at once (at %s)" % _focused(tree))
	# Typing started by a click or the keyboard, then the pad's B: it ends the typing first.
	line.grab_focus()
	line.edit()
	await tree.process_frame
	_unhandled.clear()
	await _press(tree, JOY_BUTTON_B)
	_check(line.has_focus() and not line.is_editing(), "a pad's B while typing: the typing ends, the box keeps the focus (at %s, editing %s)" % [_focused(tree), line.is_editing()])
	_check(not _unhandled.has(&"ui_cancel"), "a pad's B while typing: the page does not see it")
	await _press(tree, JOY_BUTTON_B)
	_check(node.has_focus(), "and the next B steps back (at %s)" % _focused(tree))
	_unhandled.clear()
	await _free(tree, box)


## A line's companion (a button inside the line, its child, as 连续请教): ↓ goes on to the next
## line, not back to its own (the engine's overlap rule picks the line holding it).
func _test_companion_down(tree: SceneTree) -> void:
	var box := _box(tree)
	var zone := VBoxContainer.new()
	box.add_child(zone)
	var first: Button = _button(zone, "LineOne")
	first.custom_minimum_size = Vector2(300, 40)
	var companion: Button = _button(first, "Companion")
	companion.custom_minimum_size = Vector2(60, 30)
	companion.position = Vector2(230, 4)
	var second: Button = _button(zone, "LineTwo")
	second.custom_minimum_size = Vector2(300, 40)
	FocusZone.mark(zone)
	await _frames(tree, 2)
	_check(first.get_global_rect().encloses(companion.get_global_rect()), "the companion sits inside its line")
	companion.grab_focus()
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(second.has_focus(), "↓ from a line's companion: the next line, not its own (at %s)" % _focused(tree))
	await _free(tree, box)


## PadSupport's repeats of a held D-pad stop at the zone's end as single presses do.
func _test_held_stops(tree: SceneTree) -> void:
	var box := _box(tree)
	var zone := VBoxContainer.new()
	box.add_child(zone)
	for index: int in 4:
		_button(zone, "Row%d" % index)
	var outside: Button = _button(box, "Outside")
	FocusZone.mark(zone)
	await _frames(tree, 2)
	(zone.get_child(0) as Control).grab_focus()
	await _hold(tree, JOY_BUTTON_DPAD_DOWN, 60)
	_check(zone.get_child(3) == tree.root.gui_get_focus_owner(), "a D-pad held walks to the end and stops (at %s)" % _focused(tree))
	_check(not outside.has_focus(), "never past it")
	await _free(tree, box)


## BEAM: a grid of uneven cells walks straight; a cell scrolled out of view is reached.
func _test_beam(tree: SceneTree) -> void:
	var box := _box(tree)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(320, 70)
	scroll.follow_focus = true
	box.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	scroll.add_child(grid)
	var cells: Array[Button] = []
	for index: int in 12:
		var cell: Button = _button(grid, "Cell%d" % index)
		# Uneven widths: Godot's own search goes askew on these.
		cell.custom_minimum_size = Vector2(40 + (index * 37) % 60, 30)
		cells.append(cell)
	FocusZone.mark(grid, {}, Callable(), FocusZone.Step.BEAM)
	await _frames(tree, 3)
	cells[1].grab_focus()
	for index: int in 3:
		await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(cells[10].has_focus(), "↓ ×3 in a BEAM grid stays in the column, scrolled ones too (at %s)" % _focused(tree))
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(cells[10].has_focus(), "the bottom row stops (at %s)" % _focused(tree))
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(cells[9].has_focus(), "← stays in the row (at %s)" % _focused(tree))
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(cells[9].has_focus(), "the row's start stops (at %s)" % _focused(tree))
	await _free(tree, box)


## A scroll in a scroll: the outer one follows the focus into rows the inner one has not brought
## into view (rebuilt this very frame), without a word from Godot 4.8 (NestingScroll), and the
## inner one's own follow_focus still does its part.
func _test_nested_scrolls(tree: SceneTree) -> void:
	var box := _box(tree)
	var outer := NestingScroll.new()
	outer.custom_minimum_size = Vector2(320, 120)
	box.add_child(outer)
	var page := VBoxContainer.new()
	outer.add_child(page)
	var above: Button = _button(page, "Above")
	above.custom_minimum_size.y = 200
	var inner := ScrollContainer.new()
	inner.custom_minimum_size = Vector2(300, 90)
	inner.follow_focus = true
	page.add_child(inner)
	var rows := VBoxContainer.new()
	inner.add_child(rows)
	await _frames(tree, 3)
	var row: Button
	for index: int in 12:
		row = _button(rows, "Row%d" % index)
		row.custom_minimum_size = Vector2(80, 30)
	row.grab_focus()
	_check(outer.scroll_vertical > 0, "the outer scroll follows at once, its rows not laid out yet (at %d)" % outer.scroll_vertical)
	await _frames(tree, 3)
	inner.ensure_control_visible(row)
	await _frames(tree, 2)
	outer.reveal(row)
	await _frames(tree, 2)
	_check(outer.get_global_rect().grow(1.0).encloses(row.get_global_rect()), "the last row is in the outer view (%s in %s)" % [row.get_global_rect(), outer.get_global_rect()])
	above.grab_focus()
	await _frames(tree, 2)
	var under: Button = _button(page, "Under")
	await _frames(tree, 2)
	_check(not outer.get_global_rect().intersects(under.get_global_rect()) and inner.find_valid_focus_neighbor(SIDE_BOTTOM) == under, "a row out of the outer view is still the next one down (%s)" % inner.find_valid_focus_neighbor(SIDE_BOTTOM))
	var back: int = outer.scroll_vertical
	outer.reveal(above)
	_check(back < 200 and outer.scroll_vertical == back, "back up with the focus, and no further once it shows (at %d, then %d)" % [back, outer.scroll_vertical])
	await _free(tree, box)


## FocusNav.step ↓ takes a cell below and aside (within 45°) less than half as far as the one
## straight below (a star of cells under a row), and only then; → keeps the one in its row.
func _test_beam_nearer_below(tree: SceneTree) -> void:
	var box := _box(tree)
	var field := Control.new()
	field.custom_minimum_size = Vector2(400, 300)
	box.add_child(field)
	var from: Button = _cell(field, "From", Vector2(0, 0))
	var far_below: Button = _cell(field, "FarBelow", Vector2(0, 200))
	var near_aside: Button = _cell(field, "NearAside", Vector2(60, 60))
	var in_row: Button = _cell(field, "InRow", Vector2(200, 0))
	await _frames(tree, 2)
	var down: Control = FocusNav.step(from, SIDE_BOTTOM, field)
	_check(down == near_aside, "step ↓: the much nearer cell below and aside (got %s)" % (down.name if down != null else &"none"))
	var right: Control = FocusNav.step(from, SIDE_RIGHT, field)
	_check(right == in_row, "step →: the cell in its row, not a nearer one aside (got %s)" % (right.name if right != null else &"none"))
	near_aside.position = Vector2(110, 110)
	down = FocusNav.step(from, SIDE_BOTTOM, field)
	_check(down == far_below, "step ↓: one aside not half as far leaves the cell straight below (got %s)" % (down.name if down != null else &"none"))
	await _free(tree, box)


## A zone remembers its last control; once that is freed (rows rebuilt) it falls back.
func _test_recall(tree: SceneTree) -> void:
	var box := _box(tree)
	var zone := VBoxContainer.new()
	box.add_child(zone)
	var rows: Array[Button] = [_button(zone, "A"), _button(zone, "B")]
	var held: FocusZone = FocusZone.mark(zone)
	await _frames(tree, 2)
	rows[1].grab_focus()
	await tree.process_frame
	_check(held.recall(zone) == rows[1], "recall gives the last focused row")
	rows[1].free()
	_check(held.recall(zone) == rows[0], "freed, recall falls back to the first")
	await _free(tree, box)


func _test_wiring_helpers(tree: SceneTree) -> void:
	var box := _box(tree)
	var line_one := HBoxContainer.new()
	var line_two := HBoxContainer.new()
	box.add_child(line_one)
	box.add_child(line_two)
	var a: Button = _button(line_one, "A")
	var b: Button = _button(line_one, "B")
	var c: Button = _button(line_one, "C")
	var d: Button = _button(line_two, "D")
	FocusNav.wire_rows([[a, b, c], [d]])
	await _frames(tree, 2)
	c.grab_focus()
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(c.has_focus(), "wire_rows: the row's end stops")
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(d.has_focus(), "wire_rows: ↓ to a shorter row lands on its last")
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(a.has_focus(), "wire_rows: ↑ lands at the same place (the first)")
	FocusNav.chain([d, null, b])
	d.grab_focus()
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(b.has_focus(), "chain: null skipped, ↓ goes on")
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(b.has_focus(), "chain: the end stops")
	FocusNav.stop(a, SIDE_LEFT)
	a.grab_focus()
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(a.has_focus(), "stop: the press goes nowhere")
	await _free(tree, box)


## chain and wire_rows stop the arrows at their ends but not Tab: past them it goes on through
## the page; a click-only control is no link.
func _test_tab_past_chain(tree: SceneTree) -> void:
	var box := _box(tree)
	var before: Button = _button(box, "Before")
	var links: Array[Button] = [_button(box, "One"), _button(box, "Two"), _button(box, "Three")]
	var after: Button = _button(box, "After")
	FocusNav.chain(links)
	await _frames(tree, 2)
	links[0].grab_focus()
	await _key(tree, KEY_TAB)
	_check(links[1].has_focus(), "chain: Tab walks it (at %s)" % _focused(tree))
	links[2].grab_focus()
	await _key(tree, KEY_TAB)
	_check(after.has_focus(), "chain: Tab from its last goes on through the page (at %s)" % _focused(tree))
	links[0].grab_focus()
	await _key(tree, KEY_TAB, true)
	_check(before.has_focus(), "chain: Shift+Tab from its first goes back through the page (at %s)" % _focused(tree))
	links[2].grab_focus()
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(links[2].has_focus(), "chain: ↓ still stops at its end (at %s)" % _focused(tree))
	FocusNav.wire_rows([[links[0], links[1]], [links[2]]])
	links[2].grab_focus()
	await _key(tree, KEY_TAB)
	_check(after.has_focus(), "wire_rows: Tab from the last goes on through the page (at %s)" % _focused(tree))
	links[1].focus_mode = Control.FOCUS_CLICK
	FocusNav.chain(links)
	links[0].grab_focus()
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(links[2].has_focus(), "chain: a click-only control is skipped (at %s)" % _focused(tree))
	await _free(tree, box)


func _box(tree: SceneTree) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.position = Vector2(40, 40)
	box.size = Vector2(400, 400)
	tree.root.add_child(box)
	return box


func _button(parent: Node, text: String) -> Button:
	var button := Button.new()
	button.name = text
	button.text = text
	button.custom_minimum_size = Vector2(80, 30)
	parent.add_child(button)
	return button


## A 40×30 button placed by hand at `at` in `parent` (named, no text: its size is exact).
func _cell(parent: Control, text: String, at: Vector2) -> Button:
	var cell: Button = _button(parent, text)
	cell.text = ""
	cell.custom_minimum_size = Vector2(40, 30)
	cell.position = at
	cell.size = cell.custom_minimum_size
	return cell


func _focused(tree: SceneTree) -> String:
	var owner: Control = tree.root.gui_get_focus_owner()
	return "none" if owner == null else String(owner.name)


func _press(tree: SceneTree, button: JoyButton) -> void:
	await _hold(tree, button, 1)


func _hold(tree: SceneTree, button: JoyButton, frames: int) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(tree, frames)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await _frames(tree, 2)


func _key(tree: SceneTree, keycode: Key, shift: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.shift_pressed = shift
	event.pressed = true
	Input.parse_input_event(event)
	await tree.process_frame
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await _frames(tree, 2)


func _free(tree: SceneTree, node: Node) -> void:
	node.queue_free()
	await tree.process_frame


func _frames(tree: SceneTree, count: int) -> void:
	for i: int in count:
		await tree.process_frame


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append(message)
