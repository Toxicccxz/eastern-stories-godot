extends RefCounted

## DECISIONS「夜色与雨后」: 雪亭镇's night is a smoky purple-blue with brighter windows and lamps
## and a halo by night alone (not where 画质 goes without); under cloud a night keeps a colour
## (the region's `overcast.night`, else its own clear night), it does not go grey-black; out of
## doors paved ground gets wet with the rain and dries after it, earth and grass do not shine;
## every lamp and lit window leaves a streak toward the eye, laid again when the camera changes
## sides, and none where 画质 goes without.
## Every region has a night of its own colour (not 雪亭镇's purple on all of them), none a grey-black;
## 阴间 keeps its one constant light.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")

var assertions: int = 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	_check_light(tree)
	_check_regions()
	_check_wet(tree)
	_check_road_shelter()
	_check_waterside()
	_check_court("imperial/imperial_guard_camp", &"imperial.guard_yard", &"imperial.duty_room")
	_check_court("imperial/imperial_cold_palace", &"imperial.cold_yard", &"imperial.cold_room")
	_check_court("village/farmhouse_house", &"village.fmhousback", &"village.farmhouse1")
	_check_shelters("latemoon/latemoon_garden", 1)
	_check_shelters("imperial/imperial_guard_camp", 2)
	_check_shelters("choyin/choyin_yamen", 2)
	_check_shelters("chuenyu/castle", 2)
	_check_shelters("goathill/goathill_mountain", 1)
	_check_shelters("choyin/huxin", 1)
	_check_village_paths()
	return {"assertions": assertions, "failures": failures}


func _check_court(scene: String, yard: StringName, room: StringName) -> void:
	var map := (load("res://scenes/world/%s.tscn" % scene) as PackedScene).instantiate() as WorldMapController
	var view := map.get_node("MapView") as WorldVoxelView
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(view.layout_path))
	var rain := VoxelWeather.new()
	rain.open_air = VoxelWeather.courts(map, config["finish"])
	var outside := VoxelMapGeometry.point(map.physical_zone(yard).global_rect().get_center())
	var inside := VoxelMapGeometry.point(map.physical_zone(room).global_rect().get_center())
	_check(not rain._sheltered(outside) and rain._sheltered(inside), "%s takes rain but %s stays dry" % [yard, room])
	rain.free()
	map.free()


func _check_shelters(scene: String, expected: int) -> void:
	var map := (load("res://scenes/world/%s.tscn" % scene) as PackedScene).instantiate() as WorldMapController
	var view := map.get_node("MapView") as WorldVoxelView
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(view.layout_path))
	var boxes := VoxelWeather.roof_boxes(config.get("props", []), config["finish"].get("shelters", []), map.get_node_or_null("Furnishings"))
	_check(boxes.size() == expected, "%s shelters the ground under every intact pavilion or shed" % scene)
	map.free()


func _check_village_paths() -> void:
	for path: String in ["green/voxel/village", "village/voxel/main"]:
		var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % path))
		var wet := VoxelWetGround.new()
		wet.paving_only = config["finish"].get("paving_only", false)
		var cells: Dictionary[Vector2i, String] = {Vector2i(8, 8): "street", Vector2i(24, 8): "path"}
		wet.lay(cells, func(_at: Vector2i, kind: String) -> Dictionary: return config["ground"][kind])
		var mask := (wet.material.get_shader_parameter("paved") as Texture2D).get_image()
		_check(mask.get_pixel(0, 0).r > 0.99 and mask.get_pixel(1, 0).r < 0.01,
			"%s: stone reflects a lamp, packed earth and loose gravel only darken" % path)


