extends RefCounted

## DECISIONS「氛围动画」: what stirs on its own (hangings, flags, flames, smoke, swarms of dust)
## is moved only while the camera sees it, a slow sway only once it has turned a step, and each
## swarm keeps within its own fixed box. The picture is the same: whatever is on screen is posed
## as the clock has it, as it would be with nothing skipped.
var assertions: int = 0
var failures: Array[String] = []

const Ambience = preload("res://presentation/voxel/voxel_ambience.gd")
const ScenicDrift := preload("res://presentation/voxel/scenic_drift.gd")
## Far enough that the camera's sight (an orthogonal view 24 units high) never reaches it.
const FAR := Vector3(300.0, 0.0, 0.0)


func run_all(tree: SceneTree) -> Dictionary:
	_test_veil_wind()
	_test_rainbow(tree)
	_test_only_what_is_seen_moves(tree)
	_test_slow_sway_written_by_steps(tree)
	_test_leaf_fans_sway_smoothly(tree)
	_test_swarms_keep_in_their_box()
	_test_scenic_drift()
	_test_swarm_out_of_sight_is_left(tree)
	_test_flag_shadow_still_under_lamps(tree)
	_test_flag_on_occluder(tree)
	return {"assertions": assertions, "failures": failures}


## A view: a viewport with an ambience and an orthogonal camera looking down at `at` from the
## map's angle.
func _stage(tree: SceneTree) -> Dictionary:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	viewport.own_world_3d = true
	tree.root.add_child(viewport)
	var world := Node3D.new()
	viewport.add_child(world)
	var ambience: VoxelAmbience = Ambience.new()
	world.add_child(ambience)
	var camera := Camera3D.new()
	# The test cuts between two positions in one frame. Do not interpolate
	# the test camera from the previous physics tick after a walk suite.
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 24.0
	world.add_child(camera)
	_aim(camera, Vector3.ZERO)
	camera.current = true
	return {"viewport": viewport, "ambience": ambience, "camera": camera}


func _aim(camera: Camera3D, at: Vector3) -> void:
	camera.position = at + Vector3(0.0, 18.0, 20.0)
	camera.look_at(at, Vector3.UP)


## A hanging thing at `at`, swaying, under the ambience; the same in a second ambience that has no
## camera (all of it moves), to say where the first's should be.
func _hang(ambience: VoxelAmbience, at: Vector3, phase: float, amount: float = 0.12) -> Node3D:
	var node := Node3D.new()
	node.position = at
	ambience.add_child(node)
	ambience.sway(node, phase, amount)
	return node


func _test_only_what_is_seen_moves(tree: SceneTree) -> void:
	var stage: Dictionary = _stage(tree)
	var ambience: VoxelAmbience = stage["ambience"]
	var near: Node3D = _hang(ambience, Vector3(2.0, 3.0, 1.0), 0.3)
	var far: Node3D = _hang(ambience, FAR + Vector3(0.0, 3.0, 0.0), 0.3)
	var flame := Node3D.new()
	flame.position = FAR
	ambience.add_child(flame)
	ambience.flame(flame)
	var smoke_root := Node3D.new()
	smoke_root.position = FAR
	ambience.add_child(smoke_root)
	var lip := Vector3(0.5, 1.0, 0.25)
	ambience.smoke(smoke_root, lip, "8d877c", 3)
	_check((smoke_root.get_child(0) as Node3D).position.is_equal_approx(lip)
		and (smoke_root.get_child(1) as Node3D).position.y > lip.y,
		"before the camera arrives the first puff is at the steamer and the next already rising")
	var free := Node3D.new()
	var reference: VoxelAmbience = Ambience.new()
	free.add_child(reference)
	var near_twin: Node3D = _hang(reference, near.position, 0.3)
	var far_twin: Node3D = _hang(reference, far.position, 0.3)
	ambience.camera = stage["camera"]
	for step: int in 30:
		ambience.advance(1.0 / 30.0)
		reference.advance(1.0 / 30.0)
	_check(ambience._near["_swaying"].size() == 1 and ambience._near["_flame_entries"].is_empty() and ambience._near["_puffs"].is_empty(),
		"only the hanging thing on screen is near: %d hanging, %d flames, %d puffs" % [ambience._near["_swaying"].size(), ambience._near["_flame_entries"].size(), ambience._near["_puffs"].size()])
	_check(_close(near.rotation, near_twin.rotation, Ambience.SWAY_STEP), "on screen it sways as the clock has it: %s, %s" % [near.rotation, near_twin.rotation])
	_check(far.rotation == Vector3.ZERO and not far_twin.rotation.is_zero_approx(), "out of sight it is left as it was")
	_check(is_equal_approx(flame.scale.y, 1.0), "a flame out of sight is left")
	# The camera goes over to it: from the next frame it is where the clock has it.
	_aim(stage["camera"], FAR)
	ambience.advance(1.0 / 30.0)
	reference.advance(1.0 / 30.0)
	_check(_close(far.rotation, far_twin.rotation, 0.0001), "in sight again, it is where it would have been: %s, %s" % [far.rotation, far_twin.rotation])
	_check(not is_equal_approx(flame.scale.y, 1.0), "and the flame there flickers")
	# No camera: everything moves (a view that is not set up, or a test's ambience).
	ambience.camera = null
	var before: Vector3 = near.rotation
	for step: int in 20:
		ambience.advance(1.0 / 30.0)
	_check(near.rotation != before and ambience._near["_puffs"].size() == 3, "without a camera all of it moves")
	free.free()
	(stage["viewport"] as Node).free()


