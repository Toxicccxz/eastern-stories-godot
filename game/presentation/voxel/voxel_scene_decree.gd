extends Node3D

## The opening square seen again. The guard borrows the prologue's markers and
## uniform, never its living NPCs. Every page knows the state of the silk even
## when the player pressed through the previous page before it was drawn.
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Pose := preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const UP := Vector3.UP
const HEEL: float = 0.32
const OPEN: float = 0.25
const TURN: float = 0.61
const CLOSE: float = 0.41

var pose: Callable
var focus := Vector3.INF
var size := 0.0
var guards: Array[Person] = []
var silk: Node3D
var name_ink: Label3D
var _ink: Node3D
var _rollers: Array[Node3D] = []
var _reader: Person
var _watching := false
var _rank_ready := false
var _face: Vector3
var _occlusion: VoxelOcclusion
var _show: Dictionary


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	var run: WorldMapStaging.Run
	if live:
		for take: WorldMapStaging.Run in stage.takes():
			if take.act in [&"muster_guard", &"unroll_decree", &"read_decree", &"pause_decree", &"close_decree"]:
				run = take
				break
	var actor: Node3D = view.actors.get(run.id) if run != null else null
	var reader := actor.get_child(0) as Person if is_instance_valid(actor) and actor.get_child_count() > 0 else null
	if reader == null or reader.limp > 0.0 or not reader.stone.is_empty() or reader.elbows.size() < 2:
		if silk != null:
			_clear()
			if not view.staged and not view.placing():
				view.cut_to_anchor()
		return
	var first := _reader != reader
	if first:
		_clear()
		_reader = reader
		_rank(view, run.room)
		_scroll()
		_face = Vector3(signf(view.camera.basis.z.x) * 0.34, 0.0, 1.0).normalized()
		# Birds circling the square can otherwise pass between the lens
		# and the name. Mask the strip from the roll to the listener.
		_occlusion = view.occlusion
		var cast: Array[Node3D] = [actor, view.actors[view.map.player_body.character_id]]
		_occlusion.hold_show(actor.global_transform, Rect2(-0.94, -0.36, 1.88, 5.70), 0.19, 1.93, cast)
		_occlusion.lend_figure(view.geometry.ambience)
		_show = _occlusion.show
	var p := run.progress()
	var opening := run.act == &"muster_guard"
	var closing := run.act == &"close_decree"
	var pause := run.act == &"pause_decree"
	var watching := pause and p >= TURN
	var visitor := actor.position + Vector3.BACK * 4.9
	var listener := Pose.named(&"rest").copy()
	var turn := 0.0
	if watching:
		turn = -signf(_face.x) * 0.58 * smoothstep(TURN, 0.85, p)
		listener.head.y = 0.71 * turn
		listener.head.x = 0.32 * smoothstep(TURN + 0.04, 0.94, p)
		listener.lean = 0.08 * listener.head.x
	pose.call(view.map.player_body.character_id, visitor, Vector3.FORWARD.rotated(UP, turn), listener)
	_attention(p if opening else 1.0)
	_read(run, actor.position)
	focus = actor.position + UP * 1.09
	size = 4.20
	if opening:
		_wide(view, visitor)
		size += 1.3 * (1.0 - smoothstep(0.0, 0.88, p))
	elif watching:
		focus = visitor + UP * 1.07
		size = 3.69
	elif pause:
		focus = silk.position.lerp(focus, 0.12)
		size = lerpf(4.20, WorldVoxelView.MIN_SIZE, smoothstep(0.0, 0.23, p))
	elif closing:
		var back := smoothstep(CLOSE, 0.96, p)
		focus = focus.lerp(visitor + UP, back * 0.56)
		size += 4.47 * back
	elif run.act == &"unroll_decree":
		size += 1.66 * (1.0 - smoothstep(0.0, 0.72, p))
	if first or watching != _watching:
		view.cut_to_anchor(focus)
	_watching = watching


func _clear() -> void:
	if _occlusion != null and is_same(_occlusion.show, _show):
		_occlusion.clear_show()
	_occlusion = null
	for part: Node3D in get_children():
		part.hide()
		part.queue_free()
	guards.clear()
	_rank_ready = false
	_rollers.clear()
	_reader = null
	_ink = null
	name_ink = null
	silk = null
	_watching = false


func _exit_tree() -> void:
	_clear()


func _rank(view: WorldVoxelView, room: StringName) -> void:
	var troop := GameContent.catalog().spawn(SceneStage.part("muster_guard")["rank"])
	if troop == null or troop.zone_id != room:
		return
	for point: StringName in troop.spawn_point_ids():
		var marker := view.map.resolve_spawn_marker(point)
		if marker == null:
			continue
		var guard := Person.new()
		guard.configure(PersonLooks.card(String(troop.npc_definition_id)))
		add_child(guard)
		guard.position = VoxelMapGeometry.point(marker.global_position, 0.02)
		guard.set_detail(true)
		guard.take_guard("")
		guard._process(0.0)
		guard.set_process(false)
		guards.append(guard)


## The diagonal becomes a deep file from the other side. Fit its actual
## projected height, leaving head and foot room within the letterbox.
func _wide(view: WorldVoxelView, visitor: Vector3) -> void:
	var axes := view.camera.basis
	var box := Rect2(Vector2.ZERO, Vector2.ZERO)
	for person: Person in guards:
		var offset := axes.inverse() * (person.position + UP - focus)
		box = box.expand(Vector2(offset.x, offset.y))
	var near := axes.inverse() * (visitor + UP - focus)
	box = box.expand(Vector2(near.x, near.y))
	var centre := box.get_center()
	focus += axes.x * centre.x + axes.y * centre.y
	var picture := view.get_viewport().get_visible_rect().size
	var aspect := picture.x / maxf(1.0, picture.y)
	size = maxf((box.size.y + 2.3) / 0.77, (box.size.x + 2.0) / (0.9 * aspect))


