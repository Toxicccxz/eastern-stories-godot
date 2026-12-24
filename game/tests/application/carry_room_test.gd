extends RefCounted

## DECISIONS「拿不动就不收钱」: before money moves, whether the player can carry what they get
## (CarryRoom). The answer uses pay()'s own arithmetic; a refusal moves nothing; a purchase or an
## exchange with room behaves as before; the ledgers stay whole (no coin lost, no item ownerless).

const Finance := preload("res://tests/runtime/snow_finance_test.gd")
const Dumpling := preload("res://tests/runtime/snow_dumpling_test.gd")
const COIN = CurrencyDenomination.Value.COIN
const SILVER = CurrencyDenomination.Value.SILVER
const GOLD = CurrencyDenomination.Value.GOLD

var assertions: int = 0
var failures: Array[String] = []


func run_all(_tree: SceneTree) -> Dictionary[String, Variant]:
	_amounts_after_matches_pay()
	_weight_paid()
	_fits_change()
	_purchase_ledger()
	_exchange_ledger()
	_purse_that_cannot_pay_exactly()
	_coins_alone_buy()
	return {"assertions": assertions, "failures": failures}


## amounts_after() is pay()'s arithmetic: what pay() leaves when it completes, empty when not.
func _amounts_after_matches_pay() -> void:
	var mismatches: Array[String] = []
	for gold: int in [0, 1, 2]:
		for silver: int in [0, 1, 3, 150]:
			for coin: int in [0, 1, 37, 99, 250]:
				for price: int in [1, 15, 99, 100, 101, 250, 9999, 10000, 10037, 20350]:
					var f: Finance.Fixture = Finance.amounts(gold, silver, coin)
					var planned: Array[int] = MoneyPaymentService.amounts_after(MoneyPaymentService.held_amounts(f.context), price)
					var paid: MoneyPaymentResult = MoneyPaymentService.pay(f.context, price)
					var after: Array[int] = [Finance.amount(f.context, GOLD), Finance.amount(f.context, SILVER), Finance.amount(f.context, COIN)]
					if paid.succeeded() != not planned.is_empty() or (paid.succeeded() and planned != after):
						mismatches.append("%s pays %d: planned %s, pay %s %s" % [[gold, silver, coin], price, planned, paid.outcome, after])
	check(mismatches.is_empty(), "amounts_after() is pay()'s arithmetic: " + str(mismatches.slice(0, 5)))


## The weight pay() takes off: coins 1 each, silver and gold 37.
func _weight_paid() -> void:
	var f: Finance.Fixture = Finance.amounts(0, 1, 100)
	check(CarryRoom.weight_paid(f.context, 15) == 15, "15 文 from 100 coins: 15")
	check(CarryRoom.weight_paid(f.context, 150) == 37 + 50, "a silver and 50 coins: 87")
	check(CarryRoom.weight_paid(f.context, 1000) == 0, "not affordable: nothing paid")
	check(Finance.amount(f.context, COIN) == 100 and Finance.amount(f.context, SILVER) == 1, "asking moves nothing")


## Within the limit after, or no heavier than before.
func _fits_change() -> void:
	var f: Finance.Fixture = Finance.amounts(0, 0, 100)
	Finance.ballast(f.context, 900)
	check(CarryRoom.fits_change(f.context, 0, 1000) and not CarryRoom.fits_change(f.context, 1, 1000), "at the limit: nothing more")
	check(CarryRoom.fits_change(f.context, -50, 900), "over the limit already: lighter still allowed")
	check(not CarryRoom.fits_change(f.context, 10, 900), "over the limit already: heavier refused")
	check(CarryRoom.fits_after_paying(f.context, 15, 15, 1000) and not CarryRoom.fits_after_paying(f.context, 15, 16, 1000), "what is paid makes room")


