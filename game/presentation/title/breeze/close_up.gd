extends Node3D

## A close shot on an actual map. Only its visual geometry goes into the
## title's viewport. The source scene never enters the tree or starts play.
const Canopy := preload("res://presentation/voxel/voxel_canopy_light.gd")
const StreetLife := preload("res://presentation/voxel/voxel_street_life.gd")
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const FOCUS := preload("res://presentation/voxel/shaders/exploration_focus.gdshader")
const DEPTH := 39.0
const UNIT := VoxelMapGeometry.UNIT
var shot: TitleScreenDefinition.CloseUp
var geometry := VoxelMapGeometry.new()
var light := VoxelLighting.new()
var fair: StreetLife
var _canopy: Canopy
var _reflection: MeshInstance3D
var _spectators: Array[Person] = []
var _wind := VoxelWind.new()
var _leaves := VoxelOcclusion.new()
var _focus: Vector3
var _time := 0.0
var _quality := -1


func build(spec: TitleScreenDefinition.CloseUp) -> void:
	shot = spec
	_time = shot.pan_offset_seconds
	_focus = VoxelMapGeometry.point(shot.focus, shot.height / UNIT)
	var definition := GameContent.catalog().map(shot.map_id)
	var scene := load(definition.scene_path) as PackedScene
	var map := scene.instantiate() as WorldMapController
	var view := map.get_node("MapView") as WorldVoxelView
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(view.layout_path))
	layout["flora"] = VoxelMapGeometry.merge_flora(view._region_file("flora.json"), layout.get("flora", {}))
	var profile := VoxelLighting.merge_profile(view._region_light(layout.get("indoor", false)), layout.get("light", {}))
	profile.erase("carried")
	if shot.crop.has_area():
		_crop(map, layout, shot.crop)
	if not shot.isolate.is_empty():
		_isolate(layout)
	layout["outside"] = "mist"
	add_child(geometry)
	geometry.make(map, layout)
	if layout.has("street_life"):
		fair = StreetLife.new()
		add_child(fair)
		fair.build(layout["street_life"])
		fair.show()
		if not shot.audience.is_empty():
			_gather(definition.region_id)
	if not shot.cast_zone.is_empty():
		_locals(map, layout.get("actors", {}))
	map.free()
	_leaves.stir(geometry)
	light.build(self, _leaves, geometry.indoor, profile, layout.get("finish", {}))
	# The camera carries this environment on selection. A WorldEnvironment
	# left in the shared viewport would also affect the other landscapes.
	for child: Node in get_children():
		if child is WorldEnvironment:
			child.free()
	_apply_quality()
	light.set_frame(shot.frame, true)
	light.advance(1.0, _focus)
	if not shot.isolate.is_empty() and light.lamps.size() == 1 and not geometry.water.levels.is_empty():
		_lantern_reflection()
	_wind.indoor = geometry.indoor
	# There is no walker here. A camera at the shallows must not frighten the birds.
	geometry.ambience.night = light.amount
	geometry.ambience.advance(0.0)
	if layout.has("canopy_light"):
		_canopy = Canopy.new()
		_canopy.build(layout["canopy_light"])
		add_child(_canopy)
	_depth_of_field()


## Keep the map's water and moving mist. The distant shore and the flashes
## that mark a dive stay on the playable map, outside the portrait.
func _isolate(layout: Dictionary) -> void:
	var subjects: Array[Dictionary] = []
	for prop: Dictionary in layout.get("props", []):
		if prop["kind"] != shot.isolate:
			continue
		if shot.frame == "night" and prop.has("lantern"):
			prop["lantern"] = String(prop["lantern"]).get_slice(":", 0) + ":glow"
		subjects.append(prop)
	layout["props"] = subjects


func _lantern_reflection() -> void:
	_reflection = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 4.4
	_reflection.mesh = plane
	_reflection.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://presentation/voxel/shaders/lantern_reflection.gdshader")
	paint.render_priority = 1
	paint.set_shader_parameter("hue", light.lamps[0].light_color)
	_reflection.material_override = paint
	add_child(_reflection)


func _water_level(at: Vector3) -> float:
	var cell := Vector2i((Vector2(at.x, at.z) * UNIT / 16.0).floor()) * 16 + Vector2i(8, 8)
	return geometry.water.levels.get(cell, INF)


## Mirror the moving lamp about the lake and follow the orthographic
## sightline back up to the surface. Never cast the streak onto land.
func _reflect(camera: Camera3D) -> void:
	var lamp := light.lamps[0]
	var image := lamp.global_position
	var level := _water_level(image)
	var ray := camera.basis.z
	if ray.y <= 0.001 or image.y <= level:
		_reflection.hide()
		return
	var height := image.y - level
	image.y = level - height
	var hit := image + ray * (height / ray.y)
	_reflection.visible = _water_level(hit) == level
	if _reflection.visible:
		_reflection.global_position = hit + Vector3.UP * 0.022
		(_reflection.material_override as ShaderMaterial).set_shader_parameter("power", lamp.light_energy * 0.22)


func _apply_quality() -> void:
	_quality = GraphicsQuality.revision
	light.lamp_shadow_limit = GraphicsQuality.lamp_shadows()
	light.lamp_light_limit = GraphicsQuality.lamp_lights()
	light.halo = GraphicsQuality.night_halo()
	light.sun.directional_shadow_mode = GraphicsQuality.sun_shadow_mode()
	light.sun.directional_shadow_max_distance = GraphicsQuality.sun_shadow_distance()


func _depth_of_field() -> void:
	var lens := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(2.0, 2.0)
	lens.mesh = plane
	lens.extra_cull_margin = 160.0
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = FOCUS
	mat.render_priority = Material.RENDER_PRIORITY_MIN
	mat.set_shader_parameter("focus_depth", DEPTH)
	mat.set_shader_parameter("amount", 0.55)
	lens.material_override = mat
	add_child(lens)


