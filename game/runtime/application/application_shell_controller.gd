class_name ApplicationShellController
extends Node

const NamePolicy = preload("res://application/new_game/new_player_name_policy.gd")

const HOST_SCENE: PackedScene = preload(
	"res://scenes/runtime/oldpine_game_runtime_host.tscn"
)

signal host_ready(host: OldPineGameRuntimeHost)
signal state_changed(state: ApplicationShellState)
signal input_context_changing
signal interaction_changed

@onready var runtime_host_slot: Node = %RuntimeHostSlot
@onready var shell_canvas: CanvasLayer = %ShellCanvas
@onready var main_menu_panel: Control = %MainMenuPanel
@onready var status_label: Label = %StatusLabel
@onready var new_game_button: Button = %NewGameButton
@onready var new_game_setup_panel: NewGameSetup = %NewGameSetupPanel
@onready var player_name_edit: LineEdit = %PlayerNameEdit
## Fills the name (owner, gamepad support: a pad has no keys to type one).
@onready var random_name_button: Button = %RandomNameButton
@onready var male_button: Button = %MaleButton
@onready var female_button: Button = %FemaleButton
@onready var journey_start_button: Button = %JourneyStartButton
@onready var setup_cancel_button: Button = %SetupCancelButton
@onready var setup_message: Label = %SetupMessage
@onready var continue_button: Button = %ContinueButton
@onready var recovery_button: Button = %RecoveryButton
@onready var load_button: Button = %LoadButton
@onready var menu_settings_button: Button = %MenuSettingsButton
## 退出游戏 (desktop; a phone's app is left the platform's way).
@onready var quit_button: Button = %QuitButton
@onready var pause_panel: Control = %PausePanel
@onready var resume_button: Button = %ResumeButton
@onready var save_button: Button = %SaveButton
@onready var pause_load_button: Button = %PauseLoadButton
@onready var pause_settings_button: Button = %PauseSettingsButton
@onready var return_button: Button = %ReturnButton
@onready var settings_panel: SettingsBook = %SettingsPanel
@onready var window_mode_row: Control = %WindowModeRow
@onready var window_mode_option: OptionButton = %WindowModeOption
## 分辨率 (ApplicationWindowSize) shares window mode's platform visibility.
@onready var resolution_option: OptionButton = %ResolutionOption
## 界面缩放 (ApplicationUiScale): on every platform.
@onready var ui_scale_row: Control = %UiScaleRow
@onready var ui_scale_option: OptionButton = %UiScaleOption
## Shown where the window has no room for 大 (ApplicationUiScale.levels_differ).
@onready var ui_scale_note: Label = %UiScaleNote
## Whether 界面缩放 offers 大 in the window as it is (the list is rebuilt when that changes).
var _ui_scale_offers_large: bool = true
## The 界面缩放 picked on the page (the kept one when it opens): it shows again when the list
## rebuilds, also after a window without room for 大 showed 标准 alone.
var _ui_scale_choice: int = ApplicationUiScale.DEFAULT
## 画质 (GraphicsQuality; DECISIONS「画质」), beside the 界面缩放.
@onready var graphics_quality_option: OptionButton = %GraphicsQualityOption
@onready var language_row: Control = %LanguageRow
@onready var language_option: OptionButton = %LanguageOption
## 战斗速度 and 受击闪红 (BattlePace, DECISIONS「手感」): on every platform.
@onready var battle_speed_row: Control = %BattleSpeedRow
@onready var battle_speed_option: OptionButton = %BattleSpeedOption
@onready var hit_flash_check: CheckButton = %HitFlashCheck
@onready var knockout_option: OptionButton = %KnockoutOption
@onready var battle_opening_option: OptionButton = %BattleOpeningOption
@onready var objective_hints_check: CheckButton = %ObjectiveHintsCheck
## 切出窗口时暂停 (DECISIONS「切出窗口」): desktop only, beside 语言.
@onready var focus_pause_check: CheckButton = %FocusPauseCheck
## 按键一览 (DECISIONS「按键」): opens key_page over 设置.
@onready var keys_button: Button = %KeysButton
@onready var autosave_notice_check: CheckButton = %AutosaveNoticeCheck
## 对白自动继续 (DialogueAuto; DECISIONS「过场读法」).
@onready var dialogue_auto_check: CheckButton = %DialogueAutoCheck
@onready var newcomer_tips_check: CheckButton = %NewcomerTipsCheck
@onready var tips_reset_button: Button = %TipsResetButton
@onready var day_night_option: OptionButton = %DayNightOption
## 总音量 (DECISIONS「战斗拍数 C」): the Master bus, 0–100.
@onready var master_volume_slider: HSlider = %MasterVolumeSlider
@onready var master_volume_label: Label = %MasterVolumeLabel
## 音乐 / 音效 (声音底座): the Music and Effects buses, 0–100.
@onready var music_volume_slider: HSlider = %MusicVolumeSlider
@onready var music_volume_label: Label = %MusicVolumeLabel
@onready var effects_volume_slider: HSlider = %EffectsVolumeSlider
@onready var effects_volume_label: Label = %EffectsVolumeLabel
@onready var ambience_volume_slider: HSlider = %AmbienceVolumeSlider
@onready var ambience_volume_label: Label = %AmbienceVolumeLabel
@onready var settings_status_label: Label = %SettingsStatusLabel
@onready var settings_apply_button: Button = %SettingsApplyButton
@onready var settings_cancel_button: Button = %SettingsCancelButton
@onready var recovery_panel: Control = %RecoveryPanel
@onready var backup_recovery_button: Button = %BackupRecoveryButton
@onready var temp_recovery_button: Button = %TempRecoveryButton
@onready var recovery_new_game_button: Button = %RecoveryNewGameButton
@onready var recovery_cancel_button: Button = %RecoveryCancelButton
@onready var busy_overlay: Control = %BusyOverlay
@onready var busy_label: Label = %BusyLabel
@onready var result_overlay: Control = %ResultOverlay
## A result is told, or asked about, through the shared ConfirmPrompt: confirm_button
## is its choice (or the notice's 确定), cancel_button its 取消.
@onready var result_prompt: ConfirmPrompt = %ResultPrompt
@onready var result_label: Label = result_prompt.message
@onready var confirm_button: Button = result_prompt.confirm_button
@onready var cancel_button: Button = result_prompt.cancel_button

## The pause panel's rows (暂停, the lifecycle note, 继续, 存档, 设置, 返回主菜单): lent to
## the game menu's 系统 page while the pause shows the menu, home again otherwise.
var _pause_actions: Control
## The 系统 page wearing the pause's rows now (a WeakRef: the Session owns the page).
var _pause_page: WeakRef
## The 系统 page was told of the slots as last read, a save being written at the time: it is
## told again once the write is done (_process).
var _pause_rows_owed: bool = false
var _pause_home: Node

## 现代基线 A (DECISIONS「存档位」): what the slot list is open for, where from, its rows (the
## last may be the 上一份自动存档), and the Save or Load a question waits to run.
enum SlotPurpose { SAVE, LOAD }
var slot_panel: SlotListPanel
var _slot_purpose: int = SlotPurpose.LOAD
var _slot_origin: int = ApplicationShellState.SettingsOrigin.NONE
var _slot_rows: Array[GameSaveSlotSummary] = []
var _previous_autosave_row: int = -1
var _pending_slot: StringName = &""
var _pending_source: int = -1
var _load_origin: int = ApplicationShellState.ResultOrigin.PAUSED
## 取消 on a question from the list goes back to the list.
var _back_to_slots: bool = false
## The row a question is asked about (the answer is given on its slip), and the slot a save
## picked from the slips is being written to (&"": none is).
var _asked_row: int = -1
var _saving_slot: StringName = &""
## Back out of the slot list or 设置: the plaque or button it was opened from takes the hand
## again (DECISIONS「存档栏」), not the first one; null: the surface's first.
var _back_onto: Button = null
## Under the question: the save it is about.
var _result_detail: String = ""

## Development runs keep their saves in the development slot; the release sanitizer
## drops this setting, so a release reads the release slot. An exported build never reads
## it, even one exported straight from the development project (feature `template`).
const DEVELOPMENT_SAVE_SLOT_SETTING: String = "eastern_stories/save/development_slot"

var _profile: GameSaveStorageProfile = (
	GameSaveStorageProfile.development() if ProjectSettings.get_setting(DEVELOPMENT_SAVE_SLOT_SETTING, false) and not OS.has_feature("template")
	else GameSaveStorageProfile.release()
)
var _files: SaveFileOperations
var _coordinator: OldPineSessionLoadCoordinator
var _settings_files: SaveFileOperations
var _languages: LanguageCatalog
var _localization: LocalizationService
var _window_capability: ApplicationWindowModeCapability
var _settings_repository: ApplicationSettingsRepository
var _settings_service: ApplicationSettingsService
var _settings_bootstrap_result: ApplicationSettingsServiceResult
var _resolution_screen: int = 0
var _configured: bool = false
var _host: OldPineGameRuntimeHost
## 声音底座: the game's music (MusicDirector), made in _ready.
var music: MusicDirector
var ambience: AmbienceDirector
var _state: ApplicationShellState = ApplicationShellState.new()
var _slot_inspection: ApplicationSlotInspection
## The slot _slot_inspection speaks of: a row picked since and failed does not move 继续 or 恢复.
var _inspected_slot: StringName = &""
var _last_result: ApplicationOperationResult
var _transition_held_actions: Array[StringName] = []
var _exit_capability: ApplicationExitCapability = ApplicationExitCapability.new()
var _quit_requested: bool = false
## The window is being closed over a journey (DECISIONS「关窗口先存一份」): the save under way is the
## last thing before the game quits; where staying goes back to (a ResultOrigin), and when the
## question was put.
var _closing: bool = false
var _closing_since_ms: int = 0
var _closing_origin: int = ApplicationShellState.ResultOrigin.PAUSED
var _quit_asked_ms: int = 0
## Closed again over the question is 退出游戏, but not sooner: a double click on the × is one close.
const QUIT_AGAIN_MS: int = 1000
## Closed again over 正在存档…… that has gone on this long ends the game there and then: a save takes a
## second or two, and a window that cannot be closed is worse than the last few minutes lost.
const SAVING_TOO_LONG_MS: int = 15000
## And 退出游戏 waits this long for a save the game is making by itself (a suite waits less).
var leave_wait_ms: int = SAVING_TOO_LONG_MS
var _draft_gender: StringName = &""
var _name_rng := RandomNumberGenerator.new()
var _activity: ApplicationActivity = ApplicationActivity.new()
## 按键一览 over 设置 (KeyBindingsPage).
var key_page: KeyBindingsPage
## The pause the lost focus brings, over whatever is open (DECISIONS「切出窗口」).
var focus_layer: FocusPauseLayer
## The zone the session being started opens at ("" for a new journey): the title dives there.
var _starting_zone: StringName = &""


func activity() -> ApplicationActivity:
	return _activity


## The lifecycle adapter (the scene's MobileLifecycle node): phones' background and focus,
## the desktop window's focus.
func lifecycle_adapter() -> MobileLifecycleAdapter:
	return get_node_or_null("MobileLifecycle") as MobileLifecycleAdapter


func lifecycle_capability() -> MobileLifecycleCapability:
	var adapter: MobileLifecycleAdapter = lifecycle_adapter()
	return adapter.capability() if adapter != null else MobileLifecycleCapability.new()


## 切出窗口时暂停 to the adapter that listens for the window's focus.
func _apply_focus_pause(on: bool) -> void:
	var adapter: MobileLifecycleAdapter = lifecycle_adapter()
	if adapter != null:
		adapter.pause_on_focus_loss = on


func interaction_allowed() -> bool:
	return _activity.interaction_allowed()


func _on_mobile_activity_event(event: ApplicationActivity.Event) -> void:
	var change: ApplicationActivity.Change = _activity.receive(event)
	if change == ApplicationActivity.Change.NONE:
		return
	input_context_changing.emit() # PAD/POINTER cancellation precedes global action release.
	_release_transition_actions()
	if change == ApplicationActivity.Change.INTERACTION_LOST:
		if _state.mode() == ApplicationShellState.Mode.PLAYING or _starting_session_operation():
			_activity.require_explicit_resume()
		get_tree().paused = true # Not the guarded user Pause request; Host stays ALWAYS.
		if is_node_ready():
			var presenter: SafeAreaPresenter = get_node_or_null("SafeAreaPresentation")
			if presenter != null:
				presenter.set_observation_enabled(false)
			# Playing: the focus pause lies over what is open and keeps it (focus_held());
			# elsewhere the modal origin/draft/result stay unchanged.
			_render_state()
		interaction_changed.emit()
	else:
		_refresh_mobile_presentation(_activity.presentation_revision())


func _presentation_entered(node: Node) -> void:
	if node is SafeAreaPresenter and node.name == &"SafeAreaPresentation" and not interaction_allowed():
		_refresh_mobile_presentation.call_deferred(_activity.presentation_revision())


func _refresh_mobile_presentation(revision: int) -> void:
	if not is_node_ready() or revision != _activity.presentation_revision() or not _activity.foreground() or not _activity.focused():
		return
	var presenter: SafeAreaPresenter = get_node_or_null("SafeAreaPresentation")
	if presenter == null or not presenter.is_inside_tree():
		return # Keep the gate closed; child reentry retries measurement, not OS polling.
	presenter.set_observation_enabled(true)
	_finish_mobile_reactivation.call_deferred(revision)


func _finish_mobile_reactivation(revision: int) -> void:
	var presenter: SafeAreaPresenter = get_node_or_null("SafeAreaPresentation")
	if not is_inside_tree() or presenter == null or not presenter.is_inside_tree() or not _activity.finish_reactivation(revision):
		return
	input_context_changing.emit()
	_release_transition_actions()
	_sync_application_pause()
	_render_state(false)
	interaction_changed.emit()


func _starting_session_operation() -> bool:
	return _state.operation() in [ApplicationShellState.Operation.NEW_GAME, ApplicationShellState.Operation.CONTINUE, ApplicationShellState.Operation.RECOVER, ApplicationShellState.Operation.LOAD]


