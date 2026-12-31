extends Node3D

## Both scrolls belong to the same shot. The next lines can cut back to the court,
## but the open documents remain on the table until the scene gives way to combat.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Pose = preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const Person = preload("res://presentation/voxel/actors/voxel_person.gd")
const FIRST: float = 1.24
const SECOND: float = 2.78
const ROLL: float = 0.93
const LENGTH: float = 1.26
const SIDE: float = 0.69
const TOP: float = 0.94

var pose: Callable
var focus := Vector3.INF
var size: float
var _host: StringName
var _run: WorldMapStaging.Run
var _original: Node3D
var _copy: Node3D
var _side: float


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	var held := stage.table if live else null
	var table: StringName
	if held != null:
		table = held.other_id if held.act == &"unroll" else held.id
	if not _host.is_empty() and (_host != table or (_run != null and held != _run)):
		for part: Node in get_children():
			part.queue_free()
			remove_child(part)
		_host = &""
		_run = null
	if _host.is_empty():
		if table.is_empty():
			return
		var ruler: Node3D = view.actors.get(table)
		if not is_instance_valid(ruler):
			return
		_host = table
		# Let the presenter finish on the far side, leaving the writing clear
		# from either fixed view. Do not move the table if the view turns.
		_side = 1.0 if view.camera.basis.z.x >= 0.0 else -1.0
		position = ruler.position + Vector3(0, TOP, 1.24)
		var wood := Shapes.new()
		_table(wood)
		wood.flush()
	_clear_way(view, stage)
	if held.act == &"unroll" and _run == null:
		_run = held
		var shapes := Shapes.new()
		_original = _scroll(shapes, "Original", held.action.item, false)
		_copy = _scroll(shapes, "Copy", held.action.counterpart, true)
		shapes.flush()
	if _run == null:
		return
	var t := _run.elapsed
	var first := _open(_original, t - FIRST)
	var second := _open(_copy, t - SECOND)
	_present(t, first, second)
	if stage.takes().has(_run):
		var read := smoothstep(3.38, 4.46, t)
		var pass_over := smoothstep(FIRST + ROLL, SECOND + 0.2, t)
		var close := smoothstep(0.64, 1.64, t)
		focus = position + Vector3(_side * (1.0 - 2.0 * pass_over) * 0.36 * (1.0 - read),
				0.27 - 0.18 * close - 0.08 * read, 0.52 * (1.0 - close))
		size = 5.70 - 2.26 * close - 1.18 * read + 0.3 * smoothstep(5.0, 5.8, t)


## A petitioner can step out of the ranks to speak before the papers arrive.
## Carry that walk to the open end of the table in the picture alone.
func _clear_way(view: WorldVoxelView, stage: WorldMapStaging) -> void:
	for id: StringName in view.actors:
		if id == _host or id == view.map.player_body.character_id:
			continue
		var actor: Node3D = view.actors[id]
		var at := actor.position - position
		if absf(at.x) > 2.2 or at.z < -1.15 or at.z > 3.1:
			continue
		var move := 1.0 - smoothstep(1.45, 3.1, at.z)
		actor.position.x = lerpf(actor.position.x, position.x + _side * 2.81, move)
		# The view would count this presentation offset as a fresh step
		# each frame. Only take strides while the actual walk is under way.
		if actor.get_child_count() > 0 and actor.get_child(0) is Person:
			var person := actor.get_child(0) as Person
			person.walking = false
			for run: WorldMapStaging.Run in stage.takes():
				if run.id == id and run.walks and not run.path.is_empty():
					person.walking = true
					break


func _present(t: float, first: float, second: float) -> void:
	var enter := smoothstep(0.0, FIRST - 0.14, t)
	var across := smoothstep(FIRST + ROLL - 0.1, SECOND - 0.08, t)
	var clear := smoothstep(SECOND + ROLL, SECOND + ROLL + 0.84, t)
	var stride := sin((enter * 3.0 + across * 2.0 + clear * 2.0) * PI)
	var body := Pose.named(&"rest").copy()
	body.foot_off.z += stride * 0.24
	body.foot_lead.z -= stride * 0.24
	body.hip.y += absf(stride) * 0.054
	var reach := smoothstep(FIRST - 0.45, FIRST, t) - smoothstep(FIRST + 0.35, FIRST + ROLL, t)
	reach += smoothstep(SECOND - 0.44, SECOND, t) - smoothstep(SECOND + 0.35, SECOND + ROLL, t)
	body.lean = 0.26 * reach
	body.head.x = 0.32 * enter
	var hand := first if t < FIRST + ROLL else second
	var target := position + Vector3(_side * (1.0 - 2.0 * across) * SIDE, 0.09, 0.59 - LENGTH * hand)
	var feet := position + Vector3(_side * (SIDE * (1.0 - 2.0 * across) - 1.22 * clear),
			-TOP, 1.06 + 2.38 * (1.0 - enter) - 0.45 * clear)
	pose.call(_run.id, feet, (position - feet).lerp(Vector3.FORWARD, reach), body, "", target, reach)
	if t >= _run.seconds:
		return
	var study := Pose.named(&"rest").copy()
	study.head = Vector2(0.4 * enter, 0.22 * _side * (1.0 - 2.0 * across))
	study.lean = 0.13 * enter + 0.11 * clear
	pose.call(_run.other_id, position - Vector3(0, TOP, 1.24), Vector3.BACK, study)


