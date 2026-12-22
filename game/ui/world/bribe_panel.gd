class_name BribePanel
extends VBoxContainer

## bribe <constable> with <amount> <money> (d/choyin/npc/yamen_po.c accept_bribery()): one line
## for each kind of money the player carries, how much of it, and 行贿; 算了 closes it. A
## refusal's line shows over the lines, so another sum can be tried. On the interaction popup's
## paper (DECISIONS「交互窗口」) each kind is a ledger's line: the money, how much is carried at
## the line's end; read, it opens (its picture, 行贿 on a plate, the sum beside it); 算了 is
## the paper's own 返回.
signal bribed(item_id: StringName, amount: int)
signal cancelled

var question: Label
var rows_box: VBoxContainer
var empty_note: Label
var last_lines: Label
var cancel_button: Button
var _hosted: bool = false


func _init() -> void:
	name = "Bribe"
	add_theme_constant_override("separation", 6)
	question = Label.new()
	question.name = "Question"
	question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(question)
	# Not "Feedback": SharedGameplayUI copies a panel's Feedback label into the log, and these
	# lines are there already.
	last_lines = Label.new()
	last_lines.name = "LastLines"
	last_lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(last_lines)
	rows_box = VBoxContainer.new()
	rows_box.name = "Rows"
	rows_box.add_theme_constant_override("separation", 0)
	add_child(rows_box)
	empty_note = Label.new()
	empty_note.name = "NoMoney"
	# TRANSLATORS: the 行贿 panel when the player carries no money.
	empty_note.text = "你身上没有钱。"
	add_child(empty_note)
	cancel_button = Button.new()
	cancel_button.name = "Cancel"
	# TRANSLATORS: closes the 行贿 panel without bribing.
	cancel_button.text = "算了"
	cancel_button.theme_type_variation = &"QuietButton"
	cancel_button.custom_minimum_size = Vector2(120, 44)
	cancel_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	cancel_button.pressed.connect(func() -> void: cancelled.emit())
	add_child(cancel_button)


## On the popup's paper the money is a ledger's lines, and 返回 is its 算了.
func hosted_in_popup(hosted: bool) -> void:
	_hosted = hosted
	cancel_button.visible = not hosted
	question.theme_type_variation = &"MutedLabel" if hosted else &""
	for row: Node in rows_box.get_children():
		if row is LedgerRow:
			(row as LedgerRow).ledger = hosted


## The constable's name shown, and the money stacks: their item IDs, shown names and amounts;
## for the lines on paper, each one's item definition (its picture and what it is).
func show_money(npc_name: String, ids: Array[StringName], names: Array[String], amounts: Array[int], lines: Array[String] = [], definitions: Array[StringName] = []) -> void:
	# TRANSLATORS: the 行贿 panel's question: {npc} the constable leading the player.
	question.text = tr("拿多少钱塞给{npc}？").format({"npc": npc_name})
	for child: Node in rows_box.get_children():
		rows_box.remove_child(child)
		child.queue_free()
	for index: int in range(ids.size()):
		var row := LedgerRow.new()
		row.name = "Row"
		row.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		row.plain_height = 44.0
		row.custom_minimum_size = Vector2(0, 44)
		row.text = names[index]
		row.title = names[index]
		row.figure = "×%d" % amounts[index]
		# TRANSLATORS: hands the chosen sum to the constable (accept_bribery()).
		row.act = tr("行贿")
		if index < definitions.size():
			row.item = definitions[index]
			row.note = LedgerRow.item_note(definitions[index])
		var amount := SpinBox.new()
		amount.name = "Amount"
		amount.min_value = 1
		amount.max_value = amounts[index]
		amount.value = amounts[index]
		amount.rounded = true
		row.add_child(amount)
		row.companions = [amount]
		row.ledger = _hosted
		var id: StringName = ids[index]
		row.pressed.connect(func() -> void: bribed.emit(id, int(amount.value)))
		rows_box.add_child(row)
	empty_note.visible = ids.is_empty()
	last_lines.text = "\n".join(lines)
	last_lines.visible = not last_lines.text.is_empty()


## Keys and pad start on the first kind of money.
func focus_default() -> void:
	for row: Node in rows_box.get_children():
		if row is LedgerRow and not row.is_queued_for_deletion():
			FocusNav.give(row as Control)
			return
	FocusNav.give(cancel_button)


## The rows' money names as shown, in order.
func shown_money() -> Array[String]:
	var out: Array[String] = []
	for row: Node in rows_box.get_children():
		if row is LedgerRow and not row.is_queued_for_deletion():
			out.append((row as LedgerRow).title)
	return out
