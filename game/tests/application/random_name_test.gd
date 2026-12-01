extends RefCounted

## 随机名字 (owner, gamepad support; named in the shown language, owner 2026-11-29): every
## listed language writes the name its own way — the script, the space between surname and
## given name, capitals — every name it can give is a valid name, the given name follows the
## chosen gender, a Korean reading that is an everyday word is never drawn, and the New Game
## screen names in the language the game shows, after a switch too.
const ShellTests := preload("res://tests/application/application_shell_test.gd")
const SHELL := preload("res://scenes/application/application_shell.tscn")
const DRAWS: int = 300

## What a whole name looks like in each listed language.
const SHAPES: Dictionary[String, String] = {
	"zh_CN": "\\A\\p{Han}{2,4}\\z",
	"zh_Hant": "\\A\\p{Han}{2,4}\\z",
	"ja": "\\A\\p{Han}{2,4}\\z",
	"ko": "\\A\\p{Hangul}{2,4}\\z",
	"en": "\\A[A-Z][a-z]* [A-Z][a-z]*(?:'[a-z]+)?\\z",
	"es_419": "\\A[A-Z][a-z]* [A-Z][a-z]*(?:'[a-z]+)?\\z",
	"es_ES": "\\A[A-Z][a-z]* [A-Z][a-z]*(?:'[a-z]+)?\\z",
	"pt_BR": "\\A[A-Z][a-z]* [A-Z][a-z]*(?:'[a-z]+)?\\z",
	"ru": "\\A[А-ЯЁ][а-яёъь]* [А-ЯЁ][а-яёъь]+\\z",
}

var assertions: int = 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	_every_language_has_a_style()
	_names_by_language()
	_korean_everyday_words()
	_unknown_language()
	_shown_language()
	await _shell_follows_the_language(tree)
	return {"assertions": assertions, "failures": failures}


func check(ok: bool, label: String) -> bool:
	assertions += 1
	if not ok:
		failures.append("random_name: " + label)
	return ok


## A language added to languages.json needs only a style in names.json (and its form on each
## name), no code.
func _every_language_has_a_style() -> void:
	var data: Dictionary = NewPlayerRandomName.names()
	var catalog: LanguageCatalog = LanguageCatalog.load_from()
	for language: LanguageDefinition in catalog.languages():
		var code: String = language.code
		check(NewPlayerRandomName.style_code(data, code) == code, "%s has a style of its own" % code)
		check(SHAPES.has(code), "%s has a shape in this suite" % code)
	for code: String in data["styles"]:
		var form: String = data["styles"][code]["form"]
		var missing: Array[String] = []
		for entry: Dictionary in data["surnames"] + data["given"]["male"] + data["given"]["female"]:
			if String(entry.get(form, "")).is_empty():
				missing.append(String(entry["zh_Hans"]))
		check(missing.is_empty(), "%s: every name is written in its form %s: %s" % [code, form, missing])


func _names_by_language() -> void:
	var data: Dictionary = NewPlayerRandomName.names()
	for code: String in data["styles"]:
		var form: String = data["styles"][code]["form"]
		var shape: RegEx = RegEx.create_from_string(SHAPES.get(code, "\\A\\z"))
		var givens: Dictionary[StringName, Array] = {
			CharacterState.GENDER_MALE: _forms(data["given"]["male"], form),
			CharacterState.GENDER_FEMALE: _forms(data["given"]["female"], form),
		}
		var rng := RandomNumberGenerator.new()
		rng.seed = 29
		var wrong: Array[String] = []
		var seen: Dictionary[String, bool] = {}
		for gender: StringName in [CharacterState.GENDER_MALE, CharacterState.GENDER_FEMALE, &""]:
			for draw: int in DRAWS:
				var name: String = NewPlayerRandomName.pick(gender, rng, code)
				seen[name] = true
				var given: Array = givens[gender] if not gender.is_empty() else givens[CharacterState.GENDER_MALE] + givens[CharacterState.GENDER_FEMALE]
				if not NewPlayerNamePolicy.is_valid(name):
					wrong.append("%s (not a valid name)" % name)
				elif shape.search(name) == null:
					wrong.append("%s (not how %s writes a name)" % [name, code])
				elif not given.any(func(g: String) -> bool: return name.ends_with(g)):
					wrong.append("%s (given name not %s)" % [name, gender])
		check(wrong.is_empty(), "%s: every drawn name is the language's own and the gender's: %s" % [code, wrong.slice(0, 8)])
		check(seen.size() > DRAWS, "%s: the names vary (%d different in %d)" % [code, seen.size(), DRAWS * 3])
	# The same draw is the same person in every language: a Traditional name is the Simplified one's characters.
	var hans := RandomNumberGenerator.new()
	hans.seed = 5
	var hant := RandomNumberGenerator.new()
	hant.seed = 5
	var simplified: String = NewPlayerRandomName.pick(CharacterState.GENDER_FEMALE, hans, "zh_CN")
	var traditional: String = NewPlayerRandomName.pick(CharacterState.GENDER_FEMALE, hant, "zh_Hant")
	check(simplified.length() == traditional.length() and _entry_for(data, simplified, "zh_Hans") == _entry_for(data, traditional, "zh_Hant"), "繁體 writes the same name: %s / %s" % [simplified, traditional])


