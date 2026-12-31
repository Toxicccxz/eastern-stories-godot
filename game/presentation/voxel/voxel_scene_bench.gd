extends Node3D

## Work at the closest writing desk. The back edge of the actual tabletop is our
## origin. Only the objects in hand move, never the furnishing or the 2D actor.
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Pose := preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const BLOCK_LIFT: float = 0.18
const BLOCK_REST: float = 0.86
const WRITE: float = 0.22
const FOLD: float = 0.54
const STAMP: float = 0.82
const PAGE := Vector3(-0.49, 0.032, 0.39)
const MARK := PAGE + Vector3(0.074, 0.026, -0.058)
const UP := Vector3.UP

var pose: Callable
var focus := Vector3.INF
var size: float = 0.0
var impact: float = 0.0
var _run: WorldMapStaging.Run
var _block: Node3D
var _brush: Node3D
var _seal: Node3D
var _print: Node3D
var _case := Vector3.INF
var _flaps: Array[Node3D] = []
var _ink: Array[Node3D] = []


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	impact = 0.0
	var current: WorldMapStaging.Run
	if live:
		for run: WorldMapStaging.Run in stage.takes():
			if run.act in [&"stay_block", &"seal_letter"] and run.elapsed >= 0.0:
				current = run
				break
	var actor: Node3D = view.actors.get(current.id) if current != null else null
	var person := actor.get_child(0) as Person if is_instance_valid(actor) and actor.get_child_count() > 0 else null
	if person == null or person.limp > 0.0 or not person.stone.is_empty():
		current = null
	if _run != null and _run != current:
		for part: Node in get_children():
			part.queue_free()
			remove_child(part)
		_flaps.clear()
		_ink.clear()
		_run = null
	if current == null:
		return
	if _run == null:
		if not _desk(view, actor.position):
			return
		_run = current
		_make_props()
	person.at_ease = false
	if current.act == &"stay_block":
		_stay(actor.position, person, current.progress())
	else:
		_letter(actor.position, person, current.progress())


func _desk(view: WorldVoxelView, at: Vector3) -> bool:
	var furnishings := view.map.get_node_or_null("Furnishings")
	if furnishings == null:
		return false
	var nearest := 3.5
	for node: Node2D in furnishings.get_children():
		var data := VoxelMapGeometry.furnishing(node)
		if data["kind"] != "writing_desk" or data.get("staged_off", false):
			continue
		var centre := VoxelMapGeometry.point(node.global_position, float(data.get("elevation", 0.0)))
		var distance := at.distance_to(centre)
		if distance >= nearest:
			continue
		nearest = distance
		# VoxelFurniture._table has a tucked stool at the other end of its box.
		var depth: float = float(data["size"][1]) / VoxelMapGeometry.UNIT
		var face := Basis(UP, deg_to_rad(float(data.get("rotation", 0.0))))
		var top := 1.264 if data.has("cloth") else 1.245
		transform = Transform3D(face, centre + face * Vector3(0, top, -0.475 * depth))
		# The small resting block is batched into the furniture. Cover its
		# place with the open seal-paste case while the props are in use.
		_case = Vector3.INF
		if data.get("gavel", false):
			var width: float = float(data["size"][0]) / VoxelMapGeometry.UNIT
			_case = Vector3(width * 0.3, 0.0, 0.1 + 0.475 * depth)
	return nearest < 3.5


func _seat(home: Vector3, x: float, reach: float) -> Vector3:
	# Sit high enough behind the deep desk to keep the chin clear of the
	# paper. Only the shot moves the figure up to the working surface.
	var seat := transform * Vector3(x, -0.92, -0.21)
	return home.lerp(seat, reach)