func _check_waterside() -> void:
	var furniture := Node2D.new()
	var shed := Node2D.new()
	furniture.add_child(shed)
	shed.position = Vector2(320, 160)
	shed.set_meta("footprint", Vector2(96, 64))
	shed.set_meta("look", {"kind": "lean_to", "height": 3.2})
	var boat := {"kind": "ferry", "at": [64, 96], "size": [320, 96], "bent_bamboo": true}
	var roofs := VoxelWeather.roof_boxes([boat], ["ferry", "lean_to"], furniture)
	_check(roofs.size() == 2 and roofs[0].has_point(Vector3(2, 1, 3)) and not roofs[0].has_point(Vector3(5, 0, 3)),
		"the canopy protects the middle of the boat and leaves the bow in the rain")
	_check(roofs.size() == 2 and roofs[1].has_point(Vector3(11.6, 2, 5)) and not roofs[1].has_point(Vector3(11.7, 0, 5)),
		"the shed shelters its furnishing footprint plus its straw eaves")
	furniture.free()
	var canopy := {"kind": "pavilion", "at": [32, 32], "size": [112, 80], "swept": true}
	var cover := VoxelWeather.roof_boxes([canopy], ["pavilion"])
	_check(is_equal_approx(cover[0].size.x, 3.84) and is_equal_approx(cover[0].size.z, 3.84),
		"the swept canopy is square even when the base is narrower")
	var bank := VoxelGround.new()
	bank.shapes = Shapes.new()
	bank.parent = Node3D.new()
	bank.rng = RandomNumberGenerator.new()
	bank.rng.seed = 32
	bank.bank_shine = 0.23
	var seam := {"wet": true, "wet_chance": 1.0, "sheen": "5a6a6e", "gravel": 0, "stones": 0}
	bank.scree(Vector2i.ZERO, Vector3.ZERO, ["766451"], 0.0, seam, {})
	var damp := bank.shapes.material("5a6a6e:gloss")
	_check(damp.roughness > 0.5 and damp.metallic < 0.1 and damp.albedo_color.is_equal_approx(Color("5a6a6e")),
		"wet seams in the shingle keep their tint without a mirror finish")
	bank.parent.free()


func _check_road_shelter() -> void:
	var gallery := {"kind": "pavilion_roof", "at": [32, 32], "size": [32, 48], "elevation": 3.0, "overhang": 0.42}
	var eaves := VoxelWeather.roof_boxes([gallery], ["pavilion_roof"])
	_check(eaves[0].has_point(Vector3(1.70, 1, 1)) and not eaves[0].has_point(Vector3(1.72, 1, 1)),
		"the total overhang is split between both sides of the roof")
	var roof := {"kind": "cloth_roof", "at": [8, 8], "size": [12, 12], "elevation": 2.3}
	var roofs := VoxelWeather.roof_boxes([roof], ["cloth_roof"])
	var rain := VoxelWeather.new()
	rain.configure("rain", false, roofs)
	var wet := VoxelWetGround.new()
	wet.paving_only = true
	var cells: Dictionary[Vector2i, String] = {Vector2i(8, 8): "street", Vector2i(24, 8): "street", Vector2i(40, 8): "path"}
	wet.lay(cells, Callable(), [], roofs)
	var mask := (wet.material.get_shader_parameter("paved") as Texture2D).get_image()
	var stone := mask.get_pixel(0, 0)
	_check(stone.r > 0.99 and stone.g < 0.01 and rain._sheltered(Vector3(0.25, 1, 0.25)),
		"the cloth shelters the same stone from drops, pools and lamp streaks")
	_check(mask.get_pixel(1, 0).g > 0.99 and not rain._sheltered(Vector3(0.75, 1, 0.25)),
		"exposed stone beside it takes rain")
	var soil := mask.get_pixel(2, 0)
	_check(soil.r < 0.01 and soil.g > 0.99, "the open path darkens without holding a mirror")
	rain.free()


