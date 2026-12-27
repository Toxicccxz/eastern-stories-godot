extends RefCounted

## The 请教 page on the interaction popup's paper (请教一页 二; DECISIONS「请教一页」「交互窗口」), at
## the regular window: the chart opens at the first skill with its actions and price. The
## numbers and 「请师父安排」 stay fixed while a shorter paper scrolls the chart. No
## controls from the previous page remain. The pad walks between related skills,
## from the plate to the tiles, along a row
## and between rows, A into a tile's plates, ↓ back to the plate. A on 「请师父安排」 runs it: the
## tiles that rose are tagged, the lines say what it came to and what the master asked, the focus
## stays on the page. 请教一级 leaves the focus on its tile with the run's lines up. Back to 查看
## the foot is the panel's own again; opened by itself (the suites call the service) it is a panel
## with its title and 离开. The hidden 交互 button, the only other way to that panel, never shows.
## TEST-ONLY fixtures, marked where used: levels, potential and 实战经验 set directly; a run's rests settled at once
## (TestSettle).
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const SCHOOL: StringName = &"snow.school_compound.schoolhall.master"

var _count: int = 0
var _failures: Array[String] = []
var _session: WorldSessionController
var _state: CharacterState
var _hud: SharedGameplayUI
var _layout: SharedGameplayLayout
var _popup: InteractionPanel
var _school: TeacherService
var _ui: TeacherPanel


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	TestSettle.use()
	# Start with both columns on screen and resize the same page to 960×540 as well.
	var size_before: Vector2i = tree.root.size
	var scale_before: float = tree.root.content_scale_factor
	tree.root.size = Vector2i(1280, 720)
	tree.root.content_scale_factor = 1.0
	# The shell's (ApplicationShellController): the pad's presses go by the windows' focus zones.
	var pad := PadSupport.new()
	tree.root.add_child(pad)
	_session = Work.create_session(tree)
	await tree.process_frame
	await _to_snow(tree)
	_state = _session.player_runtime().state
	_hud = _session.shared_ui()
	_layout = _hud._presentation_layout
	_popup = _hud.interaction_panel
	var map: WorldMapController = MapPlaces.enter(_session, &"snow.schoolhall", &"snow.schoolhall.master.1")
	_check(map != null and _beside(map, &"snow.schoolhall", &"snow.schoolhall.master.1"), "in the 武馆's hall")
	await tree.physics_frame
	await _frames(tree, 2)
	_school = map.service(SCHOOL) as TeacherService
	_ui = _school.ui
	await _test_stranger(tree)
	await _test_opens_after_card(tree)
	if _check(_ui.panel.visible and _ui.panel.on_paper, "the page is up for what follows"):
		await _test_opened(tree)
		_test_time_told()
		await _test_compact(tree)
		await _test_shortfall(tree)
		await _test_pad(tree)
		# Only the menu moves here. Keep the lessons instant to see the very frame they settle.
		GameContent.catalog().pacing().feel = FeelDefinition.new().with_values({"menu_fade_ms": 120})
		await _test_arranged(tree)
		await _test_sit(tree)
		TestFeel.restore()
		await _test_a_level(tree)
		await _test_aside_room(tree)
		_test_repeat()
		await _test_back_from_paper(tree)
		await _test_by_itself(tree)
	_check(not _layout.context_button.is_visible_in_tree(), "the 交互 button (the panel by itself) never shows")
	TestSettle.restore()
	TestDay.restore()
	tree.root.size = size_before
	tree.root.content_scale_factor = scale_before
	pad.queue_free()
	_session.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures}


## Before the 拜师: the page of a master who is not the player's. Every tile is locked for the one
## reason, said once under them with where to turn (he takes apprentices: the 拜师 on the same
## window); his question for his students is not asked, and nothing can be pressed.
func _test_stranger(tree: SceneTree) -> void:
	_check(not _state.family.has_family(), "of no school yet")
	if not _check(await _open_page(tree), "his 请教 page opens for a stranger all the same"):
		return
	var board: TeachBoard = _ui.board
	var locked: bool = board.tiles.all(func(tile: TeachBoard.Tile) -> bool: return tile.mark == TeachBoard.Mark.LOCKED)
	_check(board.refused and locked and board.tiles.size() == _school.teachable_skills().size(), "every tile shown, every one locked")
	_check(_ui.plate_text.visible and _ui.plate_text.text == "只教封山剑派弟子", "why, once for all of them: %s" % _ui.plate_text.text)
	_check(_ui.bar_text.visible and _ui.bar_text.text == "想学就先拜师：见这个窗口的「拜师」", "and where to turn: %s" % _ui.bar_text.text)
	_check(not _ui.locks_text.visible and not _ui.ask_label.visible and not _ui.ask_label.text.is_empty(), "no count of locks after that, and his question for his students is not asked")
	_check(_ui.big_plate.disabled and _ui.big_plate.price == 0 and _ui.after_text.text.is_empty(), "「请师父安排」 is dark, with no price")
	_check_zone("a stranger, nothing pointed at")
	var tile: TeachBoard.Tile = TestTeachPage.choose(_ui, &"sword")
	await _frames(tree, 2)
	_check(not _ui.tile_plates.visible and _ui.name_text.text == "基本剑法 未学" and _ui.why_text.visible and _ui.why_text.text == "只教封山剑派弟子", "a tile pointed at: no plate, the same reason (%s)" % _ui.why_text.text)
	_check(_ui.way_text.visible and _ui.way_text.text == "想学就先拜师：见这个窗口的「拜师」" and board.way(tile) == _ui.way_text.text, "and the way under it: %s" % _ui.way_text.text)
	_check(not TestTeachPage.learn_level(_ui, &"sword") and not TestTeachPage.arrange(_ui) and _state.progression.potential_spent == 0, "nothing to press, nothing spent")
	_check_zone("a stranger, a tile pointed at")
	_ui._point(&"")
	_layout.close_frame()
	await _frames(tree, 2)


