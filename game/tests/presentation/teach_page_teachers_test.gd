extends RefCounted

## 请教一页 二 (DECISIONS「请教一页」): every teacher of the game's 请教 page as the player gets it.
## Each is put beside the player in 柳淳风's hall, the player made their disciple (TEST-ONLY), and
## the page opened on the interaction popup at the tightest window (1280×720 at the default
## interface size: 960×540). For three students — one who knows nothing, one part of the way with
## potential to spend (in every language), one with no potential left; the first and the last in
## the source language and on the two narrowest papers — only the chart may scroll. The numbers over
## it, the chosen skill, the lines under it and the plates lie whole on the paper and apart, a
## plate's word has its room; what 「请师父安排」 does is said, or why it does nothing; and every
## tile says what can be done with it: one that rises has a lit plate (「学一级」 at the level's
## price where a lesson is to be had, 「练到 N 级」 for nothing where practice raises it; a lesson
## not paid beside that is dark, and why is said), one short of potential a dark plate and how
## much is missing, one at its top or under a lock its reason (a skill's own sentence too long for
## a narrow paper is cut at a line's end and said whole to whoever rests on the tile). Before that, the player as
## they come (of no school, nobody's student) opens each page: where the teacher teaches them
## nothing, every tile is locked for it and the page says why once, in his own words where he has
## some, with the 拜师 for a way where he takes apprentices.

const Work := preload("res://tests/runtime/snow_work_income_test.gd")
## Not fewer teachers than the game had when this was written (a new one is covered as it comes).
const LEAST_TEACHERS: int = 57
## The suite is in three parts, so that none outgrows the gate's time for one suite (ten minutes; a
## half of it took nine on a slow one of the PR's machines): this one looks at the teachers of
## PART_ONE (the families' masters, 雪亭镇's), teach_page_teachers_latemoon_test.gd at PART_TWO's,
## and teach_page_teachers_rest_test.gd at everyone else (a new region's teachers go there: when
## that part grows long, a region moves to another).
const PART_ONE: Array[String] = ["common.", "snow."]
const PART_TWO: Array[String] = ["latemoon.", "cloud.", "temple."]
## The students other than "part" are looked at in the source language and on the two narrowest
## papers (ru 222 px, es 255 px): what only they show (a newcomer's locks and where to turn, the
## dark plates of one with no potential) has the least room there.
const NARROW: Array[String] = ["zh_CN", "ru", "es_419"]
## The narrowest paper the popup gives the page (Russian's bookmarks are the widest).
const LEAST_PAPER: float = 220.0
## The content scale of the least interface (ApplicationUiScale.pixel_factor(): never over 150 %
## of the window's stretch) on the suite's 1280×720 window.
const LEAST_INTERFACE: float = 1.5

