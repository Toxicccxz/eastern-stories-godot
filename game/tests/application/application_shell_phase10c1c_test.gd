extends RefCounted

const SHELL_SCENE: PackedScene = preload(
	"res://scenes/application/application_shell.tscn"
)

class MemoryFiles extends SaveFileOperations:
	var files: Dictionary[String, PackedByteArray] = {}
	var read_error: int = OK
	var write_error: int = OK
	var directory_error: int = OK

	func file_exists(path: String) -> bool:
		return files.has(path)

	func make_directory_recursive(_path: String) -> int:
		return directory_error

	func read_bytes(path: String, maximum_bytes: int) -> SaveFileReadResult:
		if read_error != OK:
			return SaveFileReadResult.new(read_error)
		if not files.has(path):
			return SaveFileReadResult.new(ERR_FILE_NOT_FOUND)
		var bytes: PackedByteArray = files[path]
		if bytes.size() > maximum_bytes:
			return SaveFileReadResult.new(SaveFileReadResult.ERROR_FILE_TOO_LARGE)
		return SaveFileReadResult.new(OK, bytes.duplicate(), bytes.size())

	func write_bytes(path: String, bytes: PackedByteArray) -> int:
		if write_error != OK:
			return write_error
		files[path] = bytes.duplicate()
		return OK

	func rename_file(from_path: String, to_path: String) -> int:
		if not files.has(from_path):
			return ERR_FILE_NOT_FOUND
		files[to_path] = files[from_path]
		files.erase(from_path)
		return OK

	func remove_file(path: String) -> int:
		files.erase(path)
		return OK


class FakeWindowCapability extends ApplicationWindowModeCapability:
	var editable: bool = true
	var mode: int = ApplicationWindowMode.Value.WINDOWED
	var fail_apply: bool = false
	var apply_calls: Array[int] = []
	var ui_scale: int = ApplicationUiScale.DEFAULT
	var exclusive: bool = true
	## The monitor and Steam's SteamDeck variable a first start reads.
	var screen: Vector2i = Vector2i(1920, 1080)
	var deck: String = ""
	## 窗口's room (resolution_room); zero: not measured.
	var window_room: Vector2i = Vector2i.ZERO

	func can_edit_window_mode() -> bool:
		return editable

	func current_window_mode() -> int:
		return mode

	func apply_window_mode(requested_mode: int) -> bool:
		apply_calls.append(requested_mode)
		if not editable or fail_apply or not ApplicationWindowMode.is_valid(requested_mode):
			return false
		mode = requested_mode
		return true

	func apply_ui_scale(percent: int) -> void:
		ui_scale = percent

	func offers_exclusive_fullscreen() -> bool:
		return exclusive

	func first_start_window_mode() -> int:
		return ApplicationWindowSize.first_mode(screen, deck)

	func resolution_room(of_mode: int) -> Vector2i:
		return window_room if of_mode == ApplicationWindowMode.Value.WINDOWED else screen


var _assertions: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_snapshot_and_repository()
	_test_service_policy()
	_test_state_model()
	await _test_main_menu_settings_and_focus(tree)
	await _test_paused_settings_freeze_and_cancel(tree)
	await _test_input_focus_cancel_and_bleed(tree)
	await _test_native_gamepad_navigation(tree)
	await _test_unsupported_capability_ui(tree)
	await _test_settings_and_game_save_separation(tree)
	await _test_valid_save_independence_and_ui_failure(tree)
	await _test_transition_input_and_save_isolation(tree)
	await _test_native_held_key_repeat(tree)
	_test_portable_bindings()
	return {"assertions": _assertions, "failures": _failures.duplicate()}


