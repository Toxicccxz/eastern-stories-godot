extends RefCounted

## The menu's 角色, 声望 and 百科 walked with real D-pad presses (DECISIONS「手柄焦点区」), at
## 1280×720 and 960×540 logical: 角色 opens on 精 (later on the cell read last), its cells go
## straight and the 历练 road mark by mark, and no press from any cell leaves the page (a tab,
## 关闭); a 声望 banner's ↑ stays; 百科's list keeps → and goes ↑ to the section shown, a section
## is shown by walking onto it and ↓ goes to the entry read. TEST-ONLY state, marked where set.

const DIRECTIONS: Array[JoyButton] = [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]
const NAMES: Dictionary[JoyButton, String] = {
	JOY_BUTTON_DPAD_UP: "↑", JOY_BUTTON_DPAD_DOWN: "↓", JOY_BUTTON_DPAD_LEFT: "←", JOY_BUTTON_DPAD_RIGHT: "→",
}
## 960×540 logical in the 1280×720 project window.
const SMALL_SCALE: float = 4.0 / 3.0

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var tips: bool = NewcomerTips.shown
	NewcomerTips.shown = false
	var factor: float = tree.root.content_scale_factor
	var window: Vector2i = tree.root.size
	# run_suite starts at 64×64: the logical sizes below need a 1280×720 window.
	tree.root.size = Vector2i(1280, 720)
	InputDevices.shared().set_kind(InputDevices.Kind.GAMEPAD, InputDevices.PadStyle.XBOX)
	var pad := PadSupport.new()
	tree.root.add_child(pad)
	var session: WorldSessionController = load("res://scenes/world/oldpine/oldpine_world_session.tscn").instantiate()
	_check(session.configure_source_entry("凌雪", CharacterState.GENDER_FEMALE), "source setup")
	tree.root.add_child(session)
	await _frames(tree, 4)
	var ui: SharedGameplayUI = session.shared_ui()
	_known(session.player_runtime().state)
	for small: bool in [false, true]:
		tree.root.content_scale_factor = SMALL_SCALE if small else 1.0
		await _frames(tree, 3)
		var size: String = "960×540" if small else "1280×720"
		await _test_character(tree, ui, small, size)
		await _test_standing(tree, ui, size)
		await _test_codex(tree, ui, size)
	await _test_rebuilt(tree, ui, session.player_runtime().state)
	tree.root.content_scale_factor = factor
	tree.root.size = window
	ui.menu.dismiss()
	session.queue_free()
	pad.queue_free()
	await _frames(tree, 2)
	NewcomerTips.shown = tips
	InputDevices.shared().set_kind(InputDevices.Kind.KEYBOARD_MOUSE)
	return {"assertions": _count, "failures": _failures.duplicate()}


## TEST-ONLY: five 历练 marks on the road, and 振远, the 官府 and 逆灵宫 with something to say
## (the marks their lines ask, as standing_page_test writes them).
func _known(state: CharacterState) -> void:
	for index: int in 5:
		state.milestones["force/%d" % ((index + 1) * 10)] = index + 2
	for mark: String in ["看过镖单", "程不平写了信", "陈显祖作了证", "进了逆灵宫"]:
		state.marks[mark] = 1