var _count: int = 0
var _failures: Array[String] = []
var _session: WorldSessionController
var _state: CharacterState
var _hud: SharedGameplayUI
var _popup: InteractionPanel
var _map: WorldMapController
var _kept: Dictionary = {}
## The marks a teacher's own condition asked for (TEST-ONLY, taken back with the teacher).
var _granted: Array[String] = []
## What was seen: the marks met, the widest row, the pages looked at.
var _marks: Dictionary[int, int] = {}
var _most_columns: int = 0
var _looked: int = 0
## The narrowest paper met, and the skills whose reason was cut for want of room (on how many pages).
var _narrowest: float = 10000.0
var _cut: Dictionary[StringName, int] = {}
## What is said of a tile's plates that went under them in lines of its own, and what found no
## room on the paper (its tile's hover says it).
var _under: int = 0
var _hovered: int = 0
## The teachers who teach a stranger nothing, those of them who name the 拜师 for a way, and those
## who answer in words of their own.
## Tiles with nothing to press that name somewhere to turn.
var _ways: int = 0
## Pages whose dark plate has the next step under it.
var _nexts: int = 0
var _refusing: int = 0
var _with_way: int = 0
var _own_words: int = 0


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	TestSettle.use()
	var size_before: Vector2i = tree.root.size
	var scale_before: float = tree.root.content_scale_factor
	tree.root.size = Vector2i(1280, 720)
	tree.root.content_scale_factor = 4.0 / 3.0
	_session = Work.create_session(tree)
	await tree.process_frame
	await _to_snow(tree)
	_state = _session.player_runtime().state
	_hud = _session.shared_ui()
	_popup = _hud.interaction_panel
	_map = MapPlaces.enter(_session, &"snow.schoolhall", &"snow.schoolhall.master.1")
	_check(_map != null, "in the 武馆's hall")
	await tree.physics_frame
	await _frames(tree, 2)
	_keep()
	var language := LocalizationService.new()
	var codes: Array[String] = []
	for known: LanguageDefinition in language.catalog().languages():
		codes.append(known.code)
	_check(codes.size() >= 9 and codes.has("zh_CN") and codes.has("ru"), "every language: %s" % [codes])
	var catalog: ContentCatalog = GameContent.catalog()
	var teachers: Array[NpcDefinition] = []
	for definition: NpcDefinition in catalog.npcs():
		if definition.teaching() != null and not NpcTeacher.teachable_skills(definition, catalog).is_empty():
			teachers.append(definition)
	_check(teachers.size() >= LEAST_TEACHERS, "the game's teachers: %d" % teachers.size())
	var mine: Array[NpcDefinition] = []
	for definition: NpcDefinition in teachers:
		if _mine(definition):
			mine.append(definition)
	var least: Dictionary = _least()
	_check(mine.size() >= int(least["teachers"]), "this part's teachers: %d" % mine.size())
	var busiest: NpcDefinition = null
	for definition: NpcDefinition in mine:
		await _test_teacher(tree, definition, language, codes)
		if busiest == null or NpcTeacher.teachable_skills(definition, catalog).size() > NpcTeacher.teachable_skills(busiest, catalog).size():
			busiest = definition
	# The least interface the settings give (界面缩放「大」 on 2560×1440: 853×480 units, where this
	# suite's own is 960×540): the popup's paper is no smaller there. The teacher of the most
	# skills once more, every student and language as before.
	var looked: int = _looked
	tree.root.content_scale_factor = LEAST_INTERFACE
	await _frames(tree, 3)
	if busiest != null:
		await _test_teacher(tree, busiest, language, codes)
	_check(_looked >= looked + 15 and is_equal_approx(tree.root.content_scale_factor, LEAST_INTERFACE), "the least interface: %d pages more of %s" % [_looked - looked, "" if busiest == null else busiest.display_name])
	tree.root.content_scale_factor = 4.0 / 3.0
	await _frames(tree, 3)
	language.apply("zh_CN")
	language.release()
	_check(_marks.size() == 4 and _looked >= mine.size() * 15, "every mark met (%s), %d pages looked at" % [_marks, _looked])
	_check(_ways >= int(least["ways"]) and _nexts >= int(least["nexts"]), "tiles with nothing to press name where to turn: %d; dark plates with the next step under them: %d" % [_ways, _nexts])
	# Most teach only their own: a stranger is told so, with the 拜师 where there is one.
	_check(_refusing >= int(least["refusing"]) and _with_way >= int(least["with_way"]) and _own_words >= int(least["own_words"]), "%d teach a stranger nothing and say why (%d name the 拜师, %d in words of their own)" % [_refusing, _with_way, _own_words])
	_check(_most_columns in [1, 2], "branches stand in one or two columns: %d across" % _most_columns)
	# A reason is cut only on the narrowest papers, and only these skills' own long sentences.
	_check(_narrowest >= LEAST_PAPER and _cut.keys().all(func(skill_id: StringName) -> bool: return (least["cuts"] as Array).has(skill_id)), "the narrowest paper %d px; reasons cut for want of room: %s, in %d pages (%d times what is said of the plates wrapped under them, %d times it was the tile's hover's)" % [int(_narrowest), _cut, _looked, _under, _hovered])
	TestSettle.restore()
	TestDay.restore()
	tree.root.size = size_before
	tree.root.content_scale_factor = scale_before
	_session.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures}


## Whether this part of the suite looks at `definition`.
func _mine(definition: NpcDefinition) -> bool:
	return _of(definition, PART_ONE)


