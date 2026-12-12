class_name ApplicationSettingsRepository
extends RefCounted

const SETTINGS_PATH: String = "user://settings/application-v1.cfg"
const SETTINGS_DIRECTORY: String = "user://settings"
const SECTION: String = "application"
const VERSION_KEY: String = "schema_version"
const WINDOW_MODE_KEY: String = "window_mode"
const LANGUAGE_KEY: String = "language"
const BATTLE_SPEED_KEY: String = "battle_speed"
const HIT_FLASH_KEY: String = "hit_flash"
const UI_SCALE_KEY: String = "ui_scale"
const AFTER_KNOCKOUT_KEY: String = "after_knockout"
const OBJECTIVE_HINTS_KEY: String = "objective_hints"
const DAY_NIGHT_KEY: String = "day_night"
const AUTOSAVE_NOTICE_KEY: String = "autosave_notice"
const RESOLUTION_KEY: String = "resolution"
const SCREEN_KEY: String = "screen"
const MASTER_VOLUME_KEY: String = "master_volume"
const MUSIC_VOLUME_KEY: String = "music_volume"
const EFFECTS_VOLUME_KEY: String = "effects_volume"
const AMBIENCE_VOLUME_KEY: String = "ambience_volume"
const BATTLE_OPENING_KEY: String = "battle_opening"
const GRAPHICS_QUALITY_KEY: String = "graphics_quality"
const QUALITY_HINT_KEY: String = "quality_hint_told"
const FOCUS_PAUSE_KEY: String = "pause_on_focus_loss"
const DIALOGUE_AUTO_KEY: String = "dialogue_auto"
const MARTIAL_CHART_KEY: String = "martial_chart"
const NEWCOMER_TIPS_KEY: String = "newcomer_tips"
const TIPS_LEARNED_KEY: String = "tips_learned"
## Version 1 had no language; it is read as following the system language.
const VERSION_WITHOUT_LANGUAGE: int = 1
## Version 2 had no battle settings; it is read as 标准 with the flash on.
const VERSION_WITHOUT_BATTLE: int = 2
## Version 3 had no 无边框窗口 and no 界面缩放: its "fullscreen" was the borderless
## kind, so it reads as BORDERLESS, the scale as 100%.
const VERSION_WITHOUT_UI_SCALE: int = 3
## Version 4 had no 击倒后; it reads as 询问.
const VERSION_WITHOUT_KNOCKOUT: int = 4
## Version 5 had no 目标提示; it reads as on.
const VERSION_WITHOUT_OBJECTIVE: int = 5
## Version 6 had no 昼夜; it reads as 跟随游戏时间.
const VERSION_WITHOUT_DAY_NIGHT: int = 6
## Version 7 had no 自动存档提示; it reads as on.
const VERSION_WITHOUT_AUTOSAVE_NOTICE: int = 7
## Version 8 had no 分辨率 and no monitor; it reads as 自动, wherever the system opens the window.
const VERSION_WITHOUT_DISPLAY: int = 8
## Version 9 had no 总音量; it reads as the default volume.
const VERSION_WITHOUT_VOLUME: int = 9
## Version 10 had no 战斗开场动画; it reads as 全程.
const VERSION_WITHOUT_OPENING: int = 10
## Version 11 had no 画质; it reads as this machine's first level, the hint not told.
const VERSION_WITHOUT_QUALITY: int = 11
## Version 12 had no 切出窗口时暂停; it reads as on.
const VERSION_WITHOUT_FOCUS_PAUSE: int = 12
## Version 13 had no 对白自动继续; it reads as on.
const VERSION_WITHOUT_DIALOGUE_AUTO: int = 13
## Version 14 had no 武学谱 look; it reads as 谱.
const VERSION_WITHOUT_MARTIAL_CHART: int = 14
## Version 15 had no 新手提示; it reads as on, no tip learned.
const VERSION_WITHOUT_TIPS: int = 15
## Version 16 had no 音乐 / 音效 volumes; they read as their defaults.
const VERSION_WITHOUT_MUSIC: int = 16
## Version 17 had no 环境 volume; it reads as its default.
const VERSION_WITHOUT_AMBIENCE: int = 17

var _files: SaveFileOperations


func _init(files: SaveFileOperations = null) -> void:
	_files = GodotSaveFileOperations.new() if files == null else files


func storage_path() -> String:
	return SETTINGS_PATH


