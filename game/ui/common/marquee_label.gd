class_name MarqueeLabel
extends Control

## One line of text that runs like a marquee when it is wider than its place (owner 2026-11-29: 「战斗
## 时候的招式名如果太长就做成跑马灯效果的」, then of three samples「只在指着的时候动」): shown whole and
## centred when it fits; when it does not, it stands cut at its start with an ellipsis, and while it
## is pointed at (`active`: hovered or focused) it rests at its start, slides until its end shows,
## rests, slides back, again and again. `label` is the text itself (its text, font and colour are
## set on it as on any Label); this control clips it.

## How fast it moves, in pixels a second at the font's own size (FONT_UNIT), and how long it rests
## at either end — long enough to read a word there.
const SPEED: float = 30.0
const REST: float = 1.2
const FONT_UNIT: float = 18.0

## The text (its text, theme overrides and alignment are the caller's).
var label: Label
## Pointed at (hovered or focused): it moves only then, from its start.
var active: bool = false:
	set(value):
		if active != value:
			active = value
			_clock = 0.0
var _clock: float = 0.0


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label = Label.new()
	label.name = "Text"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.minimum_size_changed.connect(update_minimum_size)
	add_child(label)


func _get_minimum_size() -> Vector2:
	return Vector2(0.0, _line_size().y)


## Whether the text is wider than its place now.
func overflowing() -> bool:
	return _line_size().x > size.x + 0.5


## How far the text is moved left now, in pixels (tests).
func offset() -> float:
	return -label.position.x


## The text's own size on one line, whatever the label is given.
func _line_size() -> Vector2:
	var font: Font = label.get_theme_font(&"font")
	var font_size: int = label.get_theme_font_size(&"font_size")
	if font == null:
		return label.get_combined_minimum_size()
	return Vector2(font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, label.get_combined_minimum_size().y)


func _process(delta: float) -> void:
	var line: Vector2 = _line_size()
	var over: float = line.x - size.x
	if over <= 0.5 or not active or not is_visible_in_tree():
		# It fits: whole and centred. It does not and nobody points at it: cut with an ellipsis.
		_clock = 0.0
		_set_cut(over > 0.5)
		label.position = Vector2.ZERO
		label.size = Vector2(size.x, size.y)
		return
	_set_cut(false)
	_clock += delta
	var speed: float = SPEED * maxf(label.get_theme_font_size(&"font_size") / FONT_UNIT, 0.5)
	var travel: float = over / speed
	var turn: float = fmod(_clock, 2.0 * (REST + travel))
	var along: float = 0.0
	if turn < REST:
		along = 0.0
	elif turn < REST + travel:
		along = (turn - REST) / travel
	elif turn < 2.0 * REST + travel:
		along = 1.0
	else:
		along = 1.0 - (turn - 2.0 * REST - travel) / travel
	label.size = Vector2(line.x + 2.0, size.y)
	label.position = Vector2(roundf(-over * smoothstep(0.0, 1.0, along)), 0.0)


func _set_cut(cut: bool) -> void:
	label.clip_text = cut
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if cut else TextServer.OVERRUN_NO_TRIMMING
