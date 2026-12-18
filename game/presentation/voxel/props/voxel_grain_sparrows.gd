extends Node3D

## Feeding and roosting in a single local frame. The loaded cart supplies
## four sack tops in back-to-front, left-to-right order. A roof can supply
## rafter ends instead, with a scatter of weed seeds in the yard.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const SACKS := [3, 2, 0, 1]
const SCRAPS := [Vector3(0.88, 0.046, 1.42), Vector3(0.04, 0.046, 2.10),
	Vector3(-1.12, 0.046, 1.55), Vector3(1.39, 0.046, 0.85)]
const HEADINGS := [-1.1, 2.59, 0.86, -0.56]
const YARD := [Vector3(2.25, 0.046, 3.56), Vector3(1.28, 0.046, 3.03), Vector3(0.5, 0.046, 3.72)]
var air: VoxelAmbience
var birds: Array[Sparrow] = []
var _alert := false
var _offstage := false
var _startle := 2.95
var _settle := 4.25
var _reach := 3.0


static func draw(s: Shapes, cart: Node3D, sky: VoxelAmbience, perches: PackedVector3Array, count: int) -> void:
	if sky == null or count <= 0 or perches.size() != SACKS.size():
		return
	_draw(s, cart, sky, perches, count, false)


## Short flights from the weed seeds in a yard to the exposed ends of
## rafters. Pass the landing points from right to left across the roof.
static func roost(s: Shapes, house: Node3D, sky: VoxelAmbience, perches: PackedVector3Array, count: int) -> void:
	if sky == null or count <= 0 or perches.is_empty():
		return
	_draw(s, house, sky, perches, mini(count, YARD.size()), true)


static func _draw(s: Shapes, holder: Node3D, sky: VoxelAmbience, perches: PackedVector3Array, count: int, longtails: bool) -> void:
	var flock := new()
	flock.name = "Longtails" if longtails else "GrainSparrows"
	flock.air = sky
	flock._alert = sky.night >= 0.63
	if longtails:
		# Let a passer-by see them feeding before coming abreast of the yard.
		flock._startle = 2.03
		flock._settle = 2.73
		flock._reach = 5.0
	holder.add_child(flock)
	var scatter := Shapes.spot_rng(holder.position)
	for i: int in mini(count, perches.size()):
		var bird := Sparrow.new()
		flock.add_child(bird)
		flock.birds.append(bird)
		bird.sack = perches[i if longtails else SACKS[i]]
		bird.spot = YARD[i] if longtails else SCRAPS[i] + Vector3(bird.sack.x, 0, bird.sack.z)
		bird.peck_yaw = [-0.65, 1.04, 0.46][i] if longtails else HEADINGS[i]
		bird.phase = scatter.randf_range(0.0, TAU)
		bird.perched = flock._alert
		bird.build(s, i, longtails)
		bird.pose(sky.clock, flock._alert, flock._alert)
		var food := bird.spot + Vector3.BACK.rotated(Vector3.UP, bird.peck_yaw) * 0.27
		for j: int in (5 if longtails else 11):
			var angle := scatter.randf_range(0.0, TAU)
			var p := food + Vector3(sin(angle), 0, cos(angle)) * scatter.randf_range(0.0, 0.44)
			var tint: String = ["c6a057", "987049", "d1b773"][j % 3] if longtails else ["edbc54", "f9df95", "bd8036"][j % 3]
			s.tilted_box(holder, p, Vector3(0.047, 0.032, 0.079), tint, Vector3(0, angle, 0))


