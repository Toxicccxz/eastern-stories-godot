extends RefCounted

## A kitchen prep table. The young cat inches towards the anchovy, but
## watches the visitor instead if it thinks it has been caught.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")

var _board := Node3D.new()
var _cat := Node3D.new()
var _head := Node3D.new()
var _paw := Node3D.new()
var _tail := Node3D.new()
var _eyes := Node3D.new()
var _fish := Node3D.new()
var _rng := RandomNumberGenerator.new()
var _clock := 0.0
var _attempt := -1.0
var _notice := 0.0
var _blink := 0.0
var _stretch := 0.0
var _tap := 0.0


func _init(s: Shapes, table: Node3D, top: float, size: Vector2) -> void:
	_rng = Shapes.spot_rng(table.position, 38)
	_attempt = -_rng.randf_range(0.4, 2.3)
	_board.position.y = top
	_board.scale = Vector3.ONE * minf(size.x / 3.0, size.y / 1.5)
	table.add_child(_board)
	if s.merged.has(table):
		s.merge(_board, s.merged[table])
	# Scored chopping board, the vinegar pot and a kitchen knife.
	s.box(_board, Vector3(0.32, 0.06, 0.08), Vector3(1.43, 0.12, 1.05), "c38a50")
	for i: int in 9:
		s.tilted_box(_board, Vector3(0.02 + i * 0.055, 0.121, 0.03),
			Vector3(0.016, 0.005, 0.54), "aa7845", Vector3(0, _rng.randf_range(-0.5, 0.5), 0))
	s.box(_board, Vector3(0.71, 0.14, 0.17), Vector3(0.31, 0.043, 0.44), "8e9295")
	s.box(_board, Vector3(0.56, 0.14, 0.17), Vector3(0.04, 0.036, 0.44), "c9cfcc:gloss")
	s.box(_board, Vector3(0.8, 0.155, 0.52), Vector3(0.093, 0.09, 0.29), "40261f")
	for i: int in 4:
		s.shard(_board, Vector3(0.21 + 0.075 * i, 0.153 + 0.022 * i, -0.19),
			Vector3(0.165, 0.043, 0.127), "ffda84", i)
	for i: int in 3:
		s.box(_board, Vector3(1.13 + i * 0.09, 0.059, 0.24 - 0.05 * i), Vector3(0.076, 0.09, 0.81), "639044")
		s.box(_board, Vector3(1.13 + i * 0.09, 0.061, 0.54 - 0.05 * i), Vector3(0.084, 0.102, 0.25), "e7e4ae")
	for band: int in 5:
		var width := 0.37 if band < 3 else (0.205 if band == 3 else 0.262)
		s.shard(_board, Vector3(1.22, 0.049 + 0.096 * band, -0.37),
			Vector3(width, 0.103, width), "b57740" if band == 4 else "423029:gloss", band)
	_board.add_child(_fish)
	_fish.position = Vector3(0.01, 0.176, 0.264)
	s.box(_fish, Vector3.ZERO, Vector3(0.48, 0.11, 0.166), "789799:gloss")
	s.box(_fish, Vector3(0, 0.012, 0.074), Vector3(0.426, 0.08, 0.061), "d0d3b8")
	s.box(_fish, Vector3(-0.28, 0, 0), Vector3(0.123, 0.044, 0.217), "40606a")
	s.box(_fish, Vector3(0.15, 0.055, 0.02), Vector3.ONE * 0.048, "1a212c")
	_kitten(s)


