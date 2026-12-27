class_name BattleSwingTrail
extends MeshInstance3D

## 战斗特效 (DECISIONS「战斗特效」): the light a weapon leaves as it swings — the stretch of its
## edge (`from`..`to`, in `source`'s own space: VoxelPerson.strike_edge()) swept through the air,
## as flat facets between where the edge was one frame and the next, the newest brightest, each
## fading over `fade` seconds. The edge is followed for `sampling` seconds (the blow's travel);
## the facets left then fade out and the trail reports `finished`.
## Presentation only. Drawn in the world's own space (top_level), so the figure moving on does
## not drag what it left behind.

signal finished

## A facet is not laid for a move shorter than this (an edge held still leaves no light).
const MIN_STEP: float = 0.01
## The most facets kept (a long fade at a high frame rate).
const MAX_FACETS: int = 48

var source: Node3D
var from: Vector3
var to: Vector3
var colour: Color = Color.WHITE
var sampling: float = 0.1
var fade: float = 0.18
## 打斗动作: laid by the exchange's own clock (push()), tapering to the edge's far end as it ages, hardly older
## for the `held` seconds the blow stands still.
var led: bool = false
var held: float = 0.0
## Each sample: [the edge's near end, its far end (world), its age in seconds].
var _samples: Array[Array] = []
var _age: float = 0.0
var _done: bool = false
var _shape := ImmediateMesh.new()


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _shape
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.render_priority = VoxelBackdrop.OVER_BACKDROP
	material_override = material
	# No sample yet: the figure takes the blow's first pose in its own frame, and the edge it
	# held on guard is no part of the sweep.


func _process(delta: float) -> void:
	advance(delta)


## `delta` seconds on (the suites call it themselves): the edge sampled while the blow travels,
## every facet older, the mesh drawn again.
func advance(delta: float) -> void:
	if _done:
		return
	if led and held > 0.0 and _age >= sampling:
		held -= delta
		delta *= 0.2
	_age += delta
	for sample: Array in _samples:
		sample[2] = float(sample[2]) + delta
	while not _samples.is_empty() and float(_samples[0][2]) >= fade:
		_samples.pop_front()
	if _age <= sampling and not led:
		_sample()
	_draw()
	if _age > sampling and _samples.size() < 2:
		_done = true
		_shape.clear_surfaces()
		finished.emit()


## The edge where it is now, `late` seconds ago (a led trail).
func push(late: float) -> void:
	_sample()
	if not _samples.is_empty() and float(_samples.back()[2]) == 0.0:
		_samples.back()[2] = maxf(late, 0.0001)


## How many facets are drawn now (tests).
func facet_count() -> int:
	return maxi(0, _samples.size() - 1)


func _sample() -> void:
	if source == null or not is_instance_valid(source) or not source.is_inside_tree():
		return
	var near: Vector3 = source.global_transform * from
	var far: Vector3 = source.global_transform * to
	if not _samples.is_empty() and (_samples.back()[1] as Vector3).distance_to(far) < MIN_STEP:
		return
	_samples.append([near, far, 0.0])
	if _samples.size() > MAX_FACETS + 1:
		_samples.pop_front()


func _draw() -> void:
	_shape.clear_surfaces()
	if _samples.size() < 2 or fade <= 0.0:
		return
	_shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in range(1, _samples.size()):
		var old: Array = _samples[index - 1]
		var new: Array = _samples[index]
		if led:
			_draw_led(old, new)
			continue
		# One flat shade to a facet (its newer edge's): the steps of the sweep show.
		var shade := Color(colour, colour.a * clampf(1.0 - float(new[2]) / fade, 0.0, 1.0))
		for corner: Vector3 in [old[0], old[1], new[1], old[0], new[1], new[0]]:
			_shape.surface_set_color(shade)
			_shape.surface_add_vertex(corner)
	_shape.surface_end()


func _draw_led(old: Array, new: Array) -> void:
	var ends: Array[Vector3] = []
	var shades: Array[Color] = []
	for sample: Array in [old, new]:
		# Gone at the tail by the time the blow lands, however short its way.
		var left: float = clampf(1.0 - float(sample[2])/minf(fade, sampling*0.95), 0.0, 1.0)
		ends.append((sample[1] as Vector3).lerp(sample[0], left))
		ends.append(sample[1])
		shades.append(Color(colour, colour.a*left*left*0.12))
		shades.append(Color(colour.lerp(Color.WHITE, 0.7*left), minf(1.0, colour.a*1.4)*left*left))
	for corner: int in [0, 1, 3, 0, 3, 2]:
		_shape.surface_set_color(shades[corner])
		_shape.surface_add_vertex(ends[corner])
