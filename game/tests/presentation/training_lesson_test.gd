extends RefCounted

## 跟师父学 (DECISIONS「跟师父学」): over the map a training is told in the fight's own pictures. Which
## move each beat is (TrainingMoves, TrainingShow.cast()); the ink's levels (LevelInk); the parts of a
## run a master arranged (TrainingLeg); the row only looked at, its empty slots filled one by one
## (BattleMoveRow); the scroll that carries the row, a 绝招 taught stamped into it (MomentBanner,
## GrowthWatch); the band's layout on small and large canvases; then in a session: an art learned for
## the first time gone through by the master, its tiles all in the row at the end, told on a scroll
## with the row; cut short by Esc and by a pad's B; no rule, number or draw touched by any of it;
## and what the 拜师 question shows of a school.
## TEST-ONLY fixtures: skill levels, potential, 内力 and the marks of lessons set directly.
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const SCHOOL: StringName = &"snow.school_compound.schoolhall.master"

var _count: int = 0
var _failures: Array[String] = []
var _session: WorldSessionController
var _state: CharacterState
var _hud: SharedGameplayUI
var _school: TeacherService


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_check_moves()
	_check_beats()
	await _check_ink(tree)
	await _check_row(tree)
	_check_watch()
	await _check_banner(tree)
	await _check_layout(tree)
	await _check_in_a_session(tree)
	return {"assertions": _count, "failures": _failures}


func _learned(levels: Dictionary) -> CharacterState:
	var state := CharacterState.new()
	for id: StringName in levels:
		state.skills.set_raw_level(id, int(levels[id]))
	return state


## The student's strokes go through the art's moves in turn, from one run on into the next; an
## answer is the art's 守; what the master feeds is of the kind that answer beats.
func _check_moves() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var state: CharacterState = _learned({&"sword": 20, &"fonxansword": 20, &"unarmed": 20, &"liuh-ken": 20})
	var moves: TrainingMoves = TrainingMoves.of(catalog.skill(&"fonxansword"), state, catalog)
	_check(moves.pieces.size() == 8 and moves.pieces.all(func(piece: BattleMoveRow.Piece) -> bool: return piece.owned and piece.number.is_empty()), "封山剑法's eight moves, no key on any (%d)" % moves.pieces.size())
	var struck: Dictionary[StringName, bool] = {}
	for turn: int in 6:
		var piece: BattleMoveRow.Piece = moves.strike(&"", true)
		_check(piece.tag != CombatMoveTags.GUARD, "the answers are kept out of the strokes (%s)" % piece.name)
		struck[piece.id] = true
	_check(struck.size() == 6, "six strokes, the six moves that are none of the answers (%d)" % struck.size())
	var again: TrainingMoves = TrainingMoves.of(catalog.skill(&"liuh-ken"), state, catalog)
	var first: BattleMoveRow.Piece = again.strike()
	_check(TrainingMoves.of(catalog.skill(&"liuh-ken"), state, catalog).strike().id != first.id, "the next run goes on with the next move")
	var answer: BattleMoveRow.Piece = moves.answer(CombatMoveTags.GUARD)
	var fed: BattleMoveRow.Piece = moves.fed(CombatMoveTags.GUARD)
	_check(answer != null and answer.tag == CombatMoveTags.GUARD and fed != null and fed.tag == CombatMoveTags.BEATS[CombatMoveTags.GUARD], "架开 answers with a 守, fed the kind a 守 beats (%s)" % (fed.tag if fed != null else &"none"))
	_check(not TrainingMoves.of(catalog.skill(&"force"), state, catalog).any() and TrainingMoves.of(null, state, catalog).strike() == null, "基本内功 has no moves: no tile")


