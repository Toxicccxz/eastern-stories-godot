extends RefCounted

## 存档、读档、设置 on the 系统 page with real pad presses (DECISIONS「存档栏」, 「手柄焦点区」),
## at 1280×720 and 960×540 logical, and 1440×810 (the slips two across): A on 存档 or 读档 opens the slips on the page's own paper
## (no board in the screen's middle), the hand on a slip; the D-pad goes slip to slip and to
## 返回 and nowhere else, and reaches every slip that can be picked; A on an empty slot saves
## there and the hand comes back to 继续; B from the slips or from 设置 puts the hand back on
## the plaque it came from. The title's 读取存档 the same, back onto 读取存档.
## TEST-ONLY state, marked where set.

const SHELL: PackedScene = preload("res://scenes/application/application_shell.tscn")
const ShellTests := preload("res://tests/application/application_shell_test.gd")
const DIRECTIONS: Array[JoyButton] = [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]
const NAMES: Dictionary[JoyButton, String] = {
	JOY_BUTTON_DPAD_UP: "↑", JOY_BUTTON_DPAD_DOWN: "↓", JOY_BUTTON_DPAD_LEFT: "←", JOY_BUTTON_DPAD_RIGHT: "→",
}
## The window and the interface's scale: 1280×720; 960×540 logical in the 1280×720 project
## window; 1440×810 (the 系统 page wide enough for the slips two across).
const SIZES: Array[Array] = [
	["1280×720", Vector2i(1280, 720), 1.0],
	["960×540", Vector2i(1280, 720), 4.0 / 3.0],
	["1440×810", Vector2i(1440, 810), 1.0],
]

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
	var files := ShellTests.MemoryFiles.new()
	var profile: GameSaveStorageProfile = GameSaveStorageProfile.isolated_test("pad-walk-slots")
	var shell: ApplicationShellController = SHELL.instantiate()
	shell.configure_before_start(profile, files, null, ShellTests.MemoryFiles.new(), null, LanguageCatalog.load_from())
	tree.root.add_child(shell)
	await _frames(tree, 8)
	if shell.request_new_game_from_menu() and shell.shell_state().mode() == ApplicationShellState.Mode.RESULT:
		shell.confirm_current_result()
	shell.runtime_host().opening_card = false
	shell.player_name_edit.text = "凌雪"
	shell.select_new_game_gender(CharacterState.GENDER_FEMALE)
	_check(shell.submit_new_game_setup(), "New Game")
	await _frames(tree, 8)
	var session: WorldSessionController = shell.runtime_host().current_session()
	_check(session != null and shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING, "playing")
	if session != null:
		# Each size saves into its own empty slot: 1, 2, 3.
		for at: int in SIZES.size():
			var size: Array = SIZES[at]
			tree.root.size = size[1]
			tree.root.content_scale_factor = size[2]
			await _frames(tree, 3)
			await _test_pause(tree, shell, session, files, profile, StringName("slot-%d" % (at + 1)), size[0])
		tree.root.size = Vector2i(1280, 720)
		tree.root.content_scale_factor = 1.0
		await _test_title(tree, shell)
	tree.root.content_scale_factor = factor
	tree.root.size = window
	shell.queue_free()
	await _frames(tree, 4)
	NewcomerTips.shown = tips
	InputDevices.shared().set_kind(InputDevices.Kind.KEYBOARD_MOUSE)
	return {"assertions": _count, "failures": _failures.duplicate()}


