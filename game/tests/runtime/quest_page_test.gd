extends RefCounted

## 任务页「山水行路册」. The three sections, persistent log entry, selected sheet,
## map link, scrolling copy and the recorded steps along the foot of the page.

const OWNER_PAGE := Vector2(1164, 544)
const NARROW_PAGE := Vector2(836, 544)
const SMALL_PAGE := Vector2(844, 364)
const UNDER_WAY: StringName = &"main.chapter1"
const DONE: StringName = &"main.prologue"
const JUST_BEGUN: StringName = &"region.rain_yard"

var _count: int = 0
var _failures: Array[String] = []
var _seen_on_map: Array[StringName] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var host := Control.new()
	host.theme = GameTheme.shared()
	host.size = OWNER_PAGE
	tree.root.add_child(host)
	var page := QuestPage.new()
	page.see_on_map = func(target: StoryQuestDefinition.Target) -> void: _seen_on_map.append(target.map_id)
	host.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await tree.process_frame
	_test_nothing(page)
	var state: CharacterState = _walked()
	await _test_under_way(tree, page, state)
	_test_browsing(page)
	_test_progress(host)
	await _test_scrolled_note(tree, host)
	await _test_over(tree, page, state)
	await _test_road(tree, page, state)
	_test_rows_of_their_own(page, state)
	await _test_focus(tree, page, state)
	await _test_layout(tree, host, page, state)
	await _test_click(tree, page)
	await _test_ended(tree, page, state)
	await _test_log_is_a_visit(tree, page, state)
	DeedLog.record(state, "在京师捐了个例监生", &"city.teahouse", [&"native.npc.city_broker"])
	DeedLog.record(state, "在京师校武场中了武状元", &"city.jiaowu", [])
	page.fill(state, "", "")
	page.choose(QuestPage.KEY_DEEDS)
	var history := page.row(QuestPage.KEY_DEEDS) as QuestPage.IndexRow
	_check(history != null and history.item.title == "江湖履历" and history.item.lines.size() >= 2, "history in the existing index")
	_check(history != null and history.item.lines[-2].contains("钱经手") and history.item.lines[-1].contains("武状元"), "in order, with witnesses")
	await _test_long(tree, host)
	await _test_small_objective(tree, host, page)
	host.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures}


## TEST-ONLY: a player two steps into 第一章, with the 序章 seen through and a 地区 quest just
## begun: the records as StoryQuestLog writes them (a key each, numbered in the order written).
func _walked() -> CharacterState:
	var catalog: ContentCatalog = GameContent.catalog()
	var state := CharacterState.new()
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
	return state


func _step_key(quest: StoryQuestDefinition, step: StoryQuestDefinition.Step) -> String:
	return StoryQuestLog.key_step(quest, step, null if step.options.is_empty() else step.options[0])


func _write(state: CharacterState, key: String) -> void:
	state.quests[key] = state.quests.size() + 1


func _test_nothing(page: QuestPage) -> void:
	_check(page.chosen().is_empty() and page.shown_text() == QuestPage.NOTHING_YET, "before any fill: nothing recorded")
	page.fill(CharacterState.new(), "", "")
	_check(page.chosen().is_empty() and page.shown_text() == QuestPage.NOTHING_YET and page.detail.get_node_or_null("Nothing") != null, "nothing recorded: the page says so on the right")
	_check(page.row(QuestPage.KEY_LOG) != null and page.index.get_child_count() == 0 and page.focus_target() == page.row(QuestPage.KEY_LOG), "the list is empty, the log's row stands under it, and the keys start on it")
	_check(page.section_tab(QuestPage.CLOSED) == null and page.section_tab(QuestPage.STORIES) == null, "nothing to fold")


