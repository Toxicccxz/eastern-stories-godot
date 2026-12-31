extends RefCounted

## Keyboard and pad paths through the shell with real input events (审查修补 M, 2026-11-12):
## a card (the opening card, 拜师) paused and resumed still takes Enter / Space / A; the
## window losing its focus pauses the game and keeps a pad from steering it; Esc during the
## dialogue box, a scripted scene and the epilogue opens 系统 over them and they resume where
## they were.

const ShellTests := preload("res://tests/application/application_shell_test.gd")
const SHELL_SCENE: PackedScene = preload("res://scenes/application/application_shell.tscn")

var _count: int = 0
var _failures: Array[String] = []


## A desktop window in a headless run (MobileLifecycleCapability.desktop_focus() is off there).
class DesktopWindow extends MobileLifecycleCapability:
	func enabled() -> bool:
		return false

	func desktop_focus() -> bool:
		return true


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_focus_pause_setting()
	_test_dialogue_auto_setting()
	_test_key_names()
	var shell: ApplicationShellController = await _start(tree, "input-paths")
	if shell != null:
		await _test_card_after_pause(tree, shell)
		await _test_exploration_zoom(tree, shell)
		await _test_pause_in_dialogue(tree, shell)
		await _test_pause_in_scene(tree, shell)
		await _test_window_focus(tree, shell)
		await _test_walk_by_position(tree, shell)
		await _test_run_input(tree)
		await _test_glide_input(tree, shell)
		await _test_key_page(tree, shell)
		await _test_pause_in_epilogue(tree, shell)
		shell.queue_free()
		await tree.process_frame
	InputDevices.shared().set_kind(InputDevices.Kind.KEYBOARD_MOUSE)
	return {"assertions": _count, "failures": _failures.duplicate()}


## A New Game through the shell, the opening card left on.
func _start(tree: SceneTree, slot: String) -> ApplicationShellController:
	var shell: ApplicationShellController = SHELL_SCENE.instantiate()
	_check(shell.configure_before_start(GameSaveStorageProfile.isolated_test(slot), ShellTests.MemoryFiles.new(), null, ShellTests.MemoryFiles.new()), "shell configures")
	tree.root.add_child(shell)
	await _frames(tree, 3)
	shell.runtime_host().opening_card = true
	_check(shell.request_new_game_from_menu(), "New Game")
	shell.player_name_edit.text = "按键"
	shell.select_new_game_gender(CharacterState.GENDER_FEMALE)
	_check(shell.submit_new_game_setup(), "the journey starts")
	await _frames(tree, 3)
	if shell.shell_state().mode() == ApplicationShellState.Mode.RESULT:
		shell.confirm_current_result()
		await _frames(tree, 3)
	var session: WorldSessionController = shell.runtime_host().current_session()
	_check(session != null and session.shared_ui() != null, "playing")
	if session == null or session.shared_ui() == null:
		shell.queue_free()
		return null
	await _frames(tree, 3)
	return shell


