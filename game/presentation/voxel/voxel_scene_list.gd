extends Node3D

## A folded list, first pinned by the tea bowl, then turned and sent along
## the clear edge of the 八仙桌. The final fold stays shut on the player's branch.
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const Pose := preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const DRAW: float = 0.80
const PRESS: float = 2.28
const FLIP: float = 0.82
const PUSH: float = 1.63
const TOP: float = 0.943 # VoxelFurniture._square_table
const UP := Vector3.UP

var pose: Callable
var focus := Vector3.INF
var size: float = 0.0
var impact: float = 0.0
var paper: Node3D
var cup: Node3D
var _flap: Node3D
var _name: Label3D
var _run: WorldMapStaging.Run
var _side: float
var _width: float
var _depth: float


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	impact = 0.0
	var current := stage.list_press if live else null
	if current != null and (not view.actors.has(current.id) or not view.actors.has(current.other_id)):
		current = null
	if _run != null and _run != current:
		for part: Node in get_children():
			part.queue_free()
			remove_child(part)
		_run = null
		paper = null
		cup = null
		_flap = null
		_name = null
	if current == null:
		return
	if _run == null:
		if not _table(view, current.room):
			return
		_run = current
		_props()
	var turn := stage.list_turn
	var name_run := stage.list_name
	var threat := turn != null and turn.action.place == SceneCue.PLAYER
	var t := turn.elapsed if turn != null else 0.0
	var reader := stage.shot_speaker() == _run.other_id
	var target := stage.shot_place() == SceneCue.PLAYER
	var address := 1.0 if target else 0.0
	for run: WorldMapStaging.Run in stage.takes():
		if run.act == &"face" and run.action.place == SceneCue.PLAYER:
			address = smoothstep(0.0, 1.0, run.progress())
	# Keep both sword hilts clear of the folded sheet, even on the reverse angle.
	var host := _at(-0.36, 0.02 - TOP, 0.22)
	var guest := _at(_width - 0.07, 0.02 - TOP, -0.60)
	var player := _at(_width * 0.38, 0.02 - TOP, _depth + 0.47)
	var watch := smoothstep(1.46, 2.13, t) if threat else 0.0
	if not reader:
		watch = maxf(watch, address)
	_present(host, guest.lerp(player, watch), t, threat)
	_read(guest, host.lerp(player, address if reader else 0.0), name_run)
	pose.call(view.map.player_body.character_id, transform * player,
			basis * ((guest if reader else host) - player), Pose.named(&"rest"))
	_frame(stage, host, guest, player, reader, target)


## The origin is the far corner on the presenter's side. Choose it only once,
## so neither the paper nor its reader changes sides if the camera turns.
func _table(view: WorldVoxelView, room: StringName) -> bool:
	var zone := view.map.physical_zone(room)
	var furniture := view.map.get_node_or_null("Furnishings")
	if zone == null or furniture == null:
		return false
	for node: Node2D in furniture.get_children():
		if not zone.global_rect().has_point(node.global_position):
			continue
		var data := VoxelMapGeometry.furnishing(node)
		if data["kind"] != "square_table" or data.get("set", "") != "tea" or data.get("staged_off", false):
			continue
		_width = float(data["size"][0]) / VoxelMapGeometry.UNIT
		_depth = float(data["size"][1]) / VoxelMapGeometry.UNIT
		_side = 1.0 if view.camera.basis.z.x >= 0.0 else -1.0
		basis = Basis(UP, deg_to_rad(float(data.get("rotation", 0.0))))
		var centre := VoxelMapGeometry.point(node.global_position, float(data.get("elevation", 0.0)))
		position = centre + basis * _at(-_width * 0.5, TOP, -_depth * 0.5)
		return true
	return false


func _at(x: float, y: float, z: float) -> Vector3:
	return Vector3(_side * x, y, z)


