extends Node3D

## A wader hunts between two shallows. The walker can flush it from the
## near bank. It comes back to fish only after the way is clear again.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const LIFT := 0.18
var air: VoxelAmbience
var first: Vector3
var last: Vector3
var takeoff := -30.0
var duration: float
var flying := false
var _away := false
var _reach: float
var _phase: float
var _cast: float
var _loft: float
var _splash := -10.0
var _bird := Node3D.new()
var _neck := Node3D.new()
var _throat := Node3D.new()
var _head := Node3D.new()
var _fish := Node3D.new()
var _legs := Node3D.new()
var _wings: Array[Node3D] = []
var _stride := 0.0
var _thighs: Array[Node3D] = []
var _shins: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _wrists: Array[Node3D] = []
var _ring := Node3D.new()
var _spray := Node3D.new()


static func draw(s: Shapes, root: Node3D, sky: VoxelAmbience, water: VoxelWater, data: Dictionary, w: float) -> void:
	if water==null or sky==null or not data.has("roost"):
		return
	var roost: Array = data["roost"]
	var a := root.position
	var b := VoxelMapGeometry.point(Vector2(roost[0],roost[1]))
	var near := Vector2i((Vector2(a.x,a.z)*VoxelMapGeometry.UNIT/16.0).floor())*16+Vector2i(8,8)
	var far := Vector2i((Vector2(b.x,b.z)*VoxelMapGeometry.UNIT/16.0).floor())*16+Vector2i(8,8)
	if not water.levels.has(near) or not water.levels.has(far) or near==far:
		return
	a.y = water.levels[near]
	b.y = water.levels[far]
	var egret := new()
	root.add_child(egret)
	# Both fishing spots and the wake left at the first are in map space.
	egret.transform = root.transform.affine_inverse()
	egret.name = "Egret"
	egret.air = sky
	egret.first = a
	egret.last = b
	egret._reach = float(data.get("reach",4.4))
	egret._stride = clampf(float(data.get("stride",0.0)),0.0,0.28)
	egret.duration = 0.91+0.145*a.distance_to(b)
	egret._phase = fposmod(a.x*1.74+a.z*0.75,TAU)
	egret._cast = sky.clock+3.1+sin(egret._phase)
	egret._bird.scale = Vector3.ONE*clampf(w,0.65,1.45)
	egret._build(s)
	egret._pose(sky.clock)


