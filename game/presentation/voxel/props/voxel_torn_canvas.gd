extends RefCounted

## A campaign tent in three states. The same ridge, lacing and stitched
## panels settle over what remains of the frame, inside the old footprint.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const TIMBER := "50352b"
const ROPE := "cb9a61"
const IRON := "393139"
const BRASS := "c6914d"
const LENGTHS := 12
const COURSES := 8
var s: Shapes
var root: Node3D
var canvas: Color
var trim: String
var width: float
var depth: float
var height: float
var torn: bool
var flattened: bool


func build(shapes: Shapes, parent: Node3D, look: Dictionary, w: float, d: float, air: VoxelAmbience) -> void:
	s = shapes
	root = parent
	width = w
	depth = d
	height = float(look.get("height", 1.9))
	torn = look["damage"] == "torn"
	flattened = look["damage"] == "flattened"
	canvas = Color(String(look.get("canvas", "b39567")))
	trim = String(look.get("trim", "8f3932"))
	_frame()
	for side: int in [-1, 1]:
		_panel(side)
	if torn:
		# The loose half of the fly: three long strips and one broken off.
		_strip(air, 0.29, 0.18, 0.91, 0.24)
		_strip(air, 0.47, 0.14, 0.42, 2.57)
		_strip(air, 0.62, 0.16, 0.67, 4.81)
		_strip(air, 0.82, 0.21, 1.08, 1.62)
		_kit()
	else:
		# A snapped spar, with a splinter of fresh wood at the break.
		var a := _ridge(0.12) + Vector3.UP * 0.16
		var b := Vector3(width * 0.46, 0.19, depth * 0.38)
		_beam(a, b, 0.093, TIMBER)
		_beam(a.lerp(b, 0.86), b + Vector3(0.083, 0.012, 0.048), 0.044, "d7a778")
		_beam(a.lerp(b, 0.31), a.lerp(b, 0.39), 0.11, ROPE)


## Along the spine from back to front. One prop has gone under the
## buckled tent, both ends lean towards the ground under the flattened one.
func _ridge(t: float) -> Vector3:
	var z := (t - 0.5) * depth * 0.92
	if torn:
		return Vector3(0.0, height * (1.0 - 0.045*t), z)
	if flattened:
		return Vector3(width * (-0.29 + 0.16*t), height * (1.0 - 0.42*t), z)
	return Vector3(width * (0.24*t - 0.05), height * (1.0 - 0.74*t), z)


func _hem(side: int, t: float) -> Vector3:
	var y := height * (0.37 if torn else 0.14)
	return Vector3(side * width * 0.48, y, _ridge(t).z)


func _frame() -> void:
	var inset := Vector3(width * 0.072, 0, 0)
	_beam(_ridge(-0.055), _ridge(1.055), 0.12, TIMBER)
	for t: float in [0.09, 0.91]:
		var top := _ridge(t)
		var base := Vector3(0.0, 0.024, top.z)
		_beam(base, top + Vector3.UP * 0.205, 0.117, TIMBER)
		s.box(root, top + Vector3.UP * 0.106, Vector3(0.157, 0.074, 0.157), IRON)
		s.box(root, top + Vector3.UP * 0.194, Vector3(0.101, 0.055, 0.101), BRASS)
		for side: int in [-1, 1]:
			var eave := _hem(side, t) - inset * side
			_beam(top, eave, 0.071, "725036")
			if torn:
				_beam(eave, Vector3(eave.x, 0.03, eave.z), 0.094, TIMBER)
				var peg := Vector3(side * width * 0.45, 0.15, top.z * 0.66)
				_beam(eave, peg, 0.032, ROPE)
				_beam(peg + Vector3(0,-0.15,0), peg + Vector3(side*0.04,0.07,0), 0.073, IRON)
			s.box(root, eave, Vector3(0.112, 0.072, 0.116), ROPE)
		for wrap: int in 3:
			var at := top + Vector3(0, 0.028, (wrap-1)*0.052)
			s.box(root, at, Vector3(0.213, 0.177, 0.036), ROPE if wrap != 1 else trim)
	if torn:
		_beam(_hem(1, 0.075) - inset, _hem(1, 0.925) - inset, 0.072, TIMBER)
		_beam(_hem(1, 0.09) - inset, _ridge(0.53), 0.04, ROPE)
		_beam(_hem(1, 0.91) - inset, _ridge(0.53), 0.04, ROPE)