func _sync_application_pause() -> void:
	if not is_inside_tree():
		return
	if _host_is_exactly_empty() and not _starting_session_operation():
		_activity.clear_resume_gate()
	var pause_context: bool = _state.mode() in [ApplicationShellState.Mode.PAUSED, ApplicationShellState.Mode.SAVING] or _state.settings_origin() == ApplicationShellState.SettingsOrigin.PAUSED or _state.result_origin() in [ApplicationShellState.ResultOrigin.PAUSED, ApplicationShellState.ResultOrigin.PLAYING] or _state.operation() in [ApplicationShellState.Operation.END_SESSION, ApplicationShellState.Operation.LOAD]
	get_tree().paused = not interaction_allowed() or pause_context or _activity.resume_gate() == ApplicationActivity.ResumeGate.EXPLICIT_AFTER_LIFECYCLE


## The session started or loaded: playing, under the focus pause when the window was left
## meanwhile (the gate keeps the tree paused until 继续).
func _present_committed_session() -> void:
	if not interaction_allowed():
		_activity.require_explicit_resume()
	_set_state(ApplicationShellState.playing())


## Whether the focus pause holds the game: the window was left while playing (or while a
## session started) and 继续 has not been pressed since. The world is paused; what was open
## stays as it was (SharedGameplayUI leaves it alone).
func focus_held() -> bool:
	return _state.mode() == ApplicationShellState.Mode.PLAYING and _activity.resume_gate() == ApplicationActivity.ResumeGate.EXPLICIT_AFTER_LIFECYCLE


## 继续 on the focus pause: the game goes on with whatever was open.
func resume_from_focus_pause() -> bool:
	if not interaction_allowed() or not focus_held():
		return false
	input_context_changing.emit()
	_release_transition_actions()
	_activity.clear_resume_gate()
	_sync_application_pause()
	_render_state()
	interaction_changed.emit()
	return true


func _render_focus_layer() -> void:
	if focus_layer == null:
		return
	if focus_held():
		focus_layer.present(not lifecycle_capability().enabled())
	else:
		focus_layer.withdraw()


func configure_before_start(
	profile: GameSaveStorageProfile,
	files: SaveFileOperations = null,
	coordinator: OldPineSessionLoadCoordinator = null,
	settings_files: SaveFileOperations = null,
	window_capability: ApplicationWindowModeCapability = null,
	languages: LanguageCatalog = null,
) -> bool:
	if _configured or is_node_ready() or profile == null or not profile.is_valid():
		return false
	_profile = profile
	_files = files
	_coordinator = coordinator
	_settings_files = settings_files
	_window_capability = window_capability
	_languages = languages
	_configured = true
	return true


## The renderer said once in the game's log (godot.log), as it runs: a driver given on the command
## line or by the system may differ from the project's (BUILD.md, the release checklist).
static var _renderer_logged: bool = false


## One line at start, once per process: the version, the engine and the renderer in use
## (a driver given on the command line, by Steam or by Godot's own fallback may differ
## from the project's).
static func _log_renderer() -> void:
	if _renderer_logged:
		return
	_renderer_logged = true
	print(BuildIdentity.log_line())


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(GameMenu.HOST_GROUP)
	get_tree().auto_accept_quit = false # request_close() answers the window's close.
	_pause_actions = resume_button.get_parent() as Control
	_pause_home = _pause_actions.get_parent()
	slot_panel = SlotListPanel.new()
	shell_canvas.add_child(slot_panel)
	shell_canvas.move_child(slot_panel, recovery_panel.get_index() + 1)
	slot_panel.chosen.connect(choose_slot_row)
	slot_panel.cancelled.connect(cancel_slots)
	result_prompt.confirmed.connect(_on_result_confirmed)
	result_prompt.cancelled.connect(_on_result_cancelled)
	male_button.pressed.connect(func() -> void: select_new_game_gender(CharacterState.GENDER_MALE))
	female_button.pressed.connect(func() -> void: select_new_game_gender(CharacterState.GENDER_FEMALE))
	journey_start_button.pressed.connect(submit_new_game_setup)
	setup_cancel_button.pressed.connect(cancel_new_game_setup)
	random_name_button.pressed.connect(fill_random_name)
	player_name_edit.text_submitted.connect(func(_text: String) -> void: submit_new_game_setup())
	child_entered_tree.connect(_presentation_entered)
	if not _configured:
		_configured = true
	if _window_capability == null:
		_window_capability = GodotWindowModeCapability.new()
	_localization = LocalizationService.new(_languages)
	_settings_repository = ApplicationSettingsRepository.new(_settings_files)
	_settings_service = ApplicationSettingsService.new(_settings_repository, _window_capability, _localization)
	_settings_bootstrap_result = _settings_service.load_and_apply()
	_log_renderer()
	_apply_focus_pause(_settings_service.committed_snapshot().pause_on_focus_loss())
	_show_window_title()
	_add_version_marks()
	_configure_window_mode_options()
	_configure_resolution_options(_settings_service.committed_snapshot().resolution())
	_configure_ui_scale_options()
	_configure_language_options()
	_configure_battle_options()
	window_mode_option.get_popup().window_input.connect(_popup_system_input.bind(window_mode_option))
	resolution_option.get_popup().window_input.connect(_popup_system_input.bind(resolution_option))
	window_mode_option.item_selected.connect(_on_display_selected)
	resolution_option.item_selected.connect(_on_display_selected)
	battle_speed_option.get_popup().window_input.connect(_popup_system_input.bind(battle_speed_option))
	knockout_option.get_popup().window_input.connect(_popup_system_input.bind(knockout_option))
	battle_opening_option.get_popup().window_input.connect(_popup_system_input.bind(battle_opening_option))
	ui_scale_option.get_popup().window_input.connect(_popup_system_input.bind(ui_scale_option))
	ui_scale_option.item_selected.connect(func(_index: int) -> void: _ui_scale_choice = ui_scale_option.get_selected_id())
	graphics_quality_option.get_popup().window_input.connect(_popup_system_input.bind(graphics_quality_option))
	language_option.get_popup().window_input.connect(_popup_system_input.bind(language_option))
	key_page = settings_panel.key_page
	# After RuntimeHostSlot: it hears the keys before the host's nodes do (_input runs from
	# the last node up).
	focus_layer = FocusPauseLayer.new()
	add_child(focus_layer)
	focus_layer.resume_requested.connect(resume_from_focus_pause)
	# Pad support (owner, DECISIONS「手柄」): last, so it sees every
	# input event before the touch adapter takes touches.
	add_child(PadSupport.new())
	# 声音底座 (DECISIONS「声音底座」): the music, for the whole run.
	music = MusicDirector.new()
	music.name = "Music"
	add_child(music)
	music.attach(self)
	# 环境声 (DECISIONS「环境声」): the world's own sounds and the footsteps, for the whole run.
	ambience = AmbienceDirector.new()
	ambience.name = "Ambience"
	add_child(ambience)
	ambience.attach(self)
	quit_button.visible = not OS.has_feature("mobile")
	for back: Button in [setup_cancel_button, settings_cancel_button, recovery_cancel_button]:
		InputGlyphs.decorate(back, &"ui_cancel")
	result_prompt.cancel_action = &"ui_cancel"
	_set_state(ApplicationShellState.boot_inspecting())
	_host = HOST_SCENE.instantiate() as OldPineGameRuntimeHost
	_connect_host(_host)
	if not _host.configure_manual_before_start(_profile, _files, _coordinator):
		_show_request_failure(
			ApplicationOperationResult.Operation.INSPECT_SLOT,
			ApplicationShellState.ResultOrigin.MAIN_MENU,
		)
		return
	runtime_host_slot.add_child(_host)
	host_ready.emit(_host)


func _exit_tree() -> void:
	var tree: SceneTree = get_tree()
	if tree != null and tree.paused:
		tree.paused = false
	if tree != null:
		tree.auto_accept_quit = true
	if _localization != null:
		_localization.release()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		request_close()
	elif what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and is_inside_tree():
		_show_window_title()
		_show_version()
		if ui_scale_option != null and _settings_service != null:
			_configure_ui_scale_options()
		if battle_speed_option != null:
			_name_fast_battle_speed()


## The build's version, small and faint: the main menu's lower right corner, and under
## 系统's buttons (the pause panel's column, lent to the game menu's 系统 page).
var version_marks: Array[Label] = []


func _add_version_marks() -> void:
	var corner := Label.new()
	corner.name = "VersionMark"
	corner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	corner.offset_right = -28.0
	corner.offset_bottom = -20.0
	main_menu_panel.add_child(corner)
	var under := Label.new()
	under.name = "VersionMark"
	under.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_actions.add_child(under)
	version_marks = [corner, under]
	for mark: Label in version_marks:
		mark.theme_type_variation = &"SmallLabel"
		mark.modulate.a = 0.55
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.focus_mode = Control.FOCUS_NONE
		# Formatted here: an auto-translated text could not hold the version.
		mark.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	corner.modulate.a = 1.0
	corner.add_theme_color_override("font_color", Color("ffefc8"))
	corner.add_theme_color_override("font_outline_color", Color("172826e0"))
	corner.add_theme_constant_override("outline_size", 3)
	_show_version()


func _show_version() -> void:
	for mark: Label in version_marks:
		mark.text = BuildIdentity.shown()


## 分辨率's list follows the window to another monitor while 设置 is open.
func _process(_delta: float) -> void:
	if _pause_rows_owed and _host != null and not _host.request_pending() and not _host.saves_under_way():
		_pause_rows_owed = false
		var menu: GameMenu = _game_menu()
		if menu != null and menu_hosted() and menu.system_page.adopted():
			menu.system_page.fill(_pause_overview())
	if settings_visible() and settings_editable() and _settings_service.current_screen() != _resolution_screen:
		_configure_resolution_options(_selected_resolution())
	if settings_visible() and _ui_scale_levels_differ() != _ui_scale_offers_large:
		_configure_ui_scale_options()


## Whether 标准 and 大 draw differently in the window as it is: at 1280×720, 1600×900 and on
## a Steam Deck there is no room for the step more, and the page says so rather than offer a
## choice that changes nothing.
func _ui_scale_levels_differ() -> bool:
	var base := Vector2i(int(ProjectSettings.get_setting("display/window/size/viewport_width", 1280)), int(ProjectSettings.get_setting("display/window/size/viewport_height", 720)))
	return ApplicationUiScale.levels_differ(get_tree().root.size, base, OS.has_feature("android") or OS.has_feature("ios"))


## The window title follows the language; config/name stays as it is, it names the
## user data folder that holds the saves.
func _show_window_title() -> void:
	var window: Window = get_window()
	if window != null and window == get_tree().root and not OS.has_feature("headless"):
		window.title = tr("东方故事")


func localization() -> LocalizationService:
	return _localization


func _input(event: InputEvent) -> void:
	if not interaction_allowed():
		_release_transition_actions()
		get_viewport().set_input_as_handled()
		return
	if event.is_action(&"system_back"):
		get_viewport().set_input_as_handled()
		if event.is_action_pressed(&"system_back") and not event.is_echo():
			_handle_system_back()
		return
	# action_release clears polling, but an OS keyboard echo can set it again.
	# Quarantine only actions held across a transition until release/fresh press;
	# ordinary held gameplay movement and normal menu navigation stay untouched.
	var suppressed_repeat: bool = false
	for action: StringName in _transition_held_actions.duplicate():
		if not event.is_action(action):
			continue
		# A tilted stick sends fresh motion events even before it returns to neutral.
		var tilted: bool = event is InputEventJoypadMotion and action in PadSupport.DIRECTIONS and event.is_action_pressed(action)
		if event.is_echo() or tilted:
			Input.action_release(action)
			suppressed_repeat = true
		else:
			_transition_held_actions.erase(action)
	if suppressed_repeat:
		get_viewport().set_input_as_handled()
		return
	# LineEdit may consume Escape before unhandled input; Shell owns setup Back.
	if _state.mode() == ApplicationShellState.Mode.NEW_GAME_SETUP and event.is_action_pressed(&"ui_cancel") and not event.is_echo():
		cancel_new_game_setup()
		get_viewport().set_input_as_handled()
		return
	if _state.mode() in [
		ApplicationShellState.Mode.BOOT,
		ApplicationShellState.Mode.STARTING_SESSION,
		ApplicationShellState.Mode.SAVING,
	]:
		_release_transition_actions()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not interaction_allowed():
		get_viewport().set_input_as_handled()
		return
	# Start (menu_open) opens the menu where the HUD takes it; anywhere else (a fight, an
	# open panel, the pause itself) it is the pause key.
	var pause_pressed: bool = event.is_action_pressed("pause_game") or event.is_action_pressed("menu_open")
	var cancel_pressed: bool = event.is_action_pressed("ui_cancel")
	if not pause_pressed and not cancel_pressed:
		return
	var handled: bool = false
	match _state.mode():
		ApplicationShellState.Mode.PLAYING when focus_held():
			handled = resume_from_focus_pause()
		ApplicationShellState.Mode.PLAYING:
			if cancel_pressed and ExplorationPresentationBlocker.is_blocked(get_tree()):
				var panel: ResponsivePanelLayout = ResponsivePanelLayout.top_interaction_panel(get_tree())
				if panel != null:
					panel.dismiss_requested.emit()
					handled = true
				else:
					handled = request_pause()
			elif pause_pressed:
				handled = request_pause()
		ApplicationShellState.Mode.PAUSED:
			if pause_pressed or cancel_pressed:
				handled = request_resume()
		ApplicationShellState.Mode.RESULT:
			if cancel_pressed:
				handled = dismiss_current_result()
		ApplicationShellState.Mode.SETTINGS:
			if cancel_pressed:
				handled = cancel_settings()
		ApplicationShellState.Mode.RECOVERY_CHOICE:
			if cancel_pressed:
				handled = cancel_recovery_choice()
		ApplicationShellState.Mode.NEW_GAME_SETUP:
			if cancel_pressed:
				handled = cancel_new_game_setup()
		ApplicationShellState.Mode.SLOT_LIST:
			if cancel_pressed:
				handled = cancel_slots()
	if handled:
		get_viewport().set_input_as_handled()


func runtime_host() -> OldPineGameRuntimeHost:
	return _host


func set_exit_capability(capability: ApplicationExitCapability) -> void:
	if capability != null:
		_exit_capability = capability


