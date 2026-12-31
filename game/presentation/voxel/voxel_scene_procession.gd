extends Node3D

## A reading answered from behind a gate. Each line can be the first one
## actually drawn. Keep the reader's hands, the hinges and the whole file on
## that line's clock, including a pause or a cut straight to the last line.
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Pose := preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const UP := Vector3.UP
const UNWRAP: float = 0.35
const TURN: float = 0.68
const FLIP: float = 0.42
const LAST_KNOCK: float = 0.93
const HINGE: float = 0.34
const CROSS: Array[float] = [0.09, 0.22, 0.38, 0.53]
const CRACK: float = 0.46

var pose: Callable
var focus := Vector3.INF
var size: float = 0.0
var impact: float = 0.0
var book: Node3D
var gate: Node3D
var walkers: Array[Person] = []
var mallet: Node3D
var _run: WorldMapStaging.Run
var _front: Vector3
var _across: Vector3
var _side: float
var _cover: Node3D
var _page: Node3D
var _wrap: Node3D
var _doors: Array[Node3D] = []
var _light: OmniLight3D
var _occlusion: VoxelOcclusion
var _show: Dictionary


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	var current := stage.reading if live else null
	var actor: Node3D = view.actors.get(current.id) if current != null else null
	var person := actor.get_child(0) as Person if is_instance_valid(actor) and actor.get_child_count() > 0 else null
	if person == null or person.limp > 0.0 or not person.stone.is_empty() or not current.spot.is_finite():
		current = null
	if _run != null and (current == null or current.id != _run.id or current.spot != _run.spot):
		_clear()
	if current == null:
		return
	if _run == null:
		var right := view.camera.basis.x.normalized()
		_front = right.cross(UP)
		var mark := VoxelMapGeometry.point(current.spot)
		_side = 1.0 if (mark - actor.position).dot(right) > 0.0 else -1.0
		_across = _side * right
		_make_book()
		_make_gate(view, mark)
	var at_gate := current.act in [&"part_gate", &"file_out"]
	var was_at_gate := _run != null and _run.act in [&"part_gate", &"file_out"]
	var cut := (at_gate and not was_at_gate) or (current != _run and current.act == &"welcome")
	_run = current
	var t := current.progress()
	var home := actor.position
	if current.act == &"welcome":
		# Centre the group in the lane of the gate; stay out of the verge
		# on either camera even when the speaker began well off that axis.
		var road := (home - gate.position).dot(gate.basis.z)
		home = gate.transform * Vector3(-_side * 1.34, home.y, road - 4.8)
	if cut:
		_release()
	if _occlusion == null and not at_gate:
		_clear_way(view, actor, home, current.act == &"welcome")
	_read(home, person, t)
	if at_gate or current.act == &"welcome":
		_open(t)
	if current.act in [&"file_out", &"welcome"]:
		if walkers.is_empty():
			_cast(SceneStage.part("file_out"))
		_descend(home, t)
	if cut:
		# Reverse shot, then an ellipsis down the road. Never race a little
		# figure the whole distance between the gate and the reader.
		view.cut_to_anchor(focus)


func _clear() -> void:
	_release()
	for part: Node in get_children():
		part.queue_free()
		remove_child(part)
	_doors.clear()
	walkers.clear()
	book = null
	gate = null
	mallet = null
	_light = null
	_run = null


## A crow circling high over the road can cross the book or a child's face.
## Limit the cutaway to the people in the shot, never the whole road.
func _clear_way(view: WorldVoxelView, actor: Node3D, home: Vector3, welcome: bool) -> void:
	if not view.occlusion.show.is_empty() or not is_instance_valid(view.geometry) or not is_instance_valid(view.geometry.ambience):
		return
	var centre := home + _across * (1.76 if welcome else 0.18)
	var frame := Transform3D(Basis(UP.cross(_front), UP, _front), centre)
	var half := 2.52 if welcome else 0.83
	var depth := 1.74 if welcome else 1.36
	_occlusion = view.occlusion
	_occlusion.hold_show(global_transform * frame, Rect2(-half, -1.1, 2.0 * half, depth), 0.42 if welcome else 0.88, 1.89, [actor])
	_occlusion.lend_figure(view.geometry.ambience)
	_show = _occlusion.show


func _release() -> void:
	if _occlusion != null and is_same(_occlusion.show, _show):
		_occlusion.clear_show()
	_occlusion = null


func _exit_tree() -> void:
	_release()


func _part(parent: Node3D, label: String) -> Node3D:
	var part := Node3D.new()
	part.name = label
	parent.add_child(part)
	return part


