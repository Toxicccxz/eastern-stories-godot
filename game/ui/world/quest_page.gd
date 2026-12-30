class_name QuestPage
extends BoxContainer

## 山水行路册. Tabs share one index. The selected page scrolls independently of the
## binding and the marks along the foot of the page. Only recorded steps and the current
## objective can be visited (DECISIONS「山水行路册」). A guide chain stands under 进行中 with what it
## asks for next until it is seen through (DECISIONS「引路指第一件没做的事」).
const Book := preload("res://ui/world/quest_book_art.gd")
const Ink := preload("res://ui/common/new_game_ink.gd")
const CodexBook := preload("res://ui/world/codex_book.gd")

enum Kind { QUEST, CHAIN, TASK, LEFT, DEEDS, LOG }

# TRANSLATORS: the 任务 page before any quest began or story entry was recorded.
const NOTHING_YET: String = "你还没有记下什么江湖见闻。"
# TRANSLATORS: the 任务 page: the heading over where the player's corpse lies and who waits apart (DECISIONS「尸体和走散的同伴」).
const LEFT_BEHIND: String = "留在路上的"
# TRANSLATORS: the 任务 page: the row that opens the log of messages.
const LOG_TITLE: String = "消息记录"
const KEY_TASK: String = "task"
const KEY_LEFT: String = "left"
const KEY_DEEDS: String = "deeds"
const KEY_LOG: String = "log"
const CLOSED: String = "over"
const STORIES: String = "chains"
const ACTIVE: String = "active"
const INDEX_WIDTH: float = 239.0
const ROW_HEIGHT: float = 42.0
const NOTE_SECONDS: float = 0.76
## A row whose name takes two lines (a long language).
const ROW_HEIGHT_TWO: float = 58.0


## One thing the page lists.
class Item:
	extends RefCounted
	var kind: int = Kind.QUEST
	var key: String = ""
	var line: String = ""
	var title: String = ""
	var region: String = ""
	var over: bool = false
	var lapsed: bool = false
	var next: String = ""
	## Where `next` is done (在地图上看, 指路); null when nowhere.
	var target: StoryQuestDefinition.Target
	var view: StoryQuestLog.Shown
	var chain: JournalLog.Shown
	var lines: Array[String] = []

	func section() -> String:
		return ACTIVE if not over else STORIES if kind == Kind.CHAIN else CLOSED


## (Target) -> void: the 地图 page on that place.
var see_on_map: Callable
## (Target) -> void: the world's marker leads there (指路); null takes it back.
var point_the_way: Callable
## Times the player has set a route here. Just browsing a route set earlier doesn't count.
var ways_pointed: int = 0
## The follower apart the marker leads to first (WorldLeftBehind.follower_goal()), set before fill().
var follower_goal: MapAtlas.Goal
var index: VBoxContainer
var detail: VBoxContainer
## The chosen quest's road (null while what is chosen has none).
var road: RoadLine
## The message log's recess: the log stands in it, shown while its row is the one chosen.
var log_well: PanelContainer
var _detail_well: PanelContainer
var _detail_scroll: ScrollContainer
var _index_scroll: ScrollContainer
var _foot: VBoxContainer
var _items: Array[Item] = []
var _rows: Dictionary[String, Button] = {}
var _sections: Dictionary[String, Button] = {}
var _chosen: String = ""
var _left_at: int = -1
var _tabs := HBoxContainer.new()
var _section: String = ACTIVE
var _leaf := VBoxContainer.new()
## The menu's short canvas (DECISIONS「小屏菜单排法」): the page reads compact whatever height its
## leaf happens to have there.
var _short: bool = false
var _inset := MarginContainer.new()
var _turn := PageTurn.new()
var _signature: String = "-"
var _state: CharacterState
var _respect: String = ""
var _group := ButtonGroup.new()
var _opening: Tween
var _quest_count: int = 0
var _journal_count: int = 0
var _destination: String = ""
## Elapsed time by record key, not by button: a live refill can rebuild the index.
var _notes: Dictionary[String, float] = {}
var _circled: String = ""
var _circle_age: float = 0.0


func _draw() -> void:
	Book.binding(self, INDEX_WIDTH, tr("行路帖"))


func _init() -> void:
	name = "QuestPage"
	set_process(false)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 0)
	var well := PanelContainer.new()
	well.name = "IndexWell"
	well.theme_type_variation = &"WellPanel"
	var cloth := StyleBoxEmpty.new()
	cloth.content_margin_left = 6
	cloth.content_margin_right = 20
	cloth.content_margin_top = 58
	cloth.content_margin_bottom = 12
	well.add_theme_stylebox_override("panel", cloth)
	well.custom_minimum_size.x = INDEX_WIDTH
	well.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	add_child(well)
	var column := VBoxContainer.new()
	column.name = "IndexColumn"
	column.add_theme_constant_override("separation", 2)
	well.add_child(column)
	_tabs.name = "Sections"
	_tabs.custom_minimum_size.y = 34
	_tabs.add_theme_constant_override("separation", 4)
	column.add_child(_tabs)
	_index_scroll = ScrollContainer.new()
	_index_scroll.name = "IndexScroll"
	_index_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_index_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_index_scroll.follow_focus = true
	_index_scroll.get_v_scroll_bar().value_changed.connect(_resume_ink)
	_index_scroll.resized.connect(_resume_ink)
	column.add_child(_index_scroll)
	CodexBook.bar(_index_scroll)
	index = VBoxContainer.new()
	index.name = "Index"
	index.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	index.add_theme_constant_override("separation", 0)
	_index_scroll.add_child(index)
	# The log's row stands under the list, in sight however long the list grows.
	_foot = VBoxContainer.new()
	_foot.name = "IndexFoot"
	column.add_child(_foot)
	_detail_well = PanelContainer.new()
	_detail_well.name = "DetailWell"
	_detail_well.theme_type_variation = &"WellPanel"
	_detail_well.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_well.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_well.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(_detail_well)
	_leaf.name = "Leaf"
	_leaf.draw.connect(Book.hills.bind(_leaf))
	_leaf.add_theme_constant_override("separation", 0)
	_detail_well.add_child(_leaf)
	# The chosen thing scrolls inside its own recess (a long checklist in a small window): the
	# index beside it stays where it is.
	_detail_scroll = ScrollContainer.new()
	_detail_scroll.name = "DetailScroll"
	_detail_scroll.resized.connect(_fit_quest)
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail_scroll.follow_focus = true
	_detail_scroll.add_to_group(PadSupport.SCROLL_GROUP)
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_inset.name = "Inset"
	_inset.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_inset.add_theme_constant_override("margin_left", 32)
	_inset.add_theme_constant_override("margin_right", 26)
	_inset.add_theme_constant_override("margin_top", 17)
	_inset.add_theme_constant_override("margin_bottom", 100)
	_leaf.add_child(_inset)
	_inset.add_child(_detail_scroll)
	CodexBook.bar(_detail_scroll)
	_detail_well.add_child(_turn)
	detail = VBoxContainer.new()
	detail.name = "Detail"
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 8)
	_detail_scroll.add_child(detail)
	log_well = PanelContainer.new()
	log_well.name = "LogWell"
	log_well.theme_type_variation = &"WellPanel"
	log_well.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_well.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_well.visible = false
	add_child(log_well)
	var none: Array[Item] = []
	_fill_items(none)
	_rebuild()


func _notification(what: int) -> void:
	# The log is a visit (消息, or its row): the page shut, the next opening is on what there is
	# to do again.
	if what != NOTIFICATION_VISIBILITY_CHANGED:
		return
	if is_visible_in_tree():
		_link_right()
	else:
		_finish_motion()
		_end_notes(true)
		if _chosen == KEY_LOG:
			_chosen = _default_key()
			_rebuild()