## A watchful rook picks among the grit at the foot of a stone post.
## Its feeding offset and the landing height belong to that post alone.
static func rook(s: Shapes, post: Node3D, sky: VoxelAmbience, foot: Array, top: float) -> void:
	if sky == null:
		return
	var flock := new()
	flock.name = "Rook"
	flock.air = sky
	flock._alert = sky.night >= 0.63
	var offset := Vector3(foot[0], 0.067, foot[1])
	flock._reach = maxf(offset.length(), top) + 1.5
	flock._startle = 2.32
	flock._settle = 4.24
	post.add_child(flock)
	var bird := Sparrow.new()
	flock.add_child(bird)
	flock.birds.append(bird)
	bird.sack = Vector3.UP * top
	bird.spot = offset
	bird.peck_yaw = atan2(offset.x, offset.z) + 0.43
	bird.phase = Shapes.spot_rng(post.position, 721).randf_range(0.0, TAU)
	bird.perched = flock._alert
	bird.build_rook(s)
	bird.pose(sky.clock, flock._alert, flock._alert)


func _process(_delta: float) -> void:
	if not is_instance_valid(air) or not is_visible_in_tree():
		return
	if air.camera != null and not air._seen(air.to_local(global_position), _reach):
		_offstage = true
		return
	var now := air.clock
	var dark := air.night >= 0.63
	var walker := Vector3.INF
	if air.observer.is_finite():
		walker = to_local(air.to_global(VoxelMapGeometry.point(air.observer)))
	var nearest := INF
	var first := 0
	for bird: Sparrow in birds:
		var distance := walker.distance_to(bird.spot)
		if distance < nearest:
			nearest = distance
			first = bird.get_index()
	# Leave a quiet band so a walker skirting the spill won't keep flushing them.
	var alert := dark or nearest < (_settle if _alert else _startle)
	if _offstage or alert != _alert:
		for bird: Sparrow in birds:
			if _offstage:
				bird.perched = alert
				bird.flying = false
				bird._land = now - 1.0
			elif alert:
				# The closest bird goes first. At dusk they settle one at a time.
				var lag := posmod(bird.get_index() - first, birds.size()) * 0.19
				bird.depart = now + 0.105 + 0.045 * sin(now + bird.phase) + lag
			else:
				bird.depart = now + 3.45 + bird.get_index() * 1.07 + 0.48 * sin(now + bird.phase)
		_alert = alert
		_offstage = false
	for bird: Sparrow in birds:
		bird.pose(now, alert, dark)


