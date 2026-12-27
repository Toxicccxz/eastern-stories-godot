extends RefCounted

## Sound reads the same run objects as the figures. Step their clock directly to cover a
## paused menu, a slow frame, a skipped page and two actors sharing one pursuit.

class Stage extends WorldMapStaging:
	var live: bool = true
	var stopped: bool = false
	var effect: bool = false

	func scene_live() -> bool:
		return live

	func paused() -> bool:
		return stopped

	func weapon_of(_id: StringName) -> String:
		return "sword"

	func has_fx() -> bool:
		return effect

	func page(act: StringName, seconds: float) -> WorldMapStaging.Run:
		var run := WorldMapStaging.Run.new()
		run.act = act
		run.seconds = seconds
		_takes.assign([run])
		return run


var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var sound := VoxelSceneSound.new()
	tree.root.add_child(sound)
	var stage := Stage.new(null)
	var bus: int = AudioServer.get_bus_index(AudioBuses.AMBIENCE)
	var slots: int = AudioServer.get_bus_effect_count(bus)
	var volume: float = AudioServer.get_bus_volume_db(bus)
	var carry := stage.page(&"carry", 0.96)
	sound.sync(stage)
	var wind := sound.get_child(0) as AudioStreamPlayer
	_check(wind.bus == AudioBuses.AMBIENCE and (wind.stream as AudioStreamOggVorbis).loop, "the wind loops on Ambience")
	carry.elapsed = 0.51
	sound.sync(stage)
	sound.sync(stage)
	_check(_voices(sound, VoxelSceneSound.CHIME) == 1, "one hint of the bell when lifted")
	var warn := stage.page(&"warn", 4.0)
	warn.elapsed = 3.95
	sound.sync(stage)
	_check(AudioServer.get_bus_effect_count(bus) == slots + 1 and sound._hush.volume_db < -12.0, "the warning quiets the wind")
	_check(is_equal_approx(AudioServer.get_bus_volume_db(bus), volume), "a hush never changes the volume setting")
	var snatch := stage.page(&"snatch", 1.86)
	snatch.elapsed = 0.17
	sound.sync(stage)
	_check(_voices(sound, VoxelSceneSound.DIVE) == 1, "the rush precedes contact")
	stage.stopped = true
	sound.sync(stage)
	_check(wind.stream_paused, "a menu pauses the wind too")
	stage.stopped = false
	snatch.elapsed = 0.58
	sound.sync(stage)
	sound.sync(stage)
	_check(not wind.stream_paused and _voices(sound, VoxelSceneSound.IMPACT) == 1 and _voices(sound, VoxelSceneSound.CHIME) == 2, "one impact and a second ring on contact")
	snatch.elapsed = snatch.seconds
	sound.sync(stage)
	_check(_voices(sound, VoxelSceneSound.SILK) == 0 and _voices(sound, VoxelSceneSound.THUD) == 0, "advancing to the end skips the remaining sounds")
	_check(is_zero_approx(sound._hush.volume_db), "wind returns even if the player skipped")
	var pursuit := stage.page(&"chase", 2.7)
	var second := WorldMapStaging.Run.new()
	second.act = pursuit.act
	second.seconds = pursuit.seconds
	second.index = 1
	stage.takes().append(second)
	for t: float in [0.08, 0.55]:
		pursuit.elapsed = t
		second.elapsed = t
		sound.sync(stage)
	_check(_voices(sound, VoxelSceneSound.DRAW) == 1 and _voices(sound, sound._steps[0]) == 1, "the pursuit plays one pair of interleaved strides")
	var strike := stage.page(&"thrust", 1.24)
	strike.elapsed = -1.0
	sound.sync(stage)
	_check(_voices(sound, VoxelSceneSound.SLICE) == 0, "no thrust on the way to the target")
	strike.elapsed = 0.52 * strike.seconds
	sound.sync(stage)
	_check(_voices(sound, VoxelSceneSound.SLICE) == 1 and _voices(sound, VoxelSceneSound.IMPACT) == 2, "the thrust sounds at the strike, without replaying its windup")
	stage.effect = true
	var finale := stage.page(&"thrust", 1.24)
	finale.elapsed = 0.52 * finale.seconds
	sound.sync(stage)
	_check(_voices(sound, VoxelSceneSound.SLICE) == 2 and _voices(sound, VoxelSceneSound.IMPACT) == 2, "a simultaneous story effect takes the place of the thud")
	stage.effect = false
	var draw := stage.page(&"draw", 0.48)
	var drawing := WorldMapStaging.Run.new()
	drawing.act = draw.act
	drawing.seconds = draw.seconds
	draw.elapsed = 0.08
	drawing.elapsed = draw.elapsed
	stage.takes().append(drawing)
	sound.sync(stage)
	_check(_voices(sound, VoxelSceneSound.DRAW) == 2, "two more swords drawing together add one sound")
	var toss := stage.page(&"toss", 1.44)
	toss.elapsed = 0.31
	sound.sync(stage)
	_check(_voices(sound, VoxelSceneSound.SILK) == 1, "a quiet rustle at the release")
	for voice: AudioStreamPlayer in sound.get_children():
		if voice != wind:
			_check(voice.bus == AudioBuses.EFFECTS, "each action respects the Effects setting")
	stage.live = false
	sound.sync(stage)
	_check(not wind.playing and AudioServer.get_bus_effect_count(bus) == slots, "a cut stops the wind and removes its gain")
	await tree.process_frame
	_check(sound.get_child_count() == 0, "all voices released at the end")
	stage.live = true
	stage.page(&"carry", 0.96)
	sound.sync(stage)
	sound.free()
	_check(AudioServer.get_bus_effect_count(bus) == slots, "leaving the map mid-scene also releases the gain")
	return {"assertions": _count, "failures": _failures}


func _voices(sound: VoxelSceneSound, stream: AudioStream) -> int:
	var total: int = 0
	for player: AudioStreamPlayer in sound.get_children():
		if player.stream == stream:
			total += 1
	return total


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append(message)
