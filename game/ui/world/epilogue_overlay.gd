class_name EpilogueOverlay
extends CanvasLayer

## The ending told over the 沙盘 (终章 C; DECISIONS「结局讲述」): the title screen's own 沙盘 (TitleSand)
## fills the screen, the camera flies to each card's place, and the card's title and lines stand at
## the foot; E, A or a click goes on to the next. A card with more lines than the foot holds is several
## pages (TextPages), its title over each, 继续 in its place at the foot of all of them. It waits for
## the dialogue box to be read out before it begins (the lines said before it are read first), fades in
## and, after the last card, fades out and calls back with whether the journey ends with it.
## Presentation only: what is said is the EpilogueDefinition's, chosen by the rule
## (WorldSessionController.play_epilogue()).

signal finished(final: bool)

const ZOOM: float = 0.95
const FLY_SECONDS: float = 1.6
const FADE_SECONDS: float = 0.8
## The foot takes at most this share of the screen, the 沙盘 has the rest; it holds LEAST_ROWS rows
## however low the screen.
const FOOT_SHARE: float = 0.42
const LEAST_ROWS: int = 3
## How far the words stand in from the screen's sides, as a share of it.
const SIDE_SHARE: float = 0.12
const EDGE: float = 14.0
const GAP: float = 8.0

var sand: TitleSand
var title_label: Label
var lines_label: Label
## 继续 with the key or button the player's device has for it (InputGlyphs), as in the
## dialogue box; a click on it goes on too.
var hint: Button
var _root: Control
var _shade: ColorRect
var _veil: ColorRect
var _cards: Array[Array] = []
var _index: int = -1
## The card's lines, in the shown language, and the pages they make on this screen.
var _said: String = ""
var _pages: Array[String] = []
var _page: int = 0
## How many pages have been shown since play().
var _turned: int = 0
var _final: bool = false
var _pending: bool = false
var _active: bool = false
## The last card read: fading out, every key still its own until it is gone.
var _closing: bool = false
var _wait_for: Callable = Callable()
var _fly: Tween


func _init() -> void:
	name = "EpilogueOverlay"
	layer = 40
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	sand = TitleSand.new()
	_root.add_child(sand)
	_shade = ColorRect.new()
	_shade.name = "Shade"
	_shade.color = Color(0.05, 0.04, 0.03, 0.72)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_shade)
	title_label = Label.new()
	title_label.name = "Title"
	title_label.theme_type_variation = &"HeadingLabel"
	title_label.add_theme_color_override("font_color", UiPalette.LANTERN)
	title_label.add_theme_font_size_override("font_size", 36)
	title_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_root.add_child(title_label)
	lines_label = Label.new()
	lines_label.name = "Lines"
	lines_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# As large as it is made (_lay_out()), not grown by the words of the page before.
	lines_label.clip_text = true
	lines_label.add_theme_font_size_override("font_size", 18)
	lines_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_root.add_child(lines_label)
	hint = Button.new()
	hint.name = "Hint"
	# TRANSLATORS: native (终章 C): under a card of the ending told over the 沙盘: go on.
	hint.text = "继续"
	hint.theme_type_variation = &"QuietButton"
	hint.focus_mode = Control.FOCUS_NONE
	InputGlyphs.decorate(hint, &"interact")
	_root.add_child(hint)
	_veil = ColorRect.new()
	_veil.name = "Veil"
	_veil.color = Color.BLACK
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_veil)
	_root.resized.connect(_lay_out)
	hint.minimum_size_changed.connect(_lay_out)
	visible = false


## Tells `cards` ([[EpilogueDefinition.Card, lines], ...]) once `wait_for` (a Callable -> bool:
## still busy) says nothing else is being read; `final` is passed back on finished.
func play(cards: Array[Array], final: bool, wait_for: Callable = Callable()) -> void:
	_cards = cards
	_final = final
	_index = -1
	_turned = 0
	_wait_for = wait_for
	_pending = true
	_active = true
	_closing = false


## The game menu (CanvasLayer 60, above this one) is up.
func _menu_presented() -> bool:
	var ui := get_parent() as SharedGameplayUI
	return ui != null and ui.menu != null and ui.menu.is_presented()


func active() -> bool:
	return _active


## The card shown now ("" before the first and after the last).
func shown_title() -> String:
	return title_label.text if visible and _index >= 0 else ""


## The page of it shown now.
func shown_lines() -> String:
	return lines_label.text if visible and _index >= 0 else ""


func card_index() -> int:
	return _index


## How many pages have been shown so far, this one with them (0 before the first).
func pages_shown() -> int:
	return _turned


func _process(_delta: float) -> void:
	if not _pending:
		return
	if _wait_for.is_valid() and bool(_wait_for.call()):
		return
	_pending = false
	_begin()


