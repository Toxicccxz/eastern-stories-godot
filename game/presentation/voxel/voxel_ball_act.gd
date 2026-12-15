extends Node3D

## A three-ball cascade. Every release, catch and drum stroke shares the juggler's beat,
## including when the pair slows down between sets. Nothing here starts the NPC's act.
const Person = preload("res://presentation/voxel/actors/voxel_person.gd")
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const DRUM = preload("res://assets/audio/battle/drum.wav")
const IN_HAND: float = 0.56 # beats spent scooping in from the outside before the next throw
const FLIGHT: float = 3.0 - IN_HAND
const HEIGHT: float = 1.36
const PALM: float = 0.194
const INNER: float = 0.29
const OUTER: float = 0.71

var juggler: Person
var drummer: Person
var watcher: Person
var hands: Array[Node3D] = []
var sleeves: Array[Node3D] = []
var forearms: Array[Node3D] = []
var balls: Array[Node3D] = []
var sticks: Array[Node3D] = []
var sound := AudioStreamPlayer.new()
var lamp := OmniLight3D.new()
var beat: float = 0.0
var seconds: float = 0.445
var throws: int = 18
var rest: float = 0.0
var _step: float = 0.0
var _pause: float = 0.0
var _cylinder := CylinderMesh.new()
var _sphere := SphereMesh.new()
var _vary: RandomNumberGenerator


func build(data: Dictionary, shapes: Shapes) -> void:
	var at: Array = data["at"]
	position = VoxelMapGeometry.point(Vector2(at[0], at[1]), 0.05)
	rotation.y = deg_to_rad(float(data["rotation"]))
	_vary = Shapes.spot_rng(position)
	_cylinder.radial_segments = 24
	_cylinder.height = 1.0
	_cylinder.rings = 1
	_sphere.radial_segments = 12
	_sphere.rings = 6
	_rug(shapes)
	_juggler(shapes, data["juggler"])
	_drum(shapes, data["drummer"])
	watcher = _person(data["watcher"], Vector3(1.37, 0, -0.85), -1.02)
	sound.stream = DRUM
	sound.bus = AudioBuses.AMBIENCE
	add_child(sound)
	# The ordinary lamp budget and the map's day/night fade also apply to the act.
	lamp.position = Vector3(-0.32, 2.46, 1.72)
	lamp.light_color = Color("ffd497")
	lamp.omni_range = 4.5
	lamp.omni_attenuation = 0.88
	# A fill light leaves with the troupe, unlike the permanent lanterns.
	lamp.set_meta("wet_streak", false)
	lamp.set_meta("day_energy", 1.45)
	lamp.set_meta("night_energy", 2.55)
	add_child(lamp)
	_pose(0.0)


func _person(look: Dictionary, at: Vector3, heading: float) -> Person:
	var person := Person.new()
	person.configure(look)
	add_child(person)
	person.set_process(false)
	person.set_detail(true)
	person.position = at
	person.rotation.y = heading
	return person


func _disc(s: Shapes, parent: Node3D, at: Vector3, d: float, h: float, colour: String) -> void:
	s._instance(parent, Transform3D(Basis.from_scale(Vector3(d, h, d)), at), colour, _cylinder)


func _rug(s: Shapes) -> void:
	_disc(s, self, Vector3.ZERO, 2.72, 0.018, "702138")
	_disc(s, self, Vector3.UP * 0.014, 2.62, 0.012, "e99a45")
	_disc(s, self, Vector3.UP * 0.024, 2.51, 0.01, "b72d32")
	_disc(s, self, Vector3.UP * 0.033, 2.10, 0.01, "f0af51")
	_disc(s, self, Vector3.UP * 0.042, 2.02, 0.01, "912533")
	for i: int in 24:
		var angle: float = TAU * i / 24.0
		var radial := Vector3(sin(angle), 0, cos(angle))
		s.tilted_box(self, radial * 1.15 + Vector3.UP * 0.034, Vector3(0.11,0.018,0.11), "ffe2a3" if i%2 == 0 else "f9a038", Vector3(0, angle + PI * 0.25, 0))
		s.tilted_box(self, radial * 1.41 + Vector3.UP * 0.005, Vector3(0.06,0.025,0.19), "fdc95b", Vector3(0, angle, 0))