## 雪亭镇's light out of doors (data/snow/voxel/light.json).
func _check_light(tree: SceneTree) -> void:
	var own: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/snow/voxel/light.json"))["outdoor"]
	var night: Color = Color(String(own["sky"]["night"]))
	var small_hours: Color = Color(String(own["sky"]["midnight"]))
	_check(night.r > night.g and night.b > night.r and small_hours.r > small_hours.g and small_hours.get_luminance() < night.get_luminance(), "a purple-blue night: more red than green, more blue than red; the small hours deeper")
	_check(float(own["window_glow"]) > 1.0 and float(own["lamp_glow"]) > 1.0 and own["bloom"] is Dictionary and own["overcast"]["night"] is Dictionary, "its windows and lamps brighter by night, a halo, a cloudy night of its own")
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
	lighting.build(world, VoxelOcclusion.new(), false, own)
	lighting.set_frame("day", true)
	lighting.advance(0.1, Vector3.ZERO)
	_check(not lighting.environment.glow_enabled and is_equal_approx(lamp.light_energy, 0.5) and is_zero_approx(glass.emission_energy_multiplier), "by day nothing of it shows: no halo, the lamp's own day light, dark windows")
	lighting.set_frame("night", true)
	lighting.advance(0.1, Vector3.ZERO)
	_check(lighting.environment.glow_enabled and is_equal_approx(lamp.light_energy, 2.0 * float(own["lamp_glow"])) and is_equal_approx(glass.emission_energy_multiplier, 0.9 * float(own["window_glow"])), "by night the halo is on, the lamps and windows brighter by the data's share")
	lighting.halo = false
	lighting.advance(0.1, Vector3.ZERO)
	_check(not lighting.environment.glow_enabled and is_equal_approx(glass.emission_energy_multiplier, 0.9 * float(own["window_glow"])), "画质 without the halo: none, the windows as bright")
	lighting.halo = true
	var clear_sky: Color = lighting.environment.background_color
	lighting.set_cloud_level(4, true)
	var rain_sky: Color = lighting.environment.background_color
	_check(rain_sky.is_equal_approx(clear_sky.lerp(Color(String(own["overcast"]["night"]["sky"])), 0.85)) and rain_sky.b > rain_sky.g * 1.3 and rain_sky.r > rain_sky.g, "under full cloud the night goes to its own purple: %s (clear %s)" % [rain_sky.to_html(false), clear_sky.to_html(false)])
	# A region that names no cloudy night: its clear night's colour stays, the moon's light goes.
	var plain := VoxelLighting.new()
	var other := Node3D.new()
	tree.root.add_child(other)
	var simple: Dictionary = {"sky": {"day": "80c0a0", "night": "102030"}, "ambient": {"day": "b0c0c0", "night": "6070a0"}, "sun_energy": {"day": 1.0, "night": 0.3}, "overcast": {"sky": "8090a0", "ambient": "90a0a8", "sun": "e0e0e0"}}
	plain.build(other, VoxelOcclusion.new(), false, simple)
	plain.set_frame("night", true)
	var clear_ambient: Color = plain.environment.ambient_light_color
	plain.set_cloud_level(4, true)
	_check(plain.environment.background_color.is_equal_approx(Color("102030")) and plain.environment.ambient_light_color.is_equal_approx(clear_ambient) and is_equal_approx(plain.sun.light_energy, 0.3 * 0.4) and not plain.environment.glow_enabled, "a cloudy night without a colour of its own keeps the clear night's, the moon at two fifths, no halo: %s" % plain.environment.background_color.to_html(false))
	plain.set_frame("day", true)
	_check(plain.environment.background_color.is_equal_approx(Color("80c0a0").lerp(Color("8090a0"), 0.85)), "and by day it greys to the region's overcast as before")
	world.queue_free()
	other.queue_free()