func _test_under_way(tree: SceneTree, page: QuestPage, state: CharacterState) -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var chapter: StoryQuestDefinition = catalog.story_quest(UNDER_WAY)
	var step: StoryQuestDefinition.Step = StoryQuestLog.current_step(state, chapter)
	page.fill(state, "", "")
	await tree.process_frame
	var key: String = "quest:%s" % UNDER_WAY
	_check(step != null and page.chosen() == key and page.focus_target() == page.row(key), "the quest the 目标 row follows is the one chosen: " + page.chosen())
	var row := page.row(key) as QuestPage.IndexRow
	_check(row != null and row.button_pressed and row.item.next == step.objective and row.custom_minimum_size.y == QuestPage.ROW_HEIGHT, "its row carries its own next step")
	_check(row.tooltip_text.contains(chapter.title) and row.tooltip_text.contains("下一步：" + step.objective), "and its hint the whole of both: " + row.tooltip_text)
	var begun := page.row("quest:%s" % JUST_BEGUN) as QuestPage.IndexRow
	_check(begun != null and not begun.button_pressed and (page.section_tab(QuestPage.ACTIVE) as QuestPage.SectionTab).open and page.section_tab(QuestPage.ACTIVE).tooltip_text == "进行中", "what is under way stands under 进行中, the other quest with it")
	_check(page.row("quest:%s" % DONE) == null and page.section_tab(QuestPage.CLOSED) != null and (page.section_tab(QuestPage.CLOSED) as QuestPage.SectionTab).words == "已结 1 卷", "what is over is one section tab")
	_check(page.row(QuestPage.KEY_LOG).get_parent() != page.index and page.row(QuestPage.KEY_LOG).get_parent().get_parent() == page.index.get_parent().get_parent(), "the log's row under the list, outside what scrolls")
	var title: Label = page.detail.get_node_or_null("Head/Title") as Label
	var next: Control = page.detail.get_node_or_null("Next")
	var objective: Label = null if next == null else next.find_child("Objective", true, false) as Label
	_check(title != null and title.text == chapter.title and page.detail.get_node_or_null("Summary") != null and objective != null and objective.text == step.objective, "the right: its name, what it is about, what to do next")
	var see: Button = null if next == null else next.find_child("SeeOnMap", true, false) as Button
	var target: StoryQuestDefinition.Target = step.target_for(state.marks)
	_check(target != null and see != null, "the step leads somewhere: 在地图上看")
	if see != null:
		see.pressed.emit()
	_check(_seen_on_map == [target.map_id], "and it opens the map on that place: %s" % [_seen_on_map])
	var text: String = page.shown_text()
	_check(text.begins_with("主线\n%s · %s\n%s\n下一步：%s" % [chapter.title, chapter.region, chapter.summary, step.objective]) and text.contains("· " + _recorded(chapter, 0)), "read out: 主线 first, the quest with its place, its sentence, its next step, what was recorded")
	_check(text.contains("%s · %s · 已完成" % [catalog.story_quest(DONE).title, catalog.story_quest(DONE).region]) and text.contains("地区\n"), "what is folded away is read out too, whatever is chosen")
	# The same again: nothing is rebuilt.
	page.fill(state, "", "")
	_check(page.row(key) == row and is_instance_valid(row), "filled with the same: the rows stay")


## Interrupt the opening, move again at the pad's repeat rate, then leave
## during the last page's edge glint. Drive only the page tween, without sleeps.
func _test_browsing(page: QuestPage) -> void:
	var first: String = "quest:%s" % UNDER_WAY
	var second: String = "quest:%s" % JUST_BEGUN
	TestFeel.use()
	page.play_open()
	page._turn.tween.custom_step(0.06)
	_check(page._turn.opening and page._turn.progress < 1.0 and page.road.struck == 0.0, "opening from the world unfolds the sheet and draws the road")
	page.choose(second)
	var skipped: Tween = page._turn.tween
	skipped.custom_step(PadSupport.REPEAT_SECONDS)
	_check(page.chosen() == second and page.row(second).modulate.a == 1.0 and page.road.struck == 1.0 and page._turn.progress == 1.0, "the next entry, its row and its road are visible immediately")
	page.choose(first)
	_check(not skipped.is_running() and page._turn.progress == 1.0, "a held direction leaves no animation on the entry passed over")
	page._turn.tween.custom_step(MenuMotion.SETTLE_SECONDS + 0.05)
	_check(not page._turn.opening and page._turn.progress > 0.0 and page._turn.progress < 1.0 and page.road.struck == 1.0, "only the outer edge moves when the list comes to rest")
	page.hide()
	_check(page._turn.tween == null and page._turn.progress == 1.0 and page._opening == null, "closing the page finishes the turn")
	TestFeel.restore()
	page.show()
	page.choose(second)
	_check(page._turn.tween == null and page.road.struck == 1.0, "with menu motion off, a new selection needs no finishing stroke")
	page.choose(first)


