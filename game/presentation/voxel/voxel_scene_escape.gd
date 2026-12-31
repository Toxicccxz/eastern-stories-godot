extends Node3D

## Rise with a prize, flick it into the recipient's hand and spring out above the room.
## Only the picture moves. VoxelStaging owns the item for the whole flight.
const Person = preload("res://presentation/voxel/actors/voxel_person.gd")
const Pose = preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const UP := Vector3.UP
const LIFT_OFF: float = 0.21
const OUT_OF_SIGHT: float = 0.68

var pose: Callable
var focus := Vector3.INF
var size: float = 0.0
var _lift: WorldMapStaging.Run
var _piece: Node3D


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	if live:
		for run: WorldMapStaging.Run in stage.takes():
			if run.elapsed < 0.0:
				continue
			match run.act:
				&"brandish":
					_lift = run
				&"toss":
					if _lift != null and _lift.id == run.id and _lift.action.item == run.action.item:
						_lift = run
				&"leap_out":
					_lift = null
					_leap(view, run)
	if _lift != null:
		# The hand stays up across the intervening lines, including the turn to a noise.
		var current: bool = stage.takes().has(_lift)
		var tossing: bool = _lift.act == &"toss"
		if not live or not stage.directed(_lift.id) or stage.unseen(_lift.id) \
				or not is_instance_valid(view.actors.get(_lift.id)) or (tossing and not current):
			_lift = null
		else:
			_show_prize(view, current and not tossing, _lift if tossing else null)
	if _lift == null and is_instance_valid(_piece):
		_release()


func _release() -> void:
	_piece.hide()
	_piece.queue_free()
	_piece = null


func _show_prize(view: WorldVoxelView, rising: bool, toss: WorldMapStaging.Run) -> void:
	var actor: Node3D = view.actors[_lift.id]
	var person := actor.get_child(0) as Person if actor.get_child_count() > 0 else null
	if person == null:
		_lift = null
		return
	# WorldVoxelView resets this every frame. Suppress the seated idle while
	# the scene owns the joints, including the turn between the two actions.
	person.at_ease = false
	var at: Vector3 = actor.position
	var right: Vector3 = view.camera.basis.x.normalized()
	var front: Vector3 = right.cross(UP)
	var toward: Vector3 = VoxelMapGeometry.point(view.map.player_body.global_position, at.y) - at
	var across: Vector3 = right if toward.dot(right) > 0.0 else -right
	var rise: float = smoothstep(0.04, 0.59, _lift.progress()) if rising else 1.0
	var up: float = smoothstep(0.24, 0.65, _lift.progress()) if rising else 1.0
	var face := Vector3.ZERO
	var body: Pose = Pose.named(&"rest").copy()
	body.hip.y = -0.38 + 0.34 * rise
	body.lean = 0.47 - 0.37 * rise
	body.heel_off = 0.96 - 0.85 * rise
	body.foot_lead.z = 0.18
	body.foot_off.z = -0.22
	body.head.x = 0.26 - 0.31 * rise
	body.lead = Vector3(-0.2, -0.74 + 0.89 * up, 0.67)
	var aim: Vector3 = at + across * 0.59 + front * 0.24 + UP * (0.27 + 0.94 * up)
	var weight: float = 0.0
	if rising:
		face = across + front * 0.44
		weight = 1.0
		focus = at + UP * (0.7 + 0.24 * rise)
		size = 4.9 - 0.74 * up
	var release: float = float(SceneStage.part("flight").get("from", 0.3))
	var t: float = toss.progress() if toss != null else 0.0
	var flick: float = smoothstep(release * 0.45, release, t)
	if toss != null:
		if view.actors.has(toss.other_id):
			toward = view.actors[toss.other_id].position - at
		face = toward
		focus = at + toward * 0.5 + UP * 1.03
		var wind: float = smoothstep(0.0, release * 0.53, t)
		var rest: float = smoothstep(release + 0.10, 1.0, t)
		body.turn = -0.43 * wind + 0.71 * flick - 0.28 * rest
		body.lean += 0.19 * (flick - rest)
		body.lead = body.lead.lerp(Vector3(-0.3, 0.31, 0.21), wind)
		body.lead = body.lead.lerp(Vector3(-0.14, 0.14, 0.98), flick)
		body.lead = body.lead.lerp(Vector3(-0.14, -0.84, 0.33), rest)
		body.off = Vector3(0.39, -0.59, -0.58 * (flick - rest))
	pose.call(_lift.id, at, face, body, "", aim, weight, &"hand")
	if t >= release:
		if is_instance_valid(_piece):
			_release()
		return
	if not is_instance_valid(_piece):
		_piece = Node3D.new()
		_piece.name = "Held"
		add_child(_piece)
		# Catch the light on the embossed edges. Keep the dark face and the item's
		# own finish in inventory and in flight.
		var look: Dictionary = VoxelItemLook.look(_lift.action.item).duplicate()
		for key: String in ["border", "emblem"]:
			var colour: String = String(look.get(key, ""))
			if colour.ends_with(":gloss"):
				look[key] = colour.trim_suffix(":gloss") + ":glow"
		VoxelItemLook.build(_piece, look)
	var box: AABB = VoxelItemLook.bounds(_piece)
	var diameter: float = float(SceneStage.part("flight").get("size", 0.2)) * 2.0
	var stretch: float = diameter * (1.65 - 0.65 * flick) / maxf(0.01, box.size[box.size.max_axis_index()])
	var roll: float = -0.64 * (1.0 - up) + 0.20 * sin(PI * up)
	var display: Basis = view.camera.basis * Basis(Vector3.RIGHT, roll)
	_piece.basis = display.slerp(Basis.IDENTITY, flick).scaled(Vector3.ONE * stretch)
	var hand: Vector3 = to_local(person.hand(0)) + (front * 0.13 + UP * 0.07) * (1.0 - flick)
	_piece.position = hand - _piece.basis * box.get_center()


