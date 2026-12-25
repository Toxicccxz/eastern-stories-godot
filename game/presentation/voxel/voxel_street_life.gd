extends Node3D

## Pieces of street theatre in the map's own coordinates. These are anonymous figures,
## like the birds and people on a distant balcony. No bodies, service points or save state.
const Person = preload("res://presentation/voxel/actors/voxel_person.gd")
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const BallAct = preload("res://presentation/voxel/voxel_ball_act.gd")

const ORBIT_SECONDS: float = 4.2
const BANK_AT: float = ORBIT_SECONDS / 2.0

var act := BallAct.new()
var hawker: Person
var child: Person
var wheel := Node3D.new()
var beam := Node3D.new()
var loads: Array[Node3D] = []
var birds: Array[Node3D] = []
var wings: Array[Node3D] = []
var feeding: Vector3
var flight: float = -1.0
var _circle: float = 0.0
var _startled: float = 0.0
var _direction: float
var _turn: float = 0.0
var _home_angle: float
var _clock: float = 0.0
var _from: Vector3
var _to: Vector3
var _distance: float = 0.0
var _speed: float = 1.57
var _wait: float = 0.0
var _aside: float = 0.0
var _pass_side: float = 0.0
var _passing_player: bool = false
var _pace: float = 0.0
var _vary: RandomNumberGenerator
var _places: Array[Place] = []
var _last_visitor := Vector3.INF


## Each member of the troupe can take a step sideways. Work in map space even
## for those on the rotated rug. Neither the rug nor any real body moves.
class Place:
	var person: Person
	var home: Vector3
	var to_stage: Transform3D
	var choices := PackedVector3Array()
	var aside := Vector3.ZERO

	func _init(figure: Person, frame: Transform3D) -> void:
		person = figure
		to_stage = frame.affine_inverse()
		home = frame * person.position

	func prepare(tiles: WorldMapStaticNodes, troupe: Array[Place]) -> void:
		for i: int in 12:
			var step := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 12.0) * 1.26
			var to := home + step
			var free := true
			for other: Place in troupe:
				if other != self and to.distance_squared_to(other.home) < 1.46**2:
					free = false
			# Test only once, including the shoulders beside the stall.
			for t: float in [0.5, 1.0]:
				var centre := Vector2(home.x + step.x*t, home.z + step.z*t) * VoxelMapGeometry.UNIT
				for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
					if not tiles.walkable_tile(centre + side*16.0):
						free = false
			if free:
				choices.append(step)

	func yield_to(delta: float, nearby: PackedVector3Array, travel: Vector3, troupe: Array[Place]) -> void:
		var gap := home.distance_to(nearby[0])
		var approach := nearby[0] - home
		# The player has first claim. Step away from passers too, but don't
		# keep shuffling for the vendor who stands beside the drum.
		if gap > 2.2:
			for other: Vector3 in nearby:
				if other.distance_squared_to(home) < minf(gap, 1.04)**2:
					approach = other - home
					gap = approach.length()
					travel = Vector3.ZERO
		if gap > 2.2:
			aside = Vector3.ZERO
		elif aside == Vector3.ZERO:
			# A visitor may pass off centre. Step perpendicular to the track
			# on the side we're already on, and stay there through the pass.
			var side := travel.cross(Vector3.UP)
			var offset := approach.dot(side)
			var best := -INF
			for step: Vector3 in choices:
				var space := 1.45
				for other: Vector3 in nearby:
					space = minf(space, other.distance_to(home + step))
				# Two people on the same side of the track shouldn't both
				# retreat to the same spot. Respect a step already under way.
				for partner: Place in troupe:
					if partner != self and partner.aside != Vector3.ZERO:
						var end := partner.home + partner.aside
						var closest := Geometry3D.get_closest_point_to_segment(home + step, partner.home, end)
						space = minf(space, (home + step).distance_to(closest))
				var score := space - absf(step.dot(approach)) * 0.26
				if side != Vector3.ZERO:
					var across := step.dot(side)
					score = space + absf(across) - maxf(0.0, across * offset) * 2.0
				if space < 1.12:
					score -= 2.0
				if score > best:
					best = score
					aside = step
		var target := home + aside * (1.0 - smoothstep(1.05, 2.2, gap))
		var local := to_stage * target
		person.walking = not person.position.is_equal_approx(local)
		if person.walking:
			person.position = person.position.move_toward(local, delta * 5.6)


