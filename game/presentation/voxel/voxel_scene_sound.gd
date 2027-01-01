class_name VoxelSceneSound
extends Node

## Each sound belongs to a moment in an action, on the same clock as the figure. A page
## advanced by hand has no last volley of sounds. The setting for each bus still applies.

const Drops := preload("res://presentation/voxel/voxel_scene_drops.gd")
const Escape := preload("res://presentation/voxel/voxel_scene_escape.gd")
const Bench := preload("res://presentation/voxel/voxel_scene_bench.gd")
const Cart := preload("res://presentation/voxel/voxel_scene_cart.gd")
const Papers := preload("res://presentation/voxel/voxel_scene_papers.gd")
const Ambush := preload("res://presentation/voxel/voxel_scene_ambush.gd")
const Dragons := preload("res://presentation/voxel/voxel_scene_dragons.gd")
const Mantle := preload("res://presentation/voxel/voxel_scene_mantle.gd")
const Barrow := preload("res://presentation/voxel/voxel_scene_barrow.gd")
const Unmask := preload("res://presentation/voxel/voxel_scene_unmask.gd")
const Names := preload("res://presentation/voxel/voxel_scene_list.gd")
const Firewood := preload("res://presentation/voxel/voxel_scene_firewood.gd")
const Audience := preload("res://presentation/voxel/voxel_scene_audience.gd")
const Wineskin := preload("res://presentation/voxel/voxel_scene_wineskin.gd")
const Reunion := preload("res://presentation/voxel/voxel_scene_reunion.gd")
const Sutra := preload("res://presentation/voxel/voxel_scene_sutra.gd")
const Decree := preload("res://presentation/voxel/voxel_scene_decree.gd")
const CHANT := preload("res://assets/audio/scene/chant.wav")
const SCRAPE := preload("res://assets/audio/battle/scrape.wav")
const Lesson := preload("res://presentation/voxel/voxel_scene_lesson.gd")
const Surrender := preload("res://presentation/voxel/voxel_scene_surrender.gd")
const Procession := preload("res://presentation/voxel/voxel_scene_procession.gd")
const Kin := preload("res://presentation/voxel/voxel_scene_kin.gd")
const Petition := preload("res://presentation/voxel/voxel_scene_petition.gd")
const Ranks := preload("res://presentation/voxel/voxel_scene_ranks.gd")
const SOFT := preload("res://assets/audio/footsteps/step_soft_003.ogg")
const STONE := preload("res://assets/audio/footsteps/step_stone_001.ogg")
const WOOD := preload("res://assets/audio/footsteps/step_wood_002.ogg")
const CLAPPER := preload("res://assets/audio/battle/clapper.wav")
const Surface := preload("res://presentation/voxel/voxel_scene_surface.gd")
const WATER := preload("res://assets/audio/ambience/stream.ogg")
const FIRE := preload("res://assets/audio/ambience/stove.ogg")
const BRUSH := preload("res://assets/audio/battle/brush.wav")
const SEAL := preload("res://assets/audio/battle/seal.wav")
const CHIME := preload("res://assets/audio/scene/wind_chime.ogg")
const DIVE := preload("res://assets/audio/scene/dive.ogg")
const IMPACT := preload("res://assets/audio/scene/stone_impact.ogg")
const SILK := preload("res://assets/audio/scene/silk.ogg")
const DRAW := preload("res://assets/audio/scene/draw_blade.ogg")
const WIND := preload("res://assets/audio/scene/gorge_wind.ogg")
const HORSE := preload("res://assets/audio/ambience/horse_cart.ogg")
const THUD := preload("res://assets/audio/battle/thud.wav")
const SLICE := preload("res://assets/audio/battle/slice.wav")
const THOCK := preload("res://assets/audio/battle/thock.wav")
const CRACK := preload("res://assets/audio/battle/crack.wav")
const CLANG := preload("res://assets/audio/battle/clang.wav")
## The interleaved strides of the two runners, in seconds.
const STRIDES: Array[float] = [0.54, 0.73, 0.82, 0.94, 1.04, 1.24, 1.32, 1.47, 1.56, 1.74, 1.93, 2.09, 2.28]
## A heavy hoof every 0.30 s, with the others close behind. The last file reins in.
const HOOVES: Array[float] = [
	0.28, 0.36, 0.45, 0.58, 0.65, 0.76, 0.88, 0.95, 1.05, 1.18, 1.25, 1.30,
	1.48, 1.54, 1.64, 1.78, 1.85, 1.95, 2.08, 2.17, 2.34, 2.45, 2.65
]

