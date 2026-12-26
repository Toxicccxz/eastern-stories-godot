extends "res://tests/presentation/teach_page_teachers_test.gd"

## 请教一页 二 (DECISIONS「请教一页」): the last part of the all-teachers suite — every teacher the
## other two leave (teach_page_teachers_test.gd: PART_ONE, PART_TWO, and why the suite is in
## three). What is checked of each is the first part's.


func _mine(definition: NpcDefinition) -> bool:
	return not _of(definition, PART_ONE) and not _of(definition, PART_TWO)


func _least() -> Dictionary:
	# 龙若法王's 八识神通, in Spanish and Russian.
	return {"teachers": 19, "refusing": 16, "with_way": 4, "own_words": 1, "ways": 550, "nexts": 30, "cuts": [&"essencemagic"]}
