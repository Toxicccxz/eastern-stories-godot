extends RefCounted

## 战斗拍数 C (DECISIONS「战斗拍数 C」): the fight in the scene and its sounds, off a session —
## the figures are bare models under a view's actor nodes. The templates by tag (快 / 重 / 虚 /
## 守 / 平), every duration from the feel and 0 = nothing moves, the three signatures of a hit
## (克 / 相持 / 被克: the flash's colour and how far the one hit falls back), the hit-stop only
## where it belongs, the camera moving twice, 柳家拳's close as the figures standing nearer,
## everyone home between rounds; the sounds rationed by weight and a beat won in full only the
## first time; the 总音量 setting. Rules, numbers and the fight's draws are untouched.
const Outcome := CombatAttackResult.Outcome
const ShellTests := preload("res://tests/application/application_shell_test.gd")
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const ME: StringName = &"me"
const YOU: StringName = &"you"

var assertions: int = 0
var failures: Array[String] = []
var _root: Node3D
var _view: WorldVoxelView
var _show: BattleSceneShow
## 战斗观感 B: the moments the show told (BattleSceneShow.impact): [power, fatal] each.
var _impacts: Array = []
var _slow_pace: float = 1.0
var _watch: Callable


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_feel_keys()
	_sound_ration()
	_volume_setting()
	# (The sections that time a blow's steps: without the felling blow's slow motion.)
	_slow_motion(false)
	await _feel_off_moves_nothing(tree)
	await _templates(tree)
	await _signatures(tree)
	await _contacts(tree)
	await _camera_and_stance(tree)
	await _heavy_aftermath(tree)
	await _limbs(tree)
	_fall_curve()
	_slow_motion(true)
	await _blow_effects(tree)
	await _stage_answers(tree)
	await _specials(tree)
	await _arts(tree)
	_mode_title(tree)
	_teardown(tree)
	TestFeel.restore()
	BattlePace.speed = BattlePace.Speed.NORMAL
	return {"assertions": assertions, "failures": failures}


## pacing.json carries the nine durations; left out they are 0.
func _feel_keys() -> void:
	var feel: FeelDefinition = TestFeel.production
	var seconds: Array[float] = [
		feel.scene_step_seconds, feel.scene_windup_seconds, feel.hit_stop_seconds, feel.scene_flash_seconds, feel.scene_dust_seconds,
		feel.afterimage_seconds, feel.scene_return_seconds, feel.beat_pause_seconds, feel.battle_zoom_seconds,
	]
	check(seconds == [0.12, 0.3, 0.1, 0.06, 0.26, 0.18, 0.32, 0.14, 0.5], "pacing.json: the nine durations: %s" % [seconds])
	var off := FeelDefinition.new()
	check(off.scene_step_seconds == 0.0 and off.hit_stop_seconds == 0.0 and off.battle_zoom_seconds == 0.0, "left out: 0")
	check(feel.hit_stop_seconds >= 0.08 and feel.hit_stop_seconds <= 0.12, "the hit-stop within 80–120 ms")
	# 战斗拍数 E: a 重 is two beats and looks it — the windup, the long lunge and the longer freeze
	# within 0.7 s; a 快's lunge is over in a tenth of that.
	check(feel.scene_windup_seconds + feel.scene_step_seconds * 1.3 + feel.hit_stop_seconds * BattleSceneShow.HEAVY_STOP <= 0.7, "a 重 that lands plays out within 0.7 s")
	check(feel.scene_step_seconds * BattleSceneShow.QUICK_LUNGE <= 0.07, "a 快 lands within 0.07 s")


## The sounds a told line asks for, by weight: 普通 < 克制 < 绝招 < 致命; a miss by its tag; a
## beat won in full the first time only.
func _sound_ration() -> void:
	var plain: Array[Array] = BattleSounds.for_line(_blow(Outcome.HIT, CombatMoveTags.QUICK, 0), false, false)
	check(plain == [[BattleSounds.THUD, 1.0, BattleSounds.PLAIN_HIT_DB]], "a plain hit: the thud, a little under: %s" % [plain])
	var counter: Array[Array] = BattleSounds.for_line(_blow(Outcome.HIT, CombatMoveTags.QUICK, 1), false, false)
	check(counter == [[BattleSounds.THUD, 1.0, 0.0], [BattleSounds.CRACK, 1.0, 0.0]], "a 克 hit: the thud with the crack over it: %s" % [counter])
	var countered: Array[Array] = BattleSounds.for_line(_blow(Outcome.HIT, CombatMoveTags.QUICK, -1), false, false)
	check(countered == [[BattleSounds.THUD, 1.0, BattleSounds.COUNTERED_HIT_DB]], "a 被克 hit: the thud alone, quieter: %s" % [countered])
	var heavy: Array[Array] = BattleSounds.for_line(_blow(Outcome.HIT, CombatMoveTags.HEAVY, 0), false, false)
	check(heavy == [[BattleSounds.THUD, 1.0, 0.0], [BattleSounds.DRUM, 1.0, BattleSounds.DRUM_DB]], "a 重 that lands: the drum under the thud: %s" % [heavy])
	var special: Array[Array] = BattleSounds.for_line(_blow(Outcome.HIT, CombatMoveTags.QUICK, 0).with_special_blow(), false, false)
	check(special.size() == 2 and special[1][0] == BattleSounds.DRUM, "a special's blow: the drum too")
	var fatal: Array[Array] = BattleSounds.for_line(_blow(Outcome.HIT, CombatMoveTags.QUICK, 1), true, false)
	check(fatal.size() == 3 and fatal[2] == [BattleSounds.DRUM, 1.0, BattleSounds.FATAL_DRUM_DB], "a felling 克 hit: thud, crack and the drum loud: %s" % [fatal])
	check(BattleSounds.for_line(_blow(Outcome.DODGE, CombatMoveTags.QUICK, 0), false, false) == [[BattleSounds.WHOOSH, BattleSounds.WHOOSH_QUICK_PITCH, 0.0]], "a 快 missed: the whoosh high")
	check(BattleSounds.for_line(_blow(Outcome.DODGE, CombatMoveTags.HEAVY, 0), false, false) == [[BattleSounds.WHOOSH, BattleSounds.WHOOSH_HEAVY_PITCH, 0.0]], "a 重 missed: the whoosh low")
	check(BattleSounds.for_line(_blow(Outcome.PARRY, &"", 0), false, false) == [[BattleSounds.CLANG, 1.0, 0.0]], "a parry: the clang")
	var earned := BattleNarrationLine.new("你抢得一拍（隙）！").with_cue(BattleNarrationLine.CUE_EARNED)
	check(BattleSounds.for_line(earned, false, true) == [[BattleSounds.CLAPPER, BattleSounds.EARNED_PITCH, BattleSounds.EARNED_FIRST_DB]], "a beat won: the clap an octave up, loud the first time")
	check(BattleSounds.for_line(earned, false, false) == [[BattleSounds.CLAPPER, BattleSounds.EARNED_PITCH, BattleSounds.EARNED_AGAIN_DB]], "and quiet after")
	check(BattleSounds.for_line(BattleNarrationLine.new("野狗咆哮。"), false, false).is_empty() and BattleSounds.for_line(BattleNarrationLine.new("x").with_special(ME, "「封」"), false, false).is_empty(), "plain words and a special's opening line: nothing (its blows sound)")
	for kind: StringName in BattleSounds.FILES:
		check(ResourceLoader.exists(BattleSounds.DIRECTORY + BattleSounds.FILES[kind]), "the file of %s is there" % kind)
	# The narrator marks the ring on a blow's line and the cue on a beat won.
	var cast := BattlePresentationProjection.new(&"e", 0, ME, YOU, [], [], null, 0, -1, -1)
	# By the note's own cue, not its words (translated before they come here; DECISIONS「入门的一问」).
	var beat_note := VisionLine.new("$N抢得一拍（隙）！", ME, &"", ColoredLine.HIY)
	beat_note.cue = VisionLine.CUE_EARNED
	var noted: Array[BattleNarrationLine] = BattleNarrator.seen([beat_note], cast)
	check(noted.size() == 1 and noted[0].cue == BattleNarrationLine.CUE_EARNED, "the scheduler's 抢得一拍 note carries the cue")
	check(BattleNarrator.seen([VisionLine.new("$N退了一步。", ME)], cast)[0].cue.is_empty(), "other words carry none")


## 总音量: version 10 of the settings; an older file reads as the default; the Master bus follows.
func _volume_setting() -> void:
	var files := ShellTests.MemoryFiles.new()
	var repository := ApplicationSettingsRepository.new(files)
	var v9: String = "[application]\nschema_version=9\nwindow_mode=\"windowed\"\nlanguage=\"\"\nbattle_speed=\"normal\"\nhit_flash=true\nui_scale=100\nafter_knockout=\"ask\"\nobjective_hints=true\nday_night=\"follow\"\nautosave_notice=true\nresolution=\"\"\nscreen=-1\n"
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = v9.to_utf8_buffer()
	var old: ApplicationSettingsResult = repository.load()
	check(old.succeeded() and old.snapshot().master_volume() == ApplicationSettingsSnapshot.DEFAULT_MASTER_VOLUME, "a version 9 file reads at the default volume")
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = v9.replace("schema_version=9", "schema_version=10").to_utf8_buffer()
	check(not repository.load().succeeded(), "a version 10 file without it rejects")
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = (v9.replace("schema_version=9", "schema_version=10") + "master_volume=150\n").to_utf8_buffer()
	check(not repository.load().succeeded(), "over 100 rejects")
	check(not ApplicationSettingsSnapshot.defaults().with_master_volume(-1).is_valid() and ApplicationSettingsSnapshot.defaults().with_master_volume(0).is_valid(), "0–100 is the range")
	var written: ApplicationSettingsResult = repository.write(ApplicationSettingsSnapshot.defaults().with_master_volume(35).with_ui_scale(150))
	var back: ApplicationSettingsResult = repository.load()
	check(written.succeeded() and back.succeeded() and back.snapshot().master_volume() == 35 and back.snapshot().ui_scale() == 150, "35 % round-trips beside the other settings")
	var bus: int = AudioServer.get_bus_index(&"Master")
	var before_db: float = AudioServer.get_bus_volume_db(bus)
	var before_mute: bool = AudioServer.is_bus_mute(bus)
	ApplicationSettingsService.apply_master_volume(50)
	check(is_equal_approx(AudioServer.get_bus_volume_db(bus), linear_to_db(0.5)) and not AudioServer.is_bus_mute(bus), "50 %: the Master bus at half, not muted")
	ApplicationSettingsService.apply_master_volume(0)
	check(AudioServer.is_bus_mute(bus), "0: muted")
	ApplicationSettingsService.apply_master_volume(100)
	check(is_zero_approx(AudioServer.get_bus_volume_db(bus)) and not AudioServer.is_bus_mute(bus), "100: full")
	AudioServer.set_bus_volume_db(bus, before_db)
	AudioServer.set_bus_mute(bus, before_mute)


## The feel off (the suites' default): a line played moves no figure, leaves nothing behind.
func _feel_off_moves_nothing(tree: SceneTree) -> void:
	_setup(tree)
	_show.begin(_view)
	var me: Node3D = _model(ME)
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.HEAVY, 1), true)
	await tree.process_frame
	check(me.position == Vector3.ZERO and me.scale == Vector3.ONE and _model(YOU).position == Vector3.ZERO, "nothing moved")
	check(_show.effect_count() == 0 and _show.zoom_moves == 0 and _view.zoom() == 1.0, "no ghost, no dust, the camera still")
	check(_show.played.size() == 1 and _show.played[0][1] == BattleSceneShow.TEMPLATE_HEAVY, "the template was still picked (for the suites): %s" % [_show.played])
	_show.end()