func _popup_system_input(event: InputEvent, option: OptionButton) -> void:
	if not interaction_allowed():
		_release_transition_actions()
		option.get_popup().set_input_as_handled()
		return
	# A native/embedded Popup is its own Viewport and receives focused input before
	# the root. Keep the same Shell policy rather than inventing a popup-state flag.
	if event.is_action(&"system_back"):
		option.get_popup().set_input_as_handled()
		if event.is_action_pressed(&"system_back"):
			_handle_system_back()


## The list open under one of 设置's options is closed; whether one was.
func _hide_open_popup() -> bool:
	for option: OptionButton in [window_mode_option, resolution_option, ui_scale_option, graphics_quality_option, language_option, battle_speed_option, knockout_option, battle_opening_option, day_night_option]:
		if option.get_popup().visible:
			option.get_popup().hide()
			return true
	return false


func _handle_system_back() -> void:
	if not interaction_allowed():
		return
	if _state.mode() in [ApplicationShellState.Mode.BOOT, ApplicationShellState.Mode.STARTING_SESSION, ApplicationShellState.Mode.SAVING] or (_host != null and _host.request_pending()):
		return
	input_context_changing.emit()
	if _hide_open_popup():
		return
	match _state.mode():
		ApplicationShellState.Mode.RESULT:
			dismiss_current_result()
		ApplicationShellState.Mode.SETTINGS:
			cancel_settings()
		ApplicationShellState.Mode.RECOVERY_CHOICE:
			cancel_recovery_choice()
		ApplicationShellState.Mode.NEW_GAME_SETUP:
			cancel_new_game_setup()
		ApplicationShellState.Mode.SLOT_LIST:
			cancel_slots()
		ApplicationShellState.Mode.PAUSED:
			request_resume()
		ApplicationShellState.Mode.PLAYING when focus_held():
			resume_from_focus_pause()
		ApplicationShellState.Mode.PLAYING:
			var panel: ResponsivePanelLayout = ResponsivePanelLayout.top_interaction_panel(get_tree())
			if panel != null:
				panel.dismiss_requested.emit()
			else:
				request_pause()
		ApplicationShellState.Mode.MAIN_MENU:
			if _host_is_exactly_empty() and not _quit_requested:
				_quit()


func shell_state() -> ApplicationShellState:
	return _state


func slot_inspection() -> ApplicationSlotInspection:
	return _slot_inspection


func last_result() -> ApplicationOperationResult:
	return _last_result


func storage_profile_id() -> StringName:
	return _profile.profile_id if _profile != null else &""


func is_configured() -> bool:
	return _configured


func menu_visible() -> bool:
	return main_menu_panel != null and main_menu_panel.visible


## The pause shows: its own panel, or the game menu holding its buttons (系统).
func pause_visible() -> bool:
	return pause_panel != null and (pause_panel.visible or menu_hosted())


## Whether the game menu shows the pause's buttons now (its 系统 page).
func menu_hosted() -> bool:
	return _pause_actions != null and _state.mode() == ApplicationShellState.Mode.PAUSED and _pause_actions.get_parent() != _pause_home


## The 武学 page switched the 武学谱's look (MartialChartPreference): kept with the settings.
func persist_martial_chart_style(style: int) -> bool:
	if _settings_service == null or not MartialChartPreference.is_valid(style):
		return false
	return _settings_service.apply_and_persist_martial_chart_style(style).outcome() == ApplicationSettingsServiceResult.Outcome.SUCCESS


## The game menu asks for 系统, which is the pause (GameMenu.open()).
func request_menu(tab: int) -> bool:
	if tab != GameMenu.Tab.SYSTEM:
		return false
	if _state.mode() == ApplicationShellState.Mode.PAUSED:
		return true
	return request_pause()


## The Session's game menu, when one is there to show the pause.
func _game_menu() -> GameMenu:
	var session: WorldSessionController = null if _host == null else _host.current_session() as WorldSessionController
	if session == null or not is_instance_valid(session) or not session.is_inside_tree() or not session.has_node("SharedGameplayUI"):
		return null
	var menu: GameMenu = session.shared_ui().menu
	return menu if is_instance_valid(menu) and menu.is_inside_tree() else null


## The pause shows in the game menu (its 系统 page holds the pause's rows); without a
## Session's menu, in the pause panel as before. A fight shows only 系统.
func _render_pause_surface(mode: int) -> void:
	var menu: GameMenu = _game_menu()
	# The slot list lies over the pause: its rows stay where they are, stepped back.
	var paused: bool = mode == ApplicationShellState.Mode.PAUSED
	var hosted: bool = menu != null and (paused or (_slips_up(mode) and _slot_origin == ApplicationShellState.SettingsOrigin.PAUSED and _pause_page != null))
	var home: Node = menu.system_mount if hosted else _pause_home
	if _pause_actions.get_parent() != home:
		# The rows leave the 系统 page as the buttons they were.
		var left: SystemPage = _pause_page.get_ref() as SystemPage if _pause_page != null else null
		if left != null:
			left.release()
		else:
			SystemPage.strip([resume_button, save_button, pause_load_button, pause_settings_button, return_button])
		_pause_page = null
		ResponsivePanelLayout.reparent_content(_pause_actions, home)
	if hosted:
		# On the 系统 page the rows are plaques, beside what the journey and the slots say now
		# (DECISIONS「系统页」).
		if not menu.system_page.adopted():
			menu.system_page.adopt(resume_button, save_button, pause_load_button, pause_settings_button, return_button)
			_pause_page = weakref(menu.system_page)
		if paused:
			menu.system_page.fill(_pause_overview())
	# The 系统 tab names the page; the panel keeps its 暂停 title.
	(_pause_actions.get_node("Title") as Control).visible = not hosted
	pause_panel.visible = paused and not hosted
	if menu == null:
		return
	if hosted and not menu.in_pause_view():
		var session: WorldSessionController = _host.current_session() as WorldSessionController
		menu.begin_pause_view(session.combat_encounter_coordinator().has_active_encounter())
	elif mode == ApplicationShellState.Mode.PLAYING and menu.in_pause_view():
		menu.end_pause_view()


## What the 系统 page says beside the pause's rows: the journey being played and the slots as
## their files read now.
func _pause_overview() -> ApplicationPauseOverview:
	var overview := ApplicationPauseOverview.new()
	var session: WorldSessionController = null if _host == null else _host.current_session() as WorldSessionController
	if session == null:
		return overview
	var player: WorldPlayerRuntimeState = session.player_runtime()
	overview.display_name = player.facts.display_name
	overview.gender = player.state.gender
	overview.ghost = player.state.ghost
	var here: WorldLocationState = player.world_location()
	overview.zone_id = &"" if here == null else here.zone_id
	overview.played_seconds = session.played_seconds()
	overview.objective = OldPineWorldSaveCapture.objective_of(player.state)
	overview.run_id = session.item_id_allocator().scope
	# A save being written (the player's, or one the game makes on its own thread: the
	# autosave takes over a second) has the files: the rows as last read, and the page is told
	# again once the write is done (_process). Pausing never waits for a write.
	_pause_rows_owed = _host.request_pending() or _host.saves_under_way()
	overview.set_rows(_host.slots() if _pause_rows_owed else _host.read_slots())
	overview.settings_line = _settings_line()
	return overview


## 设置's line on the 系统 page: how the window is shown, where that can be chosen, and the
## language shown ("窗口 · 简体中文"; the language in effect, also while it follows the system).
func _settings_line() -> String:
	var parts: Array[String] = []
	if _settings_service != null and _settings_service.can_edit_window_mode() and window_mode_option != null and window_mode_option.selected >= 0:
		parts.append(tr(window_mode_option.get_item_text(window_mode_option.selected)))
	if _localization != null and _settings_service != null:
		var language: LanguageDefinition = _localization.language_for(_settings_service.committed_snapshot().language())
		if language != null:
			parts.append(language.name)
	return " · ".join(parts)


func recovery_visible() -> bool:
	return recovery_panel != null and recovery_panel.visible


func busy_visible() -> bool:
	return busy_overlay != null and busy_overlay.visible


func result_visible() -> bool:
	return result_overlay != null and result_overlay.visible


func continue_enabled() -> bool:
	return continue_button != null and not continue_button.disabled


func recovery_enabled() -> bool:
	return recovery_button != null and not recovery_button.disabled


func status_text() -> String:
	return "" if status_label == null else status_label.text


func settings_visible() -> bool:
	return settings_panel != null and settings_panel.visible


func settings_editable() -> bool:
	return _settings_service != null and _settings_service.can_edit_window_mode()


func committed_window_mode() -> int:
	return (
		_settings_service.committed_snapshot().window_mode()
		if _settings_service != null
		else ApplicationWindowMode.Value.WINDOWED
	)


func settings_storage_path() -> String:
	return ApplicationSettingsRepository.SETTINGS_PATH


func settings_bootstrap_result() -> ApplicationSettingsServiceResult:
	return _settings_bootstrap_result


func request_new_game_from_menu() -> bool:
	if not interaction_allowed():
		return false
	if _state.mode() != ApplicationShellState.Mode.MAIN_MENU:
		return false
	if _slot_inspection != null and _slot_inspection.has_save_material():
		return _show_new_game_confirmation()
	return _open_new_game_setup()


func request_continue_from_menu() -> bool:
	if not interaction_allowed():
		return false
	if (
		_state.mode() != ApplicationShellState.Mode.MAIN_MENU
		or _slot_inspection == null
		or not _slot_inspection.continue_available()
	):
		return false
	_last_result = null
	_starting_zone = _row_zone(_inspected_slot)
	_set_state(ApplicationShellState.starting(ApplicationShellState.Operation.CONTINUE))
	if _host != null and _host.request_continue(_inspected_slot):
		return true
	_show_request_failure(
		ApplicationOperationResult.Operation.CONTINUE,
		ApplicationShellState.ResultOrigin.MAIN_MENU,
	)
	return false


## 退出游戏 on the main menu: the game closes (as Back does there).
func request_quit_from_menu() -> bool:
	if not interaction_allowed() or _state.mode() != ApplicationShellState.Mode.MAIN_MENU or not _host_is_exactly_empty() or _quit_requested:
		return false
	return _quit()


func _quit() -> bool:
	_quit_requested = true
	_leave_after_saves()
	return true


## The game ends once a save it is making by itself is written. The way out waits for that anyway as the
## game comes down, where one the disk never ends would hold the window for good; so it is waited for here,
## over frames, and no longer than any save is.
func _leave_after_saves() -> void:
	var since_ms: int = Time.get_ticks_msec()
	if _host != null and _host.saves_under_way() and not busy_visible():
		_set_state(ApplicationShellState.saving())
	while _host != null and _host.saves_under_way():
		if Time.get_ticks_msec() - since_ms >= leave_wait_ms:
			push_warning("quit: a save under way not written after %d ms, the game ends without it" % (Time.get_ticks_msec() - since_ms))
			_exit_capability.end_now(get_tree())
			return
		await get_tree().process_frame
	_exit_capability.request_quit(get_tree())


## The window is being closed: its ×, Alt+F4, the taskbar (DECISIONS「关窗口先存一份」). With no
## journey to lose the game quits, as 退出游戏 does. Over one the journey is saved first into the
## autosave's slot, and only where it cannot be does the game ask, as 返回主菜单 does, saying what
## stopped the save. A save already being written is waited for.
func request_close(now_ms: int = Time.get_ticks_msec()) -> void:
	if _quit_requested:
		return
	if _closing:
		if now_ms - _closing_since_ms >= SAVING_TOO_LONG_MS:
			_quit_requested = true
			push_warning("closing save: not written after %d ms, the game ends without it" % (now_ms - _closing_since_ms))
			_exit_capability.end_now(get_tree())
		return
	_closing_since_ms = now_ms
	if _host == null or _host.current_session() == null or _state.mode() == ApplicationShellState.Mode.STARTING_SESSION:
		_quit() # Going back to the main menu or loading another save: the player has let this one go.
	elif _at_opening_card():
		_quit() # Nothing has happened yet, and the autosave's slot may hold another character's journey.
	elif _state.mode() == ApplicationShellState.Mode.SAVING:
		_closing = true
		_closing_origin = ApplicationShellState.ResultOrigin.PAUSED
	elif _asks_to_quit():
		if now_ms - _quit_asked_ms >= QUIT_AGAIN_MS:
			_quit()
	else:
		_back_to_journey()
		_closing_origin = ApplicationShellState.ResultOrigin.PAUSED if _state.mode() == ApplicationShellState.Mode.PAUSED else ApplicationShellState.ResultOrigin.PLAYING
		_closing = _host.request_closing_save()
		if _closing:
			_set_state(ApplicationShellState.saving())
		else:
			_ask_to_quit(now_ms)


## Whether the journey under way has yet to begin: New Game's opening card waits or is still up.
func _at_opening_card() -> bool:
	var session: WorldSessionController = _host.current_session()
	var cards: PlayerLifeOverlay = session.shared_ui().life_overlay
	return session.opening_card_due() or (is_instance_valid(cards) and cards.opening_shown())


func _asks_to_quit() -> bool:
	return _state.mode() == ApplicationShellState.Mode.RESULT and _result_asks() and _last_result.operation() == ApplicationOperationResult.Operation.QUIT


## 取消 goes back to the pause or the world, where the save may be made possible (a step out of the
## doorway, the fight fought out).
func _ask_to_quit(now_ms: int = Time.get_ticks_msec()) -> void:
	var saved: OldPineRuntimeSaveLoadResult = _host.last_save_result()
	_result_detail = "" if saved == null else ApplicationMessageCatalog.text_for(ApplicationProductResultMapper.runtime_result(ApplicationOperationResult.Operation.SAVE, saved).message_key())
	_last_result = ApplicationOperationResult.new(
		ApplicationOperationResult.Operation.QUIT,
		ApplicationOperationResult.Outcome.CONFIRMATION_REQUIRED,
		&"return.confirm",
	)
	_quit_asked_ms = now_ms
	_set_state(ApplicationShellState.result(_closing_origin))
	if not interaction_allowed():
		get_window().request_attention() # Closed from the taskbar with another window in front.


## What the shell shows over the pause or the world is put away, as 取消 does there.
func _back_to_journey() -> void:
	_hide_open_popup()
	if _state.mode() == ApplicationShellState.Mode.RESULT:
		_dismiss_result()
	if _state.mode() == ApplicationShellState.Mode.SETTINGS:
		_leave_settings()
	if _state.mode() in [ApplicationShellState.Mode.SETTINGS, ApplicationShellState.Mode.SLOT_LIST]:
		_set_state(ApplicationShellState.paused())