func _present(host: Vector3, toward: Vector3, t: float, threat: bool) -> void:
	var time := _run.elapsed
	var draw := smoothstep(DRAW, 1.51, time)
	var pin := smoothstep(1.83, PRESS, time)
	var free := smoothstep(0.22, 0.58, t)
	var flip := smoothstep(FLIP, 1.33, t)
	var send := 0.0 if threat else smoothstep(PUSH, 2.28, t)
	# Slide straight past the small cups. Only turn into the reader's hand
	# as the trailing corner clears the last one.
	var spin := 0.0 if threat else smoothstep(2.16, 2.48, t)
	var lift := sin(PI * flip)
	paper.visible = time >= DRAW
	paper.position = _at(0.54 + (_width - 1.07) * send, 0.048 - 0.03 * flip, 0.36 + 0.14 * spin)
	paper.position += _at(-0.47, 0.29, -0.17) * (1.0 - draw) + UP * (0.36 * lift)
	paper.basis = Basis(UP, _side * PI * 0.25 * spin) * Basis(Vector3.RIGHT, PI * (1.0 - flip))
	paper.scale.x = maxf(0.012, draw)
	cup.position = _at(0.23, 0.06 * (pin - free) + 0.13 * (sin(PI * pin) + sin(PI * free)),
			0.81 - 0.32 * (pin - free))
	var touch := smoothstep(0.29, DRAW, time) - smoothstep(PRESS + 0.08, 2.87, time)
	touch += smoothstep(0.0, 0.22, t) - smoothstep(1.77, 2.19, t)
	var take := smoothstep(1.53, 1.83, time) - smoothstep(0.58, FLIP, t)
	var body := Pose.named(&"rest").copy()
	body.lean = 0.31 * touch + 0.15 * sin(PI * send)
	body.head.x = 0.39 * touch - 0.1 * lift
	body.head.y = -0.28 * (smoothstep(2.53, 3.16, time) - smoothstep(0.0, 0.48, t))
	var sleeve := smoothstep(0.09, 0.63, time) - smoothstep(1.12, 1.66, time)
	body.off = body.off.lerp(Vector3(-0.68, -0.08, 0.57), sleeve)
	if _side < 0.0:
		body = body.swapped()
	# Let go as the paper gains speed. The arm only travels to the limit
	# of its reach, while the sheet coasts on to the opposite corner.
	var grip := _at(0.1 + 0.13 * draw + 0.22 * smoothstep(PUSH, 1.86, t),
			paper.position.y + 0.06, 0.27 + 0.19 * draw - 0.1 * lift)
	var hand := grip.lerp(cup.position + UP * 0.14, take)
	var face := (toward - host).normalized().lerp(_at(1, 0, 0), touch)
	pose.call(_run.id, transform * host, basis * face, body, "", transform * hand,
			touch, &"hand" if _side > 0.0 else &"off")


## The listener lifts the last fold only at the spoken name. No future
## choice, translated text or quest flag is consulted to work out the name.
func _read(guest: Vector3, toward: Vector3, run: WorldMapStaging.Run) -> void:
	var t := run.elapsed if run != null else 0.0
	if run != null and _name == null:
		_name = Label3D.new()
		_name.text = tr(SceneStage.look_of("name_list", run.action.look).get("name", ""))
		_name.font_size = 64
		_name.pixel_size = 0.211 / _name.font_size
		_name.modulate = Color("201218")
		_name.outline_size = 0
		_name.rotation.x = -PI * 0.5
		_name.position = Vector3(-0.065, 0.014, 0)
		VoxelLettering.lay(_name, Vector2(0.63, 0.30))
		paper.add_child(_name)
	var reach := smoothstep(0.0, 0.38, t) - smoothstep(0.82, 1.36, t)
	_flap.rotation.x = -2.83 * smoothstep(0.38, 0.97, t)
	var body := Pose.named(&"rest").copy()
	body.lean = 0.34 * reach
	body.head.x = 0.46 * reach
	var hand := paper.transform * _flap.transform * _at(0.39, 0.067, 0.29)
	var face := (toward - guest).normalized().lerp(_at(-0.82, 0, 0.57), reach)
	pose.call(_run.other_id, transform * guest, basis * face, body, "", transform * hand,
			reach * (1.0 - smoothstep(0.68, 0.97, t)), &"off" if _side > 0.0 else &"hand")


