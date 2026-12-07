class_name MoorPerform
extends UntiePerform

## 油流麻香手's 「系缆」 (perform moor; 师娘彩蛋 花紫会 H3, DECISIONS「湖心那一夜」): 七娘's move as the
## one who stayed the night on the lake learned it — the same move as 「解缆」 (UntiePerform: a 守 of
## one hand; the opponent's next move this round wins the hand back, landed, parried or dodged), its
## number that one's (`perform_rules.untie.numbers`), its cost the same; only its name, its lines and
## its colour are its own. One player has one of the two: the night's choice gives 「系缆」 in place of
## 「解缆」 (skills.json `perform_rules`), or keeps 「解缆」.


func _init() -> void:
	# 「解缆」's rules (earns_on_next_blow) first, then its own name.
	super()
	id = &"moor"
	label = "「系缆」"
	number_keys = []


func _not_fighting_line() -> String:
	return "「系缆」只能在战斗中使用。"


func _short_line() -> String:
	return "你的内力不够，使不出「系缆」。"


func _guard_line() -> String:
	return "$N脚下一沉，两手往回一收，像把缆绳绕上了木桩——船不走了，就等对面那一下过来。"


func _color() -> StringName:
	return ColoredLine.HIR

