extends RefCounted

## Timber and beaten earth. All lengths come from the wall or furnishing
## which carries the detail. The lane under the lintel stays open.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const BEAM := "502e21"
const IRON := "302b2a"
const LEATHER := "814020"
const BRASS := "e2a652"


## Layers of earth rammed between boards, with paired sockets left by
## the cross-ties. A worn cap steps down where the rain has eaten it.
static func rampart(s: Shapes, root: Node3D, w: float, d: float, h: float, data: Dictionary) -> void:
	var length := maxf(w,d)
	var thick := minf(w,d)
	if d>w:
		root.rotation.y = PI/2
	var vary := Shapes.spot_rng(root.global_position)
	var clay := Color(String(data["wall"]))
	var stone: Array = data["rampart"]["stone"]
	var lifts := maxi(2,roundi(h/0.43))
	var rise := h/lifts
	for j: int in lifts:
		var across := thick*(1.0-0.24*j/lifts)
		var y := (j+0.5)*rise
		var x := -length*0.5
		while x<length*0.5:
			var run := minf(0.5*length-x,vary.randf_range(0.76,2.04))
			var part := Vector3(x+0.5*run,y,0)
			var shade := clay.darkened(vary.randf_range(-0.10,0.12)+0.25*(1.0-float(j+1)/lifts))
			var wear := 0.0
			if j==lifts-1:
				wear = vary.randi_range(0,3)*0.047
			var depth := across-vary.randf_range(0.00,0.062)
			s.box(root,part-Vector3.UP*wear*0.5,Vector3(run,rise-wear,depth),shade.to_html(false))
			if j==lifts-1:
				s.box(root,part+Vector3.UP*(rise*0.5-wear+0.035),Vector3(run,0.07,depth+0.035),shade.lightened(0.12).to_html(false))
				if data.has("weed_colors") and vary.randf()<0.74:
					var grass: Array = data["weed_colors"]
					var tuft := part+Vector3(run*vary.randf_range(-0.28,0.28),rise*0.5-wear+0.057,depth*vary.randf_range(-0.36,0.36))
					for sprig: int in 9:
						var length_y := vary.randf_range(0.11,0.47)
						var leaf := tuft+Vector3(vary.randf_range(-0.25,0.25),0.4*length_y,vary.randf_range(-0.15,0.15))
						s.tilted_box(root,leaf,Vector3(0.05,length_y,0.065),grass[vary.randi_range(0,grass.size()-1)],Vector3(0,0,vary.randf_range(-0.71,0.71)))
			for side: float in [-1.0,1.0]:
				var face := part+Vector3.BACK*side*depth*0.5
				if j==0:
					if data.has("damp"):
						var sand := Color(String(data["damp"]["color"]))
						s.box(root,face,Vector3(run,rise*0.89,0.023),clay.lerp(sand,0.49).to_html(false))
					var blocks := maxi(1,roundi(run/0.5))
					var pitch := run/blocks
					for i: int in blocks:
						var at := face+Vector3((i+0.5)*pitch-run*0.5,-rise*0.095,0.0)
						s.box(root,at,Vector3(pitch*0.97,rise*vary.randf_range(0.63,0.97),0.092),stone[vary.randi_range(0,stone.size()-1)])
				else:
					for k: int in 4:
						var at := face+Vector3(run*vary.randf_range(-0.36,0.36),rise*vary.randf_range(-0.38,0.1),0.0)
						s.box(root,at,Vector3(run*vary.randf_range(0.04,0.28),0.051,0.038),shade.darkened(vary.randf_range(-0.12,0.21)).to_html(false))
					if j%3==1:
						s.box(root,face-Vector3.UP*0.064,Vector3(0.106,0.078,0.032),"603929")
					if data.has("cracks") and vary.randf() < float(data["cracks"]):
						for step: int in 4:
							var at := face+Vector3(0.037*(step%3),rise*(step-1.5)*0.25,0)
							s.box(root,at,Vector3(0.05,rise*0.26,0.046),shade.darkened(0.44).to_html(false))
			x += run
	var count := maxi(1,roundi(length/3.1))
	for i: int in count:
		var x := length*((i+0.5)/count-0.5)
		s.box(root,Vector3(x,h*0.42,0),Vector3(0.36,h*0.84,thick*0.97),clay.darkened(0.28).to_html(false))
		s.box(root,Vector3(x,h*0.79,0),Vector3(0.47,0.19,thick),BEAM)


