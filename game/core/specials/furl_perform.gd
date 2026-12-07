class_name FurlPerform
extends SpreadPerform

## 铁盾剑法's 「敛翼」 (perform furl; 师娘彩蛋 番坊 T3, DECISIONS「崖上那一夜与敛翼」): 莉维娅's move as the
## one who stayed the night in the boat-watch hut on the 海崖 with her learned it — the same move as
## 「展翼」 (SpreadPerform: only the hand 挡 won, the sword from under the raised shield, a 重's damage,
## a 守 on the ring and for the rest of the round), its number that one's
## (`perform_rules.spread.numbers`), its cost the same; only its name, its lines and its colour are
## its own. One player has one of the two: the night's choice gives 「敛翼」 in place of 「展翼」
## (skills.json `perform_rules`), or keeps 「展翼」.


func _init() -> void:
	# 「展翼」's rules (on_earned_hand, strikes_with, counts_as) first, then its own name.
	super()
	id = &"furl"
	label = "「敛翼」"
	number_keys = []


func _not_fighting_line() -> String:
	return "「敛翼」只能对战斗中的对手使用。"


func _short_line() -> String:
	return "你的内力不够，使不出「敛翼」。"


func _strike_line() -> String:
	return "$N盾不放下，盾沿往里一收，像鹰把翅膀收在了身侧——「敛翼」！剑从盾底下贴着出去，奔$n而去！"


func _color() -> StringName:
	return ColoredLine.HIC
