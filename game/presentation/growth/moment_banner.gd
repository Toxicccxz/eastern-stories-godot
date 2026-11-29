class_name MomentBanner
extends Control

## 成长时刻's words (DECISIONS「练功演出」): what was gained written in the interface's own face (the
## pixel face of the shown language, so every language reads it whole), on a surface of the
## interface's materials, the moment's colour on it. It comes in, stays to be read, and goes.
## One at a time: a new one takes the old one's place. Presentation only.
##
## style (growth.json `moments.banner.style`): board, a dark board that drops into place with a
## rule in the moment's colour under the words; band, a dark band across the screen that opens
## from the middle, the colour in its two edges; scroll, a paper scroll unrolled between two
## rollers, a seal in the moment's colour by the words.

const STYLES: Array[String] = ["board", "band", "scroll"]
## How the time is spent: coming in, then (at the end) going.
const ENTER_SHARE: float = 0.14
const LEAVE_SHARE: float = 0.16
## Room round the words, the screen's edge kept clear, the widest a line goes (share of the screen).
const PAD := Vector2(30.0, 12.0)
const EDGE: float = 12.0
const MOST_WIDE: float = 0.6
const CAPTION: Color = Color("fff3dc")
const BAND: Color = Color(0.07, 0.05, 0.04, 0.82)
const ROLLER: float = 12.0
const SEAL: float = 22.0

var style: String = "board"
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
	_label.add_theme_color_override("font_color", ink if style == "scroll" else CAPTION)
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


## Where the banner stands (tests).
func box() -> Rect2:
	return _box


## How far it has come in (0..1) and how much of it is still there (1..0).
func enter() -> float:
	return clampf(progress / ENTER_SHARE, 0.0, 1.0)


func stay() -> float:
	return clampf((1.0 - progress) / LEAVE_SHARE, 0.0, 1.0)


## The words' lines at most MOST_WIDE of the screen; the box round them kept on the screen.
func _fit() -> void:
	var area: Vector2 = get_size()
	var font: Font = _label.get_theme_font("font")
	var font_size: int = _label.get_theme_font_size("font_size")
	var pad: Vector2 = _pad()
	var most: float = maxf(120.0, minf(area.x * MOST_WIDE, area.x - 2.0 * EDGE) - 2.0 * pad.x)
	var wide: float = ceilf(font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x) + 4.0
	_label.autowrap_mode = TextServer.AUTOWRAP_OFF if wide <= most else TextServer.AUTOWRAP_WORD_SMART
	var width: float = minf(wide, most)
	_label.custom_minimum_size = Vector2(width, 0.0)
	_label.size = Vector2(width, 0.0)
	var high: float = _label.get_minimum_size().y
	_label.size = Vector2(width, high)
	var outer := Vector2(width, high) + 2.0 * pad
	_box = Rect2((_middle - outer / 2.0).round(), outer)
	var room: Rect2 = Rect2(Vector2.ZERO, area).grow(-EDGE)
	if room.size.x > _box.size.x and room.size.y > _box.size.y:
		_box.position = _box.position.clamp(room.position, room.end - _box.size)


func _pad() -> Vector2:
	if style == "scroll":
		return PAD + Vector2(SEAL + 6.0, 4.0)
	return PAD


func _process(_delta: float) -> void:
	if showing():
		_follow()


## The words and the clip where the style has them now.
func _follow() -> void:
	var come: float = enter()
	var left: float = stay()
	var inner: Rect2 = _box.grow_individual(-_pad().x, -_pad().y, -_pad().x, -_pad().y)
	match style:
		"band":
			modulate.a = left
			var open: float = _ease_out(come)
			var half: float = size.x / 2.0 * open
			_clip.position = Vector2(size.x / 2.0 - half, _box.position.y)
			_clip.size = Vector2(half * 2.0, _box.size.y)
			var words: float = clampf((come - 0.5) * 2.0, 0.0, 1.0) if progress < ENTER_SHARE else 1.0
			_label.modulate.a = words
			_label.position = (inner.position - _clip.position + Vector2(lerpf(-18.0, 0.0, _ease_out(words)), 0.0)).round()
		"scroll":
			modulate.a = minf(1.0, left * 1.6)
			var half: float = _scroll_half()
			var middle: float = _box.get_center().x
			_clip.position = Vector2(middle - half, _box.position.y)
			_clip.size = Vector2(half * 2.0, _box.size.y)
			_label.modulate.a = 1.0
			_label.position = (inner.position - _clip.position).round()
		_:
			modulate.a = minf(1.0, come * 1.8) * left
			var drop: float = lerpf(-26.0, 0.0, _ease_out_back(come)) - (1.0 - left) * 14.0
			_clip.position = _box.position + Vector2(0.0, drop)
			_clip.size = _box.size
			_label.modulate.a = 1.0
			_label.position = (inner.position - _box.position).round()
	queue_redraw()


## How far the scroll is open from its middle (pixels): out as it comes, back as it goes.
func _scroll_half() -> float:
	var full: float = _box.size.x / 2.0
	var shut: float = ROLLER
	if progress >= 1.0 - LEAVE_SHARE:
		return lerpf(shut, full, _ease_out(stay()))
	return lerpf(shut, full, _ease_out(enter()))