var _last: Dictionary[WorldMapStaging.Run, float] = {}
var _heard: Dictionary[AudioStream, bool] = {}
var _steps: Array[AudioStream] = []
var _paused: bool = false
var _wind: AudioStreamPlayer
var _neigh: AudioStreamPlayer
var _wheels: AudioStreamPlayer
var _water: AudioStreamPlayer
var _fire: AudioStreamPlayer
var _chant: AudioStreamPlayer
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
	_heard.clear()
	if _paused:
		# A page advanced under a menu must not sound its missed cue on resume.
		for run: WorldMapStaging.Run in stage.takes():
			_last[run] = run.elapsed
		return
	var quiet: float = 0.0
	var charge: WorldMapStaging.Run
	var cart: WorldMapStaging.Run
	var rising: WorldMapStaging.Run
	var burning: WorldMapStaging.Run
	var chanting := false
	for run: WorldMapStaging.Run in stage.takes():
		if run.elapsed < 0.0:
			continue
		if run.act == &"charge" and run.index == 0 and run.progress() < 1.0:
			charge = run
		elif run.act in [&"cart_in", &"cart_out", &"shove_barrow"] and run.progress() < 1.0:
			cart = run
		elif run.act == &"burn_mantle" and run.progress() < 1.0:
			burning = run
		elif run.act == &"offer_leaf":
			chanting = true
		elif run.act == &"surface" and run.progress() < 1.0:
			rising = run
		elif run.act == &"warn":
			quiet = smoothstep(0.75, 1.0, run.progress())
		elif run.act == &"pause_decree":
			quiet = smoothstep(0.0, 0.20, run.progress()) - smoothstep(Decree.TURN, 1.0, run.progress())
			if quiet > 0.0:
				_ensure_hush()
		elif run.act == &"snatch":
			quiet = 1.0 - smoothstep(0.44, 1.0, run.progress())
		var last: float = _last.get(run, -1.0)
		if last < run.elapsed and run.progress() < 1.0:
			_action(stage, run)
		_last[run] = run.elapsed
	if _hush != null:
		_hush.volume_db = -16.0 * quiet
	# Use only a splash from the looping stream, cut short on a page turn.
	if is_instance_valid(_water):
		if rising == null or rising.elapsed >= Surface.LAND:
			_water.stop()
			_water.queue_free()
			_water = null
		else:
			_water.volume_db = -11.0 - 33.0 * smoothstep(Surface.BREAK + 0.24, Surface.LAND, rising.elapsed)
	# Hold the voices through the retreat. Cut on the first look up,
	# including when the player turns the page during the offering.
	if is_instance_valid(_chant) and not chanting:
		_chant.stop()
		_chant.queue_free()
		_chant = null
	# Burn out with the last fold. Leave a beat of silence under the falling ash.
	if is_instance_valid(_fire):
		if burning == null or burning.elapsed >= Mantle.ASH:
			_fire.stop()
			_fire.queue_free()
			_fire = null
		else:
			_fire.volume_db = -17.0 - 14.0 * (1.0 - smoothstep(Mantle.IGNITE, 1.3, burning.elapsed)) - 39.0 * smoothstep(3.3, Mantle.ASH, burning.elapsed)
	if is_instance_valid(_wheels):
		if cart == null or (cart.act == &"cart_in" and cart.elapsed >= Cart.STOP) or (cart.act == &"shove_barrow" and cart.elapsed >= Barrow.STOP):
			_wheels.stop()
			_wheels.queue_free()
			_wheels = null
		elif cart.act == &"shove_barrow":
			_wheels.volume_db = -16.0 - 35.0 * smoothstep(Barrow.STOP - 0.31, Barrow.STOP, cart.elapsed)
		elif cart.act == &"cart_in":
			_wheels.volume_db = -9.0 - 19.0 * (1.0 - smoothstep(0.0, 2.2, cart.elapsed)) - 40.0 * smoothstep(3.0, Cart.STOP, cart.elapsed)
		else:
			_wheels.volume_db = -9.0 - 15.0 * (1.0 - smoothstep(0.12, 0.65, cart.elapsed)) - 31.0 * smoothstep(cart.seconds * 0.4, cart.seconds, cart.elapsed)
	# Take just the opening whinny and tack. Fade before the cart passes,
	# and cut the recording immediately if a press ends the charge.
	if is_instance_valid(_neigh):
		if charge == null or charge.elapsed >= 2.74:
			_neigh.stop()
			_neigh.queue_free()
			_neigh = null
		else:
			_neigh.volume_db = -10.0 - 34.0 * smoothstep(2.04, 2.74, charge.elapsed)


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
		&"charge":
			if run.index == 0:
				_gallop(run)
		&"cart_in", &"cart_out":
			# Start beyond the whinny. Stop moving before the cloth stirs.
			if _due(run, 0.18):
				_wheels = _play(HORSE, 1.0, -26.0, 1.82)
			if run.act == &"cart_in" and _due(run, Cart.COUGH):
				_play(SILK, 0.79, -12.0)
		&"surface":
			if _due(run, Surface.SPLASH):
				_water = _play(WATER, 0.89, -11.0)
			if _due(run, Surface.LAND):
				_play(THUD, 0.94, -15.0)
		&"wheel_round":
			if not run.guards.is_empty() and _due(run, Unmask.TURN):
				_play(SILK, 0.89, -14.0)
		&"press_in":
			if run.guards.is_empty():
				return
			if _due(run, Unmask.LUNGE):
				_play(DIVE, 1.03, -10.0)
			if _due(run, Unmask.LAND):
				_play(THUD, 0.91, -7.0)
			if run.guards.size() > 1 and _due(run, Unmask.LAND + Unmask.STAGGER):
				_play(THUD, 1.12, -14.0)
		&"press_list":
			if _due(run, Names.DRAW):
				_play(BRUSH, 0.89, -13.0)
			if _due(run, Names.PRESS):
				_play(THOCK, 1.48, -13.0)
				_play(CLANG, 1.74, -25.0)
		&"turn_list":
			if _due(run, Names.FLIP):
				_play(SILK, 1.43, -15.0)
			if run.action.place != SceneCue.PLAYER and _due(run, Names.PUSH):
				_play(BRUSH, 1.21, -17.0)
		&"guide_wrist":
			if _due(run, Lesson.GRIP):
				_play(SILK, 1.25, -21.0)
			if _due(run, Lesson.PRESS):
				_play(SLICE, 0.85, -23.0)
		&"rest_shield":
			if _due(run, Lesson.REST):
				_play(THOCK, 0.79, -11.0)
				_play(CLANG, 0.87, -24.0)
			if _due(run, Lesson.THRUST):
				_play(SLICE, 1.19, -16.0)
		&"bar_road":
			if _due(run, Barrow.BAR - 0.15):
				_play(SLICE, 0.78, -13.0)
		&"shove_barrow":
			if _due(run, Barrow.PUSH):
				_wheels = _play(HORSE, 1.21, -16.0, 2.1)
			if _due(run, Barrow.STOP):
				_play(THOCK, 0.83, -13.0)
			if _due(run, Barrow.DRAW):
				_play(DRAW, 0.94, -8.0)
		&"spring_out":
			var delay := Barrow.STAGGER * run.index
			if _due(run, Barrow.LEAP + delay):
				_play(SILK, 0.91 + 0.15 * run.index, -14.0)
			if _due(run, Barrow.LAND + delay):
				_play(STONE, 0.88 + 0.11 * run.index, -7.0)
		&"lay_sword":
			if _due(run, Surrender.LIFT * run.seconds):
				_play(SILK, 0.81, -18.0)
			if _due(run, Surrender.LAND * run.seconds):
				_play(THOCK, 1.18, -9.0)
		&"escort_out":
			if _due(run, Surrender.GRIP * run.seconds):
				_play(SILK, 0.85, -14.0)
			for step: int in 5:
				if _due(run, Surrender.MARCH * run.seconds + step * 0.37):
					_play(SOFT, 0.8 + 0.08 * (step % 2), -8.0 - 2.0 * step)
		&"cloak_out":
			if _due(run, 0.18 * run.seconds):
				_play(SILK, 0.66, -10.0)
		&"unpack_book":
			if _due(run, Procession.UNWRAP * run.seconds):
				_play(SILK, 0.83, -16.0)
			if _due(run, Procession.TURN * run.seconds):
				_play(BRUSH, 1.12, -17.0)
		&"chant":
			if _due(run, Procession.FLIP * run.seconds):
				_play(BRUSH, 1.15, -18.0)
			for beat: int in 5:
				if _due(run, (Procession.LAST_KNOCK - beat * 0.21) * run.seconds):
					_play(CLAPPER, 0.42, -18.0)
		&"part_gate":
			if _due(run, Procession.HINGE * run.seconds):
				_play(WOOD, 0.54, -8.0)
				_play(BRUSH, 0.55, -24.0)
		&"file_out":
			for crossing: float in Procession.CROSS:
				if _due(run, crossing * run.seconds):
					_play(STONE, 1.19 - 0.48 * crossing, -15.0)
		&"open_ranks":
			if _due(run, 0.12 * run.seconds):
				_play(SILK, 0.67, -19.0)
			for step: int in 6:
				if _due(run, lerpf(Ranks.ADVANCE, Ranks.ARRIVE, (step + 1) / 6.0) * run.seconds):
					_play(STONE, 0.86 + 0.11 * (step % 2), -16.0)
			if _due(run, (Ranks.KNEEL - 0.04) * run.seconds):
				_play(SOFT, 0.67, -10.0)
		&"dismiss_ranks":
			for beat: int in 13:
				var at := lerpf(Ranks.DEPART, Ranks.LAST - 0.07, beat / 12.0)
				if _due(run, at * run.seconds):
					_play(STONE if beat % 3 else SOFT, 0.78 + 0.12 * (beat % 4), -11.0 - at * 13.0)
		&"grip_hilt":
			if _due(run, Ambush.GRIP):
				_play(SILK, 0.82, -18.0)
		&"surround":
			if _due(run, Ambush.DRAW + Ambush.STAGGER * run.index):
				_play(DRAW, 0.90 + 0.11 * run.index, -12.0 - 2.0 * run.index)
			if run.index == 0 and _due(run, Ambush.PLANT):
				_play(THUD, 0.91, -11.0)
		&"dragon_sweep":
			if _due(run, Dragons.RISE * run.seconds):
				_play(SILK, 0.58, -15.0)
			if bool(SceneStage.look_of("dragon_sweep", run.action.look)["watch"]):
				return
			if _due(run, Dragons.DIVE * run.seconds):
				_play(DIVE, 0.76, -5.5)
			if _due(run, Dragons.HIT * run.seconds):
				_play(CRACK, 0.78, -6.0)
				_play(IMPACT, 0.81, -5.0)
			if _due(run, Dragons.LAND * run.seconds):
				_play(THOCK, 1.28, -18.0)
		&"drop_bundle":
			if _due(run, Firewood.DROP):
				_play(THUD, 0.86, -8.5)
				_play(WOOD, 0.77, -10.0)
			if _due(run, Firewood.DROP + 0.15):
				_play(THOCK, 1.18, -16.0)
		&"whittle":
			if _due(run, Firewood.SHAVE) or _due(run, Firewood.SHAVE_AGAIN):
				_play(SCRAPE, 1.21 if run.elapsed < 1.0 else 1.04, -19.0)
		&"lift_arm":
			if _due(run, Firewood.SINK):
				_play(SILK, 0.73, -22.0)
		&"rise_at_altar":
			if _due(run, Audience.STAND):
				_play(SILK, 0.76, -20.0)
		&"press_armrest":
			if _due(run, Audience.TOUCH):
				_play(WOOD, 0.70, -9.0)
		&"lift_wineskin":
			if _due(run, Wineskin.FOOT):
				_play(STONE, 0.92, -12.0)
			if _due(run, Wineskin.FREE):
				_play(SILK, 1.17, -15.0)
				_play(BRUSH, 0.62, -21.0)
		&"cross_sill":
			if _due(run, Reunion.STEP * run.seconds):
				_play(WOOD, 0.71, -12.0)
		&"still_brush":
			if _due(run, Reunion.STROKE * run.seconds):
				_play(BRUSH, 1.21, -17.0)
		&"approach_desk":
			for step: int in range(2, Reunion.STEPS + 1, 2):
				if _due(run, lerpf(Reunion.START, Reunion.STOP, float(step) / Reunion.STEPS) * run.seconds):
					_play(WOOD, 0.82 + 0.044 * (step % 4), -19.0)
		&"offer_leaf":
			if not _last.has(run) and run.elapsed < CHANT.get_length():
				_chant = _play(CHANT, 1.0, -15.0, run.elapsed)
			if _due(run, Sutra.SET_DOWN):
				_play(BRUSH, 0.84, -11.0)
			if _due(run, Sutra.STEP):
				_play(SOFT, 0.89, -14.0)
		&"lower_beads":
			if _due(run, Sutra.STILL - 0.22) or _due(run, Sutra.STILL):
				_play(CLAPPER, 1.29, -21.0)
		&"escort_kin", &"return_together":
			for foot: int in 3:
				if _due(run, (0.21 + 0.24 * foot) * run.seconds):
					_play(WOOD, 0.73 + foot * 0.053, -18.0 - (foot * 2.5 if run.act == &"return_together" else 0.0))
		&"grip_token":
			if _due(run, 0.43 * run.seconds):
				_play(SILK, 0.92, -18.0)
		&"shelter_kin":
			if _due(run, Kin.STEP * run.seconds):
				_play(WOOD, 0.81, -11.0)
		&"set_staff":
			if _due(run, Petition.DOWN * run.seconds):
				_play(THOCK, 0.82, -11.0)
				_play(CLANG, 0.87, -22.0)
		&"close_journal":
			if _due(run, 0.22 * run.seconds):
				_play(BRUSH, 0.78, -15.0)
		&"show_key":
			if _due(run, 0.40 * run.seconds):
				_play(CLANG, 1.71, -20.0)
		&"dim_ice":
			if _due(run, 0.15 * run.seconds):
				_play(CRACK, 0.48, -20.0)
		&"wheel_blade":
			if _due(run, 0.54 * run.seconds):
				_play(DRAW, 1.17, -9.0)
		&"muster_guard":
			if _due(run, Decree.HEEL * run.seconds):
				_play(STONE, 0.78, -12.0)
		&"unroll_decree":
			if _due(run, Decree.OPEN * run.seconds):
				_play(SILK, 0.79, -12.0)
		&"close_decree":
			if _due(run, Decree.CLOSE * run.seconds):
				_play(CLAPPER, 0.93, -22.0)
		&"ward_flame":
			if _due(run, Mantle.OPEN):
				_play(SILK, 0.85, -9.0)
			if _due(run, Mantle.HIT):
				_play(THUD, 0.76, -10.0)
				_play(SILK, 0.54, -10.0)
		&"burn_mantle":
			# A late frame can join a sustained sound partway through.
			if _last.get(run, -1.0) < Mantle.IGNITE and run.elapsed >= Mantle.IGNITE and run.elapsed < Mantle.ASH:
				_fire = _play(FIRE, 0.86, -31.0, (run.elapsed - Mantle.IGNITE) * 0.86)
		&"stay_block":
			if _due(run, Bench.BLOCK_LIFT * run.seconds):
				_play(SILK, 1.18, -20.0)
			if _due(run, Bench.BLOCK_REST * run.seconds):
				_play(THOCK, 1.28, -23.0)
		&"seal_letter":
			if _due(run, Bench.WRITE * run.seconds):
				_play(BRUSH, 0.86, -19.0)
			if _due(run, Bench.FOLD * run.seconds):
				_play(SILK, 1.28, -16.0)
			if _due(run, Bench.STAMP * run.seconds):
				_play(SEAL, 0.92, -5.0)
				_play(THUD, 1.21, -14.0)
		&"unroll":
			for start: float in [Papers.FIRST, Papers.SECOND]:
				if _due(run, start):
					_play(SILK, 0.83 if start == Papers.FIRST else 1.07, -13.0)
				if _due(run, start + Papers.ROLL):
					_play(THOCK, 1.42, -21.0)
		&"fumble":
			_drop(run)
		&"pierce":
			var hit: float = VoxelSceneMotion.PIERCE_HIT * run.seconds
			if _due(run, hit - 0.26):
				_play(SILK, 1.20, -18.0)
			if _due(run, hit):
				_play(SLICE, 1.04, -7.0)
				_play(THUD, 0.89, -7.0)
		&"channel":
			if _due(run, VoxelSceneMotion.CHANNEL_STEAM * run.seconds):
				_play(SILK, 0.78, -21.0)
		&"brandish":
			if _due(run, 0.75):
				_play(CLANG, 1.34, -21.0)
		&"leap_out":
			if _due(run, Escape.LIFT_OFF * run.seconds):
				_play(THUD, 1.16, -10.0)
				_play(DIVE, 1.33, -13.0)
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


