extends Node3D

## A small colony on the underside of a shelf. One shuffles first and
## wakes its neighbours. They settle even if the visitor stays by the wall.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
var _air: VoxelAmbience
var _bats: Array[Node3D] = []
var _wings: Array[Node3D] = []
var _start := -10.0
var _alert := false


static func hang(s: Shapes, root: Node3D, w: float, d: float, look: Dictionary, air: VoxelAmbience) -> void:
	var height := float(look["height"])
	var ledge := Vector3.UP * height
	var stone: Array = look["colors"]
	var n := maxi(1, int(look["bats"]))
	var colony := new()
	colony.name = "BatRoost"
	root.add_child(colony)
	colony.position = ledge
	colony._air = air
	var rng := Shapes.spot_rng(root.position, 124)
	var step := w / n
	for i: int in n:
		var x := step * (i - (n - 1) * 0.5)
		var drop := rng.randf_range(0.0, 0.24)
		var lip := Vector3(x, -drop, rng.randf_range(0.30, 0.48) * d)
		for part: int in 4:
			var span := step * 0.25
			var reach := lip.z + rng.randf_range(-0.18, 0.09)
			var base := Vector3(x + (part - 1.5) * span, -drop, reach)
			for layer: int in 3:
				var depth := reach + (0.55 - layer * 0.128) * d
				var at := base + Vector3(0, layer * 0.137, depth * 0.5 - reach - d * 0.55)
				s.box(root, ledge + at, Vector3(span, 0.145, depth), stone[(part + layer + i) % stone.size()])
		colony._make_bat(s, lip + Vector3(0, -0.067, -0.013), rng.randf_range(1.06, 1.34))
	colony.set_process(air != null)
	colony._pose(8.0)


func _make_bat(s: Shapes, feet: Vector3, size: float) -> void:
	var bat := Node3D.new()
	bat.position = feet
	bat.scale = Vector3.ONE * size
	add_child(bat)
	_bats.append(bat)
	for side: int in [-1, 1]:
		var wing := Node3D.new()
		bat.add_child(wing)
		_wings.append(wing)
		wing.position = Vector3(side * 0.085, -0.305, 0.012)
		s.box(wing, Vector3(side * 0.085, 0.124, 0), Vector3(0.17, 0.31, 0.091), "292634")
		s.box(wing, Vector3(side * 0.22, 0.184, 0), Vector3(0.10, 0.25, 0.086), "3a3041")
		s.box(wing, Vector3(side * 0.297, 0.24, 0), Vector3(0.063, 0.164, 0.08), "564354")
		s.box(wing, Vector3(side * 0.09, -0.025, 0.04), Vector3(0.189, 0.045, 0.054), "7c6154")
		s.box(bat, Vector3(side * 0.07, -0.456, 0.039), Vector3(0.055, 0.126, 0.084), "815745")
		s.box(bat, Vector3(side * 0.061, -0.39, 0.113), Vector3(0.03, 0.036, 0.031), "e4a762")
	s.box(bat, Vector3(0, -0.19, 0), Vector3(0.173, 0.382, 0.154), "412932")
	s.box(bat, Vector3(0, -0.36, 0.015), Vector3(0.20, 0.16, 0.173), "241f2a")
	s.box(bat, Vector3(0, -0.35, 0.119), Vector3(0.077, 0.056, 0.061), "996457")


func _process(_delta: float) -> void:
	if not is_instance_valid(_air):
		return
	var local := _air.to_local(global_position)
	var distance := Vector2(local.x, local.z).distance_to(_air.observer / VoxelMapGeometry.UNIT)
	if distance > 6.4:
		_alert = false
	elif distance < 4.9 and not _alert:
		_start = _air.clock
		_alert = true
	if not _air._watching or _air._seen(local, 2.1):
		_pose(_air.clock - _start)


func _pose(elapsed: float) -> void:
	for i: int in _bats.size():
		var bat := _bats[i]
		var t := elapsed - 0.23 * i
		var stir := smoothstep(0.0, 0.31, t) * (1.0 - smoothstep(0.54, 1.57, t))
		bat.rotation.z = sin(t * 12.3) * stir * 0.17
		for j: int in 2:
			var side := j * 2 - 1
			var open := stir * (0.91 + 0.24 * sin(t * (16.3 + i) + j * 0.47))
			_wings[i * 2 + j].rotation.z = side * (0.67 - open)