## Two heavy leaves open against the outer face. The wind lifts the
## dyed ends of the bindings at different times.
static func lintel(s: Shapes, root: Node3D, air: VoxelAmbience, width: float, data: Dictionary) -> void:
	var h := float(data["height"])
	var beam: String = data["timber"]
	var dye: String = data["lintel"]
	for side: float in [-1.0,1.0]:
		var x := side*(width*0.5-0.07)
		for z: float in [-0.51,0.51]:
			var post := Vector3(x,h*0.5,z)
			s.box(root,post,Vector3(0.32,h,0.35),beam)
			s.box(root,Vector3(x,0.24,z),Vector3(0.47,0.48,0.48),"645043")
			for y: float in [0.47,0.78,h-0.75,h-0.2]:
				s.box(root,Vector3(x,y,z),Vector3(0.36,0.12,0.39),IRON)
				s.box(root,Vector3(x,y,z),Vector3(0.41,0.052,0.42),BRASS)
			s.tilted_box(root,Vector3(x-0.32*side,h-0.54,z),Vector3(0.16,1.23,0.16),LEATHER,Vector3(0,0,-0.7*side))
		s.box(root,Vector3(x,h+0.18,0),Vector3(0.26,0.25,2.22),beam)
		for i: int in 6:
			var u := x+side*(i+0.5)*0.23
			s.box(root,Vector3(u,h*0.43,0.81),Vector3(0.224,h*0.84,0.17),["6d3825","83422b","673020"][i%3])
			for y: float in [0.44,h*0.54,h*0.76]:
				s.box(root,Vector3(u,y,0.962),Vector3(0.065,0.064,0.044),BRASS)
		for y: float in [0.44,h*0.54,h*0.76]:
			s.box(root,Vector3(x+side*0.67,y,0.915),Vector3(1.39,0.15,0.065),IRON)
		var top := Vector3(x,h+1.34,0.56)
		s.box(root,top-Vector3.UP*0.57,Vector3(0.093,1.86,0.093),BEAM)
		s.box(root,top+Vector3.UP*0.44,Vector3(0.16,0.19,0.16),BRASS)
		_pennant(s,root,air,top,dye)
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(0,h-0.12,0.52*side),Vector3(width+1.16,0.35,0.31),beam)
		s.box(root,Vector3(0,h+0.07,0.52*side),Vector3(width+0.99,0.08,0.36),dye)
	var count := ceili((width+0.72)/0.22)
	for j: int in count:
		var z := 2.04+(j%3)*0.07
		var x := (j-0.5*(count-1))*0.22
		s.box(root,Vector3(x,h+0.34,0),Vector3(0.215,0.15,z),["60331a","98512f","704529","89502d"][j%4])
		s.box(root,Vector3(x,h+0.34,0),Vector3(0.131,0.10,z+0.012),"d69958")
	for j: int in 3:
		s.box(root,Vector3(0,h+0.5+0.14*j,0),Vector3(width+0.81-0.14*j,0.146,1.89-0.42*j),["90603b","bf864b","dfad64"][j])


static func _pennant(s: Shapes, parent: Node3D, air: VoxelAmbience, at: Vector3, dye: String) -> void:
	var flag := Node3D.new()
	flag.position = at
	parent.add_child(flag)
	for i: int in 11:
		var y := -0.054*i
		var p := Vector3(0.61,y,0.093*sin(i*0.81))
		s.box(flag,p,Vector3(1.18+0.046*(i%3),0.056,0.056),dye if i%8!=1 else "ecad53")
		if i>=2 and i<=8:
			var r := absf(5.0-i)*0.079
			for side: float in [-1.0,1.0]:
				s.box(flag,p+Vector3(side*(0.246-r)-0.12,0,0),Vector3(0.11,0.057,0.072),"ffe0a4")
		if i<3 or i>7:
			s.box(flag,p+Vector3(0.68,0,0),Vector3(0.57,0.058,0.04),dye)
	if air != null:
		air.flutter(flag,flag.global_position.x+flag.global_position.z)


