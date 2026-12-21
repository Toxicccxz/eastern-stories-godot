extends RefCounted

## Street seen from above a parapet. All dimensions are local to the strip
## of distant ground. Its pedestrians never enter the playable map.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")


static func draw(s: Shapes, root: Node3D, air: VoxelAmbience, lane: Dictionary, width: float, depth: float) -> void:
	var side := 1.0 if lane["side"] == "north" else -1.0
	var r := Shapes.spot_rng(root.position, 15)
	var stones: Array = lane["stones"]
	var edge := side * depth * 0.5
	var distance := -root.position.y
	# The face under the coping, seen from the courtyard.
	var brick := String(lane["brick"])
	if side < 0.0:
		_coping(s, root, width, distance, brick)
	_wall(s, root, width, distance, brick, edge, side, r)
	for row: int in 6:
		var z := edge - side * (1.04 + row * 0.78)
		var x := -width * 0.5
		while x < width * 0.5 - 0.08:
			var length := minf(r.randf_range(1.0, 2.24), width * 0.5 - x)
			s.box(root, Vector3(x + length * 0.5, 0.018, z), Vector3(length - 0.03, 0.058, 0.75),
				String(stones[r.randi_range(0, stones.size() - 1)]))
			x += length
	var shops := maxi(1, roundi(width / 6.0))
	var bay := width / shops
	var roofs: Array = lane["tiles"]
	for i: int in shops:
		var x := (i + 0.5) * bay - width * 0.5
		var wall := edge - side * 5.7
		var h := r.randf_range(1.89, 2.44) + (0.59 if i % 3 == 0 else 0.0)
		s.box(root, Vector3(x, h * 0.5, wall - side * 1.52), Vector3(bay - 0.32, h, 3.04), String(lane["plaster"]))
		for post: float in [-0.39, 0.39]:
			s.box(root, Vector3(x + post * bay, h * 0.5, wall + side * 0.11), Vector3(0.19, h, 0.28), String(lane["posts"]))
		s.box(root, Vector3(x, 1.13, wall + side * 0.03), Vector3(bay * 0.61, 1.34, 0.085), "321f21")
		for j: int in 5:
			var pane := Vector3(x + (j - 2) * bay * 0.11, 1.27, wall + side * 0.09)
			if (i + j / 3) % 3 == 0:
				s.box(root, pane, Vector3(bay * 0.092, 1.19, 0.05), "743c29")
			else:
				s.window(root, pane, Vector3(bay * 0.091, 0.83, 0.04))
				for bar: float in [-0.14, 0.19]:
					s.box(root, pane + Vector3(0, bar, side * 0.03), Vector3(bay * 0.094, 0.06, 0.04), "663524")
		s.box(root, Vector3(x, h - 0.085, wall + side * 0.2), Vector3(bay - 0.11, 0.17, 0.45), String(lane["posts"]))
		var tint := Color(String(roofs[i % roofs.size()]))
		for k: int in 6:
			var cut := k * 0.17 if i % 2 == 0 else 0.0
			var layer := Vector3(x, h + 0.09 + k * 0.18, wall - side * 1.52)
			var pitch := (bay - 0.04 - cut) / 13.0
			var depth_z := 4.19 - k * 0.68
			s.box(root, layer, Vector3(pitch * 13, 0.18, depth_z), tint.darkened(0.26).to_html(false))
			for tile: int in 13:
				var top := layer + Vector3((tile - 6) * pitch, 0.11, 0)
				var tone := tint.lightened(r.randf_range(0.0, 0.09))
				if r.randf() < 0.08:
					tone = tone.lerp(Color("99944a"), 0.21)
				s.box(root, top, Vector3(pitch - 0.024, 0.09, depth_z + r.randf_range(0.0, 0.048)), tone.to_html(false))
				if k == 0 and tile % 2 == 0:
					s.box(root, top + Vector3(0, -0.074, side * 2.12), Vector3(0.133, 0.16, 0.15), "606566")
		s.box(root, Vector3(x, h + 1.169, wall - side * 1.52), Vector3(bay - 0.14, 0.18, 0.19), "6a7178")
		if i % 2 == 0:
			var at := Vector3(x - bay * 0.32, h - 0.72, wall + side * 0.41)
			s.box(root, at, Vector3(0.39, 0.63, 0.39), String(lane["paper"]) + ":glow")
			s.box(root, at + Vector3.UP * 0.52, Vector3(0.048, 0.41, 0.048), "4d3022")
			for cap: float in [-0.31, 0.31]:
				s.box(root, at + Vector3.UP * cap, Vector3(0.44, 0.063, 0.44), "572a21")
	if air == null:
		return
	var folk: Array = lane["people"]
	for i: int in folk.size():
		var person := Passer.new()
		person.configure(folk[i])
		person.travel = width - 1.2
		person.air = air
		person.from_east = i % 2 == 1
		person.delay = fposmod(i * 0.424 + r.randf_range(0.24, 0.48), 1.0)
		person.rate = r.randf_range(1.5, 2.4)
		person.position = Vector3(0, 0.047, edge - side * lerpf(1.42, 4.42, (i + 0.5) / folk.size()))
		person.scale = Vector3.ONE * 0.74
		root.add_child(person)


