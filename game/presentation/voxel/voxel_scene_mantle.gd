extends Node3D

## The hem stays in both hands between the two lines. Every fold, cinder and
## flake follows the same page clock, including on a pause or a skipped line.
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Pose := preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const UP := Vector3.UP
const OPEN: float = 0.72
const HIT: float = 1.54
const IGNITE: float = 0.24
const ASH: float = 4.56
const COLUMNS: int = 29
const ROWS: int = 18

var pose: Callable
var focus := Vector3.INF
var size: float = 0.0
var impact: float = 0.0
var _run: WorldMapStaging.Run
var _cloth: Blocks
var _flame: Blocks
var _embers: Blocks
var _ash: Blocks
var _lamp: OmniLight3D
var _silk: Color
var _trim: Color
var _sash: Color
var _accent: Color


class Blocks extends MultiMeshInstance3D:
	var count: int = 0

	func _init(label: String, capacity: int, lit: bool = false) -> void:
		name = label
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		if not lit:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material_override = material
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = BoxMesh.new()
		multimesh.use_colors = true
		multimesh.instance_count = capacity

	func put(at: Vector3, span: Vector3, colour: Color, turn: Basis = Basis.IDENTITY) -> void:
		multimesh.set_instance_transform(count, Transform3D(turn * Basis.from_scale(span), at))
		multimesh.set_instance_color(count, colour.srgb_to_linear())
		count += 1

	func finish() -> void:
		multimesh.visible_instance_count = count
		count = 0


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	impact = 0.0
	var held := stage.mantle if live else null
	var burn := -1.0
	if held != null:
		for take: WorldMapStaging.Run in stage.takes():
			if take.act == &"burn_mantle":
				burn = take.elapsed
		if held.elapsed < 0.0 or (burn < 0.0 and not stage.takes().has(held)):
			held = null
	var actor: Node3D = view.actors.get(held.id) if held != null else null
	var person := actor.get_child(0) as Person if is_instance_valid(actor) and actor.get_child_count() > 0 else null
	if person == null or person.limp > 0.0 or not person.stone.is_empty() or not held.spot.is_finite():
		held = null
	if _run != null and _run != held:
		for part: Node in get_children():
			part.queue_free()
			remove_child(part)
		_run = null
		_lamp = null
	if held == null:
		return
	if _run == null:
		_run = held
		_make(VoxelItemLook.look(held.action.item))
	_block(view, actor, person, burn)


func _make(look: Dictionary) -> void:
	_silk = Color(String(look.get("cloth", "e1e3e4")))
	_trim = Color(String(look.get("trim", "94a2aa")))
	_sash = Color(String(look["sash"])) if look.has("sash") else _trim
	_accent = Color(String(look["accent"])) if look.has("accent") else _trim
	_cloth = Blocks.new("Cloth", COLUMNS * ROWS, true)
	_flame = Blocks.new("Flame", 9 * 18)
	_embers = Blocks.new("Embers", COLUMNS * 2)
	_ash = Blocks.new("Ash", COLUMNS * ROWS)
	add_child(_cloth)
	add_child(_flame)
	add_child(_embers)
	add_child(_ash)
	if GraphicsQuality.stage_lights():
		_lamp = OmniLight3D.new()
		_lamp.set_meta(&"own_energy", true)
		_lamp.omni_range = 1.46
		_lamp.light_color = Color("ff7836")
		add_child(_lamp)


