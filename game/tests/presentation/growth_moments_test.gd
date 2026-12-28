extends RefCounted

## 练功演出 (DECISIONS「练功演出」): a continuous 练习 / 打坐 is seen on the map — its window stands
## aside once a step is taken, the player's own figure strikes or sits, a band carries the count,
## and the window is back when it is over — and a gain is marked for a moment (GrowthWatch reads
## it off the player's state, GrowthMoments shows it). growth.json names only what the game can
## draw; with the feel off nothing of it happens; nothing of it changes a step, a cost or the
## state.
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")

var assertions: int = 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	_check_data()
	_check_forms()
	await _check_banner(tree)
	await _check_quests(tree)
	_check_languages()
	await _check_person(tree)
	await _check_in_a_session(tree)
	return {"assertions": assertions, "failures": failures}


## growth.json names only what the game can draw and play.
func _check_data() -> void:
	var training: Dictionary = GrowthFx.training()
	var moments: Dictionary = GrowthFx.moments()
	check(not training.is_empty() and not moments.is_empty(), "growth.json has its two parts")
	check(float(training.get("zoom", 0.0)) > 0.0 and float(training.get("zoom", 0.0)) <= 1.0 and float(training.get("round", 0.0)) >= 0.5 and float(training.get("min_seconds", 0.0)) > 0.0, "training: a push-in, a round a stroke fits in, a least time")
	var forms: Dictionary = training.get("forms", {})
	var forms_fine: int = 0
	for use: String in forms:
		var form: Dictionary = forms[use]
		var fine: bool = TrainingShow.FORMS.has(String(form.get("form", "")))
		if form.get("form", "") == TrainingShow.FORM_REACT:
			fine = fine and TrainingShow.ANSWERS.has(String(form.get("react", "")))
		if form.has("colour"):
			fine = fine and Color.html_is_valid(String(form["colour"]))
		forms_fine += 1 if fine else 0
	check(forms.has("default") and forms_fine == forms.size(), "every form is one the show plays (%d of %d)" % [forms_fine, forms.size()])
	# A school's own drill (DECISIONS「请教一页」) is beats the figure can play, within its round.
	var drills: Dictionary = training.get("drills", {})
	var drills_fine: int = 0
	for skill_id: String in drills:
		var drill: Dictionary = drills[skill_id]
		var skill: SkillDefinition = GameContent.catalog().skill(StringName(skill_id))
		var fine: bool = skill != null and skill.skeleton != null and float(drill.get("round", 0.0)) >= 0.4
		var spans: float = 0.0
		var strikes: int = 0
		for beat: Dictionary in drill.get("beats", []):
			spans += float(beat.get("span", 0.0))
			var what: String = String(beat.get("do", ""))
			fine = fine and TrainingShow.BEATS.has(what) and float(beat.get("span", 0.0)) >= 0.05
			if what == TrainingShow.BEAT_STRIKE:
				strikes += 1
				fine = fine and (not beat.has("tag") or CombatMoveTags.BEATS.has(StringName(String(beat["tag"]))))
			elif what == TrainingShow.BEAT_REACT:
				fine = fine and TrainingShow.ANSWERS.has(String(beat.get("react", "")))
		drills_fine += 1 if fine and strikes > 0 and spans <= 1.0 else 0
	check(drills.size() == 6 and drills_fine == drills.size(), "every school's drill is beats the show plays, within its round (%d of %d)" % [drills_fine, drills.size()])
	var cultivation: Dictionary = training.get("cultivation", {})
	check(cultivation.has("exercise") and cultivation.has("meditate") and cultivation.has("respirate"), "打坐, 冥思 and 修行 each have their colour")
	check(BattleArts.KINDS.has(String(training.get("sit", {}).get("art", ""))), "the art about one seated is one the library draws")
	var kinds: Dictionary = moments.get("kinds", {})
	var tiers: Dictionary = moments.get("tiers", {})
	for kind: StringName in GrowthWatch.KINDS:
		var look: Dictionary = kinds.get(String(kind), {})
		var tier: Dictionary = tiers.get(String(look.get("tier", "")), {})
		var pose: String = String(look.get("pose", ""))
		check(
			not look.is_empty() and float(tier.get("seconds", 0.0)) > 0.0 and int(tier.get("font", 0)) >= 18
			and BattleArts.KINDS.has(String(look.get("art", ""))) and Color.html_is_valid(String(look.get("accent", ""))) and Color.html_is_valid(String(look.get("colour", "")))
			and (look.get("sound") == "" or BattleSounds.FILES.has(StringName(String(look.get("sound", "")))))
			and (look.get("fold_sound", "") == "" or BattleSounds.FILES.has(StringName(String(look.fold_sound)))) and (pose.is_empty() or not VoxelFightPose.act(pose).is_empty()),
			"moment %s: a tier, an art, colours, a sound the fight has, a pose the figure has" % kind,
		)
	check(kinds.size() == GrowthWatch.KINDS.size(), "no moment the watch never tells")
	var feel: FeelDefinition = TestFeel.production
	check(feel.training_stage_seconds > 0.0 and feel.growth_moment_seconds > 0.0, "pacing.json turns both on")
	check(is_zero_approx(FeelDefinition.new().training_stage_seconds) and is_zero_approx(FeelDefinition.new().growth_moment_seconds), "and both are off where the feel is (the suites)")