func build(data: Dictionary) -> void:
	hide()
	var s := Shapes.new()
	add_child(act)
	act.build(data["ball_act"], s)
	var seller: Dictionary = data["hawker"]
	_from = _point(seller["from"])
	_to = _point(seller["to"])
	_vary = Shapes.spot_rng(_from)
	hawker = _person(seller["look"], _from)
	hawker.rotation.y = atan2(_to.x - _from.x, _to.z - _from.z)
	_yoke(s)
	child = _person(data["child"]["look"], _point(data["child"]["at"]))
	_home_angle = deg_to_rad(float(data["child"]["rotation"]))
	child.rotation.y = _home_angle
	_pinwheel(s)
	feeding = _point(data["pigeons"]["at"])
	_pigeons(s, data["pigeons"]["plumage"])
	s.pool_plain_colours()
	s.flush()
	var clear := PackedVector3Array()
	_walk(0.0, clear)
	_flock(0.0, clear)
	_watch(0.0, 0.0)
	visibility_changed.connect(_hush)


func _point(at: Array) -> Vector3:
	return VoxelMapGeometry.point(Vector2(at[0], at[1]), 0.04)


func _person(look: Dictionary, at: Vector3) -> Person:
	var person := Person.new()
	person.configure(look)
	add_child(person)
	person.set_process(false)
	person.set_detail(true)
	person.position = at
	return person


func _hush() -> void:
	if not is_visible_in_tree():
		act.sound.stop()


func advance(delta: float, view: WorldVoxelView, traffic: Dictionary[StringName, Node3D]) -> void:
	var map: WorldMapController = view.map
	var player: Vector3 = VoxelMapGeometry.point(map.player_body.global_position)
	# Outside even the far corners of a wide view, spend no time on the cast.
	if player.distance_squared_to(feeding) >= 48.0**2:
		if visible:
			hide()
		return
	var session: WorldSessionController = map.session
	# The fair shuts after the night market and yields to a scene or a fight.
	visible = session != null and session.day_phase_id() != &"midnight" and not (
		view.fight_has_stage() or view.placing() or map.scene_running() or session.scene_held() or session.combat_encounter_coordinator().has_active_encounter()
	)
	if not visible:
		return
	if not map.gameplay_open() or session.world_time_held() or session.presentation_frozen():
		act.sound.stop()
		return
	var nearby := PackedVector3Array([player])
	var hero: Node3D = view.actors.get(map.player_body.character_id)
	for actor: Node3D in view.actors.values():
		if actor.visible and actor != hero and actor.position.distance_squared_to(feeding) < 12.0**2:
			nearby.append(actor.position)
	for passer: Node3D in traffic.values():
		if passer.position.distance_squared_to(feeding) < 12.0**2:
			nearby.append(passer.position)
	if _places.is_empty():
		_places.append(Place.new(child, Transform3D.IDENTITY))
		for figure: Person in [act.drummer, act.watcher, act.juggler]:
			_places.append(Place.new(figure, act.transform))
		for place: Place in _places:
			place.prepare(map.static_nodes(), _places)
	animate(delta, nearby, view.wind.at(child.position), map.traffic.artist != null)


func animate(delta: float, nearby: PackedVector3Array, breeze: float, watching_artist: bool) -> void:
	_clock += delta
	var motion := nearby[0] - _last_visitor
	_last_visitor = nearby[0]
	var travel := motion.normalized() if motion.length_squared() < 1.0 else Vector3.ZERO
	for place: Place in _places:
		place.yield_to(delta, nearby, travel, _places)
	_walk(delta, nearby)
	_flock(delta, nearby)
	_watch(delta, breeze)
	act.advance(delta, nearby[0], watching_artist)


