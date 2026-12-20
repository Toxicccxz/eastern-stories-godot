extends Node3D

## A sliding stone carried on twin bronze tracks. The stair treads hang
## from folding iron links, stacking under the lid as the way closes.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const STEPS := 9
var _lid := Node3D.new()
var _flight := Node3D.new()
var _light := Node3D.new()
var _height: float
var _travel: float
var _amount := 0.0
var _open := false
var _treads: Array[Node3D] = []


func build(s: Shapes, data: Dictionary, w: float, d: float) -> void:
	name = "FoldingStair"
	_height = float(data.get("height", 2.94))
	_travel = w + 0.14
	add_child(_lid)
	add_child(_flight)
	add_child(_light)
	var stone := String(data.get("stone", "82786d"))
	var brass := "ac834d:gloss"
	var dark := "463831"
	var centre := Vector3.UP * _height
	for side: int in [-1, 1]:
		# Wall sockets take the load. Green bronze guides line the two beams.
		var arm := centre + Vector3(side * (w * 0.5 + 0.095), -0.09, -d * 0.1)
		s.box(self, arm, Vector3(0.196, 0.23, d * 1.42), "57352b")
		s.box(self, arm + Vector3.UP * 0.12, Vector3(0.221, 0.058, d * 1.43), "8b5939")
		for row: int in 3:
			var brace := arm + Vector3(0, -0.19 - row * 0.128, -d * (0.28 + row * 0.085))
			s.box(self, brace, Vector3(0.38 - row * 0.04, 0.143, d * (0.71 - row * 0.17)), dark)
			s.box(self, brace + Vector3.BACK * d * (0.35 - row * 0.085), Vector3(0.26, 0.085, 0.076), brass)
		var bar := centre + Vector3(_travel * 0.5, 0.04, side * (d * 0.5 + 0.086))
		s.box(self, bar, Vector3(w * 2 + 0.76, 0.17, 0.195), "443b30")
		s.box(self, bar + Vector3.UP * 0.095, Vector3(w * 2 + 0.8, 0.046, 0.145), "46736b:gloss")
		for post: int in 3:
			var cap := bar + Vector3((post - 1) * _travel, 0.125, 0)
			s.box(self, cap, Vector3(0.236, 0.08, 0.214), brass)
			s.box(self, cap + Vector3.UP * 0.065, Vector3(0.104, 0.072, 0.098), dark)
	# Inset relief on the moving capstone. Broken corners expose the bed.
	var lid := Vector3.UP * (_height + 0.071)
	s.box(_lid, lid, Vector3(w, 0.174, d), stone)
	for i: int in 7:
		for j: int in 7:
			var x := absi(i - 3)
			var z := absi(j - 3)
			if x + z == 6 and i == 6:
				continue
			var at := lid + Vector3((i - 3) * w / 7.0, 0.121, (j - 3) * d / 7.0)
			var edge := maxi(x, z) == 3
			var tint := "938574" if edge else "5b5850"
			s.box(_lid, at, Vector3(w / 7.0 - 0.008, 0.082, d / 7.0 - 0.009), tint)
			if edge and (x == 0 or z == 0):
				s.box(_lid, at + Vector3.UP * 0.054, Vector3(0.091, 0.045, 0.091), brass)
	# Sheaves in relief, for the grain offerings made on the stone above.
	s.box(_lid, lid + Vector3.UP * 0.175, Vector3(0.048, 0.056, 0.94), "b7965c")
	for side: int in [-1, 1]:
		for row: int in 4:
			var ear := lid + Vector3(0.109 * side, 0.181, row * 0.173 - 0.34)
			s.box(_lid, ear, Vector3(0.148, 0.052, 0.1), "cfad6c")
			s.box(_lid, ear + Vector3(0.134 * side, 0, -0.069), Vector3(0.13, 0.058, 0.12), "af8051")
			s.box(_lid, ear + Vector3(0.221 * side, 0, -0.137), Vector3(0.072, 0.041, 0.069), "9b7543")
	# Short iron links overlap to form the two side rails.
	for i: int in STEPS:
		var step := Node3D.new()
		_flight.add_child(step)
		_treads.append(step)
		s.compact[step] = true
		s.box(step, Vector3.ZERO, Vector3(w * 0.82, 0.118, 0.285), "795338" if i % 3 else "614534")
		s.box(step, Vector3(0, 0.031, 0.133), Vector3(w * 0.81, 0.063, 0.044), "be955b")
		for side: int in [-1, 1]:
			var joint := Vector3(side * w * 0.41, 0.099, -0.055)
			s.tilted_box(step, joint, Vector3(0.084, _height / STEPS + 0.14, 0.127), "4b4540", Vector3(-0.43, 0, 0))
			s.box(step, joint + Vector3(0.026 * side, -0.093, 0.055), Vector3(0.13, 0.105, 0.119), brass)
	var lamp := OmniLight3D.new()
	lamp.position = centre * 0.5 - Vector3.UP * 0.38
	lamp.omni_range = 5.4
	lamp.light_color = Color("ffdb96")
	lamp.set_meta("day_energy", 2.27)
	lamp.set_meta("night_energy", 1.28)
	_light.add_child(lamp)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(1.0, 0.84, 0.56, 0.151)
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(1.0, 0.5)
	mat.albedo_texture = fade
	# Keep transparent light outside the solid forms' occlusion overrides.
	for k: int in 5:
		var ray := MeshInstance3D.new()
		var bar := PlaneMesh.new()
		bar.size = Vector2(0.43 + 0.113 * (k % 3), _height * 1.12)
		ray.mesh = bar
		bar.material = mat
		ray.position = Vector3((k - 2) * w * 0.17, 0, 0.38 + k * 0.079)
		ray.rotation.x = 1.16 - k * 0.039
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_light.add_child(ray)
	_pose()
	set_process(false)


func reveal(open: bool, immediate: bool) -> void:
	if immediate:
		_amount = 1.0 if open else 0.0
		_pose()
	elif _open == open:
		return
	_open = open
	set_process(not immediate)


func _process(delta: float) -> void:
	var target := 1.0 if _open else 0.0
	_amount = move_toward(_amount, target, delta / (0.66 if _open else 0.48))
	_pose()
	if _amount == target:
		set_process(false)


func _pose() -> void:
	var slide := smoothstep(0.0, 0.58, _amount)
	_lid.position.x = _travel * slide
	_light.visible = slide > 0.12
	_light.scale.x = maxf(0.01, slide)
	_light.position.x = (slide - 1.0) * _travel * 0.5
	_light.position.y = _height * 0.5
	_flight.visible = _amount > 0.28
	var spread := smoothstep(0.28, 1.0, _amount)
	for i: int in _treads.size():
		var t := (i + 1.0) / STEPS
		var step := _treads[i]
		step.position = Vector3(0, _height - 0.117 - (_height - 0.26) * t * spread, -0.55 + t * 1.52 * spread)
		step.scale.y = maxf(0.05, spread)