func _of(definition: NpcDefinition, regions: Array[String]) -> bool:
	var id: String = String(definition.definition_id)
	return regions.any(func(region: String) -> bool: return id.begins_with(region))


## What this part met at least when it was written, so that none of its checks is idle: its
## teachers; those who teach a stranger nothing, who name the 拜师, who refuse in words of their
## own; the tiles with nothing to press that name where to turn; the dark plates with the next step
## under them. And the only skills whose reason may be cut on a narrow paper (their own long
## sentence, in the languages of long words: their tiles say it whole).
func _least() -> Dictionary:
	return {"teachers": 14, "refusing": 14, "with_way": 9, "own_words": 2, "ways": 800, "nexts": 20, "cuts": []}


## One teacher: beside the player, their page for each student.
func _test_teacher(tree: SceneTree, definition: NpcDefinition, language: LocalizationService, codes: Array[String]) -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var who: String = "%s %s" % [definition.definition_id, definition.display_name]
	_restore()
	# TEST-ONLY: the teacher comes to the player (WorldMapNpcs' own way of bringing one in).
	var npc: NpcRuntimeState = _map.npcs._new_beside(_session.player_runtime().character_id, definition)
	if not _check(npc != null, "%s stands beside the player" % who):
		return
	await _frames(tree, 2)
	var service: TeacherService = null
	for node: WorldService in _map.service_nodes:
		if node is TeacherService and (node as TeacherService).npc == npc:
			service = node as TeacherService
	var skills: Array[StringName] = NpcTeacher.teachable_skills(definition, catalog)
	# The player as they come first (one who waits on something offers nothing till then).
	if service != null and service.can_teach():
		_dress("new", skills, npc)
		for code: String in ["zh_CN", "ru", "pt_BR"]:
			language.apply(code)
			await _frames(tree, 1)
			var what: String = "%s, as they come, %s" % [who, code]
			if _check(await _open(tree, service), "%s: the page opens" % what):
				await _test_page(tree, service.ui, what)
				_test_refusal(service, what, code == "zh_CN")
			_hud._presentation_layout.close_frame()
			await _frames(tree, 1)
		language.apply("zh_CN")
	_disciple_of(definition)
	await _frames(tree, 1)
	# What is in reach is read every tenth of a second (the status card): read now, so one who
	# began to teach this frame (the mark `teaches_when` waited for) shows the 请教 he now has.
	_hud.nearby.refresh()
	if _check(service != null and service.can_teach(), "%s teaches the player" % who):
		for student: String in ["new", "part", "spent"]:
			_dress(student, skills, npc)
			for code: String in (codes if student == "part" else NARROW):
				# The language first: changing it closes the windows that are up.
				language.apply(code)
				await _frames(tree, 1)
				var what: String = "%s, %s, %s" % [who, student, code]
				if _check(await _open(tree, service), "%s: the page opens" % what):
					await _test_page(tree, service.ui, what)
				_hud._presentation_layout.close_frame()
				await _frames(tree, 1)
			language.apply("zh_CN")
	_map.npcs.vanish(npc)
	_map.npcs._drop_npc(npc)
	await _frames(tree, 1)


## The page of a teacher who teaches the player nothing: every tile locked for it, why said once
## under them, no question of his asked, nothing to press; counted once (`count`).
func _test_refusal(service: TeacherService, what: String, count: bool) -> void:
	var ui: TeacherPanel = service.ui
	var board: TeachBoard = ui.board
	if board == null or not board.refused:
		return
	var first: TeachBoard.Tile = board.tiles[0]
	var same: bool = board.tiles.all(func(tile: TeachBoard.Tile) -> bool: return tile.why == first.why)
	_check(board.tiles.all(func(tile: TeachBoard.Tile) -> bool: return tile.mark == TeachBoard.Mark.LOCKED and not tile.why.is_empty()), "%s: every tile is locked, each with why" % what)
	# The one reason they share, said once; else how many are locked (each says its own when pointed at).
	var once: String = first.why if same else _line(TeachBoard.LOCKS, {"count": TeachBoard.count_of(board.tiles.size())})
	_check(ui.plate_text.visible and ui.plate_text.text == once, "%s: why he teaches none of it, once (%s; expected %s)" % [what, ui.plate_text.text, once])
	_check(ui.big_plate.disabled and ui.after_text.text.is_empty() and not ui.ask_label.visible and not ui.locks_text.visible, "%s: nothing to press, no question asked, no locks counted" % what)
	var way: String = board.way(first)
	_check(service.takes_apprentices() == (way == TranslationServer.translate(TeachBoard.WAY_APPRENTICE)), "%s: the 拜师 for a way where he takes apprentices (%s)" % [what, way])
	# Where to turn stands on the page, under why.
	_check(way.is_empty() or (ui.bar_text.visible and ui.bar_text.text == way), "%s: the way is on the page (%s)" % [what, ui.bar_text.text])
	if count:
		_refusing += 1
		_with_way += 1 if service.takes_apprentices() else 0
		_own_words += 1 if first.why.begins_with(service.display_name()) else 0


