extends Node3D

## The leaf stays on the altar through the silence and the question.
## Only the picture borrows the cushions. The monks have no runtime bodies.
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Pose := preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const SET_DOWN: float = 1.80
const STEP: float = 2.64
const STILL: float = 0.56
const UP := Vector3.UP
const TOP: float = 0.89 # VoxelShrineProps._offerings, including the silk
const CUSHION: float = 0.17 # VoxelShrineProps._cushion

var pose: Callable
var focus := Vector3.INF
var size: float = 0.0
var impact: float = 0.0
var leaf: Node3D
var beads: Node3D
var monks: Array[Person] = []
var _run: WorldMapStaging.Run
var _staff: Node3D
var _seat: Vector3
var _edge: float
var _side: float
var _glance: WorldMapStaging.Run
var _choir_time := -1.0
var _occlusion: VoxelOcclusion
var _show: Dictionary


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	var current := stage.offering if live else null
	var guest := _person(view, current.id) if current != null else null
	var abbot := _person(view, current.other_id) if current != null else null
	if _run != null and (current != _run or guest == null or abbot == null):
		_clear()
		if not view.staged and not view.placing():
			view.cut_to_anchor()
	if guest == null or abbot == null:
		return
	var first := _run == null
	if first:
		if not _hall(view, current):
			return
		_run = current
		_props(VoxelItemLook.look(current.action.item))
		var staff := abbot.find_child("Carried", true, false) as Node3D
		if staff != null and staff.visible:
			_staff = staff
			_staff.hide()
	var hush := stage.hush
	var lower := stage.beads
	var t := lower.elapsed if lower != null else 0.0
	var answer := lower != null and not stage.takes().has(lower)
	var address := stage.shot_place() == SceneCue.PLAYER
	# First a glance in the two-shot, then a full turn in close-up.
	# The first beat is optional. Hold the second into the player's choice.
	var turn := 0.0
	var glance := 0.0
	for run: WorldMapStaging.Run in stage.takes():
		if run.act == &"face" and run.action.place == SceneCue.PLAYER:
			if address:
				glance = sin(PI * run.progress())
			else:
				_glance = run
	if _glance != null:
		turn = smoothstep(0.0, 1.0, _glance.progress())
	var visitor := Vector3(4.42 * _side, 0.07, _edge + 0.46)
	pose.call(view.map.player_body.character_id, transform * visitor, basis * (_seat - visitor), Pose.named(&"rest"))
	var at := _offer(guest, smoothstep(1.48, 2.13, t))
	_choir(at, hush.elapsed if hush != null else 0.0)
	_lower(abbot, at, visitor, t, turn, glance)
	if answer:
		var speaking := stage.shot_speaker() == _run.id
		var centre := _seat.lerp(at, 0.57 if speaking else 0.43)
		size = 4.12 if speaking else 4.43
		if address:
			centre = _seat.lerp(visitor, 0.5)
			size = 5.85
		elif stage.shot_frame() == &"near":
			centre = _seat.lerp(at, 0.06)
			size = 3.57
		focus = transform * (centre + UP * 0.83)
	elif lower != null:
		var lift := smoothstep(1.11, 1.96, t)
		focus = transform * beads.position.lerp(_seat + UP * 0.93, 0.31 + 0.65 * lift)
		size = 3.05 + 0.39 * lift
	elif hush != null:
		var reveal := smoothstep(0.0, 0.83, hush.elapsed)
		focus = transform * at.lerp(_seat, 0.36 + 0.19 * reveal) + UP * 0.45
		size = 6.69 + 0.81 * reveal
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
	if is_instance_valid(_staff):
		_staff.show()
	_staff = null
	for part: Node3D in get_children():
		part.hide()
		part.queue_free()
	monks.clear()
	_run = null
	_glance = null
	_choir_time = -1.0
	leaf = null
	beads = null


func _exit_tree() -> void:
	_clear()


