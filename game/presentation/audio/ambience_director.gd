class_name AmbienceDirector
extends Node

## 环境声 (DECISIONS「环境声」): the world's own sounds — wind, birds, insects, voices, water,
## rain, a forge — under the music. Lives under the shell for the whole run beside MusicDirector;
## every POLL_SECONDS it reads where the player is (AmbienceContext), settles which kind of place
## they stand in (the ground underfoot, held settle_seconds before the sounds follow), asks
## AmbienceRules for a mix and moves to it: each loop fades in, to its loudness or out on its own
## player (the Ambience bus, or AmbienceMuffled for the outside heard from a room); a sprinkle
## (an owl, a bell) drops in now and then. Its FootstepPlayer steps with the player.
## Presentation only: it reads the world and changes nothing in it.

const POLL_SECONDS: float = 0.25
const SILENT_DB: float = -60.0

var rules: AmbienceRules
## Set by TitleScreen on focus changes, empty once the journey starts.
var title_scene: StringName = &""
## The mix playing now (tests read it).
var mix: AmbienceMix = AmbienceMix.new()
## The kind of place the sounds follow now, and the one the ground has said lately.
var category: String = ""
var footsteps: FootstepPlayer
var _pending: String = ""
var _pending_seconds: float = 0.0
var _map_seen: StringName = &""
var _shell: ApplicationShellController
## Loop key → its player, and the tween moving its loudness.
var _players: Dictionary[StringName, AudioStreamPlayer] = {}
## One reusable voice per title loop. Returning mid-fade reverses the fade
## on that voice, without layering another copy of the same recording.
var _title_voices: Dictionary[StringName, AudioStreamPlayer] = {}
var _tweens: Dictionary[StringName, Tween] = {}
## Loop key → the loudness it is at or fading to (a poll asking the same again changes nothing).
var _targets: Dictionary[StringName, float] = {}
var _streams: Dictionary[StringName, AudioStream] = {}
## Sprinkle sound → seconds until it may sound again.
var _sprinkle_wait: Dictionary[StringName, float] = {}
var _sprinkle_player: AudioStreamPlayer
# Start the title loops with the first frame of the scene. Only subsequent
# checks for a change of surroundings wait for the polling interval.
var _since_poll: float = POLL_SECONDS
var _rng := RandomNumberGenerator.new()
var _ground_layer: TileMapLayer
var _structure_layer: TileMapLayer


func _init(p_rules: AmbienceRules = null) -> void:
	rules = p_rules if p_rules != null else AmbienceRules.load_default()


func _ready() -> void:
	AudioBuses.ensure()
	_rng.randomize()
	_sprinkle_player = AudioStreamPlayer.new()
	_sprinkle_player.name = "Sprinkle"
	_sprinkle_player.bus = AudioBuses.AMBIENCE
	add_child(_sprinkle_player)
	footsteps = FootstepPlayer.new(rules.footsteps)
	footsteps.name = "Footsteps"
	add_child(footsteps)
	process_mode = Node.PROCESS_MODE_ALWAYS


## The shell whose pages and session decide the sounds.
func attach(shell: ApplicationShellController) -> void:
	_shell = shell
	# Reserve the nodes before the first menu reflow. Streams still load on demand.
	var context := AmbienceContext.new()
	for scene: StringName in TitleScreenDefinition.SCENES:
		context.title_scene = scene
		for layer_key: StringName in rules.mix(context, "").layers:
			if not _title_voices.has(layer_key):
				_title_voices[layer_key] = _new_player(layer_key)


func _process(delta: float) -> void:
	_tick_sprinkles(delta)
	_since_poll += delta
	if _since_poll < POLL_SECONDS or _shell == null:
		return
	var waited: float = _since_poll
	_since_poll = 0.0
	var context := AmbienceContext.new()
	context.title_scene = title_scene
	var session: WorldSessionController = MusicDirector.read_shell(_shell, context)
	var body: WorldCharacterBody2D = null
	if session != null:
		body = read_ambience(session, context)
	footsteps.follow(body if context.screen == MusicContext.Screen.WORLD and not context.paused and context.battle_mode < 0 else null)
	apply(rules.mix(context, settle(context, waited)))


## The category the sounds follow: the ground's, once it has held settle_seconds; a new map
## starts at once (its ground, else its place's start).
func settle(context: AmbienceContext, waited: float) -> String:
	var said: String = rules.category_for(context.ground)
	if context.map_id != _map_seen:
		_map_seen = context.map_id
		category = said if said != "" else rules.start_category(context.region_id, context.map_id)
		_pending = category
		_pending_seconds = 0.0
		return category
	if said == "" or said == category:
		_pending = category
		_pending_seconds = 0.0
		return category
	if said != _pending:
		_pending = said
		_pending_seconds = 0.0
	_pending_seconds += waited
	if _pending_seconds >= rules.settle_seconds:
		category = _pending
	return category


