extends Node3D

## A standing steppe pony or a kneeling pack camel. Local +Z runs from rump to nose.
## Only joints move. The feet, tack and coat markings share one static colour batch.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const BRASS := "f1b34d"
const HIDE := "3a2221"
const SOCK := "f2dcb6"

var neck := Node3D.new()
var head := Node3D.new()
var jaw := Node3D.new()
## Only a draught animal in motion needs separately posed legs.
var walking: bool = false
var hips: Array[Node3D] = []
var knees: Array[Node3D] = []
var _ears: Array[Node3D] = []
var _tail: Node3D
var _rope: Array[Node3D] = []
var _hitch: Vector3
var _place: Transform3D
var _air: VoxelAmbience
var _phase: float
var _speed: float
var _last := -1.0
var _cameline: bool
var _graze: bool
var _coat: String
var _warm: String
var _dark: String
var _hair: String
var _tip: String
var _s: Shapes


func build(s: Shapes, root: Node3D, data: Dictionary, air: VoxelAmbience, posts: Array[Vector3]) -> void:
	_s = s
	_air = air
	_cameline = data["kind"] == "camel"
	_graze = data.get("grazing", false)
	var detail: Dictionary = data["livestock"]
	var size: Array = data["size"]
	var span := maxf(size[0], size[1]) / VoxelMapGeometry.UNIT
	name = "PackCamel" if _cameline else "SteppePony"
	rotation.y = PI * 0.5 if size[0] > size[1] else 0.0
	scale.z = span / (2.5 if _cameline else 2.0)
	root.add_child(self)
	_place = root.transform * transform
	var local := Shapes.spot_rng(root.position)
	_phase = local.randf_range(0.0, TAU)
	_speed = local.randf_range(0.81, 1.16)
	_coat = data.get("coat", "ba8253" if _cameline else "934323")
	_hair = data.get("wool" if _cameline else "mane", "573023" if _cameline else "271d20")
	_warm = Color(_coat).lightened(0.15).to_html(false)
	_dark = Color(_coat).darkened(0.24).to_html(false)
	_tip = Color(_hair).lightened(0.14).to_html(false)
	_joint(self, neck, Vector3(0, 0.59, 0.33) if _cameline else Vector3(0, 1.04, 0.26))
	_joint(neck, head, Vector3(0, 0.84, 0.54) if _cameline else Vector3(0, 0.653, 0))
	if not _cameline:
		head.scale.z = 1.16
	s.compact[self] = true
	if _cameline:
		_camel(data)
	else:
		_pony(data, detail)
	_face(detail.get("halter", ""), data.get("blaze", true))
	if detail.get("long_ears", false):
		for ear: Node3D in _ears:
			ear.scale = Vector3(1.25, 1.83, 1.12)
	if detail.get("lead", false) and not posts.is_empty():
		_lead(posts)
	_s = null
	pose(0.0, Vector2.INF)
	set_process(air != null)


func _joint(parent: Node3D, part: Node3D, at: Vector3) -> void:
	part.position = at
	parent.add_child(part)
	_s.compact[part] = true