## Cross in front of the player, plant one foot and give ground on contact.
## Leave room for the cloth between the bearer and the source of the fire.
func _block(view: WorldVoxelView, actor: Node3D, person: Person, burn: float) -> void:
	var player_id := view.map.player_body.character_id
	var player: Node3D = view.actors[player_id]
	var helping := player_id != _run.id
	var origin := player.position
	var fire := VoxelMapGeometry.point(_run.spot, 1.82)
	var right := view.camera.basis.x.normalized()
	var front := right.cross(UP)
	var across := right if (fire - origin).dot(right) >= 0.0 else -right
	var face := across * 0.8 + front * 0.6
	var t := minf(_run.elapsed, _run.seconds)
	var step := smoothstep(0.02, OPEN, t)
	# The first blast is a parry. Lower the intact hem before combat,
	# keeping the bearer in front. The last blast keeps it up for ignition.
	var lower := smoothstep(HIT + 0.83, _run.seconds, t) if _run.action.look == &"parry" else 0.0
	var spread := smoothstep(0.32, OPEN + 0.26, t) - lower
	var push := smoothstep(HIT, HIT + 0.29, t)
	var recoil := push - smoothstep(HIT + 0.34, HIT + 1.16, t)
	var release := smoothstep(ASH, ASH + 0.99, burn)
	var reach := step - release
	var stop := origin + face * (0.73 if helping else 0.27)
	var gap := (stop - fire).slide(UP)
	stop += gap.normalized() * maxf(0.0, 3.28 - gap.length())
	_make_space(view, stop, across, front, reach)
	var foot := actor.position.lerp(stop - face * (0.28 * push + 0.13 * recoil), reach)
	var stride := sin(PI * step) + sin(PI * release)
	var body := Pose.named(&"rest").copy()
	body.foot_lead = Vector3(-0.21, 0.18 * stride, 0.27 * reach)
	body.foot_off = Vector3(0.21, 0.16 * sin(PI * push), -0.28 * reach)
	body.heel_off = 0.54 * stride
	body.hip.y = -0.08 * reach - 0.11 * recoil
	body.lean = 0.24 * stride + 0.12 * reach - 0.30 * recoil
	body.head.x = 0.23 * (step - spread) + 0.15 * recoil + 0.37 * smoothstep(0.0, 1.0, burn) - 0.20 * release
	body.turn = 0.4 * stride - 0.08 * reach
	var lift := smoothstep(0.08, OPEN + 0.12, t) - release - lower
	body.lead = body.lead.lerp(Vector3(0.55 - 1.10 * spread, 0.43 - 0.29 * recoil, 0.69), lift)
	body.off = body.off.lerp(Vector3(-0.59 + 1.11 * spread, 0.29 - 0.23 * recoil, 0.75), lift)
	pose.call(_run.id, foot, face, body)
	if helping:
		var aside := stop - across * 1.67 - front * 0.61
		var shelter := origin.lerp(aside - face * 0.34 * push, reach)
		var brace := Pose.named(&"rest").copy()
		brace.lean = 0.09 * reach - 0.16 * recoil
		brace.hip.y = -0.07 * reach
		brace.foot_off = Vector3(0.18, 0.16 * stride, -0.24 * reach)
		brace.head.x = body.head.x * 0.68
		brace.lead = brace.lead.lerp(Vector3(0.32, 0.18, 0.68), recoil)
		pose.call(player_id, shelter, face, brace)
	# The entire fan hangs from the posed wrists, including on a reverse angle.
	basis = Basis(UP.cross(face), UP, face)
	position = get_parent_node_3d().to_local(person.limb(&"both")[1]) + face * 0.045
	var hand := to_local(person.fist(1)) + Vector3.BACK * 0.045
	var pressure := smoothstep(HIT, HIT + 0.14, t) - smoothstep(HIT + 0.14, HIT + 0.65, t)
	var open := smoothstep(0.23, 0.48, t) - lower
	var clock := t + maxf(0.0, burn)
	_folds(hand, open, spread, pressure, clock, burn)
	_wave(transform.affine_inverse() * fire, t)
	_cloth.finish()
	_flame.finish()
	_embers.finish()
	_ash.finish()
	impact = smoothstep(HIT - 0.055, HIT, t) - smoothstep(HIT, HIT + 0.31, t)
	var close := smoothstep(0.6, 2.75, t)
	var trace := smoothstep(0.0, 1.37, burn) - smoothstep(ASH - 0.68, ASH + 0.82, burn)
	focus = foot + UP * (0.96 - 0.09 * trace) + face * (0.16 + 0.46 * trace)
	focus += (fire - focus).limit_length(3.6) * (0.25 * (1.0 - close))
	focus -= across * (0.37 * close * (1.0 - trace) if helping else 0.0)
	size = 5.18 - close - 0.47 * impact - 0.68 * trace + 0.68 * release