## Moves to `next`: loops not in it fade out, new ones fade in, the rest move to their loudness.
func apply(next: AmbienceMix) -> void:
	var seconds: float = maxf(next.fade_seconds, 0.0)
	for layer_key: StringName in _players.keys():
		if not next.layers.has(layer_key):
			_move(layer_key, SILENT_DB, seconds, true)
	for layer_key: StringName in next.layers:
		if not _players.has(layer_key) and not _start(layer_key):
			continue
		_move(layer_key, next.layers[layer_key], seconds, false)
	for sound: StringName in _sprinkle_wait.keys():
		if not next.sprinkles.any(func(sprinkle: Dictionary) -> bool: return sprinkle["sound"] == sound):
			_sprinkle_wait.erase(sound)
	for sprinkle: Dictionary in next.sprinkles:
		if not _sprinkle_wait.has(sprinkle["sound"]):
			_sprinkle_wait[sprinkle["sound"]] = _rng.randf_range((sprinkle["every"] as Vector2).x, (sprinkle["every"] as Vector2).y)
	mix = next


## The loops sounding now (fading out does not count), by key.
func playing_layers() -> PackedStringArray:
	var out := PackedStringArray()
	for layer_key: StringName in mix.layers:
		if _players.has(layer_key) and _players[layer_key].playing:
			out.append(String(layer_key))
	return out