func _pony(data: Dictionary, detail: Dictionary) -> void:
	# Deep chest, rounded haunch, tucked belly. A dark knee above each pale fetlock.
	_s.box(self, Vector3(0, 0.95, -0.12), Vector3(0.56, 0.46, 1.1), _coat)
	_s.box(self, Vector3(0, 1.158, -0.12), Vector3(0.45, 0.116, 1.03), _warm)
	_s.box(self, Vector3(0, 1.206, -0.515), Vector3(0.466, 0.123, 0.29), _coat)
	_s.box(self, Vector3(0, 1.259, -0.516), Vector3(0.309, 0.067, 0.179), _warm)
	_s.box(self, Vector3(0, 1.229, 0.211), Vector3(0.39, 0.128, 0.224), _coat)
	_s.box(self, Vector3(0, 0.75, -0.06), Vector3(0.39, 0.16, 0.78), _dark)
	for i: int in 4:
		var front := i < 2
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := 0.255 if front else -0.525
		var leg := Vector3(side * 0.19, 0, z)
		_s.box(self, leg + Vector3.UP * 0.925, Vector3(0.23, 0.49, 0.36), _coat)
		_s.box(self, leg + Vector3(side * 0.054, 1.143, -0.012), Vector3(0.092, 0.121, 0.242), _warm)
		_s.box(self, leg + Vector3(side * 0.103, 0.97, -0.066), Vector3(0.045, 0.259, 0.11), _dark)
		_s.box(self, leg + Vector3.UP * 0.66, Vector3(0.167, 0.24, 0.235), _dark)
		var step_z := (0.035 if front else -0.104) + side * 0.041
		var part: Node3D = self
		if walking:
			part = Node3D.new()
			_joint(self, part, leg + Vector3.UP * 0.68)
			hips.append(part)
			leg = Vector3.DOWN * 0.68
			step_z = 0.0
		_s.tilted_box(part, leg + Vector3(0, 0.52, step_z * 0.47), Vector3(0.136, 0.32, 0.14), _dark, Vector3(-step_z * 3.5, 0, 0))
		leg.z += step_z
		if walking:
			part = Node3D.new()
			_joint(hips[i], part, leg + Vector3.UP * 0.403)
			knees.append(part)
			leg = Vector3.DOWN * 0.403
		_s.box(part, leg + Vector3.UP * 0.403, Vector3(0.144, 0.142, 0.157), _hair)
		_s.box(part, leg + Vector3.UP * 0.25, Vector3(0.11, 0.28, 0.123), SOCK if i < int(detail.get("socks", 0)) else _hair)
		_s.box(part, leg + Vector3(0, 0.115, 0.017), Vector3(0.136, 0.091, 0.139), _tip)
		_s.box(part, leg + Vector3(0, 0.06, 0.044), Vector3(0.156, 0.12, 0.188), "312729")
	_s.box(self, Vector3(0, 1.047, -0.632), Vector3(0.5, 0.347, 0.205), _coat)
	_s.box(self, Vector3(0, 0.98, 0.335), Vector3(0.374, 0.47, 0.245), _coat)
	if detail.has("spots"):
		for side: float in [-1.0, 1.0]:
			for i: int in 9:
				var z := -0.49 + 0.131 * cos(_phase + i * 4.7)
				var size := 0.074 + 0.039 * sin(i * 2.37)
				_s.box(self, Vector3(side * 0.304, 1.13 - i * 0.042, z), Vector3(0.031, size, size * 1.37), detail["spots"])
	# The separate poll joint keeps the nose tucked when the neck swings down.
	_s.box(neck, Vector3(0, 0.15, 0), Vector3(0.365, 0.47, 0.357), _coat)
	_s.box(neck, Vector3(0, 0.407, -0.022), Vector3(0.285, 0.368, 0.296), _coat)
	_s.box(neck, Vector3(0, 0.574, -0.02), Vector3(0.232, 0.216, 0.212), _warm)
	for i: int in 7:
		var y := 0.068 + 0.094 * i
		var z := -0.2 + y * 0.11
		_s.box(neck, Vector3(0, y, z), Vector3(0.116, 0.156, 0.136), _hair)
		_s.box(neck, Vector3(-0.079, y, z - 0.02), Vector3(0.093, 0.103, 0.06 + 0.074 * (i % 2)), _tip if i % 3 == 1 else _hair)
		var fringe := 0.127 + 0.045 * sin(i * 1.53 + _phase)
		_s.box(neck, Vector3(0.103, y - 0.033, z + 0.021), Vector3(0.124, 0.119, fringe), _hair)
		_s.box(neck, Vector3(0.158, y - 0.066, z + fringe * 0.61), Vector3(0.047, 0.078, 0.106), _tip)
	_tail = Node3D.new()
	_joint(self, _tail, Vector3(0, 1.128, -0.682))
	for i: int in 4:
		var tip := Vector3(0, -0.209 * i - 0.061, -0.084 - 0.051 * mini(i, 2))
		_s.box(_tail, tip, Vector3(0.123 + 0.012 * i, 0.262, 0.147), _hair)
		_s.box(_tail, tip + Vector3(0.053, -0.052, -0.055), Vector3(0.074, 0.24, 0.074), _tip)
	if data.get("saddle", false):
		_saddle(data.get("cloth", "9b2d22"))


