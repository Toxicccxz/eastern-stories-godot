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
	_check_drops(stage, sound)
	_check_strike_and_escape(stage, sound)
	_check_horses(stage, sound)
	_check_props(stage, sound)
	_check_road_and_gate(stage, sound)
	_check_witnesses(stage, sound)
	_check_offerings(stage, sound)
	_check_reunion(stage, sound)
	_check_gestures(stage, sound)
	_check_ranks(stage, sound)
	_check_finale(stage, sound)
	for voice: AudioStreamPlayer in sound.get_children():
		if voice != wind:
			_check(voice.bus == AudioBuses.EFFECTS, "each action respects the Effects setting")
	stage.live = false
	sound.sync(stage)
	_check(not wind.playing and AudioServer.get_bus_effect_count(bus) == slots, "a cut stops the wind and removes its gain")
	await tree.process_frame
	_check(sound.get_child_count() == 0, "all voices released at the end")
	stage.live = true
	var unroll := stage.page(&"unroll_decree", 1.5)
	unroll.elapsed = 0.41
	sound.sync(stage)
	_check(sound._heard.has(VoxelSceneSound.SILK), "the decree opens with one rustle")
	var pause := stage.page(&"pause_decree", 3.0)
	pause.elapsed = 1.15
	sound.sync(stage)
	_check(sound._wind == null and sound._hush != null and sound._hush.volume_db < -12.0, "the reader falters without starting a second wind")
	stage.page(&"read_decree", 2.1)
	sound.sync(stage)
	_check(sound._hush != null and is_zero_approx(sound._hush.volume_db), "a press restores ambience on the next line")
	sound.stop()
	_check(AudioServer.get_bus_effect_count(bus) == slots, "cutting the decree releases its gain")
	stage.page(&"carry", 0.96)
	sound.sync(stage)
	sound.free()
	_check(AudioServer.get_bus_effect_count(bus) == slots, "leaving the map mid-scene also releases the gain")
	return {"assertions": _count, "failures": _failures}


func _check_drops(stage: Stage, sound: VoxelSceneSound) -> void:
	for kind: StringName in [&"bowl", &"ladle", &"pestle"]:
		var run := stage.page(&"fumble", 1.8)
		run.action = SceneCue.Action.new()
		run.action.look = kind
		run.elapsed = 0.88
		sound.sync(stage)
		_check(sound._heard.is_empty(), "%s silent before contact" % kind)
		run.elapsed = 0.90
		sound.sync(stage)
		var strike: AudioStream = VoxelSceneSound.CRACK if kind == &"bowl" else VoxelSceneSound.THOCK
		var bounce: AudioStream = VoxelSceneSound.CLANG if kind == &"ladle" else strike
		var volume := (sound.get_child(-1) as AudioStreamPlayer).volume_db
		_check(sound._heard.has(strike) and sound._heard.has(VoxelSceneSound.CLANG) == (kind != &"pestle"), "%s has its own impact" % kind)
		run.elapsed = 1.27
		sound.sync(stage)
		_check(sound._heard.has(bounce) and (sound.get_child(-1) as AudioStreamPlayer).volume_db < volume, "%s has a lighter second landing" % kind)
		run.elapsed = run.seconds
		sound.sync(stage)
		_check(sound._heard.is_empty(), "skip the last tap of the %s" % kind)


func _check_strike_and_escape(stage: Stage, sound: VoxelSceneSound) -> void:
	var blade := stage.page(&"pierce", 3.28)
	blade.elapsed = 0.96
	sound.sync(stage)
	_check(sound._heard.size() == 1 and sound._heard.has(VoxelSceneSound.SILK), "only a sleeve before the blade enters")
	blade.elapsed = 0.37 * blade.seconds
	sound.sync(stage)
	_check(sound._heard.has(VoxelSceneSound.SLICE) and sound._heard.has(VoxelSceneSound.THUD), "edge and weight coincide on contact")
	sound.sync(stage)
	_check(sound._heard.is_empty(), "holding on the wound never repeats the blow")
	var steam := stage.page(&"channel", 5.0)
	steam.elapsed = 3.0
	sound.sync(stage)
	_check(sound._heard.size() == 1 and sound._heard.has(VoxelSceneSound.SILK), "one breath of steam")
	var held := stage.page(&"brandish", 1.6)
	held.elapsed = 0.75
	sound.sync(stage)
	_check(sound._heard.size() == 1 and sound._heard.has(VoxelSceneSound.CLANG), "a glint of metal")
	var leap := stage.page(&"leap_out", 2.0)
	leap.elapsed = 0.42
	sound.sync(stage)
	_check(sound._heard.has(VoxelSceneSound.THUD) and sound._heard.has(VoxelSceneSound.DIVE), "push and rush together at lift-off")


