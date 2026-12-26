extends RefCounted

## 纸上其余几页 (DECISIONS「交互窗口」): a ledger's line that is ticked and one that leaves; the
## keyed list of lines; 给予 as ticked lines with its foot; a corpse's things as lines with
## 全部拿走; a place that does one thing (a 当铺, a board) opened on the popup's paper under its
## name, with no 查看, world time running, closed with its page; the same panels opened by
## their service alone still as they were.

const MapPlaces := preload("res://tests/support/map_places.gd")
const Finance := preload("res://tests/runtime/snow_finance_test.gd")

var assertions: int = 0
var failures: Array[String] = []


func check(value: bool, message: String) -> void:
	assertions += 1
	if not value:
		failures.append(message)


func run_all(tree: SceneTree) -> Dictionary:
	await _test_lines(tree)
	await _test_loot(tree)
	await _test_bank(tree)
	await _test_one_thing_places(tree)
	await _test_in_the_world(tree)
	return {"assertions": assertions, "failures": failures}


func _frames(tree: SceneTree, count: int) -> void:
	for i: int in count:
		await tree.process_frame


func _test_lines(tree: SceneTree) -> void:
	var holder := VBoxContainer.new()
	holder.size = Vector2(400, 300)
	tree.root.add_child(holder)
	# A ticked line: a toggle, its words past the box.
	var row := LedgerRow.new()
	row.title = "长剑"
	row.act = "放上礼单"
	row.mark = "赠"
	row.ledger = true
	holder.add_child(row)
	check(row.toggle_mode and row._begin() == LedgerRow.MARK_ROOM and not row.button_pressed, "a line with a mark is a toggle, its words past the box")
	row.button_pressed = true
	check(row._marked_t == 0.0, "ticked: the seal comes down from now")
	var plain := LedgerRow.new()
	plain.title = "随意起舞"
	plain.ledger = true
	holder.add_child(plain)
	check(not plain.toggle_mode and plain._begin() == 0.0, "a line without a mark is pressed, not ticked")
	# A line with nothing inside stays one line while read.
	await tree.process_frame
	plain.grab_focus()
	for i: int in 30:
		plain._process(0.02)
	check(plain.read() and is_equal_approx(plain._tall(), LedgerRow.LINE), "nothing inside: one line while read (%s)" % plain._tall())
	row.grab_focus()
	for i: int in 30:
		row._process(0.02)
	check(row._tall() > LedgerRow.LINE + 40.0, "a plate inside: it opens (%s)" % row._tall())
	# Leaving: no more presses, sealed, folded, gone.
	row.leave("当")
	check(row.leaving() and row.disabled and row.focus_mode == Control.FOCUS_NONE, "leaving: it takes no press and no focus")
	row._process(LedgerRow.LEAVE_STANDS * 0.5)
	check(row.get_parent() == holder and row._fold() == 0.0, "the seal stands first")
	row._process(LedgerRow.LEAVE_STANDS * 0.5 + LedgerRow.FOLD_SECONDS * 0.5)
	check(row.get_parent() == holder and row._fold() > 0.2 and row._tall() < LedgerRow.LINE, "then the line folds")
	row._process(LedgerRow.FOLD_SECONDS)
	check(row.get_parent() == null, "and is gone")
	# Off paper a leaving line goes at once.
	var off := LedgerRow.new()
	off.ledger = false
	holder.add_child(off)
	off.leave("")
	check(off.get_parent() == null, "off paper: gone at once")
	# The keyed list: lines stay, one whose thing is gone leaves and hands the focus on.
	var list := LedgerList.new()
	holder.add_child(list)
	var pressed: Array[StringName] = []
	list.line_pressed.connect(func(id: StringName) -> void: pressed.append(id))
	var a: LedgerRow = list.write(&"a")
	var b: LedgerRow = list.write(&"b")
	var c: LedgerRow = list.write(&"c")
	check(list.write(&"a") == a and list.ids() == [&"a", &"b", &"c"] and list.first() == a, "written twice: the same line; in order")
	b.pressed.emit()
	check(pressed == [&"b"], "a press names its thing")
	await tree.process_frame
	b.grab_focus()
	var kept: Array[StringName] = [&"a", &"c"]
	var seals: Dictionary[StringName, String] = {&"b": "当"}
	list.keep(kept, seals)
	check(list.line(&"b") == null and b.leaving() and list.ids() == kept, "kept a and c: b leaves")
	check(tree.root.gui_get_focus_owner() == c, "the focus goes to the line after it")
	c.disabled = true
	check(list.first() == a, "a line that cannot be pressed is passed over")
	check(list.beside(&"a") == &"c" and list.beside(&"c") == &"a" and list.beside(&"b") == &"", "the line beside one: the next, else the one before; none for a thing without a line")
	# A number box at a line's foot (给予 and 行贿's amount): the focus is on its own line of
	# text, and the line stays open while it is.
	var counted := LedgerRow.new()
	counted.title = "银子"
	counted.act = "行贿"
	counted.ledger = true
	var amount := SpinBox.new()
	counted.add_child(amount)
	counted.companions = [amount]
	holder.add_child(counted)
	counted.grab_focus()
	for step: int in 30:
		counted._process(0.05)
	check(counted.read() and amount.visible, "read: the number box shows at the line's foot")
	amount.get_line_edit().grab_focus()
	for step: int in 30:
		counted._process(0.05)
	check(counted.read() and amount.visible and amount.get_line_edit().has_focus(), "typing in the box: the line stays open, the focus stays in the box")
	check(counted.get_node_or_null(counted.focus_neighbor_right) == amount.get_line_edit() and amount.get_line_edit().get_node_or_null(amount.get_line_edit().focus_neighbor_top) == counted, "→ from the line reaches the box, ↑ comes back")
	list.ledger = false
	check(not a.ledger and not c.ledger, "the list off paper: its lines too")
	holder.queue_free()
	await tree.process_frame