func _test_snapshot_and_repository() -> void:
	var defaults: ApplicationSettingsSnapshot = ApplicationSettingsSnapshot.defaults()
	_assert_true(defaults.is_valid(), "default settings snapshot is valid")
	_assert_eq(defaults.version(), 18, "settings schema is v18 (the language, the battle settings, borderless, the UI scale, 击倒后, 目标提示, 昼夜, 自动存档提示, 分辨率, 总音量, 战斗开场, 画质, 切出窗口时暂停, 对白自动继续, 武学谱的样子, 新手提示, 音乐与音效, 环境)")
	_assert_eq(defaults.window_mode(), ApplicationWindowMode.Value.WINDOWED, "desktop-safe default is Windowed")
	_assert_false(ApplicationSettingsSnapshot.new(ApplicationSettingsSnapshot.SCHEMA_VERSION + 1).is_valid(), "unsupported snapshot version rejects")
	_assert_eq(defaults.ui_scale(), 100, "the UI scale starts at 100%")
	_assert_false(defaults.with_ui_scale(110).is_valid(), "a UI scale off the list rejects")
	_assert_false(ApplicationSettingsSnapshot.new(2, 99).is_valid(), "unknown window mode rejects")

	var files := MemoryFiles.new()
	var repository := ApplicationSettingsRepository.new(files)
	_assert_eq(repository.storage_path(), "user://settings/application-v1.cfg", "settings path is fixed and separate")
	_assert_eq(repository.load().outcome(), ApplicationSettingsResult.Outcome.NO_SETTINGS, "missing settings defaults")
	var write: ApplicationSettingsResult = repository.write(
		ApplicationSettingsSnapshot.new(ApplicationSettingsSnapshot.SCHEMA_VERSION, ApplicationWindowMode.Value.FULLSCREEN)
	)
	_assert_true(write.succeeded(), "valid settings write succeeds")
	var loaded: ApplicationSettingsResult = repository.load()
	_assert_true(loaded.succeeded(), "valid settings reload succeeds")
	_assert_eq(loaded.snapshot().window_mode(), ApplicationWindowMode.Value.FULLSCREEN, "window mode round-trips")

	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = "not a cfg [".to_utf8_buffer()
	_assert_eq(repository.load().outcome(), ApplicationSettingsResult.Outcome.INVALID_SETTINGS, "malformed ConfigFile rejects")
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = _config_bytes(ApplicationSettingsSnapshot.SCHEMA_VERSION + 1, "windowed")
	_assert_eq(repository.load().outcome(), ApplicationSettingsResult.Outcome.UNSUPPORTED_VERSION, "unknown schema rejects distinctly")
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = _config_bytes(1, "maximized")
	_assert_eq(repository.load().outcome(), ApplicationSettingsResult.Outcome.INVALID_SETTINGS, "unknown enum rejects")
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = _config_bytes(1, "borderless")
	_assert_eq(repository.load().outcome(), ApplicationSettingsResult.Outcome.INVALID_SETTINGS, "borderless did not exist before version 4")
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = (
		"[application]
schema_version=3
window_mode=\"fullscreen\"
language=\"\"
battle_speed=\"normal\"
hit_flash=true
".to_utf8_buffer()
	)
	var v3: ApplicationSettingsResult = repository.load()
	_assert_true(
		v3.succeeded() and v3.snapshot().window_mode() == ApplicationWindowMode.Value.BORDERLESS and v3.snapshot().ui_scale() == 100,
		"a version 3 full screen (Godot's borderless kind) reads as borderless, at 100%",
	)
	var scaled: ApplicationSettingsResult = repository.write(
		ApplicationSettingsSnapshot.defaults().with_window_mode(ApplicationWindowMode.Value.BORDERLESS).with_ui_scale(150)
	)
	var scaled_back: ApplicationSettingsResult = repository.load()
	_assert_true(
		scaled.succeeded() and scaled_back.succeeded() and scaled_back.snapshot().window_mode() == ApplicationWindowMode.Value.BORDERLESS and scaled_back.snapshot().ui_scale() == 150,
		"borderless and 150% round-trip",
	)
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = (
		"[application]
schema_version=4
window_mode=\"windowed\"
language=\"\"
battle_speed=\"normal\"
hit_flash=true
ui_scale=110
".to_utf8_buffer()
	)
	_assert_eq(repository.load().outcome(), ApplicationSettingsResult.Outcome.INVALID_SETTINGS, "a stored UI scale off the list rejects")
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = (
		"[application]
schema_version=4
window_mode=\"windowed\"
language=\"\"
battle_speed=\"normal\"
hit_flash=true
".to_utf8_buffer()
	)
	_assert_eq(repository.load().outcome(), ApplicationSettingsResult.Outcome.INVALID_SETTINGS, "version 4 must hold the UI scale")
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = (
		"[application]\nschema_version=1\nwindow_mode=1\n".to_utf8_buffer()
	)
	_assert_eq(repository.load().outcome(), ApplicationSettingsResult.Outcome.INVALID_SETTINGS, "wrong value type rejects")
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = (
		"[application]\nschema_version=1\nwindow_mode=\"windowed\"\nextra=true\n".to_utf8_buffer()
	)
	_assert_eq(repository.load().outcome(), ApplicationSettingsResult.Outcome.INVALID_SETTINGS, "unexpected key rejects")
	for invalid: String in [
		"[wrong]\nschema_version=1\nwindow_mode=\"windowed\"\n",
		"[application]\nschema_version=1\n",
		"[application]\nschema_version=\"1\"\nwindow_mode=\"windowed\"\n",
		"[application]\nschema_version=1\nwindow_mode=\"windowed\"\n[extra]\nvalue=1\n",
	]:
		files.files[ApplicationSettingsRepository.SETTINGS_PATH] = invalid.to_utf8_buffer()
		_assert_eq(repository.load().outcome(), ApplicationSettingsResult.Outcome.INVALID_SETTINGS, "strict section/key/version type rejects")
	files.read_error = ERR_CANT_OPEN
	_assert_eq(repository.load().outcome(), ApplicationSettingsResult.Outcome.READ_FAILURE, "read failure is typed")
	files.read_error = OK
	files.write_error = ERR_CANT_CREATE
	_assert_eq(repository.write(defaults).outcome(), ApplicationSettingsResult.Outcome.WRITE_FAILURE, "write failure is typed")
	files.write_error = OK
	files.directory_error = ERR_CANT_CREATE
	_assert_eq(repository.write(defaults).outcome(), ApplicationSettingsResult.Outcome.WRITE_FAILURE, "directory failure is typed")