## The templates by tag, the feel on and slowed four times so the frames can be read.
func _templates(tree: SceneTree) -> void:
	TestFeel.use()
	_show.pace = 4.0
	_show.begin(_view)
	var me: Node3D = _model(ME)
	var you: Node3D = _model(YOU)
	# 快: a short dash with a ghost left behind.
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.QUICK, 0))
	check(_show.effect_count() == 1 and _ghost() != null and _ghost().position == Vector3.ZERO, "快: a ghost where it stood")
	await tree.create_timer(0.3).timeout
	check(me.position.z > 0.15 and me.position.z <= BattleSceneShow.STEP_QUICK + 0.01 and is_zero_approx(me.position.x), "快: a short step toward the target (%.2f)" % me.position.z)
	await tree.create_timer(1.6).timeout
	check(me.position.is_equal_approx(Vector3.ZERO) and _show.effect_count() == 0, "then home, the ghost gone (%s)" % me.position)
	# 重: the crouch first, held, then the long lunge and the freeze with the shake.
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.HEAVY, 0))
	check(_show.played.back()[1] == BattleSceneShow.TEMPLATE_HEAVY and _show.played.back()[3] == true, "重 landing: the hit-stop")
	await tree.create_timer(0.7).timeout
	check(me.scale.y < 0.95 and me.scale.y >= BattleSceneShow.CROUCH - 0.001 and me.position.z < 0.05, "重: crouched (%.3f), not yet moving" % me.scale.y)
	check(_effect_named("Charge") != null, "重: the 气 gathering round the figure")
	await tree.create_timer(1.1).timeout
	check(me.position.z > BattleSceneShow.STEP_HEAVY - 0.1, "重: the long lunge (%.2f)" % me.position.z)
	await tree.create_timer(2.6).timeout
	check(me.position.is_equal_approx(Vector3.ZERO) and is_equal_approx(me.scale.y, 1.0), "home and upright again")
	# 虚: half a dash stopped short, the ghost where it started, the body aside.
	_show.play_line(_blow(Outcome.DODGE, CombatMoveTags.FEINT, 0))
	check(_show.played.back()[1] == BattleSceneShow.TEMPLATE_FEINT and _ghost() != null and _ghost().position == Vector3.ZERO, "虚: the ghost left where it started")
	await tree.create_timer(0.55).timeout
	check(absf(me.position.x) > 0.05 and me.position.z <= BattleSceneShow.STEP_FEINT * 0.5 + 0.01, "虚: stopped half way and slid aside (%s)" % me.position)
	await tree.create_timer(2.0).timeout
	# 守: the sink; on a parry the arc before the chest.
	_show.play_line(_blow(Outcome.PARRY, CombatMoveTags.GUARD, 0))
	await tree.create_timer(0.5).timeout
	check(me.scale.y <= BattleSceneShow.SINK + 0.01 and me.position.z < 0.05, "守: sunk, not stepping (%.3f)" % me.scale.y)
	check(_show.effect_count() >= 1 and _effect_named("ParryArc") != null, "the parry's arc before the one who parried")
	await tree.create_timer(2.0).timeout
	# A windup asked before the line (the strip's half beat): the lunge follows from the crouch.
	_show.windup(ME)
	await tree.create_timer(0.7).timeout
	check(me.scale.y < 0.95, "the windup crouches before the line is told")
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.HEAVY, 0))
	await tree.create_timer(0.3).timeout
	check(me.position.z > 0.1, "told: the lunge goes at once, no second crouch (%.2f)" % me.position.z)
	await tree.create_timer(2.2).timeout
	check(you.position.length() < BattleSceneShow.KNOCKBACK_CAP + 0.01, "the one hit never farther than the cap (%.2f)" % you.position.length())
	_show.round_over()
	await tree.create_timer(1.6).timeout
	check(you.position.is_equal_approx(Vector3.ZERO), "the round over: the one hit home again (%s)" % you.position)
	# The round ends on the blow itself (the strip's last line): home once its show is done.
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.QUICK, 0))
	_show.round_over()
	check(_show._running(YOU) and not _show._knock.has(YOU), "knocked and the round over in one frame: the show goes on")
	await tree.create_timer(0.6).timeout
	check(you.position.z > 0.1, "knocked back first (%.2f)" % you.position.z)
	await tree.create_timer(2.5).timeout
	check(you.position.is_equal_approx(Vector3.ZERO), "then home on its own (%s)" % you.position)
	_show.end()
	_show.pace = 1.0
	TestFeel.restore()


## The three signatures of a hit: 克 flashes gold and knocks farthest, 相持 white and a half
## step, 被克 dim red and barely; a dodge steps aside without a flash.
func _signatures(tree: SceneTree) -> void:
	TestFeel.use()
	_show.pace = 4.0
	_show.begin(_view)
	var you: Node3D = _model(YOU)
	var knocks: Array[float] = []
	var flashes: Array[Color] = []
	for ring: int in [1, 0, -1]:
		_show.round_over()
		_show.play_line(_blow(Outcome.HIT, CombatMoveTags.QUICK, ring))
		knocks.append(_show._knock[YOU].length())
		# The flash lands at the impact (0.084 s × 4) and stays 0.24 s.
		await tree.create_timer(0.45).timeout
		flashes.append(_flash_colour(you))
		await tree.create_timer(2.0).timeout
	check(is_equal_approx(knocks[0], BattleSceneShow.KNOCKBACK[1]) and is_equal_approx(knocks[1], BattleSceneShow.KNOCKBACK[0]) and is_equal_approx(knocks[2], BattleSceneShow.KNOCKBACK[-1]) and knocks[0] > knocks[1] and knocks[1] > knocks[2], "克 farthest, 相持 half a step, 被克 barely: %s" % [knocks])
	check(flashes == [BattleSceneShow.FLASH_COUNTER, BattleSceneShow.FLASH_HIT, BattleSceneShow.FLASH_COUNTERED], "gold, white, dim red: %s" % [flashes])
	check(not you.has_meta("battle_flash") and _parts_overlaid(you) == 0, "the flash is one moment: gone after")
	_show.round_over()
	_show.play_line(_blow(Outcome.DODGE, CombatMoveTags.QUICK, 0))
	await tree.create_timer(0.55).timeout
	check(absf(you.position.x) > 0.05 and not you.has_meta("battle_flash"), "a dodge: aside, no flash (%s)" % you.position)
	await tree.create_timer(1.6).timeout
	_show.end()
	_show.pace = 1.0
	TestFeel.restore()


## Lightweight results beside the struck model, even if two fighters act at the same time.
func _contacts(tree: SceneTree) -> void:
	TestFeel.use()
	var before: bool = BattlePace.hit_flash
	BattlePace.hit_flash = true
	var overlay := BattleImpactBurst.new()
	_root.add_child(overlay)
	var camera := Camera3D.new()
	camera.position = Vector3(6, 1, 0)
	camera.rotation.y = PI * 0.5
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 8.0
	_root.add_child(camera)
	_show.begin(_view)
	_view.camera = camera
	_show.contact.connect(overlay.contact)
	var dodge: BattleNarrationLine = _blow(Outcome.DODGE, CombatMoveTags.QUICK, 0)
	var hit: BattleNarrationLine = _blow(Outcome.HIT, CombatMoveTags.QUICK, 1)
	var parry: BattleNarrationLine = _blow(Outcome.PARRY, CombatMoveTags.QUICK, 0)
	_model(YOU).position.z = 0.3
	var at: Vector2 = camera.unproject_position(_model(YOU).global_position + Vector3.UP)
	_show.play_line(hit)
	_show.play_line(parry)
	check(not overlay.showing(), "the step begins before its result appears")
	await tree.create_timer(0.16).timeout
	check(overlay.shown() == [0, 2, false], "both answers survived the second step, neither a heavy burst")
	if overlay._numbers.size() == 2:
		var first: Dictionary = overlay._numbers[0]
		var second: Dictionary = overlay._numbers[1]
		check(first["text"] == "−10" and second["text"] == overlay.tr(BattleCardStage.FLOAT_PARRY), "damage and parry at the same fighter")
		check((first["contact"] as Vector2).is_equal_approx(at) and first["flash"], "contact follows the model, not its formation slot")
		check(not (first["box"] as Rect2).intersects(second["box"]), "consecutive results have room to be read")
	_show.play_line(dodge)
	await tree.create_timer(0.15).timeout
	check(not overlay._numbers.is_empty() and overlay._numbers.back()["text"] == overlay.tr(BattleCardStage.FLOAT_DODGE), "a dodge leaves its own word")
	await tree.create_timer(0.65).timeout
	check(not overlay.showing() and not overlay.is_processing(), "all results fade and stop processing")
	BattlePace.hit_flash = false
	overlay.contact(hit, at, Vector2.ZERO, 0.0)
	check(not overlay.showing(), "no feedback when its time is zero")
	for count: int in 9:
		overlay.contact(hit, at, Vector2.RIGHT, 0.5)
	check(overlay._numbers.size() <= BattleImpactBurst.MAX_NUMBERS and not overlay._numbers.is_empty() and not overlay._numbers.back()["flash"], "flashes off keeps bounded, quiet numbers")
	overlay.stage_band = Rect2(0.18, 0.16, 0.6, 0.4)
	var band := Rect2(overlay.stage_band.position * overlay.size, overlay.stage_band.size * overlay.size)
	for letters: int in [2, 4, 8]:
		var left: Rect2 = overlay._strip_box(false, letters)
		var right: Rect2 = overlay._strip_box(true, letters)
		check(band.encloses(left) and band.encloses(right) and left.end.x < right.position.x, "both finishing strips fit between the banners and controls (%d characters)" % letters)
	overlay.clear()
	_impacts.clear()
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.HEAVY, 0))
	_show.play_line(hit)
	# Wait through the heavy wind-up and lunge, while the quick answer is still visible.
	await tree.create_timer(0.52).timeout
	check(_impacts.size() == 1 and overlay._numbers.size() == 1, "an interrupted heavy then a quick hit: %d burst(s), %d local answer(s)" % [_impacts.size(), overlay._numbers.size()])
	overlay.clear()
	_show.play_line(hit)
	var vanished := Node3D.new()
	_show._effects.append(vanished)
	_show._effect_tweens[vanished] = _show._new_tween()
	_show._effect_tweens[vanished].tween_interval(0.2)
	vanished.free()
	_view.camera = null
	_show.end()
	check(_show._contact_tweens.is_empty() and not overlay.showing(), "closing cancels the next contact and clears existing numbers")
	_show.contact.disconnect(overlay.contact)
	overlay.queue_free()
	camera.queue_free()
	BattlePace.hit_flash = before
	TestFeel.restore()