## Use the row facing the actual altar, not the side chapel. The abbot
## takes the end opposite the camera so his hands are clear of the censer.
func _hall(view: WorldVoxelView, run: WorldMapStaging.Run) -> bool:
	var zone := view.map.physical_zone(run.room)
	var furniture := view.map.get_node_or_null("Furnishings")
	if zone == null or furniture == null:
		return false
	var width := 0.0
	for node: Node2D in furniture.get_children():
		if not zone.global_rect().has_point(node.global_position):
			continue
		var data := VoxelMapGeometry.furnishing(node)
		if data["kind"] != "altar_table" or data.get("staged_off", false):
			continue
		basis = Basis(UP, deg_to_rad(float(data.get("rotation", 0.0))))
		position = VoxelMapGeometry.point(node.global_position, float(data.get("elevation", 0.0)))
		width = float(data["size"][0]) / VoxelMapGeometry.UNIT
		_edge = float(data["size"][1]) * 0.5 / VoxelMapGeometry.UNIT
		_side = 1.0 if view.camera.basis.z.dot(basis.x) >= 0.0 else -1.0
		break
	if width <= 0.0:
		return false
	var row: Array[Vector3] = []
	for prop: Dictionary in view.layout.get("props", []):
		if prop.get("kind") != "prayer_cushion":
			continue
		var point := Vector2(prop["at"][0], prop["at"][1])
		var at := transform.affine_inverse() * VoxelMapGeometry.point(point, float(prop.get("elevation", 0.0)) + CUSHION)
		if absf(at.x) <= width * 0.5 and at.z > _edge and zone.global_rect().has_point(point):
			row.append(at)
	if row.is_empty():
		return false
	row.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x * _side < b.x * _side)
	_seat = row.pop_front()
	var seats := Rect2(Vector2(_seat.x, _seat.z), Vector2.ZERO)
	# Leave the outer edge of the cushion between the beads and the next head.
	_seat.x -= 0.14 * _side
	var card := PersonLooks.card(SceneStage.part("hush_chant")["monk"])
	for at: Vector3 in row:
		seats = seats.expand(Vector2(at.x, at.z))
		var monk := Person.new()
		monk.configure(card)
		add_child(monk)
		monk.position = at
		monk.set_detail(true)
		monk.take_guard("")
		monk._process(0.0)
		monk.set_process(false)
		monks.append(monk)
	# The spare figures aren't map actors. Clear the hanging lantern above
	# the back row for their heads too, without cutting into the altar.
	_occlusion = view.occlusion
	var cast: Array[Node3D] = [view.actors[run.id], view.actors[run.other_id], view.actors[view.map.player_body.character_id]]
	_occlusion.hold_show(global_transform, seats.grow(0.23), 0.47, 1.54, cast)
	_occlusion.lend_figure(view.geometry.ambience)
	_show = _occlusion.show
	return true


func _props(look: Dictionary) -> void:
	leaf = Node3D.new()
	add_child(leaf)
	var s := Shapes.new()
	var paper: String = look["paper"]
	var ink: String = look["ink"]
	# A single pierced palm leaf, two bands of incisions and a note along the edge.
	s.box(leaf, Vector3.ZERO, Vector3(0.92, 0.029, 0.224), paper)
	s.box(leaf, Vector3(-0.40, 0.016, 0), Vector3(0.043, 0.01, 0.043), ink)
	for row: int in 3:
		for i: int in (9 if row < 2 else 6):
			var p := Vector3(i * 0.083 - 0.29, 0.016, row * 0.06 - 0.06)
			s.box(leaf, p, Vector3(0.054, 0.008, 0.021 if row < 2 else 0.011), ink)
	beads = Node3D.new()
	add_child(beads)
	for i: int in 16:
		var a := TAU * i / 16.0
		var p := Vector3(sin(a) * 0.163, (cos(a) - 1.0) * 0.175, 0)
		s.box(beads, p, Vector3.ONE * 0.068, "ffc670" if i % 4 == 0 else "673621")
	s.box(beads, Vector3(0, -0.413, 0), Vector3(0.041, 0.105, 0.047), "dc542b")
	s.flush()