func _test_character(tree: SceneTree, ui: SharedGameplayUI, small: bool, size: String) -> void:
	var menu: GameMenu = ui.menu
	var sheet: CharacterSheet = ui.character_sheet
	menu.open(GameMenu.Tab.CHARACTER)
	await _frames(tree, 4)
	_check((sheet.size.x < CharacterSheet.COMPACT_WIDTH) == small, "%s: the sheet's %s layout (%s)" % [size, "compact" if small else "wide", sheet.size])
	var essence: StatCell = sheet.cells[&"essence"]
	_check(_owner(tree) == essence, "%s: 角色 opens on 精 (on %s)" % [size, _name(_owner(tree))])
	_check(menu.close_button.focus_mode == Control.FOCUS_CLICK and menu.tab_buttons.all(func(tab: Button) -> bool: return tab.focus_mode == Control.FOCUS_CLICK), "%s: 关闭 and the tabs are clicked, not walked to" % size)
	# Straight from 精: ← and ↑ stay at the page's edges, ↓ is 气; → the first number of 修为
	# beside it (wide) or, with 修为 under it (compact), within 精气神.
	await _press_from(tree, essence, JOY_BUTTON_DPAD_LEFT)
	_check(_owner(tree) == essence, "%s: ← from 精 stays (on %s)" % [size, _name(_owner(tree))])
	await _press_from(tree, essence, JOY_BUTTON_DPAD_UP)
	_check(_owner(tree) == essence, "%s: ↑ from 精 stays (on %s)" % [size, _name(_owner(tree))])
	await _press_from(tree, essence, JOY_BUTTON_DPAD_DOWN)
	_check(_owner(tree) == sheet.cells[&"vitality"], "%s: ↓ from 精 is 气 (on %s)" % [size, _name(_owner(tree))])
	await _press_from(tree, essence, JOY_BUTTON_DPAD_RIGHT)
	if small:
		_check(sheet.get_node("Body").is_ancestor_of(_owner(tree)), "%s: → from 精 stays in 精气神 (on %s)" % [size, _name(_owner(tree))])
	else:
		_check(_owner(tree) == sheet.cells[&"combat_experience"], "%s: → from 精 is 实战经验 on its row (on %s)" % [size, _name(_owner(tree))])
		# The wells' foot lines are one row: 体重 and 综合评价 face each other.
		await _press_from(tree, sheet.cells[&"weight"], JOY_BUTTON_DPAD_RIGHT)
		_check(_owner(tree) == sheet.cells[&"score"], "%s: → from 体重 is 综合评价 (on %s)" % [size, _name(_owner(tree))])
		await _press_from(tree, sheet.cells[&"score"], JOY_BUTTON_DPAD_LEFT)
		_check(_owner(tree) == sheet.cells[&"weight"], "%s: ← from 综合评价 is 体重 (on %s)" % [size, _name(_owner(tree))])
	# Every cell, every way: nothing leads off the page, and every cell is walked to.
	var reached: Array[Control] = await _walk(tree, sheet, essence, size)
	var missed: Array[String] = []
	for cell: Control in _focusables(sheet):
		if not reached.has(cell):
			missed.append(_name(cell))
	_check(missed.is_empty(), "%s: every cell is walked to from 精: missed %s" % [size, missed])
	# 灵性, low on 天赋's star, has nothing straight under it: ↓ goes on into the road under the well.
	await _press_from(tree, sheet.cells[&"spirituality"], JOY_BUTTON_DPAD_DOWN)
	_check(sheet.trail.cells.has(_owner(tree)), "%s: ↓ from 灵性 is a mark on the road (on %s)" % [size, _name(_owner(tree))])
	await _test_road(tree, sheet, size)
	# The page opens again where one read last (LB/RB away and back, the menu closed and opened).
	var read: StatCell = sheet.cells[&"potential"]
	read.grab_focus()
	await _frames(tree, 1)
	await _press(tree, JOY_BUTTON_RIGHT_SHOULDER)
	_check(menu.current_tab() == GameMenu.Tab.MARTIAL_ARTS, "%s: RB: 武学" % size)
	await _press(tree, JOY_BUTTON_LEFT_SHOULDER)
	await _frames(tree, 2)
	_check(menu.current_tab() == GameMenu.Tab.CHARACTER and _owner(tree) == read, "%s: LB: 角色 again, on the cell read (on %s)" % [size, _name(_owner(tree))])
	menu.close()
	await _frames(tree, 2)
	menu.open(GameMenu.Tab.CHARACTER)
	await _frames(tree, 4)
	_check(_owner(tree) == read, "%s: opened again on the cell read (on %s)" % [size, _name(_owner(tree))])
	# Back to 精 for the next size's opening.
	essence.grab_focus()
	await _frames(tree, 1)
	menu.close()
	await _frames(tree, 2)