## Drive the book's pen without sleeping. A loaded history and ordinary browsing
## are quiet; different quests and a journal chain can all change between visits.
func _test_progress(host: Control) -> void:
	var page := QuestPage.new()
	var state := _walked()
	var chapter := GameContent.catalog().story_quest(UNDER_WAY)
	var yard := GameContent.catalog().story_quest(JUST_BEGUN)
	var main := "quest:%s" % UNDER_WAY
	var side := "quest:%s" % JUST_BEGUN
	page.see_on_map = func(_target: StoryQuestDefinition.Target) -> void: pass
	page.point_the_way = func(target: StoryQuestDefinition.Target) -> void:
		if target == null:
			MapAtlas.point_to(state, &"")
		else:
			MapAtlas.point_to(state, target.map_id, target.zone_id)
	host.add_child(page)
	TestFeel.use()
	page.remember(state)
	page.fill(state, "", "")
	page.choose(side)
	_check(not page.is_processing() and page._notes.is_empty() and page._circled.is_empty(), "no marks on old records or a different selection")
	var way := page.detail.find_child("PointTheWay", true, false) as Button
	_check(way != null, "the side quest has a choice of direction")
	if way != null:
		var see := page.detail.find_child("SeeOnMap", true, false) as Button
		way.pressed.emit()
		page._write(0.32)
		var block := page.detail.get_node("Next") as QuestPage.NextBlock
		_check(page._circled == side and block.circle > 0.0 and page._notes.is_empty(), "only the objective the marker now leads to gets a loop")
		way.pressed.emit()
		page._write(0.32)
		_check(block.circle == 0.0 and (page.row(main) as QuestPage.IndexRow).circle > 0.0 and page.chosen() == side, "taking it back marks the automatic destination without moving the selection")
		page.fill(state, "", "")
		_check(see != null and see == page.detail.find_child("SeeOnMap", true, false), "after setting and cancelling the waypoint the map link still owns its return focus")
	page.hide()
	_check(not page.is_processing() and page._circled.is_empty(), "closing during a loop stops the pen")
	page.show()
	page.fill(state, "", "")
	if way != null and way.is_inside_tree():
		way.pressed.emit()
		page._write(PadSupport.REPEAT_SECONDS)
		page.hide()
		_check(not page.is_processing() and page._circled == side, "a quick pass keeps the pending direction")
		MapAtlas.point_to(state, &"")
		page.show()
		page.fill(state, "", "")
		page._write(0.32)
		_check(page._circled == main and (page.row(side) as QuestPage.IndexRow).circle == 0.0, "a changed destination replaces the pending one before the pen lands")
		page.hide()
	_write(state, _step_key(chapter, chapter.steps[2]))
	for step: StoryQuestDefinition.Step in yard.steps:
		_write(state, _step_key(yard, step))
	_write(state, StoryQuestLog.key_done(yard))
	state.journal["school.word/rain"] = 1
	page.fill(state, "", "")
	page.show()
	page.fill(state, "", "")
	page.play_open()
	page._write(PadSupport.REPEAT_SECONDS)
	page.hide()
	_check(not page.is_processing() and page._notes.has(main) and page._circled == main, "skipping across the tab consumes neither record nor target")
	page.show()
	page.fill(state, "", "")
	page._write(0.4)
	var current := page.row(main) as QuestPage.IndexRow
	_check(current.ink > 0.0 and current.circle > 0.0 and page.chosen() == main, "a hidden refresh preserves the new record and tracked step for the opening")
	_check((page.section_tab(QuestPage.CLOSED) as QuestPage.SectionTab).ink > 0.0 and (page.section_tab(QuestPage.STORIES) as QuestPage.SectionTab).ink > 0.0, "a completion and a new story mark their own sections")
	var ink := current.ink
	page.fill(state, "", "来信")
	_check(is_equal_approx((page.row(main) as QuestPage.IndexRow).ink, ink), "rebuilding during a stroke keeps its progress")
	page._write(1.0)
	page.hide()
	page.show()
	page.fill(state, "", "")
	_check(not page.is_processing() and page._notes.has(side) and page._notes.has("chain:school.word"), "the tab strokes are finished but unseen rows wait across a closed menu")
	page.choose(side)
	page._write(0.36)
	var completed := page.row(side) as QuestPage.IndexRow
	_check(completed.item.view.done and completed.ink > 0.0 and (page.row("quest:%s" % DONE) as QuestPage.IndexRow).ink == 0.0, "only the newly completed row gets the check mark")
	page._write(1.0)
	page.choose(main)
	page.fill(state, "", "")
	_check(not page.is_processing(), "the same records do not restart the stroke")
	page.choose("chain:school.word")
	page._write(0.35)
	_check((page.row("chain:school.word") as QuestPage.IndexRow).ink > 0.0, "the new story waits for its section")
	page.hide()
	page.show()
	page.fill(state, "", "")
	_check(not page.is_processing() and page._notes.is_empty(), "an interrupted mark stays finished on return")
	_write(state, _step_key(chapter, chapter.steps[3]))
	page.fill(state, "", "")
	page.hide()
	TestFeel.restore()
	page.show()
	page.fill(state, "", "")
	_check(not page.is_processing() and page._notes.is_empty() and page._circled.is_empty(), "menu motion off presents the new step without strokes")
	page.free()


