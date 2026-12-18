extends RefCounted

## A pair of stone leaves sealed in a deep, free-standing frame. Its
## lintel is carved on both faces, including the face inside the mound.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const CROW := [
	"#...............##..................#",
	"##...............####..............##",
	"b###............b##.###..........###b",
	".b######.........####.b......######b.",
	".#bb#######......b##......#######bb#.",
	"..###bb######b...###...b######bb###..",
	"..b.###bb####bb.#####.bb####bb###.b..",
	"....b.###bb#####b###b#####bb###.b....",
	"......b.##bb.b.#b###b#.b.bb##.b......",
	"........b.#b...bb###bb...b#.b........",
	"..........b....#######....b..........",
	"..............##..#..##..............",
	"..............#...#...#..............",
	".............##...#...##.............",
	"............###..###..###............",
]

var s: Shapes
var body: Node3D
var stones: Array
var mortar: String
var bronze: String
var gilt: String
var patina: String
var rng: RandomNumberGenerator


func _init(shapes: Shapes, holder: Node3D) -> void:
	s = shapes
	body = holder
	rng = Shapes.spot_rng(body.position, 489)


func build(w: float, d: float, h: float, data: Dictionary) -> void:
	stones = data.get("stones", ["40515a", "58676b", "728080", "89908a"])
	mortar = data.get("mortar", "21303a")
	var frieze: Dictionary = data.get("frieze", {})
	bronze = frieze.get("bronze", "be702f")
	gilt = frieze.get("gilt", "ffcc63")
	patina = frieze.get("patina", "4e9d90")
	var width := maxf(w, d)
	var depth := minf(w, d)
	var saved := s.frame
	var turn := Basis(Vector3.UP, -PI * 0.5 if d > w else 0.0)
	var local := saved * Transform3D(turn, Vector3.ZERO)
	s.frame = local
	var jamb := minf(width * 0.15, 0.91)
	var opening := width - jamb * 2.0
	var rise := minf(2.16, width * 0.36)
	# The two unbroken slabs meet along a thin earthen joint.
	s.box(body, Vector3.UP * h * 0.5, Vector3(width - 0.04, h, depth - 0.1), mortar)
	for side: int in [-1, 1]:
		var leaf := Vector3(side * opening * 0.25, h * 0.5, 0)
		s.box(body, leaf, Vector3(opening * 0.5 - 0.062, h - 0.12, depth), data.get("wall", "525f63"))
		var rows := maxi(3, roundi(h / 0.43))
		for i: int in rows:
			var at := Vector3(side * (width - jamb) * 0.5, h * (i + 0.5) / rows, 0)
			var stretch := depth + rng.randf_range(0.18, 0.34)
			s.box(body, at, Vector3(jamb, h / rows - 0.016, stretch), stones[rng.randi() % stones.size()])
			# Split the end stones at staggered joints. Brighter lips catch
			# the raking sun, even on the gable turned away from the gate.
			var joint := stretch * (0.42 if i % 2 else 0.63)
			for half: int in 2:
				var run := joint if half == 0 else stretch - joint
				var offset := (joint - stretch) * 0.5 if half == 0 else joint * 0.5
				var p := at + Vector3(side * (jamb * 0.5 + rng.randf_range(0.025, 0.115)), 0, offset)
				s.box(body, p, Vector3(0.27, h / rows - 0.024, run - 0.022), stones[(i + half) % stones.size()])
				s.box(body, p + Vector3(side * 0.126, h / rows * 0.37, 0), Vector3(0.056, 0.052, run * 0.82), stones.back())
				if (i + half) % 3 == 1:
					for k: int in 4:
						var cut := p + Vector3(side * 0.14, 0.09 - k * 0.087, 0.12 - k * 0.041)
						s.box(body, cut, Vector3(0.028, 0.097, 0.056), mortar)
	s.box(body, Vector3.UP * 0.083, Vector3(width, 0.166, depth + 0.36), stones.back())
	# Projecting courses carry the broad foot of the lintel. The crest
	# draws back to a ridge, so both carvings face up to the light.
	var front := depth * 0.5 + 0.42
	var inset := front - 0.4
	var base := h + 0.37
	var pitch := atan2(inset, rise)
	var slope := Vector2(inset, rise).length()
	var mid := base + rise * 0.5
	s.box(body, Vector3.UP * h, Vector3(width + 0.16, 0.15, depth + 0.4), stones[0])
	_course(width + 0.48, depth + 0.59, h + 0.075, 0.15, 6)
	_course(width + 0.84, depth + 0.95, h + 0.225, 0.145, 5)
	for face: int in 2:
		var outward := Basis(Vector3.UP, PI * face)
		s.frame = local * Transform3D(outward, outward.z * depth * 0.5)
		_leaves(opening, h, face == 0)
		var panel := outward * Basis(Vector3.RIGHT, -pitch)
		s.frame = local * Transform3D(panel, Vector3.UP * mid + outward.z * (front - inset * 0.5))
		s.box(body, Vector3.FORWARD * 0.03, Vector3(width + 0.04, slope, 0.22), stones[0])
		if frieze.get("pattern") == "sun_crow":
			_lintel(width + 0.04, slope)
	s.frame = local
	var moss: Array = data.get("weed_colors", [])
	# Fill the space between the slopes and expose the stepped ends of
	# those stones like the gables of the old passage under the earth.
	var row := rise / 6.0
	for level: int in 6:
		var y := base + (level + 0.5) * row
		var wide := front - inset * (level + 1) / 6.0
		s.box(body, Vector3.UP * y, Vector3(width, row, wide * 2), mortar)
		for side: int in [-1, 1]:
			var at := Vector3(side * (width * 0.5 + 0.176), y, 0)
			s.box(body, at, Vector3(0.32, row - 0.014, wide * 2 + 0.62), stones[rng.randi() % stones.size()])
			s.box(body, at + Vector3(side * 0.142, row * 0.28, 0), Vector3(0.13, row * 0.24, wide * 2 + 0.48), stones[0])
			if level < 4:
				var cap := at + Vector3(side * 0.21, 0, 0)
				s.box(body, cap, Vector3(0.13, row - 0.015, 0.52 + 0.29 * (3 - level)), stones.back())
				var stud := cap + Vector3.RIGHT * side * 0.066
				var span := 0.31 if level == 1 else 0.16
				s.box(body, stud, Vector3(0.074, row * 0.91, span), stones[0])
				s.box(body, stud + Vector3.RIGHT * side * 0.039, Vector3(0.054, row * 0.82, span * 0.56), bronze if level != 2 else patina)
			if not moss.is_empty() and (level + side) % 3 == 0:
				_patches(at + Vector3(0, row * 0.47, wide + 0.13), moss)
	_crown(width, base + rise, moss)
	s.frame = saved


