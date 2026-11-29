class_name MomentBanner
extends Control

## 成长时刻's words (DECISIONS「成长横幅」): a dark silk scroll unrolled from its middle between two
## rollers, what was gained on it in light letters of the interface's own face (the pixel face of
## the shown language, so every language reads it whole), a seal in the moment's colour by the
## words; it stays to be read and rolls up. A long line wraps. One at a time: a new one takes the
## old one's place. Presentation only.

## How the time is spent: unrolling, then (at the end) rolling up.
const ENTER_SHARE: float = 0.14
const LEAVE_SHARE: float = 0.16
## Room round the words (the seal's beside them), the screen's edge kept clear, the widest a line
## goes (share of the screen).
const PAD := Vector2(58.0, 16.0)
const EDGE: float = 12.0
const MOST_WIDE: float = 0.6
const ROLLER: float = 12.0
const SEAL: float = 22.0
## The silk's mounting: its edge top and bottom.
const MOUNT_EDGE: float = 6.0

## The scroll's silk, its mounting's edge and fine line, and the words (growth.json `banner`).
var silk: Color = Color("2b211b")
var mount: Color = Color("4a3626")
var trim: Color = Color("b08a4a")
var ink: Color = Color("f1e4c6")
## The banner's time: 0 just begun .. 1 over.
var progress: float = 1.0
var _text: String = ""
var _colour: Color = UiPalette.GOLD
var _middle: Vector2 = Vector2.ZERO
var _box: Rect2 = Rect2()
var _tween: Tween
var _clip: Control
var _label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = GameTheme.shared()
	_clip = Control.new()
	_clip.name = "Clip"
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_clip)
	_label = Label.new()
	_label.name = "Words"
	_label.theme_type_variation = &"PlaceCaption"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The words come in the shown language already.
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_clip.add_child(_label)
	visible = false


## `text` shown round `middle` (this control's space) for `seconds`, `colour` the moment's, the
## words `font_size` (the nearest size the face is crisp at). False (nothing shown) with no words
## or no time.
func present(text: String, middle: Vector2, colour: Color, seconds: float, font_size: int) -> bool:
	clear()
	if text.is_empty() or seconds <= 0.0:
		return false
	_text = text
	_colour = colour
	_middle = middle
	_label.text = text
	_label.add_theme_font_size_override("font_size", GameTheme.text_size(font_size))
	_label.add_theme_color_override("font_color", ink)
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	_fit()
	progress = 0.0
	visible = true
	_tween = create_tween()
	_tween.tween_property(self, "progress", 1.0, seconds)
	_tween.tween_callback(clear)
	_follow()
	return true


## Nothing shown.
func clear() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	_text = ""
	progress = 1.0
	modulate.a = 1.0
	visible = false
	queue_redraw()


func showing() -> bool:
	return not _text.is_empty() and progress < 1.0


func shown_text() -> String:
	return _text if showing() else ""


## Where the scroll stands open (tests).
func box() -> Rect2:
	return _box


## How far it has unrolled (0..1) and how much of it is still open at the end (1..0).
func enter() -> float:
	return clampf(progress / ENTER_SHARE, 0.0, 1.0)


func stay() -> float:
	return clampf((1.0 - progress) / LEAVE_SHARE, 0.0, 1.0)


## The words' lines at most MOST_WIDE of the screen; the scroll round them kept on the screen.
func _fit() -> void:
	var area: Vector2 = get_size()
	var font: Font = _label.get_theme_font("font")
	var font_size: int = _label.get_theme_font_size("font_size")
	var most: float = maxf(120.0, minf(area.x * MOST_WIDE, area.x - 2.0 * EDGE) - 2.0 * PAD.x)
	var wide: float = ceilf(font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x) + 4.0
	_label.autowrap_mode = TextServer.AUTOWRAP_OFF if wide <= most else TextServer.AUTOWRAP_WORD_SMART
	var width: float = minf(wide, most)
	_label.custom_minimum_size = Vector2(width, 0.0)
	_label.size = Vector2(width, 0.0)
	var high: float = _label.get_minimum_size().y
	_label.size = Vector2(width, high)
	var outer := Vector2(width, high) + 2.0 * PAD
	_box = Rect2((_middle - outer / 2.0).round(), outer)
	var room: Rect2 = Rect2(Vector2.ZERO, area).grow(-EDGE)
	if room.size.x > _box.size.x and room.size.y > _box.size.y:
		_box.position = _box.position.clamp(room.position, room.end - _box.size)