func _test_scrolled_note(tree: SceneTree, host: Control) -> void:
	var page := QuestPage.new()
	var state := _walked()
	var chapter := GameContent.catalog().story_quest(UNDER_WAY)
	var key := "quest:%s" % UNDER_WAY
	page.size = SMALL_PAGE
	host.add_child(page)
	page.remember(state)
	TestFeel.use()
	_write(state, _step_key(chapter, chapter.steps[2]))
	page.fill(state, "", "")
	page.choose("quest:%s" % JUST_BEGUN)
	# TEST-ONLY: enough distance between the two entries for only one to fit.
	page.index.add_spacer(false).custom_minimum_size.y = SMALL_PAGE.y * 2
	page.index.move_child(page.index.get_child(-1), 1)
	for frame: int in 3:
		await tree.process_frame
	page._index_scroll.scroll_vertical = 1000
	await tree.process_frame
	page._write(1.0)
	_check(not page.is_processing() and page._notes.has(key) and page._circled == key, "an offscreen record and destination wait without polling")
	page._index_scroll.scroll_vertical = 0
	await tree.process_frame
	page._write(0.32)
	var row := page.row(key) as QuestPage.IndexRow
	_check(row.ink > 0.0 and row.circle > 0.0, "scrolling the new record into sight starts both strokes")
	TestFeel.restore()
	page.free()


func _test_over(tree: SceneTree, page: QuestPage, state: CharacterState) -> void:
	var key: String = "quest:%s" % DONE
	page.choose(key)
	await tree.process_frame
	var row := page.row(key) as QuestPage.IndexRow
	_check(page.chosen() == key and row != null and row.button_pressed and row.custom_minimum_size.y == QuestPage.ROW_HEIGHT, "choosing what is over opens its section, one line")
	_check((page.section_tab(QuestPage.CLOSED) as QuestPage.SectionTab).open and page.detail.get_node_or_null("Head/EndSeal") != null and page.detail.get_node_or_null("Next") == null, "its seal in the head, nothing to do next")
	var road := page.road as QuestPage.RoadLine
	var prologue: StoryQuestDefinition = GameContent.catalog().story_quest(DONE)
	_check(road != null and road.ended == 1 and not road.current and road.entries == prologue.steps.size() and road.marks() == prologue.steps.size(), "its road: a mark for each step, closed")
	var shown: Node = road.get_node("Mark%d" % (road.marks() - 1))
	_check(road.chosen == road.marks() - 1 and row.get_node(row.focus_neighbor_right) == shown and (shown as Control).get_node((shown as Control).focus_neighbor_top) == shown, "right from its row: the mark of its last step, the one the road shows (not its first); nothing above it")
	# Switching back selects the first active row.
	page.section_tab(QuestPage.ACTIVE).pressed.emit()
	await tree.process_frame
	_check(page.row(key) == null and not (page.section_tab(QuestPage.CLOSED) as QuestPage.SectionTab).open and page.chosen() != key and page.row(page.chosen()) != null and not (page.row(page.chosen()) as QuestPage.IndexRow).item.over, "back on the active tab: something under way is chosen: " + page.chosen())
	page.section_tab(QuestPage.CLOSED).pressed.emit()
	await tree.process_frame
	_check(page.row(key) != null and page.chosen() == key, "the first completed entry opens with its tab")
	page.section_tab(QuestPage.ACTIVE).pressed.emit()
	await tree.process_frame


