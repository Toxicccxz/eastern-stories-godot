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
var wear: float
var local_wear: float


func _init(map: WorldMapController, config: Dictionary) -> void:
	style = STYLES.find(config["style"])
	wear = float(config["wear"])
	var district: Dictionary = config.get("local", {})
	local_style = STYLES.find(district.get("style", ""))
	local_wear = float(district.get("wear", wear))
	assert(style > 0 and local_style >= 0)
	for id: String in district.get("zones", []):
		var zone := map.physical_zone(StringName(id))
		assert(zone != null and bounds.size() < MAX_ZONES)
		var rect := zone.global_rect()
		var centre := rect.get_center() / VoxelMapGeometry.UNIT
		var half := rect.size * (0.5 / VoxelMapGeometry.UNIT)
		bounds.append(Vector4(centre.x, centre.y, half.x, half.y))


func apply(material: ShaderMaterial) -> void:
	material.set_shader_parameter("map_style", style)
	if bounds.is_empty():
		return
	var boxes := bounds.duplicate()
	boxes.resize(MAX_ZONES)
	material.set_shader_parameter("district_style", local_style)
	material.set_shader_parameter("district_boxes", boxes)
	material.set_shader_parameter("district_count", bounds.size())


func apply_ground(material: ShaderMaterial) -> void:
	apply(material)
	material.set_shader_parameter("surface_wear", Vector2(wear, local_wear))
