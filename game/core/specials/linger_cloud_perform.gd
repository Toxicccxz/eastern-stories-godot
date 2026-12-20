class_name LingerCloudPerform
extends RestCloudPerform

## 玄照把「息云」教给留下的人时，换了一个名字。


func _init() -> void:
	super()
	id = &"linger_cloud"
	label = "「留云」"
	number_keys = []


func _not_fighting_line() -> String:
	return "「留云」只能对战斗中的对手使用。"


func _short_line() -> String:
	return "你的内力不够，使不出「留云」。"


func _strike_line() -> String:
	return "$N使一招「留云」，杖头在半空略停一停，斜斜拂向$n的手腕。"


func _breath_line() -> String:
	return "$N把杖收回臂弯，一口气绵绵不绝。"


func _color() -> StringName:
	return ColoredLine.HIB
