class_name HockshopPanel
extends PanelContainer

## inherit HOCKSHOP (d/snow/hockshop.c) as the player reads it: the money carried, one
## button per carried thing, 估价 and 卖断… with the sale's question, and what the last act
## did. HockshopService fills it and acts on what the player asks.
## On the interaction popup's paper (DECISIONS「交互窗口」) each carried thing is a ledger's line
## with what the shop gives for it at the line's end (不值钱, 不收 for what it will not buy);
## read, it opens (its picture, what it is, 卖断… on a plate), and pressing it asks the sale's
## question over the lines. A thing sold is sealed 当 and its line folds away.
signal item_selected(id: StringName)
signal value_requested
signal sell_requested
## A line pressed on paper: the sale of that thing is asked.
signal sale_asked(id: StringName)
signal sale_confirmed
signal sale_cancelled
signal close_requested

const NO_SELECTION: String = "请选择随身物品。"

var title: Label
var holdings: Label
var selection: Label
var feedback: Label
var value_button: Button
var sell_button: Button
## Asks before a sale (ConfirmPrompt); its confirm button is `confirm_button`.
var sale_prompt: ConfirmPrompt
var confirm_button: Button
var _rows: VBoxContainer
var _goods: VBoxContainer
var _actions: HBoxContainer
var _close: Button
## On paper: the carried things' lines.
var ledger: LedgerList
var _hosted: bool = false
## The line last pressed: the focus goes back to it when the sale's question is gone.
var _asked: StringName = &""
var _refocus: bool = false
## The thing just sold: its line leaves under the 当 seal.
var _sold: StringName = &""


func _init() -> void:
	name = "Panel"
	# 界面重做 3: the popup's window is its box.
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_rows = VBoxContainer.new()
	_rows.name = "Rows"
	add_child(_rows)
	title = _label("", "Title")
	holdings = _label("", "Holdings")
	_goods = VBoxContainer.new()
	_goods.name = "Goods"
	_rows.add_child(_goods)
	ledger = LedgerList.new()
	ledger.name = "Ledger"
	ledger.hide()
	ledger.line_pressed.connect(_line_pressed)
	_rows.add_child(ledger)
	selection = _label(NO_SELECTION, "Selection")
	_actions = HBoxContainer.new()
	_rows.add_child(_actions)
	value_button = _button(_actions, "Value", "估价", func() -> void: value_requested.emit())
	sell_button = _button(_actions, "Sell", "卖断…", func() -> void: sell_requested.emit())
	sell_button.theme_type_variation = &"PrimaryButton"
	sale_prompt = ConfirmPrompt.new()
	sale_prompt.name = "SaleConfirm"
	sale_prompt.hide()
	_rows.add_child(sale_prompt)
	confirm_button = sale_prompt.confirm_button
	sale_prompt.confirmed.connect(func() -> void: sale_confirmed.emit())
	sale_prompt.cancelled.connect(func() -> void: sale_cancelled.emit())
	feedback = _label("", "Feedback")
	_close = _button(_rows, "Close", "关闭", func() -> void: close_requested.emit())
	_close.theme_type_variation = &"QuietButton"


## On the popup's paper: the lines instead of the buttons, the sale's question and what the
## last act did over them, and the paper's own 返回 for 关闭.
func hosted_in_popup(hosted: bool) -> void:
	_hosted = hosted
	title.visible = not hosted
	_goods.visible = not hosted
	ledger.visible = hosted
	_close.visible = not hosted
	holdings.theme_type_variation = &"MutedLabel" if hosted else &""
	if hosted:
		_rows.move_child(sale_prompt, holdings.get_index() + 1)
		_rows.move_child(feedback, sale_prompt.get_index() + 1)
	else:
		# Back as the frame had them: the question, what the last act did, 关闭 at the end.
		for part: Control in [sale_prompt, feedback, _close]:
			_rows.move_child(part, -1)
	feedback.visible = not hosted or not feedback.text.is_empty()
	if not hosted:
		ledger.clear()
	_show_parts()


## The selection line and 估价 / 卖断… belong to the frame alone; the sale's question hides them.
func _show_parts() -> void:
	var asking: bool = sale_prompt.visible
	selection.visible = not _hosted and not asking
	_actions.visible = not _hosted and not asking


## A line pressed on paper: the thing chosen, and its sale asked (what will not sell says why).
func _line_pressed(id: StringName) -> void:
	ActionFeedback.clear_for(ledger.line(_asked))
	_asked = id
	sale_asked.emit(id)


## The carried things as their lines on paper: for each id its name, what the shop gives for
## it (shown), what it is, the word beside its plate, its item definition, and whether it sells.
func write_lines(ids: Array[StringName], names: Array[String], figures: Array[String], notes: Array[String], asides: Array[String], items: Array[StringName], sells: Array[bool]) -> void:
	if not _hosted:
		return
	for index: int in ids.size():
		var line: LedgerRow = ledger.write(ids[index])
		line.title = names[index]
		line.text = names[index]
		line.figure = figures[index]
		line.note = notes[index]
		line.aside = asides[index]
		line.item = items[index]
		line.dull = not sells[index]
		# TRANSLATORS: on the plate of a carried thing's opened line at the pawnshop: asks its sale (the question follows).
		line.act = tr("卖断…") if sells[index] else ""
		line.queue_redraw()
	var seals: Dictionary[StringName, String] = {}
	if _sold != &"":
		# TRANSLATORS: the red seal pressed on a thing sold at the pawnshop, before its line folds away: one character (a longer word is drawn smaller).
		seals[_sold] = tr("当", "seal")
		# The focus comes back beside the sold line, not at the list's head.
		if _asked == _sold:
			_asked = ledger.beside(_sold)
	_sold = &""
	ledger.keep(ids, seals)