## Trim a private instance to the patch in the shot before it grows its
## terrain. Keep the lantern strings, whose ends live on the actual posts.
static func _crop(map: WorldMapController, layout: Dictionary, rect: Rect2) -> void:
	for layer: TileMapLayer in map.find_children("*", "TileMapLayer", true, false):
		for cell: Vector2i in layer.get_used_cells():
			if not rect.has_point(layer.map_to_local(cell)):
				layer.erase_cell(cell)
	var furniture := map.get_node_or_null("Furnishings")
	if furniture != null:
		for item: Node2D in furniture.get_children():
			if not rect.has_point(item.position):
				item.free()
	var kept: Array[Dictionary] = []
	for prop: Dictionary in layout.get("props", []):
		var at: Array = prop.get("at", [0, 0])
		if prop.has("posts") or prop.get("kind") == "cloud_sea" or rect.has_point(Vector2(at[0], at[1])):
			kept.append(prop)
	layout["props"] = kept
	for key: String in ["buildings", "exit_trails", "critters"]:
		layout.erase(key)
	# The off-camera districts and portals must not expand the patch
	# back into the entire island (or add distant roads across the cut).
	for zone: WorldPhysicalZoneArea2D in map.physical_zones():
		zone.free()
	var finish: Dictionary = layout.get("finish", {})
	finish.erase("districts")
	finish.erase("local")
	var edge: Dictionary = layout.get("edge", {})
	edge.merge({"minimum_margin": 4, "maximum_margin": 12}, true)
	layout["edge"] = edge


func _locals(map: WorldMapController, looks: Dictionary) -> void:
	for spawn: NpcSpawnDefinition in GameContent.catalog().spawns_for_map(shot.map_id):
		if spawn.zone_id != shot.cast_zone or spawn.starts_absent:
			continue
		for point: StringName in spawn.spawn_point_ids():
			var marker := map.resolve_spawn_marker(point)
			var person := Person.new()
			var id := String(spawn.npc_definition_id)
			person.configure(PersonLooks.card(id).merged(looks.get(id, {}), true))
			person.position = VoxelMapGeometry.point(marker.position, 0.04)
			person.rotation.y = 0.22 if marker.position.y < shot.focus.y + UNIT else PI - 0.24
			add_child(person)
			person.set_detail(true)


## Like street traffic, spectators borrow the appearance of a passerby.
## They have no roster entry, clock or save state of their own.
func _gather(region: StringName) -> void:
	var path := "res://data/%s/passersby.json" % region
	var street: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var roles: Dictionary = street["roles"]
	for i: int in shot.audience.size():
		var role: Dictionary = roles[shot.audience[i]]
		var person := Person.new()
		person.configure(PersonLooks.card(role["card"]))
		fair.act.add_child(person)
		person.set_detail(true)
		person.set_process(false)
		var angle := (i - (shot.audience.size() - 1) * 0.5) * 0.315 - 0.125
		person.position = Vector3(0.0, -0.02, 3.00 + 0.24 * (i % 2)).rotated(Vector3.UP, angle)
		person.rotation.y = angle + PI
		_spectators.append(person)


func _watch(delta: float) -> void:
	for i: int in _spectators.size():
		var person := _spectators[i]
		person._process(delta)
		var rest := fair.act.rest - i * 0.069
		var cheer := smoothstep(0.0, 0.38, rest) * (1.0 - smoothstep(0.85, 1.32, rest))
		var clap := cheer * (0.5 + 0.5 * cos(rest * 19.0 + i))
		person.torso.rotation.x = -0.05 - 0.033 * sin(_time * 2.7 + i) + 0.08 * cheer
		for j: int in 2:
			var arm := person.arms[j]
			var inward := (1.0 if j == 0 else -1.0) * (0.14 * cheer + 0.35 * clap)
			arm.rotation = Vector3(-1.32 * cheer, inward, 0.0)


func frame(camera: Camera3D, spread: float) -> void:
	var arc := sin(_time * 0.17)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.environment = light.environment
	camera.rotation_degrees = Vector3(-shot.pitch + 1.1 * sin(_time * 0.21), shot.yaw + arc * 4.4, 0.0)
	camera.size = shot.span / UNIT * (1.0 + 0.043 * cos(_time * 0.24)) * spread
	camera.position = _focus + camera.basis.z * DEPTH + camera.basis.x * arc * 0.32


func advance(delta: float, camera: Camera3D) -> void:
	if _quality != GraphicsQuality.revision:
		_apply_quality()
	_time += delta
	_wind.advance(delta)
	_leaves.set_wind(_wind.clock, _wind.strength, _wind.direction)
	light.advance(delta, _focus)
	if _canopy != null:
		_canopy.update_light(light, _wind, false)
	var air := geometry.ambience
	air.camera = camera
	air.wind_heading = _wind.direction
	air.wind_blow = _wind.strength
	air.advance(delta, light.weights["dawn"])
	if _reflection != null:
		_reflect(camera)
	geometry.outside.advance(delta, _focus, camera, light.environment.background_color, _wind.direction, _wind.strength)
	geometry.water.set_breeze(_wind, light.amount)
	if geometry.foliage != null:
		geometry.foliage.advance(delta, PackedVector3Array())
		geometry.leaf_fall.advance(delta, _wind, _focus)
	if fair != null:
		# No visitor to dodge, no proximity drum sound over the title music.
		fair.animate(delta, PackedVector3Array([_focus + Vector3.UP * 20.0]), _wind.strength, false)
		_watch(delta)