func load() -> ApplicationSettingsResult:
	if not _files.file_exists(SETTINGS_PATH):
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.NO_SETTINGS)
	var read: SaveFileReadResult = _files.read_bytes(SETTINGS_PATH, 65536)
	if read == null or read.error != OK:
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.READ_FAILURE)
	var config := ConfigFile.new()
	var parse_error: int = config.parse(read.bytes.get_string_from_utf8())
	if parse_error != OK:
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	if not config.has_section_key(SECTION, VERSION_KEY):
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	var version_value: Variant = config.get_value(SECTION, VERSION_KEY)
	if typeof(version_value) != TYPE_INT:
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	var version: int = int(version_value)
	if version not in [ApplicationSettingsSnapshot.SCHEMA_VERSION, VERSION_WITHOUT_LANGUAGE, VERSION_WITHOUT_BATTLE, VERSION_WITHOUT_UI_SCALE, VERSION_WITHOUT_KNOCKOUT, VERSION_WITHOUT_OBJECTIVE, VERSION_WITHOUT_DAY_NIGHT, VERSION_WITHOUT_AUTOSAVE_NOTICE, VERSION_WITHOUT_DISPLAY, VERSION_WITHOUT_VOLUME, VERSION_WITHOUT_OPENING, VERSION_WITHOUT_QUALITY, VERSION_WITHOUT_FOCUS_PAUSE, VERSION_WITHOUT_DIALOGUE_AUTO, VERSION_WITHOUT_MARTIAL_CHART, VERSION_WITHOUT_TIPS, VERSION_WITHOUT_MUSIC, VERSION_WITHOUT_AMBIENCE]:
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.UNSUPPORTED_VERSION)
	if not _has_exact_structure(config, version):
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	var mode_value: Variant = config.get_value(SECTION, WINDOW_MODE_KEY)
	if typeof(mode_value) != TYPE_STRING:
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	var mode: int = ApplicationWindowMode.from_storage(String(mode_value))
	if not ApplicationWindowMode.is_valid(mode):
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	if version < VERSION_WITHOUT_KNOCKOUT:
		if mode == ApplicationWindowMode.Value.BORDERLESS:
			return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
		if mode == ApplicationWindowMode.Value.FULLSCREEN:
			mode = ApplicationWindowMode.Value.BORDERLESS
	var language: Variant = config.get_value(SECTION, LANGUAGE_KEY, LocalizationService.FOLLOW_SYSTEM)
	if typeof(language) != TYPE_STRING:
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	var speed_value: Variant = config.get_value(SECTION, BATTLE_SPEED_KEY, BattlePace.storage_value(BattlePace.Speed.NORMAL))
	var flash_value: Variant = config.get_value(SECTION, HIT_FLASH_KEY, true)
	if typeof(speed_value) != TYPE_STRING or typeof(flash_value) != TYPE_BOOL:
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	var speed: int = BattlePace.from_storage(String(speed_value))
	if not BattlePace.is_valid(speed):
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	var scale_value: Variant = config.get_value(SECTION, UI_SCALE_KEY, ApplicationUiScale.DEFAULT)
	if typeof(scale_value) != TYPE_INT or not ApplicationUiScale.is_valid(ApplicationUiScale.from_storage(int(scale_value))):
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	var knockout_value: Variant = config.get_value(SECTION, AFTER_KNOCKOUT_KEY, BattlePace.knockout_storage_value(BattlePace.AfterKnockout.ASK))
	var knockout: int = BattlePace.knockout_from_storage(String(knockout_value)) if typeof(knockout_value) == TYPE_STRING else -1
	if not BattlePace.is_valid_knockout(knockout):
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	var hints_value: Variant = config.get_value(SECTION, OBJECTIVE_HINTS_KEY, true)
	if typeof(hints_value) != TYPE_BOOL:
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	var day_night_value: Variant = config.get_value(SECTION, DAY_NIGHT_KEY, DayNightPreference.storage_value(DayNightPreference.Value.FOLLOW))
	var day_night: int = DayNightPreference.from_storage(String(day_night_value)) if typeof(day_night_value) == TYPE_STRING else -1
	if not DayNightPreference.is_valid(day_night):
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	var notice_value: Variant = config.get_value(SECTION, AUTOSAVE_NOTICE_KEY, true)
	if typeof(notice_value) != TYPE_BOOL:
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	var resolution_value: Variant = config.get_value(SECTION, RESOLUTION_KEY, ApplicationWindowSize.storage_value(ApplicationWindowSize.AUTO))
	var resolution: Vector2i = ApplicationWindowSize.from_storage(String(resolution_value)) if typeof(resolution_value) == TYPE_STRING else ApplicationWindowSize.INVALID
	if not ApplicationWindowSize.is_valid(resolution):
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	var screen_value: Variant = config.get_value(SECTION, SCREEN_KEY, ApplicationSettingsSnapshot.NO_SCREEN)
	if typeof(screen_value) != TYPE_INT or int(screen_value) < ApplicationSettingsSnapshot.NO_SCREEN:
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	var volume_value: Variant = config.get_value(SECTION, MASTER_VOLUME_KEY, ApplicationSettingsSnapshot.DEFAULT_MASTER_VOLUME)
	if typeof(volume_value) != TYPE_INT or int(volume_value) < 0 or int(volume_value) > 100:
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	var opening_value: Variant = config.get_value(SECTION, BATTLE_OPENING_KEY, BattlePace.opening_storage_value(BattlePace.Opening.FULL))
	var opening: int = BattlePace.opening_from_storage(String(opening_value)) if typeof(opening_value) == TYPE_STRING else -1
	if not BattlePace.is_valid_opening(opening):
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	var quality: int = ApplicationSettingsSnapshot.DEVICE_QUALITY
	if config.has_section_key(SECTION, GRAPHICS_QUALITY_KEY):
		var quality_value: Variant = config.get_value(SECTION, GRAPHICS_QUALITY_KEY)
		quality = GraphicsQuality.from_storage(String(quality_value)) if typeof(quality_value) == TYPE_STRING else -2
		if not GraphicsQuality.is_valid(quality):
			return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	var told_value: Variant = config.get_value(SECTION, QUALITY_HINT_KEY, false)
	if typeof(told_value) != TYPE_BOOL:
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	var focus_pause_value: Variant = config.get_value(SECTION, FOCUS_PAUSE_KEY, true)
	if typeof(focus_pause_value) != TYPE_BOOL:
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	var dialogue_auto_value: Variant = config.get_value(SECTION, DIALOGUE_AUTO_KEY, true)
	if typeof(dialogue_auto_value) != TYPE_BOOL:
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	var chart_value: Variant = config.get_value(SECTION, MARTIAL_CHART_KEY, MartialChartPreference.storage_value(MartialChartPreference.Value.SCROLL))
	var chart: int = MartialChartPreference.from_storage(String(chart_value)) if typeof(chart_value) == TYPE_STRING else -1
	if not MartialChartPreference.is_valid(chart):
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	var tips_value: Variant = config.get_value(SECTION, NEWCOMER_TIPS_KEY, true)
	if typeof(tips_value) != TYPE_BOOL:
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	var learned_value: Variant = config.get_value(SECTION, TIPS_LEARNED_KEY, PackedStringArray())
	if typeof(learned_value) != TYPE_PACKED_STRING_ARRAY:
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	var music_value: Variant = config.get_value(SECTION, MUSIC_VOLUME_KEY, ApplicationSettingsSnapshot.DEFAULT_MUSIC_VOLUME)
	var effects_value: Variant = config.get_value(SECTION, EFFECTS_VOLUME_KEY, ApplicationSettingsSnapshot.DEFAULT_EFFECTS_VOLUME)
	var ambience_value: Variant = config.get_value(SECTION, AMBIENCE_VOLUME_KEY, ApplicationSettingsSnapshot.DEFAULT_AMBIENCE_VOLUME)
	for share: Variant in [music_value, effects_value, ambience_value]:
		if typeof(share) != TYPE_INT or int(share) < 0 or int(share) > 100:
			return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	return ApplicationSettingsResult.success(
		ApplicationSettingsSnapshot.new(
			ApplicationSettingsSnapshot.SCHEMA_VERSION, mode, language, speed, bool(flash_value), ApplicationUiScale.from_storage(int(scale_value)), knockout, bool(hints_value), day_night, bool(notice_value), resolution, int(screen_value), int(volume_value), opening, quality, bool(told_value), bool(focus_pause_value), bool(dialogue_auto_value), chart, bool(tips_value), learned_value as PackedStringArray, int(music_value), int(effects_value), int(ambience_value)
		)
	)


