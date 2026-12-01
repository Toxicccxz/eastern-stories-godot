class_name NewcomerTips
extends RefCounted

## The 新手提示 setting and what this machine has learned (DECISIONS「新手提示」; owner Q1,
## 2026-12-01: taught once a machine, not once a save): a setting, as ObjectiveHints is. The
## application settings set both once loaded and on 应用; a tip learned is kept with the settings
## at once (keep_learned). TipCoach reads them.

## The tips show at all.
static var shown: bool = true
## The tips learned (TipDefinition ids).
static var learned: PackedStringArray = PackedStringArray()
## Keeps `learned` with the settings (the settings service sets it; none in a bare suite).
static var keep_learned: Callable = Callable()


static func is_learned(tip_id: StringName) -> bool:
	return learned.has(String(tip_id))


## `tip_id` is learned: it does not show again on this machine.
static func learn(tip_id: StringName) -> void:
	if is_learned(tip_id):
		return
	learned.append(String(tip_id))
	if keep_learned.is_valid():
		keep_learned.call()
