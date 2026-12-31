extends RefCounted

## A laden cart facing +X. The team, shafts, wheels and folds of the tarp
## scale together to stay on the one rectangular furnishing.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Livestock = preload("res://presentation/voxel/props/voxel_livestock.gd")
const Stockyard = preload("res://presentation/voxel/props/voxel_stockyard.gd")
const IRON := "382d32"
const BRASS := "dda15a"
const BEAM := "522b22"
const LEATHER := "70281e"
const CORD := "d4a467"
const BED := Vector3(-1.03, 0, 0.11)
var s: Shapes
var frame: Node3D
var team: Livestock
var wheels: Array[Node3D] = []
var folds: Array[Node3D] = []
var _travelling: bool = false


func build(shapes: Shapes, root: Node3D, data: Dictionary, w: float, d: float, air: VoxelAmbience, travelling: bool = false) -> void:
	s = shapes
	frame = root
	_travelling = travelling
	frame.scale *= minf(w / 4.0, d / 2.5)
	_chassis()
	_cover(Color(String(data.get("cloth", "50484a"))))
	_team(air)
	if data.has("text"):
		_tablet(VoxelLettering.words(data))
	# The pole is pinned to the front corner, the light leaves with the cart.
	var bracket := Node3D.new()
	frame.add_child(bracket)
	bracket.position = Vector3(-0.184, 0.873, -0.584)
	bracket.rotation.y = PI * 0.5
	bracket.scale = Vector3.ONE * 0.55
	Stockyard.watch_lamp(s, bracket, Vector3.ZERO, {"height": 2.37, "energy": 2.1, "reach": 4.35, "dye": "ac3f26"})


func _chassis() -> void:
	s.box(frame, BED + Vector3.UP * 0.56, Vector3(0.15, 0.15, 2.01), BEAM)
	s.box(frame, BED + Vector3.UP * 0.72, Vector3(1.89, 0.124, 1.5), "905537")
	for side: int in [-1, 1]:
		var rail := BED + Vector3(0, 0.927, side * 0.72)
		s.box(frame, rail, Vector3(1.906, 0.306, 0.067), "794028")
		s.box(frame, rail + Vector3.UP * 0.123, Vector3(1.911, 0.061, 0.094), "b7713f")
		for end: int in [-1, 1]:
			var cap := rail + Vector3(0.848 * end, 0.011, 0)
			s.box(frame, cap, Vector3(0.104, 0.424, 0.112), IRON)
			s.box(frame, cap + Vector3.UP * 0.125, Vector3(0.049, 0.051, 0.137), BRASS)
		_wheel(BED + Vector3(0, 0.56, side * 0.922), side)
		# Shafts slope from under the bed to the breast strap.
		var a := BED + Vector3(-0.67, 0.635, side * 0.511)
		var b := Vector3(1.148, 0.935, -0.244 + side * 0.423)
		var span := b - a
		var angle := Vector3(-asin(span.y / span.length()), atan2(span.x, span.z), 0)
		s.tilted_box(frame, (a + b) * 0.5, Vector3(0.089, 0.099, span.length()), BEAM, angle)
		for t: float in [0.69, 0.94, 0.982]:
			s.tilted_box(frame, a.lerp(b, t), Vector3(0.117, 0.127, 0.075), BRASS if t > 0.96 else LEATHER, angle)


func _wheel(hub: Vector3, side: int) -> void:
	var part := frame
	if _travelling:
		part = Node3D.new()
		part.name = "Wheel%d" % wheels.size()
		frame.add_child(part)
		wheels.append(part)
		s.compact[part] = true
		part.position = hub
		hub = Vector3.ZERO
	for i: int in 16:
		var a := TAU * i / 16
		var axis := Vector3(cos(a), sin(a), 0)
		var angle := Vector3(0, 0, a)
		s.tilted_box(part, hub + axis * 0.482, Vector3(0.116, 0.21, 0.101), "9a4f2e", angle)
		s.tilted_box(part, hub + axis * 0.541, Vector3(0.036, 0.222, 0.116), IRON, angle)
		if i % 2 == 0:
			s.tilted_box(part, hub + axis * 0.235, Vector3(0.437, 0.051, 0.061), "693321", angle)
			s.box(part, hub + axis * 0.482, Vector3(0.042, 0.042, 0.124), BRASS)
	s.box(part, hub, Vector3(0.186, 0.186, 0.258), IRON)
	s.box(part, hub + Vector3(0, 0, side * 0.141), Vector3(0.115, 0.115, 0.086), BRASS)


