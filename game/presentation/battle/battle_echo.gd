class_name BattleEcho
extends Control

## 练功 四 (DECISIONS「入门的一问」): a line that comes back to the player in a fight — something
## heard before, which nobody says now (VisionLine.CUE_ECHO). It floats over the fight and goes;
## the fight does not wait for it and nothing can be pressed on it. One at a time.
## Small, beside the player's own head on the side away from the fight, a few short rows,
## following the figure and drifting up as it fades in and out: a thought of their own (owner,
## 2026-12-18, of three ways tried). Its time, size and colour are battle_stage.json's `echo`.
## Presentation only: the rule is the mark the fight's coordinator keeps (FamilyQuestion).

const OUTLINE: Color = Color(0.05, 0.03, 0.02, 0.92)
## How far the line drifts up, the share of its time it fades in and out.
const RISE_PX: float = 26.0
const FADE_SHARE: float = 0.18
## Its rows' greatest width and how far from the head it stands.
const WIDTH: float = 172.0
const GAP: float = 40.0

## Same usable part of the viewport as the camera, between the two banners.
var stage_band: Callable

var _label: Label
var _told: String = ""
var _view: WorldVoxelView
var _actor_id: StringName = &""
var _drift: float = 0.0
var _left: float = 0.0
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## The line shown now, as it was told (empty: none), for tests.
func shown() -> String:
	return _told if _label != null and is_instance_valid(_label) else ""


## How long the line shown still has (0: none): a fight that ends meanwhile keeps its screen
## that long (BattlePresentationController's hold; the player may still skip it).
func left() -> float:
	return _left if _label != null and is_instance_valid(_label) else 0.0


## `text` comes back to `actor_id` (by their figure in `view`; with no figure, at the top of the
## stage) for the seconds battle_stage.json names. With no time to show it, nothing is shown.
func present(view: WorldVoxelView, actor_id: StringName, text: String) -> void:
	clear()
	var look: Dictionary = BattleArena.data().get("echo", {})
	var seconds: float = float(look.get("seconds", 3.2))
	if text.is_empty() or seconds <= 0.0:
		return
	_view = view
	_actor_id = actor_id
	_told = text
	_drift = 0.0
	_left = seconds
	_label = _line(text, Color(String(look.get("ink", "f3e7c9"))), int(look.get("size", 22)))
	_label.modulate.a = 0.0
	var fade: float = seconds * FADE_SHARE
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(self, "_drift", RISE_PX, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_label, "modulate:a", 1.0, fade)
	_tween.tween_property(_label, "modulate:a", 0.0, fade).set_delay(seconds - fade)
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
	_told = ""
	_left = 0.0


## Wrapped into rows no wider than WIDTH (in the UI's scale).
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
	var widest: float = WIDTH * GameTheme.text_size(font_size) / float(font_size)
	if label.size.x > widest:
		label.text = rows(text)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.custom_minimum_size.x = widest
		label.size = Vector2(widest, 0.0)
		label.reset_size()
	return label


## `text` broken after its first comma, where a line of two halves is read in two rows (a script
## without spaces would else break wherever the width ends). Without one, as it is.
static func rows(text: String) -> String:
	for mark: String in ["，", "、", ", "]:
		var at: int = text.find(mark)
		if at > 0 and at + mark.length() < text.length():
			return text.substr(0, at + mark.length()).strip_edges(false, true) + "\n" + text.substr(at + mark.length())
	return text


func _field() -> Rect2:
	var band: Rect2 = stage_band.call() if stage_band.is_valid() else Rect2(0, 0, 1, 1)
	return Rect2(band.position * size, band.size * size).grow(-8)


func _process(delta: float) -> void:
	if _label != null and is_instance_valid(_label):
		_left = maxf(0.0, _left - delta)
		_place()


func _place() -> void:
	var field: Rect2 = _field()
	# Without the figure (no view, or they have left it): at the top of the stage.
	var at: Vector2 = field.position + Vector2((field.size.x - _label.size.x) * 0.5, 2.0 + RISE_PX - _drift)
	if _view != null and is_instance_valid(_view) and _view.camera != null and _view.camera.is_inside_tree() and _view.actors.has(_actor_id):
		var actor: Node3D = _view.actors[_actor_id]
		var model: Node3D = actor.get_child(0) as Node3D if actor.get_child_count() > 0 else actor
		var rise: float = float(BattleArena.data().get("moves", {}).get("rise", 2.3))
		# From the head down (the move's name stands over the head: a line of many rows, as
		# other languages write it, grows downward), on the side away from the fight.
		var head: Vector2 = _view.camera.unproject_position(model.global_position + Vector3.UP * rise * 0.72)
		var outward: bool = head.x <= field.get_center().x
		var beside: float = -GAP - _label.size.x if outward else GAP
		at = head + Vector2(beside, -_label.get_line_height() - _drift)
	_label.position = at.clamp(field.position, (field.end - _label.size).max(field.position))