func _make_book() -> void:
	var s := Shapes.new()
	book = _part(self, "Book")
	_cover = _part(book, "Binding")
	_page = _part(book, "TurningPage")
	_wrap = _part(book, "Oilcloth")
	_wrap.position = Vector3(_side * 0.39, 0.083, 0)
	s.box(_wrap, Vector3(-_side * 0.21, 0, 0), Vector3(0.42, 0.035, 0.53), "945923")
	s.box(_wrap, Vector3(-_side * 0.37, 0.001, 0), Vector3(0.034, 0.041, 0.54), "e6b962")
	s.box(_wrap, Vector3(-_side * 0.21, 0, 0), Vector3(0.43, 0.048, 0.029), "582920")
	s.box(book, Vector3(_side * 0.19, -0.081, 0), Vector3(0.39, 0.035, 0.526), "a76d31")
	for sheet: Node3D in [book, _cover, _page]:
		var side := _side if sheet == book else -_side
		var mid := Vector3(side * 0.187, 0, 0)
		if sheet != _page:
			s.box(sheet, mid - UP * 0.056, Vector3(0.38, 0.022, 0.51), "25415b")
			s.box(sheet, mid - UP * 0.028, Vector3(0.36, 0.044, 0.48), "c69655")
		s.box(sheet, mid, Vector3(0.36, 0.013, 0.478), "ffeaba")
		for i: int in 5:
			var x := side * (0.055 + 0.061 * i)
			for j: int in 3:
				var length := 0.072 - 0.014 * ((i + j) % 3)
				s.box(sheet, Vector3(x, 0, 0.15 - j * 0.092), Vector3(0.018, 0.018, length), "553623")
		s.box(sheet, mid + Vector3(side * 0.10, 0, -0.15), Vector3(0.066, 0.02, 0.055), "a03524")
	_page.position.y = 0.025
	s.flush()


func _read(at: Vector3, person: Person, t: float) -> void:
	var unpack := t if _run.act == &"unpack_book" else 1.0
	var lift := smoothstep(0.11, UNWRAP, unpack)
	var open := smoothstep(0.55, 0.80, unpack)
	var turn := smoothstep(TURN, 0.92, unpack)
	var chant := t if _run.act == &"chant" else (0.0 if _run.act == &"unpack_book" else 1.0)
	var welcome := t if _run.act == &"welcome" else 0.0
	var lower := smoothstep(0.03, 0.52, welcome)
	var beckon := smoothstep(0.25, 0.66, welcome) - 0.48 * smoothstep(0.75, 1.0, welcome)
	# Read a column, raise his eyes to give its meaning, turn the leaf and
	# repeat. At the last knock he stops and listens without closing the book.
	var flip := smoothstep(FLIP - 0.03, FLIP + 0.05, chant)
	var down := smoothstep(0.0, 0.07, chant) - smoothstep(0.15, 0.24, chant)
	down += smoothstep(0.35, FLIP, chant) - smoothstep(0.56, 0.66, chant)
	down += smoothstep(0.74, 0.81, chant) - smoothstep(0.87, LAST_KNOCK, chant)
	down += smoothstep(0.28, 0.53, unpack) - smoothstep(0.81, 1.0, unpack)
	var tell := smoothstep(0.18, 0.26, chant) - smoothstep(0.31, 0.39, chant)
	tell += smoothstep(0.60, 0.69, chant) - smoothstep(0.70, 0.80, chant)
	var reach := sin(PI * lift)
	var finger := sin(PI * turn) + sin(PI * flip)
	var face := (_across + _front * (0.56 - 0.44 * open + 0.19 * lower)).normalized()
	var body := Pose.named(&"rest").copy()
	body.lean = 0.12 * down + 0.19 * reach + 0.22 * beckon
	body.turn = _side * (0.29 * (1.0 - lift) + 0.16 * finger + 0.14 * beckon)
	body.head = Vector2(0.38 * down - 0.12 * open + 0.34 * lower, _side * (0.33 * open - 0.27 * lower - 0.38 * down))
	body.hip.y = -0.11 * beckon
	var near := Vector3(-_side * 0.13, 0.42, -0.68).lerp(Vector3(_side * 0.16, -0.28, 0.82), lift)
	near += Vector3(-_side * 0.69, 0.48, 0) * reach
	near += Vector3(_side * 0.55, 0.61, -0.12) * finger
	near = near.lerp(Vector3(-_side * 0.24, 0.36, 0.84), tell)
	near = near.lerp(Vector3(-_side * 0.34, -0.61, 0.28), lower)
	near = near.lerp(Vector3(_side * 0.18, 0.01, 0.99), beckon)
	var far := Vector3(-_side * 0.17, -0.32, 0.82).lerp(Vector3(0, -0.84, 0.44), lower)
	body.lead = near if _side > 0.0 else far
	body.off = far if _side > 0.0 else near
	pose.call(_run.id, at, face, body)
	var hand := to_local(person.limb(&"hand" if _side > 0.0 else &"off")[1])
	var palm := to_local(person.limb(&"off" if _side > 0.0 else &"hand")[1])
	book.basis = Basis(UP.cross(face), UP, face) * Basis(Vector3.RIGHT, -1.39 + 1.15 * lift + 0.28 * lower)
	var spine := palm + book.basis * Vector3(-_side * 0.27, 0.102, 0.064)
	book.position = (hand - book.basis * Vector3(_side * 0.19, 0.07, 0.16)).lerp(spine, lift)
	_wrap.rotation.z = -_side * 4.58 * smoothstep(UNWRAP, 0.57, unpack)
	_cover.rotation.z = -_side * lerpf(PI, 0.04, open * (1.0 - lower))
	_page.visible = open > 0.25 and lower < 0.75
	_page.rotation.z = -_side * lerpf(PI, 0.04, (turn - flip) * (1.0 - lower))
	focus = at + UP * 1.17 + _across * 0.17
	size = 3.68 - 1.03 * lift + 0.75 * open + 0.63 * chant - 0.56 * sin(PI * flip)


