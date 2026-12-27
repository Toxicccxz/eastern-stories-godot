extends RefCounted

## Continuous 请教, 练习 and 打坐 in a running Snow session (DECISIONS「连续修炼」): a run
## is the same commands one by one (the whole save, RNG included, equals the single
## buttons pressed as often), told in a summary instead of each step's lines; it stops
## on gin about to be spent for nothing, too little combat_exp, potential spent, a level,
## kee short, practice progress full, no gain, the bottleneck, a maximum up, a fall,
## a fight, 停止 / B and the page going away; the plates dark and the focus stays on 停止
## while it runs; under the pseudo-locale every line and label is translated.
## The 请教 page sells whole levels (请教一页 二; DECISIONS「只学整级」): with no rest to take, a
## level the 精 at hand does not pay has no plate, so the run that stops for 精 is asked of the
## run itself here.
## TEST-ONLY fixtures, marked where used: gin/kee/sen, combat_exp, potential and skill
## levels set directly; 自动歇 off throughout (pacing training_auto_rest false, as ES2 and before:
## a run stops for 精, 气 or 神 short; the run resting by itself is training_auto_rest_test's).
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const SCHOOL: StringName = &"snow.school_compound.schoolhall.master"

var _count: int = 0
var _failures: Array[String] = []
var _session: WorldSessionController
var _player: WorldPlayerRuntimeState
var _state: CharacterState
var _hud: SharedGameplayUI
var _school: TeacherService


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var pacing: PacingDefinition = GameContent.catalog().pacing()
	var auto_before: bool = pacing.training_auto_rest
	pacing.with_rest(pacing.rest_world_scale, pacing.rest_limit_seconds, false) # TEST-ONLY: 自动歇 off
	_session = Work.create_session(tree)
	await tree.process_frame
	await _to_snow(tree)
	_player = _session.player_runtime()
	_state = _player.state
	_hud = _session.shared_ui()
	var map: WorldMapController = MapPlaces.enter(_session, &"snow.schoolhall", &"snow.schoolhall.master.1")
	_check(map != null and _beside(map, &"snow.schoolhall", &"snow.schoolhall.master.1"), "in the hall")
	await tree.physics_frame
	# The HUD binds the hall's map on its next frame (it closes what is open on a new map).
	await tree.process_frame
	await tree.process_frame
	_school = map.service(SCHOOL) as TeacherService
	_school.request_apprentice()
	_check(_state.family.family_id == &"family.fonxan", "apprenticed to 柳淳风")
	# The 拜师 card over the world (前两小时 A) would hold world time and take the focus until 继续.
	_hud.life_overlay.go_on()
	_test_learn_until_gin_would_be_wasted()
	await _test_same_as_single_learns(tree)
	_test_learn_stops()
	_test_interrupted_and_cancelled()
	_test_practice()
	_test_cultivation()
	await _test_while_running(tree)
	_test_pseudo_locale()
	pacing.with_rest(pacing.rest_world_scale, pacing.rest_limit_seconds, auto_before)
	_session.free()
	await tree.process_frame
	await _test_narrow_band(tree)
	return {"assertions": _count, "failures": _failures}


## A rest with a target is a long sentence. Keep it, the ink and 停止 inside after resizing.
func _test_narrow_band(tree: SceneTree) -> void:
	var screen := SubViewport.new()
	screen.size = Vector2i(1440, 810)
	tree.root.add_child(screen)
	var progress := TrainingProgress.new()
	screen.add_child(progress)
	progress._build_band()
	progress.band.visible = true
	var sitting := TrainingLeg.new()
	sitting.title = "打坐到 112"
	sitting.form = {"form": TrainingShow.FORM_SIT}
	sitting.ink_from = 100.0
	sitting.ink_to = 112.0
	sitting.by_levels = false
	progress.hud.turn_to(sitting)
	progress.hud.say("连续打坐：已做 13 次，歇息中……".repeat(4))
	for size: Vector2i in [Vector2i(960, 540), Vector2i(1440, 810)]:
		screen.size = size
		for frame: int in 6:
			await tree.process_frame
		var room := screen.get_visible_rect()
		_check(room.encloses(progress.hud.note.get_global_rect()) and room.encloses(progress.hud.ink.get_global_rect()) and room.encloses(progress.band_stop.get_global_rect()) and not progress.hud.note.get_global_rect().intersects(progress.band_stop.get_global_rect()), "the long count, the ink and 停止 fit on %s" % size)
		if size.x == 960:
			_check(progress.hud.note.get_line_count() > 1, "the long count wraps on a small canvas")
	screen.free()


