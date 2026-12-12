extends RefCounted

## 声音底座 (DECISIONS「声音底座」): music.json picks a track by place, hour, fight, indoors and the
## shell's page; MusicDirector fades between tracks on the Music bus and takes a track up again
## where it stopped; the 音乐 / 音效 volumes are kept with the settings (version 17) and move their
## buses; the fight's sounds play on the Effects bus; a real New Game in 雪亭镇 reads as 雪亭镇,
## indoors, and plays what the rules say.

const ShellTests := preload("res://tests/application/application_shell_test.gd")
const SHELL_SCENE: PackedScene = preload("res://scenes/application/application_shell.tscn")
const Fixtures := preload("res://tests/application/application_shell_phase10c1c_test.gd")
const TOWN: StringName = &"snow_town_day"

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_file()
	_test_rules()
	_test_settings()
	await _test_buses(tree)
	await _test_director(tree)
	await _test_new_game(tree)
	return {"assertions": _count, "failures": _failures}


## music.json reads clean, and every track's file is there.
func _test_file() -> void:
	var rules: MusicRules = MusicRules.load_default()
	_check(rules.problems.is_empty(), "music.json reads clean: %s" % ", ".join(rules.problems))
	_check(rules.tracks.has(TOWN), "雪亭镇's day track is listed")
	for id: StringName in rules.tracks:
		var path: String = String(rules.tracks[id]["file"])
		var stream := load(path) as AudioStreamOggVorbis
		_check(stream != null and stream.get_length() > 30.0, "%s loads as a long Ogg track: %s" % [id, path])
	for id: StringName in rules.tracks:
		var importer := ConfigFile.new()
		_check(importer.load(String(rules.tracks[id]["file"]) + ".import") == OK and bool(importer.get_value("params", "loop", false)), "%s is imported to loop" % id)


func _context(region: StringName, map: StringName, frame: String = "day") -> MusicContext:
	var context := MusicContext.new()
	context.screen = MusicContext.Screen.WORLD
	context.region_id = region
	context.map_id = map
	context.frame = frame
	return context


