class_name LonelylampPerform
extends LongpavilionPerform

## 春风快意刀's eighth move as the one who took one room with 温芦雪 at 饮风客栈 learned it,
## 「孤灯照人眠」 (perform lonelylamp; 师娘彩蛋第二批 Z3, DECISIONS「温家坟与孤灯照人眠」) — the same
## move as 「长亭送人远」 (LongpavilionPerform: only the hand 连 wins, striking with whatever beats
## the move its target shows), its number that one's (`perform_rules.longpavilion.numbers`), its
## cost the same; only its name, its lines and its colour are its own. One player has one of the
## two: the night's choice gives 「孤灯照人眠」 in place of 「长亭送人远」 (skills.json
## `perform_rules`), or keeps 「长亭送人远」.


func _init() -> void:
	# 「长亭送人远」's rules (only the hand 连 wins, striking with the counter) first.
	super()
	id = &"lonelylamp"
	label = "「孤灯照人眠」"
	# Its number is 「长亭送人远」's (NUMBERS), not one of its own.
	number_keys = []


func _not_fighting_line() -> String:
	return "「孤灯照人眠」只能对战斗中的对手使用。"


func _short_line() -> String:
	return "你的内力不够，使不出「孤灯照人眠」。"


func _strike_line() -> String:
	return "$N刀势一敛，使出「孤灯照人眠」，这一刀像夜里的一盏灯，不声不响，正照在$n露着的那一处！"


func _color() -> StringName:
	return ColoredLine.HIM