## A purchase: refused at the limit with nothing moved; with room, the price taken once and the
## goods in the player's hands; the items registered are exactly the player's and the index's.
func _purchase_ledger() -> void:
	for room: int in [0, 1000]:
		var f: Finance.Fixture = Finance.amounts(0, 1, 100)
		Finance.ballast(f.context, 2000)
		var foods: FoodCollection = FoodCollection.new()
		var before_ids: Array[StringName] = f.context.inventory.registered_item_ids()
		var carried: int = CarryRoom.carried(f.context)
		var result: VendorPurchaseResult = Dumpling.buy_dumpling(f.context, foods, f.allocator, carried - 15 + 80 - 1 + room)
		if room == 0:
			check(result.outcome == VendorPurchaseResult.Outcome.TOO_HEAVY and not result.paid and not result.delivered, "a purchase that would not fit is refused")
			check(Finance.amount(f.context, COIN) == 100 and Finance.amount(f.context, SILVER) == 1 and f.context.inventory.registered_item_ids() == before_ids, "refused: no coin taken, nothing made")
			check(f.allocator.next_dynamic_sequence == 1 and foods.instance_ids().is_empty(), "refused: no ID, no food state")
		else:
			check(result.delivered and Finance.amount(f.context, COIN) == 85, "with room: 15 paid, delivered")
			check(f.context.inventory.is_direct_child(result.item_id, f.context.endpoint()) and f.context.inventory.registered_item_ids().size() == before_ids.size() + 1, "with room: one new thing, in the player's hands")
		check(f.context.index.snapshot_ids() == f.context.inventory.registered_item_ids(), "index and inventory agree")
		for id: StringName in f.context.inventory.registered_item_ids():
			check(f.context.inventory.direct_parent(id) != null, "no item without an owner: " + String(id))


## An exchange: refused when it would end over the limit and heavier; the value held unchanged
## either way (bank.c's rounding aside: the amounts here change evenly).
func _exchange_ledger() -> void:
	for limit: int in [1062 - 1, 1062]:
		var f: Finance.Fixture = Finance.amounts(0, 2, 0)
		Finance.ballast(f.context, 925)
		var value_before: int = _value(f.context)
		var result: BankConversionResult = BankConversionService.convert(f.context, f.allocator, limit, SILVER, COIN, 1)
		check(result.outcome == (BankConversionResult.Outcome.SUCCESS if limit == 1062 else BankConversionResult.Outcome.TOO_HEAVY), "exchange to 1062 against the limit %d" % limit)
		check(_value(f.context) == value_before, "the money held is worth the same: no coin lost")
		check(f.context.index.snapshot_ids() == f.context.inventory.registered_item_ids(), "index and inventory agree")


## DECISIONS「凑不整就不收钱」: 3 gold, 10 silver, no copper for 26000 文 (京师's robe): finance.c's
## can_afford() says yes and pay() would take 2 gold and 10 silver and stop; the shop refuses
## first and nothing moves. With a copper pile it pays exactly and the robe is bought.
func _purse_that_cannot_pay_exactly() -> void:
	var builder: ContentCatalogBuilder = ContentCatalogBuilder.new()
	builder.add_document({
		"items": [{"id": "t:robe", "legacy_sources": ["t/robe.c"], "name": "锦袍", "aliases": ["robe"], "weight": 10, "value": 26000}],
		"vendors": [{"id": "t.vendor", "legacy_source": "t/vendor.c", "goods": [{"key": "robe", "item": "t:robe"}]}],
	}, "t")
	builder.add_document(JSON.parse_string(FileAccess.get_file_as_string("res://data/common/items.json")), "common")
	builder.add_document(JSON.parse_string(FileAccess.get_file_as_string("res://data/common/pacing.json")), "pacing")
	var catalog: ContentCatalog = builder.build()
	var f: Finance.Fixture = Finance.amounts(3, 10, 0)
	var ids: Array[StringName] = f.context.inventory.registered_item_ids()
	check(MoneyPaymentService.can_afford(f.context, 26000).outcome == MoneyAffordabilityResult.Outcome.AFFORDABLE, "finance.c's can_afford() says yes")
	check(not MoneyPaymentService.pays_exactly(f.context, 26000), "pay() would not finish")
	var result: VendorPurchaseResult = VendorPurchaseService.buy(catalog.vendor(&"t.vendor"), "robe", catalog, f.context, FoodCollection.new(), LiquidCollection.new(), f.allocator, 1000000)
	check(result.outcome == VendorPurchaseResult.Outcome.NO_EXACT_CHANGE and not result.paid and result.payment == null, "refused before payment: no exact change")
	check([Finance.amount(f.context, GOLD), Finance.amount(f.context, SILVER)] == [3, 10] and f.context.inventory.registered_item_ids() == ids and f.allocator.next_dynamic_sequence == 1, "not a coin moved, nothing made")
	var paying: Finance.Fixture = Finance.amounts(3, 60, 0)
	var bought: VendorPurchaseResult = VendorPurchaseService.buy(catalog.vendor(&"t.vendor"), "robe", catalog, paying.context, FoodCollection.new(), LiquidCollection.new(), paying.allocator, 1000000)
	check(bought.delivered and _value(paying.context) == 36000 - 26000, "enough silver: paid exactly, the robe bought")


