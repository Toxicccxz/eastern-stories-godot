extends VoxelBeast

## Tiger, facing +Z. The world supplies the same walk, turn, pounce and roll as
## for other beasts. These joints only pose the animal about its existing feet.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const COAT := 0
const LIGHT := 1
const SHADE := 2
const STRIPE := 3
const UNDER := 4
const DARK := 5
var walking := false
var proximity := 0.0
var fur: Array
var _iris: String
var _body := Node3D.new()
var _chest := Node3D.new()
var _head := Node3D.new()
var _eyes := Node3D.new()
var _ears: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _tail: Array[Node3D] = []
var _time := 0.0
var _attention := 0.0
var _stride := 0.0
var _moving := 0.0


func configure(look: Dictionary) -> void:
	fur = look["fur"]
	_iris = look["eyes"]
	# Battle tweens and resets the model root. Keep the authored size inside it.
	_body.scale = Vector3.ONE*float(look.get("scale",1.0))


func _ready() -> void:
	var s := Shapes.new()
	add_child(_body)
	_body.add_child(_chest)
	_chest.add_child(_head)
	_time = fposmod(get_parent().get_index()*3.81966,10.0)
	# The saddle is narrow between the higher blades and the haunches.
	s.box(_chest,Vector3(0,0.49,0),Vector3(0.44,0.31,1.05),fur[SHADE])
	s.box(_chest,Vector3(0,0.556,0),Vector3(0.476,0.341,1.12),fur[COAT])
	s.box(_chest,Vector3(0,0.351,0.094),Vector3(0.355,0.098,0.76),fur[UNDER])
	s.box(_chest,Vector3(0,0.67,0),Vector3(0.35,0.142,1.16),fur[LIGHT])
	s.box(_chest,Vector3(0,0.593,0.35),Vector3(0.49,0.451,0.39),fur[COAT])
	s.box(_chest,Vector3(0,0.643,0.48),Vector3(0.404,0.419,0.291),fur[LIGHT])
	s.box(_chest,Vector3(0,0.502,0.566),Vector3(0.308,0.272,0.152),fur[STRIPE])
	for sign_x: float in [-1.0,1.0]:
		# Stripes split either side of the spine and hook down the ribs.
		for i: int in 6:
			var z := -0.475+i*0.178
			var top := 0.745 if i<4 else (0.824 if i==4 else 0.858)
			var deep := (i+(1 if sign_x<0.0 else 0))%2==0
			var band := 0.068 if deep else 0.046
			var hook := (-1.0 if i<2 else 1.0)*(0.047 if deep else 0.029)
			if deep or i==0 or i==3:
				s.box(_chest,Vector3(sign_x*0.085,top,z),Vector3(0.143,0.030,band),fur[STRIPE])
			s.box(_chest,Vector3(sign_x*0.166,top,z+0.6*hook),Vector3(0.147,0.026,band),fur[STRIPE])
			s.box(_chest,Vector3(sign_x*0.222,top-0.064,z+hook),Vector3(0.077,0.146,band),fur[STRIPE])
			if deep:
				s.box(_chest,Vector3(sign_x*0.246,top-0.19,z+1.76*hook),Vector3(0.042,0.142,0.044),fur[UNDER])
		_leg(s,sign_x,false)
		_leg(s,sign_x,true)
	_face(s)
	var joint := _chest
	for i: int in 6:
		var part := Node3D.new()
		joint.add_child(part)
		_tail.append(part)
		part.position = Vector3(0,0.641,-0.515) if i==0 else Vector3(0,0,-0.144)
		var thick := 0.114-i*0.008
		s.box(part,Vector3(0,0,-0.072),Vector3(thick,thick,0.168),fur[STRIPE if i%2 else COAT])
		joint = part
	s.pool_plain_colours()
	s.flush()
	_process(0.0)


