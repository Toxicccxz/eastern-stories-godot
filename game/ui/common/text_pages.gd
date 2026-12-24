class_name TextPages
extends RefCounted

## A long text as pages of a few rows each: the dialogue box's (DECISIONS「长话进对话框」) and the ending's
## cards (「结局讲述」). A page ends with the last line that still fits, else the last sentence, else the
## last pause, else the last word; never after a word or two, and never inside a word.

## What a text is worth being cut at.
enum Cut { NONE, WORD, PAUSE, SENTENCE, LINE }

const SENTENCE_ENDS: String = "。！？!?…."  # NO_TRANSLATE: punctuation
const SENTENCE_CLOSES: String = "”’」』）》\"'»)"  # NO_TRANSLATE: punctuation
const PAUSES: String = "，；、：,;:—"  # NO_TRANSLATE: punctuation


## `text` as pages of at most `rows` rows each, none for an empty text; `rows_of` (a text -> int)
## says how many rows a text takes where it is shown.
static func split(text: String, rows: int, rows_of: Callable) -> Array[String]:
	var pages: Array[String] = []
	var rest: String = text.strip_edges()
	while not rest.is_empty():
		if int(rows_of.call(rest)) <= rows:
			pages.append(rest)
			break
		var cut: int = _page_end(rest, rows, rows_of)
		pages.append(rest.left(cut).strip_edges())
		rest = rest.substr(cut).strip_edges()
	return pages


## Where the first page of `text` ends (the characters it takes).
static func _page_end(text: String, rows: int, rows_of: Callable) -> int:
	var fits: int = _last_fitting(text, rows, rows_of)
	for worth: Cut in [Cut.LINE, Cut.SENTENCE, Cut.PAUSE, Cut.WORD]:
		var at: int = fits
		while at > 0 and _cut_worth(text, at) < worth:
			at -= 1
		if at * 3 >= fits:
			return at
	return fits


## The most characters of `text` that stand in `rows` rows (one at least).
static func _last_fitting(text: String, rows: int, rows_of: Callable) -> int:
	var low: int = 1
	var high: int = text.length()
	while low < high:
		var middle: int = (low + high + 1) / 2
		if int(rows_of.call(text.left(middle))) <= rows:
			low = middle
		else:
			high = middle - 1
	return low


## What `text` would be cut at after its first `at` characters. What closes a quote stays with its
## sentence; between letters a sentence and a pause end only at a space (not in 3,000 or a.m.).
static func _cut_worth(text: String, at: int) -> Cut:
	if at >= text.length():
		return Cut.LINE
	if at < 1:
		return Cut.NONE
	if text[at] == "\n" or text[at - 1] == "\n":
		return Cut.LINE
	if (SENTENCE_ENDS + SENTENCE_CLOSES + PAUSES).contains(text[at]):
		return Cut.NONE
	var last: int = at - 1
	while last > 0 and text[last] in [" ", "　"]:
		last -= 1
	var apart: bool = last < at - 1 or text[at] == " " or text.unicode_at(last) >= FeelDefinition.FIRST_WIDE or text.unicode_at(at) >= FeelDefinition.FIRST_WIDE
	var ended: int = last
	while ended > 0 and SENTENCE_CLOSES.contains(text[ended]):
		ended -= 1
	if apart and SENTENCE_ENDS.contains(text[ended]):
		return Cut.SENTENCE
	if apart and PAUSES.contains(text[last]):
		return Cut.PAUSE
	return Cut.WORD if last < at - 1 or text[at] == " " else Cut.NONE