## A run of lessons with no rest to take: three lessons, then it stops before the fourth would
## take the gin left for nothing; one summary in the log. The page does not sell that: with 精 for
## three lessons of a level that takes more, the tile has no plate and says why.
func _test_learn_until_gin_would_be_wasted() -> void:
	_lesson_ready(&"sword", 10)
	var cost: int = _cost()
	_state.essence.current = cost * 3 + 5 # TEST-ONLY: three lessons and 5 over
	_school.interact()
	var page: TeacherPanel = _school.ui
	var tile: TeachBoard.Tile = TestTeachPage.choose(page, &"sword")
	_check(page.panel.visible and page.board.unrested and tile.lesson and tile.price > 3 and tile.worn and not tile.paid and tile.mark == TeachBoard.Mark.TOP, "the page: a level of %d lessons, 精 for three and no rest to take: not for sale" % tile.price)
	_check(not page.tile_plates.visible and page.why_text.visible and page.why_text.text == "累了：歇过才往上得去" and not TestTeachPage.learn_level(page, &"sword") and not TestTeachPage.to_top(page, &"sword"), "no plate under it, and why: %s" % page.why_text.text)
	_check(_state.progression.potential_spent == 0 and _state.essence.current == cost * 3 + 5, "nothing spent by looking")
	page.close_panel()
	var spent: int = _state.progression.potential_spent
	var learned: int = _state.skills.learned_progress(&"sword")
	var logged: int = _hud.log_lines().size()
	var lines: Array[String] = _learn_run(&"sword")
	_check(_state.essence.current == 5 and _state.progression.potential_spent == spent + 3, "three lessons, the last 5 gin kept (learn.c would take them): gin %d" % _state.essence.current)
	var gain: int = _state.skills.learned_progress(&"sword") - learned
	var expected: Array[String] = [
		"你向柳淳风请教「基本剑法」3 次：基本剑法进度 +%d，精 -%d，潜能 -3。" % [gain, cost * 3],
		"停下：精不够了。请教一次耗精 %d，精须多于此数（你还有 5）。精要时间才回得来，窗口开着时间不走：到武学页点「歇到回满」歇一会儿再来；学了内功的，也可以在那里运功恢复精。" % cost,
	]
	_check(lines == expected and _hud.log_lines().slice(logged) == expected, "the log has the summary and why it stopped, no lesson's lines: %s" % [_hud.log_lines().slice(logged)])
	_check(_school.last_lines == expected, "and they are the teacher's last lines")
	# With 精 for the whole level the plate is there, and its price is what the run spends.
	_lesson_ready(&"sword", 2)
	_school.interact()
	tile = TestTeachPage.choose(page, &"sword")
	var price: int = tile.price
	_check(tile.paid and not tile.worn and tile.mark == TeachBoard.Mark.RISES and price > 0 and page.one_plate.price == price, "a level 精 pays: 「学一级 ◇%d」" % price)
	_check(page.one_plate.time_text == "不耗时", "a lesson without a rest takes no game time")
	_check(TestTeachPage.learn_level(page, &"sword") and not page.progress.running() and _state.skills.raw_level(&"sword") == 3 and _state.progression.potential_spent == price, "pressed: a level for the plate's price: %d spent" % _state.progression.potential_spent)
	_check(page.result_text.visible and page.result_text.text.begins_with("基本剑法到了 3 级 · 花 %d 潜能" % price) and not page.big_plate.disabled, "told under the tiles, the plates back: %s" % page.result_text.text)
	page.close_panel()


