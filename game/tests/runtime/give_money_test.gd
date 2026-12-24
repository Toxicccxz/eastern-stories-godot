extends RefCounted

## DECISIONS「多给先问」 (全项目复查 2026-12): on the 给予 page money starts at one, not the whole
## purse; a gift of more money than the NPC asks is said first with both sums above 确认给予
## (NpcObjectRule.money_over()): a toll, a fee, a price, what is still owed of a sum paid in parts
## (the 军营's 大队长). Never where the gift comes back or its size is the point, nor of a sum
## taken only exactly (the 后备兵's three hundred taels). Too little is said first where the NPC
## answers it by more than handing it back (money_short(): the 卧龙岗强盗 attacks, 沈万年 will not
## deal again). All of it on the page a player gives from (SharedUiInventory.open_give(): the
## 背包's own give_item() has no caller in play). TEST-ONLY fixtures are marked.
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const Finance := preload("res://tests/runtime/snow_finance_test.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const MapPlaces := preload("res://tests/support/map_places.gd")
const TEACHER: StringName = &"snow.school.teacher.1.character"
const DART: StringName = &"es2:obj/example/dart"

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_rule()
	var session: WorldSessionController = Work.create_session(tree)
	await tree.process_frame
	session.set_process(false)
	session.configure_npc_ambience_random_source(SouthRoad.Still.new()) # TEST-ONLY: nobody chats or wanders
	for frame: int in range(5):
		await tree.process_frame
	await _test_page(tree, session)
	await _test_owed(tree, session)
	await _test_short(tree, session)
	session.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures}