## Every school's drill has a move to each beat of the kind its data names, and one beat wins its seal.
func _check_beats() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var drills: Dictionary = GrowthFx.training().get("drills", {})
	for skill_id: String in drills:
		var skill: SkillDefinition = catalog.skill(StringName(skill_id))
		var moves: TrainingMoves = TrainingMoves.of(skill, _learned({StringName(skill_id): 60}), catalog)
		var beats: Array = TrainingShow.cast(drills[skill_id]["beats"], moves)
		var fine: bool = beats.size() == (drills[skill_id]["beats"] as Array).size() and moves.skeleton() != null
		var earns: int = 0
		for beat: Dictionary in beats:
			earns += 1 if bool(beat.get("earn", false)) else 0
			var tag := StringName(String(beat.get("tag", "")))
			var piece: BattleMoveRow.Piece = beat.get("piece") as BattleMoveRow.Piece
			if beat["do"] == TrainingShow.BEAT_STRIKE:
				fine = fine and piece != null and (tag.is_empty() or piece.tag == tag or not moves.pieces.any(func(each: BattleMoveRow.Piece) -> bool: return each.tag == tag))
		for beat: Dictionary in TrainingShow.fed_beats(beats):
			# What he deals is never the student's own answer.
			fine = fine and (beat.get("piece") == null or (beat["piece"] as BattleMoveRow.Piece).tag != CombatMoveTags.GUARD)
		_check(fine and earns >= 1, "%s: a move to each stroke, its seal won by a beat (%d)" % [skill_id, earns])
	var plain: Array = [{"do": TrainingShow.BEAT_STRIKE, "span": 1.0}]
	_check(TrainingShow.cast(plain, null) == plain, "no moves known: the beats as they are")


## A mark at every level, one told every so many where they are many, each passed one jumping once.
func _check_ink(tree: SceneTree) -> void:
	var ink := LevelInk.new()
	tree.root.add_child(ink)
	ink.size = Vector2(420, 34)
	ink.tell("封山剑法", 17.0, 20.0)
	_check(ink._marks == ([17, 18, 19, 20] as Array[int]) and ink._told == ink._marks and ink.reached.is_empty(), "17 to 20: four marks (%s)" % [ink._marks])
	ink.value = 17.6
	_check(ink.reached.is_empty() and not ink.jumping(), "between two levels: nothing yet")
	ink.value = 19.2
	_check(ink.reached == ([18, 19] as Array[int]) and ink.jumping(), "two levels passed in one step: both jump (%s)" % [ink.reached])
	for frame: int in 40:
		await tree.process_frame
	_check(not ink.jumping(), "and settle")
	ink.value = 20.0
	_check(ink.reached.size() == 3 and is_equal_approx(ink.share(20.0), 1.0), "the end is a level too")
	ink.reach(20.0)
	_check(ink.reached.size() == 3 and is_equal_approx(ink.value, 20.0), "told the same end again: nothing starts over")
	ink.reach(21.0)
	ink.value = 21.0
	_check(ink._marks[-1] == 21 and ink.reached == ([18, 19, 20, 21] as Array[int]), "on over the end: one more level, the passed ones not again (%s)" % [ink.reached])
	await tree.process_frame
	ink.tell("倒乱七星步法", 3.0, 5.0)
	await tree.process_frame
	_check(is_equal_approx(ink.stroke_of("level", 0.0, 0.0, 0.0).w, ink.ink_rect().size.x), "another name before it: the stroke cut to its own length (%.0f, %.0f)" % [ink.stroke_of("level", 0.0, 0.0, 0.0).w, ink.ink_rect().size.x])
	ink.tell("封山剑法", 0.0, 60.0)
	_check(ink._marks.size() == 61 and ink._told.size() <= LevelInk.MARKS + 1 and ink._told[0] == 0 and ink._told[-1] == 60, "sixty levels: a mark each, few numbers (%s)" % [ink._told])
	ink.tell("打坐到 112", 100.0, 112.0, false)
	_check(ink._marks == ([100, 112] as Array[int]), "打坐: its two ends")
	ink.free()


