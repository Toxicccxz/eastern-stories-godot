class_name VoxelOutside
extends Node3D

## 地图外面 (DECISIONS「地图外面」; owner 2026-12-05 picked 乙「下方世界」): what is seen past the
## map's edge instead of the flat sky colour. A far layer under everything — the haze in the
## sky's colour, thin cloud, and through it the 沙盘's land far down — and a near one just under
## the landmass's sides, the mist its foot is lost in. Both are planes that follow the eye. A
## map's voxel config may say `"outside": "mist"`: no land below it (underground, under water,
## the 阴间). Presentation only: nothing of the map or a rule changes.

const FAR: Shader = preload("res://presentation/voxel/shaders/outside_far.gdshader")
const NEAR: Shader = preload("res://presentation/voxel/shaders/outside_near.gdshader")
## The 沙盘's land, small (tools/maps/atlas bakes it beside the 沙盘's own).
const LAND: String = "res://assets/textures/atlas/land_far.png"
## What a map's "outside" may say; "land" when it says nothing.
const KINDS: PackedStringArray = ["land", "mist"]
## How far from the land the footprint still tells the distance (patches).
const REACH: int = 16
const SPAN: float = 420.0
## How far under the landmass's foot the mist lies, and under that the far layer (inside the
## camera's reach: the view is orthographic, the depth is the picture's, not the distance).
const MIST_UNDER: float = 0.45
const FAR_UNDER: float = 11.0
## The far layer goes under whatever the map shows below itself (a pit's floor, land seen from a
## height), this much lower, and never further down than this (the camera's reach).
const FAR_CLEAR: float = 1.5
const FAR_DEEPEST: float = 40.0
## A place at the world's rim still looks down on land: its window's middle stays this far inside
## the picture (what of the window runs past the edge is the haze alone).
const LAND_INSET := Vector2(0.08, 0.10)

var _far := ShaderMaterial.new()
var _near := ShaderMaterial.new()
var _far_plane: MeshInstance3D
var _near_plane: MeshInstance3D
var _drift: Vector2 = Vector2.ZERO


## What `layout` (a map's voxel config) asks for: one of KINDS.
static func kind_of(layout: Dictionary) -> String:
	var kind: String = String(layout.get("outside", "land"))
	if not kind in KINDS:
		push_error("voxel config: \"outside\" is %s, not one of %s" % [kind, KINDS])
		return "land"
	return kind


## Where in the land's picture (0..1 each way) the place `map_id` belongs to lies: that part of
## the world is what shows under the map. The picture's middle for a map no way joins to a place.
static func land_under(map_id: StringName) -> Vector2:
	var catalog: ContentCatalog = GameContent.catalog()
	var atlas: AtlasTable = catalog.atlas()
	var cell: AtlasCell = null if atlas == null else atlas.cell(atlas.home_of(catalog, map_id))
	var pictures: AtlasPictures = AtlasPictures.read()
	var whole: Vector2 = pictures.stage_size()
	if cell == null or whole.x <= 0.0 or whole.y <= 0.0:
		return Vector2(0.5, 0.5)
	return (pictures.to_stage(cell.at) / whole).clamp(LAND_INSET, Vector2.ONE - LAND_INSET)


## The patches (PATCH px squares) under any of `cells`: the footprint of a map with no landmass.
static func patches_of(cells: Dictionary[Vector2i, String]) -> Dictionary[Vector2i, bool]:
	var found: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in cells:
		found[Vector2i(floori(float(cell.x)/VoxelLandmass.PATCH), floori(float(cell.y)/VoxelLandmass.PATCH))] = true
	return found


## `patches`: the land's footprint; `depth`: how far down its sides go; `land_at`: where the map
## lies in the land's picture (land_under), Vector2.INF for no land below; `footed`: whether the
## map has a foot for the mist to lie at (a landmass's base, a room's floor: not boughs in the air).
func setup(patches: Dictionary[Vector2i, bool], depth: float, land_at: Vector2, footed: bool = true) -> void:
	name = "Outside"
	var footprint: Dictionary = _footprint(patches)
	for material: ShaderMaterial in [_far, _near]:
		material.set_shader_parameter("footprint", footprint["texture"])
		material.set_shader_parameter("footprint_origin", footprint["origin"])
		material.set_shader_parameter("footprint_size", footprint["size"])
		material.set_shader_parameter("reach", float(REACH))
	_far.shader = FAR
	_near.shader = NEAR
	var land: Texture2D = load(LAND) if land_at.is_finite() else null
	_far.set_shader_parameter("land_share", 0.0 if land == null else 1.0)
	if land != null:
		_far.set_shader_parameter("land", land)
		_far.set_shader_parameter("land_aspect", float(land.get_height())/float(land.get_width()))
		_far.set_shader_parameter("land_centre", land_at)
	# Under every other see-through thing of the map (water, rain, smoke), the far layer first.
	_near.render_priority = -8
	_far.render_priority = -9
	_far_plane = MeshInstance3D.new()
	_near_plane = MeshInstance3D.new()
	for plane: MeshInstance3D in [_far_plane, _near_plane]:
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(SPAN, SPAN)
		plane.mesh = mesh
		plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plane.extra_cull_margin = SPAN
		add_child(plane)
	_far_plane.name = "Far"
	_near_plane.name = "Mist"
	_far_plane.material_override = _far
	_near_plane.material_override = _near
	_near_plane.position.y = -(depth+MIST_UNDER)
	_near_plane.visible = footed
	_far_plane.position.y = -(depth+FAR_UNDER)