func _test_pause(tree: SceneTree, shell: ApplicationShellController, session: WorldSessionController, files: ShellTests.MemoryFiles, profile: GameSaveStorageProfile, slot: StringName, size: String) -> void:
	var page: SystemPage = session.shared_ui().menu.system_page
	var panel: SlotListPanel = shell.slot_panel
	_check(shell.request_pause() and shell.menu_hosted(), "%s: the pause on 系统" % size)
	await _frames(tree, 4)
	_check(_owner(tree) == shell.resume_button, "%s: the pause opens on 继续 (on %s)" % [size, _name(_owner(tree))])
	# A on 存档: the page's slips, not a board.
	await _press_from(tree, shell.save_button, JOY_BUTTON_A)
	await _frames(tree, 2)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.SLOT_LIST and panel.visible, "%s: A on 存档 opens the slot list" % size)
	_check(_on_paper(shell, page), "%s: the slips are picked on a paper, the page's own where it shows one (hosted %s, page paper shown %s)" % [size, panel.hosted(), page.paper_shown()])
	_check(not shell.pause_panel.visible and not shell.busy_overlay.visible and not shell.result_overlay.visible, "%s: no board, box or wait over the screen" % size)
	var stops: Array[Control] = _stops(panel)
	_check(stops.has(_owner(tree)) and _owner(tree) != panel.back_button(), "%s: the hand on a slip (on %s)" % [size, _name(_owner(tree))])
	if size == "1440×810":
		_check(panel.hosted() and panel.paper().across() == 2, "%s: the page's slips two across" % size)
	await _walk(tree, panel, stops, size + " 存档")
	await _press_from(tree, stops[0], JOY_BUTTON_RIGHT_SHOULDER)
	_check(_owner(tree) == stops[0] and session.shared_ui().menu.current_tab() == GameMenu.Tab.SYSTEM, "%s: RB does not switch the page under the slips" % size)
	# B: back on 存档.
	await _press_from(tree, stops[0], JOY_BUTTON_B)
	await _frames(tree, 2)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.PAUSED and not panel.visible and not page.paper.choosing(), "%s: B from the slips: the pause again, the slips at rest" % size)
	_check(_owner(tree) == shell.save_button, "%s: B from the slips puts the hand back on 存档 (on %s)" % [size, _name(_owner(tree))])
	# A on an empty slot saves there: the hand back on 继续 when it is written.
	await _press_from(tree, shell.save_button, JOY_BUTTON_A)
	await _frames(tree, 2)
	var row: int = _row_of(shell, slot)
	_check(row >= 0 and not panel.buttons()[row].disabled, "%s: %s is on the list, open" % [size, slot])
	if row >= 0:
		await _press_from(tree, panel.buttons()[row], JOY_BUTTON_A)
		await _until(tree, func() -> bool: return shell.shell_state().mode() == ApplicationShellState.Mode.PAUSED)
		await _frames(tree, 3)
		_check(shell.last_result() != null and shell.last_result().succeeded() and files.files.has(profile.for_slot(slot).canonical_path()), "%s: A on the empty %s saves there" % [size, slot])
		_check(not shell.result_overlay.visible and _owner(tree) == shell.resume_button, "%s: saved: no box, the hand on 继续 (on %s)" % [size, _name(_owner(tree))])
	# Hold ← on slot 1 (the autosave beside it in two columns is disabled).
	# The repeat would select 覆盖 after the prompt opens, even though it began on 取消.
	await _press_from(tree, shell.save_button, JOY_BUTTON_A)
	var target: Button = panel.buttons()[0]
	target.grab_focus()
	var held := InputEventJoypadButton.new()
	held.button_index = JOY_BUTTON_DPAD_LEFT
	held.pressed = true
	Input.parse_input_event(held)
	await _frames(tree, 2)
	await _press(tree, JOY_BUTTON_A)
	var safe: bool = true
	for frame: int in 40:
		await tree.process_frame
		safe = safe and _owner(tree) == shell.cancel_button
	held = held.duplicate()
	held.pressed = false
	Input.parse_input_event(held)
	await _frames(tree, 2)
	_check(safe and panel.note().visible, "%s: a direction held on the slip never selects 覆盖" % size)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(_owner(tree) == shell.cancel_button, "%s: right stops on 取消" % size)
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(_owner(tree) == shell.confirm_button, "%s: fresh left reaches 覆盖" % size)
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(_owner(tree) == shell.confirm_button, "%s: left stops on 覆盖" % size)
	await _press(tree, JOY_BUTTON_B)
	_check(_owner(tree) == target and panel.visible, "%s: B backs out without overwriting" % size)
	await _press(tree, JOY_BUTTON_B)
	# 读档: the same slips to read; B back on 读档.
	await _press_from(tree, shell.pause_load_button, JOY_BUTTON_A)
	await _frames(tree, 2)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.SLOT_LIST and _on_paper(shell, page) and panel.paper().purpose() == SystemPaper.Purpose.LOAD, "%s: A on 读档 opens the slips to read" % size)
	stops = _stops(panel)
	_check(stops.has(_owner(tree)) and _owner(tree) != panel.back_button(), "%s: 读档: the hand on a slip (on %s)" % [size, _name(_owner(tree))])
	await _walk(tree, panel, stops, size + " 读档")
	await _press_from(tree, panel.buttons()[row], JOY_BUTTON_A)
	_check(_owner(tree) == shell.cancel_button and panel.asked() == row, "%s: load defaults to 取消" % size)
	await _press(tree, JOY_BUTTON_START)
	_check(_owner(tree) == shell.cancel_button and panel.asked() == row and tree.paused, "%s: Start cannot resume through a question" % size)
	await _press(tree, JOY_BUTTON_B)
	_check(_owner(tree) == panel.buttons()[row] and shell.shell_state().mode() == ApplicationShellState.Mode.SLOT_LIST and tree.paused, "%s: B only closes the question, returning to the same slip" % size)
	await _press_from(tree, stops[0], JOY_BUTTON_B)
	await _frames(tree, 2)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.PAUSED and _owner(tree) == shell.pause_load_button, "%s: B from the slips to read puts the hand back on 读档 (on %s)" % [size, _name(_owner(tree))])
	# 设置: B back on 设置.
	await _press_from(tree, shell.pause_settings_button, JOY_BUTTON_A)
	await _frames(tree, 2)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.SETTINGS, "%s: A on 设置 opens it" % size)
	await _press(tree, JOY_BUTTON_B)
	await _frames(tree, 2)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.PAUSED and _owner(tree) == shell.pause_settings_button, "%s: B from 设置 puts the hand back on 设置 (on %s)" % [size, _name(_owner(tree))])
	# Closed and opened again: 继续, not the plaque last left.
	_check(shell.request_resume(), "%s: resume" % size)
	await _frames(tree, 3)
	_check(shell.request_pause(), "%s: the pause again" % size)
	await _frames(tree, 4)
	_check(_owner(tree) == shell.resume_button, "%s: a pause opened again starts on 继续 (on %s)" % [size, _name(_owner(tree))])
	_check(shell.request_resume(), "%s: resume again" % size)
	await _frames(tree, 3)


