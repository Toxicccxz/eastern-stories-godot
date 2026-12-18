class_name RoomNote
extends Control

## 湖山行笺. The same place as the arrival slip, with the whole description.
## Only the prose scrolls. The title and the way back stay in sight.
signal closed

const Scroll := preload("res://ui/world/martial_scroll.gd")
const WIDTH := 436.0
const INSET := 21.0
const HEADER := 64.0

var title := Label.new()
var prose := Label.new()
var scroll := ScrollContainer.new()
var close_button := Button.new()
var _gate := Control.new()
var _sheet := Control.new()
var _motion: Tween
var _closing := false
var _hills := 0.0


func _init() -> void:
	name = "RoomNote"
	_gate.clip_contents = true
	add_child(_gate)
	_gate.add_child(_sheet)
	_sheet.draw.connect(_paper)
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	title.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", HudArt.RED)
	_sheet.add_child(title)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_to_group(PadSupport.SCROLL_GROUP)
	Scroll.scroll_bar(scroll.get_v_scroll_bar())
	_sheet.add_child(scroll)
	prose.name = "RoomDescription"
	prose.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	prose.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prose.size_flags_horizontal = SIZE_EXPAND_FILL
	prose.add_theme_constant_override("line_spacing", 5)
	Scroll.lettering(prose, Scroll.PEN, 17)
	scroll.add_child(prose)
	close_button.name = "Close"
	close_button.text = "关闭"
	close_button.grow_horizontal = GROW_DIRECTION_BEGIN
	close_button.custom_minimum_size = Vector2(110, 40)
	close_button.set_meta(TitleMenuFx.NO_ARROW, true)
	InputGlyphs.decorate(close_button, &"ui_cancel")
	close_button.pressed.connect(fold)
	_sheet.add_child(close_button)


func fill(place: String, description: String, sky: String) -> void:
	title.text = ShownText.of(place)
	prose.text = ShownText.of(description if sky.is_empty() else description + "\n" + sky)
	scroll.scroll_vertical = 0


## Fit beside the status card when possible. On a portrait screen the note
## can use the space below it, or the safe area itself on a very short screen.
func bounds(area: Rect2, card: Rect2, touch: bool) -> Rect2:
	var beside: float = area.end.x - maxf(area.position.x, card.end.x + 8.0)
	if beside >= 300.0:
		area.position.x = area.end.x - beside
		area.size.x = beside
	elif area.end.y - card.end.y > 240.0:
		var bottom := area.end.y
		area.position.y = card.end.y + 8.0
		area.size.y = bottom - area.position.y
	var w := floorf(minf(WIDTH, area.size.x))
	title.add_theme_font_size_override("font_size", HudArt.Book.fitted(title.text, w - 70, 24))
	var span := title.get_theme_font("font").get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")).x
	_hills = clampf(w - span - 80, 0, 151)
	if _hills < 60:
		_hills = 0
	title.position = Vector2(52, 10)
	title.size = Vector2(maxf(1, w - 70 - _hills), 39)
	title.tooltip_text = title.text if span > title.size.x else ""
	# Measure after wrapping at the actual width. ResponsivePanelLayout applies
	# touch sizes on reflow, including when the window crosses the compact limit.
	prose.add_theme_font_size_override("font_size", 20 if touch else 17)
	prose.size.x = maxf(1, w - INSET * 2)
	close_button.size = close_button.get_minimum_size().max(Vector2(110, 64 if touch else 40))
	var foot := close_button.size.y + 33
	var h := minf(floorf(area.size.y), HEADER + ceilf(prose.get_minimum_size().y) + foot)
	_sheet.size = Vector2(w, h)
	scroll.position = Vector2(INSET, HEADER)
	scroll.size = Vector2(prose.size.x, maxf(1, h - HEADER - foot))
	close_button.position = Vector2(w - INSET, h - 16) - close_button.size
	_sheet.queue_redraw()
	if _motion == null or not _motion.is_running():
		_reveal(1.0)
	return Rect2(Vector2(area.end.x - w, area.position.y), _sheet.size)


func _paper() -> void:
	HudArt.paper(_sheet)
	var w := _sheet.size.x
	HudArt.seal(_sheet, Vector2(18, 16), tr("境"), 26)
	HudArt.hills(_sheet, Rect2(w - _hills - 9, 7, _hills, 43))
	HudArt.Book.line(_sheet, 17, 51, w - 34, HudArt.FADE)
	var y := close_button.position.y + close_button.size.y * 0.5
	var end := close_button.position.x - 13
	if end > INSET:
		HudArt.Ink.grad(_sheet, Rect2(INSET, y, end - INSET, 1), Color("b18752"), Color("d5b278"))
		for x: float in [INSET, end]:
			HudArt.Ink.diamond(_sheet, Vector2(x, y), 3, HudArt.RED)


## Uncover the paper without scaling the pixel font.
func _reveal(amount: float) -> void:
	_gate.size = Vector2(_sheet.size.x, roundf(_sheet.size.y * amount))


func unfold() -> void:
	stop()
	_reveal(0.0)
	BattleSounds.cue(BattleSounds.BRUSH, 1.08, -13)
	_motion = create_tween().set_parallel()
	_motion.tween_method(_reveal, 0.0, 1.0, 0.36).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_motion.tween_property(_sheet, "modulate:a", 1.0, 0.15).from(0.0)
	_motion.tween_property(prose, "modulate:a", 1.0, 0.22).from(0.0).set_delay(0.09)


func fold() -> void:
	if _closing or not is_visible_in_tree():
		return
	_closing = true
	if _motion != null:
		_motion.kill()
	_motion = create_tween().set_parallel()
	_motion.tween_method(_reveal, _gate.size.y / maxf(1, _sheet.size.y), 0.0, 0.19).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_motion.tween_property(_sheet, "modulate:a", 0.0, 0.12).set_delay(0.08)
	_motion.chain().tween_callback(closed.emit)


## Replacing the panel or leaving the map must cancel a pending close.
func stop() -> void:
	if _motion != null:
		_motion.kill()
		_motion = null
	_closing = false