func write(snapshot: ApplicationSettingsSnapshot) -> ApplicationSettingsResult:
	if snapshot == null or not snapshot.is_valid():
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.INVALID_SETTINGS)
	if _files.make_directory_recursive(SETTINGS_DIRECTORY) != OK:
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.WRITE_FAILURE)
	var config := ConfigFile.new()
	config.set_value(SECTION, VERSION_KEY, snapshot.version())
	config.set_value(
		SECTION,
		WINDOW_MODE_KEY,
		ApplicationWindowMode.storage_value(snapshot.window_mode()),
	)
	config.set_value(SECTION, LANGUAGE_KEY, snapshot.language())
	config.set_value(SECTION, BATTLE_SPEED_KEY, BattlePace.storage_value(snapshot.battle_speed()))
	config.set_value(SECTION, HIT_FLASH_KEY, snapshot.hit_flash())
	config.set_value(SECTION, UI_SCALE_KEY, snapshot.ui_scale())
	config.set_value(SECTION, AFTER_KNOCKOUT_KEY, BattlePace.knockout_storage_value(snapshot.after_knockout()))
	config.set_value(SECTION, OBJECTIVE_HINTS_KEY, snapshot.objective_hints())
	config.set_value(SECTION, DAY_NIGHT_KEY, DayNightPreference.storage_value(snapshot.day_night()))
	config.set_value(SECTION, AUTOSAVE_NOTICE_KEY, snapshot.autosave_notice())
	config.set_value(SECTION, RESOLUTION_KEY, ApplicationWindowSize.storage_value(snapshot.resolution()))
	config.set_value(SECTION, SCREEN_KEY, snapshot.screen())
	config.set_value(SECTION, MASTER_VOLUME_KEY, snapshot.master_volume())
	config.set_value(SECTION, BATTLE_OPENING_KEY, BattlePace.opening_storage_value(snapshot.battle_opening()))
	config.set_value(SECTION, GRAPHICS_QUALITY_KEY, GraphicsQuality.storage_value(snapshot.graphics_quality()))
	config.set_value(SECTION, QUALITY_HINT_KEY, snapshot.quality_hint_told())
	config.set_value(SECTION, FOCUS_PAUSE_KEY, snapshot.pause_on_focus_loss())
	config.set_value(SECTION, DIALOGUE_AUTO_KEY, snapshot.dialogue_auto())
	config.set_value(SECTION, MARTIAL_CHART_KEY, MartialChartPreference.storage_value(snapshot.martial_chart_style()))
	config.set_value(SECTION, NEWCOMER_TIPS_KEY, snapshot.newcomer_tips())
	config.set_value(SECTION, TIPS_LEARNED_KEY, snapshot.tips_learned())
	config.set_value(SECTION, MUSIC_VOLUME_KEY, snapshot.music_volume())
	config.set_value(SECTION, EFFECTS_VOLUME_KEY, snapshot.effects_volume())
	config.set_value(SECTION, AMBIENCE_VOLUME_KEY, snapshot.ambience_volume())
	var error: int = _files.write_bytes(SETTINGS_PATH, config.encode_to_text().to_utf8_buffer())
	if error != OK:
		return ApplicationSettingsResult.failure(ApplicationSettingsResult.Outcome.WRITE_FAILURE)
	return ApplicationSettingsResult.success(snapshot)


