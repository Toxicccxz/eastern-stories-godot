extends Node3D

const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")

## The loose twig stays at the feet until the hand reaches it, then rides
## across in the same frame as the two hands. Only one pickup per stop.
var _basket: Node3D
var _grip: Vector3
var _elapsed := 0.0
var _stop := 0
var _dip := 0.0
var _across := 0.0


func _init(shapes: Shapes, basket: Node3D, grip: Vector3, twigs: Array) -> void:
	name = "FallenTwig"
	_basket = basket
	_grip = grip
	visible = false
	for i: int in 6:
		var at := Vector3((i % 2) * 0.09 - 0.04, -0.169 + i * 0.016, -0.123 + 0.049 * i)
		var tilt := Vector3(0, 0.43 * sin(2.4 * i), 0.14 * cos(i * 1.3))
		shapes.tilted_box(basket, at, Vector3(0.52 + 0.046 * (i % 3), 0.044, 0.044),
			twigs[i % twigs.size()], tilt)
	shapes.box(self, Vector3.ZERO, Vector3(0.53, 0.051, 0.052), twigs[0])
	shapes.tilted_box(self, Vector3(0.168, 0.015, 0.073), Vector3(0.24, 0.036, 0.042),
		twigs[1 % twigs.size()], Vector3(0, -0.78, 0))
	shapes.tilted_box(self, Vector3(-0.16, 0.025, -0.052), Vector3(0.14, 0.035, 0.039),
		twigs[2 % twigs.size()], Vector3(0, -0.99, 0))
	shapes.box(self, Vector3(0.259, 0.032, 0.163), Vector3(0.098, 0.036, 0.066), twigs.back())


func interrupt(body: Node3D) -> void:
	visible = false
	body.position.z = 0.0
	_dip = 0.0
	_across = 0.0
	_elapsed = 0.0


func gather(body: Node3D, arms: Array[Node3D], delta: float, stride: float, resting: bool) -> void:
	if resting:
		_elapsed += delta
	else:
		if _elapsed > 0.5:
			_stop += 1
		_elapsed = 0.0
	var t := _elapsed * (0.97 + 0.085 * sin(_stop * 2.4))
	var stoop := smoothstep(0.4, 0.98, t) - smoothstep(1.1, 1.66, t)
	var reach := smoothstep(1.16, 1.89, t) - smoothstep(2.12, 2.53, t)
	_dip = move_toward(_dip, stoop, delta * 4.6)
	_across = move_toward(_across, reach, delta * 4.6)

	# Shift back at the waist so the legs stay planted. Lift the basket
	# clear of the ground as the other hand goes down.
	var lean := 1.085 * _dip
	var shoulder := arms[0].position
	body.rotation = Vector3(lean, 0.09 * _across, 0.0)
	body.position.z = -0.38 * shoulder.y * sin(lean)
	arms[0].rotation = Vector3(-0.17 - 0.94 * _dip - 1.31 * _across - 0.5 * stride, 0.0, 0.83 * _across)
	arms[1].rotation = Vector3(-0.72 - lean - 0.72 * _dip - 0.39 * _across + stride * 0.19, 0.0, 0.17 - 0.59 * _across)
	_basket.basis = (body.basis * arms[1].basis).inverse()
	visible = t > 0.08 and t < 2.14
	if not visible:
		return
	var settle := smoothstep(0.08, 0.51, t)
	var lift := smoothstep(0.91, 1.075, t)
	var drop := smoothstep(1.86, 2.14, t)
	var rest := Vector3(shoulder.x, 0.048, shoulder.y * 0.60)
	rest += Vector3(-0.13, 0.21, 0.32) * (1.0 - settle)
	var hand := body.transform * arms[0].transform * _grip
	var rim := body.transform * arms[1].transform * _basket.position
	position = rest.lerp(hand, lift).lerp(rim + Vector3.DOWN * 0.21, drop)
	rotation = Vector3((1.0 - settle) * 1.7, (0.72 * sin(_stop * 1.7 + 0.4)) * (1.0 - drop), -0.47 * _across * (1.0 - drop))
	scale = Vector3.ONE * smoothstep(0.08, 0.26, t)
