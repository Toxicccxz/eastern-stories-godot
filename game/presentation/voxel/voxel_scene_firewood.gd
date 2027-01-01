extends Node3D

## At the same gate a sound right arm throws a load clear of the shoulder.
## The other hand has to do the work when that arm is in a sling.
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Pose := preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const RELEASE: float = 2.06
const DROP: float = 2.46
const SHAVE: float = 0.74
const SHAVE_AGAIN: float = 1.86
const SINK: float = 1.37
const UP := Vector3.UP
const WITNESS := Vector3(1.89, 0, 0.85)
const SEAT := 0.26

var pose: Callable
var focus := Vector3.INF
var size: float = 0.0
var impact: float = 0.0
var bundle: Node3D
var stool: Node3D
var knife: Node3D
var sling: Node3D
var _strap: Node3D
var _chips: Array[Node3D] = []
var _occlusion: VoxelOcclusion
var _show: Dictionary


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	impact = 0.0
	var run := stage.firewood if live else null
	var actor: Node3D = view.actors.get(run.id) if run != null else null
	var man := actor.get_child(0) as Person if is_instance_valid(actor) and actor.get_child_count() > 0 else null
	if man == null or man.limp > 0.0 or not man.stone.is_empty() or not view.actors.has(run.other_id):
		if bundle != null or stool != null:
			_clear()
			if not view.staged and not view.placing():
				view.cut_to_anchor()
		return
	var healed := run.act == &"drop_bundle"
	var first := bundle == null if healed else stool == null
	if first:
		_clear()
		var right := view.camera.basis.x.normalized()
		basis = Basis(right, UP, right.cross(UP))
		position = _gate(view, run.room) + Vector3.BACK * 2.71
		# The hand and the load leave the cutaway around the person. Keep
		# the eaves out of their path all the way to the ground.
		_occlusion = view.occlusion
		var cast: Array[Node3D] = [actor, view.actors[run.other_id]]
		var space := Rect2(-2.65, -2.23, 5.14, 3.65) if healed else Rect2(-0.88, -0.56, 3.37, 1.98)
		_occlusion.hold_show(global_transform, space, 0.16, 2.0, cast)
		_occlusion.lend(12.0)
		_show = _occlusion.show
		var shapes := Shapes.new()
		if healed:
			_load_wood(shapes)
		else:
			_tools(shapes)
		shapes.flush()
	var at := Vector3.ZERO
	if healed:
		at = _return_home(run, stage)
	else:
		_seated(run, stage, man)
	pose.call(run.other_id, transform * WITNESS, basis * (at - WITNESS), Pose.named(&"rest"))
	if first:
		view.cut_to_anchor(focus)


## Walk in along the road under the actual north arch, on either fixed view.
func _gate(view: WorldVoxelView, room: StringName) -> Vector3:
	var zone := view.map.physical_zone(room)
	var at := view.map.player_body.global_position
	if zone != null:
		var bounds := zone.global_rect()
		at = bounds.get_center()
		for passage: WorldPassageArea2D in view.map.static_nodes().passages:
			if bounds.has_point(passage.global_position) and passage.global_position.y < at.y:
				at = passage.global_position
	return VoxelMapGeometry.point(at, 0.02)


func _release() -> void:
	if _occlusion != null and is_same(_occlusion.show, _show):
		_occlusion.clear_show()
	_occlusion = null


func _exit_tree() -> void:
	_release()


func _clear() -> void:
	_release()
	for part: Node3D in get_children():
		part.hide()
		part.queue_free()
	_chips.clear()
	bundle = null
	stool = null
	sling = null
	_strap = null
	knife = null


func _load_wood(s: Shapes) -> void:
	bundle = Node3D.new()
	add_child(bundle)
	for i: int in 9:
		var length := 1.11 + 0.09 * ((i * 3) % 5)
		var at := Vector3((i % 3 - 1) * 0.14, (floori(i / 3.0) - 1) * 0.14, 0.04 * sin(i * 3.7))
		s.box(bundle, at, Vector3(0.136, 0.137, length), ["744026", "9a5d33", "593222"][i % 3])
		for side: float in [-1.0, 1.0]:
			s.box(bundle, at + Vector3.BACK * side * length * 0.5, Vector3(0.116, 0.115, 0.014), "e2ad64")
	for tie: float in [-0.35, 0.35]:
		s.box(bundle, Vector3(0, 0, tie), Vector3(0.45, 0.45, 0.072), "cda25d")
		s.box(bundle, Vector3(0.11, 0.22, tie), Vector3(0.1, 0.055, 0.11), "a77f48")


func _turn(stage: WorldMapStaging, id: StringName) -> float:
	for turn: WorldMapStaging.Run in stage.takes():
		if turn.id == id and turn.act == &"face":
			return smoothstep(0.0, 1.0, turn.progress())
	return 0.0


