extends "res://tests/runtime/city_doors_test.gd"

## 京师·茶馆 uses the same door, money, choice and log fixtures as the street outside.
const HALL: StringName = &"city.teahouse"
const ENTRY: StringName = &"city.teahouse.entry"
const BROKER: StringName = &"city.teahouse.broker"


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	var session: WorldSessionController = await _session(tree)
	await _tea(tree, session)
	await _lodge(tree, session)
	session.free()
	await tree.process_frame
	await _titles(tree)
	_readings()
	TestDay.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _tea(tree: SceneTree, session: WorldSessionController) -> void:
	session.wait_until_phase([&"morning"])
	var map: WorldMapController = await _enter(tree, session, HALL, ENTRY)
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	_check(map != null and _keeper(session, "tea_host") != null, "姚添水 inside")
	if map == null:
		return
	Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.COIN, 400, &"000-tea")
	# A 两 of silver beside the coins (TEST-ONLY: what this suite has always carried).
	Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.SILVER, 1, &"000-tea-silver")
	var coins: int = _value(session)
	state.recovery.water = 0
	await _use(tree, map, &"city.westdoor1.tea", HALL, false)
	_check(await _choose(tree, ui, "现沏"), "fine tea offered")
	_close_box(ui)
	_check(state.recovery.water == 60 and _value(session) == coins - 10, "ten wen for fresh tea")
	await _use(tree, map, BROKER, HALL, false)
	_check(await _choose(tree, ui, "例监生"), "broker offers the cheapest title")
	_check(await _donate(tree, ui, "例监生"), "asked first, then 捐")
	_close_box(ui)
	_check(not state.marks.has("捐了官") and _value(session) == coins - 10, "short of silver: no title or debit")
	await _use(tree, map, &"city.teahouse.story", HALL, false)
	_check(await _choose(tree, ui, "说一段"), "ask for a legend")
	_close_box(ui)
	_check(state.marks.has("reading/legends/1"), "heard the first excerpt")
	state.marks["安葬无名人"] = 1
	await _use(tree, map, &"city.teahouse.story", HALL, false)
	_check(await _choose(tree, ui, "讲讲"), "ask for an anonymous tale")
	_close_box(ui)
	_check(state.marks.has("reading/tales/1"), "the storyteller knows the burial")
	await _buy(tree, session, map, "tea_host", "邸报", 5)
	var paper: StringName = _carried(session, &"native:city/gazette")
	map = await _enter(tree, session, &"city.westdoor1", &"city.westdoor1.teahouse_return")
	await _use(tree, map, &"city.westdoor1.gazette", &"city.westdoor1")
	_check(state.journal.has("city.press/issue0"), "press recorded as lore")
	var count: int = state.journal.size()
	await _use(tree, map, &"city.southdoor.gazette", &"city.southdoor")
	_check(state.journal.size() == count, "second board, same edition")
	state.marks["中了武状元"] = 1
	_check(map.act_with_item(paper) and state.journal.has("city.press/issue12"), "the carried copy updates at reading")
	_close_box(ui)
	await _use(tree, map, &"city.bridge.ink", &"city.bridge")
	_check(_said(_recent(ui, 5), "还缺一副笔墨"), "no ink, no writing")
	await _buy(tree, session, map, "brush_keeper", "笔墨", 30)
	var brush: StringName = _carried(session, &"native:city/brush_ink")
	var pawn: HockshopService = map.service(&"city.street12.hockshop") as HockshopService
	_check(not brush.is_empty() and map.place_player(&"city.street12", MapPlaces.service_spot(map, pawn.service_id())), "take the brush to the pawnshop")
	await _settle(tree)
	var before: int = _value(session)
	pawn.interact()
	pawn.select_item(brush)
	pawn.request_confirmation()
	pawn.confirm_sale()
	pawn.close_panel()
	_check(_value(session) == before + 24 and _carried(session, &"native:city/brush_ink").is_empty(), "ink can be sold")
	await _use(tree, map, &"city.bridge.ink", &"city.bridge")
	_check(not ui.is_asking() and not state.marks.has("题壁/city.bridge"), "no writing after the sale")
	await _buy(tree, session, map, "brush_keeper", "笔墨", 30)
	await _use(tree, map, &"city.bridge.ink", &"city.bridge", false)
	_check(_index(ui, "我来击鼓") < 0 and await _choose(tree, ui, "石上留名"), "only lines the player has earned")
	_close_box(ui)
	_check(not _carried(session, &"native:city/brush_ink").is_empty(), "writing keeps the replacement brush")
	map = await _enter(tree, session, HALL, ENTRY)
	await _use(tree, map, &"city.teahouse.chat", HALL)
	_check(_said(_recent(ui, 5), "荒山葬骨难"), "the guest quotes what was written")


