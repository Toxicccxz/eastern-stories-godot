extends Node3D

## A hall seen from either side. The furniture and the blocking it stands on stay put.
## Place the actors for the exchange only, then let the ordinary map take them back.
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const Pose := preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const UP := Vector3.UP
const STAND := 0.38
const TOUCH := 2.68

var pose: Callable
var focus := Vector3.INF
var size := 0.0
var _run: WorldMapStaging.Run
var _side := 1.0
var _half := Vector2.ZERO
var _key := ""
var _reader: StringName
var _stool: Node3D
var book: Node3D


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	var run := stage.audience if live else null
	if _run != run:
		if _run != null and not view.staged and not view.placing():
			view.cut_to_anchor()
		_key = ""
		_reader = &""
		if is_instance_valid(_stool):
			_stool.hide()
			_stool.queue_free()
			_stool = null
			book = null
		_run = null
		if run != null and _place(view, run):
			_run = run
			if run.act == &"press_armrest":
				var reader := view.map.npcs.first_npc_in_zone(SceneStage.part("press_armrest")["reader"], run.room)
				if reader != null:
					_reader = reader.character_id
	if _run == null or not is_instance_valid(view.actors.get(run.id)) or not is_instance_valid(view.actors.get(run.other_id)):
		return
	if run.act == &"greet_at_altar":
		_altar(view, stage)
	else:
		_chair(view, stage)
		if not _reader.is_empty():
			_read(view)
	# A crossing of the entire hall needs a cut. Do not pan past an empty floor
	# or start a distant two-shot with the previous close-up's lens.
	var key := stage.shot_key()
	if key != _key:
		_key = key
		if focus.is_finite():
			view.cut_to_anchor(focus)
			view.set_zoom(size / maxf(0.01, view.base_size()))


func _place(view: WorldVoxelView, run: WorldMapStaging.Run) -> bool:
	var furniture := view.map.get_node_or_null("Furnishings")
	var zone := view.map.physical_zone(run.room)
	if furniture == null or zone == null:
		return false
	var kind := "altar_table" if run.act == &"greet_at_altar" else "grand_chair"
	for node: Node2D in furniture.get_children():
		if not zone.global_rect().has_point(node.global_position):
			continue
		var data := VoxelMapGeometry.furnishing(node)
		if data["kind"] != kind or data.get("staged_off", false):
			continue
		position = VoxelMapGeometry.point(node.global_position, float(data.get("elevation", 0.0)))
		basis = Basis(UP, deg_to_rad(float(data.get("rotation", 0.0))))
		_side = 1.0 if view.camera.basis.z.dot(basis.x) > 0.0 else -1.0
		_half = Vector2(data["size"][0], data["size"][1]) * 0.5 / VoxelMapGeometry.UNIT
		return true
	return false


func _altar(view: WorldVoxelView, stage: WorldMapStaging) -> void:
	var visitor_body := view.map.runtime_body_for_character(_run.id)
	if visitor_body == null:
		return
	var guest := VoxelMapGeometry.point(visitor_body.global_position, 0.02)
	# The middle of the table backs onto a statue. Rise at the open end.
	var master := transform * Vector3(_half.x + 1.22, 0.02, -_half.y + 0.42)
	var player := VoxelMapGeometry.point(view.map.player_body.global_position, 0.02)
	var t := stage.rising.elapsed if stage.rising != null else 0.0
	var stand := smoothstep(STAND, 1.24, t)
	var lean := smoothstep(0.13, 0.56, t) - smoothstep(0.56, 1.34, t)
	var body := Pose.named(&"rest").copy()
	body.hip.y = -0.52 * (1.0 - stand)
	body.foot_lead.z += 0.23 * (1.0 - stand)
	body.foot_off.z += 0.16 * (1.0 - stand)
	body.lean = 0.36 * lean
	body.head.x = 0.26 * (1.0 - smoothstep(0.02, 0.42, t))
	var address := stage.shot_place() == SceneCue.PLAYER
	var turn := 1.0 if address else 0.0
	for run: WorldMapStaging.Run in stage.takes():
		if run.id == _run.other_id and run.action.place == SceneCue.PLAYER:
			turn = smoothstep(0.0, 1.0, run.progress())
	var toward := guest.lerp(player, turn) - master
	pose.call(_run.other_id, master, toward, body)
	var visitor := Pose.named(&"rest").copy()
	for run: WorldMapStaging.Run in stage.takes():
		if run.id == _run.id and run.act == &"bow":
			var bow := smoothstep(0.03, 0.46, run.progress()) - smoothstep(0.65, 1.0, run.progress())
			visitor.lean = 0.59 * bow
			visitor.head.x = 0.23 * bow
			visitor.lead = visitor.lead.lerp(Vector3(0.3, -0.23, 0.9), bow)
			visitor.off = visitor.off.lerp(Vector3(-0.3, -0.23, 0.9), bow)
	pose.call(_run.id, guest, master - guest, visitor)
	if stage.shot_frame() == &"near":
		var on_master := stage.shot_speaker() == _run.other_id
		focus = master + UP * (0.64 + 0.32 * stand) if on_master else guest + UP * 0.92
		size = 4.18 - 0.41 * smoothstep(0.0, 1.76, t) if on_master else 4.64
	else:
		_pair(view, master, player if address else guest)


