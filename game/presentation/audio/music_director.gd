class_name MusicDirector
extends Node

## 声音底座 (DECISIONS「声音底座」): the game's music. Lives under the shell for the whole run;
## every POLL_SECONDS it reads where the player is (MusicContext: the shell's page, the session's
## map, zone, hour, fight, ending), asks MusicRules for a cue and moves to it: a new track fades
## in over the old one (two players on the Music bus), the old one remembers where it stopped and
## starts there when it comes back (a fight over, the town's tune goes on where it was); the same
## track only changes loudness and the bus's low pass. Presentation only: it reads the world and
## changes nothing in it. The game has no zone, fight or weather signals, hence the poll.

const POLL_SECONDS: float = 0.25
## Silence, as a gain.
const SILENT: float = 0.0

var rules: MusicRules
## What plays now and is wanted (tests read them).
var cue: MusicCue = MusicCue.new()
var _shell: ApplicationShellController
var _players: Array[AudioStreamPlayer] = []
## Each player's gain (0–1, faded) and loudness (dB, the cue's).
var _gains: Array[float] = [SILENT, SILENT]
var _dbs: Array[float] = [0.0, 0.0]
var _tracks: Array[StringName] = [&"", &""]
var _tweens: Array[Tween] = [null, null]
var _db_tweens: Array[Tween] = [null, null]
var _active: int = 0
var _low_pass_tween: Tween
## Where each track stopped, in seconds.
var _positions: Dictionary[StringName, float] = {}
var _streams: Dictionary[StringName, AudioStream] = {}
var _since_poll: float = 0.0


func _init(p_rules: MusicRules = null) -> void:
	rules = p_rules if p_rules != null else MusicRules.load_default()


func _ready() -> void:
	AudioBuses.ensure()
	for index: int in 2:
		var player := AudioStreamPlayer.new()
		player.name = "Track%d" % index
		player.bus = AudioBuses.MUSIC
		add_child(player)
		_players.append(player)
	process_mode = Node.PROCESS_MODE_ALWAYS


## The shell whose pages and session decide the music.
func attach(shell: ApplicationShellController) -> void:
	_shell = shell


func _process(delta: float) -> void:
	_since_poll += delta
	if _since_poll < POLL_SECONDS or _shell == null:
		return
	_since_poll = 0.0
	apply(rules.pick(read_context()))


## Moves to `next`: a new track fades in over the old one; the same one changes loudness only.
func apply(next: MusicCue) -> void:
	if next.same_as(cue):
		return
	var seconds: float = maxf(next.fade_seconds, 0.0)
	if next.track_id != _tracks[_active]:
		_fade(_active, SILENT, seconds, true)
		if next.track_id != &"":
			_active = 1 - _active
			_start(_active, next.track_id)
	if next.track_id != &"":
		_shift_db(_active, next.db, seconds if _gains[_active] > SILENT else 0.0)
		_fade(_active, 1.0, seconds, false)
	_move_low_pass(next.low_pass_hz, seconds)
	cue = next


## The track playing now, empty for none (fading out does not count).
func playing_track() -> StringName:
	if cue.track_id == &"" or _players.size() <= _active or _tracks[_active] != cue.track_id:
		return &""
	return cue.track_id if _players[_active].playing else &""


func _start(index: int, track_id: StringName) -> void:
	var player: AudioStreamPlayer = _players[index]
	if _tweens[index] != null:
		_tweens[index].kill()
	if player.playing and _tracks[index] != &"":
		_positions[_tracks[index]] = player.get_playback_position()
	player.stop()
	_tracks[index] = track_id
	var stream: AudioStream = _stream(track_id)
	if stream == null:
		_tracks[index] = &""
		return
	player.stream = stream
	_set_gain(SILENT, index)
	var from: float = _positions.get(track_id, 0.0)
	player.play(fposmod(from, maxf(stream.get_length(), 0.001)))


func _stream(track_id: StringName) -> AudioStream:
	if _streams.has(track_id):
		return _streams[track_id]
	var path: String = String(rules.tracks[track_id]["file"]) if rules.tracks.has(track_id) else ""
	var stream: AudioStream = load(path) as AudioStream if path != "" and ResourceLoader.exists(path) else null
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_streams[track_id] = stream
	return stream


func _fade(index: int, gain: float, seconds: float, then_stop: bool) -> void:
	if _players.size() <= index:
		return
	if _tweens[index] != null:
		_tweens[index].kill()
	var player: AudioStreamPlayer = _players[index]
	if then_stop and player.playing and _tracks[index] != &"":
		_positions[_tracks[index]] = player.get_playback_position()
	if seconds <= 0.0 or not is_inside_tree():
		_set_gain(gain, index)
		if then_stop:
			_stop(index)
		return
	var tween: Tween = create_tween()
	tween.tween_method(_set_gain.bind(index), _gains[index], gain, seconds)
	if then_stop:
		tween.tween_callback(_stop.bind(index))
	_tweens[index] = tween