## The oilcloth spans three hoops and sags between them. A pair of ropes
## cinch it in, following the same stepped profile down to the knots.
func _cover(cloth: Color) -> void:
	const WIDTHS := [0.785, 0.732, 0.642, 0.524, 0.382, 0.209]
	const RISE := [1.515, 1.682, 1.815, 1.921, 2.009, 2.058]
	const FOLDS := [0.014, 0.062, 0.008, -0.065, -0.022, 0.034, -0.051, -0.085, -0.022, 0.053, 0.011]
	for strip: int in FOLDS.size():
		var x := (strip - 5) * 0.168
		var fold: float = FOLDS[strip]
		var tied := strip == 2 or strip == 8
		var part := frame
		if _travelling and strip > 2 and strip < 8:
			part = Node3D.new()
			part.name = "Fold%d" % strip
			frame.add_child(part)
			folds.append(part)
			s.compact[part] = true
		var hem := 1.012 + 0.062 * sin(strip * 2.34)
		var bottom := hem
		for j: int in WIDTHS.size():
			var top: float = RISE[j] + fold
			var width: float = WIDTHS[j] + (fold * 0.41 if j < 3 else 0.0)
			var centre := BED + Vector3(x, (bottom + top) * 0.5, 0)
			var tint := cloth.lightened(maxf(0, fold + j * 0.013)).darkened(maxf(0, -fold * 1.6))
			s.box(part, centre, Vector3(0.168, top - bottom, width * 2), tint.to_html(false))
			if tied:
				for side: int in [-1, 1]:
					var at := centre + Vector3(0, 0.018, side * (width + 0.012))
					s.box(frame, at, Vector3(0.061, top - bottom + 0.023, 0.047), CORD)
					if j > 0:
						var overlap: float = WIDTHS[j - 1] - width
						var step := BED + Vector3(x, bottom + 0.016, side * (width + overlap * 0.5 + 0.018))
						s.box(frame, step, Vector3(0.061, 0.037, overlap + 0.048), CORD)
			bottom = top
		# The patch follows the dip between the two lashings.
		if strip >= 4 and strip <= 6:
			var patch := BED + Vector3(x, bottom + 0.022, -0.026)
			s.box(part, patch - Vector3.UP * 0.06, Vector3(0.168, 0.12, 0.319), "506777" if strip == 5 else "465967")
			for side: int in [-1, 1]:
				s.box(part, patch + Vector3(0, 0.008, side * 0.127), Vector3(0.081, 0.019, 0.029), "baa279")
		if tied:
			s.box(frame, BED + Vector3(x, bottom + 0.017, 0), Vector3(0.061, 0.038, 0.487), CORD)
			for side: int in [-1, 1]:
				var knot := BED + Vector3(x, hem, side * 0.802)
				s.box(frame, knot, Vector3(0.112, 0.131, 0.113), "ad693e")
				for i: int in [-1, 1]:
					s.tilted_box(frame, knot + Vector3(i * 0.038, -0.101, 0), Vector3(0.039, 0.184 + i * 0.047, 0.043), CORD, Vector3(0, 0, i * 0.32))
	# Overlapping end flaps, laced together above the tailboard.
	for end: int in [-1, 1]:
		for i: int in 6:
			var seam := BED + Vector3(end * 0.932, 1.726 - i * 0.123, i * 0.016)
			s.box(frame, seam, Vector3(0.047, 0.124, 0.132 + i * 0.019), cloth.darkened(0.31).to_html(false))
			s.box(frame, seam + Vector3(end * 0.026, 0, 0), Vector3(0.021, 0.033, 0.113), "c09258")
		var rail := BED + Vector3(end * 0.902, 0.909, 0)
		s.box(frame, rail, Vector3(0.09, 0.302, 1.381), "814c2d")
		for i: int in 4:
			s.box(frame, rail + Vector3(0, 0.074, (i - 1.5) * 0.359), Vector3(0.13, 0.075, 0.068), IRON)


func _team(air: VoxelAmbience) -> void:
	# Setting the hitch position before build keeps the animated neck and
	# observer in the same frame, including when the whole team is turned.
	var mule := Livestock.new()
	team = mule
	mule.walking = _travelling
	mule.position = Vector3(0.866, 0, -0.244)
	mule.scale.y = 0.96
	mule.build(s, frame, {
		"kind": "horse", "coat": "926244", "mane": "33262c", "blaze": false,
		"size": [1.76 * VoxelMapGeometry.UNIT, 0.68 * VoxelMapGeometry.UNIT],
		"grazing": true, "livestock": {"halter": LEATHER, "socks": 2, "long_ears": true}
	}, air, [])
	mule.name = "DraughtMule"
	s.box(mule.head, Vector3(0, -0.051, 0.424), Vector3(0.249, 0.16, 0.108), "dfbe99")
	s.box(mule, Vector3(0, 1.274, -0.164), Vector3(0.661, 0.095, 0.257), LEATHER)
	for side: int in [-1, 1]:
		var strap := Vector3(side * 0.318, 1.051, -0.164)
		s.box(mule, strap, Vector3(0.081, 0.467, 0.218), LEATHER)
		s.box(mule, strap, Vector3(0.095, 0.327, 0.056), BRASS)
		s.box(mule, strap - Vector3.UP * 0.142, Vector3(0.244, 0.13, 0.144), IRON)
	# Loose wisps where the nose reaches at the bottom of its grazing arc.
	if _travelling:
		return
	for i: int in 17:
		var at := Vector3(1.63 + 0.157 * cos(i * 2.36), 0.032 + 0.017 * (i % 3), -0.23 + 0.261 * sin(i * 3.87))
		s.tilted_box(frame, at, Vector3(0.341, 0.041, 0.046), "eec15c" if i % 3 else "b7752d", Vector3(0, i * 0.49, 0.16))


func _tablet(mark: String) -> void:
	var board := Node3D.new()
	frame.add_child(board)
	board.position = Vector3(0.354, 0.505, -0.725)
	board.rotation = Vector3(-0.37, PI, 0.043)
	for side: int in [-1, 1]:
		s.box(board, Vector3(side * 0.233, 0.294, 0), Vector3(0.04, 0.225, 0.04), CORD)
	s.box(board, Vector3.ZERO, Vector3(0.852, 0.576, 0.054), BEAM)
	s.box(board, Vector3(0, 0, 0.032), Vector3(0.796, 0.521, 0.033), "e3ab62")
	var title := Label3D.new()
	title.text = mark.replace(" · ", "\n")
	title.position.z = 0.056
	title.font_size = 48
	title.outline_size = 0
	title.modulate = Color("40211b")
	# Four characters across the board.
	title.pixel_size = 0.77 / (4 * title.font_size)
	VoxelLettering.lay(title, Vector2(0.775, 0.5))
	board.add_child(title)