## The banner: the words in the interface's face, kept on the screen, a long line wrapped; it
## unrolls, stays and rolls up.
func _check_banner(tree: SceneTree) -> void:
	var layer := CanvasLayer.new()
	tree.root.add_child(layer)
	var banner := MomentBanner.new()
	layer.add_child(banner)
	banner.set_anchors_preset(Control.PRESET_TOP_LEFT)
	banner.size = Vector2(1152, 648)
	var kind := GrowthWatch.KEY_ITEM
	var ink := Color(GrowthFx.moments().kinds.key_item.accent)
	check(not banner.present("", kind, ink, 2.0, 36) and not banner.showing(), "no words, nothing shown")
	check(not banner.present("获得　荐信", kind, ink, 0.0, 36), "no time, nothing shown")
	check(banner.present("获得　荐信", kind, ink, 2.0, 36) and banner.shown_text() == "获得　荐信", "words shown")
	var at := banner._heading.global_position
	banner.advance(0.08)
	check(banner._clip.size.x < banner._sheet.size.x and banner._heading.get_theme_color("font_color") == HudArt.PEN, "a short roll in the same ink as a quest")
	banner.advance(0.92)
	check(banner._heading.global_position == at and banner._sheet.position == Vector2.ZERO, "the ink stays put under the rollers")
	check(is_equal_approx(banner._box.get_center().x, 576.0) and banner._box.size.x < 500.0 and banner._box.size.y < 100.0, "a compact one-line gain (%s)" % [banner._box])
	banner.advance(0.9)
	check(banner._clip.size.x < banner._sheet.size.x and banner._clip.visible, "folds in place")
	banner.advance(0.11)
	check(not banner.showing() and banner.shown_text().is_empty(), "gone without a flight")
	banner.size = Vector2(1280, 720)
	banner.fit_hud(416.0, 0.0)
	banner.present("Получено: рекомендательное письмо", kind, ink, 2.0, 36)
	var room_left := banner.size.x - WorldViewOverlay.ROOM_TEXT_WIDTH - WorldViewOverlay.BANNER_MARGIN
	check(banner._box.position.x >= 416.0 + PaperScroll.EDGE and banner._box.end.x <= room_left - PaperScroll.EDGE, "long gains and both rollers fit between the two HUD papers")
	banner.size = Vector2(960, 540)
	banner.fit_hud(416.0, 60.0)
	check(Rect2(416, 0, 544, 60).encloses(banner.paper_rect()), "letter and roller caps above the question: %s" % [banner.paper_rect()])
	banner.fit_hud(416.0, 0.0)
	var long: String = "Новая школа: Охранная контора Чжэньюань, Задание выполнено: Дворец Нилин"
	check(banner.present(long, kind, ink, 2.0, 36), "a long line shown")
	banner.advance(0.5)
	banner.size = Vector2(940, 540)
	await tree.process_frame
	var screen := Rect2(Vector2.ZERO, banner.size)
	check(screen.encloses(banner._box) and banner._box.size.x <= banner.size.x * MomentBanner.MOST_WIDE + 1.0, "kept inside the screen after resizing (%s)" % [banner._box])
	check(banner._heading.get_line_count() > 1 and banner._heading.position.x >= MomentBanner.LEFT, "wrapped clear of the picture (%s)" % [banner._box])
	var seen: Array[Array] = []
	for gain: StringName in GrowthWatch.KINDS:
		if GrowthWatch.QUEST_KINDS.has(gain):
			continue
		var picture: Array = MomentBanner.PICTURES.get(gain, [])
		check(picture.size() == 14 and not seen.has(picture), "distinct picture for %s" % gain)
		seen.append(picture)
		for row: String in picture:
			check(row.length() == 14, "square picture for %s" % gain)
	layer.free()


## The first look after Continue is silent. Several changes before the next
## look have one destination, and a queued scroll takes the latest state.
func _check_quests(tree: SceneTree) -> void:
	var watch := GrowthWatch.new()
	var state := CharacterState.new()
	var chains := GameContent.catalog().journal_chains()
	state.quests["old#started"] = 1
	check(watch.look(state, [], 3, chains).is_empty(), "no scroll for a restored quest")
	state.quests["main.prologue#started"] = 2
	state.quests["main.prologue/waiter"] = 3
	state.journal["snow.newcomer/woke"] = 1
	check(watch.journal_changed(state), "check the pack on this look, even between inventory polls")
	var fresh := watch.look(state, [&"native:snow/old_letter"], 3, chains)
	check(fresh.size() == 2 and fresh[0].kind == GrowthWatch.KEY_ITEM and GrowthMoments.text_of(fresh[1]) == "任务开启　寻剑令", "a fast first question: one letter, one opening")
	check(not watch.journal_changed(state), "already reported")
	var moments := GrowthMoments.new()
	moments._enqueue(fresh[1], 4)
	state.quests["main.prologue/square/crowd"] = 4
	state.quests["main.prologue/pass"] = 5
	fresh = watch.look(state, [], 3, chains)
	check(fresh.size() == 1 and GrowthMoments.text_of(fresh[0]) == "任务更新　寻剑令", "a branch and its next step together")
	moments._enqueue(fresh[0], 4)
	check(moments.waiting() == 1 and moments._queue.front().kind == GrowthWatch.QUEST_STARTED, "still waiting for its opening")
	state.quests["main.prologue#done"] = 6
	fresh = watch.look(state, [], 3, chains)
	moments._enqueue(fresh[0], 4)
	check(moments.waiting() == 1 and moments._queue.front().kind == GrowthWatch.QUEST_DONE, "completion replaces pending steps")
	moments.free()
	state.journal["snow.newcomer/errand"] = 2
	fresh = watch.look(state, [], 3, chains)
	# The square's scene is over here (寻剑令 done), so the guide sends the newcomer to the 武馆.
	check(fresh.size() == 1 and fresh[0].chain.line == "errand" and JournalLog.advice_of(state, fresh[0].chain).text == "这一路有强人，先去淳风武馆拜师也不迟。", "the first actual errand: %s" % [JournalLog.advice_of(state, fresh[0].chain).text])
	state.quests["old#lapsed"] = 7
	fresh = watch.look(state, [], 3, chains)
	check(fresh.size() == 1 and fresh[0].kind == GrowthWatch.QUEST_LAPSED and watch.look(state, [], 3, chains).is_empty(), "lapse once")
	var layer := CanvasLayer.new()
	tree.root.add_child(layer)
	var target := Label.new()
	layer.add_child(target)
	target.position = Vector2(19, 97)
	target.text = "目标"
	var scroll := QuestBanner.new()
	layer.add_child(scroll)
	var pigment := Color(GrowthFx.moments().kinds.quest_updated.accent)
	scroll.present("主线", "任务更新　寻剑令", "去镇前的广场，看看官爷们在做什么。", pigment, 3.0, target, &"")
	scroll.advance(0.08)
	var heading_at := scroll._heading.global_position
	check(scroll._clip.size.x < scroll._sheet.size.x and scroll._heading.get_theme_color("font_color") == HudArt.PEN and scroll._detail.get_theme_color("font_color") == HudArt.PEN, "ink on the HUD paper, pigment only on the seal")
	scroll.advance(0.42)
	check(scroll._heading.global_position == heading_at and scroll._sheet.position == Vector2.ZERO, "unrolling reveals the stationary pixel letters")
	check(scroll._box.size.y < 165 and scroll._detail.visible and scroll._clip.visible, "first unroll fits all three lines: %s" % [scroll._box])
	scroll.advance(2.1)
	check(not scroll._clip.visible and scroll.visible and scroll.landing() == target.position + HudArt.NOTE_MARK, "the paper roll heads for the actual note")
	target.position += Vector2(21, 31)
	check(scroll.landing() == target.position + HudArt.NOTE_MARK, "the landing follows a reflow")
	target.hide()
	check(not scroll.landing().is_finite(), "no flight to a hidden row")
	scroll.advance(0.5)
	check(not scroll.visible, "the scroll is gone")
	scroll.set_anchors_preset(Control.PRESET_TOP_LEFT)
	scroll.size = Vector2(960, 540)
	var title := "Задание начато: Семнадцатое число первой луны · Собрание на Радужной террасе"
	scroll.present("Фракции", title, "Куда идти. ".repeat(35), pigment, 3.0, target, &"", true)
	scroll.advance(0.5)
	check(scroll._box.end.y <= 52 and scroll._heading.text == title and scroll._heading.get_line_count() == 1 and not scroll._detail.visible, "one full heading above the 720p panel: %s" % [scroll._box])
	check(scroll._sheet.get_rect().encloses(scroll._heading.get_rect()), "the title stays inside the paper")
	scroll.fit_hud(416.0, 60.0)
	check(Rect2(416, 0, 544, 60).encloses(scroll.paper_rect()), "the strip clears both the status card and the 720p frame: %s" % [scroll.paper_rect()])
	check(scroll._heading.get_line_count() == 2 and scroll._sheet.get_rect().encloses(scroll._heading.get_rect()) and scroll._age == 0.5, "reflow keeps both lines and the animation clock")
	target.show()
	check(not scroll.landing().is_finite(), "the short notice does not fly across the panel")
	scroll.fit_hud(416.0, 0.0)
	scroll.present("Фракции", title, "Куда идти. ".repeat(120), pigment, 3.0, target, &"")
	check(Rect2(Vector2.ZERO, scroll.size).encloses(scroll.paper_rect()) and scroll.paper_rect().position.x >= 560.0, "a long dispatch clears the player and action prompt: %s" % [scroll.paper_rect()])
	check(scroll._detail.max_lines_visible > 0 and scroll._detail.get_visible_line_count() < scroll._detail.get_line_count(), "an exceptionally long objective continues in the journal")
	scroll.present("主线", "任务更新　寻剑令", "去镇前的广场。", pigment, 3.0, target, &"")
	check(scroll._detail.max_lines_visible == -1, "the next objective can use all its lines")
	check(scroll.paper_rect().position.x > 416.0 and scroll.paper_rect().end.x <= scroll.size.x, "the full objective leaves the status card clear too")
	check(scroll._category.visible and scroll._detail.visible and scroll._detail.position.y > scroll._heading.position.y, "the next full scroll has its seal and destination")
	layer.free()