## Every region's night (data/<region>/voxel/light.json): a colour of its own, the small hours deeper,
## the windows and lamps brighter with a halo; between them the regions run from green to purple.
## Walled courts and rooms read `indoor`: the street's night sky round them, deeper (a room sits in
## a flat backdrop), the room's light tinted with it more softly (lamps own a room); a court that
## writes a night sky of its own writes that one.
func _check_regions() -> void:
	var hues: Dictionary = {}
	var seen: int = 0
	for region: String in DirAccess.get_directories_at("res://data"):
		var path: String = "res://data/%s/voxel/light.json" % region
		if region == "death" or not FileAccess.file_exists(path):
			continue
		seen += 1
		var light: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		for section: String in ["outdoor", "indoor"]:
			var own: Dictionary = light[section]
			var night: Color = Color(String(own["sky"]["night"]))
			var small_hours: Color = Color(String(own["sky"]["midnight"]))
			var ambient: Color = Color(String(own["ambient"]["night"]))
			_check(night.s >= 0.4 and night.v >= (0.1 if section == "indoor" else 0.12) and night.v <= 0.4 and ambient.s >= (0.2 if section == "indoor" else 0.25), "%s %s: a night with a colour, neither grey-black nor day-bright (sky %s, ambient %s)" % [region, section, night.to_html(false), ambient.to_html(false)])
			_check(small_hours.get_luminance() < night.get_luminance() and small_hours.s >= 0.4, "%s %s: the small hours deeper, still coloured" % [region, section])
			_check(float(own.get("window_glow", 0.0)) > 1.0 and float(own.get("lamp_glow", 0.0)) > 1.0 and own.get("bloom") is Dictionary, "%s %s: windows and lamps brighter by night, a halo" % [region, section])
		var street: Color = Color(String(light["outdoor"]["sky"]["night"]))
		var roofed: String = String(light["indoor"]["sky"]["night"])
		_check(absf(Color(roofed).h - street.h) < 0.02 and Color(roofed).v < street.v, "%s: the street's night sky round its courts and rooms, deeper (%s, street %s)" % [region, roofed, street.to_html(false)])
		for file: String in DirAccess.get_files_at("res://data/%s/voxel" % region):
			var config: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s/voxel/%s" % [region, file])) if file.ends_with(".json") else null
			if not config is Dictionary or not bool((config as Dictionary).get("courtyard", false)):
				continue
			var own_light: Dictionary = (config as Dictionary).get("light", {})
			var skies: Array = [own_light.get("sky")]
			for area: Dictionary in own_light.get("areas", []):
				skies.append(area.get("sky"))
			for sky: Variant in skies:
				var written: String = String((sky as Array)[1]) if sky is Array else (String((sky as Dictionary).get("night", roofed)) if sky is Dictionary else roofed)
				_check(written == roofed, "%s/%s: a court's own night sky is its region's (%s, region %s)" % [region, file, written, roofed])
		hues[int(street.h * 18.0)] = true
	_check(seen >= 19, "every region but 阴间 is looked at: %d" % seen)
	_check(hues.size() >= 5 and hues.keys().min() <= 8 and hues.keys().max() >= 14, "the regions' nights differ, from green to purple: %d kinds of hue" % hues.size())
	var death: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/death/voxel/light.json"))["outdoor"]
	_check(not death.has("window_glow") and not death.has("bloom"), "阴间 keeps its one constant light")