func _test_slow_sway_written_by_steps(tree: SceneTree) -> void:
	var stage: Dictionary = _stage(tree)
	var ambience: VoxelAmbience = stage["ambience"]
	ambience.camera = stage["camera"]
	var slow: Node3D = _hang(ambience, Vector3(0.0, 3.0, 0.0), 0.0, 0.04)
	ambience.advance(0.0)
	var first: Vector3 = slow.rotation
	# A sixtieth of a second at the swing's fastest turns it far less than a step: not written.
	ambience.advance(1.0 / 60.0)
	_check(slow.rotation == first, "a turn under a step is not written")
	var writes: int = 0
	var last: Vector3 = slow.rotation
	for step: int in 600:
		ambience.advance(1.0 / 60.0)
		if slow.rotation != last:
			writes += 1
			last = slow.rotation
		var t: float = ambience.clock * 1.1
		var due := Vector3(sin(t) * 0.04, 0.0, sin(t * 0.73 + 1.3) * 0.04 * 0.7)
		if not _close(slow.rotation, due, Ambience.SWAY_STEP):
			_check(false, "never more than a step behind the clock: %s, %s" % [slow.rotation, due])
			break
	_check(writes > 10 and writes < 300, "a slow sway is written now and then, not every frame: %d of 600" % writes)
	(stage["viewport"] as Node).free()


func _test_leaf_fans_sway_smoothly(tree: SceneTree) -> void:
	var stage: Dictionary = _stage(tree)
	var air: VoxelAmbience = stage["ambience"]
	air.camera = stage["camera"]
	var fan := MultiMeshInstance3D.new()
	air.add_child(fan)
	VoxelCrown.leaves(fan, VoxelCrown.CUBE, true)
	air.sway(fan, 0.0, 0.032)
	air.clock = 600.0
	for wind: float in [0.0, 1.0]:
		air.wind_blow = wind
		air.advance(0.0)
		var peak := 0.0
		var jump := 0.0
		for frame: int in 600:
			var before := fan.rotation
			air.advance(1.0 / 60.0)
			peak = maxf(peak, absf(fan.rotation.x))
			jump = maxf(jump, before.distance_to(fan.rotation))
		if wind == 0.0:
			_check(peak > 0.01 and peak < 0.025, "a fan stirs gently in a calm (%.4f)" % peak)
		else:
			_check(peak > 0.03 and peak < 0.055, "a fan leans further in a gale (%.4f)" % peak)
		_check(jump < 0.002, "a broad fan never jumps a hanging sign's full step (%.5f)" % jump)
	(stage["viewport"] as Node).free()


func _test_veil_wind() -> void:
	var air := VoxelAmbience.new()
	air.configure({"veils": [{"rect": [0, 0, 96, 64], "height": 0.5, "color": "fcecb8",
		"night": "456080", "opacity": 0.3, "speed": 1.0, "dry": true}]})
	var sheet := air._veils[0]
	air.wind_heading = Vector2.RIGHT
	air.advance(1.0)
	var start: Vector2 = sheet.get_shader_parameter("travel")
	air.wind_heading = Vector2.DOWN
	air.advance(0.5, 0.25, 0.7)
	var end: Vector2 = sheet.get_shader_parameter("travel")
	var weather: Vector4 = sheet.get_shader_parameter("air")
	_check(start.x > 0.0 and end.x == start.x and end.y > start.y, "a wind turn adds to the dust's travel without resetting its previous drift")
	_check(is_equal_approx(weather.y, 0.25) and is_equal_approx(weather.z, 0.7), "the shade tracks dawn and rain")
	air.free()


