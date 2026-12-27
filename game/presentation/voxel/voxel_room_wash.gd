extends RefCounted

## Indoor material parameters shared by boards, paving, rugs and the two wall heights.
## Bake contact once from the actual blocking boxes. A texel spans four map pixels.
const WALL = preload("res://presentation/voxel/shaders/room_wall.gdshader")
const SLAB = preload("res://presentation/voxel/shaders/room_slab.gdshader")
const DENSITY := 8.0
var bounds: Vector4
## wash.wear scales deposits on the original finish. Keep the same paving,
## grain, joints, weave and furniture contact shadows at every setting.
var wear: float
var contact: ImageTexture
var forge := Vector3.ZERO
var high := StandardMaterial3D.new()
var low := ShaderMaterial.new()

func _init(areas: Array, unit: float, wear_amount: float) -> void:
	wear = clampf(wear_amount, 0.0, 1.0)
	var room := Rect2()
	for area: Node in areas:
		if area is WorldPhysicalZoneArea2D:
			var rect: Rect2 = area.global_rect()
			room = room.merge(rect) if room.has_area() else rect
	var centre := room.get_center() / unit
	var half := (room.size * 0.5 / unit).max(Vector2.ONE)
	bounds = Vector4(centre.x, centre.y, half.x, half.y)
	low.shader = WALL
	low.set_shader_parameter("room_bounds", bounds)
	low.set_shader_parameter("room_wear", wear)
	high.vertex_color_use_as_albedo = true
	high.set_meta("room_bounds", bounds)
	high.set_meta("room_wear", wear)

## A change of zone across an open court casts no shadow. Use the actual wall
## runs after openings and visual terrain overrides have been resolved.
func bake_contact(furnishings: Node, unit: float, cells: Dictionary[Vector2i, String], walls: Array) -> void:
	var centre := Vector2(bounds.x, bounds.y)
	var half := Vector2(bounds.z, bounds.w)
	var size := Vector2i((2.0 * half * DENSITY).ceil())
	var field := Image.create(size.x, size.y, false, Image.FORMAT_R8)
	if not walls.is_empty():
		var step := Vector2i(16, 0)
		for first: Vector2i in cells:
			if cells[first] not in walls or cells.get(first - step, "") in walls:
				continue
			var last := first
			while cells.get(last + step, "") in walls:
				last += step
			var mid := Vector2(first + last) * (0.5 / unit)
			var span := Vector2(last.x - first.x + step.x, step.x) * (0.5 / unit)
			_contact(field, mid - centre + half, span)
	if furnishings != null:
		for node: Node2D in furnishings.get_children():
			var at := node.global_position / unit
			var extent: Vector2 = node.get_meta("footprint") * (0.5 / unit)
			_contact(field, at - centre + half, extent)
			if node.get_meta("look").get("kind") == "forge":
				# Scorch the floor nearest the open mouth of the fire.
				var mouth := at + extent * Vector2(0.76, 0.44)
				forge = Vector3(mouth.x, mouth.y, 1.0)
	contact = ImageTexture.create_from_image(field)

static func _contact(field: Image, centre: Vector2, half: Vector2) -> void:
	var padding := half + Vector2.ONE
	var start := Vector2i(((centre - padding) * DENSITY).floor()).max(Vector2i.ZERO)
	var end := Vector2i(((centre + padding) * DENSITY).ceil()).min(field.get_size())
	for y: int in range(start.y, end.y):
		for x: int in range(start.x, end.x):
			var delta := ((Vector2(x + 0.5, y + 0.5) / DENSITY) - centre).abs() - half
			var dist := delta.max(Vector2.ZERO).length() + minf(0.0, maxf(delta.x, delta.y))
			var shade := 1.0 - smoothstep(-0.37, 0.83, dist)
			if shade > field.get_pixel(x, y).r:
				field.set_pixel(x, y, Color(shade, 0, 0))

func apply(material: ShaderMaterial) -> void:
	material.set_shader_parameter("room_bounds", bounds)
	material.set_shader_parameter("room_wear", wear)
	material.set_shader_parameter("floor_contact", contact)

func stone() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SLAB
	apply(material)
	material.set_shader_parameter("forge", forge)
	return material

## Only the view's private copy of the look is dyed. Furniture is still placed by the map.
static func stain(piece: Dictionary, palette: Dictionary) -> void:
	var stain_data: Dictionary = palette.get("wood_stain", {})
	var kinds: Array = stain_data.get("kinds", [])
	if not stain_data.is_empty() and piece.get("wood") is String and (kinds.is_empty() or piece.kind in kinds):
		piece.wood = Color(piece.wood).lerp(Color(stain_data.tone), float(stain_data.strength)).to_html(false)
	if piece.kind == "shelf" and palette.has("shelf_wood"):
		piece.wood = palette.shelf_wood
		piece.valance = palette.shelf_valance
	elif piece.kind == "shop_counter" and palette.has("counter_wood"):
		piece.wood = palette.counter_wood
		piece.cloth = palette.counter_cloth