## `respect`: how NPCs address the player ($RESPECT in quoted lines); `task_lines` quest.c's
## lines for 朱鸿雪's task ("" for none); `test` a condition -> whether it holds for the player now
## (WorldSessionController.quest_condition_test(): the current steps' checklists; none, no rows).
## `left_behind`: one line for each corpse with things in it and each follower apart
## (WorldLeftBehind.line()).
func fill(state: CharacterState, respect: String, task_lines: String, test: Callable = Callable(), left_behind: Array[String] = []) -> void:
	if state != _state:
		remember(state)
	_respect = respect
	var catalog: ContentCatalog = GameContent.catalog()
	var items: Array[Item] = []
	for line: String in StoryQuestDefinition.LINES:
		if line == StoryQuestDefinition.LINE_ERRAND and not task_lines.is_empty():
			var task := Item.new()
			task.kind = Kind.TASK
			task.key = KEY_TASK
			task.line = line
			task.title = tr(StoryQuestDefinition.LINE_TITLES[line])
			task.lines.assign(task_lines.split("\n"))
			task.next = task.lines[0]
			items.append(task)
		for view: StoryQuestLog.Shown in StoryQuestLog.shown(state, catalog.story_quests(), line, test):
			var item := Item.new()
			item.kind = Kind.QUEST
			item.key = "quest:%s" % view.quest.quest_id
			item.line = line
			item.title = tr(view.quest.title)
			item.region = tr(view.quest.region)
			item.over = view.done or view.lapsed
			item.lapsed = view.lapsed
			item.next = tr(view.objective) if not view.objective.is_empty() else ""
			item.view = view
			if view.current != null and state != null:
				item.target = view.current.target_for(state.marks)
			items.append(item)
	for view: JournalLog.Shown in JournalLog.shown(state, catalog.journal_chains()):
		var item := Item.new()
		item.kind = Kind.CHAIN
		item.key = "chain:%s" % view.chain.chain_id
		item.line = view.chain.line
		item.title = tr(view.chain.title)
		item.region = tr(view.chain.region)
		item.chain = view
		var advice: JournalChainDefinition.Advice = JournalLog.advice_of(state, view.chain) if ObjectiveHints.shown else null
		item.over = not view.chain.guide or JournalLog.finished(state, view.chain)
		if advice != null:
			item.next = tr(advice.text)
			item.target = advice.target
		items.append(item)
	if not left_behind.is_empty():
		var left := Item.new()
		left.kind = Kind.LEFT
		left.key = KEY_LEFT
		left.title = tr(LEFT_BEHIND)
		left.lines = left_behind
		left.next = left_behind[0]
		items.append(left)
	var before: Array[Item] = _items
	var was: Item = _item(_chosen)
	_fill_items(items)
	# Everything the page would write, the tongue it is written in and where its steps lead: the
	# same, nothing to redo (the rows keep the things they were built from).
	var signature: String = _signed()
	if signature == _signature:
		_items = before
	else:
		_signature = signature
		var now: Item = _item(_chosen)
		# What was chosen is gone, or was under way and has ended: back to what there is to do.
		if now == null or (was != null and not was.over and now.over):
			_chosen = _default_key()
		_rebuild()
	if state != null and is_visible_in_tree():
		_note_changes()


## The two logs number their records from one as they append them. Start at the
## loaded player's last record, even when the book itself has never been opened.
func remember(state: CharacterState) -> void:
	_end_notes()
	_state = state
	_quest_count = 0 if state == null else state.quests.size()
	_journal_count = 0 if state == null else state.journal.size()
	_destination = _goal_id()


func _note_changes() -> void:
	if GameContent.catalog().pacing().feel.menu_fade_seconds <= 0.0:
		remember(_state)
		return
	for item: Item in _items:
		if (item.view != null and item.view.latest > _quest_count) or (item.chain != null and item.chain.latest > _journal_count):
			_notes[item.key] = 0.0
			# News in another section: underline its tab, then the entry on first visit.
			if not _rows.has(item.key):
				_notes[item.section()] = 0.0
	_quest_count = _state.quests.size()
	_journal_count = _state.journal.size()
	_note_goal()
	_write(0.0)


## The marker's destination, including a change of instruction in the same place.
## Browsing the list alone never changes it. A separated follower takes precedence.
func _goal_id() -> String:
	if _state == null:
		return ""
	var catalog := GameContent.catalog()
	var goal := MapAtlas.goal(catalog, _state, follower_goal)
	if goal == null or goal == follower_goal:
		return ""
	if goal.waypoint:
		return "way:%s/%s" % [goal.map_id, goal.zone_id]
	var quest := StoryQuestLog.tracked(_state, catalog.story_quests())
	var step := StoryQuestLog.current_step(_state, quest)
	return "quest:%s/%s/%s/%s/%s" % [quest.quest_id, step.step_id, goal.map_id, goal.zone_id, goal.npc_ids]


func _note_goal() -> void:
	var goal := _goal_id()
	if goal == _destination:
		# A waypoint can stay where it was even after this step has moved on.
		if not _circled.is_empty() and goal.begins_with("way:"):
			var waiting := _item(_circled)
			if waiting == null or waiting.target == null or not _way_set(waiting.target):
				_circle(0.0)
				_circled = ""
		return
	_destination = goal
	_circle(0.0)
	_circled = ""
	if goal.is_empty() or not is_visible_in_tree() or GameContent.catalog().pacing().feel.menu_fade_seconds <= 0.0:
		return
	if goal.begins_with("way:"):
		# Several steps can share a place. Prefer the one whose 指路 was pressed.
		for item: Item in _items:
			if item.target != null and _way_set(item.target) and (_circled.is_empty() or item.key == _chosen):
				_circled = item.key
	else:
		_circled = goal.get_slice("/", 0)
	_circle_age = 0.0
	set_process(true)


func _circle(at: float) -> void:
	var entry := row(_circled) as IndexRow
	if entry != null:
		entry.circle = at
		entry.queue_redraw()
	if _circled == _chosen:
		var block := detail.get_node_or_null(^"Next") as NextBlock
		if block != null:
			block.circle = at
			block.queue_redraw()


func _process(delta: float) -> void:
	_write(minf(delta, 0.05))


func _marked_button(key: String) -> BookButton:
	return (row(key) if _rows.has(key) else section_tab(key)) as BookButton


## In a long index even the right section can open below a new record.
## Sleep until a scroll or resize puts its row back in view.
func _resume_ink(_offset: float = 0.0) -> void:
	if is_visible_in_tree() and (not _notes.is_empty() or not _circled.is_empty()):
		set_process(true)


func _in_sight(button: Control) -> bool:
	if button.get_parent() != index or _index_scroll.size.y <= 0.0 or button.size.y <= 0.0:
		return true
	return _index_scroll.get_global_rect().has_point(button.get_global_rect().get_center())