## The rule, on the shipped NPCs: what each asks, read from its own accept_object() rules.
func _test_rule() -> void:
	# A toll, a fee, a price: the sum the rule asks, whatever more is offered.
	var asked: Dictionary[StringName, Array] = {
		&"snow.npc.teacher": [3700, 500], &"native.npc.pass_gate_soldier": [3700, 500], &"native.npc.luca": [3700, 2000],
		&"city.npc.shangshu.guard": [80000, 30000], &"oldpine.npc.bandit_guard": [3700, 1000], &"cloud.npc.gangster": [200000, 100000],
		&"cloud.npc.boater": [100, 2], &"canyon.npc.adviser": [3700, 800],
	}
	for npc_id: StringName in asked:
		var over: NpcObjectRule.Over = _over(npc_id, asked[npc_id][0])
		_check(over != null and over.sum == asked[npc_id][1] and over.paid == 0, "%s offered %d 文 asks %d: %s" % [npc_id, asked[npc_id][0], asked[npc_id][1], "nothing" if over == null else str(over.sum)])
		_check(_over(npc_id, asked[npc_id][1]) == null, "%s: the very sum is not over" % npc_id)
	# 店小二 has no least sum of his own: under ten taels he puts it back down, so ten is what he asks.
	_check(_over(&"city.npc.waiter", 3700) != null and _over(&"city.npc.waiter", 3700).sum == 1000 and _over(&"city.npc.waiter", 500) == null, "店小二: ten taels asked; less lands at the giver's feet, nothing over")
	# 沈万年 sells the 蒙汗药 for ten taels to one he told of it; anybody else's money he just takes.
	var knows: Dictionary[String, int] = {"can_buy_drug": 1}
	_check(_over(&"green.npc.shen", 3700, knows) != null and _over(&"green.npc.shen", 3700, knows).sum == 1000 and _over(&"green.npc.shen", 3700) == null, "沈万年: ten taels for the drug; a plain gift is whatever it is")
	# Too little comes back (a refusal): nothing to ask about.
	for npc_id: StringName in [&"snow.npc.teacher", &"native.npc.pass_gate_soldier", &"native.npc.luca", &"oldpine.npc.bandit_guard"]:
		_check(_over(npc_id, 100) == null, "%s: a single tael is handed back, nothing over" % npc_id)
	# Paid already: what comes now is a gift, any sum of it.
	var paid_marks: Dictionary[StringName, String] = {&"snow.npc.teacher": "魏无极", &"native.npc.pass_gate_soldier": "过了关门", &"oldpine.npc.bandit_guard": "老松寨的过路钱", &"city.npc.shangshu.guard": "尚书"}
	for npc_id: StringName in paid_marks:
		var marks: Dictionary[String, int] = {paid_marks[npc_id]: 1}
		_check(_over(npc_id, 80000, marks) == null, "%s paid before: a gift, not a sum asked" % npc_id)
	# A donation and a bet: the size is the point.
	_check(_over(&"snow.npc.keeper", 3700) == null and _over(&"cloud.npc.monk", 3700) == null and _over(&"cloud.npc.judge", 300) == null and _over(&"cloud.npc.judge", 3700) == null, "the 功德箱, the 化缘和尚, the 宝官: never over")
	# The 大队长 takes his thirty taels in parts: what is still owed is what he asks.
	var none: Dictionary[String, int] = {}
	var ten_paid: Dictionary[String, int] = {NpcObjectRule.tally_key("军营"): 1000}
	var first: NpcObjectRule.Over = _over(&"canyon.npc.captain", 3700, none, none)
	_check(first != null and first.sum == 3000 and first.paid == 0, "大队长, nothing paid: thirty asked of thirty-seven")
	var later: NpcObjectRule.Over = _over(&"canyon.npc.captain", 3700, none, ten_paid)
	_check(later != null and later.sum == 2000 and later.paid == 1000, "大队长, ten paid: twenty still owed of thirty-seven: %s" % ["nothing" if later == null else "%d/%d" % [later.sum, later.paid]])
	_check(_over(&"canyon.npc.captain", 2000, none, ten_paid) == null and _over(&"canyon.npc.captain", 1500, none, ten_paid) == null, "大队长: what is owed, or a part of it, is not over")
	var listed: Dictionary[String, int] = {"军营": 1}
	_check(_over(&"canyon.npc.captain", 3700, listed) == null, "大队长, listed: a gift")
	# The 后备兵 trades his 印鉴 for three hundred taels and no other sum: more is not "more than
	# he asks", it is no deal (handed back before the real 印鉴 went, kept for nothing after).
	_check(_over(&"canyon.npc.seller", 30100) == null and _over(&"canyon.npc.seller", 30000) == null and _over(&"canyon.npc.seller", 100) == null, "后备兵: three hundred and one taels are not over three hundred")
	var checked: Dictionary[StringName, bool] = {&"check": true}
	_check(_over(&"canyon.npc.seller", 30100, none, none, checked) == null, "后备兵 after the real 印鉴: he keeps any sum for nothing")
	# The offer is as it was after the look.
	var rules: Array[NpcObjectRule] = GameContent.catalog().npc(&"snow.npc.teacher").dealings().object_rules
	var offer := NpcObjectRule.Offer.new(3700)
	_check(NpcObjectRule.money_over(rules, offer).sum == 500 and offer.value == 3700 and NpcObjectRule.decide(rules, offer) == rules[1], "the offer keeps its sum")
	# Everybody: what is over is less than what was offered, a sum the rules name, and the least
	# with the same answer.
	var looked: int = 0
	var short: Array[StringName] = []
	for npc: NpcDefinition in GameContent.catalog().npcs():
		var own: Array[NpcObjectRule] = npc.dealings().object_rules
		if own.is_empty():
			continue
		looked += 1
		for value: int in [100, 3700, 1000000]:
			var over: NpcObjectRule.Over = NpcObjectRule.money_over(own, NpcObjectRule.Offer.new(value))
			if over != null and not (over.sum > 1 and over.sum < value and own.any(func(rule: NpcObjectRule) -> bool: return rule.accept and (rule.value_at_least - rule.tallied(none) == over.sum or rule.value_at_most + 1 == over.sum))):
				_check(false, "%s offered %d: %d is no sum its rules name" % [npc.definition_id, value, over.sum])
			# The lesser sum gets the very answer the offer gets, and one coin less does not.
			if over != null:
				var whole: NpcObjectRule = NpcObjectRule.decide(own, NpcObjectRule.Offer.new(value))
				if NpcObjectRule.decide(own, NpcObjectRule.Offer.new(over.sum)) != whole or NpcObjectRule.decide(own, NpcObjectRule.Offer.new(over.sum - 1)) == whole:
					_check(false, "%s offered %d: %d is not the least sum with the same answer" % [npc.definition_id, value, over.sum])
			# Too little that costs: a refusal that does more than hand it back, where more is taken.
			if NpcObjectRule.money_short(own, NpcObjectRule.Offer.new(value)):
				short.append(npc.definition_id)
				var refusal: NpcObjectRule = NpcObjectRule.decide(own, NpcObjectRule.Offer.new(value))
				_check(refusal != null and not refusal.accept and refusal.costs_giver(), "%s offered %d: short only where the refusal costs" % [npc.definition_id, value])
	_check(looked > 40, "every NPC that takes things was looked at: %d" % looked)
	# With no mark and no temp, the one who punishes too little is the 卧龙岗强盗 (ten taels of gold).
	_check(short.has(&"cloud.npc.gangster") and not short.has(&"snow.npc.teacher") and not short.has(&"green.npc.shen"), "who turns on a stranger for too little: %s" % [short])
	_check(_short(&"cloud.npc.gangster", 10000) and _short(&"cloud.npc.gangster", 99999) and not _short(&"cloud.npc.gangster", 100000) and not _short(&"cloud.npc.gangster", 200000), "卧龙岗强盗: anything under ten taels of gold is short, ten and more are not")
	var let_by: Dictionary[String, int] = {"强盗": 1}
	_check(not _short(&"cloud.npc.gangster", 100, let_by), "卧龙岗强盗 paid before: any sum is a gift")
	# 沈万年 turns on one he told the price to (想骗我啊?, the marks gone); a stranger's coin he just takes.
	_check(_short(&"green.npc.shen", 100, knows) and _short(&"green.npc.shen", 999, knows) and not _short(&"green.npc.shen", 1000, knows) and not _short(&"green.npc.shen", 100), "沈万年: under ten taels is short for one who may buy; never for a stranger")
	# Handed back and nothing more: not short, however little.
	for npc_id: StringName in [&"snow.npc.teacher", &"native.npc.pass_gate_soldier", &"native.npc.luca", &"oldpine.npc.bandit_guard", &"canyon.npc.captain", &"canyon.npc.seller"]:
		_check(not _short(npc_id, 100), "%s: a single tael comes back, and that is all" % npc_id)
	# The offer is as it was after this look too.
	var toll := NpcObjectRule.Offer.new(10000)
	var robber: Array[NpcObjectRule] = GameContent.catalog().npc(&"cloud.npc.gangster").dealings().object_rules
	_check(NpcObjectRule.money_short(robber, toll) and toll.value == 10000, "the offer keeps its sum")