## DECISIONS「只带铜钱也能买」: a shop sells exactly when the money carried comes to the price
## and pay() would complete; finance.c's can_afford() saying 找不开 (2: no silver stack, whatever
## the coins come to) refuses nobody by itself. The newcomer's purse first: a shift's 两 changed
## at the bank into a hundred coins, for a 15 文 包子.
func _coins_alone_buy() -> void:
	var coins: Finance.Fixture = Finance.amounts(0, 0, 100)
	check(MoneyPaymentService.can_afford(coins.context, 15).outcome == MoneyAffordabilityResult.Outcome.DENOMINATION_REJECTED, "finance.c's can_afford() says 找不开 to a hundred coins alone")
	var bought: VendorPurchaseResult = Dumpling.buy_dumpling(coins.context, FoodCollection.new(), coins.allocator, 1000)
	check(bought.delivered and Finance.amount(coins.context, COIN) == 85, "and the shop sells the 包子 all the same: %d 文 left" % Finance.amount(coins.context, COIN))
	var silver: Finance.Fixture = Finance.amounts(0, 1, 0)
	var unchanged: VendorPurchaseResult = Dumpling.buy_dumpling(silver.context, FoodCollection.new(), silver.allocator, 1000)
	check(unchanged.outcome == VendorPurchaseResult.Outcome.NO_EXACT_CHANGE and not unchanged.paid and Finance.amount(silver.context, SILVER) == 1 and silver.allocator.next_dynamic_sequence == 1, "a 两 of silver alone: the shop gives no change, nothing taken, nothing made")
	var short: Finance.Fixture = Finance.amounts(0, 0, 14)
	var poor: VendorPurchaseResult = Dumpling.buy_dumpling(short.context, FoodCollection.new(), short.allocator, 1000)
	check(poor.outcome == VendorPurchaseResult.Outcome.AFFORDABILITY_REJECTED and poor.affordability.outcome == MoneyAffordabilityResult.Outcome.INSUFFICIENT_TOTAL and Finance.amount(short.context, COIN) == 14, "14 文: not enough, nothing taken")
	var wrong: Array[String] = []
	for gold: int in [0, 1]:
		for silvers: int in [0, 1, 3]:
			for coin: int in [0, 1, 14, 15, 99, 250]:
				var f: Finance.Fixture = Finance.amounts(gold, silvers, coin)
				var total: int = _value(f.context)
				var completes: bool = not MoneyPaymentService.amounts_after(MoneyPaymentService.held_amounts(f.context), 15).is_empty()
				var result: VendorPurchaseResult = Dumpling.buy_dumpling(f.context, FoodCollection.new(), f.allocator, 1000000)
				if result.delivered != (total >= 15 and completes) or _value(f.context) != total - (15 if result.delivered else 0):
					wrong.append("%s: sold %s, %d -> %d" % [[gold, silvers, coin], result.delivered, total, _value(f.context)])
	check(wrong.is_empty(), "sold exactly when the sum is there and pay() completes, 15 文 taken or none: " + str(wrong.slice(0, 5)))


func _value(context: MoneyInventoryContext) -> int:
	return Finance.amount(context, GOLD) * 10000 + Finance.amount(context, SILVER) * 100 + Finance.amount(context, COIN)


func check(ok: bool, label: String) -> void:
	assertions += 1
	if not ok:
		failures.append(label)