## A run changes the world exactly as the single 请教 pressed as many times: the whole
## save (skills, gin, potential, the teacher's sen, the RNG) is the same.
func _test_same_as_single_learns(tree: SceneTree) -> void:
	_lesson_ready(&"sword", 15)
	_state.essence.current = _cost() * 6 + 1 # TEST-ONLY
	# Continue is ES2's login and recomputes the maxima (race/human.c): applied first.
	CharacterDerivedValues.refresh_human_player_maxima(_state, _player.facts.age)
	var before: GameSaveSnapshot = Work.capture(_session)
	var run := PlayerTrainingRun.learn(_session, _school, &"sword")
	run.run_to_end()
	var taken: int = run.training.steps + (1 if run.training.stop == TrainingRun.Stop.REFUSED else 0)
	_check(taken == 6 and run.training.stop == TrainingRun.Stop.WASTE_ESSENCE, "six lessons: %d, stop %d" % [taken, run.training.stop])
	var after: GameSaveSnapshot = Work.capture(_session)
	var fresh: WorldSessionController = _restored(tree, before)
	_check(fresh != null, "the save before the run restores")
	if fresh == null:
		return
	var teacher := (fresh.active_map() as WorldMapController).service(SCHOOL) as TeacherService
	for lesson: int in taken:
		teacher.request_learn(&"sword")
	var singles: GameSaveSnapshot = Work.capture(fresh)
	_check(GameSaveJsonCodec.encode(singles).text == GameSaveJsonCodec.encode(after).text, "the run's save is the single lessons' save")
	_check(Work.rng_state(fresh) == Work.rng_state(_session), "the same draws")
	fresh.free()
	# This session's HUD binds its map again.
	await tree.process_frame
	await tree.process_frame


func _test_learn_stops() -> void:
	# A level: the next lesson's gain passes (10 + 1)^2.
	_lesson_ready(&"sword", 10)
	_state.skills.set_learned_progress(&"sword", 121) # TEST-ONLY
	var lines: Array[String] = _learn_run(&"sword")
	_check(_state.skills.raw_level(&"sword") == 11 and lines.size() == 2 and lines[0].begins_with("你向柳淳风请教「基本剑法」1 次：基本剑法 10→11 级，精 -") and lines[1] == "你的「基本剑法」进步了！", "a level stops the run: %s" % [lines])
	# Potential: two lessons, then learn.c's own line.
	_lesson_ready(&"sword", 11)
	_state.progression.potential_spent = _state.progression.potential - 2 # TEST-ONLY
	lines = _learn_run(&"sword")
	_check(lines.size() == 2 and lines[0].begins_with("你向柳淳风请教「基本剑法」2 次：") and lines[1] == "你的潜能已经发挥到极限了，没有办法再成长了。", "potential spent: %s" % [lines])
	# combat_exp below 11^3/10 = 133: no lesson, no gin.
	_lesson_ready(&"sword", 11)
	_state.progression.combat_experience = 132 # TEST-ONLY
	var gin: int = _state.essence.current
	lines = _learn_run(&"sword")
	_check(lines == ["停下：实战经验不足。「基本剑法」11 级要再学，须实战经验 ≥ 133（你 132）。"] and _state.essence.current == gin, "too little combat_exp, gin kept: %s" % [lines])
	_state.progression.combat_experience = 2000 # TEST-ONLY


