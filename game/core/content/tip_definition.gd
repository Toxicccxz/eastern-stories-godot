class_name TipDefinition
extends RefCounted

## One 新手提示 (data/common/tips.json; DECISIONS「新手提示」): a short line shown the first time
## the player needs it, which goes away once they have done what it says. Native; it changes no
## rule. Which tips this machine has learned is a setting (NewcomerTips), not the save.

## When it may show (the moment is the HUD's, read every tick by TipCoach):
## - start: the world is up and nothing covers it (the opening card read).
## - person_near: someone is under E / A (the focus prompt is on a person).
## - popup: the interaction popup is open.
## - asking: 打听's topics are open.
## - told: the dialogue box tells pages (a scene, a story).
## - key_word: a dialogue or 打听 answer, typed out, has a lit word (DECISIONS「关键信息高亮」), and
##   nothing a scene stages is still under way.
## - objective: the status card shows a 目标 or 建议 row.
## - menu: the menu window is open (not 系统, the shell's pause).
## - journal: the menu shows the 任务 page.
## - arts: the menu shows the 武学 page.
## - page: the interaction popup shows the page of its row `page_of` (the row's source text:
##   请教, 购买), with no question on it.
## - page_asks: the popup asks before the choice of its row `page_of` (拜师's confirm page). The
##   one moment a tip shows over a question.
## What the player's own state brings (新手提示 C; TipWorld reads it), walking about:
## - gained: 实战经验 rose in this run.
## - worn: 精, 气 or 神 is at or under TipWorld.WORN_SHARE of what it can come back to.
## - supplies_low: 食物 or 饮水 is at or under TipWorld.LOW_SUPPLIES_SHARE of what the body holds.
## - ghost: the player is a ghost (dead, past the death card).
## - autosaved: the 已自动存档 line shows, or did within TipWorld.SAVED_LINGER_SECONDS.
## In a fight (新手提示 B; TipFight reads the battle panel), where only these show:
## - fight: a fight goes on (its opening over, not yet ended).
## - fight_turn: the fight waits for the player's move, the panel standing to be read.
## - fight_choice: it offers 了结 / 放过 for the selected foe.
## - fight_low: it goes on and the player's 气 is at or under three tenths (TipFight.LOW_SHARE).
const SHOWS_ON: Array[StringName] = [&"start", &"person_near", &"popup", &"asking", &"told", &"key_word", &"objective", &"menu", &"journal", &"arts", &"page", &"page_asks", &"gained", &"worn", &"supplies_low", &"ghost", &"autosaved", &"fight", &"fight_turn", &"fight_choice", &"fight_low"]
## The moments that are about one row of the interaction popup (`page_of` names it).
const PAGE_MOMENTS: Array[StringName] = [&"page", &"page_asks"]
## The moments of a fight: nothing else shows in one, and these nowhere else.
const FIGHT_PREFIX: String = "fight"

## What counts as having learned it:
## - moved: the player walked a little.
## - popup_opened / popup_closed: the interaction popup opened / closed.
## - asking: 打听's topics came up in the dialogue box.
## - asked: an answer came or asking ended the conversation.
## - page_turned: the dialogue box went to another line or closed.
## - menu_opened / menu_closed / menu_tab: the menu opened / closed / showed another page.
## - pointed: 指路 set a waypoint.
## - sheet_opened: 详情 on the compact 武学 page was opened.
## - taught: a lesson was taken (潜能 was spent on one).
## - fight_move: the player chose a move in the fight.
## - fight_chosen: 了结 or 放过 was chosen.
## - read: nothing to do; shown its whole time (FeelDefinition.tip_seconds()), it is learned.
## A window closing or a line changing counts only after the player pressed something (TipCoach).
## Any tip is also learned when clicked, and after MAX_SHOWS showings that ran out unlearned.
const LEARNED_BY: Array[StringName] = [&"moved", &"popup_opened", &"popup_closed", &"asking", &"asked", &"page_turned", &"menu_opened", &"menu_closed", &"menu_tab", &"pointed", &"sheet_opened", &"taught", &"fight_move", &"fight_chosen", &"read"]

## How it shows (DECISIONS「新手提示」, 引导步; owner 2026-12-03):
## - board: a board at the bottom right; the world goes on, and the board goes by itself.
## - guide: the game stands still for it. The screen dims but for the target, the line stands
##   as a banner across the screen, only `allows` (and a click on the target) pass, and it stays
##   until the player has done it or held the skip (which skips this one step).
const STYLES: Array[StringName] = [&"board", &"guide"]

## What on the screen the tip is about (`points_at` in the data; TipTargets): lit and framed
## for a guide, framed for a board.
## - player / person: the player's figure; the person under E / A with the prompt on them.
## - popup_row: the interaction popup's row `points_at_row` (its source text: 打听).
## - topics: 打听's list of questions.
## - dialogue: the dialogue box.
## - key_word: the first visible lit word of the dialogue or 打听 answer.
## - objective: the status card's 目标 and 建议 rows.
## - menu_button / menu_tabs: the HUD's 菜单 button; the menu window's tabs.
## - way_button: 指路 beside the selected task.
## - vitals: the status card's 精, 气 and 神.
## - page: the interaction popup's page (what the chosen row opened).
## - arts_detail: 详情 on the compact 武学 page.
## - arts_steps / arts_practice / arts_exercise: on the 武学 page, the 下一步 line; the chosen
##   skill's 练习 plate; 打坐's.
## On the battle panel (a fight's tips only; TipFight):
## - fight_hands: 「还剩 N 手」 and the strip's slots.
## - fight_moves: the move columns.
## - fight_foe / fight_self: the side panels — the other side's in focus, the player's.
## - fight_ring: the counter ring.
## - fight_stances: the stance column.
## - fight_exert: the 运功 menu (when one can be run).
## - fight_flow: the big button beside the moves while it reads 开战, 继续 or 接管.
## - fight_flee: 逃跑.
## - fight_choice: 了结 / 放过 on the fallen one's panel.
const TARGETS: Array[StringName] = [&"", &"player", &"person", &"popup_row", &"topics", &"dialogue", &"key_word", &"objective", &"menu_button", &"menu_tabs", &"way_button", &"vitals", &"page", &"arts_steps", &"arts_detail", &"arts_practice", &"arts_exercise", &"fight_hands", &"fight_moves", &"fight_foe", &"fight_self", &"fight_ring", &"fight_stances", &"fight_exert", &"fight_flow", &"fight_flee", &"fight_choice"]