## The words in the shown language: finished as a filled line is (a name's article or case: no
## mark of it left); the fight's brush hand only where it has the language's letters.
func _check_languages() -> void:
	var service := LocalizationService.new()
	var letter := GrowthWatch.Moment.new(GrowthWatch.KEY_ITEM, &"es2:u/cloud/npc/obj/letter")
	check(GameTheme.brush_hand, "the source language is written in the brush hand")
	for code: String in ["es_419", "es_ES", "pt_BR", "ru", "ko", "ja", "zh_Hant"]:
		service.apply(code)
		var words: String = GrowthMoments.text_of(letter)
		check(not words.is_empty() and not words.contains("{") and not words.contains("}"), "%s: %s" % [code, words])
		check(not GameTheme.brush_hand and GameTheme.brush_font() == GameTheme.pixel_font() and GameTheme.brush_size(60) % GameTheme.BODY_SIZE == 0, "%s: the fight's brush words in the pixel face, at a crisp size" % code)
	service.apply("en")
	check(GameTheme.brush_hand and GameTheme.brush_size(60) == 60, "English: the brush hand has its letters")
	service.release()
	check(GameTheme.brush_hand, "released: as before")


## How each run is shown.
func _check_forms() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var sit: Dictionary = TrainingShow.form_for(TrainingRun.Kind.EXERCISE, null, &"")
	check(sit.get("form") == TrainingShow.FORM_SIT and sit.get("colour") != TrainingShow.form_for(TrainingRun.Kind.MEDITATE, null, &"").get("colour"), "打坐 sits; 冥思 in another colour")
	var sword: Dictionary = TrainingShow.form_for(TrainingRun.Kind.PRACTICE, catalog.skill(&"fonxansword"), &"sword", &"sword")
	check(sword.get("form") == TrainingShow.FORM_STRIKE and sword.get("weapon") == "sword" and Color(String(sword.get("colour", "000000"))).is_equal_approx(Color(BattleSceneShow.school_colour(&"fonxansword").to_html(false))), "练习剑法: strokes with a sword in the school's colour (%s)" % [sword])
	check(sword.get("drill") == "fonxansword" and TrainingShow.drill_of(sword).get("beats", []).size() == 3 and TrainingShow.drill_of(sword)["beats"][0].get("react") == "parry", "封山剑法 is drilled its own way: guard, wait, strike")
	var plain: Dictionary = TrainingShow.form_for(TrainingRun.Kind.LEARN, catalog.skill(&"sword"), &"sword", &"sword")
	check(not plain.has("drill") and TrainingShow.drill_of(plain).is_empty(), "a basic skill has no drill: stroke after stroke")
	var fist: Dictionary = TrainingShow.form_for(TrainingRun.Kind.PRACTICE, catalog.skill(&"liuh-ken"), &"unarmed")
	check(fist.get("form") == TrainingShow.FORM_STRIKE and fist.get("weapon") == "", "练习拳脚: bare hands")
	var parry: Dictionary = TrainingShow.form_for(TrainingRun.Kind.PRACTICE, catalog.skill(&"fonxansword"), &"parry", &"sword")
	check(parry.get("form") == TrainingShow.FORM_REACT and parry.get("react") == "parry" and parry.get("weapon") == "sword", "练习招架: parries with what is in the hand")
	var dodge: Dictionary = TrainingShow.form_for(TrainingRun.Kind.PRACTICE, catalog.skill(&"chaos-steps"), &"dodge", &"sword")
	check(dodge.get("form") == TrainingShow.FORM_REACT and dodge.get("react") == "dodge" and dodge.get("weapon") == "", "练习轻功: dodges, nothing in the hand")
	# 请教: a basic skill is its own use, a school's skill the first use it serves.
	check(TrainingShow.form_for(TrainingRun.Kind.LEARN, catalog.skill(&"sword"), &"").get("weapon") == "sword", "请教基本剑法: strokes with a sword")
	check(TrainingShow.form_for(TrainingRun.Kind.LEARN, catalog.skill(&"fonxansword"), &"").get("form") == TrainingShow.FORM_STRIKE, "请教封山剑法: strokes")
	check(TrainingShow.form_for(TrainingRun.Kind.LEARN, catalog.skill(&"fonxanforce"), &"").get("form") == TrainingShow.FORM_SIT, "请教内功: seated")
	check(TrainingShow.form_for(TrainingRun.Kind.LEARN, catalog.skill(&"literate"), &"").get("form") == TrainingShow.FORM_STUDY, "请教读书识字: the master talks")


