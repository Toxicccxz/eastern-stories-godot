class_name KeySpans
extends RefCounted

## 关键信息高亮 (过场演出 A; DECISIONS「关键信息高亮」): where in a line as it is shown the words
## stand that the player acts on after reading it. The words are message IDs (a name, a place,
## 子时): each is put into the shown language and looked for in the shown line, so a line's own
## message ID never carries a mark and a translation needs none. A word the shown line does not
## have is simply not lit.

## A line lights this many places at most: more, and nothing stands out.
const LIMIT: int = 2
## A word found by itself (not hand-marked) is at least this long: one 汉字 is in every line.
const MIN_FOUND: int = 2
## The message context of a word as a line writes it, where that differs from the word's own
## translation (an item's name is Cloth Strip; the line says "the strip"; a place called Town Square
## is "the square" in a sentence): a translation may give the word under this context, and the lit
## word is then looked for in that form. Several forms are written one after another with FORMS
## between them (Russian: Хребет Старых сосен | Хребте Старых сосен).
const CONTEXT: StringName = &"lit"
const FORMS: String = "|"
## Words a name may open with that a sentence leaves out or writes otherwise (The Capital → "the
## capital", "to Capital"): a form is also looked for without one of them, when what is left is at
## least BARE letters long (La Orden is not lit as any orden; an A or An is a surname as often).
const ARTICLES: Array[String] = ["the", "el", "la", "los", "las", "os", "as"]
const BARE: int = 6
## A Latin word takes a plural only from this many letters (Lin is not lit in lines, Ye not in yes).
const PLURAL: int = 4
## In a language written in letters a word of a name is found with its ending changed. Latin
## letters: it may take a plural s or es (Officer → Officers, Oficial → oficiales, cap → caps), no
## more (Waiter is not lit in waited, Garden not in gardener). Cyrillic, whose nouns and adjectives
## decline: its last letters may be others and up to ENDING letters may follow — a word of DECLINED
## letters or more its last two (Радужная терраса → Радужной террасе, Хребет → Хребте), a shorter one
## its last (Столица → столице), and in a name of several words a word of three letters too (Янь Вэй
## → Янь Вэя). A form these do not reach is given under CONTEXT.
const DECLINED: int = 6
const ENDING: int = 4

static var _patterns: Dictionary[String, RegEx] = {}


## The places in `shown` (the line on screen, Korean word joiners and all) of `keys` (hand-marked,
## in their order) and then of `found` (the next steps' people, places and things: the longest
## first), as [start, end) character ranges in `shown`, in reading order; LIMIT at most, none
## over another.
static func find(shown: String, keys: Array[String], found: Array[String] = []) -> Array[Vector2i]:
	var spans: Array[Vector2i] = []
	if shown.is_empty() or (keys.is_empty() and found.is_empty()):
		return spans
	# The line without joiners, and where each of its characters stands in `shown`.
	var plain: String = ""
	var at: PackedInt32Array = []
	for index: int in shown.length():
		if shown[index] != KoreanText.WORD_JOINER:
			plain += shown[index]
			at.append(index)
	# Each word's forms, the hand-marked words first in their order, then the found ones, the
	# longest first (a longer name is not lit inside a shorter one's place).
	var words: Array[Array] = []
	var seen: Array[String] = []
	for key: String in keys:
		words.append(forms(key))
		seen.append(word(key))
	var others: Array[Array] = []
	for term: String in found:
		var other: String = word(term)
		if other.length() >= MIN_FOUND and not seen.has(other):
			seen.append(other)
			others.append(forms(term))
	others.sort_custom(func(a: Array, b: Array) -> bool: return String(a[0]).length() > String(b[0]).length())
	words.append_array(others)
	var lower: String = plain.to_lower()
	var taken: Array[Vector2i] = []
	for each: Array in words:
		if taken.size() >= LIMIT:
			break
		# The longest of its forms the line has (Rainbow Terrace lit whole, not only Terrace).
		var best := Vector2i(-1, -1)
		for form: String in each:
			var span: Vector2i = _place(plain, lower, form, taken)
			if span.x >= 0 and (best.x < 0 or span.y - span.x > best.y - best.x):
				best = span
		if best.x >= 0:
			taken.append(best)
	taken.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x)
	for span: Vector2i in taken:
		spans.append(Vector2i(at[span.x], at[span.y - 1] + 1))
	return spans


## The `keys` whose word does not stand in `shown` (the content check lists them by language).
static func missing(shown: String, keys: Array[String]) -> Array[String]:
	var plain: String = KoreanText.without_joiners(shown)
	var lower: String = plain.to_lower()
	var lost: Array[String] = []
	for key: String in keys:
		if not forms(key).any(func(form: String) -> bool: return _place(plain, lower, form, []).x >= 0):
			lost.append(key)
	return lost


