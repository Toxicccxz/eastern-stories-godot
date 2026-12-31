extends Node3D

## The hall's living dragons keep their own scales, horns and eyes. Guide their
## spines on the line's clock, leaving the six map bodies exactly where they are.
const Snake := preload("res://presentation/voxel/actors/voxel_snake.gd")
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Pose := preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const UP := Vector3.UP
const RISE: float = 0.10
const DIVE: float = 0.36
const HIT: float = 0.44
const SINK: float = 0.55
const LAND: float = 0.70

var pose: Callable
var focus := Vector3.INF
var size: float = 0.0
var impact: float = 0.0
var guards: Array[Person] = []
var crowns: Array[Node3D] = []
var rift: Node3D
var _run: WorldMapStaging.Run
var _watch: bool
var _dragons: Array[Snake] = []
var _phases: Dictionary[Snake, float] = {}
var _standing: Array[StringName] = []
var _chips: Array[Node3D] = []
var _right: Vector3
var _front: Vector3
var _centre: Vector3


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	impact = 0.0
	var current: WorldMapStaging.Run
	if live:
		for run: WorldMapStaging.Run in stage.takes():
			if run.act == &"dragon_sweep" and run.elapsed >= 0.0:
				current = run
				break
	var master: Node3D = view.actors.get(current.id) if current != null else null
	if not is_instance_valid(master):
		current = null
	if _run != null and (_run != current or _run.progress() >= 1.0):
		_clear()
	if current == null:
		return
	# Rest the lens on the speaker for as long as the player reads the line.
	var end := master.position + UP * 0.89
	var t := current.progress()
	if t >= 1.0:
		focus = end
		size = 5.6
		return
	if _run == null:
		_run = current
		_prepare(view, stage, SceneStage.look_of("dragon_sweep", current.action.look))
	for i: int in _dragons.size():
		_flight(i, t)
	for i: int in guards.size():
		_guard(view, i, t)
	if not _watch:
		_split(t)
	_shot(t, end)


func _prepare(view: WorldVoxelView, stage: WorldMapStaging, look: Dictionary) -> void:
	_right = view.camera.basis.x.normalized()
	_front = _right.cross(UP)
	_watch = bool(look["watch"])
	_centre = view.actors[view.map.player_body.character_id].position
	if not _watch:
		# The pillar on the far side leaves a clear foreground from either camera.
		var depth := INF
		var furnishings := view.map.get_node_or_null("Furnishings")
		var room := view.map.physical_zone(_run.room)
		if furnishings != null:
			for node: Node2D in furnishings.get_children():
				if room != null and not room.global_rect().has_point(node.global_position):
					continue
				if VoxelMapGeometry.furnishing(node)["kind"] != "ice_pillar":
					continue
				var at := VoxelMapGeometry.point(node.global_position, 0.02)
				if at.dot(_front) < depth:
					depth = at.dot(_front)
					_centre = at + _front * 3.95
		_make_ice()
	for id: StringName in view.actors:
		var actor := view.actors[id]
		if not actor.visible or stage.unseen(id) or actor.get_child_count() == 0:
			continue
		var figure := actor.get_child(0)
		var dragon := figure as Snake
		if dragon != null and dragon.dragon and not dragon.fallen and dragon.fight == null:
			_dragons.append(dragon)
			_phases[dragon] = dragon.clock
			dragon.set_process(false)
		elif _watch and figure is Person:
			# A party actually summoned for the next line may already be visible.
			# Borrow those figures first so nobody appears twice.
			var npc := view.map.find_resident_npc(id)
			if npc != null and String(npc.definition().definition_id) == look["taoist"]:
				_standing.append(id)
				guards.append(figure)
	_dragons.sort_custom(func(a: Snake, b: Snake) -> bool: return a.global_position.dot(_right) < b.global_position.dot(_right))
	if _watch:
		# Frame the party already at the water. The guards keep their feet
		# as the dragons look them over, ready for the next line's draw.
		var group := Rect2(Vector2.ZERO, Vector2.ZERO)
		for id: StringName in _standing:
			var offset := view.actors[id].position - _centre
			group = group.expand(Vector2(offset.dot(_right), offset.dot(_front)))
		_centre += _right * group.get_center().x + _front * group.get_center().y
	var card := PersonLooks.card(look["taoist"]).duplicate()
	# The watch keeps the guards' own crowns. Only a dive needs loose ones.
	if not _watch:
		card["headwear"] = "none"
	card["prop"] = "none"
	for i: int in int(look["count"]):
		if i >= guards.size():
			var person := Person.new()
			person.configure(card)
			add_child(person)
			person.set_detail(true)
			person.take_guard("" if _watch else "sword")
			person._process(0.0)
			person.set_process(false)
			guards.append(person)
		if _watch:
			continue
		var crown := Node3D.new()
		add_child(crown)
		VoxelItemLook.build(crown, VoxelItemLook.look(StringName(look["crown"])))
		crowns.append(crown)