func _test_road(tree: SceneTree, page: QuestPage, state: CharacterState) -> void:
	var chapter: StoryQuestDefinition = GameContent.catalog().story_quest(UNDER_WAY)
	page.choose("quest:%s" % UNDER_WAY)
	await tree.process_frame
	await tree.process_frame
	var road := page.road as QuestPage.RoadLine
	_check(road != null and road.entries == 2 and road.current and road.ended == 0 and road.marks() == 3, "two steps walked and the one to do now: three marks")
	var marks: Array[Node] = road.find_children("Mark*", "", false, false)
	var sentence: Label = road.box.find_child("Text", true, false) as Label
	_check(marks.size() == 3 and sentence != null and road.chosen == 1 and sentence.text == ShownText.of(_recorded(chapter, 1)), "the sentence over the road is the step walked last")
	(marks[0] as Control).grab_focus()
	await tree.process_frame
	_check(road.chosen == 0 and sentence.text == ShownText.of(_recorded(chapter, 0)), "the keys on the first mark: its sentence")
	(marks[2] as Control).grab_focus()
	await tree.process_frame
	_check(road.chosen == 2 and sentence.text == StoryQuestLog.current_step(state, chapter).objective, "on the last: what to do now")
	_check((marks[0] as Control).position.x < (marks[1] as Control).position.x and (marks[1] as Control).position.x < (marks[2] as Control).position.x and (marks[2] as Control).get_rect().end.x < road.size.x, "the marks stand along the road, inside it")
	_check((marks[1] as Control).focus_neighbor_right == (marks[1] as Control).get_path_to(marks[2]) and (marks[1] as Control).focus_neighbor_left == (marks[1] as Control).get_path_to(marks[0]), "left and right walk the road")
	# DECISIONS「手柄焦点区」: back to the row chosen on the left, up to 在地图上看, the ends stop.
	var see: Control = page.detail.find_child("SeeOnMap", true, false) as Control
	var row: Button = page.row("quest:%s" % UNDER_WAY)
	var first := marks[0] as Control
	var last := marks[2] as Control
	_check(see != null and see.get_node(see.focus_neighbor_left) == row and first.get_node(first.focus_neighbor_left) == row, "left from 在地图上看 and from the first mark: the row chosen")
	_check(see != null and see.get_node(see.focus_neighbor_bottom) == marks[1] and (marks[1] as Control).get_node((marks[1] as Control).focus_neighbor_top) == see, "down from 在地图上看: the mark the road showed; up from a mark: 在地图上看")
	_check(last.get_node(last.focus_neighbor_right) == last and last.get_node(last.focus_neighbor_bottom) == last, "the road's last mark stops right and down")
	# Only what was walked: a step not reached stands nowhere on the page.
	var ahead: String = chapter.steps[chapter.steps.size() - 1].objective
	var shown: Array[String] = []
	for node: Node in page.find_children("*", "Label", true, false):
		shown.append((node as Label).text)
	_check(not ahead.is_empty() and not "\n".join(shown).contains(ahead) and not page.shown_text().contains(ahead), "a step not reached is not shown, and not read out")
	page.row("quest:%s" % UNDER_WAY).grab_focus()
	await tree.process_frame


## What the page records for the step walked `at`-th (its option's text when it has one).
func _recorded(quest: StoryQuestDefinition, at: int) -> String:
	var step: StoryQuestDefinition.Step = quest.steps[at]
	return step.text if step.options.is_empty() else step.options[0].text


func _test_rows_of_their_own(page: QuestPage, state: CharacterState) -> void:
	var left: Array[String] = ["你的尸体在雪亭镇广场。"]
	page.fill(state, "", "你现在的任务是杀『宝官』。\n你还有三分去完成它。", Callable(), left)
	var task := page.row(QuestPage.KEY_TASK) as QuestPage.IndexRow
	var behind := page.row(QuestPage.KEY_LEFT) as QuestPage.IndexRow
	_check(task != null and task.item.next == "你现在的任务是杀『宝官』。" and page.task_lines().ends_with("你还有三分去完成它。"), "朱鸿雪's task: a row of its own, its first line in its hint")
	_check(behind != null and behind.item.next == left[0], "what was left on the road: a row of its own")
	var text: String = page.shown_text()
	_check(text.begins_with("留在路上的\n你的尸体在雪亭镇广场。\n主线\n") and text.contains("差事\n你现在的任务是杀『宝官』。\n你还有三分去完成它。"), "read out: what was left first, the task under 差事")
	page.choose(QuestPage.KEY_LEFT)
	_check(page.detail.get_node_or_null("Line") != null and (page.detail.get_node("Line") as Label).text == left[0], "chosen: its lines on the right")
	page.show_log()
	_check(page.chosen() == QuestPage.KEY_LOG and page.log_well.visible and not (page.get_node("DetailWell") as Control).visible, "消息记录: the log's recess takes the right")
	page.choose("quest:%s" % UNDER_WAY)
	_check(not page.log_well.visible and (page.get_node("DetailWell") as Control).visible, "and gives it back")
	page.fill(state, "", "")
	_check(page.row(QuestPage.KEY_TASK) == null and page.row(QuestPage.KEY_LEFT) == null and page.chosen() == "quest:%s" % UNDER_WAY, "both gone: their rows go, what is chosen stays")