## How long 「请师父安排」 takes is told beside the plate; where that side has no room for it (a
## language of long words), what is left stands there alone and the line under the tiles tells the
## time; with no room for either, the line still does.
func _test_time_told() -> void:
	var board: TeachBoard = _ui.board
	var time: String = "%d 游戏分钟" % board.estimate.minutes
	_check(board.estimate.minutes > 0 and board.plate_after(func(_text: String) -> bool: return true) == "扣费后余 80 潜能 · 约 %s" % time and board.plate_line() == "七门各学到 3 级 · 花 19 潜能", "room for both beside the plate: %s" % board.plate_line())
	_check(board.plate_after(func(text: String) -> bool: return not text.contains("余")) == "约 %s" % time and board.plate_line() == "七门各学到 3 级 · 花 19 潜能", "room for the time alone: the time")
	_check(board.plate_after(func(text: String) -> bool: return not text.contains("约")) == "余 80" and board.plate_line() == "七门各学到 3 级 · 花 19 潜能 · 约 %s" % time, "no room for the time: what is left beside the plate, the time under the tiles (%s)" % board.plate_line())
	_check(board.plate_after(func(_text: String) -> bool: return false).is_empty() and board.plate_line() == "七门各学到 3 级 · 花 19 潜能 · 约 %s" % time, "no room at all: the time under the tiles still")
	# As the page stands again.
	_ui._say_after()
	_check(_ui.after_text.text.begins_with("扣费后余 80 潜能 · 约 ") and _ui.plate_text.text == "七门各学到 3 级 · 花 19 潜能", "and the page as it was: %s / %s" % [_ui.after_text.text, _ui.plate_text.text])


## 拜师 took the player in: its card first, nothing under it; the card read, the 请教 page opens by
## itself on the popup, as the player would open it.
func _test_opens_after_card(tree: SceneTree) -> void:
	_school.request_apprentice() # TEST-ONLY: the popup's 拜师 row asks the same of the service
	await _frames(tree, 2)
	_check(_state.family.family_id == &"family.fonxan" and (_hud.life_overlay.card_shown() or _hud.life_overlay.cards_waiting()), "taken in: the 拜师 card is up")
	await _frames(tree, 20)
	_check(not _ui.panel.visible and not _hud.interaction_open(), "nothing opens under the card")
	_hud.life_overlay.go_on()
	await _frames(tree, 20)
	_check(not _hud.life_overlay.card_shown() and _hud.interaction_open() and _layout.page() == _ui.panel and _popup.current() == _school.verb(), "the card read: the 请教 page opens by itself, on the popup")
	_check(_session.world_time_held(), "which holds world time, as when the player opens it")


## The page as it opens for a new disciple: on the paper, whole, nothing old on it.
func _test_opened(tree: SceneTree) -> void:
	_check(_ui.panel.on_paper and _layout.frame.theme_type_variation == &"BarePanel", "on the paper, not in a window of its own")
	_check(_shown_words("离开").is_empty() and _shown_words("歇到回满").is_empty() and _shown_words("拜师 / 向师父请安").is_empty(), "no 离开, no 歇到回满, no 拜师 button on it")
	_check(not (_ui.panel.find_child("Title", true, false) as Control).is_visible_in_tree(), "no title over the tiles")
	_check(_ui.potential_text.words == "潜能 99" and _ui.experience_text.words == "实战经验 0" and _seen(_ui.potential_text) > 0.99 and _seen(_ui.experience_text) > 0.99, "the two numbers over the tiles: %s / %s" % [_ui.potential_text.words, _ui.experience_text.words])
	_check(not _ui.potential_text.tooltip_text.is_empty() and not _ui.experience_text.tooltip_text.is_empty(), "each with a sentence for whoever points at it")
	var whole: bool = true
	var marked: Dictionary[int, int] = {}
	for skill_id: StringName in _ui.grid.tiles:
		whole = whole and _seen(_ui.grid.tiles[skill_id]) > 0.99
		marked[_ui.board.tile(skill_id).mark] = int(marked.get(_ui.board.tile(skill_id).mark, 0)) + 1
	_check(_ui.grid.tiles.size() == _school.teachable_skills().size() and whole, "a tile for every skill he teaches, each whole on the paper")
	_check(int(marked.get(TeachBoard.Mark.RISES, 0)) == 8 and int(marked.get(TeachBoard.Mark.LOCKED, 0)) == 2, "eight skills are available, two are locked: %s" % [marked])
	_check(_popup.foot_mount().is_ancestor_of(_ui.big_plate) and _ui.big_plate.is_visible_in_tree() and _ui.big_plate.word == "请师父安排" and _ui.big_plate.price == 19, "「请师父安排 ◇19」 at the paper's foot")
	_check(_ui.after_text.is_visible_in_tree() and _ui.after_text.text.begins_with("扣费后余 80 潜能 · 约 "), "beside it what is left and how long: %s" % _ui.after_text.text)
	_check(tree.root.gui_get_focus_owner() == _ui.grid.first_tile() and _ui.picked == &"unarmed" and _ui.grid.tiles[&"liuh-ken"].related, "starts on a basic skill with its art highlighted")
	var first := _ui.grid.first_tile()
	_check(first.lesson == "入门" and first.figure == "1 潜能" and _ui.heading.link.visible and _ui.heading.target == &"liuh-ken", "entry label, price and the linked art are visible")
	_check(first.lesson_rect.has_area() and first.lesson_rect.end.x < first.figure_rect.position.x, "the label stands clear of the amount and unit")
	FocusNav.give(_ui.big_plate)
	await _frames(tree, 3)
	_check(_ui.picked.is_empty() and _ui.plate_text.visible and _ui.plate_text.text == "七门各学到 3 级 · 花 19 潜能", "under the tiles what the plate does: %s" % _ui.plate_text.text)
	_check_zone("nothing pointed at")
	var named: Array[String] = []
	for line: String in TestTeachPage.zone_lines(_ui):
		for skill_id: StringName in _ui.grid.tiles:
			if line.contains(_ui.board.tile(skill_id).skill.display_name):
				named.append(line)
	_check(named.is_empty(), "no skill's name until one is pointed at: %s" % [named])
	# No bar ever comes over this page (it would narrow the paper, the tiles of a master of
	# fourteen skills would shrink and the page with them, the bar go, the paper widen: sorted
	# without end). The page keeps itself within the paper instead.
	var paper := _popup.page_area() as ScrollContainer
	var bar: VScrollBar = paper.get_v_scroll_bar()
	_check(paper.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER and not bar.visible and bar.max_value <= bar.page + 1.0, "the page does not scroll and the paper keeps no bar for it: %d in %d" % [bar.max_value, bar.page])
	# Pointed at, the plate shows on the tiles where it takes them.
	_check(_ui.grid.tiles[&"sword"].preview and _ui.board.tile(&"sword").arranged == 3 and not _ui.board.tile(&"fonxansword").arranged > 0, "with the plate pointed at, the tiles show where it takes them")
	_check(not first.lesson_rect.has_area() and first.figure == "学到 3 级", "the planned level replaces both label and price")


