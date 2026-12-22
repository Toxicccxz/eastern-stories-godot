class_name VoxelFoliage
extends Node3D

## Instanced meadow tufts: rooted wind motion and local actor contact with a short
## fading trail. Nothing here adds collision, consumes gameplay RNG or enters saves.
const SHADER = preload("res://presentation/voxel/shaders/meadow.gdshader")
const Sward = preload("res://presentation/voxel/terrain/voxel_sward.gd")
const PLUME: int = 6
const RICE: int = 7
var sward: Sward
const CONTACT_LIMIT: int = 32
var material: ShaderMaterial
var roots := PackedVector3Array()
var flowers := PackedVector3Array()
## The taller flower of each tuft left by the grass quality setting.
var flower_heads := PackedVector3Array()
const SECOND_STEM := Vector3(0.17, 0.84, 0.1)
## Optional sampler for grass seed carried on the wind (VoxelAmbience).
var collect_plumes: Callable
var contacts := PackedVector4Array()
var trails: Array[Vector4] = []
var clock: float = 0.0
var _last: Dictionary[int, Vector3] = {}
var _batches: Dictionary[Vector3i, Array] = {}
var _meshes: Dictionary[int, ArrayMesh] = {}
var _has_heads: bool = false
var butterflies: Array[Node3D] = []
var _butterfly_homes := PackedVector3Array()
var _near: Vector3 = Vector3.INF
## Blade colours, dark to light, and the four flower colours (layout flora `grass_colors`,
## `flower_colors`); the gust strength of the wind over long grass (flora `wind`).
var greens: Array = ["3e6947", "60884d", "8da85d", "b1b96d"]
var petals: Array = ["f2e8c5", "edc26b", "dba4b9", "a7a2cf"]
var gust: float = 0.0
var butterfly_count: int = 8
## The share of the planted tufts drawn, spread evenly (the 画质's `grass`; 1 draws every one).
## `roots` and `flowers` keep every tuft planted.
var density: float = 1.0

func plant(at: Vector3, kind: int, size: float, angle: float) -> void:
	if kind == PLUME or kind == RICE:
		_has_heads = true
	if kind == PLUME:
		# A hollow catches more water. Neighbouring tufts grow taller
		# together without taking a draw from the scatter sequence.
		size *= 0.86 + 0.11*sin(at.x*1.42 + at.z*0.95) + 0.08*sin(at.z*2.78 - at.x*0.76)
	var key := Vector3i(floori(at.x / 8.0), floori(at.z / 8.0), kind)
	var batch: Variant = _batches.get(key)
	if batch == null:
		batch = [kind, []]
		_batches[key] = batch
	(batch[1] as Array).append(Transform3D(Basis(Vector3.UP, angle).scaled(Vector3.ONE * size), at))
	roots.append(at)
	if kind > 0 and kind < 5:
		flowers.append(at)

func finish() -> void:
	material = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("gust", gust)
	var seed_heads := sward != null or _has_heads
	material.set_shader_parameter("seed_heads", seed_heads)
	for batch: Array in _batches.values():
		var kind: int = batch[0]
		if not _meshes.has(kind):
			_meshes[kind] = _tuft(kind)
		var transforms: Array = batch[1]
		if density < 1.0:
			# Spread evenly; rounded, not floored, so a lone flower or fern in its chunk stays.
			var kept: Array = []
			var share: float = 0.5
			for transform: Transform3D in transforms:
				share += density
				if share >= 1.0:
					share -= 1.0
					kept.append(transform)
			transforms = kept
			if transforms.is_empty():
				continue
		if kind > 0 and kind < 5:
			for stem: Transform3D in transforms:
				flower_heads.append(stem * SECOND_STEM)
		if kind == PLUME and collect_plumes.is_valid():
			collect_plumes.call(transforms)
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = _meshes[kind]
		multi.use_custom_data = seed_heads
		multi.instance_count = transforms.size()
		for i: int in transforms.size():
			multi.set_instance_transform(i, transforms[i])
			if seed_heads:
				var at: Vector3 = (transforms[i] as Transform3D).origin
				var grain := Color.BLACK
				if kind == PLUME or kind == RICE:
					# Broad bands of gold with darker stems between them.
					var ripe := 0.47 + 0.30*sin(at.z*1.14 + at.x*0.96) + 0.15*sin(at.x*3.1)
					grain = Color(ripe*0.35 if kind == RICE else ripe,1.0,0.0)
				elif sward != null:
					grain = Color(sward.ripeness(at),float(kind == 0),0.0)
				multi.set_instance_custom_data(i, grain)
		var instance := MultiMeshInstance3D.new()
		if kind == PLUME:
			instance.name = "Plumes"
		elif kind == RICE:
			instance.name = "Rice"
		instance.multimesh = multi
		instance.material_override = material
		instance.extra_cull_margin = 1.0
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instance,kind == PLUME or kind == RICE)
	_batches.clear()
	_make_butterflies()

