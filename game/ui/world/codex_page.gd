class_name CodexPage
extends Control

## The menu's 百科 page (界面重构 C; 界面重做 2): its sections (CodexContent) along the top,
## a section's entries listed on the left and the entry read on the right. A section opens on
## its first entry (a click, or keys or pad moving onto it); moving through the list reads the
## entry under it, and Back / Esc closes the menu as on every tab. Its texts come in the shown
## language from CodexContent.

# TRANSLATORS: the 百科 when a section has nothing in it yet.
const EMPTY_LINES: Array[String] = [
	"",
	"你还没有学会任何武学。",
	"你还没有拿过任何东西。",
	"你还没有遇见过任何门派的人。",
	"你还没有遇见过任何人。",
]
## Meta on the row of moves: what its tiles say, one line a move (shown_text()).
const SAID: StringName = &"said"
const Book := preload("res://ui/world/codex_book.gd")
const Illustration := preload("res://ui/world/codex_illustration.gd")
const Art := preload("res://ui/common/settings_book_art.gd")

var illustration := Illustration.new()
var _book := Book.new()
var _sections := HBoxContainer.new()
var _rank := Label.new()
var _icons: ItemIcons
var _turn: Tween
var _left: float
var _first_article: bool = false
var _seal := Control.new()
var _rule := Control.new()
var _unroll: Tween
var _chapters: Array[Chapter] = []


## A bookmark is for an entry never read this session or a move newly recognised
## in it. Compare the IDs the book actually shows, never translated prose or counts.
class Chapter:
	var read: Dictionary[String, Array] = {}
	var fresh: Dictionary[String, Array] = {}

	func scan(entries: Array[CodexContent.Entry], initial: bool = false) -> void:
		fresh.clear()
		if initial:
			read.clear()
		for entry: CodexContent.Entry in entries:
			if initial:
				read[entry.key] = entry.read_moves
				continue
			var learnt: Array[StringName] = []
			for id: StringName in entry.read_moves:
				if not read.has(entry.key) or not read[entry.key].has(id):
					learnt.append(id)
			if not read.has(entry.key) or not learnt.is_empty():
				fresh[entry.key] = learnt

	func take(key: String) -> Array[StringName]:
		var learnt: Array[StringName] = fresh[key]
		if not read.has(key):
			read[key] = []
		read[key].append_array(learnt)
		fresh.erase(key)
		return learnt

var section_buttons: Array[Button] = []
var entry_list: VBoxContainer
var list_scroll: ScrollContainer
var empty_label: Label
var article: VBoxContainer
var article_scroll: ScrollContainer
var article_title: Label
var article_body: VBoxContainer
## The entry's moves (a 见识录 entry's; null: the entry has none).
var moves: BattleMoveRow
var entry_buttons: Dictionary[String, Button] = {}
## The group heading above each group's first entry, by that entry's key.
var _group_headings: Dictionary[String, Label] = {}
var _section: int = CodexContent.Section.LORE
var _entries: Array[CodexContent.Entry] = []
## The entry read ("" none: the section is empty).
var _open_key: String = ""
var _state: CharacterState
var _entry_group := ButtonGroup.new()


