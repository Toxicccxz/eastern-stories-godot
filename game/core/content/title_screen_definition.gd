class_name TitleScreenDefinition
extends RefCounted

## Main menu scenery, travelers and weather, plus the logo's baked ink masks per language.
## The choice of traveler here only dresses the menu. The player picks a character in setup.
const SCENES: Array[StringName] = [&"trail", &"market", &"lake"]
const WEATHERS: Array[StringName] = [&"snow", &"petal", &"mote", &"needle", &"dust"]


class Choice:
	var scene: StringName = &"trail"
	var heroine: bool = false
	var weather: StringName = &"snow"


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
	var choices: ContentRecordReader = reader.child("choices")
	if choices != null:
		for name: String in choices.keys():
			var entry: ContentRecordReader = choices.child(name)
			var choice := Choice.new()
			choice.scene = StringName(entry.text("scene"))
			choice.heroine = entry.boolean("heroine", false)
			if choice.scene not in SCENES:
				entry.fail("scene", "expected one of %s" % [SCENES])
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
