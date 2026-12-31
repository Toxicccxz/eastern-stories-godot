extends RefCounted

## A horned, whiskered dragon on the snake rig. The head stays near the actor's
## pivot. The body winds away from it, exposing both pairs of claws to the high
## camera. The coils, scale pattern and motion all live in the figure's space.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const SPINE: Array[Vector3] = [
	Vector3(0, 0.48, 0.29), Vector3(-0.11, 0.45, 0.22), Vector3(-0.22, 0.40, 0.18),
	Vector3(-0.31, 0.33, 0.13), Vector3(-0.37, 0.27, 0.04), Vector3(-0.37, 0.22, -0.07),
	Vector3(-0.30, 0.16, -0.16), Vector3(-0.18, 0.13, -0.20), Vector3(-0.05, 0.12, -0.22),
	Vector3(0.09, 0.15, -0.24), Vector3(0.21, 0.19, -0.29), Vector3(0.30, 0.21, -0.38),
	Vector3(0.34, 0.20, -0.50), Vector3(0.30, 0.16, -0.62), Vector3(0.21, 0.13, -0.72),
	Vector3(0.09, 0.11, -0.78), Vector3(-0.04, 0.10, -0.82), Vector3(-0.15, 0.12, -0.89),
	Vector3(-0.22, 0.15, -1.0), Vector3(-0.23, 0.17, -1.12),
]
const INK: String = "173047"
const IVORY: String = "ffefcb"
const EYE_CENTRE := Vector3(0, 0.046, 0.116)

var _bones: Array[Node3D] = []
var _whiskers: Array[Node3D] = []
var _eyes: Node3D
var _mirror: float
var _hover: float
var _curl: float
var _swim: float = 0.0
var _pearl: String
var _silk: String
var _shade: String
var _belly: String
var _line: String
var _mane: String


func build(root: Node3D, colors: Array, belly: String, bands: String, crest: String, fallen: bool) -> void:
	var slot: int = root.get_parent().get_index()
	_mirror = 1.0 if slot % 2 == 0 else -1.0
	_hover = 0.17 if slot % 3 == 0 else 0.0
	_curl = 0.18*cos(slot*1.79)
	_pearl = String(colors[0])
	_silk = String(colors[1 % colors.size()])
	_shade = String(colors[2 % colors.size()])
	_belly = belly
	_line = bands if not bands.is_empty() else "326282"
	_mane = crest if not crest.is_empty() else "57aaba"
	var s := Shapes.new()
	for i: int in SPINE.size():
		var bone := Node3D.new()
		root.add_child(bone)
		_bones.append(bone)
		if i == 0:
			if not fallen:
				_eyes = Node3D.new()
				bone.add_child(_eyes)
			_head(s, bone)
		else:
			_scales(s, bone, i)
		if i == 4 or i == 12:
			for side: float in [-1.0, 1.0]:
				_claw(s, bone, side, i == 4)
		if i == SPINE.size() - 1:
			_plume(s, bone)
	# One satin finish catches the light as the scales turn. The colours
	# share a MultiMesh on each moving piece.
	if not fallen:
		s._plain_material().roughness = 0.34
	s.pool_plain_colours()
	s.flush()


## Aim between the eyes, following the actual pose when the head turns or rests.
func head_position() -> Vector3:
	return _bones[0].to_global(EYE_CENTRE)


func pose(clock: float, walking: bool, delta: float, fallen: bool) -> void:
	_swim = move_toward(_swim, 1.0 if walking else 0.0, delta*2.3)
	var breath: float = sin(clock*1.41)
	for i: int in SPINE.size():
		var t: float = float(i)/(SPINE.size() - 1)
		var p: Vector3 = SPINE[i]
		var wave: float = sin(clock*1.13 - t*6.0)
		# The tail follows the shoulders, flicking wider as the beast glides.
		p.x *= _mirror
		p.x += wave*(0.045 + 0.035*_swim + 0.18*t*t*t*t) + _curl*t
		p.z += sin(clock*0.85 - t*6.5)*(0.026 + 0.05*t)
		if fallen:
			p.y = lerpf(0.12, 0.035, t*t)
		else:
			p.y += _hover + _swim*0.055 + breath*0.038*maxf(0.0, 1.0 - t*2.0)
			p.y += (0.017 + _hover*0.28)*sin(clock*1.62 - t*7.0)
		_bones[i].position = p
	_fit_scales()
	_bones[0].rotation = Vector3(-0.12 + 0.09*breath, 0.42*_mirror + _curl + 0.25*sin(clock*0.72), 0.06*cos(clock*1.2))
	if fallen:
		_bones[0].rotation.z = _mirror*1.15
	if _eyes != null:
		_eyes.visible = not fallen
	for i: int in _whiskers.size():
		_whiskers[i].rotation.x = 0.16*sin(clock*1.9 + i*0.8)


