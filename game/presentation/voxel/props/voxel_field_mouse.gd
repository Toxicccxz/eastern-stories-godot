extends Node3D

## A mouse noses through loose chaff. It freezes at a footfall, then scurries
## back to the loose bricks. All motion is local to the rubble it shelters in.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
var _air: VoxelAmbience
var _body := Node3D.new()
var _nose := Node3D.new()
var _feet: Array[Node3D] = []
var _tail: Array[Node3D] = []
var _forage: Vector3
var _along := 1.0
var _wait := 0.0
var _last := -1.0
var _scared := false


func build(s: Shapes, air: VoxelAmbience, offset: Array) -> void:
	name = "FieldMouse"
	_air = air
	_forage = Vector3(offset[0], 0, offset[1]) / VoxelMapGeometry.UNIT
	add_child(_body)
	_body.add_child(_nose)
	s.compact[_nose] = true
	s.compact[_body] = true
	s.box(_body, Vector3(0, 0.142, -0.03), Vector3(0.225, 0.19, 0.36), "705549")
	s.box(_body, Vector3(0, 0.217, -0.075), Vector3(0.156, 0.1, 0.203), "926f59")
	s.box(_body, Vector3(0, 0.082, 0.108), Vector3(0.18, 0.075, 0.164), "dcc5a3")
	s.box(_nose, Vector3.ZERO, Vector3(0.198, 0.157, 0.199), "98735d")
	s.box(_nose, Vector3(0, -0.026, 0.125), Vector3(0.112, 0.084, 0.1), "e5c5a7")
	s.box(_nose, Vector3(0, -0.005, 0.184), Vector3(0.047, 0.04, 0.029), "c47769")
	for side: int in [-1, 1]:
		s.box(_nose, Vector3(side * 0.091, 0.11, -0.053), Vector3(0.088, 0.099, 0.053), "84594b")
		s.box(_nose, Vector3(side * 0.089, 0.116, -0.017), Vector3(0.061, 0.066, 0.021), "eb9b87")
		s.box(_nose, Vector3(side * 0.09, 0.023, 0.085), Vector3(0.039, 0.047, 0.052), "171216:gloss")
		s.box(_nose, Vector3(side * 0.102, 0.036, 0.114), Vector3.ONE * 0.014, "fff5db")
		for end: int in [-1, 1]:
			var paw := Node3D.new()
			paw.position = Vector3(side * 0.082, 0.065, end * 0.123)
			_body.add_child(paw)
			_feet.append(paw)
			s.box(paw, Vector3(0, -0.031, 0.02), Vector3(0.055, 0.054, 0.089), "c78e73")
	var pivot := _body
	for i: int in 5:
		var link := Node3D.new()
		pivot.add_child(link)
		link.position = Vector3(0, 0.092, -0.18) if i == 0 else Vector3(0, 0, -0.117)
		var r := 0.049 - i * 0.006
		s.box(link, Vector3(0, 0, -0.059), Vector3(r, r, 0.132), "bf806d")
		pivot = link
		_tail.append(link)
	_body.position = _forage + Vector3.UP * 0.077


func _process(_delta: float) -> void:
	if not is_instance_valid(_air) or not _air.observer.is_finite():
		return
	var now := _air.clock
	var elapsed := clampf(now - _last, 0, 0.15) if _last >= 0.0 else 0.0
	_last = now
	var walker := to_local(_air.to_global(VoxelMapGeometry.point(_air.observer)))
	if not _scared and walker.distance_to(_body.position) < 3.37:
		_scared = true
		_wait = now + 0.17
	elif _scared and _along == 0.0 and walker.distance_to(_forage) > 5.5 and walker.length() > 4.5:
		_scared = false
		_wait = now + 1.9 + sin(now) * 0.51
	var running := now >= _wait and ((_scared and _along > 0) or (not _scared and _along < 1))
	if running:
		_along = move_toward(_along, 0.0 if _scared else 1.0, elapsed * (1.24 if _scared else 0.68))
	_body.visible = _along > 0
	if not _body.visible:
		return
	var stride := now * 29.0
	var side := sin(_along * PI) * 0.45
	var nod := sin(now * 6) * sin(now * 1.39)
	_body.position = _forage * _along + Vector3(0, 0.078 + (0.039 * absf(sin(stride)) if running else 0.0), side)
	var aim := atan2(_forage.x, _forage.z + cos(_along * PI) * PI * 0.45)
	_body.rotation.y = aim + (PI if _scared and running else 0.0)
	_nose.position = Vector3(0, 0.15 + (0.067 if _scared else nod * 0.042), 0.19)
	_nose.rotation = Vector3(0.13 + nod * 0.26, 0.34 * sin(now * 3.4), 0)
	for i: int in _feet.size():
		_feet[i].rotation.x = sin(stride) * (0.93 if i in [0, 3] else -0.93) if running else 0.0
	for i: int in _tail.size():
		_tail[i].rotation.y = sin(now * (18 if running else 3) - i * 0.62) * 0.28
