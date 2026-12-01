class_name TipText
extends RefCounted

## A 新手提示's line with the buttons it names (TipDefinition: `{action}`, `{move}`), on the input
## in use (InputGlyphs): drawn inline by TipCard, written out in brackets for the 百科's
## 提示回顾 (CodexContent) and for tests.


## `text` with each `{action}` written as its buttons' names (【E】, 【W】【A】【S】【D】).
static func written(text: String) -> String:
	var out: String = ""
	for part: String in TipDefinition.token_split(text):
		if part.begins_with("{") and part.ends_with("}"):
			for glyph: InputGlyphs.Glyph in glyphs_of(part.substr(1, part.length() - 2)):
				# TRANSLATORS: a button named in a tip as written out (the 百科's 提示回顾): {key} its name (E, Esc, LB).
				out += TranslationServer.translate("【{key}】").format({"key": InputGlyphs.shown_name(glyph)})
		else:
			out += part
	return out


## The glyphs a `{token}` draws on the input in use, a repeated one once (a pad's stick for all
## four walking directions).
static func glyphs_of(token: String) -> Array[InputGlyphs.Glyph]:
	var glyphs: Array[InputGlyphs.Glyph] = []
	var names: Array[String] = []
	for action: StringName in TipDefinition.token_actions(token):
		var glyph: InputGlyphs.Glyph = InputGlyphs.glyph_for(action)
		if glyph == null:
			continue
		var shown: String = InputGlyphs.shown_name(glyph)
		if names.has(shown):
			continue
		names.append(shown)
		glyphs.append(glyph)
	return glyphs