## The camera moves twice a fight (the opening, the last blow); a beat won flashes gold with
## a hop the first time only; close is standing nearer the target; the feel's zoom off keeps
## the camera still; end() brings everything back.
func _camera_and_stance(tree: SceneTree) -> void:
	TestFeel.use()
	_show.pace = 4.0
	_show.begin(_view)
	check(_show.zoom_moves == 1 and is_equal_approx(_view.zoom(), BattleSceneShow.ZOOM_OPEN), "the opening: the camera a little nearer")
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.QUICK, 0), false)
	check(_show.zoom_moves == 1, "an ordinary blow: the camera still")
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.QUICK, 0), true)
	check(_show.zoom_moves == 2 and is_equal_approx(_view.zoom(), BattleSceneShow.ZOOM_FINAL) and _show.played.back()[3] == true, "the felling blow: nearer again, with the hit-stop")
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.QUICK, 0), true)
	check(_show.zoom_moves == 2, "and never a third time")
	await tree.create_timer(2.5).timeout
	# A beat won.
	var earned := BattleNarrationLine.new("你抢得一拍（隙）！").with_cue(BattleNarrationLine.CUE_EARNED).with_beat(1, ME)
	_show.play_line(earned)
	var me: Node3D = _model(ME)
	check(_show.earned_shown() and _show._running(ME) and me.has_meta("battle_flash"), "the first beat won: the gold flash and the hop")
	await tree.create_timer(1.5).timeout
	_show.play_line(earned)
	check(not _show._running(ME) and me.has_meta("battle_flash"), "the next: the flash alone")
	await tree.create_timer(1.0).timeout
	# Close: standing nearer the target (the round over first: the blows above knocked it back).
	_show.round_over()
	await tree.create_timer(1.6).timeout
	_show.settle([[ME, YOU, true], [YOU, ME, false]])
	await tree.create_timer(1.6).timeout
	check(is_equal_approx(me.position.z, BattleSceneShow.CLOSE_STANCE) and _model(YOU).position.is_equal_approx(Vector3.ZERO), "close: a third of a unit nearer (%s)" % me.position)
	_show.settle([[ME, YOU, false], [YOU, ME, false]])
	await tree.create_timer(1.6).timeout
	check(me.position.is_equal_approx(Vector3.ZERO), "apart again")
	_show.end()
	await tree.create_timer(0.8).timeout
	check(is_equal_approx(_view.zoom(), 1.0) and is_equal_approx(_view.nudged(), 1.0) and _show.effect_count() == 0, "the end: the camera back, nothing left in the scene")
	# A blow on the outer flank should stay in frame during the push. In an orthographic
	# view its offset divided by camera size is its position on the screen.
	var centre := Vector3(10, 2, 4)
	var flank := Vector3(14, 1, 7)
	_view.stage(centre, WorldVoxelView.VIEW_HEIGHT, 0.6, 0.0)
	_view.nudge(0.67, 0.0, flank)
	check(((flank - centre - _view._nudge_offset) / _view.nudged()).is_equal_approx(flank - centre), "the outermost target stays under the impact through a close-up")
	_view.unstage(0.0)
	check(_view._nudge_offset == Vector3.ZERO and is_equal_approx(_view.nudged(), 1.0), "the staged camera gives back both its zoom and its pivot")
	# The zoom's feel off: the camera never moves.
	GameContent.catalog().pacing().feel = TestFeel.production.but({"battle_zoom_ms": 0})
	_show.begin(_view)
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.QUICK, 0), true)
	await tree.create_timer(0.45).timeout
	check(_show.zoom_moves == 0 and _view.zoom() == 1.0 and _view.nudged() == 1.0, "battle_zoom_ms 0: the camera still, including at contact")
	_show.end()
	_show.pace = 1.0
	TestFeel.restore()


## 战斗拍数 E: the scheduler's notes of 失衡 and 露空 carry their cues; the one thrown off balance
## reels, the one left open lurches, and both are back upright after.
func _heavy_aftermath(tree: SceneTree) -> void:
	var cast := BattlePresentationProjection.new(&"e", 0, ME, YOU, [], [], null, 0, -1, -1)
	var thrown := VisionLine.new("$N被震得失衡，丢了一手！", YOU, &"", ColoredLine.HIR)
	thrown.cue = VisionLine.CUE_STAGGER
	var open := VisionLine.new("$N一招落空，露出了破绽！", ME, &"", ColoredLine.HIC)
	open.cue = VisionLine.CUE_EXPOSED
	var noted: Array[BattleNarrationLine] = BattleNarrator.seen([thrown, open], cast)
	check(noted.size() == 2 and noted[0].cue == BattleNarrationLine.CUE_STAGGER and noted[1].cue == BattleNarrationLine.CUE_EXPOSED, "the notes of 失衡 and 露空 carry their cues")
	TestFeel.use()
	_show.pace = 4.0
	_show.begin(_view)
	var you: Node3D = _model(YOU)
	_show.play_line(BattleNarrationLine.new("x").with_cue(BattleNarrationLine.CUE_STAGGER).with_beat(1, YOU))
	check(_show.side_running(YOU), "失衡: the one thrown off balance reels")
	await tree.create_timer(1.6).timeout
	check(absf(you.rotation.z) > 0.01, "reeling side to side (%.3f)" % you.rotation.z)
	await tree.create_timer(2.0).timeout
	check(not _show.side_running(YOU) and is_zero_approx(you.rotation.z), "then upright again")
	_show.play_line(BattleNarrationLine.new("x").with_cue(BattleNarrationLine.CUE_EXPOSED).with_beat(1, ME))
	check(_show.side_running(ME), "露空: the striker lurches")
	_show.end()
	check(is_zero_approx(_model(ME).rotation.z) and not _show.side_running(ME), "end(): upright at once")
	_show.pace = 1.0
	TestFeel.restore()


## 战斗肢体 (DECISIONS「战斗肢体」): real figures. Everyone listed stands on guard with the weapon
## of its skill in its hand; a blow swings the arm by the weapon's motion (a 重 with a sword: the
## two-handed blow), wound up, through and back; the one struck at is thrown open, leans away or
## parries; one no longer listed and the fight's end put the weapon away; a beast leaps.
func _limbs(tree: SceneTree) -> void:
	check(BattleSceneShow.motion_of(&"sword", BattleSceneShow.TEMPLATE_QUICK) == "slam" and BattleSceneShow.motion_of(&"blade", BattleSceneShow.TEMPLATE_PLAIN) == "slash" and BattleSceneShow.motion_of(&"", BattleSceneShow.TEMPLATE_PLAIN) == "fist", "the motion is the weapon's (battle_stage.json)")
	check(BattleSceneShow.motion_of(&"sword", BattleSceneShow.TEMPLATE_HEAVY) == "heavy" and BattleSceneShow.motion_of(&"", BattleSceneShow.TEMPLATE_HEAVY) == "fist" and BattleSceneShow.motion_of(&"whip", BattleSceneShow.TEMPLATE_HEAVY) == "whip", "a 重 with a sword is the two-handed blow; a fist and a whip keep theirs")
	for skill: String in BattleArena.data()["moves"]["weapons"]:
		check(Person.STRIKES.has(String(BattleArena.data()["moves"]["weapons"][skill]["motion"])), "the motion of %s has its strike" % skill)
		check(skill.is_empty() or Person.ARMS.has(skill), "%s can be held in a hand" % skill)
	for motion: String in Person.STRIKES:
		check(Person.STRIKES[motion].size() == 2 and Person.STRIKES[motion][0].size() == Person.GUARD.size() and Person.STRIKES[motion][1].size() == Person.GUARD.size(), "%s: a windup and a blow of the guard's angles" % motion)
	for answer: String in Person.REACTIONS:
		check(Person.REACTIONS[answer].size() == Person.GUARD.size() + 2, "%s: the guard's angles and two more" % answer)
	_teardown(tree)
	_setup(tree, true)
	var me: Person = _model(ME) as Person
	var you: Person = _model(YOU) as Person
	await tree.process_frame
	await tree.process_frame
	# The feel off: on guard at once, the weapon drawn; a blow swings nothing.
	_show.begin(_view)
	_show.settle([[ME, YOU, false, "sword"], [YOU, ME, false, ""]])
	await tree.process_frame
	await tree.process_frame
	check(me.fighting and me.armed == "sword" and me.get_node_or_null("Frame") != null and me.arms[0].get_node_or_null("Weapon") != null and (me.arms[0].get_node("Weapon") as Node3D).visible, "on guard: the sword in the right hand")
	check(you.fighting and you.armed.is_empty() and you.arms[0].get_node_or_null("Weapon") == null, "bare-handed: on guard with nothing")
	check(is_equal_approx(me.arms[0].rotation.x, Person.GUARD[0]) and is_equal_approx(me.legs[1].rotation.x, Person.GUARD[7]) and me.torso.position.y < 0.0, "the guard: the arm up, a foot forward, the body a little lower (%.2f)" % me.arms[0].rotation.x)
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.HEAVY, 0).with_arms(&"sword", "刺伤"), true)
	await tree.process_frame
	check(is_zero_approx(me.swing) and is_zero_approx(you.react_amount) and not _show.limbs_running(ME), "the feel off: no swing, no answer")
	check(_view.fall_holds.is_empty(), "and nobody's fall waits")
	_show.end()
	await tree.process_frame
	await tree.process_frame
	check(not me.fighting and not (me.arms[0].get_node("Weapon") as Node3D).visible and is_zero_approx(me.arms[0].rotation.z), "the end: at ease, the sword put away")
	# The feel on, slowed four times.
	TestFeel.use()
	_show.pace = 4.0
	_show.begin(_view)
	_show.settle([[ME, YOU, false, "sword"], [YOU, ME, false, ""]])
	check(_view.fall_holds.has(ME) and _view.fall_holds.has(YOU), "the fight on: both figures' falls wait on their blows")
	await tree.create_timer(1.6).timeout
	check((me.arms[0].get_node("Weapon") as Node3D).visible and is_equal_approx(me.arms[0].rotation.x, Person.GUARD[0]), "on guard within the return's time")
	# A 快 with the sword: wound up at once, through as the step lands, then back.
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.QUICK, 0).with_arms(&"sword", "刺伤"))
	check(me.motion == "slam" and is_equal_approx(me.swing, -1.0) and _show.limbs_running(ME), "快: the sword's own motion, wound up as the line is told")
	await tree.create_timer(0.3).timeout
	check(me.swing > 0.9 and me.arms[0].rotation.x > -1.2 and you.react == "hit" and you.react_amount > 0.5, "through, the one hit thrown open (swing %.2f, answer %.2f)" % [me.swing, you.react_amount])
	check(you.arms[0].rotation.z < -0.1 and you.arms[1].rotation.z > 0.1, "its arms flung outward")
	await tree.create_timer(2.6).timeout
	check(is_zero_approx(me.swing) and is_zero_approx(you.react_amount) and not _show.limbs_running(ME) and not _show.limbs_running(YOU), "then both back on guard")
	# A 重 with the sword: the two-handed blow, raised with the crouch.
	_show.windup(ME)
	await tree.create_timer(0.8).timeout
	check(me.motion == "heavy" and me.swing < -0.9 and me.arms[1].rotation.x < -2.0, "重: both arms up over the head as it gathers (%.2f)" % me.arms[1].rotation.x)
	_show.play_line(_blow(Outcome.DODGE, CombatMoveTags.HEAVY, 0).with_arms(&"sword", "刺伤"))
	await tree.create_timer(0.75).timeout
	check(me.swing > 0.9 and you.react == "dodge" and you.react_amount > 0.2 and not is_zero_approx(you.torso.rotation.z), "it comes down; the other leans out of its way")
	await tree.create_timer(3.0).timeout
	# Bare hands strike in turn; a parry brings the sword across.
	_show.play_line(_strike(YOU, ME, Outcome.PARRY, &""))
	var first: int = you._striker
	check(you.motion == "fist", "the bare hand: a fist")
	await tree.create_timer(0.5).timeout
	check(me.react == "parry" and me.react_amount > 0.9 and absf((me.arms[0].get_node("Weapon") as Node3D).rotation.y) > 0.9, "a parry: the sword turned across the body")
	await tree.create_timer(2.6).timeout
	_show.play_line(_strike(YOU, ME, Outcome.DODGE, &""))
	check(you._striker != first, "the next blow: the other hand")
	await tree.create_timer(2.6).timeout
	# A bare-handed 重: the hand raised in its half beat is the hand that strikes.
	_show.windup(YOU)
	await tree.create_timer(0.8).timeout
	var raised: int = you._striker
	_show.play_line(_strike(YOU, ME, Outcome.DODGE, &"").with_ring(CombatMoveTags.HEAVY, 0))
	check(you._striker == raised and you.swing < 0.0, "a bare-handed 重: the hand that was raised strikes")
	await tree.create_timer(3.4).timeout
	# A felling blow: the one felled is let go as it lands.
	_view.linger_fallen(YOU)
	_view.linger_fallen(&"departed")
	check(_view._lingering.has(YOU) and not _view._lingering.has(&"departed"), "one gone without a corpse waits for the blow, no absent figure added")
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.QUICK, 0).with_arms(&"sword", "刺伤"), true)
	check(_view.fall_holds.has(YOU), "the felling blow told: the one felled still stands")
	await tree.create_timer(1.2).timeout
	check(not _view.fall_holds.has(YOU) and _view.fall_holds.has(ME), "it lands: that one's fall waits no more, the striker's still does")
	# All told while a felling blow is still on its way: the one it fells waits for it.
	_show.play_line(_strike(YOU, ME, Outcome.HIT, &""), true)
	_show.lines_told(true)
	check(_view.fall_holds.has(ME), "the lines all told, the felling blow not landed: its victim still stands")
	await tree.create_timer(1.2).timeout
	check(not _view.fall_holds.has(ME), "landed: let go")
	_show.settle([[ME, YOU, false, "sword"], [YOU, ME, false, ""]])
	check(not _view.fall_holds.has(YOU), "and it is not held again this fight")
	# One no longer listed stands down; the fight's end lets everyone go.
	_show.settle([[ME, &"", false, "sword"]])
	check(not you.fighting and me.fighting, "one who left the fight stands down")
	_show.end()
	check(not me.fighting and _view.fall_holds.is_empty(), "the end: at ease, nobody held")
	# A beast (the view marks its model) leaps at its target.
	var beast := Node3D.new()
	beast.set_meta("pounce", 0.24)
	var actor := Node3D.new()
	_root.add_child(actor)
	actor.add_child(beast)
	_view.actors[&"dog"] = actor
	_show.begin(_view)
	_show.play_line(_strike(&"dog", YOU, Outcome.HIT, &""))
	await tree.create_timer(0.25).timeout
	check(beast.position.y > 0.05 and beast.position.z > 0.05, "a beast: off the ground on its way (%s)" % beast.position)
	await tree.create_timer(3.0).timeout
	check(beast.position.is_equal_approx(Vector3.ZERO) and is_zero_approx(beast.rotation.x), "and home again, level")
	_show.end()
	_show.pace = 1.0
	TestFeel.restore()
	# A figure's fall: slack limbs, the body turned onto its back and raised to lie on the ground.
	me.limp = 1.0
	await tree.process_frame
	await tree.process_frame
	check(is_equal_approx(me.frame.rotation.x, -PI / 2.0) and is_equal_approx(me.frame.position.y, Person.LIE_LIFT) and is_equal_approx(me.arms[0].rotation.z, -Person.LIMP[1]), "fallen: on its back, the arms slack")
	me.limp = 0.0
	await tree.process_frame
	await tree.process_frame
	check(is_zero_approx(me.frame.rotation.x) and is_zero_approx(me.arms[0].rotation.z), "up again: as it stood")