func _yoke(s: Shapes) -> void:
	hawker.add_child(beam)
	beam.position = Vector3(-0.30,1.29,0.035)
	s.box(beam, Vector3.ZERO, Vector3(0.082,0.068,2.55), "c68c43")
	for end: float in [-1.0, 1.0]:
		s.box(beam, Vector3(0,0,1.15*end), Vector3.ONE * 0.10, "644224")
		var load_end := Node3D.new()
		beam.add_child(load_end)
		load_end.position.z = 1.13 * end
		loads.append(load_end)
		for side: float in [-1.0, 1.0]:
			s.tilted_box(load_end, Vector3(0.16*side,-0.32,0), Vector3(0.026,0.71,0.026), "855835", Vector3(0,0,side*0.46))
			for z: float in [-0.17, 0.17]:
				s.tilted_box(load_end, Vector3(side*0.30,-0.86,z), Vector3(0.032,0.44,0.039), "794028", Vector3(0,0,-side*0.24))
		for j: int in 5:
			var width: float = 0.49 + j*0.046
			s.box(load_end, Vector3(0,j*0.08 - 1,0), Vector3(width,0.073,width*0.9), "ba7339" if j%2 == 0 else "d6934d")
		s.box(load_end, Vector3(0,-0.647,0), Vector3(0.73,0.05,0.646), "8a4e29")
		var colours: Array = ["8ab848","45795d","aac948"] if end < 0 else ["ed6730","f3c154","e04524"]
		for j: int in 10:
			var angle: float = j * 2.4
			var radius: float = 0.225 if j < 6 else 0.113
			var spot := Vector3(cos(angle)*radius, -0.557 if j < 6 else -0.44, sin(angle)*radius)
			s.tilted_box(load_end, spot, Vector3(0.19,0.17,0.17), colours[j%3], Vector3(0,angle,0.15))
			if j >= 6:
				s.box(load_end, spot + Vector3(0.03,0.085,0), Vector3(0.1,0.04,0.05), "54692d")


func _walk(delta: float, nearby: PackedVector3Array) -> void:
	var length: float = _from.distance_to(_to)
	var step: float = 0.0
	if _wait > 0.0:
		_wait -= delta
	else:
		step = minf(_speed * delta, length - _distance)
		_distance += step
		if _distance >= length:
			var last: Vector3 = _from
			_from = _to
			_to = last
			# Forward reverses, so these local offsets reverse too, keeping both feet planted.
			_aside = -_aside
			_pass_side = -_pass_side
			_distance = 0.0
			_wait = _vary.randf_range(1.1, 3.1)
			_speed = _vary.randf_range(1.44, 1.98)
	var forward: Vector3 = _from.direction_to(_to)
	var side: Vector3 = forward.cross(Vector3.UP)
	var at: Vector3 = _from + _distance * forward
	# Make room for a shoulder pole, not only its carrier. Hold the chosen side of
	# the lane until both baskets are past the person. Nothing pushes a real walker.
	var dodge := 0.0
	var passing := false
	var to_child := child.position - at
	var across := to_child.dot(side)
	# The baskets hang to one side of the shoulder. When threading a gap
	# the carrier needs more clearance on that side, reversed coming back.
	var free_side := 0.98
	var load_side := free_side - beam.position.x
	for body: Vector3 in nearby:
		var gap: Vector3 = body - at
		var spread := gap.dot(side)
		var along := absf(gap.dot(forward))
		if absf(spread) >= 1.32 or along >= 3.5:
			continue
		var beside_child := absf((child.position - body).dot(forward)) < 3.0
		# The visitor comes first in nearby. A choice made for another
		# passer-by shouldn't carry across into this encounter.
		if _pass_side == 0.0 or _passing_player != (body == nearby[0]):
			_passing_player = body == nearby[0]
			_pass_side = -1.0 if spread >= 0 else 1.0
			if beside_child and across != 0.0 and absf(across - spread) < load_side + free_side:
				_pass_side = -signf(across)
		var offset := spread + 1.32 * _pass_side
		if beside_child and (across - spread) * _pass_side > 0.0:
			var margin := load_side if _pass_side > 0.0 else free_side
			offset = _pass_side * minf(offset * _pass_side, across * _pass_side - margin)
		dodge = offset * (1.0 - smoothstep(1.55, 3.5, along))
		passing = true
		break
	if not passing:
		_pass_side = 0.0
		# The child can step into the lane while making way by the stall.
		var margin := load_side if across > 0.0 else free_side
		dodge = -signf(across) * maxf(0.0, margin - absf(across)) * (1.0 - smoothstep(1.55, 3.5, absf(to_child.dot(forward))))
	_aside = move_toward(_aside, dodge, delta * 3.7)
	hawker.position = at + side * _aside
	hawker.rotation.y = lerp_angle(hawker.rotation.y, atan2(forward.x, forward.z), minf(1.0, delta*4.0))
	_pace += step * 5.21
	hawker.walking = step > 0
	hawker.pace = _pace - delta * (10.5 if hawker.walking else 1.0)
	hawker._process(delta)
	hawker.torso.rotation.x = 0.09
	hawker.arms[0].rotation = Vector3(-1.99,0,0.07)
	beam.position.y = 1.285 + hawker.torso.position.y
	beam.rotation.x = 0.044 * sin(_pace-0.2)
	beam.rotation.y = 0.03 * cos(_pace)
	for i: int in 2:
		loads[i].rotation.x = 0.116*sin(_pace-0.67-i*0.36) - beam.rotation.x
		loads[i].rotation.z = 0.064*sin(2.5*_clock+0.58*i)