## The page with nothing pointed at, then each tile pointed at.
func _test_page(tree: SceneTree, ui: TeacherPanel, what: String) -> void:
	ui.refresh()
	if not _check(ui.board != null and ui.panel.visible and ui.panel.on_paper, "%s: the page is up on the paper" % what):
		return
	ui._point(&"")
	await _frames(tree, 2)
	_check_layout(ui, "%s, nothing pointed at" % what)
	_test_plate_line(ui, what)
	for tile: TeachBoard.Tile in ui.board.tiles:
		_marks[tile.mark] = int(_marks.get(tile.mark, 0)) + 1
		ui.grid.tiles[tile.skill_id].grab_focus()
		ui._point(tile.skill_id)
		await _frames(tree, 2)
		var at: String = "%s, %s pointed at" % [what, tile.skill_id]
		_check_layout(ui, at)
		_check(ui.name_text.visible and ui.name_text.text.begins_with(TranslationServer.translate(tile.skill.display_name)), "%s: its name (%s)" % [at, ui.name_text.text])
		match tile.mark:
			TeachBoard.Mark.RISES:
				_test_rising(ui, tile, at)
			TeachBoard.Mark.SHORT:
				_test_short(ui, tile, at)
			_:
				_check(not ui.tile_plates.visible and not tile.why.is_empty() and ui.why_text.visible and ui.why_text.text == tile.why, "%s: no plate, and why (%s)" % [at, ui.why_text.text])
				# Where to turn says something else than why (a rule's own refusal has no way).
				_check(not TeachBoard.says_again(ui.way_text.text, tile.why), "%s: the way does not say why again (%s)" % [at, ui.way_text.text])
				_ways += 1 if not ui.way_text.text.is_empty() else 0
	ui._point(&"")
	# (The lines under the tiles are fitted to the paper again with the next frame.)
	await _frames(tree, 2)
	_looked += 1