## The 界面缩放 setting in force (percent).
func ui_scale_percent() -> int:
	return _settings_service.committed_snapshot().ui_scale() if _settings_service != null else ApplicationUiScale.DEFAULT


## Whether a journey is under way (the title shows only while none is).
func session_running() -> bool:
	return _host != null and not _host_is_exactly_empty()


## The map of the save 继续 would load ("" when there is none).
func continue_place() -> StringName:
	return _map_of(_row_zone(_inspected_slot))


## The map the session being started opens at ("" for a new journey).
func starting_place() -> StringName:
	return _map_of(_starting_zone)


func _row_zone(slot_id: StringName) -> StringName:
	if _host == null or slot_id == &"":
		return &""
	for row: GameSaveSlotSummary in _host.slots():
		if row.slot_id == slot_id:
			return row.zone_id
	return &""


static func _map_of(zone_id: StringName) -> StringName:
	var zone: ZoneDefinition = null if zone_id == &"" else GameContent.catalog().zone(zone_id)
	return &"" if zone == null else zone.map_id


func request_recovery_choice_from_menu() -> bool:
	if not interaction_allowed():
		return false
	if (
		_state.mode() != ApplicationShellState.Mode.MAIN_MENU
		or _slot_inspection == null
		or not _slot_inspection.recovery_available()
	):
		return false
	_set_state(ApplicationShellState.recovery_choice())
	return true


func cancel_recovery_choice() -> bool:
	if not interaction_allowed():
		return false
	if _state.mode() != ApplicationShellState.Mode.RECOVERY_CHOICE:
		return false
	_set_state(ApplicationShellState.main_menu())
	return true


func request_settings_from_main_menu() -> bool:
	if not interaction_allowed():
		return false
	if _state.mode() != ApplicationShellState.Mode.MAIN_MENU:
		return false
	return _open_settings(ApplicationShellState.SettingsOrigin.MAIN_MENU)


func request_settings_from_pause() -> bool:
	if not interaction_allowed():
		return false
	if _state.mode() != ApplicationShellState.Mode.PAUSED or not get_tree().paused:
		return false
	return _open_settings(ApplicationShellState.SettingsOrigin.PAUSED)


func cancel_settings() -> bool:
	if not interaction_allowed():
		return false
	if _state.mode() != ApplicationShellState.Mode.SETTINGS:
		return false
	var origin: int = _state.settings_origin()
	_leave_settings()
	return _return_from_settings(origin)


## What was tried on the page and not applied is taken back.
func _leave_settings() -> void:
	settings_status_label.text = ""
	if _settings_service != null:
		_settings_service.restore_display()


func apply_settings() -> bool:
	if not interaction_allowed():
		return false
	if _state.mode() != ApplicationShellState.Mode.SETTINGS or _settings_service == null:
		return false
	if language_row.visible and _selected_language() != _settings_service.committed_snapshot().language():
		var switched: ApplicationSettingsServiceResult = _settings_service.apply_and_persist_language(_selected_language())
		if switched.outcome() == ApplicationSettingsServiceResult.Outcome.PERSISTENCE_FAILURE:
			settings_status_label.text = "语言已切换，但这项设置未能保存。"
			return false
		if not switched.succeeded():
			settings_status_label.text = "无法切换到这种语言。"
			_select_committed_language()
			return false
	# What the player picked: with 标准 alone on the list a kept 大 stays kept (for a larger
	# window or monitor).
	if _ui_scale_choice != _settings_service.committed_snapshot().ui_scale():
		var scaled: ApplicationSettingsServiceResult = _settings_service.apply_and_persist_ui_scale(_ui_scale_choice)
		if scaled.outcome() == ApplicationSettingsServiceResult.Outcome.PERSISTENCE_FAILURE:
			settings_status_label.text = "界面缩放已生效，但未能保存。"
			return false
	var committed: ApplicationSettingsSnapshot = _settings_service.committed_snapshot()
	if battle_speed_option.get_selected_id() != committed.battle_speed() or hit_flash_check.button_pressed != committed.hit_flash() or knockout_option.get_selected_id() != committed.after_knockout():
		var battle: ApplicationSettingsServiceResult = _settings_service.apply_and_persist_battle(battle_speed_option.get_selected_id(), hit_flash_check.button_pressed, knockout_option.get_selected_id())
		if battle.outcome() == ApplicationSettingsServiceResult.Outcome.PERSISTENCE_FAILURE:
			settings_status_label.text = "战斗设置已生效，但未能保存。"
			return false
	if objective_hints_check.button_pressed != committed.objective_hints():
		var hints: ApplicationSettingsServiceResult = _settings_service.apply_and_persist_objective_hints(objective_hints_check.button_pressed)
		if hints.outcome() == ApplicationSettingsServiceResult.Outcome.PERSISTENCE_FAILURE:
			settings_status_label.text = "目标提示已生效，但未能保存。"
			return false
	if focus_pause_check.visible and focus_pause_check.button_pressed != committed.pause_on_focus_loss():
		var focus_pause: ApplicationSettingsServiceResult = _settings_service.apply_and_persist_pause_on_focus_loss(focus_pause_check.button_pressed)
		_apply_focus_pause(focus_pause.snapshot().pause_on_focus_loss())
		if focus_pause.outcome() == ApplicationSettingsServiceResult.Outcome.PERSISTENCE_FAILURE:
			settings_status_label.text = "切出窗口时暂停已生效，但未能保存。"
			return false
	if autosave_notice_check.button_pressed != committed.autosave_notice():
		var notice: ApplicationSettingsServiceResult = _settings_service.apply_and_persist_autosave_notice(autosave_notice_check.button_pressed)
		if notice.outcome() == ApplicationSettingsServiceResult.Outcome.PERSISTENCE_FAILURE:
			settings_status_label.text = "自动存档提示已生效，但未能保存。"
			return false
	if dialogue_auto_check.button_pressed != committed.dialogue_auto():
		var auto: ApplicationSettingsServiceResult = _settings_service.apply_and_persist_dialogue_auto(dialogue_auto_check.button_pressed)
		if auto.outcome() == ApplicationSettingsServiceResult.Outcome.PERSISTENCE_FAILURE:
			settings_status_label.text = "对白自动继续已生效，但未能保存。"
			return false
	if newcomer_tips_check.button_pressed != committed.newcomer_tips():
		var tips: ApplicationSettingsServiceResult = _settings_service.apply_and_persist_newcomer_tips(newcomer_tips_check.button_pressed)
		if tips.outcome() == ApplicationSettingsServiceResult.Outcome.PERSISTENCE_FAILURE:
			settings_status_label.text = "新手提示已生效，但未能保存。"
			return false
	if graphics_quality_option.get_selected_id() != committed.graphics_quality():
		var drawn: ApplicationSettingsServiceResult = _settings_service.apply_and_persist_graphics_quality(graphics_quality_option.get_selected_id())
		if drawn.outcome() == ApplicationSettingsServiceResult.Outcome.PERSISTENCE_FAILURE:
			settings_status_label.text = "画质已生效，但未能保存。"
			return false
	if day_night_option.get_selected_id() != committed.day_night():
		var lit: ApplicationSettingsServiceResult = _settings_service.apply_and_persist_day_night(day_night_option.get_selected_id())
		if lit.outcome() == ApplicationSettingsServiceResult.Outcome.PERSISTENCE_FAILURE:
			settings_status_label.text = "昼夜设置已生效，但未能保存。"
			return false
	if battle_opening_option.get_selected_id() != committed.battle_opening():
		var opened: ApplicationSettingsServiceResult = _settings_service.apply_and_persist_battle_opening(battle_opening_option.get_selected_id())
		if opened.outcome() == ApplicationSettingsServiceResult.Outcome.PERSISTENCE_FAILURE:
			settings_status_label.text = "战斗开场已生效，但未能保存。"
			return false
	if roundi(master_volume_slider.value) != committed.master_volume():
		var heard: ApplicationSettingsServiceResult = _settings_service.apply_and_persist_master_volume(roundi(master_volume_slider.value))
		if heard.outcome() == ApplicationSettingsServiceResult.Outcome.PERSISTENCE_FAILURE:
			settings_status_label.text = "音量已生效，但未能保存。"
			return false
	if roundi(music_volume_slider.value) != committed.music_volume():
		var tuned: ApplicationSettingsServiceResult = _settings_service.apply_and_persist_music_volume(roundi(music_volume_slider.value))
		if tuned.outcome() == ApplicationSettingsServiceResult.Outcome.PERSISTENCE_FAILURE:
			settings_status_label.text = "音量已生效，但未能保存。"
			return false
	if roundi(ambience_volume_slider.value) != committed.ambience_volume():
		var aired: ApplicationSettingsServiceResult = _settings_service.apply_and_persist_ambience_volume(roundi(ambience_volume_slider.value))
		if aired.outcome() == ApplicationSettingsServiceResult.Outcome.PERSISTENCE_FAILURE:
			settings_status_label.text = "音量已生效，但未能保存。"
			return false
	if roundi(effects_volume_slider.value) != committed.effects_volume():
		var struck: ApplicationSettingsServiceResult = _settings_service.apply_and_persist_effects_volume(roundi(effects_volume_slider.value))
		if struck.outcome() == ApplicationSettingsServiceResult.Outcome.PERSISTENCE_FAILURE:
			settings_status_label.text = "音量已生效，但未能保存。"
			return false
	if not _settings_service.can_edit_window_mode():
		# The platform keeps the window; every other setting has applied above.
		settings_status_label.text = ""
		return _return_from_settings(_state.settings_origin())
	var result: ApplicationSettingsServiceResult = _settings_service.apply_and_persist_display(_window_mode_to_keep(), _resolution_to_keep())
	match result.outcome():
		ApplicationSettingsServiceResult.Outcome.SUCCESS:
			settings_status_label.text = ""
			return _return_from_settings(_state.settings_origin())
		ApplicationSettingsServiceResult.Outcome.PERSISTENCE_FAILURE:
			settings_status_label.text = "窗口模式已在本次运行中生效，但这项设置未能保存。"
			return false
		ApplicationSettingsServiceResult.Outcome.APPLY_FAILURE:
			settings_status_label.text = "无法切换窗口模式。"
			_settings_service.restore_display()
			_select_committed_window_mode()
			_configure_resolution_options(_settings_service.committed_snapshot().resolution())
			return false
		_:
			settings_status_label.text = "窗口模式由这个平台管理。"
			return false


func _open_settings(origin: int) -> bool:
	if (
		origin not in [
			ApplicationShellState.SettingsOrigin.MAIN_MENU,
			ApplicationShellState.SettingsOrigin.PAUSED,
		]
		or (origin == ApplicationShellState.SettingsOrigin.PAUSED and not get_tree().paused)
	):
		return false
	settings_status_label.text = ""
	_select_committed_window_mode()
	_configure_resolution_options(_settings_service.committed_snapshot().resolution())
	_configure_ui_scale_options()
	_select_committed_ui_scale()
	_select_committed_language()
	_select_committed_battle()
	return _set_state(ApplicationShellState.settings(origin))


func _return_from_settings(origin: int) -> bool:
	if origin == ApplicationShellState.SettingsOrigin.PAUSED:
		if not get_tree().paused:
			return false
		_back_onto = pause_settings_button
		return _set_state(ApplicationShellState.paused())
	if origin == ApplicationShellState.SettingsOrigin.MAIN_MENU:
		_back_onto = menu_settings_button
		return _set_state(ApplicationShellState.main_menu())
	return false


func request_recovery_source(source: int) -> bool:
	if not interaction_allowed():
		return false
	if (
		_state.mode() != ApplicationShellState.Mode.RECOVERY_CHOICE
		or _slot_inspection == null
		or not _slot_inspection.has_recovery_source(source)
	):
		return false
	_last_result = null
	_set_state(ApplicationShellState.starting(ApplicationShellState.Operation.RECOVER))
	if _host != null and _host.request_recovery(source, _inspected_slot):
		return true
	_show_request_failure(
		ApplicationOperationResult.Operation.RECOVER,
		ApplicationShellState.ResultOrigin.MAIN_MENU,
	)
	return false


func request_pause() -> bool:
	if not interaction_allowed() or focus_held():
		return false
	if (
		_state.mode() != ApplicationShellState.Mode.PLAYING
		or _host == null
		or _host.request_pending()
		or _host.current_session() == null
		or not _host.session_invariant_holds()
	):
		return false
	get_tree().paused = true
	_set_state(ApplicationShellState.paused())
	return true


func request_resume() -> bool:
	if not interaction_allowed():
		return false
	if (
		_state.mode() != ApplicationShellState.Mode.PAUSED
		or _host == null
		or _host.request_pending()
		or _host.current_session() == null
		or not _host.session_invariant_holds()
	):
		return false
	_activity.clear_resume_gate()
	_set_state(ApplicationShellState.playing())
	get_tree().paused = false
	return true


## Saves to the slot selected, without the list.
func request_save_from_pause() -> bool:
	if not interaction_allowed():
		return false
	if (
		_state.mode() != ApplicationShellState.Mode.PAUSED
		or not get_tree().paused
		or _host == null
	):
		return false
	return _save_to(&"")


## `from_slips`: the slot was picked on its slip, where the save is seen being written.
func _save_to(slot_id: StringName, from_slips: bool = false) -> bool:
	_last_result = null
	_result_detail = ""
	_saving_slot = slot_id if from_slips else &""
	_set_state(ApplicationShellState.saving())
	if _host.request_save(slot_id):
		return true
	_saving_slot = &""
	_show_request_failure(
		ApplicationOperationResult.Operation.SAVE,
		ApplicationShellState.ResultOrigin.PAUSED,
	)
	return false


## The slot list, to save in (系统's 存档).
func request_save_slots() -> bool:
	if not interaction_allowed() or _state.mode() != ApplicationShellState.Mode.PAUSED or not get_tree().paused:
		return false
	return _open_slots(SlotPurpose.SAVE, ApplicationShellState.SettingsOrigin.PAUSED)