func _check_horses(stage: Stage, sound: VoxelSceneSound) -> void:
	var run := stage.page(&"charge", 2.8)
	run.index = 1
	run.elapsed = 0.28
	sound.sync(stage)
	_check(sound._heard.is_empty(), "the second rider has no separate track")
	run = stage.page(&"charge", 2.8)
	run.elapsed = 0.28
	sound.sync(stage)
	var far := (sound.get_child(-1) as AudioStreamPlayer).volume_db
	_check(sound._heard.has(VoxelSceneSound.THUD), "first hoof in the distance")
	stage.stopped = true
	run.elapsed = 0.36
	sound.sync(stage)
	stage.stopped = false
	sound.sync(stage)
	_check(sound._heard.is_empty(), "no belated hoof on resuming")
	run.elapsed = 0.50
	sound.sync(stage)
	var horse := sound._neigh
	_check(horse != null and _voices(sound, VoxelSceneSound.HORSE) == 1, "one whinny for the group")
	stage.stopped = true
	sound.sync(stage)
	_check(horse != null and horse.stream_paused, "pausing freezes the horse with its stride")
	stage.stopped = false
	run.elapsed = 1.30
	sound.sync(stage)
	var near := (sound.get_child(-1) as AudioStreamPlayer).volume_db
	_check(near > far and sound._heard.size() == 1 and sound._heard.has(VoxelSceneSound.THOCK), "just the latest hoof after a slow frame")
	run.elapsed = 2.65
	sound.sync(stage)
	_check(sound._heard.has(VoxelSceneSound.THOCK) and (sound.get_child(-1) as AudioStreamPlayer).volume_db < near, "last hoof as the riders pull up")
	_check(horse != null and horse.volume_db < -30.0, "the horse recedes as the riders halt")
	stage.page(&"face", 0.32)
	sound.sync(stage)
	_check(sound._neigh == null and horse != null and not horse.playing, "advancing one line cuts the recording before the cart passes")


func _check_props(stage: Stage, sound: VoxelSceneSound) -> void:
	var cart := stage.page(&"cart_in", 5.6)
	cart.elapsed = 0.2
	sound.sync(stage)
	var wheels := sound._wheels
	_check(is_instance_valid(wheels) and wheels.playing, "the cart rolls in")
	cart.elapsed = 4.2
	sound.sync(stage)
	_check(wheels != null and not wheels.playing and sound._heard.has(VoxelSceneSound.SILK), "the wheels fall silent before the cloth stirs")
	cart = stage.page(&"cart_out", 4.2)
	cart.elapsed = 0.21
	sound.sync(stage)
	wheels = sound._wheels
	var block := stage.page(&"stay_block", 3.9)
	block.elapsed = 1.8
	sound.sync(stage)
	_check(wheels != null and not wheels.playing and sound._heard.is_empty(), "a cut stops the cart and the raised block never strikes")
	block.elapsed = 0.86 * block.seconds
	sound.sync(stage)
	_check(sound._heard.size() == 1 and sound._heard.has(VoxelSceneSound.THOCK), "only wood settling on the desk")
	var letter := stage.page(&"seal_letter", 4.8)
	letter.elapsed = 0.82 * letter.seconds
	sound.sync(stage)
	_check(sound._heard.has(VoxelSceneSound.SEAL) and sound._heard.has(VoxelSceneSound.THUD), "the impression and the blow coincide")
	sound.sync(stage)
	_check(sound._heard.is_empty(), "a held seal cannot strike twice")
	var papers := stage.page(&"unroll", 5.8)
	for t: float in [1.24, 2.78]:
		papers.elapsed = t
		sound.sync(stage)
		_check(sound._heard.size() == 1 and sound._heard.has(VoxelSceneSound.SILK), "only one scroll moves at a time")


