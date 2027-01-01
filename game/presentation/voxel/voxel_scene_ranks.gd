extends Node3D

## The real ranks open onto an aisle running from the entry marker to the
## speaker. The walk up the aisle belongs to the picture. Its two ends are
## still the map's and the player never crosses a portal during the audience.
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Pose := preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const ADVANCE := 0.20
const ARRIVE := 0.72
const KNEEL := 0.88
const DEPART := 0.13
const LAST := 0.91

var pose: Callable
var tray: Node3D
var token: Node3D
var focus := Vector3.INF
var size: float = 0.0
var _run: WorldMapStaging.Run
var _file: Array[StringName] = []
var _attendant: StringName
var _door: Vector3
var _entry: Vector3
var _out: Vector3
var _across: Vector3


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	var run := stage.dismissal if stage.dismissal != null else stage.receiving
	if is_instance_valid(tray):
		tray.hide()
		token.hide()
	if run == null or not live:
		if is_instance_valid(tray):
			tray.queue_free()
			token.queue_free()
			tray = null
			token = null
		_run = null
		_file.clear()
		return
	var player: Node3D = view.actors.get(view.map.player_body.character_id)
	if not is_instance_valid(player) or not run.spot.is_finite() or not run.from.is_finite():
		return
	var head := VoxelMapGeometry.point(run.from, player.position.y)
	if _run != run:
		if not _line_up(view, run, head):
			return
		_run = run
	var t := run.progress()
	var active := stage.takes().has(run)
	var leaving := stage.dismissal != null
	var attendant: Node3D = view.actors.get(_attendant)
	if stage.receiving != null:
		_receive(view, player, attendant, head, stage.receiving.progress())
	for index: int in _file.size():
		var officer: Node3D = view.actors.get(_file[index])
		if not is_instance_valid(officer):
			continue
		if leaving:
			_leave(officer, index, t)
		elif active:
			_part(officer, index, t)
	if active and leaving:
		# Tighten past the sill before the first pair steps out of sight.
		# Only after the last pair does the lens follow the attendant.
		var aisle := smoothstep(0.08, 0.39, t)
		var close := smoothstep(0.86, 1.0, t)
		focus = head.lerp(_entry, 0.63 - 0.09 * aisle).lerp(player.position, close) + Vector3.UP
		size = lerpf(12.7 - 4.52 * aisle, 5.2, close)
	elif active:
		var follow := smoothstep(ADVANCE, KNEEL, t)
		focus = head.lerp(_entry, 0.65).lerp(player.position, follow) + Vector3.UP * (0.96 - 0.3 * follow)
		size = lerpf(12.6, 4.85, follow)
	elif is_instance_valid(attendant):
		_frame(view, stage, player, attendant)


func _line_up(view: WorldVoxelView, run: WorldMapStaging.Run, head: Vector3) -> bool:
	var data := SceneStage.part("open_ranks")
	var exit_at := view.map.passage_position(StringName(data["exit"]))
	if not exit_at.is_finite():
		return false
	_entry = VoxelMapGeometry.point(run.spot, head.y)
	_out = head.direction_to(_entry)
	_across = Vector3.UP.cross(_out)
	_door = VoxelMapGeometry.point(exit_at, head.y)
	_file.clear()
	_attendant = &""
	for npc: NpcRuntimeState in view.map.npc_runtimes():
		if not npc.exists_in_map or npc.world_location() == null or npc.world_location().zone_id != run.room:
			continue
		var kind := String(NpcDefinition.unnamed_id(npc.definition().definition_id))
		if kind == data["attendant"]:
			_attendant = npc.character_id
		elif kind in data["ranks"] and view.actors.has(npc.character_id):
			_file.append(npc.character_id)
	# The nearest ones turn out first. A minister who has stepped out to
	# challenge someone leaves from there, not from the original rank.
	_file.sort_custom(func(a: StringName, b: StringName) -> bool:
		var left: Node3D = view.actors[a]
		var right: Node3D = view.actors[b]
		return left.position.distance_squared_to(_door) < right.position.distance_squared_to(_door))
	return not _out.is_zero_approx()


