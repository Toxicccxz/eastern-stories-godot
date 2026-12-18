extends RefCounted

## 湘妃竹. The culms and their sprays share one crown mesh, so the wind
## bends them together from the foot and the moving shadow follows.
const HEIGHT := 5.4
const LEAVES := ["163e36", "245540", "34714a", "568945", "88a94c", "c6cb6e"]
const CANES := ["5a763f", "7d9447", "749452"]
var _clumps: Dictionary[String, ArrayMesh] = {}
var _random := RandomNumberGenerator.new()
var _surface := SurfaceTool.new()
var _cube := BoxMesh.new().get_mesh_arrays()
var _leaves := PackedColorArray()


func plant(root: Node3D, trees: VoxelTree, look: Dictionary, variant: int, fall: VoxelLeafFall) -> void:
	var shades: Array = look.get("colors", [])
	if shades.is_empty():
		shades = LEAVES
	_leaves.clear()
	for hex: String in shades:
		_leaves.append(Color(hex).srgb_to_linear())
	var key := "%d/%s" % [variant, ",".join(PackedStringArray(shades))]
	if not _clumps.has(key):
		_clumps[key] = _build(variant)
	var height := float(look.get("height", HEIGHT))
	var shoot := MeshInstance3D.new()
	shoot.mesh = _clumps[key]
	shoot.material_override = trees.material()
	shoot.scale.y = height / HEIGHT
	shoot.extra_cull_margin = 0.9
	root.set_meta("species", "bamboo")
	root.add_child(shoot)
	if fall != null:
		var scale := root.scale
		scale.y *= height / 3.4 # VoxelLeafFall's tree top at unit scale.
		fall.plant(root.position, "bamboo", scale, _leaves.slice(_leaves.size() >> 1))


func _build(variant: int) -> ArrayMesh:
	_random.seed = 2477 + variant * 83
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cane: int in 3:
		var angle := variant * 0.73 + cane * TAU / 3.0 + _random.randf_range(-0.32, 0.32)
		var outward := Vector3(cos(angle), 0, sin(angle))
		var height := HEIGHT * (1.0 if cane == 0 else _random.randf_range(0.72, 0.99) - 0.06 * cane)
		var base := outward * _random.randf_range(0.2, 0.32) - Vector3.UP * 0.07
		var spread := outward * _random.randf_range(0.14, 0.56)
		var joints := roundi(height / 0.6)
		for i: int in joints:
			var t := float(i) / joints
			var a := base + spread * t * t + Vector3.UP * height * t
			var u := float(i + 1) / joints
			var b := base + spread * u * u + Vector3.UP * height * u
			_section(a, b, (0.174 - 0.019 * cane) * (1.0 - 0.56 * t), cane)
			if t > 0.46 or (i == 2 and cane == 2):
				var turn := angle + i * 2.84 + _random.randf_range(-0.45, 0.45)
				_spray(b, Vector3(cos(turn), 0, sin(turn)), t)
	_surface.index()
	return _surface.commit()


## A raised pale joint over a dark band. The paired brown marks fall in
## irregular groups on the faces of the older sections.
func _section(a: Vector3, b: Vector3, width: float, cane: int) -> void:
	var frame := Basis(Quaternion(Vector3.UP, a.direction_to(b)))
	var length := a.distance_to(b)
	_box((a + b) * 0.5, Vector3(width, length + 0.012, width), Color(CANES[cane]).srgb_to_linear(), frame)
	_box(b - Vector3.UP * 0.046, Vector3(width + 0.021, 0.052, width + 0.021), Color("364d2d").srgb_to_linear(), frame)
	_box(b, Vector3(width + 0.044, 0.047, width + 0.044), Color("b5b869").srgb_to_linear(), frame)
	if width < 0.09:
		return
	for side: int in 4:
		if _random.randf() > 0.46:
			continue
		var face := frame * Basis(Vector3.UP, side * PI / 2.0)
		var mark := a.lerp(b, _random.randf_range(0.23, 0.78)) + face.z * width * 0.5
		_box(mark, Vector3(width * 0.48, 0.092, 0.02), Color("643628").srgb_to_linear(), face)
		_box(mark + face * Vector3(width * 0.24, -0.064, 0), Vector3(0.036, 0.049, 0.018), Color("844c28").srgb_to_linear(), face)


## Opposing twigs carry groups of three blades. The dark basal half gives
## way to a thinner, lighter block at the drooping end of each blade.
func _spray(start: Vector3, out: Vector3, level: float) -> void:
	var side := out.cross(Vector3.UP)
	var reach := _random.randf_range(0.44, 0.75)
	var elbow := start + out * reach * 0.53 + Vector3.UP * 0.23
	var end := start + out * reach + Vector3.UP * _random.randf_range(0.15, 0.48)
	_stick(start, elbow, 0.054, Color("5b7538").srgb_to_linear())
	_stick(elbow, end, 0.041, Color("657f41").srgb_to_linear())
	var sunlit := roundi((level - 0.35) * _leaves.size())
	for fork: int in [-1, 0, 1]:
		var origin := end
		if fork != 0:
			origin = elbow + side * fork * 0.25 + out * 0.14
			_stick(elbow, origin, 0.032, Color("405c32").srgb_to_linear())
		for blade: int in [-1, 0, 1]:
			var direction := out.rotated(Vector3.UP, 0.84 * fork + 0.49 * blade)
			var size := _random.randf_range(0.37, 0.64) + (0.12 if blade == 0 else 0.0)
			var mid := origin + direction * size * 0.53 + Vector3.UP * _random.randf_range(-0.08, 0.14)
			var tip := origin + direction * size - Vector3.UP * _random.randf_range(0.06, 0.38)
			var tone := clampi(sunlit + _random.randi_range(-1, 1), 0, _leaves.size() - 1)
			_stick(origin, mid, 0.116, _leaves[tone], 0.063)
			_stick(mid, tip, 0.074, _leaves[mini(tone + 1, _leaves.size() - 1)], 0.047)


func _stick(a: Vector3, b: Vector3, width: float, shade: Color, depth: float = 0.0) -> void:
	var along := a.direction_to(b)
	var side := Vector3.UP.cross(along).normalized()
	var size := Vector3(width, width if depth == 0.0 else depth, a.distance_to(b) + 0.015)
	_box((a + b) * 0.5, size, shade, Basis(side, along.cross(side), along))


func _box(at: Vector3, size: Vector3, tint: Color, frame: Basis) -> void:
	var vertices: PackedVector3Array = _cube[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = _cube[Mesh.ARRAY_NORMAL]
	_surface.set_color(tint)
	for i: int in _cube[Mesh.ARRAY_INDEX]:
		_surface.set_normal(frame * normals[i])
		_surface.add_vertex(at + frame * (vertices[i] * size))