func _leaves(width: float, h: float, outside: bool) -> void:
	for side: int in [-1, 1]:
		var x := width * 0.25 * side
		var span := width * 0.5 - 0.28
		var high := h - 0.64
		var centre := Vector3(x, h * 0.5 + 0.03, 0)
		# A raised, tarnished rim round a polished slate inset on each leaf.
		s.box(body, centre, Vector3(span, high, 0.042), mortar)
		s.box(body, centre + Vector3.BACK * 0.022, Vector3(span - 0.12, high - 0.12, 0.064), stones[0])
		s.box(body, centre + Vector3.BACK * 0.05, Vector3(span - 0.26, high - 0.26, 0.05), stones[1 % stones.size()])
		for edge: int in [-1, 1]:
			var rim := centre + Vector3(0, (high - 0.23) * edge * 0.5, 0.063)
			s.box(body, rim, Vector3(span - 0.19, 0.063, 0.046), patina)
			for end: int in [-1, 1]:
				var lip := rim + Vector3((span - 0.23) * end * 0.5, -edge * 0.161, 0)
				s.box(body, lip, Vector3(0.058, 0.36, 0.07), patina)
				s.box(body, lip + Vector3(-end * 0.08, -edge * 0.15, 0), Vector3(0.19, 0.055, 0.067), patina)
		# A square iron socket holds a weathered ring on a single pivot.
		var stud := centre + Vector3(-side * span * 0.19, 0.16, 0.1)
		s.box(body, stud, Vector3(0.38, 0.38, 0.1), mortar)
		s.box(body, stud, Vector3(0.28, 0.28, 0.16), bronze)
		s.box(body, stud + Vector3.BACK * 0.09, Vector3(0.14, 0.14, 0.26), patina)
		for bar: int in [-1, 1]:
			s.box(body, stud + Vector3(bar * 0.16, -0.19, 0.17), Vector3(0.066, 0.31, 0.09), bronze)
			s.box(body, stud + Vector3(0, -0.19 + bar * 0.175, 0.17), Vector3(0.285, 0.066, 0.09), bronze)
	for k: int in 22:
		var pos := Vector3(0, h * (k + 0.5) / 22.0, -0.013)
		s.box(body, pos, Vector3(0.069, h / 22.0, rng.randf_range(0.036, 0.098)), "795339" if k % 3 else "a07750")
	if outside:
		# The recent cut reaches just into the packed earth. Little flakes
		# of the paler stone beneath the old polish lie on the sill.
		var nick := Vector3(0, h * 0.47, 0.021)
		for i: int in 7:
			var p := nick + Vector3(rng.randf_range(-0.09, 0.09), i * 0.05, 0)
			s.box(body, p, Vector3(0.082, 0.067, 0.062), stones.back())
			s.box(body, Vector3(rng.randf_range(-0.44, 0.44), 0.18, 0.14), Vector3(0.07, 0.04, 0.062), stones.back())
		s.tilted_box(body, nick + Vector3(0, 0.184, 0.27), Vector3(0.098, 0.104, 0.62), "403a32", Vector3(-0.48, 0, 0))
		s.tilted_box(body, nick + Vector3(0, 0.32, 0.535), Vector3(0.14, 0.135, 0.095), "9a7861", Vector3(-0.48, 0, 0))


