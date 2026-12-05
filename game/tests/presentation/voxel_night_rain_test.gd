extends RefCounted

## 夜色与雨后 (试样, VoxelNightRain; owner 待挑): off, the game is today's — no wet ground, the
## region's own night. On: the region's trial light (night_trial.json) over its own (a night of its own
## under cloud, brighter windows and lamps, a halo by night alone); paved ground gets wet with
## the rain and dries after it, earth and grass do not shine; every lamp and lit window leaves
## a streak toward the eye, laid again when the camera changes sides.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Preview = preload("res://tests/dev/voxel_preview.gd")

var assertions: int = 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	var held: String = VoxelNightRain.variant
	_check(held == "", "off in the game: nothing sets the trial look but a kit or the preview")
	_check_switch()
	_check_light(tree)
	_check_wet(tree)
	VoxelNightRain.variant = held
	return {"assertions": assertions, "failures": failures}


func _check_switch() -> void:
	VoxelNightRain.variant = ""
	_check(not VoxelNightRain.palette() and not VoxelNightRain.wet() and not VoxelNightRain.streaks(), "off: no palette, no wet ground, no streaks")
	VoxelNightRain.variant = "palette"
	_check(VoxelNightRain.palette() and not VoxelNightRain.wet(), "palette: the night alone")
	VoxelNightRain.variant = "wet"
	_check(VoxelNightRain.palette() and VoxelNightRain.wet() and not VoxelNightRain.streaks(), "wet: the night and the wet ground")
	VoxelNightRain.variant = "streaks"
	_check(VoxelNightRain.wet() and VoxelNightRain.streaks(), "streaks: all three")
	var named: int = 0
	for variant: String in VoxelNightRain.VARIANTS:
		named += 1 if Preview.NIGHT_TRIAL_NAMES.has(variant) else 0
	_check(named == VoxelNightRain.VARIANTS.size(), "every look has its name in the preview's list")
	VoxelNightRain.variant = ""


## The trial light: 雪亭镇's over its outdoor light.
func _check_light(tree: SceneTree) -> void:
	var trial: Dictionary = VoxelNightRain.light(&"snow", false)
	_check(not trial.is_empty() and VoxelNightRain.light(&"snow", true).is_empty() and VoxelNightRain.light(&"canyon", false).is_empty(), "雪亭镇 has a trial night out of doors; its rooms and the other regions keep theirs")
	var own: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/snow/voxel/light.json"))["outdoor"]
	var merged: Dictionary = VoxelLighting.merge_profile(own, trial)
	_check(merged["sky"]["day"] == own["sky"]["day"] and merged["sky"]["dusk"] == own["sky"]["dusk"] and merged["sky"]["night"] == trial["sky"]["night"], "it changes the night's frames and leaves the day's and the dusk's")
	var night: Color = Color(String(trial["sky"]["night"]))
	_check(night.r > night.g and night.b > night.r, "a purple-blue night: more red than green, more blue than red")
	var world := Node3D.new()
	tree.root.add_child(world)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 2, 0)
	lamp.light_energy = 0.5
	lamp.set_meta("night_energy", 2.0)
	world.add_child(lamp)
	var pane := MeshInstance3D.new()
	pane.mesh = BoxMesh.new()
	var glass := StandardMaterial3D.new()
	glass.emission_enabled = true
	glass.set_meta("night_only", true)
	pane.material_override = glass
	world.add_child(pane)
	var lighting := VoxelLighting.new()
	lighting.build(world, VoxelOcclusion.new(), false, merged)
	lighting.set_frame("day", true)
	lighting.advance(0.1, Vector3.ZERO)
	_check(not lighting.environment.glow_enabled and is_equal_approx(lamp.light_energy, 0.5) and is_zero_approx(glass.emission_energy_multiplier), "by day nothing of it shows: no halo, the lamp's own day light, dark windows")
	lighting.set_frame("night", true)
	lighting.advance(0.1, Vector3.ZERO)
	_check(lighting.environment.glow_enabled and is_equal_approx(lamp.light_energy, 2.0 * float(trial["lamp_glow"])) and is_equal_approx(glass.emission_energy_multiplier, 0.9 * float(trial["window_glow"])), "by night the halo is on, the lamps and windows brighter by the data's share")
	var clear_sky: Color = lighting.environment.background_color
	lighting.set_cloud_level(4, true)
	var rain_sky: Color = lighting.environment.background_color
	_check(rain_sky.b > rain_sky.g * 1.3 and rain_sky.r > rain_sky.g and rain_sky.get_luminance() > 0.01, "under full cloud the night keeps a purple of its own: %s (clear %s)" % [rain_sky.to_html(false), clear_sky.to_html(false)])
	# Without the trial the same sky goes to the day's cloud darkened, as before.
	var plain := VoxelLighting.new()
	var other := Node3D.new()
	tree.root.add_child(other)
	plain.build(other, VoxelOcclusion.new(), false, own)
	plain.set_frame("night", true)
	plain.set_cloud_level(4, true)
	var expected: Color = Color(String(own["sky"]["night"])).lerp(Color(String(own["overcast"]["sky"])) * 0.14, 0.85)
	_check(plain.environment.background_color.is_equal_approx(expected) and not plain.environment.glow_enabled, "the region's own night under cloud is what it was")
	world.queue_free()
	other.queue_free()