func _saddle(cloth: String) -> void:
	_s.box(self, Vector3(0, 1.252, -0.122), Vector3(0.684, 0.086, 0.61), cloth)
	_s.box(self, Vector3(0, 1.31, -0.126), Vector3(0.462, 0.059, 0.452), "97552d")
	_s.box(self, Vector3(0, 1.344, -0.126), Vector3(0.35, 0.038, 0.391), HIDE)
	for side: float in [-1.0, 1.0]:
		_s.box(self, Vector3(0, 1.371, -0.13 + side * 0.198), Vector3(0.372, 0.116, 0.083), "6b3622")
		var flank := Vector3(side * 0.326, 1.118, -0.122)
		_s.box(self, flank, Vector3(0.045, 0.317, 0.607), cloth)
		_s.box(self, flank - Vector3.UP * 0.139, Vector3(0.057, 0.034, 0.597), BRASS)
		for i: int in 5:
			_s.tilted_box(self, flank + Vector3(0, -0.067, i * 0.106 - 0.212), Vector3(0.063, 0.052, 0.052), SOCK, Vector3(PI * 0.25, 0, 0))
		var gear := flank + Vector3(side * 0.039, -0.134, 0.048)
		_s.box(self, gear, Vector3(0.044, 0.561, 0.072), HIDE)
		for end: float in [-1.0, 1.0]:
			_s.box(self, gear + Vector3(0, -0.27, end * 0.063), Vector3(0.055, 0.14, 0.033), BRASS)
		_s.box(self, gear - Vector3.UP * 0.33, Vector3(0.081, 0.035, 0.155), BRASS)


func _camel(data: Dictionary) -> void:
	# Folded long limbs, pale folded wrists forward, wool hanging down the belly.
	_s.box(self, Vector3(0, 0.519, -0.182), Vector3(0.731, 0.656, 1.33), _coat)
	_s.box(self, Vector3(0, 0.499, -0.82), Vector3(0.59, 0.54, 0.292), _dark)
	_s.box(self, Vector3(0, 0.168, -0.184), Vector3(0.573, 0.291, 1.04), _dark)
	for side: float in [-1.0, 1.0]:
		_s.box(self, Vector3(side * 0.288, 0.19, -0.604), Vector3(0.204, 0.361, 0.691), _coat)
		_s.box(self, Vector3(side * 0.32, 0.133, 0.213), Vector3(0.214, 0.26, 0.861), _coat)
		_s.box(self, Vector3(side * 0.329, 0.147, 0.568), Vector3(0.226, 0.184, 0.235), _warm)
		for i: int in 9:
			var tuft := 0.12 + 0.093 * sin(i * 4.5 + _phase)
			_s.box(self, Vector3(side * 0.37, 0.32, i * 0.136 - 0.77), Vector3(0.093, tuft, 0.137), _dark)
	for end: float in [-1.0, 1.0]:
		var hump := Vector3(0, 0.823, end * 0.351 - 0.198)
		_s.box(self, hump, Vector3(0.637, 0.209, 0.526), _coat)
		_s.box(self, hump + Vector3.UP * 0.143, Vector3(0.529, 0.163, 0.422), _warm)
		for i: int in (5 if end > 0 else 4):
			var size := 0.423 - i * 0.054
			var tier := hump + Vector3(0, 0.236 + 0.066 * i, -0.018 * i)
			_s.box(self, tier, Vector3(size, 0.109, size * 0.81), _coat if i == 0 else _hair)
			for side: float in [-1.0, 1.0]:
				var lock := tier + Vector3(size * side * 0.467, -0.06, (i % 3 - 1) * 0.068)
				_s.box(self, lock, Vector3(0.099, 0.162, 0.094), _tip)
		for i: int in 4:
			var crest := hump + Vector3(0, 0.467 + end * 0.033, i * 0.059 - 0.159)
			_s.box(self, crest, Vector3(0.111, 0.128 - (i % 2) * 0.054, 0.067), _tip if i == 2 else _hair)
	if data.get("load", false):
		var cloth: String = data.get("cloth", "843426")
		_s.box(self, Vector3(0, 0.904, -0.192), Vector3(0.94, 0.1, 0.288), cloth)
		for side: float in [-1.0, 1.0]:
			var bag := Vector3(side * 0.432, 0.627, -0.17)
			_s.box(self, bag, Vector3(0.26, 0.517, 0.64), cloth)
			_s.box(self, bag + Vector3.UP * 0.234, Vector3(0.278, 0.108, 0.607), "dc9957")
			for end: float in [-1.0, 1.0]:
				_s.box(self, bag + Vector3.BACK * end * 0.229, Vector3(0.294, 0.583, 0.043), HIDE)
				_s.box(self, bag + Vector3.UP * end * 0.096, Vector3(0.274, 0.028, 0.642), BRASS)
			_s.tilted_box(self, bag, Vector3(0.306, 0.118, 0.118), SOCK, Vector3(PI * 0.25, 0, 0))
	# Double curve of the swan neck, with longer wool on the throat.
	for i: int in 8:
		var t := i / 7.0
		var end := Vector3(0, 0.04 + 0.762 * t, 0.12 + 0.384 * (1.0 - pow(1.0 - t, 3.0)))
		var girth := 0.32 - 0.094 * t
		_s.box(neck, end, Vector3(girth, 0.235, girth), _coat)
		_s.box(neck, end + Vector3(0, -0.047, -girth * 0.52), Vector3(0.148, 0.217, 0.103), _hair)
		_s.box(neck, end + Vector3(0, -0.126, girth * 0.427), Vector3(0.214, 0.361, 0.107), _tip if i % 2 else _hair)


