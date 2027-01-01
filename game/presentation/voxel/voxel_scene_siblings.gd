extends Node3D

## The smaller child rides with the elder until their mother reaches them.
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Pose := preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const UP := Vector3.UP

var pose: Callable
var focus := Vector3.INF
var size := 0.0
var little: Person
var _ride: Transform3D
var _cling: Pose
var _hug: WorldMapStaging.Run
var _stood := Vector3.INF


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	var run := stage.last_take(&"embrace") if live else null
	if run != null and run.action.look != "comfort":
		run = null
	var child := _figure(view, run.other_id) if run != null else null
	var mother := _figure(view, run.id) if run != null else null
	if child == null or mother == null or child.passenger == null:
		_clear()
		return
	var first := run != _hug or little != child.passenger
	if first:
		_clear()
		_hug = run
		little = child.passenger as Person
		_ride = little.transform
		_cling = little.fight_pose
		var right := view.camera.basis.x.normalized()
		basis = Basis(right, UP, right.cross(UP))
		position = mother.get_parent_node_3d().position.lerp(child.get_parent_node_3d().position, 0.6)
	var walk: WorldMapStaging.Run
	var rise := 1.0 if stage.shot_place() == SceneCue.PLAYER else 0.0
	for take: WorldMapStaging.Run in stage.takes():
		if take.id != run.id:
			continue
		if take.act == &"lead_children":
			walk = take
		elif take.act == &"rise":
			rise = smoothstep(0.0, 1.0, take.progress())
	var guest := Vector3(-1.73, 0, -0.75)
	pose.call(view.map.player_body.character_id, transform * guest, basis * -guest, Pose.named(&"rest"))
	if walk != null:
		_depart(walk, mother, guest)
	else:
		_gather(run, child, guest, rise)
	_stood = get_parent_node_3d().to_local(little.global_position)
	if first:
		view.cut_to_anchor(focus)


## Grass already yields to the map bodies. The passenger has no body of her own.
func bend_grass(contacts: PackedVector3Array) -> void:
	if _stood.is_finite() and _stood.y < 0.25:
		contacts.append(_stood)
		contacts.append(_stood + basis.z * 0.34)


func _figure(view: WorldVoxelView, id: StringName) -> Person:
	var actor: Node3D = view.actors.get(id)
	if not is_instance_valid(actor) or actor.get_child_count() == 0:
		return null
	var model := actor.get_child(0) as Person
	return model if model != null and model.limp <= 0.0 and model.stone.is_empty() else null


func _clear() -> void:
	if _hug == null:
		return
	if is_instance_valid(little) and little.is_inside_tree():
		little.aim_share = 0.0
		little.rest_on_back()
	_stood = Vector3.INF
	_hug = null
	little = null
	_cling = null


func _exit_tree() -> void:
	_clear()