func _build(s: Shapes) -> void:
	add_child(_bird)
	_bird.add_child(_legs)
	_bird.add_child(_neck)
	_neck.add_child(_throat)
	_throat.add_child(_head)
	_head.add_child(_fish)
	for node: Node3D in [_ring,_spray]:
		add_child(node)
		node.set_meta("no_shadow",true)
		node.visible = false
	# Ivory shoulders, shaded breast and a short, stepped train.
	s.box(_bird,Vector3(0,0.02,0),Vector3(0.31,0.25,0.54),"ece3cb")
	s.box(_bird,Vector3(0,-0.085,0.035),Vector3(0.24,0.13,0.4),"91afbb")
	s.box(_bird,Vector3(0,0.063,-0.27),Vector3(0.23,0.129,0.24),"cbd8dd")
	s.tilted_box(_bird,Vector3(0,0.038,-0.398),Vector3(0.165,0.067,0.19),"dee3d9",Vector3(-0.26,0,0))
	# Two joints let the S fold up against the breast in flight.
	_neck.position = Vector3(0,0.023,0.207)
	s.tilted_box(_neck,Vector3(0,0.053,0.034),Vector3(0.179,0.236,0.161),"f3ebd4",Vector3(0.26,0,0))
	s.tilted_box(_neck,Vector3(0,0.212,0.007),Vector3(0.119,0.225,0.117),"d4dfdf",Vector3(-0.55,0,0))
	_throat.position = Vector3(0,0.292,-0.042)
	s.tilted_box(_throat,Vector3(0,0.14,0.024),Vector3(0.101,0.352,0.106),"e9ebe1",Vector3(0.17,0,0))
	_head.position = Vector3(0,0.294,0.06)
	s.box(_head,Vector3.ZERO,Vector3(0.19,0.177,0.216),"f5e9cf")
	s.box(_head,Vector3(0,0.076,-0.014),Vector3(0.156,0.086,0.189),"fcf7e6")
	s.box(_head,Vector3(0,-0.011,0.18),Vector3(0.076,0.069,0.19),"f3a830")
	s.box(_head,Vector3(0,-0.01,0.327),Vector3(0.045,0.045,0.148),"ed8224")
	s.box(_head,Vector3(0,-0.008,0.42),Vector3(0.026,0.023,0.068),"553427")
	for side: float in [-1.0,1.0]:
		s.box(_head,Vector3(0.092*side,0.014,0.074),Vector3(0.035,0.078,0.099),"edb32f")
		s.box(_head,Vector3(0.11*side,0.021,0.063),Vector3(0.032,0.057,0.061),"17283b")
		s.tilted_box(_head,Vector3(0.045*side,0.079,-0.163),Vector3(0.032,0.031,0.202),"b1d3db",Vector3(-0.2,0.13*side,0))
		var leg := Vector3(0.065*side,0,0.051*side)
		if _stride>0.0:
			_wading_leg(s,leg)
		else:
			s.box(_legs,leg+Vector3(0,-0.16,-0.018),Vector3(0.063,0.19,0.086),"b9caca")
			s.tilted_box(_legs,leg+Vector3(0,-0.31,-0.044),Vector3(0.048,0.19,0.048),"37424a",Vector3(0.2,0,0))
			s.tilted_box(_legs,leg+Vector3(0,-0.537,-0.03),Vector3(0.039,0.309,0.041),"283439",Vector3(-0.23,0,0))
			s.box(_legs,leg+Vector3(0,-0.681,0.044),Vector3(0.054,0.039,0.13),"d79834")
		var wing := Node3D.new()
		_wings.append(wing)
		_bird.add_child(wing)
		wing.position = Vector3(0.132*side,0.052,0.124)
		s.box(wing,Vector3(0.135*side,0,-0.059),Vector3(0.335,0.101,0.287),"ede6d2")
		s.box(wing,Vector3(0.359*side,0.014,-0.017),Vector3(0.265,0.081,0.236),"d4e4e3")
		var wrist := wing
		var hinge := Vector3.ZERO
		if _stride>0.0:
			hinge = Vector3(0.41*side,0,-0.04)
			wrist = Node3D.new()
			wing.add_child(wrist)
			wrist.position = hinge
			_wrists.append(wrist)
			s.box(wrist,Vector3(0.16*side,0.009,-0.013),Vector3(0.36,0.068,0.19),"e7ece4")
		for i: int in 7:
			var hue := "aec8d2" if i%2==0 else "8eacbc"
			var tip := Vector3(side*(0.157+0.102*i),-0.034,-0.194+sin(i*0.66)*0.047)
			s.tilted_box(wrist if i>=3 else wing,tip-hinge if i>=3 else tip,Vector3(0.118,0.046,0.34-0.016*i),hue,Vector3(0.08,side*(0.36-0.13*i),0))
	# A small silver fish held crosswise until the bird tips its head.
	s.box(_fish,Vector3.ZERO,Vector3(0.245,0.089,0.071),"89dcdf")
	s.box(_fish,Vector3(0,0.033,0),Vector3(0.187,0.04,0.072),"286e82")
	s.box(_fish,Vector3(-0.16,0,0),Vector3(0.086,0.132,0.032),"c4652e")
	for i: int in 18:
		var a := i*TAU/18.0
		var ray := Vector3(sin(a),0,cos(a))
		s.box(_ring,ray,Vector3(0.173+0.13*absf(ray.z),0.018,0.145+0.12*absf(ray.x)),"b0e5e7")
		if i%2==0:
			s.box(_spray,ray+Vector3.UP*(0.15+0.075*sin(2.43*i)),Vector3(0.118,0.051,0.122),"e2f6ed")