func _return_home(run: WorldMapStaging.Run, stage: WorldMapStaging) -> Vector3:
	var t := run.elapsed
	var path := basis.inverse() * Vector3.BACK
	var walk := clampf(t / 1.38, 0.0, 1.0)
	var at := -path * 2.39 * (1.0 - walk) * (1.0 - walk * walk)
	var phase := -at.length() * TAU / 1.18
	var step := 1.0 - smoothstep(0.96, 1.38, t)
	var notice := smoothstep(0.78, 1.36, t)
	var heave := smoothstep(1.53, 1.89, t)
	var cast := smoothstep(1.75, RELEASE, t)
	var recover := smoothstep(2.17, 2.99, t)
	var recall := _turn(stage, run.id)
	var face := path.lerp(Vector3.BACK, notice).lerp(WITNESS.normalized(), recover)
	var body := Pose.named(&"rest").copy()
	body.foot_lead += Vector3(0, 0.136 * maxf(0.0, cos(phase)) * step, 0.26 * sin(phase) * step)
	body.foot_off += Vector3(0, 0.136 * maxf(0.0, -cos(phase)) * step, -0.26 * sin(phase) * step)
	body.hip.y = -0.056 * absf(sin(phase)) * step - 0.10 * (cast - recover)
	body.lean = 0.14 * step + 0.21 * (cast - recover)
	body.side = 0.21 * (cast - recover)
	body.head = Vector2(0.14 * (1.0 - notice), 0.73 * (notice - recover))
	body.lead = Vector3(-0.91, -0.34, 0.19).lerp(Vector3.DOWN, recover)
	# He recalls the blind eye, bringing the same hand just below his own.
	body.lead = body.lead.lerp(Vector3(0.40, 0.45, 0.73), recall)
	body.head.x += 0.10 * recall
	body.off = Vector3(0.14 + 0.58 * (heave - recover), -0.83, 0.42 * step * sin(phase))
	var shoulder := Basis(UP, atan2(face.x, face.z))
	var load := at + shoulder * Vector3(-0.54 - 0.27 * cast, 1.36 + body.hip.y + 0.14 * heave, 0.03 + 0.19 * cast)
	var hand := load + shoulder * Vector3(0.036, -0.21, 0.29 - 0.12 * cast)
	var hold := 1.0 - smoothstep(RELEASE - 0.13, RELEASE + 0.06, t)
	pose.call(run.id, transform * at, basis * face, body, "", transform * hand, hold, &"hand")
	# Once released, the wood has its own arc and a short rebound on the ropes.
	var fly := clampf((t - RELEASE) / (DROP - RELEASE), 0.0, 1.0)
	var land := clampf((t - DROP) / 0.23, 0.0, 1.0)
	var bounce := 4.0 * land * (1.0 - land)
	var air := Vector3(-0.81 - 0.71 * fly - 0.12 * land, 1.40 - 1.17 * fly * fly + 0.084 * bounce, 0.22 + 0.31 * fly)
	bundle.position = air if t >= RELEASE else load
	bundle.basis = Basis(UP, 0.96 * fly + 0.09 * land) if t >= RELEASE else shoulder
	bundle.basis *= Basis(Vector3.RIGHT, 0.13 * (1.0 - fly) - 0.08 * bounce)
	var close := stage.shot_frame() == &"near"
	var fall := smoothstep(1.85, DROP, t) - smoothstep(DROP + 0.13, 3.22, t)
	impact = 0.28 * (smoothstep(DROP - 0.05, DROP, t) - smoothstep(DROP, DROP + 0.14, t))
	focus = transform * (at + Vector3(0.86 * (notice - fall), 0.94 - 0.31 * fall, 0.23))
	size = 4.69 - 0.45 * notice - 0.36 * fall
	if close:
		focus = transform * Vector3(0.25, 1.09, 0.13)
		size = WorldVoxelView.MIN_SIZE
	return at


func _tools(s: Shapes) -> void:
	stool = Node3D.new()
	add_child(stool)
	stool.rotation.y = SEAT
	s.box(stool, Vector3(0, 0.14, -0.21), Vector3(0.78, 0.28, 0.61), "777066")
	s.box(stool, Vector3(0, 0.30, -0.21), Vector3(0.87, 0.088, 0.70), "aba493")
	# The stick rests against his left leg. His right hand never helps.
	s.tilted_box(stool, Vector3(0.36, 0.39, 0.48), Vector3(0.073, 0.79, 0.072), "895431", Vector3(-0.24, 0, 0))
	s.tilted_box(stool, Vector3(0.398, 0.62, 0.423), Vector3(0.011, 0.30, 0.054), "ffd892", Vector3(-0.24, 0, 0))
	knife = Node3D.new()
	add_child(knife)
	s.box(knife, Vector3(-0.04, 0, 0), Vector3(0.31, 0.06, 0.073), "4c2c19")
	s.box(knife, Vector3(-0.27, 0, 0), Vector3(0.29, 0.126, 0.047), "82909a")
	s.box(knife, Vector3(-0.28, -0.064, 0), Vector3(0.28, 0.028, 0.049), "e9f4f0")
	s.box(knife, Vector3(-0.41, 0.056, 0), Vector3(0.062, 0.091, 0.047), "aebec1")
	sling = Node3D.new()
	add_child(sling)
	s.box(sling, Vector3.ZERO, Vector3(0.19, 0.16, 0.32), "e9dcb7")
	s.box(sling, Vector3(0, -0.04, 0.077), Vector3(0.21, 0.096, 0.067), "c8b58a")
	_strap = Node3D.new()
	add_child(_strap)
	s.box(_strap, Vector3.ZERO, Vector3(0.069, 0.034, 1.0), "f7ecd0")
	for i: int in 4:
		var chip := Node3D.new()
		stool.add_child(chip)
		_chips.append(chip)
		s.box(chip, Vector3.ZERO, Vector3(0.11, 0.021, 0.048), "e9b467")