## The 给予 page before 魏无极 (five taels for his lessons): money starts at one; more than he
## asks is said above 确认给予 with both sums, as it is ticked, set and typed.
func _test_page(tree: SceneTree, session: WorldSessionController) -> void:
	var hud: SharedGameplayUI = session.shared_ui()
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var context: MoneyInventoryContext = Finance.session_context(session)
	var teacher: NpcRuntimeState = _find(session, TEACHER)
	_check(teacher != null, "魏无极 in his school")
	if teacher == null:
		return
	var map: WorldMapController = MapPlaces.enter(session, &"snow.school", teacher.spawn_point_id)
	_check(map != null and map.select_npc(teacher.character_id), "beside 魏无极")
	if map == null:
		return
	hud.refresh_live_state()
	# TEST-ONLY: thirty-seven taels, some coins and a dozen darts.
	var silver_had: int = Finance.amount(context, CurrencyDenomination.Value.SILVER)
	_stack(session, _money_id(CurrencyDenomination.Value.SILVER), 37 - silver_had)
	_stack(session, _money_id(CurrencyDenomination.Value.COIN), 250)
	var darts: StringName = _stack(session, DART, 12)
	for frame: int in range(2):
		await tree.process_frame
	var silver: PlayerInventoryRowProjection = _money_row(session, CurrencyDenomination.Value.SILVER)
	var coin: PlayerInventoryRowProjection = _money_row(session, CurrencyDenomination.Value.COIN)
	_check(silver != null and silver.amount == 37 and coin != null and coin.amount >= 250, "thirty-seven taels and some coins carried")
	if silver == null or coin == null:
		return
	silver = _money_row(session, CurrencyDenomination.Value.SILVER)
	hud.items.open_give()
	var give: GivePanel = hud.items.give_panel
	_check(give != null and give.is_visible_in_tree(), "the 给予 page")
	if give == null:
		return
	var silver_box: Button = give.pick_box(PlayerInventoryPanel.row_label(silver))
	var coin_box: Button = give.pick_box(PlayerInventoryPanel.row_label(_money_row(session, CurrencyDenomination.Value.COIN)))
	var dart_box: Button = give.pick_box(PlayerInventoryPanel.row_label(_row(session, darts)))
	_check(silver_box != null and coin_box != null and dart_box != null, "silver, coins and darts on the page: %s" % [give.labels()])
	if silver_box == null or coin_box == null or dart_box == null:
		return
	var silver_amount: SpinBox = silver_box.get_node("Amount") as SpinBox
	_check(int(silver_amount.value) == 1 and int(silver_amount.max_value) == 37, "silver starts at one of thirty-seven: %s" % silver_amount.value)
	_check(int((coin_box.get_node("Amount") as SpinBox).value) == 1, "coins start at one")
	_check(int((dart_box.get_node("Amount") as SpinBox).value) == 12, "a stack that is not money starts whole")
	silver_box.button_pressed = true
	_check(give.picks() == [[silver.item_instance_id, 1]] and give.warning_text().is_empty(), "one tael ticked: nothing to warn of (he hands it back): %s" % give.warning_text())
	silver_amount.value = 5
	_check(give.warning_text().is_empty(), "the five he asks: nothing to warn of")
	silver_amount.value = 37
	var warned: String = give.warning_text()
	_check(warned.contains("魏无极只要五两银子") and warned.contains("三十七两银子") and warned.contains("不会找还"), "all thirty-seven: both sums above 确认给予: %s" % warned)
	silver_amount.value = 6
	_check(give.warning_text().contains("魏无极只要五两银子") and give.warning_text().contains("你给的是六两银子"), "one tael too many is said too: %s" % give.warning_text())
	silver_amount.value = 5
	_check(give.warning_text().is_empty(), "back at five: the line goes")
	# A typed number counts as it is typed: before, it became the amount only as the click on
	# 确认给予 took the focus from the field, and the line showed with the gift already going.
	var field: LineEdit = silver_amount.get_line_edit()
	_check(silver_amount.update_on_text_changed, "the amount follows what is typed")
	field.text = "20"
	field.text_changed.emit("20")
	for frame: int in range(2):
		await tree.process_frame
	_check(int(silver_amount.value) == 20 and give.warning_text().contains("你给的是二十两银子") and Finance.amount(context, CurrencyDenomination.Value.SILVER) == 37, "20 typed, nothing clicked: the amount is twenty and the line says so: %s / %s" % [silver_amount.value, give.warning_text()])
	silver_amount.value = 5
	give.confirm_button.pressed.emit()
	for frame: int in range(2):
		await tree.process_frame
	_check(Finance.amount(context, CurrencyDenomination.Value.SILVER) == 32 and player.state.marks.has("魏无极"), "确认给予 with five: five gone, thirty-two kept")
	# A hundred taels and more to one who asks five: the two sums, not the plain question about a large sum.
	_stack(session, _money_id(CurrencyDenomination.Value.GOLD), 3 - Finance.amount(context, CurrencyDenomination.Value.GOLD))
	player.state.marks.erase("魏无极") # TEST-ONLY: not yet paid
	for frame: int in range(2):
		await tree.process_frame
	var gold: PlayerInventoryRowProjection = _money_row(session, CurrencyDenomination.Value.GOLD)
	hud._presentation_layout.close_panel()
	hud.items.open_give()
	var gold_box: Button = give.pick_box(PlayerInventoryPanel.row_label(gold))
	_check(gold_box != null, "gold on the page: %s" % [give.labels()])
	if gold_box == null:
		return
	var gold_amount: SpinBox = gold_box.get_node("Amount") as SpinBox
	gold_box.button_pressed = true
	_check(int(gold_amount.value) == 1 and give.warning_text().contains("魏无极只要五两银子") and give.warning_text().contains("你给的是一两黄金"), "one tael of gold is a hundred of silver: what he asks is said: %s" % give.warning_text())
	gold_amount.value = 3
	_check(give.warning_text().contains("魏无极只要五两银子") and give.warning_text().contains("三两黄金") and not give.warning_text().contains("确定把"), "three of gold: the two sums, not the plain question: %s" % give.warning_text())
	# Paid: a large gift is asked as before, plainly.
	player.state.marks["魏无极"] = 1
	gold_amount.value = 2
	_check(give.warning_text().begins_with("确定把") and give.warning_text().contains("二两黄金") and not give.warning_text().contains("只要"), "paid: the plain question about a large sum: %s" % give.warning_text())
	hud._presentation_layout.close_panel()


