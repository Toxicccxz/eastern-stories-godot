class_name OldPineLootPanel
extends PanelContainer

## What lies on a corpse or in a container, to take (get.c, one thing at a time). In the frame
## alone it is a list of rows, each with 拿取. On the interaction popup's paper (DECISIONS
## 「交互窗口」) each thing is a ledger's line: its name, how many at the line's end; read, it opens
## (its picture, what it is, 拿取 on a plate); a line taken folds away; at the paper's foot how
## many things are left and 全部拿走, which takes them in the list's order until one will not come.
signal take_requested(item_instance_id: StringName)
## 全部拿走 (on paper only).
signal take_all_requested

@onready var corpse_title: Label = %LootCorpseTitle
@onready var row_container: VBoxContainer = %LootRows
@onready var empty_label: Label = %LootEmptyLabel

var _rows: Array[WorldItemRowProjection] = []
var _hosted: bool = false
## On paper: the things' lines, and the foot.
var _ledger: LedgerList
var _foot: HBoxContainer
var _left: Label
var take_all_button: Button


func _ready() -> void:
	_ledger = LedgerList.new()
	_ledger.name = "Ledger"
	_ledger.line_pressed.connect(_on_take_pressed)
	_ledger.child_exiting_tree.connect(func(_line: Node) -> void: _show_empty.call_deferred())
	_ledger.hide()
	row_container.get_parent().add_sibling(_ledger)
	_foot = HBoxContainer.new()
	_foot.name = "LootFoot"
	_foot.add_theme_constant_override("separation", 12)
	_foot.hide()
	empty_label.add_sibling(_foot)
	_left = Label.new()
	_left.name = "Left"
	_left.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_left.theme_type_variation = &"MutedLabel"
	_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	_left.clip_text = true
	_foot.add_child(_left)
	take_all_button = Button.new()
	take_all_button.name = "TakeAll"
	# TRANSLATORS: at the foot of a corpse's or a container's page: takes everything on it, one thing after another, until one will not come (too heavy).
	take_all_button.text = "全部拿走"
	take_all_button.theme_type_variation = &"PrimaryButton"
	take_all_button.custom_minimum_size = Vector2(120, 40)
	take_all_button.pressed.connect(func() -> void: take_all_requested.emit())
	_foot.add_child(take_all_button)


func show_loot(title: String, rows: Array[WorldItemRowProjection]) -> void:
	corpse_title.text = title
	_replace_rows(rows)
	visible = true


func close_loot() -> void:
	visible = false
	_replace_rows([])


func is_open() -> bool:
	return visible


func visible_rows() -> Array[WorldItemRowProjection]:
	var result: Array[WorldItemRowProjection] = []
	for row: WorldItemRowProjection in _rows:
		result.append(_copy_row(row))
	return result


## The foot (what is left, 全部拿走) stands at the paper's lower edge while the page shows there
## (SharedGameplayLayout).
func page_foot() -> Control:
	return _foot


## On the popup's paper the things are a ledger's lines under the slip's own title; in the
## frame alone the rows they were.
func hosted_in_popup(hosted: bool) -> void:
	if _hosted == hosted:
		return
	_hosted = hosted
	var box: Node = corpse_title.get_parent()
	corpse_title.visible = not hosted
	(box.get_node("Separator") as Control).visible = not hosted
	(row_container.get_parent() as Control).visible = not hosted
	_ledger.visible = hosted
	_foot.visible = hosted
	add_theme_stylebox_override("panel", StyleBoxEmpty.new()) if hosted else remove_theme_stylebox_override("panel")
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		(box.get_parent() as MarginContainer).add_theme_constant_override(side, 0 if hosted else 12)
	var rows: Array[WorldItemRowProjection] = _rows.duplicate()
	_clear()
	_replace_rows(rows)


## A thing's line on paper (tests and the walk), or null.
func line_of(item_instance_id: StringName) -> LedgerRow:
	return _ledger.line(item_instance_id)