## A tip that ran out unlearned comes back the next time its moment comes; this many such showings
## count as learned (it does not come back each time the game starts). Boards only.
const MAX_SHOWS: int = 3

var tip_id: StringName
var shows_on: StringName
var learned_by: StringName
## Shown only once this tip has been learned ("" for none).
var after: StringName = &""
## Its moment must hold this long before it shows (seconds).
var wait_seconds: float = 0.0
## Player text, as authored. `{action}` is that input action's button, drawn as the input in use
## shows it (InputGlyphs); `{move}` is the four walking directions.
var hint: String = ""
## Where it comes from (traceability, never shown).
var source: String = ""
## STYLES.
var style: StringName = &"board"
## TARGETS ("" for none) and, for popup_row, the row.
var target: StringName = &""
var target_key: String = ""
## PAGE_MOMENTS: the popup row the moment is about (its source text).
var page_of: String = ""
## A guide: the input actions that pass while it shows (`move` is the four walking directions);
## everything else waits. One learned by `read` passes interact and ui_accept, which go on.
var allows: Array[StringName] = []
## A guide on a control: the target has the focus while it shows, and a confirm passes only there.
var keeps_focus: bool = false


static func from_record(reader: ContentRecordReader) -> TipDefinition:
	var definition := TipDefinition.new()
	definition.tip_id = StringName(reader.required_text("id"))
	definition.shows_on = StringName(reader.required_text("shows_on"))
	definition.learned_by = StringName(reader.required_text("learned_by"))
	definition.after = StringName(reader.text("after"))
	definition.wait_seconds = reader.integer("wait_ms", 0) / 1000.0
	definition.hint = reader.required_text("hint")
	definition.source = reader.required_text("source")
	definition.style = StringName(reader.text("style", "board"))
	definition.target = StringName(reader.text("points_at"))
	definition.target_key = reader.text("points_at_row")
	definition.page_of = reader.text("page_of")
	for token: String in reader.text_list("allows"):
		definition.allows.append_array(token_actions(token))
	definition.keeps_focus = reader.boolean("keeps_focus", false)
	if not STYLES.has(definition.style):
		reader.fail("style", "one of %s" % ", ".join(STYLES))
	if not TARGETS.has(definition.target):
		reader.fail("points_at", "one of %s" % ", ".join(TARGETS))
	if (definition.target == &"popup_row") != (not definition.target_key.is_empty()):
		reader.fail("points_at_row", "the row of a popup_row target, and of nothing else")
	if not definition.guided() and (not definition.allows.is_empty() or definition.keeps_focus):
		reader.fail("allows", "only a guide holds the input")
	if definition.guided() and definition.learned_by == &"read":
		if not definition.allows.is_empty():
			reader.fail("allows", "a guide that is read goes on with the confirm alone")
		definition.allows = [&"interact", &"ui_accept"]
	if not SHOWS_ON.has(definition.shows_on):
		reader.fail("shows_on", "one of %s" % ", ".join(SHOWS_ON))
	if PAGE_MOMENTS.has(definition.shows_on) != (not definition.page_of.is_empty()):
		reader.fail("page_of", "the popup row of a page or page_asks moment, and of nothing else")
	if not definition.target.is_empty() and String(definition.target).begins_with(FIGHT_PREFIX) != definition.in_fight():
		reader.fail("points_at", "a fight's tip points at the battle panel, and no other does")
	if not LEARNED_BY.has(definition.learned_by):
		reader.fail("learned_by", "one of %s" % ", ".join(LEARNED_BY))
	if definition.wait_seconds < 0.0:
		reader.fail("wait_ms", "must not be negative")
	reader.finish()
	return definition


## The game stands still for it (STYLES).
func guided() -> bool:
	return style == &"guide"


## It is a fight's (its moment is one of the fight's).
func in_fight() -> bool:
	return String(shows_on).begins_with(FIGHT_PREFIX)


## The input actions `hint` names, in order ({move} as its four).
static func actions_in(text: String) -> Array[StringName]:
	var found: Array[StringName] = []
	for part: String in token_split(text):
		if part.begins_with("{") and part.ends_with("}"):
			for action: StringName in token_actions(part.substr(1, part.length() - 2)):
				found.append(action)
	return found


## `text` cut into plain runs and `{token}`s, in order.
static func token_split(text: String) -> Array[String]:
	var parts: Array[String] = []
	var at: int = 0
	while at < text.length():
		var open: int = text.find("{", at)
		var close: int = -1 if open < 0 else text.find("}", open)
		if open < 0 or close < 0:
			parts.append(text.substr(at))
			break
		if open > at:
			parts.append(text.substr(at, open - at))
		parts.append(text.substr(open, close - open + 1))
		at = close + 1
	return parts


## The actions a token stands for: `move` is the four walking directions.
static func token_actions(token: String) -> Array[StringName]:
	if token == "move":
		return [&"move_up", &"move_left", &"move_down", &"move_right"]
	return [StringName(token)]