## The person who just delivered a blow may be standing where the cloth
## will open. Step clear with the bearer, leaving the line of fire empty.
func _make_space(view: WorldVoxelView, stop: Vector3, across: Vector3, front: Vector3, amount: float) -> void:
	var distance := 2.76
	for id: StringName in view.actors:
		if id == _run.id or id == view.map.player_body.character_id:
			continue
		var actor := view.actors[id]
		var offset := actor.position - stop
		var x := offset.dot(across)
		var z := offset.dot(front)
		if not actor.visible or x < -1.75 or x > 1.85 or z < -0.46 or z > 2.86:
			continue
		var target := stop - across * distance + front * 1.08
		distance += 1.16
		var at := actor.position.lerp(target, amount)
		var stride := sin(amount * TAU)
		var body := Pose.named(&"rest").copy()
		body.foot_off = Vector3(0.17, 0.16 * maxf(stride, 0.0), -0.21 * stride)
		body.foot_lead = Vector3(-0.17, 0.16 * maxf(-stride, 0.0), 0.21 * stride)
		body.lean = -0.08 * absf(stride)
		pose.call(id, at, across + front * 0.23, body)


## A dark core with violet edges. After the first touch the stream parts
## along the cloth and blows out past the corners. It cannot pass the wearer.
func _wave(source: Vector3, t: float) -> void:
	if t < OPEN or t > HIT + 1.09:
		return
	var contact := Vector3(0, -0.56, 0.25)
	# From the reverse side the source can be directly behind the bearer.
	# Curve around the shoulder so the blast still meets the outside of the fold.
	var sweep := 1.26 * (1.0 - smoothstep(0.0, 1.9, source.z))
	for i: int in 9:
		var side := -1.0 if i % 2 == 0 else 1.0
		for j: int in 18:
			var tail := j / 17.0
			var age := t - HIT - 0.41 * tail - 0.017 * i
			if age < OPEN - HIT or age >= 0.54:
				continue
			var flight := clampf(1.0 + age / (HIT - OPEN), 0.0, 1.0)
			var part := maxf(age, 0.0) / 0.54
			var where := source.lerp(contact, flight)
			var curl := sin(i * 5.13 + tail * 10.0 - t * 15.0)
			var angle := i * 2.4 + 2.8 * flight + 0.36 * curl
			var radius := 0.0 if i == 0 else 0.17 + 0.16 * curl + 0.067 * tail
			where.z += sweep * sin(PI * flight)
			where.y += 0.37 * sin(PI * flight) + 0.11 * sin(t * 10.0 - tail * 5.0)
			where += Vector3(cos(angle), sin(angle), 0) * radius
			where += Vector3(side * 1.44, 0.72 * part + 0.11 * curl, 0.27) * part
			var span := (0.36 if i == 0 else 0.18 - 0.08 * curl) * (1.0 - 0.75 * tail) * (1.0 - part)
			var tip := (0.63 if i >= 6 else 0.07) * (0.57 + 0.43 * curl)
			var tint := Color("0b0713").lerp(Color("bf84ec"), tip + 0.35 * part + 0.15 * tail)
			_flame.put(where, Vector3(span, span * (1.25 + 0.51 * curl), span), tint)