## The figure sits down and gets up, shows a gesture whatever its work, and bows.
func _check_person(tree: SceneTree) -> void:
	var root := Node3D.new()
	tree.root.add_child(root)
	var person := Person.new()
	person.configure({"coat": "397c87"})
	root.add_child(person)
	for step: int in 5:
		await tree.process_frame
	var standing: float = person.torso.position.y
	person.sitting = true
	for step: int in 60:
		await tree.process_frame
	check(person.torso.position.y < standing - 0.3 and is_equal_approx(person.legs[0].rotation.x, Person.POSE_LEGS["sit_ground"]) and person.arms[0].rotation.x < -0.5, "seated: the hips on the ground, the legs out, the hands in the lap (%.2f)" % person.torso.position.y)
	person.sitting = false
	for step: int in 60:
		await tree.process_frame
	check(absf(person.torso.position.y - standing) < 0.03 and absf(person.legs[0].rotation.x) < 0.01, "up again as it stood (%.2f)" % person.torso.position.y)
	# One attending to the player does not work; it still shows what it is asked to.
	person.working = false
	person.showing = "teach"
	var raised: float = 0.0
	for step: int in 30:
		await tree.process_frame
		raised = minf(raised, person.arms[1].rotation.x)
	check(raised < -0.9, "a master not at work still shows (%.2f)" % raised)
	person.showing = ""
	for step: int in 5:
		await tree.process_frame
	check(person.arms[1].rotation.x > -0.9, "and stops when it is over")
	person.take_guard("")
	person.seize_pose(VoxelFightPose.named(&"salute_bow"))
	person.show_pose()
	var breast: Vector3 = person.frame.to_local(person.hand(0))
	check(person.torso.rotation.x > 0.4 and person.hand(0).distance_to(person.hand(1)) < 0.25 and breast.z > 0.25, "the bow: bent low, the hands together before the breast (%.2f, %.2f apart, %s)" % [person.torso.rotation.x, person.hand(0).distance_to(person.hand(1)), breast])
	root.free()
	await tree.process_frame


