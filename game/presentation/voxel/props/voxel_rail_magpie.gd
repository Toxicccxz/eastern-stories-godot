extends Node3D

## A red-billed blue magpie on a pair of actual rail caps. A walker can flush
## it to the other perch, where it puts the leaf down before preening.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
var air: VoxelAmbience
var first: Vector3
var last: Vector3
var body := Node3D.new()
var head := Node3D.new()
var tail := Node3D.new()
var leaf := Node3D.new()
var wings: Array[Node3D] = []
var takeoff := -10.0
var duration: float
var jitter: float
var loft := 0.0
var direction := 1.0
var perched := true


func _init(s: Shapes, sky: VoxelAmbience, a: Vector3, b: Vector3) -> void:
	name = "RailMagpie"
	air = sky
	first = a
	last = b
	position = a
	duration = 0.66+a.distance_to(b)*0.105
	jitter = fposmod(a.x,6.28)
	add_child(body)
	body.add_child(head)
	body.add_child(tail)
	add_child(leaf)
	tail.position = Vector3(0,0.19,-0.13)
	s.box(body,Vector3(0,0.164,0.006),Vector3(0.21,0.15,0.34),"e4dbc0")
	s.box(body,Vector3(0,0.225,-0.03),Vector3(0.22,0.115,0.31),"245070")
	s.box(body,Vector3(0,0.205,0.141),Vector3(0.185,0.173,0.114),"1d2435")
	s.box(head,Vector3.ZERO,Vector3(0.19,0.171,0.19),"171a2a")
	s.box(head,Vector3(0,0.078,-0.05),Vector3(0.145,0.045,0.123),"f2e9cf")
	s.box(head,Vector3(0,-0.012,0.142),Vector3(0.068,0.064,0.114),"fa4b1b")
	s.box(head,Vector3(0,-0.031,0.21),Vector3(0.045,0.041,0.048),"c13516")
	for side: float in [-1.0,1.0]:
		s.box(head,Vector3(side*0.094,0.015,0.03),Vector3(0.025,0.042,0.042),"f7c163")
		s.box(body,Vector3(side*0.063,0.057,0),Vector3(0.03,0.118,0.028),"aa5029")
		s.box(body,Vector3(side*0.063,0.013,0.025),Vector3(0.042,0.032,0.135),"ed7739")
		var wing := Node3D.new()
		body.add_child(wing)
		wings.append(wing)
		wing.position = Vector3(side*0.084,0.236,0.045)
		s.box(wing,Vector3(side*0.083,0,0),Vector3(0.178,0.082,0.22),"3479ab")
		for j: int in 4:
			var at := Vector3(side*(0.24+j*0.066),0,-0.026-j*0.037)
			s.box(wing,at,Vector3(0.075,0.032,0.19-j*0.02),["498acd","1d436b","15263a","f2ead7"][j])
	for j: int in 3:
		var d := 0.56 if j==1 else 0.37
		s.box(tail,Vector3((j-1)*0.06,0,-d/2),Vector3(0.064,0.039,d),"3974b2")
		s.box(tail,Vector3((j-1)*0.06,0,-d),Vector3(0.062,0.04,0.11),"141d2f")
		s.box(tail,Vector3((j-1)*0.06,0,-d-0.08),Vector3(0.06,0.04,0.058),"f3ebd5")
	s.box(leaf,Vector3(0,0,0.094),Vector3(0.026,0.02,0.196),"e2a532")
	s.box(leaf,Vector3(0,0,0.16),Vector3(0.089,0.022,0.173),"ef4b17")
	for side: float in [-1.0,1.0]:
		s.tilted_box(leaf,Vector3(side*0.068,0,0.157),Vector3(0.089,0.021,0.132),"ff8625",Vector3(0,side*0.68,0))
	_pose(0.0)


func _process(_delta: float) -> void:
	if not is_instance_valid(air):
		return
	var now := air.clock
	if not perched and now>=takeoff+duration:
		var old := first
		first = last
		last = old
		position = first
		perched = true
	if perched:
		var here := air.to_local(global_position)
		if air.camera!=null and not air._seen(here,1.2):
			return
		var player := air.observer/VoxelMapGeometry.UNIT
		if air.night<0.58 and player.distance_to(Vector2(here.x,here.z))<3.2 and now-takeoff>duration+2.6:
			perched = false
			takeoff = now
			loft = 1.55+0.7*air.wind_blow+0.32*sin(now+jitter)
			var approach := to_local(air.to_global(Vector3(player.x,here.y,player.y)))
			direction = -signf(approach.z)
	_pose(now)


func _pose(now: float) -> void:
	var elapsed := now-takeoff
	var t := clampf((elapsed-0.21)/(duration-0.21),0.0,1.0)
	var arc := 0.0 if perched else sin(t*PI)
	var flap := smoothstep(0.0,0.21,arc)
	var pulse := now*3.6+jitter
	if not perched:
		position = first.lerp(last,t)+Vector3(0,loft,direction*1.18)*arc
	# The posts exchange roles at touchdown. Keep facing along the flight
	# until the leaf is down, then pivot on the stone cap.
	var landed := elapsed-duration
	var yaw := lerpf(1.24,PI/2,smoothstep(0.0,0.22,elapsed))
	if perched:
		yaw = lerpf(-PI/2,1.24,smoothstep(0.46,0.98,landed))
	body.rotation.y = signf(last.x-first.x)*yaw
	body.position.y = 0.015*sin(pulse)
	tail.rotation.x = -0.33+0.106*sin(pulse*0.72)+0.3*flap
	for i: int in 2:
		var side := i*2-1
		wings[i].rotation = Vector3(0,side*1.33*(1.0-flap),side*lerpf(-0.91,sin(elapsed*30.0),flap))
	var peck := maxf(0.0,1.0-absf(elapsed-0.12)/0.12)
	if perched:
		peck = smoothstep(0.0,0.2,landed)*(1.0-smoothstep(0.23,0.48,landed))
		if landed>1.0:
			peck = 0.68*pow(maxf(sin(pulse*0.61),0.0),14.0)
	head.position = Vector3(0,0.325-0.143*peck,0.164+0.06*peck)
	head.rotation = Vector3(0.73*peck,0.6*snappedf(sin(pulse*0.7),0.35)*(1.0-flap),0)
	var carried := smoothstep(0.05,0.16,elapsed)*(1.0-smoothstep(0.15,0.32,landed))
	var beak := body.transform*head.transform*Transform3D(Basis(Vector3.FORWARD,0.53*sin(pulse*5.3)),Vector3(0,-0.016,0.211))
	var rest := Transform3D(Basis(Vector3.UP,PI/2),Vector3(-0.09,0.03,0))
	leaf.transform = rest.interpolate_with(beak,carried)