## With nothing pointed at: what 「请师父安排」 does where it is lit; where it is dark, why, by what
## the tiles show — something still rises (it is not his to arrange: its own tile), else the
## potential is short of every level (by the least of them), else all of it is at its top.
func _test_plate_line(ui: TeacherPanel, what: String) -> void:
	var board: TeachBoard = ui.board
	var said: String = ui.plate_text.text if ui.plate_text.visible else ""
	if board.refused:
		# (He teaches the player nothing: _test_refusal().)
		_check(not said.is_empty() and ui.big_plate.disabled and ui.next_text.text.is_empty() and not ui.next_text.visible, "%s: nothing to arrange, and why (%s); no next step of the 武学 page for one he does not teach (%s)" % [what, said, ui.next_text.text])
		return
	var rising: Array[TeachBoard.Tile] = []
	var least: int = 0
	for tile: TeachBoard.Tile in board.tiles:
		if tile.mark == TeachBoard.Mark.RISES:
			rising.append(tile)
		if tile.mark == TeachBoard.Mark.SHORT and tile.short > 0 and (least == 0 or tile.short < least):
			least = tile.short
	# Under a dark plate the page says where to turn next too (the 武学 page's first step), unless
	# it says what holds this run back; a lit plate is the next step itself.
	var next: String = "" if board.plate_acts() or not board.bar_line().is_empty() else board.next_step()
	_check(ui.next_text.text == next and (next.is_empty() or not board.plate_acts()) and not (ui.next_text.visible and next.is_empty()), "%s: where to turn next under a dark plate (%s; expected %s)" % [what, ui.next_text.text, next])
	_nexts += 1 if ui.next_text.visible else 0
	var dark_lines: Array[String] = [_line(TeachBoard.PLATE_DONE)]
	if least > 0:
		dark_lines.append(_line(TeachBoard.PLATE_SHORT, {"short": least}))
	if not ui.big_plate.disabled:
		# Lit: it takes something up, the tiles it raises know how far, and the line says it.
		var arranged: bool = board.tiles.any(func(tile: TeachBoard.Tile) -> bool: return tile.arranged > tile.level)
		_check(not rising.is_empty() and arranged and not said.is_empty() and not dark_lines.has(said), "%s: what 「%s」 does is said (%s)" % [what, ui.big_plate.word, said])
		return
	var why: String = dark_lines.back()
	if rising.size() == 1:
		why = _line(TeachBoard.PLATE_OUTSIDE_ONE, {"skill": TranslationServer.translate(rising[0].skill.display_name)})
	elif rising.size() > 1:
		why = _line(TeachBoard.PLATE_OUTSIDE, {"count": TeachBoard.count_of(rising.size())})
	_check(said == why, "%s: 「%s」 is dark, and why is said: %s (expected %s)" % [what, ui.big_plate.word, said, why])


## A tile that rises: a lit plate takes it up now. A lesson to be had has 「学一级」 with the
## level's price, dark where what is at hand does not pay it; practice that raises it has its own
## plate, lit and free, and a dark lesson beside that says why under the two.
func _test_rising(ui: TeacherPanel, tile: TeachBoard.Tile, at: String) -> void:
	var lesson_lit: bool = TestTeachPage.shows(ui, ui.one_plate)
	var top_lit: bool = TestTeachPage.shows(ui, ui.top_plate)
	_check((lesson_lit or top_lit) and tile.why.is_empty(), "%s: it rises, a plate can be pressed" % at)
	_check(ui.one_plate.visible == tile.lesson and lesson_lit == (tile.lesson and tile.paid) and (not tile.lesson or ui.one_plate.price == tile.price), "%s: 「学一级」 for a lesson to be had (%s), lit where it is paid (%s), at the level's price ◇%d" % [at, tile.lesson, tile.paid, tile.price])
	if tile.offer != null:
		_check(top_lit and ui.top_plate.price == 0 and tile.offer.ceiling > tile.level and ui.top_plate.word.contains(str(tile.offer.ceiling)), "%s: practice raises it to %d for no potential: 「%s」" % [at, tile.offer.ceiling, ui.top_plate.word])
		if tile.lesson and not tile.paid:
			# The lesson beside it is dark: why, after the dark plate's own word.
			var short: String = TranslationServer.translate("潜能差 {short}").format({"short": tile.short})
			var dark: String = ShownText.of(ui.one_plate.word + TranslationServer.translate(" · ") + (tile.lesson_why if not tile.lesson_why.is_empty() else short))
			_check((not tile.lesson_why.is_empty() or tile.short > 0) and _said_of_plates(ui, dark), "%s: the lesson beside the practice is dark, and why is said (%s)" % [at, dark])
	elif tile.paid and tile.practised and not tile.no_practice.is_empty():
		# Practice raises nothing now: why, beside the lesson that does.
		_check(_said_of_plates(ui, ShownText.of(tile.no_practice)), "%s: why practice raises nothing now is said (%s)" % [at, tile.no_practice])


## A tile short of potential: 「学一级」 dark at the level's price, nothing else to press, and what
## is missing said (how much potential; where no price can be told, that there is none).
func _test_short(ui: TeacherPanel, tile: TeachBoard.Tile, at: String) -> void:
	var dark: bool = ui.tile_plates.visible and ui.one_plate.visible and ui.one_plate.disabled and ui.one_plate.price == tile.price and not TestTeachPage.shows(ui, ui.top_plate)
	var missing: String = _line(TeachBoard.WHY_NO_POTENTIAL) if tile.price <= 0 else _line("潜能差 {short}", {"short": tile.short})
	_check(dark and tile.lesson and not tile.paid and (tile.price <= 0 or tile.short > 0) and _said_of_plates(ui, missing), "%s: short of potential, the plate dark with what is missing (%s)" % [at, missing])