## Fit the temporary shutters just inside the existing open pair. The main
## portal of the nearest gatehouse supplies the wall plane and outward axis.
func _make_gate(view: WorldVoxelView, mark: Vector3) -> void:
	gate = _part(self, "Gate")
	gate.position = mark
	var best := INF
	var opening := 0.0
	for house: Dictionary in view.layout.get("buildings", []):
		var portals: Array = house.get("portals", [])
		if not house.get("gatehouse", false) or portals.is_empty() or not view.geometry.portal_frames.has(portals[0]):
			continue
		var frame: Transform3D = view.geometry.portal_frames[portals[0]]
		var gap := mark.distance_to(frame.origin)
		if gap < best:
			best = gap
			gate.transform = frame.orthonormalized()
			# Same opening-to-height ratio as VoxelArchitecture._gatehouse.
			opening = 0.55 * float(house.get("height", 5.8))
	if opening <= 0.0:
		return
	var span := opening * 0.5 - 0.12
	var height := opening * 0.96 - 0.23
	var s := Shapes.new()
	for side: float in [-1.0, 1.0]:
		var door := _part(gate, "Left" if side < 0.0 else "Right")
		door.position = Vector3(side * span, height * 0.5 + 0.21, 0)
		_doors.append(door)
		var middle := -side * span * 0.5
		s.box(door, Vector3(middle, 0, 0), Vector3(span, height, 0.106), "29202a")
		for row: int in 5:
			var y := (row - 2) * height * 0.18
			s.box(door, Vector3(middle, y, 0.059), Vector3(span, 0.13, 0.027), "442927")
			for i: int in 5:
				var x := -side * (i + 0.5) * span / 5.0
				s.box(door, Vector3(x, y, 0.083), Vector3(0.068, 0.073, 0.042), "c89955")
		s.box(door, Vector3(-side * (span - 0.032), 0, 0.061), Vector3(0.063, height, 0.062), "6a4330")
	s.flush()
	if GraphicsQuality.stage_lights():
		_light = OmniLight3D.new()
		_light.set_meta(&"own_energy", true)
		_light.light_color = Color("ffad58")
		_light.omni_range = 2.75
		_light.light_energy = 0.0
		_light.position = Vector3(0, 0.72, -0.13)
		gate.add_child(_light)


func _open(t: float) -> void:
	var part := smoothstep(HINGE, 0.76, t) if _run.act == &"part_gate" else 1.0
	var wide := smoothstep(0.0, 0.115, t) if _run.act == &"file_out" else (1.0 if _run.act == &"welcome" else 0.0)
	for door: Node3D in _doors:
		door.rotation.y = -signf(door.position.x) * (CRACK * part + 0.79 * wide)
	if _light != null:
		_light.light_energy = 2.25 * part * (1.0 - wide * 0.72)
	focus = gate.transform * Vector3(0, 1.12, 0.55)
	size = 5.5 - 1.35 * part


func _cast(look: Dictionary) -> void:
	for i: int in CROSS.size():
		var last := i == CROSS.size() - 1
		var card := PersonLooks.card(String(look["leader" if last else "pupil"])).duplicate()
		if not last:
			card["height"] = "child"
			card["coat"] = ["28232b", "1f222c", "2a2423"][i]
		var person := Person.new()
		person.configure(card)
		add_child(person)
		person.set_detail(true)
		person.take_guard("")
		person._process(0.0)
		person.set_process(false)
		if not last:
			person.scale *= 0.93 + i * 0.06
		walkers.append(person)
	mallet = _part(self, "Mallet")
	var s := Shapes.new()
	s.box(mallet, UP * 0.14, Vector3(0.057, 0.55, 0.057), "b16b37")
	s.box(mallet, UP * 0.30, Vector3(0.066, 0.043, 0.066), "efd080")
	s.box(mallet, UP * 0.43, Vector3(0.16, 0.14, 0.16), "793623")
	s.box(mallet, UP * 0.43, Vector3(0.125, 0.19, 0.125), "9b482a")
	s.flush()


