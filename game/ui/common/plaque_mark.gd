class_name PlaqueMark
extends Control

## What a plaque of the 系统 page carries beside its name (DECISIONS「系统页」): a small picture
## of what the row does, in a dark box at its left, and under the name a line of how things stand
## now (上次存档：3 分钟前). The row itself stays the pause's own Button, in one of the theme's
## plaque styles (GameTheme.plaque()), whose pads leave this room; this draws into it and takes
## no input.

enum Kind { RESUME, SAVE, LOAD, SETTINGS, RETURN }

const NODE: String = "PlaqueMark"
## Kept on the button while it is dressed: what it wore before.
const WORE_STYLE: StringName = &"plaque_wore_style"
const WORE_ALIGNMENT: StringName = &"plaque_wore_alignment"

var kind: Kind = Kind.RESUME
var primary: bool = false
var _note: String = ""
var _tall: bool = true
var _big: bool = true


func _init() -> void:
	name = NODE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## `button` becomes a plaque: its name at the left beside the picture of `as_kind`.
static func dress(button: Button, as_kind: Kind, as_primary: bool) -> PlaqueMark:
	var mark: PlaqueMark = of(button)
	if mark == null:
		mark = PlaqueMark.new()
		button.set_meta(WORE_STYLE, button.theme_type_variation)
		button.set_meta(WORE_ALIGNMENT, button.alignment)
		button.add_child(mark)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		# The button redraws when it is switched off or on: so does what it carries.
		button.draw.connect(mark.queue_redraw)
	mark.kind = as_kind
	mark.primary = as_primary
	mark._wear()
	return mark


## `button` as it was before dress().
static func undress(button: Button) -> void:
	var mark: PlaqueMark = of(button)
	if mark == null:
		return
	button.theme_type_variation = button.get_meta(WORE_STYLE, &"")
	button.alignment = button.get_meta(WORE_ALIGNMENT, HORIZONTAL_ALIGNMENT_CENTER)
	button.remove_meta(WORE_STYLE)
	button.remove_meta(WORE_ALIGNMENT)
	button.draw.disconnect(mark.queue_redraw)
	button.remove_child(mark)
	mark.queue_free()


static func of(button: Button) -> PlaqueMark:
	return null if button == null else button.get_node_or_null(NODE) as PlaqueMark


## The line under the name (in the shown language); none on a low plaque.
func set_note(text: String) -> void:
	if _note == text:
		return
	_note = text
	queue_redraw()


func note() -> String:
	return _note


## The line as drawn: "" on a low plaque.
func shown_note() -> String:
	return _note if _tall else ""


## `tall`: a line under the name; `big`: the name in the title's letters.
func set_size_kind(tall: bool, big: bool) -> void:
	if _tall == tall and _big == big:
		return
	_tall = tall
	_big = big
	_wear()
	queue_redraw()


func tall() -> bool:
	return _tall


func _wear() -> void:
	var button: Button = get_parent() as Button
	if button == null:
		return
	var style: StringName = GameTheme.plaque(primary, _tall, _tall and _big)
	if button.theme_type_variation != style:
		button.theme_type_variation = style


## The picture's box inside the plaque.
func box() -> Rect2:
	# As high as the plaque is meant to be, never more than it is (touch-sized rows differ).
	var high: float = minf(GameTheme.PLAQUE_TALL if _tall else GameTheme.PLAQUE_LOW, maxf(size.y, 16.0))
	var margin: float = GameTheme.PLAQUE_BOX_MARGIN if _tall else GameTheme.PLAQUE_BOX_MARGIN - 1.0
	var side: float = high - margin * 2.0
	# The plaque's face ends three texels over its foot (the edge under it).
	return Rect2(margin, maxf((size.y - 3.0 - side) / 2.0, 2.0), side, side)


## Where the line starts.
func note_at() -> Vector2:
	var pad: Vector4 = GameTheme.PLAQUE_PAD_BIG
	return Vector2(pad.x, size.y - 12.0 - float(GameTheme.BODY_SIZE))