## The 军营's 大队长 with ten taels paid before: the page says what was paid and what is owed.
func _test_owed(tree: SceneTree, session: WorldSessionController) -> void:
	var hud: SharedGameplayUI = session.shared_ui()
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var context: MoneyInventoryContext = Finance.session_context(session)
	var captain: NpcRuntimeState = _of(session, &"canyon.npc.captain")
	_check(captain != null, "大队长 in the camp")
	if captain == null:
		return
	var camp: WorldMapController = MapPlaces.enter(session, &"canyon.camp6", captain.spawn_point_id)
	_check(camp != null and camp.select_npc(captain.character_id), "beside 大队长")
	if camp == null:
		return
	hud.refresh_live_state()
	player.state.marks.erase("军营")
	player.state.counters[NpcObjectRule.tally_key("军营")] = 1000 # TEST-ONLY: ten taels paid before
	var silver: PlayerInventoryRowProjection = _money_row(session, CurrencyDenomination.Value.SILVER)
	_check(silver != null and silver.amount == 32, "thirty-two taels left")
	if silver == null:
		return
	hud.items.open_give()
	var give: GivePanel = hud.items.give_panel
	var silver_box: Button = give.pick_box(PlayerInventoryPanel.row_label(silver))
	_check(give.is_visible_in_tree() and silver_box != null, "the 给予 page before 大队长: %s" % [give.labels()])
	if silver_box == null:
		return
	var amount: SpinBox = silver_box.get_node("Amount") as SpinBox
	silver_box.button_pressed = true
	_check(give.warning_text().is_empty(), "one tael toward what is owed: nothing to say")
	amount.value = 32
	var said: String = give.warning_text()
	_check(said.contains("你已经交过十两银子") and said.contains("只差二十两银子") and said.contains("三十二两银子"), "paid in parts: what was paid, what is owed, what is offered: %s" % said)
	amount.value = 20
	_check(give.warning_text().is_empty(), "the twenty owed: nothing to say")
	give.confirm_button.pressed.emit()
	for frame: int in range(2):
		await tree.process_frame
	_check(Finance.amount(context, CurrencyDenomination.Value.SILVER) == 12 and player.state.marks.get("军营", 0) == 1, "the twenty owed given: listed, twelve kept")
	hud._presentation_layout.close_panel()