func _clear() -> void:
	for dragon: Snake in _dragons:
		if is_instance_valid(dragon):
			dragon.guide_dragon(PackedVector3Array(), Vector3.BACK, 0.0)
			dragon.set_process(not dragon.fallen)
	for part: Node in get_children():
		part.queue_free()
		remove_child(part)
	_dragons.clear()
	_phases.clear()
	guards.clear()
	_standing.clear()
	crowns.clear()
	_chips.clear()
	rift = null
	_run = null


func _exit_tree() -> void:
	_clear()


## Two wings, three depths. Each fin passes through the bend a little after
## the one before it. The claws lead the tail down through the broken ice.
func _flight(i: int, t: float) -> void:
	var dragon := _dragons[i]
	if not is_instance_valid(dragon):
		return
	dragon.clock = _phases[dragon] + _run.elapsed
	var side := -1.0 if i * 2 < _dragons.size() else 1.0
	var rank := 2 - mini(i, _dragons.size() - i - 1)
	var out := _right * side
	var high := out * (2.88 + 1.72 * rank) + _front * (1.94 * rank - 0.95) + UP * (3.89 - 0.70 * rank)
	high += _front * (0.31 * sin(i * 2.43)) + UP * (0.23 * cos(i * 2.07))
	if _watch:
		# Keep the front pair inside the ice stairs, and the high pair's
		# whiskers just shy of the crowns on either edge of the party.
		high += out * (1.95 - 1.35 * rank)
	var aim := _front * (1.0 - rank * 0.45) - out * (0.61 + rank * 0.45)
	var rise := smoothstep(RISE, 0.31, t)
	var ease := smoothstep(0.58, 0.90, t) if _watch else smoothstep(0.79, 0.96, t)
	var line := PackedVector3Array()
	var face := aim - UP * (0.24 + 0.49 * smoothstep(0.26, 0.37, t))
	for j: int in Snake.Dragon.SPINE.size():
		var f := float(j) / (Snake.Dragon.SPINE.size() - 1)
		var beat := t - f * 0.104 - i * 0.002
		var arch := high + out * (1.85 * f + 0.74 * sin(f * TAU + 0.32 * sin(i * 2.18)))
		arch += _front * (3.25 * f - 0.52 * sin(PI * f))
		arch.y += 0.18 * sin(beat * 22.0 + rank) - (high.y - 0.52) * sin(f * 1.86)
		if _watch:
			var inspect := smoothstep(0.32, 0.49, beat) - smoothstep(0.53, 0.76, beat)
			arch += (-out * 0.56 - UP * 0.64) * inspect * (1.0 - f)
			if j == 0:
				face += _front * sin(inspect * PI) * 0.62
		else:
			var fall := smoothstep(DIVE, HIT, beat)
			var wrap := smoothstep(HIT, SINK, beat)
			var under := smoothstep(SINK - 0.04, SINK + 0.048, beat)
			var jaw := out * (1.15 + rank * 1.37 - 0.59 * wrap)
			jaw += _front * (rank * 0.74 - 1.08 + 1.65 * sin(wrap * PI))
			jaw += UP * (1.42 - rank * 0.17 + 0.63 * sin(wrap * PI) - 4.8 * under)
			# The shoulder sweeps round the flank even when the head stops.
			jaw += out * (4.35 * f + 0.39 * sin(f * PI)) - _front * sin(f * PI)
			jaw += UP * sin(f * PI) * (1.7 - rank * 0.89)
			arch = arch.lerp(jaw, fall)
			if j == 0:
				face = face.lerp(_front - out * (0.33 + rank * 0.45) - UP * (0.16 + 2.4 * wrap), fall)
		line.append(to_global(_centre + arch))
	dragon.guide_dragon(line, face, rise * (1.0 - ease))