func _juggler(s: Shapes, look: Dictionary) -> void:
	juggler = _person(look, Vector3.UP * 0.047, 0.0)
	s.box(juggler.torso, Vector3(0,1.59,0), Vector3(0.50,0.068,0.47), "bc2028")
	for index: int in 2:
		# Jointed sleeves let the palm meet each descending ball even as the shoulders turn.
		juggler.arms[index].hide()
		var arm := Node3D.new()
		juggler.add_child(arm)
		s.box(arm, Vector3(0,0.5,0), Vector3(0.208,1.1,0.212), look["skin"])
		s.box(arm, Vector3(0,0.14,0), Vector3(0.228,0.53,0.238), look["coat"])
		s.box(arm, Vector3(0,0.41,0), Vector3(0.23,0.09,0.24), look["accent"])
		sleeves.append(arm)
		var fore := Node3D.new()
		juggler.add_child(fore)
		s.box(fore, Vector3(0,0.5,0), Vector3(0.162,1.05,0.168), look["skin"])
		s.box(fore, Vector3(0,0.57,0), Vector3(0.183,0.57,0.187), "422935")
		s.box(fore, Vector3(0,0.83,0), Vector3(0.19,0.1,0.19), look["accent"])
		forearms.append(fore)
		var palm := Node3D.new()
		juggler.add_child(palm)
		s.box(palm, Vector3.ZERO, Vector3(0.165,0.132,0.19), look["skin"])
		hands.append(palm)
	for hue: String in ["da1429:glow", "079cc7:glow", "ff980f:glow"]:
		var ball := Node3D.new()
		juggler.add_child(ball)
		s._instance(ball, Transform3D(Basis.from_scale(Vector3.ONE * 0.314), Vector3.ZERO), hue, _sphere)
		_disc(s, ball, Vector3.ZERO, 0.323, 0.042, "fff1bf")
		balls.append(ball)


func _drum(s: Shapes, look: Dictionary) -> void:
	# The drum hangs from the belt. No extra furniture on the walking space.
	drummer = _person(look, Vector3(-1.80, 0, -0.07), 0.1)
	var drum := Node3D.new()
	drummer.torso.add_child(drum)
	drum.position = Vector3(0,0.70,0.52)
	_disc(s, drum, Vector3.ZERO, 0.69, 0.48, "ae2329")
	_disc(s, drum, Vector3.ZERO, 0.75, 0.26, "cc3527")
	for y: float in [-0.2, 0.2]:
		_disc(s, drum, Vector3.UP * y, 0.73, 0.08, "5e3025")
		for i: int in 12:
			var a: float = TAU * i / 12
			s.box(drum, Vector3(sin(a) * 0.365,y,cos(a) * 0.365), Vector3.ONE * 0.048, "ecb042")
	_disc(s, drum, Vector3.UP * 0.252, 0.70, 0.032, "f2c886")
	_disc(s, drum, Vector3.UP * 0.27, 0.37, 0.009, "dca66a")
	for arm: Node3D in drummer.arms:
		var stick := Node3D.new()
		arm.add_child(stick)
		stick.position = Vector3(0,-0.37,0.02)
		s.box(stick, Vector3(0,-0.12,0), Vector3(0.044,0.44,0.044), "eac381")
		s.box(stick, Vector3(0,-0.34,0), Vector3.ONE * 0.098, "9b2820")
		sticks.append(stick)


func advance(delta: float, audience: Vector3, watching_artist: bool) -> void:
	# Keep the rug fixed. If someone cuts through it, take a step across it,
	# keeping the moving arms and their trajectories in the same local frame.
	var local: Vector3 = transform.affine_inverse() * audience
	var distance: float = local.length()
	if distance > 1.65:
		_step = 0.0
	elif _step == 0.0:
		_step = -1.0 if local.x + local.z > 0.0 else 1.0
	var aside: float = _step * (1.0 - smoothstep(0.75, 1.65, distance))
	var space := Vector3(0.84*aside, 0.047, 0.68*aside)
	juggler.position = juggler.position.move_toward(space, delta*3.6)
	if sound.playing and (watching_artist or distance >= 10.0):
		sound.stop()
	if watching_artist:
		# Finish the current exchange before taking a bow and making way for the NPC.
		throws = mini(throws, maxi(6, ceili(beat / 6.0) * 6))
	if beat < throws + 2:
		var before: int = floori(beat)
		beat = minf(float(throws + 2), beat + delta / seconds)
		var strike: int = floori(beat)
		if strike > before and not watching_artist:
			_stroke(strike, distance)
		if beat >= throws + 2:
			_pause = _vary.randf_range(1.7, 3.8)
	else:
		rest += delta
		if rest > _pause and not watching_artist:
			throws = _vary.randi_range(2, 4) * 6
			seconds = _vary.randf_range(0.416, 0.478)
			rest = 0.0
			beat = 0.0
			_stroke(0, distance)
	_pose(delta)