## A row only looked at takes no press and no focus; its empty slots are filled one by one.
func _check_row(tree: SceneTree) -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var state: CharacterState = _learned({&"fonxansword": 20})
	var row := BattleMoveRow.new()
	row.inert = true
	tree.root.add_child(row)
	row.size = Vector2(700, 100)
	var pieces: Array[BattleMoveRow.Piece] = TrainingMoves.of(catalog.skill(&"fonxansword"), state, catalog).pieces
	row.show_pieces(pieces)
	await tree.process_frame
	_check(row.hits.is_empty() and row.mouse_filter == Control.MOUSE_FILTER_IGNORE and row.custom_minimum_size.y > 0.0, "no button on it, and its height")
	var tall: float = row.custom_minimum_size.y
	row.small = true
	_check(row.custom_minimum_size.y < tall, "small: no seals, no foot")
	row.small = false
	row.away = BattleMoveRow.ids_of(pieces)
	var id: StringName = pieces[2].id
	row.land(id, 0.2, Vector2(300, -200))
	_check(row.away.has(id) and row.is_coming(id), "on its way")
	for frame: int in 20:
		await tree.process_frame
	_check(not row.away.has(id) and not row.is_coming(id) and row.away.size() == pieces.size() - 1, "in its slot, the others still empty")
	row.land(id, 0.2)
	_check(not row.is_coming(id), "one that is there does not come twice")
	row.away = [] as Array[StringName]
	row.lit = pieces[0].id
	for frame: int in 20:
		await tree.process_frame
	_check(row._lifts[0] > 0.9 and row._lifts[1] < 0.1, "the one under way stands out")
	row.free()


## A 绝招 a lesson gives is told once, whose it is with it; one a later lesson replaces is not told
## again; an art the master has just gone through is told however many were learned with it.
func _check_watch() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var taught: int = 0
	for id: StringName in catalog.skill_ids():
		taught += catalog.skill(id).perform_when.size()
	_check(taught == 18, "eighteen lessons of a 绝招 in the game (%d)" % taught)
	var state: CharacterState = _learned({&"spring-blade": 40})
	var watch := GrowthWatch.new()
	watch.look(state, [], 3, [], GrowthMoments.taught_performs(state))
	_check(GrowthMoments.taught_performs(state).is_empty(), "none taught yet")
	state.marks["学了长亭送人远"] = 1
	var told: Array[GrowthWatch.Moment] = watch.look(state, [], 3, [], GrowthMoments.taught_performs(state))
	_check(told.size() == 1 and told[0].kind == GrowthWatch.PERFORM_TAUGHT and told[0].skill_id == &"spring-blade" and GrowthMoments.text_of(told[0]).begins_with("学会绝招　"), "taught: %s" % [told.map(func(each: GrowthWatch.Moment) -> String: return GrowthMoments.text_of(each))])
	var row: Array[BattleMoveRow.Piece] = GrowthMoments.row_of(told[0], state)
	_check(row.size() == TrainingMoves.of(catalog.skill(&"spring-blade"), state, catalog).pieces.size() + 1 and row[-1].gold() and row[-1].id == told[0].subject, "the art's row, the gold tile at its end")
	state.marks["学了孤灯照人眠"] = 1
	told = watch.look(state, [], 3, [], GrowthMoments.taught_performs(state))
	_check(told.size() == 1 and told[0].subject == &"lonelylamp", "the one that takes its place is told")
	state.marks.erase("学了孤灯照人眠")
	_check(watch.look(state, [], 3, [], GrowthMoments.taught_performs(state)).is_empty(), "the first one back: no news")
	var loaded := GrowthWatch.new()
	_check(loaded.look(state, [], 3, [], GrowthMoments.taught_performs(state)).is_empty(), "a journey loaded tells nothing")
	_check(GrowthMoments.taught_performs(CharacterState.new()).is_empty(), "nothing of an art not learned")
	for id: StringName in [&"unarmed", &"parry", &"dodge", &"liuh-ken"]:
		state.skills.set_raw_level(id, 1)
	told = loaded.look(state, [], 3, [], GrowthMoments.taught_performs(state), [&"liuh-ken"])
	_check(told.size() == 1 and told[0].kind == GrowthWatch.SKILL_LEARNED and told[0].subject == &"liuh-ken", "four learned at once: the one gone through is told (%d)" % told.size())
	_check(GrowthMoments.row_of(told[0], state).size() == 4, "with its row")
	state.skills.set_raw_level(&"fonxansword", 1)
	_check(loaded.look(state, [], 3, [], GrowthMoments.taught_performs(state), [], [&"fonxansword"]).is_empty(), "one he has still to go through is not told yet (a rest on the way)")
	told = loaded.look(state, [], 3, [], GrowthMoments.taught_performs(state), [&"fonxansword"])
	_check(told.size() == 1 and told[0].subject == &"fonxansword", "but as he has")
	_check(GrowthMoments.row_of(GrowthWatch.Moment.new(GrowthWatch.SKILL_LEARNED, &"unarmed"), state).is_empty() and GrowthMoments.row_of(GrowthWatch.Moment.new(GrowthWatch.SKILL_LEVEL, &"liuh-ken"), state).is_empty(), "a basic skill's scroll and a level's: words alone")