## Paused over a card and resumed, Enter / Space / A still press 继续 (it had lost the focus
## and the confirm went to the HUD under the card): keys and pad, the opening card and a
## card put up while playing (拜师's).
func _test_card_after_pause(tree: SceneTree, shell: ApplicationShellController) -> void:
	var session: WorldSessionController = shell.runtime_host().current_session()
	var overlay: PlayerLifeOverlay = session.shared_ui().life_overlay
	_check(overlay.card_shown(), "the opening card is up")
	await _key(tree, KEY_Z, true)
	_check(not (session.active_map().get_node("MapView") as WorldVoxelView).exploration_close, "the opening card keeps Z from the world")
	var opening := overlay._opening
	_check(opening != null and opening.visible, "the story has its own scroll")
	var body := opening.scroll.get_child(0) as VBoxContainer
	var story: OpeningDefinition = GameContent.catalog().opening()
	_check(body.get_child_count() == story.paragraphs.size(), "every paragraph has a line of its own")
	for i: int in story.paragraphs.size():
		var label := body.get_child(i) as Label
		_check(label.text == OpeningDefinition.INDENT + tr(story.paragraphs[i]), "opening paragraph %d" % i)
		_check(label.get_theme_font("font") == GameTheme.text_font() and label.get_theme_font_size("font_size") == GameTheme.BODY_SIZE, "opening paragraph %d uses the UI pixel face and size" % i)
	tree.root.content_scale_factor = ApplicationUiScale.pixel_factor(100, Vector2i(1280, 720), Vector2i(1280, 720))
	await _frames(tree, 4)
	var bar := opening.scroll.get_v_scroll_bar()
	_check(bar.max_value <= bar.page, "the full story fits at the 720p pixel step: %s / %s" % [bar.max_value, bar.page])
	# A small screen (owner 2026-11-22: the card ran off a phone): the card narrows and its text
	# scrolls, 继续 stays on the screen.
	tree.root.content_scale_factor = 2.0
	await _frames(tree, 3)
	var screen := Rect2(Vector2.ZERO, tree.root.get_visible_rect().size)
	var card: Rect2 = opening._sheet.get_global_rect()
	_check(screen.encloses(card) and screen.encloses(opening.proceed.get_global_rect()), "on a small screen the card fits: %s in %s" % [card, screen])
	_check(opening.scroll.get_v_scroll_bar().max_value > opening.scroll.get_v_scroll_bar().page, "its long text scrolls")
	tree.root.content_scale_factor = 1.0
	await _frames(tree, 3)
	_check(Rect2(Vector2.ZERO, tree.root.get_visible_rect().size).encloses(opening._sheet.get_global_rect()), "and fits the full screen")
	var cases: Array[Array] = [
		["keys, the opening card", false, ""],
		["pad, a card while playing", true, "柳淳风收下了你。\n\n你成了封山剑派第十四代弟子。"],
		["keys, a card while playing", false, "柳淳风收下了你。"],
		["E, a card while playing", false, "柳淳风收下了你。"],
	]
	for case: Array in cases:
		var label: String = case[0]
		var pad: bool = case[1]
		if not String(case[2]).is_empty():
			session.shared_ui().show_card(case[2])
			await _frames(tree, 2)
		_check(overlay.card_shown(), "%s: the card is up" % label)
		var proceed: Button = overlay._continue if overlay._opening == null else overlay._opening.proceed
		_check((overlay._opening != null) == String(case[2]).is_empty(), "%s: only the story uses the scroll" % label)
		await _frames(tree, 2)
		_check(tree.root.gui_get_focus_owner() == proceed, "%s: 继续 has the focus as it comes up" % label)
		if pad:
			await _joy(tree, JOY_BUTTON_BACK)
		else:
			await _key(tree, KEY_ESCAPE)
		_check(shell.shell_state().mode() == ApplicationShellState.Mode.PAUSED, "%s: paused over the card" % label)
		if pad:
			await _joy(tree, JOY_BUTTON_BACK)
		else:
			await _key(tree, KEY_ESCAPE)
		await _frames(tree, 2)
		_check(shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING, "%s: resumed" % label)
		_check(tree.root.gui_get_focus_owner() == proceed, "%s: 继续 has the focus again: %s" % [label, tree.root.gui_get_focus_owner()])
		if pad:
			await _joy(tree, JOY_BUTTON_A)
		elif label.begins_with("E"):
			await _key(tree, KEY_E, true)
		elif not String(case[2]).is_empty():
			await _key(tree, KEY_SPACE)
		else:
			await _key(tree, KEY_ENTER)
		await _frames(tree, 2)
		_check(not overlay.card_shown() and not session.world_time_held(), "%s: confirm closes the card" % label)
		_check(not session.shared_ui().interaction_open(), "%s: and nothing under it was interacted with" % label)


func _test_exploration_zoom(tree: SceneTree, shell: ApplicationShellController) -> void:
	var session: WorldSessionController = shell.runtime_host().current_session()
	var view := session.active_map().get_node("MapView") as WorldVoxelView
	await _key(tree, KEY_Z, true)
	_check(view.exploration_close, "Z zooms in while walking")
	session.shared_ui().menu.open(GameMenu.Tab.CHARACTER)
	await _joy(tree, JOY_BUTTON_LEFT_STICK)
	_check(session.shared_ui().menu.is_presented() and view.exploration_close, "the menu keeps the stick press from the world")
	session.shared_ui().menu.close()
	await _joy(tree, JOY_BUTTON_LEFT_STICK)
	_check(not view.exploration_close, "pressing the left stick zooms out")