## The same track louder or softer (indoors, a fight, a menu) moves there over the fade too.
func _shift_db(index: int, db: float, seconds: float) -> void:
	if _db_tweens[index] != null:
		_db_tweens[index].kill()
	if seconds <= 0.0 or not is_inside_tree() or is_equal_approx(_dbs[index], db):
		_set_db(db, index)
		return
	_db_tweens[index] = create_tween()
	_db_tweens[index].tween_method(_set_db.bind(index), _dbs[index], db, seconds)


func _set_db(db: float, index: int) -> void:
	_dbs[index] = db
	_set_gain(_gains[index], index)


func _stop(index: int) -> void:
	var player: AudioStreamPlayer = _players[index]
	if player.playing and _tracks[index] != &"":
		_positions[_tracks[index]] = player.get_playback_position()
	player.stop()
	_tracks[index] = &""
	_set_gain(SILENT, index)


func _set_gain(gain: float, index: int) -> void:
	_gains[index] = gain
	_players[index].volume_db = _dbs[index] + linear_to_db(maxf(gain, 0.0001))


func _move_low_pass(hz: float, seconds: float) -> void:
	var low_pass: AudioEffectLowPassFilter = AudioBuses.music_low_pass()
	if low_pass == null:
		return
	if _low_pass_tween != null:
		_low_pass_tween.kill()
	if seconds <= 0.0 or not is_inside_tree():
		low_pass.cutoff_hz = hz
		return
	_low_pass_tween = create_tween()
	_low_pass_tween.tween_property(low_pass, "cutoff_hz", hz, seconds).set_trans(Tween.TRANS_SINE)


## Where the player is, as music sees it: the shell's page, then the session's world.
func read_context() -> MusicContext:
	var context := MusicContext.new()
	read_shell(_shell, context)
	return context


## The shell's part of `context` (its page), then the world's when a game is on; returns the
## session read, or null (the title, loading). AmbienceDirector reads through it too.
static func read_shell(shell: ApplicationShellController, context: MusicContext) -> WorldSessionController:
	var mode: int = shell.shell_state().mode()
	var host: OldPineGameRuntimeHost = shell.runtime_host()
	var session: WorldSessionController = host.current_session() if host != null else null
	if mode == ApplicationShellState.Mode.STARTING_SESSION:
		context.screen = MusicContext.Screen.LOADING
		return null
	var title_pages: Array[int] = [ApplicationShellState.Mode.BOOT, ApplicationShellState.Mode.MAIN_MENU, ApplicationShellState.Mode.NEW_GAME_SETUP]
	if session == null or not session.is_inside_tree() or mode in title_pages:
		context.screen = MusicContext.Screen.TITLE
		return null
	context.screen = MusicContext.Screen.WORLD
	context.paused = mode != ApplicationShellState.Mode.PLAYING
	read_world(session, context)
	return session


## The active map's voxel view, or null.
static func map_view(session: WorldSessionController) -> WorldVoxelView:
	var map: WorldMapController = session.active_map()
	return null if map == null else map.get_node_or_null("MapView") as WorldVoxelView


## The session's part of `context`: map, zone, hour, fight, ending.
static func read_world(session: WorldSessionController, context: MusicContext) -> void:
	var player: WorldPlayerRuntimeState = session.player_runtime()
	if player != null:
		var location: WorldLocationState = player.world_location()
		if location != null:
			context.region_id = location.region_id
			context.map_id = location.map_id
			var catalog: ContentCatalog = GameContent.catalog()
			var zone: ZoneDefinition = catalog.zone(location.zone_id) if location.zone_id != &"" else null
			var map: MapDefinition = catalog.map(location.map_id) if location.map_id != &"" else null
			context.indoors = (zone != null and zone.indoors) or (map != null and map.interior)
	# The 昼夜 setting holds the picture at day or night; the music goes with the picture.
	match DayNightPreference.mode:
		DayNightPreference.Value.DAY:
			context.frame = "day"
		DayNightPreference.Value.NIGHT:
			context.frame = "night"
		_:
			var clock: DayClock = session.day_clock()
			var phase: DayPhaseDefinition = clock.phase() if clock != null else null
			context.frame = phase.frame if phase != null else "day"
	# A map or a scene that holds its light (the typhoon night, a story moment) holds the sound too.
	var view: WorldVoxelView = map_view(session)
	if view != null and view.shown_frame() != "":
		context.frame = view.shown_frame()
	var fights: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	if fights != null and fights.has_active_encounter():
		context.battle_mode = fights.active_encounter().mode
	context.epilogue = session.epilogue_running()