func _frame(stage: WorldMapStaging, host: Vector3, guest: Vector3, player: Vector3, reader: bool, target: bool) -> void:
	var speaker := guest if reader else host
	var other := player if target else (host if reader else guest)
	var pair := stage.shot_frame() == &"two"
	var at := speaker.lerp(other, 0.5 if pair else 0.09) + UP * 1.03
	size = (6.36 if target else 5.56) if pair else 4.18
	if reader and not pair:
		at += _at(0.40, 0.33, -0.4)
	elif target:
		at += UP * 0.36
	if stage.takes().has(_run):
		var t := _run.elapsed
		var close := smoothstep(0.52, 1.88, t) - smoothstep(2.48, 3.46, t)
		at = at.lerp(_at(0.33, 0.12, 0.47), close)
		size = 4.72 - 1.12 * close
		impact = 0.16 * (smoothstep(PRESS - 0.06, PRESS, t) - smoothstep(PRESS, PRESS + 0.12, t))
	elif stage.list_turn != null and stage.takes().has(stage.list_turn):
		var t := stage.list_turn.elapsed
		var open := smoothstep(1.43, 2.48, t)
		var threat := stage.list_turn.action.place == SceneCue.PLAYER
		var end := host.lerp(player, 0.48) + UP * 1.26 if threat else paper.position.lerp(guest + UP, 0.35)
		at = _at(0.41, 0.19, 0.4).lerp(end, open)
		size = 3.6 + (2.76 if threat else 0.25) * open
	elif stage.list_name != null and stage.takes().has(stage.list_name):
		var t := stage.list_name.elapsed
		at = paper.position + UP * 0.09
		size = 4.28 - 0.68 * smoothstep(0.0, 0.73, t)
	focus = transform * at


func _props() -> void:
	var s := Shapes.new()
	cup = Node3D.new()
	add_child(cup)
	for i: int in 3:
		var turn := Vector3(0, i * PI / 6.0, 0)
		s.tilted_box(cup, UP * 0.027, Vector3(0.165, 0.054, 0.165), "cedccf", turn)
		s.tilted_box(cup, UP * 0.101, Vector3(0.237, 0.115, 0.237), "e6efde", turn)
		s.tilted_box(cup, UP * 0.167, Vector3(0.254, 0.031, 0.254), "c4a354", turn)
		s.tilted_box(cup, UP * 0.186, Vector3(0.211, 0.008, 0.211), "6f3516:gloss", turn)
	paper = Node3D.new()
	add_child(paper)
	s.box(paper, Vector3.ZERO, Vector3(0.86, 0.021, 0.48), "efdaa7")
	for z: float in [-0.22, 0.22]:
		s.box(paper, Vector3(0, 0.012, z), Vector3(0.84, 0.005, 0.014), "b96937")
	var stamp := Vector3(0.343, 0.012, 0.101)
	s.box(paper, stamp, Vector3(0.113, 0.005, 0.113), "a32716")
	s.box(paper, stamp + UP * 0.004, Vector3(0.081, 0.004, 0.081), "efdaa7")
	for side: float in [-0.021, 0.021]:
		s.box(paper, stamp + Vector3(side, 0.007, 0), Vector3(0.016, 0.004, 0.056), "a32716")
	_flap = Node3D.new()
	_flap.position = Vector3(0, 0.03, -0.198)
	paper.add_child(_flap)
	s.box(_flap, Vector3(0, 0, 0.198), Vector3(0.84, 0.019, 0.396), "e6c88b")
	for i: int in 6:
		for j: int in 3:
			var ink := Vector3(0.31 - i * 0.122, 0.012, 0.086 + j * 0.104)
			s.box(_flap, ink, Vector3(0.032 + 0.015 * ((i + j) % 3), 0.005, 0.064), "452522")
	s.flush()
