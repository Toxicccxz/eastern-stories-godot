class_name MoneyAffordabilityResult
extends RefCounted

## First three numeric values retain the LPC 0/1/2 meanings.
enum Outcome { INSUFFICIENT_TOTAL, AFFORDABLE, DENOMINATION_REJECTED, INVALID_PRICE, AUTHORITY_FAILURE, ARITHMETIC_FAILURE }
var outcome: Outcome = Outcome.AUTHORITY_FAILURE
var gold_id: StringName = &""
var silver_id: StringName = &""
var coin_id: StringName = &""


## The money carried comes to the price or more, in the right coins or not: what LPC reads as
## true of can_afford() (1 and 2). Native (DECISIONS「只带铜钱也能买」): a shop and a debt ask
## this, then MoneyPaymentService.pays_exactly(); can_afford()'s 2 alone refuses nobody.
func has_the_sum() -> bool:
	return outcome == Outcome.AFFORDABLE or outcome == Outcome.DENOMINATION_REJECTED