## The red mineral ground survives in a stepped sun. Fuse each horizontal
## run of gold into one block, with the feathers picked out at two depths.
func _lintel(width: float, rise: float) -> void:
	var field := Vector3(0, 0, 0.1)
	s.box(body, field, Vector3(width * 0.95, rise - 0.075, 0.063), mortar)
	var dx := width * 0.91 / String(CROW[0]).length()
	var dy := (rise - 0.29) / CROW.size()
	var sun := CROW.size() * 0.5
	var worn := s.color(gilt).lerp(s.color(bronze), 0.44).to_html(false)
	for side: int in [-1, 1]:
		var p := field + Vector3(0, side * (rise * 0.5 - 0.082), 0.046)
		s.box(body, p, Vector3(width * 0.95, 0.071, 0.09), patina)
		# Breaks in the border and a short fret below each wing.
		for i: int in 7:
			var worn_at := p + Vector3(width * rng.randf_range(-0.46, 0.46), 0, 0.04)
			s.box(body, worn_at, Vector3(rng.randf_range(0.09, 0.32), 0.078, 0.034), stones[0])
		var foot := Vector3(side * width * 0.445, -rise * 0.39, 0.145)
		for k: int in 5:
			var lip := foot - Vector3(side * 0.205 * k, 0, 0)
			s.box(body, lip, Vector3(0.213, 0.066, 0.076), stones[1 % stones.size()])
			if k % 2 == 0:
				s.box(body, lip + Vector3.UP * 0.08, Vector3(0.074, 0.21, 0.08), patina)
	for row: int in CROW.size():
		var line: String = CROW[row]
		var level := sun - 0.5 - row
		var y := level * dy
		var radius := floorf(sqrt(sun * sun - level * level))
		s.box(body, Vector3(0, y, 0.143), Vector3((radius * 2 + 1) * dx, dy, 0.033), "a73623")
		var col := 0
		while col < line.length():
			var begin := col
			var mark := line[col]
			while col < line.length() and line[col] == mark:
				col += 1
			if mark == ".":
				continue
			var x := (col + begin - line.length()) * dx * 0.5
			var high := mark == "#"
			var tone := gilt if high else bronze
			if high and row < 10 and (begin + row) % 3 == 0:
				tone = worn
			s.box(body, Vector3(x, y, 0.17), Vector3((col - begin) * dx, dy, 0.11 if high else 0.083), tone)
			if col - begin > 2 and row < 9:
				var fleck := Vector3(x + dx * rng.randf_range(-0.9, 0.9), y + dy * 0.29, 0.218)
				s.box(body, fleck, Vector3(dx, dy * 0.49, 0.043), bronze if high else patina)


## Separate long capstones, with gaps darkened by their bedding. The old
## turf at the ends has broken through the joints in irregular patches.
func _course(span: float, depth: float, y: float, h: float, count: int) -> void:
	var pitch := span / count
	s.box(body, Vector3.UP * (y + h * 0.48), Vector3(span - 0.07, h * 0.96, depth - 0.08), mortar)
	for i: int in count:
		var p := Vector3((i + 0.5) * pitch - span * 0.5, y + h * 0.5, 0)
		var reach := depth + rng.randf_range(-0.04, 0.09)
		s.box(body, p, Vector3(pitch - 0.024, h, reach), stones[rng.randi() % stones.size()])


func _crown(width: float, y: float, moss: Array) -> void:
	_course(width + 0.84, 1.43, y, 0.19, 7)
	_course(width + 0.49, 1.05, y + 0.19, 0.16, 6)
	# Three receding stones above the sun, two broken finials.
	for step: int in 3:
		var p := Vector3.UP * (y + 0.445 + step * 0.19)
		var span := width * (0.56 - step * 0.166)
		s.box(body, p, Vector3(span, 0.19, 1.0 - step * 0.12), stones[(step + 1) % stones.size()])
		if step == 1:
			s.box(body, p, Vector3(0.79, 0.133, 1.02), bronze)
		if step == 2:
			for k: int in 5:
				var flake := p + Vector3((k - 2) * 0.105 - 0.22, 0.103, k * 0.051 - 0.17)
				s.box(body, flake, Vector3(0.14, 0.032, 0.065), stones[0])
	for side: int in [-1, 1]:
		var end := Vector3(side * width * 0.459, y + 0.35, 0)
		var high := 0.24 if side > 0 else 0.45
		s.box(body, end + Vector3.UP * 0.112, Vector3(0.86, 0.224, 1.22), stones[0])
		s.box(body, end + Vector3.UP * (0.224 + high * 0.5), Vector3(0.62, high, 0.78), stones.back())
		if not moss.is_empty():
			_patches(end + Vector3.UP * (0.224 + high), moss)
			_patches(end + Vector3(-side * 0.77, 0, -0.13), moss)


func _patches(at: Vector3, moss: Array) -> void:
	for i: int in 9:
		var p := at + Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.14, 0.14))
		var h := rng.randf_range(0.062, 0.173)
		s.box(body, p, Vector3(rng.randf_range(0.12, 0.25), h, rng.randf_range(0.08, 0.24)), moss[i % moss.size()])