func _init(icons: ItemIcons = null) -> void:
	_icons = icons
	if icons != null:
		icons.icon_ready.connect(_on_icon_ready)
	name = "CodexPage"
	# The page takes the window's height: the list and the entry scroll on their own.
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true
	custom_minimum_size.y = 224
	add_child(_book)
	add_child(illustration)
	_sections.name = "Sections"
	_sections.add_theme_constant_override("separation", 5)
	add_child(_sections)
	var group := ButtonGroup.new()
	for section: int in CodexContent.SECTION_TITLES.size():
		_chapters.append(Chapter.new())
		var button := Button.new()
		button.name = "Section%d" % section
		button.text = CodexContent.SECTION_TITLES[section]
		Book.button(button, true)
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.toggle_mode = true
		button.button_group = group
		button.custom_minimum_size = Vector2(0, 42)
		button.pressed.connect(show_section.bind(section))
		button.focus_entered.connect(_on_section_focused.bind(section))
		button.draw.connect(_draw_tab.bind(section))
		_sections.add_child(button)
		section_buttons.append(button)
	# The D-pad (DECISIONS「手柄焦点区」): walking onto a section shows it, like a 声望 banner;
	# down goes to the entry read, up stays.
	FocusZone.mark(_sections, {SIDE_BOTTOM: focus_target})
	list_scroll = ScrollContainer.new()
	list_scroll.name = "ListScroll"
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_scroll.follow_focus = true
	add_child(list_scroll)
	Book.bar(list_scroll)
	# Up from the list's top goes to the section shown; right goes to the moves of a 见识录 entry,
	# and stays where the entry has none (it scrolls with the right stick).
	FocusZone.mark(list_scroll, {
		SIDE_TOP: func() -> Control: return section_buttons[_section],
		SIDE_RIGHT: func() -> Control: return moves.entry() if moves != null else null,
	})
	entry_list = VBoxContainer.new()
	entry_list.name = "Entries"
	entry_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entry_list.add_theme_constant_override("separation", 2)
	list_scroll.add_child(entry_list)
	article_scroll = ScrollContainer.new()
	article_scroll.name = "ArticleScroll"
	article_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	article_scroll.add_to_group(PadSupport.SCROLL_GROUP)
	add_child(article_scroll)
	Book.bar(article_scroll)
	# Among the moves: left of the first, or B, is the entry they belong to.
	article_scroll.follow_focus = true
	FocusZone.mark(article_scroll, {SIDE_LEFT: focus_target, SIDE_TOP: func() -> Control: return section_buttons[_section]}, focus_target)
	var reading := VBoxContainer.new()
	reading.name = "ReadingRows"
	reading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	article_scroll.add_child(reading)
	empty_label = Label.new()
	empty_label.name = "Empty"
	empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	empty_label.add_theme_color_override("font_color", Book.FADE)
	reading.add_child(empty_label)
	article = VBoxContainer.new()
	article.name = "Article"
	article.add_theme_constant_override("separation", 8)
	reading.add_child(article)
	_rank.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	_rank.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rank.add_theme_color_override("font_color", Book.FADE)
	article.add_child(_rank)
	article_title = Label.new()
	article_title.name = "Title"
	article_title.add_theme_font_override("font", GameTheme.text_font())
	article_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	article_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	article_title.add_theme_color_override("font_color", Book.DARK)
	article_title.custom_minimum_size.y = 40
	article.add_child(article_title)
	illustration.bind_title(article_title)
	_seal.mouse_filter = MOUSE_FILTER_IGNORE
	_seal.size = Vector2(36, 36)
	_seal.pivot_offset = _seal.size * 0.5
	_seal.draw.connect(_stamp)
	article_title.add_child(_seal)
	article_title.resized.connect(_place_seal)
	_rule.mouse_filter = MOUSE_FILTER_IGNORE
	_rule.custom_minimum_size.y = 11
	_rule.draw.connect(_draw_rule)
	article.add_child(_rule)
	article_body = VBoxContainer.new()
	article_body.name = "Body"
	article_body.add_theme_constant_override("separation", 12)
	article.add_child(article_body)
	article.hide()
	resized.connect(_layout_book)
	visibility_changed.connect(_book_visibility)


func _book_visibility() -> void:
	_stop_discovery()
	_finish_turn()
	_first_article = is_visible_in_tree() and not MenuMotion.switching(self)


func finish_opening() -> void:
	_finish_turn()


## A new entry can be chosen even as the book opens. The text, picture and seal
## all belong to that one turn, so they stop together when it is interrupted.
func _finish_turn() -> void:
	if _turn == null:
		return
	_turn.kill()
	_turn = null
	scale = Vector2.ONE
	modulate.a = 1.0
	article_scroll.modulate.a = 1.0
	_shift_text(0.0)
	illustration.finish_slide()
	_seal.scale = Vector2.ONE
	_seal.modulate.a = 1.0


## Full opening from the world. When the player moves down the list, each
## article is legible immediately and only the one they stop on gets stamped.
func _turn_page() -> void:
	if not is_visible_in_tree() or MenuMotion.switching(self):
		return
	var opening := _first_article
	_first_article = false
	if not opening and (not article.visible or GameContent.catalog().pacing().feel.menu_fade_seconds <= 0.0):
		return
	_turn = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if opening:
		_turn.tween_property(self, "scale", Vector2.ONE, 0.48).from(Vector2(0.76, 1)).set_trans(Tween.TRANS_QUART)
		_turn.tween_property(self, "modulate:a", 1.0, 0.25).from(0.0).set_trans(Tween.TRANS_QUART)
		illustration.slide(_turn)
		_turn.tween_property(article_scroll, "modulate:a", 1.0, 0.25).from(0.1)
		_turn.tween_method(_shift_text, 28.0, 0.0, 0.36)
	var delay := 0.18 if opening else MenuMotion.SETTLE_SECONDS
	_seal.modulate.a = 0.0
	_turn.tween_property(_seal, "scale", Vector2.ONE, 0.17 if opening else 0.13).from(Vector2.ONE * (1.6 if opening else 1.26)).set_delay(delay)
	_turn.tween_property(_seal, "modulate:a", 1.0, 0.14 if opening else 0.1).set_delay(delay)