func _begin() -> void:
	visible = true
	_veil.modulate.a = 1.0
	sand.zoom = ZOOM
	if _cards.is_empty():
		_end()
		return
	_show(0)
	create_tween().tween_property(_veil, "modulate:a", 0.0, FADE_SECONDS)


## Whether the page there is can be seen: the black it comes up out of has half gone.
func readable() -> bool:
	return visible and _index >= 0 and _veil.modulate.a < 0.5


## The card's next page, else the next card; after the last, the end. A press while the first is
## still dark was meant for what came before it, and turns nothing.
func advance() -> void:
	if not _active or _pending or _closing or not readable():
		return
	if _page + 1 < _pages.size():
		_turn_to(_page + 1)
		return
	if _index + 1 >= _cards.size():
		_end()
		return
	_show(_index + 1)


func _show(index: int) -> void:
	_index = index
	var card: EpilogueDefinition.Card = _cards[index][0]
	var lines: Array = _cards[index][1]
	title_label.text = TranslationServer.translate(card.title)
	var said: PackedStringArray = []
	for line: String in lines:
		said.append(TranslationServer.translate(line))
	_said = "\n".join(said)
	_pages.clear()
	_lay_out()
	_turn_to(0)
	if not card.place.is_empty():
		if _fly != null:
			_fly.kill()
		_fly = create_tween()
		_fly.tween_property(sand, "centre", sand.place_of(card.place), FLY_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _turn_to(page: int) -> void:
	_page = page
	_turned += 1
	lines_label.text = "" if _pages.is_empty() else _pages[page]


## The foot for the screen as it is now: the title, as many rows as it has room for, 继续 at its
## bottom right; the card's lines in pages of that many rows, the words being read still on the page.
func _lay_out() -> void:
	var view: Vector2 = _root.size
	var title: float = title_label.get_line_height()
	var button: Vector2 = hint.get_combined_minimum_size()
	var row: float = lines_label.get_line_height() + lines_label.get_theme_constant(&"line_spacing")
	var around: float = EDGE + title + GAP + GAP + button.y + EDGE
	var rows: int = maxi(LEAST_ROWS, floori((view.y * FOOT_SHARE - around) / row))
	var top: float = view.y - around - rows * row
	var left: float = roundf(view.x * SIDE_SHARE)
	var width: float = view.x - left * 2.0
	_shade.position = Vector2(0, top)
	_shade.size = Vector2(view.x, view.y - top)
	title_label.position = Vector2(left, top + EDGE)
	title_label.size = Vector2(width, title)
	lines_label.position = Vector2(left, top + EDGE + title + GAP)
	lines_label.size = Vector2(width, rows * row)
	hint.size = button
	hint.position = Vector2(left + width - button.x, view.y - EDGE - button.y)
	var read: int = 0
	for page: int in mini(_page, _pages.size()):
		read += _solid(_pages[page])
	_pages = TextPages.split(_said, rows, _rows_at.bind(width))
	_page = 0
	while _page + 1 < _pages.size() and read >= _solid(_pages[_page]):
		read -= _solid(_pages[_page])
		_page += 1
	if not _pages.is_empty() and _index >= 0:
		lines_label.text = _pages[_page]


## The characters of `text` that are not spaces (pages drop those they are cut at).
static func _solid(text: String) -> int:
	return text.replace("\n", "").replace(" ", "").replace("　", "").length()


## The rows `text` takes as the lines are shown, `width` wide.
func _rows_at(text: String, width: float) -> int:
	var measured := TextParagraph.new()
	measured.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	measured.width = width
	measured.add_string(text, lines_label.get_theme_font(&"font"), lines_label.get_theme_font_size(&"font_size"))
	return measured.get_line_count()


func _end() -> void:
	_closing = true
	var fade := create_tween()
	fade.tween_property(_veil, "modulate:a", 1.0, FADE_SECONDS)
	fade.tween_callback(func() -> void:
		visible = false
		_index = -1
		_closing = false
		_active = false
		finished.emit(_final))


## While it is told, every key and button is its own: E, A or a click goes on. The pause key
## and the menu's are the shell's (系统 and the menu sit above it, the telling standing still
## behind them; 审查修补 M), and while either is up nothing here takes a key.
func _input(event: InputEvent) -> void:
	if not _active or _pending or event.is_echo() or not event.is_pressed():
		return
	if get_tree().paused or _menu_presented() or event.is_action_pressed(&"pause_game") or event.is_action_pressed(&"menu_open"):
		return
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		var click: bool = event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
		if click or event.is_action_pressed(&"interact") or event.is_action_pressed("ui_accept"):
			advance()