func _test_focus(tree: SceneTree, page: QuestPage, state: CharacterState) -> void:
	var key: String = "quest:%s" % UNDER_WAY
	var other: String = "quest:%s" % JUST_BEGUN
	page.get_viewport().gui_release_focus()
	await tree.process_frame
	# The menu puts the keys on a page's first control: that must not choose it.
	page.row(other).grab_focus()
	await tree.process_frame
	await tree.process_frame
	_check(page.chosen() == key and page.row(key).has_focus(), "focus arriving from outside the index lands on the row chosen")
	page.row(other).grab_focus()
	await tree.process_frame
	_check(page.chosen() == other and page.row(other).has_focus() and page.row(other).button_pressed and not page.row(key).button_pressed, "moving from row to row chooses, one row pressed")
	page.row(key).pressed.emit()
	await tree.process_frame
	_check(page.chosen() == key and page.row(key).button_pressed and not page.row(other).button_pressed, "a click chooses")
	# The fold row keeps the keys when it opens.
	page.section_tab(QuestPage.CLOSED).grab_focus()
	await tree.process_frame
	page.section_tab(QuestPage.CLOSED).pressed.emit()
	await tree.process_frame
	await tree.process_frame
	_check(page.section_tab(QuestPage.CLOSED).has_focus() and page.row("quest:%s" % DONE) != null and page.chosen() == "quest:%s" % DONE, "the section tab keeps focus and opens its first entry")
	page.row("quest:%s" % DONE).grab_focus()
	await tree.process_frame
	_check(page.chosen() == "quest:%s" % DONE, "and the keys go on down into what it held")
	page.choose(key)
	await tree.process_frame
	page.get_viewport().gui_release_focus()


func _test_layout(tree: SceneTree, host: Control, page: QuestPage, state: CharacterState) -> void:
	page.fill(state, "", "")
	page.choose("quest:%s" % UNDER_WAY)
	for size: Vector2 in [OWNER_PAGE, NARROW_PAGE]:
		host.size = size
		await tree.process_frame
		await tree.process_frame
		var least: Vector2 = page.get_combined_minimum_size()
		_check(least.x <= size.x and least.y <= size.y, "the page whole at %s: it asks for %s" % [size, least])
		var index_well: Control = page.get_node("IndexWell")
		var detail_well: Control = page.get_node("DetailWell")
		_check(is_equal_approx(index_well.size.x, QuestPage.INDEX_WIDTH) and detail_well.position.x >= index_well.get_rect().end.x and detail_well.get_rect().end.x <= size.x + 0.5 and detail_well.size.x >= 480.0, "the index its own width, the rest for the chosen thing: %s %s" % [index_well.size, detail_well.size])
		var road := page.road as QuestPage.RoadLine
		_check(road != null and road.size.y >= QuestPage.RoadLine.LEAST and road.get_global_rect().end.y <= host.get_global_rect().end.y + 0.5, "the road's picture fills what is left, inside the page: %s" % road.size)
		var box: Control = road.box
		var mark: Control = road.find_child("Mark0", false, false) as Control
		_check(box != null and mark != null and box.get_global_rect().end.y <= mark.global_position.y, "the sentence's box clear of the road's marks: box to %s, marks from %s" % [box.get_rect().end.y, mark.position.y])
	# A small window (1280×720: the page 844×364): the chosen thing scrolls inside its own
	# recess, the page asks for no more than it has and the index stays whole beside it.
	host.size = SMALL_PAGE
	await tree.process_frame
	await tree.process_frame
	var origin := page.road.global_position
	var long_entry := Label.new()
	long_entry.text = "行路".repeat(500)
	long_entry.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.detail.add_child(long_entry)
	await tree.process_frame
	await tree.process_frame
	var small: Vector2 = page.get_combined_minimum_size()
	var scroll := page.find_child("DetailScroll", true, false) as ScrollContainer
	_check(small.x <= SMALL_PAGE.x and small.y <= SMALL_PAGE.y and scroll != null and scroll.get_v_scroll_bar().max_value > scroll.get_v_scroll_bar().page and scroll.get_global_rect().end.y <= page.road.global_position.y and scroll.is_in_group(PadSupport.SCROLL_GROUP), "a small window: the page asks for %s, the right scrolls inside itself" % small)
	_check((page.get_node("IndexWell") as Control).get_global_rect().end.y <= host.get_global_rect().end.y + 0.5 and page.row(QuestPage.KEY_LOG).get_global_rect().end.y <= host.get_global_rect().end.y + 0.5, "the index and the log's row stay in sight")
	scroll.scroll_vertical = 140
	await tree.process_frame
	_check(scroll.scroll_vertical == 140 and page.road.global_position == origin, "the road stays put while the long page scrolls")
	long_entry.queue_free()
	var from: Button = page.row("quest:%s" % UNDER_WAY)
	var first: Control = page.detail.find_child("SeeOnMap", true, false) as Control
	_check(first != null and from.focus_neighbor_right == from.get_path_to(first), "right from the index: the chosen thing's first stop, in sight or not: %s" % from.focus_neighbor_right)
	host.size = OWNER_PAGE