func _test_rules() -> void:
	var rules: MusicRules = MusicRules.load_default()
	var town: MusicCue = rules.pick(_context(&"snow", &"snow.outdoor"))
	_check(town.track_id == TOWN and is_equal_approx(town.db, 0.0) and is_equal_approx(town.low_pass_hz, AudioBuses.MUSIC_OPEN_HZ), "雪亭镇 by day: its track, full and open")
	_check(rules.pick(_context(&"snow", &"snow.outdoor", "dawn")).track_id == TOWN and rules.pick(_context(&"snow", &"snow.outdoor", "dusk")).track_id == TOWN, "at dawn and dusk too")
	_check(rules.pick(_context(&"snow", &"snow.outdoor", "night")).track_id == &"" and rules.pick(_context(&"snow", &"snow.outdoor", "midnight")).track_id == &"", "at night no music: the world's own sounds")
	_check(rules.pick(_context(&"snow", &"snow.highway")).track_id == &"", "the road out of town is not the town")
	_check(rules.pick(_context(&"oldpine", &"oldpine.outdoor")).track_id == &"forest_day" and rules.pick(_context(&"oldpine", &"oldpine.south_slope")).track_id == &"forest_day", "老松林一带 by day: 山林")
	_check(rules.pick(_context(&"oldpine", &"oldpine.outdoor", "night")).track_id == &"", "山林 at night: none")
	_check(rules.pick(_context(&"oldpine", &"oldpine.caves")).track_id == &"" and rules.pick(_context(&"oldpine", &"oldpine.cave")).track_id == &"", "老松林's caves: no 山林 (a cave's own track comes later)")
	_check(rules.pick(_context(&"cloud", &"cloud.outdoor")).track_id == &"", "a region with no track yet: none")
	var inside := _context(&"snow", &"snow.inn")
	inside.indoors = true
	var room: MusicCue = rules.pick(inside)
	_check(room.track_id == TOWN and room.db < -1.0 and room.low_pass_hz < 5000.0, "indoors: the same track, quieter and muffled (%.1f dB, %d Hz)" % [room.db, room.low_pass_hz])
	var fight := _context(&"snow", &"snow.outdoor")
	fight.battle_mode = CombatEncounterMode.Value.LETHAL
	var fought: MusicCue = rules.pick(fight)
	_check(fought.track_id == TOWN and fought.db < town.db - 5.0 and fought.fade_seconds < town.fade_seconds, "a fight with no track of its own: the town's, ducked, quicker")
	var paused := _context(&"snow", &"snow.outdoor")
	paused.paused = true
	_check(rules.pick(paused).track_id == TOWN and rules.pick(paused).db < town.db, "under the 系统 page: quieter, not stopped")
	var title := MusicContext.new()
	_check(rules.pick(title).track_id == &"title_theme", "the title plays its theme")
	title.screen = MusicContext.Screen.LOADING
	_check(rules.pick(title).track_id == &"", "loading: the music fades out")
	var ending := _context(&"snow", &"snow.outdoor")
	ending.epilogue = true
	_check(rules.pick(ending).track_id == &"", "the ending has no track yet")
	var custom: MusicRules = MusicRules.from_text(JSON.stringify({
		"tracks": {"a": {"file": "res://x.ogg"}, "b": {"file": "res://y.ogg", "db": -3.0}, "duel": {"file": "res://z.ogg"}},
		"places": [{"maps": ["r.special"], "day": "b"}, {"region": "r", "day": "a", "night": "b"}],
		"night_frames": ["night"],
		"battle": {"spar": "duel", "duck_db": -6.0},
	}))
	_check(custom.problems.is_empty(), "a well-formed file reads clean")
	_check(custom.pick(_context(&"r", &"r.special")).track_id == &"b" and is_equal_approx(custom.pick(_context(&"r", &"r.special")).db, -3.0), "a place naming the map wins over its region, with the track's own db")
	_check(custom.pick(_context(&"r", &"r.street", "night")).track_id == &"b", "a night track plays at night")
	var spar := _context(&"r", &"r.street")
	spar.battle_mode = CombatEncounterMode.Value.SPAR
	_check(custom.pick(spar).track_id == &"duel", "a fight with a track of its own plays it")
	spar.battle_mode = CombatEncounterMode.Value.LETHAL
	_check(custom.pick(spar).track_id == &"a" and is_equal_approx(custom.pick(spar).db, -6.0), "another kind of fight keeps the place's track, ducked")
	var broken: MusicRules = MusicRules.from_text(JSON.stringify({"tracks": {"a": {}}, "places": [{"region": "r", "day": "missing"}]}))
	_check(broken.problems.size() == 2, "a track without a file and a place naming no track are told: %s" % ", ".join(broken.problems))
	_check(MusicRules.from_text("[1]").problems.size() == 1, "a file that is not an object is told")