func _stay(home: Vector3, person: Person, t: float) -> void:
	var grip := smoothstep(0.0, BLOCK_LIFT, t) - smoothstep(BLOCK_REST, 1.0, t)
	var lift := smoothstep(BLOCK_LIFT, 0.36, t) - smoothstep(0.62, BLOCK_REST, t)
	# Shoulder and wrist come up sharply. His gaze leaves the wood, then he
	# lets the elbow sink and settles the block without a blow.
	var body := Pose.named(&"rest").copy()
	body.lean = 0.10 * grip - 0.14 * lift
	body.side = 0.18 * lift
	body.turn = 0.12 * grip - 0.24 * lift
	body.head = Vector2(0.17 * (grip - lift), -0.16 * lift)
	body.off_elbow = Vector3(0.82, 0.23, -0.78)
	body.lead_elbow = Vector3(-0.74, 0.16, -0.66)
	body.lead = body.lead.lerp(Vector3(0.02, -0.18, 0.81), grip)
	var bed := Vector3(0.43, 0.070, 0.23)
	var hold := Vector3(-0.096, 0.026, -0.072)
	var hand := (bed + hold).lerp(Vector3(0.43, 0.61, -0.045), lift)
	pose.call(_run.id, _seat(home, 0.035, grip), basis.z, body, "", transform * hand, grip, &"off")
	_block.rotation = Vector3(-0.18 * lift, -0.28 * lift, 0.64 * lift)
	var wrist := to_local(person.limb(&"off")[1])
	_block.position = bed.lerp(wrist - _block.basis * hold, smoothstep(0.0, 0.025, lift))
	focus = transform * Vector3(0.10, 0.20 + 0.20 * lift, -0.01)
	size = 3.62 - 0.68 * grip - 0.22 * lift


func _letter(home: Vector3, person: Person, t: float) -> void:
	# Without the witness the nib stops above the empty sheet. The first
	# mark and all subsequent beats still land at the same time.
	var hesitate := _run.action != null and _run.action.look == &"hesitate"
	var wait := smoothstep(0.05, 0.09, t) - smoothstep(0.17, WRITE, t) if hesitate else 0.0
	var work := smoothstep(0.0, 0.09 if hesitate else 0.14, t) - smoothstep(0.95, 1.0, t)
	var write := smoothstep(0.0, 0.09 if hesitate else WRITE, t) - smoothstep(0.47, FOLD, t)
	var fold := smoothstep(FOLD, 0.66, t)
	var reach := smoothstep(0.67, 0.77, t) - smoothstep(0.89, 0.97, t)
	var high := reach - smoothstep(0.77, STAMP, t) + smoothstep(0.87, 0.91, t)
	high = maxf(0.0, high)
	impact = smoothstep(STAMP - 0.014, STAMP, t) - smoothstep(STAMP, STAMP + 0.06, t)
	var body := Pose.named(&"rest").copy()
	body.lean = 0.12 * work - 0.12 * high + 0.07 * impact
	body.head = Vector2(0.21 * work - 0.15 * wait, -0.12 * write + 0.24 * wait)
	body.side = 0.17 * high - 0.06 * write
	body.lead_elbow = Vector3(-0.9, 0.25, -0.72)
	body.off_elbow = Vector3(0.9, 0.25, -0.72)
	var seat := _seat(home, -0.15 - 0.48 * reach, work)
	var tip := _strokes(t, write, wait)
	var hold := Vector3(-0.06, 0.19, -0.23)
	var rest := Vector3(0.34, 0.0, 0.22)
	_seal.position = rest.lerp(MARK, reach) + Vector3(0.08, 0.245, -0.18) * high
	_print.visible = t >= STAMP
	_flaps[0].rotation.z = -PI * smoothstep(FOLD - 0.02, 0.63, t)
	_flaps[1].rotation.z = PI * fold
	if t < FOLD:
		body.off = body.off.lerp(Vector3(-0.21, -0.20, 0.86), work)
		pose.call(_run.id, seat, basis.z, body, "", transform * (tip + hold), work, &"hand")
	else:
		var turn := sin(PI * fold)
		body.lead = body.lead.lerp(Vector3(-0.28 + 0.48 * fold, -0.19 + 0.42 * turn, 0.78), work)
		var grab := Vector3(0.0, 0.117, -0.067)
		var edge := PAGE + Vector3(0.27, 0.044, -0.19) + _flaps[1].basis.x * 0.18
		var hand := edge.lerp(_seal.position + grab, smoothstep(0.63, 0.67, t))
		pose.call(_run.id, seat, basis.z, body, "", transform * hand, work, &"off")
		_seal.position = _seal.position.lerp(to_local(person.limb(&"off")[1]) - grab, high)
	_brush.position = tip
	var axis := (to_local(person.limb(&"hand")[1]) - tip).normalized()
	_brush.quaternion = Quaternion(UP, Vector3.LEFT).slerp(Quaternion(UP, axis), write)
	focus = transform * Vector3(-0.31, 0.19, 0.03 + 0.19 * fold)
	size = 3.48 - 0.60 * work - 0.39 * fold - 0.24 * impact


