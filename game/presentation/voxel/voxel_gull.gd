extends Node3D

## A gull banks over open water, a crane over the cloud sea. Only the far (south)
## bend is low enough to skim, so the return can pass high above a jetty.
## As with the other birds, every pose follows the ambience clock.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
var centre: Vector3
var reach: float
var body := Node3D.new()
var _wings: Array[Node3D] = []
var _spray := Node3D.new()
var _radii: Vector2
var _rate: float
var _phase: float
var _cell: Vector2i
var _crane: bool

func _init(shapes: Shapes, flock: Dictionary, i: int, index: int) -> void:
	var at: Array = flock["at"]
	var radii: Array = flock["radii"]
	centre = VoxelMapGeometry.point(Vector2(at[0], at[1]), float(flock["height"]) + 0.42 * i)
	_radii = Vector2(radii[0], radii[1]) / VoxelMapGeometry.UNIT * (1.0 - 0.075 * (i % 4))
	_rate = clampf(5.3 / _radii.length(), 0.23, 0.63) * (1.0 + 0.053 * i)
	_phase = -0.9 + i * 2.37 + index * 1.7
	_crane = flock.get("crane",false)
	if _crane:
		_rate *= 0.69
		_phase = index*1.7+i*0.34
	# Query the same cell as the sea mesh, even when it is outside the walkable map.
	var touch := Vector2(centre.x, centre.z + _radii.y) * VoxelMapGeometry.UNIT
	_cell = Vector2i((touch / 16.0).floor()) * 16 + Vector2i(8, 8)
	reach = _radii.length()
	add_child(body)
	body.position = centre
	body.scale = Vector3.ONE * float(flock.get("size", 1.0))
	shapes.box(body, Vector3.ZERO, Vector3(0.175,0.14,0.43), "f7f6ed")
	if _crane:
		# Neck stretched forward, legs trailing well beyond the tail.
		shapes.tilted_box(body,Vector3(0,0.071,0.368),Vector3(0.08,0.075,0.42),"262235",Vector3(-0.25,0,0))
		shapes.tilted_box(body,Vector3(0,0.101,0.367),Vector3(0.078,0.048,0.41),"f8f4e3",Vector3(-0.25,0,0))
		shapes.box(body,Vector3(0,0.135,0.611),Vector3(0.114,0.102,0.14),"252033")
		shapes.box(body,Vector3(0,0.193,0.61),Vector3(0.113,0.044,0.112),"dc3627")
		shapes.box(body,Vector3(0,0.136,0.769),Vector3(0.041,0.035,0.193),"d69531")
		for side: float in [-1.0,1.0]:
			shapes.box(body,Vector3(side*0.046,-0.035,-0.434),Vector3(0.028,0.028,0.57),"332536")
	else:
		shapes.box(body, Vector3(0,0.058,0.21), Vector3(0.14,0.14,0.15), "fffdf4")
		shapes.box(body, Vector3(0,0.068,0.24), Vector3(0.148,0.034,0.036), "262832")
		shapes.box(body, Vector3(0,0.035,0.335), Vector3(0.055,0.046,0.123), "f5a127")
	shapes.box(body, Vector3(0,0.014,-0.26), Vector3(0.25,0.045,0.18), "dfebe9")
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		body.add_child(wing)
		_wings.append(wing)
		if _crane:
			wing.scale = Vector3(1.23,1.0,1.48)
			for j: int in 5:
				shapes.tilted_box(wing,Vector3(side*(0.28+0.098*j),-0.038,-0.159),Vector3(0.127,0.028,0.24-0.024*j),"242335",Vector3(0,-side*0.33,0))
		# White shoulders, swept grey primaries, dark fingers with a white spot.
		shapes.box(wing, Vector3(side*0.21,0.04,0.015), Vector3(0.33,0.062,0.215), "f7f6ed")
		shapes.tilted_box(wing, Vector3(side*0.475,0.018,-0.028), Vector3(0.28,0.05,0.185), "b7c4cc", Vector3(0,side*0.38,-side*0.22))
		for j: int in 3:
			shapes.box(wing, Vector3(side*(0.625+0.067*j),-0.016-j*0.024,-0.095-0.048*j), Vector3(0.087,0.039,0.172-0.03*j), "303748")
		shapes.box(wing, Vector3(side*0.703,-0.016,-0.168), Vector3(0.052,0.02,0.047), "f7f6ed")
	add_child(_spray)
	_spray.visible = false
	if _crane:
		return
	_spray.set_meta("no_shadow", true)
	for j: int in 10:
		var angle := j * 2.4
		shapes.box(_spray, Vector3(sin(angle),0.17+0.1*sin(j*3.6),cos(angle)), Vector3(0.18,0.13,0.18), "e1fff9")

func advance(clock: float, breeze: float, water: VoxelWater) -> void:
	var turn := clock * _rate + _phase
	var angle := wrapf(turn, -PI, PI)
	var drift := 0.33 * sin(clock * 1.07 + _phase) + 0.24 * breeze
	var y := centre.y + drift
	var tangent := Vector2(cos(angle) * _radii.x, -sin(angle) * _radii.y)
	var dip := 0.0
	var pitch := 0.0
	var splashing := false
	# Some passes are just glides. Decide per revolution, changing only on
	# the high side of the turn. The spindrift stays behind at the touch point.
	if not _crane and absf(angle) < 1.1 and cos(roundf(turn / TAU) * 2.4 + _phase) > -0.48 and water != null and water.levels.has(_cell):
		var sea: float = water.levels[_cell]
		var t := absf(angle) / 1.1
		dip = 1.0 - smoothstep(0.0, 1.0, t)
		var fall := y - sea - 0.105
		pitch = -atan2(signf(angle) * fall * 6.0 * t * (1.0-t) / 1.1, tangent.length())
		y -= fall * dip
		var age := angle / _rate / 0.55
		if age >= 0.0 and age < 1.0:
			splashing = true
			# Each drop falls back under the moving water before the spray retires.
			_spray.position = Vector3(centre.x,sea+0.04-0.16*age*age,centre.z+_radii.y)
			var radius := 0.085 + age * 0.59
			_spray.scale = Vector3(radius,0.05+1.4*sin(age*PI),radius)
	_spray.visible = splashing
	var bank := atan2(_rate * _rate * _radii.x * _radii.y, 8.0 * tangent.length())
	body.position = Vector3(centre.x + sin(angle)*_radii.x, y, centre.z + cos(angle)*_radii.y)
	body.rotation = Vector3(pitch, atan2(tangent.x,tangent.y), -bank * (1.0-dip))
	var beat := smoothstep(0.1,0.8,sin(clock*1.63+_phase))
	var flap := 0.15 + 0.08*breeze + 0.51*beat*sin(clock*9.0+_phase)
	if _crane:
		flap = 0.11 + 0.09*breeze + 0.7*beat*sin(clock*5.8+_phase*2.8)
	_wings[0].rotation.z = -lerpf(flap,0.36,dip)
	_wings[1].rotation.z = lerpf(flap,0.36,dip)
