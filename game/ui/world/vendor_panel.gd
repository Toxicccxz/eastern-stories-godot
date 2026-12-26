class_name VendorPanel
extends PanelContainer

## feature/vendor.c's goods as the player reads them: one button per good, and what the
## last `buy` did. VendorService gives it the goods' labels and acts on the one pressed.
## As the interaction popup's page (DECISIONS「交互窗口」) the goods are a ledger's lines: the
## name, dots, the price; the line read opens (its picture, what it is, how many are carried,
## 买一把 on a plate); the purse is counted over them.
signal purchase_requested(goods_key: String)

var goods_rows: VBoxContainer
var feedback: Label
## What the player's purse holds, over the goods (on paper only).
var purse: Label
var _title: Label
var _goods_buttons: Dictionary[String, LedgerRow] = {}
var _hosted: bool = false
var _answered: Control


func _init() -> void:
	name = "Panel"
	var rows: VBoxContainer = VBoxContainer.new()
	rows.name = "Rows"
	add_child(rows)
	_title = _label(rows, "Title")
	purse = _label(rows, "Purse")
	purse.theme_type_variation = &"MutedLabel"
	purse.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	purse.hide()
	goods_rows = VBoxContainer.new()
	goods_rows.name = "Goods"
	rows.add_child(goods_rows)
	feedback = _label(rows, "Feedback")


func _label(rows: VBoxContainer, node_name: String) -> Label:
	var label: Label = Label.new()
	label.name = node_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(label)
	return label


## One button per good, in the vendor's order.
func build_goods(keys: Array[String]) -> void:
	for key: String in keys:
		# 界面重做 3: the goods are a list, each a row; on paper, a ledger's line.
		var button := LedgerRow.new()
		button.custom_minimum_size = Vector2(0, 44)
		button.ledger = _hosted
		button.pressed.connect(func() -> void: purchase_requested.emit(key))
		goods_rows.add_child(button)
		_goods_buttons[key] = button


## In the interaction popup the title (the keeper and the goods) says again what the frame
## and the rows say: it goes there.
func hosted_in_popup(hosted: bool) -> void:
	_hosted = hosted
	_title.visible = not hosted
	purse.visible = hosted and not purse.text.is_empty()
	# On paper what the last purchase did is read over the goods (under them it would be off
	# the page); its line is kept, so the goods do not move when it is written.
	feedback.get_parent().move_child(feedback, goods_rows.get_index() if hosted else -1)
	for key: String in _goods_buttons:
		_goods_buttons[key].ledger = hosted


## One good as its ledger line shows it (all in the shown language): its name, its price,
## what pressing the line does (买一把), what it is, the word at the foot's left (how many are
## carried; "" none), its item definition for the picture.
func describe(key: String, shown_name: String, price: String, act: String, about: String, aside: String, item: StringName) -> void:
	var row: LedgerRow = _goods_buttons.get(key)
	if row == null:
		return
	row.title = shown_name
	row.figure = price
	row.act = act
	row.note = about
	row.aside = aside
	row.item = item
	row.queue_redraw()


## The purse's line over the goods ("" none), in the shown language.
func show_purse(text: String) -> void:
	purse.text = text
	purse.visible = _hosted and not text.is_empty()


## A good's line (tests and the walk), or null.
func row_of(key: String) -> LedgerRow:
	return _goods_buttons.get(key)


## The title and each good's label (goods key -> label), in the shown language.
func present(title: String, labels: Dictionary[String, String]) -> void:
	for key: String in labels:
		_goods_buttons[key].text = labels[key]
	_title.text = title


## What `buy` did with `goods_name` (in the shown language).
func show_purchase(result: VendorPurchaseResult, goods_name: String) -> void:
	# The goods can be well down a scrolled ledger. Answer on the line that was pressed.
	# Its stroke says whether the thing arrived. The purse records an actual debit even
	# when creation or delivery failed after payment.
	var line: Control = row_of(result.goods_key)
	if line == null:
		line = feedback
	if line != _answered:
		ActionFeedback.clear_for(_answered)
		_answered = line
	ActionFeedback.pulse(line, result.delivered)
	if result.paid:
		ActionFeedback.beside(purse, -result.price, VendorService.price_string)
	else:
		ActionFeedback.clear_for(purse)
	if result.delivered:
		feedback.text = tr("已付款，%s已放入你的随身物品。") % goods_name
	elif result.outcome == VendorPurchaseResult.Outcome.NO_EXACT_CHANGE:
		# TRANSLATORS: a purchase refused before payment (DECISIONS「凑不整就不收钱」): the coins carried cannot make the price and the shop gives no change.
		feedback.text = tr("这笔钱凑不整：店家找不开，你也没有合适的零钱，没有付钱。先去钱庄换些碎银或铜钱再来。")
	elif result.outcome == VendorPurchaseResult.Outcome.TOO_HEAVY:
		# TRANSLATORS: a purchase refused before payment (DECISIONS「拿不动就不收钱」): %s the goods.
		feedback.text = tr("你身上太重，拿不动%s了，没有付钱。先放下些东西再来买。") % goods_name
	elif result.paid:
		feedback.text = tr("已付款，但未收到%s。") % goods_name + (tr("负重过高。") if result.outcome == VendorPurchaseResult.Outcome.DELIVERY_FAILED else tr("物品状态异常，请停止操作。"))
	# buy.c: can_afford() 0. Its 2 (找不开) refuses nobody by itself (DECISIONS「只带铜钱也能买」):
	# a purse that cannot make the price reads NO_EXACT_CHANGE above.
	elif result.affordability != null and result.affordability.outcome == MoneyAffordabilityResult.Outcome.INSUFFICIENT_TOTAL:
		feedback.text = "你的钱不够。"
	else:
		feedback.text = "交易未完成，状态异常；已发生的扣款不会退回。"