func _test_service_policy() -> void:
	var files := MemoryFiles.new()
	var capability := FakeWindowCapability.new()
	var service := ApplicationSettingsService.new(ApplicationSettingsRepository.new(files), capability)
	var missing: ApplicationSettingsServiceResult = service.load_and_apply()
	_assert_eq(missing.outcome(), ApplicationSettingsServiceResult.Outcome.DEFAULTED, "missing settings uses safe default")
	_assert_eq(capability.apply_calls, [ApplicationWindowMode.Value.WINDOWED], "default is applied exactly once")

	var applied: ApplicationSettingsServiceResult = service.apply_and_persist(ApplicationWindowMode.Value.FULLSCREEN)
	_assert_true(applied.succeeded(), "runtime apply plus persistence succeeds")
	_assert_eq(capability.mode, ApplicationWindowMode.Value.FULLSCREEN, "capability receives selected mode")
	_assert_true(files.files.has(ApplicationSettingsRepository.SETTINGS_PATH), "settings persist only in application path")

	capability.fail_apply = true
	var persisted_before: PackedByteArray = files.files[ApplicationSettingsRepository.SETTINGS_PATH].duplicate()
	var calls_before: int = capability.apply_calls.size()
	var apply_failure: ApplicationSettingsServiceResult = service.apply_and_persist(ApplicationWindowMode.Value.WINDOWED)
	_assert_eq(apply_failure.outcome(), ApplicationSettingsServiceResult.Outcome.APPLY_FAILURE, "runtime failure is distinct")
	_assert_eq(service.committed_snapshot().window_mode(), ApplicationWindowMode.Value.FULLSCREEN, "failed apply preserves committed value")
	_assert_eq(capability.apply_calls.size(), calls_before + 1, "failed apply is attempted once")
	_assert_eq(files.files[ApplicationSettingsRepository.SETTINGS_PATH], persisted_before, "failed runtime apply cannot persist selection")

	capability.fail_apply = false
	files.write_error = ERR_CANT_CREATE
	var persistence_failure: ApplicationSettingsServiceResult = service.apply_and_persist(ApplicationWindowMode.Value.WINDOWED)
	_assert_eq(persistence_failure.outcome(), ApplicationSettingsServiceResult.Outcome.PERSISTENCE_FAILURE, "persistence failure is distinct")
	_assert_eq(capability.mode, ApplicationWindowMode.Value.WINDOWED, "write failure keeps runtime-applied value for this run")
	_assert_eq(service.committed_snapshot().window_mode(), ApplicationWindowMode.Value.WINDOWED, "runtime-applied value becomes committed for this run")

	files.write_error = OK
	var scaled: ApplicationSettingsServiceResult = service.apply_and_persist_ui_scale(150)
	_assert_true(scaled.succeeded() and capability.ui_scale == 150, "the UI scale applies at once")
	_assert_eq(ApplicationSettingsRepository.new(files).load().snapshot().ui_scale(), 150, "and is kept")
	_assert_false(service.apply_and_persist_ui_scale(125).succeeded(), "the retired middle setting is not taken")
	_assert_false(service.apply_and_persist_ui_scale(90).succeeded(), "a UI scale off the list is refused")

	var unsupported := FakeWindowCapability.new()
	unsupported.editable = false
	unsupported.ui_scale = 0
	var unsupported_service := ApplicationSettingsService.new(
		ApplicationSettingsRepository.new(MemoryFiles.new()), unsupported
	)
	var unsupported_result: ApplicationSettingsServiceResult = unsupported_service.load_and_apply()
	_assert_eq(unsupported_result.outcome(), ApplicationSettingsServiceResult.Outcome.UNSUPPORTED_CAPABILITY, "platform-managed mode is typed")
	_assert_eq(unsupported.apply_calls.size(), 0, "unsupported platform attempts no DisplayServer mutation")
	_assert_eq(unsupported.ui_scale, 100, "the UI scale applies on every platform")
	var wayland := FakeWindowCapability.new()
	wayland.exclusive = false
	var wayland_files := MemoryFiles.new()
	ApplicationSettingsRepository.new(wayland_files).write(ApplicationSettingsSnapshot.defaults().with_window_mode(ApplicationWindowMode.Value.FULLSCREEN))
	var wayland_service := ApplicationSettingsService.new(ApplicationSettingsRepository.new(wayland_files), wayland)
	wayland_service.load_and_apply()
	_assert_eq(wayland.mode, ApplicationWindowMode.Value.BORDERLESS, "where exclusive full screen is the borderless kind (Wayland), a stored 全屏 opens borderless")
	_assert_false(wayland_service.apply_and_persist(ApplicationWindowMode.Value.FULLSCREEN).succeeded(), "and 全屏 is not taken there")
	for case: Array in [
		[Vector2i(2560, 1440), Vector2i(1920, 1080)],
		[Vector2i(1920, 1080), Vector2i(1600, 900)],
		[Vector2i(1536, 864), Vector2i(1280, 720)],
		[Vector2i(1440, 900), Vector2i(1280, 720)],
		[Vector2i(1366, 768), Vector2i(1280, 720)],
	]:
		_assert_eq(ApplicationWindowSize.initial(case[0]), case[1], "the window opens at the largest size within 85%% of a %s screen, never under 1280×720" % case[0])
	_test_first_start_mode()


## A first start (no settings file) covers a screen where 1280×720 does not fit within 85 %
## (a Steam Deck's 1280×800, a 1366×768 laptop) or Steam says it is a Deck; a kept setting stays.
func _test_first_start_mode() -> void:
	for case: Array in [
		[Vector2i(1920, 1080), "", ApplicationWindowMode.Value.WINDOWED],
		[Vector2i(1600, 900), "", ApplicationWindowMode.Value.WINDOWED],
		[Vector2i(1536, 864), "", ApplicationWindowMode.Value.WINDOWED],
		[Vector2i(1366, 768), "", ApplicationWindowMode.Value.BORDERLESS],
		[Vector2i(1280, 800), "", ApplicationWindowMode.Value.BORDERLESS],
		[Vector2i(2560, 1440), "1", ApplicationWindowMode.Value.BORDERLESS],
	]:
		_assert_eq(ApplicationWindowSize.first_mode(case[0], case[1]), case[2], "a first start on a %s screen (SteamDeck=%s)" % [case[0], case[1]])
	var deck := FakeWindowCapability.new()
	deck.screen = Vector2i(1280, 800)
	var deck_files := MemoryFiles.new()
	var deck_service := ApplicationSettingsService.new(ApplicationSettingsRepository.new(deck_files), deck)
	var first: ApplicationSettingsServiceResult = deck_service.load_and_apply()
	_assert_eq(deck.mode, ApplicationWindowMode.Value.BORDERLESS, "no settings file on a 1280×800 screen: the window covers it")
	_assert_eq(first.snapshot().window_mode(), ApplicationWindowMode.Value.BORDERLESS, "and 设置 shows 无边框窗口")
	_assert_false(deck_files.files.has(ApplicationSettingsRepository.SETTINGS_PATH), "nothing is written until the player applies a setting")
	var kept_files := MemoryFiles.new()
	ApplicationSettingsRepository.new(kept_files).write(ApplicationSettingsSnapshot.defaults().with_window_mode(ApplicationWindowMode.Value.WINDOWED))
	var kept := FakeWindowCapability.new()
	kept.screen = Vector2i(1920, 1080)
	kept.window_room = Vector2i(1904, 1001)
	kept.mode = ApplicationWindowMode.Value.BORDERLESS
	ApplicationSettingsService.new(ApplicationSettingsRepository.new(kept_files), kept).load_and_apply()
	_assert_eq(kept.mode, ApplicationWindowMode.Value.WINDOWED, "a kept 窗口 stays a window where 1280×720 fits")
	# DECISIONS「窗口就是窗口」: a window is 1280×720 at least; a monitor without room for it shows
	# the game covering it, and the kept 窗口 stays for a larger monitor.
	var small := FakeWindowCapability.new()
	small.screen = Vector2i(1280, 800)
	small.window_room = Vector2i(1264, 761)
	var small_service := ApplicationSettingsService.new(ApplicationSettingsRepository.new(kept_files), small)
	var shown: ApplicationSettingsServiceResult = small_service.load_and_apply()
	_assert_eq(small.mode, ApplicationWindowMode.Value.BORDERLESS, "a kept 窗口 on a 1280×800 screen covers it")
	_assert_true(shown.succeeded() and shown.snapshot().window_mode() == ApplicationWindowMode.Value.WINDOWED and not small_service.window_fits(), "and 窗口 stays kept, not offered here")
	_assert_eq(small_service.shown_window_mode(ApplicationWindowMode.Value.WINDOWED), ApplicationWindowMode.Value.BORDERLESS, "the page shows 无边框窗口 for it")
	_assert_eq(small_service.shown_window_mode(ApplicationWindowMode.Value.FULLSCREEN), ApplicationWindowMode.Value.FULLSCREEN, "the other modes as they are")