## A marked word in the shown language, as it would stand in a line: its first form under CONTEXT
## where the translation gives one, else its own translation.
static func word(key: String) -> String:
	return forms(key)[0]


## Every form a word is looked for in, in the shown language: its forms under CONTEXT (FORMS
## between them) where the translation gives them, then its own translation; each also without an
## article it opens with.
static func forms(key: String) -> Array[String]:
	var written: String = TranslationServer.translate(key, CONTEXT)
	# The forms a line writes it in, then its own translation: a name is also lit as it is called.
	var shown: String = TranslationServer.translate(key)
	if written != key:
		shown = written + FORMS + shown
	var found: Array[String] = []
	for each: String in KoreanText.without_joiners(shown).split(FORMS, false):
		var form: String = each.strip_edges()
		if form.is_empty() or found.has(form):
			continue
		found.append(form)
		var first: String = form.get_slice(" ", 0)
		if form.contains(" ") and ARTICLES.has(first.to_lower()):
			var bare: String = form.substr(first.length()).strip_edges()
			if bare.length() >= BARE and not found.has(bare):
				found.append(bare)
	if found.is_empty():
		found.append(key)
	return found


## Where `form` first stands in `plain` (`lower`: the same line in lower case) clear of `taken`, as
## [start, end); x -1 for nowhere. Written in letters it is found as whole words, in any case, each
## word with the ending it may take (a plural, a Cyrillic case: DECLINED, ENDING; Li is not lit inside
## Lightning); in any other script as it is written.
static func _place(plain: String, lower: String, form: String, taken: Array[Vector2i]) -> Vector2i:
	var none := Vector2i(-1, -1)
	if form.is_empty():
		return none
	if _lettered(form):
		var pattern: RegEx = _pattern(form)
		if pattern == null:
			return none
		for found: RegExMatch in pattern.search_all(lower):
			var span := Vector2i(found.get_start(), found.get_end())
			if not taken.any(func(other: Vector2i) -> bool: return span.x < other.y and span.y > other.x):
				return span
		return none
	var from: int = 0
	while from <= plain.length() - form.length():
		var place: int = plain.find(form, from)
		if place < 0:
			return none
		var end: int = place + form.length()
		if not taken.any(func(span: Vector2i) -> bool: return place < span.y and end > span.x):
			return Vector2i(place, end)
		from = place + 1
	return none


## Whether `form` is written in letters (Latin, Greek, Cyrillic): it opens or closes with one.
static func _lettered(form: String) -> bool:
	return _letter(form[0]) or _letter(form[-1])


## The pattern `form` is found by in a line put in lower case (Godot's RegEx does not fold the
## case of letters past ASCII): its words in order, each with its ending free, whole words.
static func _pattern(form: String) -> RegEx:
	if _patterns.has(form):
		return _patterns[form]
	var words: PackedStringArray = []
	var parts: PackedStringArray = form.to_lower().replace("-", " ").split(" ", false)
	for each: String in parts:
		var letters: int = 0
		for index: int in each.length():
			if _letter(each[index]):
				letters += 1
		var cut: int = 0
		var plural: bool = false
		if letters == each.length():
			var code: int = each.unicode_at(0)
			if code >= 0x400 and code <= 0x52F:
				cut = 2 if letters >= DECLINED else 1 if letters >= 4 or (letters == 3 and parts.size() > 1) else 0
			else:
				plural = code < 0x370 and letters >= PLURAL
		if cut > 0:
			words.append(_escape(each.left(-cut)) + "\\p{L}{0,%d}" % (ENDING + cut))
		elif plural:
			words.append(_escape(each) + "(?:e?s)?")
		else:
			words.append(_escape(each))
	var pattern: RegEx = RegEx.create_from_string("(?<![\\p{L}\\p{N}])" + "[\\s\\-]+".join(words) + "(?![\\p{L}\\p{N}])")
	_patterns[form] = pattern
	return pattern


## `text` as a pattern that matches it as written.
static func _escape(text: String) -> String:
	var out: String = ""
	for index: int in text.length():
		if "\\^$.|?*+()[]{}/".contains(text[index]):
			out += "\\"
		out += text[index]
	return out


static func _letter(character: String) -> bool:
	var code: int = character.unicode_at(0)
	return (code >= 0x30 and code <= 0x39) or (code >= 0x41 and code <= 0x5A) or (code >= 0x61 and code <= 0x7A) or (code >= 0xC0 and code <= 0x24F) or (code >= 0x370 and code <= 0x3FF) or (code >= 0x400 and code <= 0x52F)
