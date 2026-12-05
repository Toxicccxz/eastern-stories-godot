class_name CharacterFigureView
extends Control
## The 角色 page's figure (角色页重做): the player's own voxel person — the one that walks the
## maps, in the same clothes, their weapon in their hand, stooped when spent, swaying when drunk,
## shivering when cold — standing in a brush ring and turning slowly, as a thing in a case is
## turned. Presentation only: it reads the character's state and changes nothing.

const Person = preload("res://presentation/voxel/actors/voxel_person.gd")
const States = preload("res://presentation/voxel/actors/voxel_states.gd")

## Seconds a whole turn takes.
const TURN_SECONDS: float = 24.0
## The camera: how far it looks down (radians), the world units its picture is high, the height
## it looks at, and the ring's radius on the ground.
const PITCH: float = 0.3
const PICTURE_HEIGHT: float = 2.3
const LOOK_AT: float = 0.88
const RING: float = 0.9
## Seconds the light on the ring takes round it; the gap the brush leaves (radians).
const BEAD_SECONDS: float = 8.0
const GAP: float = 0.55

## How far the ring has been drawn and the figure has come as the page opens (0..1 each).
var swept: float = 1.0
var arrived: float = 1.0
## The turning and the ring's light stop while something on the page is being read.
var held: bool = false

var _viewport: SubViewport
var _pivot: Node3D
var _camera: Camera3D
var _person: Person
var _signature: String = "-"
var _clock: float = 0.0


func _init() -> void:
	name = "Figure"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 200
	# A rendered model, not pixel art: smooth when the window scales it.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_viewport = SubViewport.new()
	_viewport.name = "Studio"
	_viewport.size = Vector2i(64, 64)
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	add_child(_viewport)
	_pivot = VoxelItemLook.furnish(_viewport)
	_camera = _viewport.get_node("Stage/Camera") as Camera3D
	_camera.rotation = Vector3(-PITCH, 0.0, 0.0)
	_camera.position = Vector3(0.0, LOOK_AT, 0.0) + _camera.basis.z * 6.0
	_camera.size = PICTURE_HEIGHT
	_pivot.rotation.y = 0.5


## The figure of `player` as they are now: made again when what they look like changes (who
## they are, what is in their hand), their bearing set each time.
func show_player(player: WorldPlayerRuntimeState) -> void:
	if player == null:
		return
	var state: CharacterState = player.state
	var weapon: String = String(state.equipment.primary_weapon_skill_type()) if state.equipment != null else ""
	var signature: String = "%s|%s" % [state.gender, weapon]
	if signature != _signature:
		_signature = signature
		if _person != null:
			_pivot.remove_child(_person)
			_person.queue_free()
		_person = Person.new()
		_person.name = "Person"
		var look: Dictionary = PersonLooks.resolve({}, "", PersonLooks.player(String(state.gender)))
		_person.configure(look if not look.is_empty() else {"coat": "397c87"})
		_pivot.add_child(_person)
		if not weapon.is_empty():
			_person.take_guard(weapon)
	var ids: Array[StringName] = state.conditions.sorted_condition_ids() if state.conditions != null and state.conditions.size() > 0 else ([] as Array[StringName])
	var bearing: Array[float] = States.bearing(ids)
	_person.sway = bearing[0]
	_person.shiver = bearing[1]
	_person.weary = maxf(States.weariness(state.vitality.current, state.vitality.maximum), bearing[2])


## What the figure holds (the weapon's skill, "" a bare hand): tests.
func armed_with() -> String:
	return _signature.get_slice("|", 1)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_ENTER_TREE:
		_fit()


## The studio renders at the screen's own pixels, so the figure stays sharp at any window size.
func _fit() -> void:
	if not is_inside_tree() or size.x < 1.0 or size.y < 1.0:
		return
	var scale_now: float = maxf(1.0, get_viewport().get_stretch_transform().get_scale().x)
	_viewport.size = Vector2i(maxi(2, roundi(size.x * scale_now)), maxi(2, roundi(size.y * scale_now)))


## Where the figure's feet stand in this control, and the ring's radii there.
func feet() -> Vector2:
	return Vector2(size.x * 0.5, size.y * (0.5 + LOOK_AT * cos(PITCH) / PICTURE_HEIGHT))