## Half rounds on the rails, horizontal wraps over the joints and felt
## saddle blankets folded over the top beam, with a contrasting woven edge.
static func corral(s: Shapes, root: Node3D, air: VoxelAmbience, length: float, data: Dictionary) -> void:
	var vary := Shapes.spot_rng(root.global_position)
	var h := float(data["height"])
	var wraps: String = data["lashing"]
	var bays := maxi(2,roundi(length/1.54))
	var pitch := (length-0.18)/bays
	for i: int in bays+1:
		var x := (i-0.5*bays)*pitch
		var top := h+vary.randf_range(0.065,0.22)
		if data.has("watch_lamp") and i==int(data["watch_lamp"]["bay"]):
			watch_lamp(s,root,Vector3(x,0,0),data["watch_lamp"])
		s.box(root,Vector3(x,top/2,0),Vector3(0.175,top,0.18),BEAM)
		s.box(root,Vector3(x,top,0),Vector3(0.139,0.048,0.16),"bb7c42")
		s.box(root,Vector3(x,0.12,0),Vector3(0.22,0.24,0.21),"453022")
		for k: int in 3:
			s.box(root,Vector3(x,h-0.18+k*0.061,0),Vector3(0.21,0.048,0.224),wraps if k!=0 else "dc9a59")
		if i==1 and data.has("marker"):
			var staff := Vector3(x,top+1.78,0)
			s.box(root,staff-Vector3.UP*0.72,Vector3(0.072,2.28,0.072),LEATHER)
			s.box(root,staff+Vector3.UP*0.47,Vector3(0.107,0.16,0.107),BRASS)
			_pennant(s,root,air,staff,data["marker"])
		if i==bays:
			break
		for y: float in [0.33*h,0.83*h]:
			var mid := Vector3(x+pitch*0.5,y,0)
			s.box(root,mid,Vector3(pitch,0.128,0.106),"824321" if i%2==0 else "633521")
			s.box(root,mid+Vector3.UP*0.056,Vector3(pitch,0.042,0.077),"b3753c")
			s.box(root,mid+Vector3(pitch*0.13,0,0),Vector3(pitch*0.45,0.026,0.114),"513327")
		if i==bays-2 and data.has("tack"):
			var dye: String = data["tack"]
			var dark := Color(dye).darkened(0.32).to_html(false)
			var at := Vector3(x+0.5*pitch,0.83*h+0.096,0)
			s.box(root,at,Vector3(1.0,0.09,0.29),dye)
			for sign_z: float in [-1.0,1.0]:
				for j: int in 11:
					var col := at+Vector3((j-5)*0.088,0,sign_z*0.133)
					var edge := j==0 or j==10
					s.box(root,col+Vector3.DOWN*0.296,Vector3(0.089,0.64,0.055),dark if j%2 else dye)
					for k: int in 7:
						var r := absi(j-5)+absi(k-3)
						if edge or k==6 or r==3 or r==0:
							s.box(root,col+Vector3(0,-0.057-k*0.085,sign_z*0.029),Vector3(0.087,0.078,0.021),BRASS if edge or k==6 else "ffe4ac")
					s.box(root,col+Vector3(0,-0.665,0),Vector3(0.043,vary.randf_range(0.095,0.21),0.032),"edb568")


