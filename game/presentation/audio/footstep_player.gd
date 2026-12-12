class_name FootstepPlayer
extends Node

## 环境声 (DECISIONS「环境声」): the player's footsteps, on the Effects bus. Every stride_px the
## followed body walks (its position, frame to frame; a jump further than JUMP_PX is a placing,
## not a step) it plays one of its ground's set (ambience.json footsteps: grounds → set → files),
## a little higher or lower each time. Silent on a ground no set names (water), while not
## followed (a page open, a fight, no game).

## Further than this in one frame is a placing (a portal, a load), not walking.
const JUMP_PX: float = 48.0

## The TerrainGround layer the followed body walks on (AmbienceDirector sets it).
var ground_layer: TileMapLayer
## Steps taken since the start (tests read it).
var steps: int = 0
var _stride_px: float = 60.0
var _grounds: Dictionary[String, String] = {}
var _sets: Dictionary[String, AudioStreamRandomizer] = {}
var _player: AudioStreamPlayer
var _body: WorldCharacterBody2D
var _last: Vector2 = Vector2.INF
var _walked: float = 0.0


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
	_player.volume_db = float(data.get("db", -14.0))
	_player.max_polyphony = 2


func _ready() -> void:
	_player.bus = AudioBuses.EFFECTS
	add_child(_player)
	process_mode = Node.PROCESS_MODE_ALWAYS


## The body to step with, or null for silence.
func follow(body: WorldCharacterBody2D) -> void:
	if body != _body:
		_last = Vector2.INF
		_walked = 0.0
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
		_walked = 0.0
		return
	_walked += moved
	if _walked < _stride_px:
		return
	_walked = fmod(_walked, _stride_px)
	var set_name: String = set_for(AmbienceDirector.ground_kind(ground_layer, at)) if is_instance_valid(ground_layer) else ""
	if set_name == "":
		return
	steps += 1
	# Setting a player's stream stops what it plays: only a new set changes it, so a step's
	# tail rings under the next one (max_polyphony).
	if _player.stream != _sets[set_name]:
		_player.stream = _sets[set_name]
	_player.play()
