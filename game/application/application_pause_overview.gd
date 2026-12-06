class_name ApplicationPauseOverview
extends RefCounted

## What the 系统 page says beside the pause's five rows (DECISIONS「系统页」): the journey being
## played (who, where, how long, what next) and the save slots as their files read
## (GameSaveSlotSummary). Wording only: it saves and loads nothing.
##
## A slot is `mine` when its save belongs to the journey being played (the same run, as the
## death card's 回到上次自动存档 tells it): slots may hold other characters' saves, and the
## lines that speak of "the last save" count this journey's alone.

## A save older than this says its day, not how many hours ago.
const DAY_SECONDS: int = 86400

var display_name: String = ""
var gender: StringName = &""
var ghost: bool = false
var zone_id: StringName = &""
var played_seconds: int = 0
## The objective now, in the source language (shown through tr()).
var objective: String = ""
## The journey being played (a save's GameSaveSlotSummary.run_id).
var run_id: StringName = &""
## The display now, in the shown language ("窗口 · 简体中文").
var settings_line: String = ""
var now_unix: int = 0
var _rows: Array[GameSaveSlotSummary] = []


func _init() -> void:
	now_unix = int(Time.get_unix_time_from_system())


## The slots as read, put in the slips' order (_rank).
func set_rows(rows: Array[GameSaveSlotSummary]) -> void:
	_rows = rows.duplicate()
	_rows.sort_custom(func(a: GameSaveSlotSummary, b: GameSaveSlotSummary) -> bool: return _rank(a.slot_id) < _rank(b.slot_id))


func rows() -> Array[GameSaveSlotSummary]:
	return _rows


## The slips' order: the autosave, the player's three, then the two the game keeps.
static func _rank(slot_id: StringName) -> int:
	if slot_id == GameSaveSnapshot.AUTO_SLOT_ID:
		return 0
	var manual: int = GameSaveSnapshot.MANUAL_SLOT_IDS.find(slot_id)
	if manual >= 0:
		return 1 + manual
	var kept: int = [GameSaveSnapshot.KEEP_SLOT_ID, GameSaveSnapshot.DEATH_SLOT_ID].find(slot_id)
	return 100 + (kept if kept >= 0 else 2)


## Whether `row` holds a save of the journey being played.
func mine(row: GameSaveSlotSummary) -> bool:
	return row != null and row.state == GameSaveSlotSummary.State.READY and run_id != &"" and row.run_id == run_id


## How many slots hold a save that looks whole.
func saves() -> int:
	var count: int = 0
	for row: GameSaveSlotSummary in _rows:
		if row.state == GameSaveSlotSummary.State.READY:
			count += 1
	return count


## How many of those are other characters'.
func others() -> int:
	var count: int = 0
	for row: GameSaveSlotSummary in _rows:
		if row.state == GameSaveSlotSummary.State.READY and not mine(row):
			count += 1
	return count


## This journey's newest save; null when it has none.
func last_save() -> GameSaveSlotSummary:
	var found: GameSaveSlotSummary = null
	for row: GameSaveSlotSummary in _rows:
		if mine(row) and (found == null or row.saved_at_utc > found.saved_at_utc):
			found = row
	return found


## Whether 存档 can write to `row` (the slot list's own rule: the player's three).
static func saves_to(row: GameSaveSlotSummary) -> bool:
	return GameSaveSnapshot.MANUAL_SLOT_IDS.has(row.slot_id)


## Whether 读档 can read `row` from the pause.
static func loads_from(row: GameSaveSlotSummary) -> bool:
	return row.state == GameSaveSlotSummary.State.READY


## The name on this journey's block.
func who() -> String:
	return ApplicationSlotText.named(display_name, ghost)


func place() -> String:
	return ApplicationSlotText.place(zone_id)


func played() -> String:
	return ApplicationSlotText.played(played_seconds)


## What comes next; a line of its own when nothing is asked of the player.
func next() -> String:
	if objective.is_empty():
		# TRANSLATORS: the 系统 page, this journey's 眼下 line when no objective stands.
		return TranslationServer.translate("眼下没有要紧事。")
	return TranslationServer.translate(objective)


## When `row` was saved: "3 分钟前", "2 小时前", or its day once it is a day old.
func when(row: GameSaveSlotSummary) -> String:
	if row.saved_at_utc.is_empty():
		return ""
	var age: int = now_unix - int(Time.get_unix_time_from_datetime_string(row.saved_at_utc))
	if age < DAY_SECONDS:
		return ApplicationSlotText.ago(row.saved_at_utc, now_unix)
	return ApplicationSlotText.saved_at(row.saved_at_utc).get_slice(" ", 0)


# --- the five rows' lines ---


func resume_line() -> String:
	# TRANSLATORS: the 系统 page, under 继续游戏.
	return TranslationServer.translate("回到江湖")


func save_line() -> String:
	var last: GameSaveSlotSummary = last_save()
	if last == null:
		# TRANSLATORS: the 系统 page, under 存档: the character being played has no save yet.
		return TranslationServer.translate("这一程还没存过")
	# TRANSLATORS: the 系统 page, under 存档: {when} how long ago ("3 分钟前") or the day.
	return TranslationServer.translate("上次存档：{when}").format({"when": when(last)})


func load_line() -> String:
	var count: int = saves()
	if count == 0:
		# TRANSLATORS: the 系统 page, under 读档: no slot holds a save.
		return TranslationServer.translate("还没有存档")
	var apart: int = others()
	if apart == 0:
		# TRANSLATORS: the 系统 page, under 读档: {n} how many slots hold a save.
		return TranslationServer.translate("{n} 份存档").format({"n": count})
	# TRANSLATORS: the 系统 page, under 读档: {n} saves in all, {m} of them other characters'.
	return TranslationServer.translate("{n} 份存档，{m} 份是别的角色").format({"n": count, "m": apart})


func return_line() -> String:
	# TRANSLATORS: the 系统 page, under 返回主菜单.
	return TranslationServer.translate("没存的进度会丢")


# --- a slip's lines ---


## The slot's name, or what is wrong with it ("手动存档 3（空）", "…（无法读取）").
func slip_title(row: GameSaveSlotSummary) -> String:
	if row.state == GameSaveSlotSummary.State.READY:
		return ApplicationSlotText.slot_name(row.slot_id)
	return ApplicationSlotText.row(row)


## Whose save it is.
func slip_who(row: GameSaveSlotSummary) -> String:
	return ApplicationSlotText.named(row.display_name, row.ghost)


## Where the save stands.
func slip_place(row: GameSaveSlotSummary) -> String:
	return ApplicationSlotText.place(row.zone_id)
