extends RefCounted

## 任务 with real D-pad presses in the menu (DECISIONS「手柄焦点区」), at 1280×720 and 960×540
## logical: up from the top of either side stays on the page; left from 在地图上看 and from the
## road's first mark comes back to the row chosen; right from a row lands on 在地图上看, else on
## the mark the road shows (not its first); the marks go up to 在地图上看 and stop at their other
## ends; B after 在地图上看 comes back to it once, and only after it. TEST-ONLY records, as
## quest_page_test writes them.

const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const UNDER_WAY: StringName = &"main.chapter1"
const DONE: StringName = &"main.prologue"
const JUST_BEGUN: StringName = &"region.rain_yard"
## The window: 1280×720 logical, then the small one (1280×720 at 4/3: 960×540 logical).
const SCALES: Array[float] = [1.0, 4.0 / 3.0]

var _count: int = 0
var _failures: Array[String] = []
var _unhandled: Array[StringName] = []


## What reaches the shell: B there closes the menu.
class Spy extends Node:
	var seen: Array[StringName]
	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed(&"ui_cancel"):
			seen.append(&"ui_cancel")


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var size: Vector2i = tree.root.size
	var factor: float = tree.root.content_scale_factor
	var session: WorldSessionController = Work.create_session(tree)
	await tree.create_timer(0.5).timeout
	var pad := PadSupport.new()
	tree.root.add_child(pad)
	var spy := Spy.new()
	spy.seen = _unhandled
	tree.root.add_child(spy)
	_walk(session.player_runtime().state)
	var hud: SharedGameplayUI = session.shared_ui()
	_check(GameMenu.tab_available(GameMenu.Tab.MAP), "the 地图 tab is there")
	for scale: float in SCALES:
		tree.root.size = Vector2i(1280, 720)
		tree.root.content_scale_factor = scale # TEST-ONLY: the small window
		await _frames(tree, 3)
		var at: String = "%dx%d" % [roundi(1280.0 / scale), roundi(720.0 / scale)]
		await _test_tops(tree, hud, at)
		await _test_short(tree, hud, at)
		await _test_road(tree, hud, at)
		await _test_finished(tree, hud, at)
		await _test_back_from_map(tree, hud, at)
		await _test_back_after_waypoint(tree, hud, at)
		await _test_switch_from_see(tree, hud, at)
		hud.menu.dismiss()
		await _frames(tree, 2)
	tree.root.size = size
	tree.root.content_scale_factor = factor
	spy.queue_free()
	pad.queue_free()
	session.free()
	await tree.process_frame
	InputDevices.shared().set_kind(InputDevices.Kind.KEYBOARD_MOUSE)
	return {"assertions": _count, "failures": _failures}


## TEST-ONLY: the 序章 seen through, two steps into 第一章, a 地区 quest just begun.
func _walk(state: CharacterState) -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	state.quests.clear()
	var prologue: StoryQuestDefinition = catalog.story_quest(DONE)
	_write(state, StoryQuestLog.key_started(prologue))
	for step: StoryQuestDefinition.Step in prologue.steps:
		_write(state, _step_key(prologue, step))
	_write(state, StoryQuestLog.key_done(prologue))
	var chapter: StoryQuestDefinition = catalog.story_quest(UNDER_WAY)
	_write(state, StoryQuestLog.key_started(chapter))
	for at: int in 2:
		_write(state, _step_key(chapter, chapter.steps[at]))
	_write(state, StoryQuestLog.key_started(catalog.story_quest(JUST_BEGUN)))


func _step_key(quest: StoryQuestDefinition, step: StoryQuestDefinition.Step) -> String:
	return StoryQuestLog.key_step(quest, step, null if step.options.is_empty() else step.options[0])


func _write(state: CharacterState, key: String) -> void:
	state.quests[key] = state.quests.size() + 1