func _layout_book() -> void:
	if size.x < 320 or size.y < 145:
		return
	var split := clampi(roundi(size.x * 0.25), 204, 281)
	_book.split = split
	_book.size = size
	_book.queue_redraw()
	var width := minf(785, size.x - split - 32)
	Art.place(_sections, Rect2(split + (size.x - split - width) / 2, 10, width, 42))
	# Each tab takes the row's width by what its name asks (a long name is not drawn smaller
	# while a short one beside it has room to spare); smaller only where the whole row is short.
	var asked: Array[float] = []
	var asked_all: float = 0.0
	for tab: Button in section_buttons:
		asked.append(GameTheme.text_font().get_string_size(tr(tab.text), HORIZONTAL_ALIGNMENT_LEFT, -1, GameTheme.BODY_SIZE).x + 24.0)
		asked_all += asked[-1]
	var shared: float = width - float(_sections.get_theme_constant("separation") * (section_buttons.size() - 1))
	for index: int in section_buttons.size():
		var tab: Button = section_buttons[index]
		tab.size_flags_stretch_ratio = asked[index]
		var room := shared * asked[index] / asked_all - 24
		tab.add_theme_font_size_override("font_size", Art.fitted(tr(tab.text), room, GameTheme.BODY_SIZE))
		tab.tooltip_text = tab.text
	Art.place(list_scroll, Rect2(25, 123, split - 51, size.y - 150))
	Art.place(illustration, Rect2(split + 21, 73, size.x - split - 41, size.y - 94))
	var inset: int = 32 if size.x >= 920 else 14
	var reserved: float = illustration.fit()
	_left = illustration.position.x + inset
	Art.place(article_scroll, Rect2(illustration.position + Vector2(inset, 21), illustration.size - Vector2(2 * inset + reserved, 40)))
	_fit_title()
	_reveal.call_deferred()


func _reveal() -> void:
	var selected: Button = entry_buttons.get(_open_key)
	if selected != null and selected.is_visible_in_tree():
		list_scroll.ensure_control_visible(selected)
		if _group_headings.has(_open_key) and list_scroll.size.y >= selected.size.y + _group_headings[_open_key].size.y + 2:
			list_scroll.ensure_control_visible(_group_headings[_open_key])


func _fit_title() -> void:
	var wide := GameTheme.text_font().get_string_size(article_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, GameTheme.PIXEL_SIZE).x
	article_title.add_theme_font_size_override("font_size", GameTheme.PIXEL_SIZE if wide <= article_scroll.size.x else GameTheme.BODY_SIZE)
	_place_seal()