## 战斗特效 (DECISIONS「战斗特效」): what a blow leaves in the scene. The light of a swung weapon
## (its edge, its colour, its fade), what is thrown, the chips off the one hit and the dark ones
## among them, a beast's leap all the way; nothing of it with the feel off.
func _blow_effects(tree: SceneTree) -> void:
	# The data: colours by the wound, dark chips by the fight's look, a beast's reach.
	var stab: BattleNarrationLine = _strike(ME, YOU, Outcome.HIT, &"sword")
	var stab_colour: Color = BattleSceneShow.trail_colour(stab.with_arms(&"sword", "刺伤"))
	var whip_colour: Color = BattleSceneShow.trail_colour(_strike(ME, YOU, Outcome.HIT, &"whip").with_arms(&"whip", "鞭伤"))
	var special_colour: Color = BattleSceneShow.trail_colour(_strike(ME, YOU, Outcome.HIT, &"sword").with_special_blow())
	check(stab_colour.is_equal_approx(Color(Color("efc77b"), 0.6)) and not whip_colour.is_equal_approx(stab_colour) and special_colour.is_equal_approx(Color(Color("ffd98a"), 0.6)), "the light's colour: by the wound, a special's its own (%s %s %s)" % [stab_colour, whip_colour, special_colour])
	check(BattleSceneShow.blood_for(CombatEncounterMode.Value.LETHAL) == 3 and BattleSceneShow.blood_for(CombatEncounterMode.Value.SPAR) == 0 and BattleSceneShow.blood_for(CombatEncounterMode.Value.LESSON) == 0, "dark chips: three in a 死斗, none in a 切磋 or a 拆招")
	check(is_equal_approx(BattleSceneShow._beast_reach(0.42, 2.4), 1.55) and is_equal_approx(BattleSceneShow._beast_reach(0.42, 0.9), 0.42) and is_equal_approx(BattleSceneShow._beast_reach(0.42, 9.0), 2.4), "a beast's leap: to within the gap, never short of the step nor past its reach")
	var normal: float = BattleSceneShow._advance(&"quick", "fist", 2.4, false)
	var strong: float = BattleSceneShow._advance(&"heavy", "heavy", 2.4, false)
	check(normal > 1.0 and strong > normal and strong < 2.0, "a melee blow closes the distance in a duel, the heavy reaching further")
	check(is_zero_approx(BattleSceneShow._advance(&"heavy", "heavy", 0.65, false)), "already close: do not step through the target")
	check(BattleSceneShow._advance(&"plain", "slash", 8.0, true) < 3.0, "a special cannot dash through an entire formation")
	check(is_equal_approx(BattleSceneShow._advance(&"quick", "thrown", 8.0, false), BattleSceneShow.STEP_QUICK), "a thrown attack stays at range")
	# The edge a blow's light follows.
	_teardown(tree)
	_setup(tree, true)
	var me: Person = _model(ME) as Person
	var you: Person = _model(YOU) as Person
	await tree.process_frame
	await tree.process_frame
	check(me.strike_edge().is_empty(), "at ease: no edge")
	me.take_guard("sword")
	var edge: Array = me.strike_edge()
	check(edge.size() == 3 and edge[0] == me.arms[0].get_node("Weapon") and (edge[2] as Vector3).z > (edge[1] as Vector3).z, "a sword in the hand: its edge along the blade")
	me.take_guard("throwing")
	check(me.strike_edge().is_empty(), "something thrown: no edge (it flies)")
	you.take_guard("")
	check(you.strike_edge().is_empty(), "a bare hand: none")
	me.stand_down()
	you.stand_down()
	# The trail itself: facets while the edge moves, gone once it has faded.
	var arm := Node3D.new()
	_root.add_child(arm)
	var trail := BattleSwingTrail.new()
	trail.source = arm
	trail.from = Vector3(0, 0, 0.5)
	trail.to = Vector3(0, 0, 1.0)
	trail.sampling = 0.1
	trail.fade = 0.2
	var done: Array[bool] = [false]
	trail.finished.connect(func() -> void: done[0] = true)
	_root.add_child(trail)
	trail.set_process(false)
	for step: int in 5:
		arm.rotation.x += 0.3
		trail.advance(0.02)
	check(trail.facet_count() == 4 and trail.mesh.get_surface_count() == 1, "the edge swept: a facet between one step and the next (%d)" % trail.facet_count())
	arm.rotation.x += 0.3
	trail.advance(0.05)
	check(trail.facet_count() == 4, "past the blow's travel: no more facets (%d)" % trail.facet_count())
	trail.advance(0.1)
	check(trail.facet_count() < 4 and not done[0], "the oldest fade first (%d)" % trail.facet_count())
	trail.advance(0.3)
	check(done[0] and trail.mesh.get_surface_count() == 0, "all faded: finished, nothing drawn")
	trail.queue_free()
	arm.queue_free()
	# The feel off: a blow leaves nothing.
	_show.begin(_view)
	_show.blood_chips = 3
	_show.settle([[ME, YOU, false, "sword"], [YOU, ME, false, ""]])
	_show.play_line(_strike(ME, YOU, Outcome.HIT, &"sword"))
	await tree.process_frame
	check(_show.effect_count() == 0, "the feel off: no light, no chips")
	_show.end()
	# The feel on, slowed four times.
	TestFeel.use()
	_show.pace = 4.0
	_show.begin(_view)
	_show.blood_chips = 3
	_show.settle([[ME, YOU, false, "sword"], [YOU, ME, false, ""]])
	await tree.create_timer(1.6).timeout
	_show.play_line(_strike(ME, YOU, Outcome.HIT, &"sword"))
	await tree.process_frame
	await tree.process_frame
	var light: BattleSwingTrail = _effect_named("SwingTrail") as BattleSwingTrail
	check(light != null and light.source == me.arms[0].get_node("Weapon"), "a sword's blow: its light follows the blade")
	check(light != null and light.colour.is_equal_approx(BattleSceneShow.trail_colour(_strike(ME, YOU, Outcome.HIT, &"sword"))) and light.from.z > 0.14 and light.to.z > light.from.z, "in the blow's colour, along the outer part of the edge")
	await tree.create_timer(0.6).timeout
	check(light != null and is_instance_valid(light) and light.facet_count() >= 2, "swept as the arm comes down (%d facets)" % (light.facet_count() if is_instance_valid(light) else -1))
	var chips: Node3D = _effect_named("Chips")
	var counts: Dictionary = BattleArena.data()["impact"]["chips"]
	check(chips != null and chips.get_child_count() == int(counts["count"]) + 3, "landed: chips off the one hit, three dark ones among them (%d)" % (chips.get_child_count() if chips != null else -1))
	await tree.create_timer(3.0).timeout
	check(_effect_named("SwingTrail") == null and _effect_named("Chips") == null, "the light faded, the chips fallen")
	# The bare hand: chips, no light. No dark chips where the fight has none.
	_show.blood_chips = 0
	_show.play_line(_strike(YOU, ME, Outcome.HIT, &""))
	await tree.create_timer(0.7).timeout
	chips = _effect_named("Chips")
	check(_effect_named("SwingTrail") == null and chips != null and chips.get_child_count() == int(counts["count"]), "a fist: no light; chips, none dark")
	await tree.create_timer(3.0).timeout
	# A 重 throws more.
	_show.windup(ME)
	await tree.create_timer(0.8).timeout
	_show.play_line(_strike(ME, YOU, Outcome.HIT, &"sword").with_ring(CombatMoveTags.HEAVY, 0))
	await tree.create_timer(0.9).timeout
	chips = _effect_named("Chips")
	check(chips != null and chips.get_child_count() == int(counts["heavy_count"]), "a 重: more chips (%d)" % (chips.get_child_count() if chips != null else -1))
	await tree.create_timer(4.0).timeout
	# Something thrown flies to the one struck at; on past one who dodged.
	_show.play_line(_strike(ME, YOU, Outcome.DODGE, &"throwing"))
	await tree.process_frame
	await tree.process_frame
	var dart: Node3D = _effect_named("Thrown")
	check(me.motion == "thrown" and dart != null and _effect_named("SwingTrail") == null, "thrown: it leaves the hand, and no light")
	var start: float = dart.global_position.z if dart != null else 0.0
	await tree.create_timer(0.3).timeout
	check(dart != null and is_instance_valid(dart) and dart.global_position.z > start + 0.2, "on its way to the one struck at (%.2f from %.2f)" % [dart.global_position.z if is_instance_valid(dart) else -1.0, start])
	await tree.create_timer(0.4).timeout
	check(dart != null and is_instance_valid(dart) and dart.global_position.z > 1.5, "dodged: it flies on past (%.2f)" % (dart.global_position.z if is_instance_valid(dart) else -1.0))
	await tree.create_timer(3.0).timeout
	check(_effect_named("Thrown") == null, "and is gone")
	# Parried: it spins up and away.
	_show.play_line(_strike(ME, YOU, Outcome.PARRY, &"throwing"))
	await tree.create_timer(0.75).timeout
	dart = _effect_named("Thrown")
	check(dart != null and dart.global_position.y > 1.3, "parried: it flies up off the guard (%.2f)" % (dart.global_position.y if dart != null else -1.0))
	await tree.create_timer(3.0).timeout
	# The ground answers through the show: a 重 that lands sends a ripple out from the ring, a
	# special's opening and a felling blow light it.
	var arena := BattleArena.new()
	_root.add_child(arena)
	var spots: Array[Vector2] = [Vector2(0, 0), Vector2(0, 48)]
	arena.lay(spots, CombatEncounterMode.Value.LETHAL, 0.0)
	_show.stage = arena
	_impacts.clear()
	var seen: Dictionary = _watch_moment(tree)
	_show.windup(ME)
	await tree.create_timer(0.8).timeout
	_show.play_line(_strike(ME, YOU, Outcome.HIT, &"sword").with_ring(CombatMoveTags.HEAVY, 0), true)
	await tree.create_timer(1.0).timeout
	check(arena.rippling() and arena.backdrop.ring_wave > 0.0 and arena.backdrop.ring_wave < 1.0, "a 重 that lands: a ripple is going out from the ring (%.2f)" % arena.backdrop.ring_wave)
	check(arena.flaring() and arena.backdrop.ring_glow > 0.0, "a felling blow: the ring is lit")
	# 战斗观感 B: the moment it landed — the map darker and the dark drawn in to the ring, the
	# camera punched in, and the panel told (its ink, the number, the strip).
	var burst_data: Dictionary = BattleArena.data()["impact"]["burst"]
	check(_impacts.size() == 1 and _impacts[0][1] == true and is_equal_approx(float(_impacts[0][0]), float(burst_data["powers"]["fatal"])), "a felling blow's moment told once, at its power: %s" % [_impacts])
	check(arena.pulsing() and float(arena.backdrop.parameter("draw_in")) > 0.0 and float(arena.backdrop.parameter("veil_strength")) > float(BattleArena.data()["looks"][arena.look_key]["backdrop"]["strength"]), "the map round the fight darker, the dark drawn in (%.2f, %.2f)" % [float(arena.backdrop.parameter("draw_in")), float(arena.backdrop.parameter("veil_strength"))])
	var focus: Dictionary = BattleArena.data()["impact"]["focus"]
	check(_show.punched() and is_equal_approx(_view.nudged(), float(focus["fatal"])) and _view.nudged() < float(focus["special"]), "the camera closest for a felling blow (%.2f)" % _view.nudged())
	await tree.create_timer(4.0).timeout
	check(not arena.rippling() and not arena.flaring() and is_zero_approx(arena.backdrop.ring_wave) and is_zero_approx(arena.backdrop.ring_glow), "and the ground is at rest again")
	check(not arena.pulsing() and is_zero_approx(float(arena.backdrop.parameter("draw_in"))) and is_equal_approx(float(arena.backdrop.parameter("veil_strength")), float(BattleArena.data()["looks"][arena.look_key]["backdrop"]["strength"])), "the dark back where it was")
	check(not _show.punched() and is_equal_approx(_view.nudged(), 1.0), "after a felling blow the frame is clear for the next target")
	# 战斗观感 B, the second round: the 重 gathered light, the ground was thrown out round the one
	# struck, and the felling blow ran in slow motion with the camera shaken — all over by now.
	_unwatch(tree)
	var slowing: Dictionary = burst_data["slow"]
	check(is_equal_approx(float(seen["pace"]), float(slowing["pace"])) and is_equal_approx(float(seen["fall"]), float(slowing["pace"])), "the felling blow in slow motion: the show and the fall at %.2f (%.2f, %.2f)" % [float(slowing["pace"]), float(seen["pace"]), float(seen["fall"])])
	check(is_equal_approx(_show.pace_now(), 1.0) and is_equal_approx(_view.fall_pace, 1.0), "then at its own pace again")
	# (Shaken through the camera: this view has one only when it was built.)
	check(bool(seen["shook"]) == (BattlePace.hit_flash and _view.camera != null) and not _view.shaking(), "the camera shaken for the felling blow, still again (%s)" % [seen["shook"]])
	_view.shake(0.1, 0.2, Vector2.UP)
	check(_view.shaking(), "a shake asked of the view: it shakes")
	_view.shake(0.0, 0.0)
	check(not _view.shaking() and _view.shake_offset() == Vector3.ZERO, "and is still when told to be")
	check(bool(seen["shock"]) and _effect_named("Shock") == null, "the ground thrown out round the one struck, gone again")
	# 战斗观感 C: what is thrown out is the ground's own.
	var shock: Dictionary = BattleArena.data().get("impact", {}).get("burst", {}).get("shock", {})
	var on_grass: Dictionary = BattleSceneShow.shock_on(shock, "grass")
	var on_wood: Dictionary = BattleSceneShow.shock_on(shock, "floor_wood")
	var nowhere: Dictionary = BattleSceneShow.shock_on(shock, "")
	check(on_grass.get("ground") == "grass" and on_wood.get("ground") == "floor_wood" and on_grass.get("colour") != on_wood.get("colour") and float(on_grass.get("lift", 0.0)) > 0.0 and not on_grass.has("grounds") and not on_grass.has("kinds"), "leaves off grass, splinters off a wooden floor: each ground its own pieces (%s | %s)" % [on_grass.get("colour"), on_wood.get("colour")])
	check(nowhere.get("ground") == "" and nowhere.get("colour") == shock.get("colour") and int(nowhere.get("count", 0)) == int(shock.get("count", 0)), "ground no entry names: the pale flecks as before")
	for entry: Dictionary in shock.get("grounds", []):
		check(not (entry.get("kinds", []) as Array).is_empty() and Color.html_is_valid(String(entry.get("colour", ""))) and (entry.get("shape", [1, 1, 1]) as Array).size() == 3, "a ground's entry names its kinds, a colour and a shape of three: %s" % [entry.get("kinds")])
	check(bool(seen["gather"]) == GraphicsQuality.stage_lights(), "the 重 gathered light as it was wound up (%s)" % [seen["gather"]])
	# A 重 that does not fell: the moment at its own power, the camera back after it.
	_show.end()
	_show.begin(_view)
	_show.stage = arena
	_impacts.clear()
	seen = _watch_moment(tree)
	_show.windup(ME)
	await tree.create_timer(0.8).timeout
	_show.play_line(_strike(ME, YOU, Outcome.HIT, &"sword").with_ring(CombatMoveTags.HEAVY, 0), false)
	await tree.create_timer(1.0).timeout
	check(_impacts.size() == 1 and _impacts[0][1] == false and is_equal_approx(float(_impacts[0][0]), float(burst_data["powers"]["heavy"])) and _show.punched() and _show.blows_playing(), "a 重 that lands: its moment, the camera in: %s" % [_impacts])
	await tree.create_timer(4.0).timeout
	check(not _show.punched() and is_equal_approx(_view.nudged(), 1.0) and not _show.blows_playing(), "then the camera is back (%.2f)" % _view.nudged())
	_unwatch(tree)
	check(is_equal_approx(float(seen["pace"]), 1.0) and not bool(seen["shook"]) and bool(seen["shock"]), "a 重 that does not fell: no slow motion, the camera not shaken, the ground thrown out all the same (%s)" % [seen])
	# A 快 that lands has no such moment; neither has anything with the feel's time off.
	_impacts.clear()
	_show.play_line(_strike(ME, YOU, Outcome.HIT, &"sword").with_ring(CombatMoveTags.QUICK, 0), false)
	await tree.create_timer(2.0).timeout
	check(_impacts.is_empty() and not _show.punched(), "a 快: no moment")
	GameContent.catalog().pacing().feel = TestFeel.production.but({"impact_burst_ms": 0})
	_show.windup(ME)
	await tree.create_timer(0.8).timeout
	_show.play_line(_strike(ME, YOU, Outcome.HIT, &"sword").with_ring(CombatMoveTags.HEAVY, 0), false)
	await tree.create_timer(1.0).timeout
	check(_impacts.is_empty() and not _show.punched() and not arena.pulsing(), "impact_burst_ms 0: no moment")
	TestFeel.use()
	await tree.create_timer(3.0).timeout
	_show.play_line(BattleNarrationLine.new("x").with_special(ME, "「封」"))
	check(arena.flaring(), "a special's opening: it is lit")
	# One who joins while it is lit: the ring widens round them and comes to rest all the same.
	arena.ripple(0.2)
	var before: float = arena.radius()
	var wide: Array[Vector2] = [Vector2(0, 0), Vector2(0, 48), Vector2(0, 400)]
	arena.grow_to(wide)
	await tree.create_timer(3.0).timeout
	check(arena.radius() > before and is_equal_approx(float(arena.backdrop.parameter("ring_radius")), arena.radius()) and not arena.flaring() and not arena.rippling() and is_zero_approx(arena.backdrop.ring_glow), "one who joins mid-flare: the ring wider (%.2f), at rest" % arena.radius())
	_show.stage = null
	arena.queue_free()
	# A beast leaps all the way to the one it strikes at.
	var beast := Node3D.new()
	beast.set_meta("pounce", 0.24)
	var actor := Node3D.new()
	actor.position = Vector3(0, 0, -1.0)
	_root.add_child(actor)
	actor.add_child(beast)
	_view.actors[&"wolf"] = actor
	_show.play_line(_strike(&"wolf", YOU, Outcome.DODGE, &""))
	await tree.create_timer(0.52).timeout
	check(beast.position.z > 1.3, "a beast: its leap comes down beside the one it strikes at (%.2f of 2.5)" % beast.position.z)
	# Its next blow, told while it is still out there: from its place all the same, not backward.
	_show.play_line(_strike(&"wolf", YOU, Outcome.DODGE, &""))
	await tree.create_timer(0.52).timeout
	check(beast.position.z > 1.3, "and again straight after: the same leap, not a hop backward (%.2f)" % beast.position.z)
	await tree.create_timer(3.0).timeout
	check(beast.position.is_equal_approx(Vector3.ZERO), "and home again")
	_show.end()
	check(_show.effect_count() == 0, "the end: nothing left in the scene")
	_show.pace = 1.0
	TestFeel.restore()