func _test_interrupted_and_cancelled() -> void:
	_lesson_ready(&"sword", 11)
	var run := PlayerTrainingRun.learn(_session, _school, &"sword")
	_check(run.step(), "a lesson")
	_check(_player.set_life_status(CharacterRuntimeLifeStatus.Value.UNCONSCIOUS), "the player falls")
	_check(not run.step() and run.training.stop == TrainingRun.Stop.INTERRUPTED and run.training.steps == 1, "a fall stops the run")
	_player.set_life_status(CharacterRuntimeLifeStatus.Value.ACTIVE)
	_check(ColoredLine.texts(run.finish()).back() == "停下：你被打断了。", "and says so")
	run = PlayerTrainingRun.learn(_session, _school, &"sword")
	_player.relationship.add_opponent(&"opponent")
	_check(not run.step() and run.training.stop == TrainingRun.Stop.INTERRUPTED and run.training.steps == 0, "a fight: no lesson")
	_player.relationship.remove_opponent(&"opponent")
	run = PlayerTrainingRun.learn(_session, _school, &"sword")
	run.step()
	run.cancel()
	_check(not run.step() and run.training.steps == 1 and ColoredLine.texts(run.finish()).back() == "你停了下来。", "停止 after a lesson")


## 练习 with no rest to take: 柳家拳 until kee is short (its own line); in weak mode with this level's
## progress full, nothing (kee kept). The 武学 page's plate says so before anything is pressed: it
## goes on to whole levels only (DECISIONS「一行一块牌」).
func _test_practice() -> void:
	_state.skills.set_raw_level(&"unarmed", 20) # TEST-ONLY
	_state.skills.set_raw_level(&"liuh-ken", 10) # TEST-ONLY
	_state.skills.set_learned_progress(&"liuh-ken", 0)
	_state.skills.map_skill(&"unarmed", &"liuh-ken")
	_heal()
	_state.vitality.current = 100 # TEST-ONLY: three practices of 30
	_hud.open_martial_arts()
	var page: MartialArtsPage = _hud.martial_arts_page()
	var plate: MartialPlate = TestArts.practice(page, &"liuh-ken")
	_check(TestArts.dark(plate) and plate.plate.text == "练习" and plate.note.text == "这一级一口气上不去：中途得歇", "all the 气 there is is not a level's worth, and nothing rests by itself: " + TestArts.words(plate))
	var lines: Array[String] = _practise()
	_check(lines.size() == 2 and lines[0] == "你练习柳家拳 3 次：柳家拳进度 +15，气 -90。" and lines[1] == "你的体力不够了，休息一下再练吧。", "three practices of 20/5 + 1, then liuh-ken's line: %s" % [lines])
	_heal()
	_state.vitality.current = 40 # TEST-ONLY: one practice, which is a level's last
	_state.skills.set_learned_progress(&"liuh-ken", 117)
	plate = TestArts.practice(page, &"liuh-ken")
	_check(plate.plate.text == "练到 11 级" and not plate.time.visible and plate.note.text == "歇不得：只够练到 11 级", "one level is paid for with what is at hand: " + TestArts.words(plate))
	_check(TestArts.press(plate) and _state.skills.raw_level(&"liuh-ken") == 11, "and pressed it is had")
	lines = ColoredLine.texts(_session.martial_arts().last_lines)
	_check(lines[-1] == "「柳家拳」到 11 级了，收手。" and page.feedback.text == "\n".join(lines), "the page repeats the run's lines: %s" % [lines])
	_state.skills.set_raw_level(&"liuh-ken", 10) # TEST-ONLY
	_state.skills.set_raw_level(&"unarmed", 10) # TEST-ONLY: weak mode
	_state.skills.set_learned_progress(&"liuh-ken", 122)
	_heal()
	var kee: int = _state.vitality.current
	plate = TestArts.practice(page, &"liuh-ken")
	_check(TestArts.dark(plate) and plate.note.text == "练习越不过基本拳脚：基本拳脚先往上，它才练得动", "as high as 基本拳脚: " + TestArts.words(plate))
	lines = _practise()
	_check(lines == ["停下：「柳家拳」这一级的进度已经攒满。先把基本拳脚提高到 11 级，再练才有长进。"] and _state.vitality.current == kee, "weak mode, progress full: %s" % [lines])
	# Too little kee as well: the single practice's own refusal comes first.
	_state.vitality.current = 10 # TEST-ONLY
	lines = _practise()
	_check(lines == ["你的体力不够了，休息一下再练吧。"], "kee short before progress full: %s" % [lines])
	_hud.dismiss_current_panel()


