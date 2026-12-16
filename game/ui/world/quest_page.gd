class_name QuestPage
extends BoxContainer

## The 任务 page, 「行路帖」 (owner 2026-12-05, chosen over 「大路」; DECISIONS「任务页」): an index
## down the left — what is under way, each with its own next step; what is over folded into one
## row (已结), the story chains heard of into another (见闻); 朱鸿雪's task, what was left on the
## road, and the message log as rows of their own — and the chosen thing on the right: what to
## do next with the face of whom it is about and 「在地图上看」, its checklist, and the road walked
## so far as a picture, a mark for each step recorded, the sentence of the mark under the keys
## above it. Only what was walked is drawn: a step not reached yet never shows.
## What it lists is what the columns listed (任务系统; StoryQuestLog.shown, JournalLog.shown).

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
const FOLD_OVER: String = "over"
const FOLD_CHAINS: String = "chains"
const INDEX_WIDTH: float = 320.0
const ROW_ACTIVE: float = 54.0
const ROW_OVER: float = 30.0
const FACE: float = 64.0
const LINE_COLOURS: Dictionary[String, Color] = {
	StoryQuestDefinition.LINE_MAIN: Color("c8452e"),
	StoryQuestDefinition.LINE_FACTION: Color("e9b84c"),
	StoryQuestDefinition.LINE_REGION: Color("4f8f78"),
	StoryQuestDefinition.LINE_ERRAND: Color("b8a689"),
}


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
	var view: StoryQuestLog.Shown
	var chain: JournalLog.Shown
	var lines: Array[String] = []


## (Target) -> void: the 地图 page on that place.
var see_on_map: Callable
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
var _folds: Dictionary[String, Button] = {}
var _chosen: String = ""
var _left_at: int = -1
var _archive_open: bool = false
var _chains_open: bool = false
var _signature: String = "-"
var _state: CharacterState
var _respect: String = ""
var _group := ButtonGroup.new()
var _grow: Tween


func _init() -> void:
	name = "QuestPage"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 12)
	var well := PanelContainer.new()
	well.name = "IndexWell"
	well.theme_type_variation = &"WellPanel"
	well.custom_minimum_size.x = INDEX_WIDTH
	well.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	add_child(well)
	var column := VBoxContainer.new()
	column.name = "IndexColumn"
	column.add_theme_constant_override("separation", 4)
	well.add_child(column)
	_index_scroll = ScrollContainer.new()
	_index_scroll.name = "IndexScroll"
	_index_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_index_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_index_scroll.follow_focus = true
	column.add_child(_index_scroll)
	index = VBoxContainer.new()
	index.name = "Index"
	index.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	index.add_theme_constant_override("separation", 2)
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
	add_child(_detail_well)
	# The chosen thing scrolls inside its own recess (a long checklist in a small window): the
	# index beside it stays where it is.
	_detail_scroll = ScrollContainer.new()
	_detail_scroll.name = "DetailScroll"
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail_scroll.follow_focus = true
	_detail_scroll.add_to_group(PadSupport.SCROLL_GROUP)
	_detail_well.add_child(_detail_scroll)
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
	if what == NOTIFICATION_VISIBILITY_CHANGED and _chosen == KEY_LOG and not is_visible_in_tree():
		_chosen = _default_key()
		_rebuild()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		_link_right()


## `respect`: how NPCs address the player ($RESPECT in quoted lines); `task_lines` quest.c's
## lines for 朱鸿雪's task ("" for none); `test` a condition -> whether it holds for the player now
## (WorldSessionController.quest_condition_test(): the current steps' checklists; none, no rows).
## `left_behind`: one line for each corpse with things in it and each follower apart
## (WorldLeftBehind.line()).
func fill(state: CharacterState, respect: String, task_lines: String, test: Callable = Callable(), left_behind: Array[String] = []) -> void:
	_state = state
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
			items.append(item)
	for view: JournalLog.Shown in JournalLog.shown(state, catalog.journal_chains()):
		var item := Item.new()
		item.kind = Kind.CHAIN
		item.key = "chain:%s" % view.chain.chain_id
		item.line = view.chain.line
		item.title = tr(view.chain.title)
		item.region = tr(view.chain.region)
		item.over = true
		item.chain = view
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
		return
	_signature = signature
	var now: Item = _item(_chosen)
	# What was chosen is gone, or was under way and has ended: back to what there is to do.
	if now == null or (was != null and not was.over and now.over):
		_chosen = _default_key()
	_rebuild()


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
		if item.kind != Kind.QUEST or item.view.current == null or _state == null:
			continue
		var target: StoryQuestDefinition.Target = item.view.current.target_for(_state.marks)
		if target != null:
			parts.append("%s>%s/%s/%s" % [item.key, target.map_id, target.zone_id, target.npc_ids])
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


