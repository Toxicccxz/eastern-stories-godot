class_name TestTeachPage
extends RefCounted

## 请教一页 二 (DECISIONS「请教一页」) for the suites: the page's presses as the player makes them —
## a tile pointed at, its plates, 「请师父安排」 — and the run they start waited out. Each press
## answers whether its plate was there to be pressed (shown, and not dark).


## A (or a click) on `skill_id`'s tile: its lines and plates show. The tile as the page reads it
## (null: this teacher has no such tile).
static func choose(page: TeacherPanel, skill_id: StringName) -> TeachBoard.Tile:
	page.refresh()
	if page.board == null or page.board.tile(skill_id) == null:
		return null
	page.grid.chosen.emit(skill_id)
	return page.board.tile(skill_id)


## 「学一级」 on `skill_id`'s tile: lessons for one whole level.
static func learn_level(page: TeacherPanel, skill_id: StringName) -> bool:
	if choose(page, skill_id) == null or not shows(page, page.one_plate):
		return false
	page.one_plate.pressed.emit()
	return true


## The tile's other plate: 「学到 N 级」 (a basic skill), 「练到 N 级」 (a school's art), as far as it
## goes now, or 「打坐到 N」 (a lock that waits for 内力).
static func to_top(page: TeacherPanel, skill_id: StringName) -> bool:
	if choose(page, skill_id) == null or not shows(page, page.top_plate):
		return false
	page.top_plate.pressed.emit()
	return true


## 「请师父安排」 at the page's foot.
static func arrange(page: TeacherPanel) -> bool:
	page.refresh()
	if page.big_plate.disabled:
		return false
	page.big_plate.pressed.emit()
	return true


## One of a tile's two plates is up and can be pressed.
static func shows(page: TeacherPanel, plate: TeachPlate) -> bool:
	return page.tile_plates.visible and plate.visible and not plate.disabled


## The run under way waited out (its rests in the world, its show); false: still going after
## `frames`.
static func wait(tree: SceneTree, page: TeacherPanel, frames: int = 1200) -> bool:
	for _frame: int in frames:
		if not page.progress.running():
			return true
		await tree.process_frame
	return not page.progress.running()


## What stands under the tiles now, a line a line (the lines that show, top to bottom).
static func zone_lines(page: TeacherPanel) -> PackedStringArray:
	var out: PackedStringArray = []
	for child: Node in page.zone.get_children():
		var label := child as Label
		if label != null and label.visible and not label.text.is_empty():
			out.append(label.text)
	return out
