class_name StealPanel
extends VBoxContainer

## steal <item> from <npc> (cmds/std/steal.c): one line for each thing the NPC is seen to wear
## or wield (look.c shows only those), 随手摸一样 for whatever the hand finds (steal.c's pick
## when the name matches nothing), and 算了. On the interaction popup's paper (DECISIONS
## 「交互窗口」) they are a ledger's lines: the thing, how it is on at the line's end; read, it
## opens (its picture, what it is, 下手 on a plate); 算了 is the paper's own 返回.
signal chosen(item_id: StringName)
signal cancelled

var question: Label
var items_box: VBoxContainer
var anything_button: LedgerRow
var cancel_button: Button
var _hosted: bool = false


func _init() -> void:
	name = "Steal"
	add_theme_constant_override("separation", 6)
	question = Label.new()
	question.name = "Question"
	question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(question)
	items_box = VBoxContainer.new()
	items_box.name = "Items"
	items_box.add_theme_constant_override("separation", 0)
	add_child(items_box)
	anything_button = LedgerRow.new()
	anything_button.name = "Anything"
	# TRANSLATORS: the 偷窃 list's choice for no thing in particular: steal.c takes one of everything the NPC carries.
	anything_button.text = "随手摸一样"
	anything_button.plain_height = 44.0
	anything_button.custom_minimum_size = Vector2(0, 44)
	anything_button.pressed.connect(func() -> void: chosen.emit(&""))
	add_child(anything_button)
	cancel_button = Button.new()
	cancel_button.name = "Cancel"
	# TRANSLATORS: closes the 偷窃 list without stealing.
	cancel_button.text = "算了"
	cancel_button.theme_type_variation = &"QuietButton"
	cancel_button.custom_minimum_size = Vector2(120, 44)
	cancel_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	cancel_button.pressed.connect(func() -> void: cancelled.emit())
	add_child(cancel_button)
	_word()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and anything_button != null:
		_word()


## The words the lines draw themselves, in the shown language.
func _word() -> void:
	anything_button.title = tr("随手摸一样")
	# TRANSLATORS: under 随手摸一样 on the 偷窃 page (steal.c with no thing named): the hand takes one of whatever the person carries, seen or not.
	anything_button.note = tr("不挑：对方身上带着的，摸到哪样算哪样。")
	anything_button.act = _act()


## What pressing a line does, on its plate.
func _act() -> String:
	# TRANSLATORS: on the plate of a thing's opened line on the 偷窃 page: reach for it.
	return tr("下手")


## On the popup's paper the things are a ledger's lines, and 返回 is its 算了.
func hosted_in_popup(hosted: bool) -> void:
	_hosted = hosted
	cancel_button.visible = not hosted
	question.theme_type_variation = &"MutedLabel" if hosted else &""
	anything_button.ledger = hosted
	for child: Node in items_box.get_children():
		if child is LedgerRow:
			(child as LedgerRow).ledger = hosted


## `npc_name` shown, and the things seen on it: item IDs with their shown names; for the
## lines on paper, each one's item definition (its picture and what it is) and how it is on
## (shown: 已穿戴).
func show_items(npc_name: String, ids: Array[StringName], names: Array[String], definitions: Array[StringName] = [], worn: Array[String] = []) -> void:
	# TRANSLATORS: the 偷窃 list's question: {npc} the one the player means to steal from.
	question.text = tr("想从{npc}身上偷什么？").format({"npc": npc_name})
	for child: Node in items_box.get_children():
		items_box.remove_child(child)
		child.queue_free()
	for index: int in range(ids.size()):
		var button := LedgerRow.new()
		button.name = "Item"
		button.text = names[index]
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.plain_height = 44.0
		button.custom_minimum_size = Vector2(0, 44)
		button.title = names[index]
		button.figure = worn[index] if index < worn.size() else ""
		button.act = _act()
		if index < definitions.size():
			button.item = definitions[index]
			button.note = LedgerRow.item_note(definitions[index])
		button.ledger = _hosted
		var id: StringName = ids[index]
		button.pressed.connect(func() -> void: chosen.emit(id))
		items_box.add_child(button)


## Keys and pad start on the first thing (随手摸一样 when nothing is seen).
func focus_default() -> void:
	for child: Node in items_box.get_children():
		if child is LedgerRow and not child.is_queued_for_deletion():
			FocusNav.give(child as Control)
			return
	FocusNav.give(anything_button)


## The things' lines as shown, in order.
func shown_items() -> Array[String]:
	var out: Array[String] = []
	for child: Node in items_box.get_children():
		if child is Button and not child.is_queued_for_deletion():
			out.append((child as Button).text)
	return out