func _open(scroll: Node3D, time: float) -> float:
	scroll.visible = time > -0.27
	var place := smoothstep(-0.27, 0.0, time)
	var turn := smoothstep(0.0, ROLL, time)
	scroll.position.y = 0.012 + (1.0 - place) * 0.31
	scroll.rotation.x = (place - 1.0) * 0.34
	var surface := scroll.get_node("Surface") as Node3D
	surface.scale.z = maxf(0.01, turn)
	var roller := scroll.get_node("Roller") as Node3D
	var radius := 0.09 - turn * 0.045
	roller.position = Vector3(0, radius + 0.06 * sin(turn * PI), -LENGTH * turn)
	roller.rotation.x = -turn * TAU * 2.85
	roller.scale = Vector3(1.0, radius, radius)
	return turn


func _table(s: Shapes) -> void:
	var desk := Node3D.new()
	add_child(desk)
	s.box(desk, Vector3(0, -0.09, 0), Vector3(3.32, 0.17, 1.77), "451c18:gloss")
	s.box(desk, Vector3(0, -0.01, 0), Vector3(3.17, 0.02, 1.63), "743426")
	s.box(desk, Vector3(0, -0.055, 0), Vector3(3.33, 0.022, 1.78), "bc853f:gloss")
	for x: float in [-1.4, 1.4]:
		s.box(desk, Vector3(x, -0.79, 0), Vector3(0.1, 0.1, 1.43), "471c17")
		for z: float in [-0.65, 0.65]:
			s.box(desk, Vector3(x, -0.53, z), Vector3(0.155, 0.82, 0.155), "542218")
			s.box(desk, Vector3(x, -0.24, z), Vector3(0.2, 0.085, 0.2), "b57e3d:gloss")
			s.box(desk, Vector3(x, -0.89, z), Vector3(0.25, 0.1, 0.21), "391918")
	for z: float in [-0.65, 0.65]:
		s.box(desk, Vector3(0, -0.222, z), Vector3(2.81, 0.18, 0.09), "5d2119")
		s.box(desk, Vector3(0, -0.295, z), Vector3(2.81, 0.021, 0.1), "bf8749")


func _scroll(s: Shapes, title: String, id: StringName, copy: bool) -> Node3D:
	var look := VoxelItemLook.look(id)
	var rod: String = look.get("rod", "684323")
	var paper: String = look.get("paper", "e1d1ae")
	var border: String = look.get("ribbon", "bc9b62")
	var root := Node3D.new()
	root.name = title
	root.position = Vector3(_side * (-SIDE if copy else SIDE), 0, 0.64)
	add_child(root)
	var page := Node3D.new()
	page.name = "Surface"
	root.add_child(page)
	s.box(page, Vector3(0, 0, -0.63), Vector3(1.07, 0.018, LENGTH), paper)
	for x: float in [-0.49, 0.49]:
		s.box(page, Vector3(x, 0.011, -0.63), Vector3(0.032, 0.005, LENGTH), border)
	for z: float in [-0.1, -1.16]:
		s.box(page, Vector3(0, 0.011, z), Vector3(0.96, 0.005, 0.02), border)
	s.box(root, Vector3(0, 0.03, 0.036), Vector3(1.19, 0.066, 0.066), rod)
	var roller := Node3D.new()
	roller.name = "Roller"
	root.add_child(roller)
	for i: int in 4:
		s.tilted_box(roller, Vector3.ZERO, Vector3(1.09, 1.85, 0.77), paper, Vector3(PI * i / 4.0, 0, 0))
	s.box(roller, Vector3.ZERO, Vector3(1.24, 1.25, 1.25), rod)
	var writing := SceneStage.look_of("unroll", _run.action.look)
	var columns: Array = [writing.get("line", "")]
	if copy:
		columns.append_array(writing.get("added", []))
	for col: int in columns.size():
		var ink := Label3D.new()
		ink.text = tr(columns[col])
		ink.font_size = 64
		ink.pixel_size = 0.14 / ink.font_size
		ink.modulate = Color("170d09")
		ink.outline_size = 0
		ink.rotation.x = -PI / 2.0
		var length := 0.99 if col == 0 else 0.53
		ink.position = Vector3(0.338 - 0.177 * col, 0.022, -1.13 + length * 0.5)
		VoxelLettering.lay(ink, Vector2(0.166, length), true)
		page.add_child(ink)
	var stamp := Vector3(-0.245, 0.017, -0.322)
	var red: String = writing.get("copy_seal" if copy else "seal", "a62c1e")
	s.box(page, stamp, Vector3(0.267, 0.012, 0.267), red)
	s.box(page, stamp + Vector3.UP * 0.007, Vector3(0.219, 0.004, 0.219), paper)
	for i: int in 4:
		var dx := (i - 1.5) * 0.05
		s.box(page, stamp + Vector3(dx, 0.012, 0), Vector3(0.025, 0.008, 0.18), red)
		s.box(page, stamp + Vector3(0, 0.013, dx), Vector3(0.18, 0.008, 0.018), red)
	return root