func _test_loot(tree: SceneTree) -> void:
	var panel: OldPineLootPanel = (load("res://scenes/ui/oldpine_loot_panel.tscn") as PackedScene).instantiate()
	tree.root.add_child(panel)
	var sword: ItemContentDefinition = GameContent.catalog().item(&"es2:obj/longsword")
	var rows: Array[WorldItemRowProjection] = [
		WorldItemRowProjection.new(&"t.sword", sword.item_definition_id, sword.display_name, sword.shown_description(), 1, sword.category, true),
		WorldItemRowProjection.new(&"t.coin", &"es2:obj/money/coin", "铜钱", "", 30, &"", true),
		WorldItemRowProjection.new(&"t.worn", sword.item_definition_id, sword.display_name, "", 1, sword.category, false),
	]
	panel.show_loot("尸体", rows)
	check(panel.row_container.get_child_count() == 3 and not panel.page_foot().visible, "in the frame alone: the rows it had, no foot")
	panel.hosted_in_popup(true)
	check(panel.row_container.get_child_count() == 0 and panel.line_of(&"t.sword") != null and panel.visible_rows().size() == 3, "on paper: a line for each thing")
	var line: LedgerRow = panel.line_of(&"t.sword")
	check(line.title == "长剑" and line.figure.is_empty() and line.act == "拿取" and line.item == sword.item_definition_id, "the sword's line: name, 拿取, its picture's item")
	check(panel.line_of(&"t.coin").figure == "×30", "a stack: how many at the line's end")
	check(panel.line_of(&"t.worn").disabled and panel.line_of(&"t.worn").act.is_empty(), "what cannot be taken: no plate, no press")
	check(panel.page_foot().visible and not panel.take_all_button.disabled and (panel.page_foot().get_node("Left") as Label).text == "还有 3 样东西", "the foot: how many are left, 全部拿走")
	var taken: Array[StringName] = []
	panel.take_requested.connect(func(id: StringName) -> void: taken.append(id))
	var all: Array[int] = [0]
	panel.take_all_requested.connect(func() -> void: all[0] += 1)
	line.pressed.emit()
	panel.take_all_button.pressed.emit()
	check(taken == [&"t.sword"] and all[0] == 1, "a line's press asks for its thing, 全部拿走 for all")
	# The sword taken, the coins fewer: its line leaves, the other says the new amount.
	var fewer: Array[WorldItemRowProjection] = [
		WorldItemRowProjection.new(&"t.coin", &"es2:obj/money/coin", "铜钱", "", 12, &"", true),
		WorldItemRowProjection.new(&"t.worn", sword.item_definition_id, sword.display_name, "", 1, sword.category, false),
	]
	var coin: LedgerRow = panel.line_of(&"t.coin")
	panel.show_loot("尸体", fewer)
	check(panel.line_of(&"t.sword") == null and line.leaving() and panel.line_of(&"t.coin") == coin and coin.figure == "×12", "taken: its line leaves; the coins' line stays and says ×12")
	var only_worn: Array[WorldItemRowProjection] = [fewer[1]]
	panel.show_loot("尸体", only_worn)
	check(panel.take_all_button.disabled and panel.take_all_button.focus_mode == Control.FOCUS_NONE, "nothing left that can be taken: 全部拿走 greyed")
	var none: Array[WorldItemRowProjection] = []
	panel.show_loot("尸体", none)
	check(not panel.empty_label.visible, "the last thing gone: 空无一物 waits for its line to fold away")
	await _frames(tree, 70)
	check(panel.empty_label.visible, "the paper bare: 空无一物")
	panel.show_loot("尸体", only_worn)
	panel.hosted_in_popup(false)
	check(panel.row_container.get_child_count() == 1 and not panel.page_foot().visible and panel.line_of(&"t.worn") == null, "back in the frame: its rows again")
	panel.queue_free()
	await tree.process_frame


