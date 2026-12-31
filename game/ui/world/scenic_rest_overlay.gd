class_name ScenicRestOverlay
extends Control

## The world goes on during 静坐. This surface only takes exploration input and briefly
## shows how to get up. The map owns the rest and can end it at any time.
const HINT_SECONDS := 2.0
const FADE_SECONDS := 0.45
const DIRECTIONS: Array[StringName] = [&"move_up", &"move_down", &"move_left", &"move_right"]
var _map: WorldMapController
var _hint := Button.new()
var _elapsed: float = 0.0


func _ready() -> void:
	name = "ScenicRestOverlay"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = GameTheme.shared()
	hide()
	add_child(ExplorationPresentationBlocker.new())
	var foot := CenterContainer.new()
	foot.anchor_top = 0.86
	foot.anchor_bottom = 0.96
	foot.anchor_right = 1.0
	add_child(foot)
	_hint.text = tr("起身")
	_hint.focus_mode = Control.FOCUS_NONE
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(_hint)
	HudArt.button(_hint, false)
	InputGlyphs.decorate(_hint, &"interact")
	set_process(false)
	set_process_input(false)


func follow(map: WorldMapController) -> void:
	var resting := map != null and map.scenic_rest != null
	if visible == resting and (not resting or _map == map):
		return
	_map = map if resting else null
	if resting:
		_hint.text = tr("起身")
	visible = resting
	set_process(resting)
	set_process_input(resting)
	_elapsed = 0.0
	_hint.modulate.a = 1.0


func _process(delta: float) -> void:
	_elapsed += delta
	_hint.modulate.a = 1.0 - smoothstep(HINT_SECONDS, HINT_SECONDS + FADE_SECONDS, _elapsed)
	if _elapsed >= HINT_SECONDS + FADE_SECONDS:
		set_process(false)


func _input(event: InputEvent) -> void:
	if not is_instance_valid(_map) or _map.scenic_rest == null or get_tree().paused:
		return
	var cancel := event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"system_back")
	if not cancel and (event.is_action_pressed(&"menu_open") or event.is_action_pressed(&"pause_game")):
		_map.end_scenic_rest()
		return # Leave the menu key to the shell.
	get_viewport().set_input_as_handled()
	if event.is_echo():
		return
	var click := event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]
	var step := DIRECTIONS.any(func(action: StringName) -> bool: return event.is_action_pressed(action))
	if cancel or click or step or event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept"):
		_map.end_scenic_rest()
