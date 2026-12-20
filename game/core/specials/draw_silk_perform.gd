class_name DrawSilkPerform
extends GatherSnowPerform

## 瑷伦给「收雪」取的私名。


func _init() -> void:
	super()
	id = &"draw_silk"
	label = "「牵丝」"
	number_keys = []


func _not_fighting_line() -> String:
	return "「牵丝」只能对战斗中的对手使用。"


func _short_line() -> String:
	return "你的内力不够，使不出「牵丝」。"


func _strike_line() -> String:
	return "$N使一招「牵丝」，鞭子在指间一滑，轻轻荡向$n。"


func _open_line() -> String:
	return "$N指尖一勾，鞭梢如游丝般绕回。$n跟着一偏身，露出了空子。"


func _color() -> StringName:
	return ColoredLine.HIB
