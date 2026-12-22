extends RefCounted

## What a voxel build costs (DECISIONS「搭建开销」): the plain colours of one place share a
## batch and nothing else does; the short ways through the build give what the long ways gave,
## in the same order, since every later draw from the map's seed depends on that order.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
var assertions: int = 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	_test_plain_colours_pool(tree)
	_test_split_keeps_each_stone_its_colour(tree)
	_test_long_beam_in_a_big_batch(tree)
	_test_cells_within()
	_test_covered()
	_test_landmass_order()
	_test_quads_are_surface_tool_triangles()
	_test_room_floors()
	_test_plain_occluders(tree)
	_test_plain_occluders_prepared(tree)
	_test_occluding_sign(tree)
	return {"assertions": assertions, "failures": failures}


func _test_occluding_sign(tree: SceneTree) -> void:
	var camera := Camera3D.new()
	tree.root.add_child(camera)
	var holder := Node3D.new()
	tree.root.add_child(holder)
	holder.position = Vector3(0, 1, 3)
	var label := Label3D.new()
	label.text = "茶"
	label.outline_modulate.a = 0.6
	holder.add_child(label)
	var shapes := Shapes.new()
	var parts: Array[MeshInstance3D] = []
	for finish: String in ["846a52", "846a52:gloss", "846a52:mist"]:
		var part := MeshInstance3D.new()
		part.mesh = BoxMesh.new()
		part.material_override = shapes.material(finish)
		holder.add_child(part)
		parts.append(part)
	var cover := VoxelOcclusion.new()
	cover.register(holder)
	_check(parts[2].material_override == shapes.material("846a52:mist"), "an occluder's mist keeps its transparent material")
	_check(parts[0].material_override != parts[1].material_override, "a polished edge stays separate from the matt board")
	var finish_mat := parts[1].material_override as ShaderMaterial
	_check(is_equal_approx(finish_mat.get_shader_parameter("surface_metallic"), 0.3), "a polished edge keeps its reflection")
	var point := PackedVector4Array([Vector4(0, 1, 0, 1.75)])
	cover.update(camera, point)
	_check(is_zero_approx(label.modulate.a) and is_zero_approx(label.outline_modulate.a), "neither letters nor outlines hang across a face")
	cover.update(camera, PackedVector4Array())
	_check(is_equal_approx(label.outline_modulate.a, 0.6), "the original outline returns on leaving")
	cover.hold_show(Transform3D.IDENTITY, Rect2(-2, -2, 4, 4), 0, 3)
	cover.update(camera, PackedVector4Array())
	_check(is_zero_approx(label.modulate.a), "the letters clear with the board in front of a fight")
	cover.clear_show()
	holder.position.z = -3
	cover.update(camera, point)
	_check(is_equal_approx(label.modulate.a, 1.0), "the words behind a person stay intact")
	camera.position = Vector3(21, 26, 21)
	camera.look_at(Vector3.ZERO, Vector3.UP)
	holder.position = Vector3(0, 1.57, -0.675)
	cover.update(camera, point, PackedVector3Array([Vector3.UP * 0.78]))
	_check(is_equal_approx(label.modulate.a, 1.0), "a customer standing in front can read the counter sign")
	camera.free()
	holder.free()