func _stroke(strike: int, distance: float) -> void:
	var gain: float = 1.0 - smoothstep(2.0, 10.0, distance)
	if gain < 0.01:
		return
	var accent: bool = strike % 4 == 0 or strike == throws + 2
	sound.pitch_scale = (1.13 if accent else 1.32) + _vary.randf_range(-0.04, 0.04)
	sound.volume_db = (-13.0 if accent else -21.0) + linear_to_db(gain)
	sound.play()


func _link(piece: Node3D, start: Vector3, end: Vector3) -> void:
	var ray: Vector3 = end - start
	piece.transform = Transform3D(Basis(Quaternion(Vector3.UP, ray.normalized())).scaled_local(Vector3(1, ray.length(), 1)), start)


func _palm(side: float, phase: float) -> Vector3:
	var outward: float = 2.0 - IN_HAND
	if phase < outward:
		var t: float = phase / outward
		return Vector3(side * lerpf(INNER, OUTER, smoothstep(0.0, 1.0, t)), HEIGHT - PALM + 0.17 * sin(PI*t), 0.47 - 0.13 * sin(PI*t))
	var t: float = (phase - outward) / IN_HAND
	return Vector3(side * lerpf(OUTER, INNER, smoothstep(0.0, 1.0, t)), HEIGHT - PALM - 0.28 * sin(PI*t), 0.47 + 0.04 * sin(PI*t))


func _pose(delta: float) -> void:
	juggler._process(delta)
	drummer._process(delta)
	var bow: float = sin(PI * clampf(rest / 1.4, 0.0, 1.0))
	var rhythm: float = PI * beat
	juggler.torso.position = Vector3(0.04*cos(rhythm), 0.012*cos(2*rhythm) + 0.037*bow, -0.20*bow)
	juggler.torso.rotation = Vector3(-0.05 + 0.017*sin(2*rhythm) + 0.43*bow, -0.1*cos(rhythm), -0.035*cos(rhythm))
	for index: int in 2:
		var side: float = -1.0 if index == 0 else 1.0
		juggler.legs[index].rotation.z = side * 0.22
		var palm: Vector3 = _palm(side, fposmod(beat - (1 - index), 2.0))
		palm.y -= 0.32 * bow
		var shoulder: Vector3 = juggler.torso.transform * juggler.arms[index].position
		var reach: Vector3 = palm - shoulder
		var bend: Vector3 = Vector3(side*0.38,-1,0.10).slide(reach.normalized()).normalized()
		var elbow: Vector3 = shoulder.lerp(palm, 0.5) + bend * sqrt(maxf(0, 0.403**2 - reach.length_squared()*0.25))
		_link(sleeves[index], shoulder, elbow)
		_link(forearms[index], elbow, palm)
		hands[index].position = palm
		var hit: float = pow(0.5 + 0.5 * cos(rhythm - index*PI), 8.0) * (1.0 - smoothstep(0.0, 0.22, rest))
		var arm: Node3D = drummer.arms[index]
		arm.rotation.x = -1.75 + hit*0.43
		sticks[index].rotation = Vector3(-2.69 + 1.16*hit - arm.rotation.x, 0, -side*0.52)
	drummer.torso.position.y = 0.018 * sin(2*rhythm)
	for i: int in balls.size():
		balls[i].position = _ball_position(i)
		balls[i].rotation = Vector3(beat*1.3 + i, 0.12, beat*2.25 + i)
	watcher._process(delta)
	watcher.torso.rotation.x = -0.08 - 0.056 * sin(rhythm + 0.4)
	var clap: float = bow * (0.5 + 0.5*cos(23.0*rest))
	for index: int in 2:
		watcher.arms[index].rotation = Vector3(-0.64 - 0.91 * bow, (1.0 if index == 0 else -1.0) * (0.24 + 0.64*clap), 0.0)


func _ball_position(i: int) -> Vector3:
	# Before the first toss and after the final catch the third ball shares the right palm.
	var release: int = clampi(floori((beat - i) / 3.0) * 3 + i, i, throws - 3 + i)
	var side: float = 1.0 if release % 2 == 0 else -1.0
	var age: float = beat - release
	if age >= 0.0 and age < FLIGHT:
		var t: float = age / FLIGHT
		var rise: float = 0.5 * 9.81 * (FLIGHT * seconds)**2 * t * (1.0 - t)
		var extra: float = 0.29 * smoothstep(0.8, 1.0, t) if release == throws - 1 else 0.0
		return Vector3(side * lerpf(INNER, -OUTER, t) + extra, HEIGHT + rise, 0.47)
	var right: bool = (age < 0.0) == (side > 0.0)
	var held: Vector3 = hands[1 if right else 0].position + Vector3.UP * PALM
	if i == 2 and (age < 0.0 or release == throws - 1):
		held.x += 0.29 * (1.0 - smoothstep(0, 0.2, beat)) if age < 0.0 else 0.29
	return held
