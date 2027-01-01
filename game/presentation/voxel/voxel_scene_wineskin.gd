extends Node3D

## Two men with the same face. The one in the road stays seated. The
## newcomer stops short and holds the knotted skin until the player decides.
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Pose := preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const FOOT: float = 0.58
const FREE: float = 2.08
const UP := Vector3.UP
const SEAT := Vector3(1.06, 0, 0.11)
const STOP := Vector3(-1.03, 0, -0.19)
const WITNESS := Vector3(0.32, 0, 3.51)
const ROAD := Vector3(0.92, 0, 0.39)

var pose: Callable
var focus := Vector3.INF
var size: float = 0.0
var impact: float = 0.0
var pouch: Node3D
var _survey: WorldMapStaging.Run
var _belts: Array[Node3D] = []
var _occlusion: VoxelOcclusion
var _show: Dictionary


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	var survey := stage.survey if live else null
	var elder := _person(view, survey.id) if survey != null else null
	var keeper := _person(view, survey.other_id) if survey != null else null
	if _survey != null and (survey != _survey or elder == null or keeper == null):
		_clear()
		if not view.staged and not view.placing():
			view.cut_to_anchor()
	if elder == null or keeper == null:
		return
	var first := _survey == null
	var player := view.map.player_body.character_id
	if first:
		var zone := view.map.physical_zone(survey.room)
		if zone == null or not view.actors.has(player):
			return
		_survey = survey
		var right := view.camera.basis.x.normalized()
		var centre := VoxelMapGeometry.point(zone.global_rect().get_center(), 0.02)
		transform = Transform3D(Basis(right, UP, right.cross(UP)), centre)
		var cast: Array[Node3D] = [view.actors[survey.id], view.actors[survey.other_id], view.actors[player]]
		_occlusion = view.occlusion
		_occlusion.hold_show(global_transform, Rect2(-2.7, -0.98, 4.44, 1.86), 0.12, 1.85, cast)
		_occlusion.lend_figure(view.geometry.ambience)
		_occlusion.lend(9.0)
		_show = _occlusion.show
		for man: Person in [elder, keeper]:
			if man.hip_gourd != null and man.hip_gourd.visible:
				man.hip_gourd.hide()
				_belts.append(man.hip_gourd)
		_make_skin()
	var t := stage.wineskin.elapsed if stage.wineskin != null else 0.0
	var address := 1.0 if stage.shot_place() == SceneCue.PLAYER or stage.shot_frame() == &"wide" else 0.0
	var bow := 0.0
	for run: WorldMapStaging.Run in stage.takes():
		if run.act == &"bow" and run.id == survey.other_id:
			bow = smoothstep(0.02, 0.37, run.progress()) - smoothstep(0.62, 1.0, run.progress())
		elif run.act == &"face" and run.action.place == SceneCue.PLAYER:
			address = smoothstep(0.0, 1.0, run.progress())
	_sit(t, address)
	_present(keeper, t, bow, address)
	pose.call(player, transform * WITNESS, basis * (SEAT - WITNESS), Pose.named(&"rest"))
	_frame(stage, t, bow, address)
	if first:
		view.cut_to_anchor(focus)


func _person(view: WorldVoxelView, id: StringName) -> Person:
	var actor: Node3D = view.actors.get(id)
	if not is_instance_valid(actor) or actor.get_child_count() == 0:
		return null
	var person := actor.get_child(0) as Person
	return person if person != null and person.limp <= 0.0 and person.stone.is_empty() else null


func _clear() -> void:
	if _occlusion != null and is_same(_occlusion.show, _show):
		_occlusion.clear_show()
	_occlusion = null
	_survey = null
	for belt: Node3D in _belts:
		if is_instance_valid(belt):
			belt.show()
	_belts.clear()
	if is_instance_valid(pouch):
		pouch.hide()
		pouch.queue_free()
	pouch = null


func _exit_tree() -> void:
	_clear()


func _sit(t: float, address: float) -> void:
	var time := _survey.elapsed
	var glance := smoothstep(0.16, 0.82, time) - smoothstep(1.22, 2.52, time)
	var hear := smoothstep(FOOT, 1.17, t)
	var body := Pose.named(&"rest").copy()
	body.hip.y = -0.41
	body.foot_lead = Vector3(0.03, 0.065, 0.31)
	body.foot_off = Vector3(-0.04, 0.0, 0.22)
	body.lead = Vector3(0.45, -0.73, 0.47)
	body.off = Vector3(-0.47, -0.71, 0.5)
	body.lean = 0.08 - 0.14 * hear
	body.turn = 0.27 * glance
	body.head = Vector2(-0.12 - 0.23 * hear + 0.19 * smoothstep(2.35, 3.27, t),
			0.84 * glance + 0.29 - 0.56 * hear + 0.22 * address)
	var face := Vector3(-0.62, 0, 0.79).lerp(Vector3(-0.91, 0, 0.43), hear)
	pose.call(_survey.id, transform * SEAT, basis * face.lerp(SEAT.direction_to(WITNESS), address), body)


