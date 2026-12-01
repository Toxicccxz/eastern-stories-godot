class_name MartialChartPreference
extends RefCounted

## How the 武学谱 is drawn (DECISIONS「武学谱」; owner 2026-12-01「三个都不错，让用户可以随时切换」):
## 谱 (a column per use), 经脉 (a seated figure, each use on a meridian) or 梅枝 (a plum branch). A
## setting, not the save: the 武学 page switches it and the application settings keep it.
enum Value { SCROLL, MERIDIAN, PLUM }

const STORAGE: Dictionary[int, String] = {Value.SCROLL: "scroll", Value.MERIDIAN: "meridian", Value.PLUM: "plum"}

static var style: int = Value.SCROLL


static func is_valid(value: int) -> bool:
	return STORAGE.has(value)


static func storage_value(value: int) -> String:
	return STORAGE.get(value, STORAGE[Value.SCROLL])


## -1 for a stored value that is none of the three.
static func from_storage(text: String) -> int:
	for value: int in STORAGE:
		if STORAGE[value] == text:
			return value
	return -1