## The 卧龙岗强盗 asks ten taels of gold and falls on whoever hands him less: with money starting at
## one, the page says so before the gift; the ten are not spoken of, and more than ten is.
func _test_short(tree: SceneTree, session: WorldSessionController) -> void:
	var hud: SharedGameplayUI = session.shared_ui()
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var context: MoneyInventoryContext = Finance.session_context(session)
	var robber: NpcRuntimeState = _of(session, &"cloud.npc.gangster")
	_check(robber != null, "the 卧龙岗强盗 on his hill")
	if robber == null:
		return
	var hill: WorldMapController = MapPlaces.enter(session, robber.world_location().zone_id, robber.spawn_point_id) # TEST-ONLY
	_check(hill != null and hill.select_npc(robber.character_id) and hill.selected_npc_takes_gifts(), "beside the 强盗")
	if hill == null:
		return
	hud.refresh_live_state()
	player.state.marks.erase("强盗")
	_stack(session, _money_id(CurrencyDenomination.Value.GOLD), 12 - Finance.amount(context, CurrencyDenomination.Value.GOLD))
	for frame: int in range(2):
		await tree.process_frame
	var gold: PlayerInventoryRowProjection = _money_row(session, CurrencyDenomination.Value.GOLD)
	_check(gold != null and gold.amount == 12, "twelve taels of gold carried")
	if gold == null:
		return
	hud.items.open_give()
	var give: GivePanel = hud.items.give_panel
	var gold_box: Button = give.pick_box(PlayerInventoryPanel.row_label(gold))
	_check(give.is_visible_in_tree() and gold_box != null, "the 给予 page before the 强盗: %s" % [give.labels()])
	if gold_box == null:
		return
	var amount: SpinBox = gold_box.get_node("Amount") as SpinBox
	gold_box.button_pressed = true
	var said: String = give.warning_text()
	_check(int(amount.value) == 1 and said.contains("一两黄金不够数") and said.contains("卧龙岗强盗") and said.contains("翻脸") and not said.contains("十两"), "one tael ticked: too little, and what that costs, without his sum: %s" % said)
	amount.value = 9
	_check(give.warning_text().contains("九两黄金不够数"), "nine: still too little: %s" % give.warning_text())
	amount.value = 10
	said = give.warning_text()
	_check(not said.contains("不够数") and not said.contains("只要") and said.contains("确定把十两黄金送给卧龙岗强盗吗"), "the ten he asks: only what any gift of that worth is asked: %s" % said)
	amount.value = 12
	_check(give.warning_text().contains("卧龙岗强盗只要十两黄金") and give.warning_text().contains("十二两黄金"), "all twelve: both sums: %s" % give.warning_text())
	amount.value = 10
	give.confirm_button.pressed.emit()
	for frame: int in range(2):
		await tree.process_frame
	_check(Finance.amount(context, CurrencyDenomination.Value.GOLD) == 2 and player.state.marks.get("强盗", 0) == 1 and not session.combat_encounter_coordinator().has_active_encounter(), "ten given: the toll paid, two kept, no fight")
	hud._presentation_layout.close_panel()