func _test_compact(tree: SceneTree) -> void:
	var last: TeachTile = _ui.grid.rows[-1][-1]
	FocusNav.give(last)
	await _frames(tree, 4)
	tree.root.content_scale_factor = 4.0 / 3.0
	await _frames(tree, 8)
	var window: Rect2 = _ui.chart_scroll.get_global_rect().grow(1.0)
	_check(_ui.grid.rows[0].size() == 1 and _ui.chart_scroll.scroll_vertical > 0 and window.encloses(last.get_global_rect()), "on narrow paper the chart follows focus to the last skill: %s / %s / %s / %d" % [_focused_name(tree), window, last.get_global_rect(), _ui.chart_scroll.scroll_vertical])
	_check(_seen(_ui.potential_text) > 0.99 and _seen(_ui.one_plate) > 0.99 and _ui.big_plate.is_visible_in_tree(), "potential, actions and arrangement stay on the paper")
	FocusNav.give(_ui.grid.first_tile())
	await _frames(tree, 3)
	tree.root.content_scale_factor = 1.0
	await _frames(tree, 8)
	FocusNav.give(_ui.big_plate)
	await _frames(tree, 3)


## TEST-ONLY: a disciple who has just learned 柳家拳, first with potential and then without.
func _test_shortfall(tree: SceneTree) -> void:
	var before: CharacterSkillState = _state.skills
	var spent: int = _state.progression.potential_spent
	_state.skills = before.copy()
	_state.skills.set_raw_level(&"unarmed", 3)
	_state.skills.set_raw_level(&"liuh-ken", 1)
	_state.skills.map_skill(&"unarmed", &"liuh-ken")
	_ui._point(&"liuh-ken")
	await _frames(tree, 4)
	var lesson: LearnEstimate = _school.estimate_learn(&"liuh-ken", 2, 1, true)
	var practice: int = _ui.board.tile(&"liuh-ken").offer.minutes()
	_check(lesson.minutes > 0 and lesson.minutes < practice and _ui.one_plate.time_text == "约 %d 游戏分钟" % lesson.minutes and _ui.top_plate.time_text == "约 %d 游戏分钟" % practice, "柳家拳: both totals in game minutes, including the last rest")
	_check(_ui.one_plate.layout == TeachPlate.Cost.BELOW and _ui.top_plate.layout == TeachPlate.Cost.BELOW and _ui.one_plate.tooltip_text.is_empty() and _ui.top_plate.tooltip_text.is_empty(), "minutes below both prices without hovering")
	var saved: int = _ui.board.tile(&"liuh-ken").offer.estimate(2).minutes - lesson.minutes
	_check(saved > 0 and _ui.heading.note.is_visible_in_tree() and _ui.heading.note.text == "同样升到 2 级，师授约省 %d 游戏分钟。" % saved, "compare both methods at the same level")
	_check_zone("comparing a lesson with practice")
	var motion := InputEventMouseMotion.new()
	motion.position = _ui.one_plate.get_global_rect().get_center()
	motion.global_position = motion.position
	motion.relative = Vector2(0, 30)
	tree.root.push_input(motion, true)
	await _frames(tree, 3)
	var tip := _ui.one_plate._make_custom_tooltip(_ui.one_plate.tooltip_text) as Label
	_check(not _ui.why_text.visible and not tip.visible, "hover does not repeat the time on the paper or cover either price")
	tip.free()
	_check_zone("precise lesson time")
	motion.position = Vector2.ZERO
	motion.global_position = motion.position
	tree.root.push_input(motion, true)
	# TEST-ONLY: fit this same pair to the narrowest paper before the container lays it out again.
	var width: float = _ui.zone.size.x
	_ui.zone.size.x = 220.0
	_ui._fit_prices()
	_check(_ui.one_plate.layout == TeachPlate.Cost.DIAMOND and _ui.top_plate.layout == TeachPlate.Cost.DIAMOND and _ui._plates_tall() <= 74.0, "two compact plates fit in the same height on narrow paper")
	_check(_ui.one_plate._compact(_ui.one_plate.layout) and _ui.top_plate._compact(_ui.top_plate.layout) and _ui.one_plate.wanted().x <= 220.0 and _ui.top_plate.wanted().x <= 220.0, "each compact plate reserves a second line for its game minutes")
	_ui.zone.size.x = width
	_ui._fit_prices()
	_state.progression.potential_spent = _state.progression.potential
	await _frames(tree, 4)
	_check(_ui.one_plate.disabled and _ui.one_plate.cost_text == "花 1 潜能" and _ui.why_text.visible and _ui.why_text.text == "跟师父学到 2 级 · 潜能差 1", "a dark lesson says exactly how much is missing without hovering")
	_check(_ui.one_plate.time_text.is_empty() and _ui.one_plate.tooltip_text.is_empty() and _ui.top_plate.visible and not _ui.top_plate.disabled and _ui.top_plate.cost_text == "不花潜能" and _ui.top_plate.time_text == "约 %d 游戏分钟" % practice, "only practice stays available with its own cost and time")
	_check_zone("lesson shortfall and practice time")
	_state.skills = before
	_state.progression.potential_spent = spent
	_ui._point(&"")
	await _frames(tree, 3)


