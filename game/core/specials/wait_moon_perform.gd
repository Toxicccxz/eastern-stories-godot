class_name WaitMoonPerform
extends WaitTidePerform

## 鬼笠刀法's 「待月」 (perform wait_moon; 师娘彩蛋 番坊 G3, DECISIONS「台风夜与待月」): 静's move as the
## one who stayed the typhoon night in the boathouse with her learned it — the same move as 「待潮」
## (WaitTidePerform: the round's 按刀 and a 守 till the next blow; that blow missed, the held hand
## comes at once), its number that one's (`perform_rules.wait_tide.numbers`), its cost the same;
## only its name, its lines and its colour are its own. One player has one of the two: the night's
## choice gives 「待月」 in place of 「待潮」 (skills.json `perform_rules`), or keeps 「待潮」.


func _init() -> void:
	# 「待潮」's rules (holds_till_blow) first, then its own name.
	super()
	id = &"wait_moon"
	label = "「待月」"
	number_keys = []


func _not_fighting_line() -> String:
	return "「待月」只能在战斗中使用。"


func _short_line() -> String:
	return "你的内力不够，使不出「待月」。"


func _guard_line() -> String:
	return "$N刀不出鞘，拇指按住鞘口，身子往下一沉，像风停了等云开——就等对面那一下过来。"


func _color() -> StringName:
	return ColoredLine.HIW

