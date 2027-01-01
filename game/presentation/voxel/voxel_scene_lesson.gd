extends Node3D

## The correction and its echo read along the same line. The second pupil
## and the man on the steps join the picture only on their own pages.
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Pose := preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const GRIP: float = 1.19
const PRESS: float = 1.66
const REST: float = 0.83
const THRUST: float = 2.45
const UP := Vector3.UP
const PUPIL := Vector3(0.62, 0, 0.40)
const TEACHER := Vector3(-0.79, 0, -0.63)
const WALL := Vector3(4.53, 0.38, 0.29)
const STEPS := Vector3(-3.42, 0.12, -0.08)
const WITNESS := Vector3(-2.06, 0, 3.53)
const LINE := Vector3(-0.92, 0, 0.39)

var pose: Callable
var focus := Vector3.INF
var size: float = 0.0
var impact: float = 0.0
var blade: Node3D
var copy: Node3D
var shield: Node3D
var _belts: Array[Node3D] = []


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	var lesson := stage.lesson if live else null
	var pupil := _person(view, lesson.other_id) if lesson != null else null
	if pupil == null or _person(view, lesson.id) == null:
		if blade != null:
			_clear()
			if not view.staged and not view.placing():
				view.cut_to_anchor()
		return
	var first := blade == null
	if first:
		var zone := view.map.physical_zone(lesson.room)
		if zone == null:
			return
		# Step inside the two back walls of the yard on either fixed view.
		var bounds := zone.global_rect()
		var right := view.camera.basis.x.normalized()
		var back := right.cross(UP)
		var inward := Vector2(back.x, back.z).sign()
		var corner := bounds.get_center() - inward * bounds.size * 0.5
		var cell := inward * WorldNpcWalker.CELL
		while not view.map.static_nodes().walkable_tile(corner + cell * 0.5):
			corner += cell
			if not bounds.has_point(corner):
				return
		transform = Transform3D(Basis(right, UP, back), VoxelMapGeometry.point(corner, 0.02) + back * 4.45)
		blade = _bamboo(pupil)
		_veranda()
	var watcher := stage.watcher
	var youth := _person(view, stage.shield.id) if stage.shield != null else null
	var address := stage.shot_place() == SceneCue.PLAYER
	var turn := 1.0
	for run: WorldMapStaging.Run in stage.takes():
		if run.act == &"face":
			turn = smoothstep(0.0, 1.0, run.progress())
			address = run.action.place == SceneCue.PLAYER
	var called := watcher != null and not stage.takes().has(watcher)
	var answer := (1.0 if address else turn) if called else 0.0
	var reply := address and stage.shot_speaker() == lesson.id
	_guide(lesson, pupil, answer, turn if reply else 0.0, stage.shot_speaker() == lesson.other_id)
	if youth != null:
		_imitate(stage.shield, youth, answer)
		if not stage.takes().has(stage.shield):
			focus = transform * Vector3(1.13, 0.91, 0.23)
			size = 4.12
	if watcher != null:
		_watch(view, stage, watcher, called, (1.0 if reply else turn) if address else 0.0)
	if first:
		view.cut_to_anchor(focus)


func _person(view: WorldVoxelView, id: StringName) -> Person:
	var actor: Node3D = view.actors.get(id)
	if not is_instance_valid(actor) or actor.get_child_count() == 0:
		return null
	var person := actor.get_child(0) as Person
	return person if person != null and person.limp <= 0.0 and person.stone.is_empty() else null


func _clear() -> void:
	for belt: Node3D in _belts:
		if is_instance_valid(belt):
			belt.show()
	_belts.clear()
	for part: Node3D in get_children():
		part.hide()
		part.queue_free()
	blade = null
	copy = null
	shield = null


func _exit_tree() -> void:
	_clear()


func _bamboo(person: Person) -> Node3D:
	if person.hip_sword != null:
		person.hip_sword.hide()
		_belts.append(person.hip_sword)
	var sword := Node3D.new()
	add_child(sword)
	var s := Shapes.new()
	s.box(sword, Vector3.ZERO, Vector3(0.065, 0.065, 0.40), "68402a")
	s.box(sword, Vector3(0, 0, 0.16), Vector3(0.24, 0.10, 0.057), "987038")
	s.box(sword, Vector3(0, 0, 0.75), Vector3(0.098, 0.067, 1.15), "e2c364")
	s.box(sword, Vector3(0, 0.036, 0.75), Vector3(0.055, 0.019, 1.15), "ffe39d")
	for z: float in [-0.17, 0.28, 0.86, 1.27]:
		s.box(sword, Vector3(0, 0, z), Vector3(0.106, 0.114, 0.041), "996531")
	s.flush()
	return sword