## The pad on the paper: ↑ from the plate to the tiles; along a row; down to the art under a basic
## skill; A into a tile's plates; ↓ from them the plate again.
func _test_pad(tree: SceneTree) -> void:
	await _press(tree, JOY_BUTTON_DPAD_UP)
	var on := tree.root.gui_get_focus_owner() as TeachTile
	if not _check(on != null and _ui.picked == on.tile.skill_id, "↑ from the plate: a tile, and it is the one pointed at (on %s)" % _focused_name(tree)):
		return
	_check(_ui.name_text.visible and _ui.name_text.text.begins_with(on.tile.skill.display_name + " ") and not _ui.plate_text.visible and not _ui.grid.tiles[&"sword"].preview, "its name under the tiles now, the plate's lines away: %s" % _ui.name_text.text)
	_check_zone("a tile pointed at")
	# Along the first row and back.
	var row: Array = _ui.grid.rows[0]
	FocusNav.give(row[0])
	await _frames(tree, 2)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(tree.root.gui_get_focus_owner() == row[1] and _ui.picked == (row[1] as TeachTile).tile.skill_id, "→: the next tile of the row (on %s)" % _focused_name(tree))
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(tree.root.gui_get_focus_owner() == row[0], "←: back, and it stays at the row's end (on %s)" % _focused_name(tree))
	# ↑ from the first row: the two numbers over the tiles (their sentences are the pad's to read).
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(tree.root.gui_get_focus_owner() == _ui.potential_text and _ui.picked.is_empty() and _ui.plate_text.visible, "↑ from the first row's left: the potential, no tile pointed at (on %s)" % _focused_name(tree))
	await _press(tree, JOY_BUTTON_DPAD_UP)
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(tree.root.gui_get_focus_owner() == _ui.potential_text, "↑ and ← from it stay (on %s)" % _focused_name(tree))
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(tree.root.gui_get_focus_owner() == _ui.experience_text and not _ui.experience_text.tooltip_text.is_empty(), "→: 实战经验 (on %s)" % _focused_name(tree))
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(row.size() == 2 and tree.root.gui_get_focus_owner() == row[-1] and _ui.picked == (row[-1] as TeachTile).tile.skill_id, "↓ from it: the first row's last tile (on %s)" % _focused_name(tree))
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(tree.root.gui_get_focus_owner() == _ui.experience_text, "↑ from the row's right half: 实战经验 again (on %s)" % _focused_name(tree))
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(tree.root.gui_get_focus_owner() == row[0], "←, ↓: the potential, then the row's first tile (on %s)" % _focused_name(tree))
	# 基本拳脚 over 柳家拳: ↓ and ↑ between them.
	var basic: TeachTile = _ui.grid.tiles[&"unarmed"]
	var art: TeachTile = _ui.grid.tiles[&"liuh-ken"]
	_check(is_equal_approx(basic.position.x, art.position.x) and art.position.y > basic.position.y, "柳家拳 stands under 基本拳脚")
	FocusNav.give(basic)
	await _frames(tree, 2)
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(tree.root.gui_get_focus_owner() == art and _ui.picked == &"liuh-ken", "↓: the art under it (on %s)" % _focused_name(tree))
	_check(_ui.one_plate.visible and _ui.one_plate.word == "跟师父学到 1 级" and _ui.one_plate.cost_text == "花 1 潜能" and not _ui.top_plate.visible, "柳家拳 starts with a single paid lesson")
	_check(_ui.one_plate.time_text == "约 %d 游戏分钟" % _school.estimate_learn(&"liuh-ken", 1, 1, true).minutes, "time for the first lesson even before practice opens")
	_check(_ui.aside_text.visible and _ui.aside_text.text == "先学到 1 级才能自练，自练不花潜能。" and art.tooltip_text.is_empty(), "the first lesson and practice explained in full on the paper")
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(tree.root.gui_get_focus_owner() == basic, "↑: back (on %s)" % _focused_name(tree))
	# A: into its plates; ↓ from them the plate at the foot; the tile is no longer pointed at.
	await _press(tree, JOY_BUTTON_A)
	_check(tree.root.gui_get_focus_owner() == _ui.one_plate and _ui.picked == &"unarmed" and _ui.one_plate.word == "学到 1 级" and _ui.one_plate.price == 1, "A: 「学到 1 级」 under it has the focus (on %s)" % _focused_name(tree))
	_check(_seen(_ui.one_plate) > 0.99 and _ui.top_plate.visible and _ui.top_plate.word == "学到 3 级" and _ui.top_plate.price == 3 and _seen(_ui.top_plate) > 0.99, "with 「学到 3 级」 beside it: %s ◇%d" % [_ui.top_plate.word, _ui.top_plate.price])
	_check(_ui.name_text.text == "基本拳脚 未学 · 实战经验够学到 3 级", "the experience limit explains the offer")
	_check(_ui.one_plate.layout == TeachPlate.Cost.BELOW and _ui.top_plate.layout == TeachPlate.Cost.BELOW and _ui.one_plate.cost_text == "花 1 潜能" and _ui.top_plate.cost_text == "花 3 潜能", "both totals on the page without hovering")
	_check(_ui.one_plate.time_text == "约 %d 游戏分钟" % _school.estimate_learn(&"unarmed", 1, 1, true).minutes and _ui.top_plate.time_text == "约 %d 游戏分钟" % _school.estimate_learn(&"unarmed", 3, 3, true).minutes, "one level and three use independent estimates")
	_check_zone("a tile's plates")
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(tree.root.gui_get_focus_owner() == _ui.top_plate, "→: the other plate (on %s)" % _focused_name(tree))
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(tree.root.gui_get_focus_owner() == basic, "↑ from a plate: its tile (on %s)" % _focused_name(tree))
	await _press(tree, JOY_BUTTON_A)
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(tree.root.gui_get_focus_owner() == _ui.big_plate and _ui.picked.is_empty() and _ui.plate_text.visible, "↓ from a plate: 「请师父安排」, and its lines again (on %s)" % _focused_name(tree))
	# ↑ from 「请师父安排」: the tile whose plates were open (the plates went with it), not the
	# page's first thing.
	var far: TeachTile = row[-1]
	FocusNav.give(far)
	await _frames(tree, 2)
	await _press(tree, JOY_BUTTON_A)
	var in_plates: bool = tree.root.gui_get_focus_owner() == _ui.one_plate or tree.root.gui_get_focus_owner() == _ui.top_plate
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	var at_foot: bool = tree.root.gui_get_focus_owner() == _ui.big_plate
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(far != _ui.grid.first_tile() and in_plates and at_foot and tree.root.gui_get_focus_owner() == far and _ui.picked == far.tile.skill_id, "↑ from 「请师父安排」: the tile last pointed at, %s (plates %s, foot %s; on %s)" % [far.tile.skill_id, in_plates, at_foot, _focused_name(tree)])
	# A lock: no plates, why and where to turn.
	FocusNav.give(_ui.grid.tiles[&"sword"])
	await _frames(tree, 2)
	_check(_ui.heading.target == &"fonxansword", "the art belongs to the sword group")
	_ui.heading.link.pressed.emit()
	await _frames(tree, 2)
	_check(_ui.picked == &"fonxansword" and not _ui.tile_plates.visible and _ui.why_text.visible and _ui.why_text.text == "内力上限到 50 再教（现在 0）" and _ui.name_text.text == "封山剑法 未学", "a lock pointed at: %s / %s" % [_ui.name_text.text, _ui.why_text.text])
	_check_zone("a lock pointed at")
	await _press(tree, JOY_BUTTON_A)
	_check(tree.root.gui_get_focus_owner() == _ui.heading.link and _ui.heading.target == &"force" and _ui.grid.tiles[&"force"].required, "the actual prerequisite takes priority over the return link")
	await _press(tree, JOY_BUTTON_A)
	_check(tree.root.gui_get_focus_owner() == _ui.grid.tiles[&"force"] and _ui.heading.target == &"fonxansword" and _state.progression.potential_spent == 0, "viewing the prerequisite does not buy a lesson")
	_ui.heading.link.pressed.emit()
	await _frames(tree, 2)
	_check(_ui.picked == &"fonxansword" and _ui.heading.target == &"force", "return to the exact art from its prerequisite")
	FocusNav.give(_ui.big_plate)
	await _frames(tree, 2)


