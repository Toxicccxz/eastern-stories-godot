extends VoxelBeast

## A plain four-legged beast (a dog, a wolf dog, a rabbit, a rat): one block of a body, a head, four legs. It
## stands as it always did; in a fight its neck, its lower jaw and its legs move (VoxelBeast). Faces +z;
## colours from the look (`fur`: body, head, legs; `tail`).
const NECK := Vector3(0, 0.62, 0.34)
const JAW := Vector3(0, 0.6, 0.4)
const HIPS: Array[Vector3] = [Vector3(-0.18, 0.36, 0.3), Vector3(0.18, 0.36, 0.3), Vector3(-0.18, 0.36, -0.3), Vector3(0.18, 0.36, -0.3)]
const MOUTH: String = "7a2a26"

var _head := Node3D.new()
var _jaw := Node3D.new()
var _legs: Array[Node3D] = []


func build(look: Dictionary) -> void:
	var s := Shapes.new()
	_head.position = NECK
	add_child(_head)
	_jaw.position = JAW - NECK
	_head.add_child(_jaw)
	for hip: Vector3 in HIPS:
		var leg := Node3D.new()
		leg.position = hip
		add_child(leg)
		_legs.append(leg)
	lay(s, look.get("fur", FUR), look.get("tail", false), self, _head, _legs)
	# The lower jaw, shut inside the head until it bites.
	var fur: Array = look.get("fur", FUR)
	s.box(_jaw, Vector3(0, -0.01, 0.14), Vector3(0.32, 0.09, 0.3), String(fur[0]))
	s.box(_jaw, Vector3(0, 0.05, 0.12), Vector3(0.27, 0.06, 0.26), MOUTH)
	s.flush()
	_jaw.visible = false


const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const FUR: Array = ["a88a60", "846747", "725638"]


## Its shape in `fur`, facing +z, standing on y = 0: the head and each leg on a node of its own at its joint
## (none given: all on `body`, as one lying dead has it).
static func lay(s: Shapes, fur: Array, tail: bool, body: Node3D, head: Node3D = null, legs: Array[Node3D] = []) -> void:
	s.box(body, Vector3(0, 0.45, 0), Vector3(0.5, 0.45, 0.95), String(fur[0]))
	s.box(head if head != null else body, Vector3(0, 0.72, 0.5) - (NECK if head != null else Vector3.ZERO), Vector3(0.4, 0.4, 0.42), String(fur[1]))
	for index: int in HIPS.size():
		var hip: Vector3 = HIPS[index]
		var at := Vector3(hip.x, 0.18, hip.z)
		if legs.is_empty():
			s.box(body, at, Vector3(0.12, 0.36, 0.13), String(fur[2]))
		else:
			s.box(legs[index], at - hip, Vector3(0.12, 0.36, 0.13), String(fur[2]))
	if tail:
		s.tilted_box(body, Vector3(0, 0.34, -0.82), Vector3(0.08, 0.08, 0.78), String(fur[1]), Vector3(-0.35, 0, 0))


func _take_pose() -> void:
	var p: VoxelBeastPose = fight if fight != null else VoxelBeastPose.named(&"rest")
	_head.position = NECK + Vector3(0, 0.03, 0.17) * p.head
	_head.rotation.x = p.nod - p.gape * 0.22
	_jaw.visible = p.gape > 0.02
	_jaw.rotation.x = p.gape * 0.62
	for index: int in _legs.size():
		var swing: float = -p.fore * 1.15 if index < 2 else p.hind * 1.05
		if index == 0 and p.paw > 0.0:
			swing = minf(swing, -p.paw)
		_legs[index].rotation.x = swing


func strike_edge(part: StringName) -> Array:
	var leg: int = {&"paw": 0, &"hoof": 2}.get(part, -1)
	return [] if leg < 0 else [_legs[leg], Vector3(0, -0.12, 0.06), Vector3(0, -0.36, 0.08)]


func stands_on() -> float:
	return 0.3 * size()


func part_at(part: StringName) -> Vector3:
	match part:
		&"jaws":
			return _head.global_transform * Vector3(0, -0.03, 0.39)
		&"paw":
			return _legs[0].global_transform * Vector3(0, -0.34, 0.05)
		&"hoof":
			return _legs[2].global_transform * Vector3(0, -0.34, -0.02)
		&"crown":
			return _head.global_transform * Vector3(0, 0.27, 0.16)
	return global_transform * Vector3(0, 0.52, 0.5)
