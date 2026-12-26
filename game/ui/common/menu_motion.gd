class_name MenuMotion
extends VBoxContainer
## The menu's page stack. A page shown from the world plays its own opening. During
## a turn the stack takes care of the transition instead, leaving the controls at
## their final positions, focusable and readable from the first frame.

const TURN_SECONDS: float = 0.18
const BACK_SECONDS: float = 0.12
## Longer than the pad's 80 ms repeat. Only the last choice gets the finishing stroke.
const SETTLE_SECONDS: float = 0.13

var _switching: bool = false
var _turn: Tween


## Also works for parts nested in a page, and for pages used outside the menu.
static func switching(part: Control) -> bool:
	var stack := _stack(part)
	return stack != null and stack._switching


## A detail sheet or the settings book gave the underlying page back.
static func returned_to(part: Control) -> void:
	if not part.is_visible_in_tree():
		return
	var stack := _stack(part)
	if stack != null and not stack._switching:
		stack.finish_turn(BACK_SECONDS)


static func _stack(part: Control) -> MenuMotion:
	var parent: Control = part.get_parent_control()
	while parent != null:
		if parent is MenuMotion:
			return parent as MenuMotion
		parent = parent.get_parent_control()
	return null


func begin_turn() -> void:
	_switching = true


func finish_turn(seconds: float) -> void:
	_switching = false
	var rapid: bool = _turn != null and _turn.is_valid()
	cancel_turn()
	if GameContent.catalog().pacing().feel.menu_fade_seconds <= 0.0:
		return
	_turn = create_tween()
	if rapid:
		# Keep the paper steady as long as the player keeps stepping.
		_turn.tween_interval(SETTLE_SECONDS)
	else:
		modulate.a = 0.82
		_turn.tween_property(self, "modulate:a", 1.0, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func cancel_turn() -> void:
	if _turn != null and _turn.is_valid():
		_turn.kill()
	_turn = null
	modulate.a = 1.0