func _check_banner(tree: SceneTree) -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var state: CharacterState = _learned({&"fonxansword": 20})
	# (A canvas of its own: the pictures go by whole pixels of the screen, and a suite's window is tiny.)
	var screen := SubViewport.new()
	screen.size = Vector2i(960, 540)
	tree.root.add_child(screen)
	var banner := MomentBanner.new()
	screen.add_child(banner)
	banner.set_anchors_preset(Control.PRESET_TOP_LEFT)
	banner.size = Vector2(960, 540)
	banner.fit_hud(415.0, 0.0)
	var stamps: Array[int] = []
	banner.stamped.connect(func() -> void: stamps.append(1))
	var row: Array[BattleMoveRow.Piece] = TrainingMoves.with_perform(catalog.skill(&"fonxansword"), state, catalog, &"powerfocus")
	banner.present("学会绝招　「点」字诀", GrowthWatch.PERFORM_TAUGHT, Color.WHITE, 3.0, 36, row, &"powerfocus")
	_check(banner.row.visible and banner.row.away == ([&"powerfocus"] as Array[StringName]) and banner.stamping(), "the gold tile's slot empty at first")
	_check(Rect2(Vector2.ZERO, banner.size).encloses(banner.paper_rect()) and banner.paper_rect().position.x >= 415.0 and banner._sheet.get_rect().size.x >= banner.row.size.x, "the paper on the screen, clear of the card, its row on it (%s)" % [banner.paper_rect()])
	_check(is_equal_approx(banner.row.custom_minimum_size.y, banner.row.line_height() + 2.0), "nine tiles in one line at 720p")
	for frame: int in 60:
		banner.advance(1.0 / 60.0)
		await tree.process_frame
	_check(stamps.size() == 1 and banner.row.away.is_empty() and not banner.stamping(), "stamped in once the paper is open")
	banner.present("学会绝招　「点」字诀", GrowthWatch.PERFORM_TAUGHT, Color.WHITE, 3.0, 36, row, &"powerfocus")
	banner.fit_hud(415.0, 60.0)
	_check(not banner.row.visible and Rect2(415, 0, 545, 60).encloses(banner.paper_rect()), "over an open window: the words alone (%s)" % [banner.paper_rect()])
	banner.fit_hud(415.0, 0.0)
	banner.present("柳家拳　11 级", GrowthWatch.SKILL_LEVEL, Color.WHITE, 3.0, 36)
	_check(not banner.row.visible and banner._sheet.size.y < 80.0, "the next one without a row is small again")
	screen.free()