func _guide(run: WorldMapStaging.Run, pupil: Person, turn: float, reply: float, asking: bool) -> void:
	var t := run.elapsed
	var step := smoothstep(0.29, 1.06, t) - smoothstep(2.39, 3.01, t)
	var hold := smoothstep(0.67, GRIP, t) - smoothstep(2.16, 2.58, t)
	var press := smoothstep(PRESS - 0.16, PRESS + 0.21, t)
	var boy := Pose.named(&"rest").copy()
	boy.foot_lead.z = 0.19
	boy.foot_off.z = -0.13
	boy.head = Vector2(0.16 * press + (0.22 if asking else 0.0), -0.43 * turn)
	boy.off = Vector3(0.16, -0.88, -0.32)
	var reach := Vector3(0.16, 1.01 - 0.10 * press, 0.28) + Vector3(0.16, -0.25, 0.04) * turn
	pose.call(run.other_id, transform * PUPIL, basis * LINE, boy, "", transform * reach, 1.0, &"hand")
	# Take the wrist from the posed hand. Keep following it throughout
	# the press, then let go before stepping back.
	blade.position = to_local(pupil.fist(0))
	blade.basis = Basis(UP, -0.93) * Basis(Vector3.RIGHT, -0.35 * (1.0 - press) + 0.40 * turn)
	var wrist := blade.position + Vector3(0.045, 0.067, -0.016)
	var guide := Pose.named(&"rest").copy()
	guide.lean = 0.33 * hold
	guide.hip.y = -0.065 * hold
	guide.head = Vector2(0.22 * step, -0.18 * hold)
	guide.foot_off += Vector3(0, 0.14 * sin(PI * step), 0.15 * step)
	guide.off_elbow = Vector3(0.88, -0.43, -0.12)
	var at := TEACHER.lerp(Vector3(-0.37, 0, -0.09), step)
	var face := at.direction_to(PUPIL).lerp(Vector3(0.41, 0, 0.91), step)
	face = face.lerp(TEACHER.direction_to(STEPS), turn)
	face = face.lerp(TEACHER.direction_to(WITNESS), reply)
	pose.call(run.id, transform * at, basis * face, guide, "", transform * wrist, hold, &"off")
	focus = transform * Vector3(0.31 - 0.28 * hold, 0.87 + 0.12 * hold, -0.04 + 0.28 * hold)
	size = 4.03 - 0.43 * step


func _round_shield() -> void:
	shield = Node3D.new()
	add_child(shield)
	var s := Shapes.new()
	for i: int in 4:
		var tilt := Vector3(0, 0, i * PI * 0.25)
		s.tilted_box(shield, Vector3.ZERO, Vector3(0.30, 0.73, 0.084), "b99560", tilt)
		s.tilted_box(shield, Vector3(0, 0, 0.044), Vector3(0.26, 0.63, 0.041), "424657", tilt)
	s.box(shield, Vector3(0, 0, 0.084), Vector3(0.17, 0.17, 0.085), "d5b177")
	s.flush()