## The slot list, to load from (the main menu's 读取存档, 系统's 读档).
func request_load_slots() -> bool:
	if not interaction_allowed():
		return false
	match _state.mode():
		ApplicationShellState.Mode.MAIN_MENU:
			return _open_slots(SlotPurpose.LOAD, ApplicationShellState.SettingsOrigin.MAIN_MENU)
		ApplicationShellState.Mode.PAUSED:
			return get_tree().paused and _open_slots(SlotPurpose.LOAD, ApplicationShellState.SettingsOrigin.PAUSED)
	return false


func _open_slots(purpose: int, origin: int) -> bool:
	if _host == null or _host.request_pending():
		return false
	_slot_purpose = purpose
	_slot_origin = origin
	_slot_rows = _host.read_slots().duplicate()
	if purpose == SlotPurpose.SAVE:
		# Nobody saves to the 决战前 slot (only the act before the battle writes it) or to the
		# 死前存档 (only a death writes it, DECISIONS「死前存档」).
		for index: int in range(_slot_rows.size() - 1, -1, -1):
			if _slot_rows[index].slot_id in [GameSaveSnapshot.KEEP_SLOT_ID, GameSaveSnapshot.DEATH_SLOT_ID]:
				_slot_rows.remove_at(index)
	_previous_autosave_row = -1
	_asked_row = -1
	_saving_slot = &""
	if purpose == SlotPurpose.LOAD:
		var previous: GameSaveSlotSummary = _host.previous_autosave()
		if previous.state == GameSaveSlotSummary.State.READY:
			_previous_autosave_row = _slot_rows.size()
			_slot_rows.append(previous)
	var rows: Array[Array] = []
	var headings: Array[String] = []
	for index: int in _slot_rows.size():
		var row: GameSaveSlotSummary = _slot_rows[index]
		var heading: String = tr("上一份自动存档") if index == _previous_autosave_row else ""
		headings.append(heading)
		rows.append([ApplicationSlotText.row(row, heading), _row_enabled(row)])
	slot_panel.present(tr("存档") if purpose == SlotPurpose.SAVE else tr("读取存档"), rows, _slot_rows, headings, purpose == SlotPurpose.SAVE, _pause_paper() if origin == ApplicationShellState.SettingsOrigin.PAUSED else null)
	return _set_state(ApplicationShellState.slot_list(origin))


## The 系统 page's paper while the pause shows on it (DECISIONS「存档栏」: a slot is picked on
## its slip there); null without the page, or where it is too narrow for its paper.
func _pause_paper() -> SystemPaper:
	var menu: GameMenu = _game_menu()
	if menu == null or not menu.system_page.adopted() or not menu.system_page.paper_shown() or not menu.system_page.paper.is_visible_in_tree():
		return null
	return menu.system_page.paper


## Whether the slot list is up in `mode`: its rows, a question about one of them, or a save
## being written to the one picked.
func _slips_up(mode: int) -> bool:
	match mode:
		ApplicationShellState.Mode.SLOT_LIST:
			return true
		ApplicationShellState.Mode.RESULT:
			return _back_to_slots
		ApplicationShellState.Mode.SAVING:
			return _saving_slot != &""
	return false


func _row_enabled(row: GameSaveSlotSummary) -> bool:
	if _slot_purpose == SlotPurpose.SAVE:
		return row.slot_id != GameSaveSnapshot.AUTO_SLOT_ID
	if row.state == GameSaveSlotSummary.State.READY:
		return true
	# A save that does not load is looked into from the main menu, where its recovery is.
	return _slot_origin == ApplicationShellState.SettingsOrigin.MAIN_MENU and (row.state != GameSaveSlotSummary.State.EMPTY or row.recoverable)


func cancel_slots() -> bool:
	if not interaction_allowed() or _state.mode() != ApplicationShellState.Mode.SLOT_LIST:
		return false
	if _slot_origin == ApplicationShellState.SettingsOrigin.PAUSED:
		_back_onto = save_button if _slot_purpose == SlotPurpose.SAVE else pause_load_button
	else:
		_back_onto = load_button
	_set_state(ApplicationShellState.paused() if _slot_origin == ApplicationShellState.SettingsOrigin.PAUSED else ApplicationShellState.main_menu())
	return true


## The player picked row `index` of the list.
func choose_slot_row(index: int) -> bool:
	if not interaction_allowed() or _state.mode() != ApplicationShellState.Mode.SLOT_LIST or index < 0 or index >= _slot_rows.size():
		return false
	var row: GameSaveSlotSummary = _slot_rows[index]
	if not _row_enabled(row):
		return false
	_pending_slot = row.slot_id
	_pending_source = GameSaveRecoverySource.Value.BACKUP if index == _previous_autosave_row else -1
	_asked_row = index
	if _slot_purpose == SlotPurpose.SAVE:
		if row.state == GameSaveSlotSummary.State.EMPTY and not row.recoverable:
			return _save_to(row.slot_id, true)
		return _ask_about_row(ApplicationOperationResult.Operation.SAVE, &"slot.overwrite_other_confirm" if _others_save(row) else &"slot.overwrite_confirm", row)
	if _slot_origin == ApplicationShellState.SettingsOrigin.PAUSED:
		_load_origin = ApplicationShellState.ResultOrigin.PAUSED
		return _ask_about_row(ApplicationOperationResult.Operation.LOAD, &"slot.load_confirm", row)
	if _pending_source >= 0:
		_set_state(ApplicationShellState.starting(ApplicationShellState.Operation.RECOVER))
		if _host.request_recovery(_pending_source, row.slot_id):
			return true
		_show_request_failure(ApplicationOperationResult.Operation.RECOVER, ApplicationShellState.ResultOrigin.MAIN_MENU)
		return false
	if row.state != GameSaveSlotSummary.State.READY:
		# What is wrong with it, and its recovery, on the main menu.
		_slot_inspection = null
		_set_state(ApplicationShellState.boot_inspecting())
		if _host.request_slot_inspection_of(row.slot_id):
			return true
		_show_request_failure(ApplicationOperationResult.Operation.INSPECT_SLOT, ApplicationShellState.ResultOrigin.MAIN_MENU)
		return false
	_last_result = null
	_starting_zone = row.zone_id
	_set_state(ApplicationShellState.starting(ApplicationShellState.Operation.CONTINUE))
	if _host.request_continue(row.slot_id):
		return true
	_show_request_failure(ApplicationOperationResult.Operation.CONTINUE, ApplicationShellState.ResultOrigin.MAIN_MENU)
	return false


## Whether `row` holds a save of another journey than the one being played (another character's).
func _others_save(row: GameSaveSlotSummary) -> bool:
	var session: WorldSessionController = null if _host == null else _host.current_session() as WorldSessionController
	return session != null and row.state == GameSaveSlotSummary.State.READY and row.run_id != session.item_id_allocator().scope


func _ask_about_row(operation: int, message_key: StringName, row: GameSaveSlotSummary) -> bool:
	_last_result = ApplicationOperationResult.new(operation, ApplicationOperationResult.Outcome.CONFIRMATION_REQUIRED, message_key)
	_result_detail = ApplicationSlotText.row(row, tr("上一份自动存档") if _pending_source >= 0 else "").get_slice("\n", 0)
	_back_to_slots = true
	_set_state(ApplicationShellState.result(
		ApplicationShellState.ResultOrigin.PAUSED if _slot_origin == ApplicationShellState.SettingsOrigin.PAUSED else ApplicationShellState.ResultOrigin.MAIN_MENU
	))
	return true


## The save the death card can go back to (DECISIONS「减轻死亡」): the autosave of this very
## journey, when the pacing has one. A New Game's first steps may still find another's, even
## under the same name.
func autosave_to_return_to() -> GameSaveSlotSummary:
	var session: WorldSessionController = null if _host == null else _host.current_session()
	if session == null or GameContent.catalog().pacing().autosave_min_seconds <= 0:
		return null
	var row: GameSaveSlotSummary = _host.autosave_row()
	var mine: bool = row.state == GameSaveSlotSummary.State.READY and row.run_id == session.item_id_allocator().scope
	return row if mine else null


## 回到上次自动存档 on the death card: asks first.
func request_return_to_autosave() -> bool:
	if not interaction_allowed() or _state.mode() != ApplicationShellState.Mode.PLAYING or _host == null or _host.request_pending():
		return false
	var row: GameSaveSlotSummary = autosave_to_return_to()
	if row == null:
		return false
	_pending_slot = GameSaveSnapshot.AUTO_SLOT_ID
	_pending_source = -1
	_load_origin = ApplicationShellState.ResultOrigin.PLAYING
	_back_to_slots = false
	_last_result = ApplicationOperationResult.new(ApplicationOperationResult.Operation.LOAD, ApplicationOperationResult.Outcome.CONFIRMATION_REQUIRED, &"slot.autosave_confirm")
	_result_detail = "%s    %s" % [ApplicationSlotText.place(row.zone_id), ApplicationSlotText.ago(row.saved_at_utc)]
	_set_state(ApplicationShellState.result(ApplicationShellState.ResultOrigin.PLAYING))
	return true


## Whether the world has the keys now: nothing of the shell's lies over it.
func world_has_focus() -> bool:
	return _state.mode() == ApplicationShellState.Mode.PLAYING


func _start_load() -> bool:
	var slot_id: StringName = _pending_slot
	_starting_zone = _row_zone(slot_id)
	_last_result = null
	_result_detail = ""
	_back_to_slots = false
	_set_state(ApplicationShellState.starting(ApplicationShellState.Operation.LOAD))
	_load_once_drawn(slot_id)
	return true


## 正在读取存档…… is on the screen before the seconds this takes.
func _load_once_drawn(slot_id: StringName) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_inside_tree() and not _host.request_load(slot_id, _pending_source):
		_show_request_failure(ApplicationOperationResult.Operation.LOAD, _load_origin)


func request_return_to_main_menu() -> bool:
	if not interaction_allowed():
		return false
	if _state.mode() != ApplicationShellState.Mode.PAUSED:
		return false
	_last_result = ApplicationOperationResult.new(
		ApplicationOperationResult.Operation.END_SESSION,
		ApplicationOperationResult.Outcome.CONFIRMATION_REQUIRED,
		&"return.confirm",
	)
	_set_state(ApplicationShellState.result(ApplicationShellState.ResultOrigin.PAUSED))
	return true


func confirm_current_result() -> bool:
	if not interaction_allowed():
		return false
	if (
		_state.mode() != ApplicationShellState.Mode.RESULT
		or _last_result == null
		or _last_result.outcome() != ApplicationOperationResult.Outcome.CONFIRMATION_REQUIRED
	):
		return false
	match _last_result.operation():
		ApplicationOperationResult.Operation.NEW_GAME:
			return _open_new_game_setup()
		ApplicationOperationResult.Operation.END_SESSION:
			return _start_end_session()
		ApplicationOperationResult.Operation.SAVE:
			_back_to_slots = false
			return _save_to(_pending_slot, true)
		ApplicationOperationResult.Operation.LOAD:
			return _start_load()
		ApplicationOperationResult.Operation.QUIT:
			return _quit()
	return false


func dismiss_current_result() -> bool:
	if not interaction_allowed():
		return false
	if _state.mode() != ApplicationShellState.Mode.RESULT:
		return false
	return _dismiss_result()


func _dismiss_result() -> bool:
	var origin: int = _state.result_origin()
	_last_result = null
	_result_detail = ""
	if _back_to_slots:
		_back_to_slots = false
		_set_state(ApplicationShellState.slot_list(_slot_origin))
		return true
	if origin == ApplicationShellState.ResultOrigin.PAUSED:
		_set_state(ApplicationShellState.paused())
		return true
	if origin == ApplicationShellState.ResultOrigin.PLAYING:
		_present_committed_session()
		return true
	_set_state(ApplicationShellState.main_menu())
	return true


func _show_new_game_confirmation() -> bool:
	_last_result = ApplicationOperationResult.new(
		ApplicationOperationResult.Operation.NEW_GAME,
		ApplicationOperationResult.Outcome.CONFIRMATION_REQUIRED,
		&"new_game.confirm",
	)
	_set_state(ApplicationShellState.result(ApplicationShellState.ResultOrigin.MAIN_MENU))
	return true


func _open_new_game_setup() -> bool:
	player_name_edit.text = ""
	_draft_gender = &""
	male_button.set_pressed_no_signal(false)
	female_button.set_pressed_no_signal(false)
	new_game_setup_panel.begin()
	_last_result = null
	_set_state(ApplicationShellState.new_game_setup())
	return true


func cancel_new_game_setup() -> bool:
	if not interaction_allowed() or _state.mode() != ApplicationShellState.Mode.NEW_GAME_SETUP:
		return false
	DisplayServer.virtual_keyboard_hide()
	_set_state(ApplicationShellState.main_menu())
	return true


## 随机名字: a name from NewPlayerRandomName for the gender chosen so far.
func fill_random_name() -> void:
	if not interaction_allowed() or _state.mode() != ApplicationShellState.Mode.NEW_GAME_SETUP:
		return
	player_name_edit.text = NewPlayerRandomName.pick(_draft_gender, _name_rng)
	player_name_edit.caret_column = player_name_edit.text.length()
	new_game_setup_panel.show_roll()


func select_new_game_gender(gender: StringName) -> void:
	if not interaction_allowed() or _state.mode() != ApplicationShellState.Mode.NEW_GAME_SETUP:
		return
	if gender not in [CharacterState.GENDER_MALE, CharacterState.GENDER_FEMALE]:
		return
	_draft_gender = gender
	male_button.set_pressed_no_signal(gender == CharacterState.GENDER_MALE)
	female_button.set_pressed_no_signal(gender == CharacterState.GENDER_FEMALE)
	new_game_setup_panel.show_gender(gender)


func submit_new_game_setup() -> bool:
	if not interaction_allowed() or _state.mode() != ApplicationShellState.Mode.NEW_GAME_SETUP:
		return false
	if not NamePolicy.is_valid(player_name_edit.text):
		new_game_setup_panel.warn("名称限1–24个字符；支持各语言文字及附加符，可在文字间使用半角空格、-、'、’或·，分隔符不能连用；不支持数字、表情或其它符号。")
		return false
	if _draft_gender == &"":
		new_game_setup_panel.warn("请选择性别。")
		return false
	var display_name: String = player_name_edit.text
	_starting_zone = &""
	DisplayServer.virtual_keyboard_hide()
	_last_result = null
	_set_state(ApplicationShellState.starting(ApplicationShellState.Operation.NEW_GAME))
	if _host != null and _host.request_new_game(display_name, _draft_gender):
		return true
	_show_request_failure(
		ApplicationOperationResult.Operation.NEW_GAME,
		ApplicationShellState.ResultOrigin.MAIN_MENU,
	)
	return false