## A real session: the watch on the player's own state, then the runs and the moments shown.
func _check_in_a_session(tree: SceneTree) -> void:
	var session: WorldSessionController = Work.create_session(tree)
	await tree.process_frame
	var map := session.active_map() as WorldMapController
	var view: WorldVoxelView = map.get_node_or_null("MapView") as WorldVoxelView
	if not check(view != null, "the session's map has its voxel view"):
		session.free()
		return
	var me: StringName = session.player_runtime().character_id
	for step: int in 400:
		await tree.process_frame
		if view.actors.has(me):
			break
	var state: CharacterState = session.player_runtime().state
	var hud: SharedGameplayUI = session.shared_ui()
	if not check(view.actors.has(me) and is_instance_valid(hud.growth_moments), "the player's figure stands, the HUD has its moments"):
		session.free()
		return
	var model: Person = view.actors[me].get_child(0) as Person
	_check_watch(state)
	# TEST-ONLY: 自动歇 off for the runs that are to stop for 气 short (as the old suite does); on
	# again for the one that rests, below.
	var pacing: PacingDefinition = GameContent.catalog().pacing()
	var auto_before: bool = pacing.training_auto_rest
	pacing.with_rest(pacing.rest_world_scale, pacing.rest_limit_seconds, false)
	# TEST-ONLY: a school's fist to practise, three practices of 5 short of its next level (the
	# plate goes on to whole levels), 气 for three of 30.
	state.skills.set_raw_level(&"unarmed", 20)
	state.skills.set_raw_level(&"liuh-ken", 10)
	state.skills.set_learned_progress(&"liuh-ken", 11 * 11 - 14)
	state.skills.map_skill(&"unarmed", &"liuh-ken")
	_heal(state)
	state.vitality.current = 100
	hud.open_martial_arts()
	var page: MartialArtsPage = hud.martial_arts_page()
	var progress: TrainingProgress = page.progress
	var window: Control = hud.menu.window
	# The feel off (the suites): all at once in the page, nothing shown.
	check(TestArts.press(TestArts.practice(page, &"liuh-ken")), "柳家拳's plate: " + TestArts.words(page.practice))
	check(not progress.running() and not progress.staged() and progress.show_stage == null and is_equal_approx(window.modulate.a, 1.0) and hud.growth_moments.shown.is_empty(), "feel off: the run is over in the page, no stage, no moment")
	check(state.vitality.current == 10, "TEST-ONLY: three practices were paid for (%d)" % state.vitality.current)

	TestFeel.use()
	hud.growth_moments.watch.look(state)
	var zoom_before: float = view.zoom()
	# A run refused at its first step shows nothing (its plate would be dark: begun by itself here).
	check(TestArts.dark(TestArts.practice(page, &"liuh-ken")), "气 short: the plate is dark (%s)" % TestArts.words(page.practice))
	progress.start(PlayerTrainingRun.practice(session, &"unarmed"), "练")
	var staged_ever: bool = false
	for step: int in 40:
		await tree.process_frame
		staged_ever = staged_ever or progress.staged()
	check(not progress.running() and not staged_ever and is_equal_approx(window.modulate.a, 1.0) and not model.fighting, "refused at once (气 short): the window stays, the figure does nothing")
	# A run of three steps: the window aside once the first is taken, the figure at it.
	_heal(state)
	state.vitality.current = 100
	state.skills.set_raw_level(&"liuh-ken", 10)
	state.skills.set_learned_progress(&"liuh-ken", 11 * 11 - 14)
	hud.growth_moments.watch.look(state)
	check(TestArts.press(TestArts.practice(page, &"liuh-ken")), "柳家拳's plate, three practices: " + TestArts.words(page.practice))
	check(progress.running() and not progress.staged(), "begun: not aside before a step is taken")
	for step: int in 60:
		await tree.process_frame
		if progress.staged():
			break
	check(progress.staged() and progress.band.visible and progress.hud.ink.title == "柳家拳" and progress.hud.ink.from >= 10.0 and progress.hud.ink.to == 11.0 and progress.hud.row.pieces.size() == 4 and progress.show_stage.showing(), "a step taken: the art's row and its ink over the map, the show on (%s, %.1f to %.1f)" % [progress.hud.ink.title, progress.hud.ink.from, progress.hud.ink.to])
	check(progress.show_stage.form.get("form") == TrainingShow.FORM_STRIKE and model.fighting and model.armed.is_empty(), "the player's figure on guard, bare-handed")
	check(tree.root.gui_get_focus_owner() == progress.band_stop, "停止 on the band has the keys")
	var swung: bool = false
	var faded: float = 1.0
	var nearest: float = 1.0
	for step: int in 400:
		await tree.process_frame
		swung = swung or (progress.show_stage.moving(true) and model.fight_pose != model.guard_pose())
		faded = minf(faded, window.modulate.a)
		nearest = minf(nearest, view.zoom())
		if not progress.running():
			break
	check(swung and progress.show_stage.rounds >= 1, "it strikes (%d rounds)" % progress.show_stage.rounds)
	check(faded < 0.05, "the window faded out meanwhile (%.2f)" % faded)
	check(is_equal_approx(hud.menu.root.modulate.a, 1.0), "only the window and its scrim: what holds them is as it was")
	check(nearest < zoom_before - 0.1, "the camera nearer (%.2f from %.2f)" % [nearest, zoom_before])
	check(not progress.running() and not progress.staged() and not progress.band.visible and state.vitality.current == 10, "over: the band gone, the same three practices paid for (%d)" % state.vitality.current)
	check(progress.status.text.begins_with("你练习柳家拳 3 次") and progress.is_visible_in_tree(), "the run's lines in the page as ever: %s" % progress.status.text.get_slice("\n", 0))
	await tree.create_timer(0.6).timeout
	check(is_equal_approx(window.modulate.a, 1.0) and not model.fighting and is_equal_approx(view.zoom(), zoom_before) and model.fight_pose == null, "the window back, the figure at ease, the camera where it was")
	var stage_time: float = float(GrowthFx.training().get("min_seconds", 0.0))
	check(stage_time >= float(GrowthFx.training().get("round", 0.0)) + TrainingShow.SETTLE, "the least time fits a whole stroke")

	# A run over at its first step (气 for one practice): the figure still gets its stroke.
	_heal(state)
	state.vitality.current = 40
	state.skills.set_raw_level(&"liuh-ken", 10)
	state.skills.set_learned_progress(&"liuh-ken", 11 * 11 - 4)
	hud.growth_moments.watch.look(state)
	check(TestArts.press(TestArts.practice(page, &"liuh-ken")), "and one: " + TestArts.words(page.practice))
	swung = false
	var staged_frames: int = 0
	for step: int in 400:
		await tree.process_frame
		swung = swung or (progress.show_stage.moving(true) and model.fight_pose != model.guard_pose())
		staged_frames += 1 if progress.staged() else 0
		if not progress.running():
			break
	check(state.vitality.current == 10 and swung and progress.show_stage.rounds == 1 and staged_frames > 60, "one step: one whole stroke before the window is back (%d frames aside)" % staged_frames)
	await tree.create_timer(0.6).timeout

	# The level such a run ends on: its moment over the stage, the art on the figure.
	_heal(state)
	state.vitality.current = 40
	state.skills.set_raw_level(&"liuh-ken", 10)
	state.skills.set_learned_progress(&"liuh-ken", 11 * 11 - 4)
	hud.growth_moments.watch.look(state)
	var told_before: int = hud.growth_moments.shown.size()
	check(TestArts.press(TestArts.practice(page, &"liuh-ken")), "again, the level looked at: " + TestArts.words(page.practice))
	var art_seen: bool = false
	var banner_seen: String = ""
	var aside_with_banner: bool = false
	for step: int in 400:
		await tree.process_frame
		for child: Node in view.actors[me].get_children():
			art_seen = art_seen or child.has_meta(&"growth")
		if hud.growth_moments.banner.showing():
			banner_seen = hud.growth_moments.banner.shown_text()
			aside_with_banner = aside_with_banner or progress.staged()
		if not progress.running():
			break
	check(state.skills.raw_level(&"liuh-ken") == 11 and progress.last_stop == TrainingRun.Stop.TARGET, "TEST-ONLY: the run ended on the level (stop %d)" % progress.last_stop)
	check(hud.growth_moments.shown.size() == told_before + 1 and hud.growth_moments.shown[-1] == [GrowthWatch.SKILL_LEVEL, "柳家拳　11 级"], "the level is told once: %s" % [hud.growth_moments.shown.slice(told_before)])
	check(banner_seen == "柳家拳　11 级" and aside_with_banner and art_seen, "its words over the stage while the window is aside, its art on the figure (%s)" % banner_seen)
	await tree.create_timer(2.2).timeout
	var left: int = 0
	for child: Node in view.actors[me].get_children():
		left += 1 if child.has_meta(&"growth") else 0
	check(left == 0 and not hud.growth_moments.banner.showing(), "and gone when over")

	# 自动歇: a run that rests by itself — the figure sits the rest out (no stroke, no 气 rising),
	# the band says so, the window stays aside; the rest over, it is on guard again.
	pacing.with_rest(pacing.rest_world_scale, pacing.rest_limit_seconds, true)
	hud.growth_moments.watch.look(state)
	state.skills.set_learned_progress(&"liuh-ken", 0)
	_heal(state)
	state.vitality.current = 70
	check(TestArts.press(TestArts.practice(page, &"liuh-ken")), "自动歇: the plate goes as far as 基本拳脚 (%s)" % TestArts.words(page.practice))
	var rested: bool = false
	for step: int in 240:
		await tree.process_frame
		if progress.staged() and progress.show_stage.resting():
			rested = true
			break
	check(rested and progress.running() and model.sitting and progress.hud.note.text.contains("歇息中") and progress.hud.row.lit.is_empty() and state.vitality.current < 30, "气 short: the run rests by itself, the figure sits it out, the band says so, no tile lit (%s)" % progress.hud.note.text)
	var rounds_resting: int = progress.show_stage.rounds
	for step: int in 30:
		await tree.process_frame
	check(progress.staged() and progress.show_stage.rounds == rounds_resting and not model.fighting and window.modulate.a < 0.05, "resting: nothing new begun, the window still aside")
	_heal(state) # TEST-ONLY: rested full at once
	var resumed: bool = false
	for step: int in 600:
		await tree.process_frame
		if progress.running() and progress.staged() and not progress.show_stage.resting() and model.fighting and not model.sitting:
			resumed = true
			break
		if not progress.running():
			break
	check(resumed, "the rest over: up and on guard again (running %s, resting %s)" % [progress.running(), progress.show_stage.resting()])
	progress.stop()
	check(not progress.running() and not progress.staged() and not model.sitting, "stopped: the window back at once")
	pacing.with_rest(pacing.rest_world_scale, pacing.rest_limit_seconds, false)
	await tree.create_timer(0.8).timeout
	hud.growth_moments.take_in()

	# 打坐: seated while it runs; the player's own stop brings the window back at once.
	state.skills.set_raw_level(&"force", 50)
	state.skills.set_raw_level(&"fonxanforce", 1)
	state.skills.map_skill(&"force", &"fonxanforce")
	state.recovery.inner_force.maximum = 1
	state.recovery.inner_force.current = 0
	_heal(state)
	# TEST-ONLY: the set-up is taken in by the watch itself, so none of it is told as a gain.
	hud.growth_moments.watch.look(state)
	check(TestArts.press(TestArts.sitting(page)), "打坐's plate: " + TestArts.words(page.sittings[TrainingRun.Kind.EXERCISE]))
	for step: int in 60:
		await tree.process_frame
		if progress.staged():
			break
	check(progress.staged() and progress.show_stage.form.get("form") == TrainingShow.FORM_SIT and model.sitting, "打坐: seated")
	var risings: int = 0
	for step: int in 120:
		await tree.process_frame
		for child: Node in view.actors[me].get_children():
			risings += 1 if child.has_meta(&"growth") else 0
		if not progress.running():
			break
	check(risings > 0, "the 气 rises about it")
	if progress.running():
		progress.stop()
	check(not progress.running() and not progress.staged() and not model.sitting, "stopped (or spent): back at once, no longer seated")
	hud.dismiss_current_panel()
	await tree.create_timer(0.5).timeout

	# A guide can have advanced on the jump to 1000 force. Let that scroll
	# land before timing the two independent gains and the bow below.
	for frame: int in 360:
		if hud.growth_moments.waiting() == 0 and hud.growth_moments._busy <= 0.0:
			break
		await tree.process_frame
	check(hud.growth_moments._busy <= 0.0, "the training gains have all been shown")
	# Gains that no run made: read off the state, told one at a time.
	hud.growth_moments.watch.look(state)
	told_before = hud.growth_moments.shown.size()
	var quest: StoryQuestDefinition = GameContent.catalog().story_quests()[0]
	state.quests[StoryQuestLog.key_done(quest)] = 1 # TEST-ONLY
	state.skills.set_raw_level(&"literate", 1) # TEST-ONLY
	hud.growth_moments.look_now()
	check(hud.growth_moments.waiting() == 2 or (hud.growth_moments.waiting() == 1 and hud.growth_moments.shown.size() == told_before + 1), "two gains wait their turn (%d waiting)" % hud.growth_moments.waiting())
	await tree.create_timer(GameContent.catalog().pacing().feel.growth_moment_seconds * 4.5).timeout
	var told: Array = hud.growth_moments.shown.slice(told_before)
	check(told == [[GrowthWatch.SKILL_LEARNED, "习得　读书识字"], [GrowthWatch.QUEST_DONE, "任务完成　%s" % quest.title]], "a skill learned, then a quest ended: %s" % [told])
	# A master taken: the words, and the figure bows.
	told_before = hud.growth_moments.shown.size()
	state.apprenticeship.master_teacher_id = &"test.master" # TEST-ONLY
	state.apprenticeship.legacy_master_name = "柳淳风"
	var bowed: float = 0.0
	for step: int in 200:
		await tree.process_frame
		if model.fight_pose != null:
			bowed = maxf(bowed, model.torso.rotation.x)
	check(hud.growth_moments.shown.size() == told_before + 1 and hud.growth_moments.shown[-1][0] == GrowthWatch.APPRENTICED and bowed > 0.4, "a master taken: %s, the figure bows (%.2f)" % [hud.growth_moments.shown[-1], bowed])
	await tree.create_timer(1.5).timeout
	check(not model.fighting and model.fight_pose == null, "and stands at ease after")
	# Another, and the player walks off in the middle of it.
	state.apprenticeship.master_teacher_id = &"test.other_master" # TEST-ONLY
	for step: int in 200:
		if hud.growth_moments._bow != null and hud.growth_moments._bow.at > 0.3:
			break
		await tree.process_frame
	check(hud.growth_moments._bow != null and model.fighting, "another bow")
	model.walking = true # TEST-ONLY: as the view has it when the body moves
	hud.growth_moments._bend(0.01)
	check(hud.growth_moments._bow == null and not model.fighting, "walking off, nobody goes on bowing")
	await tree.create_timer(2.0).timeout
	state.apprenticeship.master_teacher_id = &""
	state.apprenticeship.legacy_master_name = ""
	# During a fight a gain waits for its end (the fight's own show has the screen).
	told_before = hud.growth_moments.shown.size()
	session.player_runtime().relationship.add_opponent(&"test.foe") # TEST-ONLY
	state.skills.set_raw_level(&"literate", 2) # TEST-ONLY
	await tree.create_timer(1.0).timeout
	check(hud.growth_moments.shown.size() == told_before and hud.growth_moments.waiting() == 1, "fighting: the gain waits (%d waiting)" % hud.growth_moments.waiting())
	session.player_runtime().relationship.remove_opponent(&"test.foe")
	await tree.create_timer(0.5).timeout
	check(hud.growth_moments.shown.size() == told_before + 1 and hud.growth_moments.shown[-1] == [GrowthWatch.SKILL_LEVEL, "读书识字　2 级"], "the fight over: it is told (%s)" % [hud.growth_moments.shown[-1]])
	await tree.create_timer(1.5).timeout
	_check_objectives(hud, state)
	_check_cut_short(hud, state)
	TestFeel.restore()
	pacing.with_rest(pacing.rest_world_scale, pacing.rest_limit_seconds, auto_before)
	# The feel off again: nothing more is looked at.
	told_before = hud.growth_moments.shown.size()
	state.skills.set_raw_level(&"literate", 3) # TEST-ONLY
	await tree.create_timer(0.6).timeout
	check(hud.growth_moments.shown.size() == told_before and hud.growth_moments.waiting() == 0, "feel off: nothing told")
	session.free()
	await tree.process_frame