func _wading_leg(s: Shapes, hip: Vector3) -> void:
	var thigh := Node3D.new()
	var shin := Node3D.new()
	var foot := Node3D.new()
	for part: Node3D in [thigh,shin,foot]:
		_legs.add_child(part)
	_thighs.append(thigh)
	_shins.append(shin)
	_feet.append(foot)
	thigh.position = hip+Vector3.DOWN*0.034
	s.box(thigh,Vector3.DOWN*0.11,Vector3(0.072,0.19,0.083),"b9caca")
	s.box(thigh,Vector3.DOWN*0.26,Vector3(0.049,0.18,0.05),"37424a")
	s.box(shin,Vector3.DOWN*0.17,Vector3(0.039,0.36,0.043),"283439")
	for toe: int in range(-1,2):
		s.tilted_box(foot,Vector3(toe*0.026,0,0.057),Vector3(0.026,0.025,0.143),"d79834",Vector3(0,toe*0.39,0))


func _process(_delta: float) -> void:
	if not is_instance_valid(air) or (_stride>0.0 and not is_visible_in_tree()):
		return
	var now := air.clock
	if flying and now>=takeoff+duration:
		var from := first
		first = last
		last = from
		flying = false
		_away = not _away
		_cast = now+3.6+sin(now+_phase)
	# Let the flight finish by the clock even far away, but only animate
	# joints and spray when the shore or the flight can be seen.
	if air.camera!=null and not air._seen(first,first.distance_to(last)+2.5 if flying else 1.7):
		return
	if not flying:
		if now>_cast+1.9:
			_cast = now+4.7+1.8*sin(now*0.62+_phase)
		var walker := air.observer/VoxelMapGeometry.UNIT
		var startled := walker.distance_to(Vector2(first.x,first.z))<_reach
		# Leave a gap between arrival and alarm radii so a stationary
		# observer can never send the bird back and forth.
		var clear := walker.distance_to(Vector2(last.x,last.z))>_reach+0.6
		var rest := now-takeoff-duration
		if air.night<0.66 and clear and rest>2.1 and (startled or (_away and rest>10.0+2.0*cos(takeoff))):
			flying = true
			takeoff = now
			_loft = 1.29+0.37*air.wind_blow+0.19*sin(now*2.1+_phase)
	_pose(now)