## The page is shown: its rows come in one after the other, the road is drawn again (0.3 s).
func play_open() -> void:
	if not is_inside_tree():
		return
	var at: int = 0
	for part: Node in index.get_children() + _foot.get_children():
		var control := part as Control
		control.modulate.a = 0.0
		var tween: Tween = control.create_tween()
		tween.tween_interval(0.025 * float(mini(at, 12)))
		tween.tween_property(control, "modulate:a", 1.0, 0.12)
		at += 1
	if road != null:
		road.struck = 0.0
		if _grow != null and _grow.is_valid():
			_grow.kill()
		_grow = create_tween()
		_grow.tween_interval(0.08)
		_grow.tween_property(road, "struck", 1.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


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
		return ""
	var tip: String = _title_line(item)
	if item.kind == Kind.QUEST and not item.next.is_empty():
		tip += "\n" + _next_line(item)
	elif item.kind != Kind.QUEST and not item.next.is_empty():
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


## Shows that thing on the right, unfolding the row that holds it.
func choose(key: String) -> void:
	if _item(key) == null:
		return
	if not _rows.has(key):
		_chosen = key
		_rebuild()
	else:
		_choose(key)
		_chosen_in_sight()


## The message log on the right (消息).
func show_log() -> void:
	choose(KEY_LOG)


## The index's row for that thing; null while its fold is shut.
func row(key: String) -> Button:
	return _rows.get(key)


## The folded row FOLD_OVER / FOLD_CHAINS; null with nothing to fold.
func fold(key: String) -> Button:
	return _folds.get(key)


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


## `show` false: only the index changed (a fold opened or shut), the right side stays as it is.
func _rebuild(show: bool = true) -> void:
	var focused: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var had_focus: bool = focused != null and is_ancestor_of(focused)
	var fold: String = (focused as FoldRow).key if had_focus and focused is FoldRow else ""
	_build_index()
	if show:
		_show(_item(_chosen))
	_link_right()
	_chosen_in_sight()
	if had_focus:
		var target: Control = _folds[fold] if _folds.has(fold) else focus_target()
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
	for list: Node in [index, _foot]:
		for child: Node in list.get_children():
			list.remove_child(child)
			child.queue_free()
	_rows.clear()
	_folds.clear()
	var active: Array[Item] = []
	var over: Array[Item] = []
	var chains: Array[Item] = []
	var left: Item = null
	var log: Item = null
	for item: Item in _items:
		match item.kind:
			Kind.LEFT:
				left = item
			Kind.DEEDS:
				pass
			Kind.LOG:
				log = item
			Kind.CHAIN:
				chains.append(item)
			_:
				if item.over:
					over.append(item)
				else:
					active.append(item)
	if not active.is_empty():
		# TRANSLATORS: the 任务 page's index: the quests under way.
		_index_heading(tr("进行中"))
		for item: Item in active:
			_add_row(item)
	if left != null:
		_add_row(left)
	if not over.is_empty():
		var open: bool = _archive_open or _in(over, _chosen)
		# TRANSLATORS: the 任务 page's index: the folded row of quests that are over; {count} how many.
		_fold_row(FOLD_OVER, tr("已结 {count} 卷").format({"count": over.size()}), open, true, func() -> void:
			_archive_open = not open
			var before: String = _chosen
			if open and _in(over, _chosen):
				_chosen = _first_key()
			_rebuild(_chosen != before))
		_archive_open = open
		if open:
			for line: String in StoryQuestDefinition.LINES:
				var any: bool = false
				for item: Item in over:
					if item.line == line:
						if not any:
							_index_heading(tr(StoryQuestDefinition.LINE_TITLES[line]), true)
							any = true
						_add_row(item)
	if not chains.is_empty():
		var open: bool = _chains_open or _in(chains, _chosen)
		# TRANSLATORS: the 任务 page's index: the folded row of story chains heard of; {count} how many.
		_fold_row(FOLD_CHAINS, tr("见闻 {count} 则").format({"count": chains.size()}), open, false, func() -> void:
			_chains_open = not open
			var before: String = _chosen
			if open and _in(chains, _chosen):
				_chosen = _first_key()
			_rebuild(_chosen != before))
		_chains_open = open
		if open:
			for item: Item in chains:
				_add_row(item)
	if _item(KEY_DEEDS) != null:
		_add_row(_item(KEY_DEEDS))
	if log != null:
		_add_row(log, _foot)
	for key: String in _rows:
		_rows[key].set_pressed_no_signal(key == _chosen)


## What a fold closing over the chosen thing falls back to: the first thing under way, else the log.
func _first_key() -> String:
	for item: Item in _items:
		if item.kind != Kind.CHAIN and item.kind != Kind.LOG and not item.over:
			return item.key
	return KEY_LOG


func _in(items: Array[Item], key: String) -> bool:
	for item: Item in items:
		if item.key == key:
			return true
	return false


func _index_heading(text: String, small: bool = false) -> void:
	var label := Label.new()
	label.name = "Heading"
	label.text = text
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.theme_type_variation = &"MutedLabel" if small else &"HeadingLabel"
	index.add_child(label)


func _fold_row(key: String, text: String, open: bool, sealed: bool, toggle: Callable) -> void:
	var row := FoldRow.new()
	row.name = "Fold" + key.capitalize()
	row.key = key
	row.words = text
	row.open = open
	row.sealed = sealed
	row.pressed.connect(toggle)
	row.focus_exited.connect(_focus_left)
	index.add_child(row)
	_folds[key] = row


func _add_row(item: Item, into: Node = index) -> void:
	var row := IndexRow.new()
	row.name = "Row"
	row.item = item
	if item.kind == Kind.LOG:
		HudArt.button(row, true)
	row.tag = Color(UiPalette.BONE, 0.5) if item.kind == Kind.LOG else LINE_COLOURS.get(item.line, UiPalette.WARNING)
	row.button_group = _group
	row.custom_minimum_size.y = ROW_OVER if row.single() else ROW_ACTIVE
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
	_link_right()


## Right from the index goes to the chosen thing's first stop, in sight or scrolled out of it
## (the engine's own search passes over what a scroll hides): 在地图上看, else the mark of the
## step the road shows (its first would turn the sentence back). Left from the chosen thing
## comes back to its row; the road's marks go up to 在地图上看 and stop at their other ends
## (DECISIONS「手柄焦点区」).
func _link_right() -> void:
	var shown: bool = _detail_well.visible
	var see: Control = detail.find_child("SeeOnMap", true, false) as Control if shown else null
	var marks: Array[Node] = []
	var mark: Control = null
	if road != null and shown:
		marks = road.find_children("Mark*", "", false, false)
		mark = road.get_node_or_null("Mark%d" % maxi(road.chosen, 0)) as Control
	var first: Control = see if see != null else mark if mark != null else FocusNav.first_focusable(detail) if shown else null
	var stops: Array[Button] = []
	stops.append_array(_rows.values())
	stops.append_array(_folds.values())
	for stop: Button in stops:
		stop.focus_neighbor_right = stop.get_path_to(first) if first != null else NodePath()
	var row: Control = focus_target()
	if see != null:
		see.focus_neighbor_left = see.get_path_to(row) if row != null else NodePath()
		see.focus_neighbor_bottom = see.get_path_to(mark if mark != null else see)
		FocusNav.stop(see, SIDE_TOP)
		FocusNav.stop(see, SIDE_RIGHT)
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
	for child: Node in detail.get_children():
		detail.remove_child(child)
		child.queue_free()
	road = null
	_detail_scroll.scroll_vertical = 0
	var log: bool = item != null and item.kind == Kind.LOG
	log_well.visible = log
	_detail_well.visible = not log
	if log:
		return
	if item == null:
		var nothing := _label(detail, tr(NOTHING_YET), UiPalette.MUTED)
		nothing.name = "Nothing"
		return
	_head(detail, item)
	match item.kind:
		Kind.QUEST:
			_label(detail, tr(item.view.quest.summary), UiPalette.MUTED).name = "Summary"
			if item.view.current != null:
				_next_block(detail, item)
			_checklist(detail, item.view)
			_road(detail, item)
		Kind.CHAIN:
			var catalog: ContentCatalog = GameContent.catalog()
			for entry: JournalEntryDefinition in item.chain.entries:
				_label(detail, "· " + tr(entry.text), Color(0, 0, 0, 0)).name = "Entry"
				for quote: String in _quotes(entry, catalog):
					_label(detail, quote, UiPalette.MUTED).name = "Quote"
		_:
			for line: String in item.lines:
				_label(detail, line, Color(0, 0, 0, 0)).name = "Line"


func _head(parent: Node, item: Item) -> void:
	var head := HeadRow.new()
	head.name = "Head"
	parent.add_child(head)
	head.title.text = item.title
	if item.over:
		head.title.add_theme_color_override("font_color", UiPalette.MUTED)
	if not item.region.is_empty():
		var where := PlaceTag.new()
		where.name = "Region"
		where.words = item.region
		where.tone = LINE_COLOURS.get(item.line, UiPalette.WARNING)
		head.where = where
		head.add_child(where)
	if item.kind == Kind.QUEST and item.over:
		var seal := EndSeal.new()
		seal.name = "EndSeal"
		seal.lapsed = item.lapsed
		head.seal = seal
		head.add_child(seal)


func _next_block(parent: Node, item: Item) -> void:
	var step: StoryQuestDefinition.Step = item.view.current
	var target: StoryQuestDefinition.Target = step.target_for(_state.marks) if _state != null else step.target
	var block := NextBlock.new()
	block.name = "Next"
	parent.add_child(block)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	block.add_child(row)
	var face := FaceBox.new()
	face.name = "Face"
	_face_of(face, target, item)
	row.add_child(face)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 2)
	row.add_child(words)
	# TRANSLATORS: the 任务 page: the small heading over what to do now.
	var small := _label(words, tr("下一步"), UiPalette.GOLD)
	small.name = "NextHeading"
	_label(words, item.next, UiPalette.LIGHT_TEXT).name = "Objective"
	if target != null and see_on_map.is_valid() and GameContent.catalog().pacing().map_page:
		var button := Button.new()
		button.name = "SeeOnMap"
		# TRANSLATORS: the 任务 page: opens the 地图 page on the place the next step leads to.
		button.text = tr("在地图上看")
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.theme_type_variation = &"ChipButton"
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		# B on the 地图 comes back here (owner, DECISIONS「手柄焦点区」).
		button.set_meta(GameMenu.COMES_BACK, true)
		button.pressed.connect(func() -> void: see_on_map.call(target))
		row.add_child(button)


