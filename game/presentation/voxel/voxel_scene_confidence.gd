extends Node3D

## A private audience. The reader sits on the room's chair, not on the
## floor at his spawn. His last step meets the map's ordinary walk-to-stay.
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Pose := preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const UP := Vector3.UP
const RELEASE := 0.38
const LEAVE := 0.94

var pose: Callable
var focus := Vector3.INF
var size := 0.0
var journal: Node3D
var key: Node3D
var _leaf: Node3D
var _entry: WorldMapStaging.Run
var _shot: StringName
var _door := Vector3.INF
var _seat: Vector3
var _foot: Vector3
var _side: float


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	var run := stage.opening_pose if live else null
	if live and run == null:
		run = stage.last_take(&"close_journal")
	if live and run == null:
		run = stage.last_take(&"flinch_seated")
	var actor: Node3D = view.actors.get(run.id) if run != null else null
	var man := actor.get_child(0) as Person if is_instance_valid(actor) and actor.get_child_count() > 0 else null
	if man == null or man.limp > 0.0 or not man.stone.is_empty() or man.elbows.size() < 2:
		run = null
	if _entry != null and run != _entry:
		for node: Node3D in [journal, key]:
			node.hide()
			node.queue_free()
		journal = null
		key = null
		_leaf = null
		_entry = null
		_shot = &""
		if not view.staged and not view.placing():
			view.cut_to_anchor()
	if run == null:
		return
	if _entry == null:
		if not _place(view, run):
			return
		_entry = run
		_props()
	var visitor := VoxelMapGeometry.point(view.map.player_body.global_position, 0.02)
	var announced := run.act == &"close_journal"
	var t := run.progress()
	var reveal := stage.last_take(&"show_key")
	var rise := reveal.progress() if reveal != null else 0.0
	var at := _reader(man, actor.position, visitor, announced, t, rise)
	if run == stage.opening_pose:
		return # Wait for the line before directing the camera or dismissing the attendant.
	var usher: Node3D = view.actors.get(run.other_id) if announced else null
	if is_instance_valid(usher):
		_withdraw(usher, view.actors[view.map.player_body.character_id], t)
	var shot := stage.shot_frame()
	var retreat := is_instance_valid(usher) and stage.takes().has(run)
	if retreat and t >= LEAVE:
		# A player who reads at their own pace should not hold on an empty door.
		shot = &"two"
	if reveal != null:
		shot = &"key"
		var depart := smoothstep(0.49, 0.86, rise)
		focus = (at + UP * 1.09).lerp(at.lerp(visitor, 0.5) + UP * 0.98, depart)
		size = lerpf(3.4, _pair(view, at, visitor), depart)
		if key.visible:
			focus = focus.lerp(key.position, 0.31 * (1.0 - depart))
	elif retreat and t > RELEASE and t < LEAVE:
		shot = &"withdraw"
		focus = usher.position + UP * 0.94
		size = 4.8
	elif shot == &"two":
		focus = at.lerp(visitor, 0.5) + UP
		size = _pair(view, at, visitor)
	else:
		focus = at + UP * 0.95
		size = 3.64
	if _shot != shot:
		_shot = shot
		view.cut_to_anchor(focus)
		view.set_zoom(size / maxf(view.base_size(), 0.01))


func _pair(view: WorldVoxelView, a: Vector3, b: Vector3) -> float:
	var span := view.camera.basis.inverse() * (a - b)
	var rect := view.get_viewport().get_visible_rect().size
	return maxf(4.4, maxf((absf(span.y) + 2.62) / 0.79, (absf(span.x) + 2.8) * rect.y / maxf(rect.x, 1.0)))


