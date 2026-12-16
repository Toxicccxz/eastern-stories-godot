extends RefCounted

## A long brick enclosure with a tower over its first (principal) passage.
## All the doors along its south face come from the building's actual portals.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
var s: Shapes
var root: Node3D
var brick: Array
var wood: String
var grout: String
var brass: String
var step: String
var rng: RandomNumberGenerator

func _init(shapes: Shapes, body: Node3D, data: Dictionary) -> void:
	s = shapes
	root = body
	brick = data.get("brick",["444042","343639","363538","29252b"])
	wood = String(data.get("timber","442825"))
	grout = String(data.get("mortar","242128"))
	brass = String(data.get("corner_beasts","a98255"))
	step = String(data.get("step","827466"))
	rng = Shapes.spot_rng(body.position,305)


## Cut a real recess for the leaves. The side entrances are low and bare,
## with a pale threshold worn away in the middle by the wheels.
func block(center: Vector3, span: Vector2, height: float, entrances: Array[Vector3], main: bool, opening: float) -> void:
	var left := center.x-span.x*0.5
	var right := center.x+span.x*0.5
	var z := span.y*0.5
	var head := opening*0.96 if main else height*0.7
	var half := opening*0.5
	var gaps: Array[float] = []
	for door: Vector3 in entrances:
		if door.x>left and door.x<right:
			gaps.append(door.x)
	gaps.sort()
	var cursor := left
	for x: float in gaps:
		_panel(Vector3(cursor,0,z),x-half-cursor,height)
		_panel(Vector3(x-half,head,z),opening,height-head)
		var foot := Vector3(x,0,z)
		_door(foot,half,head,main)
		cursor = x+half
	_panel(Vector3(cursor,0,z),right-cursor,height)
	# Back the open passage in shadow. Leave room for the leaves on both sides.
	s.box(root,center+Vector3(0,height/2,-1.04),Vector3(span.x-0.08,height,span.y-2.08),grout)
	if not main:
		var side := 1.0 if center.x>0.0 else -1.0
		_panel(center+Vector3(side*span.x/2,0,side*z),span.y,height,side)
		s.box(root,center+Vector3(0,height-0.22,z+0.015),Vector3(span.x,0.21,0.21),wood)
		var sets := ceili(span.x/2.3)
		for i: int in sets:
			var at := Vector3(left+(i+0.5)*span.x/sets,height-0.34,z+0.11)
			s.box(root,at,Vector3(0.14,0.19,0.24),wood)
			s.box(root,at+Vector3(0,0.08,0.10),Vector3(0.24,0.12,0.1),brass)


## Stagger the bond and sink individual faces into the lime.
func _panel(at: Vector3, width: float, height: float, side: float = 0.0) -> void:
	if width<0.04:
		return
	var out := Vector3.BACK if side==0.0 else Vector3.RIGHT*side
	var across := Vector3.RIGHT if side==0.0 else Vector3.FORWARD*side
	var mid := at+across*width*0.5
	s.box(root,mid-out*0.22+Vector3.UP*height*0.5,across.abs()*width+out.abs()*0.46+Vector3.UP*height,grout)
	var rows := maxi(1,roundi(height/0.235))
	var course := height/rows
	# Broad stones at the foot and the thin lip over them stand proud of
	# the brick. A few have lost a flake along the outer edge.
	if at.y==0.0:
		var n := ceili(width/0.79)
		for i: int in n:
			var c := at+across*((i+0.5)*width/n)+Vector3.UP*course*2
			s.box(root,c+out*0.108,across.abs()*(width/n-0.019)+Vector3.UP*0.094+out.abs()*0.18,step)
	for j: int in rows:
		var x := 0.0
		while width-x>0.05:
			var run := rng.randf_range(0.44,0.65) if j>1 or at.y>0 else rng.randf_range(0.76,1.04)
			if j%2 and x==0.0:
				run *= 0.5
			if x+run>width-0.19:
				run = width-x
			var p := at+across*(x+run/2)+Vector3.UP*(j+0.5)*course
			var foot := j<2 and at.y==0.0
			var relief := rng.randf_range(0.004,0.03)+(0.09 if foot else 0.0)
			var color := String(brick[rng.randi_range(0,brick.size()-1)])
			var size := across.abs()*(run-0.021)+Vector3.UP*(course-0.019)+out.abs()*(0.112 if foot else 0.072)
			if foot and rng.randf()<0.35:
				s.shard(root,p+out*relief,size,color,rng.randi())
			else:
				s.box(root,p+out*relief,size,color)
			x += run