func _chair(view: WorldVoxelView, stage: WorldMapStaging) -> void:
	var t := _run.elapsed
	var player := VoxelMapGeometry.point(view.map.player_body.global_position, 0.02)
	# Coming in from the side, the player can be standing right beside
	# the chair. Watch from the aisle, clear of the hand and the approach.
	var witness := transform * Vector3(_side * 3.14, 0.02, 0.96)
	if player.distance_to(position) < 5.0:
		player = transform * Vector3(0.0, 0.02, 5.0)
		pose.call(view.map.player_body.character_id, player, position - player, Pose.named(&"rest"))
	var stop := Vector3(-_side * (_half.x * 0.64 + 0.62), 0.02, _half.y * 0.48)
	var stride := smoothstep(0.18, 2.05, t)
	var at := transform * (stop + Vector3(-3.64 * _side, 0.0, -1.28) * (1.0 - stride))
	var walk := sin(stride * 3.0 * TAU)
	var body := Pose.named(&"rest").copy()
	body.foot_lead += Vector3(0, 0.14 * maxf(walk, 0.0), walk * 0.26)
	body.foot_off += Vector3(0, 0.14 * maxf(-walk, 0.0), -walk * 0.26)
	body.hip.y = 0.042 * absf(walk)
	body.lead.z -= walk * 0.21
	body.off.z += walk * 0.21
	# The armrest above the dais (VoxelFurniture._grand_chair). Reach, press,
	# then leave the seat vacant as the question turns to the witness.
	var rail := Vector3(-_side * _half.x * 0.64, 1.15, _half.y * 0.44)
	var reach := smoothstep(1.98, 2.52, t) - smoothstep(3.49, 4.06, t)
	var press := smoothstep(2.48, TOUCH, t) - smoothstep(3.28, 3.74, t)
	body.lean = 0.14 * reach + 0.10 * press
	body.head.x = 0.21 * smoothstep(1.49, 2.38, t) - 0.21 * smoothstep(3.30, 3.97, t)
	var aim := transform * (rail + UP * 0.20 * (1.0 - press))
	var face := (basis * Vector3(_side, 0.0, 0.35)).lerp(basis * Vector3(_side * 0.67, 0, -0.74), smoothstep(1.54, 2.08, t))
	face = face.lerp(at.direction_to(witness), smoothstep(3.48, 4.16, t))
	var address := stage.shot_place() == SceneCue.PLAYER
	var other := stage.shot_speaker() == _run.other_id
	var listener := witness
	# The chair's claimant may speak to someone seated off to the side.
	# Keep the authored partner of that shot, even while posing the claimant.
	if stage.shot_frame() == &"two" and not other and not address and stage.shot_place() != _run.action.place:
		var points := stage.shot_points()
		if points.size() == 2:
			listener = VoxelMapGeometry.point(points[1], 0.02)
			face = at.direction_to(listener)
	var turn := 1.0 if address else 0.0
	for run: WorldMapStaging.Run in stage.takes():
		if run.id == _run.id and run.action.place == SceneCue.PLAYER:
			turn = smoothstep(0.0, 1.0, run.progress())
	pose.call(_run.id, at, face.lerp(at.direction_to(player), turn), body, "", aim, reach, &"hand" if _side > 0.0 else &"off")
	pose.call(_run.other_id, witness, player - witness if address and other else at - witness, Pose.named(&"rest"))
	if stage.takes().has(_run):
		var close := smoothstep(1.57, 2.59, t) - smoothstep(3.46, 4.24, t)
		focus = (at + UP).lerp(position + UP, 0.39).lerp(aim, close * 0.69)
		size = lerpf(5.28, WorldVoxelView.MIN_SIZE, close)
	elif stage.shot_frame() == &"two":
		if address:
			_pair(view, witness if other else at, player)
		else:
			_pair(view, at, listener)
	elif stage.shot_speaker() == _run.id:
		focus = at + UP
		size = 3.83
	elif stage.shot_frame() == &"near":
		var speaker := view.map.runtime_body_for_character(stage.shot_speaker())
		if speaker != null:
			focus = VoxelMapGeometry.point(speaker.global_position, 0.76)
			size = 3.91