func ring_radii() -> Vector2:
	var across: float = RING / PICTURE_HEIGHT * size.y
	return Vector2(across, across * sin(PITCH))


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if not held:
		_clock += delta
		_pivot.rotation.y = fposmod(_pivot.rotation.y + delta * TAU / TURN_SECONDS, TAU)
	queue_redraw()


func _draw() -> void:
	var middle: Vector2 = feet()
	var radii: Vector2 = ring_radii()
	# The light the figure stands in: a warm pool on the wood under it, a faint shaft over it.
	for ring: int in 6:
		var share: float = 1.0 - float(ring) / 6.0
		_ellipse_fill(middle, radii * (0.5 + share * 0.75), Color(UiPalette.LANTERN, 0.022 * arrived))
	var shaft := PackedVector2Array([Vector2(middle.x - radii.x * 0.5, 0), Vector2(middle.x + radii.x * 0.5, 0), Vector2(middle.x + radii.x * 0.95, middle.y), Vector2(middle.x - radii.x * 0.95, middle.y)])
	draw_polygon(shaft, PackedColorArray([Color(UiPalette.LANTERN, 0.0), Color(UiPalette.LANTERN, 0.0), Color(UiPalette.LANTERN, 0.06 * arrived), Color(UiPalette.LANTERN, 0.06 * arrived)]))
	_draw_ring(middle, radii)
	draw_texture_rect(_viewport.get_texture(), Rect2(Vector2.ZERO, size), false, Color(1, 1, 1, arrived))


## One brush stroke round the feet: heavy where the brush came down, thinning to a dry end, a
## gap before it meets itself, a few drops flung off its start; a light goes round it.
func _draw_ring(middle: Vector2, radii: Vector2) -> void:
	var steps: int = 72
	var whole: float = TAU - GAP
	var start: float = PI * 0.62
	var drawn: int = int(float(steps) * clampf(swept, 0.0, 1.0))
	var ink := Color(UiPalette.BONE, 0.62)
	for index: int in drawn:
		var t0: float = float(index) / float(steps)
		var t1: float = float(index + 1) / float(steps)
		var w0: float = _stroke_width(t0)
		var w1: float = _stroke_width(t1)
		var a: Vector2 = _on_ring(middle, radii, start + whole * t0)
		var b: Vector2 = _on_ring(middle, radii, start + whole * t1)
		var out_a: Vector2 = (a - middle).normalized()
		var out_b: Vector2 = (b - middle).normalized()
		# A dry brush near its end: the stroke breaks up.
		if t0 > 0.78 and index % 3 == 0:
			continue
		draw_colored_polygon(PackedVector2Array([a - out_a * w0, a + out_a * w0, b + out_b * w1, b - out_b * w1]), Color(ink, ink.a * lerpf(1.0, 0.55, t0)))
	if swept > 0.05:
		for drop: Vector3 in [Vector3(-0.1, 1.16, 3.0), Vector3(-0.2, 1.24, 2.0), Vector3(0.04, 1.3, 2.0)]:
			draw_rect(Rect2(_on_ring(middle, radii * drop.y, start + drop.x) - Vector2(drop.z, drop.z) * 0.5, Vector2(drop.z, drop.z)), ink)
	if swept >= 1.0:
		var at: float = fposmod(_clock / BEAD_SECONDS, 1.0)
		for tail: int in 10:
			var t: float = at - float(tail) * 0.012
			if t < 0.0:
				continue
			var point: Vector2 = _on_ring(middle, radii, start + whole * t)
			var glow: float = 1.0 - float(tail) / 10.0
			draw_rect(Rect2(point - Vector2(2, 2) * (0.6 + glow), Vector2(4, 4) * (0.6 + glow)), Color(UiPalette.LANTERN, 0.85 * glow * glow))


static func _stroke_width(t: float) -> float:
	return lerpf(3.4, 0.9, t) + sin(t * 23.0) * 0.35


static func _on_ring(middle: Vector2, radii: Vector2, angle: float) -> Vector2:
	return middle + Vector2(cos(angle) * radii.x, sin(angle) * radii.y)


func _ellipse_fill(middle: Vector2, radii: Vector2, colour: Color) -> void:
	var points := PackedVector2Array()
	for index: int in 28:
		points.append(_on_ring(middle, radii, float(index) * TAU / 28.0))
	draw_colored_polygon(points, colour)