## DECISIONS「小屏各页」: on the menu's short canvas the page reads compact (what to do next
## before the summary) whatever height its leaf happens to have; a row whose name is longer
## than the list is wide stands on two lines, taller.
func _test_short(tree: SceneTree, hud: SharedGameplayUI, at: String) -> void:
	var page: QuestPage = await _open(tree, hud, "quest:%s" % UNDER_WAY)
	var short: bool = hud.menu.root.get_viewport_rect().size.y < ApplicationShellLayout.SHORT_HEIGHT
	var next: Control = page.detail.get_node_or_null("Next")
	_check(next != null and next.get_index() == (1 if short else 2), "%s: what to do next stands %s the summary (at %d)" % [at, "before" if short else "after", -1 if next == null else next.get_index()])
	var item := QuestPage.Item.new()
	item.title = "Запечатанное на дне озера"
	var long := QuestPage.IndexRow.new()
	long.item = item
	long.custom_minimum_size.y = QuestPage.ROW_HEIGHT
	page.index.add_child(long)
	var brief := QuestPage.Item.new()
	brief.title = "官府"
	var plain := QuestPage.IndexRow.new()
	plain.item = brief
	plain.custom_minimum_size.y = QuestPage.ROW_HEIGHT
	page.index.add_child(plain)
	await _frames(tree, 3)
	_check(is_equal_approx(long.size.y, QuestPage.ROW_HEIGHT_TWO) and is_equal_approx(plain.size.y, QuestPage.ROW_HEIGHT), "%s: a long name's row is taller, on two lines; a short one as before (%d, %d in %d wide)" % [at, int(long.size.y), int(plain.size.y), int(long.size.x)])
	long.free()
	plain.free()
	await _frames(tree, 1)


## The menu on 任务, `key` chosen and its row holding the keys.
func _open(tree: SceneTree, hud: SharedGameplayUI, key: String) -> QuestPage:
	if not hud.menu.is_presented():
		hud.menu.present(GameMenu.Tab.JOURNAL)
	elif hud.menu.current_tab() != GameMenu.Tab.JOURNAL:
		hud.menu.show_tab(GameMenu.Tab.JOURNAL)
	await _frames(tree, 3)
	var page: QuestPage = hud.quest_page
	page.choose(key)
	await _frames(tree, 2)
	FocusNav.give(page.row(key))
	await _frames(tree, 2)
	return page