func _pinwheel(s: Shapes) -> void:
	wheel.set_meta("no_shadow", true)
	var stick := Node3D.new()
	child.arms[1].add_child(stick)
	stick.position = Vector3(0,-0.27,0.025)
	s.box(stick, Vector3(0,0.27,0), Vector3(0.038,0.8,0.038), "ad7739")
	stick.add_child(wheel)
	wheel.position = Vector3(0,0.655,0.045)
	var colours: Array[String] = ["eb3145","edba36","3ca49e","eee6b9"]
	for i: int in 4:
		var a: float = PI * 0.5 * i
		s.tilted_box(wheel, Vector3(0.05,0.17,0).rotated(Vector3.BACK,a), Vector3(0.118,0.223,0.05), colours[i], Vector3(0.28,0.5,a-0.18))
	s.box(wheel, Vector3(0,0,0.036), Vector3(0.095,0.095,0.08), "ffc140")


func _watch(delta: float, breeze: float) -> void:
	child._process(delta)
	# Only turn after seeing the first pair lift off. The child follows them up,
	# then turns back to the act, the pinwheel whirring faster in a gust.
	_startled = maxf(0.0, _startled - delta)
	var interest: float = 1.0 if 0.0 < _startled and _startled < 2.15 else 0.0
	_turn = move_toward(_turn, interest, delta * (2.2 if interest > 0 else 1.35))
	var target: Vector3 = birds[0].position - child.position
	child.rotation.y = lerp_angle(child.rotation.y, lerp_angle(_home_angle, atan2(target.x, target.z), _turn), minf(1.0,delta*7.1))
	child.torso.rotation.x = -0.13 * _turn
	child.arms[1].rotation.x = -1.12 - 0.56 * _turn
	(wheel.get_parent() as Node3D).rotation.x = -child.arms[1].rotation.x + 0.09
	wheel.rotation.z += delta * (1.4 + 23.0*breeze + 5.0*_turn)


