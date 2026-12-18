class_name BattleEcho
extends Control

## 练功 四 (DECISIONS「入门的一问」): a line that comes back to the player in a fight — something
## heard before, which nobody says now (VisionLine.CUE_ECHO). It floats over the fight and goes;
## the fight does not wait for it and nothing can be pressed on it. One at a time.
## How it comes is battle_stage.json's `echo.style`:
## - rise: small, by the player's own head, following the figure and drifting up as it fades in
##   and out (a thought of their own);
## - write: across the top of the stage, written a character at a time with a thin stroke drawn
##   under it, held, then gone;
## - ring: in the middle of the stage, twice larger and fainter copies of it spreading out and
##   fading as it lands (a sound coming back), the line itself staying a moment.
## Presentation only: the rule is the mark the fight's coordinator keeps (FamilyQuestion).

const STYLE_RISE: String = "rise"
const STYLE_WRITE: String = "write"
const STYLE_RING: String = "ring"
const STYLES: Array[String] = [STYLE_RISE, STYLE_WRITE, STYLE_RING]
const OUTLINE: Color = Color(0.05, 0.03, 0.02, 0.92)
## How far the `rise` line drifts, the share of its time it fades in and out.
const RISE_PX: float = 30.0
const FADE_SHARE: float = 0.18
## `write`: the share of its time the writing takes; `ring`: how large the copies grow.
const WRITE_SHARE: float = 0.34
const RING_SCALES: Array[float] = [1.45, 1.9]

## Same usable part of the viewport as the camera, between the two banners.
var stage_band: Callable

var _label: Label
var _extras: Array[Control] = []
var _view: WorldVoxelView
var _actor_id: StringName = &""
var _style: String = ""
var _drift: float = 0.0
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## The line shown now and how ("" none), for tests.
func shown() -> Array[String]:
	return [_label.text, _style] if _label != null and is_instance_valid(_label) else []


## `text` comes back to `actor_id` (their figure in `view`, for `rise`) for `seconds`, in the
## style battle_stage.json names. With no time to show it, nothing is shown.
func present(view: WorldVoxelView, actor_id: StringName, text: String) -> void:
	clear()
	var look: Dictionary = BattleArena.data().get("echo", {})
	var seconds: float = float(look.get("seconds", 3.2))
	if text.is_empty() or seconds <= 0.0:
		return
	_style = String(look.get("style", STYLE_RISE))
	if not STYLES.has(_style):
		_style = STYLE_RISE
	# A thought by a head needs the head: without the figure it is written across the stage.
	if _style == STYLE_RISE and (view == null or not is_instance_valid(view) or view.camera == null or not view.actors.has(actor_id)):
		_style = STYLE_WRITE
	_view = view
	_actor_id = actor_id
	_drift = 0.0
	var colour := Color(String(look.get("ink", "f3e7c9")))
	var size_key: String = "small_size" if _style == STYLE_RISE else "size"
	_label = _line(text, colour, int(look.get(size_key, 22 if _style == STYLE_RISE else 28)))
	_label.modulate.a = 0.0
	_tween = create_tween()
	var fade: float = seconds * FADE_SHARE
	match _style:
		STYLE_RISE:
			_tween.set_parallel(true)
			_tween.tween_property(self, "_drift", RISE_PX, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_tween.tween_property(_label, "modulate:a", 1.0, fade)
			_tween.tween_property(_label, "modulate:a", 0.0, fade).set_delay(seconds - fade)
		STYLE_WRITE:
			_label.modulate.a = 1.0
			_label.visible_ratio = 0.0
			var stroke := ColorRect.new()
			stroke.mouse_filter = Control.MOUSE_FILTER_IGNORE
			stroke.color = Color(colour, 0.7)
			stroke.size = Vector2(0.0, 2.0)
			add_child(stroke)
			_extras.append(stroke)
			var writing: float = seconds * WRITE_SHARE
			_tween.set_parallel(true)
			_tween.tween_property(_label, "visible_ratio", 1.0, writing)
			_tween.tween_property(stroke, "size:x", _label.size.x, writing).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_tween.tween_property(_label, "modulate:a", 0.0, fade).set_delay(seconds - fade)
			_tween.tween_property(stroke, "modulate:a", 0.0, fade).set_delay(seconds - fade)
		STYLE_RING:
			_tween.set_parallel(true)
			_tween.tween_property(_label, "modulate:a", 1.0, fade * 0.6)
			_tween.tween_property(_label, "modulate:a", 0.0, fade).set_delay(seconds - fade)
			for index: int in RING_SCALES.size():
				var copy: Label = _line(text, colour, int(look.get("size", 28)))
				copy.modulate.a = 0.0
				_extras.append(copy)
				var after: float = 0.22 * index
				var spread: float = seconds * 0.42
				_tween.tween_property(copy, "modulate:a", 0.34 - 0.12 * index, 0.12).set_delay(after)
				_tween.tween_property(copy, "modulate:a", 0.0, spread - 0.12).set_delay(after + 0.12)
				_tween.tween_property(copy, "scale", Vector2.ONE * RING_SCALES[index], spread).set_delay(after).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.chain().tween_callback(clear)
	_place()


## Gone (the fight is over, or another line takes its place).
func clear() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	if _label != null and is_instance_valid(_label):
		_label.queue_free()
	_label = null
	for extra: Control in _extras:
		if is_instance_valid(extra):
			extra.queue_free()
	_extras.clear()
	_style = ""


func _line(text: String, colour: Color, font_size: int) -> Label:
	var label := Label.new()
	label.name = "EchoLine"
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", GameTheme.pixel_font())
	label.add_theme_font_size_override("font_size", GameTheme.text_size(font_size))
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", OUTLINE)
	label.add_theme_constant_override("outline_size", 6)
	add_child(label)
	label.reset_size()
	label.pivot_offset = label.size * 0.5
	return label


func _field() -> Rect2:
	var band: Rect2 = stage_band.call() if stage_band.is_valid() else Rect2(0, 0, 1, 1)
	return Rect2(band.position * size, band.size * size).grow(-8)


func _process(_delta: float) -> void:
	if _label != null and is_instance_valid(_label):
		_place()


func _place() -> void:
	var field: Rect2 = _field()
	var at: Vector2 = field.position + Vector2((field.size.x - _label.size.x) * 0.5, field.size.y * 0.16)
	match _style:
		STYLE_RISE:
			if _view != null and is_instance_valid(_view) and _view.camera != null and _view.camera.is_inside_tree() and _view.actors.has(_actor_id):
				var actor: Node3D = _view.actors[_actor_id]
				var model: Node3D = actor.get_child(0) as Node3D if actor.get_child_count() > 0 else actor
				var rise: float = float(BattleArena.data().get("moves", {}).get("rise", 2.3))
				var head: Vector2 = _view.camera.unproject_position(model.global_position + Vector3.UP * (rise + 0.55))
				at = head - Vector2(_label.size.x * 0.5, _label.size.y + _drift)
		STYLE_RING:
			at = field.position + (field.size - _label.size) * Vector2(0.5, 0.3)
	_label.position = at.clamp(field.position, (field.end - _label.size).max(field.position))
	for extra: Control in _extras:
		if extra is Label:
			extra.position = _label.position
		else:
			extra.position = _label.position + Vector2(0.0, _label.size.y + 2.0)