## A key event whose keycode and physical keycode differ (AZERTY's Z at QWERTY's W) walks by
## its position: up.
func _test_walk_by_position(tree: SceneTree, shell: ApplicationShellController) -> void:
	var session: WorldSessionController = shell.runtime_host().current_session()
	var map := session.active_map() as WorldMapController
	var body: Node2D = map.runtime_player_body()
	var before: Vector2 = body.global_position
	var down := InputEventKey.new()
	down.physical_keycode = KEY_W
	down.keycode = KEY_Z
	down.unicode = "z".unicode_at(0)
	down.pressed = true
	_check(InputMap.event_is_action(down, &"move_up", true) and not InputMap.event_is_action(down, &"move_down", true), "Z typed at W's place is 走 up")
	Input.parse_input_event(down)
	for frame: int in 20:
		await tree.physics_frame
	var up := down.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(tree, 2)
	_check(body.global_position.y < before.y - 1.0, "and the player walked up: %s → %s" % [before, body.global_position])


func _test_run_input(tree: SceneTree) -> void:
	var shift := InputEventKey.new()
	shift.keycode = KEY_SHIFT
	shift.pressed = true
	Input.parse_input_event(shift)
	var direction := InputEventKey.new()
	direction.physical_keycode = KEY_W
	direction.keycode = KEY_Z
	direction.shift_pressed = true
	direction.pressed = true
	Input.parse_input_event(direction)
	await tree.process_frame
	_check(Input.is_action_pressed(&"run") and Input.is_action_pressed(&"move_up"), "Shift + the W position runs up")
	var release := shift.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)
	await tree.process_frame
	_check(not Input.is_action_pressed(&"run") and Input.is_action_pressed(&"move_up"), "releasing Shift alone keeps walking")
	var stop := direction.duplicate() as InputEventKey
	stop.pressed = false
	stop.shift_pressed = false
	Input.parse_input_event(stop)
	Input.parse_input_event(_motion(JOY_AXIS_TRIGGER_RIGHT, 1.0))
	await tree.process_frame
	_check(Input.is_action_pressed(&"run") and not Input.is_action_pressed(&"move_up"), "RT runs without steering")
	Input.parse_input_event(_motion(JOY_AXIS_TRIGGER_RIGHT, 0.0))
	await tree.process_frame
	_check(not Input.is_action_pressed(&"run"), "releasing RT stops running")


func _test_glide_input(tree: SceneTree, shell: ApplicationShellController) -> void:
	var session: WorldSessionController = shell.runtime_host().current_session()
	var ui := session.shared_ui()
	var map := session.active_map() as WorldMapController
	var body := map.runtime_player_body()
	var bar := ui.stamina_bar
	_check(not bar.visible, "full breath leaves the view clear")
	Input.parse_input_event(_motion(JOY_AXIS_TRIGGER_LEFT, 1.0))
	await tree.process_frame
	_check(Input.is_action_pressed(&"glide") and not Input.is_action_pressed(&"run"), "LT asks for lightness only")
	Input.parse_input_event(_motion(JOY_AXIS_TRIGGER_LEFT, 0.0))
	await tree.process_frame
	_check(not Input.is_action_pressed(&"glide"), "LT released")
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	space.pressed = true
	Input.parse_input_event(space)
	await tree.process_frame
	_check(Input.is_action_pressed(&"glide") and not body.gliding, "Space alone takes no stride")
	Input.action_press(&"move_down")
	await _frames(tree, 5)
	_check(body.gliding and body.stamina_fraction() < 1.0 and bar.visible, "a stride with Space spends breath and shows the bar")
	_check(bar.position.y > map.screen_position(body.global_position).y and bar.mouse_filter == Control.MOUSE_FILTER_IGNORE, "the stroke is below the feet and takes no clicks")
	Input.action_release(&"move_down")
	var release := space.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)
	await _frames(tree, 2)
	_check(not ui.interaction_open() and not body.gliding and bar.visible, "release leaves the bar while recovering")
	ui.menu.open(GameMenu.Tab.CHARACTER)
	await _frames(tree, 2)
	_check(not bar.visible, "the menu hides the stroke")
	ui.menu.close()
	await _frames(tree, 60)
	_check(body.stamina_fraction() == 1.0 and not bar.visible, "the bar fades at full breath")