## The 历练 road: ← and → one mark at a time, oldest to newest, the ends stay; ↓ from a mark
## over the line and ↑ from one under it cross to the other row.
func _test_road(tree: SceneTree, sheet: CharacterSheet, size: String) -> void:
	var trail: DeedTrail = sheet.trail
	var first: int = trail.deeds.size() - trail.shown
	var shown: Array[StatCell] = trail.cells.slice(first)
	_check(shown.size() >= 4, "%s: the road shows the marks (%d)" % [size, shown.size()])
	if shown.size() < 2:
		return
	var newest: StatCell = shown[-1]
	await _press_from(tree, newest, JOY_BUTTON_DPAD_RIGHT)
	_check(_owner(tree) == newest, "%s: → from the newest mark stays (on %s)" % [size, _name(_owner(tree))])
	var walked: Array[String] = [_name(newest)]
	for step: int in shown.size():
		await _press(tree, JOY_BUTTON_DPAD_LEFT)
		walked.append(_name(_owner(tree)))
	var expected: Array[String] = []
	for index: int in range(shown.size() - 1, -1, -1):
		expected.append(_name(shown[index]))
	expected.append(_name(shown[0]))
	_check(walked == expected, "%s: ← walks the road mark by mark and stays at the oldest: %s" % [size, walked])
	await _press_from(tree, shown[0], JOY_BUTTON_DPAD_DOWN)
	_check(shown.find(_owner(tree)) % 2 == 1, "%s: ↓ from a mark over the line crosses to one under it (on %s)" % [size, _name(_owner(tree))])
	await _press_from(tree, shown[1], JOY_BUTTON_DPAD_UP)
	_check(shown.find(_owner(tree)) % 2 == 0 and shown.has(_owner(tree)), "%s: ↑ from a mark under the line crosses to one over it (on %s)" % [size, _name(_owner(tree))])
	await _press_from(tree, shown[1], JOY_BUTTON_DPAD_DOWN)
	_check(_owner(tree) == shown[1], "%s: ↓ from under the line stays at the page's foot (on %s)" % [size, _name(_owner(tree))])


## Every banner's ↑ and ↓ stay on it (no tab, no 关闭 above them).
func _test_standing(tree: SceneTree, ui: SharedGameplayUI, size: String) -> void:
	var menu: GameMenu = ui.menu
	var page: StandingPage = ui.standing_page
	menu.open(GameMenu.Tab.STANDING)
	await _frames(tree, 4)
	_check(page.banners.size() >= 3 and _owner(tree) == page.focus_target(), "%s: 声望 opens on the chosen banner (%d banners, on %s)" % [size, page.banners.size(), _name(_owner(tree))])
	var escaped: Array[String] = []
	for banner: StandingBanner in page.banners:
		for button: JoyButton in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]:
			await _press_from(tree, banner, button)
			if _owner(tree) != banner:
				escaped.append("%s %s → %s" % [_name(banner), NAMES[button], _name(_owner(tree))])
	_check(escaped.is_empty() and menu.current_tab() == GameMenu.Tab.STANDING, "%s: ↑ and ↓ on a banner stay: %s" % [size, escaped])
	menu.close()
	await _frames(tree, 2)


