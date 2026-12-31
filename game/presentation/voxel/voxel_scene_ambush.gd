extends Node3D

## At a street confrontation the witness and the leader face one another until
## the order. The three drawn blades converge on the player between them.
const Person = preload("res://presentation/voxel/actors/voxel_person.gd")
const Pose = preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const UP := Vector3.UP
const GRIP: float = 1.4
const DRAW: float = 0.36
const STAGGER: float = 0.12
const PLANT: float = 1.92

var pose: Callable
var focus := Vector3.INF
var size: float = 0.0
var impact: float = 0.0
var _occlusion: VoxelOcclusion
var _show: Dictionary
var _cast: Array[Node3D] = []
var _street: Transform3D
var _last: WorldMapStaging.Run
var _ring: Array[WorldMapStaging.Run] = []
var _ground: Vector2


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	impact = 0.0
	var held := stage.hilt if live else null
	# The gang's alert outlasts the last page. Keep the ring until the fight
	# takes it, but let the player break away as soon as they move.
	if not live and _last != null and not view.staged and not view.placing() and stage.fight_nears() and view.map.player_body.global_position == _ground:
		held = _last
	if held == null or not view.actors.has(held.id) or not view.actors.has(held.other_id) or not view.actors.has(view.map.player_body.character_id):
		if _occlusion != null:
			_release()
		return
	var player := view.map.player_body.character_id
	var cast: Array[Node3D] = [view.actors[held.id], view.actors[held.other_id], view.actors[player]]
	var order := -1.0
	if live:
		_ring.clear()
		for run: WorldMapStaging.Run in stage.takes():
			if run.act == &"surround" and run.other_id == player:
				_ring.append(run)
			elif run.act == &"draw" and run.id == held.other_id:
				order = run.progress()
		_last = held if not _ring.is_empty() else null
		_ground = view.map.player_body.global_position
	var attack := _ring[0].elapsed if not _ring.is_empty() else -1.0
	for run: WorldMapStaging.Run in _ring:
		if view.actors.has(run.id):
			cast.append(view.actors[run.id])
	var right := view.camera.basis.x.normalized()
	var front := right.cross(UP)
	var zone := view.map.physical_zone(held.room)
	var centre := zone.global_rect().get_center() if zone != null else view.map.player_body.global_position
	_clear_way(view, Transform3D(Basis(right, UP, front), VoxelMapGeometry.point(centre, 0.02)), cast)
	var witness := _street * Vector3(2.14, 0, -1.45)
	var leader := _street * Vector3(-2.27, 0, -1.34)
	var brace := smoothstep(0.37, 0.87, attack)
	var target := _street * Vector3(0.1, 0, 0.52 + 0.29 * brace)
	_grip(held, view.actors[held.id], witness, -right + front * (0.46 + 0.53 * brace))
	var face := right + front * 0.33
	if order >= 0.0 or attack >= 0.0:
		face = face.lerp((target - leader).normalized(), smoothstep(0.0, 0.7, order) if attack < 0.0 else 1.0)
		var draw := order - 0.4 if attack < 0.0 else 1.0
		pose.call(held.other_id, leader, face, _blade(draw), stage.weapon_of(held.other_id) if draw >= 0.0 else "")
	else:
		pose.call(held.other_id, leader, face, Pose.named(&"rest"))
	_player(player, target, leader, brace, attack)
	if attack >= 0.0:
		for run: WorldMapStaging.Run in _ring:
			_close_in(run, stage, target)
		var press := smoothstep(0.87, PLANT, attack)
		impact = smoothstep(PLANT - 0.09, PLANT, attack) - smoothstep(PLANT, PLANT + 0.28, attack)
		focus = _street * Vector3(0, 0.96, -0.64 + 0.49 * press) - UP * (0.067 * impact)
		size = 6.43 - 1.05 * press - 0.16 * impact
	elif order >= 0.0:
		focus = leader + UP + right * 0.46
		size = 4.1 - 0.44 * order
	elif stage.takes().has(held):
		var push := smoothstep(0.0, GRIP, held.elapsed)
		focus = witness + UP * 1.03 - right * 0.34
		size = 4.54 - 0.94 * push
	else:
		focus = witness.lerp(leader, 0.44) + UP * 0.93 + front * 0.68
		size = 4.56


## Use the street's centre on either camera side. Keep the eaves, flags and
## other passers-by out of the sight lines, including the ends of the blades.
func _clear_way(view: WorldVoxelView, street: Transform3D, cast: Array[Node3D]) -> void:
	if _cast == cast and _street.is_equal_approx(street):
		return
	_street = street
	_cast = cast
	_occlusion = view.occlusion
	_occlusion.hold_show(global_transform * street, Rect2(-4.3, -3.25, 8.6, 5.4), 0.3, 2.2, cast)
	# A bird well outside the frame when the shot opens can cross a face
	# before the order. Give moving silhouettes the same cutaway as the roofs.
	_occlusion.lend_figure(view.geometry.ambience)
	_occlusion.lend(12.0)
	_show = _occlusion.show


func _release() -> void:
	# A battle may already have taken over the same lens.
	if _occlusion != null and is_same(_occlusion.show, _show):
		_occlusion.clear_show()
	_occlusion = null
	_cast.clear()
	_ring.clear()
	_last = null


func _exit_tree() -> void:
	_release()