func _offer(guest: Person, turn: float) -> Vector3:
	var t := _run.elapsed
	var approach := smoothstep(0.17, 1.09, t)
	var reach := smoothstep(1.08, SET_DOWN, t)
	var bow := reach - smoothstep(2.04, 2.56, t)
	var back := smoothstep(2.27, 2.99, t)
	var at := Vector3(1.23 * _side, 0.02, _edge + 0.41 + 1.22 * (1.0 - approach) + 0.86 * back)
	var landing := Vector3(1.56 * _side, TOP + 0.018, _edge - 0.144)
	var face := Vector3(0.47 * _side, 0, -0.88)
	var yaw := lerp_angle(atan2(face.x, face.z), atan2(_seat.x - at.x, _seat.z - at.z), turn)
	var body := Pose.named(&"rest").copy()
	body.lean = 0.46 * bow
	body.head.x = 0.16 + 0.22 * bow - 0.16 * turn
	body.hip.y = -0.083 * bow
	var stride := sin(approach * TAU) - sin(back * TAU)
	body.foot_lead += Vector3(0, maxf(0.0, stride) * 0.15, stride * 0.22)
	body.foot_off += Vector3(0, maxf(0.0, -stride) * 0.15, -stride * 0.22)
	var hand := (at + UP * 1.01 + face * 0.33).lerp(landing + UP * 0.053 + Vector3.BACK * 0.11, reach)
	var hold := 1.0 - smoothstep(SET_DOWN + 0.08, 2.29, t)
	pose.call(_run.id, transform * at, basis * Vector3(sin(yaw), 0, cos(yaw)), body, "", transform * hand, hold)
	var palms := to_local((guest.fist(0) + guest.fist(1)) * 0.5)
	leaf.position = (palms + UP * 0.076).lerp(landing, smoothstep(1.49, SET_DOWN, t))
	leaf.rotation = Vector3(0.29, -0.28 * _side, 0) * (1.0 - reach)
	var close := smoothstep(0.76, 1.66, t) - smoothstep(2.14, STEP + 0.46, t)
	focus = transform * (at + UP * 0.95).lerp(leaf.position, 0.31 + 0.46 * close)
	size = 4.27 - 1.23 * close + 0.47 * back
	return at


func _seated() -> Pose:
	var body := Pose.named(&"rest").copy()
	body.hip.y = -0.445
	body.foot_lead = Vector3(-0.06, 0, 0.39)
	body.foot_off = Vector3(0.06, 0, 0.37)
	body.lead = Vector3(0.65, -0.46, 0.57)
	body.off = Vector3(-0.65, -0.46, 0.57)
	return body


func _choir(guest: Vector3, t: float) -> void:
	if _choir_time == t:
		return
	_choir_time = t
	for i: int in monks.size():
		var monk := monks[i]
		var lift := smoothstep(0.22, 0.84, t - 0.17 * (monks.size() - 1 - i))
		var body := _seated()
		body.head.x = lerpf(0.64, -0.24, lift)
		body.lean = lerpf(0.34, 0.03, lift)
		var at := monk.position
		var stare := atan2(guest.x - at.x, guest.z - at.z)
		var yaw := atan2(-at.x, -at.z)
		body.head.y = angle_difference(yaw, stare) * lift
		monk.rotation.y = yaw
		monk.seize_pose(body)
		monk.show_pose()


func _lower(abbot: Person, guest: Vector3, visitor: Vector3, t: float, turn: float, glance: float) -> void:
	var down := smoothstep(STILL, 1.32, t)
	var raise_eyes := smoothstep(1.42, 2.11, t)
	var roll := sin(minf(t, STILL) * TAU / STILL)
	var body := _seated()
	body.lean = 0.12 + 0.08 * down
	body.head.x = 0.27 - 0.31 * raise_eyes - 0.14 * turn - 0.09 * glance
	body.head.y = _side * 0.37 * glance
	var look := leaf.position.lerp(guest, raise_eyes).lerp(visitor, turn) - _seat
	var face := Vector3(look.x, 0, look.z).normalized()
	var hand := _seat + UP * (0.74 + 0.024 * roll - 0.35 * down) + face * 0.34
	pose.call(_run.other_id, transform * _seat, basis * face, body, "", transform * hand)
	beads.position = to_local((abbot.fist(0) + abbot.fist(1)) * 0.5) + face * 0.072
	beads.rotation = Vector3(-down * 1.32, atan2(face.x, face.z) - _side * 0.77 * (1.0 - down), 0.28 * roll)