func _check_witnesses(stage: Stage, sound: VoxelSceneSound) -> void:
	var rise := stage.page(&"surface", 4.0)
	rise.elapsed = VoxelSceneSound.Surface.SPLASH
	sound.sync(stage)
	var water := sound._water
	_check(water != null and rise.elapsed < VoxelSceneSound.Surface.BREAK, "the pool sounds before the head breaks the surface")
	var order := stage.page(&"give_order", 1.5)
	order.elapsed = 0.36
	sound.sync(stage)
	_check(sound._water == null and water != null and not water.playing and sound._heard.is_empty(), "a skipped entrance leaves no loop or landing sound")
	for count: int in 3:
		var rush := stage.page(&"press_in", 10.4)
		for i: int in count:
			rush.guards.append(StringName("guard%d" % i))
		rush.elapsed = VoxelSceneSound.Unmask.LAND
		sound.sync(stage)
		_check(sound._heard.has(VoxelSceneSound.THUD) == (count > 0), "only a living guard lands")
		rush.elapsed += VoxelSceneSound.Unmask.STAGGER
		sound.sync(stage)
		_check(sound._heard.has(VoxelSceneSound.THUD) == (count == 2), "a second footfall needs two guards")
	var sheet := stage.page(&"press_list", 4.0)
	sheet.elapsed = VoxelSceneSound.Names.PRESS
	sound.sync(stage)
	_check(sound._heard.has(VoxelSceneSound.THOCK), "the cup settles over the folded sheet")
	for target: StringName in [SceneCue.PLAYER, &"native.npc.annie_yard"]:
		var turn := stage.page(&"turn_list", 2.8)
		turn.action = SceneCue.Action.new()
		turn.action.place = target
		turn.elapsed = VoxelSceneSound.Names.PUSH
		sound.sync(stage)
		_check(sound._heard.has(VoxelSceneSound.BRUSH) == (target != SceneCue.PLAYER), "paper slides only when passed across the table")
	var shield := stage.page(&"rest_shield", 3.52)
	shield.elapsed = VoxelSceneSound.Lesson.REST
	sound.sync(stage)
	_check(sound._heard.has(VoxelSceneSound.CLANG) and not sound._heard.has(VoxelSceneSound.SLICE), "the shield rests first")
	shield.elapsed = VoxelSceneSound.Lesson.THRUST
	sound.sync(stage)
	_check(sound._heard.has(VoxelSceneSound.SLICE) and not sound._heard.has(VoxelSceneSound.CLANG), "then the bamboo sword moves")


func _check_road_and_gate(stage: Stage, sound: VoxelSceneSound) -> void:
	var push := stage.page(&"shove_barrow", 3.1)
	push.elapsed = VoxelSceneSound.Barrow.PUSH
	sound.sync(stage)
	_check(sound._wheels != null and not sound._heard.has(VoxelSceneSound.DRAW), "the wheel moves before the blade")
	push.elapsed = push.seconds
	sound.sync(stage)
	_check(sound._wheels == null and sound._heard.is_empty(), "one press stops the wheel and skips the draw")
	var leap := stage.page(&"spring_out", 2.7)
	leap.index = 1
	leap.elapsed = VoxelSceneSound.Barrow.LAND
	sound.sync(stage)
	_check(sound._heard.is_empty(), "the second man does not land with the first")
	leap.elapsed += VoxelSceneSound.Barrow.STAGGER
	sound.sync(stage)
	_check(sound._heard.has(VoxelSceneSound.STONE), "his own landing")
	var lay := stage.page(&"lay_sword", 3.5)
	lay.elapsed = VoxelSceneSound.Surrender.LAND * lay.seconds
	sound.sync(stage)
	_check(sound._heard.size() == 1 and sound._heard.has(VoxelSceneSound.THOCK), "just the weight of the scabbard")
	sound.sync(stage)
	_check(sound._heard.is_empty(), "the desk stays quiet")
	var book := stage.page(&"chant", 7.8)
	book.elapsed = VoxelSceneSound.Procession.LAST_KNOCK * book.seconds
	sound.sync(stage)
	_check(sound._heard.has(VoxelSceneSound.CLAPPER), "the last knock from behind the gate")
	var gate := stage.page(&"part_gate", 2.0)
	gate.elapsed = 0.45
	sound.sync(stage)
	_check(sound._heard.is_empty(), "a breath of silence before the gate answers")
	gate.elapsed = VoxelSceneSound.Procession.HINGE * gate.seconds
	sound.sync(stage)
	_check(sound._heard.has(VoxelSceneSound.WOOD) and not sound._heard.has(VoxelSceneSound.CLAPPER), "the door opens without another knock")