func _door(foot: Vector3, half: float, head: float, main: bool) -> void:
	s.box(root,foot+Vector3(0,head/2,-1.56),Vector3(half*2,head,0.18),"100f15")
	for side: float in [-1.0,1.0]:
		var at := foot+Vector3(side*(half+0.11),head/2,0)
		s.box(root,at+Vector3(0,0,-0.83),Vector3(0.27,head,1.7),wood)
		s.box(root,at,Vector3(0.255,head,0.28),wood)
		s.box(root,at+Vector3(0,-head/2+0.24,0),Vector3(0.34,0.49,0.37),step)
		for y: float in [0.53,head-0.12]:
			s.box(root,at+Vector3(0,y-head*0.5,0),Vector3(0.31,0.071,0.32),brass)
	s.box(root,foot+Vector3(0,head+0.12,0),Vector3(half*2+0.95,0.255,0.38),wood)
	s.box(root,foot+Vector3(0,head+0.055,0.207),Vector3(half*2+0.73,0.035,0.04),brass)
	s.box(root,foot+Vector3(0,0.029,-0.28),Vector3(half*2,0.09,1.97),step)
	if not main:
		# A plain, unlettered lintel and the old iron dogs at its ends.
		for side: float in [-1.0,1.0]:
			s.box(root,foot+Vector3(side*(half+0.14),head+0.12,0.024),Vector3(0.17,0.34,0.41),grout)
			s.box(root,foot+Vector3(side*(half+0.14),head+0.12,0.235),Vector3(0.088,0.088,0.068),brass)
			s.box(root,foot+Vector3(side*(half+0.1),head*0.47,0.151),Vector3(0.056,head*0.83,0.035),step)
		s.box(root,foot+Vector3(0,head+0.296,0.1),Vector3(half*2+1.03,0.085,0.32),step)
		for i: int in range(-3,4):
			var h := 0.135+0.011*i*i
			s.box(root,foot+Vector3(i*half/3.5,h*0.5,0.10),Vector3(half/3.5-0.01,h,0.41),"c8bba4" if absi(i)<2 else "968575")


## Bracket sets carry the swept eave. A row of narrow slits in the timber
## storey above them catches the last light on the ridge.
func gallery(center: Vector3, width: float, depth: float, lower: float, height: float) -> void:
	var top := center+Vector3.UP*lower
	s.box(root,top+Vector3.UP*(height-lower)*0.5,Vector3(width-0.62,height-lower,depth-0.62),wood)
	for out: Vector3 in [Vector3.BACK,Vector3.RIGHT,Vector3.LEFT]:
		var across := out.rotated(Vector3.UP,PI/2)
		var w := width if out.z!=0 else depth
		var at := top+out*(depth if out.z!=0 else width)*0.5
		var pitch := (w-0.62)/5.0
		s.box(root,at+out*0.12-Vector3.UP*0.46,across.abs()*w+Vector3.UP*0.24+out.abs()*0.19,wood)
		for j: int in 6:
			var base := at+across*((j-2.5)*pitch)
			s.box(root,base-out*0.25+Vector3.UP*(height-lower)*0.5,Vector3(0.14,height-lower,0.14),wood)
			for k: int in 3:
				var brace := base+out*(0.135+0.092*k)-Vector3.UP*(0.88-0.15*k)
				s.box(root,brace,across.abs()*(0.27+0.21*k)+out.abs()*0.24+Vector3.UP*0.17,wood)
				s.box(root,brace+out*0.13,across.abs()*0.105+out.abs()*0.04+Vector3.UP*0.105,brass)
			if j==5:
				continue
			var frame := base+across*pitch/2-out*0.283+Vector3.UP*(height-lower)*0.51
			var window := height-lower-0.64
			s.box(root,frame,across.abs()*pitch*0.76+out.abs()*0.09+Vector3.UP*window,grout)
			for k: int in range(-2,3):
				var at_light := frame+across*pitch*k*0.129+out*0.058
				s.window(root,at_light,across.abs()*0.062+out.abs()*0.05+Vector3.UP*(window-0.12))
			s.box(root,frame+out*0.096,across.abs()*pitch*0.76+out.abs()*0.038+Vector3.UP*0.054,wood)
			s.box(root,frame-Vector3.UP*window*0.5+out*0.08,across.abs()*pitch*0.82+out.abs()*0.125+Vector3.UP*0.062,brass)