## A run of 练习 with 拳脚 asked by itself (no plate), all at once: its lines.
func _practise() -> Array[String]:
	return ColoredLine.texts(PlayerTrainingRun.practice(_session, &"unarmed").run_to_end())


## 打坐 with no rest to take: as far as the kee at hand goes; on to the bottleneck; at it, only the
## store to fill; and nothing where no sitting would grow anything.
func _test_cultivation() -> void:
	_state.skills.set_raw_level(&"force", 5) # TEST-ONLY
	_state.skills.set_raw_level(&"fonxanforce", 1)
	_state.skills.map_skill(&"force", &"fonxanforce")
	_state.attributes.constitution = 25 # TEST-ONLY: 30 kee gains 30 * 30 / 300 = 3
	_state.recovery.inner_force.maximum = 30
	_state.recovery.inner_force.current = 0
	_heal()
	_state.vitality.current = 95 # TEST-ONLY
	_hud.open_martial_arts()
	var page: MartialArtsPage = _hud.martial_arts_page()
	var plate: MartialPlate = TestArts.sitting(page)
	var kind: TrainingRun.Kind = TrainingRun.Kind.EXERCISE
	# 气 95 at 10 kee for 6 内力: 57, under the 61 the maximum rises over (exercise.c).
	_check(TestArts.dark(plate) and plate.plate.text == "打坐" and plate.note.text == "累了：歇过才往上得去" and page.force_text.text == "内力 0 / 30", "what is at hand raises nothing, and nothing rests by itself: " + TestArts.words(plate))
	_state.recovery.inner_force.current = 20
	plate = TestArts.sitting(page)
	var offer: CultivationOffer = _session.martial_arts().cultivation_offer(kind)
	var told: CultivationEstimate = offer.estimate(50)
	var sittings: int = offer.estimate(told.maximum).sittings
	_check(told.tired and told.maximum > 30 and told.maximum < 50 and plate.plate.text == "打坐到 %d" % told.maximum and not plate.time.visible and plate.note.text == "歇不得：只够到 %d" % told.maximum, "with some 内力 it does: " + TestArts.words(plate))
	_check(TestArts.press(plate) and _state.recovery.inner_force.maximum == told.maximum, "pressed, it is what it said: %d" % _state.recovery.inner_force.maximum)
	var lines: Array[String] = ColoredLine.texts(_session.martial_arts().last_lines)
	_check(lines[0].begins_with("你打坐 %d 次：" % sittings) and sittings <= told.sittings and lines[-1] == "内力上限到 %d 了，收手。" % told.maximum, "no sitting past it for nothing: %s" % [lines])
	_heal()
	_state.recovery.inner_force.maximum = 49 # TEST-ONLY: below the cap of (5 + 3 / 5) * 10 = 50
	_state.recovery.inner_force.current = 98
	plate = TestArts.sitting(page)
	_check(plate.plate.text == "打坐到 50" and TestArts.press(plate) and _state.recovery.inner_force.maximum == 50 and page.sheet_open() == page.compact(), "one more to the bottleneck: " + TestArts.words(plate))
	lines = ColoredLine.texts(_session.martial_arts().last_lines)
	_check(lines[0].begins_with("你打坐 1 次：") and lines.has("你的内力增强了！") and lines[-1] == "内力上限到 50 了，眼下只能到这里。再往上，得先把基本内功学上去。", "and why it ends there: %s" % [lines])
	_check(TestArts.dark(plate) and plate.plate.text == "打坐" and plate.note.text == "最大内力已到瓶颈（50），先提高基本内功", "at the bottleneck: " + TestArts.words(plate))
	# The store holds twice its maximum: the quieter plate fills it (the maximum stays).
	_heal()
	var fill: MartialPlate = TestArts.sitting(page, kind, true)
	told = _session.martial_arts().cultivation_offer(kind).estimate(CultivationOffer.FILL)
	_check(TestArts.lit(fill) and fill.plate.text == "内力蓄到 %d" % told.current and fill.plate.tooltip_text == "内力可以蓄过上限，最多到上限的两倍。\n运功疗伤要比上限多出 50 点内力。", "and what it can still do: %s (%s)" % [TestArts.words(fill), fill.plate.tooltip_text])
	_check(TestArts.press(fill) and _state.recovery.inner_force.maximum == 50 and _state.recovery.inner_force.current == told.current and told.current > 90, "filled: %d of 50" % _state.recovery.inner_force.current)
	_check(not fill.visible, "full: nothing to fill any more (%s)" % TestArts.words(fill))
	# Under 50 points of 内力 运功疗伤 could never be paid: filling it is no use, and not offered.
	_state.recovery.inner_force.maximum = 49
	_state.recovery.inner_force.current = 10
	_check(not TestArts.sitting(page, kind, true).visible, "a small 内力 has the one plate")
	# A press that comes to a card with nothing to do (the state moved under it) does nothing.
	_state.recovery.inner_force.maximum = 50
	var kee: int = _state.vitality.current
	page._sit(kind, false)
	_check(not page.progress.running() and _state.vitality.current == kee and _state.recovery.inner_force.current == 10, "at the bottleneck 打坐 takes nothing")
	_hud.dismiss_current_panel()