func _drop(run: WorldMapStaging.Run) -> void:
	if run.action == null or run.action.look.is_empty():
		return
	var hit: float = Drops.HIT * run.seconds
	if run.action.look == &"bowl":
		if _due(run, hit):
			_play(CRACK, 0.90, -6.0)
			_play(CLANG, 1.16, -14.0)
		# Small chips hit first. The last rim piece rings once.
		if _due(run, hit + 0.18 * run.seconds):
			_play(CRACK, 1.22, -16.0)
		if _due(run, hit + 0.30 * run.seconds):
			_play(CLANG, 1.57, -23.0)
		return
	var metal: bool = run.action.look == &"ladle"
	if _due(run, hit):
		_play(THOCK, 1.44 if metal else 0.90, -12.0 if metal else -7.0)
		if metal:
			_play(CLANG, 0.69, -14.0)
	if _due(run, (Drops.HIT + 0.20) * run.seconds):
		_play(CLANG if metal else THOCK, 0.81 if metal else 1.08, -18.0 if metal else -14.0)
	if _due(run, (Drops.HIT + 0.30) * run.seconds):
		_play(THOCK, 1.52 if metal else 1.20, -22.0)


func _gallop(run: WorldMapStaging.Run) -> void:
	if _due(run, 0.49):
		_neigh = _play(HORSE, 1.05, -10.0)
	# On a slow frame only the latest hoof lands, even with all six horses in shot.
	var n := HOOVES.bsearch(run.elapsed, false) - 1
	if n < 0 or not _due(run, HOOVES[n]):
		return
	var close := smoothstep(0.28, 1.30, HOOVES[n]) - smoothstep(2.0, 2.65, HOOVES[n])
	var db := -20.0 + 10.0 * close
	if n % 3 == 0:
		_play(THUD, 1.15 + 0.07 * (n % 5), db)
	else:
		_play(THOCK, 0.89 + 0.14 * (n % 5), db - 1.7 * (n % 3))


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


func _play(stream: AudioStream, pitch: float, db: float, from: float = 0.0) -> AudioStreamPlayer:
	# A group drawing on the same frame makes one sound.
	if _heard.has(stream):
		return null
	_heard[stream] = true
	var voice := AudioStreamPlayer.new()
	voice.bus = AudioBuses.EFFECTS
	voice.stream = stream
	voice.pitch_scale = pitch
	voice.volume_db = db
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play(from)
	return voice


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
	_ensure_hush()


func _ensure_hush() -> void:
	if _hush != null:
		return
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
	_neigh = null
	_wheels = null
	_water = null
	_fire = null
	_chant = null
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