## 钱庄's form on paper: the two currencies side by side, the result under what is carried;
## off it, the rows as they were.
func _test_bank(tree: SceneTree) -> void:
	var bank := BankExchangePanel.new()
	tree.root.add_child(bank)
	var rows: Node = bank.get_node("Rows")
	bank.hosted_in_popup(true)
	check(bank.source.get_parent() == bank.target.get_parent() and bank.source.get_parent().name == "Pair", "on paper: what is paid and what is got stand side by side")
	check(bank.feedback.get_index() == bank.holdings.get_index() + 1 and rows.get_node("Convert") != null, "on paper: the result under what is carried, 兑换 where it was")
	TestFeel.use()
	var cash: Finance.Fixture = Finance.amounts(0, 0, 240)
	bank.source.select(0)
	bank.target.select(1)
	var coins: CurrencyDenomination.Value = CurrencyDenomination.Value.COIN
	var silver: CurrencyDenomination.Value = CurrencyDenomination.Value.SILVER
	bank.show_conversion(BankConversionService.convert(cash.context, cash.allocator, 150000, coins, silver, 139))
	var paid: ActionFeedback = ActionFeedback.of(bank._source_label)
	var received: ActionFeedback = ActionFeedback.of(bank._target_label)
	check(paid != null and paid.amount == -100 and received != null and received.amount == 1, "139 requested: a hundred coins spent and one silver received")
	bank.show_conversion(BankConversionService.convert(cash.context, cash.allocator, 150000, coins, silver, 39))
	var result: ActionFeedback = ActionFeedback.of(bank.feedback)
	check(result != null and not result.success and ActionFeedback.of(bank._source_label) == null and ActionFeedback.of(bank._target_label) == null, "rounded to zero: a refusal without either figure")
	bank.show_conversion(BankConversionService.convert(cash.context, cash.allocator, 150000, coins, silver, 100))
	var last_receipt := bank.feedback.text
	bank.source.select(1)
	bank.source.item_selected.emit(1)
	check(ActionFeedback.of(bank._source_label) == null and ActionFeedback.of(bank._target_label) == null and ActionFeedback.of(bank.feedback) == null, "a new pair does not inherit the last pair's figures")
	check(bank.feedback.text == last_receipt, "a selection cannot overwrite the last receipt before the log reads it")
	bank.show_conversion(BankConversionService.convert(cash.context, cash.allocator, 150000, silver, silver, 1))
	result = ActionFeedback.of(bank.feedback)
	check(result != null and result.success and ActionFeedback.of(bank._source_label) == null and ActionFeedback.of(bank._target_label) == null, "same currency: a success stroke, no change in holdings")
	TestFeel.restore()
	bank.hosted_in_popup(false)
	var order: Array[String] = []
	for child: Node in rows.get_children():
		order.append(String(child.name))
	check(order == ["Title", "Holdings", "SourceLabel", "Source", "TargetLabel", "Target", "Quantity", "Convert", "Feedback"], "off paper: the rows as they were (%s)" % [order])
	bank.queue_free()
	await tree.process_frame


