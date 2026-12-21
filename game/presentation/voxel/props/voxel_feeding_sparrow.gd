extends Node3D

## A sparrow picking at the open rind. It flies to the beam when approached,
## waits there until the visitor has gone, then glides back to its meal.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
var _air: VoxelAmbience
var _body: Node3D
var _wings: Array[Node3D] = []
var _flight := 0.0
var _away := false
var _return := 0.0


static func lunch(s: Shapes, root: Node3D, w: float, d: float, count: int, air: VoxelAmbience) -> void:
	s.box(root, Vector3(0,0.043,0), Vector3(w*0.98,0.086,d*0.95),"9a6538")
	for i: int in 15:
		s.box(root,Vector3((i-7)*w/15,0.098,0),Vector3(w/16,0.039,d*(0.9+0.035*sin(i))),["c09040","d5a54f","b27f3e"][i%3])
	for i: int in maxi(0, count - 1):
		var fruit := Vector3(w * (0.18 + (i%2 - 0.5)*0.293), 0.363, (floori(i/2.0)-0.5)*d*0.42)
		for k: int in 3:
			var size := Vector3(0.503,0.286,0.412)
			s.box(root, fruit, [size,Vector3(0.322,0.477,0.322),Vector3(0.413,0.39,0.486)][k], "225d2d")
		for side: int in [-1, 1]:
			s.box(root, fruit+Vector3(0,0.148,0.121*side),Vector3(0.466,0.039,0.047),"90af40")
			s.box(root, fruit+Vector3(0,0.229,0.121*side),Vector3(0.315,0.039,0.046),"799934")
			s.box(root, fruit+Vector3(0,0.028,0.236*side),Vector3(0.42,0.078,0.028),"96ad49")
		s.box(root, fruit + Vector3(-0.26,0.037,0),Vector3(0.069,0.062,0.044),"ac8432")
	var half := Vector3(-w*0.257,0.133,d*0.11)
	s.box(root,half+Vector3.UP*0.046,Vector3(0.4,0.095,0.34),"426d27")
	s.box(root,half+Vector3.UP*0.153,Vector3(0.624,0.174,0.491),"598726")
	s.box(root,half+Vector3.UP*0.237,Vector3(0.579,0.044,0.453),"eaed9c")
	s.box(root,half+Vector3.UP*0.26,Vector3(0.503,0.032,0.392),"e83528")
	for i: int in 7:
		s.box(root,half+Vector3(cos(i*0.91)*0.176,0.28,sin(i*0.91)*0.122),Vector3(0.025,0.018,0.045),"3a2323")
	# A short bamboo rail on the back of the tray, within its own box.
	var perch := half + Vector3(-0.298,2.013,-0.214)
	s.box(root, Vector3(perch.x-0.158,perch.y*0.5,perch.z),Vector3(0.074,perch.y,0.069),"796731")
	s.box(root,perch,Vector3(0.436,0.071,0.069),"99753a")
	s.box(root,perch + Vector3.LEFT*0.158,Vector3(0.087,0.092,0.112),"523a27")
	var bird := new()
	root.add_child(bird)
	bird.name = "FeedingSparrow"
	bird.position = half + Vector3(0.01,0.376,-0.214)
	bird._build(s, air)


func _build(s: Shapes, air: VoxelAmbience) -> void:
	_air = air
	_body = Node3D.new()
	add_child(_body)
	s.box(_body,Vector3.ZERO,Vector3(0.197,0.201,0.268),"dec69a")
	s.box(_body,Vector3(0,0.092,-0.034),Vector3(0.182,0.094,0.216),"794224")
	s.box(_body,Vector3(0,0.126,0.128),Vector3(0.188,0.163,0.15),"f9e2b7")
	s.box(_body,Vector3(0,0.201,0.115),Vector3(0.2,0.082,0.179),"6e3521")
	s.box(_body,Vector3(0,0.091,0.222),Vector3(0.074,0.052,0.084),"32231f")
	s.tilted_box(_body,Vector3(0,0.049,-0.221),Vector3(0.125,0.048,0.25),"422d21",Vector3(0.23,0,0))
	for side: int in [-1,1]:
		s.box(_body, Vector3(side*0.091,0.139,0.164),Vector3(0.032,0.043,0.057),"20191a")
		var wing := Node3D.new()
		_body.add_child(wing)
		_wings.append(wing)
		wing.position = Vector3(side*0.102,0.069,0)
		s.box(wing,Vector3(side*0.113,0,-0.041),Vector3(0.226,0.063,0.215),"90502a")
		s.box(wing,Vector3(side*0.128,0.035,-0.042),Vector3(0.156,0.017,0.043),"e9c699")
		s.box(wing,Vector3(side*0.268,0,-0.128),Vector3(0.145,0.038,0.119),"513729")
	set_process(air != null)
	_pose(0)


func _process(delta: float) -> void:
	if not is_instance_valid(_air):
		return
	var local := _air.to_local(global_position)
	var distance := Vector2(local.x,local.z).distance_to(_air.observer/VoxelMapGeometry.UNIT)
	if distance < 3.35:
		_away = true
	if distance < 4.75:
		_return = _air.clock + 1.45
	elif _air.clock > _return:
		_away = false
	_flight = move_toward(_flight, 1.0 if _away else 0.0, delta * (1.43 if _away else 0.99))
	_pose(_air.clock)


func _pose(time: float) -> void:
	var t := smoothstep(0,1,_flight)
	var wingbeat := sin(PI*t)
	var peck := maxf(0.0, sin(time*3.45+sin(time*1.8))) * maxf(0.0, sin(time*8.3))
	_body.position = Vector3(-0.308*t,1.772*t+wingbeat*0.49,0.58*wingbeat)
	_body.rotation = Vector3((1.0-t)*peck*1.05, sin(time*2.31)*0.37-1.31*wingbeat,0)
	for i: int in 2:
		_wings[i].rotation.y = (i*2-1)*(1.23*(1.0-wingbeat))
		_wings[i].rotation.z = (i*2-1)*(-0.5+wingbeat*(0.71+0.95*sin(time*33.5)))
