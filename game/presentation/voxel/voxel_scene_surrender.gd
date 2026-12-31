extends Node3D

## The sword stays on the real table between pages. The two escorting soldiers
## belong only to the picture. The departures are still the map's leave cues.
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Pose := preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const UP := Vector3.UP
const LIFT: float = 0.23
const LAND: float = 0.64
const GRIP: float = 0.36
const MARCH: float = 0.52
const CROSS: float = 0.78

var pose: Callable
var focus := Vector3.INF
var size: float = 0.0
var impact: float = 0.0
var sword: Node3D
var cloak: Node3D
var guards: Array[Person] = []
var _run: WorldMapStaging.Run
var _belt: Node3D
var _rest: Transform3D
var _door: Vector3
var _verge: Vector3
var _home: Vector3


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	impact = 0.0
	var current: WorldMapStaging.Run = stage.sword if live else null
	if _run != null and current != _run:
		_clear()
	if current == null:
		return
	var actor: Node3D = view.actors.get(current.id)
	var general := _figure(actor)
	if _run == null:
		if general == null or general.hip_sword == null or not _prepare(view, current, actor.position):
			return
		_run = current
		_belt = general.hip_sword
		_sword()
		_belt.hide()
	sword.transform = _rest
	_make_way(view, current.progress())
	if stage.takes().has(current) and general != null:
		_lay(general, current.progress())
	var escort: WorldMapStaging.Run
	var leaving: WorldMapStaging.Run
	for run: WorldMapStaging.Run in stage.takes():
		if run.act == &"escort_out":
			escort = run
		elif run.act == &"cloak_out":
			leaving = run
	var adviser: Node3D = view.actors.get(escort.id) if escort != null else null
	var captive := _figure(adviser)
	if escort != null and captive != null and escort.progress() < 1.0:
		_escort(adviser.position, captive, escort)
	else:
		# The reader can stay on the line after the prisoner has left.
		if escort != null:
			focus = _home + UP * 1.12
			size = 4.18
		for guard: Person in guards:
			guard.queue_free()
			remove_child(guard)
		guards.clear()
	if leaving != null:
		_depart(general, leaving.progress(), view.camera.basis.y.normalized())


func _figure(actor: Node3D) -> Person:
	if not is_instance_valid(actor) or actor.get_child_count() == 0:
		return null
	var person := actor.get_child(0) as Person
	return person if person != null and person.limp <= 0.0 and person.stone.is_empty() else null


func _clear() -> void:
	if is_instance_valid(_belt):
		_belt.show()
	for part: Node in get_children():
		part.queue_free()
		remove_child(part)
	guards.clear()
	_run = null
	_belt = null
	sword = null
	cloak = null


func _exit_tree() -> void:
	_clear()


func _prepare(view: WorldVoxelView, run: WorldMapStaging.Run, at: Vector3) -> bool:
	var room := view.map.physical_zone(run.room)
	var via := view.map.physical_zone(StringName(SceneStage.part("escort_out")["via"]))
	var furniture := view.map.get_node_or_null("Furnishings")
	if room == null or via == null or furniture == null:
		return false
	# The passage is centred in the shared wall of the adjoining tents.
	var bounds := room.global_rect()
	_door = VoxelMapGeometry.point(via.global_rect().get_center().clamp(bounds.position, bounds.end), at.y)
	var inward := _door.direction_to(VoxelMapGeometry.point(bounds.get_center(), at.y))
	_verge = _door + inward * 0.94 + UP.cross(inward) * 3.25
	_home = at
	var nearest := 3.5
	for node: Node2D in furniture.get_children():
		if not bounds.has_point(node.global_position):
			continue
		var data := VoxelMapGeometry.furnishing(node)
		if data["kind"] != "table" or data.get("staged_off", false):
			continue
		var centre := VoxelMapGeometry.point(node.global_position, float(data.get("elevation", 0.0)))
		var distance := at.distance_to(centre)
		if distance >= nearest:
			continue
		nearest = distance
		# Leave the vessels in the middle clear. The boards end at 0.995
		# (VoxelFurniture.table). Turn the crossguard flat, hilt to his right.
		var depth := float(data["size"][1]) / VoxelMapGeometry.UNIT
		var face := Basis(UP, deg_to_rad(float(data.get("rotation", 0.0))))
		var flat := Basis(Vector3.BACK, PI * 0.5) * Basis(UP, PI * 0.5)
		_rest = Transform3D(face * flat, centre + face * Vector3(-0.17, 1.055, 0.22 - depth * 0.5))
	return nearest < 3.5