## Row, ink, name and 跳过 on the canvases the interface has: 720p, 1080p, 720p at 150%.
func _check_layout(tree: SceneTree) -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var service := LocalizationService.new()
	var screen := SubViewport.new()
	tree.root.add_child(screen)
	var progress := TrainingProgress.new()
	screen.add_child(progress)
	progress._build_band()
	progress.band.visible = true
	progress.band_stop.text = "跳过"
	for code: String in ["zh_CN", "en", "ru", "es_419"]:
		service.apply(code)
		for size: Vector2i in [Vector2i(960, 540), Vector2i(1440, 810), Vector2i(854, 480)]:
			screen.size = size
			var room := Rect2(Vector2.ZERO, size)
			var out: PackedStringArray = []
			for frame: int in 2:
				await tree.process_frame
			for id: StringName in catalog.skill_ids():
				var skill: SkillDefinition = catalog.skill(id)
				var leg := TrainingLeg.new()
				leg.skill = skill
				leg.title = TranslationServer.translate(skill.display_name)
				leg.form = {"form": TrainingShow.FORM_STRIKE, "weapon": ""}
				if TrainingLeg.has_form(skill):
					leg.moves = TrainingMoves.of(skill, _learned({skill.skill_id: 30}), catalog)
				leg.ink_to = 12.0
				progress.hud.turn_to(leg)
				var hud: TrainingHud = progress.hud
				var row: Rect2 = hud.row.get_global_rect()
				var ink: Rect2 = hud.ink.get_global_rect()
				if hud.ink.title_wide() > (hud.ink.size.x if hud.ink.above else hud.ink.ink_rect().position.x - LevelInk.GAP) or hud.ink.ink_rect().size.x < LevelInk.LEAST:
					out.append("%s's name cut or its stroke a stump: %s in %s" % [leg.title, hud.ink.title_wide(), hud.ink.ink_rect()])
				if (hud.row.visible and not room.encloses(row)) or not room.encloses(ink) or (hud.row.visible and row.intersects(progress.band_stop.get_global_rect())) or ink.intersects(progress.band_stop.get_global_rect()) or ink.position.y < size.y * 0.55:
					out.append("%s %s %s" % [skill.skill_id, row, ink])
			_check(out.is_empty(), "%s on %s: every skill's row and ink on the screen, clear of 跳过, its name whole: %s" % [code, size, ", ".join(out)])
	service.release()
	screen.free()


func _check_in_a_session(tree: SceneTree) -> void:
	_session = Work.create_session(tree)
	await tree.process_frame
	_state = _session.player_runtime().state
	_hud = _session.shared_ui()
	var map: WorldMapController = MapPlaces.enter(_session, &"snow.schoolhall", &"snow.schoolhall.master.1")
	var marker: WorldSpawnMarker2D = map.resolve_spawn_marker(&"snow.schoolhall.master.1")
	for offset: Vector2 in [Vector2(48, 0), Vector2(0, 48), Vector2(-48, 0), Vector2(0, -48)]:
		if MapPlacementValidator.is_valid_character_position(map, &"snow.schoolhall", marker.global_position + offset):
			map.runtime_player_body().global_position = marker.global_position + offset
			_session.player_runtime().set_world_location(map.location_for_zone(&"snow.schoolhall"))
			break
	await tree.physics_frame
	for frame: int in 3:
		await tree.process_frame
	_school = map.service(SCHOOL) as TeacherService
	var view: WorldVoxelView = map.get_node_or_null("MapView") as WorldVoxelView
	for frame: int in 400:
		await tree.process_frame
		if view.actors.has(_session.player_runtime().character_id) and view.actors.has(_school.npc.character_id):
			break
	await _check_question(tree)
	_school.request_apprentice()
	_hud.life_overlay.go_on()
	TestFeel.use()
	TestSettle.use()
	await _check_first_time(tree)
	await _check_strokes(tree, view)
	await _check_pair(tree, view)
	await _check_skipped(tree)
	TestSettle.restore()
	TestFeel.restore()
	_session.free()
	await tree.process_frame


