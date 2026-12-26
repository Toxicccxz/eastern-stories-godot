class_name DriftSensePanel
extends VBoxContainer

## 游识神通 replaces the chart on the left leaf. The spell and its cost stay on the
## right, where 中止施法 takes the cast button's place.
signal chosen(name: String)
signal cancelled

const Scroll := preload("res://ui/world/martial_scroll.gd")
const COLUMNS := 3
const ROWS := 4
const PAGE_SIZE := COLUMNS * ROWS

var question := Label.new()
var empty_note := Label.new()
var cancel_button := Button.new()
var last_lines := Label.new()
var previous := Button.new()
var next := Button.new()
var _title := Label.new()
var _grid := GridContainer.new()
var _pages := HBoxContainer.new()
var _count := Label.new()
var _names: Array[String] = []
var _page := 0
var _index := 0
var _turn: Tween


func _init() -> void:
	name = "DriftSense"
	hide()
	add_theme_constant_override("separation", 0)
	var head := HBoxContainer.new()
	head.custom_minimum_size.y = 40
	head.add_theme_constant_override("separation", 12)
	add_child(head)
	_title.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	_title.text = "相识录"
	Scroll.heading(_title, 39)
	head.add_child(_title)
	question.text = DriftSenseConjure.PROMPT
	question.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	question.size_flags_horizontal = SIZE_EXPAND_FILL
	question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Scroll.lettering(question)
	head.add_child(question)
	add_child(Scroll.divider(21))
	# Keep the page controls still on the last leaf.
	var strip := Control.new()
	strip.custom_minimum_size.y = 181
	add_child(strip)
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 2)
	strip.add_child(_grid)
	_grid.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	for index: int in PAGE_SIZE:
		var button := MartialChartNode.new()
		var entry := MartialChart.Entry.new()
		entry.key = "name_%d" % index
		entry.kind = MartialChart.Kind.CONJURE
		button.setup(entry, MartialChartNode.Style.SCROLL, false, 1)
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.mouse_entered.connect(button.grab_focus)
		button.focus_entered.connect(_select.bind(index))
		button.focus_exited.connect(_restore_prompt)
		button.pressed.connect(_choose.bind(index))
		_grid.add_child(button)
	# TRANSLATORS: 游识神通's question when the player has met nobody it could go to yet.
	empty_note.text = "你还没有见过什么人。"
	empty_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Scroll.lettering(empty_note)
	strip.add_child(empty_note)
	empty_note.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_pages.add_theme_constant_override("separation", 0)
	add_child(_pages)
	previous.text = "上一页"
	next.text = "下一页"
	_count.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	_count.custom_minimum_size.x = 84
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Scroll.lettering(_count)
	_pages.add_child(previous)
	_pages.add_child(_count)
	_pages.add_child(next)
	for button: Button in [previous, next]:
		button.custom_minimum_size = Vector2(91, 40)
		Scroll.button(button)
		button.pressed.connect(_flip.bind(-1 if button == previous else 1))


func bind_card(rows: VBoxContainer) -> void:
	# TRANSLATORS: drift_sense.c: an empty answer to its question stops the conjuring (中止施法。).
	cancel_button.text = "中止施法"
	cancel_button.custom_minimum_size = Vector2(80, 40)
	cancel_button.size_flags_horizontal = SIZE_SHRINK_BEGIN
	Scroll.button(cancel_button, BrushLook.Role.QUIET)
	cancel_button.pressed.connect(cancelled.emit)
	rows.add_child(cancel_button)
	last_lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Scroll.lettering(last_lines, UiPalette.LACQUER)
	rows.add_child(last_lines)
	finish()


func finish() -> void:
	hide()
	cancel_button.hide()
	last_lines.hide()


func show_names(names: Array[String], lines: Array[ColoredLine] = []) -> void:
	var opening := not visible
	_names = names
	if opening:
		_page = 0
		_index = 0
	show()
	Scroll.heading(_title, 39)
	cancel_button.show()
	last_lines.text = "\n".join(ColoredLine.texts(lines))
	last_lines.visible = not last_lines.text.is_empty()
	_show_page(1 if opening else 0)


func focus_target() -> Control:
	return cancel_button if _names.is_empty() else _grid.get_child(_index) as Control


func _select(index: int) -> void:
	_index = index
	_show_long_name.call_deferred()


## The chart clips long translated names. Let keyboard and pad users read the
## full name in the question's place, too, once the grid has settled.
func _show_long_name() -> void:
	if not is_visible_in_tree() or _names.is_empty():
		return
	var button := focus_target() as MartialChartNode
	if button.has_focus():
		var font := button.get_theme_font("font", "Label")
		var width := font.get_string_size(button.accessibility_name, HORIZONTAL_ALIGNMENT_LEFT, -1, MartialChartNode.SLIP_FONT_SIZE).x
		question.text = button.entry.name if width > button.size.x - MartialChartNode.SLIP_MARGIN else DriftSenseConjure.PROMPT


func _restore_prompt() -> void:
	question.text = DriftSenseConjure.PROMPT


func _choose(index: int) -> void:
	chosen.emit(_names[_page * PAGE_SIZE + index])


func _flip(direction: int) -> void:
	_page += direction
	_index = 0
	_show_page(direction)
	BattleSounds.cue(BattleSounds.BRUSH, 1.29, -18)


func _show_page(direction: int) -> void:
	var total := ceili(float(_names.size()) / PAGE_SIZE)
	_page = clampi(_page, 0, maxi(0, total - 1))
	_pages.visible = total > 1
	previous.disabled = _page == 0
	next.disabled = _page + 1 >= total
	_count.text = "%d / %d" % [_page + 1, total]
	empty_note.visible = _names.is_empty()
	var rows: Array[Array] = []
	var start := _page * PAGE_SIZE
	var count := mini(PAGE_SIZE, _names.size() - start)
	_index = clampi(_index, 0, maxi(0, count - 1))
	for index: int in PAGE_SIZE:
		var button := _grid.get_child(index) as MartialChartNode
		button.visible = index < count
		if not button.visible:
			continue
		var entry := button.entry
		entry.name = _names[start + index]
		button.queue_redraw()
		button.accessibility_name = tr(entry.name)
		if index % COLUMNS == 0:
			rows.append([])
		rows[-1].append(button)
	if is_visible_in_tree():
		var links: Array[Array] = rows.duplicate()
		if total > 1:
			var turns: Array[Button] = []
			for button: Button in [previous, next]:
				if not button.disabled:
					turns.append(button)
			links.append(turns)
		FocusNav.wire_rows(links)
		for row: Array in rows:
			var edge := row[-1] as Control
			edge.focus_neighbor_right = edge.get_path_to(cancel_button)
		if focus_target().has_focus():
			_show_long_name.call_deferred()
		else:
			focus_target().grab_focus()
	if direction != 0 and is_inside_tree():
		if _turn != null:
			_turn.kill()
		_turn = create_tween().set_parallel()
		_turn.tween_property(_grid, "position:x", 0.0, 0.30).from(direction * 30.0).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		_turn.tween_property(_grid, "modulate:a", 1.0, 0.21).from(0.12)


## Authored names on this leaf, in reading order.
func shown_names() -> Array[String]:
	return _names.slice(_page * PAGE_SIZE, (_page + 1) * PAGE_SIZE)