## The left palm comes up, settles over the hilt and stays. Only the eyes
## lift again after the pause. The sword never leaves the belt.
func _grip(held: WorldMapStaging.Run, actor: Node3D, at: Vector3, face: Vector3) -> void:
	var t := held.elapsed
	var halt := smoothstep(0.05, 0.51, t)
	var reach := smoothstep(0.27, GRIP, t)
	var glance := smoothstep(0.08, 0.72, t) - smoothstep(GRIP + 0.46, GRIP + 0.93, t)
	var body := Pose.named(&"rest").copy()
	body.foot_lead.z = 0.15 * halt
	body.foot_off.z = -0.15 * halt
	body.hip.y = -0.038 * halt
	body.turn = -0.2 * reach
	body.lean = 0.02 + 0.07 * glance
	body.head = Vector2(0.26 * glance, 0.14 * glance - 0.16 * reach)
	var person := actor.get_child(0) as Person if actor.get_child_count() > 0 else null
	if person != null and person.hilt.is_finite():
		var turn := Basis.from_euler(Vector3(body.lean, body.turn, body.side))
		var to := turn * (person.hilt - person.arms[1].position)
		body.off = body.off.slerp(to / (Person.ARM * person.grown()), reach)
	body.off += Vector3(0.29, 0.48, 0.1) * sin(PI * reach)
	body.off_elbow = Vector3(1, -0.36, -0.42)
	body.lead = Vector3(-0.12, -0.96, -0.15 * reach)
	pose.call(held.id, at, face, body)


func _player(id: StringName, at: Vector3, leader: Vector3, brace: float, attack: float) -> void:
	var body := Pose.mix(Pose.named(&"rest"), Pose.named(&"guard"), brace).copy()
	var recoil := sin(PI * brace)
	body.lean -= 0.17 * recoil
	body.foot_lead.y += 0.16 * recoil
	body.head.y = 0.57 * (smoothstep(0.43, 0.82, attack) - smoothstep(1.07, 1.46, attack))
	var face := _street.basis * Vector3(-0.3, 0, -1.0)
	pose.call(id, at, (leader - at).normalized().lerp(face, brace), body)


## The wings round the player. The last man comes straight through the gap
## between the two speakers, planting his lead foot at the end of the rush.
func _close_in(run: WorldMapStaging.Run, stage: WorldMapStaging, target: Vector3) -> void:
	var side := -1.0 if run.index == 0 else 1.0
	var middle := run.index == 2
	var start := Vector3(-0.47, 0, -3.12) if middle else Vector3(side * 3.54, 0, -0.12)
	var end := Vector3(-0.58, 0, -1.21) if middle else Vector3(side * 1.98, 0, 1.48)
	var time := run.elapsed - STAGGER * run.index
	var enter := 0.0 if middle else 1.0 - smoothstep(-0.12, DRAW + 0.11, time)
	var gather := sin(PI * enter)
	var step := clampf((time - 0.57) / (PLANT - 0.57 - STAGGER * 2.0), 0.0, 1.0)
	var move := smoothstep(0.0, 1.0, step)
	var at := start.lerp(end, move) + Vector3(side * 0.69, 0, -0.44) * enter
	if not middle:
		at += Vector3(side * 0.32, 0, 0.4) * sin(PI * move)
	var speed := smoothstep(0.0, 0.25, step) - smoothstep(0.78, 1.0, step)
	var stride := move * 2.0 * TAU
	var swing := speed * sin(stride)
	var body := _blade(time - DRAW)
	body.hip.y -= 0.035 * speed
	body.lean += 0.21 * speed + 0.09 * gather
	body.foot_lead = body.foot_lead.lerp(Vector3(-0.17, 0.18 * maxf(0, cos(stride)), 0.31 * sin(stride)), speed)
	body.foot_off = body.foot_off.lerp(Vector3(0.17, 0.18 * maxf(0, -cos(stride)), -0.31 * sin(stride)), speed)
	body.foot_lead.z += 0.38 * gather
	body.foot_off.y += 0.15 * gather
	body.off.z += 0.49 * swing
	body.turn += 0.16 * swing
	var point := _street * at + UP * 0.084 * absf(swing)
	pose.call(run.id, point, target - point, body, stage.weapon_of(run.id) if time >= DRAW else "")


func _blade(t: float) -> Pose:
	var pull := smoothstep(-0.14, 0.25, t)
	var out := smoothstep(0.2, 0.48, t)
	var body := Pose.named(&"guard_blade").copy()
	body.lead = Vector3(0.67, -0.68, 0.45).lerp(Vector3(-0.29, 0.22, 0.88), pull)
	body.off = Vector3(-0.2, -0.76, 0.42).lerp(Vector3(0.41, -0.46, -0.65), pull)
	body.blade = Pose.along(Vector3(0.28, -0.9, 0.42), Vector3.RIGHT).slerp(Pose.along(Vector3(-0.42, 0.94, 0.26), Vector3.RIGHT), pull)
	body.turn = 0.43 - 0.87 * pull
	body.lean = 0.16 - 0.14 * pull
	var threat := Pose.named(&"guard_blade").copy()
	threat.lead = Vector3(0.2, -0.31, 0.84)
	threat.blade = Pose.along(Vector3(0.18, 0.26, 1.0), Vector3.RIGHT)
	return Pose.mix(body, threat, out)