## Keys and pad start on the first thing that can be taken.
func focus_default() -> void:
	if _hosted:
		if _ledger.first() != null:
			FocusNav.give(_ledger.first())
		return
	# In the frame alone: the first thing that takes the focus, as the frame itself chose before.
	FocusNav.give(FocusNav.first_focusable(self, true))


func _clear() -> void:
	_rows.clear()
	if _ledger != null:
		_ledger.clear()
	for child: Node in row_container.get_children():
		row_container.remove_child(child)
		child.queue_free()


func _replace_rows(rows: Array[WorldItemRowProjection]) -> void:
	if _hosted:
		_write_lines(rows)
	else:
		_clear()
		for source: WorldItemRowProjection in rows:
			if source == null:
				continue
			var row: WorldItemRowProjection = _copy_row(source)
			_rows.append(row)
			row_container.add_child(_build_row(row))
	_show_empty()
	if _foot != null:
		var takeable: int = 0
		for row: WorldItemRowProjection in _rows:
			takeable += 1 if row.can_take else 0
		# TRANSLATORS: at the foot of a corpse's or a container's page: %d how many things are still on it.
		_left.text = tr("还有 %d 样东西") % _rows.size() if not _rows.is_empty() else ""
		take_all_button.disabled = takeable == 0
		take_all_button.focus_mode = Control.FOCUS_NONE if takeable == 0 else Control.FOCUS_ALL


## 空无一物 waits for the last line to fold away.
func _show_empty() -> void:
	if not is_inside_tree():
		return
	empty_label.visible = _rows.is_empty() and (not _hosted or _ledger.get_child_count() == 0)


## On paper the lines stay as they are: one whose thing is gone folds away, one whose amount
## changed says the new one, a new thing gets a line at the end.
func _write_lines(rows: Array[WorldItemRowProjection]) -> void:
	_rows.clear()
	var kept: Array[StringName] = []
	for source: WorldItemRowProjection in rows:
		if source == null:
			continue
		var row: WorldItemRowProjection = _copy_row(source)
		_rows.append(row)
		kept.append(row.item_instance_id)
		var line: LedgerRow = _ledger.write(row.item_instance_id)
		line.name = "LootRow"
		line.title = tr(row.display_name)
		line.text = line.title
		line.figure = "×%d" % row.amount if row.amount != 1 else ""
		line.note = LedgerRow.paragraph(row.description)
		line.act = tr("拿取") if row.can_take else ""
		line.item = row.item_definition_id
		line.disabled = not row.can_take
		line.focus_mode = Control.FOCUS_ALL if row.can_take else Control.FOCUS_NONE
		line.queue_redraw()
	_ledger.keep(kept)


func _build_row(row: WorldItemRowProjection) -> BoxContainer:
	var container: BoxContainer = BoxContainer.new()
	container.name = "LootRow"
	container.add_theme_constant_override("separation", 8)
	var label: Label = Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.text = (
		tr("{item} ×{amount}").format({"item": tr(row.display_name), "amount": row.amount})
		if row.amount != 1
		else tr(row.display_name)
	)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.tooltip_text = row.description.strip_edges()
	container.add_child(label)
	var take_button: Button = Button.new()
	take_button.text = "拿取"
	take_button.disabled = not row.can_take
	take_button.pressed.connect(_on_take_pressed.bind(row.item_instance_id))
	container.add_child(take_button)
	var description: Label = Label.new()
	description.name = "Description"
	description.text = row.description.strip_edges()
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container.add_child(description)
	return container


func _on_take_pressed(item_instance_id: StringName) -> void:
	take_requested.emit(item_instance_id)


func _on_close_button_pressed() -> void:
	close_loot()


func _copy_row(row: WorldItemRowProjection) -> WorldItemRowProjection:
	return WorldItemRowProjection.new(
		row.item_instance_id,
		row.item_definition_id,
		row.display_name,
		row.description,
		row.amount,
		row.category,
		row.can_take,
		row.corpse_worn,
		row.corpse_worn_locked,
	)
