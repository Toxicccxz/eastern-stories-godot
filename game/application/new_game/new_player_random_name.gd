class_name NewPlayerRandomName
extends RefCounted
## A name for the New Game screen's 随机名字 (owner, gamepad support: a pad has no keys to
## type one): a surname and a given name from NAMES_PATH, the given name for the chosen
## gender (either list before one is chosen), written the way the shown language writes a
## person's name (the language's style in NAMES_PATH: which form, and what stands between
## surname and given name; a language with no style writes the default's). Native: ES2's
## login asked for a typed name.

const NAMES_PATH: String = "res://data/new_game/names.json"


## `language` is a languages.json code; empty: the language the game shows now.
static func pick(gender: StringName, rng: RandomNumberGenerator, language: String = "") -> String:
	var data: Dictionary = names()
	var code: String = style_code(data, shown_language() if language.is_empty() else language)
	var style: Dictionary = data["styles"][code]
	var form: String = style["form"]
	var surnames: Array = drawn(data["surnames"], code, form)
	var given: Array = []
	if gender == CharacterState.GENDER_MALE:
		given = drawn(data["given"]["male"], code, form)
	elif gender == CharacterState.GENDER_FEMALE:
		given = drawn(data["given"]["female"], code, form)
	else:
		given = drawn(data["given"]["male"] + data["given"]["female"], code, form)
	var surname: Dictionary = surnames[rng.randi_range(0, surnames.size() - 1)]
	var given_name: Dictionary = given[rng.randi_range(0, given.size() - 1)]
	return String(surname[form]) + String(style["between"]) + String(given_name[form])


static func names() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(NAMES_PATH))


## The language whose text shows: the locale, unless it has no translation loaded (the
## Chinese source shows then, as MessageGrammar.shows_chinese() reads it).
static func shown_language() -> String:
	var locale: String = TranslationServer.get_locale()
	if locale.begins_with("zh") or TranslationServer.get_translation_object(locale) != null:
		return locale
	return ""


## The style `language` writes names in: its own, else the closest one by Godot's locale
## match (TranslationServer reports es_419 as es; ko_KR takes ko), else the default.
static func style_code(data: Dictionary, language: String) -> String:
	var styles: Dictionary = data["styles"]
	if styles.has(language):
		return language
	var best: String = data["default"]
	var best_score: int = 0
	if language.is_empty():
		return best
	for code: String in styles:
		var score: int = TranslationServer.compare_locales(language, code)
		if score > best_score:
			best = code
			best_score = score
	return best


## The entries a language draws: those written in its form and not kept out of it.
static func drawn(entries: Array, code: String, form: String) -> Array:
	return entries.filter(func(entry: Dictionary) -> bool:
		return not String(entry.get(form, "")).is_empty() and not (entry.get("not_drawn", {}) as Dictionary).has(code))
