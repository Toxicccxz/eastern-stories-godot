extends VoxelBeast

## A small flying thing (a butterfly): a body hovering at head height and bobbing, wings
## beating. The 2D body still decides where it is; this only floats above that spot.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
var wings: Array = ["e8c45a","d98a3a"]
var body_color: String = "3a2f26"
var hover: float = 1.1
var clock: float = 0.0
var walking: bool = false
var swallowtail: bool = false
## Where it is, and how it leans, of itself (an exchange has it elsewhere).
var _hovers := Vector3.ZERO
var _banks := Vector3.ZERO
var proximity: float = 0.0
var flowers := PackedVector3Array()
var _search_at := Vector3.INF
var _flower := Vector3.INF
var _feeding := 0.0
var _stroke := 0.0
var _body: Node3D
var _wings: Array[Node3D] = []

func _ready() -> void:
	clock = float(get_index())*0.77
	var s := Shapes.new()
	_body = Node3D.new()
	add_child(_body)
	if swallowtail:
		# The model is always child zero of its own actor. Offset neighbours
		# by the actor's index so they don't flap or settle in unison.
		clock = get_parent().get_index() * 2.39996
		_stroke = clock
		_hovers.y = hover
		_body.position = _hovers
		_insect(s)
	else:
		s.box(_body,Vector3.ZERO,Vector3(0.05,0.05,0.2),body_color)
	for side: float in [-1.0,1.0]:
		var wing := Node3D.new()
		_body.add_child(wing)
		_wings.append(wing)
		if swallowtail:
			_painted_wing(s, wing, side)
			continue
		s.box(wing,Vector3(side*0.12,0,0.04),Vector3(0.22,0.02,0.18),String(wings[0]))
		s.box(wing,Vector3(side*0.1,0,-0.09),Vector3(0.16,0.02,0.12),String(wings[1%wings.size()]))
		s.box(wing,Vector3(side*0.17,0.005,0.06),Vector3(0.05,0.02,0.05),"2f2a24")
	s.flush()

func _process(delta: float) -> void:
	clock += delta
	if swallowtail:
		_flutter(delta)
	else:
		_hovers = Vector3(sin(clock*1.3)*0.15,hover+sin(clock*2.4)*0.18,cos(clock*1.1)*0.1)
		_body.position = _hovers
		var beat: float = sin(clock*19.0)*0.9
		_wings[0].rotation.z = beat
		_wings[1].rotation.z = -beat
	if fight != null:
		_take_pose()


## In an exchange it goes straight at the other instead of bobbing about.
func _take_pose() -> void:
	if fight == null:
		return
	_body.position = _hovers.lerp(Vector3(0,hover,0.12*fight.head),fight.still)
	_body.rotation = _banks.lerp(Vector3(fight.nod,0,0),fight.still)


func part_at(part: StringName) -> Vector3:
	return _body.global_transform*(Vector3(0,0,0.12) if part in [&"jaws",&"paw",&"hoof"] else Vector3.ZERO)


## It flies: as high as it likes, and down to the grass.
func leaps() -> float:
	return 2.0


func drops() -> float:
	return maxf(0.0,(hover-0.35)*size())


func _insect(s: Shapes) -> void:
	s.box(_body, Vector3(0, 0, 0.028), Vector3(0.046, 0.049, 0.111), body_color)
	s.box(_body, Vector3(0, 0, -0.077), Vector3(0.029, 0.031, 0.103), body_color)
	s.box(_body, Vector3(0, 0.023, 0.017), Vector3(0.016, 0.008, 0.106), "f7be56")
	s.box(_body, Vector3(0, 0.006, 0.1), Vector3(0.043, 0.041, 0.041), "271f2b")
	for side: int in [-1, 1]:
		s.box(_body, Vector3(side * 0.02, 0.01, 0.11), Vector3(0.018, 0.021, 0.023), "151622")
		s.tilted_box(_body, Vector3(side * 0.037, 0.034, 0.153), Vector3(0.01, 0.01, 0.109),
			body_color, Vector3(-0.32, side * 0.52, 0))
		s.box(_body, Vector3(side * 0.064, 0.05, 0.196), Vector3(0.018, 0.019, 0.022), "f6b65c")


## Forewing leading edge, broken band, spots and a forked tail. Each mark
## runs right through the wing, including the underside on the upstroke.
const PATTERN := [
	"     ###",
	"   ##.*#",
	" ##..#.*#",
	"#...+.#.#",
	"#+..++##",
	"##++.##",
	"#+++##",
	"#+.*+#",
	" #++#",
	"  ##",
	"   #",
]

func _painted_wing(s: Shapes, wing: Node3D, side: float) -> void:
	var colors := {"#": "302336", ".": String(wings[0]), "+": String(wings[1 % wings.size()]), "*": "fffcdf"}
	for row: int in PATTERN.size():
		var line: String = PATTERN[row]
		for col: int in line.length():
			if line[col] != " ":
				var at := Vector3(side * (0.026 + col * 0.031), 0, (4.5 - row) * 0.035)
				s.box(wing, at, Vector3(0.031, 0.016, 0.035), colors[line[col]])


## Visit a real flower near the 2D body. Sample again only after it moves.
## Keep the flight within half a world unit even if the NPC wanders away.
func _flutter(delta: float) -> void:
	var here := global_position
	if not walking and here.distance_squared_to(_search_at) > 0.04:
		_search_at = here
		_flower = Vector3.INF
		var best := 0.25
		for head: Vector3 in flowers:
			var distance := Vector2(head.x - here.x, head.z - here.z).length_squared()
			if distance < best:
				best = distance
				_flower = head
	var drift := Vector3(0.13 * sin(clock * 2.5), hover + 0.14 * sin(clock * 3.3), 0.09 * cos(clock * 1.82))
	drift.y += 0.14 * proximity
	var rest := 0.0
	var perch := drift
	if not walking and _flower.is_finite() and Vector2(_flower.x - here.x, _flower.z - here.z).length_squared() <= 0.25:
		perch = to_local(_flower + Vector3.UP * 0.11)
		rest = smoothstep(-0.26, 0.64, sin(clock * 1.18 + sin(clock * 0.65))) * (1.0 - proximity)
	_feeding = move_toward(_feeding, rest, delta * (4.0 if rest < _feeding else 1.9))
	_stroke += delta * (23.0 + 8.0 * proximity + 4.1 * sin(clock * 3.7))
	var fold := lerpf(0.17 + 0.91 * sin(_stroke), 0.86 + 0.27 * sin(clock * 3.8), _feeding)
	_wings[0].rotation.z = -fold
	_wings[1].rotation.z = fold
	_hovers = _hovers.lerp(drift.lerp(perch, _feeding), 1.0 - exp(-13.0 * delta))
	_banks = Vector3(0.32 * _feeding, 0.5 * sin(clock * 1.8), 0.21 * sin(clock * 2.5) * (1.0 - _feeding))
	_body.position = _hovers
	_body.rotation = _banks


func pick_distance(camera: Camera3D, at: Vector2) -> float:
	var centre := camera.unproject_position(_body.global_position)
	var tip := camera.unproject_position(_body.global_position + camera.global_basis.x * (0.34 * scale.x))
	var distance := centre.distance_to(at)
	return distance if distance <= centre.distance_to(tip) else INF