func _over(npc_id: StringName, value: int, marks: Dictionary[String, int] = {}, counters: Dictionary[String, int] = {}, flags: Dictionary[StringName, bool] = {}) -> NpcObjectRule.Over:
	var npc: NpcDefinition = GameContent.catalog().npc(npc_id)
	if npc == null:
		_check(false, "no NPC %s" % npc_id)
		return null
	var offer := NpcObjectRule.Offer.new(value, &"", 0, flags, marks)
	offer.giver_counters = counters
	return NpcObjectRule.money_over(npc.dealings().object_rules, offer)


func _short(npc_id: StringName, value: int, marks: Dictionary[String, int] = {}) -> bool:
	var npc: NpcDefinition = GameContent.catalog().npc(npc_id)
	if npc == null:
		_check(false, "no NPC %s" % npc_id)
		return false
	return NpcObjectRule.money_short(npc.dealings().object_rules, NpcObjectRule.Offer.new(value, &"", 0, {}, marks))


func _money_id(denomination: CurrencyDenomination.Value) -> StringName:
	return GameContent.catalog().currency_item(denomination).item_definition_id


func _money_row(session: WorldSessionController, denomination: CurrencyDenomination.Value) -> PlayerInventoryRowProjection:
	var definition_id: StringName = _money_id(denomination)
	for row: PlayerInventoryRowProjection in session.player_inventory_rows():
		if row.item_definition_id == definition_id:
			return row
	return null


func _row(session: WorldSessionController, id: StringName) -> PlayerInventoryRowProjection:
	for row: PlayerInventoryRowProjection in session.player_inventory_rows():
		if row.item_instance_id == id:
			return row
	return null


## The first NPC of a definition, on whichever map it stands.
func _of(session: WorldSessionController, definition_id: StringName) -> NpcRuntimeState:
	for map: WorldMapController in session.world_maps():
		for npc: NpcRuntimeState in map.npc_runtimes():
			if npc.definition().definition_id == definition_id and npc.exists_in_map:
				return npc
	return null


## The NPC of a character id, on whichever map it stands (the buildings are maps of their own).
func _find(session: WorldSessionController, character_id: StringName) -> NpcRuntimeState:
	for map: WorldMapController in session.world_maps():
		var npc: NpcRuntimeState = map.find_resident_npc(character_id)
		if npc != null:
			return npc
	return null


## TEST-ONLY: `amount` more of `definition_id` in the player's hands, in the stack they carry of it.
func _stack(session: WorldSessionController, definition_id: StringName, amount: int) -> StringName:
	var context: MoneyInventoryContext = Finance.session_context(session)
	var content: ItemContentDefinition = GameContent.catalog().item(definition_id)
	var allocation: SessionItemIdAllocationResult = session.item_id_allocator().allocate(context.inventory)
	var item := ItemInstance.new(allocation.item_instance_id, definition_id)
	assert(context.inventory.register_item(item, 0))
	assert(context.index.register_snapshot(item))
	var destination := InventoryTransferDestination.new(context.endpoint(), true, true, 1000000)
	assert(CombinedStackService.register_stack(context.stacks, context.inventory, item, content.stack_definition(), amount).accepted)
	var merged: CombinedStackMergeResult = CombinedStackService.transfer_and_merge(context.stacks, context.inventory, item.item_instance_id, destination, null, null, context.owner)
	assert(context.index.forget_destroyed_snapshots(merged.absorbed_instance_ids, context.inventory))
	return merged.surviving_instance_id


func _check(condition: bool, label: String) -> bool:
	_count += 1
	if not condition:
		_failures.append(label)
	return condition