func _guard(view: WorldVoxelView, i: int, t: float) -> void:
	var person := guards[i]
	if not is_instance_valid(person):
		return
	var side := signf(i - (guards.size() - 1) * 0.5)
	var slot := absf(i - (guards.size() - 1) * 0.5)
	var out := _right * side
	var at := _centre + out * (slot * 1.46)
	var face := _front - out * 0.42
	var body := Pose.named(&"rest").copy()
	var lift := smoothstep(0.19, 0.36, t)
	body.head = Vector2(-0.39 * lift, 0.46 * side * lift)
	if _watch:
		at += out * 0.55 - _front * (0.15 + slot * 0.78)
		if i < _standing.size():
			var actor := view.actors[_standing[i]]
			var turn := smoothstep(0.13, 0.33, t) - smoothstep(0.63, 0.87, t)
			var toward := (view.actors[view.map.player_body.character_id].position - actor.position).slide(UP).normalized()
			var glance := signf((actor.position - _centre).dot(_right))
			var yaw := lerp_angle(atan2(toward.x, toward.z), atan2(_front.x, _front.z) + glance, turn)
			body.head = Vector2(-0.31, 0.31 * glance) * turn
			pose.call(_standing[i], actor.position, Vector3(sin(yaw), 0, cos(yaw)), body)
		else:
			person.position = at
	else:
		# The men round the edges of the pillar, then lose their footing.
		var step := smoothstep(0.04 + slot * 0.024, 0.29, t)
		var caught := smoothstep(HIT + 0.003 * i, HIT + 0.052, t)
		var drop := smoothstep(0.49 + i * 0.009, 0.59 + i * 0.009, t)
		var spin := caught + drop
		at += out * ((1.02 - slot * 0.33) * (1.0 - step) - 0.33 * caught * slot)
		at += _front * (-4.38 * (1.0 - step) + 0.38 * sin(PI * slot) + 0.42 * sin(PI * caught))
		at.y += (1.03 - 0.39 * slot) * caught - 3.28 * drop
		face = face.rotated(UP, 1.79 * side * spin)
		var flinch := smoothstep(DIVE - 0.035 + i * 0.008, HIT, t)
		body.lean -= 0.24 * flinch
		body.off = body.off.lerp(Vector3(0.28, 0.67, 0.65), flinch)
		body.lead = body.lead.lerp(Vector3(-0.63, -0.16, 0.73), flinch)
		body = Pose.mix(body, Pose.named(&"hauled"), caught).copy()
		body.turn += 0.42 * spin
		body.lean -= 0.42 * caught
		body.side += 0.42 * side * caught
		var stride := sin(TAU * step * 2.35) * sin(PI * step)
		body.foot_lead += Vector3(0, maxf(0, stride) * 0.18, stride * 0.31)
		body.foot_off += Vector3(0, maxf(0, -stride) * 0.18, -stride * 0.31)
		person.position = at
		person.visible = drop < 1.0
	if i >= _standing.size():
		person.clock = i + _run.elapsed
		person.rotation.y = atan2(face.x, face.z)
		person.seize_pose(body)
		person.show_pose()
	if _watch:
		return
	var crown := crowns[i]
	crown.global_transform = person.neck.global_transform.translated_local(person.head_point(Vector3(0, 1.81, -0.05)))
	if t > HIT:
		var flight := clampf((t - HIT) / (LAND - HIT), 0.0, 1.0)
		var bounce := clampf((t - LAND) / (0.067 + 0.006 * i), 0.0, 1.0)
		var across := slot * 1.46 + flight * (0.51 - slot * 0.38) + bounce * 0.27
		var drift := 0.38 * sin(PI * slot) + flight * (1.6 + 0.31 * side) + bounce * 0.52
		var height := 1.79 - 1.64 * flight * flight + (4.1 + 0.78 * sin(i * 2.84)) * flight * (1.0 - flight)
		height += sin(PI * bounce) * (0.23 + i * 0.036)
		crown.position = _centre + out * across + _front * drift + UP * height + _right * (0.51 * flight)
		crown.rotation = Vector3(TAU * flight + sin(PI * bounce) * 0.86, side * (flight * (4.0 + i) + bounce), side * sin(flight * PI) * 1.45)


