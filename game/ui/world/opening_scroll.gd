extends Control
## 素纸长卷. Reflow at the window's pixel grid. Only the clipping edge and
## bottom roller travel, never the text or its scale.
const Art := preload("res://ui/common/settings_book_art.gd")
const Ink := preload("res://ui/common/new_game_ink.gd")
const RULE := Color("ac7943")
const BODY := GameTheme.BODY_SIZE
const TITLE := GameTheme.PIXEL_SIZE

var proceed: Button
var scroll: ScrollContainer
var _story: OpeningDefinition
var _sheet: Control
var _clip: Control
var _rod: Control
var _title: Label
var _closing: Label
var _body: VBoxContainer
var _vertical: bool
var _opened: float = 0.0


func fill(story: OpeningDefinition, action: String) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_clip = Art.layer(self, Rect2())
	_clip.clip_contents = true
	_sheet = Art.layer(_clip, Rect2(), _paper)
	_rod = Art.layer(self, Rect2(), _roller)
	_title = _label(_sheet, TITLE, HudArt.JADE)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_closing = _label(_sheet, BODY, HudArt.RED)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_to_group(PadSupport.SCROLL_GROUP)
	_sheet.add_child(scroll)
	var bar := scroll.get_v_scroll_bar()
	bar.add_theme_stylebox_override("scroll", Art.box(Color("ac834533"), Color.TRANSPARENT, 0, 4))
	for key: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(key, Art.box(HudArt.RED, RULE, 1, 4))
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(_body)
	for paragraph: String in story.paragraphs:
		var line := _label(_body, BODY, HudArt.PEN)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.clip_text = false
	proceed = Button.new()
	proceed.text = action
	_sheet.add_child(proceed)
	HudArt.button(proceed, true)
	proceed.add_theme_font_size_override("font_size", BODY)
	Art.rim(proceed)
	_story = story
	_translate()
	resized.connect(_layout)


func unfold() -> void:
	var tween := create_tween().set_parallel()
	tween.tween_method(_unroll, 0.0, 1.0, 0.84).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	for item: Control in [_body, _closing, proceed]:
		item.modulate.a = 0.0
		tween.tween_property(item, "modulate:a", 1.0, 0.36).set_delay(0.32 if item == _body else 0.52)


func _label(parent: Control, px: int, ink: Color) -> Label:
	var label := Art.label(parent, "", Rect2(), px, ink)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return label


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _story != null:
		_translate()


func _translate() -> void:
	for i: int in _story.paragraphs.size():
		var line := _body.get_child(i) as Label
		line.text = OpeningDefinition.INDENT + tr(_story.paragraphs[i])
	_closing.text = tr(_story.closing) if not _story.closing.is_empty() else ""
	scroll.scroll_vertical = 0
	_layout()


func _layout() -> void:
	var compact: bool = size.y < 675 or size.x < 1220
	var sheet := (size - (Vector2(94, 52) if compact else Vector2(250, 90))).min(Vector2(1080, 680))
	var margin: int = 32 if compact else 60
	var inset: int = 16 if compact else 30
	var title: String = tr(_story.title)
	_vertical = title.length() <= 5 and sheet.y > 350 and sheet.x > 600
	var spine: int = (91 if compact else 150) if _vertical else 0
	var width: float = sheet.x - margin * 2 - spine
	var top: int = inset if _vertical else inset + 52
	Art.place(_sheet, Rect2(Vector2.ZERO, sheet))
	_clip.position = ((size - sheet) * 0.5).round()
	_title.add_theme_font_size_override("font_size", TITLE)
	_title.text = "\n".join(title.split("")) if _vertical else title
	if _vertical:
		Art.place(_title, Rect2(sheet.x - spine - margin, 0, spine + margin - 12, sheet.y - 68))
	else:
		if GameTheme.text_font().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE).x > width:
			_title.add_theme_font_size_override("font_size", BODY)
		Art.place(_title, Rect2(margin, inset, width, 44))
	var foot: float = sheet.y - inset - 44
	Art.place(scroll, Rect2(margin, top, width, foot - top - 16))
	_body.add_theme_constant_override("separation", 4 if compact else 10)
	for line: Label in _body.get_children():
		line.add_theme_constant_override("line_spacing", 2 if compact else 7)
	var button_width: float = maxf(proceed.get_combined_minimum_size().x, 126 if compact else 154)
	Art.place(proceed, Rect2(margin + width - button_width, foot, button_width, 44))
	Art.place(_closing, Rect2(margin, foot, width - button_width - 10, 44))
	queue_redraw()
	_sheet.queue_redraw()
	_unroll(_opened)


func _unroll(amount: float) -> void:
	_opened = amount
	_clip.size = Vector2(_sheet.size.x, roundf(_sheet.size.y * amount))
	Art.place(_rod, Rect2(_clip.position + Vector2.DOWN * _clip.size.y, Vector2(_sheet.size.x, 18)))


func _draw() -> void:
	Ink.grad(self, Rect2(Vector2.ZERO, size), Color("8a5a38"), Color("4f301e"), true)
	if _clip != null:
		_roller(self, _clip.position - Vector2(0, 18))


func _paper(c: Control) -> void:
	HudArt.paper(c)
	for x: float in [10.0, c.size.x - 10]:
		c.draw_rect(Rect2(x, 0, 2, c.size.y), RULE)
	Art.line(c, scroll.position.x, proceed.position.y - 9, scroll.size.x, RULE)
	if _vertical:
		var edge: float = _title.position.x + 12
		for dx: int in [0, 5]:
			c.draw_rect(Rect2(edge + dx, 12, 1, c.size.y - 24), RULE)
		if TranslationServer.get_locale().begins_with("zh"):
			var seal := Vector2(_title.get_rect().get_center().x - 16, _title.get_rect().get_center().y + 106)
			c.draw_rect(Rect2(seal, Vector2(32, 32)), HudArt.RED)
			c.draw_rect(Rect2(seal + Vector2(2, 2), Vector2(28, 28)), HudArt.LIGHT, false)
			# TRANSLATORS: One character on the Chinese opening scroll's preface seal.
			c.draw_string(GameTheme.text_font(), seal + Vector2(0, 22), tr("序"), HORIZONTAL_ALIGNMENT_CENTER, 32, BODY, HudArt.LIGHT)


func _roller(c: Control, at: Vector2 = Vector2.ZERO) -> void:
	var width: float = _sheet.size.x
	for x: float in [-30.0, width]:
		Ink.grad(c, Rect2(at + Vector2(x, -2), Vector2(30, 22)), Color("645338"), Color("c39c58"), true)
		Ink.grad(c, Rect2(at + Vector2(x, 5), Vector2(30, 15)), Color("f4d08d"), Color("523819"), true)
	Ink.grad(c, Rect2(at - Vector2(7, 0), Vector2(width + 14, 18)), Color("33251a"), Color("925132"), true)
	Ink.grad(c, Rect2(at - Vector2(7, -6), Vector2(width + 14, 12)), Color("af7241"), Color("231612"), true)
	for x: float in [0.0, 5.0, width - 7, width - 2]:
		c.draw_rect(Rect2(at + Vector2(x, 0), Vector2(2, 18)), Color("d1a25c"))