func _test_state_model() -> void:
	_assert_true(
		ApplicationShellState.settings(ApplicationShellState.SettingsOrigin.MAIN_MENU).is_valid(),
		"Settings accepts Main Menu origin",
	)
	_assert_true(
		ApplicationShellState.settings(ApplicationShellState.SettingsOrigin.PAUSED).is_valid(),
		"Settings accepts Paused origin",
	)
	_assert_false(ApplicationShellState.new(ApplicationShellState.Mode.SETTINGS).is_valid(), "Settings without origin rejects")
	_assert_false(
		ApplicationShellState.new(
			ApplicationShellState.Mode.SETTINGS,
			ApplicationShellState.Operation.SAVE,
			ApplicationShellState.ResultOrigin.NONE,
			ApplicationShellState.SettingsOrigin.PAUSED,
		).is_valid(),
		"Settings cannot carry gameplay operation",
	)
	_assert_false(
		ApplicationShellState.new(
			ApplicationShellState.Mode.PAUSED,
			ApplicationShellState.Operation.NONE,
			ApplicationShellState.ResultOrigin.NONE,
			ApplicationShellState.SettingsOrigin.PAUSED,
		).is_valid(),
		"non-Settings state cannot retain Settings origin",
	)


func _test_main_menu_settings_and_focus(tree: SceneTree) -> void:
	var game_files := MemoryFiles.new()
	var settings_files := MemoryFiles.new()
	var capability := FakeWindowCapability.new()
	var shell: ApplicationShellController = SHELL_SCENE.instantiate()
	_assert_true(
		shell.configure_before_start(
			GameSaveStorageProfile.isolated_test("phase10c1c-menu"),
			game_files,
			null,
			settings_files,
			capability,
		),
		"Shell accepts separate settings dependencies",
	)
	tree.root.add_child(shell)
	await _wait_frames(tree, 3)
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.MAIN_MENU, "cold settings bootstrap reaches menu")
	_assert_true(shell.runtime_host().current_session() == null, "settings bootstrap creates no Session")
	_assert_true(shell.get_viewport().gui_get_focus_owner() == shell.new_game_button, "menu first focus is deterministic")
	_assert_true(shell.request_settings_from_main_menu(), "Main Menu opens Settings")
	await tree.process_frame
	_assert_eq(shell.shell_state().settings_origin(), ApplicationShellState.SettingsOrigin.MAIN_MENU, "Settings records menu origin")
	_assert_true(shell.settings_visible(), "Settings panel is visible")
	_assert_true(shell.get_viewport().gui_get_focus_owner() == shell.window_mode_option, "editable setting receives focus")
	_assert_true(shell.runtime_host().current_session() == null, "opening Settings creates no Session")
	shell.window_mode_option.select(
		shell.window_mode_option.get_item_index(ApplicationWindowMode.Value.FULLSCREEN)
	)
	_assert_true(shell.apply_settings(), "successful Apply returns to typed origin")
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.MAIN_MENU, "Apply returns to Main Menu")
	_assert_eq(capability.mode, ApplicationWindowMode.Value.FULLSCREEN, "Apply changes runtime capability")
	_assert_true(settings_files.files.has(ApplicationSettingsRepository.SETTINGS_PATH), "Apply persists settings")
	_assert_true(shell.runtime_host().current_session() == null, "Apply creates no Session")
	_assert_true(shell.request_settings_from_main_menu(), "Settings reopens")
	shell.window_mode_option.select(
		shell.window_mode_option.get_item_index(ApplicationWindowMode.Value.WINDOWED)
	)
	_assert_true(shell.cancel_settings(), "Cancel returns to origin")
	_assert_eq(capability.mode, ApplicationWindowMode.Value.FULLSCREEN, "Cancel performs no runtime mutation")
	_free_node(shell)
	await tree.process_frame


func _test_paused_settings_freeze_and_cancel(tree: SceneTree) -> void:
	var capability := FakeWindowCapability.new()
	var shell: ApplicationShellController = SHELL_SCENE.instantiate()
	_assert_true(
		shell.configure_before_start(
			GameSaveStorageProfile.isolated_test("phase10c1c-paused"),
			MemoryFiles.new(), null, MemoryFiles.new(), capability
		),
		"paused Settings fixture configures",
	)
	tree.root.add_child(shell)
	await _wait_frames(tree, 3)
	_assert_true(PublicNewGameTestFixture.request(shell), "fixture starts New Game")
	await _wait_frames(tree, 3)
	_assert_true(shell.request_pause(), "fixture pauses gameplay")
	var session: WorldSessionController = shell.runtime_host().current_session()
	var player: WorldCharacterBody2D = session.active_map().runtime_player_body()
	var before: Vector2 = player.position
	var captured: String = GameSaveJsonCodec.encode(OldPineWorldSaveCapture.new().capture(
		session, &"test", "2026-09-02T00:00:00Z"
	).snapshot).text
	var timer := Timer.new()
	session.add_child(timer)
	timer.start(10.0)
	var paused_time: float = timer.time_left
	var allocator: SessionItemIdAllocator = session.item_id_allocator()
	var eligibility: int = OldPineSaveEligibility.inspect(session).outcome
	_assert_true(shell.request_settings_from_pause(), "Pause opens Settings")
	await _wait_frames(tree, 4)
	_assert_true(tree.paused, "paused-origin Settings keeps SceneTree paused")
	_assert_eq(player.position, before, "paused-origin Settings keeps gameplay frozen")
	_assert_eq(shell.shell_state().settings_origin(), ApplicationShellState.SettingsOrigin.PAUSED, "paused origin is typed")
	_assert_true(shell.cancel_settings(), "Settings Cancel returns to Pause")
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.PAUSED, "Cancel returns to PAUSED")
	_assert_true(tree.paused, "Cancel does not resume gameplay")
	_assert_true(shell.request_settings_from_pause(), "paused Settings reopens for Apply")
	shell.window_mode_option.select(1)
	_assert_true(shell.apply_settings(), "paused Settings Apply succeeds")
	_assert_true(tree.paused, "Apply does not resume gameplay")
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.PAUSED, "Apply returns to PAUSED")
	_assert_true(shell.runtime_host().current_session() == session, "Settings preserves exact Session")
	await _wait_frames(tree, 4)
	_assert_eq(GameSaveJsonCodec.encode(OldPineWorldSaveCapture.new().capture(
		session, &"test", "2026-09-02T00:00:00Z"
	).snapshot).text, captured, "paused Settings preserves complete character/NPC/item/world/three-RNG snapshot")
	_assert_true(session.item_id_allocator() == allocator, "Settings preserves exact allocator authority")
	_assert_eq(timer.time_left, paused_time, "Settings Apply/Cancel never advances gameplay Timer")
	_assert_eq(OldPineSaveEligibility.inspect(session).outcome, eligibility, "Settings never changes SaveEligibility")
	_assert_false(session.world_map_of(OldPineWorldDefinitions.OUTDOOR_MAP_ID).lifecycle_is_pending(), "Settings creates no pending lifecycle")
	_assert_true(shell.request_resume(), "Resume still works after Settings")
	_assert_false(tree.paused, "Resume unpauses tree")
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.PLAYING, "Resume returns to PLAYING")
	_free_node(shell)
	await tree.process_frame