## A on 「请师父安排」: the run, then the page as it stands after it.
func _test_arranged(tree: SceneTree) -> void:
	var logged: int = _hud.log_lines().size()
	await _press(tree, JOY_BUTTON_A)
	await _frames(tree, 4)
	_check(not _ui.progress.running() and _state.progression.potential_spent == 19 and _state.skills.raw_level(&"sword") == 3 and _state.skills.raw_level(&"liuh-ken") == 3, "A: the whole of it, for the plate's price: %d spent" % _state.progression.potential_spent)
	var tagged: int = 0
	var lit: bool = true
	for skill_id: StringName in _ui.grid.tiles:
		var tile: TeachTile = _ui.grid.tiles[skill_id]
		tagged += 1 if tile.rose == 3 else 0
		lit = lit and (tile._light > 0.0) == (tile.rose > 0)
	_check(tagged == 7 and _ui.grid.tiles[&"fonxansword"].rose == 0, "a red tag 「+3」 on the seven that rose: %d" % tagged)
	_check(lit, "the seven that rose light up together, no others")
	var cost := ActionFeedback.of(_ui.potential_text)
	_check(cost != null and cost.amount == -19 and _ui._potential_slot().size.x >= cost._width, "one cost for the whole run in the gap beside the potential")
	var sword: TeachTile = _ui.grid.tiles[&"sword"]
	var stroke: Tween = sword._glint
	_ui._dirty = true
	_ui.refresh()
	_check(sword._glint == stroke and cost != null and cost.amount == -19, "reading the page again neither replays the stroke nor charges the display again")
	_check(_ui.result != null and _ui.result.asked and _ui.said_text.visible and _ui.said_text.text.begins_with("「") and _seen(_ui.said_text) > 0.99, "the master's question first: %s" % _ui.said_text.text)
	_check(_ui.result_text.text.begins_with("七门到了 3 级 · 花 19 潜能 · 过了") and _ui.result_text.visible and _seen(_ui.result_text) > 0.99, "then what it came to, on the paper under it: %s" % _ui.result_text.text)
	_check_zone("after the run")
	_check(_hud.log_lines().slice(logged).any(func(line: String) -> bool: return line.begins_with("照柳淳风的安排练了一趟")), "the run's own lines are in 消息 whatever the room")
	var owner: Control = tree.root.gui_get_focus_owner()
	_check(_ui.big_plate.disabled and owner == _ui.grid.first_tile() and _ui.picked.is_empty(), "nothing more to arrange: the plate is dark, the focus on the first tile, the run's lines still up (on %s)" % _focused_name(tree))
	_check(_ui.potential_text.words == "潜能 80" and _hud.interaction_open() and _layout.page() == _ui.panel, "the potential over the tiles follows, the page stays")
	# Moving on points at tiles again.
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	var on := tree.root.gui_get_focus_owner() as TeachTile
	_check(on != null and _ui.picked == on.tile.skill_id and not _ui.result_text.visible and not _ui.said_text.visible and _ui.name_text.visible, "→: the next tile is pointed at, its own lines up (on %s)" % _focused_name(tree))
	_check(_ui.why_text.visible and _ui.why_text.text == "再往上：实战经验到 2（现在 0）" and not _ui.tile_plates.visible, "as high as it goes for now, and why: %s" % _ui.why_text.text)
	_check_zone("a tile at its top")
	# What the run came to has given way for good: down on 「请师父安排」 (dark: the pad reads why
	# there) the page says how things stand now — what still rises is not his to arrange. The red
	# tags stay until the next run.
	for i: int in _ui.grid.rows.size():
		await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(tree.root.gui_get_focus_owner() == _ui.big_plate and _ui.big_plate.disabled and _ui.result == null and not _ui.result_text.visible and not _ui.said_text.visible, "↓ to the dark plate: the run's lines are gone (on %s)" % _focused_name(tree))
	_check(_ui.plate_text.visible and _ui.plate_text.text == "眼下只有读书识字还能学，需单独选中请教" and _seen(_ui.plate_text) > 0.99, "and why it is dark, with what still rises: %s" % _ui.plate_text.text)
	# And where to turn next (the 武学 page's first step): the master's standing question gives it
	# its room.
	# — 打坐, which a lock of this very page has the plate for.
	_check(_ui.next_text.visible and _ui.next_text.text == "选中「封山剑法」后可打坐到 30" and _ui.next_text.text == _ui.board.next_step() and _seen(_ui.next_text) > 0.99 and _seen(_ui.ask_label) > 0.99, "the next step fits alongside the master's question: %s" % _ui.next_text.text)
	_check(_ui.grid.tiles[&"sword"].rose == 3 and _ui.grid.tiles[&"liuh-ken"].rose == 3, "the red tags stay")
	FocusNav.give(on)
	await _frames(tree, 2)