func _part(actor: Node3D, index: int, t: float) -> void:
	var f := clampf((t - 0.027 * index) / 0.19, 0.0, 1.0)
	var side := _across * signf((actor.position - _entry).dot(_across))
	actor.position -= side * 1.97 * (1.0 - smoothstep(0.0, 1.0, f))
	_turn(actor, side.lerp(-_out, smoothstep(0.45, 1.0, f)), f > 0.0 and f < 1.0)


func _receive(view: WorldVoxelView, player: Node3D, attendant: Node3D, head: Vector3, t: float) -> void:
	var approach := clampf((t - ADVANCE) / (ARRIVE - ADVANCE), 0.0, 1.0)
	var at := _entry.lerp(head, 0.51 * approach)
	var shift := at - player.position
	player.position = at
	if t < 1.0:
		_turn(player, -_out, approach > 0.0 and approach < 1.0)
		var figure := player.get_child(0) as Person
		if figure != null:
			figure.staged_amount = smoothstep(ARRIVE, KNEEL, t)
	if is_instance_valid(attendant):
		# Shorten the attendant's walk by the same distance. Turn into
		# profile for the exchange, so neither head hides the tray.
		var length := _entry.distance_to(head)
		var along := (attendant.position - head).dot(_out)
		var near := clampf((along - 1.0) / maxf(0.1, length - 2.35), 0.0, 1.0)
		attendant.position += shift * near
		var right := view.camera.basis.x.normalized()
		var side := right * -signf(right.dot(_out))
		attendant.position = attendant.position.lerp(at + side * 1.40, smoothstep(0.65, 1.0, near))
		_turn(attendant, at - attendant.position, near > 0.0 and near < 1.0)


func _leave(actor: Node3D, index: int, t: float) -> void:
	var order := float(index) / maxi(1, _file.size() - 1)
	var start := DEPART + order * 0.14
	var finish := lerpf(0.46, LAST, order)
	if t >= finish:
		actor.hide()
		return
	var f := clampf((t - start) / (finish - start), 0.0, 1.0)
	var side := signf((actor.position - _entry).dot(_across))
	var to := _door + _across * side * 1.88 + _out * 1.66
	# Keep to the outsides of the aisle until past the two speaking in
	# confidence. Stagger the merge at the doorway.
	var bend := actor.position.lerp(to, 0.5) + _across * side * 1.32
	var first := actor.position.lerp(bend, f)
	var last := bend.lerp(to, f)
	actor.position = first.lerp(last, f)
	var turn := smoothstep(start - 0.1, start, t)
	var facing := -_out.rotated(Vector3.UP, side * PI * turn)
	_turn(actor, facing.lerp(first.direction_to(last), smoothstep(0.0, 0.2, f)), f > 0.0)


func _turn(actor: Node3D, direction: Vector3, moving: bool) -> void:
	var person := actor.get_child(0) as Person
	if person != null:
		person.walking = moving
		person.at_ease = false
		person.rotation.y = atan2(direction.x, direction.z)


func _frame(view: WorldVoxelView, stage: WorldMapStaging, player: Node3D, attendant: Node3D) -> void:
	if stage.dismissal != null:
		_turn(attendant, player.position - attendant.position, false)
		_turn(player, attendant.position - player.position, false)
		focus = player.position.lerp(attendant.position, 0.5) + Vector3.UP * 1.12
		size = 3.56
		return
	for action: WorldMapStaging.Run in stage.takes():
		if action.id != _attendant:
			continue
		if action.act == &"walk" and action.action.place == SceneCue.PLAYER:
			_present(view, player, attendant, action, false)
		elif action.act == &"hand" and action.action.item == StringName(SceneStage.part("open_ranks")["token"]):
			_present(view, player, attendant, action, true)
			return
	if stage.shot_frame() != &"two":
		return
	var speaker: Node3D = view.actors.get(stage.shot_speaker())
	if not is_instance_valid(speaker):
		return
	var other: Node3D = player if stage.shot_place() == SceneCue.PLAYER else attendant
	if other == attendant:
		var aide := view.map.find_resident_npc(_attendant)
		if aide == null or stage.shot_place() != aide.definition().definition_id:
			return
	focus = speaker.position.lerp(other.position, 0.5) + Vector3.UP
	size = maxf(5.5, speaker.position.distance_to(other.position) * 1.23 + 2.5)