## If the old master has come home, he stays on the low stool with the book
## in both hands. Nothing is spawned on his behalf on the other branch.
func _read(view: WorldVoxelView) -> void:
	var actor: Node3D = view.actors.get(_reader)
	var man := actor.get_child(0) as Person if is_instance_valid(actor) and actor.get_child_count() > 0 else null
	if man == null or man.elbows.size() < 2 or man.limp > 0.0 or not man.stone.is_empty():
		return
	var face := Vector3(_side * 0.30, 0, 1.0).normalized()
	var body := Pose.named(&"rest").copy()
	body.hip.y = -0.31
	body.foot_lead.z = 0.34
	body.foot_off.z = 0.27
	body.head.x = 0.36
	body.lean = 0.13
	body.lead = Vector3(0.09, -0.47, 0.83)
	body.off = body.lead * Vector3(-1, 1, 1)
	pose.call(_reader, actor.position, face, body)
	if _stool == null:
		var shapes := Shapes.new()
		_stool = Node3D.new()
		add_child(_stool)
		_stool.global_transform = Transform3D(Basis(UP.cross(face), UP, face), actor.global_position)
		shapes.box(_stool, UP * 0.24, Vector3(0.66, 0.09, 0.42), "66412c")
		book = Node3D.new()
		_stool.add_child(book)
		book.rotation.x = -0.42
		for side: float in [-1.0, 1.0]:
			shapes.box(_stool, Vector3(side * 0.23, 0.11, 0), Vector3(0.08, 0.22, 0.28), "4a3127")
			var leaf := Node3D.new()
			book.add_child(leaf)
			leaf.rotation.z = side * 0.19
			shapes.box(leaf, Vector3(0.17 * side, 0, 0), Vector3(0.34, 0.035, 0.46), "20334b")
			shapes.box(leaf, Vector3(0.16 * side, 0.038, 0), Vector3(0.31, 0.046, 0.42), "f6deac")
			for col: int in 3:
				shapes.box(leaf, Vector3(side * (0.08 + col * 0.073), 0.063, 0), Vector3(0.021, 0.005, 0.25), "534333")
		shapes.flush()
	book.position = _stool.to_local(man.fist(0).lerp(man.fist(1), 0.5)) + UP * 0.052


## Orthographic distance along the vertical axis matters as much as width here.
## Leave room for the heads, feet and the dialogue bars on both sides of the room.
func _pair(view: WorldVoxelView, a: Vector3, b: Vector3) -> void:
	focus = (a + b) * 0.5 + UP * 0.95
	var picture := view.get_viewport().get_visible_rect().size
	var aspect := picture.x / maxf(1.0, picture.y)
	var span := b - a
	var height := absf(span.dot(view.camera.basis.y)) + 2.4
	var width := absf(span.dot(view.camera.basis.x)) + 1.8
	size = maxf(4.31, maxf(height / 0.75, width / (0.84 * aspect)))