func _lodge(tree: SceneTree, session: WorldSessionController) -> void:
	var ids: Array[StringName] = [&"city.street16.trader2.1", &"city.street10.trader3.1"]
	var merchants: Array[NpcRuntimeState] = []
	for point: StringName in ids:
		merchants.append(MapPlaces.npc_at(session, point))
	session.wait_until_phase([&"midnight"])
	var map: WorldMapController = await _enter(tree, session, &"city.inn", &"city.inn.entry")
	for i: int in ids.size():
		_check(map.npcs.npc_at_point(ids[i]) == merchants[i] and merchants[i].exists_in_map and session.world_map_of(CITY).npcs.npc_at_point(ids[i]) == null, "same traveller inside: %s" % ids[i])
	for point: StringName in ids:
		_check(session.bring_npc_home(point, session.world_map_of(CITY)) == null, "a street reset leaves the guest asleep")
	var snapshot: GameSaveSnapshot = Work.capture(session)
	_check(snapshot != null, "can save while the traders lodge")
	if snapshot != null:
		var restore: OldPineWorldRestoreResult = OldPineWorldRestoreService.build_candidate(snapshot, tree.root)
		_check(restore.succeeded(), "Continue in the inn")
		if restore.succeeded():
			var again: WorldSessionController = restore.candidate
			_check(again.activate_restore_candidate(), "activate inn")
			for i: int in ids.size():
				var trader: NpcRuntimeState = again.world_map_of(&"city.inn_hall").npcs.npc_at_point(ids[i])
				_check(trader != null and trader.character_id == merchants[i].character_id and again.world_map_of(CITY).npcs.npc_at_point(ids[i]) == null, "no double after Continue")
			again.free()
			await tree.process_frame
	var ui: SharedGameplayUI = session.shared_ui()
	await _use(tree, map, &"city.westdoor2.lodge", &"city.inn", false)
	_check(await _choose(tree, ui, "「住。」"), "rent the room")
	_close_box(ui)
	await _settle(tree)
	_check(session.day_phase_id() == &"dawn" and session.active_map_id() == &"city.inn_upstairs", "awake upstairs at dawn")
	_check(session.player_runtime().state.marks.has("reading/night/1"), "one night story")
	session.wait_until_phase([&"morning"])
	await _enter(tree, session, &"city.westdoor2", &"city.westdoor2.inn_return")
	for i: int in ids.size():
		_check(session.world_map_of(CITY).npcs.npc_at_point(ids[i]) == merchants[i] and merchants[i].exists_in_map and map.npcs.npc_at_point(ids[i]) == null, "back on the street: %s" % ids[i])


