extends RefCounted

## Small work in progress on a table. All dimensions follow the tabletop passed
## by the room or the furnishing, never another prop's world position.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")


static func toys(s: Shapes, root: Node3D, top: float, w: float, d: float) -> void:
	# Painted clay. Wide brows, white muzzle, turned-up black tail and a bib.
	var at := Vector3(-w * 0.215, top, 0)
	var black := "382623"
	var ochre := "f1a02c"
	s.box(root, at + Vector3(0, 0.186, -0.04), Vector3(0.32, 0.235, 0.445), ochre)
	for i: int in 3:
		s.box(root, at + Vector3(0, 0.226, -0.193 + i * 0.102), Vector3(0.336, 0.162, 0.04), black)
	s.box(root, at + Vector3(0, 0.31, -0.275), Vector3(0.077, 0.26, 0.073), black)
	s.box(root, at + Vector3(0.045, 0.448, -0.275), Vector3(0.16, 0.069, 0.071), ochre)
	s.box(root, at + Vector3(0, 0.17, 0.185), Vector3(0.31, 0.152, 0.05), "cd3121")
	s.box(root, at + Vector3(0, 0.365, 0.131), Vector3(0.475, 0.295, 0.29), "f67d22")
	for side: int in [-1, 1]:
		for foot: float in [-0.159, 0.114]:
			s.box(root, at + Vector3(side * 0.111, 0.062, foot), Vector3(0.124, 0.12, 0.129), "ffe3a0")
		var ear := at + Vector3(side * 0.18, 0.534, 0.106)
		s.box(root, ear, Vector3(0.125, 0.135, 0.11), black)
		s.box(root, ear + Vector3(0, 0, 0.035), Vector3(0.077, 0.086, 0.073), "eb4931")
		var eye := at + Vector3(side * 0.124, 0.394, 0.287)
		s.box(root, eye, Vector3(0.137, 0.126, 0.039), "fff0c6")
		s.box(root, eye + Vector3(-side * 0.015, 0, 0.025), Vector3(0.068, 0.08, 0.023), black)
		s.box(root, eye + Vector3(-side * 0.035, 0.022, 0.039), Vector3(0.025, 0.03, 0.01), "fffcec")
		s.box(root, eye + Vector3(-side * 0.047, -0.111, 0.008), Vector3(0.14, 0.084, 0.098), "fff0b9")
		for i: int in 2:
			s.box(root, at + Vector3(side * 0.24, 0.312 + i * 0.09, 0.077), Vector3(0.018, 0.04, 0.198), black)
	for i: int in 3:
		s.box(root, at + Vector3(0, 0.519, 0.062 + 0.08 * i), Vector3(0.142, 0.017, 0.032), black)
	s.box(root, at + Vector3(0, 0.52, 0.139), Vector3(0.032, 0.018, 0.216), black)
	s.box(root, at + Vector3(0, 0.339, 0.35), Vector3(0.09, 0.062, 0.055), "ad2d20")
	for i: int in 2:
		var doll := Vector3(w * (0.008 + 0.116 * i), top, d * 0.225)
		s.box(root, doll + Vector3.UP * 0.082, Vector3(0.162, 0.16, 0.15), ["bb3522", "337889"][i])
		s.box(root, doll + Vector3.UP * 0.21, Vector3(0.12, 0.12, 0.12), "efc98b")
		s.box(root, doll + Vector3.UP * 0.28, Vector3(0.136, 0.055, 0.133), black)
	# A little wooden sabre, blunt end toward the dolls.
	var h := Vector3(w * 0.303, top + 0.034, -d * 0.22)
	var turn := Vector3(0, -0.53, 0)
	s.tilted_box(root, h, Vector3(0.069, 0.063, 0.32), "8f4825", turn)
	s.tilted_box(root, h + Vector3(-0.063, 0.014, 0.11), Vector3(0.283, 0.095, 0.061), "dda44c", turn)
	s.tilted_box(root, h + Vector3(-0.204, 0, 0.36), Vector3(0.117, 0.046, 0.515), "edc079", turn)


static func cut_flowers(s: Shapes, root: Node3D, top: float, w: float, d: float) -> void:
	# A bunch in a crock and another half-wrapped in paper, with thread and shears.
	var jar := Vector3(-w * 0.29, top, -0.06)
	s.box(root, jar + Vector3.UP * 0.215, Vector3(0.34, 0.426, 0.34), "266361")
	s.box(root, jar + Vector3.UP * 0.448, Vector3(0.246, 0.097, 0.246), "48857b")
	s.box(root, jar + Vector3.UP * 0.516, Vector3(0.295, 0.06, 0.29), "a6c5a0")
	for i: int in 7:
		var a := i * TAU / 7
		var offset := Vector3(0.286 * cos(a), 0.34 + (i % 3) * 0.104, 0.256 * sin(a))
		var neck := jar + Vector3.UP * 0.5
		var stem := Basis.looking_at(offset)
		s.tilted_box(root, neck + offset * 0.5, Vector3(0.025, 0.023, offset.length()), "7e9947", stem.get_euler())
		s.tilted_box(root, neck + offset * 0.73, Vector3(0.093, 0.045, 0.238), "5f8838", Vector3(0.4, -a + PI / 2, 0))
		_bloom(s, root, neck + offset, i)
	var fold := Vector3(w * 0.135, top, d * 0.085)
	s.tilted_box(root, fold + Vector3.UP * 0.014, Vector3(0.877, 0.021, 0.48), "d2ad71", Vector3(0, -0.15, 0))
	for i: int in 4:
		var stem := fold + Vector3(-0.04, 0.04 + i * 0.012, 0.077 * (i - 2))
		s.box(root, stem, Vector3(0.734, 0.028, 0.025), "6d823b")
		_bloom(s, root, stem + Vector3(-0.354 + (i % 2) * 0.123, 0.068, (i - 2) * 0.035), i + 2)
	s.box(root, fold + Vector3(0.13, 0.082, -0.03), Vector3(0.08, 0.063, 0.334), "ab4934")
	var shears := Vector3(w * 0.31, top + 0.028, -d * 0.3)
	for side: int in [-1, 1]:
		s.tilted_box(root, shears, Vector3(0.34, 0.03, 0.037), "939794", Vector3(0, side * 0.31, 0))
		s.box(root, shears + Vector3(0.18, 0, side * 0.058), Vector3(0.089, 0.042, 0.079), "663623")


static func _bloom(s: Shapes, root: Node3D, at: Vector3, i: int) -> void:
	var tint: String = ["c93931", "fa9a72", "e96453", "fff4bc", "f6cf71"][i % 5]
	s.box(root, at, Vector3(0.224, 0.128, 0.112), tint)
	s.box(root, at, Vector3(0.131, 0.137, 0.21), tint)
	s.box(root, at + Vector3.UP * 0.072, Vector3(0.08, 0.052, 0.083), "fbb438")