## Keep the receiver on both knees as the attendant presents the tray.
## The hand action owns the transfer; a cut to it needs no previous walk.
func _present(view: WorldVoxelView, player: Node3D, attendant: Node3D, action: WorldMapStaging.Run, giving: bool) -> void:
	if tray == null:
		_make_tray(view)
	tray.show()
	token.show()
	var t := action.progress() if giving else 0.0
	var lower := smoothstep(0.0, 0.33, t)
	var transfer := smoothstep(0.49, 0.85, t)
	var face := attendant.position.direction_to(player.position)
	var body := Pose.named(&"rest").copy()
	var stride := sin(action.elapsed * 8.7) if action.walks and not action.path.is_empty() else 0.0
	body.foot_lead.z = 0.24 * stride
	body.foot_off.z = -body.foot_lead.z
	body.hip.y = -0.12 * lower + 0.038 * absf(stride)
	body.lean = 0.21 * lower - 0.25 * transfer
	body.head.x = 0.19 * lower
	body.lead = Vector3(0.04, -0.35 - 0.34 * transfer, 0.86 - 0.26 * transfer)
	body.off = Vector3(-0.04, -0.34, body.lead.z)
	pose.call(_attendant, attendant.position, face, body)
	tray.basis = Basis(Vector3.UP.cross(face), Vector3.UP, face)
	tray.position = _palms(attendant) + Vector3.UP * 0.079 + face * 0.115
	token.basis = tray.basis
	token.position = tray.position + Vector3.UP * 0.069
	if not giving:
		return
	var take := smoothstep(0.04, 0.49, t)
	var receiver := Pose.named(&"rest").copy()
	receiver.foot_lead.z = -0.44
	receiver.foot_off.z = -0.44
	receiver.heel_lead = 1.27
	receiver.heel_off = 1.27
	receiver.hip.y = -0.38
	receiver.lean = 0.14 + 0.11 * take - 0.23 * transfer
	receiver.head.x = -0.24 * take + 0.41 * transfer
	receiver.lead = Vector3(0.37 * take, -0.91 + 1.23 * take - 0.19 * transfer, 0.24 + 0.65 * take)
	receiver.off = receiver.lead * Vector3(-1, 1, 1)
	pose.call(view.map.player_body.character_id, player.position, -face, receiver)
	token.position = token.position.lerp(_palms(player) + Vector3.UP * 0.087 - face * 0.138, transfer) + Vector3.UP * 0.12 * sin(PI * transfer)
	focus = player.position.lerp(attendant.position, 0.5) + Vector3.UP * 0.94
	size = WorldVoxelView.MIN_SIZE


func _palms(actor: Node3D) -> Vector3:
	var person := actor.get_child(0) as Person
	return to_local(person.hand(0).lerp(person.hand(1), 0.5))


func _make_tray(view: WorldVoxelView) -> void:
	tray = Node3D.new()
	token = Node3D.new()
	add_child(tray)
	add_child(token)
	var s := Shapes.new()
	s.box(tray, Vector3.ZERO, Vector3(0.99, 0.07, 0.56), "7f2319")
	for side: float in [-1.0, 1.0]:
		s.box(tray, Vector3(side * 0.48, 0.04, 0), Vector3(0.04, 0.08, 0.56), "d59649")
		s.box(tray, Vector3(0, 0.04, side * 0.27), Vector3(0.98, 0.08, 0.03), "531c15")
	s.box(token, Vector3.ZERO, Vector3(0.26, 0.055, 0.41), "b87228")
	s.box(token, Vector3(0, 0.03, 0), Vector3(0.22, 0.02, 0.36), "ffca69")
	s.box(token, Vector3(0, 0, 0.211), Vector3(0.14, 0.05, 0.05), "d68e24")
	s.flush()
	var ink := Label3D.new()
	ink.text = tr(String(SceneStage.part("open_ranks")["inscription"]))
	ink.font_size = 64
	ink.pixel_size = 0.095 / ink.font_size
	ink.modulate = Color("481808")
	ink.outline_size = 0
	var across := Vector3.BACK * signf(view.camera.basis.x.dot(_out))
	ink.basis = Basis(across, Vector3.UP.cross(across), Vector3.UP)
	ink.position.y = 0.045
	VoxelLettering.lay(ink, Vector2(0.34, 0.18))
	token.add_child(ink)