## Sink onto the rear foot, drive off, turn in the air. Let the eye return to the
## empty place while the line is still on screen.
func _leap(view: WorldVoxelView, run: WorldMapStaging.Run) -> void:
	var actor: Node3D = view.actors.get(run.id)
	if not is_instance_valid(actor) or not run.spot.is_finite():
		return
	var at: Vector3 = actor.position
	var over: Vector3 = at.lerp(VoxelMapGeometry.point(run.spot, at.y), 0.57)
	var t: float = run.progress()
	var away: float = smoothstep(0.14, 0.67, t)
	focus = at.lerp(over, away) + UP * (0.81 + 2.0 * sin(PI * away))
	size = 5.35 + 1.32 * sin(PI * away)
	if t >= OUT_OF_SIGHT:
		actor.hide()
		return
	var person := actor.get_child(0) as Person if actor.get_child_count() > 0 else null
	if person != null:
		person.at_ease = false
	var spring: float = smoothstep(0.0, 0.18, t) - smoothstep(LIFT_OFF, 0.29, t)
	var air: float = clampf(inverse_lerp(LIFT_OFF, OUT_OF_SIGHT, t), 0.0, 1.0)
	var tuck: float = smoothstep(0.05, 0.45, air)
	var face: Vector3 = (over - at).normalized()
	if face.is_zero_approx():
		face = view.camera.basis.x
	var pos: Vector3 = at.lerp(over, air) + UP * (8.6 * air - 2.7 * air * air)
	var body: Pose = Pose.named(&"rest").copy()
	body.hip.y = -0.34 * spring
	body.lean = 0.12 + 0.40 * spring + 0.54 * tuck
	body.turn = -0.49 * spring + 0.48 * tuck
	body.head.x = -0.31 * spring - 0.15
	body.foot_lead = Vector3(-0.17, tuck * 0.38, 0.24 + tuck * 0.11)
	body.foot_off = Vector3(0.18, tuck * 0.24, -0.28 - 0.19 * tuck)
	body.heel_off = 0.92 * spring + 1.13 * tuck
	body.lead = Vector3(-0.26, -0.48 + 1.12 * tuck, 0.43 - 0.74 * spring)
	body.off = Vector3(0.41, -0.52 + 0.8 * tuck, 0.39 - 0.97 * tuck)
	pose.call(run.id, pos, face.rotated(UP, tuck * 2.53), body)