class Sparrow extends Node3D:
	var body := Node3D.new()
	var head := Node3D.new()
	var tail: Node3D
	var wings: Array[Node3D] = []
	var sack: Vector3
	var spot: Vector3
	var peck_yaw: float
	var phase: float
	var depart := -30.0
	var perched := false
	var flying := false
	var _start := -30.0
	var _land := -30.0

	## Heavier than a seed bird, with a wedge-shaped bill, a blue sheen
	## on the shoulders and splayed, overlapping black primaries.
	func build_rook(s: Shapes) -> void:
		scale = Vector3.ONE * 1.54
		add_child(body)
		body.add_child(head)
		tail = Node3D.new()
		body.add_child(tail)
		for part: Node3D in [self, body, head, tail]:
			s.compact[part] = true
		s.box(body, Vector3.ZERO, Vector3(0.202, 0.177, 0.326), "211e2b")
		s.box(body, Vector3(0, 0.068, -0.034), Vector3(0.212, 0.072, 0.267), "363a54")
		s.box(body, Vector3(0, 0.045, 0.132), Vector3(0.155, 0.131, 0.112), "201e30")
		s.box(head, Vector3(0, 0.042, 0.047), Vector3(0.175, 0.172, 0.192), "151420")
		s.box(head, Vector3(0, 0.118, 0.025), Vector3(0.146, 0.046, 0.162), "3f405a")
		s.box(head, Vector3(0, 0.026, 0.182), Vector3(0.092, 0.063, 0.102), "797273")
		s.box(head, Vector3(0, 0.016, 0.253), Vector3(0.048, 0.036, 0.062), "38303a")
		tail.position = Vector3(0, 0.027, -0.12)
		for i: int in [-1, 0, 1]:
			var length := 0.28 if i == 0 else 0.223
			s.box(tail, Vector3(0.056 * i, 0, -length * 0.5), Vector3(0.055, 0.045, length), "232238")
		for side: int in [-1, 1]:
			s.box(self, Vector3(side * 0.054, 0.051, 0), Vector3(0.026, 0.107, 0.024), "614951")
			s.box(self, Vector3(side * 0.054, 0.012, 0.013), Vector3(0.048, 0.024, 0.116), "402e33")
			s.box(head, Vector3(side * 0.089, 0.067, 0.085), Vector3(0.016, 0.035, 0.033), "e3b368")
			var wing := Node3D.new()
			wings.append(wing)
			body.add_child(wing)
			s.compact[wing] = true
			wing.position = Vector3(side * 0.071, 0.058, 0.046)
			s.box(wing, Vector3(side * 0.099, 0, -0.024), Vector3(0.213, 0.08, 0.178), "302f48")
			s.box(wing, Vector3(side * 0.159, 0.045, 0.006), Vector3(0.092, 0.023, 0.11), "505775")
			for j: int in 4:
				s.box(wing, Vector3(side * (0.23 + j * 0.052), 0.012, -0.04 - 0.024 * j),
					Vector3(0.054, 0.044, 0.193 - j * 0.024), "201e30" if j % 2 else "131322")

	func build(s: Shapes, i: int, longtail: bool) -> void:
		scale = Vector3.ONE * ((1.14 if longtail else 1.0) - 0.045 * i)
		add_child(body)
		body.add_child(head)
		s.compact[self] = true
		s.compact[body] = true
		s.compact[head] = true
		var cap: String = ["99491e", "b0642e", "804326", "a15123"][i]
		var feathers := ["61321a", "42251b", "271a18"]
		if longtail:
			cap = ["6388a0", "536d86", "759ba7"][i]
			feathers = ["426685", "23334a", "f9e8bf"]
			_build_tail(s, cap)
		s.box(body, Vector3(0, -0.02, 0.018), Vector3(0.188, 0.159, 0.261), "f1d9af")
		s.box(body, Vector3(0, 0.035, -0.044), Vector3(0.19, 0.122, 0.233), "92847a" if longtail else "67402b")
		s.box(body, Vector3(0, 0.027, 0.117), Vector3(0.095, 0.098, 0.091), "f0e5d8" if longtail else "30201c")
		s.box(head, Vector3.ZERO, Vector3(0.178, 0.147, 0.163), "fff0d0")
		s.box(head, Vector3(0, 0.046, -0.013), Vector3(0.187, 0.112, 0.164), "252338" if longtail else cap)
		s.box(head, Vector3(0, -0.022, 0.104), Vector3(0.069, 0.05, 0.063), "39231b")
		s.box(head, Vector3(0, -0.031, 0.142), Vector3(0.044, 0.028, 0.031), "dd9936")
		for side: float in [-1.0, 1.0]:
			s.box(self, Vector3(side * 0.045, 0.053, 0), Vector3(0.027, 0.102, 0.027), "87462c")
			s.box(self, Vector3(side * 0.045, 0.013, 0.019), Vector3(0.041, 0.029, 0.093), "dc8535")
			s.box(head, Vector3(side * 0.092, 0.01, 0.048), Vector3(0.031, 0.046, 0.044), "160f13")
			if longtail:
				s.box(head, Vector3(side * 0.093, 0.005, 0.006), Vector3(0.017, 0.034, 0.128), "282433")
				s.box(head, Vector3(side * 0.108, 0.018, 0.048), Vector3(0.009, 0.016, 0.016), "eac57d")
			else:
				s.box(head, Vector3(side * 0.09, -0.034, -0.02), Vector3(0.018, 0.04, 0.039), "452518")
				s.tilted_box(body, Vector3(side * 0.032, 0.071, -0.206), Vector3(0.064, 0.043, 0.204),
					"533324", Vector3(0.34, -0.07 * side, 0))
			var wing := Node3D.new()
			body.add_child(wing)
			wings.append(wing)
			s.compact[wing] = true
			wing.position = Vector3(side * 0.079, 0.063, 0.073)
			s.box(wing, Vector3(side * 0.075, 0, 0), Vector3(0.15, 0.075, 0.128), cap)
			s.box(wing, Vector3(side * 0.127, 0.006, -0.008), Vector3(0.035, 0.08, 0.135), "f5cf86")
			for j: int in 3:
				s.box(wing, Vector3(side * (0.186 + 0.048 * j), 0, -0.026 - 0.024 * j),
					Vector3(0.053, 0.039, 0.144 - j * 0.024), feathers[j])

	## Dark crown, blue flight feathers and three stepped, pale-tipped plumes.
	func _build_tail(s: Shapes, blue: String) -> void:
		tail = Node3D.new()
		body.add_child(tail)
		s.compact[tail] = true
		tail.position = Vector3(0, 0.05, -0.124)
		for vane: int in [-1, 0, 1]:
			var length := 0.42 if vane == 0 else 0.29
			var base := Vector3(vane * 0.051, 0, -length)
			s.box(tail, base * Vector3(1, 1, 0.5), Vector3(0.053, 0.037, length), blue)
			s.box(tail, base, Vector3(0.053, 0.04, 0.082), "263752")
			s.box(tail, base - Vector3.BACK * 0.064, Vector3(0.053, 0.037, 0.049), "faf1d9")

	func pose(now: float, alert: bool, dark: bool) -> void:
		# A second approach during a descent cannot interrupt a flight in mid-air.
		if not flying and alert != perched and now >= maxf(depart, _land + 0.12):
			_start = maxf(depart, _land + 0.12)
			_land = _start + 0.52 + spot.distance_to(sack) * 0.11
			flying = true
		if flying and now >= _land:
			perched = not perched
			flying = false
		var pulse := now * (2.7 + get_index() * 0.14) + phase
		var rest_yaw := peck_yaw if not perched else peck_yaw + 0.79
		var beat := 0.0
		var arc := 0.0
		var peck := 0.0
		var nap := 0.0
		if flying:
			var t := (now - _start) / (_land - _start)
			var a := sack if perched else spot
			var b := spot if perched else sack
			arc = sin(PI * t)
			beat = smoothstep(0.0, 0.38, arc)
			var lift := 2.1 if tail != null else 1.4
			position = a.lerp(b, smoothstep(0.0, 1.0, t)) + Vector3(signf(sack.x) * 0.34, lift + 0.14 * sin(_start), 0) * arc
			rotation.y = lerp_angle(rest_yaw, atan2(b.x - a.x, b.z - a.z), smoothstep(0.0, 0.26, t))
		else:
			position = sack if perched else spot
			var from := spot if perched else sack
			rotation.y = lerp_angle(atan2(position.x - from.x, position.z - from.z), rest_yaw, smoothstep(0.04, 0.41, now - _land))
			if perched and dark:
				nap = smoothstep(0.14, 0.94, now - _land)
			elif not perched and not alert:
				peck = pow(maxf(0, sin(pulse * 3.5)), 6.0) * smoothstep(-0.5, 0.0, sin(pulse * 0.79))
		body.position.y = 0.163 - 0.025 * peck - 0.036 * nap + 0.007 * sin(pulse)
		body.rotation.x = 0.48 * peck + arc * (0.34 if perched else -0.39)
		if tail != null:
			tail.rotation.x = lerpf(0.12 + 0.14 * peck + 0.1 * sin(pulse * 1.76), -0.11, beat)
		head.position = Vector3(0, 0.073 - 0.026 * nap, 0.099 - 0.036 * nap)
		head.rotation = Vector3(0.7 * peck + 0.42 * nap, 2.42 * nap + 0.76 * sin(pulse * 0.68) * (1.0 - peck - nap - arc), 0)
		for i: int in 2:
			var side := float(i * 2 - 1)
			wings[i].rotation = Vector3(0, side * 1.26 * (1.0 - beat), side * lerpf(-0.23, sin((now - _start) * 38.0), beat))
