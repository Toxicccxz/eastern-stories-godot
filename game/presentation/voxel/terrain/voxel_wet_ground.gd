class_name VoxelWetGround
extends RefCounted

## DECISIONS「夜色与雨后」: the map's ground wet while it rains (world_fx.json `wet`).
## One material for the ground's pooled boxes (VoxelShapes.ground_material) — the plain one's
## picture while dry — which knows how wet the ground is now (it takes the rain a few seconds
## after it begins and dries long after it stops) and which cells are paved (a small texture, a
## texel a cell). With `mirror`, pools gather on the paving, and every lamp and lit window of
## the map leaves a warm streak on it toward the eye (one MultiMesh of flat pieces just over
## the ground, added to the picture: no pass of its own, no reading of the screen).
## Presentation only: it reads the rain and the lights and wets nothing a rule can see.

const GROUND = preload("res://presentation/voxel/shaders/wet_ground.gdshader")
const STONE = preload("res://presentation/voxel/shaders/worn_stone.gdshader")
const POOLS = preload("res://presentation/voxel/shaders/paving_pools.gdshader")
const STREAK = preload("res://presentation/voxel/shaders/wet_streak.gdshader")
## The streaks lie a little over the ground's highest stones.
const LIFT: float = 0.1

var pools: MeshInstance3D
var material: ShaderMaterial
var earth: Array[ShaderMaterial] = []
var streak_material: ShaderMaterial
## How wet the ground is now (0 dry .. 1 soaked).
var amount: float = 0.0
## Whether the pools and the streaks are drawn (画质: GraphicsQuality.wet_reflections()).
var mirror: bool = true
var paving_only: bool = false
## The lights that leave a streak: {"at", "tint", "day", "night"} (their strength by day and night).
var lights: Array[Dictionary] = []
var streaks: MultiMeshInstance3D
## Each light's piece as last laid, in `lights`' order (a headless renderer keeps no instance to read back).
var laid: Array[Transform3D] = []
var _look: Dictionary = {}
## The way to the eye the streaks were last laid for.
var _laid_for := Vector3.ZERO


func _init(wear: float = 0.0, wet_shine: float = 1.0) -> void:
	_look = VoxelWeather.part("wet")
	material = ShaderMaterial.new()
	material.shader = STONE if wear > 0.0 else GROUND
	if wear > 0.0:
		material.set_shader_parameter("stone_wear", minf(wear, 1.0))
	streak_material = ShaderMaterial.new()
	streak_material.shader = STREAK
	for key: String in ["darken", "earth_darken", "gloss", "pool_gloss", "pool_sky", "sheen", "sheen_cap", "sky_cap"]:
		if _look.has(key):
			material.set_shader_parameter(key, float(_look[key]))
	for key: String in ["pool_level", "pool_scale"]:
		if _look.has(key):
			material.set_shader_parameter(key, float(_look[key]))
			streak_material.set_shader_parameter(key, float(_look[key]))
	# A stone, its puddle and its lamp reflection dry at the same rate with any finish.
	var shine := clampf(wet_shine, 0.0, 1.0)
	material.set_shader_parameter("wet_shine", shine)
	streak_material.set_shader_parameter("streak", float(_look.get("streak", 1.0)) * shine)
	_both("wet", 0.0)


func _both(key: String, value: Variant) -> void:
	material.set_shader_parameter(key, value)
	streak_material.set_shader_parameter(key, value)


## How much of a cell of ground `kind` laid in `style` takes the gloss (0 earth .. 1 paving).
func paved_share(kind: String, style: String) -> float:
	var styles: Dictionary = _look.get("styles", {})
	if styles.has(style):
		return float(styles[style])
	return float(_look.get("ground", {}).get(kind, 0.0))