func _write(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var writing := false
	for key: String in _notes.keys():
		var button := _marked_button(key)
		if button == null:
			continue
		if _notes[key] <= MenuMotion.SETTLE_SECONDS and not _in_sight(button):
			_notes[key] = 0.0
			continue
		var age: float = _notes[key] + delta
		button.ink = clampf((age - MenuMotion.SETTLE_SECONDS) / NOTE_SECONDS, 0.0, 1.0)
		button.queue_redraw()
		if button.ink >= 1.0:
			_notes.erase(key)
		else:
			_notes[key] = age
			writing = true
	if _rows.has(_circled) and (_circled == _chosen or _circle_age > MenuMotion.SETTLE_SECONDS or _in_sight(row(_circled))):
		_circle_age += delta
		var at := clampf((_circle_age - MenuMotion.SETTLE_SECONDS) / NOTE_SECONDS, 0.0, 1.0)
		_circle(at)
		if at >= 1.0:
			_circled = ""
		else:
			writing = true
	set_process(writing)


## Passing through the page at pad repeat speed hasn't shown any ink yet.
## Keep those strokes and entries in unvisited sections, but finish visible ink.
## Loading a character or turning motion off drops even the waiting ones.
func _end_notes(keep_waiting: bool = false) -> void:
	set_process(false)
	for key: String in _notes.keys():
		if keep_waiting and _notes[key] <= MenuMotion.SETTLE_SECONDS:
			_notes[key] = 0.0
			continue
		var button := _marked_button(key)
		if button != null:
			button.ink = 0.0
			button.queue_redraw()
		_notes.erase(key)
	if not _circled.is_empty() and (not keep_waiting or _circle_age > MenuMotion.SETTLE_SECONDS):
		_circle(0.0)
		_circled = ""
	_circle_age = 0.0


## What the page opens on: the quest the HUD follows, else the first thing under way, else the
## first thing there is ("" with nothing recorded).
func _default_key() -> String:
	var tracked: StoryQuestDefinition = StoryQuestLog.tracked(_state, GameContent.catalog().story_quests()) if _state != null else null
	if tracked != null and _item("quest:%s" % tracked.quest_id) != null:
		return "quest:%s" % tracked.quest_id
	var first: String = ""
	for item: Item in _items:
		if item.kind in [Kind.LOG, Kind.DEEDS]:
			continue
		if not item.over:
			return item.key
		if first.is_empty():
			first = item.key
	return first


func _signed() -> String:
	var parts: Array[String] = [TranslationServer.get_locale()]
	parts.append_array(_read_out())
	for item: Item in _items:
		if item.target != null:
			parts.append("%s>%s/%s/%s" % [item.key, item.target.map_id, item.target.zone_id, item.target.npc_ids])
	if _state != null:
		parts.append("%s/%s" % [_state.waypoint_map, _state.waypoint_zone])
	return "\n".join(parts)


## The list, the log's row always its last.
func _fill_items(items: Array[Item]) -> void:
	if _state != null and not _state.deeds.is_empty():
		var history := Item.new()
		history.kind = Kind.DEEDS
		history.key = KEY_DEEDS
		history.title = tr("江湖履历")
		var catalog: ContentCatalog = GameContent.catalog()
		for deed: DeedLog.Deed in _state.deeds:
			var zone: ZoneDefinition = catalog.zone(deed.where)
			var names: Array[String] = []
			for id: StringName in deed.seen_by:
				var npc: NpcDefinition = catalog.npc(id)
				if npc != null and not names.has(tr(npc.display_name)):
					names.append(tr(npc.display_name))
			history.lines.append(DeedLog.told_line(deed, "" if zone == null else tr(zone.display_name), names))
		items.append(history)
	var log := Item.new()
	log.kind = Kind.LOG
	log.key = KEY_LOG
	log.title = tr(LOG_TITLE)
	items.append(log)
	_items = items


## 朱鸿雪's task as the page holds it ("" for none).
func task_lines() -> String:
	var task: Item = _item(KEY_TASK)
	return "" if task == null else "\n".join(task.lines)


## quest.c's time left moved on: the task's lines change where they stand, nothing else is redone.
func set_task_lines(text: String) -> void:
	var task: Item = _item(KEY_TASK)
	if task == null or text.is_empty() or text == "\n".join(task.lines):
		return
	task.lines.assign(text.split("\n"))
	task.next = task.lines[0]
	_signature = "-"
	if _rows.has(KEY_TASK):
		_rows[KEY_TASK].tooltip_text = _tip(task)
		_rows[KEY_TASK].queue_redraw()
	if _chosen == KEY_TASK:
		_show(task)


## Opening from the world: the rows come in one after the other and the road is drawn.
## Returning from the map or another tab keeps even the last row and mark in sight.
func play_open() -> void:
	_finish_motion()
	if not is_visible_in_tree() or MenuMotion.switching(self):
		return
	_turn.play(true)
	_opening = create_tween().set_parallel()
	var at: int = 0
	for part: Node in index.get_children() + _foot.get_children():
		var control := part as Control
		control.modulate.a = 0.0
		_opening.tween_property(control, "modulate:a", 1.0, 0.12).set_delay(0.025 * float(mini(at, 12)))
		at += 1
	if road != null:
		road.struck = 0.0
		_opening.tween_property(road, "struck", 1.0, 0.28).set_delay(0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func finish_opening() -> void:
	if _opening != null:
		_finish_motion()


func _finish_motion() -> void:
	_turn.finish()
	if _opening == null:
		return
	_opening.kill()
	_opening = null
	for part: Node in index.get_children() + _foot.get_children():
		(part as Control).modulate.a = 1.0
	if road != null:
		road.struck = 1.0


## Everything the page holds, read out one line after another whatever is chosen (tests): what
## was left on the road, then 主线 / 势力 / 地区 / 差事 in turn, each with its quests (name and
## place, what it is about, what to do next, its checklist, what was recorded) and its story
## chains; a column with nothing is left out; with nothing at all, NOTHING_YET.
func shown_text() -> String:
	var lines: Array[String] = _read_out()
	return tr(NOTHING_YET) if lines.is_empty() else "\n".join(lines)


func _read_out() -> Array[String]:
	var lines: Array[String] = []
	var left: Item = _item(KEY_LEFT)
	if left != null:
		lines.append(left.title)
		lines.append_array(left.lines)
	var catalog: ContentCatalog = GameContent.catalog()
	for line: String in StoryQuestDefinition.LINES:
		var part: Array[String] = []
		for item: Item in _items:
			if item.line != line:
				continue
			match item.kind:
				Kind.TASK:
					part.append_array(item.lines)
				Kind.QUEST:
					part.append(_title_line(item))
					part.append(tr(item.view.quest.summary))
					if not item.next.is_empty():
						part.append(_next_line(item))
					for checked: StoryQuestLog.Checked in item.view.checklist:
						part.append(checklist_text(checked))
					for entry: String in item.view.entries:
						part.append("· " + tr(entry))
		for item: Item in _items:
			if item.kind != Kind.CHAIN or item.line != line:
				continue
			part.append(_title_line(item))
			if not item.next.is_empty():
				part.append(_next_line(item))
			for entry: JournalEntryDefinition in item.chain.entries:
				part.append("· " + tr(entry.text))
				part.append_array(_quotes(entry, catalog))
		if not part.is_empty():
			lines.append(tr(StoryQuestDefinition.LINE_TITLES[line]))
			lines.append_array(part)
	var history: Item = _item(KEY_DEEDS)
	if history != null:
		lines.append(history.title)
		lines.append_array(history.lines)
	for at: int in lines.size():
		lines[at] = ShownText.of(lines[at])
	return lines


## A thing's name with where it happens and how it ended, on one line (its row's hint).
func _title_line(item: Item) -> String:
	var named: Dictionary = {"title": item.title, "region": item.region}
	if item.kind == Kind.QUEST and item.view.done:
		# TRANSLATORS: a quest on the 任务 page once done: {title} its name, {region} where it happened.
		return tr("{title} · {region} · 已完成").format(named)
	if item.kind == Kind.QUEST and item.lapsed:
		# TRANSLATORS: a quest on the 任务 page cut short before its end (the player left the family whose line it was): {title} its name, {region} where it happened.
		return tr("{title} · {region} · 已中止").format(named)
	if item.region.is_empty():
		return item.title
	# TRANSLATORS: a quest on the 任务 page: {title} its name, {region} where it happens.
	return tr("{title} · {region}").format(named)


func _next_line(item: Item) -> String:
	# TRANSLATORS: under a quest on the 任务 page: {next} what to do now.
	return tr("下一步：{next}").format({"next": item.next})


## What was said under a story entry, as the ask showed it.
func _quotes(entry: JournalEntryDefinition, catalog: ContentCatalog) -> Array[String]:
	var quotes: Array[String] = []
	var npc: NpcDefinition = catalog.npc(entry.quote_npc) if not entry.quote_npc.is_empty() else null
	for line: String in JournalLog.quote_lines(entry, npc, _respect):
		# TRANSLATORS: a line an NPC said, quoted under a 任务 page entry (as the ask wrote it).
		quotes.append("    " + tr("{npc}说道：{line}").format({"npc": tr(npc.display_name), "line": line}))
	return quotes


## A row's hint: the whole of what the row may have cut short.
func _tip(item: Item) -> String:
	if item.kind == Kind.LOG:
		return item.title
	var tip: String = _title_line(item)
	if item.kind in [Kind.QUEST, Kind.CHAIN] and not item.next.is_empty():
		tip += "\n" + _next_line(item)
	elif not item.next.is_empty():
		tip += "\n" + item.next
	return ShownText.of(tip)


## A checklist row as the page writes it (DECISIONS「任务清单」): ticked ✓ or not ✗ as the 拜师
## page's conditions are, a count with how many of how many, what is missing after a dash; a note
## with a dot.
static func checklist_text(checked: StoryQuestLog.Checked) -> String:
	var label: String = TranslationServer.translate(checked.row.label)
	if checked.row.counts:
		# TRANSLATORS: a quest checklist row that counts: {label} what is counted, {have} how many there are, {want} how many are wanted.
		label = TranslationServer.translate("{label}：{have}／{want}").format({"label": label, "have": checked.have, "want": checked.want})
	match checked.tick:
		StoryQuestLog.Checked.Tick.DONE:
			# TRANSLATORS: a quest checklist row that holds: {row} the row.
			return TranslationServer.translate("  {row} ✓").format({"row": label})
		StoryQuestLog.Checked.Tick.LACKING:
			if not checked.row.missing.is_empty():
				# TRANSLATORS: a quest checklist row that does not hold: {row} the row, {missing} what is missing.
				return TranslationServer.translate("  {row} ✗——{missing}").format({"row": label, "missing": TranslationServer.translate(checked.row.missing)})
			# TRANSLATORS: a quest checklist row that does not hold: {row} the row.
			return TranslationServer.translate("  {row} ✗").format({"row": label})
	# TRANSLATORS: a quest checklist note (no tick): {row} the note.
	return TranslationServer.translate("  · {row}").format({"row": label})


## A card on a page of cards (声望): a recess with its rows.
static func card(parent: Node) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "Card"
	card.theme_type_variation = &"WellPanel"
	parent.add_child(card)
	var rows := VBoxContainer.new()
	rows.name = "Rows"
	rows.add_theme_constant_override("separation", 4)
	card.add_child(rows)
	return card


## The key of the thing shown on the right ("" with nothing recorded): "quest:<id>",
## "chain:<id>", KEY_TASK, KEY_LEFT, KEY_LOG.
func chosen() -> String:
	return _chosen


## Open the section containing this entry and show it on the right.
func choose(key: String) -> void:
	if _item(key) == null:
		return
	if not _rows.has(key):
		_chosen = key
		_rebuild()
		_turn.play()
	else:
		_choose(key)
		_chosen_in_sight()


## The message log on the right (消息).
func show_log() -> void:
	choose(KEY_LOG)


## The index's row for that thing; null in another section.
func row(key: String) -> Button:
	return _rows.get(key)


## Empty sections do not have a tab.
func section_tab(key: String) -> Button:
	return _sections.get(key)


## Where keys and pad start: the row of what is chosen.
func focus_target() -> Control:
	if _rows.has(_chosen):
		return _rows[_chosen]
	return _rows.get(KEY_LOG)


func _item(key: String) -> Item:
	for item: Item in _items:
		if item.key == key:
			return item
	return null


func _rebuild() -> void:
	var focused: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var had_focus: bool = focused != null and is_ancestor_of(focused)
	var held_tab: String = (focused as SectionTab).key if had_focus and focused is SectionTab else ""
	_build_index()
	_show(_item(_chosen))
	_write(0.0)
	queue_redraw()
	_link_right()
	_chosen_in_sight()
	if had_focus:
		var target: Control = _sections[held_tab] if _sections.has(held_tab) else focus_target()
		if target != null:
			_give_focus.call_deferred(target)


## A frame on (the list is laid out by then): the chosen row scrolled into sight.
func _chosen_in_sight() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	var chosen: Control = _rows.get(_chosen)
	if chosen != null and is_instance_valid(chosen) and chosen.get_parent() == index and is_inside_tree():
		_index_scroll.ensure_control_visible(chosen)


## Deferred: the row may have been rebuilt away in between.
func _give_focus(target: Control) -> void:
	if is_instance_valid(target) and target.is_inside_tree() and target.is_visible_in_tree():
		target.grab_focus()


# --- the index ---


func _build_index() -> void:
	for list: Node in [index, _foot, _tabs]:
		for child: Node in list.get_children():
			list.remove_child(child)
			child.queue_free()
	_rows.clear()
	_sections.clear()
	var groups: Dictionary[String, Array] = {ACTIVE: [], CLOSED: [], STORIES: []}
	for item: Item in _items:
		if item.kind == Kind.LOG:
			_add_row(item, _foot)
			continue
		var group: String = item.section()
		groups[group].append(item)
		if item.key == _chosen:
			_section = group
	if groups[_section].is_empty():
		for key: String in groups:
			if not groups[key].is_empty():
				_section = key
				break
	for key: String in groups:
		var count: int = groups[key].size()
		if count == 0:
			continue
		var tab := SectionTab.new()
		tab.key = key
		tab.name = "Section" + key.capitalize()
		tab.open = key == _section
		tab.words = tr("进行中")
		tab.caption = tr("进行中", "journal tab")
		if key == CLOSED:
			tab.words = tr("已结 {count} 卷").format({"count": count})
			tab.caption = tr("已结") + " " + str(count)
		elif key == STORIES:
			tab.words = tr("见闻 {count} 则").format({"count": count})
			tab.caption = tr("见闻") + " " + str(count)
		tab.tooltip_text = tab.words
		# Give longer translated captions their share; keep the number in the tooltip
		# when it would crowd out the label.
		var wide := GameTheme.text_font().get_string_size(tab.caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		tab.size_flags_stretch_ratio = maxf(54, wide)
		tab.pressed.connect(choose.bind(groups[key][0].key))
		tab.focus_exited.connect(_focus_left)
		_tabs.add_child(tab)
		_sections[key] = tab
	for item: Item in groups[_section]:
		_add_row(item)
	for key: String in _rows:
		_rows[key].set_pressed_no_signal(key == _chosen)
	_index_scroll.scroll_vertical = 0


func _add_row(item: Item, into: Node = index) -> void:
	var row := IndexRow.new()
	row.name = "Row"
	row.item = item
	row.button_group = _group
	row.custom_minimum_size.y = ROW_HEIGHT
	row.tooltip_text = _tip(item)
	row.focus_entered.connect(_focused.bind(item.key))
	row.focus_exited.connect(_focus_left)
	row.pressed.connect(_choose.bind(item.key))
	into.add_child(row)
	_rows[item.key] = row


## Focus moving from one row of the index to the next chooses it; focus arriving from outside
## the index (the page opening, coming back from the right) goes to the row already chosen
## instead of choosing the one it happened to land on.
func _focused(key: String) -> void:
	var from_index: bool = _left_at == Engine.get_process_frames()
	if not from_index and key != _chosen and _rows.has(_chosen):
		_focus_chosen.call_deferred()
		return
	_choose(key)


## Deferred: a click chooses its row in between, and the focus then stays there. A row held
## down by the mouse keeps the focus too: it is chosen when the button comes up (sending the
## focus away now would drop the press).
func _focus_chosen() -> void:
	var held := get_viewport().gui_get_focus_owner() as IndexRow if is_inside_tree() else null
	if held != null and not held.button_pressed and held.get_draw_mode() == BaseButton.DRAW_PRESSED:
		return
	var row: Control = _rows.get(_chosen)
	if row != null and row.is_visible_in_tree() and not row.has_focus():
		row.grab_focus()


func _focus_left() -> void:
	_left_at = Engine.get_process_frames()


func _choose(key: String) -> void:
	if key == _chosen:
		return
	_chosen = key
	for other: String in _rows:
		_rows[other].set_pressed_no_signal(other == key)
	_show(_item(key))
	_turn.play()
	_link_right()


## Right from the index goes to the chosen thing's first stop, in sight or scrolled out of it
## (the engine's own search passes over what a scroll hides): 在地图上看, else the mark of the
## step the road shows (its first would turn the sentence back). Left from the chosen thing
## comes back to its row; the road's marks go up to 在地图上看 and stop at their other ends
## (DECISIONS「手柄焦点区」).
func _link_right() -> void:
	var shown: bool = _detail_well.visible
	var see: Control = detail.find_child("SeeOnMap", true, false) as Control if shown else null
	var way: Control = detail.find_child("PointTheWay", true, false) as Control if shown else null
	var marks: Array[Node] = []
	var mark: Control = null
	if road != null and shown:
		marks = road.find_children("Mark*", "", false, false)
		mark = road.get_node_or_null("Mark%d" % maxi(road.chosen, 0)) as Control
	var first: Control = see if see != null else mark if mark != null else FocusNav.first_focusable(detail) if shown else null
	for stop: Button in _rows.values():
		stop.focus_neighbor_right = stop.get_path_to(first if first != null else stop)
		if _sections.has(_section):
			stop.focus_neighbor_left = stop.get_path_to(_sections[_section])
	var tabs: Array[Button] = _sections.values()
	for i: int in tabs.size():
		var tab: Button = tabs[i]
		FocusNav.stop(tab, SIDE_TOP)
		tab.focus_neighbor_left = tab.get_path_to(tabs[maxi(0, i - 1)])
		tab.focus_neighbor_right = tab.get_path_to(tabs[mini(tabs.size() - 1, i + 1)])
		tab.focus_neighbor_bottom = tab.get_path_to(focus_target())
	if index.get_child_count() > 0:
		FocusNav.stop(index.get_child(0) as Control, SIDE_TOP)
	var row: Control = focus_target()
	if see != null:
		see.focus_neighbor_left = see.get_path_to(row) if row != null else NodePath()
		see.focus_neighbor_bottom = see.get_path_to(mark if mark != null else see)
		FocusNav.stop(see, SIDE_TOP)
		FocusNav.stop(see, SIDE_RIGHT)
	if see != null and way != null:
		see.focus_neighbor_right = see.get_path_to(way)
		way.focus_neighbor_left = way.get_path_to(see)
		way.focus_neighbor_bottom = way.get_path_to(mark if mark != null else way)
		FocusNav.stop(way, SIDE_TOP)
		FocusNav.stop(way, SIDE_RIGHT)
	for node: Node in marks:
		var stop := node as Control
		stop.focus_neighbor_top = stop.get_path_to(see if see != null else stop)
		FocusNav.stop(stop, SIDE_BOTTOM)
	if not marks.is_empty():
		var start := marks[0] as Control
		start.focus_neighbor_left = start.get_path_to(row) if row != null else NodePath()
		FocusNav.stop(marks[-1] as Control, SIDE_RIGHT)


# --- the chosen thing ---


func _show(item: Item) -> void:
	_finish_motion()
	if road != null:
		_leaf.remove_child(road)
		road.queue_free()
	for child: Node in detail.get_children():
		detail.remove_child(child)
		child.queue_free()
	road = null
	_detail_scroll.scroll_vertical = 0
	var log: bool = item != null and item.kind == Kind.LOG
	log_well.visible = log
	_detail_well.visible = not log
	_inset.add_theme_constant_override("margin_bottom", 0 if item != null and item.kind == Kind.QUEST else 100)
	if log:
		return
	if item == null:
		var nothing := _label(detail, tr(NOTHING_YET), Book.TEA)
		nothing.name = "Nothing"
		return
	_head(detail, item)
	match item.kind:
		Kind.QUEST:
			_label(detail, tr(item.view.quest.summary), Book.TEA).name = "Summary"
			if item.view.current != null:
				_next_block(detail, item)
				_fit_quest()
			_checklist(detail, item.view)
			_road(detail, item)
		Kind.CHAIN:
			if not item.next.is_empty():
				_next_block(detail, item)
				_fit_quest()
			var catalog: ContentCatalog = GameContent.catalog()
			for entry: JournalEntryDefinition in item.chain.entries:
				_label(detail, "· " + tr(entry.text), Book.DARK).name = "Entry"
				for quote: String in _quotes(entry, catalog):
					_label(detail, quote, Book.TEA).name = "Quote"
		_:
			for line: String in item.lines:
				_label(detail, line, Book.DARK).name = "Line"


## The menu's short canvas: see _fit_quest().
func set_compact(on: bool) -> void:
	if on == _short:
		return
	_short = on
	_fit_quest()


## With little height above the road, put the objective and its map link before
## the summary. Reorder the same controls so resizing preserves focus and scroll.
func _fit_quest() -> void:
	var next := detail.get_node_or_null("Next") as NextBlock
	if next == null:
		return
	var compact := _short or _leaf.size.y < 400
	var head := detail.get_node("Head") as HeadRow
	var wide := GameTheme.text_font().get_string_size(head.title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, GameTheme.PIXEL_SIZE).x
	var room := _detail_scroll.size.x - head.seal.get_combined_minimum_size().x - HeadRow.GAP
	head.title.add_theme_font_size_override("font_size", GameTheme.BODY_SIZE if compact and wide > room else GameTheme.PIXEL_SIZE)
	head.update_minimum_size()
	detail.move_child(next, 1 if compact or not detail.has_node(^"Summary") else 2)


func _head(parent: Node, item: Item) -> void:
	var head := HeadRow.new()
	head.name = "Head"
	parent.add_child(head)
	head.title.text = item.title
	var seal := TitleSeal.new()
	seal.name = "EndSeal" if item.over else "LineSeal"
	seal.words = tr(StoryQuestDefinition.LINE_TITLES[item.line]) if not item.line.is_empty() else tr("任务")
	if item.kind == Kind.CHAIN and item.over:
		seal.words = tr("见闻")
	elif item.over:
		seal.words = tr("中止") if item.lapsed else tr("已结")
	head.seal = seal
	head.add_child(seal)
	if not item.region.is_empty():
		var place := PlaceTag.new()
		place.name = "Region"
		place.words = item.region
		place.tooltip_text = item.region
		head.where = place
		head.add_child(place)


func _next_block(parent: Node, item: Item) -> void:
	var target: StoryQuestDefinition.Target = item.target
	var block := NextBlock.new()
	block.name = "Next"
	parent.add_child(block)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	block.add_child(words)
	# The two keys go under the heading where both do not fit beside it.
	var row := HFlowContainer.new()
	row.name = "NextRow"
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 4)
	words.add_child(row)
	var small := _label(row, "◇ " + tr("下一步"), Book.CIN)
	block.heading = small
	small.name = "NextHeading"
	small.autowrap_mode = TextServer.AUTOWRAP_OFF
	small.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	small.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label(words, item.next, Book.DARK).name = "Objective"
	var suits: int = 0 if target == null or _state == null else MapAtlas.beyond(GameContent.catalog(), _state, target.map_id)
	if suits > 0:
		_label(words, tr("适合经验 {exp} 上下").format({"exp": suits}), Book.CIN).name = "Danger"
	if target != null and see_on_map.is_valid() and GameContent.catalog().pacing().map_page:
		var button := MapButton.new()
		button.name = "SeeOnMap"
		button.caption = tr("在地图上看")
		button.tooltip_text = button.caption
		button.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
		button.custom_minimum_size = button.caption_size()
		# B on the 地图 comes back here (owner, DECISIONS「手柄焦点区」).
		button.set_meta(GameMenu.COMES_BACK, true)
		button.pressed.connect(func() -> void: see_on_map.call(target))
		row.add_child(button)
	if target != null and point_the_way.is_valid() and _state != null and GameContent.catalog().pacing().map_page:
		_way_button(row, target)


## 指路 beside what to do next (DECISIONS「任务页的指路」): the marker in the world leads there first,
## until the player arrives or takes it back here. Where the marker leads already by the quest it
## follows, there is nothing to ask for.
func _way_button(row: Node, target: StoryQuestDefinition.Target) -> void:
	if not _way_set(target) and _marker_leads_to(target):
		return
	var button := MapButton.new()
	button.name = "PointTheWay"
	button.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	var caption: Callable = func() -> void:
		# TRANSLATORS: the 任务 page beside 下一步: the marker in the world leads to where it is done.
		button.caption = tr("取消指路") if _way_set(target) else tr("指路")
		button.tooltip_text = button.caption
		button.custom_minimum_size = button.caption_size()
		button.queue_redraw()
	caption.call()
	button.pressed.connect(func() -> void:
		point_the_way.call(null if _way_set(target) else target)
		if _way_set(target):
			ways_pointed += 1
		caption.call()
		# The button already reflects the waypoint. Preserve it and the map link
		# for the pad's return focus when the rest of this page hasn't changed.
		_signature = _signed()
		_note_goal())
	row.add_child(button)


## 指路 on the selected page has become 取消指路.
func chosen_way_set() -> bool:
	var item: Item = _item(_chosen)
	return _state != null and item != null and item.target != null and _way_set(item.target)


func _way_set(target: StoryQuestDefinition.Target) -> bool:
	return _state.waypoint_map == target.map_id and _state.waypoint_zone == target.zone_id


func _marker_leads_to(target: StoryQuestDefinition.Target) -> bool:
	var goal: MapAtlas.Goal = MapAtlas.goal(GameContent.catalog(), _state, follower_goal)
	return goal != null and goal.map_id == target.map_id and goal.zone_id == target.zone_id


func _checklist(parent: Node, view: StoryQuestLog.Shown) -> void:
	if view.checklist.is_empty():
		return
	var grid := GridContainer.new()
	grid.name = "Checklist"
	grid.columns = 2 if view.checklist.size() > 2 else 1
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 2)
	parent.add_child(grid)
	for checked: StoryQuestLog.Checked in view.checklist:
		var row := _label(grid, checklist_text(checked).strip_edges(), Book.BROWN if checked.tick == StoryQuestLog.Checked.Tick.DONE else Book.TEA)
		row.name = "Check"
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL


## The road walked, as a picture: ink hills, the road through them with a mark for each step
## recorded, and over it the sentence of the mark under the keys.
func _road(parent: Node, item: Item) -> void:
	var line := RoadLine.new()
	line.name = "Road"
	line.glyph = item.region.left(1).to_upper()
	line.entries = item.view.entries.size()
	line.current = item.view.current != null
	line.ended = 2 if item.lapsed else 1 if item.view.done else 0
	_leaf.add_child(line)
	road = line
	var box := NextBlock.new()
	box.name = "Sentence"
	box.past = true
	parent.add_child(box)
	line.box = box
	var column := VBoxContainer.new()
	box.add_child(column)
	var count := _label(column, "", Book.BROWN)
	var sentence := _label(column, "", Book.DARK)
	sentence.name = "Text"
	var show_mark: Callable = func(at: int, reveal: bool = true) -> void:
		line.chosen = at
		count.text = "◆ " + tr("足迹") + "   %02d / %02d" % [at + 1, line.marks()]
		sentence.text = ShownText.of(item.next if at >= line.entries else tr(item.view.entries[at]))
		line.queue_redraw()
		box.visible = true
		if reveal and is_inside_tree():
			_reveal_sentence.call_deferred(box)
	var marks: int = line.entries + (1 if line.current else 0)
	for at: int in marks:
		var mark := RoadMark.new()
		mark.name = "Mark%d" % at
		mark.focus_entered.connect(show_mark.bind(at))
		mark.mouse_entered.connect(show_mark.bind(at))
		line.add_child(mark)
	if item.view.entries.is_empty():
		box.visible = false
	else:
		# Start at the last step recorded without scrolling away from the heading.
		show_mark.call(line.entries - 1, false)


func _reveal_sentence(box: Control) -> void:
	if not is_instance_valid(box) or not box.is_inside_tree():
		return
	await get_tree().process_frame
	if is_instance_valid(box) and box.is_inside_tree():
		_detail_scroll.ensure_control_visible(box)


func _label(parent: Node, text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = ShownText.of(text)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if color.a > 0.0:
		label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


class PageTurn:
	extends Control
	var progress: float = 1.0
	var tween: Tween
	var opening: bool = false

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		clip_contents = true

	func finish() -> void:
		if tween != null:
			tween.kill()
			tween = null
			_move(1.0)

	## Only the opening covers the leaf. While browsing, the writing and the road
	## stand still and only the outer edge of the last sheet catches the light.
	func play(full: bool = false) -> void:
		if not is_visible_in_tree() or (not full and GameContent.catalog().pacing().feel.menu_fade_seconds <= 0.0):
			return
		opening = full
		tween = create_tween()
		if opening:
			tween.tween_method(_move, 0.0, 1.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			tween.tween_interval(MenuMotion.SETTLE_SECONDS)
			tween.tween_method(_move, 0.0, 1.0, 0.13)

	func _move(value: float) -> void:
		progress = value
		queue_redraw()

	func _draw() -> void:
		if progress >= 1.0:
			return
		if not opening:
			var edge := size.x - 17.0 * (1.0 - progress)
			var light := sin(progress * PI)
			Ink.grad(self, Rect2(edge - 9, 1, 9, size.y - 1), Color("fff6dc00"), Color("fff6dc", 0.8 * light))
			Ink.grad(self, Rect2(edge, 1, 8, size.y - 1), Color("825622", 0.3 * light), Color("82562200"))
			return
		var x := size.x * progress
		draw_rect(Rect2(x, 1, size.x - x, size.y - 1), Color("f5e4c3"))
		Ink.grad(self, Rect2(x - 35, 0, 35, size.y), Color("fdf3d000"), Color("f7edce"))
		Ink.grad(self, Rect2(x, 0, 17, size.y), Color("82562270"), Color("bba07400"))


class BookButton:
	extends Button
	var ink: float = 0.0

	func underline(left: float, right: float, tint: Color) -> void:
		if ink > 0.0 and ink < 1.0:
			Brush.line(get_canvas_item(), Vector2(left, size.y - 4), size.x - left - right, Color(tint, Book.fade(ink)), minf(ink * 2.4, 1.0), 23)

	func _init() -> void:
		set_meta(TitleMenuFx.NO_ARROW, true)
		theme_type_variation = &"RowButton"
		for state: String in ["normal", "pressed", "hover_pressed", "hover", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())

		set_meta(&"brush_words", "")

	## The stroke of a line of the list or of a key, under what it draws itself.
	func brush(role: BrushLook.Role, words: String, paper: bool = false) -> void:
		set_meta(&"brush_words", words)
		var held: bool = role < BrushLook.Role.ROW and get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]
		var state: String = "pressed" if held or (button_pressed and toggle_mode) else ("hover" if is_hovered() else "normal")
		(BrushLook.of(role, paper)[state] as BrushBox).paint(get_canvas_item(), Rect2(Vector2(2, 2), size - Vector2(6, 4)), self, null, Vector2(8, size.x - 24))


class IndexRow:
	extends BookButton
	## Keep the caption within the solid ink, clear of the frayed ends.
	const INK_LEFT := 10
	const INK_RIGHT := 22
	const ICON_SPACE := 32
	var item: Item
	var circle: float = 0.0

	func _init() -> void:
		super()
		toggle_mode = true
		# Its height goes with its name's lines (the menu's layout resets other minimums).
		set_meta(ResponsivePanelLayout.OWN_MINIMUM, true)

	## A name longer than the row is wide takes a second line (a taller row); what two lines
	## cannot hold is cut short, whole in the row's hint.
	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED and item != null and item.kind != Kind.LOG and size.x > 0.0:
			var high: float = ROW_HEIGHT_TWO if _caption().get_line_count() > 1 else ROW_HEIGHT
			if not is_equal_approx(custom_minimum_size.y, high):
				custom_minimum_size.y = high

	func _shown_title() -> String:
		return item.title.get_slice(" · ", 1) if " · " in item.title else item.title

	func _caption() -> TextParagraph:
		var text := TextParagraph.new()
		text.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		text.add_string(_shown_title(), GameTheme.text_font(), GameTheme.BODY_SIZE)
		text.width = maxf(1.0, size.x - 40 - INK_RIGHT)
		text.max_lines_visible = 2
		text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		return text

	func _draw() -> void:
		brush(BrushLook.Role.ROW, item.title)
		var tint := Book.BROWN if button_pressed else Book.PALE
		var pt := Vector2(24, size.y * 0.5)
		var accent := Book.CIN if button_pressed else Book.GOLD
		if item.kind == Kind.LOG:
			var caption := log_caption()
			var spare := size.x - INK_LEFT - INK_RIGHT - caption.get_size().x
			var x := INK_LEFT + spare * 0.5
			if spare >= ICON_SPACE:
				x = roundf(x - ICON_SPACE * 0.5)
				for i: int in 2:
					draw_rect(Rect2(x + 5 * i, pt.y - 6 - 4 * i, 19, 15), accent, false, 1)
					draw_rect(Rect2(x + 9, pt.y - 6 + 4 * i, 11, 1), accent)
				x += ICON_SPACE
			caption.draw(get_canvas_item(), Vector2(x, (size.y - caption.get_size().y) * 0.5).round(), tint)
			return
		underline(40, INK_RIGHT, accent)
		var tick := ink > 0.0 and ink < 1.0 and item.view != null and item.view.done
		var opacity := 1.0 - Book.fade(ink) * smoothstep(0, 0.12, ink) if tick else 1.0
		Ink.diamond(self, pt, 6, Color(accent, opacity))
		Ink.diamond(self, pt, 3, Color(Book.PALE if button_pressed else Book.BROWN, opacity))
		if tick:
			Book.tick(self, pt, ink, accent)
		Book.circle(self, pt, Vector2(12, 11), circle, Book.CIN if button_pressed else Color("ff855e"))
		var caption := _caption()
		if caption.get_line_count() > 1:
			caption.draw(get_canvas_item(), Vector2(40, (size.y - caption.get_size().y) * 0.5).round(), tint)
			return
		Book.words(self, _shown_title(), Rect2(40, 0, size.x - 40 - INK_RIGHT, size.y), tint, 0, HORIZONTAL_ALIGNMENT_LEFT)

	## The log is a command. Give up its icon before reducing the type.
	func log_caption() -> TextLine:
		var room := size.x - INK_LEFT - INK_RIGHT
		var text := TextLine.new()
		text.add_string(item.title, GameTheme.text_font(), HudArt.Book.fitted(item.title, room, GameTheme.BODY_SIZE))
		return text


class SectionTab:
	extends BookButton
	var key: String
	var words: String
	var caption: String
	var open: bool

	func _init() -> void:
		super()
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func _draw() -> void:
		brush(BrushLook.Role.ROW, caption)
		var shown := caption
		if key != ACTIVE and GameTheme.text_font().get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x > size.x:
			shown = caption.rsplit(" ", true, 1)[0]
		Book.words(self, shown, Rect2(Vector2.ZERO, size), Book.GOLD if open else Color("d0c6aa"))
		if open:
			Brush.line(get_canvas_item(), Vector2(8, size.y - 5), size.x - 16, UiPalette.STROKE_PAPER, 1.0, Brush.seed_of(caption))
		else:
			underline(5, 5, Color("ffac69"))


class MapButton:
	extends BookButton
	var caption: String

	func caption_size() -> Vector2:
		var wide := GameTheme.text_font().get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		return Vector2(minf(wide + 52, 246), 36)

	func _draw() -> void:
		brush(BrushLook.Role.MAIN, caption, true)
		Book.pin(self, Vector2(18, size.y * 0.5), Book.PALE)
		Book.words(self, caption, Rect2(30, 0, size.x - 48, size.y), Book.PALE)


class HeadRow:
	extends Container
	const GAP: float = 12.0
	const LEAST: float = 160.0
	var title: Label
	var where: Control
	var seal: Control

	func _init() -> void:
		title = Label.new()
		title.name = "Title"
		title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		title.add_theme_font_override("font", GameTheme.text_font())
		title.add_theme_font_size_override("font_size", GameTheme.PIXEL_SIZE)
		title.add_theme_color_override("font_color", Book.DARK)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(title)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			update_minimum_size()
		elif what == NOTIFICATION_SORT_CHILDREN:
			_arrange(true)

	func _get_minimum_size() -> Vector2:
		return Vector2(LEAST, _arrange(false))

	## How tall the head stands in the width it has; `place` puts its parts there.
	func _arrange(place: bool) -> float:
		var font: Font = title.get_theme_font(&"font")
		var px: int = title.get_theme_font_size(&"font_size")
		var seal_size: Vector2 = Vector2.ZERO if seal == null else seal.get_combined_minimum_size()
		var tag_size: Vector2 = Vector2.ZERO if where == null else where.get_combined_minimum_size()
		var room: float = maxf(LEAST, size.x) - (0.0 if seal == null else seal_size.x + GAP)
		tag_size.x = minf(tag_size.x, room)
		var text := TextParagraph.new()
		text.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		text.add_string(title.text, font, px)
		var wide: float = ceilf(text.get_non_wrapped_size().x) + 2.0
		var beside: bool = wide + (0.0 if where == null else GAP + tag_size.x) <= room
		text.width = room
		var lines: int = 1 if wide <= room else maxi(1, text.get_line_count())
		var title_size := Vector2(minf(wide, room), maxf(font.get_height(px), text.get_size().y if lines > 1 else 0.0) + float(maxi(0, lines - 1) * title.get_theme_constant(&"line_spacing")))
		var tall: float = title_size.y if beside or where == null else title_size.y + 2.0 + tag_size.y
		tall = maxf(tall, seal_size.y)
		if place:
			var left := maxf(0.0, size.x - room)
			fit_child_in_rect(title, Rect2(Vector2(left, (tall - title_size.y) * 0.5 if beside else 0.0), title_size))
			if where != null:
				var at := Vector2(size.x - tag_size.x, (tall - tag_size.y) * 0.5) if beside else Vector2(left, title_size.y + 2.0)
				fit_child_in_rect(where, Rect2(at, tag_size))
			if seal != null:
				fit_child_in_rect(seal, Rect2(Vector2(0, 5), seal_size))
		return tall + 6.0

	func _draw() -> void:
		Book.rule(self, 3, size.y - 1, size.x - 6, Color("b1805799"))


class NextBlock:
	extends MarginContainer
	var past: bool = false
	var heading: Label
	var circle: float = 0.0

	func _init() -> void:
		add_theme_constant_override("margin_left", 14)
		add_theme_constant_override("margin_right", 2)
		add_theme_constant_override("margin_top", 4)
		add_theme_constant_override("margin_bottom", 6)

	## FlowContainer can centre the label beside tall buttons. The menu's
	## responsive layout also lets it wrap, so its minimum alone may be one pixel.
	func heading_rect() -> Rect2:
		var area: Rect2 = get_global_transform().affine_inverse() * heading.get_global_rect()
		var font := heading.get_theme_font("font")
		var width := font.get_string_size(heading.text, HORIZONTAL_ALIGNMENT_LEFT, -1, heading.get_theme_font_size("font_size")).x
		area.size.x = minf(area.size.x, width)
		return area

	func _draw() -> void:
		var ink := Book.BROWN if past else Book.CIN
		Ink.grad(self, Rect2(Vector2.ZERO, size), Color(ink, 0.1) if past else Color("c2954655"), Color("c2954612"))
		draw_rect(Rect2(0, 0, 3, size.y), ink)
		if heading != null and circle > 0.0 and circle < 1.0:
			var area := heading_rect()
			Book.circle(self, area.get_center(), Vector2(area.size.x * 0.5 + 7, 15), circle, Book.CIN)


class PlaceTag:
	extends Control
	var words: String = ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)

	func _get_minimum_size() -> Vector2:
		var wide := GameTheme.text_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		return Vector2(minf(wide + 28, 240), 26)

	func _draw() -> void:
		Book.pin(self, Vector2(10, size.y * 0.5), Book.TEA)
		Book.words(self, words, Rect2(23, 0, size.x - 23, size.y), Book.TEA)


class TitleSeal:
	extends Control
	var words: String

	func _init() -> void:
		set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _get_minimum_size() -> Vector2:
		var wide := GameTheme.text_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		return Vector2(25 if words.length() <= 2 else wide + 14, 40)

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, -0.045)
		draw_rect(Rect2(Vector2.ZERO, size), Book.CIN)
		draw_rect(Rect2(Vector2.ZERO, size).grow(-2), Book.PALE, false, 1)
		if words.length() <= 2:
			for i: int in words.length():
				Book.words(self, words[i], Rect2(1, 2 + i * 16, size.x - 2, 18), Book.PALE, 17)
		else:
			Book.words(self, words, Rect2(Vector2.ZERO, size), Book.PALE)