## 终章 C (DECISIONS「结局讲述」): the ending the player stayed in the ice for is told; the journey is
## over and the main menu comes back, as 回到主菜单 does, without asking.
func _on_journey_ended() -> void:
	if _host == null or _host.current_session() == null:
		return
	var mode: ApplicationShellState.Mode = _state.mode()
	if _host.request_pending() or mode not in [ApplicationShellState.Mode.PLAYING, ApplicationShellState.Mode.PAUSED]:
		# Something else is under way (a save, the pause menu's settings): the end waits for it, not lost.
		get_tree().create_timer(0.25, true).timeout.connect(_on_journey_ended, CONNECT_ONE_SHOT)
		return
	get_tree().paused = true
	_start_end_session()


func _start_end_session() -> bool:
	if not get_tree().paused or _host == null:
		return false
	_set_state(ApplicationShellState.starting(ApplicationShellState.Operation.END_SESSION))
	if _host.request_end_session():
		return true
	_show_request_failure(
		ApplicationOperationResult.Operation.END_SESSION,
		ApplicationShellState.ResultOrigin.PAUSED,
	)
	return false


func _connect_host(host: OldPineGameRuntimeHost) -> void:
	host.startup_completed.connect(_on_host_startup_completed)
	host.slot_inspection_completed.connect(_on_slot_inspection_completed)
	host.new_game_completed.connect(_on_new_game_completed)
	host.continue_completed.connect(_on_continue_completed)
	host.recovery_completed.connect(_on_recovery_completed)
	host.load_completed.connect(_on_load_completed)
	host.save_completed.connect(_on_save_completed)
	host.end_session_completed.connect(_on_end_session_completed)
	host.journey_ended.connect(_on_journey_ended)


func _on_host_startup_completed(result: OldPineRuntimeSaveLoadResult) -> void:
	if not result.succeeded():
		_show_runtime_result(
			ApplicationOperationResult.Operation.INSPECT_SLOT,
			result,
			ApplicationShellState.ResultOrigin.MAIN_MENU,
		)
		return
	if not _host.session_invariant_holds():
		_show_session_invariant_failure(
			ApplicationOperationResult.Operation.INSPECT_SLOT,
			ApplicationShellState.ResultOrigin.MAIN_MENU,
		)
		return
	if not _host.request_slot_inspection():
		_show_request_failure(
			ApplicationOperationResult.Operation.INSPECT_SLOT,
			ApplicationShellState.ResultOrigin.MAIN_MENU,
		)


func _on_slot_inspection_completed(result: GameSaveSlotInspectionResult) -> void:
	_slot_inspection = ApplicationProductResultMapper.inspect_slot(result)
	_inspected_slot = _host.selected_slot()
	_last_result = null
	_set_state(ApplicationShellState.main_menu())


func _on_new_game_completed(result: OldPineRuntimeSaveLoadResult) -> void:
	if result.succeeded() and not _host.session_invariant_holds():
		_show_session_invariant_failure(
			ApplicationOperationResult.Operation.NEW_GAME,
			ApplicationShellState.ResultOrigin.MAIN_MENU,
		)
		return
	if result.succeeded():
		_last_result = ApplicationProductResultMapper.runtime_result(
			ApplicationOperationResult.Operation.NEW_GAME,
			result,
		)
		_present_committed_session()
		return
	_show_runtime_result(
		ApplicationOperationResult.Operation.NEW_GAME,
		result,
		ApplicationShellState.ResultOrigin.MAIN_MENU,
	)


func _on_continue_completed(result: OldPineRuntimeSaveLoadResult) -> void:
	_handle_load_completion(ApplicationOperationResult.Operation.CONTINUE, result)


func _on_recovery_completed(result: OldPineRuntimeSaveLoadResult) -> void:
	_handle_load_completion(ApplicationOperationResult.Operation.RECOVER, result)


func _handle_load_completion(
	operation: int,
	result: OldPineRuntimeSaveLoadResult,
) -> void:
	if result.succeeded() and not _host.session_invariant_holds():
		_show_session_invariant_failure(
			operation,
			ApplicationShellState.ResultOrigin.MAIN_MENU,
		)
		return
	if result.succeeded():
		_last_result = ApplicationProductResultMapper.runtime_result(operation, result)
		_present_committed_session()
		return
	_show_runtime_result(
		operation,
		result,
		ApplicationShellState.ResultOrigin.MAIN_MENU,
	)


## A Load in play: the old Session is gone, or goes on under the notice.
func _on_load_completed(result: OldPineRuntimeSaveLoadResult) -> void:
	if _state.operation() != ApplicationShellState.Operation.LOAD:
		return
	if result.succeeded() and not _host.session_invariant_holds():
		_show_session_invariant_failure(ApplicationOperationResult.Operation.LOAD, _load_origin)
		return
	if result.succeeded():
		_last_result = ApplicationProductResultMapper.runtime_result(ApplicationOperationResult.Operation.LOAD, result)
		_present_committed_session()
		return
	_show_runtime_result(
		ApplicationOperationResult.Operation.LOAD,
		result,
		ApplicationShellState.ResultOrigin.MAIN_MENU if _host.current_session() == null else _load_origin,
	)


func _on_save_completed(result: OldPineRuntimeSaveLoadResult) -> void:
	var slot_id: StringName = _saving_slot
	_saving_slot = &""
	if _closing:
		_closing = false
		if result.succeeded():
			_quit()
		else:
			_ask_to_quit()
		return
	if slot_id != &"" and result.succeeded() and slot_panel.hosted():
		# Saved on its slip (DECISIONS「存档栏」): 已存 is stamped there and the pause goes on;
		# no box to press away. A save that failed says so in the box, as ever.
		var paper: SystemPaper = slot_panel.paper()
		_last_result = ApplicationProductResultMapper.runtime_result(ApplicationOperationResult.Operation.SAVE, result)
		_set_state(ApplicationShellState.paused())
		paper.stamp(slot_id)
		return
	_show_runtime_result(
		ApplicationOperationResult.Operation.SAVE,
		result,
		ApplicationShellState.ResultOrigin.PAUSED,
	)


func _on_end_session_completed(result: OldPineRuntimeSaveLoadResult) -> void:
	if result.succeeded() and _host_is_exactly_empty():
		_activity.clear_resume_gate()
		_slot_inspection = null
		_last_result = null
		_set_state(ApplicationShellState.boot_inspecting())
		if not _host.request_slot_inspection():
			_show_request_failure(
				ApplicationOperationResult.Operation.INSPECT_SLOT,
				ApplicationShellState.ResultOrigin.MAIN_MENU,
			)
		return
	var origin: int = (
		ApplicationShellState.ResultOrigin.PAUSED
		if (
			_host.current_session() != null
			and _host.current_session().get_parent() == _host.session_slot
		)
		else ApplicationShellState.ResultOrigin.MAIN_MENU
	)
	_show_runtime_result(ApplicationOperationResult.Operation.END_SESSION, result, origin)


func _show_runtime_result(
	operation: int,
	result: OldPineRuntimeSaveLoadResult,
	origin: int,
) -> void:
	_last_result = ApplicationProductResultMapper.runtime_result(operation, result)
	_set_state(ApplicationShellState.result(origin))


func _show_request_failure(operation: int, origin: int) -> void:
	_last_result = ApplicationOperationResult.new(
		operation,
		ApplicationOperationResult.Outcome.REQUEST_BUSY,
		&"operation.busy",
	)
	_set_state(ApplicationShellState.result(origin))


func _show_session_invariant_failure(operation: int, origin: int) -> void:
	_show_runtime_result(
		operation,
		OldPineRuntimeSaveLoadResult.failure(
			OldPineRuntimeSaveLoadResult.Outcome.SESSION_INVARIANT_FAILED
		),
		origin,
	)


func _host_is_exactly_empty() -> bool:
	return (
		_host != null
		and _host.current_session() == null
		and _host.session_slot.get_child_count() == 0
		and _host.staging_slot.get_child_count() == 0
		and _host.session_invariant_holds()
	)


func _set_state(next: ApplicationShellState) -> bool:
	if next == null or not next.is_valid():
		return false
	# Host completions and mouse/keyboard intents share the same boundary. Clear
	# polling state before exposing the next surface or a newly playable Session.
	input_context_changing.emit()
	_release_transition_actions()
	# An arrow held on a slip must not repeat into 覆盖 or move the hand after B.
	if _slips_up(_state.mode()) or next.mode() == ApplicationShellState.Mode.SLOT_LIST:
		for direction: StringName in PadSupport.DIRECTIONS:
			_release_transition_action(direction)
	_state = next
	if next.mode() not in [ApplicationShellState.Mode.PAUSED, ApplicationShellState.Mode.MAIN_MENU]:
		_back_onto = null
	_sync_application_pause()
	if is_node_ready():
		_render_state()
	state_changed.emit(_state)
	return true


func _render_state(defer_focus: bool = true) -> void:
	var mode: int = _state.mode()
	_render_focus_layer()
	_release_shell_focus()
	shell_canvas.visible = mode != ApplicationShellState.Mode.PLAYING
	var slips: bool = _slips_up(mode)
	# The title's menu stays under its slot list, stepped back.
	main_menu_panel.visible = mode == ApplicationShellState.Mode.MAIN_MENU or (slips and _slot_origin == ApplicationShellState.SettingsOrigin.MAIN_MENU)
	_render_pause_surface(mode)
	settings_panel.visible = mode == ApplicationShellState.Mode.SETTINGS
	if key_page != null and mode != ApplicationShellState.Mode.SETTINGS:
		key_page.close()
	recovery_panel.visible = mode == ApplicationShellState.Mode.RECOVERY_CHOICE
	slot_panel.visible = slips
	# A question about a slot is answered on its slip; the prompt is asked with afterwards.
	var asks_on_slip: bool = mode == ApplicationShellState.Mode.RESULT and _back_to_slots
	slot_panel.ask_on(_asked_row if asks_on_slip else -1, result_prompt)
	slot_panel.write(_saving_slot if mode == ApplicationShellState.Mode.SAVING else &"")
	new_game_setup_panel.visible = mode == ApplicationShellState.Mode.NEW_GAME_SETUP
	var setup_interactive: bool = mode == ApplicationShellState.Mode.NEW_GAME_SETUP and interaction_allowed()
	player_name_edit.editable = setup_interactive
	for button: Button in [random_name_button, male_button, female_button, journey_start_button, setup_cancel_button]:
		button.disabled = not setup_interactive
	# A save picked on its slip is seen being written there.
	busy_overlay.visible = mode in [
		ApplicationShellState.Mode.BOOT,
		ApplicationShellState.Mode.STARTING_SESSION,
		ApplicationShellState.Mode.SAVING,
	] and not (mode == ApplicationShellState.Mode.SAVING and slips)
	result_overlay.visible = mode == ApplicationShellState.Mode.RESULT and not asks_on_slip
	var menu_interactive: bool = mode == ApplicationShellState.Mode.MAIN_MENU
	new_game_button.disabled = not menu_interactive
	menu_settings_button.disabled = not menu_interactive
	quit_button.disabled = not menu_interactive
	continue_button.disabled = (
		not menu_interactive
		or _slot_inspection == null
		or not _slot_inspection.continue_available()
	)
	recovery_button.disabled = (
		not menu_interactive
		or _slot_inspection == null
		or not _slot_inspection.recovery_available()
	)
	load_button.disabled = not menu_interactive or not _any_slot_used()
	var slots_interactive: bool = mode == ApplicationShellState.Mode.SLOT_LIST
	var rows: Array[Button] = slot_panel.buttons()
	for index: int in rows.size():
		rows[index].disabled = not slots_interactive or not _row_enabled(_slot_rows[index])
	slot_panel.back_button().disabled = not slots_interactive
	var pause_interactive: bool = mode == ApplicationShellState.Mode.PAUSED
	resume_button.disabled = not pause_interactive
	save_button.disabled = not pause_interactive
	pause_load_button.disabled = not pause_interactive
	pause_settings_button.disabled = not pause_interactive
	return_button.disabled = not pause_interactive
	var recovery_interactive: bool = mode == ApplicationShellState.Mode.RECOVERY_CHOICE
	backup_recovery_button.disabled = not recovery_interactive
	temp_recovery_button.disabled = not recovery_interactive
	recovery_new_game_button.disabled = not recovery_interactive
	recovery_cancel_button.disabled = not recovery_interactive
	var settings_interactive: bool = mode == ApplicationShellState.Mode.SETTINGS
	window_mode_row.visible = _settings_service != null and _settings_service.can_edit_window_mode()
	window_mode_option.disabled = not settings_interactive or not window_mode_row.visible
	resolution_option.disabled = window_mode_option.disabled
	# Shown on every platform, also while Simplified Chinese is the only language.
	language_row.visible = _localization != null
	language_option.disabled = not settings_interactive or not language_row.visible
	ui_scale_option.disabled = not settings_interactive
	graphics_quality_option.disabled = not settings_interactive
	battle_speed_option.disabled = not settings_interactive
	hit_flash_check.disabled = not settings_interactive
	knockout_option.disabled = not settings_interactive
	battle_opening_option.disabled = not settings_interactive
	objective_hints_check.disabled = not settings_interactive
	focus_pause_check.visible = window_mode_row.visible
	focus_pause_check.disabled = not settings_interactive
	keys_button.disabled = not settings_interactive
	autosave_notice_check.disabled = not settings_interactive
	dialogue_auto_check.disabled = not settings_interactive
	newcomer_tips_check.disabled = not settings_interactive
	tips_reset_button.disabled = not settings_interactive or _settings_service.committed_snapshot().tips_learned().is_empty()
	day_night_option.disabled = not settings_interactive
	master_volume_slider.editable = settings_interactive
	music_volume_slider.editable = settings_interactive
	effects_volume_slider.editable = settings_interactive
	ambience_volume_slider.editable = settings_interactive
	settings_apply_button.visible = window_mode_row.visible or ui_scale_row.visible or language_row.visible or battle_speed_row.visible
	settings_apply_button.disabled = not settings_interactive
	settings_cancel_button.disabled = not settings_interactive
	status_label.text = (
		"正在检查存档……"
		if _slot_inspection == null
		else ApplicationMessageCatalog.text_for(_slot_inspection.message_key())
	)
	backup_recovery_button.visible = (
		_slot_inspection != null
		and _slot_inspection.has_recovery_source(GameSaveRecoverySource.Value.BACKUP)
	)
	temp_recovery_button.visible = (
		_slot_inspection != null
		and _slot_inspection.has_recovery_source(GameSaveRecoverySource.Value.TEMP)
	)
	busy_label.text = _busy_text()
	if mode == ApplicationShellState.Mode.RESULT:
		_render_result()
		slot_panel.dress_note()
	_configure_active_focus_cycle(mode)
	if not interaction_allowed():
		for control: Control in _all_shell_focus_controls():
			if control is BaseButton:
				(control as BaseButton).disabled = true
		_release_shell_focus()
	elif defer_focus:
		_focus_current_surface.call_deferred()
	else:
		_focus_current_surface()


