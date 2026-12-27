class_name VoxelSceneSound
extends Node

## Each sound belongs to a moment in an action, on the same clock as the figure. A page
## advanced by hand has no last volley of sounds. The setting for each bus still applies.

const CHIME := preload("res://assets/audio/scene/wind_chime.ogg")
const DIVE := preload("res://assets/audio/scene/dive.ogg")
const IMPACT := preload("res://assets/audio/scene/stone_impact.ogg")
const SILK := preload("res://assets/audio/scene/silk.ogg")
const DRAW := preload("res://assets/audio/scene/draw_blade.ogg")
const WIND := preload("res://assets/audio/scene/gorge_wind.ogg")
const THUD := preload("res://assets/audio/battle/thud.wav")
const SLICE := preload("res://assets/audio/battle/slice.wav")
## The interleaved strides of the two runners, in seconds.
const STRIDES: Array[float] = [0.54, 0.73, 0.82, 0.94, 1.04, 1.24, 1.32, 1.47, 1.56, 1.74, 1.93, 2.09, 2.28]

var _last: Dictionary[WorldMapStaging.Run, float] = {}
var _heard: Dictionary[AudioStream, bool] = {}
var _steps: Array[AudioStream] = []
var _paused: bool = false
var _wind: AudioStreamPlayer
var _hush: AudioEffectAmplify


func _ready() -> void:
	AudioBuses.ensure()


func sync(stage: WorldMapStaging) -> void:
	if not stage.scene_live():
		if not _last.is_empty():
			stop()
		return
	var paused: bool = stage.paused()
	if _paused != paused:
		_paused = paused
		for voice: AudioStreamPlayer in get_children():
			voice.stream_paused = _paused
	if _paused:
		return
	_heard.clear()
	var quiet: float = 0.0
	for run: WorldMapStaging.Run in stage.takes():
		if run.elapsed < 0.0:
			continue
		if run.act == &"warn":
			quiet = smoothstep(0.75, 1.0, run.progress())
		elif run.act == &"snatch":
			quiet = 1.0 - smoothstep(0.44, 1.0, run.progress())
		var last: float = _last.get(run, -1.0)
		if last < run.elapsed and run.progress() < 1.0:
			_action(stage, run)
		_last[run] = run.elapsed
	if _hush != null:
		_hush.volume_db = -16.0 * quiet


## A late frame still sounds the latest blow, without catching up a whole page.
func _due(run: WorldMapStaging.Run, at: float) -> bool:
	return run.elapsed >= at and run.elapsed - at < 0.12 and _last.get(run, -1.0) < at


func _action(stage: WorldMapStaging, run: WorldMapStaging.Run) -> void:
	match run.act:
		&"carry":
			if _wind == null:
				_start_wind()
			if _due(run, 0.48):
				_play(CHIME, 1.0, -24.0)
		&"snatch":
			if _due(run, 0.16):
				_play(DIVE, 0.86, -5.5)
			if _due(run, 0.57):
				_play(IMPACT, 1.0, -2.8)
				_play(CHIME, 1.0, -14.0)
			if _due(run, 0.72):
				_play(SILK, 1.12, -11.0)
			if _due(run, 0.99):
				_play(THUD, 0.84, -8.0)
		&"vault":
			if _due(run, 0.10):
				_play(SILK, 0.70, -9.0)
			if _due(run, 0.58):
				_play(THUD, 1.24, -9.0)
				_play(SILK, 1.23, -16.0)
			if _due(run, 0.69):
				_play(DIVE, 1.28, -11.0)
		&"chase":
			if run.index == 0:
				_pursuit(run)
		&"slash", &"thrust":
			var hit: float = 0.52 * run.seconds
			if _due(run, hit - 0.21):
				_play(SILK, 1.1, -13.0)
			if _due(run, hit):
				_play(SLICE, 1.12, -10.0)
				# A story effect at this moment already brings the sound of the blow.
				if run.act == &"thrust" and not stage.has_fx():
					_play(IMPACT, 0.82, -5.0)
		&"draw":
			if _due(run, 0.06) and stage.weapon_of(run.id) in ["blade", "sword"]:
				_play(DRAW, 0.95, -18.0)
		&"toss":
			var release: float = float(SceneStage.part("flight").get("from", 0.3)) * run.seconds
			if _due(run, maxf(0.0, release - 0.14)):
				_play(SILK, 0.83, -17.0)
		&"punch":
			if run.pose != WorldMapStaging.POSE_PUNCH and _due(run, 0.04):
				_play(SILK, 1.35, -17.0)
		&"emerge", &"dissolve":
			if _due(run, 0.08):
				_play(DIVE, 0.72 if run.act == &"emerge" else 1.1, -18.0)


func _pursuit(run: WorldMapStaging.Run) -> void:
	if _due(run, 0.06):
		_play(DRAW, 0.84, -17.0)
	if _steps.is_empty():
		for file: String in AmbienceRules.load_default().footsteps.get("sets", {}).get("stone", []):
			_steps.append(load(file) as AudioStream)
	if _steps.is_empty():
		return
	for n: int in STRIDES.size():
		if _due(run, STRIDES[n]):
			_play(_steps[n % _steps.size()], 0.91 + n % 3 * 0.11, -9.0 - n * 0.88 - 2.3 * (n % 2))


func _play(stream: AudioStream, pitch: float, db: float) -> void:
	# A group drawing on the same frame makes one sound.
	if _heard.has(stream):
		return
	_heard[stream] = true
	var voice := AudioStreamPlayer.new()
	voice.bus = AudioBuses.EFFECTS
	voice.stream = stream
	voice.pitch_scale = pitch
	voice.volume_db = db
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()


## The hush reaches both this wind and the map's own through the Ambience bus.
## Remove only this scene's gain when it ends, including on a cut or a map change.
func _start_wind() -> void:
	var loop := WIND.duplicate() as AudioStreamOggVorbis
	loop.loop = true
	_wind = AudioStreamPlayer.new()
	_wind.stream = loop
	_wind.bus = AudioBuses.AMBIENCE
	_wind.volume_db = -19.5
	add_child(_wind)
	_wind.play()
	_hush = AudioEffectAmplify.new()
	AudioServer.add_bus_effect(AudioServer.get_bus_index(AudioBuses.AMBIENCE), _hush)


func stop() -> void:
	_last.clear()
	_heard.clear()
	_paused = false
	for voice: AudioStreamPlayer in get_children():
		voice.stop()
		voice.queue_free()
	_wind = null
	if _hush != null:
		var bus: int = AudioServer.get_bus_index(AudioBuses.AMBIENCE)
		if bus >= 0:
			for slot: int in AudioServer.get_bus_effect_count(bus):
				if AudioServer.get_bus_effect(bus, slot) == _hush:
					AudioServer.remove_bus_effect(bus, slot)
					break
		_hush = null


func _exit_tree() -> void:
	stop()
