extends RefCounted

## Hooded figures gathered by a hearth, or pale figures moving in single
## file through mist. Solid cloaks share the normal room batches. The entire
## procession, including hems and sleeves, travels on the GPU.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
enum Pose { HOODED, WEEPING, BOWED, LOOKING_BACK }

var _shapes: Shapes
var _root: Node3D
var _ghostly: bool
var _pose: Transform3D
var _gait: Color
var _bricks: Array[Transform3D] = []
var _tints := PackedColorArray()
var _motion := PackedColorArray()


func build(shapes: Shapes, root: Node3D, look: Dictionary, w: float, d: float) -> void:
	_shapes = shapes
	_root = root
	_ghostly = bool(look.get("ghostly", false))
	var random := Shapes.spot_rng(root.position, 372)
	var span := maxf(w, d)
	var count := int(look.get("count", maxi(1, floori(span / 0.7))))
	var along := Vector3.RIGHT if w >= d else Vector3.BACK
	var cloak := Color(String(look.get("cloak", "1e1c22")))
	var face := Color(String(look.get("face", "0a0a0c")))
	# Break the file into small groups separated by a longer pause.
	var starts := PackedFloat32Array()
	var distance := 0.0
	var gap := random.randi_range(1, 2)
	for i: int in count:
		starts.append(distance)
		distance += random.randf_range(0.87, 1.14)
		if i == gap:
			distance += random.randf_range(1.1, 1.85)
			gap += random.randi_range(2, 4)
	var first := random.randf()
	for i: int in count:
		var lean := float(look.get("lean", 0.08)) * sin(i * 1.3 + 0.4)
		var yaw := random.randf_range(-0.2, 0.2)
		var at := Vector3.ZERO
		var pose := Pose.HOODED
		var size := Vector3(1.0, random.randf_range(0.84, 1.04), 1.0)
		if _ghostly:
			pose = random.randi_range(Pose.HOODED, Pose.LOOKING_BACK) as Pose
			var breadth := minf(w,d) * 0.25
			var across := random.randf_range(-breadth, breadth)
			at = Vector3(along.z, 0, -along.x) * across
			at.y = random.randf_range(-0.52, 0.07)
			size.x = random.randf_range(0.72, 1.12)
			size.y = random.randf_range(0.71, 1.07)
			yaw += atan2(along.x, along.z) + random.randf_range(-0.39, 0.39)
			_gait = Color(first + starts[i] / distance, random.randf(), 0.0, across)
		else:
			# Lean into the circle by the fire. Leave a gap between shoulders.
			at = along * ((i + 0.5) / count - 0.5) * span
			at.z += 0.075 * cos(i * 1.8)
			yaw -= 0.78 * at.x / span
		_pose = Transform3D(Basis.from_euler(Vector3(0,yaw,lean)).scaled_local(size), at)
		_robe(cloak.darkened(random.randf_range(0.0,0.19)), face, pose, random)
	if _ghostly and not _bricks.is_empty():
		_procession(along, span, float(look.get("pace",0.6)), cloak)