func _any_slot_used() -> bool:
	if _host == null:
		return false
	for row: GameSaveSlotSummary in _host.slots():
		if row.state != GameSaveSlotSummary.State.EMPTY or row.recoverable:
			return true
	return false


func _focus_current_surface() -> void:
	match _state.mode():
		ApplicationShellState.Mode.NEW_GAME_SETUP: _focus_setup()
		ApplicationShellState.Mode.RESULT: _focus_result_button()
		ApplicationShellState.Mode.SETTINGS: _focus_settings_control()
		ApplicationShellState.Mode.RECOVERY_CHOICE: _focus_recovery_button()
		ApplicationShellState.Mode.SLOT_LIST: _focus_slot_row()
		ApplicationShellState.Mode.PAUSED: _focus_pause_button()
		ApplicationShellState.Mode.MAIN_MENU: _focus_first_menu_button()


## Keys and touch start in the name field; a pad starts on 随机名字 (in the field a phone
## would raise its keyboard, and the pad cannot type).
func _focus_setup() -> void:
	if InputDevices.shared().is_gamepad() and not random_name_button.disabled:
		random_name_button.grab_focus()
	else:
		player_name_edit.grab_focus()


func _busy_text() -> String:
	if _state.mode() == ApplicationShellState.Mode.BOOT:
		return "正在检查存档……"
	if _state.mode() == ApplicationShellState.Mode.SAVING:
		return "正在存档……"
	if _state.operation() == ApplicationShellState.Operation.END_SESSION:
		return "正在返回主菜单……"
	if _state.operation() == ApplicationShellState.Operation.RECOVER:
		return "正在恢复存档……"
	if _state.operation() == ApplicationShellState.Operation.LOAD:
		return "正在读取存档……"
	return "正在开始旅程……"


func _render_result() -> void:
	var text: String = (
		ApplicationMessageCatalog.text_for(_last_result.message_key())
		if _last_result != null
		else ApplicationMessageCatalog.text_for(&"operation.session_failure")
	)
	# _render_state() disables them again while interaction is not allowed.
	confirm_button.disabled = false
	cancel_button.disabled = false
	if not _result_asks():
		result_prompt.tell(text)
	elif _last_result.operation() == ApplicationOperationResult.Operation.END_SESSION:
		result_prompt.ask(text, "返回主菜单", "取消", "", true)
	elif _last_result.operation() == ApplicationOperationResult.Operation.QUIT:
		result_prompt.ask(text, "退出游戏", "取消", _result_detail, true)
	elif _last_result.operation() == ApplicationOperationResult.Operation.SAVE:
		result_prompt.ask(text, "覆盖", "取消", _result_detail, true)
	elif _last_result.operation() == ApplicationOperationResult.Operation.LOAD:
		result_prompt.ask(text, "读取", "取消", _result_detail, true)
	else:
		result_prompt.ask(text, "开始新游戏")


func _result_asks() -> bool:
	return _last_result != null and _last_result.outcome() == ApplicationOperationResult.Outcome.CONFIRMATION_REQUIRED


func _configure_window_mode_options() -> void:
	window_mode_option.clear()
	window_mode_option.add_item("窗口", ApplicationWindowMode.Value.WINDOWED)
	window_mode_option.add_item("无边框窗口", ApplicationWindowMode.Value.BORDERLESS)
	if _settings_service == null or _settings_service.offers_exclusive_fullscreen():
		window_mode_option.add_item("全屏", ApplicationWindowMode.Value.FULLSCREEN)
	resolution_option.tooltip_text = "窗口下是窗口的大小；全屏和无边框窗口铺满显示器，这里定地图画得多清楚，界面不变。全屏时调低它，画面会更流畅"
	_select_committed_window_mode()


## 自动, then what fits the chosen window mode on the monitor the game is on, each with its
## size as the item's metadata. `wanted` stays selected, or the closest below it.
func _configure_resolution_options(wanted: Vector2i) -> void:
	if not settings_editable():
		return
	var mode: int = window_mode_option.get_selected_id()
	_resolution_screen = _settings_service.current_screen()
	# 窗口 is 1280×720 at least: on a monitor without room for that it cannot be picked.
	var window_index: int = window_mode_option.get_item_index(ApplicationWindowMode.Value.WINDOWED)
	var fits: bool = _settings_service.window_fits()
	window_mode_option.set_item_disabled(window_index, not fits)
	window_mode_option.set_item_tooltip(window_index, "" if fits else tr("这块屏幕放不下 1280×720 的窗口，请用无边框窗口或全屏。"))
	var selected: Vector2i = ApplicationWindowSize.fitted(wanted, _settings_service.resolution_room(mode))
	resolution_option.clear()
	resolution_option.add_item("自动")
	resolution_option.set_item_metadata(0, ApplicationWindowSize.AUTO)
	for resolution: Vector2i in _settings_service.resolution_choices(mode):
		resolution_option.add_item("%d×%d" % [resolution.x, resolution.y])
		var index: int = resolution_option.item_count - 1
		resolution_option.set_item_metadata(index, resolution)
		resolution_option.get_popup().set_item_auto_translate_mode(index, Node.AUTO_TRANSLATE_MODE_DISABLED)
		if resolution == selected:
			resolution_option.select(index)


func _selected_resolution() -> Vector2i:
	var index: int = resolution_option.selected
	return ApplicationWindowSize.AUTO if index < 0 else resolution_option.get_item_metadata(index) as Vector2i


## The page shows the closest fit to a size kept for a bigger monitor: unless the player chose
## another, 应用 leaves the kept one, for when that monitor comes back.
func _resolution_to_keep() -> Vector2i:
	var kept: Vector2i = _settings_service.committed_snapshot().resolution()
	var fitting: Vector2i = ApplicationWindowSize.fitted(kept, _settings_service.resolution_room(window_mode_option.get_selected_id()))
	return kept if _selected_resolution() == fitting else _selected_resolution()


## The page shows 无边框窗口 for a 窗口 kept on a monitor without room for a window: unless the
## player chose another, 应用 leaves 窗口 kept, for when a larger monitor comes back.
func _window_mode_to_keep() -> int:
	var kept: int = _settings_service.committed_snapshot().window_mode()
	var selected: int = window_mode_option.get_selected_id()
	return kept if selected == _settings_service.shown_window_mode(kept) else selected


## Picking a window mode or a 分辨率 shows it at once; 应用 keeps it, 取消 goes back.
func _on_display_selected(_index: int) -> void:
	_configure_resolution_options(_selected_resolution())
	settings_status_label.text = ""
	if not _settings_service.preview_display(window_mode_option.get_selected_id(), _selected_resolution()):
		settings_status_label.text = "无法切换窗口模式。"
		_settings_service.restore_display()
		_select_committed_window_mode()
		_configure_resolution_options(_settings_service.committed_snapshot().resolution())


## 标准, and 大 where the window has room for it (the percent as the id; the names in the
## setting's own context, so a translation can fit them to 界面缩放). The choice on the page
## stays across a rebuild.
func _configure_ui_scale_options() -> void:
	if ui_scale_option.item_count == 0:
		_ui_scale_choice = _settings_service.committed_snapshot().ui_scale()
	_ui_scale_offers_large = _ui_scale_levels_differ()
	ui_scale_option.clear()
	ui_scale_option.add_item(tr("标准", "界面缩放"), ApplicationUiScale.DEFAULT)
	if _ui_scale_offers_large:
		ui_scale_option.add_item(tr("大", "界面缩放"), ApplicationUiScale.LARGE)
	for index: int in ui_scale_option.item_count:
		ui_scale_option.get_popup().set_item_auto_translate_mode(index, Node.AUTO_TRANSLATE_MODE_DISABLED)
	ui_scale_option.select(maxi(0, ui_scale_option.get_item_index(_ui_scale_choice)))
	ui_scale_note.visible = not _ui_scale_offers_large


func _select_committed_ui_scale() -> void:
	if ui_scale_option == null or _settings_service == null:
		return
	_ui_scale_choice = _settings_service.committed_snapshot().ui_scale()
	ui_scale_option.select(maxi(0, ui_scale_option.get_item_index(_ui_scale_choice)))


## 跟随系统 first, then each language by its own name (never translated).
func _configure_language_options() -> void:
	language_option.clear()
	language_option.add_item("跟随系统")
	language_option.set_item_metadata(0, LocalizationService.FOLLOW_SYSTEM)
	for language: LanguageDefinition in _localization.catalog().languages():
		language_option.add_item(language.name)
		var index: int = language_option.item_count - 1
		language_option.set_item_metadata(index, language.code)
		language_option.get_popup().set_item_auto_translate_mode(index, Node.AUTO_TRANSLATE_MODE_DISABLED)
	_select_committed_language()


## 战斗速度's 快, in the setting's own context: 快 without one is the move tag (CombatMoveTags), a
## noun in most translations. The list does not translate this row itself, so it is named again
## when the language changes.
func _name_fast_battle_speed() -> void:
	var index: int = battle_speed_option.get_item_index(BattlePace.Speed.FAST)
	if index < 0:
		return
	# TRANSLATORS: the 战斗速度 setting's fastest choice (慢 / 标准 / 快): worded like the other two.
	battle_speed_option.set_item_text(index, tr("快", "战斗速度"))
	battle_speed_option.get_popup().set_item_auto_translate_mode(index, Node.AUTO_TRANSLATE_MODE_DISABLED)


## 慢, 标准, 快 (BattlePace.Speed as the ids).
func _configure_battle_options() -> void:
	battle_speed_option.clear()
	battle_speed_option.add_item("慢", BattlePace.Speed.SLOW)
	battle_speed_option.add_item("标准", BattlePace.Speed.NORMAL)
	battle_speed_option.add_item("", BattlePace.Speed.FAST)
	_name_fast_battle_speed()
	# 击倒后 (DECISIONS「了结 / 放过」): 直接了结 is ES2.
	knockout_option.clear()
	knockout_option.add_item("询问", BattlePace.AfterKnockout.ASK)
	knockout_option.add_item("直接了结", BattlePace.AfterKnockout.FINISH)
	knockout_option.tooltip_text = "打倒你要杀的人时：先问你了结还是放过，或者直接下杀手"
	battle_opening_option.clear()
	battle_opening_option.add_item("全程", BattlePace.Opening.FULL)
	battle_opening_option.add_item("简短", BattlePace.Opening.SHORT)
	battle_opening_option.add_item("关", BattlePace.Opening.OFF)
	battle_opening_option.tooltip_text = "进战斗时搭擂台、镜头拉近的那一段：全程（每次开游戏的头几场完整、之后简短）、一直简短，或者不放"
	# 目标提示 (DECISIONS「新手链与当前目标」): off hides the status card's 目标 row and the toasts' 下一步.
	objective_hints_check.tooltip_text = "状态卡上的「目标」一行和见闻提示里的「下一步」；关掉就只剩任务页"
	focus_pause_check.tooltip_text = "切到别的窗口时游戏暂停，回来后按「继续」接着玩；关掉后照样走，但窗口在后台时手柄不起作用"
	# 自动存档提示 (DECISIONS「自动存档」): only the line; the autosave goes on.
	autosave_notice_check.tooltip_text = "自动存档后左下角提示一行；关掉后照样自动存档，只是不提示"
	# 对白自动继续 (DECISIONS「过场读法」): a told line goes on by itself after its reading time.
	# 新手提示 (DECISIONS「新手提示」): the guide steps and the corner tips; 重新提示 shows every
	# one again from the first.
	newcomer_tips_check.tooltip_text = "第一次走路、说话、打开菜单时，游戏停下来指给你看该怎么做，做对了再往下走（按住取消键可以跳过一步）；别的事在右下角提示一句。做过一次就不再提示"
	tips_reset_button.tooltip_text = "学过的新手提示从头再提示一遍"
	dialogue_auto_check.tooltip_text = "剧情演出和大段讲述里，一句话读完的时间到了就自己到下一句；关掉后每一句都等你按键。打听、问话和选择始终等你"
	# 昼夜 (DECISIONS「昼夜」「一直白天只改画面」): the map's light follows the game's day, or holds
	# day or night — the light only: the hour goes on, and the status card says it.
	day_night_option.clear()
	day_night_option.add_item("跟随游戏时间", DayNightPreference.Value.FOLLOW)
	day_night_option.add_item("画面一直白天", DayNightPreference.Value.DAY)
	day_night_option.add_item("画面一直夜晚", DayNightPreference.Value.NIGHT)
	day_night_option.tooltip_text = "地图的光照：跟着游戏里的一天走（黎明、白天、黄昏、夜、深夜），或者一直是白天、一直是夜晚。只改画面：时辰照常走，街上的人照样天黑回家、店铺照样关门，状态卡上写着现在的时辰"
	# 画质 (DECISIONS「画质」): graphics_quality.json's two levels.
	graphics_quality_option.clear()
	graphics_quality_option.add_item("高", GraphicsQuality.Value.HIGH)
	graphics_quality_option.add_item("低", GraphicsQuality.Value.LOW)
	graphics_quality_option.tooltip_text = "高：影子边缘柔和、斜线平滑、近处的灯都投影；低：影子边缘硬、斜线有锯齿、只有最近的几盏灯投影，画面更流畅"
	# 总音量 (DECISIONS「战斗拍数 C」): the game's sounds (the fight's, for now); 0 is silence.
	master_volume_slider.tooltip_text = "游戏里所有声音的音量；拉到 0 就没有声音"
	if not master_volume_slider.value_changed.is_connected(_show_master_volume):
		master_volume_slider.value_changed.connect(_show_master_volume)
	# 音乐 / 音效 (声音底座): under the 总音量.
	music_volume_slider.tooltip_text = "音乐的音量；拉到 0 就没有音乐，别的声音照旧"
	effects_volume_slider.tooltip_text = "打斗、成长时刻、脚步这些音效的音量"
	# 环境 (环境声): the world's own sounds.
	ambience_volume_slider.tooltip_text = "风声、鸟叫虫鸣、人声、雨声这些环境声的音量"
	if not ambience_volume_slider.value_changed.is_connected(_show_ambience_volume):
		ambience_volume_slider.value_changed.connect(_show_ambience_volume)
	if not music_volume_slider.value_changed.is_connected(_show_music_volume):
		music_volume_slider.value_changed.connect(_show_music_volume)
	if not effects_volume_slider.value_changed.is_connected(_show_effects_volume):
		effects_volume_slider.value_changed.connect(_show_effects_volume)
	_select_committed_battle()


