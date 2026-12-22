extends RefCounted

## Mineral pigment on old plaster. Each seated figure has a roundel,
## a personal attribute and a short panel of faded writing. Keep the
## layers on the wall node so that the cutaway lifts the whole painting.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")

var _s: Shapes
var _root: Node3D
var _ink: String
var _gold: String
var _scale_x: float
var _centre: float
var _rng: RandomNumberGenerator


static func paint(s: Shapes, root: Node3D, width: float, data: Dictionary) -> void:
	var mural := new()
	mural._s = s
	mural._root = root
	mural._ink = String(data["mineral"])
	mural._gold = String(data.get("gold", "dba75d"))
	var count := maxi(1, int(data.get("figures", 1)))
	var first := int(data.get("seed", 0))
	var robes: Array = data.get("robes", ["ad4531", "ab7738", "418383"])
	var step := width / count
	mural._rng = Shapes.spot_rng(root.position, first)
	mural._frame(width, String(data.get("ground", "315352")))
	mural._scale_x = minf(1.0, step * 0.5)
	for i: int in count:
		mural._centre = (i + 0.5) * step - width * 0.5
		mural._figure(first + i, String(robes[posmod(first + i, robes.size())]))


func _frame(width: float, ground: String) -> void:
	_s.box(_root, Vector3(0, 2.28, 0.03), Vector3(width, 3.28, 0.08), ground)
	for y: float in [0.65, 3.91]:
		_s.box(_root, Vector3(0, y, 0.077), Vector3(width, 0.157, 0.063), "753224")
		_s.box(_root, Vector3(0, y, 0.116), Vector3(width, 0.037, 0.021), _gold)
	var n := maxi(1, roundi(width / 0.26))
	for i: int in n:
		var x := (i + 0.5) * width / n - width * 0.5
		var h := _rng.randf_range(0.1, 0.47)
		_s.box(_root, Vector3(x, 0.76 + h * 0.5, 0.079), Vector3(width / n, h, 0.014), "466968")
		if i % 2 == 0:
			_s.box(_root, Vector3(x, 3.73, 0.085), Vector3(0.113, 0.09, 0.026), "bd7a44")


func _stroke(x: float, y: float, w: float, h: float, layer: int, tone: String) -> void:
	var at := Vector3(_centre + x * _scale_x, y, 0.09 + 0.009 * layer)
	_s.box(_root, at, Vector3(w * _scale_x, h, 0.011), tone)


func _figure(index: int, robe: String) -> void:
	var turn := 1.0 if index % 2 else -1.0
	var offset := (index % 4 - 1.5) * 0.065
	var face := 2.77 + offset
	var cheek := "d4a071" if index % 3 else "a97151"
	var shade := Color(robe).darkened(0.33).to_html(false)
	# Broken bands of cloud above a green crag.
	for step: int in 3:
		var x := (0.34 + step * 0.121) * turn
		_stroke(x, 3.32 - 0.108 * step, 0.42, 0.111, 0, "669598")
		_stroke(-0.07 * turn, 0.938 + 0.14 * step, 1.61 - 0.19 * step, 0.143, 0, "739080" if step == 1 else "557060")
	# Two rings outlined in ochre, with a fine inner line of verdigris.
	for j: int in 9:
		var t := (j - 4) * 0.115
		var span := sqrt(0.285 - t * t) * 2.0
		_stroke(0, face + t, span, 0.115, 1, _gold)
		_stroke(0, face + t, span - 0.132, 0.115, 2, "77a490")
	# Hem, robes crossed over the knee, sash and shoulders.
	_stroke(0, 1.51, 1.34, 0.27, 3, shade)
	_stroke(0.08 * turn, 1.72, 1.34, 0.33, 4, robe)
	_stroke(-0.22 * turn, 1.48, 0.75, 0.06, 5, _gold)
	_stroke(0, 2.13 + offset * 0.5, 0.85, 0.77 + offset, 4, robe)
	_stroke(-turn * 0.37, 2.02, 0.33, 0.58, 5, shade)
	for j: int in 5:
		_stroke((0.263 - j * 0.124) * turn, face - 0.39 - j * 0.137, 0.133, 0.151, 6, _gold)
	# Bent head, brows, nose and a beard ranging from stubble to silver.
	var x := 0.084 * turn
	_stroke(x, face, 0.458, 0.48, 5, cheek)
	_stroke(x, face + 0.267, 0.311, 0.083, 5, cheek)
	_stroke(-turn * 0.169, face - 0.071, 0.123, 0.156, 6, "dfb384")
	_stroke(x + turn * 0.086, face, 0.145, 0.042, 7, _ink)
	_stroke(x + turn * 0.193, face - 0.068, 0.104, 0.113, 7, "f1cb99")
	if index % 3:
		var hair := _ink if index % 3 == 1 else "d8d4b8"
		_stroke(x, face - 0.203, 0.378, 0.132, 7, hair)
		_stroke(x + turn * 0.073, face - 0.35, 0.19, 0.22, 8, hair)
	# The bowl, a pilgrim's staff or a half-open scripture.
	_stroke(turn * 0.303, 2.012, 0.32, 0.14, 7, cheek)
	match index % 4:
		0, 3:
			_stroke(turn * 0.337, 2.146, 0.36, 0.147, 8, _ink)
			_stroke(turn * 0.337, 2.237, 0.47, 0.061, 8, _gold)
		1:
			_stroke(turn * 0.526, 2.289, 0.077, 1.91, 8, _gold)
			_stroke(turn * 0.526, 3.193, 0.217, 0.209, 9, _gold)
			_stroke(turn * 0.526, 3.193, 0.11, 0.104, 10, _ink)
		2:
			_stroke(turn * 0.26, 2.14, 0.55, 0.27, 8, "e5c18a")
			_stroke(turn * 0.26, 2.14, 0.042, 0.273, 9, _ink)
	# One column beside each figure, ending with a seal.
	_stroke(-0.8 * turn, 2.555, 0.26, 1.715, 6, "dcb47c")
	for j: int in 9:
		_stroke(-0.8 * turn, 3.275 - 0.153 * j, _rng.randf_range(0.055, 0.149), 0.082, 7, _ink)
	_stroke(-0.8 * turn, 1.855, 0.151, 0.147, 7, "ad392a")
	for i: int in 7:
		_stroke(_rng.randf_range(-0.76, 0.76), _rng.randf_range(0.87, 1.56), _rng.randf_range(0.04, 0.141), 0.068, 8, "b4aa86")