## With the feel on: steps come apart, the plates dark, 停止 holds the focus, B stops the
## run; leaving the 武学 tab stops 打坐.
func _test_while_running(tree: SceneTree) -> void:
	TestFeel.use()
	# TEST-ONLY: low enough that the 精 at hand pays several whole levels with no rest.
	_lesson_ready(&"sword", 2)
	_school.interact()
	var panel: TeacherPanel = _school.ui
	var tile: TeachBoard.Tile = TestTeachPage.choose(panel, &"sword")
	var far: LearnEstimate = panel.board.to_top(tile)
	_check(far != null and far.lessons >= 5 and TestTeachPage.shows(panel, panel.top_plate) and panel.top_plate.price == far.lessons, "「学到 %d 级 ◇%d」 is there: a run of several lessons" % [far.level if far != null else 0, far.lessons if far != null else 0])
	panel.top_plate.grab_focus()
	panel.top_plate.pressed.emit()
	_check(panel.progress.running() and panel.progress.visible and panel.progress.get_parent() == panel.zone, "the run goes on, shown under the tiles")
	_check(panel.get_viewport().gui_get_focus_owner() == panel.progress.stop_button, "停止 has the focus")
	_check(panel.big_plate.disabled and panel.one_plate.disabled and panel.top_plate.disabled and not panel.tile_plates.visible and panel.apprentice_button.disabled, "nothing else can be pressed")
	for frame: int in 30:
		await tree.process_frame
	_check(panel.progress.status.text.begins_with("学「基本剑法」：已做 "), "it counts, under the plate's own word: " + panel.progress.status.text)
	# 练功演出: once a step is taken the window stands aside and the band's 停止 has the keys.
	_check(panel.progress.staged() and panel.get_viewport().gui_get_focus_owner() == panel.progress.band_stop, "停止 keeps the focus (the band's, the window aside)")
	var back := InputEventAction.new()
	back.action = &"ui_cancel"
	back.pressed = true
	panel.progress._input(back)
	_check(not panel.progress.running() and panel.progress.last_stop == TrainingRun.Stop.CANCELLED and not panel.progress.visible, "B stops it")
	_check(panel.result_text.visible and panel.result_text.text.ends_with("你停了下来。") and not panel.big_plate.disabled, "stopped and said so, the plates back: " + panel.result_text.text)
	_check(panel.get_viewport().gui_get_focus_owner() == panel.grid.tiles[&"sword"], "the focus back on the tile it was asked from")
	# The pause: the panel closes (its NPC out of reach while the tree is paused, as
	# before), so the run stops there, after the steps it took; none is lost.
	_lesson_ready(&"sword", 2)
	TestTeachPage.to_top(panel, &"sword")
	_check(panel.progress.running(), "again")
	tree.paused = true
	await tree.process_frame
	_check(not panel.progress.running() and panel.progress.last_stop == TrainingRun.Stop.CANCELLED and _school.last_lines.back() == "你停了下来。", "the pause closes the panel and stops the run: %s" % [_school.last_lines])
	tree.paused = false
	await tree.process_frame
	panel.close_panel()
	_heal()
	_hud.open_martial_arts()
	var page: MartialArtsPage = _hud.martial_arts_page()
	_state.skills.set_raw_level(&"force", 500) # TEST-ONLY: a long way to its bottleneck
	_state.recovery.inner_force.maximum = 60
	_state.recovery.inner_force.current = 0
	var sitting: MartialPlate = TestArts.sitting(page)
	var said: String = sitting.plate.text
	_check(TestArts.press(sitting), "打坐's plate: " + TestArts.words(sitting))
	_check(page.progress.running() and sitting.plate.disabled and sitting.plate.text == said and page.fillings[TrainingRun.Kind.EXERCISE].plate.disabled and page.enforce_button.disabled, "打坐 runs, every plate dark and as it was: " + TestArts.words(sitting))
	_check(page.progress.get_index() == sitting.get_index() + 1, "its bar under its own plate")
	var run: PlayerTrainingRun = page.progress._run
	page.set_compact(true)
	_check(page.sheet_open() and page.progress._run == run and page.progress.stop_button.has_focus(), "shrinking keeps the same 打坐 and its 停止 on the sheet")
	page.set_compact(false)
	_check(page.progress._run == run and page.progress.is_visible_in_tree(), "the same run continues beside the chart on widening")
	_hud.menu.show_tab(GameMenu.Tab.CHARACTER)
	_check(not page.progress.running() and ColoredLine.texts(_session.martial_arts().last_lines).back() == "你停了下来。", "another tab stops it")
	# A run started further down shows under its own row (the bar sat above it).
	_hud.menu.show_tab(GameMenu.Tab.MARTIAL_ARTS)
	_heal()
	# 冥思 is there once there is 法力 (DECISIONS「数值用到才出现」); its card shows then.
	_state.recovery.mana.maximum = 10 # TEST-ONLY
	_state.skills.set_raw_level(&"spells", 100)
	var meditating: MartialPlate = TestArts.sitting(page, TrainingRun.Kind.MEDITATE)
	_check(TestArts.press(meditating) and meditating.is_visible_in_tree() and page.progress.running() and page.progress.get_index() == meditating.get_index() + 1, "冥思's bar under 冥思's plate")
	page.progress.stop()
	_state.skills.remove_skill(&"spells")
	_state.skills.set_raw_level(&"force", 5)
	_hud.dismiss_current_panel()
	TestFeel.restore()