## 战斗特效: the ground answers — a ripple goes out from the ring under a blow with weight, the
## ring is lit; no ripple while it is being drawn, neither as it fades.
func _stage_answers(tree: SceneTree) -> void:
	TestFeel.use()
	for mode: int in [CombatEncounterMode.Value.LETHAL, CombatEncounterMode.Value.SPAR]:
		var arena := BattleArena.new()
		_root.add_child(arena)
		var spots: Array[Vector2] = [Vector2(-24, 0), Vector2(24, 0)]
		arena.lay(spots, mode, 1.0)
		arena.ripple(0.2)
		check(arena.laying() and not arena.rippling(), "while it is drawn: no ripple")
		arena.skip()
		await tree.process_frame
		check(not arena.laying() and is_equal_approx(arena.backdrop.ring_drawn, 1.0) and not arena.rippling() and not arena.flaring(), "mode %d: drawn, at rest" % mode)
		arena.ripple(0.2)
		await tree.create_timer(0.1).timeout
		check(arena.rippling() and arena.backdrop.ring_wave > 0.0 and arena.backdrop.ring_wave < 1.0, "a ripple: on its way out (%.2f)" % arena.backdrop.ring_wave)
		await tree.create_timer(0.2).timeout
		check(not arena.rippling() and is_zero_approx(arena.backdrop.ring_wave), "then the ring lies as it lay")
		arena.flare(1.3, 0.2)
		var lit: float = arena.backdrop.ring_glow
		check(arena.flaring() and lit > 0.5, "a flare: the ring lit at once (%.2f)" % lit)
		await tree.create_timer(0.1).timeout
		check(arena.backdrop.ring_glow < lit and (arena.backdrop.parameter("ring_glow_colour") as Color).is_equal_approx(Color(String(BattleArena.data()["looks"][arena.look_key]["ring_glow"]))), "dying away, in its look's colour")
		await tree.create_timer(0.2).timeout
		check(not arena.flaring() and is_zero_approx(arena.backdrop.ring_glow), "and is over")
		arena.take_down(0.3)
		arena.ripple(0.2)
		arena.flare(1.3, 0.2)
		check(not arena.rippling() and not arena.flaring(), "fading: no ripple, no flare")
		arena.queue_free()
		await tree.process_frame
	TestFeel.restore()


