class_name GivePanel
extends VBoxContainer
## 给予 in the interaction popup (give.c; DECISIONS「说话和交互」,「交互窗口」): what the player
## carries, each a ledger's line (LedgerRow) that is ticked: pressed, a red seal comes down in
## its box; read, it opens (its picture, what it is, 放上礼单 or 取下 on a plate, a stack's amount
## beside it). At the paper's foot what the gifts ask first (the 背包's questions, as warnings),
## the gifts counted and 确认给予, which can be pressed once something is ticked.
## SharedUiInventory fills it and makes the gifts.

## The ticked things changed (the warnings follow).
signal picks_changed
## 确认给予: `picks` as [item id, amount] pairs in the list's order; amount 0 is the whole.
signal confirmed(picks: Array)

const WARNING_COLOR: Color = UiPalette.WARNING

var _rows: VBoxContainer
var _empty: Label
var _foot: VBoxContainer
var _warning: Label
var _sum: Label
var confirm_button: Button
## The rows shown ("id:amount:slot|…"): unchanged, nothing is rebuilt.
var _signature: String = ""
var _shown: Array[PlayerInventoryRowProjection] = []
var _hosted: bool = false


func _ready() -> void:
	name = "GivePanel"
	add_theme_constant_override("separation", 6)
	_rows = VBoxContainer.new()
	_rows.name = "Rows"
	_rows.add_theme_constant_override("separation", 0)
	add_child(_rows)
	_empty = Label.new()
	_empty.name = "Empty"
	_empty.text = "空无一物"
	add_child(_empty)
	_foot = VBoxContainer.new()
	_foot.name = "Foot"
	_foot.add_theme_constant_override("separation", 6)
	add_child(_foot)
	_warning = Label.new()
	_warning.name = "Warning"
	_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_warning.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_warning.add_theme_color_override("font_color", WARNING_COLOR)
	_warning.hide()
	_foot.add_child(_warning)
	var line := HBoxContainer.new()
	line.name = "Line"
	line.add_theme_constant_override("separation", 12)
	_foot.add_child(line)
	_sum = Label.new()
	_sum.name = "Sum"
	_sum.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_sum.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sum.clip_text = true
	_sum.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_sum.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	line.add_child(_sum)
	confirm_button = Button.new()
	confirm_button.name = "Confirm"
	confirm_button.text = "确认给予"
	confirm_button.custom_minimum_size = Vector2(140, 40)
	confirm_button.theme_type_variation = &"PrimaryButton"
	confirm_button.pressed.connect(func() -> void:
		if not picks().is_empty():
			confirmed.emit(picks()))
	line.add_child(confirm_button)
	_refresh_confirm()


## The foot (the warnings, the gifts counted, 确认给予) stands at the paper's lower edge while
## the page shows there (SharedGameplayLayout).
func page_foot() -> Control:
	return _foot


## On the popup's paper the carried things are a ledger's lines.
func hosted_in_popup(hosted: bool) -> void:
	_hosted = hosted
	for row: Node in _rows.get_children():
		(row as LedgerRow).ledger = hosted


## The carried things, none ticked; rebuilt only when they changed.
func fill(rows: Array[PlayerInventoryRowProjection]) -> void:
	var parts: PackedStringArray = []
	for row: PlayerInventoryRowProjection in rows:
		parts.append("%s:%d:%d" % [row.item_instance_id, row.amount, row.equipment_slot])
	var signature: String = "|".join(parts)
	if signature == _signature:
		return
	_signature = signature
	_shown.clear()
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	for source: PlayerInventoryRowProjection in rows:
		var row: PlayerInventoryRowProjection = source.duplicate_snapshot()
		_shown.append(row)
		_rows.add_child(_row(row))
	_empty.visible = _shown.is_empty()
	_refresh_confirm()


## A new list: the next fill() rebuilds it with nothing ticked.
func reset() -> void:
	_signature = "-"
	show_warning("")


## The ticked things as [item id, amount] pairs, in the list's order.
func picks() -> Array:
	var picked: Array = []
	for index: int in mini(_shown.size(), _rows.get_child_count()):
		var line := _rows.get_child(index) as LedgerRow
		if not line.button_pressed:
			continue
		var row: PlayerInventoryRowProjection = _shown[index]
		var amount: SpinBox = line.get_node_or_null("Amount") as SpinBox
		picked.append([row.item_instance_id, 0 if amount == null or int(amount.value) >= row.amount else int(amount.value)])
	return picked