func _kitten(s: Shapes) -> void:
	_board.add_child(_cat)
	_cat.position = Vector3(-0.92, 0, -0.05)
	_cat.rotation.y = 1.18
	s.box(_cat, Vector3(0, 0.28, -0.096), Vector3(0.44, 0.45, 0.74), "b55e2c")
	s.box(_cat, Vector3(0, 0.24, 0.23), Vector3(0.37, 0.375, 0.218), "f3dbaf")
	for i: int in 3:
		s.box(_cat, Vector3(0.0, 0.421, -0.34 + i * 0.167), Vector3(0.45, 0.18, 0.063), "6d3823")
	for side: float in [-1.0, 1.0]:
		s.box(_cat, Vector3(side * 0.17, 0.14, -0.29), Vector3(0.178, 0.264, 0.35), "954528")
	_cat.add_child(_paw)
	_paw.position = Vector3(-0.15, 0.16, 0.26)
	s.box(_paw, Vector3.ZERO, Vector3(0.131, 0.2, 0.265), "cb7436")
	s.box(_paw, Vector3(0, -0.08, 0.16), Vector3(0.141, 0.12, 0.136), "f5eaca")
	s.box(_cat, Vector3(0.15, 0.115, 0.26), Vector3(0.147, 0.224, 0.238), "ffebcc")
	_cat.add_child(_head)
	_head.add_child(_eyes)
	s.box(_head, Vector3.ZERO, Vector3(0.528, 0.411, 0.405), "dc833e")
	s.box(_head, Vector3(0, -0.11, 0.115), Vector3(0.477, 0.185, 0.228), "fae6c6")
	s.box(_head, Vector3(0, -0.053, 0.22), Vector3(0.071, 0.046, 0.046), "994b44")
	s.box(_head, Vector3(0, 0.145, 0.17), Vector3(0.07, 0.127, 0.08), "974220")
	for side: float in [-1.0, 1.0]:
		s.box(_head, Vector3(side * 0.188, 0.25, -0.03), Vector3(0.142, 0.163, 0.139), "994622")
		s.box(_head, Vector3(side * 0.204, 0.347, -0.03), Vector3(0.076, 0.09, 0.092), "76331e")
		s.box(_head, Vector3(side * 0.188, 0.24, 0.047), Vector3(0.087, 0.094, 0.019), "f29c83")
		s.box(_eyes, Vector3(side * 0.124, 0.018, 0.205), Vector3(0.066, 0.091, 0.028), "2d281a")
		s.box(_eyes, Vector3(side * 0.124, 0.042, 0.219), Vector3.ONE * 0.026, "fff3c5")
	_cat.add_child(_tail)
	_tail.position = Vector3(0, 0.23, -0.408)
	for i: int in 6:
		s.box(_tail, Vector3(0.009 * i * i, 0.075 * i, -0.046 * mini(i + 1, 3)),
			Vector3(0.131, 0.132, 0.126), "fff2df" if i == 5 else ("9c4627" if i % 2 else "d38242"))
	advance(0.0, Vector3.INF)


func advance(delta: float, player: Vector3) -> void:
	_clock += delta
	_blink -= delta
	if _blink < 0.0:
		_blink = _rng.randf_range(1.85, 5.41)
	_eyes.scale.y = 0.14 if _blink < 0.12 else 1.0
	var local := _cat.to_local(player) if player.is_finite() else Vector3.INF
	var watching := local.length_squared() < (12.0 if _notice <= 0.0 else 15.0)
	_notice = move_toward(_notice, 1.0 if watching else 0.0, delta * (5.4 if watching else 1.9))
	if watching:
		_attempt = -1.2
	else:
		_attempt += delta
		if _attempt > 2.44:
			_attempt = -_rng.randf_range(2.0, 5.4)
	var stretch := smoothstep(0.05, 1.11, _attempt) * (1.0 - smoothstep(1.25, 1.64, _attempt))
	var tap := smoothstep(0.91, 1.13, _attempt) * (1.0 - smoothstep(1.32, 1.7, _attempt))
	_stretch = move_toward(_stretch, stretch, delta * 4.8)
	_tap = move_toward(_tap, tap, delta * 6.0)
	var reach := _stretch
	var yaw := clampf(atan2(local.x, local.z), -1.23, 1.23) if player.is_finite() else 0.0
	_head.position = Vector3(0.0, 0.557 + 0.13 * _notice - 0.132 * reach + 0.009 * sin(_clock * 3.1), 0.264 + 0.079 * reach)
	_head.rotation = Vector3(0.21 - _notice * 0.39 + reach * 0.12, move_toward(_head.rotation.y, yaw * _notice - 0.11, delta * 4.2), _notice * 0.12)
	_paw.position = Vector3(-0.15 + 0.105 * reach, 0.16 + 0.184 * reach - 0.072 * _tap, 0.26 + reach * 0.289)
	_paw.rotation.x = -0.22 * reach
	_fish.position.x = 0.01 - _tap * 0.056
	_fish.rotation.y = -0.05 + _tap * 0.24
	_tail.rotation.z = 0.32 * sin(_clock * 1.91) + 0.33 * sin(_clock * 3.42) * (reach + _notice)