## 战斗绝招 (DECISIONS「战斗绝招」): the schools' colours and figures, a special's opening in the
## scene (the 气 and light of the school, the camera's push), its blows' light and figure, and
## its name written over the fight.
func _specials(tree: SceneTree) -> void:
	# The data: every school named is a fighting skill of the game, with a colour and a figure the
	# library draws; the two of 雪亭镇 differ.
	var schools: Dictionary = BattleArena.data()["schools"]
	check(schools.has("default") and schools.size() >= 17, "the schools' looks: a default and the fighting skills (%d)" % schools.size())
	for skill: String in schools:
		if skill.begins_with("_"):
			continue
		var look: Dictionary = schools[skill]
		check(String(look.get("colour", "")).is_valid_html_color() and BattleSchoolMotifs.KINDS.has(String(look.get("motif", ""))), "%s: a colour and a figure the library draws" % skill)
		check(skill == "default" or GameContent.catalog().skill(StringName(skill)) != null, "%s is a skill of the game" % skill)
	check(BattleSceneShow.school_named(&"fonxansword") and not BattleSceneShow.school_named(&"sword") and not BattleSceneShow.school_named(&"") and not BattleSceneShow.school_named(&"default"), "a school has a look of its own; a basic skill, none")
	check(not BattleSceneShow.school_colour(&"fonxansword").is_equal_approx(BattleSceneShow.school_colour(&"liuh-ken")) and BattleSceneShow.school_colour(&"sword").is_equal_approx(BattleSceneShow.school_colour(&"default")), "封山 and 柳家拳 differ; an unnamed skill takes the default's")
	# Every figure builds and plays out.
	for kind: String in BattleSchoolMotifs.KINDS:
		var holder := Node3D.new()
		_root.add_child(holder)
		# Far from the world's middle, as a fighter on a map is.
		holder.position = Vector3(40, 0, 30)
		var play: Tween = holder.create_tween().set_parallel(true)
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		var motif: Node3D = BattleSchoolMotifs.play(holder, play, kind, Color("9fd0ff"), Vector3.ZERO, Vector3.BACK, 0.1, rng)
		check(motif != null and motif.get_parent() == holder and motif.find_children("*", "MeshInstance3D", true, false).size() >= 5, "%s: its blocks stand (%d)" % [kind, motif.find_children("*", "MeshInstance3D", true, false).size()])
		var astray: int = 0
		for block: Node in motif.find_children("*", "MeshInstance3D", true, false):
			astray += 1 if (block as Node3D).global_position.distance_to(holder.global_position) > 4.5 else 0
		check(astray == 0, "%s: every block begins by the one struck, wherever on the map that is (%d astray)" % [kind, astray])
		await tree.create_timer(0.2).timeout
		check(not play.is_running(), "%s: played out" % kind)
		holder.queue_free()
	# The banner: the stroke swept, the name pressed on it, held, gone.
	var banner := BattleSpecialBanner.new()
	_root.get_tree().root.add_child(banner)
	banner.set_anchors_preset(Control.PRESET_TOP_LEFT)
	banner.size = Vector2(1280, 720)
	check(not banner.present("", Vector2(300, 100), Vector2(340, 66), 1.0, true, Color("b3261e"), Color("f6ead2"), 44) and not banner.showing(), "no name: nothing written")
	check(not banner.present("封字诀", Vector2(300, 100), Vector2(340, 66), 0.0, true, Color("b3261e"), Color("f6ead2"), 44), "no time: nothing written")
	check(banner.present("封字诀", Vector2(20, 10), Vector2(340, 66), 1.0, true, Color("b3261e"), Color("f6ead2"), 44) and banner.showing() and banner.shown_text() == "封字诀", "a name written")
	check(banner.box().position.x >= 8.0 and banner.box().position.y >= 8.0 and banner.box().size.x >= 340.0, "asked for at the screen's corner: kept inside it (%s)" % banner.box())
	check(is_zero_approx(banner.sweep()) and is_zero_approx(banner.press()) and is_equal_approx(banner.fade(), 1.0), "just begun: nothing swept yet")
	banner.progress = BattleSpecialBanner.SWEEP_SHARE * 0.5
	check(is_equal_approx(banner.sweep(), 0.5) and is_zero_approx(banner.press()), "half swept: no name yet")
	banner.progress = 0.5
	check(is_equal_approx(banner.sweep(), 1.0) and is_equal_approx(banner.press(), 1.0) and is_equal_approx(banner.fade(), 1.0), "held: the stroke laid, the name on it")
	banner.progress = 1.0 - BattleSpecialBanner.FADE_SHARE * 0.5
	check(is_equal_approx(banner.fade(), 0.5), "at the end it fades")
	check(banner.present("荒山虎吟", Vector2(900, 100), Vector2(340, 66), 1.0, false, Color("b3261e"), Color("f6ead2"), 44) and banner.shown_text() == "荒山虎吟", "another takes its place")
	check(banner.present("Tiger's Roar Over the Barren Mountains, the Long Version of Its Name", Vector2(640, 100), Vector2(420, 92), 1.0, true, Color("b3261e"), Color("f6ead2"), 60) and Rect2(Vector2.ZERO, banner.size).encloses(banner.box()), "a name too long for the screen: written smaller, inside it (%s)" % banner.box())
	banner.clear()
	check(not banner.showing() and banner.shown_text().is_empty(), "cleared")
	banner.queue_free()
	# In the scene: real figures, 封山's sword against 柳家拳's fist.
	_teardown(tree)
	_setup(tree, true)
	var me: Person = _model(ME) as Person
	await tree.process_frame
	await tree.process_frame
	var blue: Color = BattleSceneShow.school_colour(&"fonxansword")
	# The feel off: a special's opening leaves nothing.
	_show.begin(_view)
	_show.settle([[ME, YOU, false, "sword", "fonxansword"], [YOU, ME, false, "", "liuh-ken"]])
	_show.special_gather(ME, 0.0)
	_show.play_line(_strike(ME, YOU, Outcome.HIT, &"sword").with_special_blow())
	await tree.process_frame
	check(_show.effect_count() == 0 and not _show.pushed(), "the feel off: no light, no figure, the camera still")
	_show.end()
	TestFeel.use()
	_show.pace = 4.0
	_show.begin(_view)
	_show.settle([[ME, YOU, false, "sword", "fonxansword"], [YOU, ME, false, "", "liuh-ken"]])
	check(_show._colour_of(ME, Color.BLACK).is_equal_approx(blue) and _show._colour_of(YOU, Color.BLACK).is_equal_approx(BattleSceneShow.school_colour(&"liuh-ken")) and _show._colour_of(&"nobody", Color.BLACK) == Color.BLACK, "each fighter's colour is its school's; one with none takes what it is given")
	await tree.create_timer(1.6).timeout
	# The opening: the 气 and a light of the school's colour, the camera pushed in, then back.
	var before: float = _view.zoom()
	_show.special_gather(ME, 2.4)
	var light: OmniLight3D = _effect_named("SpecialLight") as OmniLight3D
	check(light != null and light.light_color.is_equal_approx(blue) and _effect_named("Charge") != null, "a special opens: the figure gathers in a light of its school's colour")
	var silk: MeshInstance3D = _effect_named("Gathering") as MeshInstance3D
	check(silk != null and silk.mesh.get_surface_count() == 3, "three rising strokes wrap around the figure")
	await tree.process_frame
	await tree.process_frame
	# 战斗观感 B: the push is the view's nudge — a share on top of wherever the fight's frame holds it.
	check(_show.pushed() and _view.nudged() < 1.0 and is_equal_approx(_view.zoom(), before), "the camera pushes in (nudged to %.3f, the frame's zoom kept at %.3f)" % [_view.nudged(), _view.zoom()])
	var moments: Dictionary = BattleArena.data()["special"]
	check(float(moments["short_hold"]) < float(moments["push_from"]) and float(moments["hold"]) >= float(moments["push_from"]), "the data: a full moment has the push, a short one is under its least")
	var pushed_to: float = _view.nudged()
	_show.special_gather(YOU, 2.4)
	check(_show.pushed() and is_equal_approx(_view.nudged(), pushed_to), "another opening meanwhile: no second push")
	await tree.create_timer(1.0).timeout
	check(light != null and is_instance_valid(light) and light.light_energy > 0.5, "the light comes up (%.2f)" % (light.light_energy if is_instance_valid(light) else -1.0))
	await tree.create_timer(4.0).timeout
	check(not _show.pushed() and is_equal_approx(_view.nudged(), 1.0) and is_equal_approx(_view.zoom(), before) and _effect_named("SpecialLight") == null and _effect_named("Gathering") == null, "the moment over: the camera back, the light and strokes gone")
	# A 重 gathers the school's 气.
	_show.windup(ME)
	var gather: Node3D = _effect_named("Charge")
	var mote: MeshInstance3D = gather.get_child(0) as MeshInstance3D if gather != null and gather.get_child_count() > 0 else null
	check(mote != null and Color((mote.material_override as StandardMaterial3D).albedo_color, 1.0).is_equal_approx(blue), "a 重: the 气 it gathers is its school's colour")
	_show.play_line(_strike(ME, YOU, Outcome.DODGE, &"sword").with_ring(CombatMoveTags.HEAVY, 0))
	await tree.create_timer(4.0).timeout
	# A special's blow: its light the school's colour, the school's figure round the one struck.
	_show.play_line(_strike(ME, YOU, Outcome.HIT, &"sword").with_special_blow())
	await tree.process_frame
	await tree.process_frame
	var trail: BattleSwingTrail = _effect_named("SwingTrail") as BattleSwingTrail
	check(trail != null and Color(trail.colour, 1.0).is_equal_approx(blue) and trail.colour.a < 1.0, "a special's blow: the blade's light is the school's colour")
	await tree.create_timer(0.7).timeout
	var figure: Node3D = _effect_named("Motif")
	check(figure != null and figure.find_children("*", "MeshInstance3D", true, false).size() == 5, "it lands: 封山's bars round the one struck (%d)" % (figure.find_children("*", "MeshInstance3D", true, false).size() if figure != null else -1))
	await tree.create_timer(0.45).timeout
	var focus: Dictionary = BattleArena.data()["impact"]["focus"]
	check(is_equal_approx(_show.pace_now(), float(focus["pace"])) and _show.punched(), "the special's impact plays in local slow motion")
	_show.play_line(_strike(ME, YOU, Outcome.HIT, &"sword").with_special_blow())
	await tree.create_timer(1.55).timeout
	check(is_equal_approx(_show.pace_now(), 1.0), "a second hit in the same flurry does not renew slow motion")
	await tree.create_timer(4.0).timeout
	check(_effect_named("Motif") == null, "the figure played out")
	# A plain blow leaves no figure; a special's that misses, none either.
	_show.play_line(_strike(ME, YOU, Outcome.HIT, &"sword"))
	await tree.create_timer(0.7).timeout
	check(_effect_named("Motif") == null, "a plain blow: no figure")
	await tree.create_timer(3.0).timeout
	_show.play_line(_strike(YOU, ME, Outcome.DODGE, &"").with_special_blow())
	await tree.create_timer(0.9).timeout
	check(_effect_named("Motif") == null and is_equal_approx(_show.pace_now(), 1.0) and not _show.punched(), "a special's blow dodged: no motif, slowdown or punch-in")
	await tree.create_timer(3.0).timeout
	# A short moment: the light and the 气, no push.
	_show.special_gather(ME, 0.6)
	check(_effect_named("SpecialLight") != null and not _show.pushed(), "a short moment: the light, no push of the camera")
	await tree.create_timer(1.2).timeout
	var previous_flash: bool = BattlePace.hit_flash
	BattlePace.hit_flash = false
	_show.special_gather(ME, 0.6)
	check(_effect_named("Gathering") == null, "flashes off keeps the gathering understated")
	BattlePace.hit_flash = previous_flash
	_show.end()
	check(_show.effect_count() == 0 and not _show.pushed(), "the end: nothing left, the camera its own")
	_show.pace = 1.0
	TestFeel.restore()