## Draw the head along the sweep. The following joints can uncoil but the
## distance between scales cannot grow with the speed of the dive.
func follow(line: PackedVector3Array, face: Vector3, weight: float) -> void:
	for i: int in _bones.size():
		var point := _bones[i].position.lerp(line[i], weight)
		if i > 0:
			var ahead := _bones[i - 1].position
			point = ahead + (point - ahead).limit_length(0.145)
		_bones[i].position = point
	_bones[0].quaternion = _bones[0].quaternion.slerp(Basis.looking_at(face, Vector3.UP, true).get_rotation_quaternion(), weight)
	_fit_scales()


func _fit_scales() -> void:
	for i: int in range(1, SPINE.size()):
		# Fit each scale to its neighbours so the tail never breaks apart
		# on the outside of a bend, even at the widest part of the stroke.
		var front: Vector3 = _bones[i - 1].position - _bones[i].position
		var back: Vector3 = _bones[i].position - _bones[mini(i + 1, SPINE.size() - 1)].position
		var along := front + back
		if along.is_zero_approx():
			continue
		var up := Vector3.BACK if along.cross(Vector3.UP).is_zero_approx() else Vector3.UP
		var turn := Basis.looking_at(along, up, true)
		turn.z *= maxf(0.85, maxf(front.length(), back.length())/0.132)
		_bones[i].basis = turn


## Over how it lies: the neck shot out at the other (`out` 1) or drawn back in a bend (below 0).
## `still`: how far it has left its own swaying for that.
func strike(out: float, nod: float, gape: float, still: float) -> void:
	const NECK: int = 7
	# (Its head is over theirs as it is: what puts another's nose up brings its down to them.)
	var bows: float = maxf(0.0, -nod)*0.62
	for i: int in NECK:
		var near: float = 1.0 - float(i)/NECK
		_bones[i].position += Vector3(0, 0.05*absf(out) - bows, 0.3*out if out > 0.0 else 0.16*out)*near*near
	_bones[0].rotation = _bones[0].rotation.lerp(Vector3(maxf(0.0, nod) - gape*0.25, _bones[0].rotation.y*(1.0 - minf(1.0, absf(out))), 0), still)


## Where that part of it is, in the world.
func part_at(part: StringName) -> Vector3:
	match part:
		&"jaws":
			return _bones[0].global_transform*Vector3(0, -0.03, 0.3)
		&"paw":
			return _bones[4].global_transform*Vector3(0.24, -0.15, 0.15)
		&"crown":
			return _bones[0].global_transform*Vector3(0, 0.12, 0.05)
	return _bones[2].global_position