## Whom the step is about (their bust), else the place it leads to as a one-character seal.
func _face_of(box: FaceBox, target: StoryQuestDefinition.Target, item: Item) -> void:
	box.tone = LINE_COLOURS.get(item.line, UiPalette.WARNING)
	box.picture = null
	box.glyph = _first(item.region)
	if target == null:
		return
	for npc: StringName in target.npc_ids:
		var bust: Texture2D = PersonPortraits.bust(PersonLooks.shown_id(String(NpcDefinition.unnamed_id(npc))))
		if bust != null:
			box.picture = bust
			return
	var catalog: ContentCatalog = GameContent.catalog()
	var map: MapDefinition = catalog.map(target.map_id)
	var region: RegionDefinition = null if map == null else catalog.region(map.region_id)
	if region != null:
		box.glyph = _first(tr(region.display_name))


static func _first(text: String) -> String:
	return "" if text.is_empty() else text.substr(0, 1).to_upper()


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
		var row := _label(grid, checklist_text(checked).strip_edges(), UiPalette.GOLD if checked.tick == StoryQuestLog.Checked.Tick.DONE else UiPalette.MUTED)
		row.name = "Check"
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL


## The road walked, as a picture: ink hills, the road through them with a mark for each step
## recorded, and over it the sentence of the mark under the keys.
func _road(parent: Node, item: Item) -> void:
	var line := RoadLine.new()
	line.name = "Road"
	line.glyph = _first(item.region)
	line.tone = LINE_COLOURS.get(item.line, UiPalette.WARNING)
	line.seed_text = item.key
	line.entries = item.view.entries.size()
	line.current = item.view.current != null
	line.ended = 2 if item.lapsed else 1 if item.view.done else 0
	line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(line)
	road = line
	var box := SentenceBox.new()
	box.name = "Sentence"
	line.add_child(box)
	line.box = box
	box.minimum_size_changed.connect(line.update_minimum_size)
	box.minimum_size_changed.connect(line.place)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var face := FaceBox.new()
	face.name = "Face"
	row.add_child(face)
	var sentence := _label(row, "", Color(0, 0, 0, 0))
	sentence.name = "Text"
	sentence.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sentence.custom_minimum_size.y = FACE
	sentence.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var show_mark: Callable = func(at: int) -> void:
		line.chosen = at
		line.queue_redraw()
		box.visible = true
		line.update_minimum_size()
		if at >= item.view.entries.size():
			sentence.text = ShownText.of(item.next)
			sentence.add_theme_color_override("font_color", UiPalette.GOLD)
			_face_of(face, item.view.current.target_for(_state.marks) if _state != null else null, item)
		else:
			sentence.text = ShownText.of(tr(item.view.entries[at]))
			sentence.add_theme_color_override("font_color", UiPalette.BONE)
			var step: StoryQuestDefinition.Step = item.view.entry_steps[at]
			_face_of(face, null if step == null else step.target, item)
		face.queue_redraw()
	var marks: int = line.entries + (1 if line.current else 0)
	for at: int in marks:
		var mark := RoadMark.new()
		mark.name = "Mark%d" % at
		mark.focus_entered.connect(show_mark.bind(at))
		mark.mouse_entered.connect(show_mark.bind(at))
		line.add_child(mark)
	if item.view.entries.is_empty():
		# Nothing walked yet: the road is all ahead (what to do stands above already).
		box.visible = false
		line.update_minimum_size()
	else:
		# What was recorded last: where the player has got to.
		show_mark.call(item.view.entries.size() - 1)
	line.struck = 0.0
	if _grow != null and _grow.is_valid():
		_grow.kill()
	if is_inside_tree():
		_grow = create_tween()
		_grow.tween_property(line, "struck", 1.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		line.struck = 1.0


## `color` transparent keeps the theme's.
func _label(parent: Node, text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = ShownText.of(text)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if color.a > 0.0:
		label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


static func _text_line(on: Control, text: String, width: float) -> TextLine:
	var line := TextLine.new()
	line.add_string(text, on.get_theme_font(&"font", &"Label"), on.get_theme_font_size(&"font_size", &"Label"))
	line.width = maxf(8.0, width)
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return line


# --- the pieces ---


## A row of the index: its line's colour, its name; under way, what to do next under it; over,
## a small seal at its end.
class IndexRow:
	extends Button
	var item: Item
	var tag: Color = Color.WHITE

	func _init() -> void:
		theme_type_variation = &"RowButton"
		toggle_mode = true
		clip_contents = true

	## One line (over, or nothing to do next under it) or two.
	func single() -> bool:
		return item.over or item.next.is_empty()

	func _draw() -> void:
		var inset: float = 16.0
		var room: float = size.x - inset - (30.0 if item.over else 10.0)
		draw_rect(Rect2(5, 7, 4, size.y - 14), Color(tag, 0.45 if item.over else 1.0))
		var quiet: bool = item.over or item.kind == Kind.LOG
		var name_colour: Color = UiPalette.LANTERN if button_pressed else UiPalette.MUTED if quiet else UiPalette.BONE
		var title: TextLine = QuestPage._text_line(self, item.title, room)
		if single():
			title.draw(get_canvas_item(), Vector2(inset, (size.y - title.get_size().y) * 0.5), name_colour)
			if item.kind == Kind.QUEST and item.over:
				DeedTrail.draw_seal(self, "defeat" if item.lapsed else "quest", Vector2(size.x - 18.0, size.y * 0.5), 8.0, 0.9)
			elif item.kind == Kind.CHAIN:
				draw_circle(Vector2(size.x - 18.0, size.y * 0.5), 4.0, Color(UiPalette.BONE, 0.6))
			return
		title.draw(get_canvas_item(), Vector2(inset, 5.0), name_colour)
		if not item.next.is_empty():
			var next: TextLine = QuestPage._text_line(self, item.next, room)
			next.draw(get_canvas_item(), Vector2(inset, 5.0 + title.get_size().y + 1.0), Color(UiPalette.GOLD, 0.95 if button_pressed else 0.7))


## The folded row: a count, and whether it is open.
class FoldRow:
	extends Button
	var key: String = ""
	var words: String = ""
	var open: bool = false
	var sealed: bool = false

	func _init() -> void:
		theme_type_variation = &"RowButton"
		custom_minimum_size.y = 36.0

	func _draw() -> void:
		var mid: float = size.y * 0.5
		var tip := PackedVector2Array([Vector2(8, mid - 5), Vector2(18, mid - 5), Vector2(13, mid + 4)]) if open else PackedVector2Array([Vector2(9, mid - 6), Vector2(9, mid + 6), Vector2(17, mid)])
		draw_colored_polygon(tip, UiPalette.MUTED)
		var line: TextLine = QuestPage._text_line(self, words, size.x - 60.0)
		line.draw(get_canvas_item(), Vector2(26, (size.y - line.get_size().y) * 0.5), UiPalette.MUTED)
		if sealed:
			DeedTrail.draw_seal(self, "quest", Vector2(size.x - 18.0, mid), 9.0, 0.85)
		else:
			draw_circle(Vector2(size.x - 18.0, mid), 4.0, Color(UiPalette.BONE, 0.6))


## A face (a bust at a whole multiple of its own pixels, PersonPortraits.fitted()) or, with
## none, a one-character seal of the place.
class FaceBox:
	extends Control
	var picture: Texture2D:
		set(value):
			picture = value
			update_minimum_size()
			queue_redraw()
	var glyph: String = ""
	var tone: Color = UiPalette.LACQUER

	func _init() -> void:
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _enter_tree() -> void:
		# The window's size changes how many canvas units a picture pixel is.
		if not get_viewport().size_changed.is_connected(update_minimum_size):
			get_viewport().size_changed.connect(update_minimum_size)
		update_minimum_size()

	func _exit_tree() -> void:
		if get_viewport().size_changed.is_connected(update_minimum_size):
			get_viewport().size_changed.disconnect(update_minimum_size)

	func side() -> float:
		if picture == null or not is_inside_tree():
			return FACE
		var scale_now: float = get_viewport().get_final_transform().get_scale().x
		# Under one screen pixel a canvas unit nothing is whole: the picture at its own size.
		return minf(PersonPortraits.fitted(PersonPortraits.BUST_SIZE, Vector2(FACE, FACE) * scale_now, scale_now).x, float(PersonPortraits.BUST_SIZE.x))

	func _get_minimum_size() -> Vector2:
		return Vector2(side(), side())

	func _draw() -> void:
		var box := Rect2(Vector2.ZERO, Vector2(side(), side()))
		draw_rect(box, UiPalette.INK)
		if picture != null:
			draw_texture_rect(picture, box, false)
		else:
			var seal: Rect2 = box.grow(-9.0)
			draw_rect(seal, Color(tone.darkened(0.25), 0.95))
			draw_rect(seal.grow(-3.0), Color(UiPalette.BONE, 0.6), false, 1.5)
			var font: Font = get_theme_font(&"font", &"TitleLabel")
			var px: int = get_theme_font_size(&"font_size", &"TitleLabel")
			var wide: float = font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			draw_string(font, Vector2((FACE - wide) * 0.5, FACE * 0.5 + float(px) * 0.36), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiPalette.BONE)
		draw_rect(box, Color(UiPalette.BONE, 0.28), false, 1.0)


## The chosen thing's head: its name, where it happens right after it, how it ended at the far
## end. A name too long for the line wraps inside the width there is (a translated one can be
## twice that) and the place goes under it: the head never asks for more width than LEAST.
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
		title.theme_type_variation = &"TitleLabel"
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
			fit_child_in_rect(title, Rect2(Vector2.ZERO, title_size))
			if where != null:
				var at := Vector2(title_size.x + GAP, title_size.y - tag_size.y - 4.0) if beside else Vector2(0.0, title_size.y + 2.0)
				fit_child_in_rect(where, Rect2(at, tag_size))
			if seal != null:
				fit_child_in_rect(seal, Rect2(Vector2(size.x - seal_size.x, 0.0), seal_size))
		return tall


## What to do now: a gold bar down its left, a warm wash behind.
class NextBlock:
	extends MarginContainer

	func _init() -> void:
		add_theme_constant_override("margin_left", 16)
		add_theme_constant_override("margin_right", 12)
		add_theme_constant_override("margin_top", 8)
		add_theme_constant_override("margin_bottom", 8)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(UiPalette.GOLD, 0.08))
		draw_rect(Rect2(0, 0, 4, size.y), UiPalette.GOLD)
		draw_rect(Rect2(4, size.y - 1.0, size.x - 4.0, 1.0), Color(UiPalette.GOLD, 0.25))


## The sentence of the mark under the keys.
class SentenceBox:
	extends MarginContainer

	func _init() -> void:
		add_theme_constant_override("margin_left", 10)
		add_theme_constant_override("margin_right", 12)
		add_theme_constant_override("margin_top", 8)
		add_theme_constant_override("margin_bottom", 8)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(UiPalette.INK, 0.55))
		draw_rect(Rect2(Vector2.ZERO, size), Color(UiPalette.BONE, 0.14), false, 1.0)