## Place the sitter at the near edge of VoxelFurniture's cushion, his feet
## above the footrest. The other end of the retreat is the real threshold.
func _place(view: WorldVoxelView, run: WorldMapStaging.Run) -> bool:
	var room := view.map.physical_zone(run.room)
	var yard := view.map.physical_zone(StringName(SceneStage.part("close_journal")["via"]))
	var furniture := view.map.get_node_or_null("Furnishings")
	if room == null or yard == null or furniture == null:
		return false
	var bounds := room.global_rect()
	var door := yard.global_rect().get_center().clamp(bounds.position, bounds.end)
	_door = VoxelMapGeometry.point(door, 0.02)
	for node: Node2D in furniture.get_children():
		if not bounds.has_point(node.global_position):
			continue
		var data := VoxelMapGeometry.furnishing(node)
		if data["kind"] != "grand_chair" or data.get("staged_off", false):
			continue
		var centre := VoxelMapGeometry.point(node.global_position, float(data.get("elevation", 0.0)))
		var out := Vector3.BACK.rotated(UP, deg_to_rad(float(data.get("rotation", 0.0))))
		var depth := float(data["size"][1]) / VoxelMapGeometry.UNIT
		_side = 1.0 if view.camera.basis.z.dot(UP.cross(out)) >= 0.0 else -1.0
		_seat = centre + out * (0.25 * depth - 0.095) + UP * 0.62
		_foot = centre + out * (0.5 * depth + 0.56) + UP * 0.02
		return true
	return false


func _reader(man: Person, now: Vector3, visitor: Vector3, announced: bool, t: float, rise: float) -> Vector3:
	var startle := 0.0 if announced else smoothstep(0.13, 0.25, t) - smoothstep(0.41, 0.81, t)
	var shut := smoothstep(0.05, 0.22, t) if announced else smoothstep(0.22, 0.58, t)
	var send := smoothstep(0.23, 0.37, t) - smoothstep(0.54, 0.74, t) if announced else 0.0
	var up := smoothstep(0.03, 0.27, rise)
	var walk := smoothstep(0.53, 0.96, rise)
	var step := sin(walk * TAU * maxf(1.0, roundf(_foot.distance_to(now) / 1.2)))
	var show := smoothstep(0.27, 0.43, rise) - smoothstep(0.61, 0.78, rise)
	var at := _seat.lerp(_foot, up).lerp(now, walk)
	var out := _foot - _seat
	out.y = 0
	var target := visitor.lerp(_door, send) - at
	target.y = 0
	# Keep a three-quarter view of his face and the key through the reveal,
	# even if the visitor came in through a side door. Turn on the first step.
	var turn := smoothstep(0.44, 0.59, rise)
	var face := out.normalized().lerp(target.normalized(), 0.35 + turn * 0.65).normalized()
	var body := Pose.named(&"rest").copy()
	var sit := 1.0 - up
	var glance := smoothstep(0.1, 0.22, t)
	body.hip.y = -0.26 * sit + 0.046 * absf(step)
	body.hip.z = -0.13 * startle
	body.head.x = 0.39 * (1.0 - glance) - 0.13 * startle + 0.27 * show
	body.head.y = -0.26 * send
	body.lean = 0.15 * (1.0 - shut) - 0.31 * startle + 0.24 * sin(PI * up)
	body.foot_lead.z = 0.35 * sit + 0.29 * step
	body.foot_off.z = 0.30 * sit - 0.29 * step
	body.foot_lead.y = 0.145 * maxf(step, 0.0)
	body.foot_off.y = 0.145 * maxf(-step, 0.0)
	body.lead = Vector3(0.06 + 0.14 * shut, -0.41 - 0.23 * shut, 0.83 - 0.16 * shut)
	body.off = body.lead * Vector3(-1, 1, 1)
	body.lead = body.lead.lerp(Vector3(-0.04, -0.91, 0.2 - step * 0.22), up)
	body.off = body.off.lerp(Vector3(0.04, -0.91, 0.2 + step * 0.22), up)
	var dismiss := Vector3(0.42 * _side, -0.02, 0.78)
	var present := Vector3(0.12 * _side, 0.25, 0.93)
	if _side > 0:
		body.off = body.off.lerp(dismiss, send).lerp(present, show)
	else:
		body.lead = body.lead.lerp(dismiss, send).lerp(present, show)
	pose.call(_entry.id, at, face, body)
	var across := UP.cross(face)
	journal.basis = Basis(across, UP, face).rotated(across, -0.4 + shut * 0.27)
	journal.position = to_local(man.fist(0 if _side > 0 else 1)) + UP * 0.063 + across * _side * (0.24 - 0.10 * shut)
	_leaf.rotation.z = _side * lerpf(0.12, PI, shut)
	_leaf.position.y = 0.096 * shut
	key.visible = show > 0.12
	key.position = to_local(man.fist(1 if _side > 0 else 0)) + face * 0.097
	key.basis = Basis(across, UP, face).rotated(UP, _side * 0.35)
	return at


