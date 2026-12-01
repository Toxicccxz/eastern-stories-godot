class_name TipDefinition
extends RefCounted

## One 新手提示 (data/common/tips.json; DECISIONS「新手提示」): a short line shown the first time
## the player needs it, which goes away once they have done what it says. Native; it changes no
## rule. Which tips this machine has learned is a setting (NewcomerTips), not the save.

## When it may show (the moment is the HUD's, read every tick by TipCoach):
## - start: the world is up and nothing covers it (the opening card read).
## - person_near: someone is under E / A (the focus prompt is on a person).
## - popup: the interaction popup is open.
## - asking: the dialogue box holds 打听's topics.
## - told: the dialogue box tells pages (a scene, a story).
## - objective: the status card shows a 目标 or 建议 row.
## - menu: the menu window is open (not 系统, the shell's pause).
const SHOWS_ON: Array[StringName] = [&"start", &"person_near", &"popup", &"asking", &"told", &"objective", &"menu"]

## What counts as having learned it:
## - moved: the player walked a little.
## - popup_opened / popup_closed: the interaction popup opened / closed.
## - asked: an answer came (the dialogue box's line changed) or the box closed.
## - page_turned: the dialogue box went to another line or closed.
## - menu_opened / menu_closed / menu_tab: the menu opened / closed / showed another page.
## - read: nothing to do; shown its whole time (FeelDefinition.tip_seconds()), it is learned.
## A window closing or a line changing counts only after the player pressed something (TipCoach).
## Any tip is also learned when clicked, and after MAX_SHOWS showings that ran out unlearned.
const LEARNED_BY: Array[StringName] = [&"moved", &"popup_opened", &"popup_closed", &"asked", &"page_turned", &"menu_opened", &"menu_closed", &"menu_tab", &"read"]

## A tip that ran out unlearned comes back the next time its moment comes; this many such showings
## count as learned (it does not come back each time the game starts).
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


static func from_record(reader: ContentRecordReader) -> TipDefinition:
	var definition := TipDefinition.new()
	definition.tip_id = StringName(reader.required_text("id"))
	definition.shows_on = StringName(reader.required_text("shows_on"))
	definition.learned_by = StringName(reader.required_text("learned_by"))
	definition.after = StringName(reader.text("after"))
	definition.wait_seconds = reader.integer("wait_ms", 0) / 1000.0
	definition.hint = reader.required_text("hint")
	definition.source = reader.required_text("source")
	if not SHOWS_ON.has(definition.shows_on):
		reader.fail("shows_on", "one of %s" % ", ".join(SHOWS_ON))
	if not LEARNED_BY.has(definition.learned_by):
		reader.fail("learned_by", "one of %s" % ", ".join(LEARNED_BY))
	if definition.wait_seconds < 0.0:
		reader.fail("wait_ms", "must not be negative")
	reader.finish()
	return definition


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