## A click on a row while the keys are elsewhere (on the road, on the tabs) chooses it at once.
func _test_click(tree: SceneTree, page: QuestPage) -> void:
	var key: String = "quest:%s" % UNDER_WAY
	var other: String = "quest:%s" % JUST_BEGUN
	page.choose(key)
	await tree.process_frame
	await tree.process_frame
	var mark: Control = page.road.find_child("Mark0", false, false) as Control
	mark.grab_focus()
	await tree.process_frame
	var road: QuestPage.RoadLine = page.road
	var at: Vector2 = page.row(other).get_global_rect().get_center()
	_mouse(tree, at, true)
	await tree.process_frame
	await tree.process_frame
	_check(page.row(other).has_focus() and page.chosen() == key, "held down on another row from outside the index: the keys stay on it")
	_mouse(tree, at, false)
	await tree.process_frame
	await tree.process_frame
	_check(page.chosen() == other and page.row(other).button_pressed and not page.row(key).button_pressed, "the button up: that row is chosen by the one click: " + page.chosen())
	# Switching sections changes both leaves together.
	page.choose(key)
	await tree.process_frame
	road = page.road
	page.section_tab(QuestPage.CLOSED).pressed.emit()
	await tree.process_frame
	_check(page.road != road and page.road.ended == 1 and page.row(key) == null, "the closed tab shows its own road and hides active rows")
	page.section_tab(QuestPage.ACTIVE).pressed.emit()
	await tree.process_frame
	page.get_viewport().gui_release_focus()


func _mouse(tree: SceneTree, at: Vector2, pressed: bool) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = pressed
	click.position = at
	click.global_position = at
	tree.root.push_input(click, true)


## The quest chosen comes to its end: the page moves on to what there is to do now.
func _test_ended(tree: SceneTree, page: QuestPage, state: CharacterState) -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var begun: StoryQuestDefinition = catalog.story_quest(JUST_BEGUN)
	var key: String = "quest:%s" % JUST_BEGUN
	page.choose(key)
	var ended := CharacterState.new()
	ended.quests = state.quests.duplicate()
	for step: StoryQuestDefinition.Step in begun.steps:
		_write(ended, _step_key(begun, step))
	_write(ended, StoryQuestLog.key_done(begun))
	page.fill(ended, "", "")
	await tree.process_frame
	_check(page.chosen() == "quest:%s" % UNDER_WAY and page.row(key) == null and not (page.section_tab(QuestPage.CLOSED) as QuestPage.SectionTab).open, "the quest chosen ended: the page is on what is under way, the ended one folded away: " + page.chosen())
	# One that was over when chosen stays chosen.
	page.choose(key)
	page.fill(ended, "", "你现在的任务是杀『宝官』。")
	_check(page.chosen() == key, "what was over when chosen stays")
	page.fill(state, "", "")
	page.choose("quest:%s" % UNDER_WAY)
	await tree.process_frame


## 消息 (or its row) is a visit: the page shut and opened again is on what there is to do.
func _test_log_is_a_visit(tree: SceneTree, page: QuestPage, state: CharacterState) -> void:
	page.show_log()
	page.hide()
	page.show()
	page.fill(state, "", "")
	await tree.process_frame
	_check(page.chosen() == "quest:%s" % UNDER_WAY and not page.log_well.visible, "shut on the log, opened again: on the quest followed: " + page.chosen())