## `line` filled with `values` as the shown language shows it (the page's own way: TeachBoard._fill()).
func _line(line: String, values: Dictionary = {}) -> String:
	return ShownText.of(TranslationServer.translate(line).format(values))


## `words`, said of the pointed tile's plates, are on the page: beside the plates, on a line or in
## lines under them (all of them standing there, else the tile says them whole), or (the paper has
## no room) on the tile for whoever rests on it.
func _said_of_plates(ui: TeacherPanel, words: String) -> bool:
	if ui.aside_text.visible and ui.aside_text.text == words:
		return true
	var view: TeachTile = ui.grid.tiles.get(ui.picked)
	if ui.why_text.visible and ui.why_text.text.split("\n").has(words):
		_under += 1
		return ui.why_text.get_visible_line_count() >= ui.why_text.get_line_count() or (view != null and view.tooltip_text == ui.why_text.text)
	if view != null and view.tooltip_text.split("\n").has(words):
		_hovered += 1
		return true
	return false


## Every branch is on the chart, with room for the names, levels and figures. Focusing a
## skill scrolls it into view without taking the prices and the detail off the paper.
func _check_chart(ui: TeacherPanel, wrong: Array[String]) -> void:
	var chart: TeachGrid = ui.grid
	if ui.chart_scroll.get_h_scroll_bar().visible or chart.size.x > ui.chart_scroll.size.x + 0.5:
		wrong.append("the chart is wider than its scroll")
	var placed: Array[TeachTile] = []
	for row: Array in chart.rows:
		_most_columns = maxi(_most_columns, row.size())
		for view: TeachTile in row:
			var id: StringName = view.tile.skill_id
			var slip: MartialChartNode = view.plaque
			var face := Rect2(Vector2.ZERO, view.size).grow(0.5)
			if _seen(view, chart) <= 0.99 or placed.has(view):
				wrong.append("%s off the chart or repeated" % id)
			if not face.encloses(slip.get_rect()) or not face.encloses(view.figure_rect) or slip.get_rect().intersects(view.figure_rect):
				wrong.append("%s: name %s and figure %s in %s" % [id, slip.get_rect(), view.figure_rect, view.size])
			if view.lesson_rect.has_area() and (not face.encloses(view.lesson_rect) or slip.get_rect().intersects(view.lesson_rect) or view.lesson_rect.end.x >= view.figure_rect.position.x):
				wrong.append("%s: lesson label %s collides with the name or price in %s" % [id, view.lesson_rect, view.size])
			if view.figure.is_empty() or slip.entry.level != view.tile.level or not slip.label_text().begins_with(TranslationServer.translate(view.tile.skill.display_name)):
				wrong.append("%s: wrong name, level or missing figure" % id)
			if ui.picked == id and (not view.picked or _seen(view, ui.chart_scroll) <= 0.99):
				wrong.append("%s: selected row outside the visible chart" % id)
			for previous: TeachTile in placed:
				if previous.get_rect().intersects(view.get_rect()):
					wrong.append("%s overlaps %s" % [previous.name, id])
			placed.append(view)
	if placed.size() != ui.board.tiles.size():
		wrong.append("%d of %d skills placed" % [placed.size(), ui.board.tiles.size()])