func _pigeons(s: Shapes, plumage: Array) -> void:
	for i: int in plumage.size():
		var bird := Node3D.new()
		add_child(bird)
		birds.append(bird)
		var feathers: String = plumage[i]
		var tips: String = "4b5a72" if i%2 == 1 else "beafa2"
		s.box(bird, Vector3(0,0.125,0), Vector3(0.148,0.151,0.24), feathers)
		s.box(bird, Vector3(0,0.218,0.105), Vector3(0.134,0.14,0.118), "4b6369" if i%2 == 1 else feathers)
		s.box(bird, Vector3(0,0.193,0.185), Vector3(0.041,0.034,0.068), "df8933")
		s.box(bird, Vector3(0,0.139,-0.163), Vector3(0.136,0.034,0.12), tips)
		for side: float in [-1.0, 1.0]:
			s.box(bird, Vector3(0.04*side,0.042,0), Vector3(0.022,0.08,0.022), "b36536")
			var wing := Node3D.new()
			bird.add_child(wing)
			wing.position = Vector3(0.045*side,0.165,0.022)
			wings.append(wing)
			s.box(wing, Vector3(side*0.121,0,-0.05), Vector3(0.254,0.044,0.15), feathers)
			s.box(wing, Vector3(side*0.254,0,-0.08), Vector3(0.103,0.042,0.135), tips)
	for i: int in 19:
		s.box(self, feeding + Vector3(cos(i*5.1)*i*0.046,0.024,sin(i*2.14)*0.49), Vector3(0.037,0.03,0.044), "e3b159")


func _flock(delta: float, nearby: PackedVector3Array) -> void:
	# The front basket startles them before its carrier arrives. A visitor can set
	# them off earlier. They bank overhead until there is space to land again.
	var threat: Vector3 = hawker.position
	var gap: float = threat.distance_to(feeding) - 1.0
	for body: Vector3 in nearby:
		var distance: float = body.distance_to(feeding)
		if distance < gap:
			threat = body
			gap = distance
	if flight < 0.0 and gap < 1.12:
		flight = 0.0
		_startled = 2.32
		_circle = 0.0
		_direction = atan2(feeding.x - threat.x, feeding.z - threat.z)
	if flight >= 0.0:
		if flight >= BANK_AT and (gap < 1.35 or _circle > 0.0):
			# Even on final approach, pull up if someone steps into the flock.
			# Give the orbit every second unwound from the descent so the
			# birds keep flying forward. Finish the turn before trying again.
			var climb: float = minf(flight - BANK_AT, delta * 1.25)
			flight -= climb
			_circle += delta + climb
			if _circle >= ORBIT_SECONDS:
				_circle = 0.0
		else:
			flight += delta
		if flight >= ORBIT_SECONDS:
			flight = -1.0
	for i: int in birds.size():
		var bird: Node3D = birds[i]
		var phase: float = i * 2.39
		var roost: Vector3 = feeding + Vector3(0.87*sin(phase),0.02,0.5*cos(phase))
		var lag: float = 0.54 * i / maxi(1, birds.size() - 1)
		var age: float = clampf((flight - lag) / (ORBIT_SECONDS - lag), 0.0, 1.0)
		var lift: float = sin(age * PI)
		var flap: float = smoothstep(0, 0.15, lift)
		var direction: float = _direction + sin(phase)*1.04
		var bank: float = 1.0 if i%2 == 0 else -1.0
		var angle: float = (age + _circle / ORBIT_SECONDS) * TAU
		var arc := Vector3(bank*1.38*(1.0-cos(angle)), lift*(3.48+0.21*i), 2.26*sin(angle))
		bird.position = roost + arc.rotated(Vector3.UP, direction)
		bird.rotation.y = lerp_angle(phase+PI, direction + bank*angle, flap)
		bird.rotation.x = (1.0-flap)*maxf(0.0, sin(_clock*6.1 + i*1.6))*0.87 - 0.31*flap*cos(age*PI)
		for index: int in 2:
			var side: float = -1.0 if index == 0 else 1.0
			var stroke: float = sin(_clock*(21.0+i*0.34) + phase)
			wings[i*2+index].rotation = Vector3(0, side*(1.0-flap)*1.35, side*(0.97*stroke*flap - 0.25*(1.0-flap)))
