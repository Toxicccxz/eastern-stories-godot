extends Node3D

## A visitor with one foot still outside. The two brothers keep the sill
## and the far edge of the tea table between them until the visitor decides
## to go in. All placements are poses in the picture, never map moves.
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Pose := preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const UP := Vector3.UP
const STEP: float = 0.66
const STROKE: float = 0.12
const STEPS: int = 12
const START: float = 0.05
const STOP: float = 0.92

var pose: Callable
var focus := Vector3.INF
var size: float = 0.0
var fan: Node3D
var brush: Node3D
var tea: Node3D
var _entrance: WorldMapStaging.Run
var _shot: StringName
var _stroke: Node3D
var _desk: Vector3
var _paper: Vector3
var _seat: Vector3
var _side: float
var _occlusion: VoxelOcclusion
var _show: Dictionary


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	var entry := stage.threshold if live else null
	var guest := _person(view, entry.id) if entry != null else null
	var writer := _person(view, entry.other_id) if entry != null else null
	if _entrance != null and (entry != _entrance or guest == null or writer == null):
		_clear()
		if not view.staged and not view.placing():
			view.cut_to_anchor()
	if guest == null or writer == null:
		return
	if _entrance == null:
		if not _prepare(view, entry):
			return
		_entrance = entry
		_props()
	var walk := stage.approach.progress() if stage.approach != null else 0.0
	var witness := _desk + Vector3(-3.72 * _side, 0, 3.03)
	var address := 1.0 if stage.shot_place() == SceneCue.PLAYER else 0.0
	for run: WorldMapStaging.Run in stage.takes():
		if run.act == &"face" and run.id == entry.id and run.action.place == SceneCue.PLAYER:
			address = smoothstep(0.0, 1.0, run.progress())
	var visitor := _enter(guest, witness, address, walk)
	pose.call(view.map.player_body.character_id, transform * witness, basis * (visitor - witness), Pose.named(&"rest"))
	_write(writer, visitor, stage.brush, walk)
	var host := _person(view, stage.tea.id) if stage.tea != null else null
	tea.visible = host != null
	if host != null:
		_watch(host, stage.tea)
	_frame(view, stage, visitor, witness, walk)


func _person(view: WorldVoxelView, id: StringName) -> Person:
	var actor: Node3D = view.actors.get(id)
	if not is_instance_valid(actor) or actor.get_child_count() == 0:
		return null
	var man := actor.get_child(0) as Person
	return man if man != null and man.limp <= 0.0 and man.stone.is_empty() else null


## Local +z points out to the courtyard. The door is centred on the common wall.
## Use the real table and the bench facing the visitor, even on the reverse angle.
func _prepare(view: WorldVoxelView, entry: WorldMapStaging.Run) -> bool:
	var room := view.map.physical_zone(entry.room)
	var via := view.map.physical_zone(StringName(SceneStage.part("cross_sill")["via"]))
	var furniture := view.map.get_node_or_null("Furnishings")
	if room == null or via == null or furniture == null:
		return false
	var bounds := room.global_rect()
	var door := via.global_rect().get_center().clamp(bounds.position, bounds.end)
	position = VoxelMapGeometry.point(door, 0.02)
	var out := VoxelMapGeometry.point(bounds.get_center(), 0.02).direction_to(position)
	basis = Basis(UP.cross(out), UP, out)
	_side = 1.0 if view.camera.basis.z.dot(basis.x) >= 0.0 else -1.0
	_desk = Vector3.INF
	_seat = Vector3.INF
	for node: Node2D in furniture.get_children():
		if not bounds.has_point(node.global_position):
			continue
		var data := VoxelMapGeometry.furnishing(node)
		if data.get("staged_off", false):
			continue
		var at := transform.affine_inverse() * VoxelMapGeometry.point(node.global_position, 0.02)
		var half_depth := float(data["size"][1]) * 0.5 / VoxelMapGeometry.UNIT
		if data["kind"] == "table" and data.get("set", "") == "tea_used":
			# At the far edge the cups and the chipped teapot leave a strip clear.
			_desk = at - Vector3.BACK * (half_depth + 0.32)
			_paper = _desk + Vector3(0.26, 0.99, 0.46)
		elif data["kind"] == "bench_seat" and at.x * _side > 0.0:
			_seat = at + Vector3(0, 0.23, half_depth - 0.035)
	if not _desk.is_finite() or not _seat.is_finite():
		return false
	var cast: Array[Node3D] = [view.actors[entry.id], view.actors[entry.other_id]]
	_occlusion = view.occlusion
	_occlusion.hold_show(global_transform, Rect2(-0.68, -0.56, 1.36, 1.64), 0.08, 2.12, cast)
	_show = _occlusion.show
	return true


func _clear() -> void:
	if _occlusion != null and is_same(_occlusion.show, _show):
		_occlusion.clear_show()
	_occlusion = null
	for node: Node in get_children():
		node.queue_free()
		remove_child(node)
	_entrance = null
	_shot = &""
	_stroke = null
	brush = null
	fan = null
	tea = null