func _new_player(layer_key: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = String(layer_key).replace("~", "_muffled")
	player.bus = AudioBuses.AMBIENCE_MUFFLED if AmbienceMix.is_muffled(layer_key) else AudioBuses.AMBIENCE
	player.volume_db = SILENT_DB
	add_child(player)
	return player


func _start(layer_key: StringName) -> bool:
	var stream: AudioStream = _stream(AmbienceMix.sound_of(layer_key))
	if stream == null:
		return false
	var player: AudioStreamPlayer = _title_voices.get(layer_key)
	if player == null:
		player = _new_player(layer_key)
	_players[layer_key] = player
	if player.playing:
		return true
	player.stream = stream
	# Each loop starts somewhere in itself, so two visits do not sound the same.
	player.play(_rng.randf_range(0.0, maxf(stream.get_length() - 1.0, 0.0)))
	return true


func _stream(sound: StringName) -> AudioStream:
	if _streams.has(sound):
		return _streams[sound]
	var path: String = String(rules.sounds[sound]["file"]) if rules.sounds.has(sound) else ""
	var stream: AudioStream = load(path) as AudioStream if path != "" and ResourceLoader.exists(path) else null
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_streams[sound] = stream
	return stream


func _move(layer_key: StringName, db: float, seconds: float, fade_out: bool) -> void:
	if not fade_out and _targets.has(layer_key) and is_equal_approx(_targets[layer_key], db):
		return
	var player: AudioStreamPlayer = _players[layer_key]
	_targets[layer_key] = db
	var interrupted: bool = _tweens.has(layer_key) and _tweens[layer_key] != null and _tweens[layer_key].is_running()
	if _tweens.has(layer_key) and _tweens[layer_key] != null:
		_tweens[layer_key].kill()
	var reserved := _title_voices.has(layer_key)
	var finish: Callable = player.stop if reserved else player.queue_free
	if fade_out:
		_players.erase(layer_key)
		_tweens.erase(layer_key)
		_targets.erase(layer_key)
	if seconds <= 0.0 or not is_inside_tree():
		player.volume_db = db
		if fade_out:
			finish.call()
		return
	var tween: Tween = create_tween()
	if interrupted and not fade_out:
		# A target that moves while the fade runs (walking toward water) goes on from where the
		# volume is, fast at first, for the share of a whole fade the gap is.
		var share: float = clampf(absf(db - player.volume_db) / absf(SILENT_DB), 0.2, 1.0)
		tween.tween_property(player, "volume_db", db, seconds * share).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		tween.tween_property(player, "volume_db", db, seconds).set_trans(Tween.TRANS_SINE)
	if fade_out:
		tween.tween_callback(finish)
	if not fade_out or reserved:
		_tweens[layer_key] = tween


func _tick_sprinkles(delta: float) -> void:
	for sound: StringName in _sprinkle_wait.keys():
		_sprinkle_wait[sound] -= delta
		if _sprinkle_wait[sound] > 0.0:
			continue
		var found: Array[Dictionary] = mix.sprinkles.filter(func(sprinkle: Dictionary) -> bool: return sprinkle["sound"] == sound)
		if found.is_empty():
			_sprinkle_wait.erase(sound)
			continue
		var every: Vector2 = found[0]["every"]
		_sprinkle_wait[sound] = _rng.randf_range(every.x, every.y)
		var stream: AudioStream = _stream_once(sound)
		if stream != null and not _sprinkle_player.playing:
			_sprinkle_player.stream = stream
			_sprinkle_player.volume_db = float(found[0]["db"])
			_sprinkle_player.pitch_scale = _rng.randf_range(0.96, 1.04)
			_sprinkle_player.play()


## A sprinkle's sound, played once (not looped).
func _stream_once(sound: StringName) -> AudioStream:
	var key := StringName(String(sound) + "#once")
	if _streams.has(key):
		return _streams[key]
	var path: String = String(rules.sounds[sound]["file"]) if rules.sounds.has(sound) else ""
	var stream: AudioStream = load(path) as AudioStream if path != "" and ResourceLoader.exists(path) else null
	if stream is AudioStreamOggVorbis:
		stream = stream.duplicate()
		(stream as AudioStreamOggVorbis).loop = false
	_streams[key] = stream
	return stream


## The ambience's part of `context` (beyond the music's): ground, room, rain, water. Returns the
## player's body, or null.
func read_ambience(session: WorldSessionController, context: AmbienceContext) -> WorldCharacterBody2D:
	var map: WorldMapController = session.active_map()
	var player: WorldPlayerRuntimeState = session.player_runtime()
	if map == null or player == null or player.world_location() == null:
		return null
	context.zone_id = player.world_location().zone_id
	var body: WorldCharacterBody2D = map.runtime_player_body()
	if not is_instance_valid(_ground_layer) or not map.is_ancestor_of(_ground_layer):
		_ground_layer = map.find_child("TerrainGround", true, false) as TileMapLayer
		# Open and deep water block, so it is painted on the structures layer, not the ground.
		_structure_layer = map.find_child("TerrainStructures", true, false) as TileMapLayer
	if body != null and _ground_layer != null:
		context.ground = ground_kind(_ground_layer, body.global_position)
		var water_layers: Array[TileMapLayer] = [_ground_layer]
		if is_instance_valid(_structure_layer):
			water_layers.append(_structure_layer)
		context.water_near = water_near(water_layers, body.global_position, rules.water_grounds, rules.water_reach_cells)
	var life: Node = map.get_node_or_null("RoomLife")
	if life != null and context.indoors:
		var rooms: Variant = life.get_meta("rooms", {})
		if typeof(rooms) == TYPE_DICTIONARY:
			context.room_use = String(((rooms as Dictionary).get(String(context.zone_id), {}) as Dictionary).get("use", ""))
	# The sky the picture shows: a map or scene may hold its cloud (the typhoon night).
	var view: WorldVoxelView = MusicDirector.map_view(session)
	var sky: int = view.shown_sky_level() if view != null else session.sky_level()
	context.rain_here = VoxelWeather.kind_for(context.region_id, context.map_id) == "rain" and VoxelWeather.falls(sky, false, true) > 0.0
	context.raining = context.rain_here and not context.indoors
	footsteps.ground_layer = _ground_layer
	return body


## The TerrainGround kind under `at`, "" off the ground.
static func ground_kind(layer: TileMapLayer, at: Vector2) -> String:
	var tile: TileData = layer.get_cell_tile_data(layer.local_to_map(layer.to_local(at)))
	return String(tile.get_custom_data("terrain")) if tile != null else ""


## 1 standing at water (`kinds`, on any of `layers`), falling to 0 at `reach` cells away; 0 with
## none in reach.
static func water_near(layers: Array[TileMapLayer], at: Vector2, kinds: PackedStringArray, reach: int) -> float:
	if kinds.is_empty() or reach <= 0 or layers.is_empty():
		return 0.0
	var best: float = INF
	for layer: TileMapLayer in layers:
		var centre: Vector2i = layer.local_to_map(layer.to_local(at))
		for dy: int in range(-reach, reach + 1):
			for dx: int in range(-reach, reach + 1):
				var distance: float = Vector2(dx, dy).length()
				if distance > reach or distance >= best:
					continue
				var tile: TileData = layer.get_cell_tile_data(centre + Vector2i(dx, dy))
				if tile != null and kinds.has(String(tile.get_custom_data("terrain"))):
					best = distance
	return 0.0 if best == INF else clampf(1.0 - best / float(reach), 0.0, 1.0)
