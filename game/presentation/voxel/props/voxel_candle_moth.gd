extends Node3D

## A moth resting on an old wax shelf. A passing footstep lifts it into
## the light. It skirts the wick and settles again when the way is clear.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
var _air: VoxelAmbience
var _body := Node3D.new()
var _wings: Array[Node3D] = []
var _phase: float
var _lift := 0.0
var _near := false
var _return_at := 0.0
var _last := -1.0


func build(s: Shapes, air: VoxelAmbience, tint: String) -> void:
	name = "CandleMoth"
	_air = air
	_phase = Shapes.spot_rng((get_parent() as Node3D).position, 267).randf() * TAU
	add_child(_body)
	s.compact[_body] = true
	s.box(_body, Vector3.ZERO, Vector3(0.04, 0.038, 0.144), "71412c")
	s.box(_body, Vector3(0, 0.011, 0.065), Vector3(0.051, 0.043, 0.046), "f7dc93")
	for side: int in [-1, 1]:
		var wing := Node3D.new()
		_body.add_child(wing)
		_wings.append(wing)
		s.compact[wing] = true
		s.box(wing, Vector3(side * 0.085, 0, 0.024), Vector3(0.16, 0.024, 0.113), tint)
		s.box(wing, Vector3(side * 0.064, 0, -0.052), Vector3(0.093, 0.021, 0.065), "c68e48")
		s.box(wing, Vector3(side * 0.127, 0, 0.009), Vector3(0.033, 0.034, 0.044), "985320")
		s.box(wing, Vector3(side * 0.169, 0, 0.043), Vector3(0.04, 0.021, 0.084), "ffe9af")


func _process(_delta: float) -> void:
	if not is_instance_valid(_air) or not _air.observer.is_finite():
		return
	var now := _air.clock
	var dt := clampf(now - _last, 0.0, 0.15) if _last >= 0 else 0.0
	_last = now
	var visitor := to_local(_air.to_global(VoxelMapGeometry.point(_air.observer)))
	# The draft passes even when the visitor stays by the light.
	var distance := Vector2(visitor.x, visitor.z).length_squared()
	if not _near and distance < 9.0:
		_near = true
		_return_at = now + 2.37 + 0.56 * sin(_phase + now)
	elif distance > 16.0:
		_near = false
	var rising := now < _return_at
	_lift = move_toward(_lift, 1.0 if rising else 0.0, dt * (2.14 if rising else 0.82))
	var t := now + _phase
	var flight := smoothstep(0.0, 1.0, _lift)
	var arc := t * 3.3 + 0.38 * sin(t * 1.81)
	# The outer arc always passes in front of the flame, within the arch.
	var orbit := Vector3(0.32 + 0.68 * sin(arc), 0.65 + 0.21 * sin(t * 5.43), 0.52 + 0.26 * cos(arc))
	_body.position = orbit * flight + Vector3.BACK * (sin(flight * PI) * 0.28)
	var heading := atan2(0.68 * cos(arc), -0.26 * sin(arc)) if _lift > 0.25 else 0.0
	var yaw := lerp_angle(_body.rotation.y, heading, 1.0 - exp(-20.0 * dt))
	_body.rotation = Vector3(-0.28 * flight, yaw, -0.33 * sin(arc) * flight)
	var beat := lerpf(1.14 + 0.12 * sin(t * 2.14), 0.29 + 0.91 * sin(t * 43.0), flight)
	_wings[0].rotation.z = -beat
	_wings[1].rotation.z = beat