func _check_wet(tree: SceneTree) -> void:
	var look: Dictionary = VoxelWeather.part("wet")
	var wet := VoxelWetGround.new()
	_check(is_equal_approx(wet.paved_share("town_ground", "slabs"), 1.0) and is_zero_approx(wet.paved_share("grass", "")) and wet.paved_share("street", "scree") < 0.5 and wet.paved_share("path", "") < 0.5, "paving takes the gloss, grass none, loose scree and a dirt path little")
	# A map of four cells: two paved, one grass, one scree street.
	var cells: Dictionary[Vector2i, String] = {Vector2i(8, 8): "town_ground", Vector2i(24, 8): "street", Vector2i(8, 24): "grass", Vector2i(24, 24): "street"}
	wet.lay(cells, func(cell: Vector2i, _kind: String) -> Dictionary: return {"style": "scree"} if cell == Vector2i(24, 24) else {})
	var mask: Image = (wet.material.get_shader_parameter("paved") as Texture2D).get_image()
	_check(mask.get_size() == Vector2i(2, 2) and is_equal_approx(mask.get_pixel(0, 0).r, 1.0) and is_equal_approx(mask.get_pixel(1, 0).r, 1.0) and is_zero_approx(mask.get_pixel(0, 1).r) and mask.get_pixel(1, 1).r < 0.5 and mask.get_pixel(1, 1).r > 0.0, "the paved map: a texel a cell")
	var rect: Vector4 = wet.material.get_shader_parameter("paved_rect")
	_check(rect.is_equal_approx(Vector4(0.0, 0.0, 1.0, 1.0)), "placed on the map: its corner and one over its size (%s)" % str(rect))
	# The ground under the pooled colours wears the wet material; a prop's keep the plain one.
	var shapes := Shapes.new()
	shapes.ground_material = wet.material
	var ground := Node3D.new()
	ground.set_meta("flat", true)
	var prop := Node3D.new()
	tree.root.add_child(ground)
	tree.root.add_child(prop)
	for hex: String in ["98978a", "a4a090"]:
		shapes.box(ground, Vector3.ZERO, Vector3.ONE, hex)
		shapes.box(prop, Vector3.ZERO, Vector3.ONE, hex)
	shapes.pool_plain_colours()
	shapes.flush()
	var ground_batch := ground.get_child(0) as MultiMeshInstance3D
	var prop_batch := prop.get_child(0) as MultiMeshInstance3D
	_check(ground_batch.material_override == wet.material and prop_batch.material_override is StandardMaterial3D, "the ground's pooled boxes wear the wet material, a prop's the plain one")
	# Wet with the rain, dry after it.
	var lighting := VoxelLighting.new()
	var soak: float = float(look["soak_seconds"])
	var dry: float = float(look["dry_seconds"])
	wet.advance(soak * 0.5, 1.0, null, lighting)
	_check(is_equal_approx(wet.amount, 0.5) and is_equal_approx(float(wet.material.get_shader_parameter("wet")), 0.5), "half soaked after half the soaking time")
	wet.advance(soak, 1.0, null, lighting)
	_check(is_equal_approx(wet.amount, 1.0), "soaked, and no more")
	wet.advance(dry * 0.25, 0.0, null, lighting)
	_check(is_equal_approx(wet.amount, 0.75) and dry > soak, "the rain over, it dries more slowly than it got wet")
	wet.advance(INF, 1.0, null, lighting)
	_check(is_equal_approx(wet.amount, 1.0), "a map shown afresh in the rain is wet at once")
	wet.advance(INF, 0.0, null, lighting)
	_check(is_zero_approx(wet.amount), "and dry at once under a sky without rain")
	# The streaks: one piece per lamp and lit pane, toward the eye, laid again for the other side.
	var world := Node3D.new()
	tree.root.add_child(world)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(3, 2, 5)
	lamp.set_meta("day_energy", 1.0)
	lamp.set_meta("night_energy", 2.0)
	world.add_child(lamp)
	var panes := Shapes.new()
	panes.window(world, Vector3(-4, 1.5, 0), Vector3(0.6, 0.8, 0.1))
	panes.flush()
	var lamps: Array[Light3D] = [lamp]
	wet.gather(world, lamps, null)
	_check(wet.lights.is_empty() and wet.streaks == null, "without the third look no streak is laid")
	wet.mirror = true
	wet.gather(world, lamps, null)
	_check(wet.lights.size() == 2 and wet.streaks != null and wet.streaks.multimesh.instance_count == 2 and not wet.streaks.visible, "a piece for the lamp and one for the pane, unseen while dry")
	_check(is_equal_approx(float(wet.lights[0]["night"]), 2.0 * float(look["lamp"])) and is_zero_approx(float(wet.lights[1]["day"])) and float(wet.lights[1]["night"]) > 0.0, "a lamp's by its light, a window's by night alone")
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.position = Vector3(21.213203, 26, 21.213203)
	camera.look_at(Vector3.ZERO, Vector3.UP)
	wet.advance(INF, 1.0, camera, lighting)
	var first: Vector3 = wet.laid[0].origin
	var eye := Vector2(camera.global_basis.z.x, camera.global_basis.z.z).normalized()
	var offset := Vector2(first.x - 3.0, first.z - 5.0)
	_check(wet.streaks.visible and offset.length() > 1.0 and offset.normalized().dot(eye) > 0.999 and first.y > 0.0 and first.y < 0.3, "wet: the lamp's image lies on the ground toward the eye (%s)" % str(offset))
	camera.position = Vector3(-21.213203, 26, 21.213203)
	camera.look_at(Vector3.ZERO, Vector3.UP)
	wet.advance(0.1, 1.0, camera, lighting)
	var turned: Vector3 = wet.laid[0].origin
	_check(turned.x < 3.0 and first.x > 3.0, "from the other side it lies the other way")
	for node: Node in [world, ground, prop]:
		node.queue_free()


func _check(condition: bool, text: String) -> void:
	assertions += 1
	if not condition:
		failures.append(text)