func _beam(a: Vector3, b: Vector3, gauge: float, dye: String) -> void:
	var line := b - a
	var turn := Vector3(-atan2(line.y, Vector2(line.x, line.z).length()), atan2(line.x, line.z), 0)
	s.tilted_box(root, (a + b)*0.5, Vector3(gauge, gauge, line.length()+0.014), dye, turn)


## A panel is made of narrow stepped folds. Seams hold it up, the cloth
## slackens between them. Holes break both the dyed hem and the old repair.
func _panel(side: int) -> void:
	var stitch := depth * 0.92 / LENGTHS
	for j: int in LENGTHS:
		var t := (j + 0.5) / LENGTHS
		var top := _ridge(t)
		var edge := _hem(side, t)
		var pitch := absf(edge.x - top.x) / COURSES
		var step := (top.y - edge.y) / COURSES
		var seam := j == 1 or j == 10
		var count := COURSES
		if torn and side > 0 and j >= 2:
			count = 1 if j != 11 else 4
		elif flattened and side < 0:
			count = 2 if j % 4 == 0 else 0
		elif j in [3, 7, 8]:
			count -= 1 if j != 7 else 2
		for i: int in count:
			if i in [3, 4] and j == 9:
				continue
			var at := top.lerp(edge, (i+0.5)/COURSES)
			var fade := 0.05 * sin(j * 2.8)
			var tint := canvas.lightened(fade) if fade > 0 else canvas.darkened(-fade)
			if seam or i == COURSES - 1:
				tint = Color(trim)
			elif i in [2, 3, 4] and j in [4, 5, 6]:
				tint = canvas.lightened(0.24 if j == 5 else 0.15)
			elif i > 5:
				tint = tint.darkened(0.24)
			if not seam:
				at.y -= 0.29 * step * sin(PI * i / COURSES)
			var thick := step + 0.072
			s.box(root, at, Vector3(pitch+0.012, thick, stitch+0.007), tint.to_html(false))
			if seam and i % 3 == 1:
				s.box(root, at + Vector3(0, thick*0.47, 0), Vector3(0.046, 0.045, 0.046), BRASS)
			if torn and i == COURSES-1:
				var skirt := edge.y * (0.73 + 0.21*sin(j*2.4))
				s.box(root, edge - Vector3.UP*skirt*0.5, Vector3(0.069, skirt+0.04, stitch), tint.darkened(0.3).to_html(false))


## The free ends follow the local wind. Keep the stitched edge at the
## pivot, so even in a crosswind each strip stays fixed to the ridge.
func _strip(air: VoxelAmbience, t: float, breadth: float, length: float, phase: float) -> void:
	var flap := Node3D.new()
	flap.position = _ridge(t) + Vector3(0.075, 0.02, 0)
	root.add_child(flap)
	s.compact[flap] = true
	if air != null:
		air.flutter(flap, phase, true)
	var step := width * length * 0.063
	for i: int in 9:
		var u := (i+0.5)/9.0
		var drop := height * 0.34 * length * (0.75*u + 0.28*u*u + 0.09*sin(6*u))
		var at := Vector3(step*(i+0.5), -drop, u*0.039*sin(phase+6*u))
		var dye := canvas.lightened(0.12 + 0.08*cos(phase+i*0.72))
		if i == 6:
			dye = Color(trim)
		var span := depth * breadth * (1.0-0.33*u)
		if i == 8:
			span *= 0.55
			at.z += span * 0.4
		s.box(flap, at, Vector3(step+0.019, height*length*0.063+0.012, span), dye.to_html(false))


## Bound lacquered kit case, its two brass corners just visible in the gap.
func _kit() -> void:
	var at := Vector3(width*0.16, 0.18, depth*0.10)
	s.box(root, at, Vector3(0.4, 0.32, 0.49), "502e25")
	s.box(root, at + Vector3.UP*0.103, Vector3(0.44, 0.091, 0.51), trim)
	for z: float in [-0.167, 0.167]:
		s.box(root, at + Vector3(0,0,z), Vector3(0.427, 0.34, 0.052), IRON)
		s.box(root, at + Vector3(0.213,0.081,z), Vector3(0.058, 0.08, 0.065), BRASS)