## A short cross collar, a woven band and cloud curls along the hem. The
## edges pull back under pressure while the centre bows toward the hands.
func _folds(hand: Vector3, open: float, spread: float, pressure: float, clock: float, burn: float) -> void:
	if _lamp != null:
		_lamp.light_energy = 1.25 * (smoothstep(IGNITE, IGNITE + 0.26, burn) - smoothstep(ASH - 0.24, ASH, burn))
		_lamp.position = Vector3(0, -0.97 + smoothstep(IGNITE, ASH, burn), 0.34)
	if open <= 0.0 or burn >= ASH + 1.0:
		return
	var drop := minf(1.06, position.y - 0.10) * open
	for i: int in COLUMNS:
		var u := 2.0 * i / (COLUMNS - 1) - 1.0
		var edge := absf(u)
		var ripple := sin(17.0 * u + 3.1 * clock)
		var pleat := cos(7.0 * PI * u + 0.29 * ripple)
		var top := hand * u - UP * (0.06 * (1.0 - edge))
		var bow := 0.38 * spread - 0.27 * pressure
		var hem := Vector3(u * spread * 0.57, -drop * (1.0 - 0.21 * edge * edge), bow - 0.28 * edge * spread)
		hem.y += 0.043 * ripple + 0.11 * pressure
		var ignition := IGNITE + 0.32 * edge + 0.11 * absf(sin(u * 28.56))
		var end := ASH - 0.38 * (1.0 - edge) - 0.13 * absf(sin(i * 2.13))
		var level := (burn - ignition) / (end - ignition)
		var fold := Vector3(0, 0, 0.039 * pleat * spread)
		var width := 2.0 / (COLUMNS - 1)
		if level >= 0.0 and level < 1.0:
			var line := top + hem * (1.0 - level) + fold
			var flicker := sin(clock * 21.0 + i * 3.9)
			var height := 0.11 + 0.072 * flicker
			var amount := width * (hand.x + 0.57 * spread * (1.0 - level) + 0.12)
			_embers.put(line, Vector3(amount, 0.065, 0.15), Color("ffb142"))
			_embers.put(line + UP * height * 0.5, Vector3(amount * 0.7, height, 0.13), Color("ed5322"))
		for row: int in ROWS:
			var v := (row + 0.5) / ROWS
			var at := top + hem * (1.0 - v) + fold
			if level >= v:
				_flake(at, row * COLUMNS + i, (level - v) * (end - ignition))
				continue
			var colour := _weave(i, row, edge).darkened(0.07 * (1.0 - pleat))
			if v - level < 0.094:
				colour = colour.lerp(Color("64321d"), 1.0 - (v - level) / 0.094)
			var span := width * (hand.x + 0.57 * spread * (1.0 - v) + 0.09)
			_cloth.put(at, Vector3(span, drop / ROWS + 0.024, 0.088), colour)


func _weave(i: int, row: int, edge: float) -> Color:
	if row == 0 or row == 11 or edge >= 0.99:
		return _sash.darkened(0.17)
	if row <= 2 or row == 10 or absf(edge - (row - 11) * 0.075) < 0.073:
		return _trim.darkened(0.08)
	if row == 4 + roundi(1.28 * sin(i * 0.93)):
		return _accent
	return _silk


## Flakes spin free at the height of the fire line. A few catch an updraft
## before falling, cooling from amber to grey as they go.
func _flake(at: Vector3, seed_index: int, age: float) -> void:
	var flutter := sin(seed_index * 13.71)
	var life := age / (0.80 + 0.17 * flutter)
	if life >= 1.0 or seed_index % 3 == 0:
		return
	var drift := cos(seed_index * 3.97)
	at.x += life * (0.34 * flutter + 0.07 * sin(life * TAU))
	at.y += (0.12 + 0.48 * drift) * life - 0.81 * life * life
	at.z += (0.32 + 0.36 * flutter) * life
	at.y = maxf(at.y, 0.018 - position.y)
	var turn := Basis.from_euler(Vector3(life * 5.0, drift * 3.1, flutter * life * 8.0))
	var grey := Color("343038") if flutter < 0.3 else Color("b9b5af")
	var tint := Color("ff9c49").lerp(grey, smoothstep(0.0, 0.21, age))
	_ash.put(at, Vector3(0.076, 0.024, 0.068) * (1.0 - life), tint, turn)
