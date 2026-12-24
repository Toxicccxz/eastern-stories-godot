extends RefCounted

## The ending's cards are read whole (DECISIONS「结局讲述」): a card with more lines than the screen's foot
## holds is several pages, none of them running under the screen's edge or into 继续, which keeps its place;
## no word is lost between pages, and a window made smaller while one is read keeps the words being read.
## Every line any player may be told is on its card here at once: the fullest a card can get, in every language.

## The interface's own pixels in a 1280×720 window at 界面大小 100 % and at the largest it gives there.
const VIEWS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(960, 540)]
const LANGUAGES: Array[String] = ["zh_CN", "zh_Hant", "en", "ja", "ko", "ru", "es_ES", "es_419", "pt_BR"]

var assertions: int = 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	var size: Vector2i = tree.root.size
	var factor: float = tree.root.content_scale_factor
	_check_split()
	var service := LocalizationService.new()
	for id: StringName in [&"ending", &"assembly"]:
		var full: Array[Array] = []
		for card: EpilogueDefinition.Card in GameContent.catalog().epilogue(id).cards:
			var lines: Array[String] = []
			for line: EpilogueDefinition.Line in card.lines:
				lines.append(line.text)
			full.append([card, lines])
		_check(full.size() >= 5, "%s: %d cards" % [id, full.size()])
		for language: String in LANGUAGES:
			if not _check(service.apply(language), "%s is there" % language):
				continue
			for view: Vector2i in VIEWS:
				await _read(tree, "%s %s %s" % [id, language, view], full, view)
	service.apply("zh_CN")
	service.release()
	await _check_smaller_window(tree)
	tree.root.content_scale_factor = factor
	tree.root.size = size
	return {"assertions": assertions, "failures": failures}


## TextPages on its own: ten characters a row.
func _check_split() -> void:
	var rows: Callable = func(text: String) -> int:
		var count: int = 0
		for line: String in text.split("\n"):
			count += maxi(1, ceili(line.length() / 10.0))
		return count
	_check(TextPages.split("", 2, rows).is_empty() and TextPages.split("  \n", 2, rows).is_empty(), "nothing: no page")
	_check(TextPages.split("天黑了。", 2, rows) == (["天黑了。"] as Array[String]), "what fits is one page")
	_check(TextPages.split("一二三四五。六七八九十。甲乙丙丁戊己庚辛壬癸。", 2, rows) == (["一二三四五。六七八九十。", "甲乙丙丁戊己庚辛壬癸。"] as Array[String]), "cut after the last sentence that fits")
	_check(TextPages.split("一二三四五。\n六七八九十。甲乙。\n丙丁。", 2, rows) == (["一二三四五。\n六七八九十。甲乙。", "丙丁。"] as Array[String]), "after a whole line first")
	_check(TextPages.split("“走。”然后没有人再说一句话，灯灭了也没有人去点。", 2, rows) == (["“走。”然后没有人再说一句话，", "灯灭了也没有人去点。"] as Array[String]), "not after a word or two: %s" % [TextPages.split("“走。”然后没有人再说一句话，灯灭了也没有人去点。", 2, rows)])
	_check(TextPages.split("walk down to the lake at 3.30 and wait", 2, rows) == (["walk down to the", "lake at 3.30 and", "wait"] as Array[String]), "never inside a word: %s" % [TextPages.split("walk down to the lake at 3.30 and wait", 2, rows)])
	_check(TextPages.split("字".repeat(45), 2, rows) == (["字".repeat(20), "字".repeat(20), "字".repeat(5)] as Array[String]), "nothing to cut at: full pages")


func _see(tree: SceneTree, view: Vector2i) -> void:
	tree.root.size = VIEWS[0]
	tree.root.content_scale_factor = float(VIEWS[0].x) / float(view.x)
	if not tree.root.get_visible_rect().size.is_equal_approx(Vector2(view)):
		_check(false, "the view is %s, not %s" % [tree.root.get_visible_rect().size, view])