## One mark of the road: the keys and the pad stop on it.
class RoadMark:
	extends Control

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT:
			queue_redraw()

	func _draw() -> void:
		StatCell.frame(self)


## The marks stay at the foot of the page while their sentences scroll with the text.
class RoadLine:
	extends Control
	const LEAD: float = 61.0
	const STEP_MOST: float = 92.0
	const LEAST: float = 100.0
	var glyph: String = ""
	var entries: int = 0
	var current: bool = false
	var ended: int = 0
	var chosen: int = -1
	var box: Control
	var age: float = 0.0
	var struck: float = 1.0:
		set(value):
			struck = value
			queue_redraw()

	func _init() -> void:
		clip_contents = true
		custom_minimum_size.y = LEAST

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			place()

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			age += delta
			queue_redraw()

	func marks() -> int:
		return entries + (1 if current else 0)

	func step() -> float:
		var count: float = float(maxi(marks(), 1))
		var room: float = size.x - LEAD - (150.0 if ended == 0 else 40.0)
		if room / count < 30.0:
			# A long road on a narrow page: the open road ahead gives its room to the marks.
			room = size.x - LEAD - 40.0
		return clampf(room / count, 12.0, STEP_MOST)

	func mark_x(at: int) -> float:
		return LEAD + step() * (float(at) + 0.5)

	func road_y(x: float) -> float:
		return size.y - 40 + sin(x / 75.0) * 4.0

	func place() -> void:
		var at: int = 0
		var before: Control = null
		for child: Node in get_children():
			var mark := child as Control
			var x: float = mark_x(at)
			mark.size = Vector2(minf(30.0, step()), 44.0)
			mark.position = Vector2(x - mark.size.x * 0.5, road_y(x) - 22.0)
			if before != null:
				before.focus_neighbor_right = before.get_path_to(mark)
				mark.focus_neighbor_left = mark.get_path_to(before)
			before = mark
			at += 1
		queue_redraw()

	func _draw() -> void:
		var width := size.x
		var y := size.y - 40
		for i: int in 4:
			var at := Vector2(width - 207 + fmod(age * 8, 106.0) - i * 14, y - 54 + absi(2 - i) * 6 + sin(age * 2 + i) * 2).round()
			for d: int in [-1, 1]:
				draw_line(at, at + Vector2(d * 4, roundf(-2 + sin(i + age * 6) * 1.5)), Book.BROWN, 1.5)
		draw_rect(Rect2(28, y - 13, 27, 27), Book.CIN)
		draw_rect(Rect2(30, y - 11, 23, 23), Book.PALE, false, 1)
		Book.words(self, glyph, Rect2(30, y - 10, 23, 23), Book.PALE, 19)
		var end := width - 35
		var upto := lerpf(LEAD, end, struck)
		var last := mark_x(marks() - 1) if marks() else LEAD
		for x: int in range(int(LEAD), int(upto), 3):
			if x < last or (not ended and x % 12 < 7):
				draw_rect(Rect2(x, road_y(x), 3, 2), Book.GOLD if x < last else Color("fbe5afaa"))
		for n: int in marks():
			var pt := Vector2(mark_x(n), road_y(mark_x(n)))
			if pt.x > upto:
				break
			var here := n == chosen or (chosen < 0 and n == marks() - 1)
			if here:
				var radius := fposmod(age, 1.7) / 1.7
				draw_arc(pt, 12 + 8 * radius, 0, TAU, 36, Color(Book.PALE, 0.86 * (1 - radius)), 1.25, true)
			Ink.diamond(self, pt, 10 if here else 6, Color("67381a"))
			Ink.diamond(self, pt, 8 if here else 5, Book.PALE if here else Book.GOLD)
			Ink.diamond(self, pt, 5 if here else 2.5, Book.CIN if here else Book.NIGHT)
			if step() < 22 and not here:
				continue
			Book.words(self, str(n + 1), Rect2(pt.x - 16, pt.y + 7, 34, 21), Book.NIGHT)
			Book.words(self, str(n + 1), Rect2(pt.x - 17, pt.y + 6, 34, 21), Book.PALE)
		if not ended and struck > 0.95:
			var p := Vector2(end, road_y(end))
			draw_polyline(PackedVector2Array([p + Vector2(-6, -4), p, p + Vector2(-6, 5)]), Book.GOLD, 1.4)