func _test_title(tree: SceneTree, shell: ApplicationShellController) -> void:
	_check(shell.request_pause() and shell.request_return_to_main_menu() and shell.confirm_current_result(), "返回主菜单")
	await _until(tree, func() -> bool: return shell.shell_state().mode() == ApplicationShellState.Mode.MAIN_MENU)
	await _frames(tree, 4)
	var panel: SlotListPanel = shell.slot_panel
	_check(not shell.load_button.disabled, "the title's 读取存档 can be pressed (saves were made)")
	await _press_from(tree, shell.load_button, JOY_BUTTON_A)
	await _frames(tree, 2)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.SLOT_LIST and panel.visible and not panel.hosted() and panel.paper().slips_only and panel.paper().is_visible_in_tree(), "the title: A on 读取存档 brings the sheet in")
	var stops: Array[Control] = _stops(panel)
	_check(stops.has(_owner(tree)) and _owner(tree) != panel.back_button(), "the title: the hand on a slip (on %s)" % _name(_owner(tree)))
	await _walk(tree, panel, stops, "title 读取存档")
	await _press_from(tree, stops[0], JOY_BUTTON_B)
	await _frames(tree, 2)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.MAIN_MENU and _owner(tree) == shell.load_button, "the title: B puts the hand back on 读取存档 (on %s)" % _name(_owner(tree)))


## From every stop each D-pad press lands on a stop (a slip that can be picked, or 返回), never
## against the press (↓ to a stop higher up, ↑ to one lower down: no going round), and walking
## reaches every one of them.
func _walk(tree: SceneTree, panel: SlotListPanel, stops: Array[Control], what: String) -> void:
	var seen: Array[Control] = [stops[0]]
	var queue: Array[Control] = [stops[0]]
	var strays: Array[String] = []
	var against: Array[String] = []
	while not queue.is_empty():
		var from: Control = queue.pop_front()
		for button: JoyButton in DIRECTIONS:
			await _press_from(tree, from, button)
			var landed: Control = _owner(tree)
			if not stops.has(landed):
				strays.append("%s %s → %s" % [_name(from), NAMES[button], _name(landed)])
				continue
			var delta: Vector2 = landed.get_global_rect().get_center() - from.get_global_rect().get_center()
			var rise: float = delta.y
			if button in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT] and landed != from:
				if absf(rise) > 1.0 or (button == JOY_BUTTON_DPAD_LEFT) != (delta.x < 0.0):
					against.append("%s %s → %s" % [_name(from), NAMES[button], _name(landed)])
			if (button == JOY_BUTTON_DPAD_DOWN and rise < -1.0) or (button == JOY_BUTTON_DPAD_UP and rise > 1.0):
				against.append("%s %s → %s" % [_name(from), NAMES[button], _name(landed)])
			if not seen.has(landed):
				seen.append(landed)
				queue.append(landed)
	_check(strays.is_empty(), "%s: no press leaves the slips and 返回: %s" % [what, strays])
	_check(against.is_empty(), "%s: no press goes against its direction: %s" % [what, against])
	_check(seen.size() == stops.size(), "%s: the pad reaches every slip that can be picked and 返回 (%d of %d)" % [what, seen.size(), stops.size()])
	_check(panel.visible, "%s: walking does not close the list" % what)


## The slips that can be picked, and 返回.
func _stops(panel: SlotListPanel) -> Array[Control]:
	var stops: Array[Control] = []
	for button: Button in panel.buttons():
		if not button.disabled:
			stops.append(button)
	stops.append(panel.back_button())
	return stops


## The slips lie on the page's paper where the page shows it, else on the panel's own sheet.
func _on_paper(shell: ApplicationShellController, page: SystemPage) -> bool:
	var panel: SlotListPanel = shell.slot_panel
	if page.paper_shown() and page.paper.is_visible_in_tree():
		return panel.hosted() and panel.paper() == page.paper and page.paper.choosing()
	return not panel.hosted() and panel.paper().slips_only and panel.paper().is_visible_in_tree()


func _row_of(shell: ApplicationShellController, slot: StringName) -> int:
	var panel: SlotListPanel = shell.slot_panel
	for index: int in panel.paper().slip_count():
		if panel.paper().slip_row(index).slot_id == slot:
			return index
	return -1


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
	var button := control as Button
	return "%s「%s」" % [control.name, button.text.left(12) if button != null else ""]


func _until(tree: SceneTree, done: Callable, limit: int = 3000) -> void:
	var frames: int = 0
	while not done.call() and frames < limit:
		frames += 1
		await tree.process_frame


func _frames(tree: SceneTree, count: int = 3) -> void:
	for _frame: int in count:
		await tree.process_frame


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append(message)
