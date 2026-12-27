class_name TestFeel
extends RefCounted

## Suites run with the feel off (run_suite.gd, DECISIONS「手感」): a fade, an eased walk or
## a bubble changes only how a thing looks, and a suite that walks through a passage
## expects the new map at once. A suite about the feel turns pacing.json's on with use()
## and restore() when it is done. The loading screen stays off there: a world not yet built
## would hold what such a suite times in seconds, and so does a journey's start in slices.
## map_loading_test and session_start_slices_test set their own; use_shipped() keeps them on.
## Told lines wait for a press there too (DECISIONS「过场读法」: a line that goes on by itself after
## its reading time would turn a suite's page under it); dialogue_box_test turns that on itself.
## `production` is pacing.json's feel without the 新手提示 (tip_ms 0; DECISIONS「新手提示」): a
## 引导步 holds world time and the input until the player does what it says, which no suite but
## newcomer_tips_test does (it sets tip_ms itself), so no feel a suite builds from it has them.

static var production: FeelDefinition = FeelDefinition.new()


## The suite runner, once: keeps pacing.json's feel and turns it off.
static func turn_off() -> void:
	var pacing: PacingDefinition = GameContent.catalog().pacing()
	production = pacing.feel.but({"tip_ms": 0})
	pacing.feel = FeelDefinition.new()


static func use() -> void:
	GameContent.catalog().pacing().feel = production.but({"map_loading_slice_ms": 0, "session_start_slice_ms": 0, "dialogue_auto_ms": 0})


## pacing.json's feel whole (but the 新手提示), the slices kept: New Game and Continue start over frames and each
## map's world goes up over frames behind the loading screen, as the player gets them
## (factory_settings_test walks the shell's way so once more). A suite using it waits for a
## world to be shown before it walks (MapPlaces.go_to() does).
static func use_shipped() -> void:
	GameContent.catalog().pacing().feel = production


## A cold process (a script run without run_suite) keeps pacing.json's feel; its journeys start
## in one frame as a suite's do, so a Continue's world is there a frame later (DECISIONS「加载画面」).
static func start_in_one_frame() -> void:
	var pacing: PacingDefinition = GameContent.catalog().pacing()
	pacing.feel = pacing.feel.but({"session_start_slice_ms": 0, "tip_ms": 0})


static func restore() -> void:
	GameContent.catalog().pacing().feel = FeelDefinition.new()


## Read the presented pages with use()'s automatic advance off. Leave any hosted choice open.
## `faces` records the NPC portrait the player saw with each line.
static func read_pages(box: WorldDialogueBox, faces: Dictionary[String, Texture2D] = {}) -> Array[String]:
	var pages: Array[String] = []
	for page: int in 40:
		if not box.is_open() or box.hosting():
			break
		box.finish_typing()
		pages.append(box.line())
		faces[box.line()] = box.bust_texture(false)
		box.advance()
	return pages


## Every line waiting told, each exchange of two alone (打斗动作) seen through before the next blow;
## `to_the_last_blow`: only so far as that one, just told.
static func tell_all(ui: BattlePresentationController, to_the_last_blow: bool = false) -> void:
	for step: int in 600:
		ui._tell_lines(5.0)
		if ui._line_queue.is_empty() or (to_the_last_blow and not ui._line_queue.any(func(line: BattleNarrationLine) -> bool: return line.has_blow)):
			return
		ui.scene_show._process(0.05)