func _leg(s: Shapes, side: float, rear: bool) -> void:
	var leg := Node3D.new()
	_body.add_child(leg)
	_legs.append(leg)
	leg.position = Vector3(side*0.17,0.538,-0.378 if rear else 0.373)
	var reach := -0.052 if rear else 0.018
	var depth := 0.326 if rear else 0.234
	s.box(leg,Vector3(0,0.002,0),Vector3(0.215,0.414,depth),fur[COAT])
	s.box(leg,Vector3(side*0.026,0.023,-0.043),Vector3(0.19,0.304,depth*0.48),fur[LIGHT])
	s.box(leg,Vector3(side*0.101,0.042,0.018),Vector3(0.048,0.062,depth*0.72),fur[STRIPE])
	s.box(leg,Vector3(0,-0.244,reach),Vector3(0.159,0.236,0.169),fur[SHADE])
	s.box(leg,Vector3(0,-0.327,reach+0.037),Vector3(0.144,0.229,0.151),fur[COAT])
	s.box(leg,Vector3(0,-0.409,reach+0.038),Vector3(0.152,0.071,0.161),fur[UNDER])
	s.box(leg,Vector3(0,-0.485,reach+0.094),Vector3(0.188,0.106,0.229),fur[UNDER])
	for toe: int in 3:
		s.box(leg,Vector3((toe-1)*0.065,-0.48,reach+0.181),Vector3(0.058,0.09,0.096),fur[STRIPE])

func _face(s: Shapes) -> void:
	_head.name = "Head"
	_head.add_child(_eyes)
	_eyes.position = Vector3(0,0.053,0.205)
	s.box(_head,Vector3.ZERO,Vector3(0.478,0.349,0.385),fur[COAT])
	s.box(_head,Vector3(0,0.126,-0.028),Vector3(0.386,0.151,0.296),fur[LIGHT])
	s.box(_head,Vector3(0,-0.127,0.202),Vector3(0.262,0.105,0.186),fur[UNDER])
	s.box(_head,Vector3(0,-0.085,0.262),Vector3(0.267,0.038,0.125),fur[DARK])
	for side: float in [-1.0,1.0]:
		var ear := Node3D.new()
		_head.add_child(ear)
		_ears.append(ear)
		ear.position = Vector3(side*0.177,0.138,-0.085)
		s.box(ear,Vector3(0,0.068,0),Vector3(0.119,0.139,0.091),fur[SHADE])
		s.box(ear,Vector3(0,0.088,0.039),Vector3(0.085,0.093,0.037),fur[DARK])
		s.box(ear,Vector3(0,0.082,-0.045),Vector3(0.061,0.064,0.017),fur[STRIPE])
		s.box(_head,Vector3(side*0.218,-0.038,0.017),Vector3(0.145,0.219,0.223),fur[STRIPE])
		s.box(_head,Vector3(side*0.241,-0.092,-0.062),Vector3(0.138,0.163,0.169),fur[UNDER])
		s.box(_head,Vector3(side*0.239,0.02,0.083),Vector3(0.139,0.082,0.169),fur[SHADE])
		s.box(_head,Vector3(side*0.194,-0.046,0.161),Vector3(0.144,0.115,0.148),fur[STRIPE])
		s.box(_head,Vector3(side*0.083,-0.025,0.246),Vector3(0.164,0.116,0.157),fur[STRIPE])
		s.box(_head,Vector3(side*0.128,0.047,0.182),Vector3(0.17,0.10,0.059),fur[DARK])
		s.box(_eyes,Vector3(side*0.128,0,0.021),Vector3(0.112,0.081,0.035),_iris+":glow")
		s.box(_eyes,Vector3(side*0.113,-0.001,0.043),Vector3(0.029,0.067,0.017),fur[DARK])
		s.box(_head,Vector3(side*0.14,0.117,0.176),Vector3(0.139,0.059,0.072),fur[STRIPE])
	# Crown, bridge of the nose, dark leather and paired whisker pads.
	for i: int in 3:
		s.box(_head,Vector3(0,0.201,0.085-i*0.109),Vector3(0.205+i*0.032,0.028,0.042),fur[STRIPE])
	s.box(_head,Vector3(0,0.211,-0.016),Vector3(0.05,0.025,0.261),fur[STRIPE])
	s.box(_head,Vector3(0,0.083,0.198),Vector3(0.102,0.193,0.105),fur[LIGHT])
	s.box(_head,Vector3(0,0.035,0.282),Vector3(0.106,0.073,0.091),fur[SHADE])
	s.box(_head,Vector3(0,0.024,0.326),Vector3(0.129,0.059,0.042),fur[DARK])