## `lowest`: the height of the lowest thing the map shows under itself (0 or less). The far layer
## lies under it.
func lower(lowest: float) -> void:
	_far_plane.position.y = maxf(minf(_far_plane.position.y, lowest-FAR_CLEAR), -FAR_DEEPEST)


## Whether the land shows under this map.
func has_land() -> bool:
	return float(_far.get_shader_parameter("land_share")) > 0.0


## Linear mineral colours. The atlas still locates the land, even as it fades into paper.
func set_wash(landscape: String, indoor: bool) -> void:
	_far.set_shader_parameter("wash", true)
	if landscape == "sand":
		_far.set_shader_parameter("paper", Vector3(0.603, 0.479, 0.322))
		_far.set_shader_parameter("ink", Vector3(0.330, 0.204, 0.127))
	elif landscape == "jade":
		_far.set_shader_parameter("paper", Vector3(0.365, 0.465, 0.401))
	_near.set_shader_parameter("density", Vector2(0.10, 0.34) if indoor else Vector2(0.117, 0.28))


## Each frame: where the eye rests, the camera, the sky's colour now, the wind's heading and
## strength.
func advance(delta: float, focus: Vector3, camera: Camera3D, sky: Color, heading: Vector2, blow: float) -> void:
	var wind: Vector2 = heading.normalized() if heading.length() > 0.01 else VoxelWind.PREVAILING
	# Carried step by step: the wind turns all the time, and what it has carried must not swing with it.
	_drift += wind*delta*(0.35+blow*1.4)
	var at := Vector3(snappedf(focus.x, 0.5), 0.0, snappedf(focus.z, 0.5))
	_far_plane.position = Vector3(at.x, _far_plane.position.y, at.z)
	_near_plane.position = Vector3(at.x, _near_plane.position.y, at.z)
	for material: ShaderMaterial in [_far, _near]:
		material.set_shader_parameter("sky", sky)
		material.set_shader_parameter("drift", _drift)
	_far.set_shader_parameter("focus", focus)
	if camera != null:
		_far.set_shader_parameter("eye_right", camera.global_basis.x)
		_far.set_shader_parameter("eye_up", camera.global_basis.y)


## The footprint as a picture: one texel a patch, 0 on the land, rising to 1 at REACH patches off.
static func _footprint(patches: Dictionary[Vector2i, bool]) -> Dictionary:
	var low := Vector2i(1 << 30, 1 << 30)
	var high := Vector2i(-(1 << 30), -(1 << 30))
	for patch: Vector2i in patches:
		low = low.min(patch)
		high = high.max(patch)
	if patches.is_empty():
		low = Vector2i.ZERO
		high = Vector2i.ZERO
	low -= Vector2i.ONE*(REACH+2)
	high += Vector2i.ONE*(REACH+2)
	var wide: int = high.x-low.x+1
	var deep: int = high.y-low.y+1
	# A two-pass chamfer distance (3-4 weights) from the land's patches.
	var far: int = REACH*3
	var field := PackedInt32Array()
	field.resize(wide*deep)
	field.fill(far)
	for patch: Vector2i in patches:
		field[(patch.y-low.y)*wide+patch.x-low.x] = 0
	for y: int in range(1, deep):
		for x: int in range(1, wide-1):
			var i: int = y*wide+x
			field[i] = mini(mini(field[i], field[i-1]+3), mini(field[i-wide]+3, mini(field[i-wide-1]+4, field[i-wide+1]+4)))
	for y: int in range(deep-2, -1, -1):
		for x: int in range(wide-2, 0, -1):
			var i: int = y*wide+x
			field[i] = mini(mini(field[i], field[i+1]+3), mini(field[i+wide]+3, mini(field[i+wide+1]+4, field[i+wide-1]+4)))
	var bytes := PackedByteArray()
	bytes.resize(wide*deep)
	for i: int in wide*deep:
		bytes[i] = clampi(roundi(float(field[i])/far*255.0), 0, 255)
	var image := Image.create_from_data(wide, deep, false, Image.FORMAT_R8, bytes)
	return {"texture": ImageTexture.create_from_image(image), "origin": Vector2(low), "size": Vector2(wide, deep), "image": image}