## Three short columns grow behind the nib. Lift clear between columns.
func _strokes(t: float, write: float, wait: float) -> Vector3:
	var flow := 3.0 * clampf((t - WRITE) / (0.47 - WRITE), 0.0, 1.0)
	var nib := Vector3.ZERO
	for i: int in 3:
		var ink := _ink[i]
		var down := smoothstep(0.0, 0.76, flow - i)
		var across := smoothstep(0.76, 1.0, flow - i)
		ink.visible = down > 0.0
		ink.scale.z = maxf(0.001, down)
		if flow >= i:
			nib = PAGE + ink.position + Vector3(-0.15 * across, 0.018 + 0.09 * sin(PI * across), -0.29 * down * (1.0 - across))
	nib += Vector3(0.0, 0.095, -0.12) * wait + UP * 0.065 * sin(PI * write)
	return Vector3(-0.70, 0.032, 0.075).lerp(nib, write)


func _part(label: String, parent: Node3D) -> Node3D:
	var part := Node3D.new()
	part.name = label
	parent.add_child(part)
	return part


func _make_props() -> void:
	var s := Shapes.new()
	if _case.is_finite():
		var paste := _part("InkCase", self)
		paste.position = _case
		s.box(paste, UP * 0.052, Vector3(0.366, 0.104, 0.246), "492c25")
		s.box(paste, UP * 0.102, Vector3(0.368, 0.018, 0.248), "be924c")
		s.box(paste, UP * 0.112, Vector3(0.30, 0.014, 0.19), "a62b1e")
	if _run.act == &"stay_block":
		_block = _part("Block", self)
		s.box(_block, Vector3.ZERO, Vector3(0.50, 0.14, 0.205), "87381e")
		s.box(_block, UP * 0.059, Vector3(0.48, 0.034, 0.188), "a95528")
		for side: float in [-0.19, 0.19]:
			s.box(_block, Vector3(side, 0, 0), Vector3(0.018, 0.148, 0.21), "d09648")
	else:
		_paper(s)
		_brush = _part("Brush", self)
		s.box(_brush, UP * 0.34, Vector3(0.052, 0.49, 0.052), "ca8a3e")
		s.box(_brush, UP * 0.13, Vector3(0.064, 0.053, 0.064), "43322a")
		s.box(_brush, UP * 0.066, Vector3(0.057, 0.081, 0.057), "d1b593")
		s.box(_brush, UP * 0.021, Vector3(0.035, 0.042, 0.035), "211e20")
		_seal = _part("Seal", self)
		s.box(_seal, UP * 0.022, Vector3(0.235, 0.044, 0.235), "b22216")
		s.box(_seal, UP * 0.077, Vector3(0.249, 0.074, 0.249), "b17c32")
		s.box(_seal, UP * 0.143, Vector3(0.105, 0.098, 0.096), "744023")
		s.box(_seal, UP * 0.208, Vector3(0.168, 0.071, 0.114), "ecb74d")
	s.flush()


func _paper(s: Shapes) -> void:
	var sheet := _part("Letter", self)
	sheet.position = PAGE
	s.box(sheet, Vector3.ZERO, Vector3(0.54, 0.014, 0.53), "fbebc8")
	for side: int in [-1, 1]:
		var flap := _part("Fold%d" % side, sheet)
		flap.position = Vector3(side * 0.27, 0.008, 0.0)
		s.box(flap, Vector3(side * 0.135, -0.007, 0.0), Vector3(0.27, 0.014, 0.53), "f7e4b8")
		_flaps.append(flap)
	for i: int in 3:
		var line := _part("Ink%d" % i, sheet)
		line.position = Vector3(0.15 - i * 0.15, 0.010, 0.145)
		for j: int in 3:
			var w := 0.035 + 0.024 * ((i + j) % 2)
			s.box(line, Vector3(0, 0, -0.05 - j * 0.099), Vector3(w, 0.005, 0.078), "362b24")
		_ink.append(line)
	_print = _part("Vermilion", self)
	_print.position = MARK
	s.box(_print, Vector3.ZERO, Vector3(0.225, 0.006, 0.225), "be2116")
	s.box(_print, UP * 0.004, Vector3(0.174, 0.005, 0.174), "ffdfaa")
	for i: int in 3:
		s.box(_print, Vector3((i - 1) * 0.054, 0.008, 0), Vector3(0.034, 0.005, 0.135), "be2116")