func _draw() -> void:
	if not showing():
		return
	match style:
		"band":
			_draw_band()
		"scroll":
			_draw_scroll()
		_:
			_draw_board()


func _draw_board() -> void:
	var at: Rect2 = Rect2(_clip.position, _clip.size)
	draw_style_box(get_theme_stylebox("panel", &"BannerPanel"), at)
	# The moment's colour: a rule under the words, drawn out from the middle, a block at each end.
	var reach: float = (_box.size.x - 2.0 * PAD.x) * 0.5 * _ease_out(clampf(enter() * 1.4 - 0.2, 0.0, 1.0))
	var y: float = at.end.y - 9.0
	var middle: float = at.get_center().x
	if reach > 2.0:
		draw_rect(Rect2(Vector2(middle - reach, y), Vector2(reach * 2.0, 3.0)).abs(), _colour)
		draw_rect(Rect2(Vector2(middle - reach - 3.0, y - 1.5), Vector2(6.0, 6.0)), _colour.lightened(0.25))
		draw_rect(Rect2(Vector2(middle + reach - 3.0, y - 1.5), Vector2(6.0, 6.0)), _colour.lightened(0.25))


func _draw_band() -> void:
	var height: float = _box.size.y * (1.0 if progress < 1.0 - LEAVE_SHARE else lerpf(0.0, 1.0, _ease_out(stay())))
	var top: float = _box.get_center().y - height / 2.0
	var half: float = _clip.size.x / 2.0
	var middle: float = size.x / 2.0
	# Stepped columns, darkest at the middle and gone toward the ends.
	var step: float = 12.0
	var columns: int = int(ceilf(half / step))
	for column: int in columns:
		var away: float = float(column) * step
		var share: float = 1.0 - smoothstep(0.42, 0.95, away / maxf(1.0, size.x / 2.0))
		share = floorf(share * 12.0) / 12.0
		if share <= 0.0:
			continue
		var shade := Color(BAND, BAND.a * share)
		var edge := Color(_colour, share)
		var w: float = minf(step, half - away)
		for x: float in [middle + away, middle - away - w]:
			draw_rect(Rect2(Vector2(x, top), Vector2(w, height)), shade)
			draw_rect(Rect2(Vector2(x, top - 3.0), Vector2(w, 2.0)), edge)
			draw_rect(Rect2(Vector2(x, top + height + 1.0), Vector2(w, 2.0)), edge)


func _draw_scroll() -> void:
	var half: float = _scroll_half()
	var middle: float = _box.get_center().x
	var paper := Rect2(Vector2(middle - half, _box.position.y), Vector2(half * 2.0, _box.size.y))
	# The silk in its mounting: a darker or lighter edge top and bottom, a fine line inside it,
	# a faint weave across.
	draw_rect(paper, silk)
	var edge: float = 6.0
	draw_rect(Rect2(paper.position, Vector2(paper.size.x, edge)), mount)
	draw_rect(Rect2(Vector2(paper.position.x, paper.end.y - edge), Vector2(paper.size.x, edge)), mount)
	draw_rect(Rect2(paper.position + Vector2(0, edge + 2.0), Vector2(paper.size.x, 2.0)), Color(trim, 0.8))
	draw_rect(Rect2(Vector2(paper.position.x, paper.end.y - edge - 4.0), Vector2(paper.size.x, 2.0)), Color(trim, 0.8))
	var row: float = paper.position.y + edge + 7.0
	while row < paper.end.y - edge - 6.0:
		draw_rect(Rect2(Vector2(paper.position.x, row), Vector2(paper.size.x, 1.0)), Color(silk.lightened(0.12), 0.35))
		row += 5.0
	# The seal by the words, once the paper is open past it.
	var seal := Rect2(Vector2(_box.position.x + PAD.x * 0.6, _box.get_center().y - SEAL / 2.0), Vector2(SEAL, SEAL))
	if paper.encloses(seal):
		draw_rect(seal, _colour)
		draw_rect(seal.grow(-3.0), silk.lerp(_colour, 0.45), false, 2.0)
		draw_rect(seal.grow(-8.0), silk.lerp(_colour, 0.45))
	for x: float in [paper.position.x - ROLLER / 2.0, paper.end.x - ROLLER / 2.0]:
		var roller := Rect2(Vector2(x, _box.position.y - 8.0), Vector2(ROLLER, _box.size.y + 16.0))
		draw_rect(roller.grow(1.0), Color(0, 0, 0, 0.35))
		draw_rect(roller, UiPalette.WOOD_SIDE)
		draw_rect(Rect2(roller.position + Vector2(2, 0), Vector2(4, roller.size.y)), UiPalette.WOOD)
		draw_rect(Rect2(roller.position + Vector2(-3, -6), Vector2(ROLLER + 6, 7)), UiPalette.GOLD.darkened(0.35))
		draw_rect(Rect2(Vector2(roller.position.x - 3, roller.end.y - 1), Vector2(ROLLER + 6, 7)), UiPalette.GOLD.darkened(0.35))


static func _ease_out(t: float) -> float:
	return 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 3.0)


static func _ease_out_back(t: float) -> float:
	var x: float = clampf(t, 0.0, 1.0) - 1.0
	return 1.0 + 2.2 * x * x * x + 1.2 * x * x
