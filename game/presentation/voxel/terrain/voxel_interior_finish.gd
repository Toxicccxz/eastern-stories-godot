class_name VoxelInteriorFinish
extends RefCounted

## One field per furnished map. Red is the shelter under the actual furniture,
## green the proximity of a wall. Doorways and open zone boundaries stay open.
const DENSITY := 6.0 # samples per world unit
const WALL_REACH := 4.25 # also in contact.gdshaderinc
const TILE := 16
var style: String
var wear: float
var contact: ImageTexture
var bounds: Vector4


func _init(finish: Dictionary, furnishings: Node, cells: Dictionary[Vector2i, String], walls: Array[String], unit: float) -> void:
	style = String(finish["style"])
	wear = clampf(float(finish.get("wear", 0.0)), 0.0, 1.0)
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
	pixels.resize(size.x * size.y * 2)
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
		_stamp(pixels, size, Vector2(first - low) / unit + half, half, true)
	if furnishings != null:
		for piece: Node2D in furnishings.get_children():
			if piece.has_meta("footprint"):
				var footprint: Vector2 = piece.get_meta("footprint")
				_stamp(pixels, size, piece.global_position / unit - origin, footprint * (0.5 / unit), false)
	contact = ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RG8, pixels))


## Sample the signed distance to a footprint at texel centres. Overlapping
## pieces take the strongest contact instead of darkening the same spot twice.
static func _stamp(pixels: PackedByteArray, size: Vector2i, centre: Vector2, half: Vector2, wall: bool) -> void:
	var reach := WALL_REACH if wall else 0.61
	var radius := half + Vector2.ONE * reach
	var start := Vector2i(((centre - radius) * DENSITY).floor()).max(Vector2i.ZERO)
	var end := Vector2i(((centre + radius) * DENSITY).ceil()).min(size)
	for y: int in range(start.y, end.y):
		var dy := absf((y + 0.5) / DENSITY - centre.y) - half.y
		var index := (y * size.x + start.x) * 2 + int(wall)
		for x: int in range(start.x, end.x):
			var dx := absf((x + 0.5) / DENSITY - centre.x) - half.x
			var dist := Vector2(maxf(dx, 0.0), maxf(dy, 0.0)).length()
			var shade := 1.0 - dist / reach if wall else 1.0 - smoothstep(-0.2, reach, dist + minf(0.0, maxf(dx, dy)))
			pixels[index] = maxi(pixels[index], roundi(shade * 255.0))
			index += 2


func bind_contact(material: ShaderMaterial) -> void:
	material.set_shader_parameter("finish_contact_map", contact)
	material.set_shader_parameter("finish_contact_rect", bounds)


func bind_floor(material: ShaderMaterial) -> void:
	bind_contact(material)
	material.set_shader_parameter("interior_wear", wear)
	material.set_shader_parameter("interior_clear", style == "clear")