## Under the pseudo-locale a run's lines and the panel's words are all translated.
func _test_pseudo_locale() -> void:
	var translation: Translation = PseudoLocale.translation()
	var locale: String = TranslationServer.get_locale()
	TranslationServer.add_translation(translation)
	TranslationServer.set_locale(PseudoLocale.CODE)
	_lesson_ready(&"sword", 11)
	_state.essence.current = _cost() * 2 + 1 # TEST-ONLY
	_learn_run(&"sword")
	var untranslated: Array[String] = []
	for line: String in _school.last_lines:
		if not PseudoLocale.untranslated(line).is_empty():
			untranslated.append(line)
	_check(_school.last_lines.size() == 2 and untranslated.is_empty(), "the run's lines are translated: %s" % [untranslated if not untranslated.is_empty() else _school.last_lines])
	# The page: a tile with no rest to take and 精 short, then one with its plates.
	_school.interact()
	var page: TeacherPanel = _school.ui
	for level: int in [11, 2]:
		_lesson_ready(&"sword", level)
		if level == 11:
			_state.essence.current = _cost() * 2 + 1 # TEST-ONLY
		TestTeachPage.choose(page, &"sword")
		var words: Array[String] = [page.potential_text.words, page.experience_text.words, page.big_plate.word]
		# A plate that is not up keeps the word it last had.
		for plate: TeachPlate in [page.one_plate, page.top_plate]:
			if page.tile_plates.visible and plate.visible:
				words.append(plate.word)
		if page.aside_text.visible:
			words.append(page.aside_text.text)
		var left: Array[String] = VisibleTextScan.untranslated(page.panel)
		for word: String in words:
			if not PseudoLocale.untranslated(word).is_empty():
				left.append(word)
		_check((level == 2) == page.tile_plates.visible and left.is_empty(), "the page's words at level %d: %s" % [level, left])
	_school.ui.close_panel()
	_hud.open_martial_arts()
	_check(VisibleTextScan.untranslated(_hud.martial_arts_page()).is_empty(), "the 武学 page: %s" % [VisibleTextScan.untranslated(_hud.martial_arts_page())])
	_hud.dismiss_current_panel()
	TranslationServer.set_locale(locale)
	TranslationServer.remove_translation(translation)