func _attention(p: float) -> void:
	if _rank_ready:
		return
	_rank_ready = p >= HEEL
	var step := smoothstep(HEEL - 0.11, HEEL, p)
	for i: int in guards.size():
		var guard := guards[i]
		var turn := smoothstep(0.03 + 0.04 * i, HEEL, p)
		var body := Pose.named(&"rest").copy()
		body.head.y = 0.52 * (1.0 - turn) * (1.0 if i % 2 == 0 else -1.0)
		body.foot_off += Vector3(0.21 * (1.0 - step), 0.14 * sin(PI * step), 0.0)
		body.off = body.off.lerp(Vector3(-0.22, -0.86, 0.27), turn)
		guard.seize_pose(body)
		guard.show_pose()


func _read(run: WorldMapStaging.Run, at: Vector3) -> void:
	var p := run.progress()
	var raise := 1.0
	var spread := 1.0
	var glance := 0.0
	var falter := 0.0
	var tilt := 0.0
	match run.act:
		&"muster_guard":
			raise = 0.45 * smoothstep(0.68, 0.96, p)
			spread = 0.0
		&"unroll_decree":
			raise = 0.45 + 0.55 * smoothstep(0.0, 0.45, p)
			spread = smoothstep(OPEN, 0.86, p)
			tilt = 0.10 * sin(PI * spread)
		&"read_decree":
			glance = sin(TAU * p)
		&"pause_decree":
			# One wrist catches. Keep the name and the broken line still
			# until the cut, then settle back unseen for the next sentence.
			falter = smoothstep(0.04, 0.21, p) - smoothstep(TURN, 0.93, p)
			tilt = 0.12 * falter
			if name_ink == null:
				name_ink = Label3D.new()
				name_ink.text = tr(SceneStage.look_of("pause_decree", run.action.look)["name"])
				name_ink.font_size = 64
				name_ink.pixel_size = 0.205 / name_ink.font_size
				name_ink.modulate = Color("341729")
				name_ink.outline_size = 0
				name_ink.position = Vector3(-0.051, 0.0, 0.019)
				VoxelLettering.lay(name_ink, Vector2(0.60, 0.29))
				silk.add_child(name_ink)
		&"close_decree":
			spread = 1.0 - smoothstep(0.03, CLOSE, p)
			raise = 1.0 - smoothstep(CLOSE, 0.88, p)
	_ink.visible = run.act != &"pause_decree"
	if name_ink != null:
		name_ink.visible = not _ink.visible
	var body := Pose.named(&"rest").copy()
	body.head.x = 0.25 * raise + 0.12 * falter
	body.head.y = 0.20 * glance
	body.lean = 0.035 * raise + 0.04 * falter
	body.lead = Vector3(0.65 - 0.98 * spread, -0.74 + 0.53 * raise - 0.04 * glance, 0.45 + 0.38 * raise + 0.17 * spread)
	body.off = Vector3(-body.lead.x, body.lead.y - tilt, body.lead.z)
	pose.call(run.id, at, _face, body)
	# Place the rollers on the final solved fists, including build and breathing.
	var left := to_local(_reader.fist(0))
	var right := to_local(_reader.fist(1))
	var across := (right - left).normalized()
	var front := across.cross(UP).normalized()
	# Grip above centre so the lower edge falls clear of the sword hilt.
	var frame := Basis(across, front.cross(across), front) * Basis(Vector3.RIGHT, -0.45)
	silk.position = (left + right) * 0.5 + front * 0.088 - frame.y * 0.112
	var width := lerpf(0.132, left.distance_to(right), smoothstep(0.0, 0.21, spread))
	silk.basis = frame.scaled_local(Vector3(width, 1.0, 1.0))
	silk.visible = spread > 0.02
	for i: int in 2:
		_rollers[i].position = silk.position + across * width * (-0.5 if i == 0 else 0.5)
		_rollers[i].basis = frame * Basis(UP, (1.0 if i == 0 else -1.0) * spread * TAU)


func _scroll() -> void:
	var shapes := Shapes.new()
	for i: int in 2:
		var roller := Node3D.new()
		add_child(roller)
		_rollers.append(roller)
		shapes.box(roller, Vector3.ZERO, Vector3(0.079, 0.67, 0.079), "723320")
		shapes.box(roller, Vector3.ZERO, Vector3(0.137, 0.50, 0.137), "e69d32")
		for band: float in [-0.27, 0.27]:
			shapes.box(roller, UP * band, Vector3(0.125, 0.052, 0.125), "9b2817")
	silk = Node3D.new()
	add_child(silk)
	shapes.box(silk, Vector3.ZERO, Vector3(1.0, 0.50, 0.018), "ffdc74")
	for edge: float in [-0.212, 0.212]:
		shapes.box(silk, UP * edge + Vector3.BACK * 0.01, Vector3(1.0, 0.037, 0.01), "bb581a")
	shapes.box(silk, Vector3(0.342, -0.086, 0.012), Vector3(0.105, 0.105, 0.011), "b62417")
	_ink = Node3D.new()
	silk.add_child(_ink)
	for i: int in 7:
		for j: int in (2 if i == 6 else 4):
			var centre := Vector3(-0.35 + 0.114 * i, 0.126 - 0.082 * j, 0.014)
			shapes.box(_ink, centre, Vector3(0.045, 0.03 + 0.014 * ((i + j) % 3), 0.009), "603122")
	shapes.flush()