func _seated(run: WorldMapStaging.Run, stage: WorldMapStaging, man: Person) -> void:
	var lift := run.act == &"lift_arm"
	var t := run.elapsed
	var cut := SHAVE_AGAIN + 1.0 if lift else t
	var greeting := stage.shot_place() == SceneCue.PLAYER
	var greet := _turn(stage, run.id) if greeting else 0.0
	var resolve := _turn(stage, run.id) if lift else 0.0
	var effort := smoothstep(0.26, 1.04, t) - smoothstep(1.18, SINK, t) if lift else 0.0
	var strain := effort * (1.0 + 0.063 * sin(37.0 * t))
	var look_down := smoothstep(0.0, 0.41, t) - smoothstep(1.81, 2.45, t) if lift else 0.0
	if lift:
		greet = 1.0 - look_down
	var slice := smoothstep(SHAVE - 0.19, SHAVE + 0.15, cut) - smoothstep(SHAVE + 0.31, SHAVE + 0.88, cut)
	slice += smoothstep(SHAVE_AGAIN - 0.19, SHAVE_AGAIN + 0.15, cut)
	var rest := smoothstep(SHAVE_AGAIN + 0.28, SHAVE_AGAIN + 0.81, cut)
	var body := Pose.named(&"rest").copy()
	body.hip.y = -0.21
	body.foot_lead = Vector3(-0.26, 0, 0.29)
	body.foot_off = Vector3(0.23, 0, 0.27)
	body.lean = 0.20 + 0.17 * (slice - rest) - 0.13 * greet - 0.11 * effort
	body.side = -0.14 * strain
	body.lead = Vector3(0.53, -0.33 + 0.37 * strain, 0.69)
	body.lead_elbow = Vector3(-0.74, -0.75, 0.21)
	body.head = Vector2(0.41 - 0.41 * greet, 0.70 * greet - 0.53 * look_down)
	var grip := Vector3(0.55 + 0.13 * rest, 0.83 - 0.22 * slice, 0.32 + 0.094 * slice - 0.22 * rest)
	grip += Vector3(-0.08, 0.21, 0.14) * resolve
	pose.call(run.id, position, basis * stool.basis.z, body, "", transform * (stool.basis * grip), 1.0, &"off")
	knife.position = to_local(man.fist(1))
	knife.basis = stool.basis * Basis(UP, 0.41 + 1.26 * rest + 0.58 * resolve) * Basis(Vector3.BACK, 0.09 + 0.24 * rest - 0.83 * resolve)
	_sling(man)
	for i: int in _chips.size():
		var drop := clampf((cut - (SHAVE if i < 2 else SHAVE_AGAIN) - 0.035 * (i % 2)) / 0.44, 0.0, 1.0)
		var chip := _chips[i]
		chip.visible = drop > 0.0
		chip.position = Vector3(0.39 + (0.21 + 0.075 * i) * drop, 0.60 + 0.23 * drop - 0.80 * drop * drop, 0.43 + (0.18 + 0.25 * (i % 2)) * drop)
		chip.rotation = Vector3(PI * drop, i * 1.64, TAU * drop)
	focus = transform * Vector3(0.16 - 0.24 * look_down, 0.76 + 0.14 * look_down, 0.26)
	size = WorldVoxelView.MIN_SIZE
	if greeting:
		focus = transform * Vector3(0.89, 0.83, 0.43)
		size = 4.27


func _sling(man: Person) -> void:
	var wrist := to_local(man.fist(0))
	var elbow := to_local(man.elbows[0].global_transform * (Vector3.DOWN * Person.UPPER_ARM * man.grown()))
	var shoulder := to_local(man.arms[1].global_position) + stool.basis * Vector3(-0.16, 0.10, 0.16)
	sling.position = elbow.lerp(wrist, 0.44) + stool.basis * Vector3(0, -0.036, 0.048)
	sling.basis = Basis(Pose.along(wrist - elbow, stool.basis.z))
	var strap_end := sling.position + stool.basis * Vector3(0.06, 0.03, 0.10)
	_strap.position = shoulder.lerp(strap_end, 0.5)
	_strap.basis = Basis(Pose.along(strap_end - shoulder, stool.basis.x)).scaled_local(Vector3(1.0, 1.0, shoulder.distance_to(strap_end)))
