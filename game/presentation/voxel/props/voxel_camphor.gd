extends RefCounted

## A veteran evergreen. Two leaders split above head height and grow back
## together, leaving a window of light through the old bole. Face the lower
## fork towards the climber, keeping the weight of the crown on the far side.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
var s: Shapes
var root: Node3D
var wood := VoxelCellSurface.new()
var canopy := VoxelCellSurface.new()
var bark: Array[String] = []
var greens: Array[String] = []
var moss: String
var strand: String
var vary: RandomNumberGenerator


func _init(shapes: Shapes, holder: Node3D, look: Dictionary) -> void:
	s = shapes
	root = holder
	vary = Shapes.spot_rng(root.position, 361)
	bark.assign(look.get("bark", ["45342c", "694b35", "876443", "a58056"]))
	greens.assign(look.get("needles", ["12372f", "185140", "33704b", "58934d", "93b852", "c3d777"]))
	moss = look.get("moss", "73924b")
	strand = look.get("strands", "527349")
	wood.cell_size = 0.16
	canopy.cell_size = 0.29
	canopy.leafy = true


func build(span: Vector3, trunk: float, trees: VoxelTree, air: VoxelAmbience) -> void:
	var knee := Vector3(-trunk * 0.17, span.y * 0.19, 0)
	var fork := Vector3(-0.18, 0.36, 0.04) * span
	var crook := Vector3(0.065, 0.34, -0.17) * span
	var shoulder := Vector3(-0.16, 0.49, -0.14) * span
	# A wide, low second fork leaves a shaft of light between the upper
	# crowns. Both the lane beyond and the lower climbing fork stay visible.
	var arch := Vector3(-0.49, 0.58, -0.26) * span
	var head := Vector3(-0.65, 0.735, -0.51) * span
	var spur := Vector3(0.09, 0.76, 0.08) * span
	_limb(Vector3.ZERO, knee, trunk * 0.86, trunk * 0.68)
	_limb(knee, fork, trunk * 0.69, trunk * 0.53)
	_limb(knee, crook, trunk * 0.41, trunk * 0.37)
	_limb(crook, shoulder, trunk * 0.37, trunk * 0.39)
	_limb(fork, shoulder, trunk * 0.54, trunk * 0.48)
	_limb(shoulder, arch, trunk * 0.44, trunk * 0.39)
	_limb(arch, head, trunk * 0.39, trunk * 0.32)
	_limb(shoulder, spur, trunk * 0.4, trunk * 0.33)
	_buttresses(knee, trunk)
	_fern(fork + Vector3.BACK * trunk * 0.45, 0.86)
	_fern(crook + Vector3.RIGHT * trunk * 0.33, 0.64)

	# The long lower forks run almost level before turning up. Shorter,
	# sunlit shoots crowd the upper leader, leaving gaps between the tiers.
	var tips: Array[Vector3] = [
		Vector3(-0.78, 0.59, 0.06), Vector3(-0.46, 0.47, -0.88), Vector3(-0.29, 0.67, 0.16),
		Vector3(-0.77, 0.70, -0.34), Vector3(0.53, 0.73, -0.1), Vector3(-0.6, 0.945, -0.84),
		Vector3(-0.87, 0.94, -0.54), Vector3(0.13, 0.91, 0.23), Vector3(0.26, 1.025, -0.14)]
	var bases: Array[Vector3] = [fork, crook, fork, arch, spur, head, head, spur, spur]
	var pivot := Vector3.UP * span.y * 0.39
	var bright: Array[String] = greens.slice(1) if greens.size() > 3 else greens
	for i: int in tips.size():
		var start := bases[i]
		var tip := span * tips[i]
		var side := (tip - start).cross(Vector3.UP).normalized()
		var elbow := start.lerp(tip, 0.42) + side * vary.randf_range(-0.64, 0.64) + Vector3.UP * 0.44
		var wrist := elbow.lerp(tip, 0.65) - Vector3.UP * 0.46
		_limb(start, elbow, trunk * 0.36, trunk * 0.28)
		_limb(elbow, wrist, trunk * 0.28, trunk * 0.19)
		_limb(wrist, tip, trunk * 0.19, 0.14)
		if i < 5:
			_runner(wrist, i, air)
		# A sparser skirt keeps the lower fork visible from either side.
		var width := span.x * vary.randf_range(0.2, 0.265) * (0.76 if i < 3 else 0.9)
		var rise := 0.86 if i < 3 else 1.15
		canopy.ellipsoid(tip - pivot, Vector3(width, rise, width * 0.91), bright if i >= 6 else greens, i)
		for sign_side: int in [-1, 1]:
			var shoot := tip.lerp(wrist, 0.47) + side * sign_side * width * vary.randf_range(0.76, 1.12)
			shoot.y += vary.randf_range(-0.64, 0.43)
			_limb(wrist, shoot, 0.16, 0.13)
			canopy.ellipsoid(shoot - pivot, Vector3(width * 0.63, 0.68, width * 0.59), greens, i * 5 + sign_side)
	_weather()
	_surface(wood, trees.still_material(), "CamphorWood")
	var crown := _surface(canopy, trees.material(), "CamphorCrown")
	crown.position = pivot
	VoxelCrown.leaves(crown)


