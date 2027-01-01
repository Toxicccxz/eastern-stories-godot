extends Node3D

## The mother crosses the space between the young swordswoman and the
## judge. Their walk back belongs to the last page, even when HOME has
## already put both residents back in the study.
const Pose := preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const STEP: float = 0.48
const UP := Vector3.UP

var pose: Callable
var focus := Vector3.INF
var size := 0.0
var token: Node3D
var veil: Node3D
var _entry: WorldMapStaging.Run
var _side := 1.0
var _key := ""


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	var entry := stage.last_take(&"escort_kin") if live else null
	if _entry != null and _entry != entry:
		_clear()
		if not view.staged and not view.placing():
			view.cut_to_anchor()
	if entry == null:
		return
	var elder := _person(view, entry.id)
	var judge := _person(view, entry.other_id)
	if elder == null or judge == null:
		return
	if _entry == null:
		var seat := view.map.runtime_body_for_character(entry.other_id)
		if seat == null:
			return
		position = VoxelMapGeometry.point(seat.global_position, 0.02)
		_side = signf(view.camera.basis.z.x)
		_entry = entry
	var follower := stage.last_take(&"follow_sheathed")
	var young := _person(view, follower.id) if follower != null else null
	var grip := stage.last_take(&"grip_token")
	var defend := stage.last_take(&"shelter_kin")
	var leaving := stage.last_take(&"return_together")
	var p := entry.progress()
	var follow := follower.progress() if follower != null else 0.0
	var interpose := defend.progress() if defend != null else 0.0
	var part := leaving.progress() if leaving != null else 0.0
	var walk := smoothstep(0.02, 0.91, p)
	var step := smoothstep(0.03, 0.63, interpose)
	var after := smoothstep(0.10, 0.95, follow)
	var home := smoothstep(0.12, 1.0, part)
	var trail := smoothstep(0.43, 1.0, part)
	var mother := Vector3(0.19 * _side, 0, 6.55 - 3.23 * walk)
	var child := Vector3(-1.19 * _side, 0, 7.38 - 2.78 * after)
	var witness := Vector3(1.69 * _side, 0, 6.01)
	mother = mother.lerp(Vector3(-0.48 * _side, 0, 2.36), step)
	mother += Vector3(1.0 * _side * sin(PI * home), 0, 7.06 * home)
	child += Vector3(0.90 * _side * trail, 0, 3.03 * trail)
	var addresses_player := stage.shot_place() == SceneCue.PLAYER
	var target := mother
	if young != null and stage.shot_speaker() == entry.other_id:
		var addressed := view.map.find_resident_npc(follower.id)
		if addressed != null and stage.shot_place() == addressed.definition().definition_id:
			target = child
	if addresses_player:
		target = witness
	pose.call(entry.other_id, position, target, Pose.named(&"rest"))
	pose.call(view.map.player_body.character_id, position + witness, -witness, Pose.named(&"rest"))
	# The story has already carried out the two HOME steps on the final
	# line. Only the models come back into frame, never their map bodies.
	if leaving != null:
		view.actors[entry.id].visible = true
		if young != null:
			view.actors[follower.id].visible = true
	_mother(view, elder, mother, grip, walk, step, home, part)
	if young != null:
		_follow(young, follower.id, child, mother, after, trail, part, step)
	_frame(view, stage, mother, child, witness, p, follow, grip, interpose, part)


func _person(view: WorldVoxelView, id: StringName) -> Person:
	var actor: Node3D = view.actors.get(id)
	if not is_instance_valid(actor) or actor.get_child_count() == 0:
		return null
	var person := actor.get_child(0) as Person
	return person if person != null and person.limp <= 0.0 and person.stone.is_empty() else null


func _stride(body: Pose, distance: float) -> void:
	var phase := PI * distance
	var wave := sin(phase)
	body.foot_lead.z = 0.28 * wave
	body.foot_off.z = -0.28 * wave
	body.foot_lead.y = 0.12 * maxf(0.0, sin(phase - 0.05))
	body.foot_off.y = 0.12 * maxf(0.0, -wave)
	body.hip.y = -0.046 * absf(wave)
	body.turn = 0.12 * wave