## Prepared under the loading screen (VoxelOcclusion.prepare): every surface plain at once, and
## the very first frame shown puts the one between the eye and a person on its see-through.
func _test_plain_occluders_prepared(tree: SceneTree) -> void:
	var camera := Camera3D.new()
	tree.root.add_child(camera)
	camera.position = Vector3(21.213203, 26, 21.213203)
	camera.look_at(Vector3.ZERO, Vector3.UP)
	var holder := Node3D.new()
	tree.root.add_child(holder)
	var walls: Array[MeshInstance3D] = []
	for at: Vector3 in [camera.global_basis.z * 4.0, Vector3(30, 1, -30)]:
		var wall := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(2, 2, 2)
		wall.mesh = box
		var colour := StandardMaterial3D.new()
		colour.albedo_color = Color("6e5a44")
		wall.material_override = colour
		wall.position = at
		holder.add_child(wall)
		walls.append(wall)
	var occlusion := VoxelOcclusion.new()
	occlusion.register(holder)
	occlusion.plain_when_clear = true
	occlusion.prepare(camera)
	_check(_flat(occlusion, walls[0]) and _flat(occlusion, walls[1]), "prepared: every surface plain before anyone is placed")
	occlusion.update(camera, PackedVector4Array([Vector4(0, 1, 0, 1.75)]))
	_check(not _flat(occlusion, walls[0]) and _flat(occlusion, walls[1]), "and the first frame shown sees through the wall in front of the person only")
	for node: Node in [camera, holder]:
		node.free()


## A phone's plain occluders (DECISIONS「手机画质」): only a surface someone may be behind wears the
## see-through — between the camera and a person, not behind them nor off to the side; a door's
## leaf always does, every surface does while the camera turns, a held show (a fight's stage)
## adds those in its space or before it, and with the switch off (the desktop) every one does as
## before.
func _test_plain_occluders(tree: SceneTree) -> void:
	var camera := Camera3D.new()
	tree.root.add_child(camera)
	camera.position = Vector3(21.213203, 26, 21.213203)
	camera.look_at(Vector3.ZERO, Vector3.UP)
	var toward_eye: Vector3 = camera.global_basis.z
	var holder := Node3D.new()
	tree.root.add_child(holder)
	var walls: Array[MeshInstance3D] = []
	# Between the eye and a person at the origin; behind them; well off to the side; far behind
	# them (beyond a stage round them too).
	for at: Vector3 in [toward_eye * 4.0, -toward_eye * 4.0 + Vector3(0, 1, 0), Vector3(30, 1, -30), -toward_eye * 12.0]:
		var wall := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(2, 2, 2)
		wall.mesh = box
		var colour := StandardMaterial3D.new()
		colour.albedo_color = Color("8a6f4e")
		wall.material_override = colour
		wall.position = at
		holder.add_child(wall)
		walls.append(wall)
	var door := Node3D.new()
	tree.root.add_child(door)
	var leaf := MeshInstance3D.new()
	leaf.mesh = BoxMesh.new()
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("5a3d22")
	leaf.material_override = wood
	leaf.position = Vector3(-30, 1, 30)
	door.add_child(leaf)
	var occlusion := VoxelOcclusion.new()
	occlusion.register(holder)
	occlusion.register(door, true)
	var person := PackedVector4Array([Vector4(0, 1, 0, 1.75)])
	occlusion.plain_when_clear = true
	occlusion.update(camera, person)
	_check(not _flat(occlusion, walls[0]) and not _flat(occlusion, walls[1]) and not _flat(occlusion, walls[2]) and not _flat(occlusion, walls[3]), "the first frame at a new angle: every surface sees through")
	occlusion.update(camera, person)
	_check(not _flat(occlusion, walls[0]) and _flat(occlusion, walls[1]) and _flat(occlusion, walls[2]) and _flat(occlusion, walls[3]), "the wall between the eye and the person sees through; the ones behind them and the far one draw plain")
	_check(not _flat(occlusion, leaf), "a door's leaf always sees through")
	occlusion.update(camera, PackedVector4Array([Vector4(30, 1, -30, 1.75)]))
	_check(_flat(occlusion, walls[0]), "the person gone from behind it: plain again")
	# A stage round the person, nobody standing on it: what it clears (in it or before it) sees
	# through; off to the side and far behind it stays plain through the fight.
	occlusion.hold_show(Transform3D.IDENTITY, Rect2(-2, -2, 4, 4), 0.0, 3.0)
	occlusion.update(camera, PackedVector4Array())
	_check(not _flat(occlusion, walls[0]) and not _flat(occlusion, walls[1]), "a show held: the walls before the stage and reaching into its space see through")
	_check(_flat(occlusion, walls[2]) and _flat(occlusion, walls[3]), "and the far one and the one well behind the stage stay plain")
	occlusion.hold_show(Transform3D(Basis.IDENTITY, Vector3(30, 0, -30)), Rect2(-2, -2, 4, 4), 0.0, 3.0)
	occlusion.update(camera, PackedVector4Array())
	_check(not _flat(occlusion, walls[2]) and _flat(occlusion, walls[0]), "the stage moved on (the show held again elsewhere): what it clears there sees through, the rest goes plain")
	occlusion.clear_show()
	occlusion.update(camera, person)
	_check(_flat(occlusion, walls[2]) and not _flat(occlusion, walls[0]), "the show over: only the wall before the person sees through again")
	occlusion.plain_when_clear = false
	_check(not _flat(occlusion, walls[1]) and not _flat(occlusion, walls[2]) and occlusion.plain.is_empty(), "the switch off: every surface sees through, as on the desktop")
	occlusion.set_night(1.0)
	_check(is_equal_approx(float((occlusion.plain_materials.values()[0] as ShaderMaterial).get_shader_parameter("night_amount")), 1.0), "the plain materials follow the night as the see-through ones")
	for node: Node in [camera, holder, door]:
		node.free()