## A place that does one thing: its name hangs on a cloth where names hang upright; a name
## that cannot (Latin letters) makes it a slip, the name over the page.
func _test_one_thing_places(tree: SceneTree) -> void:
	var popup := InteractionPanel.new()
	tree.root.add_child(popup)
	popup.set_portrait(null)
	popup.single = true
	popup.set_subject("丰登当铺", true)
	check(popup.form() == InteractionPanel.Form.BANNER, "a place named in characters: its name on the cloth")
	popup.set_subject("Harvest Pawnshop", true)
	check(popup.form() == InteractionPanel.Form.SLIP, "a place whose name cannot hang upright: a slip")
	# Its one page has no plaque at the slip's foot; 返回 is where the focus rests.
	var one: Array[InteractionOption] = [InteractionOption.new("交易", Callable())]
	popup.size = Vector2(760, 420)
	popup.show_look(true)
	popup.set_look("", "Harvest Pawnshop")
	popup.show_thing([], [], one)
	await _frames(tree, 40)
	var plaque: Button = popup.button_of("交易")
	var back := popup.get_node("Close") as Button
	check(plaque != null and not plaque.visible and back.focus_mode == Control.FOCUS_ALL, "a slip with one page: no plaque, 返回 takes the focus")
	popup.focus_default()
	check(back.has_focus(), "nothing else to press: the focus rests on 返回")
	popup.single = false
	popup.set_subject("Paper Seal", false)
	popup.show_thing([], [], one)
	await _frames(tree, 4)
	check(popup.button_of("交易").visible and back.focus_mode == Control.FOCUS_NONE, "a thing's slip keeps its plaque")
	popup.set_subject("Stray Dog", true)
	check(popup.form() == InteractionPanel.Form.BANNER, "one with several things to do keeps the board and its bookmarks")
	popup.queue_free()
	await tree.process_frame


