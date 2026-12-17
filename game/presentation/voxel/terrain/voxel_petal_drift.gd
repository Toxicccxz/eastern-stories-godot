extends MultiMeshInstance3D

## Narrow drifts of fallen leaves on level ground. A shoe pushes aside only the
## pieces it touches. Once they have turned over and landed they stay there.
const STEP := 0.24
const REACH := 0.72

class Flight:
	var drift: Vector3
	var lift: float
	var duration: float
	var age := 0.0

var _random := RandomNumberGenerator.new()
var _rest: Array[Transform3D] = []
var _flying: Dictionary[int, Flight] = {}
var _last := Vector3.INF


func scatter(data: Dictionary) -> void:
	_random.seed = 127
	var colors: Array = data["colors"]
	var points := PackedVector3Array()
	# Each run is [x, y, end x, end y, spread, clusters] in map pixels.
	for run: Array in data["runs"]:
		var a := VoxelMapGeometry.point(Vector2(run[0], run[1]))
		var b := VoxelMapGeometry.point(Vector2(run[2], run[3]))
		var radius := float(run[4]) / VoxelMapGeometry.UNIT
		for i: int in int(run[5]):
			var centre := a.lerp(b, _random.randf())
			centre += Vector3.RIGHT.rotated(Vector3.UP, TAU * _random.randf()) * radius * _random.randf()
			var reach := radius * _random.randf_range(0.08, 0.46)
			for j: int in _random.randi_range(2, 6):
				var offset := Vector3.RIGHT.rotated(Vector3.UP, _random.randf() * TAU)
				var at := centre + offset * reach * _random.randf()
				at.y = _random.randf_range(0.059, 0.081)
				points.append(at)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = BoxMesh.new()
	batch.instance_count = points.size()
	for i: int in points.size():
		var size := Vector3(_random.randf_range(0.09, 0.18), 0.025, _random.randf_range(0.07, 0.14))
		var turn := Basis(Vector3.UP, _random.randf() * TAU)
		_rest.append(Transform3D(turn.scaled_local(size), points[i]))
		batch.set_instance_transform(i, _rest[i])
		batch.set_instance_color(i, Color(colors[_random.randi_range(0, colors.size()-1)]).srgb_to_linear())
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.98
	material.metallic_specular = 0.06
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = batch


func advance(delta: float, foot: Vector3, wind: VoxelWind, wet: float) -> void:
	if not _last.is_finite() or foot.distance_squared_to(_last) > 2.25:
		_last = foot
	elif foot.distance_squared_to(_last) >= STEP * STEP:
		_scuff(foot, (foot - _last).normalized(), wind, wet)
		_last = foot
	if _flying.is_empty():
		return
	for i: int in _flying.keys():
		var f := _flying[i]
		f.age += delta
		var t := minf(f.age / f.duration, 1.0)
		var rise := 4.0 * t * (1.0 - t)
		var at := _rest[i].origin + f.drift * (t * (2.0 - t)) + Vector3.UP * f.lift * rise
		var roll := Basis(Vector3.UP, t * 2.4) * Basis(Vector3.RIGHT, TAU * t)
		var pose := Transform3D(roll * _rest[i].basis, at)
		multimesh.set_instance_transform(i, pose)
		if t >= 1.0:
			_rest[i] = pose
			_flying.erase(i)


func _scuff(foot: Vector3, heading: Vector3, wind: VoxelWind, wet: float) -> void:
	var breeze := Vector3(wind.direction.x, 0, wind.direction.y) * wind.at(foot)
	for i: int in _rest.size():
		var offset := _rest[i].origin - foot
		if offset.length_squared() > REACH * REACH or _flying.has(i):
			continue
		offset.y = 0.0
		if offset.dot(heading) < 0.0:
			continue
		# Rain weighs the petals down. The wettest ones stick to the stone.
		if _random.randf() < wet * 0.8:
			continue
		var f := Flight.new()
		f.lift = _random.randf_range(0.22, 0.85) * (1.0 - wet * 0.81)
		f.duration = sqrt(f.lift) * 0.84
		f.drift = (offset.normalized() + heading * 0.35 + breeze) * f.lift * 1.6
		_flying[i] = f
