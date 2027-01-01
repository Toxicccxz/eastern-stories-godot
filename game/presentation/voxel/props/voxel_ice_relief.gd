extends RefCounted

## Cut blocks, worn writing and embedded objects in clear ice. Geometry is
## built relative to the furnished stone, the pillar, or a surveyed face.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")


## Squared-off courses make a low, nearly round plinth. Dark joints split
## the end blocks. Only the uppermost lip catches the reflected light.
static func altar(s: Shapes, root: Node3D, data: Dictionary, w: float, d: float, air: VoxelAmbience) -> void:
	var stone: Array = data.get("colors", ["232332", "353647", "191924", "4a5061"])
	var ice := String(data.get("ice", "aacbdb"))
	var state := String(data.get("fracture", ""))
	var previous := 0.0
	for tier: int in 4:
		var y: float = [0.17, 0.37, 0.79, 0.91][tier]
		var rows := 13 - tier * 2
		var depth := d * (0.96 - 0.11 * tier) / rows
		for row: int in rows:
			var offset := row - (rows - 1) * 0.5
			var across := sqrt(1.0 - pow(2.0 * offset / rows, 2.0))
			var length := w * (0.97 - 0.119 * tier) * snappedf(across, 0.05)
			var p := Vector3(0, (y + previous) * 0.5, offset * depth)
			var tone := String(stone[(row + tier) % 2] if tier < 2 else stone[4 - tier])
			s.box(root, p, Vector3(length, y - previous, depth - 0.004), tone)
			for side: int in [-1, 1]:
				var lip := Vector3((length * 0.5 - 0.059) * side, y + 0.005, p.z)
				if tier == 2:
					# Little gilded notches along the dark vertical band.
					s.box(root, lip + Vector3(side * 0.065, -0.09, 0), Vector3(0.023, 0.041, depth), "ac8960")
					s.box(root, lip + Vector3(side * 0.066, -0.157, 0), Vector3(0.022, 0.16 if row % 2 else 0.09, 0.043), "ac8960")
				else:
					s.box(root, lip, Vector3(0.108, 0.014, depth - 0.009), stone[3])
		previous = y
	for side: int in [-1, 1]:
		for i: int in range(-3, 4):
			var edge := Vector3(i * w * 0.044, 0.67, side * d * 0.372)
			s.box(root, edge, Vector3(w * 0.039, 0.036, 0.026), "ac8960")
			s.box(root, edge + Vector3.DOWN * 0.059, Vector3(0.046, 0.125 if i % 2 else 0.189, 0.031), "ac8960")
		for i: int in 3:
			var edge := Vector3(0, [0.18, 0.38, 0.92][i], side * d * [0.46, 0.405, 0.294][i])
			s.box(root, edge, Vector3(w * 0.265, 0.018, 0.062), stone[3])
	var seat := Vector3(w * 0.43, 0.07, d * 0.42)
	s.box(root, Vector3(0, 0.95, 0), seat, stone[2])
	# A missing pin leaves a socket and a break across the ice. The
	# head rises out of it, staying above the embers until the final blow.
	if state.is_empty():
		_glass(root, Vector3(0, 1.30, 0), Vector3(seat.x * 0.91, 0.63, seat.z * 0.91), ice)
	else:
		s.box(root, Vector3(0, 0.996, 0), Vector3(0.23, 0.02, 0.16), "080813")
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			var corner := Vector3(x * seat.x * 0.447, 1.28, z * seat.z * 0.447)
			if not state.is_empty():
				var height := 0.18 + (x + 2 * z + 3) * 0.068
				var centre := Vector3(x * seat.x * 0.276, 0.985 + height * 0.5, z * seat.z * 0.249)
				_glass(root, centre, Vector3(seat.x * 0.39, height, seat.z * 0.406), ice)
				corner.y = 0.985 + height * 0.47
			s.box(root, corner, Vector3(0.079, (corner.y - 0.98) * 2.0, 0.073), ice + ":mist")
			s.box(root, Vector3(corner.x * 0.89, corner.y * 2 - 0.976, corner.z), Vector3(0.232, 0.034, 0.061), "d2eff9")
	if state != "empty":
		_face(s, root, String(data.get("head", "6c4f51")), state)
	if state.is_empty():
		# Reuse the reach and catch used by a blade drawn from the wind.
		var sword := Node3D.new()
		sword.name = "Takeable"
		sword.set_meta(&"grip", Vector3(0, 1.95, 0))
		root.add_child(sword)
		s.box(sword, Vector3(0, 0.923, 0), Vector3(0.12, 1.13, 0.043), "a5becd:gloss")
		s.box(sword, Vector3(0, 0.299, 0), Vector3(0.066, 0.127, 0.036), "e4f6ff")
		_hilt(s, sword, String(data.get("guard", "365b72")), String(data.get("hilt", "d1e8f6")))
	elif state == "exposed" and air != null:
		air.smoke(root, Vector3(0, 1.42, 0), "211828", 5, 0.104)