func _test_unsupported_capability_ui(tree: SceneTree) -> void:
	var capability := FakeWindowCapability.new()
	capability.editable = false
	var shell: ApplicationShellController = SHELL_SCENE.instantiate()
	shell.configure_before_start(
		GameSaveStorageProfile.isolated_test("phase10c1c-unsupported"),
		MemoryFiles.new(), null, MemoryFiles.new(), capability
	)
	tree.root.add_child(shell)
	await _wait_frames(tree, 3)
	_assert_true(shell.request_settings_from_main_menu(), "unsupported platform still opens Settings")
	await tree.process_frame
	_assert_false(shell.window_mode_row.visible, "unsupported platform exposes no fake editable control")
	_assert_true(shell.language_row.visible and shell.settings_apply_button.visible, "the language is still chosen there, with Apply")
	_assert_true(shell.get_viewport().gui_get_focus_owner() == shell.ui_scale_option, "the first setting there (the UI scale) takes the focus")
	_assert_eq(capability.apply_calls.size(), 0, "unsupported UI attempts no mode mutation")
	_assert_true(shell.cancel_settings(), "unsupported Settings still navigates coherently")
	_free_node(shell)
	await tree.process_frame


func _test_input_focus_cancel_and_bleed(tree: SceneTree) -> void:
	var shell: ApplicationShellController = SHELL_SCENE.instantiate()
	shell.configure_before_start(
		GameSaveStorageProfile.isolated_test("phase10c1c-input"),
		MemoryFiles.new(), null, MemoryFiles.new(), FakeWindowCapability.new()
	)
	tree.root.add_child(shell)
	await _wait_frames(tree, 3)
	_send_action(&"ui_down")
	await tree.process_frame
	_assert_true(
		shell.get_viewport().gui_get_focus_owner() == shell.menu_settings_button,
		"disabled Continue and Recovery are skipped by native focus navigation",
	)
	_send_action(&"ui_accept")
	await tree.process_frame
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.SETTINGS, "ui_accept activates only focused Settings")
	await tree.process_frame
	for _index: int in range(3):
		_send_action(&"ui_focus_next")
		await tree.process_frame
		_assert_true(shell.settings_panel.is_ancestor_of(tree.root.gui_get_focus_owner()), "Settings tab cycle stays inside modal")
	_assert_true(shell.runtime_host().current_session() == null, "Settings activation creates no hidden Session")
	_send_action(&"ui_cancel")
	await _wait_frames(tree, 2)
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.MAIN_MENU, "Settings owns ui_cancel and returns to menu")
	# Back out of 设置: the hand on the button it was opened from (DECISIONS「存档栏」).
	_assert_true(shell.get_viewport().gui_get_focus_owner() == shell.menu_settings_button, "menu regains deterministic focus: back on 设置")
	_send_action(&"ui_up")
	await tree.process_frame
	_assert_true(shell.get_viewport().gui_get_focus_owner() == shell.new_game_button, "↑ from 设置 is 新游戏: disabled actions skipped")
	_send_action(&"ui_accept")
	await _wait_frames(tree, 3)
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.NEW_GAME_SETUP, "ui_accept opens character entry")
	PublicNewGameTestFixture.complete_setup(shell)
	await _wait_frames(tree, 3)
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.PLAYING, "submitted entry starts exactly one New Game")
	_assert_eq(shell.runtime_host().session_slot.get_child_count(), 1, "ui_accept creates exactly one Session")
	_send_action(&"pause_game")
	await tree.process_frame
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.PAUSED, "pause action reaches Pause")
	_assert_true(tree.paused, "pause action freezes tree")
	_send_action(&"ui_down")
	_send_action(&"ui_down")
	_send_action(&"ui_down")
	await tree.process_frame
	_assert_true(
		shell.get_viewport().gui_get_focus_owner() == shell.pause_settings_button,
		"Pause focus reaches Settings through native navigation",
	)
	_send_action(&"ui_accept")
	await tree.process_frame
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.SETTINGS, "paused ui_accept opens Settings once")
	_assert_true(tree.paused, "opening paused Settings does not leak Resume")
	_send_action(&"ui_cancel")
	await tree.process_frame
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.PAUSED, "Settings cancel precedence returns to Pause")
	_assert_true(tree.paused, "Settings dismissal input does not resume in same event")
	await tree.process_frame
	_assert_true(shell.get_viewport().gui_get_focus_owner() == shell.pause_settings_button, "back from paused Settings: the hand on 设置")
	_assert_true(shell.request_return_to_main_menu(), "fixture opens highest result modal")
	_send_action(&"pause_game")
	await tree.process_frame
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.RESULT, "pause action cannot dismiss Result modal")
	_send_action(&"ui_cancel")
	await tree.process_frame
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.PAUSED, "Result owns ui_cancel and returns to Pause")
	var player: WorldCharacterBody2D = shell.runtime_host().current_session().active_map().runtime_player_body()
	var before: Vector2 = player.position
	_send_action(&"move_right", true, false)
	await tree.process_frame
	_assert_true(Input.is_action_pressed(&"move_right"), "held movement is present before Resume")
	_send_action(&"ui_cancel")
	await _wait_frames(tree, 3)
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.PLAYING, "Pause ui_cancel resumes")
	_assert_false(Input.is_action_pressed(&"move_right"), "Resume releases held movement to prevent bleed")
	_assert_eq(player.position, before, "dismissal input does not move player in following frames")
	_send_action(&"move_right", false, true)
	_free_node(shell)
	await tree.process_frame


