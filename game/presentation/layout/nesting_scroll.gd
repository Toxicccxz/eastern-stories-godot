class_name NestingScroll
extends ScrollContainer
## A scroll that holds other scrolls and keeps the focused control in sight.
##
## Godot 4.8's own `ensure_control_visible` needs the inner scroll to have moved first: while its
## rows are not laid out yet (a page just opened, a list just rebuilt) the outer one prints an
## error and stays where it is. This one scrolls as Godot 4.7.2 did, just far enough to show the
## control's whole place. A scroll with no other inside is a plain ScrollContainer.


func _init() -> void:
	# Stays on: Godot's search for the next control looks at rows out of view only where it is.
	follow_focus = true


func _notification(what: int) -> void:
	if what != NOTIFICATION_READY:
		return
	# Godot connects its own follower in this same notification, just before this but after
	# `_ready`; ours takes its place.
	var focus_changed: Signal = get_viewport().gui_focus_changed
	for connection: Dictionary in focus_changed.get_connections():
		var follower: Callable = connection["callable"]
		if follower.get_object() == self:
			focus_changed.disconnect(follower)
	focus_changed.connect(_follow)


func _follow(control: Control) -> void:
	if is_ancestor_of(control):
		reveal(control)


## Scrolls no further than it takes to show `control`, which is somewhere inside.
func reveal(control: Control) -> void:
	var place: Rect2 = (get_global_transform().affine_inverse() * control.get_global_transform()) * Rect2(Vector2.ZERO, control.size)
	var side: float = get_v_scroll_bar().size.x if get_v_scroll_bar().visible else 0.0
	var bottom: float = get_h_scroll_bar().size.y if get_h_scroll_bar().visible else 0.0
	var left: float = side if is_layout_rtl() else 0.0
	var right: float = 0.0 if is_layout_rtl() else side
	scroll_horizontal = int(scroll_horizontal + maxf(minf(place.position.x - left, 0.0), place.end.x - size.x + right))
	scroll_vertical = int(scroll_vertical + maxf(minf(place.position.y, 0.0), place.end.y - size.y + bottom))
