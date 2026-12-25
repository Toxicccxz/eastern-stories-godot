extends RefCounted

## 湘妃竹. The culms and their sprays share one crown mesh, so the wind
## bends them together from the foot and the moving shadow follows.
const HEIGHT := 5.4
const JADE_HEIGHT := 6.4
const LEAVES := ["163e36", "245540", "34714a", "568945", "88a94c", "c6cb6e"]
const CANES := ["5a763f", "7d9447", "749452"]
var _clumps: Dictionary[String, ArrayMesh] = {}
var _random := RandomNumberGenerator.new()
var _surface := SurfaceTool.new()
var _cube := BoxMesh.new().get_mesh_arrays()
var _leaves := PackedColorArray()
## The box round the leaves of the clump being built — its sprays, not its canes — which the
## mesh then says of itself (VoxelCrown.LEAVES): the canes are its stems.
var _reach := AABB()
var _leafy: bool = false
var _counting: bool = false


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
	VoxelCrown.leaves(shoot)
	if fall != null:
		var scale := root.scale
		scale.y *= height / 3.4 # VoxelLeafFall's tree top at unit scale.
		fall.plant(root.position, "bamboo", scale, _leaves.slice(_leaves.size() >> 1))


func _build(variant: int) -> ArrayMesh:
	_random.seed = 2477 + variant * 83
	_leafy = false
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
				# (The one sprig low on the third cane is no part of the crown.)
				_counting = t > 0.46
				_spray(b, Vector3(cos(turn), 0, sin(turn)), t)
				_counting = false
	_surface.index()
	return _told(_surface.commit())


## `mesh` saying where its leaves are.
func _told(mesh: ArrayMesh) -> ArrayMesh:
	if _leafy:
		mesh.set_meta(VoxelCrown.LEAVES, _reach)
	return mesh


func _leaf(point: Vector3) -> void:
	if _counting:
		_reach = _reach.expand(point) if _leafy else AABB(point, Vector3.ZERO)
		_leafy = true


## A tall open stand for a grove. The same six silhouettes are instanced
## throughout a wood, including the joint rings, shoots and thin twigs.
func jade(variant: int, leaves: PackedColorArray, canes: Array) -> ArrayMesh:
	_random.seed = 2027 + variant * 151
	_leaves = leaves
	_leafy = false
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 3 if variant % 3 == 0 else 2
	var spin := _random.randf() * TAU
	for index: int in count:
		var turn := spin + index * TAU / count + _random.randf_range(-0.35, 0.35)
		var outward := Vector3(cos(turn), 0, sin(turn))
		var height := JADE_HEIGHT * (1.0 if index == 0 else _random.randf_range(0.66, 0.9))
		var root := outward * _random.randf_range(0.17, 0.31) - Vector3.UP * 0.06
		var lean := outward * _random.randf_range(0.18, 0.57)
		var cane := Color(String(canes[(index + variant) % canes.size()])).srgb_to_linear()
		_culm(root, lean, height, cane)
	if variant % 2 == 1:
		_shoot(Vector3(-sin(spin), 0, cos(spin)) * 0.37)
	_surface.index()
	return _told(_surface.commit())


## Shorter internodes at both ends. Young tips bow away from the clump.
func _culm(root: Vector3, lean: Vector3, height: float, cane: Color) -> void:
	var joints := roundi(height / _random.randf_range(0.65, 0.77))
	var start := root
	var angle := _random.randf() * TAU
	var diameter := 0.15 * height / JADE_HEIGHT
	var first := _random.randi_range(joints - 5, joints - 3)
	var paired := true
	for i: int in joints:
		var t := float(i + 1) / joints
		var rise := t - 0.05 * sin(TAU * t)
		var end := root + Vector3.UP * rise * height + lean * (0.4 * rise + 0.6 * rise * rise)
		var width := diameter * (1.0 - 0.65 * t * t)
		var frame := Basis(Quaternion(Vector3.UP, start.direction_to(end)))
		var body := cane.darkened(0.46 * (1.0 - t))
		_shaft(start, end, width, body, frame)
		var rim := body.lerp(Color("ced780").srgb_to_linear(), 0.39)
		_box(end, Vector3(width + 0.031, 0.038, width + 0.031), rim, frame)
		# Leave a clear joint below the tip of the longer branches.
		if i >= first and not (i == joints - 3 and first < i):
			angle += PI + _random.randf_range(-0.57, 0.57)
			_bough(end, Vector3(cos(angle), 0, sin(angle)), t, body, paired)
			paired = not paired
		start = end