func _face(halter: String, blaze: bool) -> void:
	# Brow, cheek bones, tapered bridge, dark nostrils and lower lip.
	_s.box(head, Vector3(0, -0.015, 0.079), Vector3(0.288, 0.279, 0.295), _coat)
	_s.box(head, Vector3(0, 0.093, 0.105), Vector3(0.248, 0.079, 0.207), _warm)
	_s.box(head, Vector3(0, -0.034, 0.256), Vector3(0.216, 0.203, 0.253), _coat)
	_s.box(head, Vector3(0, -0.05, 0.409), Vector3(0.241, 0.15, 0.145), _dark)
	_joint(head, jaw, Vector3(0, -0.112, 0.114))
	_s.box(jaw, Vector3(0, -0.026, 0.165), Vector3(0.192, 0.088, 0.317), _dark)
	_s.box(jaw, Vector3(0, -0.031, 0.296), Vector3(0.184, 0.079, 0.099), _tip)
	if _cameline:
		_s.box(jaw, Vector3(0, -0.144, 0.054), Vector3(0.102, 0.177, 0.112), _hair)
		for i: int in 3:
			_s.tilted_box(jaw, Vector3(-0.18, -0.033 * i, 0.302), Vector3(0.292, 0.024, 0.024), "e6bd54" if i % 2 else "ab9b47", Vector3(0, 0.52 - i * 0.343, 0.25 + i * 0.149))
	else:
		_s.box(head, Vector3(0, 0.135, 0.038), Vector3(0.146, 0.102, 0.247), _hair)
		if blaze:
			_s.box(head, Vector3(0, 0.132, 0.162), Vector3(0.078, 0.025, 0.109), SOCK)
			_s.box(head, Vector3(0, 0.094, 0.226), Vector3(0.061, 0.104, 0.042), SOCK)
			_s.box(head, Vector3(0, 0.069, 0.295), Vector3(0.053, 0.035, 0.144), SOCK)
	for side: float in [-1.0, 1.0]:
		_s.box(head, Vector3(side * 0.146, 0.024, 0.159), Vector3(0.026, 0.064, 0.056), "1e161b")
		_s.box(head, Vector3(side * 0.158, 0.043, 0.166), Vector3(0.011, 0.018, 0.026), "ffead6")
		if _cameline:
			_s.box(head, Vector3(side * 0.143, 0.067, 0.16), Vector3(0.055, 0.035, 0.089), _hair)
		_s.box(head, Vector3(side * 0.088, -0.051, 0.48), Vector3(0.042, 0.043, 0.01), "342229")
		var ear := Node3D.new()
		_ears.append(ear)
		_joint(head, ear, Vector3(side * 0.11, 0.091, 0.015))
		_s.box(ear, Vector3(0, 0.071, 0), Vector3(0.068, 0.171, 0.074), _coat)
		_s.box(ear, Vector3(0, 0.152, -0.005), Vector3(0.047, 0.074, 0.056), _hair)
		_s.box(ear, Vector3(0, 0.09, 0.038), Vector3(0.039, 0.099, 0.018), "aa6150")
	if not halter.is_empty():
		_s.box(head, Vector3(0, -0.029, 0.344), Vector3(0.256, 0.236, 0.052), halter)
		_s.box(head, Vector3(0, 0, 0.074), Vector3(0.31, 0.284, 0.049), halter)
		for side: float in [-1.0, 1.0]:
			_s.box(head, Vector3(side * 0.139, -0.061, 0.208), Vector3(0.044, 0.045, 0.314), halter)
			_s.box(head, Vector3(side * 0.16, -0.061, 0.082), Vector3(0.045, 0.079, 0.072), BRASS)
			if _cameline:
				_s.box(head, Vector3(side * 0.166, -0.164, 0.082), Vector3(0.043, 0.163, 0.044), halter)
				_s.box(head, Vector3(side * 0.166, -0.245, 0.082), Vector3(0.057, 0.054, 0.062), BRASS)


