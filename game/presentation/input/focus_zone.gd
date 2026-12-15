class_name FocusZone
extends RefCounted
## A part of a window the D-pad stays in (DECISIONS「手柄焦点区」): a page, a list, a card.
## Moves inside it are the engine's (or explicit wiring); a move that would leave it goes to
## the zone's exit for that side, or stops (a list's end, a page's top). B may step back one
## level first (a card → the node it belongs to). FocusZones applies it at the press; the zone
## is held as meta on its container, so rows rebuilt inside it need no wiring.

const META: StringName = &"focus_zone"
## Meta on a control that handles some arrows itself (true: all four; or an Array of Side).
const OWN_ARROWS: StringName = &"own_arrows"

enum Step {
	## Godot's own focus search picks the next control.
	ENGINE,
	## FocusNav.step: the nearest control straight that way, clipped ones included (a grid of
	## cells, a chart that scrolls).
	BEAM,
}

## Side → Callable() returning the Control to go to (null: stay). A side not here stops.
var exits: Dictionary = {}
## Sides that leave to the next zone outward instead of stopping here.
var passes: Array[int] = []
## B: Callable() returning the Control to step back to; nothing (or the focus owner itself)
## lets B go on (the page closes as before).
var back: Callable = Callable()
var step: Step = Step.ENGINE
var _last: WeakRef = null


## Makes `container` a zone and returns it (marking again replaces the old one).
static func mark(container: Control, zone_exits: Dictionary = {}, zone_back: Callable = Callable(), zone_step: Step = Step.ENGINE) -> FocusZone:
	var zone := FocusZone.new()
	zone.exits = zone_exits
	zone.back = zone_back
	zone.step = zone_step
	container.set_meta(META, zone)
	return zone


## The zone `container` carries, or null.
static func of(container: Node) -> FocusZone:
	if container == null or not container.has_meta(META):
		return null
	return container.get_meta(META) as FocusZone


## The nearest container at or above `control` that is a zone, or null.
static func container_of(control: Node) -> Control:
	var node: Node = control
	while node != null:
		if node is Control and node.has_meta(META):
			return node as Control
		node = node.get_parent()
	return null


## The control last focused inside `container` when it can still take the focus, else the
## first one that can (null when none can).
func recall(container: Control) -> Control:
	var last: Control = FocusNav.held(_last)
	if last != null and FocusNav.can_focus(last) and container.is_ancestor_of(last):
		return last
	return FocusNav.first_focusable(container)


## Remembers `control` as the last focused inside this zone.
func remember(control: Control) -> void:
	_last = weakref(control)