## The raised rings already cap both ends. The dark band just beneath
## a ring is part of the shaft, without another box wrapped around it.
func _shaft(start: Vector3, end: Vector3, width: float, shade: Color, frame: Basis) -> void:
	for i: int in 4:
		var face := frame * Basis(Vector3.UP, i * PI * 0.5)
		var across := face.x * width
		var offset := (face.z - face.x) * width * 0.5
		var bottom := start + offset
		var top := end + offset
		var band := top - frame.y * 0.064
		_surface.set_normal(face.z)
		_surface.set_color(shade)
		for p: Vector3 in [bottom, band, bottom + across, bottom + across, band, band + across]:
			_surface.add_vertex(p)
		_surface.set_color(shade.darkened(0.61))
		for p: Vector3 in [band, top, band + across, band + across, top, top + across]:
			_surface.add_vertex(p)


## Single twigs alternate with forks. The blades on a twig fan
## down around a longer central one, in a loose 个 silhouette.
func _bough(root: Vector3, out: Vector3, level: float, bark: Color, paired: bool) -> void:
	var reach := _random.randf_range(0.62, 0.95) * (1.47 - level * 0.87)
	var elbow := root + out * reach * 0.54 + Vector3.UP * _random.randf_range(0.18, 0.38)
	_stick(root, elbow, 0.041, bark)
	var tone := roundi((level - 0.27) * (_leaves.size() - 1))
	_counting = true
	for fork: int in ([-1, 1] if paired else [0]):
		var yaw := fork * _random.randf_range(0.32, 0.83) if paired else _random.randf_range(-0.34, 0.34)
		var twig := out.rotated(Vector3.UP, yaw)
		var tip := elbow + twig * reach * _random.randf_range(0.35, 0.82)
		tip.y += _random.randf_range(0.01, 0.27)
		_stick(elbow, tip, 0.028, bark)
		var length := _random.randf_range(0.54, 0.79)
		for blade: int in [-2, -1, 0, 1, 2]:
			var start := tip.lerp(elbow, 0.14 * absi(blade))
			var turn := 0.45 * blade + _random.randf_range(-0.13, 0.13)
			var span := length * (1.0 - 0.14 * absi(blade))
			var shade := clampi(tone + _random.randi_range(-1, 1), 0, _leaves.size() - 1)
			_blade(start, twig.rotated(Vector3.UP, turn), span, _leaves[shade])
	_counting = false


## A sharp fold down the midrib catches light on just half of a blade.
## Both faces show through the gaps when the leaf turns in the wind.
func _blade(base: Vector3, out: Vector3, span: float, shade: Color) -> void:
	var rib := base + out * span * 0.41 + Vector3.UP * _random.randf_range(-0.07, 0.16)
	var edge := rib - Vector3.UP * 0.031
	var side := Vector3.UP.cross(out).rotated(out, _random.randf_range(-0.8, 0.8)) * span * 0.12
	var tip := base + out * span - Vector3.UP * _random.randf_range(0.04, 0.4)
	_leaf(base)
	_leaf(rib)
	_leaf(tip)
	_facet(base, edge + side, rib, shade)
	_facet(rib, edge + side, tip, shade)
	_facet(base, rib, edge - side, shade.darkened(0.24))
	_facet(rib, tip, edge - side, shade.darkened(0.24))


func _facet(a: Vector3, b: Vector3, c: Vector3, shade: Color) -> void:
	var normal := (c - a).cross(b - a).normalized()
	_surface.set_normal(normal)
	_surface.set_color(shade)
	for p: Vector3 in [a, b, c]:
		_surface.add_vertex(p)
	_surface.set_normal(-normal)
	_surface.set_color(shade.darkened(0.3))
	for p: Vector3 in [a, c, b]:
		_surface.add_vertex(p)


## Young shoots push up through overlapping ochre sheaths.
func _shoot(at: Vector3) -> void:
	var height := _random.randf_range(0.5, 0.95)
	for i: int in 5:
		var width := 0.24 - 0.042 * i
		var shade := Color("764334").lerp(Color("e4ce79"), i / 4.0)
		var turn := Basis(Vector3.UP, i * 0.62)
		var middle := at + Vector3.UP * (i + 0.4) * height / 5.0
		_box(middle, Vector3(width, height * 0.23, width), shade.srgb_to_linear(), turn)
	_blade(at + Vector3.UP * height * 0.97, at.normalized(), 0.32, _leaves[-1])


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
			_leaf(origin)
			_leaf(mid)
			_leaf(tip)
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