func _test_in_the_world(tree: SceneTree) -> void:
	var session: WorldSessionController = load("res://scenes/world/oldpine/oldpine_world_session.tscn").instantiate()
	check(session.configure_source_entry("Paper", CharacterState.GENDER_MALE), "source setup")
	tree.root.add_child(session)
	await _frames(tree, 2)
	session.set_process(false) # TEST-ONLY: nobody wanders while the player is placed
	var hud: SharedGameplayUI = session.shared_ui()
	var layout: SharedGameplayLayout = hud._presentation_layout

	# 给予 on paper: ticked lines, the foot at the paper's lower edge.
	var map: WorldMapController = MapPlaces.enter(session, &"snow.mstreet2", &"snow.mstreet2.drunk.1")
	await _frames(tree, 2)
	var drunk: NpcRuntimeState = null
	for npc: NpcRuntimeState in map.npc_runtimes() if map != null else []:
		if npc.definition().definition_id == &"snow.npc.drunk":
			drunk = npc
	check(drunk != null, "the drunk on the main street")
	if drunk == null:
		session.queue_free()
		return
	map.floor_items.give_new_item_to_player(&"es2:obj/longsword") # TEST-ONLY: something to give
	map.runtime_player_body().global_position = map.runtime_body_for_character(drunk.character_id).global_position + Vector2(0, 40)
	await tree.physics_frame
	await tree.physics_frame
	hud.refresh_exploration()
	check(hud.nearby.choose(drunk.character_id) and hud.interact() and hud.interaction_panel.press("给予"), "his 给予 page")
	var give: GivePanel = hud.items.give_panel
	check(layout.page() == give and give.page_foot().get_parent() == hud.interaction_panel.foot_mount() and not hud.interaction_panel.single, "its foot stands at the paper's lower edge; a person's popup keeps 查看")
	check(give.page_foot().is_ancestor_of(give.confirm_button) and give.confirm_button.disabled and give.sum_text() == "礼单上还没有东西", "the foot: nothing ticked yet, 确认给予 waits")
	var sword: PlayerInventoryRowProjection = null
	for row: PlayerInventoryRowProjection in session.player_inventory_rows():
		if row.item_definition_id == &"es2:obj/longsword":
			sword = row
	var line := give.pick_box(PlayerInventoryPanel.row_label(sword)) as LedgerRow
	check(line != null and line.ledger and line.mark == "赠" and line.title == "长剑" and line.act == "放上礼单" and not line.note.is_empty(), "the sword's line: to tick, 放上礼单 on its plate, what it is under it")
	line.button_pressed = true
	check(line.act == "取下" and give.sum_text() == "礼单 1 件：长剑" and not give.confirm_button.disabled and give.picks() == [[sword.item_instance_id, 0]], "ticked: 取下, the gifts counted, 确认给予 can be pressed: %s" % give.sum_text())
	line.button_pressed = false
	check(line.act == "放上礼单" and give.confirm_button.disabled, "unticked: as before")
	hud.dismiss_current_panel()
	check(give.page_foot().get_parent() == give and layout.page() == null and hud.interaction_open(), "back: the foot under its page again, 查看 shows")
	layout.close_frame()
	await _frames(tree, 2)
	check(not session.world_time_held(), "closed: world time runs")

	# A 当铺: its counter does one thing. E opens its page on the paper under its name.
	map = MapPlaces.enter(session, &"snow.hockshop", GameContent.catalog().map(MapPlaces.map_of(&"snow.hockshop")).entry_spawn_id)
	check(map != null, "into the pawnshop")
	if map == null:
		session.queue_free()
		return
	await _frames(tree, 2)
	var hock := map.service(&"snow.hockshop.counter") as HockshopService
	check(map.place_player(&"snow.hockshop", MapPlaces.service_spot(map, &"snow.hockshop.counter")), "at its counter")
	await tree.physics_frame
	await tree.physics_frame
	hud.refresh_exploration()
	check(hud.nearby.choose(&"snow.hockshop.counter") and hud.nearby.direct(hud.nearby.target()) != null, "the counter does one thing")
	check(hud.interact() and hud.interaction_open() and hud.interaction_panel.single and layout.page() == hock.panel, "E: its page on the popup's paper")
	check(hud.interaction_panel.shown().size() == 1 and not hud.interaction_panel._look_mark.visible and hud.interaction_panel.current() == "交易", "no 查看 beside it: %s" % [hud.interaction_panel.shown()])
	check(not session.world_time_held(), "world time runs at a counter, as it did")
	var sword_id: StringName = sword.item_instance_id
	hock.refresh()
	var sword_line: LedgerRow = hock.panel.ledger.line(sword_id)
	var quote: HockshopValuationResult = hock.quote(sword_id)
	check(hock.panel.ledger.visible and not hock.panel.value_button.is_visible_in_tree() and sword_line != null, "on paper: the carried things as lines, no 估价")
	check(sword_line != null and sword_line.title == "长剑" and sword_line.figure == "%d文钱" % quote.actual_payout and sword_line.act == "卖断…" and not sword_line.dull, "the sword's line says what the shop gives: %s" % ("" if sword_line == null else sword_line.figure))
	var before: int = session.item_id_allocator().next_dynamic_sequence
	TestFeel.use()
	sword_line.pressed.emit()
	check(hock.selected_id() == sword_id and hock.panel.sale_prompt.visible and session.item_instance_index().resolve(sword_id) != null and session.item_id_allocator().next_dynamic_sequence == before, "pressed: the sale is asked, nothing sold")
	hock.panel.sale_prompt.cancelled.emit()
	check(not hock.panel.sale_prompt.visible and hock.panel.ledger.line(sword_id) == sword_line, "取消: the line as it was")
	check(ActionFeedback.of(hock.panel.holdings) == null and ActionFeedback.of(hock.panel.feedback) == null, "neither asking nor cancelling reports a sale")
	sword_line.pressed.emit()
	# TEST-ONLY: a different weight invalidates the pending quote.
	session.inventory_state().update_own_weight(sword_id, session.inventory_state().own_weight(sword_id) + 1)
	hock.panel.confirm_button.pressed.emit()
	var receipt: ActionFeedback = ActionFeedback.of(hock.panel.feedback)
	check(receipt != null and not receipt.success and sword_line.has_focus() and not sword_line.leaving() and ActionFeedback.of(hock.panel.holdings) == null, "stale quote: refused, no payout and the same line focused")
	var refused := ActionFeedback.of(sword_line)
	check(refused != null and not refused.success, "the refusal follows focus down a long ledger")
	sword_line.pressed.emit()
	check(ActionFeedback.of(sword_line) == null, "a new request clears the old refusal")
	hock.panel.confirm_button.pressed.emit()
	check(hock.last_sell != null and hock.last_sell.outcome == HockshopSellResult.Outcome.SOLD and hock.panel.ledger.line(sword_id) == null and sword_line.leaving(), "确认: sold, its line leaves")
	check(hock.panel.feedback.visible and hock.panel.feedback.get_index() < hock.panel.ledger.get_index(), "what the sale did is written over the lines")
	hock.refresh()
	hock.panel.confirm_button.pressed.emit()
	receipt = ActionFeedback.of(hock.panel.feedback)
	var gained: ActionFeedback = ActionFeedback.of(hock.panel.holdings)
	check(receipt != null and receipt.success and gained != null and gained.amount == quote.actual_payout, "the payout once, even after refresh and a second confirm")
	TestFeel.restore()
	hud.dismiss_current_panel()
	await _frames(tree, 2)
	check(not layout.frame.visible and not hock.panel.visible and not hud.interaction_open(), "back: the popup closes with its one page")
	# Opened by the service alone (no popup): the frame, as it was.
	hock.interact()
	check(layout.frame.visible and layout.page() == null and not hud.interaction_open() and hock.panel.value_button.is_visible_in_tree() and not hock.panel.ledger.visible, "by itself: the frame with 估价 and 卖断…")
	var parts: Array[String] = []
	for child: Node in hock.panel.get_node("Rows").get_children():
		parts.append(String(child.name))
	check(parts.slice(-3) == ["SaleConfirm", "Feedback", "Close"], "by itself after a visit on paper: the question, the result, 关闭 at the end as before (%s)" % [parts])
	check(hock.panel.value_button.has_focus(), "by itself: the focus on 估价, as before")
	hock.close_panel()
	await _frames(tree, 2)
	session.queue_free()
	await tree.process_frame
