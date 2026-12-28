class_name LocalizationService
extends RefCounted

## Shows the game in one language: follows the system's unless the player chose one in
## Settings. Only the chosen language's translation is loaded (see LanguageResolver for
## why Godot is not left to pick), the TranslationServer locale is set even for the
## source language so text shaping and system font fallback use Chinese glyph forms, and
## a system-font default takes the language's font list (the bundled 霞鹜文楷 is not one: its
## missing glyphs come from the system's own fallback).

## The Settings preference that follows the system language.
const FOLLOW_SYSTEM: String = ""

## The theme face's own glyphs, kept the first time another language's face goes in.
static var _bundled_face: PackedByteArray = PackedByteArray()
static var _face_shown: String = ""
## The face last lent to the signs (_lend_to_signs), kept after it is taken back: what is on screen
## is laid out once more with the old list of fonts, and one freed by then is an error a letter.
static var _lent_face: Font

var _catalog: LanguageCatalog
var _system_locale: String
var _active: LanguageDefinition
var _loaded: Translation
var _locale_before: String = ""


func _init(catalog: LanguageCatalog = null, system_locale: String = "") -> void:
	_catalog = LanguageCatalog.load_from() if catalog == null else catalog
	_system_locale = OS.get_locale() if system_locale.is_empty() else system_locale


func catalog() -> LanguageCatalog:
	return _catalog


func active_code() -> String:
	return "" if _active == null else _active.code


## A preference that names no listed language (removed since it was saved) follows the system.
func is_known(preference: String) -> bool:
	return preference == FOLLOW_SYSTEM or _catalog.find(preference) != null


func language_for(preference: String) -> LanguageDefinition:
	var language: LanguageDefinition = _catalog.find(preference)
	if language == null:
		language = _catalog.find(LanguageResolver.resolve(_system_locale, _catalog))
	return language


## Returns whether the shown language changed.
func apply(preference: String) -> bool:
	var language: LanguageDefinition = language_for(preference)
	if language == null or language == _active:
		return false
	var translation: Translation = language.translation
	if translation == null and not language.translation_path.is_empty():
		translation = load(language.translation_path) as Translation
		if translation == null:
			push_error("languages: cannot load %s" % language.translation_path)
			return false
		if ShownText.finishes(language.language()):
			translation = FinishedTranslation.new(translation)
	if _active == null:
		_locale_before = TranslationServer.get_locale()
	if _loaded != null:
		TranslationServer.remove_translation(_loaded)
	_loaded = translation
	if _loaded != null:
		TranslationServer.add_translation(_loaded)
	_set_locale(language.code)
	_apply_font(language.font_names)
	_apply_face(language.face_path)
	_lend_to_signs(language)
	GameTheme.brush_hand = language.brush
	_active = language
	return true


## Puts the locale, translations and font back as they were before the first apply()
## (a shell leaving the tree; tests run many shells in one process).
func release() -> void:
	if _active == null:
		return
	if _loaded != null:
		TranslationServer.remove_translation(_loaded)
	_loaded = null
	_active = null
	_set_locale(_locale_before)
	_apply_font(PackedStringArray())
	_apply_face("")
	_lend_to_signs(null)
	GameTheme.brush_hand = true


## The engine tells the tree about a language only when the locale's name changes. Where the
## name stays and only the loaded translation changes (an English system: the source text
## and English both run under `en`), the tree is told by hand, or what is on screen keeps
## the language it had.
static func _set_locale(code: String) -> void:
	var before: String = TranslationServer.get_locale()
	TranslationServer.set_locale(code)
	var loop: MainLoop = Engine.get_main_loop()
	if TranslationServer.get_locale() == before and loop != null:
		loop.notification(MainLoop.NOTIFICATION_TRANSLATION_CHANGED)


static func _apply_font(font_names: PackedStringArray) -> void:
	var font: SystemFont = language_font(ThemeDB.get_project_theme())
	if font != null and font.font_names != font_names:
		font.font_names = font_names


## Puts the face at `face_path` (empty: the bundled one) into the theme's face. The theme's
## face is one FontFile shared by every text, the project theme's and GameTheme's alike, so
## its glyphs change in place and nothing that holds it needs to know.
static func _apply_face(face_path: String) -> void:
	if face_path == _face_shown:
		return
	var face: FontFile = theme_face(ThemeDB.get_project_theme())
	if face == null:
		return
	var glyphs: PackedByteArray = _bundled_face
	if not face_path.is_empty():
		var other: FontFile = load(face_path) as FontFile
		if other == null or other.data.is_empty():
			push_error("languages: cannot load the face %s" % face_path)
			return
		if _bundled_face.is_empty():
			_bundled_face = face.data
		glyphs = other.data
	if glyphs.is_empty():
		return
	face.data = glyphs
	_face_shown = face_path


## Signs, boards and steles are written in 霞鹜文楷, which has no hangul: the system's fonts lend
## it. Where the system has none to lend (a Linux without a Korean font) the language's own
## bundled face does, or every sign would be a row of boxes with the letters' codes in them.
static func _lend_to_signs(language: LanguageDefinition) -> void:
	var font: FontFile = sign_font()
	if font == null:
		return
	if not font.fallbacks.is_empty():
		font.fallbacks = []
	if language != null and not language.face_path.is_empty() and not draws(font, language.name):
		_lent_face = load(language.face_path) as Font
		font.fallbacks = [_lent_face]


## The font of the words written in the world (the theme's Label3D).
static func sign_font() -> FontFile:
	var theme: Theme = ThemeDB.get_project_theme()
	return null if theme == null else theme.get_font(&"font", &"Label3D") as FontFile


## Whether `font`, with what the system lends it, has every letter of `text`.
static func draws(font: Font, text: String) -> bool:
	var line := TextLine.new()
	line.add_string(text, font, 16)
	for glyph: Dictionary in TextServerManager.get_primary_interface().shaped_text_get_glyphs(line.get_rid()):
		if not (glyph["font_rid"] as RID).is_valid():
			return false
	return true


## The bundled pixel face the theme draws its text in: its default font, or the face under
## it (GameTheme's text font is a FontVariation of it); null when it is neither.
static func theme_face(theme: Theme) -> FontFile:
	if theme == null or theme.default_font == null:
		return null
	if theme.default_font is FontFile:
		return theme.default_font as FontFile
	if theme.default_font is FontVariation and (theme.default_font as FontVariation).base_font is FontFile:
		return (theme.default_font as FontVariation).base_font as FontFile
	return null


## The system font the language's font list goes to: the theme's default font when it is one,
## or a system font among its fallbacks; null for a bundled face with none (界面重做: 霞鹜文楷).
## A system font is never chained under the default: one that finds none of its names falls
## back to the theme's own font, a loop (Linux, where 微软雅黑 and the like are missing).
static func language_font(theme: Theme) -> SystemFont:
	if theme == null or theme.default_font == null:
		return null
	if theme.default_font is SystemFont:
		return theme.default_font as SystemFont
	for fallback: Font in theme.default_font.fallbacks:
		if fallback is SystemFont:
			return fallback as SystemFont
	return null