## Esc in the dialogue box opens 系统 (it was dead there); the box stands where it was and
## E goes on once the game resumes. Back on a pad does the same.
func _test_pause_in_dialogue(tree: SceneTree, shell: ApplicationShellController) -> void:
	var session: WorldSessionController = shell.runtime_host().current_session()
	var box: WorldDialogueBox = session.shared_ui().dialogue_box
	var lines: Array[String] = ["第一句话。", "第二句话。", "第三句话。"]
	box.say("说书人", lines)
	await _frames(tree, 2)
	box.finish_typing()
	_check(box.is_open() and box.line() == "第一句话。", "the dialogue box reads its first line: %s" % box.line())
	await _key(tree, KEY_Z, true)
	_check(not (session.active_map().get_node("MapView") as WorldVoxelView).exploration_close, "Z leaves the dialogue shot alone")
	await _key(tree, KEY_ESCAPE)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.PAUSED and session.shared_ui().menu.is_presented(), "Esc in the dialogue box: 系统")
	await _key(tree, KEY_E, true)
	_check(box.line() == "第一句话。", "E under 系统 does not read on")
	await _key(tree, KEY_ESCAPE)
	await _frames(tree, 2)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING and box.is_open() and box.line() == "第一句话。", "Esc again: back, the box where it was")
	await _key(tree, KEY_E, true)
	box.finish_typing()
	_check(box.line() == "第二句话。", "E reads on: %s" % box.line())
	await _joy(tree, JOY_BUTTON_BACK)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.PAUSED, "Back on a pad: 系统 too")
	await _joy(tree, JOY_BUTTON_BACK)
	await _frames(tree, 2)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING and box.line() == "第二句话。", "and back")
	await _key(tree, KEY_SPACE)
	box.finish_typing()
	_check(box.line() == "第三句话。", "Space still confirms in dialogue")
	box.close()
	await _frames(tree, 2)
	# A conversation the box hosts (打听's topics) is still left with Esc, not paused over.
	var topics := VBoxContainer.new()
	var topic := Button.new()
	topic.text = "近况"
	topics.add_child(topic)
	box.host("说书人", topics)
	await _frames(tree, 2)
	topic.grab_focus()
	_check(box.is_open() and box.hosting(), "the box hosts the topics")
	await _key(tree, KEY_ESCAPE)
	await _frames(tree, 2)
	_check(not box.is_open() and shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING, "Esc leaves the conversation (告辞), no pause")
	topics.queue_free()
	await _frames(tree, 2)


## Esc during a scripted scene: 系统 over it, saving still not offered; the scene stands still
## (the tree is paused) and goes on after.
func _test_pause_in_scene(tree: SceneTree, shell: ApplicationShellController) -> void:
	var session: WorldSessionController = shell.runtime_host().current_session()
	session.hold_scene(true)
	await _frames(tree, 2)
	await _joy(tree, JOY_BUTTON_LEFT_STICK)
	_check(not (session.active_map().get_node("MapView") as WorldVoxelView).exploration_close, "a stick press leaves a scene's shot alone")
	await _key(tree, KEY_ESCAPE)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.PAUSED, "Esc during a scene: 系统")
	_check(tree.paused, "the scene stands still behind it")
	_check(OldPineSaveEligibility.inspect(session).outcome == OldPineSaveEligibilityResult.Outcome.SCENE_RUNNING, "saving stays unavailable during a scene")
	await _key(tree, KEY_ESCAPE)
	await _frames(tree, 2)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING and session.scene_held() and not tree.paused, "back in the scene")
	session.hold_scene(false)
	await _frames(tree, 2)