func _place_seal() -> void:
	var font: Font = article_title.get_theme_font("font")
	var px: int = article_title.get_theme_font_size("font_size")
	var width: float = font.get_string_size(article_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_seal.visible = width + 52 < article_title.size.x and article_title.size.y >= 36
	_seal.position = Vector2(width + 12, (article_title.size.y - 36) / 2).round()
	_seal.queue_redraw()
	illustration.place_emblem(article_title, width + (52 if _seal.visible else 0))


func _stamp() -> void:
	_seal.draw_set_transform(Vector2(0, 1), -0.067)
	_seal.draw_rect(Rect2(0, 0, 36, 36), Book.RED)
	_seal.draw_rect(Rect2(3, 3, 30, 30), Book.PAPER, false)
	var glyph: String = ["志", "武", "物", "宗", "传"][_section] # NO_TRANSLATE: engraved chapter seals
	_seal.draw_string(preload(GameTheme.BRUSH_FONT_PATH), Vector2(1, 27), glyph, HORIZONTAL_ALIGNMENT_CENTER, 34, 26, Book.PAPER)


func remember(state: CharacterState) -> void:
	_state = state
	for section: int in _chapters.size():
		if section == CodexContent.Section.LORE:
			continue
		_chapters[section].scan(CodexContent.entries(section, state, GameContent.catalog(), true), true)


## Refresh the other bookmarks only on entering the book. Inside it, a turn
## needs just the section being opened.
func fill(state: CharacterState) -> void:
	if state != _state:
		remember(state)
	for section: int in _chapters.size():
		if section != _section and section != CodexContent.Section.LORE:
			_chapters[section].scan(CodexContent.entries(section, state, GameContent.catalog(), true))
			section_buttons[section].queue_redraw()
	_open_section()


func _open_section() -> void:
	_entries = CodexContent.entries(_section, _state, GameContent.catalog())
	if _section != CodexContent.Section.LORE:
		_chapters[_section].scan(_entries)
		section_buttons[_section].queue_redraw()
	for index: int in section_buttons.size():
		section_buttons[index].set_pressed_no_signal(index == _section)
	if _entry(_open_key) == null:
		_open_key = "" if _entries.is_empty() else _entries[0].key
	_rebuild_list()
	_show_article(_entry(_open_key))
	# GameMenu restyles the controls immediately after fill, then sorts the page.
	_layout_book.call_deferred()


## Where keys and pad start: the entry read, else the section shown.
func focus_target() -> Control:
	return entry_buttons.get(_open_key, section_buttons[_section])


func current_section() -> int:
	return _section


func open_key() -> String:
	return _open_key


func entries() -> Array[CodexContent.Entry]:
	return _entries


func show_section(section: int) -> void:
	_section = section
	_open_key = ""
	_open_section()


## A section the keys or pad move onto is shown (a click shows it too).
func _on_section_focused(section: int) -> void:
	if section != _section and _state != null:
		show_section(section)


## Reads `key` beside the list (a click, or keys or pad moving onto it).
func open_entry(key: String) -> void:
	var entry: CodexContent.Entry = _entry(key)
	if entry == null:
		return
	var button: Button = entry_buttons.get(key)
	if key != _open_key:
		_open_key = key
		_show_article(entry)
	# Pressing it in its group lifts the one read before (set_pressed_no_signal would not).
	button.button_pressed = true
	if not button.has_focus() and button.is_visible_in_tree():
		FocusNav.give(button)
	if _group_headings.has(key):
		# A group's first entry keeps its heading in view (follow_focus would scroll it off).
		_reveal.call_deferred()


## Everything the page shows now (tests).
func shown_text() -> String:
	if _open_key.is_empty():
		return empty_label.text
	var lines: Array[String] = [_rank.text + article_title.text]
	for row: Node in article_body.get_children():
		lines.append((row as Label).text if row is Label else String(row.get_meta(SAID, "")))
	return "\n".join(lines)


## The titles listed on the left (tests).
func listed_titles() -> Array[String]:
	var titles: Array[String] = []
	for button: Button in entry_buttons.values():
		titles.append(button.text)
	return titles


func _rebuild_list() -> void:
	for child: Node in entry_list.get_children():
		entry_list.remove_child(child)
		child.queue_free()
	entry_buttons.clear()
	_group_headings.clear()
	var group: String = ""
	for entry: CodexContent.Entry in _entries:
		if entry.group != group and not entry.group.is_empty():
			# A group's heading above its first entry (江湖常识: 入门, 传说); not a stop for keys or pad.
			var heading := Label.new()
			heading.name = "Group%d" % entry_list.get_child_count()
			heading.text = entry.group
			heading.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			heading.add_theme_color_override("font_color", Book.FADE)
			heading.custom_minimum_size.y = 31
			entry_list.add_child(heading)
			_group_headings[entry.key] = heading
		group = entry.group
		var button := Button.new()
		button.name = "Entry%d" % entry_buttons.size()
		Book.button(button, false)
		button.text = _name_of(entry)
		button.tooltip_text = ShownText.of(entry.title)
		if _section == CodexContent.Section.PEOPLE:
			button.icon = PersonPortraits.bust(_portrait_id(entry))
		elif _section == CodexContent.Section.ITEMS and _icons != null:
			button.icon = _icons.icon(entry.key)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		# A title longer than the list is wide goes onto the next line.
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.toggle_mode = true
		button.button_group = _entry_group
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.custom_minimum_size = Vector2(0, 48 if _section in [CodexContent.Section.PEOPLE, CodexContent.Section.ITEMS] else 38)
		button.set_pressed_no_signal(entry.key == _open_key)
		button.pressed.connect(open_entry.bind(entry.key))
		button.focus_entered.connect(open_entry.bind(entry.key))
		if _chapters[_section].fresh.has(entry.key):
			button.draw.connect(_draw_bookmark.bind(button, entry.key))
		entry_list.add_child(button)
		entry_buttons[entry.key] = button
	empty_label.text = EMPTY_LINES[_section]
	list_scroll.visible = not entry_buttons.is_empty()


func _on_icon_ready(id: StringName, texture: Texture2D) -> void:
	if _section == CodexContent.Section.ITEMS and entry_buttons.has(String(id)):
		entry_buttons[String(id)].icon = texture


func _portrait_id(entry: CodexContent.Entry) -> String:
	return PersonLooks.shown_id(String(NpcDefinition.unnamed_id(entry.key)))


## The directory uses names. The full translated title remains on the leaf and tooltip.
func _name_of(entry: CodexContent.Entry) -> String:
	if _section == CodexContent.Section.PEOPLE:
		var person: NpcDefinition = GameContent.catalog().npc(entry.key)
		return ShownText.of(tr(person.display_name))
	return ShownText.of(entry.title)


func _show_article(entry: CodexContent.Entry) -> void:
	_stop_discovery()
	_finish_turn()
	_book.section = tr(CodexContent.SECTION_TITLES[_section])
	_book.index = "%02d / %02d" % [_entries.find(entry) + 1, _entries.size()]
	var texture: Texture2D = PersonPortraits.full(_portrait_id(entry)) if entry != null and _section == CodexContent.Section.PEOPLE else null
	var item: StringName = entry.key if entry != null and _section == CodexContent.Section.ITEMS else &""
	illustration.illustrate(texture, item, _section)
	_layout_book()
	empty_label.visible = entry == null
	article.visible = entry != null
	_turn_page()
	article_scroll.scroll_vertical = 0
	for child: Node in article_body.get_children():
		article_body.remove_child(child)
		child.queue_free()
	moves = null
	if entry == null:
		article_title.text = ""
		return
	# Some languages put the nickname after the name. Preserve that word order.
	var full: String = ShownText.of(entry.title)
	var short_name: String = _name_of(entry)
	var start: int = full.rfind(short_name) if not short_name.is_empty() else -1
	_rank.text = full.left(start) if start > 0 else ""
	article_title.text = full.substr(_rank.text.length())
	_rank.visible = not _rank.text.is_empty()
	_fit_title()
	for paragraph: CodexContent.Paragraph in entry.paragraphs:
		if paragraph.kind == CodexContent.Paragraph.Kind.MOVES:
			moves = BattleMoveRow.new()
			moves.set_meta(SAID, paragraph.text)
			article_body.add_child(moves)
			moves.show_pieces(paragraph.pieces)
			continue
		var label := Label.new()
		label.text = ShownText.of(paragraph.text)
		# Reflow the old fixed-column Chinese NPC descriptions to the actual column.
		if _section == CodexContent.Section.PEOPLE and TranslationServer.get_locale().begins_with("zh"):
			label.text = label.text.replace("\n", "")
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		var head: bool = paragraph.kind == CodexContent.Paragraph.Kind.HEADING
		var note: bool = paragraph.kind == CodexContent.Paragraph.Kind.NOTE
		label.add_theme_color_override("font_color", Book.RED if head else (Book.FADE if note else Book.DARK))
		label.add_theme_constant_override("line_spacing", 6)
		if note:
			label.add_theme_stylebox_override("normal", Art.box(Color("ac672215"), Color.TRANSPARENT, 1, 8))
		article_body.add_child(label)
	if is_visible_in_tree() and _chapters[_section].fresh.has(entry.key):
		if GameContent.catalog().pacing().feel.menu_fade_seconds <= 0.0:
			_read_discovery()
			return
		_unroll = create_tween()
		_unroll.tween_interval(MenuMotion.SETTLE_SECONDS)
		_unroll.tween_callback(_read_discovery)
		_unroll.tween_method(_unfold, 0.0, 1.0, 0.66)


func _read_discovery() -> void:
	var learnt := _chapters[_section].take(_open_key)
	entry_buttons[_open_key].queue_redraw()
	section_buttons[_section].queue_redraw()
	if _unroll != null and moves != null:
		moves.away = learnt
		for id: StringName in learnt:
			moves.land(id, 0.22, null, true)


func _stop_discovery() -> void:
	if _unroll == null:
		return
	_unroll.kill()
	_unroll = null
	_unfold(1.0)
	if moves != null:
		moves.away = []


func _unfold(progress: float) -> void:
	illustration.unfold(progress)
	_rule.queue_redraw()


func _draw_rule() -> void:
	Book.rule(_rule, illustration.unrolled)


func _draw_tab(section: int) -> void:
	if not _chapters[section].fresh.is_empty():
		Book.ribbon(section_buttons[section])


func _draw_bookmark(button: Button, key: String) -> void:
	if _chapters[_section].fresh.has(key):
		Book.ribbon(button)


## Opening can start before the menu has its final size. Animate only the offset.
func _shift_text(offset: float) -> void:
	article_scroll.position.x = _left + offset


func _entry(key: String) -> CodexContent.Entry:
	if key.is_empty():
		return null
	for entry: CodexContent.Entry in _entries:
		if entry.key == key:
			return entry
	return null