## A panel is open when the objective arrives. Drive the presentation clock alone.
func _check_objectives(hud: SharedGameplayUI, state: CharacterState) -> void:
	var moments := hud.growth_moments
	var paper := moments.quest_banner
	var hints := ObjectiveHints.shown
	ObjectiveHints.shown = true
	moments.take_in()
	moments.held = true
	var quest := GameContent.catalog().story_quest(&"main.prologue")
	var saved := state.quests.duplicate()
	state.quests.clear() # TEST-ONLY
	state.quests[StoryQuestLog.key_started(quest)] = 1 # TEST-ONLY
	hud.open_martial_arts()
	var before := moments.shown.size()
	moments._enqueue(GrowthWatch.Moment.new(GrowthWatch.QUEST_STARTED, quest.quest_id), 4)
	moments._process(0.1)
	check(paper.visible and paper.compact and not paper._detail.visible, "the panel gets the heading immediately")
	moments._process(6.0)
	check(not paper.visible and moments._objectives.size() == 1, "the destination waits for the map")
	state.quests["main.prologue/waiter"] = 2 # TEST-ONLY
	moments._enqueue(GrowthWatch.Moment.new(GrowthWatch.QUEST_UPDATED, quest.quest_id), 4)
	moments._process(0.1)
	moments._process(6.0)
	check(moments._objectives.size() == 1, "just the latest step waits")
	hud.dismiss_current_panel()
	moments._process(0.1)
	check(paper.visible and not paper.compact and paper._detail.visible and paper._detail.text == StoryQuestLog.current_step(state, quest).objective, "the current destination opens outside")
	check(moments.shown.size() == before + 2, "reading the destination is not another gain")
	hud.open_martial_arts()
	moments._process(0.1)
	check(not paper.visible and moments._objectives.is_empty(), "opening another panel does not loop a resumed objective")
	hud.dismiss_current_panel()
	moments._enqueue(GrowthWatch.Moment.new(GrowthWatch.QUEST_UPDATED, quest.quest_id), 4)
	moments._process(0.1)
	hud.open_martial_arts()
	moments._process(0.1)
	check(paper.visible and paper.compact and not paper._detail.visible and moments._objectives.size() == 1, "a panel shortens a new scroll already open")
	state.quests[StoryQuestLog.key_done(quest)] = 3 # TEST-ONLY
	moments._enqueue(GrowthWatch.Moment.new(GrowthWatch.QUEST_DONE, quest.quest_id), 4)
	check(moments._objectives.is_empty() and not paper.visible, "completion cancels the pending destination and its heading")
	moments.take_in()
	state.quests.erase(StoryQuestLog.key_done(quest))
	moments._enqueue(GrowthWatch.Moment.new(GrowthWatch.QUEST_UPDATED, quest.quest_id), 4)
	moments._process(0.1)
	hud.dismiss_current_panel()
	moments._process(0.1)
	check(paper.visible and paper._detail.visible and not paper.compact, "leaving during the short notice opens the objective immediately")
	ObjectiveHints.shown = false
	moments._process(0.1)
	check(not paper.visible and moments._objectives.is_empty(), "disabling hints dismisses a resumed destination")
	state.quests.assign(saved)
	ObjectiveHints.shown = hints
	moments.take_in()
	moments.held = false