func _check_gestures(stage: Stage, sound: VoxelSceneSound) -> void:
	var at: Dictionary[StringName, float] = {
		&"close_journal": 0.22, &"show_key": 0.40, &"dim_ice": 0.15, &"wheel_blade": 0.54,
		&"grip_token": 0.43, &"shelter_kin": VoxelSceneSound.Kin.STEP, &"set_staff": VoxelSceneSound.Petition.DOWN,
	}
	for word: StringName in at:
		var run := stage.page(word, 2.0)
		sound.sync(stage)
		_check(sound._heard.is_empty(), "%s waits for the gesture" % word)
		run.elapsed = at[word] * run.seconds
		sound.sync(stage)
		_check(not sound._heard.is_empty(), "%s accents the gesture" % word)
		sound.sync(stage)
		_check(sound._heard.is_empty(), "%s never rings twice on a held frame" % word)
		var skipped := stage.page(word, 2.0)
		skipped.elapsed = skipped.seconds
		sound.sync(stage)
		_check(sound._heard.is_empty(), "%s skips quietly" % word)
	for word: StringName in [&"answer_watch", &"open_eyes", &"prostrate"]:
		var silence := stage.page(word, 2.0)
		silence.elapsed = 1.8
		sound.sync(stage)
		_check(sound._heard.is_empty(), "%s leaves the pause quiet" % word)


func _check_reunion(stage: Stage, sound: VoxelSceneSound) -> void:
	var step := stage.page(&"cross_sill", 4.6)
	step.elapsed = step.seconds * 0.4
	sound.sync(stage)
	_check(sound._heard.is_empty(), "no footfall during the hesitation")
	step.elapsed = step.seconds * VoxelSceneSound.Reunion.STEP
	sound.sync(stage)
	_check(sound._heard.has(VoxelSceneSound.WOOD), "one shoe crosses onto the boards")
	var stroke := stage.page(&"still_brush", 2.7)
	stroke.elapsed = VoxelSceneSound.Reunion.STROKE * stroke.seconds
	sound.sync(stage)
	_check(sound._heard.has(VoxelSceneSound.BRUSH), "one short stroke before the hand stops")
	var walk := stage.page(&"approach_desk", 3.1)
	walk.elapsed = walk.seconds
	sound.sync(stage)
	_check(sound._heard.is_empty(), "a press skips the walk quietly")