## The ledger seals only a completed sale. The amount beside the purse is the actual
## payout, never the appraisal or a payment still waiting for confirmation.
func show_sale(result: HockshopSellResult) -> void:
	if result.outcome != HockshopSellResult.Outcome.SOLD:
		refuse_sale(sell_text(result))
		return
	_sold = result.valuation.item_id
	feedback.text = sell_text(result)
	feedback.show()
	var received: int = result.payout.delivered_value
	ActionFeedback.pulse(feedback, received == result.valuation.actual_payout)
	ActionFeedback.beside(holdings, received, VendorService.price_string)


func refuse_sale(reason: String) -> void:
	feedback.text = reason
	feedback.show()
	ActionFeedback.clear_for(holdings)
	ActionFeedback.pulse(feedback, false)
	# Refocusing a line far down the ledger scrolls the receipt out of sight.
	if _hosted:
		ActionFeedback.pulse(ledger.line(_asked), false)


## Keys and pad start on 估价; on paper, on the first thing.
func focus_default() -> void:
	if not _hosted:
		# 估价 is greyed until a thing is chosen: the focus rests on it all the same, as before.
		value_button.grab_focus()
	elif ledger.first() != null:
		FocusNav.give(ledger.first())


func _label(text: String, node_name: String) -> Label:
	var label: Label = Label.new()
	label.name = node_name
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rows.add_child(label)
	return label


func _button(parent: Node, node_name: String, text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size.y = 44
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(action)
	parent.add_child(button)
	return button


## One button per carried thing that may be valued (`labels[i]` names `ids[i]`).
func show_goods(ids: Array[StringName], labels: Array[String]) -> void:
	for child: Node in _goods.get_children():
		_goods.remove_child(child)
		child.queue_free()
	for i: int in range(ids.size()):
		var id: StringName = ids[i]
		var button: Button = _button(_goods, "Item%d" % i, labels[i], func() -> void: item_selected.emit(id))
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## What may be pressed now: 估价, 卖断… and the carried things.
func enable(can_value: bool, can_sell: bool, can_pick: bool) -> void:
	value_button.disabled = not can_value
	sell_button.disabled = not can_sell
	for child: Node in _goods.get_children():
		(child as Button).disabled = not can_pick
	for id: StringName in ledger.ids():
		ledger.line(id).disabled = not can_pick
	if _hosted:
		feedback.visible = not feedback.text.is_empty()
	if _refocus and can_pick:
		# The sale's question is gone: back on the line that asked it, if it is still there.
		_refocus = false
		var back: LedgerRow = ledger.line(_asked) if ledger.line(_asked) != null else ledger.first()
		if back != null and _hosted and is_visible_in_tree():
			FocusNav.give(back)


## The chosen thing's label; none chosen, the hint.
func show_selection(label: String) -> void:
	selection.text = NO_SELECTION if label.is_empty() else label
	if not label.is_empty():
		# The last receipt should not look like a payout for the next item being priced.
		ActionFeedback.clear_for(holdings)
		ActionFeedback.clear_for(feedback)


## The sale's question in place of the selection and its buttons (the question names the item).
func ask_sale(question: String) -> void:
	sale_prompt.ask(question, "确认卖断（不可撤销）", "取消", "", true)
	_show_parts()


## The question gone: the selection and its buttons again.
func end_sale() -> void:
	_refocus = _hosted and sale_prompt.visible
	sale_prompt.dismiss()
	_show_parts()


static func valuation_text(result: HockshopValuationResult) -> String:
	if result.outcome == HockshopValuationResult.Outcome.SELLABLE:
		return TranslationServer.translate("价值{value}文 · 卖断可得{payout}文（以实际交付为准）。").format({
			"value": result.source_value, "payout": result.actual_payout,
		})
	if result.outcome == HockshopValuationResult.Outcome.WORTHLESS:
		return TranslationServer.translate("一文不值，不能卖断。")
	if result.outcome == HockshopValuationResult.Outcome.QUEST_ITEM:
		# TRANSLATORS: the pawnshop will not buy a quest item the story still asks for (DECISIONS「任务物品不丢」).
		return TranslationServer.translate("掌柜把它推了回来：这是要紧的东西，您还用得着，小号不收。")
	return TranslationServer.translate("物品已变化或现在不可交易，请重新选择。")


static func sell_text(result: HockshopSellResult) -> String:
	var delivered: int = 0 if result.payout == null else result.payout.delivered_value
	if result.outcome == HockshopSellResult.Outcome.SOLD:
		if delivered < result.valuation.actual_payout:
			return TranslationServer.translate("卖断完成，物品已移除；实际收到%d文。部分钱款因负重不足未能交付，已销毁，不会补发或退款。") % delivered
		return TranslationServer.translate("卖断完成，物品已移除；实际收到%d文。") % delivered
	if result.outcome == HockshopSellResult.Outcome.TOO_HEAVY:
		# TRANSLATORS: a pawnshop sale refused before anything moved (DECISIONS「拿不动就不收钱」).
		return TranslationServer.translate("这笔钱你拿不动：身上太重，没有卖。先放下些东西再来。")
	if result.outcome == HockshopSellResult.Outcome.AUTHORITY_FAILURE:
		return TranslationServer.translate("交易技术异常（阶段{stage}），请停止操作。已交付{delivered}文；物品与钱款以当前实际状态为准，未回滚，请勿重复尝试。").format({
			"stage": result.stage, "delivered": delivered,
		})
	return TranslationServer.translate("卖断未执行，物品状态已变化；请重新选择。")