## Someone speaks while a scroll is up: what it told has its turn again once the screen is free,
## unless it had been up long enough to read.
func _check_cut_short(hud: SharedGameplayUI, state: CharacterState) -> void:
	var moments := hud.growth_moments
	var paper := moments.quest_banner
	var gain := moments.banner
	var hints := ObjectiveHints.shown
	ObjectiveHints.shown = true
	moments.take_in()
	moments.held = true
	var quest := GameContent.catalog().story_quest(&"main.prologue")
	var saved := state.quests.duplicate()
	state.quests.clear() # TEST-ONLY
	state.quests[StoryQuestLog.key_started(quest)] = 1 # TEST-ONLY
	var speak: Callable = func() -> void:
		hud.dialogue_box.say("店小二", ["客官，里边请。"] as Array[String])
		moments._process(0.1)
	moments._enqueue(GrowthWatch.Moment.new(GrowthWatch.QUEST_STARTED, quest.quest_id), 4)
	moments._process(0.1)
	moments._process(0.5)
	check(paper.visible, "the opening scroll is up")
	var heading := paper._heading.text
	speak.call()
	check(not paper.visible and moments.waiting() == 1, "someone speaks: it makes way and waits")
	moments._process(5.0)
	check(not paper.visible and moments.waiting() == 1, "however long they talk")
	hud.dialogue_box.close()
	moments._process(0.1)
	check(not paper.visible, "not at once: another line may follow")
	speak.call()
	check(not paper.visible and moments.waiting() == 1, "the next line: nothing flashed between the two")
	hud.dialogue_box.close()
	moments._process(0.1)
	moments._process(0.3)
	check(paper.visible and paper._heading.text == heading and paper._detail.visible, "the talk over: the same scroll, whole")
	# A newer step came meanwhile: one scroll, the opening's heading over the latest destination.
	moments._process(0.2)
	moments._current_quest = null # TEST-ONLY: the newer word waits behind the one shown
	moments._enqueue(GrowthWatch.Moment.new(GrowthWatch.QUEST_UPDATED, quest.quest_id), 4)
	speak.call()
	check(moments.waiting() == 1 and moments._queue[0].kind == GrowthWatch.QUEST_STARTED, "cut short with a newer step waiting: the two are one")
	hud.dialogue_box.close()
	moments._process(0.4)
	check(paper.visible, "told again")
	moments._process(2.0)
	speak.call()
	check(not paper.visible and moments.waiting() == 0, "long enough to have been read: it is not told a third time")
	hud.dialogue_box.close()
	moments._process(1.0)
	check(not paper.visible, "and stays gone")
	# A gain's short scroll, and a destination read after a panel, the same.
	moments._enqueue(GrowthWatch.Moment.new(GrowthWatch.MAXIMUM_UP, GrowthWatch.MANA, 40), 4)
	moments._process(0.1)
	moments._process(0.2)
	check(gain.showing(), "a gain's scroll is up")
	speak.call()
	check(not gain.showing() and moments.waiting() == 1, "a gain waits too")
	hud.dialogue_box.close()
	moments._process(0.4)
	check(gain.showing() and gain.shown_text() == "法力上限　40", "and is told whole after")
	moments._process(5.0)
	moments._process(0.1)
	moments._objectives.append(GrowthWatch.Moment.new(GrowthWatch.QUEST_UPDATED, quest.quest_id))
	moments._process(0.2)
	check(paper.visible and moments._showing_objective, "a destination kept for the map")
	speak.call()
	check(not paper.visible and moments.waiting() == 0 and moments._objectives.size() == 1, "it waits as a destination, not as a new gain")
	hud.dialogue_box.close()
	state.quests.assign(saved)
	ObjectiveHints.shown = hints
	moments.take_in()
	moments.held = false