## TEST-ONLY sizes: a name twice the head's width wraps inside it; a road of fifteen marks on a
## narrow page keeps them all inside.
func _test_long(tree: SceneTree, host: Control) -> void:
	var column := VBoxContainer.new()
	column.size = Vector2(420, 300)
	host.add_child(column)
	var head := QuestPage.HeadRow.new()
	head.title.text = "The Seventeenth · Rainbow Terrace Assembly of the Whole Realm"
	var tag := QuestPage.PlaceTag.new()
	tag.words = "Rainbow Terrace"
	head.where = tag
	head.add_child(tag)
	column.add_child(head)
	await tree.process_frame
	await tree.process_frame
	_check(column.get_combined_minimum_size().x <= 420.0 and is_equal_approx(column.size.x, 420.0) and head.title.size.x <= 420.0 and head.title.get_line_count() > 1 and tag.position.y >= head.title.get_rect().end.y and tag.get_rect().end.y <= head.size.y + 0.5, "a long name wraps inside its head, the place under it: head %s, title %s, %d lines" % [head.size, head.title.size, head.title.get_line_count()])
	head.title.text = "短"
	head.update_minimum_size()
	head.queue_sort()
	await tree.process_frame
	await tree.process_frame
	_check(head.title.get_line_count() == 1 and tag.position.x > head.title.get_rect().end.x and is_equal_approx(tag.get_rect().end.x, head.size.x) and tag.position.y < head.title.get_rect().end.y, "a short one on one line, the place aligned right: title %s, tag at %s" % [head.title.size, tag.position])
	column.free()
	var road := QuestPage.RoadLine.new()
	road.entries = 14
	road.current = true
	road.size = Vector2(480, 200)
	host.add_child(road)
	for at: int in 15:
		road.add_child(QuestPage.RoadMark.new())
	road.size = Vector2(480, 200)
	road.place()
	var last := road.get_child(14) as Control
	var first := road.get_child(0) as Control
	_check(first.position.x >= 0.0 and last.get_rect().end.x <= 480.0 and road.step() >= 12.0, "fifteen marks on a narrow road stand inside it: last ends at %s" % last.get_rect().end.x)
	road.free()


## At 720p a second line of menu tabs leaves 320 logical pixels for the book.
## Chapter eight's translated summary used to push both the objective and its map offscreen.
func _test_small_objective(tree: SceneTree, host: Control, page: QuestPage) -> void:
	var state := CharacterState.new()
	var chapter := GameContent.catalog().story_quest(&"main.chapter8")
	_write(state, StoryQuestLog.key_started(chapter))
	var languages := LocalizationService.new()
	var scroll := page.find_child("DetailScroll", true, false) as ScrollContainer
	for code: String in ["zh_CN", "en", "ru"]:
		languages.apply(code)
		host.size = Vector2(SMALL_PAGE.x, 320)
		page.fill(state, "", "")
		await tree.process_frame
		await tree.process_frame
		var next := page.detail.get_node("Next") as Control
		var title := page.detail.get_node("Head/Title") as Label
		_check(title.get_theme_font("font") == GameTheme.text_font() and title.text == TranslationServer.translate(chapter.title), code + " shows the whole quest name in the pixel face")
		var see := next.find_child("SeeOnMap", true, false) as Button
		var summary := page.detail.get_node("Summary") as Label
		_check(see != null and scroll.scroll_vertical == 0 and scroll.get_global_rect().encloses(next.get_global_rect()), "%s first view: the whole objective and map link %s within %s" % [code, next.get_global_rect(), scroll.get_global_rect()])
		_check(summary.position.y >= next.get_rect().end.y and scroll.get_global_rect().end.y <= page.road.global_position.y, code + " keeps the summary below the objective and the road clear")
		var log := page.row(QuestPage.KEY_LOG) as QuestPage.IndexRow
		var width := log.log_caption().get_size().x
		_check(width <= log.size.x - QuestPage.IndexRow.INK_LEFT - QuestPage.IndexRow.INK_RIGHT, "%s log caption fits the solid part of the selected row: %s in %s" % [code, width, log.size.x])
		host.size = OWNER_PAGE
		await tree.process_frame
		await tree.process_frame
		_check(summary.get_rect().end.y <= next.position.y and see == page.detail.find_child("SeeOnMap", true, false), code + " restores the wide page without replacing the map link")
	languages.release()


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append(message)