## Version 16 reads as the defaults; 17 keeps both; out of range is refused; apply moves the buses.
func _test_settings() -> void:
	var files := ShellTests.MemoryFiles.new()
	var repository := ApplicationSettingsRepository.new(files)
	var defaults := ApplicationSettingsSnapshot.defaults()
	_check(defaults.music_volume() == 45 and defaults.effects_volume() == 80 and defaults.music_volume() < defaults.effects_volume(), "first start: the music under the sounds")
	repository.write(defaults.with_master_volume(60).with_music_volume(30).with_effects_volume(70))
	var text: String = files.files[ApplicationSettingsRepository.SETTINGS_PATH].get_string_from_utf8()
	_check(text.contains("schema_version=%d" % ApplicationSettingsSnapshot.SCHEMA_VERSION) and text.contains("music_volume=30") and text.contains("effects_volume=70"), "stored at the current version")
	var back: ApplicationSettingsResult = repository.load()
	_check(back.succeeded() and back.snapshot().music_volume() == 30 and back.snapshot().effects_volume() == 70 and back.snapshot().master_volume() == 60, "read back")
	_check(back.snapshot().with_day_night(DayNightPreference.Value.DAY).music_volume() == 30 and back.snapshot().with_master_volume(10).effects_volume() == 70, "another setting keeps them")
	var older: String = ""
	for line: String in text.replace("schema_version=%d" % ApplicationSettingsSnapshot.SCHEMA_VERSION, "schema_version=16").split("\n"):
		if not line.begins_with("music_volume=") and not line.begins_with("effects_volume=") and not line.begins_with("ambience_volume="):
			older += line + "\n"
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = older.to_utf8_buffer()
	var old: ApplicationSettingsResult = repository.load()
	_check(old.succeeded() and old.snapshot().music_volume() == 45 and old.snapshot().effects_volume() == 80 and old.snapshot().master_volume() == 60, "a version 16 file: the defaults, the rest kept (%s)" % old.outcome())
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = older.replace("schema_version=16", "schema_version=17").to_utf8_buffer()
	_check(repository.load().outcome() == ApplicationSettingsResult.Outcome.INVALID_SETTINGS, "a version 17 file without them is refused")
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = text.replace("music_volume=30", "music_volume=130").to_utf8_buffer()
	_check(repository.load().outcome() == ApplicationSettingsResult.Outcome.INVALID_SETTINGS, "out of range is refused")
	_check(not defaults.with_effects_volume(-5).is_valid(), "a snapshot out of range is invalid")
	var service := ApplicationSettingsService.new(repository, Fixtures.FakeWindowCapability.new())
	var tuned: ApplicationSettingsServiceResult = service.apply_and_persist_music_volume(20)
	_check(tuned.outcome() == ApplicationSettingsServiceResult.Outcome.SUCCESS and service.committed_snapshot().music_volume() == 20, "the 音乐 slider kept")
	_check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(AudioBuses.MUSIC)), linear_to_db(0.2)), "and the Music bus at 20%")
	service.apply_and_persist_effects_volume(0)
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index(AudioBuses.EFFECTS)), "音效 at 0 mutes the Effects bus")
	_check(service.apply_and_persist_effects_volume(101).outcome() == ApplicationSettingsServiceResult.Outcome.APPLY_FAILURE, "101 is refused")
	ApplicationSettingsService._apply_battle(ApplicationSettingsSnapshot.defaults())


func _test_buses(tree: SceneTree) -> void:
	AudioBuses.ensure()
	AudioBuses.ensure()
	var music: int = AudioServer.get_bus_index(AudioBuses.MUSIC)
	var effects: int = AudioServer.get_bus_index(AudioBuses.EFFECTS)
	_check(music > 0 and effects > 0 and AudioServer.bus_count == 5, "Music, Effects, Ambience and AmbienceMuffled made once, beside Master")
	_check(AudioServer.get_bus_send(music) == AudioBuses.MASTER and AudioServer.get_bus_send(effects) == AudioBuses.MASTER, "both into Master")
	_check(AudioBuses.music_low_pass() != null, "the Music bus has its low pass")
	var sounds := BattleSounds.new()
	var root := Node.new()
	root.add_child(sounds)
	tree.root.add_child(root)
	await tree.process_frame
	var on_effects: bool = sounds.get_children().all(func(voice: Node) -> bool: return (voice as AudioStreamPlayer).bus == AudioBuses.EFFECTS)
	_check(sounds.get_child_count() == BattleSounds.VOICES and on_effects, "the fight's sounds play on the Effects bus")
	root.free()


func _cue(track: StringName, db: float = 0.0, hz: float = AudioBuses.MUSIC_OPEN_HZ, seconds: float = 0.0) -> MusicCue:
	var cue := MusicCue.new()
	cue.track_id = track
	cue.db = db
	cue.low_pass_hz = hz
	cue.fade_seconds = seconds
	return cue