## What the ticked gifts ask first, above 确认给予 ("" for nothing).
func show_warning(text: String) -> void:
	_warning.text = ShownText.of(text)
	_warning.visible = not text.is_empty()


func warning_text() -> String:
	return _warning.text if _warning.visible else ""


## The rows as shown (tests and the walk).
func labels() -> Array[String]:
	var shown: Array[String] = []
	for row: PlayerInventoryRowProjection in _shown:
		shown.append(PlayerInventoryPanel.row_label(row))
	return shown


## The line (a toggle: pressed, it is ticked) of the row shown as `label`, or null.
func pick_box(label: String) -> Button:
	for index: int in _shown.size():
		if PlayerInventoryPanel.row_label(_shown[index]) == label and index < _rows.get_child_count():
			return _rows.get_child(index) as Button
	return null


## The gifts counted, as the foot says them (tests and the walk).
func sum_text() -> String:
	return _sum.text


## Keys and pad start on the first row.
func focus_default() -> void:
	if _rows.get_child_count() > 0:
		FocusNav.give(_rows.get_child(0) as Control)


func _refresh_confirm() -> void:
	if confirm_button == null:
		return
	var names: PackedStringArray = []
	for index: int in mini(_shown.size(), _rows.get_child_count()):
		var line := _rows.get_child(index) as LedgerRow
		# What pressing the line does now, on its plate.
		# TRANSLATORS: the 给予 page, on a carried thing's plate: puts it among the gifts / takes it off again.
		line.act = tr("取下") if line.button_pressed else tr("放上礼单")
		line.text = ("●  " if line.button_pressed else "○  ") + PlayerInventoryPanel.row_label(_shown[index])
		line.queue_redraw()
		if line.button_pressed:
			names.append(tr(_shown[index].display_name))
	var none: bool = names.is_empty()
	confirm_button.disabled = none
	confirm_button.focus_mode = Control.FOCUS_NONE if none else Control.FOCUS_ALL
	# TRANSLATORS: the 给予 page's foot: nothing ticked yet / {count} gifts ticked and their names ({names}, joined by 、).
	_sum.text = tr("礼单上还没有东西") if none else tr("礼单 {count} 件：{names}").format({"count": names.size(), "names": tr("、").join(names)})
	_sum.tooltip_text = "" if none else _sum.text


func _row(row: PlayerInventoryRowProjection) -> LedgerRow:
	# A ledger's line that is ticked; off paper a list row, a warm block with a dot while picked.
	var pick := LedgerRow.new()
	pick.name = "Pick"
	pick.ledger = _hosted
	# TRANSLATORS: the red seal pressed on a thing ticked as a gift on the 给予 page: one character (a longer word shows as a plain seal).
	pick.mark = tr("赠")
	pick.plain_height = 38.0
	pick.custom_minimum_size.y = 38
	pick.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	pick.title = tr(row.display_name)
	# The word at the line's end: how many of a stack, or how it is on (主手, 已穿戴).
	pick.figure = "×%d" % row.amount if row.amount != 1 else tr(row.equipment_label())
	pick.note = LedgerRow.item_note(row.item_definition_id)
	pick.item = row.item_definition_id
	pick.text = "○  " + PlayerInventoryPanel.row_label(row)
	pick.toggled.connect(func(_on: bool) -> void:
		_refresh_confirm()
		picks_changed.emit())
	# A stack can be handed over in part (give 5 silver to ...).
	var content: ItemContentDefinition = GameContent.catalog().item(row.item_definition_id)
	if content != null and content.is_stack and row.amount > 1:
		var amount := SpinBox.new()
		amount.name = "Amount"
		amount.min_value = 1
		amount.max_value = row.amount
		# Money starts at one (DECISIONS「多给先问」): whoever takes it keeps all of it, and the whole
		# purse was the box's first word (give.c without a count). Anything else, the whole stack.
		amount.value = 1 if content.currency_base_value > 0 else row.amount
		amount.rounded = true
		# A typed number counts as it is typed: left to the field, it became the amount only as
		# the click on 确认给予 took the focus, and what that amount asks first showed with the
		# gift already going.
		amount.update_on_text_changed = true
		amount.value_changed.connect(func(_value: float) -> void:
			if pick.button_pressed:
				picks_changed.emit())
		pick.add_child(amount)
		pick.companions = [amount]
	pick.wrap_caption()
	return pick