## Brick foot under the plaster, patches of older lime and a few plants
## between the piers. The footing overlaps the seam below the playable tiles.
static func _wall(s: Shapes, root: Node3D, width: float, height: float, brick: String, edge: float, side: float, r: RandomNumberGenerator) -> void:
	var base := Vector3(0, 0, edge)
	s.box(root, base + Vector3(0, height * 0.5 - 0.13, side * 0.53), Vector3(width, height - 0.08, 1.22), brick)
	s.box(root, base + Vector3(0, height - 0.31, -side * 0.14), Vector3(width, 0.21, 0.31), "39444e")
	var course := width / 30.0
	for j: int in 3:
		for k: int in 30:
			var foot := base + Vector3((k - 14.5 + 0.45 * (j % 2)) * course, 0.16 + j * 0.33, -side * 0.11)
			s.box(root, foot, Vector3(course - 0.022, 0.31, 0.28), Color("505659").lightened(r.randf_range(0.0, 0.135)).to_html(false))
	var lime := Color(brick)
	for i: int in 11:
		var x := width * ((i + 0.5) / 11.0 - 0.5)
		var pilaster := Vector3(x, height * 0.5 - 0.11, edge - side * 0.21)
		s.box(root, pilaster, Vector3(0.43, height - 0.16, 0.31), lime.darkened(0.16).to_html(false))
		s.box(root, pilaster + Vector3.UP * (height / 2.0 - 0.38), Vector3(0.61, 0.22, 0.49), "565657")
		for j: int in 12:
			var under := base + Vector3(x + r.randf_range(0.34, 1.88), 1.04 + r.randi_range(0, 4) * 0.13, -side * 0.094)
			s.box(root, under, Vector3(r.randf_range(0.19, 0.52), 0.125, 0.05), lime.darkened(r.randf_range(0.07, 0.3)).to_html(false))
		if i % 3 == 1:
			_tree(s, root, base + Vector3(x - 0.44, 0.02, -side * 0.72), r)
		if i % 3 != 0:
			continue
		for j: int in 6:
			var tip := base + Vector3(x + 0.38 + j * 0.246, height - 0.32, -side * 0.318)
			for k: int in r.randi_range(2, 10):
				var spot := tip + Vector3(r.randf_range(-0.12, 0.12), -k * 0.18, -side * r.randf_range(0.0, 0.07))
				s.box(root, spot, Vector3(0.3, 0.25, 0.19), Color("47592b").lightened(r.randf_range(0.0, 0.12)).to_html(false))


static func _tree(s: Shapes, root: Node3D, at: Vector3, r: RandomNumberGenerator) -> void:
	s.box(root, at + Vector3.UP * 1.16, Vector3(0.31, 2.32, 0.29), "4b3327")
	for i: int in 3:
		var fork := at + Vector3((i - 1) * 0.7, 2.74 + r.randf_range(-0.37, 0.18), r.randf_range(-0.18, 0.18))
		s.tilted_box(root, (at + Vector3.UP * 1.72 + fork) * 0.5, Vector3(0.165, 1.52, 0.15), "64402d", Vector3(0, 0, (1 - i) * 0.57))
		for j: int in 13:
			var off := Vector3(r.randf_range(-0.62, 0.62), r.randf_range(-0.31, 0.43), r.randf_range(-0.67, 0.67))
			var leaf := Color("233e27").lerp(Color("719044"), off.y + 0.4)
			s.box(root, fork + off, Vector3(0.65, 0.48, 0.68), leaf.to_html(false))


## The path ends and the width of its bedding come from the painted course.
## Only the outer strip builds the core, shared by both faces.
static func _coping(s: Shapes, root: Node3D, width: float, height: float, brick: String) -> void:
	var map := root.get_parent() as VoxelMapGeometry
	if map == null:
		return
	var span := Rect2()
	for p: Vector2i in map.terrain_cells:
		if map.terrain_cells[p] == "boundary":
			continue
		var square := Rect2(Vector2(p) - Vector2(8, 8), Vector2(16, 16))
		span = span.merge(square) if span.has_area() else square
	if not span.has_area():
		return
	var centre := VoxelMapGeometry.point(span.get_center(), -0.12) - root.position
	var deck := span.size / VoxelMapGeometry.UNIT
	s.box(root, centre - Vector3.UP * height * 0.5, Vector3(width, height, deck.y), brick)
	var length := (width - deck.x) * 0.5
	if length < 0.1:
		return
	for side: float in [-1.0, 1.0]:
		var at := centre + Vector3.RIGHT * side * (length + deck.x) * 0.5
		for row: int in 8:
			var z := deck.y * (1.0 - row / 8.0)
			var y := 0.081 + row * 0.162
			s.box(root, at + Vector3.UP * y, Vector3(length, 0.162, z), "323b45")
			var count := ceili(length / 0.42)
			var pitch := length / count
			for i: int in count:
				var rib := (i + 0.5) * pitch - length * 0.5
				var tone := Color("3a464f").lightened(0.016 * ((i * 3 + row * 7) % 8))
				for face: float in [-1, 1]:
					var edge := at + Vector3(rib, y + 0.095, face * (z * 0.5 - 0.24))
					s.box(root, edge, Vector3(pitch - 0.012, 0.062, 0.51), tone.to_html(false))
					s.box(root, edge + Vector3(pitch * 0.5, 0.047, 0), Vector3(0.084, 0.06, 0.53), "47525c")
		s.box(root, at + Vector3.UP * 1.44, Vector3(length, 0.29, 0.28), "3b4250")


class Passer extends "res://presentation/voxel/actors/voxel_person.gd":
	var air: VoxelAmbience
	var travel: float
	var rate: float
	var delay: float
	var from_east: bool

	func _process(delta: float) -> void:
		if not is_instance_valid(air):
			return
		var direction := -1.0 if from_east else 1.0
		var journey := fposmod(air.clock * rate + delay * travel, travel)
		position.x = direction * (journey - travel * 0.5)
		rotation.y = direction * PI / 2.0
		walking = true
		super._process(delta * rate * 0.47)