## One close-up batch can change with dusk. The headless renderer does not
## retain instance transforms, so sample the same poses sent to the renderer.
func _test_scenic_drift() -> void:
	var drift := ScenicDrift.new()
	for kind: String in ["petals", "leaves", "fireflies", "motes"]:
		drift.setup(kind)
		var batch := drift.multimesh
		var material := drift.material_override as StandardMaterial3D
		_check(not drift.visible and batch.instance_count > 0 and batch.instance_count <= 16 and drift.get_child_count() == 0, "%s: one small batch" % kind)
		drift.advance(0.25, 0.35)
		_check(drift.visible and is_equal_approx(material.albedo_color.a, 0.35), "%s: follows the camera in" % kind)
		var clear := true
		for frame: int in 120:
			for i: int in batch.instance_count:
				var at := drift._pose(i, frame*0.19).origin
				clear = clear and batch.custom_aabb.has_point(at) and Vector2(at.x, at.z).length() > 0.9
		_check(clear, "%s: inside the batch bounds, clear of the seated figure" % kind)
		var first := drift._pose(1, 0.0)
		var next := drift._pose(1, 0.7)
		if kind == "fireflies":
			_check(first.origin != next.origin and first.basis.get_scale() != next.basis.get_scale(), "fireflies wander and pulse")
		elif kind == "motes":
			_check(first.origin.y < next.origin.y, "motes rise")
		else:
			_check(first.origin.y > next.origin.y and first.basis.orthonormalized() != next.basis.orthonormalized(), "%s tumble down" % kind)
		drift.advance(0.25, 0.0)
		_check(not drift.visible, "%s: hidden after the fade" % kind)
	drift.free()


## However long they drift, a swarm's things stay inside its MultiMesh's own box, which is set.
func _test_swarms_keep_in_their_box() -> void:
	var ambience: VoxelAmbience = Ambience.new()
	ambience.configure({
		"dust": [{"rect": [0, 0, 320, 160], "count": 20, "wind": [1.0, -0.4], "height": [0.2, 1.8]},
			{"rect": [100, 100, 200, 200], "count": 8, "flit": 1.0, "height": [2.0, 2.5]}],
		"fall": [{"rect": [0, 0, 256, 256], "count": 20, "height": 5.0}, {"rect": [0, 0, 64, 64], "count": 6, "height": 3.0, "up": true, "glow": true}],
		"fireflies": [{"rect": [0, 0, 320, 320], "count": 12, "height": 1.0}],
	})
	ambience.night = 1.0
	var swarms: Array[MultiMesh] = []
	for holder: Node in ambience.get_children():
		if holder is MultiMeshInstance3D:
			swarms.append((holder as MultiMeshInstance3D).multimesh)
	_check(swarms.size() == 5, "five swarms: %d" % swarms.size())
	var unbounded: Array[MultiMesh] = swarms.filter(func(multi: MultiMesh) -> bool: return not multi.custom_aabb.has_volume())
	_check(unbounded.is_empty(), "every swarm has its own box")
	# The headless renderer keeps no instance transforms: the places are asked for as advance() sets them.
	var strays: Array[String] = []
	for step: int in 400:
		ambience.advance(0.137)
		var places: Array[Array] = []
		for mote: Dictionary in ambience._motes:
			places.append([mote["multi"], ambience._mote_place(mote)])
		for needle: Dictionary in ambience._falling:
			places.append([needle["multi"], ambience._needle_pose(needle).origin])
		for fly: Dictionary in ambience._fireflies:
			places.append([fly["multi"], ambience._fly_pose(fly).origin])
		for place: Array in places:
			var box: AABB = (place[0] as MultiMesh).custom_aabb
			if not box.grow(0.001).has_point(place[1]):
				strays.append("%s at %s" % [box, place[1]])
		if not strays.is_empty():
			break
	_check(strays.is_empty(), "every thing stays in its swarm's box: %s" % [strays.slice(0, 3)])
	ambience.free()


func _test_swarm_out_of_sight_is_left(tree: SceneTree) -> void:
	var stage: Dictionary = _stage(tree)
	var ambience: VoxelAmbience = stage["ambience"]
	ambience.configure({"fall": [{"rect": [9600, 0, 9700, 100], "count": 4, "height": 5.0}, {"rect": [-64, -64, 64, 64], "count": 4, "height": 5.0}]})
	ambience.camera = stage["camera"]
	ambience.advance(0.1)
	_check(not ambience._rect_in_sight(ambience._falling[0]), "a swarm out of sight is left")
	_check(ambience._rect_in_sight(ambience._falling[4]), "a swarm in sight is moved")
	(stage["viewport"] as Node).free()