func _pose(now: float) -> void:
	var dt := now-takeoff
	var t := clampf((dt-LIFT)/(duration-LIFT),0.0,1.0)
	var arc := sin(PI*t) if flying else 0.0
	var spread := smoothstep(0.04,0.35,dt)*(1.0-smoothstep(duration-0.12,duration+0.22,dt))
	var wave := now*2.86+_phase
	var course := last-first
	var heading := atan2(course.x,course.z)
	var rest := -0.19 if _away else 0.19
	var turn := lerp_angle(PI,rest,smoothstep(0.28,1.17,dt-duration))
	var point := first
	if flying:
		var outward := course.cross(Vector3.UP).normalized()*(-1.0 if _away else 1.0)
		point = first.lerp(last,smoothstep(0.0,1.0,t))+arc*(Vector3.UP*_loft+outward*1.05)
		turn = rest*(1.0-spread)+arc*cos(t*PI)*(1.0 if _away else -1.0)
	var nap := smoothstep(0.38,0.81,air.night)*(1.0-spread)
	var age := now-_cast
	var hunt := (1.0-nap)*(1.0-smoothstep(0.0,LIFT,dt) if flying else 1.0)
	var lean := hunt*smoothstep(-1.55,-0.16,age)*(1.0-smoothstep(0.03,0.55,age))
	var strike := hunt*smoothstep(-0.16,0.0,age)*(1.0-smoothstep(0.04,0.36,age))
	var fish := hunt*smoothstep(0.09,0.38,age)*(1.0-smoothstep(1.14,1.44,age)) if cos(_cast*2.8)>-0.68 else 0.0
	var gulp := fish*smoothstep(0.73,1.04,age)
	var beat := sin((dt-0.062)*14.3)
	var scale_y := _bird.scale.y
	_bird.position = point+Vector3.UP*scale_y*(0.63+0.011*sin(wave)-0.054*lean-0.061*beat*arc)
	_bird.rotation = Vector3(0,heading+turn,-0.16*arc*cos(t*PI))
	_legs.rotation.x = 1.5*smoothstep(0.0,0.55,arc)
	if _stride>0.0:
		_stalk(age,hunt,(_bird.position.y-point.y)/scale_y,arc)
	for i: int in 2:
		var side := i*2.0-1.0
		var flap := 0.22+beat*0.84*(1.0-0.83*pow(arc,7.0))
		_wings[i].rotation = Vector3(0,side*1.53*(1.0-spread),side*lerpf(-0.18,flap,spread))
		_wings[i].scale = Vector3(0.68+0.32*spread,1.0,0.67+0.33*spread)
		if _stride>0.0:
			# Primary feathers trail the elbow on the recovery stroke.
			var drag := -0.48*cos((dt-0.062)*14.3)*(1.0-0.83*pow(arc,7.0))
			_wrists[i].rotation = Vector3(-0.12,side*(0.32-0.26*arc),side*(drag-0.14))*spread
	var lower := -0.19+0.35*lean+1.95*strike-0.68*spread-0.85*nap
	var upper := 0.48+0.69*lean+1.46*strike+0.79*spread+0.61*nap
	_neck.rotation.x = lower
	_throat.rotation.x = upper-lower
	var look := 0.47*sin(wave*0.49)*(1.0-lean)*(1.0-spread)
	_head.rotation = Vector3(0.25+0.18*sin(wave*0.77)+0.29*lean+0.52*strike-0.94*gulp+0.57*nap-0.19*spread-upper,look,0)
	_fish.visible = fish>0.03
	if _fish.visible:
		_fish.position = Vector3(0,-0.036,0.335-0.14*gulp)
		_fish.rotation.z = 0.46*sin(age*28.0)+0.84*gulp
		_fish.scale = Vector3.ONE*fish
	if strike>0.75 and now>=_cast and _splash<_cast:
		var tip := _bird.transform*_neck.transform*_throat.transform*_head.transform*Vector3(0,0,0.405)
		_disturb(tip,first.y,_cast)
	if dt>=LIFT and _splash<takeoff+LIFT:
		_disturb(first,first.y,takeoff+LIFT)
	if not flying and _splash<takeoff+duration:
		_disturb(first,first.y,takeoff+duration)
	var since := now-_splash
	_ring.visible = since<0.85
	_spray.visible = since<0.38
	if _ring.visible:
		var radius := 0.18+since*0.86
		_ring.scale = Vector3(radius,1.0,radius)
		_ring.position.y = _spray.position.y+0.036-0.081*since*since
	if _spray.visible:
		var radius := 0.22+since*0.71
		_spray.scale = Vector3(radius,0.07+1.3*sin(since*PI/0.38),radius)


## Close on the fish one foot at a time and rock back to swallow.
## Solve the two equal segments through the backward hock, keeping
## the planted foot still in the water while the breast moves over it.
func _stalk(age: float, hunt: float, height: float, arc: float) -> void:
	const BONE := 0.34
	var left := smoothstep(-2.19,-1.53,age)-smoothstep(0.97,1.69,age)
	var right := smoothstep(-1.43,-0.78,age)-smoothstep(0.27,0.94,age)
	var travel := (left+right)*0.5
	_bird.position += _bird.basis.z*(_stride*travel*hunt)
	var stretch := smoothstep(0.0,0.55,arc)
	for i: int in 2:
		var step := left if i==0 else right
		var rise := _stride*0.84*sin(PI*step)*hunt
		var hip := _thighs[i].position
		var foot := Vector3(hip.x,lerpf(-height-0.021+rise,-0.706,stretch),hip.z+_stride*(step-travel)*hunt)
		var reach := foot-hip
		var back := Vector3(0,-reach.z,reach.y).normalized()
		var hock := hip+reach*0.5+back*sqrt(maxf(0.0,BONE*BONE-reach.length_squared()*0.25))
		_thighs[i].rotation.x = atan2(hip.z-hock.z,hip.y-hock.y)
		_shins[i].position = hock
		_shins[i].rotation.x = atan2(hock.z-foot.z,hock.y-foot.y)
		_feet[i].position = foot
		_feet[i].rotation.x = 1.48*stretch+rise*2.0


func _disturb(at: Vector3, level: float, when: float) -> void:
	_splash = when
	_spray.position = Vector3(at.x,level,at.z)
	_ring.position = _spray.position