func _process(delta: float) -> void:
	# Roll around the shoulder with the rest of the world view's fall.
	var down := absf(rotation.z)>0.01
	# Compensate for the foot pivot in the actor's frame. When fully rolled
	# the shoulder is centred, with the side of the cheek on the ground.
	var shoulder := Vector3(0.49,0.299,0)*absf(sin(rotation.z))
	_body.position = shoulder.rotated(Vector3.BACK,-rotation.z)*_body.scale.x
	if not down and fight == null:
		_time += delta
		_stride += delta*10.8
	_attention = 0.0 if down else _attention if fight != null else move_toward(_attention,proximity,delta*2.9)
	_moving = 0.0 if down else move_toward(_moving,1.0 if walking else 0.0,delta*7.0)
	var breath := sin(_time*2.27)*0.012
	_chest.position.y = breath+absf(sin(_stride))*0.035*_moving
	_chest.scale.x = 1.0+breath
	var listen := 0.5+0.5*sin(_time*1.76+1.9*sin(_time*0.56))
	_head.position = Vector3(0,0.696+0.119*_attention+0.026*listen,0.651)
	_head.rotation = Vector3(0.126-0.315*_attention,lerpf(-0.36,0.36,listen)*(1.0-_moving)*(1.0-_attention),0)
	_eyes.visible = not down and sin(_time*1.51+0.53*sin(_time*1.14))<0.996
	for i: int in _ears.size():
		var twitch := smoothstep(0.976,1.0,sin(_time*1.85+i*0.34+0.55*sin(_time*3.13)))
		_ears[i].rotation.z = (1-2*i)*(0.41-0.27*_attention+0.69*twitch)
	for i: int in _legs.size():
		var phase := _stride+(PI if i==1 or i==2 else 0.0)
		_legs[i].rotation.x = 0.418*sin(phase)*_moving
		_legs[i].position.y = 0.538+0.064*maxf(0.0,-cos(phase))*_moving
	for i: int in _tail.size():
		var wave := sin(_time*2.76-0.69*i+sin(_time*1.72))
		var curl := -0.85 if i==0 else (0.57 if i>=4 else 0.128)
		_tail[i].rotation = Vector3(curl+0.059*wave,0.221*wave,0.0)
	if fight != null:
		_fight_pose(fight)


func _take_pose() -> void:
	_process(0.0)


## Over how it stands: the neck, the forelegs and the haunches as the fight has them.
func _fight_pose(p: VoxelBeastPose) -> void:
	_head.position += Vector3(0,0.02,0.2)*p.head
	_head.rotation = _head.rotation.lerp(Vector3(0.05+p.nod-p.gape*0.2,0,0),p.still)
	for i: int in _legs.size():
		var front := i%2==0
		var swing := -p.fore*1.05 if front else p.hind*0.95
		if i==0 and p.paw>0.0:
			swing = minf(swing,-p.paw)
		_legs[i].rotation.x = swing


func part_at(part: StringName) -> Vector3:
	match part:
		&"jaws":
			return _head.global_transform*Vector3(0,-0.08,0.33)
		&"paw":
			return _legs[0].global_transform*Vector3(0,-0.47,0.17)
		&"hoof":
			return _legs[1].global_transform*Vector3(0,-0.47,-0.06)
		&"crown":
			return _head.global_transform*Vector3(0,0.2,0.08)
	return _chest.global_transform*Vector3(0,0.55,0.62)


func strike_edge(part: StringName) -> Array:
	return [_legs[0],Vector3(0,-0.2,0.12),Vector3(0,-0.5,0.2)] if part == &"paw" else []


func leaps() -> float:
	return 0.5*_body.scale.x


func stands_on() -> float:
	return 0.4*_body.scale.x


func muzzle() -> Vector3:
	return _head.global_position


func pick_radius() -> float:
	return 0.30*_body.scale.x*scale.x