## Esc during the ending told over the 沙盘 (it took every key): 系统 over it, the card stays;
## the hint shows the device's key for 继续, not a written E.
func _test_pause_in_epilogue(tree: SceneTree, shell: ApplicationShellController) -> void:
	var session: WorldSessionController = shell.runtime_host().current_session()
	var overlay: EpilogueOverlay = session.shared_ui().epilogue
	_check(not overlay.hint.text.contains("E") and InputGlyphBinding.action_of(overlay.hint) == &"interact", "继续 carries the device's glyph: '%s'" % overlay.hint.text)
	session.play_epilogue(&"ending")
	for frame: int in 120:
		if overlay.readable():
			break
		await _frames(tree, 1)
	_check(overlay.active() and overlay.card_index() == 0, "the ending is told: card %d" % overlay.card_index())
	await _key(tree, KEY_ESCAPE)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.PAUSED and session.shared_ui().menu.is_presented(), "Esc during the ending: 系统")
	await _key(tree, KEY_E, true)
	_check(overlay.card_index() == 0, "E under 系统 turns no card")
	await _key(tree, KEY_ESCAPE)
	await _frames(tree, 2)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING and overlay.card_index() == 0, "back on the same card")
	await _key(tree, KEY_M, true)
	_check(session.shared_ui().menu.is_presented(), "M opens the menu over the ending")
	await _key(tree, KEY_E, true)
	_check(overlay.card_index() == 0, "the ending takes no key while the menu is up")
	session.shared_ui().menu.dismiss()
	await _frames(tree, 2)
	await _key(tree, KEY_E, true)
	_check(overlay.card_index() == 1, "E turns the card again: %d" % overlay.card_index())


## 切出窗口时暂停 is kept with the settings (version 13), on by default; an older file reads on.
func _test_focus_pause_setting() -> void:
	_check(ApplicationSettingsSnapshot.defaults().pause_on_focus_loss(), "切出窗口时暂停 is on by default")
	var files := ShellTests.MemoryFiles.new()
	var repository := ApplicationSettingsRepository.new(files)
	_check(repository.write(ApplicationSettingsSnapshot.defaults().with_pause_on_focus_loss(false)).succeeded(), "written")
	var text: String = files.files[ApplicationSettingsRepository.SETTINGS_PATH].get_string_from_utf8()
	var back: ApplicationSettingsResult = repository.load()
	_check(back.succeeded() and not back.snapshot().pause_on_focus_loss() and text.contains("pause_on_focus_loss=false"), "off is kept: %s" % text)
	_check(back.snapshot().with_ui_scale(150).pause_on_focus_loss() == false, "another setting changed keeps it")
	var lines := PackedStringArray()
	for line: String in text.replace("schema_version=%d" % ApplicationSettingsSnapshot.SCHEMA_VERSION, "schema_version=12").split("\n"):
		if not line.begins_with("pause_on_focus_loss=") and not line.begins_with("dialogue_auto=") and not line.begins_with("martial_chart=") and not line.begins_with("newcomer_tips=") and not line.begins_with("tips_learned=") and not line.begins_with("music_volume=") and not line.begins_with("effects_volume=") and not line.begins_with("ambience_volume="):
			lines.append(line)
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = "\n".join(lines).to_utf8_buffer()
	var old: ApplicationSettingsResult = repository.load()
	_check(old.succeeded() and old.snapshot().pause_on_focus_loss(), "a version 12 file reads as on")


## 对白自动继续 is kept with the settings (version 14), on by default; an older file reads on.
func _test_dialogue_auto_setting() -> void:
	var files := ShellTests.MemoryFiles.new()
	var repository := ApplicationSettingsRepository.new(files)
	_check(repository.write(ApplicationSettingsSnapshot.defaults().with_dialogue_auto(false)).succeeded(), "written")
	var text: String = files.files[ApplicationSettingsRepository.SETTINGS_PATH].get_string_from_utf8()
	var back: ApplicationSettingsResult = repository.load()
	_check(back.succeeded() and not back.snapshot().dialogue_auto() and text.contains("dialogue_auto=false"), "对白自动继续 off is kept: %s" % text)
	_check(back.snapshot().with_ui_scale(150).dialogue_auto() == false and back.snapshot().with_pause_on_focus_loss(false).dialogue_auto() == false, "another setting changed keeps it")
	var lines := PackedStringArray()
	for line: String in text.replace("schema_version=%d" % ApplicationSettingsSnapshot.SCHEMA_VERSION, "schema_version=13").split("\n"):
		if not line.begins_with("dialogue_auto=") and not line.begins_with("martial_chart=") and not line.begins_with("newcomer_tips=") and not line.begins_with("tips_learned=") and not line.begins_with("music_volume=") and not line.begins_with("effects_volume=") and not line.begins_with("ambience_volume="):
			lines.append(line)
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = "\n".join(lines).to_utf8_buffer()
	var old: ApplicationSettingsResult = repository.load()
	_check(old.succeeded() and old.snapshot().dialogue_auto(), "a version 13 file reads as on")