func _robe(cloth: Color, face: Color, pose: Pose, random: RandomNumberGenerator) -> void:
	var fold := cloth.darkened(0.35)
	var edge := cloth.lightened(0.29 if _ghostly else 0.12)
	# Flared hem and pleats. Some hems trail behind as they dissolve.
	_box(Vector3(0,0.27,-0.04), Vector3(0.54,0.54,0.43), fold)
	_box(Vector3(0,0.62,0), Vector3(0.48,0.36,0.4), cloth)
	for i: int in 3:
		var length := random.randf_range(0.59,0.87)
		_box(Vector3((i-1)*0.156,0.93-length*0.5,-0.214), Vector3(0.105,length,0.08), cloth, 0.18)
	if pose == Pose.BOWED:
		var waist := Vector3.UP * 0.76
		var bend := Basis(Vector3.RIGHT, 0.55)
		_pose *= Transform3D(bend, waist - bend * waist)
	elif pose == Pose.LOOKING_BACK:
		_gait.g -= 1.0 # marked for the shader to turn, from the waist up
	_box(Vector3(0,0.97,0.045), Vector3(0.46,0.46,0.39), cloth, 0.13)
	_box(Vector3(0,1.21,0.067), Vector3(0.59,0.18,0.44), cloth, 0.18)
	_box(Vector3(0,1.31,0.084), Vector3(0.51,0.09,0.41), edge, 0.18)
	# Cuffs drawn up over the eyes, one face buried in a sleeve, or arms trailing.
	for side: int in [-1, 1]:
		var raised := pose == Pose.WEEPING or (pose == Pose.BOWED and side == 1)
		var centre := Vector3(0.274*side,1.28 if raised else 0.935,0.245 if raised else 0.115)
		var pitch := -2.13 if raised else (0.42 if pose == Pose.BOWED else -0.28)
		var swing := 0.0 if raised else float(side)
		_box(centre, Vector3(0.148,0.58,0.245), cloth, pitch, swing)
		_box(centre+Vector3(0,-0.24*cos(pitch),-0.24*sin(pitch)), Vector3(0.165,0.04,0.26), edge, pitch, swing)
	var bow := random.randf_range(0.11,0.25)
	if pose == Pose.HOODED:
		_box(Vector3(0,1.45,bow), Vector3(0.43,0.38,0.46), cloth, bow)
		_box(Vector3(0,1.66,bow+0.02), Vector3(0.33,0.09,0.35), edge, bow)
		_box(Vector3(0,1.565,bow+0.245), Vector3(0.4,0.083,0.135), edge, bow)
		_box(Vector3(0,1.407,bow+0.218), Vector3(0.265,0.24,0.062), face, bow)
	else:
		_box(Vector3(0,1.49,bow), Vector3(0.36,0.39,0.36), fold, bow)
		_box(Vector3(0,1.434,bow+0.158), Vector3(0.31,0.27,0.11), edge, bow)
		if pose == Pose.BOWED:
			_box(Vector3(0,1.73,bow-0.06), Vector3(0.21,0.16,0.18), fold)
			_box(Vector3(0,1.65,bow-0.06), Vector3(0.23,0.05,0.19), edge)
		else:
			for side: int in [-1, 1]:
				_box(Vector3(side*0.168,1.23,bow-0.18), Vector3(0.112,0.77,0.15), fold, 0.42)


func _box(at: Vector3, size: Vector3, tint: Color, pitch: float = 0.0, swing: float = 0.0) -> void:
	var piece := _pose * Transform3D(Basis(Vector3.RIGHT, pitch).scaled_local(size), at)
	if _ghostly:
		_bricks.append(piece)
		_tints.append(tint.srgb_to_linear())
		_motion.append(Color(_gait.r, _gait.g, swing, _gait.a))
	else:
		_shapes._instance(_root, piece, tint.to_html(false), _shapes.cube)


func _procession(along: Vector3, span: float, pace: float, cloak: Color) -> void:
	var multi := MultiMesh.new()
	multi.mesh = _shapes.cube
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.use_colors = true
	multi.instance_count = _bricks.size()
	for i: int in _bricks.size():
		multi.set_instance_transform(i, _bricks[i])
		multi.set_instance_color(i, _tints[i])
		multi.set_instance_custom_data(i, _motion[i])
	var direction := _root.basis * along
	var material := ShaderMaterial.new()
	material.shader = preload("res://presentation/voxel/shaders/procession.gdshader")
	material.set_shader_parameter("lane", Vector4(direction.x, direction.z, span, _root.position.y))
	material.set_shader_parameter("origin", Vector2(_root.position.x, _root.position.z))
	material.set_shader_parameter("shroud", cloak)
	material.set_shader_parameter("pace", pace)
	var file := MultiMeshInstance3D.new()
	file.multimesh = multi
	file.material_override = material
	file.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The CPU sees the bricks only at the midpoint. Keep the ends in view.
	var extent := along * span * 0.5 + Vector3(1.1,1.8,1.1)
	multi.custom_aabb = AABB(Vector3.UP * 0.65 - extent, extent * 2.0)
	_root.add_child(file)