## On foot the player can arrive in the very doorway that the escort will use.
## Step out of the path during the opening shot. Keep the 2D arrival point.
func _make_way(view: WorldVoxelView, t: float) -> void:
	var player := view.map.player_body
	var here := VoxelMapGeometry.point(player.global_position, _door.y)
	if here.distance_to(_door) > 3.0:
		return
	var step := smoothstep(0.0, 0.46, t)
	var at := here.lerp(_verge, step)
	var speed := sin(PI * step)
	var body := _stride(TAU * here.distance_to(at) / 1.65, speed)
	var face := at.direction_to(_home).lerp(here.direction_to(_verge), 0.76 * speed)
	pose.call(player.character_id, at, face, body)


func _sword() -> void:
	sword = _belt.duplicate() as Node3D
	sword.name = "SheathedSword"
	add_child(sword)
	# Against silver tableware the pale scabbard reads by its dark leather
	# binding, brass fittings and the loose pair of cords below the pommel.
	var s := Shapes.new()
	s.box(sword, Vector3.ZERO, Vector3(0.094, 0.89, 0.099), "382730")
	s.box(sword, Vector3(0, 0.465, 0), Vector3(0.234, 0.052, 0.101), "dca753")
	for y: float in [-0.42, -0.32, 0.32, 0.41]:
		s.box(sword, UP * y, Vector3(0.108, 0.046, 0.112), "d8a14d")
	for side: float in [-1.0, 1.0]:
		s.tilted_box(sword, Vector3(0.085, 0.69 + side * 0.022, 0), Vector3(0.20, 0.043, 0.051), "9f2424", Vector3(0, 0, 0.49 + 0.2 * side))
	s.flush()


func _lay(person: Person, t: float) -> void:
	person.at_ease = false
	var touch := smoothstep(0.035, LIFT, t) - smoothstep(0.72, 0.88, t)
	var step := smoothstep(0.16, 0.49, t) - smoothstep(0.78, 1.0, t)
	var lift := smoothstep(LIFT, 0.45, t) - smoothstep(0.55, LAND, t)
	var put := smoothstep(0.31, 0.59, t)
	var at := _home.lerp(_rest.origin + Vector3(-0.02, _home.y - _rest.origin.y, -0.51), step)
	var body := Pose.named(&"rest").copy()
	body.turn = 0.16 * touch - 0.18 * lift
	body.lean = 0.24 * touch - 0.16 * lift
	body.head = Vector2(0.26 * touch, -0.24 * (1.0 - put))
	body.foot_lead += Vector3(0, 0.12, 0.22) * sin(PI * step)
	body.lead_elbow = Vector3(-0.94, -0.06, -0.63)
	body.off = body.off.lerp(Vector3(-0.47, -0.31, 0.69), lift)
	var grip := Vector3(0, 0.32, 0)
	var hand := (at + Vector3(-0.39, 0.9, 0.24)).lerp(_rest * grip, put) + UP * (0.36 * lift)
	pose.call(_run.id, at, Vector3.BACK, body, "", hand, touch, &"hand")
	if t < LAND:
		# Keep the binding visible even before the hand frees the sword.
		# The belt is still driven by the torso until the grip takes over.
		var belt := global_transform.affine_inverse() * _belt.global_transform
		var turn := smoothstep(LIFT, 0.52, t)
		sword.basis = belt.basis.slerp(_rest.basis, turn)
		var wrist := to_local(person.limb(&"hand")[1])
		var free := belt.origin.lerp(wrist - sword.basis * grip, smoothstep(LIFT, 0.31, t))
		sword.position = free.lerp(_rest.origin, smoothstep(0.58, LAND, t))
	impact = 0.38 * (smoothstep(LAND - 0.015, LAND, t) - smoothstep(LAND, LAND + 0.055, t))
	var close := smoothstep(0.19, 0.57, t) - smoothstep(0.78, 1.0, t)
	focus = (_home + UP * 1.12).lerp(_rest.origin + UP * (0.11 + 0.30 * lift), close)
	size = 3.86 - 1.30 * close - 0.21 * impact