## 战斗运功 (DECISIONS「战斗运功」): the arts of exerts and spells — the data (every function of the
## game its art), the names the narrator gives, every figure built and played out, and in the
## scene: the figure in its colour with its light, the doer's stance, the flinch of one a bolt
## reached, nothing with the feel off.
func _arts(tree: SceneTree) -> void:
	var arts: Dictionary = BattleArena.data()["arts"]
	for key: String in arts:
		if key in ["_comment", "seconds", "light"]:
			continue
		var look: Dictionary = arts[key]
		check(String(look.get("colour", "")).is_valid_html_color() and BattleArts.KINDS.has(String(look.get("kind", ""))), "%s: a colour and a figure the library draws" % key)
		check(String(look.get("pose", "")).is_empty() or Person.REACTIONS.has(String(look["pose"])), "%s: a stance the figure has" % key)
		var function_id: StringName = StringName(key.get_slice("/", 1)) if key.contains("/") else &""
		# A spell's form cast at oneself ("cast/dun_self"): only where the spell has one.
		var at_self: CastFunction = SpecialFunctions.cast(StringName(String(function_id).trim_suffix("_self"))) if String(function_id).ends_with("_self") else null
		var conjure := SpecialFunctions.conjure(function_id) if key.begins_with("conjure/") else null
		check(key in ["exert", "cast"]
			or (key.begins_with("exert/") and ExertFunctions.has(function_id))
			or (key.begins_with("cast/") and (SpecialFunctions.CASTS.has(function_id) or (at_self != null and not at_self.self_label.is_empty())))
			or (conjure != null and conjure.combat_only), "%s is an exert, spell or combat conjure of the game" % key)
		check(String(look.get("needs", "")) in ["", "aim", "took"] and (String(look.get("otherwise", "")).is_empty() or arts.has(String(look["otherwise"]))), "%s: its need is one the show knows, what it shows otherwise is in the table" % key)
	for function_id: StringName in ExertFunctions.ORDER:
		check(arts.has("exert/%s" % function_id), "the exert function %s has its art" % function_id)
	for function_id: StringName in SpecialFunctions.CASTS:
		check(arts.has("cast/%s" % function_id), "the spell %s has its art" % function_id)
	for function_id: StringName in SpecialFunctions.CONJURES:
		if SpecialFunctions.conjure(function_id).combat_only:
			var key := BattleNarrator.action_art(StringName(CombatConjureTacticalPolicy.PREFIX + String(function_id)))
			check(key == StringName("conjure/%s" % function_id) and arts.has(String(key)), "the combat conjure %s has its art" % function_id)
	check(BattleSceneShow.art_look(&"exert/unknown") == arts["exert"] and BattleSceneShow.art_look(&"cast/manimate") == arts["cast"] and BattleSceneShow.art_look(&"perform/hasten").is_empty() and BattleSceneShow.art_look(&"").is_empty(), "one the table does not name takes its sort's; a perform has none")
	for kind: String in BattleArts.REACHES:
		check(BattleArts.KINDS.has(kind) and BattleArts.REACHES[kind] > 0.0 and BattleArts.REACHES[kind] < 1.0, "%s reaches the one aimed at within its time" % kind)
	# The names the narrator gives.
	check(BattleNarrator.npc_art(NpcSpecialAction.new(NpcSpecialAction.Kind.EXERT, &"", &"recover")) == &"exert/recover" and BattleNarrator.npc_art(NpcSpecialAction.new(NpcSpecialAction.Kind.CAST, &"", &"netherbolt")) == &"cast/netherbolt", "an NPC's exert or spell names its art")
	check(BattleNarrator.npc_art(NpcSpecialAction.new(NpcSpecialAction.Kind.PERFORM, &"sword", &"counterattack")).is_empty() and BattleNarrator.npc_art(NpcSpecialAction.new()).is_empty() and BattleNarrator.npc_art(null).is_empty(), "a perform, a surrender, no special: none")
	var said: Array[VisionLine] = [VisionLine.new("a", ME), VisionLine.new("b", ME, ME), VisionLine.new("c", ME, YOU)]
	var alone: Array[VisionLine] = [VisionLine.new("a", ME)]
	check(BattleNarrator.aimed(said, ME) == YOU and BattleNarrator.aimed(alone, ME).is_empty(), "it is aimed at the first other one its lines name")
	var told := BattleNarrationLine.new("x").with_art(ME, &"cast/netherbolt", YOU, false)
	check(told.art == &"cast/netherbolt" and told.actor_id == ME and told.art_target == YOU and not told.art_landed and not told.is_special and BattleNarrationLine.new("x").art.is_empty(), "a line carries its art, whom it is aimed at and whether it took")
	# Every figure builds and plays out, gone home or missed.
	for kind: String in BattleArts.KINDS:
		for landed: bool in [true, false]:
			var holder := Node3D.new()
			_root.add_child(holder)
			holder.position = Vector3(40, 0, 30)
			var play: Tween = holder.create_tween().set_parallel(true)
			var rng := RandomNumberGenerator.new()
			rng.seed = 3
			var art: Node3D = BattleArts.play(holder, play, kind, Color("b06aff"), Vector3.ZERO, Vector3(0, 0, 1.6), 0.1, rng, landed, {"streak": "ffd9f2", "returns": true})
			var blocks: Array[Node] = art.find_children("*", "MeshInstance3D", true, false) if art != null else ([] as Array[Node])
			check(art != null and art.get_parent() == holder and blocks.size() >= 2, "%s (%s): its blocks stand (%d)" % [kind, "home" if landed else "missed", blocks.size()])
			var astray: int = 0
			for block: Node in blocks:
				astray += 1 if (block as Node3D).global_position.distance_to(holder.global_position) > 9.0 else 0
			check(astray == 0, "%s: all of it by the two, wherever on the map they are (%d astray)" % [kind, astray])
			await tree.create_timer(0.2).timeout
			check(not play.is_running(), "%s: played out" % kind)
			holder.queue_free()
	# In the scene: two real figures.
	_teardown(tree)
	_setup(tree, true)
	await tree.process_frame
	await tree.process_frame
	var me: Person = _model(ME) as Person
	var you: Person = _model(YOU) as Person
	var recover := BattleNarrationLine.new("x").with_special(ME, "运功恢复气").with_art(ME, &"exert/recover", YOU)
	# The feel off: nothing.
	_show.begin(_view)
	_show.settle([[ME, YOU, false, "sword", "fonxansword"], [YOU, ME, false, "", "liuh-ken"]])
	check(not _show.play_art(recover), "the feel off: no art")
	_show.play_line(recover)
	await tree.process_frame
	check(_show.effect_count() == 0 and is_zero_approx(me.react_amount), "nor anything left by its line")
	_show.end()
	TestFeel.use()
	_show.pace = 4.0
	_show.begin(_view)
	_show.settle([[ME, YOU, false, "sword", "fonxansword"], [YOU, ME, false, "", "liuh-ken"]])
	await tree.create_timer(1.6).timeout
	# 恢复气: the spiral about the doer, in its colour, lit; the doer stands to it.
	_show.play_line(recover)
	var art: Node3D = _effect_named("Art")
	var light: OmniLight3D = _effect_named("ArtLight") as OmniLight3D
	var gold := Color(String(BattleArena.data()["arts"]["exert/recover"]["colour"]))
	check(art != null and art.get_meta(&"art") == &"exert/recover" and art.get_parent() == _view.actors[ME] and art.position.is_equal_approx(me.position), "恢复气: its figure about the one who does it")
	check(light != null and light.light_color.is_equal_approx(gold) and _effect_named("Charge") == null, "a light of its colour; no blow's gathering")
	await tree.create_timer(1.0).timeout
	check(me.react == "gather" and me.react_amount > 0.5 and is_zero_approx(you.react_amount), "the doer stands to work its 气 (%s %.2f); the other as it was" % [me.react, me.react_amount])
	await tree.create_timer(4.5).timeout
	check(_effect_named("Art") == null and _effect_named("ArtLight") == null and is_zero_approx(me.react_amount), "played out: gone, the doer on guard again")
	# A bolt that goes home: the one it passes through flinches when it gets there, not before.
	_show.play_line(BattleNarrationLine.new("x").with_special(ME, "施法「紫光」").with_art(ME, &"cast/drainerbolt", YOU, true))
	await tree.create_timer(1.0).timeout
	check(me.react == "cast" and me.react_amount > 0.5 and is_zero_approx(you.react_amount) and _flash_colour(you) == Color.BLACK, "a bolt: the caster's hand flung out; not there yet, the other unmoved")
	check(not _show.side_running(YOU), "the wait is its own: the other's reel and lurch are not taken")
	await tree.create_timer(1.3).timeout
	check(you.react == "hit" and you.react_amount > 0.3, "it goes through them: they flinch (%s %.2f)" % [you.react, you.react_amount])
	await tree.create_timer(4.0).timeout
	check(is_zero_approx(you.react_amount) and _effect_named("Art") == null, "and stand again")
	# One that misses: no flinch.
	_show.play_line(BattleNarrationLine.new("x").with_special(ME, "施法「白光」").with_art(ME, &"cast/feeblebolt", YOU, false))
	await tree.create_timer(2.4).timeout
	check(_effect_named("Art") != null and is_zero_approx(you.react_amount) and _flash_colour(you) == Color.BLACK, "a bolt that misses: the light flies, nobody flinches")
	await tree.create_timer(2.5).timeout
	# 疗伤他人: about the one healed. A plain line with an art plays too.
	_show.play_line(BattleNarrationLine.new("x").with_art(ME, &"exert/lifeheal", YOU))
	art = _effect_named("Art")
	check(art != null and art.global_position.distance_to(_view.actors[YOU].global_position + you.position) < 0.05, "疗伤他人 (told as a plain line): its figure about the one healed")
	await tree.create_timer(4.5).timeout
	# One aimed at nobody there, one the table does not name, a perform.
	# An art that needs someone to be aimed at: none when its words failed (they name nobody) or
	# the one named is gone.
	check(not _show.play_art(BattleNarrationLine.new("x").with_art(ME, &"cast/netherbolt", &"gone", true)) and not _show.play_art(BattleNarrationLine.new("x").with_art(ME, &"cast/netherbolt")) and not _show.play_art(BattleNarrationLine.new("x").with_art(ME, &"exert/chillgaze")) and not _show.play_art(BattleNarrationLine.new("x").with_art(ME, &"exert/lifeheal")) and not _show.play_art(BattleNarrationLine.new("x").with_art(ME, &"cast/dun")), "a bolt, a gaze, 疗伤他人, 困 with nobody there to be aimed at: none")
	check(_show.effect_count() == 0, "and nothing of them left")
	var latest: Callable = func() -> Node3D:
		var found: Node3D = null
		for effect: Node3D in _show._effects:
			# By its mark, not its name: a second one under the same figure is named anew.
			if is_instance_valid(effect) and effect.has_meta(&"art"):
				found = effect
		return found
	var blocks_of: Callable = func(figure: Node3D) -> int: return -1 if figure == null else figure.find_children("*", "MeshInstance3D", true, false).size()
	# 意寒睨 at someone there: the two lines of sight; nobody flinches for it.
	check(_show.play_art(BattleNarrationLine.new("x").with_art(ME, &"exert/chillgaze", YOU)) and blocks_of.call(latest.call()) == 2 and _show.arts_waiting() == 0, "意寒睨: two lines of sight, no flinch of its own")
	# 召天将: the shaft of light only when someone came; its words alone otherwise.
	check(_show.play_art(BattleNarrationLine.new("x").with_art(ME, &"cast/invocation", &"", false)) and blocks_of.call(latest.call()) == 6, "召天将 that brought nobody: the slips of its words alone (%d)" % blocks_of.call(latest.call()))
	check(_show.play_art(BattleNarrationLine.new("x").with_art(ME, &"cast/invocation", &"", true)) and blocks_of.call(latest.call()) == 11, "one that brought someone: the shaft of light (%d)" % blocks_of.call(latest.call()))
	# 困 closes round the one it is cast at; 遁 is smoke where the caster stood, when it took them away.
	check(_show.play_art(BattleNarrationLine.new("x").with_art(ME, &"cast/dun", YOU, false)) and (latest.call() as Node3D).global_position.distance_to(_view.actors[YOU].global_position + you.position) < 0.05, "困: about the one it is cast at")
	check(not _show.play_art(BattleNarrationLine.new("x").with_art(ME, &"cast/dun_self", &"", false)), "遁 that failed: none")
	check(_show.play_art(BattleNarrationLine.new("x").with_art(ME, &"cast/dun_self", &"", true)) and blocks_of.call(latest.call()) == 14 and (latest.call() as Node3D).position.is_equal_approx(me.position), "遁 that took the caster away: smoke where it stood")
	check(_show.play_art(BattleNarrationLine.new("x").with_art(ME, &"conjure/silent_sense")) and (latest.call() as Node3D).position.is_equal_approx(me.position), "止念 plays over the caster")
	check(_show.play_art(BattleNarrationLine.new("x").with_art(YOU, &"exert/somethingnew")), "an exert the table does not name: its sort's art")
	check(not _show.play_art(BattleNarrationLine.new("x").with_art(ME, &"perform/hasten")) and not _show.play_art(BattleNarrationLine.new("x").with_art(&"nobody", &"exert/recover")), "a perform, or nobody to do it: none")
	# The fight over in the middle of one: the doer's stance let go, a bolt's wait dropped.
	_show.play_line(BattleNarrationLine.new("x").with_art(ME, &"cast/drainerbolt", YOU, true))
	await tree.create_timer(0.9).timeout
	check(me.react_amount > 0.5 and _show.arts_waiting() == 1, "mid-art: the stance held, the bolt on its way")
	_show.end()
	check(_show.effect_count() == 0 and _show.arts_waiting() == 0 and is_zero_approx(me.react_amount), "the end: nothing left, the stance let go")
	await tree.create_timer(1.6).timeout
	check(is_zero_approx(you.react_amount) and _flash_colour(you) == Color.BLACK, "and nobody flinches for a bolt that never came")
	_show.pace = 1.0
	TestFeel.restore()