func _exit_tree() -> void:
	_clear()


func _enter(man: Person, witness: Vector3, address: float, walk: float) -> Vector3:
	var t := _entrance.progress()
	var gather := smoothstep(0.14, 0.36, t)
	var cross := smoothstep(0.49, STEP, t)
	var settle := smoothstep(STEP, 0.86, t)
	var at := Vector3.BACK * (0.22 - 0.25 * cross)
	var stance := Pose.named(&"rest").copy()
	stance.foot_lead.z = 0.20 * cross
	stance.foot_lead.y = 0.19 * sin(PI * cross)
	stance.foot_off.z = -0.25 * cross
	stance.heel_off = 0.17 * cross - 0.11 * settle
	stance.lean = 0.12 * (gather - settle) + 0.05 * sin(PI * cross)
	stance.head.x = 0.18 + 0.24 * gather - 0.43 * settle
	# On the appeal, follow the feet in. Give the table's corner a wide berth.
	var forward := Vector3.FORWARD
	var destination := _desk + Vector3(-2.04 * _side, 0, 2.04)
	var step := clampf((walk - START) / (STOP - START), 0.0, 1.0)
	var travel := at.direction_to(destination)
	var gait := smoothstep(0.0, 0.13, step) - smoothstep(0.85, 1.0, step)
	var phase := step * PI * STEPS
	var turn := smoothstep(0.0, 0.12, walk)
	at = at.lerp(destination, step)
	stance.foot_lead.z = lerpf(stance.foot_lead.z, 0.29 * cos(phase) * gait, turn)
	stance.foot_off.z = lerpf(stance.foot_off.z, -0.29 * cos(phase) * gait, turn)
	stance.foot_lead.y += 0.095 * maxf(0.0, -sin(phase)) * gait
	stance.foot_off.y = 0.095 * maxf(0.0, sin(phase)) * gait
	stance.lean += gait * 0.1
	stance.heel_off *= 1.0 - turn
	stance.turn = 0.09 * sin(phase) * gait
	stance.head.y = 0.16 * (settle - turn) - 0.18 * address
	var held := gather - 0.66 * turn + 0.26 * address
	stance.off.z = 0.15 + 0.31 * cos(phase) * gait
	# Show the closed fan on the camera side. Lead with the same foot,
	# otherwise one shoe hides the other on the diagonal.
	stance.lead = Vector3(-0.23, -0.91 + 0.64 * held, 0.26 + 0.45 * held)
	if _side < 0.0:
		stance = stance.swapped()
	var face := forward.lerp(travel, turn).lerp(at.direction_to(_desk), smoothstep(0.82, 1.0, walk))
	face = face.rotated(UP, face.signed_angle_to(witness - at, UP) * address)
	pose.call(_entrance.id, transform * at, basis * face, stance)
	fan.position = to_local(man.hand(0 if _side > 0.0 else 1))
	fan.rotation = Vector3(-0.42 + 0.34 * held, 0, (-0.48 + 0.26 * held) * _side)
	return at


func _write(man: Person, visitor: Vector3, run: WorldMapStaging.Run, walk: float) -> void:
	var t := run.progress() if run != null else 0.0
	var draw := smoothstep(STROKE, 0.23, t)
	var stop := smoothstep(0.23, 0.35, t)
	var glance := smoothstep(0.38, 0.73, t)
	var body := Pose.named(&"rest").copy()
	body.lean = 0.24 - 0.14 * glance
	body.head.x = 0.34 - 0.35 * glance
	body.head.y = _side * 0.37 * walk
	body.off = Vector3(-0.11, -0.09, 0.38)
	var grip := _paper + Vector3(-0.066 + 0.13 * draw + 0.09 * stop, 0.22 + 0.23 * stop - 0.11 * walk, -0.02)
	var face := Vector3.BACK.lerp(_desk.direction_to(visitor), walk * 0.28)
	pose.call(_entrance.other_id, transform * _desk, basis * face, body, "", transform * grip, 1.0, &"hand")
	brush.position = to_local(man.lead_hand())
	brush.rotation.z = -0.09 - 0.43 * stop
	_stroke.scale.x = maxf(draw, 0.01)


func _watch(man: Person, run: WorldMapStaging.Run) -> void:
	var t := run.progress()
	var raise := smoothstep(0.12, 0.42, t) - 0.39 * smoothstep(0.73, 1.0, t)
	var glance := smoothstep(0.36, 0.77, t)
	var body := Pose.named(&"rest").copy()
	body.hip.y = -0.24
	body.foot_lead = Vector3(-0.18, 0.02, 0.26)
	body.foot_off = Vector3(0.18, 0.0, 0.29)
	body.head = Vector2(0.25 - 0.3 * raise, _side * (0.47 - 0.93 * glance))
	body.lead = Vector3(0.33, -0.53 + 0.71 * raise, 0.77)
	body.off = body.lead * Vector3(-1, 1, 1)
	pose.call(run.id, transform * _seat, basis * Vector3(-_side * 0.52, 0, 0.85), body)
	tea.position = to_local(man.fist(0).lerp(man.fist(1), 0.5)) - UP * 0.05