func _draw() -> void:
	var button: Button = get_parent() as Button
	var off: bool = button != null and button.disabled
	var frame: Rect2 = box()
	draw_rect(frame, Color(UiPalette.EBONY_SIDE, 0.7))
	draw_rect(frame, Color(UiPalette.OUTLINE, 0.6), false, 1.0)
	var ink: Color = UiPalette.DIM if off else UiPalette.BONE
	_picture(frame.get_center().round(), floorf(frame.size.x * 0.32), ink, off)
	if not _tall or _note.is_empty():
		return
	var font: Font = get_theme_default_font()
	var px: int = GameTheme.BODY_SIZE
	var at: Vector2 = note_at()
	var room: float = size.x - at.x - GameTheme.PLAQUE_PAD_BIG.z
	draw_string(font, at + Vector2(0.0, font.get_ascent(px)), fitted_note(room), HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(ink, 0.55 if off else 0.9))


## The line cut to `room` with an ellipsis (a long language on a narrow column).
func fitted_note(room: float) -> String:
	var font: Font = get_theme_default_font()
	var px: int = GameTheme.BODY_SIZE
	var text: String = KoreanText.without_joiners(_note)
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= room:
		return text
	var keep: int = text.length() - 1
	while keep > 1 and font.get_string_size(text.substr(0, keep) + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		keep -= 1
	return text.substr(0, keep) + "…"


## What the row does, in a few boxes: `s` its half size.
func _picture(at: Vector2, s: float, ink: Color, off: bool) -> void:
	var warm: Color = UiPalette.DIM if off else UiPalette.LANTERN
	var red: Color = UiPalette.DIM if off else UiPalette.LACQUER
	var gold: Color = UiPalette.DIM if off else UiPalette.GOLD
	match kind:
		Kind.RESUME:
			# A lantern.
			draw_rect(Rect2(at.x - s * 0.5, at.y - s * 0.55, s, s * 1.1), warm)
			draw_rect(Rect2(at.x - s * 0.5, at.y - s * 0.55, s, s * 1.1), ink, false, 2.0)
			draw_rect(Rect2(at.x - s * 0.62, at.y - s * 0.75, s * 1.24, s * 0.22), ink)
			draw_rect(Rect2(at.x - s * 0.62, at.y + s * 0.53, s * 1.24, s * 0.22), ink)
			draw_rect(Rect2(at.x - 1.0, at.y - s, 2.0, s * 0.25), ink)
		Kind.SAVE:
			# A brush and the red dot it left.
			draw_line(at + Vector2(s * 0.7, -s * 0.9), at + Vector2(-s * 0.2, s * 0.2), ink, 4.0)
			draw_colored_polygon(PackedVector2Array([at + Vector2(-s * 0.05, s * 0.05), at + Vector2(-s * 0.35, s * 0.35), at + Vector2(-s * 0.55, s * 0.75), at + Vector2(-s * 0.15, s * 0.5)]), UiPalette.INK)
			draw_rect(Rect2(at.x + s * 0.25, at.y + s * 0.4, s * 0.4, s * 0.4), red)
		Kind.LOAD:
			# A scroll.
			draw_rect(Rect2(at.x - s * 0.7, at.y - s * 0.45, s * 1.4, s * 0.9), ink)
			draw_rect(Rect2(at.x - s * 0.9, at.y - s * 0.6, s * 0.28, s * 1.2), ink.darkened(0.25))
			draw_rect(Rect2(at.x + s * 0.62, at.y - s * 0.6, s * 0.28, s * 1.2), ink.darkened(0.25))
			for line: int in 3:
				draw_rect(Rect2(at.x - s * 0.4, at.y - s * 0.25 + line * s * 0.24, s * (0.8 - line * 0.15), 2.0), UiPalette.WOOD_SIDE)
		Kind.SETTINGS:
			# Three rods, a bead on each.
			var beads: Array[float] = [1.0, 0.2, 0.7]
			for line: int in 3:
				var y: float = at.y - s * 0.6 + line * s * 0.6
				draw_rect(Rect2(at.x - s * 0.9, y - 1.0, s * 1.8, 2.0), ink)
				draw_rect(Rect2(at.x - s * 0.7 + beads[line] * s, y - s * 0.2, s * 0.36, s * 0.4), gold)
		Kind.RETURN:
			# A gate.
			draw_rect(Rect2(at.x - s * 0.95, at.y - s * 0.95, s * 1.9, s * 0.18), ink)
			draw_rect(Rect2(at.x - s * 0.8, at.y - s * 0.6, s * 1.6, s * 0.24), ink)
			draw_rect(Rect2(at.x - s * 0.65, at.y - s * 0.6, s * 0.26, s * 1.45), ink)
			draw_rect(Rect2(at.x + s * 0.39, at.y - s * 0.6, s * 0.26, s * 1.45), ink)
