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


## A rest with a target adds a long sentence. Keep the whole bar and 停止 inside after resizing.
func _test_narrow_band(tree: SceneTree) -> void:
	var screen := SubViewport.new()
	screen.size = Vector2i(1440, 810)
	tree.root.add_child(screen)
	var progress := TrainingProgress.new()
	screen.add_child(progress)
	progress._build_band()
	progress.band.visible = true
	progress.band_status.text = "连续打坐：已做 13 次，歇息中……".repeat(4)
	for size: Vector2i in [Vector2i(960, 540), Vector2i(1440, 810)]:
		screen.size = size
		for frame: int in 6:
			await tree.process_frame
		var room := screen.get_visible_rect()
		_check(room.encloses(progress.band_status.get_global_rect()) and room.encloses(progress.band_bar.get_global_rect()) and room.encloses(progress.band_stop.get_global_rect()), "the long count, bar and 停止 fit on %s" % size)
		if size.x == 960:
			_check(progress.band_status.get_line_count() > 1, "the long count wraps on a small canvas")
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


## 连续练习 on the 武学 page: 柳家拳 until kee is short (its own line); in weak mode with this
## level's progress full, nothing (kee kept).
func _test_practice() -> void:
	_state.skills.set_raw_level(&"unarmed", 20) # TEST-ONLY
	_state.skills.set_raw_level(&"liuh-ken", 10) # TEST-ONLY
	_state.skills.set_learned_progress(&"liuh-ken", 0)
	_state.skills.map_skill(&"unarmed", &"liuh-ken")
	_heal()
	_state.vitality.current = 100 # TEST-ONLY: three practices of 30
	_hud.open_martial_arts()
	var page: MartialArtsPage = _hud.martial_arts_page()
	_check(page.buttons.has("practice_run:unarmed") and page.buttons["practice_run:unarmed"].text == "连续练习", "连续练习 beside 练习")
	page.buttons["practice_run:unarmed"].pressed.emit()
	var lines: Array[String] = ColoredLine.texts(_session.martial_arts().last_lines)
	_check(lines.size() == 2 and lines[0] == "你练习柳家拳 3 次：柳家拳进度 +15，气 -90。" and lines[1] == "你的体力不够了，休息一下再练吧。", "three practices of 20/5 + 1, then liuh-ken's line: %s" % [lines])
	_check(page.feedback.text == "\n".join(lines), "the page repeats them")
	_state.skills.set_raw_level(&"unarmed", 10) # TEST-ONLY: weak mode
	_state.skills.set_learned_progress(&"liuh-ken", 122)
	_heal()
	var kee: int = _state.vitality.current
	page.buttons["practice_run:unarmed"].pressed.emit()
	lines = ColoredLine.texts(_session.martial_arts().last_lines)
	_check(lines == ["停下：「柳家拳」这一级的进度已经攒满。先把基本拳脚提高到 11 级，再练才有长进。"] and _state.vitality.current == kee, "weak mode, progress full: %s" % [lines])
	# Too little kee as well: the single practice's own refusal comes first.
	_state.vitality.current = 10 # TEST-ONLY
	page.buttons["practice_run:unarmed"].pressed.emit()
	lines = ColoredLine.texts(_session.martial_arts().last_lines)
	_check(lines == ["你的体力不够了，休息一下再练吧。"], "kee short before progress full: %s" % [lines])
	_hud.dismiss_current_panel()