func _titles(tree: SceneTree) -> void:
	var prices: Dictionary = {"例监生": 10000, "八品顶戴": 30000, "员外郎衔": 80000}
	for title: String in prices:
		var session: WorldSessionController = await _session(tree)
		var map: WorldMapController = await _enter(tree, session, HALL, ENTRY)
		var ui: SharedGameplayUI = session.shared_ui()
		var player: WorldPlayerRuntimeState = session.player_runtime()
		Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.GOLD, 10, &"000-title")
		var original: String = player.facts.title
		var before: int = _value(session)
		await _use(tree, map, BROKER, HALL, false)
		_check(await _choose(tree, ui, title), title)
		# DECISIONS「问话先不认键」: the three ranks cost a hundred 两 or more and the 帖子 goes in once,
		# so each is asked first, 取消 under the key: nothing is paid by pressing on.
		_check(ui.is_asking() and ui.confirm_prompt.message.text.contains(title) and ui.confirm_prompt.message.text.contains("只递一回") and ui.confirm_prompt.confirm_button.text == "捐", "%s: asked first, the cost and the once-only said: %s" % [title, ui.confirm_prompt.message.text])
		_check(tree.root.gui_get_focus_owner() == ui.confirm_prompt.cancel_button and _value(session) == before and not player.state.marks.has("捐了官"), "%s: 取消 has the focus, nothing paid yet" % title)
		ui.confirm_prompt.cancel_button.pressed.emit()
		await _settle(tree)
		_check(ui.is_asking() and _index(ui, title) >= 0 and _value(session) == before and not player.state.marks.has("捐了官"), "%s: 取消 goes back to the three ranks, nothing paid" % title)
		_check(await _choose(tree, ui, title) and await _donate(tree, ui, title), "%s: chosen again and 捐" % title)
		_check(player.facts.title == original and player.state.marks.has("捐了官") and not player.state.marks.has("尚书"), "no forced title or access to 府")
		_check(_value(session) == before - int(prices[title]) and DeedLog.done(player.state, "在京师捐了个" + title), "paid once and recorded")
		_check(await _choose(tree, ui, "仍用"), "decline title")
		_close_box(ui)
		await _use(tree, map, BROKER, HALL, false)
		_check(await _choose(tree, ui, "挂上"), "change mind")
		_close_box(ui)
		_check(player.facts.title == title and _value(session) == before - int(prices[title]), "wear for free")
		var greeting: String = GameContent.catalog().greeting_for(&"city.npc.guard", player.state, session.quest_condition_test())
		_check(greeting.contains("老爷"), "guard recognises the title")
		session.free()
		await tree.process_frame


## The rank's own question (钱经手's 捐官: the cost, 帖子只递一回) answered 捐.
func _donate(tree: SceneTree, ui: SharedGameplayUI, title: String) -> bool:
	if not ui.is_asking() or not ui.confirm_prompt.message.text.contains(title) or ui.confirm_prompt.confirm_button.text != "捐":
		return false
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	return true


func _readings() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var state := CharacterState.new()
	var holds: Callable = func(entry: JournalEntryDefinition) -> bool: return JournalLog.holds(entry, state, {}, {})
	for i: int in 6:
		_check(catalog.read_series("legends", state, holds).size() > 1 and state.marks.has("reading/legends/%d" % (i + 1)), "different excerpt")
	_check(catalog.read_series("legends", state, holds).size() == 1, "out of old stories")
	state.journal["choyin.general/farmer"] = 1
	for i: int in 5:
		_check(catalog.read_series("night", state, holds).size() == 1, "one unfamiliar place")
	_check(catalog.read_series("night", state, holds).is_empty() and not state.marks.has("reading/night/1"), "no repeats or familiar clues")
	state.marks["帮了货郎"] = 1
	state.marks["post/pedlar"] = ReadingDefinition.postmark(state)
	_check(not catalog.read_series("post", state, holds)[0].contains("红线"), "letter takes time")
	state.quests["main.chapter1#done"] = 1
	_check(catalog.greeting_for(&"snow.npc.post_officer", state, holds).contains("有你的信"), "杜宽 mentions the letter")
	_check(catalog.read_series("post", state, holds)[0].contains("红线") and not catalog.read_series("post", state, holds)[0].contains("红线"), "letter once")
	_check(catalog.read_series("press", state, holds)[0].contains("老松岭"), "latest edition after the chapter")


func _buy(tree: SceneTree, session: WorldSessionController, map: WorldMapController, key: String, goods: String, price: int) -> void:
	var keeper: NpcRuntimeState = _keeper(session, key)
	var vendor: VendorService = _vendor(map, keeper)
	_check(vendor != null, "vendor for %s" % goods)
	if vendor == null:
		return
	var zone: StringName = keeper.world_location().zone_id
	var at: Vector2 = map.runtime_body_for_character(keeper.character_id).global_position
	_check(map.place_player(zone, MapPlaces.spot(map, zone, at + Vector2(0, 46), 72.0)), "at %s" % key)
	await _settle(tree)
	var before: int = _value(session)
	vendor.interact()
	var result: VendorPurchaseResult = vendor.request_purchase(goods)
	_check(result.delivered and _value(session) == before - price, "bought %s for %d (%s)" % [goods, price, VendorPurchaseResult.Outcome.keys()[result.outcome]])
	session.shared_ui().dismiss_current_panel()
	await _settle(tree)