func _check_wet(tree: SceneTree) -> void:
	var look: Dictionary = VoxelWeather.part("wet")
	_check(VoxelWetGround.new().material.shader == VoxelWetGround.GROUND, "ordinary paving keeps the plain pass")
	var wet := VoxelWetGround.new(0.82)
	_check(is_equal_approx(wet.paved_share("town_ground", "slabs"), 1.0) and is_zero_approx(wet.paved_share("grass", "")) and wet.paved_share("street", "scree") < 0.5 and wet.paved_share("path", "") < 0.5, "paving takes the gloss, grass none, loose scree and a dirt path little")
	# Stone, street, timber and scree. Only the first bridge has a stone deck.
	var cells: Dictionary[Vector2i, String] = {Vector2i(8, 8): "bridge", Vector2i(24, 8): "street", Vector2i(8, 24): "bridge", Vector2i(24, 24): "street"}
	wet.lay(cells, func(cell: Vector2i, kind: String) -> Dictionary:
		if kind == "bridge":
			return {"style": "slabs"} if cell.y == 8 else {"style": "slabs", "timber": ["84623c"]}
		return {"style": "scree"} if cell.y == 24 else {})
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
	var fill := OmniLight3D.new()
	fill.set_meta("wet_streak", false)
	world.add_child(fill)
	var lamps: Array[Light3D] = [lamp, fill]
	wet.reflect_street(world, Rect2(0, 0, 64, 64))
	_check(wet.material.get_shader_parameter("wet_shine") == 1.0 and (wet.pools.material_override as ShaderMaterial).get_shader_parameter("wet_shine") == 1.0
		and is_equal_approx(float(wet.streak_material.get_shader_parameter("streak")), float(look["streak"])),
		"without a local finish the flags, puddles and lamp streaks keep their original strength")
	var quiet := VoxelWetGround.new(0.82, 0.4)
	quiet.lay(cells, Callable())
	quiet.reflect_street(world, Rect2(0, 0, 64, 64))
	var film_finish := quiet.pools.material_override as ShaderMaterial
	_check(is_equal_approx(float(quiet.material.get_shader_parameter("wet_shine")), 0.4)
		and is_equal_approx(float(film_finish.get_shader_parameter("wet_shine")), 0.4)
		and is_equal_approx(float(quiet.streak_material.get_shader_parameter("streak")), 0.4 * float(look["streak"])),
		"the same finish softens stone, reflected scenery and lamp streaks together")
	quiet.advance(INF, 1.0, null, lighting)
	quiet.advance(dry * 0.25, 0.0, null, lighting)
	_check(is_equal_approx(quiet.amount, 0.75), "softer reflections leave drying time alone")
	_check(wet.material.shader == VoxelWetGround.STONE and is_equal_approx(float(wet.material.get_shader_parameter("stone_wear")), 0.82), "optional polished flags")
	_check(wet.material.get_shader_parameter("stone_rect") == Vector4(1, 1, 1, 1), "wear and the pool share the same bounds in world units")
	_check(not wet.pools.visible and wet.pools.position == Vector3(1, VoxelWetGround.LIFT, 1), "no reflection in the dry street")
	wet.gather(world, lamps, null)
	_check(wet.lights.size() == 2 and wet.streaks != null and wet.streaks.multimesh.instance_count == 2 and not wet.streaks.visible, "a piece for the lamp and one for the pane, unseen while dry")
	_check(is_equal_approx(float(wet.lights[0]["night"]), 2.0 * float(look["lamp"])) and is_zero_approx(float(wet.lights[1]["day"])) and float(wet.lights[1]["night"]) > 0.0, "a lamp's by its light, a window's by night alone")
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.position = Vector3(21.213203, 26, 21.213203)
	camera.look_at(Vector3.ZERO, Vector3.UP)
	wet.advance(INF, 1.0, camera, lighting)
	_check(wet.pools.visible == (GraphicsQuality.level != GraphicsQuality.Value.LOW), "detailed wet reflections follow quality")
	_check((wet.pools.material_override as ShaderMaterial).get_shader_parameter("paved") == wet.material.get_shader_parameter("paved"), "the same pavement mask")
	var first: Vector3 = wet.laid[0].origin
	var eye := Vector2(camera.global_basis.z.x, camera.global_basis.z.z).normalized()
	var offset := Vector2(first.x - 3.0, first.z - 5.0)
	_check(wet.streaks.visible and offset.length() > 1.0 and offset.normalized().dot(eye) > 0.999 and first.y > 0.0 and first.y < 0.3, "wet: the lamp's image lies on the ground toward the eye (%s)" % str(offset))
	camera.position = Vector3(-21.213203, 26, 21.213203)
	camera.look_at(Vector3.ZERO, Vector3.UP)
	wet.advance(0.1, 1.0, camera, lighting)
	var turned: Vector3 = wet.laid[0].origin
	_check(turned.x < 3.0 and first.x > 3.0, "from the other side it lies the other way")
	if wet.pools.visible:
		var film := wet.pools.material_override as ShaderMaterial
		_check(is_equal_approx(float(film.get_shader_parameter("falling")), 1.0), "rain disturbs reflections")
		wet.advance(0.1, 0.0, camera, lighting)
		_check(wet.pools.visible and wet.amount > 0.9 and is_zero_approx(float(film.get_shader_parameter("falling"))), "calm puddles persist after the rain")
		wet.advance(INF, 1.0, camera, lighting)
	wet.mirror = false
	wet.advance(0.1, 1.0, camera, lighting)
	_check(not wet.pools.visible and not wet.streaks.visible and is_zero_approx(float(wet.material.get_shader_parameter("mirror"))) and is_equal_approx(wet.amount, 1.0), "画质 without the reflections: wet ground, no pools, no streaks")
	for node: Node in [world, ground, prop]:
		node.queue_free()


func _check(condition: bool, text: String) -> void:
	assertions += 1
	if not condition:
		failures.append(text)