## While lamps cast shadows a fluttering cloth casts none and a still copy at its rest hang casts
## it (shadow only); without lamp shadows the cloth casts its own again and the copy is hidden.
func _test_flag_shadow_still_under_lamps(tree: SceneTree) -> void:
	var stage: Dictionary = _stage(tree)
	var ambience: VoxelAmbience = stage["ambience"]
	ambience.camera = stage["camera"]
	var pole := Node3D.new()
	pole.position = Vector3(1.0, 0.0, 0.0)
	ambience.add_child(pole)
	var cloth := Node3D.new()
	cloth.position = Vector3(0.1, 5.0, 0.0)
	pole.add_child(cloth)
	var shapes = preload("res://presentation/voxel/props/voxel_shapes.gd").new()
	shapes.box(cloth, Vector3(0.5, 0.0, 0.0), Vector3(1.0, 2.0, 0.04), "b8432f")
	shapes.flush()
	var part := cloth.get_child(0) as GeometryInstance3D
	ambience.flutter(cloth, 0.0)
	ambience.advance(0.1)
	_check(part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON and pole.get_child_count() == 1, "by day the cloth casts its own shadow, no copy")
	ambience.lamp_shadows = true
	ambience.advance(0.1)
	var twin: Node3D = pole.get_child(1) as Node3D if pole.get_child_count() == 2 else null
	_check(twin != null and twin.visible and part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "under lamp shadows the cloth casts none, a still copy does")
	if twin != null:
		var copy := twin.get_child(0) as GeometryInstance3D
		_check(twin.get_child_count() == 1 and copy.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and twin.rotation.is_equal_approx(Ambience.FLAG_REST)
			and twin.position.is_equal_approx(cloth.position) and copy.transform.is_equal_approx(part.transform), "the copy hangs where the cloth rests, shadow only")
		var still: Transform3D = twin.transform
		ambience.advance(0.3)
		_check(twin.transform == still and cloth.rotation != Ambience.FLAG_REST, "the cloth flutters, its copy stays")
	ambience.lamp_shadows = false
	ambience.advance(0.1)
	_check(part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON and twin != null and not twin.visible, "lamp shadows gone: the cloth casts again, the copy hidden")
	(stage["viewport"] as Node).free()


func _test_flag_on_occluder(tree: SceneTree) -> void:
	var stage: Dictionary = _stage(tree)
	var air: VoxelAmbience = stage["ambience"]
	var pole := Node3D.new()
	air.add_child(pole)
	var cloth := Node3D.new()
	pole.add_child(cloth)
	var shapes := preload("res://presentation/voxel/props/voxel_shapes.gd").new()
	shapes.box(cloth, Vector3.ZERO, Vector3(1.0, 0.5, 0.04), "b8432f")
	shapes.flush()
	air.flutter(cloth, 0.0)
	VoxelOcclusion.new().register(pole)
	var face := cloth.get_child(0) as GeometryInstance3D
	var caster := cloth.get_child(1) as GeometryInstance3D
	for lamps: bool in [true, false, true]:
		air.lamp_shadows = lamps
		air.advance(0.1)
		_check(face.visible and caster.visible != lamps and caster.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,
			"the moving shadow never becomes a second solid flag over the cutaway")
	(stage["viewport"] as Node).free()


func _test_rainbow(tree: SceneTree) -> void:
	var stage := _stage(tree)
	var air: VoxelAmbience = stage["ambience"]
	air.configure({"rainbow": [{"at": [0, 0], "spray": 5}]})
	var arch: MultiMeshInstance3D = air._sunbeams[0]["node"]
	var haze: StandardMaterial3D = air._sunbeams[0]["material"]
	air.advance(0.1)
	var clear := haze.albedo_color.a
	air.advance(1.2)
	_check(arch.visible and clear > 0.0 and not is_equal_approx(clear, haze.albedo_color.a), "sunlight on the mist varies")
	air.advance(0.1, 0.0, 1.0)
	_check(is_zero_approx(haze.albedo_color.a), "the arch fades in heavy rain")
	air.night = 1.0
	air.advance(0.1)
	_check(not arch.visible, "no rainbow at night")
	(stage["viewport"] as SubViewport).free()


func _close(a: Vector3, b: Vector3, within: float) -> bool:
	return absf(a.x - b.x) <= within + 0.00001 and absf(a.y - b.y) <= within + 0.00001 and absf(a.z - b.z) <= within + 0.00001


func _check(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append(message)
