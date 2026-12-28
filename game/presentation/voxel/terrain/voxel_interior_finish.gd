class_name VoxelInteriorFinish
extends RefCounted

## One field per furnished map. Red is the shelter under the actual furniture,
## green the proximity of a wall. Only where needed, blue gives the reach
## of residue from a work surface. All three use the existing footprints.
enum Layer { CONTACT, WALL, DUST }
const DENSITY := 6.0 # samples per world unit
const WALL_REACH := 4.25 # also in contact.gdshaderinc
const TILE := 16
var _finish: VoxelMapFinish
var contact: ImageTexture
var bounds: Vector4


func _init(finish: VoxelMapFinish, furnishings: Node, cells: Dictionary[Vector2i, String], walls: Array[String], unit: float) -> void:
	_finish = finish
	if cells.is_empty():
		return
	var low: Vector2i = cells.keys()[0]
	var high := low
	var runs: Dictionary[Vector2i, int] = {}
	var right := Vector2i(TILE, 0)
	for at: Vector2i in cells:
		low = low.min(at)
		high = high.max(at)
		if cells[at] not in walls or cells.get(at - right, "") in walls:
			continue
		var end := at + right
		while cells.get(end, "") in walls:
			end += right
		runs[at] = end.x - at.x
	var origin := (Vector2(low) - Vector2.ONE * TILE * 0.5) / unit
	var size := Vector2i(((Vector2(high - low) + Vector2.ONE * TILE) * DENSITY / unit).ceil())
	bounds = Vector4(origin.x, origin.y, DENSITY / size.x, DENSITY / size.y)
	var pixels := PackedByteArray()
	var stride := 2 if finish.dust_sources.is_empty() else 3
	pixels.resize(size.x * size.y * stride)
	# Join equal runs on successive rows so a long wall is shaded just once.
	var down := Vector2i(0, TILE)
	for first: Vector2i in runs:
		var width: int = runs[first]
		if runs.get(first - down, 0) == width:
			continue
		var last := first + down
		while runs.get(last, 0) == width:
			last += down
		var half := Vector2(width, last.y - first.y) * (0.5 / unit)
		_stamp(pixels, size, Vector2(first - low) / unit + half, half, stride, Layer.WALL)
	if furnishings != null:
		for piece: Node2D in furnishings.get_children():
			if piece.has_meta("footprint"):
				# Bake the default set only, as for the atlas. A visiting cart
				# must not leave a stain. Paired replacements share the base.
				var look: Dictionary = piece.get_meta("look", {})
				if look.has("present"):
					continue
				var footprint: Vector2 = piece.get_meta("footprint")
				var centre := piece.global_position / unit - origin
				var half := footprint * (0.5 / unit)
				_stamp(pixels, size, centre, half, stride, Layer.CONTACT)
				if not finish.dust_sources.is_empty():
					if look.get("kind", "") in finish.dust_sources:
						_stamp(pixels, size, centre, half, stride, Layer.DUST)
	var format := Image.FORMAT_RG8 if stride == 2 else Image.FORMAT_RGB8
	contact = ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, format, pixels))


## Sample the signed distance to a footprint at texel centres. Overlapping
## pieces take the strongest contact instead of darkening the same spot twice.
static func _stamp(pixels: PackedByteArray, size: Vector2i, centre: Vector2, half: Vector2, stride: int, layer: Layer) -> void:
	var wall := layer == Layer.WALL
	var reach := WALL_REACH if wall else (2.1 if layer == Layer.DUST else 0.61)
	var radius := half + Vector2.ONE * reach
	var start := Vector2i(((centre - radius) * DENSITY).floor()).max(Vector2i.ZERO)
	var end := Vector2i(((centre + radius) * DENSITY).ceil()).min(size)
	for y: int in range(start.y, end.y):
		var dy := absf((y + 0.5) / DENSITY - centre.y) - half.y
		var index := (y * size.x + start.x) * stride + layer
		for x: int in range(start.x, end.x):
			var dx := absf((x + 0.5) / DENSITY - centre.x) - half.x
			var dist := Vector2(maxf(dx, 0.0), maxf(dy, 0.0)).length()
			var shade := 1.0 - dist / reach if wall else 1.0 - smoothstep(-0.2, reach, dist + minf(0.0, maxf(dx, dy)))
			pixels[index] = maxi(pixels[index], roundi(shade * 255.0))
			index += stride


func bind_contact(material: ShaderMaterial) -> void:
	material.set_shader_parameter("finish_contact_map", contact)
	material.set_shader_parameter("finish_contact_rect", bounds)


func bind_floor(material: ShaderMaterial) -> void:
	bind_contact(material)
	_finish.apply(material, true)
	if _finish.dust_on_planks and material.shader == VoxelGround.PLANKS:
		material.set_shader_parameter("settled_dust", _finish.dust_colour)