## Where a quest happens: a dot of its line's colour and the place's name.
class PlaceTag:
	extends Control
	var words: String = ""
	var tone: Color = Color.WHITE

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)

	func _get_minimum_size() -> Vector2:
		var font: Font = get_theme_font(&"font", &"Label")
		var px: int = get_theme_font_size(&"font_size", &"Label")
		return Vector2(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 18.0, 26.0)

	func _draw() -> void:
		draw_rect(Rect2(0, size.y * 0.5 - 4.0, 8, 8), tone)
		var font: Font = get_theme_font(&"font", &"Label")
		var px: int = get_theme_font_size(&"font_size", &"Label")
		draw_string(font, Vector2(16, size.y * 0.5 + float(px) * 0.36), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiPalette.MUTED)


## A quest that is over: a vermilion seal with a tick (done) or a cross (cut short).
class EndSeal:
	extends Control
	var lapsed: bool = false

	func _init() -> void:
		custom_minimum_size = Vector2(40, 40)
		set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_set_transform(size * 0.5, -0.08, Vector2.ONE)
		DeedTrail.draw_seal(self, "defeat" if lapsed else "quest", Vector2.ZERO, 16.0, 1.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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
		if has_focus():
			draw_rect(Rect2(Vector2.ZERO, size), StatCell.FOCUS_FRAME, false, 1.0)


## The road walked, as a picture: ink hills behind, a seal of the place where it begins, a mark
## for each step recorded, a square seal for the step to do now, and dashes on into the hills —
## the road is not over. Done: a seal closes it. The sentence of the chosen mark stands above.
class RoadLine:
	extends Control
	const LEAD: float = 64.0
	const STEP_MOST: float = 92.0
	const FOOT: float = 46.0
	## The least the picture stands in.
	const LEAST: float = 150.0
	## Under the sentence's box: its margin, the marks and the ground.
	const UNDER_BOX: float = 92.0
	var glyph: String = ""
	var tone: Color = UiPalette.LACQUER
	var seed_text: String = ""
	var entries: int = 0
	var current: bool = false
	var ended: int = 0
	var chosen: int = -1
	var box: Control
	var struck: float = 1.0:
		set(value):
			struck = value
			queue_redraw()

	func _init() -> void:
		clip_contents = true

	## The sentence's box whole, and the road clear under it.
	func _get_minimum_size() -> Vector2:
		var boxed: float = 0.0 if box == null or not box.visible else box.get_combined_minimum_size().y + UNDER_BOX
		return Vector2(0.0, maxf(LEAST, boxed))

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			place()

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
		return size.y - FOOT + sin(x / 120.0 + 0.8) * 6.0

	func place() -> void:
		if box != null:
			box.position = Vector2(10, 10)
			box.size = Vector2(maxf(40.0, size.x - 20.0), box.get_combined_minimum_size().y)
		var at: int = 0
		var before: Control = null
		for child: Node in get_children():
			if child == box:
				continue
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

	## The land the road crosses, in the page's own pixel (columns of 6): a dusk sky, a low sun
	## where the road is going, two ranges of hills, pines on the near ground.
	func _draw_land() -> void:
		var wide: float = size.x
		var tall: float = size.y
		var phase: float = float(seed_text.hash() % 997)
		draw_rect(Rect2(Vector2.ZERO, size), Color("1b1411"))
		var ground: float = tall - FOOT - 20.0
		var sun := Vector2(wide - 150.0 - fmod(phase, 90.0), maxf(40.0, ground - minf(tall * 0.42, 150.0)))
		for ring: int in 3:
			draw_circle(sun, 26.0 + float(ring) * 9.0, Color(UiPalette.LACQUER, 0.10))
		draw_circle(sun, 24.0, Color(UiPalette.LACQUER.lightened(0.1), 0.55))
		for bird: int in 3:
			var at_bird := sun + Vector2(-70.0 - float(bird) * 26.0, -18.0 - float((bird * 7) % 3) * 9.0)
			draw_rect(Rect2(at_bird, Vector2(4, 2)), Color(UiPalette.BONE, 0.35))
			draw_rect(Rect2(at_bird + Vector2(4, 2), Vector2(2, 2)), Color(UiPalette.BONE, 0.35))
			draw_rect(Rect2(at_bird + Vector2(6, 0), Vector2(4, 2)), Color(UiPalette.BONE, 0.35))
		var tints: Array[Color] = [Color("2c211a"), Color("3a2b21")]
		for range_at: int in 2:
			var foot: float = ground + (0.0 if range_at == 0 else 10.0)
			var high: float = minf(tall * (0.5 if range_at == 0 else 0.3), 190.0 if range_at == 0 else 110.0)
			var x: float = 0.0
			while x < wide:
				var t: float = x / (131.0 if range_at == 0 else 83.0) + phase + float(range_at) * 31.0
				var rise: float = (sin(t) * 0.5 + sin(t * 2.3 + 1.7) * 0.28 + sin(t * 0.37 + 4.0) * 0.6 + 1.38) / 2.76
				var top: float = foot - roundf(high * rise / 6.0) * 6.0
				draw_rect(Rect2(x, top, 6.0, tall - top), tints[range_at])
				x += 6.0
			# Mist at the range's foot.
			draw_rect(Rect2(0, foot - 12.0, wide, 6.0), Color(UiPalette.BONE, 0.03))
		draw_rect(Rect2(0, ground + 10.0, wide, tall - ground - 10.0), Color("46332a"))
		draw_rect(Rect2(0, ground + 10.0, wide, 2.0), Color(UiPalette.BONE, 0.06))
		# Pines along the near ground, clear of the road's marks.
		var pine: float = 30.0 + fmod(phase * 7.0, 50.0)
		var at: int = 0
		while pine < wide - 20.0:
			var foot: float = ground + 12.0
			var size_of: float = 1.0 + float((int(phase) + at * 5) % 3) * 0.35
			draw_rect(Rect2(pine - 1.0, foot - 8.0 * size_of, 2.0, 8.0 * size_of), Color("1a120e"))
			draw_rect(Rect2(pine - 7.0 * size_of, foot - 16.0 * size_of, 14.0 * size_of, 8.0 * size_of), Color("22180f"))
			draw_rect(Rect2(pine - 4.0 * size_of, foot - 24.0 * size_of, 8.0 * size_of, 8.0 * size_of), Color("22180f"))
			pine += 70.0 + float((int(phase) + at * 13) % 5) * 22.0
			at += 1
		draw_rect(Rect2(Vector2.ZERO, size), Color(UiPalette.BONE, 0.14), false, 1.0)

	func _draw() -> void:
		_draw_land()
		var font: Font = get_theme_font(&"font", &"Label")
		var px: int = get_theme_font_size(&"font_size", &"Label")
		# Where it begins: a small seal of the place.
		var from: float = 50.0
		var seal := Rect2(10, road_y(from) - 18.0, 36, 36)
		draw_rect(seal.grow(2.0), Color(0, 0, 0, 0.4))
		draw_rect(seal, Color(tone.darkened(0.3), 0.95))
		draw_rect(seal.grow(-3.0), Color(UiPalette.BONE, 0.55), false, 1.0)
		var wide: float = font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(font, Vector2(seal.position.x + (36.0 - wide) * 0.5, seal.position.y + 18.0 + float(px) * 0.36), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiPalette.BONE)
		var count: int = marks()
		var last: float = mark_x(count - 1) if count > 0 else from + 20.0
		var reach: float = lerpf(from, last, clampf(struck, 0.0, 1.0))
		var x: float = from
		while x < reach:
			var t: float = (x - from) / maxf(1.0, last - from)
			var thick: float = lerpf(6.0, 4.0, t)
			draw_rect(Rect2(x, road_y(x) - thick * 0.5 + 2.0, minf(6.0, reach - x), thick), Color(0, 0, 0, 0.35))
			draw_rect(Rect2(x, road_y(x) - thick * 0.5, minf(6.0, reach - x), thick), Color("cdbb95"))
			x += 6.0
		if ended == 0 and struck >= 1.0:
			# The road goes on: dashes into the hills, fainter as they go.
			x = last + 18.0
			while x < size.x - 10.0:
				draw_rect(Rect2(x, road_y(x) - 1.5, 7.0, 3.0), Color(UiPalette.BONE, 0.5 * (1.0 - 0.8 * (x - last) / maxf(1.0, size.x - last))))
				x += 15.0
		for at: int in count:
			var mx: float = mark_x(at)
			if mx > reach + 1.0:
				break
			var here := Vector2(mx, road_y(mx))
			var picked: bool = at == chosen
			if at >= entries:
				# The step to do now.
				var half: float = 10.0 if picked else 9.0
				draw_rect(Rect2(here - Vector2(half, half) - Vector2(2, 2), Vector2(half, half) * 2.0 + Vector2(4, 4)), Color(0, 0, 0, 0.45))
				draw_rect(Rect2(here - Vector2(half, half), Vector2(half, half) * 2.0), UiPalette.LANTERN if picked else UiPalette.GOLD)
				draw_rect(Rect2(here - Vector2(3, 3), Vector2(6, 6)), UiPalette.INK)
			elif ended != 0 and at == entries - 1:
				DeedTrail.draw_seal(self, "defeat" if ended == 2 else "quest", here, 12.0 if picked else 11.0, 1.0, picked)
			else:
				draw_circle(here, 8.0 if picked else 6.0, UiPalette.INK)
				draw_circle(here, 6.5 if picked else 4.5, Color(UiPalette.BONE, 1.0 if picked else 0.78))
			if picked:
				draw_arc(here, 15.0, 0.0, TAU, 24, UiPalette.GOLD, 1.5)
				if box != null and box.visible:
					# A thread from the mark up to its sentence.
					var y: float = here.y - 17.0
					while y > box.position.y + box.size.y + 2.0:
						draw_rect(Rect2(here.x - 1.0, y - 4.0, 2.0, 4.0), Color(UiPalette.GOLD, 0.5))
						y -= 8.0
			var number: String = str(at + 1)
			var number_wide: float = font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			if step() >= number_wide + 10.0:
				draw_string(font, Vector2(mx - number_wide * 0.5, here.y + 14.0 + float(px) * 0.8), number, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiPalette.GOLD if picked else UiPalette.DIM)