func _test_native_gamepad_navigation(tree: SceneTree) -> void:
	var shell: ApplicationShellController = SHELL_SCENE.instantiate()
	shell.configure_before_start(
		GameSaveStorageProfile.isolated_test("phase10c1c-gamepad"),
		MemoryFiles.new(), null, MemoryFiles.new(), FakeWindowCapability.new()
	)
	tree.root.add_child(shell)
	await _wait_frames(tree, 3)
	await _send_joy(tree, JOY_BUTTON_DPAD_DOWN)
	_assert_true(tree.root.gui_get_focus_owner() == shell.menu_settings_button, "native D-pad skips disabled actions")
	await _send_joy(tree, JOY_BUTTON_A)
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.SETTINGS, "native A activates Settings")
	await _send_joy(tree, JOY_BUTTON_B)
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.MAIN_MENU, "native B cancels Settings")
	await tree.process_frame
	_assert_true(tree.root.gui_get_focus_owner() == shell.menu_settings_button, "native B puts the hand back on 设置")
	await _send_joy(tree, JOY_BUTTON_DPAD_UP)
	await _send_joy(tree, JOY_BUTTON_A)
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.NEW_GAME_SETUP, "native A opens setup")
	# A pad has no keys to type a name: it starts on 随机名字, not in the name field
	# (owner, gamepad support).
	_assert_true(tree.root.gui_get_focus_owner() == shell.random_name_button, "a pad starts on 随机名字")
	await _send_joy(tree, JOY_BUTTON_A)
	_assert_true(NewPlayerNamePolicy.is_valid(shell.player_name_edit.text), "A fills a valid name: " + shell.player_name_edit.text)
	await _send_joy(tree, JOY_BUTTON_DPAD_DOWN)
	await _send_joy(tree, JOY_BUTTON_DPAD_DOWN)
	await _send_joy(tree, JOY_BUTTON_A)
	_assert_true(shell.female_button.button_pressed, "D-pad and A choose 女性")
	# 开始旅程 is right under the two genders.
	await _send_joy(tree, JOY_BUTTON_DPAD_DOWN)
	await _send_joy(tree, JOY_BUTTON_A)
	await _wait_frames(tree, 4)
	_assert_eq(shell.runtime_host().session_slot.get_child_count(), 1, "native A starts exactly one Session")
	await _send_joy(tree, JOY_BUTTON_B)
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.PLAYING, "B does not implicitly pause PLAYING")
	# Start is the menu (its last tab, the world running under its time hold); Back is
	# the pause (owner, gamepad support).
	await _send_joy(tree, JOY_BUTTON_START)
	var menu: GameMenu = (shell.runtime_host().current_session() as WorldSessionController).shared_ui().menu
	_assert_true(menu.is_presented() and not tree.paused, "native Start opens the menu without pausing")
	await _send_joy(tree, JOY_BUTTON_START)
	_assert_false(menu.is_presented(), "native Start closes the menu")
	await _send_joy(tree, JOY_BUTTON_BACK)
	_assert_true(tree.paused, "native Back pauses")
	await _send_joy(tree, JOY_BUTTON_DPAD_DOWN)
	await _send_joy(tree, JOY_BUTTON_DPAD_DOWN)
	await _send_joy(tree, JOY_BUTTON_DPAD_DOWN)
	await _send_joy(tree, JOY_BUTTON_A)
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.SETTINGS, "native controller opens paused Settings")
	await _send_joy(tree, JOY_BUTTON_B)
	_assert_true(tree.paused, "B from Settings cannot also Resume")
	await _send_joy(tree, JOY_BUTTON_B)
	_assert_false(tree.paused, "next B from Pause resumes")
	InputDevices.shared().set_kind(InputDevices.Kind.KEYBOARD_MOUSE, InputDevices.PadStyle.XBOX)
	_free_node(shell)
	await tree.process_frame


func _send_joy(tree: SceneTree, button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await tree.process_frame
	await tree.process_frame


func _test_settings_and_game_save_separation(tree: SceneTree) -> void:
	var game_files := MemoryFiles.new()
	var settings_files := MemoryFiles.new()
	settings_files.files[ApplicationSettingsRepository.SETTINGS_PATH] = "{".to_utf8_buffer()
	var shell: ApplicationShellController = SHELL_SCENE.instantiate()
	shell.configure_before_start(
		GameSaveStorageProfile.isolated_test("phase10c1c-separate"),
		game_files, null, settings_files, FakeWindowCapability.new()
	)
	tree.root.add_child(shell)
	await _wait_frames(tree, 3)
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.MAIN_MENU, "corrupt settings cannot block boot")
	_assert_false(shell.continue_enabled(), "game slot availability remains independently empty")
	_assert_true(PublicNewGameTestFixture.request(shell), "corrupt settings cannot block New Game")
	await _wait_frames(tree, 3)
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.PLAYING, "gameplay starts after settings fallback")
	_assert_eq(settings_files.files.size(), 1, "gameplay start does not rewrite corrupt settings")
	_assert_eq(game_files.files.size(), 0, "settings fallback does not create gameplay save")
	_assert_true(
		ApplicationSettingsRepository.SETTINGS_PATH != GameSaveStorageProfile.release().canonical_path(),
		"settings and gameplay save use independent fixed paths",
	)
	_free_node(shell)
	await tree.process_frame