## The paved map from the terrain's cells (centre px -> kind) and each cell's ground style.
func lay(cells: Dictionary[Vector2i, String], style_at: Callable, yards: Array[Rect2] = [], roofs: Array[AABB] = []) -> void:
	if cells.is_empty():
		return
	var low := Vector2i(1 << 30, 1 << 30)
	var high := Vector2i(-(1 << 30), -(1 << 30))
	for cell: Vector2i in cells:
		low = low.min(cell)
		high = high.max(cell)
	var size: Vector2i = (high - low) / 16 + Vector2i.ONE
	# R always describes the stone, even when dry. In a compound G
	# separately marks where rain reaches that stone, soil or grass.
	var masked := not yards.is_empty() or not roofs.is_empty()
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RG8 if masked else Image.FORMAT_R8)
	for cell: Vector2i in cells:
		var kind: String = cells[cell]
		var style: Dictionary = style_at.call(cell, kind) if style_at.is_valid() else {}
		var share := 0.0 if style.has("timber") else paved_share(kind, String(style.get("style", "")))
		# Packed sand and loose stones darken like soil. Only a paved court
		# holds a pool or reflects a lamp after the rain.
		if (paving_only or not yards.is_empty()) and share < 1.0:
			share = 0.0
		var exposed := 0.0
		if masked:
			var pos := Vector2(cell) / VoxelMapGeometry.UNIT
			exposed = 1.0 if yards.is_empty() else 0.0
			for yard: Rect2 in yards:
				if yard.has_point(pos):
					exposed = 1.0
					break
			for roof: AABB in roofs:
				if roof.has_point(Vector3(pos.x, 0.0, pos.y)):
					exposed = 0.0
					break
		if share > 0.0 or exposed > 0.0:
			var at: Vector2i = (cell - low) / 16
			image.set_pixel(at.x, at.y, Color(share, exposed, 0.0))
	_both("has_yards", masked)
	_both("paved", ImageTexture.create_from_image(image))
	# A texel's middle is its cell's middle: the map begins half a cell before the first.
	var origin: Vector2 = (Vector2(low) - Vector2(8.0, 8.0)) / 32.0
	_both("paved_rect", Vector4(origin.x, origin.y, 2.0 / float(size.x), 2.0 / float(size.y)))


## The lights under `world` that leave a streak: the lamps (`lamps`: VoxelLighting's, their
## day and night energy) and the lit windows (the materials that glow by night alone:
## VoxelShapes.window(), an occluder's see-through copy of one), each pane a light.
func gather(world: Node3D, lamps: Array[Light3D], carried: Light3D) -> void:
	lights.clear()
	if is_instance_valid(streaks):
		streaks.queue_free()
	streaks = null
	var lamp_share: float = float(_look.get("lamp", 0.3))
	for lamp: Light3D in lamps:
		if lamp == carried or not is_instance_valid(lamp) or not lamp.get_meta("wet_streak", true):
			continue
		lights.append({"at": lamp.global_position, "tint": lamp.light_color, "day": float(lamp.get_meta("day_energy", 0.0)) * lamp_share, "night": float(lamp.get_meta("night_energy", 0.0)) * lamp_share})
	var window_share: float = float(_look.get("window", 1.2))
	for node: Node in world.find_children("*", "MultiMeshInstance3D", true, false):
		var instance := node as MultiMeshInstance3D
		if instance.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or instance.multimesh == null:
			continue
		var tint: Color = Color.BLACK
		var lit: Material = instance.material_override
		if lit is StandardMaterial3D and lit.get_meta("night_only", false):
			tint = (lit as StandardMaterial3D).emission
		elif lit is ShaderMaterial and (lit as ShaderMaterial).get_shader_parameter("night_only") == true:
			var emission: Variant = (lit as ShaderMaterial).get_shader_parameter("emission_tint")
			tint = emission if emission is Color else Color.BLACK
		if tint.r + tint.g + tint.b <= 0.0:
			continue
		var top: float = maxf(tint.r, maxf(tint.g, tint.b))
		var place: Transform3D = instance.global_transform
		for index: int in instance.multimesh.instance_count:
			var pane: Transform3D = place * instance.multimesh.get_instance_transform(index)
			var scale: Vector3 = pane.basis.get_scale().abs()
			# A pane's light by its face: a small lattice window gives less than a shop's front.
			var face: float = scale.y * maxf(scale.x, scale.z)
			lights.append({"at": pane.origin, "tint": tint / top, "day": 0.0, "night": minf(face * window_share, float(_look.get("window_most", 1.2)))})
	_laid_for = Vector3.ZERO
	if lights.is_empty():
		return
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.use_custom_data = true
	multi.mesh = plane
	multi.instance_count = lights.size()
	multi.custom_aabb = AABB(Vector3(-4096.0, -1.0, -4096.0), Vector3(8192.0, 3.0, 8192.0))
	for index: int in lights.size():
		var light: Dictionary = lights[index]
		var tint: Color = light["tint"]
		# Instance colours are multiplied in as they are; a light's colour is taken as sRGB.
		multi.set_instance_color(index, tint.srgb_to_linear())
		multi.set_instance_custom_data(index, Color(float(light["day"]), float(light["night"]), 0.0, 0.0))
		multi.set_instance_transform(index, Transform3D(Basis.IDENTITY, Vector3(0.0, -50.0, 0.0)))
	streaks = MultiMeshInstance3D.new()
	streaks.name = "WetStreaks"
	streaks.multimesh = multi
	streaks.material_override = streak_material
	streaks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	streaks.visible = false
	world.add_child(streaks)


