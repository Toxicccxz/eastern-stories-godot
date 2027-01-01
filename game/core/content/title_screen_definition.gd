class_name TitleScreenDefinition
extends RefCounted

## Main menu scenery, travelers and weather, plus the logo's baked ink masks per language.
## The choice of traveler here only dresses the menu. The player picks a character in setup.
const SCENES: Array[StringName] = [&"trail", &"lake", &"market", &"maples", &"pavilion", &"inn"]
const WEATHERS: Array[StringName] = [&"snow", &"petal", &"mote", &"needle", &"dust"]


class Choice:
	var scene: StringName = &"trail"
	var heroine: bool = false
	var weather: StringName = &"snow"


## Camera coordinates and the patch seen around them, in the map's pixels.
class CloseUp:
	var map_id: StringName
	var cast_zone: StringName
	var audience: Array[String]
	var frame: String
	var focus: Vector2
	var height: int
	var span: int
	var pitch: int
	var yaw: int
	var crop: Rect2
	var pan_offset_seconds: int


var close_ups: Dictionary[StringName, CloseUp] = {}
## By the menu button's name (NewGameButton, ContinueButton, …).
var choices: Dictionary[StringName, Choice] = {}
## Lettering masks (white = ink) by language code; "default" for any other language.
var logos: Dictionary[String, String] = {}
var seals: Dictionary[String, String] = {}
## The line spaced out under the title, the title in the other language (owner 2026-11-22): under
## a language's own title ("own") the English, under the English title ("english") the Chinese —
## or a language's own line by its code (日本語 under the English title until it has its own).
var lines: Dictionary[String, String] = {}
## Where the sun stands and where the logo's middle stands, in percent of the screen.
var sun_percent: Array[int] = [28, 20]
var logo_percent: Array[int] = [28, 21]
## The logo's width in UI pixels.
var logo_width_px: int = 580


func choice(button_name: StringName) -> Choice:
	return choices.get(button_name)


## The mask for `language`, else the default one ("" when there is none).
func logo_for(language: String) -> String:
	return logos.get(language, logos.get("default", ""))


func seal_for(language: String) -> String:
	return seals.get(language, seals.get("default", ""))


## Whether `language` leads with a title of its own (the others lead with the English one).
func own_title(language: String) -> bool:
	return logos.has(language)


## The line under `language`'s title: English under a title of its own, Chinese under the English
## one (English, and any language with no title of its own).
func line_for(language: String) -> String:
	return lines.get(language, lines.get("own" if own_title(language) else "english", ""))


static func from_record(reader: ContentRecordReader) -> TitleScreenDefinition:
	var definition := TitleScreenDefinition.new()
	for key: String in ["sun_percent", "logo_percent"]:
		if reader.has(key):
			var pair: Array[int] = reader.integer_list(key)
			if pair.size() != 2:
				reader.fail(key, "expected [x, y]")
			else:
				definition.set(key, pair)
	definition.logo_width_px = reader.integer("logo_width_px", definition.logo_width_px)
	definition.logos = reader.text_map("logos")
	definition.seals = reader.text_map("seals")
	definition.lines = reader.text_map("lines")
	if reader.has("close_ups"):
		var shots := reader.child("close_ups")
		if shots != null:
			definition._read_close_ups(shots)
			shots.finish()
	var choices: ContentRecordReader = reader.child("choices")
	if choices != null:
		for name: String in choices.keys():
			var entry: ContentRecordReader = choices.child(name)
			var choice := Choice.new()
			choice.scene = StringName(entry.text("scene"))
			choice.heroine = entry.boolean("heroine", false)
			if choice.scene not in SCENES:
				entry.fail("scene", "expected one of %s" % [SCENES])
			elif choice.scene not in [&"trail", &"lake"] and not definition.close_ups.has(choice.scene):
				entry.fail("scene", "missing close-up")
			choice.weather = StringName(entry.text("weather", "snow"))
			if choice.weather not in WEATHERS:
				entry.fail("weather", "expected one of %s" % [WEATHERS])
			entry.finish()
			definition.choices[StringName(name)] = choice
		choices.finish()
	if definition.logo_width_px < 64:
		reader.fail("logo_width_px", "must be at least 64")
	reader.finish()
	return definition


func _read_close_ups(shots: ContentRecordReader) -> void:
	for name: String in shots.keys():
		var shot := shots.child(name)
		if shot == null:
			continue
		var view := CloseUp.new()
		view.map_id = StringName(shot.required_text("map"))
		view.cast_zone = StringName(shot.text("cast_zone"))
		view.audience = shot.text_list("audience")
		view.frame = shot.required_text("frame")
		var focus := shot.integer_list("focus")
		if focus.size() == 2:
			view.focus = Vector2(focus[0], focus[1])
		else:
			shot.fail("focus", "expected map [x, y]")
		view.height = shot.required_integer("height")
		view.span = shot.required_integer("span")
		view.pitch = shot.required_integer("pitch")
		view.yaw = shot.required_integer("yaw")
		if shot.has("crop"):
			var crop := shot.integer_list("crop")
			if crop.size() == 4 and crop[2] > crop[0] and crop[3] > crop[1]:
				view.crop = Rect2(crop[0], crop[1], crop[2] - crop[0], crop[3] - crop[1])
			else:
				shot.fail("crop", "expected map [left, top, right, bottom]")
		view.pan_offset_seconds = shot.integer("pan_offset_seconds")
		if view.span <= 0 or view.pitch <= 0 or view.pitch >= 90:
			shot.fail("", "expected a positive span and a pitch between 0 and 90")
		if StringName(name) not in SCENES or name in ["trail", "lake"]:
			shot.fail("", "unknown close-up")
		shot.finish()
		close_ups[StringName(name)] = view
