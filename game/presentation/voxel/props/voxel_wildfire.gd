extends MultiMeshInstance3D

## A bed of fire. The draught pulls up a different curl from each coal.
## The outer flame cools as it rises. A shorter, much hotter fork opens
## towards the viewer on the south side of the tongue.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const STEPS := 8
const CORE := 5

var _air: VoxelAmbience
var _centre: Vector3
var _span: Vector3
var _last := -1.0
var _feet := PackedVector3Array()
var _phases := PackedVector3Array()


func build(air: VoxelAmbience, span: Vector3, count: int, colors: Array) -> void:
	_air = air
	_span = span
	_centre = (get_parent() as Node3D).position
	var rng := Shapes.spot_rng(_centre)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 1.0
	paint.emission_enabled = true
	paint.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	paint.emission = Color.WHITE
	paint.emission_energy_multiplier = 1.55
	var cube := BoxMesh.new()
	material_override = paint
	var batch := MultiMesh.new()
	batch.mesh = cube
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.instance_count = count * (STEPS + CORE + 1)
	batch.custom_aabb = AABB(Vector3(-span.x, 0, -span.z), span * Vector3(2, 1.4, 2)).grow(0.5)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = batch
	var rim := Color(String(colors[0]).get_slice(":", 0))
	var orange := Color(String(colors[1]).get_slice(":", 0))
	var heart := Color(String(colors[2]).get_slice(":", 0))
	var turn := rng.randf() * TAU
	var slot := 0
	for i: int in count:
		var angle := turn + i * 2.4
		var radius := sqrt(float(i) / count)
		_feet.append(Vector3(cos(angle), 0, sin(angle)) * span * radius * 0.41)
		var height := 1.0 if i == 0 else rng.randf_range(0.63, 1.1) * (1.0 - radius * 0.54)
		_phases.append(Vector3(rng.randf() * TAU, rng.randf_range(5.7, 9.1), height))
		for j: int in STEPS:
			var y := float(j) / STEPS
			var tint := orange.lerp(rim, clampf(y * y + radius * 0.13 + rng.randf_range(-0.13, 0.07), 0.0, 1.0))
			batch.set_instance_color(slot, tint.srgb_to_linear())
			slot += 1
			if j < CORE:
				batch.set_instance_color(slot, heart.lerp(orange, y * 1.25).srgb_to_linear())
				slot += 1
		batch.set_instance_color(slot, heart.lerp(orange, rng.randf()).srgb_to_linear())
		slot += 1
	_curl(0.0)


func _process(_delta: float) -> void:
	if not is_instance_valid(_air) or not is_visible_in_tree() or not _air._seen(_centre, _span.length()):
		return
	var frame := floorf(_air.clock * 30.0)
	if frame != _last:
		_last = frame
		_curl(frame / 30.0)


func _curl(clock: float) -> void:
	var wind := Vector3.RIGHT * (0.11 + 0.09 * sin(clock * 1.91 + _centre.x))
	if _air != null:
		wind += Vector3(_air.wind_heading.x, 0, _air.wind_heading.y) * _air.wind_blow * 0.2
	var slot := 0
	for i: int in _feet.size():
		var phase := _phases[i]
		var t := clock * phase.y + phase.x
		var h := _span.y * phase.z * (0.91 + 0.12 * sin(t) + 0.08 * sin(t * 2.23))
		var foot := _feet[i] + Vector3.UP * 0.07
		var base := minf(_span.x, _span.z) * (0.18 + 0.22 * phase.z)
		var bottom := foot
		for j: int in STEPS:
			var u := (j + 1.0) / STEPS
			var y := u + 0.32 * u * (1.0 - u)
			var wave := t - y * 6.9
			var lean := wind * y + Vector3(sin(wave), 0, cos(wave * 0.83)) * 0.11
			var top := foot + (Vector3.UP + lean) * (h * y)
			var axis := top - bottom
			var bend := Basis(Quaternion(Vector3.UP, axis.normalized()))
			var width := base * (1.13 - y) * (1.0 + 0.16 * sin(wave * 1.3))
			var size := Vector3(width, axis.length() * 1.25, width * 0.87)
			var mid := (bottom + top) * 0.5
			multimesh.set_instance_transform(slot, Transform3D(bend.scaled_local(size), mid))
			slot += 1
			if j < CORE:
				var streak := size * Vector3(0.83 - 0.68 * y, 1.01, 0.6 - 0.51 * y)
				var front := mid + bend * Vector3(0.1 * sin(wave), 0, 0.46) * width
				multimesh.set_instance_transform(slot, Transform3D(bend.scaled_local(streak), front))
				slot += 1
			bottom = top
		# Chips of glowing ash lift out, break away and burn down in the wind.
		var life := fposmod(t * 0.113, 1.0)
		var spark := foot + (wind + Vector3.UP) * (_span.y * (0.32 * phase.z + life))
		spark += Vector3(sin(t), 0, cos(t * 0.7)) * (0.16 + 0.14 * life)
		var fleck := Vector3(0.055, 0.101, 0.054) * (1.0 - life * 0.94)
		multimesh.set_instance_transform(slot, Transform3D(Basis(Vector3.BACK, t).scaled_local(fleck), spark))
		slot += 1
