extends RefCounted

## A pause in an ordinary stroll. The view supplies the direction of the
## actual door and of another watcher, if present. No part of the walk changes.
var door_id: StringName
var active := false
var lean := Vector3.ZERO
var right := Vector3.ZERO
var left := Vector3.ZERO
var _still := 0.0
var _startled := INF
var _side := 1.0
var _reach := 0.0
var _stops := 0


func _init(door: StringName) -> void:
	door_id = door


func interrupt() -> void:
	if _still > 0.5:
		_stops += 1
	active = false
	_still = 0.0
	_startled = INF
	_reach = 0.0


func face(delta: float, usual: float, toward: Vector3, friend: Vector3, working: bool, open: bool, just_opened: bool) -> float:
	if _still == 0.0 or just_opened:
		# Keep the same hand for the whole stop. If the other watcher
		# has passed us since then, use their current positions for the recoil.
		var across := friend if friend != Vector3.ZERO else toward
		var offset := across.x if absf(across.x) >= absf(across.z) else across.z
		if _still == 0.0:
			_side = 1.0 if offset >= 0.0 else -1.0
		if just_opened:
			_startled = -0.19 if offset < 0.0 else 0.0
	if not open:
		_startled = INF
	var late := _side < 0.0
	_still += delta
	_startled += delta
	var t := _startled
	var start := smoothstep(0.0, 0.16, t) - smoothstep(0.31, 0.84, t)
	var guard := smoothstep(0.04, 0.24, t) - smoothstep(0.62, 1.55, t)
	var glance := smoothstep(0.39, 0.69, t) - smoothstep(1.32, 1.82, t)

	# Ordinary curiosity gives way to a visitor. An opening door still
	# makes both recoil if the visitor stands right between them.
	var beat := _still * (1.0 + 0.09 * sin(2.4 * _stops)) - (0.95 if late else 0.0)
	var bend := smoothstep(0.15, 0.79, beat) - smoothstep(1.77, 2.48, beat)
	if not open and working:
		glance = smoothstep(2.16, 2.62, beat) - smoothstep(3.12, 3.67, beat)
	if t >= 0.0:
		_reach = move_toward(_reach, bend if working and not open else 0.0, delta * (7.5 if open else 3.9))
	active = working or t < 1.82 or _reach > 0.0
	var tilt := _side * (_reach * 0.16 - start * 0.12)
	lean = Vector3(0.41 * _reach - 0.44 * start - 0.08 * guard, 0.0, tilt)
	var raised := Vector3(-2.58 * _reach - 1.38 * guard, _side * 0.36 * _reach, -_side * 0.58 * start)
	var free := Vector3(0.51 * _reach - 1.06 * guard, 0.0, _side * (0.21 * _reach + 0.72 * start))
	right = free if late else raised
	left = raised if late else free
	var yaw := atan2(toward.x, toward.z)
	if friend != Vector3.ZERO:
		yaw = lerp_angle(yaw, atan2(friend.x, friend.z), glance)
	return yaw if working or (t >= 0.0 and t < 1.82) else usual