func _test_valid_save_independence_and_ui_failure(tree: SceneTree) -> void:
	var source: WorldSessionController = preload(
		"res://scenes/world/oldpine/oldpine_world_session.tscn"
	).instantiate()
	source.configure_source_entry("凌雪", CharacterState.GENDER_FEMALE)
	tree.root.add_child(source)
	var snapshot: GameSaveSnapshot = OldPineWorldSaveCapture.new().capture(source, &"test", "2026-09-11T00:00:00Z").snapshot
	var bytes: PackedByteArray = GameSaveJsonCodec.encode(snapshot).text.to_utf8_buffer()
	_free_node(source)
	await tree.process_frame
	var profile := GameSaveStorageProfile.isolated_test("phase10c1c-valid-separate")
	var game_files := MemoryFiles.new()
	game_files.files[profile.canonical_path()] = bytes.duplicate()
	game_files.files[profile.backup_path()] = bytes.duplicate()
	var settings_files := MemoryFiles.new()
	settings_files.files[ApplicationSettingsRepository.SETTINGS_PATH] = _config_bytes(99, "fullscreen")
	var capability := FakeWindowCapability.new()
	var shell: ApplicationShellController = SHELL_SCENE.instantiate()
	shell.configure_before_start(profile, game_files, null, settings_files, capability)
	tree.root.add_child(shell)
	await _wait_frames(tree, 3)
	_assert_true(shell.continue_enabled(), "unsupported settings schema cannot invalidate valid Continue")
	_assert_eq(shell.settings_bootstrap_result().repository_outcome(), ApplicationSettingsResult.Outcome.UNSUPPORTED_VERSION, "settings failure stays typed and separate")
	_assert_eq(game_files.files[profile.canonical_path()], bytes, "settings boot preserves gameplay bytes")
	shell.request_settings_from_main_menu()
	settings_files.write_error = ERR_CANT_CREATE
	shell.window_mode_option.select(1)
	_assert_false(shell.apply_settings(), "UI exposes persistence failure instead of false success")
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.SETTINGS, "write failure stays in Settings")
	_assert_true(shell.settings_status_label.text.contains("本次运行中生效"), "write failure explains effective unsaved value")
	_assert_true(shell.runtime_host().current_session() == null, "settings write failure creates no Session")
	shell.cancel_settings()
	_assert_true(shell.continue_enabled(), "settings write failure cannot disable Continue")
	shell.request_continue_from_menu()
	await _wait_frames(tree, 5)
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.PLAYING, "valid Continue restores despite corrupt settings")
	_assert_eq(game_files.files[profile.backup_path()], bytes, "settings/Continue never promote or destroy backup")
	_free_node(shell)
	await tree.process_frame
	game_files.files[profile.canonical_path()] = "{".to_utf8_buffer()
	settings_files.files[ApplicationSettingsRepository.SETTINGS_PATH] = _config_bytes(1, "fullscreen")
	shell = SHELL_SCENE.instantiate()
	shell.configure_before_start(profile, game_files, null, settings_files, capability)
	tree.root.add_child(shell)
	await _wait_frames(tree, 3)
	_assert_eq(shell.committed_window_mode(), ApplicationWindowMode.Value.BORDERLESS, "corrupt gameplay save cannot reset valid settings")
	_assert_false(shell.continue_enabled(), "invalid canonical independently disables Continue")
	_assert_true(shell.recovery_enabled(), "settings cannot alter available backup Recovery")
	_assert_true(shell.runtime_host().current_session() == null, "recovery remains explicit with no automatic Session")
	shell.request_settings_from_main_menu()
	capability.fail_apply = true
	shell.window_mode_option.select(0)
	_assert_false(shell.apply_settings(), "UI reports runtime apply failure")
	_assert_eq(shell.window_mode_option.get_selected_id(), ApplicationWindowMode.Value.BORDERLESS, "failed apply restores effective selection")
	_assert_true(shell.settings_status_label.text.contains("无法切换窗口模式"), "runtime failure has distinct product message")
	_free_node(shell)
	await tree.process_frame


func _test_transition_input_and_save_isolation(tree: SceneTree) -> void:
	var profile := GameSaveStorageProfile.isolated_test("phase10c1c-audit")
	var files := MemoryFiles.new()
	var settings_files := MemoryFiles.new()
	var settings_bytes: PackedByteArray = _config_bytes(1, "windowed")
	settings_files.files[ApplicationSettingsRepository.SETTINGS_PATH] = settings_bytes
	var shell: ApplicationShellController = SHELL_SCENE.instantiate()
	shell.configure_before_start(profile, files, null, settings_files, FakeWindowCapability.new())
	tree.root.add_child(shell)
	await _wait_frames(tree, 3)
	_hold_transition_actions()
	PublicNewGameTestFixture.request(shell)
	# Input can also arrive while deferred Host construction is pending.
	_hold_transition_actions()
	await _wait_frames(tree, 4)
	_assert_transition_actions_released("MAIN_MENU -> PLAYING")
	_assert_eq(shell.runtime_host().session_slot.get_child_count(), 1, "held accept creates only one Session")
	shell.request_pause()
	shell.request_settings_from_pause()
	_hold_transition_actions()
	shell.apply_settings()
	_assert_transition_actions_released("SETTINGS -> PAUSED")
	_assert_true(tree.paused, "Apply remains paused despite held cancel/pause")
	shell.request_return_to_main_menu()
	_hold_transition_actions()
	shell.dismiss_current_result()
	_assert_transition_actions_released("RESULT -> PAUSED")
	_assert_true(tree.paused, "Result dismissal never resumes in the same transition")
	_hold_transition_actions()
	shell.request_resume()
	_assert_transition_actions_released("PAUSED -> PLAYING")
	shell.request_pause()
	var settings_before_save: PackedByteArray = settings_files.files[ApplicationSettingsRepository.SETTINGS_PATH].duplicate()
	_assert_true(shell.request_save_from_pause(), "game Save queues with independent settings repository")
	# Synchronous Viewport injection reaches BUSY before deferred Save completion.
	for action: StringName in [&"ui_accept", &"ui_cancel", &"pause_game", &"move_right"]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = true
		tree.root.push_input(event)
		_assert_true(tree.root.is_input_handled(), "BUSY consumes conflicting semantic input")
		_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.SAVING, "BUSY has no second transition")
	await _wait_frames(tree, 4)
	_assert_eq(shell.last_result().outcome(), ApplicationOperationResult.Outcome.SUCCESS, "actual game Save succeeds")
	_assert_eq(settings_files.files[ApplicationSettingsRepository.SETTINGS_PATH], settings_before_save, "game Save preserves settings bytes exactly")
	_assert_eq(settings_files.files.size(), 1, "game Save creates no settings-side gameplay files")
	shell.dismiss_current_result()
	shell.request_return_to_main_menu()
	PublicNewGameTestFixture.confirm(shell)
	await _wait_frames(tree, 4)
	files.files[profile.backup_path()] = files.files[profile.canonical_path()].duplicate()
	files.files[profile.canonical_path()] = "{".to_utf8_buffer()
	_free_node(shell)
	await tree.process_frame
	shell = SHELL_SCENE.instantiate()
	shell.configure_before_start(profile, files, null, settings_files, FakeWindowCapability.new())
	tree.root.add_child(shell)
	await _wait_frames(tree, 3)
	_assert_true(shell.request_recovery_choice_from_menu(), "explicit recovery fixture opens")
	await tree.process_frame
	_assert_true(tree.root.gui_get_focus_owner() == shell.backup_recovery_button, "Recovery focuses available backup")
	_assert_eq(shell.temp_recovery_button.focus_mode, Control.FOCUS_NONE, "unavailable recovery cannot retain focus")
	_hold_transition_actions()
	shell.request_recovery_source(GameSaveRecoverySource.Value.BACKUP)
	_hold_transition_actions()
	await _wait_frames(tree, 5)
	_assert_transition_actions_released("RECOVERY -> PLAYING")
	_assert_eq(shell.runtime_host().session_slot.get_child_count(), 1, "recovery has exactly one Session")
	_assert_eq(shell.runtime_host().staging_slot.get_child_count(), 0, "recovery leaves staging empty")
	_assert_eq(files.files[profile.canonical_path()], "{".to_utf8_buffer(), "recovery never promotes backup")
	for action: StringName in _transition_actions():
		Input.action_release(action)
	_free_node(shell)
	await tree.process_frame


