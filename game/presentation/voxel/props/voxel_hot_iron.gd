extends Node3D

## A smith's workpiece and the instant the hammer meets it. Resting,
## talking or simply passing an anvil never starts a shower of sparks.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const FLIGHT := 0.47

var _light := OmniLight3D.new()
var _flecks: Array[Node3D] = []
var _velocity: Array[Vector3] = []
var _time := FLIGHT
var _vary: RandomNumberGenerator


func build(s: Shapes, block: Node3D) -> void:
	name = "HotShoe"
	block.add_child(self)
	_vary = Shapes.spot_rng(block.global_position, 38)
	# Iron straps and nail heads on a pollarded stump.
	for i: int in 7:
		var z := (i - 3) * 0.125
		var width := 0.9 - maxi(absi(i - 3) - 1, 0) * 0.17
		s.box(block, Vector3(0, 0.29, z), Vector3(width, 0.58, 0.125), Shapes.tinted("68311c", _vary, 0.08))
	for h: float in [0.16, 0.47]:
		s.box(block, Vector3(0, h, 0), Vector3(0.95, 0.074, 0.76), "38292b")
		for x: float in [-0.29, 0, 0.29]:
			s.box(block, Vector3(x, h, 0.39), Vector3(0.046, 0.046, 0.044), "c18e58")
	s.box(block, Vector3(0, 0.63, 0.14), Vector3(0.91, 0.13, 0.66), "423c3f")
	s.box(block, Vector3(0, 0.75, 0.14), Vector3(0.6, 0.19, 0.5), "584950")
	s.box(block, Vector3(0, 0.89, 0.14), Vector3(1.05, 0.16, 0.72), "75707b:gloss")
	for j: int in 3:
		s.box(block, Vector3(-0.59 - 0.13*j, 0.9, 0.14), Vector3(0.13, 0.14 - 0.035*j, 0.44 - 0.13*j), "746270")
	s.box(block, Vector3(0, 0.98, 0.14), Vector3(1.05, 0.032, 0.72), "ada09d:gloss")
	# A freshly forged sabre cooling along the back of the anvil.
	for j: int in 11:
		var curl := maxi(j - 6, 0)
		var z := -0.08 - curl*curl*0.008
		var heat: String = ["a64122", "d85415", "fb851e:glow", "ffbc44:glow"][mini(j/3, 3)]
		s.box(block, Vector3(0.42 - 0.112*j, 1.034, z), Vector3(0.112, 0.059, 0.126 - curl*0.018), heat)
	s.box(block, Vector3(0.585, 1.036, -0.08), Vector3(0.25, 0.05, 0.042), "512d24")
	position = Vector3(0.14, 1.04, 0.36)
	for side: float in [-1.0, 1.0]:
		s.box(self, Vector3(0.156*side, 0, -0.13), Vector3(0.08, 0.08, 0.29), "ff7319:glow")
		s.box(self, Vector3(0.104*side, 0, 0.037), Vector3(0.112, 0.084, 0.089), "ffa82c:glow")
	s.box(self, Vector3(0, 0, 0.067), Vector3(0.134, 0.084, 0.082), "ffdb61:glow")
	_light.position.y = 0.29
	_light.light_color = Color("ff7020")
	_light.light_energy = 0.46
	_light.set_meta(&"own_energy", true)
	_light.omni_range = 2.15
	add_child(_light)
	for i: int in 13:
		var flake := Node3D.new()
		add_child(flake)
		flake.hide()
		var size := _vary.randf_range(0.031, 0.058)
		s.box(flake, Vector3.ZERO, Vector3(size, size, 2.7*size), "ffe478:glow" if i%3 else "ff7912:glow")
		_flecks.append(flake)
		_velocity.append(Vector3.ZERO)
	set_process(false)


func strike() -> void:
	_time = 0.0
	for i: int in _flecks.size():
		var a := _vary.randf_range(0.0, TAU)
		var v := _vary.randf_range(1.45, 3.35)
		_velocity[i] = Vector3(sin(a)*v, _vary.randf_range(1.04, 3.45), cos(a)*v)
		_flecks[i].show()
	set_process(true)
	_process(0.0)


func _process(delta: float) -> void:
	_time = minf(_time + delta, FLIGHT)
	_light.light_energy = 0.46 + 5.6 * pow(maxf(1.0 - _time*6.0, 0.0), 2.0)
	for i: int in _flecks.size():
		var flake := _flecks[i]
		flake.position = _time * (_velocity[i] + Vector3.DOWN * (9.8*_time))
		flake.visible = _time < FLIGHT and flake.position.y > -0.92
		if flake.visible:
			flake.basis = Basis.looking_at(_velocity[i] + Vector3.DOWN * (19.6*_time)).scaled(Vector3.ONE * (1.0 - 0.8*_time/FLIGHT))
	if _time >= FLIGHT:
		set_process(false)