func _flat(occlusion: VoxelOcclusion, mesh: MeshInstance3D) -> bool:
	return occlusion.plain_materials.values().has(mesh.material_override)


func _test_plain_colours_pool(tree: SceneTree) -> void:
	var holder := Node3D.new()
	tree.root.add_child(holder)
	var other := Node3D.new()
	tree.root.add_child(other)
	var shapes := Shapes.new()
	shapes.spatial_batching = true
	shapes.box(holder, Vector3(1, 0, 1), Vector3.ONE, "aa2200")
	shapes.box(holder, Vector3(2, 0, 1), Vector3.ONE, "00aa22")
	shapes.box(holder, Vector3(3, 0, 1), Vector3.ONE, "aa2200")
	shapes.box(holder, Vector3(30, 0, 1), Vector3.ONE, "aa2200")
	shapes.box(other, Vector3(1, 0, 1), Vector3.ONE, "aa2200")
	shapes.shard(holder, Vector3(1, 0, 2), Vector3.ONE, "aa2200", 3)
	shapes.box(holder, Vector3(4, 0, 1), Vector3.ONE, "aa2200:glow")
	shapes.box(holder, Vector3(5, 0, 1), Vector3.ONE, "aa2200:gloss")
	shapes.box(holder, Vector3(6, 0, 1), Vector3.ONE, "ffd88a")
	shapes.window(holder, Vector3(7, 0, 1), Vector3.ONE)
	_check(shapes.batches.size() == 9, "drawn, every colour is its own batch: %d" % shapes.batches.size())
	shapes.pool_plain_colours()
	var pooled: Array[Dictionary] = []
	var own: Array[String] = []
	for entry: Dictionary in shapes.batches.values():
		if entry.has("colors"):
			pooled.append(entry)
		else:
			own.append(entry["color"])
	own.sort()
	_check(own == ["aa2200:gloss", "aa2200:glow", "d7bb88", "ffd88a"], "what glows or shines, and a colour asked to, keeps its own batch: %s" % [own])
	_check(pooled.size() == 4, "one batch per parent, mesh and cell, whatever the colours: %d" % pooled.size())
	var street: Dictionary = pooled[0]
	var red: Color = Color("aa2200").srgb_to_linear()
	var green: Color = Color("00aa22").srgb_to_linear()
	var by_x: Dictionary = {}
	for i: int in (street["transforms"] as Array).size():
		by_x[roundi((street["transforms"][i] as Transform3D).origin.x)] = street["colors"][i]
	_check(by_x == {1: red, 2: green, 3: red}, "each stone keeps its colour, in linear light: %s" % [by_x])
	shapes.flush()
	var instance: MultiMeshInstance3D = null
	for child: Node in holder.get_children():
		var mesh := child as MultiMeshInstance3D
		if mesh != null and mesh.multimesh.instance_count == 3:
			instance = mesh
	_check(instance != null and instance.multimesh.use_colors, "the three stones are one instance, coloured per stone")
	var material: StandardMaterial3D = instance.material_override if instance != null else null
	_check(material != null and material.vertex_color_use_as_albedo and is_equal_approx(material.roughness, 0.93) and material.albedo_color == Color.WHITE, "lit like any plain colour, the colour from the instance")
	var occlusion := VoxelOcclusion.new()
	occlusion.register(holder)
	_check(occlusion.materials.size() == 5, "the plain colours share one reveal material: %d" % occlusion.materials.size())
	var shadows: int = 0
	for child: Node in holder.get_children():
		var mesh := child as MultiMeshInstance3D
		if mesh != null and mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and mesh.multimesh.use_colors:
			shadows += 1
			_check(mesh.material_override == material, "its shadow stays in the original material")
	_check(shadows == 3, "and the pooled batches keep their shadows: %d" % shadows)
	holder.free()
	other.free()