## The paper itself stays fixed, with the plates and the chart in their own rooms.
func _check_layout(ui: TeacherPanel, what: String) -> void:
	var area: Control = _popup.page_area()
	var over: float = ui._rows.get_combined_minimum_size().y - area.size.y
	var wrong: Array[String] = []
	if over > 0.5:
		wrong.append("the page is %.0f px taller than the paper" % over)
	if (area as ScrollContainer).vertical_scroll_mode != ScrollContainer.SCROLL_MODE_SHOW_NEVER or (area as ScrollContainer).get_v_scroll_bar().visible:
		wrong.append("the paper keeps a bar for the page")
	_check_chart(ui, wrong)
	var parts: Array[Control] = [ui.potential_text, ui.experience_text, ui.chart_scroll, ui.heading]
	for child: Node in ui.zone.get_children():
		if child is Label:
			parts.append(child as Control)
	parts.append_array([ui.one_plate, ui.top_plate, ui.aside_text])
	var shown: Array[Control] = []
	for part: Control in parts:
		if part == null or not part.is_visible_in_tree() or shown.has(part):
			continue
		shown.append(part)
		var seen: float = _seen(part, area)
		if seen <= 0.99:
			wrong.append("%s shows %.2f on the paper" % [part.name, seen])
		var label := part as Label
		if label != null and (label.get_visible_line_count() < label.get_line_count() or label.get_minimum_size().x > label.size.x + 0.5):
			# A reason may be cut at a line's end where its tile says it whole (the hover, the pad's FocusTip).
			var view: TeachTile = ui.grid.tiles.get(ui.picked)
			if label == ui.why_text and view != null and view.tooltip_text == label.text and label.get_visible_line_count() >= (1 if ui.tile_plates.visible else 2):
				_cut[ui.picked] = int(_cut.get(ui.picked, 0)) + 1
			else:
				wrong.append("%s is cut (%d of %d lines)" % [label.name, label.get_visible_line_count(), label.get_line_count()])
	for skill_id: StringName in ui.grid.tiles:
		var said: String = ui.grid.tiles[skill_id].tooltip_text
		# A tile speaks only for what the paper had no room for: its reason cut, or what is said
		# of its plates and is not all beside or under them.
		var cut: bool = ui.why_text.visible and said == ui.why_text.text and ui.why_text.get_visible_line_count() < ui.why_text.get_line_count()
		var unsaid: bool = ui.tile_plates.visible and said == ui._unsaid and ui.aside_text.text != said and not ui.why_text.visible
		if not said.is_empty() and (skill_id != ui.picked or not (cut or unsaid)):
			wrong.append("%s's tile says 「%s」 though nothing is cut" % [skill_id, said])
	_narrowest = minf(_narrowest, area.size.x)
	# The foot: 「请师父安排」 and what is left after it.
	var foot: Control = _popup.foot_mount()
	for part: Control in [ui.big_plate, ui.after_text]:
		if part.is_visible_in_tree():
			shown.append(part)
			if _seen(part, foot) <= 0.99:
				wrong.append("%s shows %.2f on the foot" % [part.name, _seen(part, foot)])
	for plate: TeachPlate in [ui.big_plate, ui.one_plate, ui.top_plate]:
		if plate.is_visible_in_tree() and plate.size.x + 0.5 < plate.wanted().x:
			wrong.append("%s 「%s」 has %.0f px of the %.0f it wants" % [plate.name, plate.word, plate.size.x, plate.wanted().x])
	for index: int in shown.size():
		for other: int in range(index + 1, shown.size()):
			var a: Rect2 = shown[index].get_global_rect().grow(-0.5)
			var b: Rect2 = shown[other].get_global_rect().grow(-0.5)
			if a.has_area() and b.has_area() and a.intersects(b):
				wrong.append("%s lies over %s" % [shown[index].name, shown[other].name])
	_check(wrong.is_empty(), "%s: %s" % [what, wrong])


## How much of `control` shows inside `area` (0 to 1).
func _seen(control: Control, area: Control) -> float:
	var rect: Rect2 = control.get_global_rect()
	if rect.get_area() <= 0.0:
		return 1.0
	return rect.intersection(area.get_global_rect()).get_area() / rect.get_area()


## The popup on the teacher, then its 请教 bookmark.
func _open(tree: SceneTree, service: TeacherService) -> bool:
	if _hud.life_overlay.card_shown():
		_hud.life_overlay.go_on()
		await _frames(tree, 2)
	# One who has just come is in reach once the bodies have met.
	var chosen: bool = false
	for _try: int in 30:
		chosen = _hud.nearby.choose(service.npc.character_id)
		if chosen:
			break
		await tree.physics_frame
		await tree.process_frame
	var opened: bool = chosen and _hud.interact()
	await _frames(tree, 2)
	var pressed: bool = opened and _hud.interaction_open() and _popup.press(service.verb())
	await _frames(tree, 3)
	return pressed and service.ui != null and _hud._presentation_layout.page() == service.ui.panel