func _stride(beat: float, speed: float) -> Pose:
	var body := Pose.named(&"rest").copy()
	var foot := sin(beat) * speed
	body.foot_lead = Vector3(-0.16, 0.15 * maxf(0.0, cos(beat)) * speed, 0.34 * foot)
	body.foot_off = Vector3(0.16, 0.15 * maxf(0.0, -cos(beat)) * speed, -0.34 * foot)
	body.turn = 0.12 * foot
	body.lean = 0.09 * speed
	body.hip.y = -0.05 * absf(foot)
	body.lead = Vector3(-0.14, -0.85, -0.44 * foot)
	body.off = Vector3(0.14, -0.85, 0.44 * foot)
	return body


func _soldiers() -> void:
	var card := PersonLooks.card(SceneStage.part("escort_out")["guard"]).duplicate()
	# Iron helmets and pauldrons over the garrison's uniform.
	card["headwear"] = "helmet"
	card["extras"] = ["armor"]
	card["headwear_color"] = "444653"
	card["armor_color"] = "383848"
	for i: int in 2:
		var soldier := Person.new()
		soldier.configure(card)
		add_child(soldier)
		soldier.set_detail(true)
		soldier.take_guard("")
		soldier._process(0.0)
		soldier.set_process(false)
		guards.append(soldier)


func _escort(start: Vector3, captive: Person, run: WorldMapStaging.Run) -> void:
	if guards.is_empty():
		_soldiers()
	var t := run.progress()
	var out := start.direction_to(_door)
	var across := UP.cross(out)
	# Swing wide of the witness standing before the desk. Let the soldiers
	# decelerate into the hold, then take the prisoner out on the same arc.
	var arrive := clampf(1.0 - t / GRIP, 0.0, 1.0)
	var go := clampf((t - MARCH) / (0.95 - MARCH), 0.0, 1.0)
	var distance := arrive * arrive + go * go
	var length := start.distance_to(_door)
	var centre := start.lerp(_door, distance) + across * (3.15 * sin(PI * distance))
	var grab := smoothstep(GRIP - 0.07, GRIP, t)
	var jerk := grab - smoothstep(GRIP, MARCH, t)
	var held := smoothstep(GRIP, MARCH, t)
	var speed := smoothstep(0.0, 0.29, go)
	var beat := distance * length * TAU / 1.96
	var prisoner := _stride(beat + 1.43, speed)
	prisoner.lean += 0.25 * held - 0.14 * jerk
	prisoner.head = Vector2(0.22 * held, 0.49 * jerk)
	prisoner.lead = prisoner.lead.lerp(Vector3(-0.21, -0.47, -0.62), grab)
	prisoner.off = prisoner.off.lerp(Vector3(0.21, -0.47, -0.62), grab)
	captive.at_ease = false
	var taken := start.lerp(centre, held) + out * (0.15 * jerk)
	pose.call(run.id, taken, out, prisoner)
	for i: int in guards.size():
		var side := -1.0 if i == 0 else 1.0
		var guard := guards[i]
		var turn := smoothstep(0.22, 0.43, t)
		var face := (-out).rotated(UP, side * PI * turn)
		guard.position = centre + across * side * (1.11 - 0.17 * grab) - out * (0.22 * held)
		guard.rotation.y = atan2(face.x, face.z)
		var body := _stride(beat + 0.21 * side, smoothstep(0.0, 0.24, arrive) + speed)
		body.lean += 0.17 * jerk
		guard.seize_pose(body)
		guard.aim = captive.arms[i].to_global(Vector3(0, -0.16, 0))
		guard.aim_with = &"off" if i == 0 else &"hand"
		guard.aim_share = grab
		guard.show_pose()
	var close := smoothstep(0.07, GRIP, t) - smoothstep(MARCH, 0.71, t)
	var back := smoothstep(0.73, 0.94, t)
	var group := start.lerp(centre, minf(1.0, 0.12 + go * 2.0)) + UP * 0.91
	focus = group.lerp(_home + UP * 1.12, back)
	size = 6.4 - 2.33 * close - 2.22 * back