## 拜师: what he teaches with moves of its own, a row each, none of them the player's, no kind told
## of a move they do not know; the word of the school's way beside its name.
func _check_question(tree: SceneTree) -> void:
	_hud.nearby.refresh()
	_hud.nearby.choose(_school.npc.character_id)
	_hud.interact()
	await tree.process_frame
	_hud.interaction_panel.press(TranslationServer.translate("拜师"))
	for frame: int in 4:
		await tree.process_frame
	var exhibit: VBoxContainer = _hud.confirm_prompt.exhibit
	var arts: Array[Node] = exhibit.get_children()
	_check(_hud.confirm_prompt.is_asking() and exhibit.visible and arts.size() == 2, "柳淳风's two arts under his name (%d)" % arts.size())
	var ways: Array[String] = []
	var dark: bool = true
	for art: ArtSample in arts:
		ways.append(art.way.text)
		_check(art.title.size.x > 20 and art.way.size.x > 20 and not art.title.get_global_rect().intersects(art.way.get_global_rect()), "name and style both have room to be read")
		dark = dark and art.row.hits.is_empty() and art.row.pieces.size() >= 4 and art.row.pieces.all(func(piece: BattleMoveRow.Piece) -> bool: return not piece.owned and not piece.read and piece.tag == CombatMoveTags.NONE)
	ways.sort()
	_check(dark and ways == (["候隙", "抢压"] as Array[String]), "dark tiles that tell no kind, the word of each way: %s" % [ways])
	var frame_rect: Rect2 = _hud.frame_rect()
	_check(arts.all(func(art: Control) -> bool: return art.get_global_rect().end.x <= frame_rect.end.x), "inside the paper")
	_state.skills.set_raw_level(&"liuh-ken", 3)
	var own: Array[bool] = []
	for id: StringName in [&"liuh-ken", &"fonxansword"]:
		own.append(TrainingMoves.offered(GameContent.catalog().skill(id), _state, GameContent.catalog())[0].owned)
	_state.skills.remove_skill(&"liuh-ken")
	_check(own == ([true, false] as Array[bool]), "one they have already is not dark")
	_hud.confirm_prompt.cancel()
	await tree.process_frame
	_hud.confirm_prompt.ask("别的事？", "好")
	_check(not exhibit.visible and exhibit.get_child_count() == 0, "the next question carries none of it")
	_hud.confirm_prompt.dismiss()
	for back: int in 4:
		if _hud.panel_open():
			_hud.dismiss_current_panel()
		await tree.process_frame
	_check(not _hud.panel_open(), "every page away again")


## TEST-ONLY: a pupil far enough for the sword, everything else known.
func _ready_for_sword() -> void:
	for id: StringName in [&"unarmed", &"parry", &"dodge", &"sword", &"force", &"fonxanforce", &"literate", &"chaos-steps", &"liuh-ken"]:
		_state.skills.set_raw_level(id, 6)
	_state.skills.map_skill(&"force", &"fonxanforce")
	_state.recovery.inner_force.maximum = 600
	_state.recovery.inner_force.current = 600
	_state.progression.combat_experience = 40000
	_state.progression.potential = _state.progression.potential_spent + 120
	for resource: CharacterResourceState in [_state.essence, _state.vitality, _state.spirit]:
		resource.effective = resource.maximum
		resource.current = resource.maximum