## A lock 打坐 opens has its plate on it (计划 九.3): how far, about how long, and what keeps it
## short of what the lock asks; pressed, the player sits beside the master (the school feeds the
## rests) and the page says what it came to and what it opened.
func _test_sit(tree: SceneTree) -> void:
	var tile: TeachTile = _ui.grid.tiles[&"fonxansword"]
	FocusNav.give(tile)
	await _frames(tree, 2)
	var shown: TeachBoard.Tile = _ui.board.tile(&"fonxansword")
	if not _check(shown.mark == TeachBoard.Mark.LOCKED and shown.sit != null and shown.sit_kind == TrainingRun.Kind.EXERCISE and shown.sit.maximum == 30, "封山剑法 waits for 内力, and 打坐 brings some of it: %s" % [shown.sit != null]):
		return
	var time: String = "约 %d 游戏分钟" % shown.sit.minutes
	_check(_ui.name_text.text == "封山剑法：内力上限到 50 再教（现在 0）" and _ui.top_plate.word == "打坐到 30" and _ui.top_plate.main and _ui.top_plate.price == 0 and not _ui.one_plate.visible and TestTeachPage.shows(_ui, _ui.top_plate), "its name with why, and the plate: %s [%s]" % [_ui.name_text.text, _ui.top_plate.word])
	_check(shown.sit.minutes > 60 and _ui.top_plate.cost_text == "不花潜能" and _ui.top_plate.time_text == time and _ui.why_text.visible and _ui.why_text.text == "眼下最多到 30：基本内功还不够高" and not _ui.way_text.visible, "minutes and the reason to stop: %s / %s" % [_ui.top_plate.time_text, _ui.why_text.text])
	_check_zone("a lock's plate")
	await _press(tree, JOY_BUTTON_A)
	_check(tree.root.gui_get_focus_owner() == _ui.top_plate, "A on the tile: its plate (on %s)" % _focused_name(tree))
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(tree.root.gui_get_focus_owner() == _ui.top_plate, "← from it stays: there is no other beside it (on %s)" % _focused_name(tree))
	var water: int = _state.recovery.water
	var spent: int = _state.progression.potential_spent
	await _press(tree, JOY_BUTTON_A)
	await _frames(tree, 4)
	_check(not _ui.progress.running() and _state.recovery.inner_force.maximum == 30 and _state.progression.potential_spent == spent and _state.recovery.water == water and RestRules.rested(_state), "A: sat to 30 for no potential, the school's own water, rested at the end (%d)" % _state.recovery.inner_force.maximum)
	_check(ActionFeedback.of(_ui.potential_text) == null and tile._light == 0.0 and _ui.grid.tiles[&"sword"]._light == 0.0, "sitting neither spends potential nor raises a skill, the preceding marks are gone")
	_check(_ui.result_text.visible and _ui.result_text.text.begins_with("内力上限到了 30 · 过了") and _seen(_ui.result_text) > 0.99 and tree.root.gui_get_focus_owner() == tile, "what it came to, the focus back on its tile: %s (on %s)" % [_ui.result_text.text, _focused_name(tree)])
	_check(not _ui.result_text.text.contains("开了锁") and _ui.next_text.visible and _ui.next_text.text == _ui.board.next_step() and not _ui.next_text.text.contains("打坐"), "the lock stands, and the next step is another: %s" % _ui.next_text.text)
	_check_zone("after sitting")
	# At the bottleneck no plate: what takes it further instead.
	await _press(tree, JOY_BUTTON_A)
	shown = _ui.board.tile(&"fonxansword")
	_check(_ui.picked == &"fonxansword" and shown.sit == null and not _ui.tile_plates.visible and _ui.why_text.text == "内力上限到 50 再教（现在 30）" and not _ui.way_text.text.is_empty(), "at the bottleneck: no plate, why and where to turn: %s / %s" % [_ui.why_text.text, _ui.way_text.text])
	_check_zone("a lock at the bottleneck")
	# 基本内功 higher (TEST-ONLY): the plate goes to what the lock asks, and nothing more is said.
	var before: int = _state.skills.raw_level(&"force")
	_state.skills.set_raw_level(&"force", 6)
	await _frames(tree, 3)
	FocusNav.give(_ui.grid.tiles[&"chaos-steps"])
	await _frames(tree, 2)
	_check(_ui.picked == &"chaos-steps" and _ui.top_plate.word == "打坐到 50" and not _ui.why_text.visible and not _ui.next_text.visible, "基本内功 higher: 「%s」, with nothing under it (%s)" % [_ui.top_plate.word, _ui.why_text.text])
	await _press(tree, JOY_BUTTON_A)
	await _press(tree, JOY_BUTTON_A)
	await _frames(tree, 4)
	_check(_state.recovery.inner_force.maximum == 50 and _ui.result_text.text.begins_with("内力上限到了 50 · 过了") and _ui.result_text.text.ends_with(" · 两门开了锁") and _seen(_ui.result_text) > 0.99, "sat to 50, and both locks are open: %s" % _ui.result_text.text)
	_check(_ui.board.tile(&"fonxansword").mark != TeachBoard.Mark.LOCKED and _ui.board.locked().is_empty() and _ui.board.locks_line().is_empty(), "no lock is left on the page")
	_check_zone("after the locks opened")
	# As the page stood for what follows (TEST-ONLY).
	_state.skills.set_raw_level(&"force", before)
	await _frames(tree, 3)