## The letter keys are bound by position; the glyph names the letter (here, QWERTY's).
## Every A to Z key event in the game's actions has no keycode and a physical one
## (21 actions have one; a binding written by key would print and act wrong on AZERTY).
func _test_key_names() -> void:
	var lettered: Array[StringName] = []
	for action: StringName in InputMap.get_actions():
		if String(action).begins_with("ui_"):
			continue # Godot's own text and dialog shortcuts (Ctrl+C and so on), not the game's.
		for event: InputEvent in InputMap.action_get_events(action):
			var key := event as InputEventKey
			if key == null:
				continue
			var letter: bool = (key.keycode >= KEY_A and key.keycode <= KEY_Z) or (key.physical_keycode >= KEY_A and key.physical_keycode <= KEY_Z)
			if not letter:
				continue
			if not lettered.has(action):
				lettered.append(action)
			_check(key.keycode == KEY_NONE and key.physical_keycode >= KEY_A and key.physical_keycode <= KEY_Z, "%s: a letter by position only (keycode %d, physical %d)" % [action, key.keycode, key.physical_keycode])
	_check(lettered.size() == 21, "21 actions have a letter key: %s" % [lettered])
	# A key cap prints what the key types: the punctuation an AZERTY layout has where QWERTY's
	# letters are shows as itself, not by its English name.
	var caps: Dictionary[Key, String] = {
		KEY_COMMA: ",", KEY_PERIOD: ".", KEY_SEMICOLON: ";", KEY_COLON: ":", KEY_APOSTROPHE: "'",
		KEY_BRACKETLEFT: "[", KEY_SLASH: "/", KEY_A: "A", KEY_Z: "Z", 0xE9 as Key: "É",
		KEY_ESCAPE: "Esc", KEY_SPACE: "Space", KEY_UP: "Up", KEY_F1: "F1", KEY_PAGEUP: "PgUp",
	}
	for code: Key in caps:
		_check(InputGlyphs.key_text(code) == caps[code], "key cap for %d: %s, not %s" % [code, caps[code], InputGlyphs.key_text(code)])
	_check(InputGlyphs.key_names(&"move_up") == PackedStringArray(["W", "Up"]), "走 up: W / Up: %s" % [InputGlyphs.key_names(&"move_up")])
	_check(InputGlyphs.pad_names(&"interact", InputDevices.PadStyle.XBOX) == PackedStringArray(["A"]) and InputGlyphs.pad_names(&"interact", InputDevices.PadStyle.PLAYSTATION) == PackedStringArray(["叉"]) and InputGlyphs.pad_names(&"interact", InputDevices.PadStyle.NINTENDO) == PackedStringArray(["B"]), "交互 on the three pads")
	_check(bool(ProjectSettings.get_setting("input_devices/joypads/ignore_joypad_on_unfocused_application")), "Godot drops a pad's input while the window has no focus")