## Split stakes tied in bunches, with a heavier timber at each binding.
static func palisade(s: Shapes, root: Node3D, length: float, h: float) -> void:
	var vary := Shapes.spot_rng(root.position,73)
	var count := maxi(2,roundi(length/0.32))
	var pitch := length/count
	var timber := ["70452a","583722","593821","805538","815134","633b29"]
	for i: int in count:
		var x := (i+0.5)*pitch-length*0.5
		var stake := i%5==0 or i==count-1
		var height := h*(1.15 if stake else vary.randf_range(0.68,1.06))
		var width := pitch*(0.94 if stake else vary.randf_range(0.66,0.87))
		var foot := Vector3(x,0,vary.randf_range(-0.035,0.035))
		var wood: String = timber[vary.randi()%timber.size()]
		s.box(root,foot+Vector3.UP*(height*0.5),Vector3(width,height,0.24),wood)
		# Split tips and the light, freshly exposed wood under the bark.
		var level := height
		for k: int in 3:
			var deep := 0.07+0.018*k
			var factor := 0.81-0.24*k
			s.box(root,foot+Vector3.UP*(level+deep*0.5),Vector3(width*factor,deep,0.24*factor),"b38554" if k else "976641")
			level += deep
		for side: int in [-1,1]:
			s.box(root,foot+Vector3(width*0.2,height*0.61,side*0.121),Vector3(0.032,height*0.49,0.012),"422b20")
			if stake:
				for y: float in [h*0.22,h*0.62]:
					for turn: int in 3:
						s.box(root,Vector3(x+0.07*(turn-1),y,side*0.18),Vector3(0.053,0.21,0.264),"c1965d" if turn%2 else "986739")
	for y: float in [h*0.22,h*0.62]:
		for side: int in [-1,1]:
			s.box(root,Vector3(0,y,side*0.22),Vector3(length,0.128,0.123),BEAM)


## Oil lamp in a leather cage hung from the same post as the halters.
static func watch_lamp(s: Shapes, parent: Node3D, base: Vector3, look: Dictionary) -> void:
	var top := float(look.get("height",2.85))
	var side := float(look.get("side",1.0))
	var dye: String = look.get("dye","a5291a")
	s.box(parent,base+Vector3.UP*top*0.5,Vector3(0.128,top,0.128),BEAM)
	s.box(parent,base+Vector3.UP*top,Vector3(0.15,0.18,0.15),BRASS)
	var y := top-0.19
	s.box(parent,base+Vector3(0.29*side,y,0),Vector3(1.24,0.12,0.127),LEATHER)
	s.tilted_box(parent,base+Vector3(0.236*side,y-0.27,0),Vector3(0.08,0.69,0.08),BEAM,Vector3(0,0,-side*0.76))
	for i: int in 4:
		s.box(parent,base+Vector3.UP*(y-0.19+i*0.071),Vector3(0.17,0.063,0.164),dye if i else BRASS)
	# The lit cage must not shadow its own wick when this light enters the
	# camera's shadow budget. Keep the arm and the upright casting normally.
	var cage := Node3D.new()
	cage.set_meta("light_fixture",true)
	parent.add_child(cage)
	var p := base+Vector3(0.733*side,y-0.66,0)
	s.box(cage,p+Vector3.UP*0.43,Vector3(0.044,0.42,0.044),IRON)
	s.box(cage,p,Vector3(0.36,0.425,0.36),"ffbc48:glow")
	for sign_y: float in [-1.0,1.0]:
		s.box(cage,p+Vector3.UP*(sign_y*0.274),Vector3(0.4,0.09,0.4),dye)
		s.box(cage,p+Vector3.UP*(sign_y*0.226),Vector3(0.49,0.041,0.49),IRON)
		s.box(cage,p+Vector3.UP*(sign_y*0.336),Vector3(0.23,0.053,0.23),BRASS)
		for sign_z: float in [-1.0,1.0]:
			s.box(cage,p+Vector3(0.178*sign_y,0,0.178*sign_z),Vector3(0.048,0.46,0.048),BEAM)
	for i: int in 3:
		s.box(cage,p+Vector3((i-1)*0.06,-0.503,0),Vector3(0.051,0.34-0.07*i,0.055),dye if i!=1 else BRASS)
	var light := OmniLight3D.new()
	light.position = p
	light.light_energy = 0.43
	light.light_color = Color("ffad51")
	light.omni_range = float(look.get("reach",5.3))
	light.set_meta("night_energy",float(look.get("energy",3.8)))
	light.set_meta("day_energy",0.43)
	light.set_meta("flicker",0.11)
	parent.add_child(light)
