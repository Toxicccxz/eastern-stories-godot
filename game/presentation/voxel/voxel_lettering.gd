class_name VoxelLettering
extends RefCounted

## 碑、匾、幌子上的字: lays a prop's words on the face they are written on, in any language.
##
## The props are drawn for Chinese: a character to a line down a stele, a banner or a blade sign,
## four of them across a board. Words that fit their face that way stay exactly as their prop
## wrote them. The others — "Rainbow Gorge Stone Terrace" for 虹谷石台 — are laid again: whole
## words to a line, as many lines as give the largest letters; down a narrow face (`column`)
## hangul and kana still go one under another, and spelled words turn a quarter, read from the
## top down, where upright they would be too small. Never larger than the prop asked for
## (its `pixel_size`), never past the face.

## Spelled words stay upright on a narrow face while their letters (the em) are this high ...
const UPRIGHT_EM: float = 0.3
## ... or turning them would not make them this much larger.
const TURN_GAIN: float = 1.4
## Lines closer together than the face's own leading, in ems: a board has no room to waste.
const TIGHTER: float = 0.14
## Characters as their prop wrote them may lap their face by this share: a glyph is smaller than its box.
const LAP: float = 0.1
## The slack a line keeps against its wrap (font pixels), over the space the wrap counts at its end.
const SLACK: float = 2.0
## Letters whose strokes overlap in 霞鹜文楷's outlines: a TextMesh cannot fill them and leaves them
## out (鬼門關 read 鬼門). A sign cut in relief that has one is written flat instead.
const OVERLAPPING: String = "關ыН" # NO_TRANSLATE
const ARBITRARY: int = TextServer.BREAK_MANDATORY | TextServer.BREAK_GRAPHEME_BOUND | TextServer.BREAK_TRIM_START_EDGE_SPACES | TextServer.BREAK_TRIM_END_EDGE_SPACES
const WORDS: int = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_TRIM_START_EDGE_SPACES | TextServer.BREAK_TRIM_END_EDGE_SPACES


## The words of a sign's `data` (its `text`, or what `key` holds) in the shown language. A word of
## one or two characters may be something else off a sign (面: noodles over a shop, the "piece"
## shields are counted by): the template has it a second time for signs, and what is written there
## goes first. Data whose word reads another way again names that `context` (兵, the 兵部's flag).
static func words(data: Dictionary, key: String = "text") -> String:
	return ShownText.word(String(data.get(key, "")), StringName(String(data.get("context", "sign"))))


## Lays `label`'s words (its text, font size, pixel size and any wrap already set, and its own
## turn) on a face `face` wide and high, in the world's units, centred on the label.
## What the words then take of it, wide and high, comes back.
static func lay(label: Label3D, face: Vector2, column: bool = false) -> Vector2:
	label.set_meta(&"face", face)
	# The words are in the shown language already. The label would look them up again: Japanese 兵,
	# the 兵部's flag, is also the source of 武器.
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var text: String = label.text
	if text.strip_edges().is_empty():
		return Vector2.ZERO
	var font: Font = _font(label)
	var spelled: bool = _spelled(text)
	if not spelled or label.autowrap_mode == TextServer.AUTOWRAP_OFF:
		var written: Vector2 = _written(label, font)
		if _fit(written, face) >= label.pixel_size * (1.0 if spelled else 1.0 - LAP):
			return written * label.pixel_size
	if spelled:
		# The dot between two names stays at the end of a line, never at the head of the next.
		text = text.replace(" · ", "\u00A0· ")
		label.text = text
	var asked: float = label.pixel_size
	var upright: Dictionary = _wrapped(text, font, label.font_size, face, asked)
	var best: Dictionary = upright
	if column and spelled:
		var turned: Dictionary = _wrapped(text, font, label.font_size, Vector2(face.y, face.x), asked)
		var gain: float = minf(asked, turned["pixel"]) / maxf(0.00001, minf(asked, upright["pixel"]))
		if minf(asked, upright["pixel"]) * label.font_size < UPRIGHT_EM and gain > TURN_GAIN:
			best = turned
			label.rotate_object_local(Vector3.BACK, -PI / 2)
			label.set_meta(&"turned", true)
	elif column:
		# A character to a line, as a board is written down; only a long phrase in hangul or kana,
		# whose words may be told apart across it, is laid across when that is so much larger.
		var em: float = label.font_size * 1.1
		var stacked: Vector2 = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, em, label.font_size, -1, ARBITRARY)
		var ink: Vector2 = _ink(stacked, _leading(text, font, label.font_size))
		var pixel: float = _fit(ink, face)
		if not _phonetic(text) or minf(asked, upright["pixel"]) <= minf(asked, pixel) * TURN_GAIN:
			label.width = em
			label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
			label.pixel_size = minf(asked, pixel)
			return ink * label.pixel_size
	label.width = best["width"]
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.line_spacing = -TIGHTER * label.font_size
	label.pixel_size = minf(asked, best["pixel"])
	var taken: Vector2 = best["ink"] * label.pixel_size
	return Vector2(taken.y, taken.x) if label.has_meta(&"turned") else taken