func _test_native_held_key_repeat(tree: SceneTree) -> void:
	var shell: ApplicationShellController = SHELL_SCENE.instantiate()
	shell.configure_before_start(
		GameSaveStorageProfile.isolated_test("phase10c1c-repeat"),
		MemoryFiles.new(), null, MemoryFiles.new(), FakeWindowCapability.new()
	)
	tree.root.add_child(shell)
	await _wait_frames(tree, 3)
	_send_key(KEY_D, true)
	await tree.process_frame
	_send_action(&"ui_accept")
	await tree.process_frame
	PublicNewGameTestFixture.complete_setup(shell)
	await _wait_frames(tree, 4)
	var player: WorldCharacterBody2D = shell.runtime_host().current_session().active_map().runtime_player_body()
	var before: Vector2 = player.position
	_send_key(KEY_D, true, true)
	await _wait_frames(tree, 4)
	_assert_false(Input.is_action_pressed(&"move_right"), "OS key repeat cannot reactivate menu-held movement after New Game")
	_assert_eq(player.position, before, "repeat after transition leaves actual body stationary")
	_send_key(KEY_D, false)
	await tree.process_frame
	_send_key(KEY_D, true)
	await tree.process_frame
	_assert_true(Input.is_action_pressed(&"move_right"), "fresh movement press remains usable")
	_send_key(KEY_D, true, true)
	await tree.process_frame
	_assert_true(Input.is_action_pressed(&"move_right"), "ordinary gameplay held movement is not suppressed")
	_send_key(KEY_D, false)
	shell.request_pause()
	shell.request_return_to_main_menu()
	await tree.process_frame
	_send_key(KEY_ESCAPE, true)
	await _wait_frames(tree, 2)
	_send_key(KEY_ESCAPE, true, true)
	await _wait_frames(tree, 2)
	_assert_eq(shell.shell_state().mode(), ApplicationShellState.Mode.PAUSED, "held modal cancel never becomes a second Resume")
	_send_key(KEY_ESCAPE, false)
	await tree.process_frame
	_free_node(shell)
	await tree.process_frame


func _send_key(key: Key, pressed: bool, echo: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key # As the OS sends it: the letter keys are bound by position.
	event.pressed = pressed
	event.echo = echo
	Input.parse_input_event(event)


func _transition_actions() -> Array[StringName]:
	return [&"move_left", &"move_right", &"move_up", &"move_down", &"ui_accept", &"ui_cancel", &"pause_game"]


func _hold_transition_actions() -> void:
	for action: StringName in _transition_actions():
		Input.action_press(action)


func _assert_transition_actions_released(label: String) -> void:
	for action: StringName in _transition_actions():
		_assert_false(Input.is_action_pressed(action), "%s releases %s" % [label, action])


func _test_portable_bindings() -> void:
	var config := ConfigFile.new()
	_assert_eq(config.load("res://project.godot"), OK, "committed portable input config parses")
	for action: String in config.get_section_keys("input"):
		var binding: Dictionary = config.get_value("input", action)
		for event: InputEvent in binding["events"]:
			var default_device: int = InputEventKey.new().device if event is InputEventKey else -1
			_assert_true(event.device in [-1, default_device], "input uses default/all devices, never a workstation ID")
	_assert_false(FileAccess.get_file_as_string("res://project.godot").contains('"device":16'), "portable source never serializes local keyboard device 16")
	for action: StringName in [&"ui_up", &"ui_down", &"ui_left", &"ui_right"]:
		var has_dpad: bool = false
		var has_stick: bool = false
		for event: InputEvent in InputMap.action_get_events(action):
			has_dpad = has_dpad or event is InputEventJoypadButton
			has_stick = has_stick or event is InputEventJoypadMotion
		_assert_true(has_dpad and has_stick, "native directional focus retains D-pad and stick")


func _config_bytes(version: int, mode: String) -> PackedByteArray:
	return (
		"[application]\nschema_version=%d\nwindow_mode=\"%s\"\n" % [version, mode]
	).to_utf8_buffer()


func _send_action(action: StringName, press: bool = true, release: bool = true) -> void:
	if press:
		var pressed := InputEventAction.new()
		pressed.action = action
		pressed.pressed = true
		Input.parse_input_event(pressed)
	if release:
		var released := InputEventAction.new()
		released.action = action
		released.pressed = false
		Input.parse_input_event(released)


func _wait_frames(tree: SceneTree, count: int) -> void:
	for _index: int in range(count):
		await tree.process_frame


func _free_node(node: Node) -> void:
	if node == null:
		return
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.free()


func _assert_true(value: bool, message: String) -> void:
	_assertions += 1
	if not value:
		_failures.append(message)


func _assert_false(value: bool, message: String) -> void:
	_assert_true(not value, message)


func _assert_eq(actual: Variant, expected: Variant, message: String) -> void:
	_assertions += 1
	if actual != expected:
		_failures.append("%s (expected %s, got %s)" % [message, expected, actual])
