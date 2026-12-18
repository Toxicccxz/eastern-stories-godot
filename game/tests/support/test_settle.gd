class_name TestSettle
extends RefCounted

## 快结算 and 师门管茶饭 (DECISIONS「快结算」「师门管茶饭」) for the suites: the runner turns both
## off, so a suite's run stops where a lesson's does, its rests go by in the world and drink as
## ES2's; a suite of its own turns them on with use() and back off with restore().

static var production_settle: bool = false
static var production_board: bool = false


## The runner's: the game's own values are kept for use().
static func turn_off() -> void:
	var pacing: PacingDefinition = GameContent.catalog().pacing()
	production_settle = pacing.training_settle
	production_board = pacing.school_board
	restore()


static func use(settle: bool = true, board: bool = true) -> void:
	GameContent.catalog().pacing().with_school(settle, board)


static func restore() -> void:
	GameContent.catalog().pacing().with_school(false, false)
