extends Node3D

## A petitioner leaves the staff between two people. The same staff stays on
## the stone through the pause, the bow and the question addressed to the player.
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const Pose := preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const DOWN: float = 0.72
const UP := Vector3.UP

var pose: Callable
var focus := Vector3.INF
var size := 0.0
var staff: Node3D
var _run: WorldMapStaging.Run
var _carried: Array[Node3D] = []
var _master: Person
var _side := 1.0
var _last := &""


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	var entry := stage.last_take(&"set_staff") if live else null
	var pupil := _person(view, entry.id) if entry != null else null
	var master := _person(view, entry.other_id) if entry != null else null
	if _run != null and (_run != entry or pupil == null or _master != master):
		_clear()
		if not view.staged and not view.placing():
			view.cut_to_anchor()
	if pupil == null or master == null:
		return
	if _run == null:
		var seat := view.map.runtime_body_for_character(entry.other_id)
		var start := view.map.runtime_body_for_character(entry.id)
		if seat == null or start == null:
			return
		position = VoxelMapGeometry.point(seat.global_position, 0.02)
		var out := position.direction_to(VoxelMapGeometry.point(start.global_position, 0.02))
		if out.is_zero_approx():
			return
		basis = Basis(UP.cross(out), UP, out)
		_side = signf(view.camera.basis.z.dot(basis.x))
		_run = entry
		_master = master
		_make_staff()
	# Detail changes can rebuild the carried prop between two shots.
	for man: Person in [master, pupil]:
		var held := man.find_child("Carried", true, false) as Node3D
		if held != null and held.visible:
			_carried.append(held)
			held.hide()
	var plea := stage.last_take(&"prostrate")
	var answer := stage.last_take(&"open_eyes")
	var lower := smoothstep(0.05, 0.83, plea.progress()) if plea != null else 0.0
	var t := answer.progress() if answer != null else 0.0
	var turn := smoothstep(0.55, 0.95, t)
	var visitor := Vector3(-2.62 * _side, 0, 1.18)
	var at := _kneel(pupil, entry.progress(), lower)
	_listen(visitor, t, turn)
	pose.call(view.map.player_body.character_id, transform * visitor, basis * -visitor.normalized(), Pose.named(&"rest"))
	_frame(view, stage, at, visitor, lower, turn)


func _person(view: WorldVoxelView, id: StringName) -> Person:
	var node: Node3D = view.actors.get(id)
	if not is_instance_valid(node) or node.get_child_count() == 0:
		return null
	var person := node.get_child(0) as Person
	return person if person != null and person.stone.is_empty() and person.limp <= 0.0 else null


func _kneel(pupil: Person, t: float, lower: float) -> Vector3:
	var walk := smoothstep(0.0, 0.29, t)
	var sink := smoothstep(0.26, 0.49, t)
	var offer := smoothstep(0.38, DOWN, t)
	var let_go := smoothstep(DOWN + 0.03, 0.98, t)
	var bow := offer - let_go
	var at := Vector3(0, 0, 4.51 - 1.45 * walk)
	var stance := Pose.named(&"rest").copy()
	var step := sin(TAU * walk)
	stance.hip.y = -0.46 * sink - 0.07 * lower
	stance.foot_lead = Vector3(-0.16, maxf(0.0, step) * 0.17, 0.26 * step - 0.38 * sink)
	stance.foot_off = Vector3(0.16, maxf(0.0, -step) * 0.17, -0.26 * step - 0.38 * sink)
	stance.heel_lead = 1.20 * sink
	stance.heel_off = 1.20 * sink
	stance.lean = 0.11 * sink + 0.52 * bow + 1.11 * lower
	stance.head.x = 0.14 + 0.25 * bow + 0.32 * lower
	stance.lead = Vector3(0.07, -0.82, 0.29)
	stance.off = Vector3(-0.07, -0.82, 0.29)
	var landing := at + Vector3(0, 0.061, -0.96)
	var level := smoothstep(0.16, 0.46, t)
	var grip := at + Vector3(0.36 * (1.0 - level), 0.97 - 0.33 * sink, -0.42)
	grip = grip.lerp(landing + UP * 0.07, offer)
	var target := grip.lerp(landing + Vector3(0, 0.035, 0.25), lower)
	pose.call(_run.id, transform * at, basis * Vector3.FORWARD, stance, "", transform * target, 1.0 - let_go + lower)
	var palms := to_local((pupil.fist(0) + pupil.fist(1)) * 0.5)
	staff.position = palms.lerp(landing, smoothstep(0.58, DOWN, t))
	staff.rotation.z = (1.0 - level) * 1.17
	staff.position.y = maxf(staff.position.y, 0.061 + absf(sin(staff.rotation.z)) * 0.98)
	return at