func _scales(s: Shapes, bone: Node3D, i: int) -> void:
	# The bright upper edges overlap their blue under-scales like roof tiles.
	var r: float = 0.115 - 0.084*smoothstep(9.0, 20.0, float(i))
	s.box(bone, Vector3.ZERO, Vector3(1.82*r, 1.55*r, 0.166), _shade)
	s.box(bone, Vector3(0, -0.74*r, 0), Vector3(1.26*r, 0.37*r, 0.15), _belly)
	for side: float in [-1.0, 1.0]:
		s.tilted_box(bone, Vector3(side*0.87*r, 0.03*r, 0.008), Vector3(0.36*r, 1.09*r, 0.147),
			_silk, Vector3(0, -0.16*side, 0))
		var slope := Vector3(0.08, 0.22*side, -0.52*side)
		s.tilted_box(bone, Vector3(side*0.57*r, 0.64*r, 0), Vector3(1.12*r, 0.42*r, 0.163), _mane, slope)
		s.tilted_box(bone, Vector3(side*0.56*r, 0.72*r, 0.012), Vector3(1.13*r, 0.4*r, 0.131),
			_pearl if i % 3 else _silk, slope)
	# A dark leading edge on each swept-back dorsal spine.
	var fin: float = r*(1.24 if i < 6 else 0.78)
	s.tilted_box(bone, Vector3(0, r*1.04, -0.02), Vector3(r*0.55, fin, 0.09), _line, Vector3(-0.74, 0, 0))
	s.tilted_box(bone, Vector3(0, r*1.18, -0.015), Vector3(r*0.33, fin, 0.065), _mane, Vector3(-0.86, 0, 0))


func _claw(s: Shapes, bone: Node3D, side: float, front: bool) -> void:
	var reach: float = 1.0 if front else -1.0
	var elbow := Vector3(0.19*side, -0.06, -0.08*reach)
	var wrist := Vector3(0.235*side, -0.135, 0.052*reach)
	_strip(s, bone, Vector3(0.06*side, 0, 0), elbow, 0.081, _shade)
	_strip(s, bone, elbow, wrist, 0.062, _silk)
	_strip(s, bone, elbow, elbow + Vector3(0.02*side, 0.035, -0.088), 0.034, _mane)
	s.box(bone, wrist, Vector3(0.09, 0.047, 0.075), _pearl)
	for digit: int in range(-1, 2):
		var tip: Vector3 = wrist + Vector3(0.055*digit + 0.024*side, -0.014, 0.083 - 0.017*absf(digit))
		_strip(s, bone, wrist + Vector3(0.029*digit, 0, 0), tip, 0.024, IVORY)
		_strip(s, bone, tip, tip + Vector3(0, -0.031, 0.024), 0.018, _line)


func _plume(s: Shapes, bone: Node3D) -> void:
	for i: int in range(-2, 3):
		var end := Vector3(i*0.056, 0.06 + 0.021*i, -0.25 + absf(i)*0.061)
		_strip(s, bone, Vector3.ZERO, end*0.68, 0.049, _line if i % 2 else _mane)
		_strip(s, bone, end*0.63, end, 0.026, _pearl if i % 2 else _silk)