func _korean_everyday_words() -> void:
	var data: Dictionary = NewPlayerRandomName.names()
	var kept_out: Array[String] = []
	for entry: Dictionary in data["surnames"] + data["given"]["male"] + data["given"]["female"]:
		if (entry.get("not_drawn", {}) as Dictionary).has("ko"):
			kept_out.append(String(entry["ko"]))
	check(kept_out.has("사기") and kept_out.has("우동") and kept_out.has("한강"), "사기, 우동 and 한강 are kept out of Korean: %s" % [kept_out])
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var drawn: Array[String] = []
	for draw: int in DRAWS * 2:
		var name: String = NewPlayerRandomName.pick(&"", rng, "ko")
		if kept_out.any(func(word: String) -> bool: return name.ends_with(word)):
			drawn.append(name)
	check(drawn.is_empty(), "no kept-out reading is drawn in Korean: %s" % [drawn])
	# Kept out of Korean only: Chinese still draws them.
	var chinese: Array = NewPlayerRandomName.drawn(data["given"]["female"], "zh_CN", "zh_Hans")
	check(chinese.size() == (data["given"]["female"] as Array).size(), "Chinese draws every given name")


func _unknown_language() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var name: String = NewPlayerRandomName.pick(CharacterState.GENDER_MALE, rng, "fr")
	check(RegEx.create_from_string(SHAPES["zh_CN"]).search(name) != null, "a language with no style names in Chinese: %s" % name)
	check(NewPlayerRandomName.style_code(NewPlayerRandomName.names(), "ko_KR") == "ko", "ko_KR takes Korean's style")
	check(NewPlayerRandomName.style_code(NewPlayerRandomName.names(), "es") == "es_419", "es (how Godot reports es_419) takes es_419's style")
	check(NewPlayerRandomName.style_code(NewPlayerRandomName.names(), "es_ES") == "es_ES", "Spain's Spanish has its own row (pinyin, like es_419)")


## Each listed language applied as Settings applies it: the name with no language given is that
## language's (Godot reports some locales in another form: es_419 as es).
func _shown_language() -> void:
	var catalog: LanguageCatalog = LanguageCatalog.load_from()
	for language: LanguageDefinition in catalog.languages():
		var service := LocalizationService.new(catalog)
		service.apply(language.code)
		var rng := RandomNumberGenerator.new()
		rng.seed = 17
		var names: Array[String] = []
		for draw: int in 20:
			names.append(NewPlayerRandomName.pick(CharacterState.GENDER_MALE, rng))
		var shape: RegEx = RegEx.create_from_string(SHAPES.get(language.code, "\\A\\z"))
		check(names.all(func(name: String) -> bool: return shape.search(name) != null), "%s shown (locale %s): %s" % [language.code, TranslationServer.get_locale(), names.slice(0, 4)])
		service.release()


## The screen names in the shown language: Russian kept in Settings, then switched to English
## in Settings and drawn again.
func _shell_follows_the_language(tree: SceneTree) -> void:
	var settings := ShellTests.MemoryFiles.new()
	settings.files[ApplicationSettingsRepository.SETTINGS_PATH] = (
		"[application]\nschema_version=2\nwindow_mode=\"windowed\"\nlanguage=\"ru\"\n"
	).to_utf8_buffer()
	var shell: ApplicationShellController = SHELL.instantiate()
	shell.configure_before_start(GameSaveStorageProfile.isolated_test("random-name-shell"), ShellTests.MemoryFiles.new(), null, settings)
	tree.root.add_child(shell)
	await _frames(tree, 4)
	check(TranslationServer.get_locale() == "ru", "the shell starts in Russian")
	check(NewPlayerRandomName.shown_language() == "ru", "Russian is the shown language")
	check(shell.request_new_game_from_menu(), "New Game opens the setup")
	shell.select_new_game_gender(CharacterState.GENDER_FEMALE)
	shell.fill_random_name()
	var russian: String = shell.player_name_edit.text
	check(RegEx.create_from_string(SHAPES["ru"]).search(russian) != null, "随机名字 in Russian: %s" % russian)
	check(shell.cancel_new_game_setup() and shell.request_settings_from_main_menu(), "back to Settings")
	var option: OptionButton = shell.language_option
	for index: int in option.item_count:
		if String(option.get_item_metadata(index)) == "en":
			option.select(index)
	check(shell.apply_settings() and TranslationServer.get_locale() == "en", "switched to English")
	await _frames(tree, 2)
	shell.cancel_settings()
	check(shell.request_new_game_from_menu(), "New Game opens the setup again")
	shell.fill_random_name()
	var english: String = shell.player_name_edit.text
	check(RegEx.create_from_string(SHAPES["en"]).search(english) != null, "随机名字 after the switch is English: %s" % english)
	shell.free()
	await _frames(tree, 2)


static func _forms(entries: Array, form: String) -> Array:
	return entries.map(func(entry: Dictionary) -> String: return String(entry[form]))


## The given-name entry a name ends with, in `form`.
static func _entry_for(data: Dictionary, name: String, form: String) -> Dictionary:
	for entry: Dictionary in data["given"]["female"]:
		if name.ends_with(String(entry[form])):
			return entry
	return {}


func _frames(tree: SceneTree, count: int) -> void:
	for frame: int in count:
		await tree.process_frame