func _check_offerings(stage: Stage, sound: VoxelSceneSound) -> void:
	var load := stage.page(&"drop_bundle", 3.3)
	load.elapsed = 2.46
	sound.sync(stage)
	_check(sound._heard.has(VoxelSceneSound.WOOD) and sound._heard.has(VoxelSceneSound.THUD), "wood meets stone")
	var shave := stage.page(&"whittle", 3.2)
	for cut: float in [0.74, 1.86]:
		shave.elapsed = cut
		sound.sync(stage)
		_check(sound._heard.has(VoxelSceneSound.SCRAPE), "a shaving drops")
	var skin := stage.page(&"lift_wineskin", 4.15)
	skin.elapsed = 0.59
	sound.sync(stage)
	_check(sound._heard.has(VoxelSceneSound.STONE), "his foot stops")
	skin.elapsed = 2.09
	sound.sync(stage)
	_check(sound._heard.has(VoxelSceneSound.SILK), "the knot comes free")
	var offering := stage.page(&"offer_leaf", 3.25)
	sound.sync(stage)
	var choir := sound._chant
	_check(choir != null and choir.playing, "chanting under the approach")
	offering.elapsed = 1.81
	sound.sync(stage)
	_check(sound._heard.has(VoxelSceneSound.BRUSH) and choir == sound._chant, "the leaf touches down without restarting the chorus")
	stage.page(&"hush_chant", 1.8)
	sound.sync(stage)
	_check(sound._chant == null and choir != null and not choir.playing, "a page turn cuts the chorus")
	var beads := stage.page(&"lower_beads", 2.15)
	beads.elapsed = 0.57
	sound.sync(stage)
	_check(sound._heard.has(VoxelSceneSound.CLAPPER), "the last bead clicks")


func _check_ranks(stage: Stage, sound: VoxelSceneSound) -> void:
	var entry := stage.page(&"open_ranks", 4.7)
	entry.elapsed = VoxelSceneSound.Ranks.ARRIVE * entry.seconds
	sound.sync(stage)
	_check(sound._heard.has(VoxelSceneSound.STONE), "the last footfall before kneeling")
	entry.elapsed = (VoxelSceneSound.Ranks.KNEEL - 0.04) * entry.seconds
	sound.sync(stage)
	_check(sound._heard.has(VoxelSceneSound.SOFT), "the knee meets the floor")
	var exit := stage.page(&"dismiss_ranks", 4.4)
	exit.elapsed = VoxelSceneSound.Ranks.DEPART * exit.seconds
	sound.sync(stage)
	_check(sound._heard.has(VoxelSceneSound.SOFT), "the ranks turn out")
	exit.elapsed = VoxelSceneSound.Ranks.LAST * exit.seconds
	sound.sync(stage)
	_check(sound._heard.is_empty(), "the hall has fallen silent before the whisper")


func _check_finale(stage: Stage, sound: VoxelSceneSound) -> void:
	var wing := stage.page(&"surround", 2.7)
	wing.index = 2
	wing.elapsed = 0.37
	sound.sync(stage)
	_check(sound._heard.is_empty(), "the third blade waits for the first two")
	wing.elapsed = 0.61
	sound.sync(stage)
	_check(sound._heard.has(VoxelSceneSound.DRAW), "the third blade clears the scabbard")
	for look: StringName in [&"full", &"pair", &"watch"]:
		var dragons := stage.page(&"dragon_sweep", 5.6)
		dragons.action = SceneCue.Action.new()
		dragons.action.look = look
		dragons.elapsed = dragons.seconds * 0.44
		sound.sync(stage)
		_check(sound._heard.has(VoxelSceneSound.CRACK) == (look != &"watch"), "the ice only cracks on a dive: %s" % look)
		sound.sync(stage)
		_check(sound._heard.is_empty(), "holding the frame never repeats the impact")
	var ward := stage.page(&"ward_flame", 3.4)
	ward.elapsed = 1.55
	sound.sync(stage)
	_check(sound._heard.has(VoxelSceneSound.THUD), "the robe catches the blast")
	for skip: bool in [false, true]:
		var burn := stage.page(&"burn_mantle", 6.3)
		burn.elapsed = 0.52 if skip else 0.26
		sound.sync(stage)
		var fire := sound._fire
		_check(is_instance_valid(fire) and fire.playing, "the hem catches")
		stage.stopped = true
		sound.sync(stage)
		_check(fire != null and fire.stream_paused, "the menu pauses the fire")
		stage.stopped = false
		if skip:
			stage.page(&"thrust", 1.24)
		else:
			burn.elapsed = 4.6
		sound.sync(stage)
		_check(sound._fire == null and fire != null and not fire.playing, "silence on ash or a cut")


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