## learn <skill> from 柳淳风 again and again; the lines.
func _learn_run(skill_id: StringName) -> Array[String]:
	return ColoredLine.texts(PlayerTrainingRun.learn(_session, _school, skill_id).run_to_end())


## TEST-ONLY: the skill at `level` with no progress, gin/kee/sen full, the teacher rested,
## potential and combat_exp to spare.
func _lesson_ready(skill_id: StringName, level: int) -> void:
	_state.skills.set_raw_level(skill_id, level)
	_state.skills.set_learned_progress(skill_id, 0)
	_heal()
	var teacher: CharacterState = _school.npc.character_state
	teacher.spirit.current = teacher.spirit.maximum
	_state.progression.potential = 1000
	_state.progression.potential_spent = 0
	# learn.c gains random(int + combat_exp / (1000 + combat_exp / 1000)): about int with 2000.
	_state.progression.combat_experience = 2000


## learn.c's gin cost for a skill already begun.
func _cost() -> int:
	return LearnService.base_essence_cost(_school.npc.character_state.attributes.intelligence, _state.attributes.intelligence)


## TEST-ONLY: gin, kee and sen full.
func _heal() -> void:
	for resource: CharacterResourceState in [_state.essence, _state.vitality, _state.spirit]:
		resource.effective = resource.maximum
		resource.current = resource.maximum


func _restored(tree: SceneTree, snapshot: GameSaveSnapshot) -> WorldSessionController:
	var decoded: GameSaveResult = GameSaveJsonCodec.decode(GameSaveJsonCodec.encode(snapshot).text)
	if not decoded.succeeded():
		return null
	var restored: OldPineWorldRestoreResult = OldPineWorldRestoreService.build_candidate(decoded.snapshot, tree.root)
	if not restored.succeeded():
		return null
	var fresh: WorldSessionController = restored.candidate
	return fresh if fresh.activate_restore_candidate() else null


func _to_snow(tree: SceneTree) -> void:
	for _step: int in range(400):
		MapRoute.press_toward(_session.active_map().runtime_player_body(), Vector2.RIGHT)
		await tree.physics_frame
		if _session.active_map_id() == &"snow.outdoor":
			break
	MapPlaces.release()
	await tree.physics_frame
	_session.set_process(false)
	_check(_session.active_map_id() == &"snow.outdoor", "out of the Inn")


func _beside(map: WorldMapController, zone_id: StringName, point_id: StringName) -> bool:
	var marker: WorldSpawnMarker2D = map.resolve_spawn_marker(point_id)
	if marker == null:
		return false
	for offset: Vector2 in [Vector2(0, 48), Vector2(48, 0), Vector2(-48, 0), Vector2(0, -48), Vector2(40, 40), Vector2(-40, 40)]:
		if MapPlacementValidator.is_valid_character_position(map, zone_id, marker.global_position + offset):
			map.runtime_player_body().global_position = marker.global_position + offset
			return _player.set_world_location(map.location_for_zone(zone_id))
	return false


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append("training continuous: " + label)