## QM1: up from the list's first row and from 在地图上看 stays on the page (it went to the 武学
## tab and to 关闭); down at the list's end stays too.
func _test_tops(tree: SceneTree, hud: SharedGameplayUI, at: String) -> void:
	var key: String = "quest:%s" % UNDER_WAY
	var page: QuestPage = await _open(tree, hud, key)
	var top := FocusNav.first_focusable(page.index) as QuestPage.IndexRow
	_check(top != null, "%s: the list starts on a row" % at)
	if top == null:
		return
	page.choose(top.item.key)
	FocusNav.give(top)
	await _frames(tree, 2)
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(top.has_focus() and hud.menu.current_tab() == GameMenu.Tab.JOURNAL, "%s: up from the list's first row stays on it (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(page.section_tab(QuestPage.ACTIVE).has_focus(), "%s: left from the list reaches its section" % at)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	await _press(tree, JOY_BUTTON_A)
	_check(page.section_tab(QuestPage.CLOSED).has_focus() and page.chosen() == "quest:%s" % DONE, "%s: the closed section opens its first record" % at)
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(page.row(page.chosen()).has_focus(), "%s: down from the tab reaches its selected record" % at)
	page = await _open(tree, hud, key)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	var see: Control = _see(page)
	_check(see != null and see.has_focus(), "%s: right from the row: 在地图上看 (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(see != null and see.has_focus() and hud.menu.is_presented(), "%s: up from 在地图上看 stays on it (at %s)" % [at, _focused(tree)])
	page = await _open(tree, hud, key)
	for press: int in 12:
		await _press(tree, JOY_BUTTON_DPAD_DOWN)
	var last: Control = tree.root.gui_get_focus_owner()
	_check(last != null and page.is_ancestor_of(last) and last == page.row(QuestPage.KEY_LOG), "%s: down to the list's end: the log's row, and there it stays (at %s)" % [at, _focused(tree)])


## QM2, QM5: left from 在地图上看 and from the first mark back to the row chosen; down from 在地图上看
## onto the mark the road shows; the marks go up to 在地图上看, stop below and at the road's end.
func _test_road(tree: SceneTree, hud: SharedGameplayUI, at: String) -> void:
	var key: String = "quest:%s" % UNDER_WAY
	var page: QuestPage = await _open(tree, hud, key)
	var row: Button = page.row(key)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	var see: Control = _see(page)
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(row.has_focus() and page.chosen() == key, "%s: left from 在地图上看: the row chosen, not the road (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	var road: QuestPage.RoadLine = page.road
	var shown: int = road.chosen
	_check(shown == 1, "%s: the road shows the step walked last: %d" % [at, shown])
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(_mark(road, shown).has_focus() and road.chosen == shown, "%s: down from 在地图上看: the mark the road shows (at %s, shown %d)" % [at, _focused(tree), road.chosen])
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(see.has_focus(), "%s: up from a mark: 在地图上看 (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(_mark(road, shown).has_focus(), "%s: down from a mark stays (at %s)" % [at, _focused(tree)])
	var marks: int = road.marks()
	for press: int in marks:
		await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(_mark(road, marks - 1).has_focus(), "%s: right ends on the road's last mark (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(see.has_focus(), "%s: up from the last mark: 在地图上看, not the next mark (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(_mark(road, shown).has_focus(), "%s: down returns to the step originally shown" % at)
	for press: int in range(shown + 1):
		await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(row.has_focus() and page.chosen() == key, "%s: left past the first mark: the row chosen (at %s)" % [at, _focused(tree)])


## QM4, QM5: a quest seen through (no 在地图上看): right lands on its last step, the sentence stays;
## up and down stay on the road.
func _test_finished(tree: SceneTree, hud: SharedGameplayUI, at: String) -> void:
	var key: String = "quest:%s" % DONE
	var page: QuestPage = await _open(tree, hud, key)
	var road: QuestPage.RoadLine = page.road
	var last: int = road.marks() - 1
	_check(_see(page) == null and road.chosen == last, "%s: seen through: nothing to do next, the road shows its last step" % at)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(_mark(road, last).has_focus() and road.chosen == last, "%s: right from its row: the last step's mark, the sentence stays (at %s, shown %d)" % [at, _focused(tree), road.chosen])
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(_mark(road, last).has_focus() and hud.menu.current_tab() == GameMenu.Tab.JOURNAL, "%s: up from the road with nothing above stays (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(_mark(road, last - 1).has_focus(), "%s: up from a mark is not the next mark (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(_mark(road, last).has_focus(), "%s: right and down stop at the road's end (at %s)" % [at, _focused(tree)])


## QM3 (owner: B 回任务页那条): A on 在地图上看 opens the 地图; B there comes back to the button,
## once (the next B is the shell's: the menu closes). B on the card's line goes to its place
## first. Another tab in between leaves no way back.
func _test_back_from_map(tree: SceneTree, hud: SharedGameplayUI, at: String) -> void:
	var key: String = "quest:%s" % UNDER_WAY
	var menu: GameMenu = hud.menu
	var page: QuestPage = await _open(tree, hud, key)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	var see: Control = _see(page)
	(see as Button).pressed.emit()
	_check(menu.current_tab() == GameMenu.Tab.MAP and hud.map_page.is_ancestor_of(tree.root.gui_get_focus_owner()), "%s: the map can take B in the very frame it opens" % at)
	var back := InputEventJoypadButton.new()
	back.button_index = JOY_BUTTON_B
	back.pressed = true
	tree.root.push_input(back)
	back.pressed = false
	tree.root.push_input(back)
	_check(menu.current_tab() == GameMenu.Tab.JOURNAL and see.has_focus(), "%s: same-frame return goes to 在地图上看" % at)
	await _press(tree, JOY_BUTTON_A)
	await _frames(tree, 2)
	var place: Control = tree.root.gui_get_focus_owner()
	_check(menu.current_tab() == GameMenu.Tab.MAP and place != null and hud.map_page.is_ancestor_of(place), "%s: A on 在地图上看: the 地图 on a place (at %s)" % [at, _focused(tree)])
	_unhandled.clear()
	await _press(tree, JOY_BUTTON_B)
	_check(menu.is_presented() and menu.current_tab() == GameMenu.Tab.JOURNAL and see.has_focus() and page.chosen() == key and _unhandled.is_empty(), "%s: B there: back on 在地图上看 of that quest (tab %d, at %s)" % [at, menu.current_tab(), _focused(tree)])
	await _press(tree, JOY_BUTTON_B)
	_check(menu.current_tab() == GameMenu.Tab.JOURNAL and _unhandled == [&"ui_cancel"], "%s: B again goes on to the shell (it closes the menu): %s" % [at, _unhandled])
	# The card's line first: B to its place, then back to 任务.
	FocusNav.give(see)
	await _frames(tree, 2)
	await _press(tree, JOY_BUTTON_A)
	await _frames(tree, 2)
	await _press(tree, JOY_BUTTON_A)
	await _frames(tree, 2)
	var line: Control = tree.root.gui_get_focus_owner()
	_check(menu.current_tab() == GameMenu.Tab.MAP and line != null and hud.map_page.row_buttons.has(line), "%s: A on the place: its card (at %s)" % [at, _focused(tree)])
	_unhandled.clear()
	await _press(tree, JOY_BUTTON_B)
	var back_on: Control = tree.root.gui_get_focus_owner()
	_check(menu.current_tab() == GameMenu.Tab.MAP and back_on != null and hud.map_page.cell_buttons.values().has(back_on), "%s: B on the card: its place first (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_B)
	_check(menu.current_tab() == GameMenu.Tab.JOURNAL and see.has_focus() and _unhandled.is_empty(), "%s: then B: back to 任务 (at %s)" % [at, _focused(tree)])
	# LB / RB in between: B is the shell's again.
	await _press(tree, JOY_BUTTON_A)
	await _frames(tree, 2)
	await _press(tree, JOY_BUTTON_RIGHT_SHOULDER)
	await _press(tree, JOY_BUTTON_LEFT_SHOULDER)
	await _frames(tree, 2)
	_unhandled.clear()
	await _press(tree, JOY_BUTTON_B)
	_check(menu.current_tab() == GameMenu.Tab.MAP and _unhandled == [&"ui_cancel"], "%s: after another tab, B on the 地图 is the shell's (tab %d): %s" % [at, menu.current_tab(), _unhandled])


func _test_back_after_waypoint(tree: SceneTree, hud: SharedGameplayUI, at: String) -> void:
	var page := await _open(tree, hud, "quest:%s" % JUST_BEGUN)
	hud.menu.show_tab(GameMenu.Tab.STANDING)
	hud.menu.show_tab(GameMenu.Tab.JOURNAL)
	await _frames(tree, 3)
	var block := page.detail.get_node("Next") as QuestPage.NextBlock
	var label := block.heading
	var area: Rect2 = block.get_global_transform() * block.heading_rect()
	var width := label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
	_check(is_equal_approx(area.size.x, width) and is_equal_approx(area.get_center().y, label.get_global_rect().get_center().y), "%s: after the menu reflows, the loop encloses the words beside the map buttons" % at)
	var way := page.detail.find_child("PointTheWay", true, false) as Button
	_check(way != null, "%s: the side quest offers a waypoint" % at)
	if way == null:
		return
	way.pressed.emit()
	way.pressed.emit()
	var see := _see(page)
	FocusNav.give(see)
	await _press(tree, JOY_BUTTON_A)
	await _press(tree, JOY_BUTTON_B)
	_check(hud.menu.current_tab() == GameMenu.Tab.JOURNAL and is_instance_valid(see) and see.has_focus(), "%s: setting and taking back a waypoint preserves the map link on return" % at)


## QM3: LB / RB with the focus on 在地图上看 is no press of it (RB opens the 地图 too): B on
## the tab it shows is the shell's, the tab stays.
func _test_switch_from_see(tree: SceneTree, hud: SharedGameplayUI, at: String) -> void:
	var key: String = "quest:%s" % UNDER_WAY
	var menu: GameMenu = hud.menu
	var shoulders: Dictionary[JoyButton, int] = {JOY_BUTTON_RIGHT_SHOULDER: GameMenu.Tab.MAP, JOY_BUTTON_LEFT_SHOULDER: GameMenu.Tab.INVENTORY}
	for shoulder: JoyButton in shoulders:
		var press: String = "RB" if shoulder == JOY_BUTTON_RIGHT_SHOULDER else "LB"
		var page: QuestPage = await _open(tree, hud, key)
		await _press(tree, JOY_BUTTON_DPAD_RIGHT)
		var see: Control = _see(page)
		_check(see != null and see.has_focus(), "%s: on 在地图上看 before %s (at %s)" % [at, press, _focused(tree)])
		await _press(tree, shoulder)
		await _frames(tree, 2)
		_check(menu.current_tab() == shoulders[shoulder], "%s: %s from 在地图上看 switches the tab (tab %d)" % [at, press, menu.current_tab()])
		_unhandled.clear()
		await _press(tree, JOY_BUTTON_B)
		_check(menu.current_tab() == shoulders[shoulder] and _unhandled == [&"ui_cancel"], "%s: %s from 在地图上看, then B: the shell's, not back to 任务 (tab %d, at %s): %s" % [at, press, menu.current_tab(), _focused(tree), _unhandled])
		_unhandled.clear()


func _see(page: QuestPage) -> Control:
	return page.detail.find_child("SeeOnMap", true, false) as Control


func _mark(road: QuestPage.RoadLine, at: int) -> Control:
	return road.get_node("Mark%d" % at) as Control


func _focused(tree: SceneTree) -> String:
	var owner: Control = tree.root.gui_get_focus_owner()
	return "none" if owner == null else "%s/%s" % [owner.get_parent().name, owner.name]


func _press(tree: SceneTree, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	Input.parse_input_event(event)
	await tree.process_frame
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await _frames(tree, 2)


func _frames(tree: SceneTree, count: int) -> void:
	for i: int in count:
		await tree.process_frame


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append(message)