func _lead(posts: Array[Vector3]) -> void:
	var anchor := posts[0]
	for post: Vector3 in posts:
		if post.distance_squared_to(_place.origin) < anchor.distance_squared_to(_place.origin):
			anchor = post
	_hitch = _place.affine_inverse() * anchor
	for i: int in 3:
		var strand := Node3D.new()
		_joint(self, strand, Vector3.ZERO)
		_rope.append(strand)
		_s.box(strand, Vector3.ZERO, Vector3.ONE, "bd8f53")


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or (_air.camera != null and not _air._seen(_place.origin, 2.0)):
		return
	var time := floorf(_air.clock * 30.0) / 30.0
	if time != _last:
		_last = time
		pose(time, _air.observer)


## The walker only attracts the animal's gaze, without moving it or consuming game RNG.
func pose(time: float, observer: Vector2) -> void:
	var t := time * _speed + _phase * 2.0
	var attention := 0.0
	var glance := 0.0
	if observer.is_finite():
		var local := _place.affine_inverse() * VoxelMapGeometry.point(observer)
		attention = 1.0 - smoothstep(2.1, 4.4, local.length())
		glance = clampf(atan2(local.x, maxf(0.4, local.z)), -0.82, 0.82)
	var feed := smoothstep(-0.26, 0.43, sin(t * 0.65) + (0.27 if _graze else -0.46))
	if not _rope.is_empty():
		feed *= 0.26
	feed *= 1.0 - attention
	var turn := lerpf(0.236 * sin(t * 0.88), glance, attention)
	var nod := 0.029 * sin(t * 2.67)
	var lean := (0.31 * feed if _cameline else 0.39 + 1.91 * feed) + nod
	neck.rotation = Vector3(lean, turn * 0.66, 0)
	head.rotation = Vector3((0.14 + 0.22 * feed if _cameline else 0.72 + 0.81 * feed) - lean + nod * 2.0, turn * 0.34, 0)
	var bite := smoothstep(-0.81, 0.07, sin(t * 1.314)) * (1.0 if _cameline else feed)
	jaw.rotation.x = bite * (0.109 + 0.094 * sin(t * 8.8))
	jaw.position.x = 0.026 * bite * cos(t * 8.8)
	for i: int in _ears.size():
		var twitch := pow(maxf(0.0, sin(t * 1.64 + i * 0.71)), 19.0)
		_ears[i].rotation = Vector3(-0.51 - 0.63 * twitch, 0, (0.29 + 0.38 * twitch) * (1 if i == 0 else -1))
	if not _cameline:
		_tail.rotation.z = 0.092 * sin(t * 2.48) + 0.64 * sin(t * 6.11) * pow(maxf(0.0, cos(t * 0.96)), 4.0)
	if not _rope.is_empty():
		var start := neck.transform * head.transform * Vector3(0, -0.132, 0.344)
		var before := start
		for i: int in _rope.size():
			var u := float(i + 1) / _rope.size()
			var after := start.lerp(_hitch, u) - Vector3.UP * (0.77 * u * (1.0 - u))
			var line := after - before
			var axis := Basis.looking_at(line, Vector3.UP).scaled_local(Vector3(0.036, 0.036, line.length() + 0.009))
			_rope[i].transform = Transform3D(axis, before.lerp(after, 0.5))
			before = after