func _present(man: Person, t: float, bow: float, address: float) -> void:
	var stride := smoothstep(0.0, FOOT + 0.19, t)
	var right := smoothstep(0.23, FOOT, t)
	var left := smoothstep(0.0, 0.27, t)
	var settle := smoothstep(FOOT, 0.85, t)
	var stop := smoothstep(FOOT - 0.06, FOOT + 0.09, t) - smoothstep(FOOT + 0.09, 1.03, t)
	var reach := smoothstep(1.37, 1.92, t)
	var free := smoothstep(FREE, 2.87, t)
	var catch_up := smoothstep(2.38, 3.1, t)
	var lift := smoothstep(3.14, 3.94, t)
	var at := STOP - ROAD * (1.17 * (1.0 - stride))
	var body := Pose.named(&"rest").copy()
	body.foot_lead += Vector3(0, 0.17 * sin(PI * right), 0.06 + 1.27 * right - 1.17 * stride)
	body.foot_off += Vector3(0, 0.14 * sin(PI * left) + 0.08 * sin(PI * settle),
			-0.13 + 0.79 * left + 0.37 * settle - 1.17 * stride)
	body.hip.y = -0.07 * stop - 0.04 * bow
	body.lean = 0.13 * (1.0 - stride) + 0.18 * stop + 0.13 * (reach - free) + 0.47 * bow
	body.turn = -0.23 * (reach - free)
	body.head = Vector2(0.22 + 0.38 * (reach - lift) + 0.2 * bow, -0.19 * (reach - free) + 0.41 * address)
	body.lead = Vector3(-0.25, -0.84, 0.46 * sin(2.0 * PI * right))
	body.lead = body.lead.lerp(Vector3(0.01, -0.74, 0.49), reach)
	var cradle := Vector3(0.41, -0.38 + 0.43 * lift, 0.81)
	body.lead = body.lead.lerp(cradle, free)
	body.off = body.off.lerp(cradle * Vector3(-1, 1, 1), catch_up)
	body.lead_elbow = Vector3(-0.85, -0.69, -0.21)
	body.off_elbow = Vector3(0.85, -0.69, -0.21)
	var face := ROAD.lerp(STOP.direction_to(WITNESS), 0.38 * address)
	pose.call(_survey.other_id, transform * at, basis * face, body)
	# The belt holds it until the cord comes free, then its weight hangs
	# from the right fist until the second palm catches the bottom.
	var hip := to_local(man.torso.to_global(Vector3(-0.34, 0.61, 0.20)))
	var hand := to_local(man.fist(0))
	var palms := hand.lerp(to_local(man.fist(1)), 0.5)
	var hang := hand - UP * 0.15
	pouch.position = hip.lerp(hang, smoothstep(FREE, FREE + 0.14, t)).lerp(palms + UP * 0.076, catch_up)
	pouch.rotation = Vector3(0.16 * bow, 0.33 * free, -0.13 + 0.39 * sin(PI * free) + 0.16 * catch_up)


func _frame(stage: WorldMapStaging, t: float, bow: float, address: float) -> void:
	var near := stage.shot_frame() == &"near"
	var seated := stage.shot_speaker() == _survey.id
	var at := Vector3(0.0, 0.88, 0.0)
	size = 4.36
	if stage.wineskin == null:
		at = SEAT + Vector3(0.29, 0.72, 0)
		size = 3.73
	elif stage.takes().has(stage.wineskin):
		var close := smoothstep(1.29, 2.21, t) - smoothstep(3.4, 4.12, t)
		at = at.lerp(pouch.position + UP * 0.14, close)
		size = 4.36 - 0.76 * close
	elif address > 0.0:
		at = at.lerp(Vector3(0.13, 0.91, 1.47), address)
		size = 4.36 + 1.17 * address
	elif near:
		at = SEAT + Vector3(-0.16, 0.77, 0) if seated else STOP + Vector3(0.21, 1.0, 0)
		size = 3.71
	else:
		at -= Vector3(0.21, 0.11, 0) * bow
		size -= 0.48 * bow
	focus = transform * at


func _make_skin() -> void:
	pouch = Node3D.new()
	pouch.name = "Wineskin"
	add_child(pouch)
	var s := Shapes.new()
	s.box(pouch, Vector3.ZERO, Vector3(0.294, 0.253, 0.2), "753319")
	s.box(pouch, Vector3.ZERO, Vector3(0.211, 0.307, 0.239), "a4572c")
	s.box(pouch, UP * 0.167, Vector3(0.134, 0.107, 0.134), "593322")
	s.box(pouch, UP * 0.192, Vector3(0.16, 0.044, 0.16), "efb363")
	s.box(pouch, UP * 0.24, Vector3(0.097, 0.062, 0.097), "ac2b1a")
	# Twenty-three ties on three loops, carried with the skin.
	for i: int in 23:
		var row := floori(i / 8.0)
		var x := (i % 8 - (3.0 if row == 2 else 3.5)) * 0.039
		var at := Vector3(x, 0.06 - 0.088 * row + 2.8 * x * x, 0.126 - 0.93 * x * x)
		var tilt := Vector3(0.0, 1.7 * x, 4.2 * x)
		s.tilted_box(pouch, at, Vector3(0.056, 0.014, 0.015), "bf7736", tilt)
		s.tilted_box(pouch, at, Vector3(0.024, 0.042, 0.029), "f8ce7d", tilt)
	s.flush()