func _select_committed_battle() -> void:
	if battle_speed_option == null or _settings_service == null:
		return
	var committed: ApplicationSettingsSnapshot = _settings_service.committed_snapshot()
	var index: int = battle_speed_option.get_item_index(committed.battle_speed())
	if index >= 0:
		battle_speed_option.select(index)
	hit_flash_check.set_pressed_no_signal(committed.hit_flash())
	var opening_index: int = battle_opening_option.get_item_index(committed.battle_opening())
	if opening_index >= 0:
		battle_opening_option.select(opening_index)
	var knockout: int = knockout_option.get_item_index(committed.after_knockout())
	if knockout >= 0:
		knockout_option.select(knockout)
	objective_hints_check.set_pressed_no_signal(committed.objective_hints())
	focus_pause_check.set_pressed_no_signal(committed.pause_on_focus_loss())
	autosave_notice_check.set_pressed_no_signal(committed.autosave_notice())
	dialogue_auto_check.set_pressed_no_signal(committed.dialogue_auto())
	newcomer_tips_check.set_pressed_no_signal(committed.newcomer_tips())
	var day_night: int = day_night_option.get_item_index(committed.day_night())
	if day_night >= 0:
		day_night_option.select(day_night)
	var quality: int = graphics_quality_option.get_item_index(committed.graphics_quality())
	if quality >= 0:
		graphics_quality_option.select(quality)
	master_volume_slider.set_value_no_signal(committed.master_volume())
	_show_master_volume(committed.master_volume())
	music_volume_slider.set_value_no_signal(committed.music_volume())
	_show_music_volume(committed.music_volume())
	effects_volume_slider.set_value_no_signal(committed.effects_volume())
	_show_effects_volume(committed.effects_volume())
	ambience_volume_slider.set_value_no_signal(committed.ambience_volume())
	_show_ambience_volume(committed.ambience_volume())


## The 总音量's number beside its slider.
func _show_master_volume(value: float) -> void:
	# TRANSLATORS: the 总音量 beside its slider, in percent.
	master_volume_label.text = tr("%d%%") % roundi(value)


## 音乐's number beside its slider.
func _show_music_volume(value: float) -> void:
	# TRANSLATORS: the 音乐 volume beside its slider, in percent.
	music_volume_label.text = tr("%d%%") % roundi(value)


## 音效's number beside its slider.
func _show_effects_volume(value: float) -> void:
	# TRANSLATORS: the 音效 volume beside its slider, in percent.
	effects_volume_label.text = tr("%d%%") % roundi(value)


## 环境's number beside its slider.
func _show_ambience_volume(value: float) -> void:
	# TRANSLATORS: the 环境 volume beside its slider, in percent.
	ambience_volume_label.text = tr("%d%%") % roundi(value)


func _selected_language() -> String:
	var index: int = language_option.selected
	return LocalizationService.FOLLOW_SYSTEM if index < 0 else String(language_option.get_item_metadata(index))


func _select_committed_language() -> void:
	if language_option == null or _settings_service == null:
		return
	var committed: String = _settings_service.committed_snapshot().language()
	for index: int in language_option.item_count:
		if String(language_option.get_item_metadata(index)) == committed:
			language_option.select(index)
			return


func _select_committed_window_mode() -> void:
	if window_mode_option == null or _settings_service == null:
		return
	var index: int = window_mode_option.get_item_index(
		_settings_service.shown_window_mode(_settings_service.committed_snapshot().window_mode())
	)
	if index >= 0:
		window_mode_option.select(index)


func _all_shell_focus_controls() -> Array[Control]:
	var controls: Array[Control] = [
		player_name_edit, random_name_button, male_button, female_button, journey_start_button, setup_cancel_button,
		new_game_button,
		continue_button,
		recovery_button,
		load_button,
		menu_settings_button,
		quit_button,
		resume_button,
		save_button,
		pause_load_button,
		pause_settings_button,
		return_button,
		language_option,
		window_mode_option,
		resolution_option,
		ui_scale_option,
		graphics_quality_option,
		battle_speed_option,
		hit_flash_check,
		knockout_option,
		battle_opening_option,
		objective_hints_check,
		focus_pause_check,
		keys_button,
		autosave_notice_check,
		dialogue_auto_check,
		newcomer_tips_check,
		tips_reset_button,
		day_night_option,
		master_volume_slider,
		music_volume_slider,
		ambience_volume_slider,
		effects_volume_slider,
		settings_apply_button,
		settings_cancel_button,
		backup_recovery_button,
		temp_recovery_button,
		recovery_new_game_button,
		recovery_cancel_button,
		confirm_button,
		cancel_button,
	]
	controls.append_array(settings_panel.chapters)
	for button: Button in slot_panel.buttons():
		controls.append(button)
	controls.append(slot_panel.back_button())
	return controls


func _release_shell_focus() -> void:
	var focus_owner: Control = get_viewport().gui_get_focus_owner()
	if focus_owner != null and (shell_canvas.is_ancestor_of(focus_owner) or _pause_actions.is_ancestor_of(focus_owner)):
		focus_owner.release_focus()
	for control: Control in _all_shell_focus_controls():
		control.focus_mode = Control.FOCUS_NONE


func _configure_active_focus_cycle(mode: int) -> void:
	var controls: Array[Control] = []
	match mode:
		ApplicationShellState.Mode.NEW_GAME_SETUP:
			controls = [player_name_edit, random_name_button, male_button, female_button, journey_start_button, setup_cancel_button]
		ApplicationShellState.Mode.MAIN_MENU:
			controls = [new_game_button]
			if not continue_button.disabled:
				controls.append(continue_button)
			if not recovery_button.disabled:
				controls.append(recovery_button)
			if not load_button.disabled:
				controls.append(load_button)
			controls.append(menu_settings_button)
			if quit_button.visible:
				controls.append(quit_button)
		ApplicationShellState.Mode.PAUSED:
			controls = [resume_button, save_button, pause_load_button, pause_settings_button, return_button]
		ApplicationShellState.Mode.SLOT_LIST:
			# The slips lie one under another or two across: the panel knows their neighbours.
			slot_panel.wire_focus()
			return
		ApplicationShellState.Mode.SETTINGS:
			settings_panel.wire_focus()
			return
		ApplicationShellState.Mode.RECOVERY_CHOICE:
			if backup_recovery_button.visible:
				controls.append(backup_recovery_button)
			if temp_recovery_button.visible:
				controls.append(temp_recovery_button)
			controls.append(recovery_new_game_button)
			controls.append(recovery_cancel_button)
		ApplicationShellState.Mode.RESULT:
			controls.append(confirm_button)
			if cancel_button.visible:
				controls.append(cancel_button)
	if controls.is_empty():
		return
	for index: int in range(controls.size()):
		var control: Control = controls[index]
		var previous: Control = controls[(index - 1 + controls.size()) % controls.size()]
		var next: Control = controls[(index + 1) % controls.size()]
		control.focus_mode = Control.FOCUS_ALL
		control.focus_neighbor_top = control.get_path_to(previous)
		control.focus_neighbor_left = control.get_path_to(previous)
		control.focus_neighbor_bottom = control.get_path_to(next)
		control.focus_neighbor_right = control.get_path_to(next)
		control.focus_previous = control.get_path_to(previous)
		control.focus_next = control.get_path_to(next)
	if mode == ApplicationShellState.Mode.RESULT and _back_to_slots:
		# The two answers may be side by side or stacked. Stop at either end, even
		# on a narrow note. Tab still cycles between them.
		confirm_button.focus_neighbor_left = NodePath(".")
		confirm_button.focus_neighbor_top = NodePath(".")
		cancel_button.focus_neighbor_right = NodePath(".")
		cancel_button.focus_neighbor_bottom = NodePath(".")


func _release_transition_actions() -> void:
	for action: StringName in [
		&"move_left",
		&"move_right",
		&"move_up",
		&"move_down",
		&"ui_accept",
		&"ui_cancel",
		&"pause_game",
		&"menu_open",
		&"system_back",
	]:
		_release_transition_action(action)


func _release_transition_action(action: StringName) -> void:
	if Input.is_action_pressed(action) and not _transition_held_actions.has(action):
		_transition_held_actions.append(action)
	Input.action_release(action)


func _focus_first_menu_button() -> void:
	if not interaction_allowed():
		return
	if _state.mode() != ApplicationShellState.Mode.MAIN_MENU:
		return
	if _take_back_onto():
		return
	if not new_game_button.disabled:
		new_game_button.grab_focus()


func _focus_settings_control() -> void:
	if not interaction_allowed():
		return
	if _state.mode() != ApplicationShellState.Mode.SETTINGS:
		return
	# 按键一览 open over 设置 (back from another window, say) keeps the focus on itself.
	if key_page != null and key_page.visible:
		key_page.back_button.grab_focus()
	else:
		settings_panel.first_control().grab_focus()


func _focus_pause_button() -> void:
	if not interaction_allowed():
		return
	if _state.mode() == ApplicationShellState.Mode.PAUSED and not _take_back_onto():
		resume_button.grab_focus()


## The button a list or 设置 was opened from takes the hand, where it still can (once).
func _take_back_onto() -> bool:
	var button: Button = _back_onto
	_back_onto = null
	if button == null or not is_instance_valid(button) or button.disabled or not button.is_visible_in_tree() or button.focus_mode == Control.FOCUS_NONE:
		return false
	button.grab_focus()
	return true


func _focus_recovery_button() -> void:
	if not interaction_allowed():
		return
	if _state.mode() != ApplicationShellState.Mode.RECOVERY_CHOICE:
		return
	if backup_recovery_button.visible:
		backup_recovery_button.grab_focus()
	elif temp_recovery_button.visible:
		temp_recovery_button.grab_focus()
	else:
		recovery_new_game_button.grab_focus()


func _focus_slot_row() -> void:
	if not interaction_allowed() or _state.mode() != ApplicationShellState.Mode.SLOT_LIST:
		return
	# Back from a question: on the slip it was asked about.
	var rows: Array[Button] = slot_panel.buttons()
	if _asked_row >= 0 and _asked_row < rows.size() and not rows[_asked_row].disabled:
		rows[_asked_row].grab_focus()
		return
	slot_panel.first_stop().grab_focus()


func _focus_result_button() -> void:
	if not interaction_allowed():
		return
	if _state.mode() != ApplicationShellState.Mode.RESULT:
		return
	result_prompt.focus_default()


func _on_new_game_button_pressed() -> void:
	request_new_game_from_menu()


func _on_continue_button_pressed() -> void:
	request_continue_from_menu()


func _on_recovery_button_pressed() -> void:
	request_recovery_choice_from_menu()


func _on_menu_settings_button_pressed() -> void:
	request_settings_from_main_menu()


func _on_quit_button_pressed() -> void:
	request_quit_from_menu()


func _on_resume_button_pressed() -> void:
	request_resume()


func _on_save_button_pressed() -> void:
	request_save_slots()


func _on_load_button_pressed() -> void:
	request_load_slots()


func _on_pause_settings_button_pressed() -> void:
	request_settings_from_pause()


func _on_return_button_pressed() -> void:
	request_return_to_main_menu()


func _on_settings_apply_button_pressed() -> void:
	apply_settings()


func _on_settings_cancel_button_pressed() -> void:
	cancel_settings()


## 重新提示 (DECISIONS「新手提示」): at once, not on 应用, as 按键一览 opens at once.
func _on_tips_reset_button_pressed() -> void:
	var reset: ApplicationSettingsServiceResult = _settings_service.forget_tips()
	settings_status_label.text = "新手提示会从头再提示一遍。" if reset.outcome() != ApplicationSettingsServiceResult.Outcome.PERSISTENCE_FAILURE else "新手提示会从头再提示，但未能保存。"
	if tips_reset_button.has_focus():
		settings_cancel_button.grab_focus()
	tips_reset_button.disabled = true
	settings_panel.wire_focus()


func _on_backup_recovery_button_pressed() -> void:
	request_recovery_source(GameSaveRecoverySource.Value.BACKUP)


func _on_temp_recovery_button_pressed() -> void:
	request_recovery_source(GameSaveRecoverySource.Value.TEMP)


func _on_recovery_new_game_button_pressed() -> void:
	if not interaction_allowed():
		return
	if _state.mode() == ApplicationShellState.Mode.RECOVERY_CHOICE:
		_show_new_game_confirmation()


func _on_recovery_cancel_button_pressed() -> void:
	cancel_recovery_choice()


## The prompt's choice confirms a question; a notice's 确定 dismisses it.
func _on_result_confirmed() -> void:
	_rearm_result(confirm_current_result() if _result_asks() else dismiss_current_result())


func _on_result_cancelled() -> void:
	_rearm_result(dismiss_current_result())


## An answer the shell could not take now (interaction not allowed) asks again.
func _rearm_result(done: bool) -> void:
	if not done and _state.mode() == ApplicationShellState.Mode.RESULT:
		_render_result()