func _process(_delta: float) -> void:
	if showing():
		_follow()


## The words show only on the silk unrolled so far; they do not move with it.
func _follow() -> void:
	modulate.a = minf(1.0, stay() * 1.6)
	var half: float = _open_half()
	_clip.position = Vector2(_box.get_center().x - half, _box.position.y)
	_clip.size = Vector2(half * 2.0, _box.size.y)
	_label.position = (_box.position + PAD - _clip.position).round()
	queue_redraw()


## How far the scroll is open from its middle (pixels): out as it comes, back as it goes.
func _open_half() -> float:
	var full: float = _box.size.x / 2.0
	if progress >= 1.0 - LEAVE_SHARE:
		return lerpf(ROLLER, full, _ease_out(stay()))
	return lerpf(ROLLER, full, _ease_out(enter()))


func _draw() -> void:
	if not showing():
		return
	var half: float = _open_half()
	var middle: float = _box.get_center().x
	var cloth := Rect2(Vector2(middle - half, _box.position.y), Vector2(half * 2.0, _box.size.y))
	# The silk in its mounting: an edge top and bottom, a fine line inside each, a faint weave.
	draw_rect(cloth, silk)
	draw_rect(Rect2(cloth.position, Vector2(cloth.size.x, MOUNT_EDGE)), mount)
	draw_rect(Rect2(Vector2(cloth.position.x, cloth.end.y - MOUNT_EDGE), Vector2(cloth.size.x, MOUNT_EDGE)), mount)
	draw_rect(Rect2(cloth.position + Vector2(0, MOUNT_EDGE + 2.0), Vector2(cloth.size.x, 2.0)), Color(trim, 0.8))
	draw_rect(Rect2(Vector2(cloth.position.x, cloth.end.y - MOUNT_EDGE - 4.0), Vector2(cloth.size.x, 2.0)), Color(trim, 0.8))
	var row: float = cloth.position.y + MOUNT_EDGE + 7.0
	while row < cloth.end.y - MOUNT_EDGE - 6.0:
		draw_rect(Rect2(Vector2(cloth.position.x, row), Vector2(cloth.size.x, 1.0)), Color(silk.lightened(0.12), 0.35))
		row += 5.0
	# The seal by the words, once the silk is open past it.
	var seal := Rect2(Vector2(_box.position.x + 18.0, _box.get_center().y - SEAL / 2.0), Vector2(SEAL, SEAL))
	if cloth.encloses(seal):
		draw_rect(seal, _colour)
		draw_rect(seal.grow(-3.0), silk.lerp(_colour, 0.45), false, 2.0)
		draw_rect(seal.grow(-8.0), silk.lerp(_colour, 0.45))
	# The rollers, gilt at their ends.
	for x: float in [cloth.position.x - ROLLER / 2.0, cloth.end.x - ROLLER / 2.0]:
		var roller := Rect2(Vector2(x, _box.position.y - 8.0), Vector2(ROLLER, _box.size.y + 16.0))
		draw_rect(roller.grow(1.0), Color(0, 0, 0, 0.35))
		draw_rect(roller, UiPalette.WOOD_SIDE)
		draw_rect(Rect2(roller.position + Vector2(2, 0), Vector2(4, roller.size.y)), UiPalette.WOOD)
		draw_rect(Rect2(roller.position + Vector2(-3, -6), Vector2(ROLLER + 6, 7)), UiPalette.GOLD.darkened(0.35))
		draw_rect(Rect2(Vector2(roller.position.x - 3, roller.end.y - 1), Vector2(ROLLER + 6, 7)), UiPalette.GOLD.darkened(0.35))


static func _ease_out(t: float) -> float:
	return 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 3.0)
