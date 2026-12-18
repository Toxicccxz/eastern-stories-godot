extends Node3D

## One swallow racing out of an eave. All offsets are in the nest's frame,
## +Z into the yard. Only a water surface in front of the nest can extend a run.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Current = preload("res://presentation/voxel/props/voxel_canal_current.gd")
var pool: Current
var skimming := false
const PERCH := Vector3(0.115,0.133,0.214)
var air: VoxelAmbience
var bird := Node3D.new()
var wings: Array[Node3D] = []
var young: Array[Node3D] = []
var vary: RandomNumberGenerator
var water := Vector3.ZERO
var target := Vector3.ZERO
var launch := 1.1
var duration := 0.0
var landed := -5.0
var turn := 1.0
var reach := 0.0
var outings := 0


func _init(s: Shapes, sky: VoxelAmbience, anchor: Vector3) -> void:
	air = sky
	vary = Shapes.spot_rng(anchor,73)
	launch += vary.randf_range(0.0,1.2)
	add_child(bird)
	bird.name = "Swallow"
	bird.position = PERCH
	bird.rotation.y = PI
	# The parent beam's frame has already placed the nest.
	var saved := s.frame
	s.frame = Transform3D.IDENTITY
	s.box(bird,Vector3.ZERO,Vector3(0.142,0.115,0.31),"182336")
	s.box(bird,Vector3(0,-0.047,0.035),Vector3(0.136,0.069,0.234),"f8e3bc")
	s.box(bird,Vector3(0,0.029,0.157),Vector3(0.145,0.129,0.119),"24283a")
	s.box(bird,Vector3(0,-0.005,0.207),Vector3(0.11,0.054,0.041),"bf5130")
	s.box(bird,Vector3(0,0.026,0.243),Vector3(0.071,0.028,0.078),"3b241a")
	for side: int in [-1,1]:
		s.tilted_box(bird,Vector3(side*0.077,0,-0.238),Vector3(0.045,0.042,0.245),"171d31",Vector3(0,-side*0.33,0))
		var wing := Node3D.new()
		bird.add_child(wing)
		wings.append(wing)
		wing.position = Vector3(side*0.052,0.027,0.045)
		wing.rotation.y = side*1.16
		s.box(wing,Vector3(side*0.105,0,0),Vector3(0.226,0.056,0.186),"26334b")
		for i: int in 3:
			s.box(wing,Vector3(side*(0.247+i*0.092),0,-0.062-i*0.049),Vector3(0.107,0.043,0.164-i*0.033),"171d31")
		var chick := Node3D.new()
		add_child(chick)
		young.append(chick)
		chick.position = Vector3(side*0.079,0.024,0.058)
		s.box(chick,Vector3.ZERO,Vector3(0.114,0.107,0.106),"3d3441")
		s.box(chick,Vector3(0,0.028,0.066),Vector3(0.08,0.032,0.065),"edab47")
	s.frame = saved


func _depart(now: float) -> void:
	if outings==0:
		# Look once, after the map is dressed. Ignore water behind or far to the side.
		for surface: Node in air.get_parent().find_children("CurrentSurface","MeshInstance3D",true,false):
			var at := to_local((surface as Node3D).global_position)
			if at.z>5.0 and absf(at.x)<5.5 and (water==Vector3.ZERO or absf(at.x)<absf(water.x)):
				water = at
				pool = surface as Current
	outings += 1
	turn = -turn if vary.randf()<0.7 else turn
	reach = vary.randf_range(2.7,4.2)+0.4*air.wind_blow
	target = Vector3(vary.randf_range(-1.2,1.2)+air.wind_heading.x*air.wind_blow,-2.1,vary.randf_range(7.1,10.5))
	skimming = is_instance_valid(pool) and (outings==1 or vary.randf()<0.42)
	if skimming:
		target = water+Vector3.UP*0.135
	launch = now
	duration = 1.75+target.z*0.217


func _path(t: float) -> Vector3:
	var depth := sin(PI*t)
	var p := PERCH.lerp(target,depth)
	# Clear the lower eave before diving. Bank wide at the point of return.
	p.x += turn*reach*sin(TAU*t)*depth
	p.y = lerpf(PERCH.y,target.y,depth*smoothstep(0.65,3.6,p.z))
	p.y += 0.46*sin(TAU*t)*depth
	if target.z>12.0:
		# A wide turn reaches the railing sooner. Dip only inside the span
		# of open water, leaving space for the wing on the low side.
		var offset := Vector2(p.x-target.x,p.z-target.z).length()
		var bank := minf(pool.span.x,pool.span.y)*0.39
		p.y += 3.18*sin(PI*depth)+1.35*smoothstep(0.0,bank,offset)*depth
	return p


func _process(_delta: float) -> void:
	if not is_instance_valid(air):
		return
	var now := air.clock
	var day := air.night<0.56
	if duration>0.0 and now>=launch+duration:
		duration = 0.0
		landed = now
		launch = now+vary.randf_range(2.3,6.7)
	if duration==0.0 and day and now>=launch:
		_depart(now)
	var flying := duration>0.0
	var t := clampf((now-launch)/duration,0.0,1.0) if flying else 0.0
	var point := _path(t) if flying else PERCH
	if skimming and t>=0.5:
		skimming = false
		if is_instance_valid(pool):
			pool.skim()
	var home := air.to_local(global_position)
	bird.visible = air.camera==null or air._seen(home+point,1.0)
	if not bird.visible and not air._seen(home,1.0):
		return
	var lift := smoothstep(0.15,0.95,point.z) if flying else 0.0
	var feed := maxf(0.0,1.0-absf(now-landed-0.45)*2.6) if day else 0.0
	var head := PI if not day else PI+0.25*sin(now*3.8)
	if day and not flying:
		head = lerpf(head,PI+0.25,feed)
		head *= smoothstep(0.0,0.46,launch-now)
	bird.position = point
	bird.rotation = Vector3(0.23*feed,head,0.0)
	if flying:
		var tangent := (_path(t+0.001)-_path(t-0.001)).normalized()
		bird.rotation = Vector3(-asin(tangent.y),atan2(tangent.x,tangent.z),turn*0.64*pow(sin(PI*t),7))
	var beat := 0.12+sin(now*24.0)*0.75*smoothstep(-0.25,0.45,sin(now*3.14)+0.32)
	for i: int in 2:
		var side := 2*i-1
		wings[i].rotation = Vector3(0,side*1.16*(1.0-lift),side*beat*lift)
		var beg := smoothstep(0.3,0.91,sin(now*7.5+i*2.7)) if day else 0.0
		young[i].position.y = 0.028+(0.087*beg+0.023)*(1.0-lift)
		young[i].rotation.x = -0.68*beg*(1.0-lift)