func _has_exact_structure(config: ConfigFile, version: int) -> bool:
	var sections: PackedStringArray = config.get_sections()
	if sections.size() != 1 or sections[0] != SECTION:
		return false
	var keys: PackedStringArray = config.get_section_keys(SECTION)
	var expected: PackedStringArray = [VERSION_KEY, WINDOW_MODE_KEY]
	if version != VERSION_WITHOUT_LANGUAGE:
		expected.append(LANGUAGE_KEY)
	if version >= VERSION_WITHOUT_UI_SCALE:
		expected.append_array([BATTLE_SPEED_KEY, HIT_FLASH_KEY])
	if version >= VERSION_WITHOUT_KNOCKOUT:
		expected.append(UI_SCALE_KEY)
	if version >= VERSION_WITHOUT_OBJECTIVE:
		expected.append(AFTER_KNOCKOUT_KEY)
	if version >= VERSION_WITHOUT_DAY_NIGHT:
		expected.append(OBJECTIVE_HINTS_KEY)
	if version >= VERSION_WITHOUT_AUTOSAVE_NOTICE:
		expected.append(DAY_NIGHT_KEY)
	if version >= VERSION_WITHOUT_DISPLAY:
		expected.append(AUTOSAVE_NOTICE_KEY)
	if version >= VERSION_WITHOUT_VOLUME:
		expected.append_array([RESOLUTION_KEY, SCREEN_KEY])
	if version >= VERSION_WITHOUT_OPENING:
		expected.append(MASTER_VOLUME_KEY)
	if version >= VERSION_WITHOUT_QUALITY:
		expected.append(BATTLE_OPENING_KEY)
	if version >= VERSION_WITHOUT_FOCUS_PAUSE:
		expected.append_array([GRAPHICS_QUALITY_KEY, QUALITY_HINT_KEY])
	if version >= VERSION_WITHOUT_DIALOGUE_AUTO:
		expected.append(FOCUS_PAUSE_KEY)
	if version >= VERSION_WITHOUT_MARTIAL_CHART:
		expected.append(DIALOGUE_AUTO_KEY)
	if version >= VERSION_WITHOUT_TIPS:
		expected.append(MARTIAL_CHART_KEY)
	if version >= VERSION_WITHOUT_MUSIC:
		expected.append_array([NEWCOMER_TIPS_KEY, TIPS_LEARNED_KEY])
	if version >= VERSION_WITHOUT_AMBIENCE:
		expected.append_array([MUSIC_VOLUME_KEY, EFFECTS_VOLUME_KEY])
	if version == ApplicationSettingsSnapshot.SCHEMA_VERSION:
		expected.append(AMBIENCE_VOLUME_KEY)
	if keys.size() != expected.size():
		return false
	for key: String in expected:
		if not keys.has(key):
			return false
	return true