## The headless server keeps no instances: what would become one, as it is handed over.
class Recorder extends "res://presentation/voxel/props/voxel_shapes.gd":
	var added: Array = []

	func _add_batch(_entry: Dictionary, transforms: Array, colors: PackedColorArray) -> void:
		added.append([transforms, colors])


func _test_split_keeps_each_stone_its_colour(tree: SceneTree) -> void:
	var holder := Node3D.new()
	tree.root.add_child(holder)
	var lights: Array[AABB] = []
	for i: int in 16:
		lights.append(AABB(Vector3(i * 1.5 - 0.5, -1, -1), Vector3(1, 2, 2)))
	var shapes := Recorder.new()
	shapes.spatial_batching = true
	shapes.spatial_cell_size = 1000.0
	var sent: Dictionary = {}
	# Out of order along the row, as a stretch of ground is drawn.
	for step: int in 30:
		var i: int = step * 7 % 30
		var hex: String = Color(i / 30.0, 0.5, 1.0 - i / 30.0).to_html(false)
		shapes.box(holder, Vector3(i * 0.8, 0, 0), Vector3(0.5, 0.5, 0.5), hex)
		sent[i] = Color(hex).srgb_to_linear()
	shapes.pool_plain_colours()
	shapes.flush(lights)
	_check(shapes.added.size() > 1, "many lights over one pooled batch split it: %d" % shapes.added.size())
	var seen: Dictionary = {}
	var alike: bool = true
	var within_budget: bool = true
	for part: Array in shapes.added:
		var transforms: Array = part[0]
		var colors: PackedColorArray = part[1]
		alike = alike and colors.size() == transforms.size()
		var bounds := AABB()
		for i: int in transforms.size():
			var origin: Vector3 = (transforms[i] as Transform3D).origin
			var at: int = roundi(origin.x / 0.8)
			seen[at] = true
			alike = alike and colors[i].is_equal_approx(sent[at])
			var box := AABB(origin - Vector3(0.25, 0.25, 0.25), Vector3(0.5, 0.5, 0.5))
			bounds = box if i == 0 else bounds.merge(box)
		var count: int = 0
		for light: AABB in lights:
			count += int(bounds.intersects(light))
		within_budget = within_budget and count <= 8
	_check(seen.size() == 30 and alike, "every stone comes out once, in its own colour: %d" % seen.size())
	_check(within_budget, "each part stays within Mobile's eight lights")
	holder.free()