func _test_codex(tree: SceneTree, ui: SharedGameplayUI, size: String) -> void:
	var menu: GameMenu = ui.menu
	var codex: CodexPage = ui.codex_page
	menu.open(GameMenu.Tab.CODEX)
	await _frames(tree, 4)
	codex.show_section(CodexContent.Section.LORE)
	codex.focus_target().grab_focus()
	await _frames(tree, 2)
	var sections: Array[Button] = codex.section_buttons
	var entry0: Button = codex.entry_buttons[codex.entries()[0].key]
	_check(_owner(tree) == entry0, "%s: 百科 on its first entry (on %s)" % [size, _name(_owner(tree))])
	# → and ← keep the list (the entry read scrolls with the right stick).
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(_owner(tree) == entry0 and codex.current_section() == CodexContent.Section.LORE, "%s: → from an entry stays (on %s)" % [size, _name(_owner(tree))])
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(_owner(tree) == entry0, "%s: ← from an entry stays (on %s)" % [size, _name(_owner(tree))])
	# Down the whole list and back up, one entry at a time, though it scrolls.
	var keys: Array[String] = []
	for entry: CodexContent.Entry in codex.entries():
		keys.append(entry.key)
	var down: Array[String] = [codex.open_key()]
	for step: int in keys.size():
		await _press(tree, JOY_BUTTON_DPAD_DOWN)
		down.append(codex.open_key())
	var expected: Array[String] = keys.duplicate()
	expected.append(keys[-1])
	_check(down == expected and _owner(tree) == codex.entry_buttons[keys[-1]], "%s: ↓ reads the list entry by entry and stays at its end: %s" % [size, down])
	var up: Array[String] = [codex.open_key()]
	for step: int in keys.size() - 1:
		await _press(tree, JOY_BUTTON_DPAD_UP)
		up.append(codex.open_key())
	expected = keys.duplicate()
	expected.reverse()
	_check(up == expected and _owner(tree) == entry0, "%s: ↑ reads it back to the first: %s" % [size, up])
	# ↑ from the list's top: the section shown, then it stays (no tab over it).
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(_owner(tree) == sections[CodexContent.Section.LORE], "%s: ↑ from the first entry is the section shown (on %s)" % [size, _name(_owner(tree))])
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(_owner(tree) == sections[CodexContent.Section.LORE] and menu.current_tab() == GameMenu.Tab.CODEX, "%s: ↑ from a section stays (on %s)" % [size, _name(_owner(tree))])
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(_owner(tree) == sections[CodexContent.Section.LORE], "%s: ← from the first section stays (on %s)" % [size, _name(_owner(tree))])
	# ↓ from the section goes to the entry read, not the one under it.
	var later: String = keys[mini(5, keys.size() - 1)]
	codex.open_entry(later)
	sections[CodexContent.Section.LORE].grab_focus()
	await _frames(tree, 1)
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(_owner(tree) == codex.entry_buttons[later] and codex.open_key() == later, "%s: ↓ from the section is the entry read (on %s, reading %s)" % [size, _name(_owner(tree)), codex.open_key()])
	# Walking onto a section shows it, like a 声望 banner; ↓ goes into its list.
	sections[CodexContent.Section.LORE].grab_focus()
	await _frames(tree, 1)
	var shown: Array[int] = []
	for step: int in sections.size():
		await _press(tree, JOY_BUTTON_DPAD_RIGHT)
		shown.append(codex.current_section())
	var walked_onto: Array[int] = [CodexContent.Section.ARTS, CodexContent.Section.ITEMS, CodexContent.Section.FAMILIES, CodexContent.Section.PEOPLE, CodexContent.Section.PEOPLE]
	_check(shown == walked_onto and _owner(tree) == sections[-1], "%s: → walks the sections, each shown as the cursor comes onto it, and stays at the last: %s" % [size, shown])
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(_owner(tree) == sections[CodexContent.Section.ARTS] and codex.current_section() == CodexContent.Section.ARTS, "%s: ← back to 武学, shown (on %s)" % [size, _name(_owner(tree))])
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	var arts_first: Button = codex.entry_buttons.get(codex.entries()[0].key) if not codex.entries().is_empty() else null
	_check(arts_first != null and _owner(tree) == arts_first and codex.current_section() == CodexContent.Section.ARTS, "%s: ↓ into 武学's list, on its first entry (on %s)" % [size, _name(_owner(tree))])
	# 见识录: → goes into the entry's moves, along them; ← off the first, or B, is the entry again.
	var known: String = "moves/race/human"
	codex.open_entry(known)
	await _frames(tree, 2)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(codex.moves != null and _owner(tree) == codex.moves.hits[0] and codex.open_key() == known, "%s: → from a 见识录 entry is its first move (on %s)" % [size, _name(_owner(tree))])
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(_owner(tree) == codex.moves.hits[1] and codex.moves.pointed_piece() == codex.moves.pieces[1], "%s: → along them (on %s)" % [size, _name(_owner(tree))])
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(_owner(tree) == codex.entry_buttons[known], "%s: ← off the first is the entry (on %s)" % [size, _name(_owner(tree))])
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	await _press(tree, JOY_BUTTON_B)
	_check(_owner(tree) == codex.entry_buttons[known] and menu.is_presented(), "%s: B steps back to the entry (on %s)" % [size, _name(_owner(tree))])
	codex.show_section(CodexContent.Section.LORE)
	menu.close()
	await _frames(tree, 2)