func _cloak() -> void:
	cloak = Node3D.new()
	cloak.name = "Cloak"
	add_child(cloak)
	var s := Shapes.new()
	# Folds narrow at the nape, with a heavy fur collar and a bound hem.
	for i: int in 9:
		var u := (i - 4.0) / 4.0
		var fold := Node3D.new()
		cloak.add_child(fold)
		fold.position = Vector3(0.39 * u, 0, 0.052 * (i % 2) + 0.12 * u * u)
		var drop := 1.12 - 0.16 * u * u
		s.box(fold, Vector3(0, -0.5 * drop, 0), Vector3(0.21, drop, 0.094), "512532" if i % 2 else "782737")
		s.box(fold, Vector3(0, -drop, 0), Vector3(0.214, 0.052, 0.097), "ca9149")
		s.box(fold, Vector3(0, 0.018, 0.075), Vector3(0.155, 0.17, 0.24), "c7a980" if i % 2 else "e1c49b")
	s.flush()


func _depart(person: Person, t: float, screen_up: Vector3) -> void:
	if cloak == null:
		_cloak()
	var cast := smoothstep(0.02, 0.18, t)
	var flare := sin(PI * cast)
	var turn := smoothstep(0.17, 0.30, t)
	var speed := smoothstep(0.26, 0.36, t)
	var march := clampf((t - 0.30) / (CROSS - 0.30), 0.0, 1.15)
	var out := _home.direction_to(_door)
	var face := Vector3.BACK.slerp(out, turn)
	var at := _home.lerp(_door, march)
	var beat := march * _home.distance_to(_door) * TAU / 1.62
	cloak.visible = person != null and cast > 0.0 and t < 1.0
	if person != null:
		person.at_ease = false
		var body := _stride(beat, speed)
		var grip := smoothstep(0.0, 0.085, t) - smoothstep(0.19, 0.31, t)
		body.lead = body.lead.lerp(Vector3(-0.52 * flare, 0.64 * flare, 0.75 - 1.12 * flare), grip)
		body.off = body.off.lerp(Vector3(-0.26 + 0.91 * flare, 0.41 * flare, 0.71 - 1.15 * flare), grip)
		body.turn += 0.42 * flare
		body.head = Vector2(0.12 * grip, -0.41 * (cast - turn))
		pose.call(_run.id, at, face, body)
		var shoulders := person.arms[0].global_position.lerp(person.arms[1].global_position, 0.5)
		cloak.position = to_local(shoulders) - face * (0.31 + 0.04 * flare) + UP * (0.07 + 0.11 * flare)
		cloak.rotation.y = atan2(face.x, face.z) + 1.32 * (1.0 - cast)
		cloak.scale = Vector3.ONE * maxf(0.01, smoothstep(0.0, 0.34, cast))
		for i: int in cloak.get_child_count():
			var fold := cloak.get_child(i) as Node3D
			var u := (i - 4.0) / 4.0
			fold.rotation.z = u * (0.18 + 0.14 * flare)
			fold.rotation.x = 0.11 + 1.13 * flare + (0.41 + 0.095 * sin(beat - u)) * speed
	# Heading towards the lower letterbox bar in the reverse angle, keep
	# following to the threshold. Then hold the sword beneath the empty chair.
	var settle := smoothstep(CROSS - 0.01, CROSS + 0.05, t)
	var lag := 0.085 if out.dot(screen_up) < 0.0 else 0.26
	var follow := _home.lerp(at, 1.0 - lag * smoothstep(0.49, CROSS, t))
	var right := screen_up.cross(UP).normalized()
	var empty_seat := right * signf(_rest.basis.x.dot(right))
	focus = (follow + UP * 1.09).lerp(_rest.origin + screen_up * 0.82 + empty_seat * 1.42, settle)
	size = lerpf(4.12 + 1.9 * speed, 2.25, settle)