func _withdraw(actor: Node3D, visitor: Node3D, t: float) -> void:
	if t >= LEAVE:
		actor.hide()
		return
	var go := smoothstep(RELEASE, LEAVE, t)
	# Before he backs out, place him in line with the gap between the jambs.
	# His usual spot is by the wall on one side of the opening.
	var inward := _seat - _door
	inward.y = 0
	inward = inward.normalized()
	var distance := (_door - actor.position).length()
	var point := _door + inward * lerpf(distance, -0.44, go)
	# At the threshold the visitor yields the narrow passage to the usher.
	# Clear the lintel on the hall side, for this cutaway only.
	var right := inward.cross(UP)
	var lane := (visitor.position - _door).dot(right)
	var depth := (visitor.position - _door).dot(inward)
	if absf(lane) < 1.46 and depth < distance + 1.0:
		visitor.position = _door + inward * maxf(1.38, depth) + right * (-1.46 if lane < 0.0 else 1.46)
	var body := Pose.named(&"rest").copy()
	var bend := smoothstep(0.26, 0.44, t) - smoothstep(0.49, 0.64, t)
	body.lean = 0.36 * bend
	body.head.x = 0.22 * bend
	var stride := sin(go * TAU * 3.0)
	body.foot_lead.z = 0.29 * stride
	body.foot_off.z = -0.29 * stride
	body.hip.y = 0.046 * absf(stride)
	body.lead = Vector3(0.41, -0.38, 0.7)
	body.off = body.lead * Vector3(-1, 1, 1)
	pose.call(_entry.other_id, point, _seat - point, body)


func _props() -> void:
	var s := Shapes.new()
	journal = Node3D.new()
	add_child(journal)
	for side: int in [1, -1]:
		var leaf := Node3D.new()
		journal.add_child(leaf)
		if side == _side:
			_leaf = leaf
		s.box(leaf, Vector3(side * 0.16, 0, 0), Vector3(0.32, 0.026, 0.44), "253659")
		s.box(leaf, Vector3(side * 0.156, 0.026, 0), Vector3(0.3, 0.031, 0.41), "f1dfa8")
		for line: int in 3:
			s.box(leaf, Vector3(side * (0.067 + 0.079 * line), 0.044, 0), Vector3(0.021, 0.004, 0.28), "392824")
		s.box(leaf, Vector3(side * 0.215, -0.017, 0), Vector3(0.085, 0.01, 0.3), "d6bc87")
	key = Node3D.new()
	add_child(key)
	s.box(key, Vector3(0, -0.146, 0), Vector3(0.055, 0.38, 0.043), "ffd778")
	for side: int in [-1, 1]:
		s.box(key, Vector3(side * 0.086, 0.08, 0), Vector3(0.038, 0.18, 0.045), "ffe394")
		s.box(key, Vector3(0, 0.081 + side * 0.079, 0), Vector3(0.172, 0.038, 0.045), "d99736")
		s.box(key, Vector3(_side * 0.059, -0.27 + side * 0.045, 0), Vector3(0.11, 0.042, 0.045), "e9af41")
	s.flush()