func advance(delta: float, positions: PackedVector3Array) -> void:
	clock += delta
	for i: int in range(trails.size() - 1, -1, -1):
		trails[i].w = maxf(0.0, trails[i].w - delta / 0.85)
		if trails[i].w <= 0.0:
			trails.remove_at(i)
	contacts.clear()
	for i: int in mini(positions.size(), 16):
		var p: Vector3 = positions[i]
		contacts.append(Vector4(p.x, p.y, p.z, 1.0))
		if _last.has(i) and p.distance_to(_last[i]) > 0.24:
			var old: Vector3 = _last[i]
			if p.distance_to(old) < 2.0:
				trails.push_front(Vector4(old.x, old.y, old.z, 1.0))
			_last[i] = p
		elif not _last.has(i):
			_last[i] = p
	trails.resize(mini(trails.size(), 16))
	for trail: Vector4 in trails:
		if contacts.size() < CONTACT_LIMIT:
			contacts.append(trail)
	var padded: PackedVector4Array = contacts.duplicate()
	padded.resize(CONTACT_LIMIT)
	material.set_shader_parameter("contacts", padded)
	material.set_shader_parameter("contact_count", contacts.size())
	material.set_shader_parameter("wind_clock", clock)
	if not positions.is_empty():
		_animate_butterflies(positions[0])

func _tuft(kind: int) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	if kind == RICE:
		_rice(surface)
		surface.index()
		return surface.commit()
	if kind == PLUME:
		Sward.plumes(surface,greens)
		surface.index()
		return surface.commit()
	if sward != null and kind == 0:
		sward.blades(surface,greens)
		surface.index()
		return surface.commit()
	for blade: int in 5:
		var angle: float = blade * TAU / 5.0 + kind * 0.3
		var direction := Vector3(sin(angle), 0, cos(angle))
		var height: float = 0.35 + (blade % 3) * 0.16
		_blade(surface,direction,height,greens,blade)
	if kind == 5:
		# Broad low fern fronds form an intermediate layer below the tree canopy.
		for frond: int in 7:
			var angle: float = frond*TAU/7.0
			for leaf: int in 4:
				var distance: float = 0.13+leaf*0.13
				var at := Vector3(sin(angle)*distance,0.75-leaf*0.12-frond*0.009,cos(angle)*distance)
				_box(surface,at,Vector3(0.22-leaf*0.03,0.08,0.23-leaf*0.03),Color(String(greens[(frond+leaf)%4])))
	elif kind > 0:
		var color: Color = Color(String(petals[(kind - 1) % 4]))
		for stem: int in 2:
			var head := Vector3(-0.12, 0.65, 0.0) if stem == 0 else SECOND_STEM
			var at := Vector3(head.x, 0, head.z)
			var height := head.y
			_box(surface, at + Vector3.UP * height / 2.0, Vector3(0.045, height, 0.045), Color("698854"))
			# Four disjoint petals meet the centre instead of overlapping five boxes.
			for direction: Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
				_box(surface,at+direction*0.115+Vector3.UP*height,Vector3(0.11,0.045,0.11),color)
			_box(surface, at + Vector3.UP * (height + 0.035), Vector3(0.095, 0.055, 0.095), Color("c99542"))
	surface.index()
	return surface.commit()