func _imitate(run: WorldMapStaging.Run, youth: Person, turn: float) -> void:
	if copy == null:
		copy = _bamboo(youth)
		_round_shield()
	var t := run.elapsed
	var drop := smoothstep(0.25, REST, t)
	var bend := drop - smoothstep(REST + 0.14, 1.61, t)
	var round := smoothstep(1.01, 1.79, t)
	var draw := smoothstep(1.47, 2.13, t)
	var strike := smoothstep(THRUST - 0.13, THRUST + 0.16, t)
	var settle := smoothstep(2.64, 3.18, t)
	var at := Vector3(3.81, 0, 0.39) + Vector3(-0.46, 0, 0.45) * round + LINE * (0.58 * strike)
	var body := Pose.named(&"rest").copy()
	body.lean = 0.69 * bend + 0.22 * strike - 0.08 * settle
	body.hip.y = -0.27 * bend - 0.10 * strike
	body.head.x = 0.11 * bend + 0.17 * draw - 0.23 * strike
	body.foot_lead += Vector3(0, 0.13 * sin(PI * strike), 0.22 * strike)
	body.foot_off += Vector3(0, 0.11 * sin(PI * round), -0.27 * strike)
	body.off = body.off.lerp(Vector3(0.27, -0.26, -0.87), strike)
	body.lead = Vector3(-0.31, -0.84, 0.39).lerp(Vector3(0.47, -0.55, 0.26), draw)
	body.lead = body.lead.lerp(Vector3(0.28, -0.02, 0.95), strike - 0.13 * settle - 0.43 * turn)
	var face := Vector3(0.55, 0, 0.83).lerp(LINE, round)
	var hand := WALL + Vector3(-0.06, 0.045 + 0.46 * (1.0 - drop), 0.075)
	pose.call(run.id, transform * at, basis * face, body, "", transform * hand, 1.0 - round, &"off")
	shield.position = (to_local(youth.fist(1)) + Vector3(0.06, -0.045, -0.075)).lerp(WALL, drop)
	shield.basis = Basis(UP, -PI * 0.25) * Basis(Vector3.RIGHT, -0.25 * smoothstep(REST, 1.04, t))
	copy.position = to_local(youth.fist(0))
	copy.basis = Basis(UP, -0.52 - 0.41 * round) * Basis(Vector3.RIGHT, 0.23 - 0.23 * draw + 0.40 * turn)
	focus = transform * Vector3(3.82 - 0.77 * round - 0.74 * strike, 0.85 - 0.22 * bend, 0.51 + 0.42 * strike)
	size = 4.03 - 0.37 * strike + 0.32 * settle


func _veranda() -> void:
	var porch := Node3D.new()
	add_child(porch)
	porch.position = STEPS - UP * STEPS.y
	porch.rotation.y = PI * 0.25
	var s := Shapes.new()
	s.box(porch, Vector3.ZERO, Vector3(5.56, 0.24, 1.51), "765040")
	for i: int in 5:
		s.box(porch, Vector3(0, 0.12, -0.60 + i * 0.30), Vector3(5.56, 0.02, 0.28), "94604a")
	for side: float in [-1.0, 1.0]:
		var base := Vector3(2.32 * side, 0.12, 0.51)
		s.box(porch, base + UP * 0.12, Vector3(0.54, 0.24, 0.54), "766b62")
		s.box(porch, base + UP * 1.65, Vector3(0.32, 2.84, 0.32), "733526")
		s.box(porch, base + UP * 0.35, Vector3(0.37, 0.089, 0.37), "ba8348")
	s.box(porch, Vector3(0, 3.22, 0.51), Vector3(5.56, 0.23, 0.36), "55291e")
	s.flush()


func _watch(view: WorldVoxelView, stage: WorldMapStaging, run: WorldMapStaging.Run, called: bool, turn: float) -> void:
	var body := Pose.named(&"rest").copy()
	body.off = Vector3(-0.38, -0.74, -0.49)
	body.head = Vector2(0.13, 0.22 * (1.0 - turn))
	var face := Vector3(0.83, 0, 0.56).lerp(STEPS.direction_to(WITNESS), turn)
	pose.call(run.id, transform * STEPS, basis * face, body)
	if not called:
		var reveal := smoothstep(0.28, 1.83, run.elapsed)
		focus = focus.lerp(transform * STEPS + UP * 0.92, reveal)
		size = lerpf(size, 3.63, reveal)
		return
	var player := view.map.player_body.character_id
	var reply := stage.shot_speaker() == run.other_id
	var speaker := TEACHER if reply else STEPS
	pose.call(player, transform * WITNESS, basis * WITNESS.direction_to(speaker), Pose.named(&"rest"))
	if stage.shot_frame() == &"near":
		focus = transform * speaker + UP * 1.01
		size = 3.68
	elif stage.shot_place() == SceneCue.PLAYER:
		focus = transform * speaker.lerp(WITNESS, 0.48) + UP * 0.84
		size = 5.63
	else:
		focus = transform * STEPS.lerp(TEACHER, 0.5) + UP * 0.89
		size = 4.09
