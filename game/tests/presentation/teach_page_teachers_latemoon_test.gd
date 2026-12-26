extends "res://tests/presentation/teach_page_teachers_test.gd"

## 请教一页 二 (DECISIONS「请教一页」): the second part of the all-teachers suite — the teachers of
## 晚月庄, 绮云镇 and 土地庙 (teach_page_teachers_test.gd: PART_TWO, and why the suite is in three).
## What is checked of each is the first part's.


func _mine(definition: NpcDefinition) -> bool:
	return _of(definition, PART_TWO)


func _least() -> Dictionary:
	# 朱鸿雪's 雪影剑法, in Spanish.
	return {"teachers": 24, "refusing": 22, "with_way": 3, "own_words": 1, "ways": 480, "nexts": 30, "cuts": [&"snowshade-sword"]}