## 战斗肢体: the fall's curve — nothing at first, flat at the end, a bounce on landing; rising eased.
func _fall_curve() -> void:
	check(is_zero_approx(WorldVoxelView.fall_turn(0.0, true)) and is_equal_approx(WorldVoxelView.fall_turn(1.0, true), 1.0) and is_equal_approx(WorldVoxelView.fall_turn(0.8, true), 1.0), "falling: from upright to flat, flat already as it lands")
	check(WorldVoxelView.fall_turn(0.9, true) < 0.95 and WorldVoxelView.fall_turn(0.4, true) < 0.3, "slow at first, a bounce on landing")
	check(is_zero_approx(WorldVoxelView.fall_turn(0.0, false)) and is_equal_approx(WorldVoxelView.fall_turn(1.0, false), 1.0) and is_equal_approx(WorldVoxelView.fall_turn(0.5, false), 0.5), "rising: eased both ways")


## The mode's word in blocks (owner 2026-11-09): each pixel of the pixel face one block, from
## the font's outlines (no rendering); a word the face cannot draw builds nothing.
func _mode_title(tree: SceneTree) -> void:
	var lethal: Array = BattleModeTitle.mask_of("死斗")
	var ink: int = 0
	for row: PackedByteArray in lethal:
		ink += row.count(1)
	check(lethal.size() >= 9 and lethal.size() <= 12 and (lethal[0] as PackedByteArray).size() == 24 and ink > 60, "死斗: two 12-pixel glyphs, %d rows, %d pixels of ink" % [lethal.size(), ink])
	check(BattleModeTitle.mask_of("").is_empty() and BattleModeTitle.mask_of("͸").is_empty(), "nothing, or a glyph the face lacks: no mask")
	var title := BattleModeTitle.new()
	tree.root.add_child(title)
	check(title.present("切磋", CombatEncounterMode.Value.SPAR) and title.built() and title.block_count() > 40, "切磋 builds (%d blocks)" % title.block_count())
	check(not title.present("", -1) and not title.built(), "an empty word: nothing built (the Label shows)")
	title.queue_free()


# --- fixtures -------------------------------------------------------------------------------


## Two figures a unit and a half apart along z, each a box under an actor node (`people`: a
## real person), in a view that is only their holder (no map).
func _setup(tree: SceneTree, people: bool = false) -> void:
	_root = Node3D.new()
	_root.name = "SceneShowTest"
	tree.root.add_child(_root)
	_view = WorldVoxelView.new()
	for pair: Array in [[ME, Vector3(0, 0, 0)], [YOU, Vector3(0, 0, 1.5)]]:
		var actor := Node3D.new()
		actor.name = String(pair[0])
		actor.position = pair[1]
		_root.add_child(actor)
		_view.actors[pair[0]] = actor
		if people:
			var person := Person.new()
			person.name = "Model"
			person.configure({"coat": "397c87", "prop": "sword_waist"})
			actor.add_child(person)
			continue
		var model := Node3D.new()
		model.name = "Model"
		actor.add_child(model)
		var body := MeshInstance3D.new()
		body.mesh = BoxMesh.new()
		body.position = Vector3(0, 0.9, 0)
		model.add_child(body)
	_show = BattleSceneShow.new()
	_show.impact.connect(func(_line: BattleNarrationLine, power: float, fatal: bool) -> void: _impacts.append([power, fatal]))
	_root.add_child(_show)


func _teardown(tree: SceneTree) -> void:
	if _root != null:
		_root.queue_free()
		_root = null
	if _view != null:
		_view.free()
		_view = null


func _model(id: StringName) -> Node3D:
	return _view.actors[id].get_child(0) as Node3D


func _ghost() -> Node3D:
	return _effect_named("Afterimage")


## The felling blow's slow motion off (a pace of 1), and as the data has it again.
func _slow_motion(on: bool) -> void:
	var slowing: Dictionary = BattleArena.data()["impact"]["burst"]["slow"]
	if not on:
		_slow_pace = float(slowing["pace"])
	slowing["pace"] = _slow_pace if on else 1.0


## What is seen of a blow's moment from now on, frame by frame (战斗观感 B): the slowest pace of
## the show and of the falls, whether the camera shook, the ground was thrown out, light was
## gathered.
func _watch_moment(tree: SceneTree) -> Dictionary:
	var seen: Dictionary = {"pace": 1.0, "fall": 1.0, "shook": false, "shock": false, "gather": false, "ghosts": 0}
	_watch = func() -> void:
		seen["pace"] = minf(float(seen["pace"]), _show.pace_now())
		seen["fall"] = minf(float(seen["fall"]), _view.fall_pace)
		seen["shook"] = bool(seen["shook"]) or _view.shaking()
		seen["shock"] = bool(seen["shock"]) or _effect_named("Shock") != null
		seen["gather"] = bool(seen["gather"]) or _effect_named("GatherLight") != null
	tree.process_frame.connect(_watch)
	return seen


func _unwatch(tree: SceneTree) -> void:
	if _watch.is_valid() and tree.process_frame.is_connected(_watch):
		tree.process_frame.disconnect(_watch)
	# (Let go of: it holds this suite, which holds it.)
	_watch = Callable()


func _effect_named(name: String) -> Node3D:
	for effect: Node3D in _show._effects:
		if is_instance_valid(effect) and effect.name == name:
			return effect
	return null


static func _flash_colour(model: Node3D) -> Color:
	if not model.has_meta("battle_flash"):
		return Color.BLACK
	var overlay := model.get_meta("battle_flash") as StandardMaterial3D
	return overlay.albedo_color if overlay != null else Color.BLACK


static func _parts_overlaid(model: Node3D) -> int:
	var count: int = 0
	for part: GeometryInstance3D in BattleSceneShow._parts(model):
		if part.material_overlay != null:
			count += 1
	return count


static func _blow(outcome: int, tag: StringName, ring: int) -> BattleNarrationLine:
	return BattleNarrationLine.new("x", 10 if outcome == Outcome.HIT else -1).with_blow(ME, YOU, "招", outcome, BattleVitalityBar.Band.LIGHT).with_ring(tag, ring).with_beat(1, ME)


## A plain blow of `actor` at `target`, struck with the weapon of `skill`.
static func _strike(actor: StringName, target: StringName, outcome: int, skill: StringName) -> BattleNarrationLine:
	return BattleNarrationLine.new("x", 10 if outcome == Outcome.HIT else -1).with_blow(actor, target, "招", outcome, BattleVitalityBar.Band.LIGHT).with_ring(&"", 0).with_arms(skill, "瘀伤").with_beat(1, actor)


func check(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append("battle scene show: " + message)
