class_name VoxelMapFinish
extends RefCounted

## Presentation only. Resolve the authored physical zones once, so contact dust,
## plants and air stay put even when the camera pans across a district boundary.
## Order and capacity match shaders/map_finish.gdshaderinc.
const STYLES := ["", "clear", "ash", "warm", "rough", "rural"]
const MAX_ZONES := 4

var style: int
var local_style: int
var bounds := PackedVector4Array()
var district_map: ImageTexture
var district_rect: Vector4
var district_styles: Vector3i
var district_wear: Vector3
var wear: float
var ink_strength: float
var local_wear: float
var dust_sources: Array[String] = []
var dust_colour := Color.TRANSPARENT
var dust_on_planks: bool = false


func _init(map: WorldMapController, config: Dictionary) -> void:
	style = STYLES.find(config["style"])
	wear = clampf(float(config["wear"]), 0.0, 1.0)
	ink_strength = clampf(float(config.get("ink_strength", 1.0)), 0.0, 1.0)
	var district: Dictionary = config.get("local", {})
	local_style = STYLES.find(district.get("style", ""))
	local_wear = clampf(float(district.get("wear", wear)), 0.0, 1.0)
	if config.has("dust"):
		var dust: Dictionary = config["dust"]
		dust_sources.assign(dust["sources"])
		dust_colour = Color(Color(String(dust["color"])), float(dust["amount"]))
		dust_on_planks = bool(dust.get("planks", false))
	assert(style > 0 and local_style >= 0)
	for id: String in district.get("zones", []):
		var zone := map.physical_zone(StringName(id))
		assert(zone != null and bounds.size() < MAX_ZONES)
		var rect := zone.global_rect()
		var centre := rect.get_center() / VoxelMapGeometry.UNIT
		var half := rect.size * (0.5 / VoxelMapGeometry.UNIT)
		bounds.append(Vector4(centre.x, centre.y, half.x, half.y))
	if config.has("districts"):
		assert(bounds.is_empty())
		_lay_districts(map, config["districts"])


func has_local_style() -> bool:
	return district_map != null or (local_style != 0 and not bounds.is_empty())


## Streets can connect several styles. Each channel is the union of all
## physical zones of one style. Filter after joining the zones so a winding
## bridge has no stripe at each turn. No positions are repeated in the data.
func _lay_districts(map: WorldMapController, districts: Array) -> void:
	assert(districts.size() > 0 and districts.size() <= 3)
	var areas: Array[Rect2i] = []
	var channels: Array[int] = []
	var extent := Rect2i()
	const TILE := 16
	for i: int in districts.size():
		var group: Dictionary = districts[i]
		district_styles[i] = STYLES.find(group["style"])
		assert(district_styles[i] > 0 and district_styles[i] != style)
		district_wear[i] = clampf(float(group["wear"]), 0.0, 1.0)
		for id: String in group["zones"]:
			var zone := map.physical_zone(StringName(id))
			assert(zone != null)
			var rect := zone.global_rect()
			var start := Vector2i((rect.position / TILE).round())
			var area := Rect2i(start, Vector2i((rect.end / TILE).round()) - start)
			extent = area if areas.is_empty() else extent.merge(area)
			areas.append(area)
			channels.append(i)
	# A dry border keeps the default outside the field at every sampled level.
	extent = extent.grow(8)
	extent.size += (Vector2i(8, 8) - extent.size % 8) % 8
	var image := Image.create_empty(extent.size.x, extent.size.y, false, Image.FORMAT_RGB8)
	image.fill(Color.BLACK)
	for i: int in areas.size():
		var color := Color.BLACK
		color[channels[i]] = 1.0
		image.fill_rect(Rect2i(areas[i].position - extent.position, areas[i].size), color)
	image.generate_mipmaps()
	district_map = ImageTexture.create_from_image(image)
	var scale := VoxelMapGeometry.UNIT / float(TILE)
	var origin := Vector2(extent.position) / scale
	district_rect = Vector4(origin.x, origin.y, scale / extent.size.x, scale / extent.size.y)


## A busier landing or a smokier kitchen can change just the wear of
## floor surfaces. Only a change of style also affects plants and air.
func apply(material: ShaderMaterial, floor_surface: bool = false) -> void:
	material.set_shader_parameter("map_style", style)
	if floor_surface:
		material.set_shader_parameter("surface_wear", Vector2(wear, local_wear))
	if district_map != null:
		material.set_shader_parameter("district_map", district_map)
		material.set_shader_parameter("district_rect", district_rect)
		material.set_shader_parameter("district_styles", district_styles)
		if floor_surface:
			material.set_shader_parameter("district_wear", district_wear)
		return
	if bounds.is_empty() or (local_style == 0 and not floor_surface):
		return
	var boxes := bounds.duplicate()
	boxes.resize(MAX_ZONES)
	material.set_shader_parameter("district_style", local_style)
	material.set_shader_parameter("district_boxes", boxes)
	material.set_shader_parameter("district_count", bounds.size())