func _descend(home: Vector3, t: float) -> void:
	var welcome := _run.act == &"welcome"
	for i: int in walkers.size():
		var person := walkers[i]
		var age := t - CROSS[i]
		person.visible = welcome or age > -0.092
		if not person.visible:
			continue
		if welcome:
			_arrive(i, home, t)
		else:
			_cross(i, age)
	var leader := walkers.back() as Person
	mallet.visible = leader.visible
	if leader.visible:
		mallet.position = to_local(leader.limb(&"off" if _side > 0.0 else &"hand")[1])
		var tilt := Basis(Vector3.RIGHT, 0.62 + 0.67 * t) if welcome else Basis(Vector3.BACK, -_side * 1.04)
		mallet.basis = leader.basis * tilt
	if welcome:
		focus = home + _across * 1.64 + UP * 0.83 - _front * 0.21
		size = 5.10 - 1.44 * smoothstep(0.0, 0.87, t)
	else:
		var follow := smoothstep(0.10, 0.48, t)
		var hold := smoothstep(0.61, 0.94, t)
		focus += gate.basis.z * (1.82 * follow) - UP * (0.36 * follow)
		if leader.visible:
			focus = focus.lerp(mallet.position + UP * 0.20, hold)
		size += 1.48 * follow - 2.84 * hold


func _cross(i: int, age: float) -> void:
	# The first child tests the sill and peers back before taking the next
	# step. The others follow at their own intervals. Feet follow distance.
	var pause := smoothstep(0.06, 0.14, age) if i == 0 else 0.0
	var hesitate := pause * (1.0 - smoothstep(0.14, 0.22, age))
	var along := 9.75 * age - 0.56 * pause
	var lane := -0.45 if i % 2 == 0 else 0.26
	# Emerge on the far side of the opening to clear the nearer lantern.
	var x := _side * lerpf(-0.38, lane, smoothstep(0.62, 1.82, along)) * smoothstep(-0.57, 0.0, along)
	var y := 0.23 * (1.0 - smoothstep(0.0, 0.45, along))
	var at := gate.transform * Vector3(x, y, along)
	var face := gate.basis.z.rotated(UP, _side * (-0.12 + 1.04 * hesitate))
	_walk(i, at, face, along, 1.0 - hesitate, hesitate, 0.0)


func _arrive(i: int, home: Vector3, t: float) -> void:
	var step := smoothstep(0.0, 0.42 + 0.13 * i, t)
	var look := smoothstep(0.53 + 0.066 * i, 0.83 + 0.053 * i, t)
	var start := _across - _front * 0.42
	var place := Vector2(1.36 + 0.76 * i, -0.89 if i % 2 else 0.04)
	var at := home + _across * place.x + _front * place.y + start * (1.0 - step)
	var face := at.direction_to(home - _across * 0.32 + _front * 0.37)
	_walk(i, at, face, step, sin(PI * step), 0.0, look)


func _walk(i: int, at: Vector3, face: Vector3, along: float, moving: float, pause: float, look: float) -> void:
	var last := i == walkers.size() - 1
	var stride := along * TAU / (1.17 if last else 0.92)
	var swing := sin(stride) * moving
	var lift := cos(stride) * moving
	var body := Pose.named(&"rest").copy()
	body.foot_lead += Vector3(0, maxf(lift, 0.0) * 0.12, swing * 0.26)
	body.foot_off += Vector3(0, maxf(-lift, 0.0) * 0.12, -swing * 0.26)
	body.lean = 0.10 * moving + 0.13 * pause
	body.turn = 0.13 * swing
	body.head = Vector2(0.18 - (0.19 if last else 0.42) * look, _side * 0.86 * pause)
	if last:
		var grip := Vector3(-_side * 0.19, -0.28 - 0.42 * look, 0.78)
		if _side > 0.0:
			body.off = grip
		else:
			body.lead = grip
	else:
		# Only the first child fully lets go of the clasped hands.
		var loosen := look * (1.0 - 0.42 * i)
		var clasp := -0.45 - 0.082 * i
		body.lead = Vector3(0.57, clasp, 0.57 - swing * 0.075).lerp(body.lead, loosen)
		body.off = Vector3(-0.54, clasp - 0.04, 0.56 + swing * 0.075).lerp(body.off, loosen)
	var person := walkers[i]
	person.position = at
	person.rotation.y = atan2(face.x, face.z)
	person.seize_pose(body)
	person.show_pose()