## The window losing its focus: the focus pause over the game, the world held, a pad steering
## nothing; back, it stays until 继续 and says it can be turned off. With the setting off the
## game runs on, a pad still steers nothing.
func _test_window_focus(tree: SceneTree, shell: ApplicationShellController) -> void:
	var session: WorldSessionController = shell.runtime_host().current_session()
	var map := session.active_map() as WorldMapController
	shell.lifecycle_adapter().set_capability(DesktopWindow.new())
	var minutes: float = session.day_clock().day_minutes()
	tree.root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(tree, 2)
	_check(shell.focus_held() and shell.focus_layer.shown() and tree.paused and not shell.interaction_allowed(), "the window lost its focus: paused")
	var standing: Vector2 = map.runtime_player_body().global_position
	Input.parse_input_event(_motion(JOY_AXIS_LEFT_X, 1.0))
	await _frames(tree, 2)
	_check(not Input.is_action_pressed(&"move_right"), "a pad pushed in the background presses nothing")
	Input.parse_input_event(_motion(JOY_AXIS_LEFT_X, 0.0))
	tree.root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await _frames(tree, 4)
	_check(shell.interaction_allowed() and shell.focus_held() and shell.focus_layer.shown() and tree.paused, "back: still paused, the page says why")
	var note: Label = shell.focus_layer.find_child("Note", true, false) as Label
	_check(note != null and note.is_visible_in_tree() and note.text.contains("切出窗口时暂停"), "and that 设置 can turn it off")
	_check(not shell.pause_visible(), "系统 is not opened for it")
	_check(is_equal_approx(session.day_clock().day_minutes(), minutes), "no game time went by")
	await _key(tree, KEY_ESCAPE)
	await _frames(tree, 2)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING and not shell.focus_held() and not shell.focus_layer.shown() and not tree.paused, "Esc: playing again")
	_check(map.runtime_player_body().global_position == standing, "the player stood still")
	# Paused by the player first: coming back leaves it paused.
	await _key(tree, KEY_ESCAPE)
	tree.root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(tree, 2)
	tree.root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await _frames(tree, 4)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.PAUSED and not shell.focus_layer.shown(), "paused before, paused after, 系统 as it was")
	await _key(tree, KEY_ESCAPE)
	await _frames(tree, 2)
	# The setting off: the window's focus pauses nothing; the pad is still not heard.
	shell._settings_service.apply_and_persist_pause_on_focus_loss(false)
	shell._apply_focus_pause(false)
	tree.root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(tree, 2)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING and not tree.paused, "切出窗口时暂停 off: the game runs on")
	standing = map.runtime_player_body().global_position
	Input.parse_input_event(_motion(JOY_AXIS_LEFT_X, 1.0))
	await _frames(tree, 10)
	_check(not Input.is_action_pressed(&"move_right") and map.runtime_player_body().global_position == standing, "and a pad in the background still steers nothing")
	Input.parse_input_event(_motion(JOY_AXIS_LEFT_X, 0.0))
	tree.root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await _frames(tree, 2)
	shell._settings_service.apply_and_persist_pause_on_focus_loss(true)
	shell._apply_focus_pause(true)
	shell.lifecycle_adapter().set_capability(MobileLifecycleCapability.new())