func _make_ice() -> void:
	# The glacier remains whole underneath. Two uneven lips of fresh ice,
	# each with a pale bevel and then a steep drop into the blue.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var colours: Array[Color] = [Color("041326"), Color("0b2e54"), Color("347ca3"), Color("c4fbff"), Color("7cbbd6")]
	for side: float in [-1.0, 1.0]:
		var prev := PackedVector3Array()
		for j: int in range(-16, 17):
			var taper := 1.0 - absf(j / 16.0)
			var middle := Vector3(j * 0.29, 0, 0.13 * sin(j * 1.65) + 0.09 * cos(j * 3.3))
			var lip := (0.50 + 0.66 * absf(sin(j * 1.76 + side))) * sqrt(taper)
			var rim := Vector3.BACK * side * lip
			var wall := 0.68 + 0.14 * cos(j * 3.65)
			var line := PackedVector3Array([middle, middle + rim * wall, middle + rim * 0.93, middle + rim, middle + rim * 1.09])
			if not prev.is_empty():
				for k: int in range(1, line.size()):
					for index: int in [0, 1, 2, 1, 3, 2]:
						var band := k - 1 + index % 2
						surface.set_color(colours[band].srgb_to_linear())
						surface.add_vertex(line[band] if index > 1 else prev[band])
			prev = line
	var edge := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	edge.material_override = mat
	edge.mesh = surface.commit()
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(edge)
	rift = edge
	rift.position = _centre
	var s := Shapes.new()
	for j: int in 54:
		var chip := Node3D.new()
		add_child(chip)
		_chips.append(chip)
		s.box(chip, Vector3.ZERO, Vector3(0.094, 0.18 + (j % 4) * 0.065, 0.084), "e0ffff:glow" if j % 3 == 0 else "87d9ee")
	s.flush()


func _split(t: float) -> void:
	var spread := smoothstep(HIT - 0.01, HIT + 0.033, t)
	var close := smoothstep(0.67, 0.87, t)
	rift.visible = spread > close
	rift.basis = Basis(_right, UP, _front).scaled_local(Vector3(maxf(0.001, spread), 1, maxf(0.001, smoothstep(HIT, SINK, t) - close)))
	for i: int in _chips.size():
		var chip := _chips[i]
		var u := (t - HIT - (i % 7) * 0.009) / (0.19 + 0.025 * (i % 4))
		chip.visible = u > 0.0 and u < 1.0
		if chip.visible:
			chip.position = _centre + _right * (sin(7.3 * i) * (2.1 + u * 2.7))
			chip.position += _front * (cos(7.3 * i) * (0.36 + u * 2.25))
			chip.position.y += u * (1.0 - u) * (4.4 + (i % 8) * 1.34)
			chip.rotation = Vector3(i + u * 8, i, u * 17)
			chip.scale = Vector3.ONE * (1.0 - u * u)


func _shot(t: float, end: Vector3) -> void:
	var wide := smoothstep(0.0, 0.20, t)
	var back := smoothstep(0.81, 0.98, t)
	var near := smoothstep(0.32, 0.54, t)
	focus = _centre + UP * (1.53 - 0.22 * near)
	size = 12.8 - wide * 1.94 - near * (1.44 if _watch else 3.46)
	if not _watch:
		impact = smoothstep(HIT - 0.024, HIT, t) - smoothstep(HIT + 0.019, HIT + 0.075, t)
		var low := smoothstep(0.51, 0.68, t)
		focus += _right * (0.082 * impact * sin(t * 293.0))
		focus += (_right * 0.51 + _front * 2.21 - UP * 0.86) * low
		size -= 1.32 * impact + 3.14 * low
	focus = focus.lerp(end, back)
	size = lerpf(size, 5.6, back)
