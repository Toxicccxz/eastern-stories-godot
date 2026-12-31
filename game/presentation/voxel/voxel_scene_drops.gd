extends Node3D

## A startled hand lets go. The map owns the cue clock. This node keeps just the
## stage props, including the pieces left at the point of impact after a page turn.
const Person = preload("res://presentation/voxel/actors/voxel_person.gd")
const Pose = preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const UP := Vector3.UP
const HIT: float = 0.5

class Drop:
	extends Node3D
	var whole := Node3D.new()
	var pieces: Array[Node3D] = []
	var look: Dictionary
	var grip := Vector3.ZERO
	var released := Vector3.ZERO
	var ground: float
	var settled: bool = false

var pose: Callable
var focus := Vector3.INF
var prop := Vector3.INF
var size: float = 0.0
var _drops: Dictionary[WorldMapStaging.Run, Drop] = {}


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	prop = Vector3.INF
	size = 0.0
	if not live:
		for drop: Drop in _drops.values():
			drop.queue_free()
		_drops.clear()
		return
	for run: WorldMapStaging.Run in stage.takes():
		if run.act != &"fumble" or run.elapsed < 0.0:
			continue
		if run.action.look.is_empty():
			continue
		var actor: Node3D = view.actors.get(run.id)
		if not is_instance_valid(actor) or actor.get_child_count() == 0:
			continue
		var person := actor.get_child(0) as Person
		if person == null or person.limp > 0.0 or not person.stone.is_empty():
			continue
		if not _drops.has(run):
			var drop := _make(run.action.look)
			var right := view.camera.basis.x.normalized()
			drop.basis = Basis(right, UP, right.cross(UP))
			drop.ground = actor.position.y
			drop.released = actor.position + drop.basis * Vector3(0.43, 1.02, 0.42)
			_drops[run] = drop
			add_child(drop)
		_play(_drops[run], run, actor.position, person)
		prop = _drops[run].position
	# One press can end the action and show the next page before another frame.
	for run: WorldMapStaging.Run in _drops:
		if not _drops[run].settled and run.progress() >= 1.0:
			_fall(_drops[run], 1.0)


## Bend the grass at impact and just in front of the landing.
func bend_grass(contacts: PackedVector3Array, right: Vector3) -> void:
	if prop.is_finite() and prop.y < 0.50:
		var front: Vector3 = right.cross(UP)
		contacts.append(prop + front * 0.10)
		contacts.append(prop + front * 0.48)


func _play(drop: Drop, run: WorldMapStaging.Run, at: Vector3, person: Person) -> void:
	var t: float = run.progress()
	var release: float = drop.look["release"]
	var right: Vector3 = drop.basis.x
	var front: Vector3 = drop.basis.z
	var lift: float = smoothstep(0.0, release, t)
	var flinch: float = smoothstep(0.16, 0.31, t) - smoothstep(0.40, 0.74, t)
	var glance: float = smoothstep(0.36, 0.58, t) - smoothstep(0.74, 1.0, t)
	var body: Pose = Pose.named(&"rest").copy()
	body.lean = -0.18 * flinch + 0.14 * glance
	body.head = Vector2(-0.14 * flinch + 0.29 * glance, 0.21 * glance)
	body.off_elbow = Vector3(0.92, -0.68, -0.11)
	body.lead = Vector3(-0.33 * flinch, -0.95, 0.13)
	body.off = Vector3(0.72 * flinch, -1.0 + 0.77 * flinch, 0.58 * flinch)
	body.hip.y = -0.065 * glance
	# A drink is drawn toward the mouth before it slips. A tool is held out.
	var cup: bool = not drop.pieces.is_empty()
	var across: float = 0.12 - 0.19 * lift if cup else 0.38 + 0.09 * lift
	var hand := at + right * across + front * 0.46 + UP * (0.86 + (0.29 if cup else 0.15) * lift)
	# Leave the weapon hand free. Read the real wrist after the elbow has bent.
	var face := front + right * (-1.06 if cup else 0.54)
	pose.call(run.id, at, face, body, "", hand, 1.0 - smoothstep(release, 0.35, t), &"off")
	if t <= release:
		drop.released = to_local(person.limb(&"off")[1]) - drop.basis * drop.grip
	if not drop.settled:
		_fall(drop, t)
	focus = at + right * (-0.18 if cup else 0.26) + front * 0.26 + UP * (0.84 - 0.27 * glance)
	size = 4.16 - 0.49 * glance