## A single skin around the object. Use lit ice with constant, low
## opacity so the trapped figure still reads against reflected daylight.
static func _glass(root: Node3D, at: Vector3, size: Vector3, tint: String) -> void:
	var pane := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	pane.mesh = cube
	pane.position = at
	var surface := StandardMaterial3D.new()
	surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	surface.albedo_color = Color(tint, 0.26)
	surface.roughness = 0.43
	pane.material_override = surface
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pane)


static func _face(s: Shapes, root: Node3D, head: String, state: String) -> void:
	var saved := s.frame
	var waking := not state.is_empty()
	var suspended := state == "suspended"
	var at := Vector3(0, 2.78, 0.23) if suspended else Vector3(0, 1.267, 0)
	s.frame *= Transform3D(Basis(Vector3.RIGHT, -0.22 if suspended else -1.12), at)
	s.box(root, Vector3.ZERO, Vector3(0.503, 0.536, 0.404), head)
	s.box(root, Vector3(0, 0.208, -0.067), Vector3(0.558, 0.171, 0.481), "181526")
	s.box(root, Vector3(0, -0.258, 0.048), Vector3(0.362, 0.106, 0.236), head)
	s.box(root, Vector3(0, 0.076, 0.208), Vector3(0.449, 0.082, 0.096), Color(head).lightened(0.25).to_html(false))
	for side: int in [-1, 1]:
		s.box(root, Vector3(side * 0.123, -0.005, 0.205), Vector3(0.102, 0.05 if waking else 0.024, 0.027), "d17d4b:glow" if waking else "16101d")
		if not suspended:
			s.box(root, Vector3(side * 0.096, -0.132, 0.207), Vector3(0.054, 0.024, 0.01), "181526")
	if not suspended:
		s.box(root, Vector3(0, -0.155, 0.207), Vector3(0.153, 0.027, 0.017), "181526")
	s.frame = saved


static func _hilt(s: Shapes, root: Node3D, guard: String, hilt: String) -> void:
	s.box(root, Vector3(0, 1.582, 0), Vector3(0.138, 0.222, 0.056), "a5becd:gloss")
	s.box(root, Vector3(0, 1.7, 0), Vector3(0.692, 0.093, 0.155), guard)
	for side: int in [-1, 1]:
		s.box(root, Vector3(side * 0.316, 1.752, 0), Vector3(0.151, 0.072, 0.171), "ceae76")
		s.box(root, Vector3(side * 0.264, 1.794, 0), Vector3(0.136, 0.038, 0.174), "f3ffff")
	s.box(root, Vector3(0, 1.942, 0), Vector3(0.134, 0.516, 0.121), guard)
	for loop: int in 5:
		s.box(root, Vector3(0, 1.792 + 0.084 * loop, 0), Vector3(0.161, 0.053, 0.147), hilt)
	s.box(root, Vector3(0, 2.216, 0), Vector3(0.251, 0.086, 0.192), "ceae76")
	s.box(root, Vector3(0, 2.284, 0), Vector3(0.164, 0.061, 0.173), "f3ffff")


