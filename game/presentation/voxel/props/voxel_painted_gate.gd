extends RefCounted

## Painted beams and interlocking blocks between the eaves of a gate.
## Measure both tiers from the wall, after the platform has set it back.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
var s: Shapes
var root: Node3D
var data: Dictionary
var ambience: VoxelAmbience


func _init(shapes: Shapes, body: Node3D, look: Dictionary) -> void:
	s = shapes
	root = body
	data = look


func beams(w: float, d: float, height: float) -> void:
	var frieze: Dictionary = data["frieze"]
	var saved := s.frame
	var width := float(data.get("overhang",1.8))*0.5
	for side: int in 4:
		var span := w if side%2==0 else d
		var depth := d if side%2==0 else w
		var turn := Basis(Vector3.UP,side*PI*0.5)
		s.frame = saved*Transform3D(turn,turn.z*depth*0.5)
		var count := maxi(2,roundi(span/1.8))
		_beam(span,height,width,count,false)
		if data.has("skirt"):
			_beam(span,float(data["skirt"]),float(data.get("skirt_depth",0.85)),count,true)
		if side==0 and frieze.has("nest"):
			var bay := clampi(floori(count*float(frieze["nest"])),0,count-1)
			_nest(Vector3((span-0.24)*((bay+0.5)/count-0.5),height-0.67,width-0.05))
	s.frame = saved


func _beam(span: float, h: float, depth: float, count: int, lower: bool) -> void:
	var post := String(data.get("posts","923123"))
	var green := String(data.get("timber","6a7a6c"))
	var pitch := (span-0.24)/count
	var y := h-0.45
	var length := span+depth*2.0-0.16
	# The dark soffit returns under the tiles. The two leaves open below it.
	s.box(root,Vector3(0,h-0.07,depth*0.46),Vector3(length,0.14,depth),"502921")
	s.box(root,Vector3(0,h-0.23,depth-0.25),Vector3(length-0.12,0.19,0.20),post)
	s.box(root,Vector3(0,y,0.13),Vector3(span,0.71,0.53),"224d49")
	if not lower:
		s.box(root,Vector3(0,y-0.59,0),Vector3(span,0.57,0.27),post)
		for dy: float in [-0.32,0.31]:
			s.box(root,Vector3(0,y+dy,0.417),Vector3(span,0.055,0.08),"d3a554")
	for i: int in count+1:
		var x := (i-count*0.5)*pitch
		var block := Vector3(x,h-0.67,0.46)
		# A foot block, crossbeam and two smaller bearing blocks, then
		# the long arm reaching from the head of the column to the purlin.
		s.box(root,block,Vector3(0.33,0.18,0.31),post)
		s.box(root,block+Vector3.UP*0.14,Vector3(0.82,0.13,0.26),green)
		for side: float in [-1,1]:
			s.box(root,block+Vector3(side*0.32,0.27,0.042),Vector3(0.17,0.15,0.27),"b8914e")
		s.box(root,Vector3(x,h-0.35,depth*0.5+0.13),Vector3(0.19,0.16,depth-0.20),green)
		s.box(root,Vector3(x,h-0.287,depth-0.24),Vector3(1.06,0.12,0.19),"3b6961")
		if not lower and i<count:
			_scroll(Vector3(x+pitch*0.5,y,0.408),i)


## Pairs of mirrored clouds around a gilt boss. Paint flakes come off
## in small clusters on the exposed outer turns of the scroll.
func _scroll(p: Vector3, index: int) -> void:
	s.box(root,p,Vector3(0.22,0.22,0.052),"b37a3a")
	s.box(root,p+Vector3.BACK*0.035,Vector3(0.13,0.14,0.04),"e6be71")
	for sign_x: float in [-1,1]:
		var q := p+Vector3(sign_x*0.31,0.06,0.011)
		s.box(root,q,Vector3(0.36,0.086,0.053),"80a59a")
		s.box(root,q+Vector3(0.15*sign_x,-0.101,0),Vector3(0.092,0.12,0.053),"65968a")
		if (index+int(sign_x))%4!=0:
			s.box(root,q+Vector3(0.042*sign_x,-0.203,0),Vector3(0.30,0.085,0.053),"a5ba94")
			s.box(root,q+Vector3(-0.06*sign_x,-0.128,0),Vector3(0.092,0.077,0.053),"d6ad63")


func _nest(p: Vector3) -> void:
	const NestFlight = preload("res://presentation/voxel/props/voxel_nest_flight.gd")
	var rim := NestFlight.new(s,ambience,s.frame*p)
	rim.name = "SwallowNest"
	rim.position = s.frame*p
	root.add_child(rim)
	# The mud shell clings to the back of the purlin above the lip.
	s.box(root,p+Vector3(0,0.127,-0.16),Vector3(0.31,0.44,0.24),"614130")
	s.box(root,p+Vector3(0,-0.088,0),Vector3(0.42,0.19,0.30),"3b2821")
	for i: int in 11:
		var a := PI*i/10.0
		var lip := p+Vector3(cos(a)*0.27,0.023*(i%3),sin(a)*0.19)
		s.box(root,lip-Vector3.UP*0.074,Vector3(0.12,0.18,0.105),["865035","b68249","67432e"][i%3])
		if i%3==1:
			s.box(root,lip+Vector3.UP*0.016,Vector3(0.18,0.046,0.092),"cfa464")


## The crest of the timber sill dips where feet polish it smooth.
func threshold(half: float) -> void:
	var step := (2.0*half-0.4)/21.0
	var sill := String(data.get("sill","643827"))
	for i: int in range(-10,11):
		var wear := clampf(1.1-absf(i-0.52)*0.16,0.0,1.0)
		var h := 0.24-snappedf(wear*0.14,0.026)
		var p := Vector3(i*step,h,-0.012)
		s.box(root,p-Vector3.UP*h*0.5,Vector3(step,h,0.27),sill)
		s.box(root,p,Vector3(step,0.038,0.24),s.color(sill).lerp(Color("deae71"),0.16+0.64*wear).to_html(false))
	for side: float in [-1,1]:
		s.box(root,Vector3(side*step*9.4,0.15,-0.01),Vector3(step*0.8,0.25,0.32),"8d7542")
