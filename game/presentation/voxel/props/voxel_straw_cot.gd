extends RefCounted

## A low cot with rushes pushed away from a break in the slats.
## Local grid of 32 across the furnishing, head to the north.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const WOOD: Array[String] = ["573326", "744630", "633b2a", "875436"]
const STRAW: Array[String] = ["906235", "b07c36", "cd9646", "d9af60", "f0d392"]
var _s: Shapes
var _root: Node3D
var _rng: RandomNumberGenerator


func build(s: Shapes, parent: Node3D, w: float, d: float, quilt: String) -> void:
	_s = s
	_root = parent
	_rng = Shapes.spot_rng(parent.position, 247)
	var saved := s.frame
	s.frame = saved.scaled_local(Vector3(w, minf(w, d), d) / 32.0)
	_frame()
	_slats()
	# A bank of straw at the head, a hollow where someone lay and
	# a ridge of broken stalks left against each side of the gap.
	_straw(Vector3(0, 10.5, -7.5), 10, 3.4, 0.13)
	_straw(Vector3(-6, 10.5, 0), 5, 2.2, 1.28)
	_straw(Vector3(4.7, 10.5, -0.7), 5.7, 1.8, 1.7)
	_straw(Vector3(9.2, 10.5, 6.7), 2.8, 2.6, 1.31)
	_rag(s.color(quilt))
	s.frame = saved


func _box(at: Vector3, size: Vector3, tint: String) -> void:
	_s.box(_root, at, size, tint)


func _frame() -> void:
	for side: int in [-1, 1]:
		var x := side * 13.2
		_box(Vector3(x, 8.4, 0), Vector3(2.5, 4.2, 25), "6c4028")
		_box(Vector3(x, 10.6, 0), Vector3(2.7, 0.7, 24), "996441")
		_box(Vector3(x + side * 1.26, 8.1, side * 3), Vector3(0.18, 0.7, 12), "4e3025")
		_box(Vector3(0, 8.2, x), Vector3(25, 4.4, 2.3), "5e3625")
		for end: int in [-1, 1]:
			var z := end * 13.2
			var h := 22.0 - side if end < 0 else 12.0 + side
			_box(Vector3(x, h / 2, z), Vector3(3, h, 3), WOOD[1 + side])
			_box(Vector3(x, 2.2, z), Vector3(3.1, 4.5, 3.1), "402c25")
			_box(Vector3(x, h, z), Vector3(2.8, 0.6, 2.9), "a26841")
			# Projecting tenons and a fraying hemp repair on opposite corners.
			_box(Vector3(x, 8, end * 15), Vector3(1.7, 1.8, 1.1), "ac774d")
			_box(Vector3(side * 15, 9.5, z), Vector3(1, 1.5, 1.8), "926042")
			if side != end:
				for turn: int in 3:
					_box(Vector3(x, 6.3 + turn * 0.91, z), Vector3(4.1, 0.79, 4.3), STRAW[1 + turn])
				_box(Vector3(x - side, 7.8, z + 1.98), Vector3(1.2, 1.6, 1.1), "dab773")
				_box(Vector3(x - side, 5.5, z + 1.98), Vector3(0.52, 3.7, 0.53), "b88247")
	# Stepped splinters on the broken right end of the headboard.
	_box(Vector3(0, 13.7, -13.1), Vector3(25, 5.9, 1.7), "482b21")
	for i: int in 8:
		var top: float = [20, 20.5, 20, 19, 16.5, 14, 16, 19][i]
		var x := (i - 3.5) * 3.0
		_box(Vector3(x, (top + 10) / 2, -13.1), Vector3(2.9, top - 10, 2.2), WOOD[i % 4])
		_box(Vector3(x - 0.5, top, -13.1), Vector3(1.8, 0.9, 1.9), "b6804d")
	_box(Vector3(-6.2, 20.7, -13.1), Vector3(13.5, 1.7, 3.3), "744630")
	_box(Vector3(-7, 21.6, -12.6), Vector3(8, 0.4, 1.7), "a97347")
	_box(Vector3(-1.2, 17, -11.9), Vector3(20, 1.6, 1.2), "603626")


func _slats() -> void:
	for i: int in 9:
		var z := (i - 4) * 2.6
		if i == 7:
			_box(Vector3(-7.8, 9.8, z), Vector3(9, 1.4, 2.36), WOOD[1])
			for j: int in 3:
				var length := 4.6 + j % 2 * 2.0
				_box(Vector3(12.5 - length / 2, 9.8, z - 0.8 + j * 0.8), Vector3(length, 1.4, 0.8), WOOD[2])
				_box(Vector3(12.5 - length, 9.9, z - 0.8 + j * 0.8), Vector3(0.9, 1.2, 0.74), "c28c4b")
		else:
			_box(Vector3(0, 9.8, z), Vector3(25, 1.4, 2.4), WOOD[i % 4])
			_box(Vector3(i - 4, 10.51, z + 0.66), Vector3(9, 0.15, 0.4), "a46a41")


func _straw(at: Vector3, half_width: float, height: float, yaw: float) -> void:
	var step := half_width * 2.0 / 7.0
	for strip: int in range(-3, 4):
		var h := height * (1.0 - strip * strip * 0.044) + _rng.randf_range(-0.13, 0.1)
		var base := at + Vector3.RIGHT * strip * step
		_box(base + Vector3.UP * h * 0.5, Vector3(step, h, 6), STRAW[0])
		for i: int in 5:
			var center := base + Vector3(step * _rng.randf_range(-0.48, 0.48), h + _rng.randf_range(-0.2, 0.32), _rng.randf_range(-2.9, 2.9))
			var blade := Vector3(_rng.randf_range(3.8, 7.1), 0.71, 1.42)
			var turn := Vector3(0, yaw + _rng.randf_range(-0.56, 0.56), _rng.randf_range(-0.17, 0.17))
			_s.tilted_box(_root, center, blade, STRAW[_rng.randi_range(1, 3)], turn)
			if i % 2 == 0:
				_s.tilted_box(_root, center + Vector3.UP * 0.4, blade * Vector3(1.03, 0.51, 0.32), STRAW[4], turn)


func _rag(cloth: Color) -> void:
	# A strip caught on the foot rail with a few pale warp threads still attached.
	for i: int in 5:
		var x := -10.0 + i * 2
		var length: float = [4, 5.5, 3, 4.5, 2][i]
		var tint := cloth.lightened(0.08 if i % 2 else 0.0).to_html(false)
		_box(Vector3(x, 11, 10.3), Vector3(2.1, 1.2, 9.4), tint)
		_box(Vector3(x, 11.1 - length / 2, 14.8), Vector3(2, length, 1.2), tint)
		_box(Vector3(x, 11.68, 12.7), Vector3(2.1, 0.3, 0.77), "bb8a59")
		_box(Vector3(x + 0.3, 10.9 - length, 14.8), Vector3(0.43, 1.1, 0.47), "ad865f")