## 请教一级 from a tile: the level for the plate's price, the focus back on the tile with the run's
## lines up.
func _test_a_level(tree: SceneTree) -> void:
	_state.progression.combat_experience = 2000 # TEST-ONLY: room over level 3
	await _frames(tree, 3)
	var tile: TeachBoard.Tile = TestTeachPage.choose(_ui, &"sword")
	await _frames(tree, 2)
	var price: int = tile.price
	var spent: int = _state.progression.potential_spent
	_check(tile.mark == TeachBoard.Mark.RISES and price > 0 and tree.root.gui_get_focus_owner() == _ui.one_plate and _ui.one_plate.price == price, "A on 基本剑法: 「学到 4 级」 for %d has the focus (on %s)" % [price, _focused_name(tree)])
	_check(_ui.name_text.text == "基本剑法 3 级 · 这次能学到 %d 级" % _ui.board.to_top(tile).level and _ui.top_plate.visible and _ui.top_plate.word.begins_with("学到 ") and _seen(_ui.top_plate) > 0.99, "its name with how high it goes, 「%s ◇%d」 beside" % [_ui.top_plate.word, _ui.top_plate.price])
	_check_zone("基本剑法's plates")
	await _press(tree, JOY_BUTTON_A)
	await _frames(tree, 4)
	_check(_state.skills.raw_level(&"sword") == 4 and _state.progression.potential_spent == spent + price, "A: a level for the plate's price: %d spent" % (_state.progression.potential_spent - spent))
	_check(tree.root.gui_get_focus_owner() == _ui.grid.tiles[&"sword"] and _ui.picked.is_empty() and _ui.grid.tiles[&"sword"].rose == 1, "the focus back on its tile, tagged 「+1」 (on %s)" % _focused_name(tree))
	_check(_ui.result_text.visible and _ui.result_text.text.begins_with("基本剑法到了 4 级 · 花 %d 潜能" % price) and _seen(_ui.result_text) > 0.99, "and the run's line up: %s" % _ui.result_text.text)
	# There is more to arrange: the plate at the foot is lit, and no other next step is named.
	_check(not _ui.big_plate.disabled and _ui.big_plate.price > 0 and _ui.result.next.is_empty() and not _ui.next_text.visible, "「请师父安排 ◇%d」 is the next step: none written (%s)" % [_ui.big_plate.price, _ui.result.next])
	_check_zone("after a level")
	# The next price and the gain remain legible together.
	var risen: TeachTile = _ui.grid.tiles[&"sword"]
	_check(risen._light == 0.0 and ActionFeedback.of(_ui.potential_text) == null, "with the menu still the tag and the line alone tell the gain")
	_check(risen.tile.mark == TeachBoard.Mark.RISES and risen.rose == 1 and risen.lesson == "师授" and risen.lesson_rect.has_area() and risen.figure == "%d 潜能" % risen.tile.price, "next lesson label and price beside the gain")
	_check(not risen.plaque.get_rect().intersects(risen.figure_rect) and risen.figure_rect.end.x < risen.size.x, "the gain has space beside the price and name")
	# The window coming back under a pointer that rests where the big plate is leaves the run's
	# lines up; the pointer brought onto the plate puts them away for what the plate does now.
	_ui.big_plate.mouse_entered.emit()
	_check(_ui.result != null and _ui.result_text.visible, "the pointer resting under the window: the run's lines stay")
	_ui.big_plate.mouse_exited.emit()
	var moved := InputEventMouseMotion.new()
	moved.relative = Vector2(3.0, 1.0)
	_ui._input(moved)
	_ui.big_plate.mouse_entered.emit()
	_check(_ui.result == null and not _ui.result_text.visible and _ui.plate_text.visible and _ui.plate_text.text == _ui.board.plate_line(), "the pointer brought onto the plate: what it does now (%s)" % _ui.plate_text.text)
	_ui.big_plate.mouse_exited.emit()
	_check(risen.rose == 1, "the tag stays")
	# A again on the tile: its plates, for the next level.
	await _press(tree, JOY_BUTTON_A)
	_check(tree.root.gui_get_focus_owner() == _ui.one_plate and _ui.picked == &"sword" and _ui.name_text.text.begins_with("基本剑法 4 级"), "A on the tile again: its plates for the next level (on %s)" % _focused_name(tree))


## What is said of a tile's plates keeps to the paper whatever its length (a language of long
## words): beside them while it fits there; else on a line of its own under them; a sentence wider
## than the paper wraps under the plates, cut to the lines that stand there; and what found no room
## is the tile's to say to whoever rests on it. TEST-ONLY: the sentences are put in the page's own
## list, as long as another language would write them (the game's Chinese never is).
func _test_aside_room(tree: SceneTree) -> void:
	if not _check(_ui.picked == &"sword" and _ui.tile_plates.visible and _ui.one_plate.visible, "基本剑法's plates are up for the room beside them"):
		return
	var tile: TeachTile = _ui.grid.tiles[&"sword"]
	var wide: float = _ui.zone.size.x
	# A line of the paper's width that the plates leave no room beside.
	var line: String = "练"
	while _ui._aside_wide(line + "练") <= wide:
		line += "练"
	var short: String = "练"
	var forms: Array[String] = [line, short]
	_ui._asides = forms
	await _frames(tree, 3)
	var under: bool = _ui._line_under_plates()
	_check(_ui._aside_beside() == short, "a line as wide as the paper has no room beside the plates, its short form has")
	# (At this window 基本剑法's two plates stand side by side and leave lines under them.)
	if _check(under, "a line to spare under 基本剑法's plates at this window"):
		_check(_ui.aside_text.visible and _ui.aside_text.text == line and _ui.aside_text.global_position.y >= _ui.one_plate.global_position.y + _ui.one_plate.size.y - 1.0 and not _ui.why_text.visible and tile.tooltip_text.is_empty(), "so all of it stands on a line of its own under them (%s at %s, plate %s)" % [_ui.aside_text.text.length(), _ui.aside_text.global_position, _ui.one_plate.global_position])
	_check_zone("a line under the plates")
	# A sentence wider than the paper, with no shorter form.
	var sentence: String = line + line.substr(0, maxi(2, line.length() / 2))
	var one: Array[String] = [sentence]
	_ui._asides = one
	await _frames(tree, 3)
	_check(not _ui.aside_text.visible, "a sentence wider than the paper never stands on the plates' row")
	if _check(_ui._line_under_plates(), "and for a sentence that wraps"):
		var cut: bool = _ui.why_text.max_lines_visible > 0
		_check(_ui.why_text.visible and _ui.why_text.text == sentence and _ui.why_text.size.x <= wide + 0.5 and _ui.why_text.global_position.y >= _ui.one_plate.global_position.y + _ui.one_plate.size.y - 1.0 and tile.tooltip_text == (sentence if cut else ""), "it wraps under the plates (%d line(s) kept, hover %d)" % [_ui.why_text.max_lines_visible, tile.tooltip_text.length()])
	_check_zone("a sentence under the plates")
	# Far longer than the paper has lines for: cut there, whole on the tile.
	var long: String = sentence + sentence + sentence + sentence + sentence + sentence
	var many: Array[String] = [long]
	_ui._asides = many
	await _frames(tree, 3)
	_check(not _ui.aside_text.visible and tile.tooltip_text == long and _ui.why_text.visible and _ui.why_text.max_lines_visible > 0 and _ui.why_text.get_visible_line_count() < _ui.why_text.get_line_count() and _seen(_ui.why_text) > 0.99, "a sentence of more lines than the paper has: cut to the lines that stand (%d), whole on the tile's hover" % _ui.why_text.max_lines_visible)
	var tip := tile._make_custom_tooltip(tile.tooltip_text) as Label
	_check(tip.visible and tip.text.replace("\n", "") == long, "the tile's popup shows the whole cut sentence")
	tip.free()
	_check_zone("a long sentence under the plates")
	# The tile read again: its own words back, the reason's lines empty.
	_ui._dirty = true
	await _frames(tree, 3)
	tile = _ui.grid.tiles[&"sword"]
	_check(_ui.picked == &"sword" and not _ui.why_text.visible and _ui.why_text.text.is_empty() and tile.tooltip_text.is_empty() and _ui.why_text.max_lines_visible <= 0, "read again, the tile's own words are back (why[%s] hover[%s])" % [_ui.why_text.text, tile.tooltip_text])
	for words: String in [tile.tooltip_text, " \n "]:
		tip = tile._make_custom_tooltip(words) as Label
		_check(not tip.visible, "no empty popup when the tile has nothing to add")
		tip.free()
	_check_zone("the plates again")