## A building's cubes are one pooled batch of thousands. A beam along a row of lamps stays over
## the budget in every half it lies in: it must still be cut when the halving is done.
func _test_long_beam_in_a_big_batch(tree: SceneTree) -> void:
	var holder := Node3D.new()
	tree.root.add_child(holder)
	var other := Node3D.new()
	tree.root.add_child(other)
	var lights: Array[AABB] = []
	for i: int in 24:
		lights.append(AABB(Vector3(i * 2.0, 4, 0), Vector3(1, 1, 1)))
	var shapes := Recorder.new()
	shapes.merge(other, holder)
	for i: int in 5000:
		shapes.box(holder, Vector3(i * 0.01, 0, 40), Vector3(0.1, 0.1, 0.1), "aa2200")
	shapes.box(holder, Vector3(24, 4.5, 0.5), Vector3(48, 0.2, 0.2), "00aa22")
	shapes.pool_plain_colours()
	shapes.flush(lights)
	var worst: int = 0
	var length: float = 0.0
	for part: Array in shapes.added:
		for transform: Transform3D in part[0]:
			if absf(transform.origin.y - 4.5) > 0.01:
				continue
			var size: Vector3 = transform.basis.get_scale().abs()
			length += size.x
			var box := AABB(transform.origin - size / 2.0, size)
			var count: int = 0
			for light: AABB in lights:
				count += int(box.intersects(light))
			worst = maxi(worst, count)
	_check(worst <= 8, "the beam is cut down to the budget however big its batch: %d lights" % worst)
	_check(is_equal_approx(length, 48.0), "and all of it is still there: %s" % length)
	holder.free()
	other.free()


func _test_cells_within() -> void:
	var rects: Array[Rect2] = [Rect2(0, 0, 32, 32), Rect2(-24, -40, 74, 110), Rect2(8, 8, 16, 16), Rect2(9, 9, 6, 6), Rect2(-8, 24, 32.5, 15.5)]
	for rect: Rect2 in rects:
		var slow: Array[Vector2i] = []
		for y: int in range(-13, 14):
			for x: int in range(-13, 14):
				var cell := Vector2i(x * 16 + 8, y * 16 + 8)
				if rect.has_point(Vector2(cell)):
					slow.append(cell)
		_check(VoxelMapGeometry.cells_within(rect) == slow, "the grid's cells inside %s, row by row" % rect)


func _test_covered() -> void:
	var ground := VoxelGround.new()
	ground.footprints = [Rect2(16, 16, 64, 48), Rect2(-40, -8, 30, 30)]
	var same: bool = true
	for y: int in range(-5, 6):
		for x: int in range(-5, 6):
			var cell := Vector2i(x * 16 + 8, y * 16 + 8)
			var under: bool = false
			for rect: Rect2 in ground.footprints:
				under = under or rect.has_point(Vector2(cell))
			same = same and ground.covered(cell) == under
	_check(same, "a building's cells, as its footprint has them")
	ground.footprints.append(Rect2(200, 200, 16, 16))
	_check(ground.covered(Vector2i(200, 200)), "a footprint added later counts")


func _test_landmass_order() -> void:
	var source: Dictionary[Vector2i, String] = {Vector2i(8, 8): "street", Vector2i(-88, 408): "grass", Vector2i(900, 40): "boundary", Vector2i(280, 200): "path"}
	var required: Array[Rect2] = [Rect2(-100, 300, 200, 120)]
	var config: Dictionary = {"minimum_margin": 40.0, "maximum_margin": 96.0}
	var land := VoxelLandmass.new()
	land.build(source, required, config)
	# The patches as the long way finds them, order included: terrain() walks them in order, and
	# the order of the cells is the order of every draw that follows.
	var cores: Dictionary[Vector2i, bool] = {}
	for at: Vector2i in source:
		if source[at] != "boundary":
			cores[Vector2i(floori(at.x / 32.0), floori(at.y / 32.0))] = true
	for rect: Rect2 in required:
		for y: int in range(floori(rect.position.y / 32), ceili(rect.end.y / 32)):
			for x: int in range(floori(rect.position.x / 32), ceili(rect.end.x / 32)):
				cores[Vector2i(x, y)] = true
	var distances: Dictionary[Vector2i, float] = {}
	var reach: int = ceili(96.0 / 32) + 1
	for core: Vector2i in cores:
		for y: int in range(-reach, reach + 1):
			for x: int in range(-reach, reach + 1):
				var offset := Vector2(maxf(absf(x * 32) - 16.0, 0), maxf(absf(y * 32) - 16.0, 0))
				if offset.length() > 96.0:
					continue
				var at := core + Vector2i(x, y)
				distances[at] = minf(distances.get(at, INF), offset.length())
	var contour := FastNoiseLite.new()
	contour.seed = 3927
	contour.frequency = 0.009
	contour.fractal_octaves = 2
	var patches: Array[Vector2i] = []
	for at: Vector2i in distances:
		var variation: float = clampf(0.5 + contour.get_noise_2dv((Vector2(at) + Vector2.ONE * 0.5) * 32) * 1.5, 0, 1)
		if distances[at] <= lerpf(40.0, 96.0, variation):
			patches.append(at)
	_check(not patches.is_empty() and land.patches.keys() == patches, "the same patches in the same order: %d vs %d" % [land.patches.size(), patches.size()])