## TEST-ONLY: the player as this teacher's own disciple (a teacher of no family teaches anyone).
func _disciple_of(definition: NpcDefinition) -> void:
	var teaching: NpcTeaching = definition.teaching()
	if not teaching.family_id.is_empty():
		_state.family = FamilyState.new(teaching.family_id, teaching.family_generation + 1)
		_state.apprenticeship.master_teacher_id = definition.definition_id
	_grant(teaching.when)


## TEST-ONLY: what a teacher waits for before teaching (`teaches_when`: 潘军禅 once both of the
## 天邪派's masters are gone, 陆得财 at home once the knots are known) has happened: the marks it
## names. One who waits on anything else fails "teaches the player" until this gives that too.
func _grant(when: JournalEntryDefinition) -> void:
	if when == null:
		return
	match when.when:
		JournalEntryDefinition.When.MARK:
			if not _state.marks.has(when.key):
				_state.marks[when.key] = 1
				_granted.append(when.key)
		JournalEntryDefinition.When.ALL, JournalEntryDefinition.When.ANY:
			for part: JournalEntryDefinition in when.parts:
				_grant(part)


## TEST-ONLY: the three students. "new": nothing learned, a newcomer's potential. "part": two skills
## in three learned to different levels, potential and experience to go on, 内力 and 法力 at hand.
## "spent": the same with no potential left and the experience of a beginner.
func _dress(student: String, skills: Array[StringName], npc: NpcRuntimeState) -> void:
	for skill_id: StringName in skills:
		_state.skills.set_raw_level(skill_id, 0)
		_state.skills.set_learned_progress(skill_id, 0)
	for use_id: StringName in SkillUseIds.KINDS:
		_state.skills.unmap_skill(use_id)
	_state.progression.potential = 99
	_state.progression.potential_spent = 0
	_state.progression.combat_experience = 0
	for store: CharacterInternalResourceState in [_state.recovery.inner_force, _state.recovery.mana, _state.recovery.atman]:
		store.maximum = 0
		store.current = 0
	if student != "new":
		for index: int in skills.size():
			if index % 3 != 2:
				_state.skills.set_raw_level(skills[index], 12 + index % 4)
		_state.progression.potential = 300
		_state.progression.combat_experience = 20000
		for store: CharacterInternalResourceState in [_state.recovery.inner_force, _state.recovery.mana, _state.recovery.atman]:
			store.maximum = 600
			store.current = 600
	if student == "spent":
		_state.progression.potential_spent = _state.progression.potential
		_state.progression.combat_experience = 100
	for resource: CharacterResourceState in [_state.essence, _state.vitality, _state.spirit]:
		resource.effective = resource.maximum
		resource.current = resource.maximum
	var teacher: CharacterState = npc.character_state
	teacher.spirit.current = teacher.spirit.maximum


func _keep() -> void:
	_kept = {"family": _state.family, "master": _state.apprenticeship.master_teacher_id}


func _restore() -> void:
	_state.family = _kept["family"]
	_state.apprenticeship.master_teacher_id = _kept["master"]
	for mark: String in _granted:
		_state.marks.erase(mark)
	_granted.clear()


func _to_snow(tree: SceneTree) -> void:
	for _step: int in range(400):
		MapRoute.press_toward(_session.active_map().runtime_player_body(), Vector2.RIGHT)
		await tree.physics_frame
		if _session.active_map_id() == &"snow.outdoor":
			break
	MapPlaces.release()
	await tree.physics_frame
	_session.set_process(false)
	_check(_session.active_map_id() == &"snow.outdoor", "out of the inn")


func _frames(tree: SceneTree, count: int) -> void:
	for _frame: int in count:
		await tree.process_frame


func _check(ok: bool, label: String) -> bool:
	_count += 1
	if not ok:
		_failures.append("teach page teachers: " + label)
	return ok
