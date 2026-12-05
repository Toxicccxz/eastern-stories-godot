class_name HiddenstrokePerform
extends BackstrokePerform

## 步玄七诀's 「藏锋」 (perform hiddenstroke; 师娘彩蛋第二批 B2, DECISIONS「顾停云与回锋」): the last
## stroke as the one who stayed the night in 顾停云's 草堂 learned it — the same move as 「回锋」
## (BackstrokePerform: played only in the busy 「玄羽乱舞」 left, once, guarding the next blow), its
## number that one's (`perform_rules.backstroke.numbers`), its cost the same; only its name, its
## lines and its colour are its own. One player has one of the two: the night's choice gives
## 「藏锋」 in place of 「回锋」 (skills.json `perform_rules`), or keeps 「回锋」.


func _init() -> void:
	# 「回锋」's rules (in_busy_of, ends_busy_on_guard) first, then its own name.
	super()
	id = &"hiddenstroke"
	label = "「藏锋」"
	number_keys = []


func _not_fighting_line() -> String:
	return "「藏锋」只能在战斗中使用。"


func _not_now_line() -> String:
	return "「藏锋」只在「玄羽乱舞」之后的那一阵忙里使得出。"


func _short_line() -> String:
	return "你的内力不够，使不出「藏锋」。"


func _guard_line() -> String:
	return "$N身形一敛，那一笔的锋芒收进了笔画里头，看着是停住了——门户已经守住了。"


func _color() -> StringName:
	return ColoredLine.HIC