## GrowthWatch on the player's own state (a watch of its own; nothing is shown).
func _check_watch(state: CharacterState) -> void:
	var watch := GrowthWatch.new()
	check(watch.look(state, [&"some.thing"]).is_empty(), "the first look only takes the state in")
	check(watch.look(state, [&"some.thing"]).is_empty(), "nothing changed: nothing told")
	var skill: StringName = &"dodge"
	var had: bool = state.skills.has_raw_level(skill)
	var level: int = state.skills.raw_level(skill)
	state.skills.set_raw_level(skill, level + 1) # TEST-ONLY
	var found: Array[GrowthWatch.Moment] = watch.look(state, [&"some.thing"])
	check(found.size() == 1 and found[0].kind == (GrowthWatch.SKILL_LEVEL if had else GrowthWatch.SKILL_LEARNED) and found[0].subject == skill and found[0].value == level + 1, "a level gained (or the skill learned) is told with its level")
	state.skills.set_raw_level(skill, level + 2) # TEST-ONLY
	found = watch.look(state, [&"some.thing"])
	check(found.size() == 1 and found[0].kind == GrowthWatch.SKILL_LEVEL and found[0].value == level + 2, "the next level: a level")
	state.skills.set_raw_level(skill, level) # TEST-ONLY: a loss (a death's penalty)
	check(watch.look(state, [&"some.thing"]).is_empty(), "a loss is taken in without a word")
	state.skills.set_raw_level(skill, level + 1) # TEST-ONLY
	found = watch.look(state, [&"some.thing"])
	check(found.size() == 1 and found[0].kind == GrowthWatch.SKILL_LEVEL, "and the level won back is a gain again")
	if had:
		state.skills.set_raw_level(skill, level)
	else:
		state.skills.remove_skill(skill)
	watch.look(state, [&"some.thing"])
	# A maximum.
	var force: int = state.recovery.inner_force.maximum
	state.recovery.inner_force.maximum = force + 10 # TEST-ONLY
	found = watch.look(state, [&"some.thing"])
	check(found.size() == 1 and found[0].kind == GrowthWatch.MAXIMUM_UP and found[0].subject == GrowthWatch.INNER_FORCE and found[0].value == force + 10, "内力's maximum raised")
	state.recovery.inner_force.maximum = force
	check(watch.look(state, [&"some.thing"]).is_empty(), "lowered: nothing")
	# A story's thing: told the first time it is held, not when it is picked up again.
	found = watch.look(state, [&"some.thing", &"another.thing"])
	check(found.size() == 1 and found[0].kind == GrowthWatch.KEY_ITEM and found[0].subject == &"another.thing", "a story's thing first held")
	check(watch.look(state, [&"some.thing"]).is_empty() and watch.look(state, [&"some.thing", &"another.thing"]).is_empty(), "put down and picked up: no gain")
	# A quest ended.
	state.quests["test.quest#done"] = 1 # TEST-ONLY
	state.quests["test.quest/step"] = 1
	found = watch.look(state, [&"some.thing"])
	check(found.size() == 1 and found[0].kind == GrowthWatch.QUEST_DONE and found[0].subject == &"test.quest", "a quest ended (its steps are no gain)")
	# learn.c enters a new skill at level 0 before it knows the lesson can be had: no gain yet.
	state.skills.set_raw_level(&"test.empty", 0) # TEST-ONLY
	check(watch.look(state, [&"some.thing"]).is_empty(), "a skill entered with nothing learned is not learned")
	state.skills.set_learned_progress(&"test.empty", 1) # TEST-ONLY
	found = watch.look(state, [&"some.thing"])
	check(found.size() == 1 and found[0].kind == GrowthWatch.SKILL_LEARNED and found[0].subject == &"test.empty", "with its first progress it is")
	state.skills.set_raw_level(&"test.empty", 1) # TEST-ONLY
	found = watch.look(state, [&"some.thing"])
	check(found.size() == 1 and found[0].kind == GrowthWatch.SKILL_LEVEL and found[0].value == 1, "and its first level is a level")
	state.skills.remove_skill(&"test.empty")
	watch.look(state, [&"some.thing"])
	state.quests.erase("test.quest#done")
	state.quests.erase("test.quest/step")
	# Many of a kind at once: a set-up, none told; the others still are.
	var many: Array[StringName] = [&"test.a", &"test.b", &"test.c", &"test.d"]
	for id: StringName in many:
		state.skills.set_raw_level(id, 1) # TEST-ONLY
	state.recovery.inner_force.maximum = force + 5 # TEST-ONLY
	found = watch.look(state, [&"some.thing"], 3)
	check(found.size() == 1 and found[0].kind == GrowthWatch.MAXIMUM_UP, "four skills at once are a set-up: only the maximum is told (%d)" % found.size())
	for id: StringName in many:
		state.skills.remove_skill(id)
	state.recovery.inner_force.maximum = force
	# reset(): the next look takes the state in afresh.
	watch.reset()
	state.recovery.inner_force.maximum = force + 1 # TEST-ONLY
	check(watch.look(state, []).is_empty(), "after reset() the first look tells nothing")
	state.recovery.inner_force.maximum = force
	check(GrowthMoments.text_of(GrowthWatch.Moment.new(GrowthWatch.MAXIMUM_UP, GrowthWatch.MANA, 40)) == "法力上限　40", "the words of a moment: " + GrowthMoments.text_of(GrowthWatch.Moment.new(GrowthWatch.MAXIMUM_UP, GrowthWatch.MANA, 40)))
	var taken := GrowthWatch.Moment.new(GrowthWatch.APPRENTICED, &"test.master")
	taken.family_id = &"family.fonxan"
	check(GrowthMoments.text_of(taken) == "拜入　" + GameContent.catalog().family(&"family.fonxan").display_name, "拜入 with the family's name: " + GrowthMoments.text_of(taken))


## TEST-ONLY: 精, 气 and 神 full.
static func _heal(state: CharacterState) -> void:
	for resource: CharacterResourceState in [state.essence, state.vitality, state.spirit]:
		resource.effective = resource.maximum
		resource.current = resource.maximum


func check(condition: bool, message: String) -> bool:
	assertions += 1
	if not condition:
		failures.append(message)
	return condition