## Glazed core with banks of thin, staggered planes at the sides. Leave a
## window in both camera directions for whoever stands in the column.
static func pillar(s: Shapes, root: Node3D, w: float, d: float, h: float, colors: Array) -> void:
	var rng := Shapes.spot_rng(root.position, 292)
	if h > 1.0:
		_glass(root, Vector3(0, h * 0.435, 0), Vector3(w * 0.67, h * 0.87, d * 0.62), colors[0])
		_glass(root, Vector3(0, h * 0.92, 0), Vector3(w * 0.41, h * 0.16, d * 0.46), colors[3])
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			for course: int in 3:
				var lift := h * rng.randf_range(0.59, 0.99) * (1.0 - course * 0.29)
				var end := Vector3(x * w * (0.17 + course * 0.129), lift, z * d * (0.366 - course * 0.14))
				# The long rear facets reflect light through the column.
				if z > 0:
					lift *= 0.23
					end.y = lift
					end.z *= 0.83
				var pane := Vector3(w * 0.146, lift, d * 0.146)
				s.box(root, end - Vector3.UP * lift * 0.5, pane, String(colors[1]) + (":mist" if z > 0 else ""))
				s.box(root, end, Vector3(pane.x, 0.039, pane.z), colors[2 if z < 0 else 0])
				var rim := Vector3(end.x + x * pane.x * 0.46, lift * 0.78, end.z)
				s.box(root, rim, Vector3(0.023, lift * 0.44, pane.z * 0.71), colors[3])
			for chip: int in 4:
				var at := Vector3(x * w * rng.randf_range(0.08, 0.45), 0.047, z * d * rng.randf_range(0.18, 0.49))
				s.box(root, at, Vector3(rng.randf_range(0.09, 0.24), 0.105, 0.137), colors[chip])


## A repeated pair of ancient signs. Also cut into a low piece of ice at
## the inspection point. No letters or translations spoil the later reveal.
static func signs(s: Shapes, root: Node3D, color: String) -> void:
	for side: int in [-1, 1]:
		var mid := Vector3(side * 0.094, 0.0, 0.0)
		s.box(root, mid, Vector3(0.026, 0.252, 0.018), color)
		s.box(root, mid + Vector3(0, 0.069, 0), Vector3(0.144, 0.033, 0.018), color)
		s.box(root, mid + Vector3(0.06, 0.034, 0), Vector3(0.025, 0.067, 0.018), color)
		s.box(root, mid - Vector3(0, 0.038, 0), Vector3(0.109, 0.03, 0.018), color)
		s.box(root, mid + Vector3(-0.05, side * 0.06, 0), Vector3(0.024, 0.114, 0.018), color)


## Follow the actual open surfaces of the icy cliff. Rank every available
## band by how close it is to the centre of the inscription, leaving the
## broken courses near the top and floor less complete.
static func frieze(s: Shapes, cliffs: VoxelCliffs, data: Dictionary) -> void:
	var saved := s.frame
	# Cuts in the surface receive the light but do not cast thousands of
	# tiny shadows onto the wall already casting one.
	var incisions := Node3D.new()
	incisions.name = "Incisions"
	incisions.set_meta("no_shadow", true)
	cliffs.root.add_child(incisions)
	var inks: Array = data["inks"]
	var positions: Array[Transform3D] = []
	for cell: Vector2i in cliffs.heights:
		var h := cliffs.heights[cell]
		for face: Vector2i in cliffs.faces_open(cell):
			var n := Vector3(face.x, 0, face.y) / VoxelCliffs.TILE
			var at := VoxelMapGeometry.point(Vector2(cell)) + n * 0.262
			var rng := Shapes.spot_rng(at, 74)
			var plane := saved * Transform3D(Basis(Vector3.UP, atan2(n.x, n.z)), at)
			if h > 0.85 and rng.randf() < 0.23:
				s.frame = plane
				var x := rng.randf_range(-0.17, 0.17)
				var height := rng.randf_range(0.04, 0.51)
				while height < h:
					var step := minf(h - height, rng.randf_range(0.11, 0.37))
					s.box(incisions, Vector3(x, height + step * 0.5, -0.007), Vector3(0.028, step, 0.013), inks[1])
					height += step
					var bend := clampf(x + rng.randf_range(-0.09, 0.09), -0.21, 0.21)
					s.box(incisions, Vector3((x + bend) * 0.5, height, -0.007), Vector3(absf(x - bend) + 0.026, 0.025, 0.013), inks[1])
					x = bend
			for i: int in 6:
				var y := 0.244 + i * 0.329 + rng.randf_range(-0.012, 0.012)
				if y < h - 0.135:
					positions.append(plane.translated_local(Vector3(rng.randf_range(-0.027, 0.027), y, 0)))
	positions.sort_custom(func(a: Transform3D, b: Transform3D) -> bool: return absf(a.origin.y - 1.0) < absf(b.origin.y - 1.0))
	for i: int in mini(positions.size(), int(data["count"])):
		s.frame = positions[i]
		signs(s, incisions, inks[0 if i % 7 < 3 else 1])
	s.frame = saved