## MC-6: a mark rebuilt under the focus (the road refilled) leaves it on the page, at 精.
func _test_rebuilt(tree: SceneTree, ui: SharedGameplayUI, state: CharacterState) -> void:
	var sheet: CharacterSheet = ui.character_sheet
	ui.menu.open(GameMenu.Tab.CHARACTER)
	await _frames(tree, 4)
	var newest: StatCell = sheet.trail.cells[-1]
	newest.grab_focus()
	await _frames(tree, 1)
	# TEST-ONLY: one more mark: the road is built again.
	state.milestones["force/60"] = 7
	ui.panels.refresh_character()
	await _frames(tree, 3)
	_check(not is_instance_valid(newest) or not newest.is_inside_tree(), "the road was built again")
	_check(sheet.is_ancestor_of(_owner(tree)), "the focus stays on the page, not a tab (on %s)" % _name(_owner(tree)))
	ui.menu.close()
	await _frames(tree, 2)


## Breadth-first from `start`: each control reached is pressed in all four ways; a press that
## leaves `page` (or loses the focus) fails. Returns what was reached.
func _walk(tree: SceneTree, page: Control, start: Control, size: String) -> Array[Control]:
	var reached: Array[Control] = [start]
	var queue: Array[Control] = [start]
	var left_page: Array[String] = []
	while not queue.is_empty():
		var from: Control = queue.pop_front()
		for button: JoyButton in DIRECTIONS:
			if not FocusNav.can_focus(from):
				break
			await _press_from(tree, from, button)
			var to: Control = _owner(tree)
			if to == null or not page.is_ancestor_of(to):
				left_page.append("%s %s → %s" % [_name(from), NAMES[button], _name(to)])
			elif not reached.has(to):
				reached.append(to)
				queue.append(to)
	_check(left_page.is_empty(), "%s: no press leaves the page: %s" % [size, left_page])
	return reached


## What the D-pad may stop on under `root`.
func _focusables(root: Node) -> Array[Control]:
	var found: Array[Control] = []
	for node: Node in root.find_children("*", "Control", true, false):
		var control := node as Control
		if control.focus_mode == Control.FOCUS_ALL and FocusNav.can_focus(control):
			found.append(control)
	return found


func _press_from(tree: SceneTree, from: Control, button: JoyButton) -> void:
	from.grab_focus()
	await _frames(tree, 1)
	await _press(tree, button)


func _press(tree: SceneTree, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	Input.parse_input_event(event)
	await tree.process_frame
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await _frames(tree, 2)


func _owner(tree: SceneTree) -> Control:
	return tree.root.gui_get_focus_owner()


func _name(control: Control) -> String:
	if control == null:
		return "none"
	var label := control as Label
	var button := control as Button
	var text: String = label.text if label != null else (button.text if button != null else "")
	return "%s「%s」" % [control.name, text.left(12)]


func _frames(tree: SceneTree, count: int) -> void:
	for i: int in count:
		await tree.process_frame


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append(message)