## A screen-space reflection over a stretch of stone. Reuse the depth buffer
## and the paving mask, with no second world pass or duplicate actor models.
func reflect_street(world: Node3D, street: Rect2) -> void:
	var patch := PlaneMesh.new()
	patch.size = street.size / VoxelMapGeometry.UNIT
	if material.shader == STONE:
		var centre: Vector2 = street.get_center() / VoxelMapGeometry.UNIT
		material.set_shader_parameter("stone_rect", Vector4(centre.x, centre.y, patch.size.x * 0.5, patch.size.y * 0.5))
	var film := ShaderMaterial.new()
	film.shader = POOLS
	for key: String in ["paved", "paved_rect", "has_yards", "wet_shine"]:
		film.set_shader_parameter(key, material.get_shader_parameter(key))
	pools = MeshInstance3D.new()
	pools.name = "PavingPools"
	pools.mesh = patch
	pools.material_override = film
	pools.position = VoxelMapGeometry.point(street.get_center(), LIFT)
	pools.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pools.visible = false
	world.add_child(pools)


## Moves the wetness on: `falling` how much rain falls now (VoxelWeather.amount), INF `delta`
## the map shown afresh (the ground as the sky is, no fade). `camera` says which way the
## streaks lie; `lighting` how far into night it is and the sky the wet gives back.
func advance(delta: float, falling: float, camera: Camera3D, lighting: VoxelLighting) -> void:
	var goal: float = clampf(falling, 0.0, 1.0)
	if not is_finite(delta):
		amount = 1.0 if goal > 0.5 else 0.0
	elif goal > amount:
		amount = minf(goal, amount + delta / maxf(0.01, float(_look.get("soak_seconds", 5.0))))
	else:
		amount = maxf(goal, amount - delta / maxf(0.01, float(_look.get("dry_seconds", 30.0))))
	_both("wet", amount)
	for sheet: ShaderMaterial in earth:
		sheet.set_shader_parameter("wet", amount)
	_both("mirror", 1.0 if mirror else 0.0)
	if lighting.environment != null:
		material.set_shader_parameter("sky", lighting.environment.background_color)
	if pools != null:
		pools.visible = mirror and amount > 0.01 and GraphicsQuality.level != GraphicsQuality.Value.LOW
		if pools.visible:
			(pools.material_override as ShaderMaterial).set_shader_parameter("wet", amount)
			(pools.material_override as ShaderMaterial).set_shader_parameter("falling", goal)
	if not is_instance_valid(streaks):
		return
	streaks.visible = mirror and amount > 0.0
	if not streaks.visible or camera == null:
		return
	streak_material.set_shader_parameter("night", lighting.amount)
	var eye: Vector3 = camera.global_basis.z
	if not eye.is_equal_approx(_laid_for):
		_laid_for = eye
		_lay_streaks(eye)


## Each light's piece on the ground for the way to the eye `eye` (the camera's back): its
## mirror image lies toward the eye from its foot, as far as it stands high times the eye's
## lean; the piece is long that way and narrow across.
func _lay_streaks(eye: Vector3) -> void:
	var flat := Vector2(eye.x, eye.z)
	var way: Vector2 = flat.normalized() if flat.length_squared() > 0.0001 else Vector2(0.0, 1.0)
	var lean: float = flat.length() / maxf(eye.y, 0.05)
	var along := Vector3(way.x, 0.0, way.y)
	var across := Vector3(-way.y, 0.0, way.x)
	var multi: MultiMesh = streaks.multimesh
	laid.resize(lights.size())
	for index: int in lights.size():
		var at: Vector3 = lights[index]["at"]
		var height: float = maxf(at.y, 0.05)
		var image: float = height * lean
		var reach: float = 0.55 * image + 0.7
		var wide: float = 0.24 + 0.06 * height
		var middle := Vector3(at.x, LIFT, at.z) + along * (image * 0.85)
		laid[index] = Transform3D(Basis(across * (2.2 * wide), Vector3.UP, along * (2.2 * reach)), middle)
		multi.set_instance_transform(index, laid[index])