func _check_first_time(tree: SceneTree) -> void:
	_ready_for_sword()
	_hud.growth_moments.take_in()
	_hud.growth_moments.look_now()
	_school.interact()
	await tree.process_frame
	var page: TeacherPanel = _school.ui
	var progress: TrainingProgress = page.progress
	page.big_plate.pressed.emit()
	var names: Array[StringName] = []
	var named: int = 0
	var lit: bool = false
	var numbers: String = ""
	var still: bool = true
	var heard: bool = false
	var with_row: bool = false
	var forms: Dictionary[StringName, bool] = {}
	var frames: int = 0
	while progress.running() and frames < 1200:
		await tree.process_frame
		frames += 1
		if progress.show_stage != null and not heard:
			heard = true
			progress.show_stage.move_shown.connect(func(mine: bool, piece: BattleMoveRow.Piece, _seconds: float, told: bool) -> void:
				if told and not mine:
					names.append(piece.id))
		if progress._done_at >= 0.0:
			numbers = _numbers() if numbers.is_empty() else numbers
			still = still and numbers == _numbers()
		if progress.leg != null and progress.leg.skill != null:
			forms[progress.leg.skill.skill_id] = true
			if progress.leg.first:
				named = progress.leg.moves.pieces.size()
				lit = progress.hud.row.away.is_empty()
				with_row = with_row or (_hud.growth_moments.banner.showing() and _hud.growth_moments.banner.row != null and _hud.growth_moments.banner.row.visible)
	_check(forms.has(&"fonxansword") and named == 8 and names.size() == 8, "the master goes through all eight moves of 封山剑法, each named (%d of %d; %s)" % [names.size(), named, forms.keys()])
	_check(lit, "all eight in the row at the end")
	_check(_state.skills.raw_level(&"fonxansword") > 0 and with_row, "its scroll carries the row while the window is aside")
	_check(not numbers.is_empty() and still, "the steps were done before the show; 潜能, levels and 内力 stay as they are while it plays: %s" % numbers)
	_check(frames < 60 * 10, "no longer than a trip's show (%d frames)" % frames)
	page.close_panel()
	await tree.process_frame


func _numbers() -> String:
	return "%d %d %d %d" % [_state.progression.potential_spent, _state.skills.raw_level(&"fonxansword"), _state.skills.learned_progress(&"fonxansword"), _state.recovery.inner_force.current]


## Where its leading hand is while it stands on guard: looked at with the figure put back after.
static func _hand_on_guard(figure: Person) -> Vector3:
	var pose: VoxelFightPose = figure.fight_pose
	figure.seize_pose(figure.guard_pose())
	figure.show_pose()
	var hand: Vector3 = figure.hand(0)
	figure.seize_pose(pose)
	figure.show_pose()
	return hand


## An art without a drill, the master a moment ahead: each of the student's strokes is back on guard
## before the next begins.
func _check_strokes(tree: SceneTree, view: WorldVoxelView) -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var me: StringName = _session.player_runtime().character_id
	var figure: Person = (view.actors[me] as Node3D).get_child(0) as Person
	var sword: SkillDefinition = catalog.skill(&"sword")
	var show := TrainingShow.new()
	tree.root.add_child(show)
	var off_guard: Array[bool] = []
	show.move_shown.connect(func(mine: bool, _piece: BattleMoveRow.Piece, _seconds: float, _named: bool) -> void:
		if mine:
			off_guard.append(figure.hand(0).distance_to(_hand_on_guard(figure)) > 0.12))
	_check(show.begin(view, me, _school.npc.character_id, TrainingShow.at_pace(TrainingShow.form_for(TrainingRun.Kind.LEARN, sword, &"")), TrainingMoves.of(sword, _state, catalog)), "基本剑法 with the master")
	var reach: float = 0.0
	# The world's own hours stand still: what is drawn now, the show would have drawn.
	_session.set_process(false)
	var stream: int = _session.world_interaction_random_source().capture_random_state().state
	for frame: int in 200:
		await tree.process_frame
		reach = maxf(reach, figure.frame.to_local(figure.hand(0)).z)
	_check(off_guard.size() >= 4 and not off_guard.has(true) and reach > 0.6, "each stroke whole: on guard as the next begins (%s, reaching %.2f)" % [off_guard, reach])
	_check(_session.world_interaction_random_source().capture_random_state().state == stream, "the show takes nothing from the world's random stream")
	_session.set_process(true)
	show.free()
	await tree.process_frame


