extends "res://tests/presentation/teach_page_teachers_test.gd"

## 请教一页 二 (DECISIONS「请教一页」): the second part of the all-teachers suite — every teacher
## the first part leaves (teach_page_teachers_test.gd: PART_ONE says which are its own, and why
## the suite is in two). What is checked of each is the first part's.


func _mine(definition: NpcDefinition) -> bool:
	return not super._mine(definition)


func _least() -> Dictionary:
	# (Those who refuse in words of their own are here: 李火狮, 魏无极 …; and the long
	# sentences that are cut: 朱鸿雪's 雪影剑法 in Spanish, 龙若法王's 八识神通 in Spanish and Russian.)
	return {"teachers": 29, "refusing": 21, "with_way": 4, "own_words": 3, "ways": 550, "nexts": 35, "shrinks": true, "cuts": 11}