## Press twice without waiting for the ink to settle, then leave at once.
func _test_repeat() -> void:
	GameContent.catalog().pacing().feel = FeelDefinition.new().with_values({"menu_fade_ms": 120})
	var spent: int = _state.progression.potential_spent
	var sword: TeachTile = _ui.grid.tiles[&"sword"]
	_check(TestTeachPage.learn_level(_ui, &"sword"), "another level from the tile")
	var stroke: Tween = sword._glint
	var cost := ActionFeedback.of(_ui.potential_text)
	_check(TestTeachPage.learn_level(_ui, &"sword") and sword.has_focus() and sword.rose == 1, "the next level is available at once and the tile keeps focus")
	_check(stroke != null and not stroke.is_valid() and sword._light > 0.0, "one fresh stroke replaces the last")
	_check(cost != null and cost == ActionFeedback.of(_ui.potential_text) and cost.amount == spent - _state.progression.potential_spent, "one figure for what both presses spent")
	TestFeel.restore()


## B: back to 查看, then the popup closes: the page's foot is the panel's own again.
func _test_back_from_paper(tree: SceneTree) -> void:
	_hud.dismiss_current_panel()
	await _frames(tree, 2)
	_check(_hud.interaction_open() and _layout.page() == null, "B: back to 查看")
	_check(_ui.grid.tiles[&"sword"]._light == 0.0 and ActionFeedback.of(_ui.potential_text) == null, "leaving the page clears the stroke and the cost immediately")
	# 查看, and the pages that scroll, have the paper's bar again.
	_check(_popup._page_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO, "the paper's bar is 查看's again")
	_layout.close_frame()
	await _frames(tree, 2)
	var rows: Node = _ui.panel.find_child("Rows", false, false)
	var foot: Node = _ui.panel.foot
	var close: Node = rows.find_child("Close", false, false)
	_check(foot != null and foot.get_parent() == rows and foot.get_index() == close.get_index() - 1 and foot.is_ancestor_of(_ui.big_plate), "「请师父安排」's place under the lines again, before 离开")


## Opened by itself (only the suites do): a panel, its title and 离开 on it.
func _test_by_itself(tree: SceneTree) -> void:
	_school.interact()
	await _frames(tree, 2)
	_check(_ui.panel.visible and not _hud.interaction_open() and not _ui.panel.on_paper, "by itself: a panel")
	_check(not _shown_words("离开").is_empty() and (_ui.panel.find_child("Title", true, false) as Control).is_visible_in_tree(), "with its title and 离开")
	_check(_ui.big_plate.is_visible_in_tree() and _ui.panel.is_ancestor_of(_ui.big_plate) and _ui.grid.tiles.size() == _school.teachable_skills().size(), "and the same tiles and plate in it")
	_ui.close_panel()
	await _frames(tree, 2)


## Every line and plate that shows under the tiles is whole on the paper.
func _check_zone(when: String) -> void:
	var cut: Array[String] = []
	for child: Node in _ui.zone.get_children():
		var part := child as Control
		if part != null and part.is_visible_in_tree() and _seen(part) <= 0.99:
			cut.append("%s %.2f" % [part.name, _seen(part)])
	_check(cut.is_empty(), "%s: what shows under the tiles is whole on the paper: %s" % [when, cut])


## The popup on the master, then its 请教 bookmark (E / A on him, the bookmark).
func _open_page(tree: SceneTree) -> bool:
	if _layout.frame.visible:
		_layout.close_frame()
	await _frames(tree, 2)
	var opened: bool = _hud.nearby.choose(_school.npc.character_id) and _hud.interact()
	await _frames(tree, 2)
	var pressed: bool = opened and _hud.interaction_open() and _popup.press(_school.verb())
	await _frames(tree, 4)
	return pressed and _layout.page() == _ui.panel


## The shown buttons on the page and its foot (or the panel by itself) that read `words`.
func _shown_words(words: String) -> Array[String]:
	var found: Array[String] = []
	var roots: Array[Node] = [_ui.panel, _popup.foot_mount()]
	for root: Node in roots:
		for node: Node in root.find_children("*", "Button", true, false):
			var button := node as Button
			if button.is_visible_in_tree() and button.text == words:
				found.append(String(button.get_path()))
	return found


## How much of `control` shows on the paper's page area (0 to 1).
func _seen(control: Control) -> float:
	if control == null or not control.is_visible_in_tree():
		return 0.0
	var rect: Rect2 = control.get_global_rect()
	if rect.get_area() <= 0.0:
		return 0.0
	return rect.intersection(_popup.page_area().get_global_rect()).get_area() / rect.get_area()



func _press(tree: SceneTree, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(tree, 1)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await _frames(tree, 3)


func _focused_name(tree: SceneTree) -> String:
	var owner: Control = tree.root.gui_get_focus_owner()
	if owner == null:
		return "none"
	return "%s「%s」" % [owner.name, (owner as Button).text if owner is Button else ""]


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


func _beside(map: WorldMapController, zone_id: StringName, point_id: StringName) -> bool:
	var marker: WorldSpawnMarker2D = map.resolve_spawn_marker(point_id)
	if marker == null:
		return false
	for offset: Vector2 in [Vector2(0, 48), Vector2(48, 0), Vector2(-48, 0), Vector2(0, -48), Vector2(40, 40), Vector2(-40, 40)]:
		if MapPlacementValidator.is_valid_character_position(map, zone_id, marker.global_position + offset):
			map.runtime_player_body().global_position = marker.global_position + offset
			return _session.player_runtime().set_world_location(map.location_for_zone(zone_id))
	return false


func _frames(tree: SceneTree, count: int) -> void:
	for i: int in count:
		await tree.process_frame


func _check(ok: bool, label: String) -> bool:
	_count += 1
	if not ok:
		_failures.append("teach page: " + label)
	return ok