func _listen(visitor: Vector3, t: float, turn: float) -> void:
	var opening := smoothstep(0.12, 0.33, t)
	var sit := Pose.named(&"rest").copy()
	sit.hip.y = -0.46
	sit.foot_lead = Vector3(-0.065, 0.0, 0.37)
	sit.foot_off = Vector3(0.065, 0.0, 0.39)
	sit.lead = Vector3(0.60, -0.55, 0.47)
	sit.off = Vector3(-0.60, -0.55, 0.47)
	sit.lean = 0.09 + 0.08 * opening
	sit.head.x = 0.19 + 0.19 * opening - 0.36 * turn
	var toward := atan2(visitor.x, visitor.z)
	sit.head.y = 0.60 * turn * toward
	pose.call(_run.other_id, position, basis * Vector3.BACK.rotated(UP, 0.40 * turn * toward), sit)
	_master.staged_lids = lerpf(0.23, 1.0, opening)


func _frame(view: WorldVoxelView, stage: WorldMapStaging, at: Vector3, visitor: Vector3, lower: float, turn: float) -> void:
	var target := at * 0.5 + UP * 0.72
	var frame := &"pair"
	size = 5.32
	if stage.takes().has(_run):
		var t := _run.progress()
		var close := smoothstep(0.32, 0.65, t) - smoothstep(0.84, 1.0, t)
		target = target.lerp(at + Vector3(0, 0.38, -0.67), close)
		size -= close * 2.02
		if t < 0.31:
			# Include the shrine and the two figures until the pupil stops.
			frame = &"approach"
			target = Vector3(0, 1.24, -1.36)
			size = 13.7 - 2.0 * t
	elif stage.takes().has(stage.last_take(&"open_eyes")):
		frame = &"listen"
		target = Vector3(0, 0.87, 0.17).lerp(visitor * 0.43 + UP * 0.9, turn)
		size = 3.10 + 1.95 * turn
	elif stage.shot_place() == SceneCue.PLAYER:
		frame = &"visitor"
		target = visitor * 0.5 + UP * 0.92
		size = 5.14
	elif stage.shot_frame() == &"near":
		frame = stage.shot_speaker()
		target = at + Vector3(0, 0.79 - 0.32 * lower, -0.36 - 0.26 * lower) if frame == _run.id else UP * 0.8
		size = 3.22
	focus = transform * target
	if frame != _last:
		_last = frame
		view.cut_to_anchor(focus)
		view.set_zoom(size / maxf(0.01, view.base_size()))


func _make_staff() -> void:
	staff = Node3D.new()
	add_child(staff)
	var s := Shapes.new()
	s.box(staff, Vector3.ZERO, Vector3(1.98, 0.074, 0.074), "955675")
	for side: float in [-1.0, 1.0]:
		s.box(staff, Vector3(0.89 * side, 0, 0), Vector3(0.20, 0.12, 0.12), "643e4c")
		for ring: float in [0.79, 0.87, 0.97]:
			s.box(staff, Vector3(ring * side, 0, 0), Vector3(0.04, 0.13, 0.13), "e2ab62")
	s.flush()


func _clear() -> void:
	for prop: Node3D in _carried:
		if is_instance_valid(prop):
			prop.show()
	_carried.clear()
	if is_instance_valid(_master):
		_master.staged_lids = -1.0
	_master = null
	if is_instance_valid(staff):
		staff.hide()
		staff.queue_free()
	staff = null
	_last = &""
	_run = null


func _exit_tree() -> void:
	_clear()