## Whether every letter of `text` can stand in relief (a TextMesh).
static func solid(text: String) -> bool:
	for i: int in OVERLAPPING.length():
		if text.contains(OVERLAPPING[i]):
			return false
	return true


## The widths and heights `label`'s letters take as its prop wrote them, in font pixels.
static func _written(label: Label3D, font: Font) -> Vector2:
	var width: float = label.width
	var breaks: int = WORDS
	match label.autowrap_mode:
		TextServer.AUTOWRAP_OFF:
			width = -1.0
			breaks = TextServer.BREAK_MANDATORY
		TextServer.AUTOWRAP_ARBITRARY:
			breaks = ARBITRARY
	var block: Vector2 = font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER, width, label.font_size, -1, breaks)
	return _ink(block, _leading(label.text, font, label.font_size))


## The words to a line that give the largest letters on `face`, no larger than `asked`, on as few
## lines as do: {"width": the wrap in font pixels, "pixel": the units a font pixel may take,
## "ink": what the lines then measure in font pixels}.
static func _wrapped(text: String, font: Font, size: int, face: Vector2, asked: float) -> Dictionary:
	var words: Array[float] = []
	var gaps: Array[float] = []
	var space: float = font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var line: float = size + _leading(text, font, size)
	for passage: String in text.split("\n"):
		var gap: float = 0.0
		for word: String in passage.split(" "):
			gap += space
			if word.is_empty():
				continue
			# 汉字 and kana break anywhere: each its own word, no space between.
			var whole: bool = _spelled(word) or _between(word, 0xAC00, 0xD7A3)
			for part: String in [word] if whole else word.split(""):
				words.append(font.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
				gaps.append(gap)
				gap = 0.0
	var widest: float = words.max()
	var tried: Dictionary[int, bool] = {}
	var best: Dictionary = {"width": widest + space + SLACK}
	var best_pixel: float = 0.0
	var best_lines: int = 0
	for first: int in words.size():
		var width: float = 0.0
		for last: int in range(first, words.size()):
			width += words[last] + (gaps[last] if last > first else 0.0)
			if width < widest or tried.has(ceili(width)):
				continue
			tried[ceili(width)] = true
			var lines: int = 1
			var run: float = 0.0
			for i: int in words.size():
				var more: float = words[i] + (gaps[i] if run > 0.0 else 0.0)
				if run + more > width + 0.5:
					lines += 1
					more = words[i]
					run = 0.0
				run += more
			var pixel: float = minf(asked, _fit(Vector2(width, _height(lines, line, size)), face))
			var alike: bool = pixel > best_pixel * 0.98
			if pixel > best_pixel * 1.02 or (alike and lines < best_lines):
				best_pixel = pixel
				best_lines = lines
				best["width"] = width + space + SLACK
	# The text server may break where a space does not say (after a hyphen): measured, not reckoned.
	var drawn: Vector2 = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, best["width"], size, -1, WORDS)
	best["ink"] = Vector2(drawn.x, _height(maxi(1, roundi(drawn.y / line)), line, size))
	best["pixel"] = _fit(best["ink"], face)
	return best


## The height of `rows` lines set TIGHTER, without the blank over the first and under the last.
static func _height(rows: int, line: float, size: int) -> float:
	return rows * line - (rows - 1) * TIGHTER * size - (line - size)


## A block of lines without the leading over its first line and under its last.
static func _ink(block: Vector2, leading: float) -> Vector2:
	return Vector2(block.x, block.y - leading)


## How much higher than its letters a line of `text` is; the faces that lend 文楷 its hangul stand
## taller than it does.
static func _leading(text: String, font: Font, size: int) -> float:
	return maxf(0.0, font.get_string_size(text.replace("\n", " "), HORIZONTAL_ALIGNMENT_LEFT, -1, size).y - size)


static func _fit(ink: Vector2, face: Vector2) -> float:
	return minf(face.x / maxf(1.0, ink.x), face.y / maxf(1.0, ink.y))


static func _font(label: Label3D) -> Font:
	return label.font if label.font != null else ThemeDB.get_project_theme().get_font(&"font", &"Label3D")


## Words spelled with letters (Latin, Cyrillic), which cannot be written one letter under another.
static func _spelled(text: String) -> bool:
	for i: int in text.length():
		var code: int = text.unicode_at(i)
		if code < 0x0530 and String.chr(code).to_upper() != String.chr(code).to_lower():
			return true
	return false


## Written in hangul or kana, at least in part.
static func _phonetic(text: String) -> bool:
	return _between(text, 0xAC00, 0xD7A3) or _between(text, 0x3041, 0x30FA)


static func _between(text: String, first: int, last: int) -> bool:
	for i: int in text.length():
		if text.unicode_at(i) >= first and text.unicode_at(i) <= last:
			return true
	return false