func _test_quads_are_surface_tool_triangles() -> void:
	var land := VoxelLandmass.new()
	var quads := VoxelLandmass.Quads.new()
	var slow := SurfaceTool.new()
	slow.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners: Array[Vector3] = [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)]
	for normal: Vector3 in [Vector3.UP, Vector3.DOWN]:
		var color := Color("9b8966")
		land._quad(quads, corners[0], corners[1], corners[2], corners[3], normal, color)
		slow.set_normal(normal)
		slow.set_color(color.srgb_to_linear())
		var outward: bool = (corners[2] - corners[0]).cross(corners[1] - corners[0]).dot(normal) > 0
		for index: int in [0, 1, 2, 0, 2, 3] if outward else [0, 2, 1, 0, 3, 2]:
			slow.add_vertex(corners[index])
	var fast: Array = quads.commit().surface_get_arrays(0)
	var long: Array = slow.commit().surface_get_arrays(0)
	_check(fast[Mesh.ARRAY_VERTEX] == long[Mesh.ARRAY_VERTEX], "the same triangles, the same way round")
	_check(fast[Mesh.ARRAY_NORMAL] == long[Mesh.ARRAY_NORMAL], "the same normals")
	var colours: PackedColorArray = fast[Mesh.ARRAY_COLOR]
	var long_colours: PackedColorArray = long[Mesh.ARRAY_COLOR]
	var same: bool = colours.size() == long_colours.size()
	for i: int in colours.size():
		same = same and colours[i].is_equal_approx(long_colours[i])
	_check(same, "the same colours")


func _test_room_floors() -> void:
	var life := VoxelLife.new()
	life.rooms = {&"east": {"rect": Rect2(32, 0, 48, 32)}, &"west": {"rect": Rect2(0, 0, 48, 32)}, &"empty": {"rect": Rect2(500, 500, 16, 16)}}
	var cells: Dictionary[Vector2i, String] = {}
	var kinds: Array[String] = ["floor_wood", "wall", "floor_shop"]
	var turn: int = 0
	# The ground's own order, no row or column in it.
	for x: int in [7, 2, 0, 5, 3, 1, 4, 6]:
		for y: int in [1, 0, 2]:
			cells[Vector2i(x * 16 + 8, y * 16 + 8)] = kinds[turn % kinds.size()]
			turn += 1
	var floors: Dictionary = life._floors(cells)
	for zone_id: StringName in life.rooms:
		var slow: Array[Vector2i] = []
		for cell: Vector2i in cells:
			if (life.rooms[zone_id]["rect"] as Rect2).has_point(Vector2(cell)) and not cells[cell] in VoxelLife.WALKABLE_NOT:
				slow.append(cell)
		var quick: Array[Vector2i] = []
		quick.assign((floors[zone_id] as Dictionary).keys())
		_check(quick == slow, "%s: its floor in the ground's order: %s vs %s" % [zone_id, quick, slow])


func _check(ok: bool, label: String) -> bool:
	assertions += 1
	if not ok:
		failures.append(label)
	return ok