## Her brother stoops. His mother reaches over his shoulder, draws the girl
## round his side and kneels around them both. The raised hand stops short.
func _gather(run: WorldMapStaging.Run, child: Person, guest: Vector3, rise: float) -> void:
	var t := run.progress()
	var look := SceneStage.look_of("embrace", run.action.look)
	var lift: float = look["lift"]
	var touch: float = look["touch"]
	var lower := smoothstep(0.07, 0.34, t)
	var sweep := sin(lower * PI)
	var close := smoothstep(0.23, 0.42, t) - smoothstep(lift, touch, t)
	var hold := smoothstep(lift, lift + 0.09, t) - smoothstep(0.78, 0.97, t)
	var stroke := smoothstep(lift + 0.12, touch, t)
	var settle := smoothstep(0.0, 0.19, t)
	var kneel := settle - rise
	var boy_at := Vector3(0.47 - 0.16 * close + 0.38 * rise, 0, 0.37 - 0.17 * close - 0.25 * rise)
	var boy := Pose.named(&"rest").copy()
	boy.lean = 0.29 * sweep + 0.16 * close
	boy.head.x = 0.17 * close - 0.14 * stroke
	boy.off = boy.off.lerp(Vector3(0.1, -0.21, 0.92), close)
	boy.lead = boy.lead.lerp(Vector3(-0.12, 0.12, 0.87), close)
	pose.call(run.other_id, transform * boy_at, basis * Vector3(-1, 0, -0.19), boy)
	var girl := Pose.named(&"rest").copy()
	girl.head = Vector2(-0.15, 0.17 * close)
	girl.off = girl.off.lerp(Vector3(0.02, 0.21, 0.97), close)
	var girl_at := Vector3(-0.44 + 0.13 * close - 0.41 * rise, 0, 0.31 - 0.1 * close - 0.19 * rise)
	var resting := global_transform * Transform3D(Basis(UP, 1.84).scaled(_ride.basis.get_scale()), girl_at)
	var carry := child.torso.global_transform * _ride
	little.global_transform = carry.interpolate_with(resting, lower)
	little.global_position += global_basis * Vector3(-0.24, 0.22, 0.48) * sweep
	little.seize_pose(Pose.mix(_cling, girl, lower))
	little.show_pose()
	var body := Pose.named(&"rest").copy()
	body.hip.y = -0.34 * kneel
	body.foot_off.z = -0.31 * kneel
	body.heel_off = kneel
	body.lean = 0.19 * kneel + 0.06 * close + 0.07 * stroke * hold
	body.head = Vector2(0.13 * kneel - 0.13 * hold * (1.0 - stroke), 0.46 * hold)
	body.lead = body.lead.lerp(Vector3(-0.30, -0.19, 0.92), kneel)
	body.off = body.off.lerp(Vector3(0.39, -0.1, 0.86), kneel)
	body.lead = body.lead.lerp(Vector3(0.08, -0.07, 0.98), sweep)
	body.off = body.off.lerp(Vector3(-0.32, 0.05, 0.91), sweep)
	var cheek := to_local(child.eyes.global_position) + Vector3(0.0, -0.055, 0.08)
	var aim := Vector3(0.54, 1.24, -0.15).lerp(cheek, stroke)
	var here := Vector3(0.08 * sweep, 0, -0.23 * kneel + 0.22 * sweep)
	var face := Vector3.BACK.lerp(guest.normalized(), rise)
	pose.call(run.id, transform * here, basis * face, body, "", transform * aim, hold, &"off")
	var widen := smoothstep(0.0, 1.0, rise)
	focus = transform * (Vector3(0, 0.68, 0).lerp(guest * 0.32 + UP * 0.85, widen))
	size = 4.45 - 0.97 * smoothstep(0.0, 0.46, t) + 1.9 * widen


## The two leave cues share a clock. The children take short steps and
## hold the actual hands of their mother as she turns down the path.
func _depart(walk: WorldMapStaging.Run, mother: Person, guest: Vector3) -> void:
	var t := walk.progress()
	var road := VoxelMapGeometry.point(walk.spot, 0.02) - position if walk.spot.is_finite() else basis.z
	var forward := road.normalized() if not road.is_zero_approx() else basis.z
	var turn := smoothstep(0.0, 0.29, t)
	var stride := maxf(t - 0.18, 0.0) / 0.82
	var angle := (basis * guest).signed_angle_to(forward, UP)
	var facing := (basis * guest.normalized()).rotated(UP, angle * turn)
	var centre := position + forward * 6.28 * stride
	var step := _step(stride, 5.0)
	step.lead = Vector3(-0.39, -0.91, 0.04)
	step.off = Vector3(0.39, -0.91, 0.04)
	step.head.y = 0.28 * sin(PI * turn)
	pose.call(_hug.id, centre, facing, step)
	var take := smoothstep(0.0, 0.25, t)
	var span := basis.x.rotated(UP, basis.z.signed_angle_to(forward, UP) * take) * 0.85
	var behind := facing * 0.11 * take
	var boy := _step(stride, 6.5)
	var boy_face := (-basis.x).lerp(facing, take)
	var parent := get_parent_node_3d()
	pose.call(_hug.other_id, centre + span - behind, boy_face, boy, "", parent.to_local(mother.fist(1)), take, &"hand")
	var girl_face := basis.x.lerp(facing, take)
	little.global_transform = parent.global_transform * Transform3D(Basis(UP, atan2(girl_face.x, girl_face.z)).scaled(_ride.basis.get_scale()), centre - span - behind)
	little.seize_pose(_step(stride, 8.0))
	little.aim = mother.fist(0)
	little.aim_with = &"off"
	little.aim_share = take
	little.show_pose()
	focus = position.lerp(centre, 0.30) + UP * 0.81
	size = 5.38 + 0.84 * stride


func _step(stride: float, steps: float) -> Pose:
	var walk := Pose.named(&"rest").copy()
	var wave := TAU * stride * steps
	walk.foot_lead.z = 0.24 * sin(wave)
	walk.foot_off.z = -walk.foot_lead.z
	walk.foot_lead.y = 0.12 * maxf(0.0, cos(wave)) * smoothstep(0.0, 0.04, stride)
	walk.foot_off.y = 0.12 * maxf(0.0, -cos(wave))
	walk.lean = 0.07
	walk.turn = -0.12 * sin(wave)
	return walk