func _test_director(tree: SceneTree) -> void:
	var director := MusicDirector.new(MusicRules.load_default())
	tree.root.add_child(director)
	await tree.process_frame
	var players: Array[Node] = director.get_children()
	_check(players.size() == 2 and players.all(func(p: Node) -> bool: return (p as AudioStreamPlayer).bus == AudioBuses.MUSIC), "two players on the Music bus")
	director.apply(_cue(TOWN))
	_check(director.playing_track() == TOWN, "the town's track plays")
	var playing: AudioStreamPlayer = _playing(director)
	_check(playing != null and is_equal_approx(playing.volume_db, 0.0), "at full")
	director.apply(_cue(TOWN, -4.0, 2600.0))
	_check(_playing(director) == playing and is_equal_approx(playing.volume_db, -4.0), "the same track indoors: quieter, not restarted")
	director.apply(_cue(TOWN, -10.0, 2600.0, 0.3))
	_check(playing.volume_db > -5.0, "a fight with a fade: not all at once (%.1f dB)" % playing.volume_db)
	await tree.create_timer(0.45).timeout
	_check(is_equal_approx(playing.volume_db, -10.0), "then there (%.1f dB)" % playing.volume_db)
	director.apply(_cue(TOWN, -4.0, 2600.0))
	_check(is_equal_approx(AudioBuses.music_low_pass().cutoff_hz, 2600.0), "and muffled")
	playing.seek(20.0)
	director.apply(_cue(&""))
	_check(director.playing_track() == &"" and _playing(director) == null, "none: it stops")
	_check(director._positions.get(TOWN, 0.0) >= 19.0, "remembering where it was: %.2f s" % director._positions.get(TOWN, 0.0))
	_check(is_equal_approx(AudioBuses.music_low_pass().cutoff_hz, AudioBuses.MUSIC_OPEN_HZ), "the bus opens again")
	director.apply(_cue(TOWN))
	var again: AudioStreamPlayer = _playing(director)
	_check(again != null and again.get_playback_position() >= 19.0, "back again: it goes on from there (%.2f s)" % (again.get_playback_position() if again != null else -1.0))
	director.apply(_cue(&"", 0.0, AudioBuses.MUSIC_OPEN_HZ, 0.5))
	_check(director.playing_track() == &"" and _playing(director) != null, "a fade out keeps it sounding a while")
	for frame: int in 50:
		await tree.process_frame
	await tree.create_timer(0.6).timeout
	_check(_playing(director) == null, "then it stops")
	director.queue_free()
	await tree.process_frame


func _playing(director: MusicDirector) -> AudioStreamPlayer:
	for child: Node in director.get_children():
		if (child as AudioStreamPlayer).playing:
			return child as AudioStreamPlayer
	return null


## A real New Game: the shell has its MusicDirector; it reads 雪亭镇, indoors (饮风客栈), and
## plays what the rules say for the hour; under the 系统 page the music is quieter.
func _test_new_game(tree: SceneTree) -> void:
	var shell: ApplicationShellController = SHELL_SCENE.instantiate()
	shell.configure_before_start(GameSaveStorageProfile.isolated_test("music"), ShellTests.MemoryFiles.new())
	tree.root.add_child(shell)
	await _frames(tree, 2)
	_check(shell.music != null and shell.music.get_parent() == shell, "the shell has its music")
	_check(shell.music.read_context().screen == MusicContext.Screen.TITLE, "the main menu reads as the title")
	await _frames(tree, 30)
	_check(shell.music.playing_track() == &"title_theme", "and plays the title theme: %s" % shell.music.playing_track())
	_check(PublicNewGameTestFixture.request(shell), "New Game")
	await _frames(tree, 4)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING, "playing")
	var context: MusicContext = shell.music.read_context()
	_check(context.screen == MusicContext.Screen.WORLD and context.region_id == &"snow" and context.indoors and not context.paused and context.battle_mode < 0, "read as 雪亭镇, indoors, no fight: %s %s %s" % [context.region_id, context.map_id, context.indoors])
	var session: WorldSessionController = shell.runtime_host().current_session()
	_check(context.frame == session.day_clock().phase().frame or DayNightPreference.mode != DayNightPreference.Value.FOLLOW, "the hour's frame: %s" % context.frame)
	var wanted: MusicCue = shell.music.rules.pick(context)
	await tree.create_timer(MusicDirector.POLL_SECONDS * 2.0).timeout
	_check(shell.music.cue.track_id == wanted.track_id and shell.music.cue.low_pass_hz < 5000.0, "the director follows the rules: %s" % wanted.track_id)
	var before: float = shell.music.cue.db
	shell._set_state(ApplicationShellState.paused())
	await tree.create_timer(MusicDirector.POLL_SECONDS * 2.0).timeout
	_check(shell.music.read_context().paused and (wanted.track_id == &"" or shell.music.cue.db < before), "under the 系统 page: quieter")
	shell.free()
	await tree.process_frame


func _frames(tree: SceneTree, count: int) -> void:
	for i: int in count:
		await tree.process_frame


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append(message)