## Esc, a pad's B, a click: the show is cut short at once, whatever the master is at.
## 打斗动作: a drill with the master near enough is an exchange of the two; standing too near they make room for
## each other, and go back when it is over; too far apart, each goes through his own part in the air.
func _check_pair(tree: SceneTree, view: WorldVoxelView) -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var me: StringName = _session.player_runtime().character_id
	var map: WorldMapController = _session.active_map() as WorldMapController
	var student: Person = view.actors[me].get_child(0)
	var master: Person = view.actors[_school.npc.character_id].get_child(0)
	var there: Vector2 = map.runtime_body_for_character(_school.npc.character_id).global_position
	var stood: Vector2 = map.runtime_player_body().global_position
	_session.set_process(false)
	for apart: float in [36.0, 48.0, 130.0]:
		map.runtime_player_body().global_position = there + (stood - there).normalized() * apart # TEST-ONLY
		for skill_id: StringName in [&"fonxansword", &"ghost-hat-sword", &"liuh-ken"]:
			var note: String = "%s %.1f apart" % [skill_id, apart/32.0]
			for frame: int in 20:
				await tree.process_frame
			var skill: SkillDefinition = catalog.skill(skill_id)
			var show := TrainingShow.new()
			tree.root.add_child(show)
			_check(show.begin(view, me, _school.npc.character_id, TrainingShow.form_for(TrainingRun.Kind.LEARN, skill, &""), TrainingMoves.of(skill, _state, catalog)), note)
			var met: int = 0
			var moved: bool = false
			var idle: int = 0
			var longest: int = 0
			for frame: int in 300:
				await tree.process_frame
				met += 1 if show.exchange() != null else 0
				moved = moved or show.moving(true)
				idle = 0 if show.moving(false) or master.holds(master.guard_pose()) else idle + 1
				longest = maxi(longest, idle)
			_check(moved and (met > 30) == (apart < 100.0), "%s: %s (%d frames)" % [note, "the two meet" if apart < 100.0 else "each in the air", met])
			_check(longest < 20, "%s: the master is not left as a blow had him (%d frames)" % [note, longest])
			var jump: float = 0.0
			var before: Vector3 = student.position
			show.end()
			for frame: int in 60:
				await tree.process_frame
				jump = maxf(jump, student.position.distance_to(before))
				before = student.position
			_check(student.position.is_zero_approx() and master.position.is_zero_approx() and jump < 0.1, "%s: over, both back where they stood, no jump (%s, %s, %.2f in a frame)" % [note, student.position, master.position, jump])
			show.free()
	map.runtime_player_body().global_position = stood
	_session.set_process(true)
	await tree.process_frame


func _check_skipped(tree: SceneTree) -> void:
	var presses: Dictionary[String, InputEvent] = {}
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	presses["Esc"] = key
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_B
	pad.pressed = true
	presses["a pad's B"] = pad
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(200, 300)
	presses["a click"] = click
	for how: String in presses:
		_ready_for_sword()
		_state.skills.remove_skill(&"fonxansword")
		_hud.growth_moments.take_in()
		_hud.growth_moments.look_now()
		_school.interact()
		await tree.process_frame
		var page: TeacherPanel = _school.ui
		var progress: TrainingProgress = page.progress
		page.big_plate.pressed.emit()
		var frames: int = 0
		while frames < 600 and (progress.leg == null or not progress.leg.first or progress.show_stage.rounds < 2):
			await tree.process_frame
			frames += 1
		_check(progress.staged() and progress.leg != null and progress.leg.first and tree.root.gui_get_focus_owner() == progress.band_stop, "%s: the master is at it, 跳过 has the keys" % how)
		if how == "Esc":
			# The pause holds the master where he is.
			tree.paused = true
			var at: int = progress.show_stage.rounds
			var empty: int = progress.hud.row.away.size()
			for frame: int in 90:
				await tree.process_frame
			_check(progress.show_stage.rounds == at and progress.hud.row.away.size() == empty, "the pause holds what is shown (%d, %d)" % [progress.show_stage.rounds, at])
			tree.paused = false
		tree.root.push_input(presses[how], true)
		await tree.process_frame
		await tree.process_frame
		_check(not progress.running() and not progress.staged() and not progress.band.visible and _state.skills.raw_level(&"fonxansword") > 0, "%s: over at once, the art learned all the same" % how)
		var up: InputEvent = presses[how].duplicate()
		up.set("pressed", false)
		tree.root.push_input(up, true)
		await tree.process_frame
		page.close_panel()
		for frame: int in 20:
			await tree.process_frame


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append(message)