## 按键一览 from 设置 (reached from 系统) with a pad and with keys: every action, read-only;
## B / Esc close it and only it.
func _test_key_page(tree: SceneTree, shell: ApplicationShellController) -> void:
	await _key(tree, KEY_ESCAPE)
	_check(shell.request_settings_from_pause(), "系统 → 设置")
	await _frames(tree, 2)
	var book: SettingsBook = shell.settings_panel
	TestFeel.use()
	book.select_chapter(1)
	var early: Tween = book._turn
	book.select_chapter(2)
	book.select_chapter(0)
	_check(not early.is_running() and not book._leaf.visible and book._pages[0].position == SettingsBook.RIGHT and book._pages[0].modulate.a == 1.0, "rapid chapters: the last controls are readable in place")
	FocusNav.give(book.first_control())
	await _joy(tree, JOY_BUTTON_DPAD_LEFT)
	_check(tree.root.gui_get_focus_owner() == book.chapters[0], "left to the chapter list")
	await _joy(tree, JOY_BUTTON_DPAD_DOWN)
	await _joy(tree, JOY_BUTTON_A)
	await _joy(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(book.chapter == 1 and tree.root.gui_get_focus_owner() == shell.master_volume_slider, "choose sound and enter its controls")
	var volume: float = shell.master_volume_slider.value
	await _joy(tree, JOY_BUTTON_DPAD_LEFT)
	_check(shell.master_volume_slider.value < volume and tree.root.gui_get_focus_owner() == shell.master_volume_slider, "left on a slider changes the volume")
	await _joy(tree, JOY_BUTTON_DPAD_UP)
	_check(tree.root.gui_get_focus_owner() == shell.keys_button, "up from the first control reaches the bindings")
	await _joy(tree, JOY_BUTTON_A)
	var page: KeyBindingsPage = shell.key_page
	_check(page.visible and tree.root.gui_get_focus_owner() == page.back_button, "A on 按键一览: the page, 返回 focused")
	_check(KeyBindingsPage.ROWS.size() <= 2 * KeyBindingsPage.HALF and 37 + KeyBindingsPage.ROW * KeyBindingsPage.HALF <= 494, "every row has a place on the two sides: %d rows" % KeyBindingsPage.ROWS.size())
	for row: Array in KeyBindingsPage.ROWS:
		_check(page.row_text(row[0]).size() == 2, "keyboard and pad columns for %s" % row[0])
	var walk: Array[String] = page.row_text("走路")
	_check(walk.size() == 2 and walk[0] == "W / A / S / D / 方向键" and walk[1] == "LS / 十字键", "走路: keys and pad: %s" % [walk])
	_check(page.row_text("按住奔跑") == ["Shift", "RT"], "held while walking: %s" % [page.row_text("按住奔跑")])
	_check(page.row_text("按住轻功") == ["Space", "LT"], "glide while moving: %s" % [page.row_text("按住轻功")])
	var right_rows := KeyBindingsPage.ROWS.size() - KeyBindingsPage.HALF
	_check(138 + 37 + right_rows * KeyBindingsPage.ROW <= page.back_button.position.y, "the last binding clears 返回 after the book opens")
	_check(page.row_text("暂停（系统）") == ["Esc", "视图键"], "暂停: %s" % [page.row_text("暂停（系统）")])
	_check(page.row_text("镜头远近") == ["Z", "LS"], "exploration zoom: %s" % [page.row_text("镜头远近")])
	_check(page.row_text("切换视角") == ["V", "RS"] and page.row_text("地图：缩放") == ["- / =", "LT / RT"] and page.row_text("地图：移动") == ["—", "LS"], "the view key and the map's: %s %s" % [page.row_text("切换视角"), page.row_text("地图：缩放")])
	_check(page.row_text("战斗：按住看招名") == ["Alt", "LT"], "the key that writes the moves' names: %s" % [page.row_text("战斗：按住看招名")])
	await _joy(tree, JOY_BUTTON_DPAD_UP)
	_check(tree.root.gui_get_focus_owner() == page.back_button, "the focus stays on the page")
	await _joy(tree, JOY_BUTTON_B)
	_check(not page.visible and shell.shell_state().mode() == ApplicationShellState.Mode.SETTINGS and tree.root.gui_get_focus_owner() == shell.keys_button, "B: back to 设置, on 按键一览")
	_check(not book._leaf.visible and book._stage.modulate.a >= 0.8 and book.chapter == 1, "back to the sound chapter without a fresh opening")
	TestFeel.restore()
	await _key(tree, KEY_ENTER)
	_check(page.visible, "Enter opens it")
	# Away to another window and back: the page keeps the focus (设置 under it is hidden).
	shell.lifecycle_adapter().set_capability(DesktopWindow.new())
	tree.root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(tree, 2)
	tree.root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await _frames(tree, 4)
	shell.lifecycle_adapter().set_capability(MobileLifecycleCapability.new())
	_check(page.visible and tree.root.gui_get_focus_owner() == page.back_button, "back from another window: the focus still on the page: %s" % tree.root.gui_get_focus_owner())
	await _key(tree, KEY_ESCAPE)
	_check(not page.visible and shell.shell_state().mode() == ApplicationShellState.Mode.SETTINGS, "Esc closes the page only")
	await _key(tree, KEY_ESCAPE)
	await _frames(tree, 2)
	await _key(tree, KEY_ESCAPE)
	await _frames(tree, 2)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING, "back to playing")


# --- helpers -------------------------------------------------------------------------

func _motion(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	return event


func _key(tree: SceneTree, keycode: Key, physical: bool = false) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		if physical:
			event.physical_keycode = keycode
		event.keycode = keycode
		event.pressed = pressed
		Input.parse_input_event(event)
		await tree.process_frame
	await tree.process_frame


func _joy(tree: SceneTree, button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await tree.process_frame
	await tree.process_frame


func _frames(tree: SceneTree, count: int) -> void:
	for i: int in count:
		await tree.process_frame


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append(message)