## Keep the horizontal momentum, accelerate straight down, rebound twice with
## less energy each time. Skip straight to the resting pose on a page advance.
func _fall(drop: Drop, t: float) -> void:
	var release: float = drop.look["release"]
	var u: float = clampf((t - release) / (HIT - release), 0.0, 1.0)
	var floor_y: float = drop.ground + float(drop.look["height"])
	var slide: float = 1.0 - pow(1.0 - smoothstep(HIT, 0.93, t), 2.0)
	var bounce: float = _arc((t - HIT) / 0.20) + 0.24 * _arc((t - 0.70) / 0.10)
	var spill: bool = not drop.pieces.is_empty()
	if spill and t < HIT:
		floor_y += 0.15 * u
	var distance := 0.25 * u + (0.0 if spill else 0.27 * slide)
	drop.position = drop.released + drop.basis * Vector3(-0.49 * u if spill else distance, 0, distance * 0.71)
	drop.position.y = lerpf(drop.released.y, floor_y, u * u) + bounce * float(drop.look.get("bounce", 0.0))
	if spill:
		drop.whole.rotation = Vector3(0.14 + u * 0.32, 0.0, -u * 1.29)
		drop.whole.visible = t < HIT
		_scatter(drop, t)
	else:
		drop.whole.rotation = Vector3(0.0, u * 0.26 + slide * 0.51, -0.72 * (1.0 - u) + bounce * 0.22)
	drop.settled = t >= 1.0


static func _arc(t: float) -> float:
	return maxf(0.0, 4.0 * t * (1.0 - t))


func _scatter(drop: Drop, t: float) -> void:
	for i: int in drop.pieces.size():
		var piece := drop.pieces[i]
		piece.visible = t >= HIT
		if not piece.visible:
			continue
		var u: float = clampf((t - HIT) / (0.18 + (i % 4) * 0.042), 0.0, 1.0)
		var turn := i * 2.4
		var range_out := u * (0.16 + (i % 5) * 0.123)
		piece.position = Vector3(cos(turn), 0, sin(turn)) * range_out
		piece.position.y = _arc(u) * (0.09 + (i % 4) * 0.082)
		piece.rotation = Vector3(PI * u, turn, 0.1)


func _make(kind: StringName) -> Drop:
	var drop := Drop.new()
	drop.name = "Dropped_" + String(kind)
	drop.look = SceneStage.look_of("fumble", kind)
	drop.add_child(drop.whole)
	var shapes := Shapes.new()
	var body: String = drop.look["body"]
	var rim: String = drop.look["rim"]
	match kind:
		&"bowl":
			# A pale celadon bowl with a blue band and a dark pool of wine.
			drop.grip = -UP * 0.105
			_cup(shapes, drop.whole, Vector3.ZERO, 0.205, body, rim, drop.look["wine"])
			for i: int in 8:
				var shard := Node3D.new()
				shapes.shard(shard, Vector3.ZERO, Vector3(0.105 + (i % 3) * 0.035, 0.06, 0.105), body if i % 3 != 1 else rim, i)
				drop.pieces.append(shard)
				drop.add_child(shard)
		&"ladle":
			shapes.box(drop.whole, Vector3(-0.095, 0, 0), Vector3(0.68, 0.069, 0.078), body)
			shapes.box(drop.whole, Vector3(-0.38, 0, 0), Vector3(0.05, 0.085, 0.09), rim)
			_cup(shapes, drop.whole, Vector3(0.31, 0, 0), 0.14, rim, rim, "786058")
		&"pestle":
			shapes.box(drop.whole, Vector3(-0.07, 0, 0), Vector3(0.49, 0.097, 0.097), body)
			shapes.box(drop.whole, Vector3(-0.30, 0, 0), Vector3(0.08, 0.13, 0.13), rim)
			shapes.box(drop.whole, Vector3(0.205, 0, 0), Vector3(0.23, 0.18, 0.18), rim)
			shapes.box(drop.whole, Vector3(0.32, 0, 0), Vector3(0.077, 0.14, 0.14), body)
	if kind != &"bowl":
		drop.grip = Vector3(-0.13, 0, 0).rotated(Vector3.BACK, -0.72)
	shapes.flush()
	return drop


static func _cup(shapes: Shapes, node: Node3D, at: Vector3, radius: float, body: String, rim: String, inside: String) -> void:
	shapes.box(node, at - UP * radius * 0.32, Vector3(1.27, 0.44, 1.27) * radius, body)
	shapes.box(node, at + UP * radius * 0.09, Vector3(1.23, 0.4, 1.23) * radius, inside)
	for i: int in 8:
		var angle := i * TAU / 8
		var side := Vector3(sin(angle), 0, cos(angle))
		shapes.tilted_box(node, at + side * radius * 0.80, Vector3(0.69, 0.62, 0.22) * radius, body, Vector3(0.36, angle, 0))
		shapes.tilted_box(node, at + (side * 0.92 + UP * 0.36) * radius, Vector3(0.78, 0.13, 0.22) * radius, rim, Vector3(0, angle, 0))