## 连续打坐: the kee runs short; a maximum up; no gain; the bottleneck.
func _test_cultivation() -> void:
	_state.skills.set_raw_level(&"force", 5) # TEST-ONLY
	_state.skills.set_raw_level(&"fonxanforce", 1)
	_state.skills.map_skill(&"force", &"fonxanforce")
	_state.attributes.constitution = 25 # TEST-ONLY: 30 kee gains 30 * 30 / 300 = 3
	_state.recovery.inner_force.maximum = 1000
	_state.recovery.inner_force.current = 0
	_heal()
	_state.vitality.current = 95 # TEST-ONLY
	_hud.open_martial_arts()
	var page: MartialArtsPage = _hud.martial_arts_page()
	page.exercise_amount.value = 30
	page.exercise_run_button.pressed.emit()
	var lines: Array[String] = ColoredLine.texts(_session.martial_arts().last_lines)
	_check(lines == ["你打坐 3 次：气 -90，内力 +54。", "你现在的气太少了，无法产生内息运行全身经脉。"], "three sittings then exercise.c's line: %s" % [lines])
	_heal()
	_state.recovery.inner_force.maximum = 49 # TEST-ONLY: below the cap of (5 + 3 / 5) * 10 = 50
	_state.recovery.inner_force.current = 98
	page.exercise_run_button.pressed.emit()
	lines = ColoredLine.texts(_session.martial_arts().last_lines)
	_check(lines == ["你打坐 1 次：气 -30，内力 -48。", "你的内力增强了！"] and _state.recovery.inner_force.maximum == 50, "a maximum up stops the run: %s" % [lines])
	_heal()
	_state.recovery.inner_force.current = 100 # TEST-ONLY: twice the maximum, at the cap
	var force: int = _state.recovery.inner_force.current
	page.exercise_run_button.pressed.emit()
	lines = ColoredLine.texts(_session.martial_arts().last_lines)
	_check(lines == ["停下：内力的修为已到瓶颈（上限 50），再打坐，内力只会回落到 50。先提高基本内功吧。"] and _state.recovery.inner_force.current == force, "the bottleneck: %s" % [lines])
	_state.recovery.inner_force.current = 0
	var kee: int = _state.vitality.current
	page.exercise_amount.value = 10
	_state.attributes.constitution = 10 # TEST-ONLY: 10 * 15 / 300 = 0
	page.exercise_run_button.pressed.emit()
	lines = ColoredLine.texts(_session.martial_arts().last_lines)
	_check(lines == ["停下：每次只花 10 点气，打坐不会有任何长进；多花一些再试。"] and _state.vitality.current == kee, "no gain: %s" % [lines])
	page.exercise_amount.value = 30
	_hud.dismiss_current_panel()


## With the feel on: steps come apart, the plates dark, 停止 holds the focus, B stops the
## run; leaving the 武学 tab stops 连续打坐.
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
	_state.recovery.inner_force.maximum = 1000 # TEST-ONLY
	_state.recovery.inner_force.current = 0
	page.exercise_run_button.pressed.emit()
	_check(page.progress.running() and page.exercise_button.disabled and not page.exercise_amount.editable, "连续打坐 runs, 打坐 and its amount grey")
	var run: PlayerTrainingRun = page.progress._run
	page.set_compact(true)
	_check(page.sheet_open() and page.progress._run == run and page.progress.stop_button.has_focus(), "shrinking keeps the same 连续打坐 and its 停止 on the sheet")
	page.set_compact(false)
	_check(page.progress._run == run and page.progress.is_visible_in_tree(), "the same run continues beside the chart on widening")
	_hud.menu.show_tab(GameMenu.Tab.CHARACTER)
	_check(not page.progress.running() and ColoredLine.texts(_session.martial_arts().last_lines).back() == "你停了下来。", "another tab stops it")
	# A run started further down shows under its own row (the bar sat above it).
	_hud.menu.show_tab(GameMenu.Tab.MARTIAL_ARTS)
	_heal()
	# 冥思 is there once there is 法力 (DECISIONS「数值用到才出现」); its card shows then.
	_state.recovery.mana.maximum = 10 # TEST-ONLY
	page.refresh()
	page.meditate_run_button.pressed.emit()
	_check(page.meditate_run_button.is_visible_in_tree() and page.progress.running() and page.progress.get_index() == page.meditate_amount.get_parent().get_index() + 1, "连续冥思's bar under 冥思's row")
	page.progress.stop()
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
