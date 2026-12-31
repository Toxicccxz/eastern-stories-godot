class_name FootstepPlayer
extends Node

## 环境声 (DECISIONS「环境声」): the player's footsteps, on the Effects bus. Every stride_px the
## followed body walks (its position, frame to frame; a jump further than JUMP_PX is a placing,
## not a step) it plays one of its ground's set (ambience.json footsteps: grounds → set → files),
## a little higher or lower each time. Only the rush of air sounds over water. Silent while
## not followed (a page open, a fight, no game).

## Further than this in one frame is a placing (a portal, a load), not walking.
const JUMP_PX: float = 48.0
## Each running footfall covers more ground. The figure and the dust share this stride.
const RUN_STRIDE_PX: float = 72.0
## Each arc of 轻功 ends with a light touch. Shared with the articulated figure.
const GLIDE_STRIDE_PX: float = 275.0

## The TerrainGround layer the followed body walks on (AmbienceDirector sets it).
var ground_layer: TileMapLayer
## Steps taken since the start (tests read it).
var steps: int = 0
var _stride_px: float = 60.0
var _walk_db: float
var _run_gain_db: float
var _glide_gain_db: float
var _grounds: Dictionary[String, String] = {}
var _sets: Dictionary[String, AudioStreamRandomizer] = {}
var _player: AudioStreamPlayer
var _wind := AudioStreamPlayer.new()
var _body: WorldCharacterBody2D
var _last: Vector2 = Vector2.INF
var _stride_fraction: float = 0.0
var _gliding: bool = false


func _init(data: Dictionary = {}) -> void:
	_stride_px = float(data.get("stride_px", _stride_px))
	var grounds: Variant = data.get("grounds", {})
	if typeof(grounds) == TYPE_DICTIONARY:
		for ground: Variant in (grounds as Dictionary):
			_grounds[str(ground)] = str((grounds as Dictionary)[ground])
	var sets: Variant = data.get("sets", {})
	if typeof(sets) == TYPE_DICTIONARY:
		for set_name: Variant in (sets as Dictionary):
			var randomizer := AudioStreamRandomizer.new()
			randomizer.random_pitch = 1.0 + float(data.get("pitch_jitter", 0.06))
			randomizer.random_volume_offset_db = float(data.get("volume_jitter_db", 2.0))
			for path: Variant in (sets as Dictionary)[set_name]:
				if ResourceLoader.exists(str(path)):
					randomizer.add_stream(-1, load(str(path)) as AudioStream)
			if randomizer.streams_count > 0:
				_sets[str(set_name)] = randomizer
	_player = AudioStreamPlayer.new()
	_player.name = "Step"
	_walk_db = float(data.get("db", -14.0))
	_run_gain_db = float(data.get("run_gain_db", 0.0))
	_glide_gain_db = float(data.get("glide_gain_db", -5.0))
	_player.volume_db = _walk_db
	_player.max_polyphony = 2
	_wind.name = "Lift"
	_wind.stream = preload("res://assets/audio/battle/whoosh.wav")
	_wind.volume_db = float(data.get("wind_db", -21.0))
	_wind.pitch_scale = 0.82


func _ready() -> void:
	_player.bus = AudioBuses.EFFECTS
	add_child(_player)
	_wind.bus = AudioBuses.EFFECTS
	add_child(_wind)
	process_mode = Node.PROCESS_MODE_ALWAYS


## The body to step with, or null for silence.
func follow(body: WorldCharacterBody2D) -> void:
	if body != _body:
		_last = Vector2.INF
		_stride_fraction = 0.0
		_gliding = false
		_wind.stop()
	_body = body


## The set `ground` steps on, "" for none.
func set_for(ground: String) -> String:
	var set_name: String = _grounds.get(ground, "")
	return set_name if _sets.has(set_name) else ""


func _process(_delta: float) -> void:
	if not is_instance_valid(_body):
		_body = null
		_last = Vector2.INF
		return
	walk_to(_body.global_position)


## The followed body is at `at` now: a stride walked plays a step.
func walk_to(at: Vector2) -> void:
	if _last == Vector2.INF:
		_last = at
		return
	var moved: float = at.distance_to(_last)
	_last = at
	if moved > JUMP_PX:
		_stride_fraction = 0.0
		_gliding = false
		return
	# Take-off is a new arc regardless of where in a walk the foot left the ground.
	# Landing cannot cash in the unused part of that arc as several short steps.
	var gliding: bool = is_instance_valid(_body) and _body.gliding
	if gliding != _gliding:
		if gliding and moved == 0.0:
			return
		_gliding = gliding
		_stride_fraction = 0.0
		if gliding:
			_wind.play()
	# Keep the same fraction of a stride through a change of gait. Releasing Shift
	# partway through a long step must not itself sound the next footfall.
	var running: bool = is_instance_valid(_body) and _body.running
	var stride := GLIDE_STRIDE_PX if gliding else (RUN_STRIDE_PX if running else _stride_px)
	_stride_fraction += moved / stride
	if _stride_fraction < 1.0 and not is_equal_approx(_stride_fraction, 1.0):
		return
	_stride_fraction = maxf(0.0, _stride_fraction - 1.0)
	var set_name: String = set_for(AmbienceDirector.ground_kind(ground_layer, at)) if is_instance_valid(ground_layer) else ""
	if set_name == "":
		if gliding:
			_wind.play()
		return
	steps += 1
	# Setting a player's stream stops what it plays: only a new set changes it, so a step's
	# tail rings under the next one (max_polyphony).
	if _player.stream != _sets[set_name]:
		_player.stream = _sets[set_name]
	_player.volume_db = _walk_db + (_glide_gain_db if gliding else (_run_gain_db if running else 0.0))
	_player.play()