## Cut over the depth of the hall on the pen, the shoe left outside and
## the glance. Only the walk to the desk carries the camera across the room.
func _frame(view: WorldVoxelView, stage: WorldMapStaging, visitor: Vector3, witness: Vector3, walk: float) -> void:
	var cut: StringName
	var at: Vector3
	if stage.brush == null:
		cut = &"door"
		var t := _entrance.progress()
		var low := smoothstep(0.37, 0.56, t) - smoothstep(0.68, 0.94, t)
		at = visitor + UP * (1.03 - 0.57 * low)
		size = 4.48 - 0.85 * t - 0.98 * low
	elif stage.approach != null:
		cut = &"enter"
		var walking := stage.takes().has(stage.approach)
		var player := stage.shot_place() == SceneCue.PLAYER
		var pair := stage.shot_frame() == &"two"
		var speaker := _desk if stage.shot_speaker() == _entrance.other_id else visitor
		at = speaker + UP * 1.13
		size = 3.76
		if pair:
			at = visitor.lerp(witness if player else _desk, 0.5) + UP * 1.02
			size = 5.04
		if walking:
			var arrive := smoothstep(0.57, 1.0, walk)
			at = (visitor + Vector3(0, 0.85, -0.36)).lerp(at, arrive)
			size += 0.83 * sin(PI * walk)
	elif stage.tea != null:
		cut = &"bench"
		at = _seat + Vector3(-_side * 0.27, 0.87, 0.25)
		size = 3.88 - 0.46 * smoothstep(0.26, 0.78, stage.tea.progress())
	elif stage.shot_frame() == &"look":
		cut = &"foot"
		at = visitor + UP * 0.59
		size = 3.26
	else:
		cut = &"desk"
		var glance := smoothstep(0.3, 0.8, stage.brush.progress())
		at = _paper.lerp(_desk + UP * 1.27, 0.32 + 0.49 * glance) + UP * 0.15
		size = 2.95 + 0.72 * glance
	focus = transform * at
	if _shot != cut:
		view.cut_to_anchor(focus)
		_shot = cut


func _props() -> void:
	var s := Shapes.new()
	# The low wooden sill under his feet runs across the opening.
	s.box(self, Vector3(0, 0.024, 0), Vector3(2.13, 0.085, 0.154), "573427")
	s.box(self, Vector3(0, 0.069, 0), Vector3(2.13, 0.01, 0.125), "ae7852")
	fan = Node3D.new()
	add_child(fan)
	s.box(fan, UP * 0.16, Vector3(0.105, 0.69, 0.086), "f0d9a2")
	for side: float in [-1.0, 1.0]:
		s.box(fan, Vector3(0.053 * side, 0.15, 0), Vector3(0.025, 0.73, 0.102), "703716")
	s.box(fan, -UP * 0.157, Vector3(0.145, 0.045, 0.115), "c39b53")
	s.box(fan, -UP * 0.298, Vector3(0.04, 0.17, 0.04), "9c3325")
	s.box(self, _paper, Vector3(0.89, 0.018, 0.264), "efe0b5")
	_stroke = Node3D.new()
	add_child(_stroke)
	_stroke.position = _paper + Vector3(-0.08, 0.012, -0.02)
	s.box(_stroke, Vector3(0.065, 0, 0), Vector3(0.13, 0.006, 0.022), "241c14")
	for i: int in 4:
		s.box(self, _paper + Vector3(0.19 + i * 0.064, 0.012, 0), Vector3(0.023, 0.006, 0.14 - 0.013 * i), "433733")
	brush = Node3D.new()
	add_child(brush)
	s.box(brush, UP * 0.145, Vector3(0.042, 0.54, 0.042), "a24f20")
	s.box(brush, -UP * 0.093, Vector3(0.055, 0.06, 0.055), "e3b056")
	s.box(brush, -UP * 0.15, Vector3(0.054, 0.06, 0.054), "e6d9ad")
	s.box(brush, -UP * 0.194, Vector3(0.031, 0.045, 0.031), "211c1e")
	tea = Node3D.new()
	add_child(tea)
	tea.scale = Vector3.ONE * 0.81
	for i: int in 3:
		var angle := Vector3(0, i * PI / 6.0, 0)
		s.tilted_box(tea, Vector3.ZERO, Vector3(0.19, 0.085, 0.19), "86a69e", angle)
		s.tilted_box(tea, UP * 0.08, Vector3(0.299, 0.134, 0.299), "dde3cd", angle)
		s.tilted_box(tea, UP * 0.152, Vector3(0.324, 0.031, 0.324), "96b8aa", angle)
		s.tilted_box(tea, UP * 0.17, Vector3(0.28, 0.01, 0.28), "763711:gloss", angle)
	s.flush()