func _mother(view: WorldVoxelView, elder: Person, at: Vector3, grip: WorldMapStaging.Run, walk: float, step: float, home: float, part: float) -> void:
	var body := Pose.named(&"rest").copy()
	_stride(body, 6.0 * walk + 2.0 * step + 11.0 * home)
	var t := grip.progress() if grip != null else 0.0
	var squeeze := smoothstep(0.10, 0.52, t)
	var turn := smoothstep(0.02, 0.35, part)
	var guard := step * (1.0 - turn)
	body.lean = 0.15 - 0.11 * guard + 0.12 * sin(PI * t)
	body.head.x = 0.23 - 0.22 * guard + 0.25 * sin(PI * t)
	body.head.y = 0.32 * _side * (sin(PI * turn) - guard)
	body.lead = Vector3(0.10, -0.76, 0.31).lerp(Vector3(-0.32, -0.48, 0.65), squeeze)
	body.off = Vector3(-0.18, -0.80, 0.32).lerp(Vector3(0.87, -0.30, 0.13), guard)
	if _side < 0.0:
		body = body.swapped()
	var yaw := _side * (PI - 0.22 - 0.41 * guard) * (1.0 - turn)
	pose.call(_entry.id, position + at, Vector3(sin(yaw), 0, cos(yaw)), body)
	if grip != null:
		if token == null:
			_make_token()
		token.position = to_local(elder.hand(0 if _side > 0 else 1)) + UP * 0.113
		token.basis = view.camera.basis * Basis(Vector3.RIGHT, -0.34) * Basis(Vector3.BACK, _side * (0.36 - 0.52 * squeeze))


func _follow(young: Person, id: StringName, at: Vector3, mother: Vector3, approach: float, trail: float, part: float, guard: float) -> void:
	var body := Pose.named(&"rest").copy()
	_stride(body, 5.0 * approach + 5.0 * trail)
	# Both sleeves are in front of her, away from the sheathed sword.
	body.lead = Vector3(0.53, -0.67, 0.44)
	body.off = Vector3(-0.57, -0.62, 0.48)
	body.head.x = 0.35 - 0.21 * guard
	body.lean = 0.12
	var turn := smoothstep(0.18, 0.54, part)
	var yaw := lerpf(2.53, 0.16, turn) * _side
	body.head.y = 0.15 * _side * sin(PI * guard)
	var face := Vector3(sin(yaw), 0, cos(yaw))
	if part == 0.0:
		face = face.lerp(at.direction_to(mother), approach * 0.63)
	pose.call(id, position + at, face, body)
	if veil == null:
		veil = Node3D.new()
		add_child(veil)
		var s := Shapes.new()
		s.box(veil, Vector3(0, -0.122, -0.156), Vector3(0.462, 0.153, 0.46), "47303f")
		s.box(veil, Vector3(0, -0.207, -0.039), Vector3(0.36, 0.082, 0.21), "302535")
		s.flush()
	# Follow the head, without inheriting the eyelids’ changing height.
	veil.global_transform = young.eyes.global_transform.orthonormalized()


func _frame(view: WorldVoxelView, stage: WorldMapStaging, mother: Vector3, child: Vector3, witness: Vector3, p: float, follow: float, grip: WorldMapStaging.Run, defend: float, part: float) -> void:
	var centre := mother * 0.5 + UP * 0.94
	size = 5.48
	if stage.takes().has(_entry):
		centre = mother + UP * 0.92
		size = 4.36 - 0.63 * p
	elif part > 0.0 or stage.last_take(&"return_together") != null:
		centre = mother.lerp(child, 0.44) + UP
		size = 5.34 + part
	elif grip != null and stage.takes().has(grip):
		var lean := smoothstep(0.0, 0.48, grip.progress())
		centre = token.position.lerp(mother + UP * 1.22, 0.46)
		size = 3.67 - 0.68 * lean
	elif stage.shot_place() == SceneCue.PLAYER:
		centre = witness * 0.5 + UP
		size = 8.29
	elif stage.takes().has(stage.last_take(&"shelter_kin")):
		centre = mother.lerp(child, 0.27) + UP * 1.03
		size = 4.65 - 0.64 * defend
	elif stage.takes().has(stage.last_take(&"follow_sheathed")):
		centre = mother.lerp(child, 0.69) + UP * 0.98
		size = 6.04 - 1.36 * follow
	elif stage.shot_speaker() == _entry.other_id:
		centre = child * 0.49 + UP * 0.92
		size = 6.10
	focus = position + centre
	if stage.shot_key() != _key:
		_key = stage.shot_key()
		view.cut_to_anchor(focus)
		view.set_zoom(size / maxf(0.01, view.base_size()))


## The black wood token is incised with the flame from room/npc/obj/token.c.
func _make_token() -> void:
	token = Node3D.new()
	add_child(token)
	var s := Shapes.new()
	s.box(token, Vector3.ZERO, Vector3(0.24, 0.42, 0.072), "231c1b")
	s.box(token, Vector3(0, 0.18, 0.04), Vector3(0.21, 0.024, 0.014), "bf9563")
	for i: int in 3:
		s.box(token, Vector3((i - 1) * 0.043, 0.058, 0.042), Vector3(0.037, 0.136 if i == 1 else 0.072, 0.013), "db803d")
	s.flush()


func _clear() -> void:
	for prop: Node3D in get_children():
		prop.hide()
		prop.queue_free()
	token = null
	veil = null
	_entry = null
	_key = ""


func _exit_tree() -> void:
	_clear()