## Drooping grain in two staggered ears. The stems and kernels share the
## root of their leaves, so the meadow wind bends a whole hill of rice.
static func _rice(surface: SurfaceTool) -> void:
	var leaves := ["47702d","68982f","8ab441","abc34b"]
	for i: int in 5:
		var angle := i*TAU/5.0
		_blade(surface,Vector3(sin(angle),0,cos(angle)),0.37+(i%3)*0.084,leaves,i%2)
	for side: float in [-1.0,1.0]:
		var h := 0.615+side*0.057
		var head := Vector3(side*0.052,h,side*0.035)
		_box(surface,head-Vector3.UP*h*0.5,Vector3(0.037,h,0.037),Color("9db440"))
		_box(surface,head+Vector3(side*0.042,0.017,0),Vector3(0.125,0.048,0.047),Color("e6c650"))
		_box(surface,head+Vector3(side*0.117,-0.03,0),Vector3(0.067,0.092,0.057),Color("f1ce57"))
		_box(surface,head+Vector3(side*0.147,-0.103,0),Vector3(0.046,0.069,0.048),Color("cd9a31"))

static func _blade(surface: SurfaceTool, direction: Vector3, height: float, greens: Array, blade: int) -> void:
	# A continuous tapered prism: no segment caps, intersecting steps or coplanar tops.
	var across: Vector3 = direction.cross(Vector3.UP)
	for segment: int in 3:
		var rings: Array[PackedVector3Array] = []
		for station: int in [segment,segment+1]:
			var t: float = station/3.0
			var center: Vector3 = direction*(0.06+t*t*0.24)+Vector3.UP*(0.012+height*t)
			var width: float = lerpf(0.10,0.018,t)*0.5
			var thickness: float = lerpf(0.055,0.018,t)*0.5
			rings.append(PackedVector3Array([center-across*width-direction*thickness,center+across*width-direction*thickness,center+across*width+direction*thickness,center-across*width+direction*thickness]))
		for side: int in 4:
			var next: int = (side+1)%4
			var a: Vector3 = rings[0][side]
			var b: Vector3 = rings[0][next]
			var c: Vector3 = rings[1][next]
			var d: Vector3 = rings[1][side]
			surface.set_color(Color(String(greens[(blade+segment)%4])).srgb_to_linear())
			surface.set_normal((c-a).cross(b-a).normalized())
			for p: Vector3 in [a,b,c,a,c,d]:
				surface.add_vertex(p)
		if segment==2:
			surface.set_normal(Vector3.UP)
			for index: int in [0,2,1,0,3,2]:
				surface.add_vertex(rings[1][index])

static func _box(surface: SurfaceTool, at: Vector3, size: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var arrays: Array = mesh.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for index: int in indices:
		surface.set_color(color.srgb_to_linear())
		surface.set_normal(normals[index])
		surface.add_vertex(vertices[index] + at)

func _make_butterflies() -> void:
	var shapes := preload("res://presentation/voxel/props/voxel_shapes.gd").new()
	for i: int in butterfly_count:
		var insect := Node3D.new()
		add_child(insect)
		butterflies.append(insect)
		_butterfly_homes.append(Vector3.ZERO)
		for side: float in [-1.0, 1.0]:
			var wing := Node3D.new()
			insect.add_child(wing)
			shapes.box(wing, Vector3(side * 0.09, 0, 0), Vector3(0.16, 0.025, 0.22), "f2e3ac" if i % 2 else "d6b8cd")
	shapes.flush()

func _animate_butterflies(player: Vector3) -> void:
	if not _near.is_finite() or player.distance_to(_near) > 6.0:
		_near = player
		var nearby := PackedVector3Array()
		for i: int in range(0, flowers.size(), 7):
			if flowers[i].distance_squared_to(player) < 100:
				nearby.append(flowers[i])
		for i: int in butterflies.size():
			butterflies[i].visible = not nearby.is_empty()
			if not nearby.is_empty():
				_butterfly_homes[i] = nearby[(i * 17) % nearby.size()]
	for i: int in butterflies.size():
		var t: float = clock + i * 2.1
		butterflies[i].position = _butterfly_homes[i] + Vector3(sin(t * 0.7) * 0.8, 0.9 + sin(t * 1.8) * 0.25, cos(t * 0.6) * 0.6)
		butterflies[i].rotation.y = -t * 0.7
		for side: int in 2:
			(butterflies[i].get_child(side) as Node3D).rotation.z = sin(t * 17.0) * 0.85 * (1 if side else -1)