func _surface(cells: VoxelCellSurface, material: Material, label: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = cells.mesh()
	part.material_override = material
	part.name = label
	root.add_child(part)
	return part


## One connected voxel surface, including the thin twigs. No shells
## or overlapping faces at the forks.
func _limb(a: Vector3, b: Vector3, base: float, end: float) -> void:
	var count := maxi(1, ceili(a.distance_to(b) / wood.cell_size))
	for i: int in count + 1:
		var t := float(i) / count
		var thickness := maxf(wood.cell_size * 1.09, lerpf(base, end, t))
		wood.ellipsoid(a.lerp(b, t), Vector3.ONE * thickness, bark, i)


## Fluted shoulders merge with the trunk. Only the shallow, tapering
## ends of the roots run out onto the path.
func _buttresses(knee: Vector3, trunk: float) -> void:
	for i: int in 8:
		var angle := i * TAU / 8.0 + vary.randf_range(-0.16, 0.16)
		var out := Vector3(cos(angle), 0, sin(angle))
		var heel := out * trunk * 0.92 + Vector3.UP * 0.14
		var ridge := knee * vary.randf_range(0.53, 1.05) + out * trunk * 0.55
		_limb(ridge, heel, trunk * 0.23, trunk * 0.19)
		for j: int in 7:
			var side := sin(i + j * 0.69) * j * 0.034
			var p := out * (trunk * 0.92 + j * 0.19) + out.cross(Vector3.UP) * side
			s.box(root, p, Vector3(0.38 - j * 0.021, 0.28 - j * 0.028, 0.37 - j * 0.019), bark[i % bark.size()])
		if i % 3 == 2:
			_fern(heel * 0.81, 0.67)
	# Short, snapped-off branches make handholds in the climbing face.
	for i: int in 3:
		var base := knee * (0.33 + 0.32 * i)
		var out := Vector3(0.47, 0, 0.86) if i == 1 else Vector3(0.86, 0, 0.47)
		var end := base + out * trunk * (1.06 if i == 1 else 1.11 + 0.08 * i) + Vector3.UP * 0.21
		_limb(base, end, 0.27, 0.18)
		s.box(root, end + out * 0.12 + Vector3.UP * 0.12, Vector3(0.21, 0.09, 0.21), bark[-1])


## Long dark fissures on vertical faces; flecks of lichen on the ledges.
func _weather() -> void:
	var shades := PackedColorArray()
	for hex: String in bark:
		shades.append(Color(hex))
	var lichen := Color(moss)
	for cell: Vector3i in wood.cells:
		var grain := Shapes.place_seed(cell.x, cell.y >> 3, cell.z)
		var chip := Shapes.place_seed(cell.x, cell.y, cell.z)
		var tone := shades[grain % shades.size()]
		if not wood.cells.has(cell + Vector3i.UP) and grain % 3 == 0:
			tone = lichen.darkened(0.08 * (chip % 5))
		elif chip % 7 == 0:
			tone = tone.darkened(0.18)
		wood.cells[cell] = tone


## Epiphytic rosettes and the loose ends of woody climbers.
func _fern(base: Vector3, size: float) -> void:
	for i: int in 8:
		var a := i * 2.4
		var out := Vector3(cos(a), 0, sin(a))
		var scale := size * vary.randf_range(0.73, 1.0)
		for j: int in 4:
			var p := base + (out * (0.08 + j * 0.16) + Vector3.UP * (0.12 + sin(j * 0.73) * 0.20)) * scale
			s.box(root, p, Vector3(0.21, 0.16, 0.21) * scale, greens[mini(j + 1, greens.size() - 1)])


func _runner(at: Vector3, index: int, air: VoxelAmbience) -> void:
	var length := minf(at.y - 2.67, vary.randf_range(1.6, 3.75))
	if index == 2:
		length *= 0.47
	if length < 0.4:
		return
	var node := Node3D.new()
	node.position = at
	root.add_child(node)
	var n := ceili(length / 0.24)
	for i: int in n:
		var bend := 0.1 * sin(index + i * 0.47)
		var p := Vector3(bend, -0.24 * (i + 0.5), bend * 0.56)
		s.box(node, p, Vector3(0.062, 0.25, 0.062), strand)
		if i % 5 != 3:
			var side := 1.0 if i % 2 else -1.0
			s.tilted_box(node, p + Vector3.RIGHT * side * 0.092, Vector3(0.24, 0.065, 0.16),
				greens[(i + 2) % greens.size()], Vector3(0, index * 0.33, -side * 0.39))
	if air != null:
		air.sway(node, index * 2.41, 0.045)