func _begun(tree: SceneTree, cards: Array[Array]) -> EpilogueOverlay:
	var overlay := EpilogueOverlay.new()
	tree.root.add_child(overlay)
	overlay.play(cards, false)
	for frame: int in 30:
		if overlay.card_index() >= 0:
			break
		await tree.process_frame
	# A press while the first page is still in the dark was meant for what came before it.
	overlay.advance()
	_check(not overlay.readable() and overlay.pages_shown() == 1, "a press in the dark turns nothing: page %d" % overlay.pages_shown())
	for frame: int in 120:
		if overlay.readable():
			break
		await tree.process_frame
	_check(overlay.readable() and overlay.pages_shown() == 1, "the first page comes up")
	return overlay


func _read(tree: SceneTree, label: String, cards: Array[Array], view: Vector2i) -> void:
	_see(tree, view)
	var overlay: EpilogueOverlay = await _begun(tree, cards)
	var screen: Rect2 = tree.root.get_visible_rect()
	var out: Array[String] = []
	var moved: Array[String] = []
	var button: Rect2 = overlay.hint.get_global_rect()
	var read: Dictionary[int, String] = {}
	for page: int in 400:
		var lines: Rect2 = overlay.lines_label.get_global_rect()
		var rows: int = overlay.lines_label.get_line_count()
		var wide: float = overlay.title_label.get_theme_font(&"font").get_string_size(overlay.shown_title(), HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
		if lines.end.y > button.position.y or not screen.encloses(lines) or not screen.encloses(button) or rows * overlay.lines_label.get_line_height() > lines.size.y or wide > lines.size.x:
			out.append("%s: %d rows, %s, 继续 %s, title %d" % [overlay.shown_title(), rows, lines, button, wide])
		if overlay.hint.get_global_rect() != button:
			moved.append("%s" % overlay.hint.get_global_rect())
		read[overlay.card_index()] = read.get(overlay.card_index(), "") + _bare(overlay.shown_lines())
		var shown: int = overlay.pages_shown()
		overlay.advance()
		if overlay.pages_shown() == shown:
			break
	_check(out.is_empty(), "%s: every page inside the screen and over 继续: %s" % [label, out.slice(0, 2)])
	_check(moved.is_empty(), "%s: 继续 keeps its place: %s" % [label, moved.slice(0, 2)])
	var lost: Array[String] = []
	for index: int in cards.size():
		var said: String = ""
		for line: String in cards[index][1]:
			said += _bare(TranslationServer.translate(line))
		if read.get(index, "") != said:
			lost.append(String(cards[index][0].card_id))
	_check(lost.is_empty(), "%s: every card read whole: %s" % [label, lost])
	overlay.free()


## The window made smaller half way through a card: the words on the page stay on it.
func _check_smaller_window(tree: SceneTree) -> void:
	_see(tree, VIEWS[0])
	var card := EpilogueDefinition.Card.new()
	card.title = "雪亭镇"
	var lines: Array[String] = []
	for index: int in 30:
		lines.append("第%d句，镇上的人都在说这件事，说到最后谁也没有再说下去。" % index)
	var overlay: EpilogueOverlay = await _begun(tree, [[card, lines]])
	overlay.advance()
	var first: String = overlay.shown_lines().get_slice("\n", 0)
	_check(not first.begins_with("第0句") and overlay.card_index() == 0, "the second page of the card: %s" % first)
	_see(tree, VIEWS[1])
	await tree.process_frame
	_check(overlay.shown_lines().contains(first), "a smaller window: the words being read are still there: %s / %s" % [first, overlay.shown_lines()])
	_check(overlay.lines_label.get_global_rect().end.y <= overlay.hint.get_global_rect().position.y and tree.root.get_visible_rect().encloses(overlay.hint.get_global_rect()), "and 继续 still on the screen")
	_see(tree, VIEWS[0])
	await tree.process_frame
	_check(overlay.shown_lines().contains(first), "and in the larger one again: %s" % overlay.shown_lines())
	overlay.free()


static func _bare(text: String) -> String:
	return text.replace("\n", "").replace(" ", "").replace("　", "")


func _check(condition: bool, message: String) -> bool:
	assertions += 1
	if not condition:
		failures.append(message)
	return condition