func _head(s: Shapes, bone: Node3D) -> void:
	# High temples and swept cheek fins frame a much narrower, long muzzle.
	s.box(bone, Vector3(0, -0.009, -0.018), Vector3(0.285, 0.197, 0.253), _silk)
	s.box(bone, Vector3(0, 0.069, 0.012), Vector3(0.228, 0.111, 0.217), _pearl)
	s.box(bone, Vector3(0, -0.09, 0.158), Vector3(0.173, 0.061, 0.276), _shade)
	s.box(bone, Vector3(0, -0.058, 0.218), Vector3(0.186, 0.031, 0.173), INK)
	s.box(bone, Vector3(0, -0.011, 0.196), Vector3(0.18, 0.081, 0.242), _pearl)
	s.box(bone, Vector3(0, 0.015, 0.279), Vector3(0.215, 0.083, 0.102), _silk)
	s.box(bone, Vector3(0, 0.037, 0.321), Vector3(0.154, 0.057, 0.037), _mane)
	_strip(s, bone, Vector3(0, 0.09, 0.1), Vector3(0, 0.036, 0.263), 0.059, _silk)
	_strip(s, bone, Vector3(0, -0.1, 0.271), Vector3(0, -0.255, 0.167), 0.048, _mane)
	for side: float in [-1.0, 1.0]:
		s.box(bone, Vector3(0.056*side, 0.059, 0.301), Vector3(0.04, 0.019, 0.045), INK)
		_strip(s, bone, Vector3(0.088*side, -0.025, 0.262), Vector3(0.092*side, -0.1, 0.247), 0.025, IVORY)
		_strip(s, bone, Vector3(0.067*side, -0.091, 0.259), Vector3(0.041*side, -0.199, 0.189), 0.04, _pearl)
		# Eyes set forward under raised brows, visible even in the map view.
		var eye := EYE_CENTRE + Vector3(0.118*side, 0, 0)
		var turn := Vector3(-0.33, 0.57*side, 0.26*side)
		s.tilted_box(bone, eye, Vector3(0.108, 0.074, 0.052), INK, turn)
		if _eyes != null:
			var gaze: Vector3 = eye + Vector3(0.014*side, 0.008, 0.023)
			s.tilted_box(_eyes, gaze, Vector3(0.052, 0.04, 0.023), "ffa235:glow", turn)
			s.tilted_box(_eyes, gaze + Vector3(0.003*side, 0.004, 0.012), Vector3(0.02, 0.034, 0.011), INK, turn)
			s.box(_eyes, gaze + Vector3(0.011*side, 0.015, 0.016), Vector3.ONE*0.012, _pearl)
		_strip(s, bone, Vector3(0.055*side, 0.075, 0.155), Vector3(0.199*side, 0.135, 0.038), 0.051, _mane)
		_strip(s, bone, Vector3(0.06*side, 0.099, 0.15), Vector3(0.184*side, 0.165, 0.001), 0.035, _pearl)
		for i: int in 4:
			var root := Vector3(0.118*side, 0.083 - i*0.05, -0.015 + i*0.026)
			var lock := Vector3((0.188 + i*0.013)*side, 0.19 - i*0.118, -0.244 + 0.036*i)
			_strip(s, bone, root, root.lerp(lock, 0.76), 0.075, _line if i % 2 else _mane)
			_strip(s, bone, root.lerp(lock, 0.57), lock, 0.043, _silk if i % 2 else _mane)
		_horn(s, bone, side)
		_whisker(s, bone, side)


func _horn(s: Shapes, bone: Node3D, side: float) -> void:
	var root := Vector3(0.087*side, 0.1, -0.061)
	var fork := Vector3(0.17*side, 0.236, -0.161)
	var bend := Vector3(0.221*side, 0.258, -0.298)
	_strip(s, bone, root, fork, 0.058, "b38c55")
	_strip(s, bone, fork, bend, 0.044, "dfbc7b")
	_strip(s, bone, bend, Vector3(0.194*side, 0.334, -0.398), 0.029, IVORY)
	_strip(s, bone, fork, Vector3(0.153*side, 0.347, -0.185), 0.032, IVORY)
	_strip(s, bone, bend, Vector3(0.298*side, 0.312, -0.298), 0.023, IVORY)


func _whisker(s: Shapes, bone: Node3D, side: float) -> void:
	var root := Node3D.new()
	root.position = Vector3(0.089*side, -0.021, 0.292)
	bone.add_child(root)
	_whiskers.append(root)
	# A long bow dipping to a finer, upturned curl.
	var bow := Vector3(0.295*side, -0.021, 0.01)
	var tangent := Vector3(0.051*side, -0.078, -0.08)
	var prev := Vector3.ZERO
	for i: int in range(1, 13):
		var t: float = i/6.0
		var tip: Vector3
		if i <= 6:
			tip = Vector3.ZERO.bezier_interpolate(Vector3(0.13*side, 0.08, 0.128), bow - tangent, bow, t)
		else:
			tip = bow.bezier_interpolate(bow + tangent, Vector3(0.367*side, -0.17, -0.274),
				Vector3(0.286*side, -0.008, -0.28), t - 1.0)
		_strip(s, root, prev, tip, 0.023 - t*0.007, IVORY if i <= 8 else _pearl)
		prev = tip


## A narrow voxel from one joint to the next, with a little overlap at each end.
func _strip(s: Shapes, bone: Node3D, a: Vector3, b: Vector3, width: float, tone: String) -> void:
	var span: Vector3 = b - a
	var size := Vector3(width, width, span.length() + width*0.45)
	var axes := Basis.looking_at(span, Vector3.UP, true).scaled_local(size)
	s._instance(bone, Transform3D(axes, (a + b)*0.5), tone, s.cube)
