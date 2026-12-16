extends RefCounted

## Flat-bottomed merchantmen and the boatmen's small skiff. One mesh for
## tarred strakes, deck and arched matting, riding the existing swell.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const TAR := "30212a"
const HEMP := "e4b978"
const BRASS := "c68942"
const DECK := 0.43
var s: Shapes
var hull: Node3D
var skin := SurfaceTool.new()
var w: float
var d: float
var dye: String
var bow_taper: float = 0.36

func draw(shapes: Shapes, parent: Node3D, air: VoxelAmbience, beam: float, length: float, rig: String) -> PackedVector3Array:
	s = shapes
	hull = parent
	w = beam
	d = length
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The coasters wear their house colours on the rail, sail ties and hood.
	# The yard is lowered to a different angle as the cargo comes off.
	match rig:
		"fishing":
			# Smaller timbers and lower freeboard, full-sized stern lamp.
			bow_taper = 0.84
			hull = Node3D.new()
			hull.scale = Vector3(0.68,0.56,0.68)
			parent.add_child(hull)
			w /= hull.scale.x
			d /= hull.scale.z
			dye = "945932"
			_fishing_gear()
		"indigo":
			dye = "315965"
			_hood(-0.33,-0.11,Color("385969"))
			_mast(air,0.015,4.45,0.24,"e19942")
			_bales(0.18,3)
		"vermilion":
			dye = "a34634"
			_hood(-0.34,0.045,Color("843e32"))
			_mast(air,0.15,3.64,-0.33,"dd472c")
			_bales(0.245,1)
		_:
			dye = "b37034"
			_hood(-0.32,-0.03,Color("aa7e52"))
			_mast(air,0.08,4.92,-0.12,"cc2b28")
			_bales(0.225,2)
	_planking()
	var shell := MeshInstance3D.new()
	shell.mesh = skin.commit()
	var wood := StandardMaterial3D.new()
	wood.vertex_color_use_as_albedo = true
	wood.roughness = 0.83
	shell.material_override = wood
	hull.add_child(shell)
	return PackedVector3Array() if rig=="fishing" else _bitts()

## A patch of net spread over the gunwale to dry, clay floats and a
## banded wicker creel behind the thwart. The sweep rests across it.
func _fishing_gear() -> void:
	s.box(hull,Vector3(0,0.66,0),Vector3(w*0.89,0.09,0.31),"b77841")
	var basket := Vector3(-0.3,DECK+0.30,-d*0.175)
	for i: int in 4:
		s.tilted_box(hull,basket,Vector3(0.7,0.54,0.31),"bd7b42",Vector3(0,i*PI/4,0))
		for tier: float in [-0.18,0.15,0.28]:
			s.tilted_box(hull,basket+Vector3.UP*tier,Vector3(0.74,0.057,0.33),"66412d" if tier<0.2 else HEMP,Vector3(0,i*PI/4,0))
	s.box(hull,basket+Vector3.UP*0.31,Vector3(0.47,0.022,0.47),"523728")
	var rail: float = w*0.46
	for j: int in 10:
		var z: float = d*(0.04+j*0.022)
		var edge := Vector3(rail,0.81,z)
		_spar(Vector3(0.30,0.46,z),edge,0.04,"b1baa1")
		_spar(edge,edge+Vector3(0.085,-0.56-0.11*sin(j),0),0.04,"8f9c8a")
		if j%3==0:
			s.box(hull,edge,Vector3(0.14,0.15,0.15),"d65429" if j%2 else HEMP)
	for i: int in 4:
		var x: float = lerpf(0.30,rail,i/4.0)
		s.box(hull,Vector3(x,0.475+i*0.0875,d*0.14),Vector3(0.033,0.03,d*0.21),"a8b19b")
		s.box(hull,Vector3(rail+i*0.02,0.74-i*0.115,d*0.14),Vector3(0.038,0.04,d*0.21),"7a887b")
	_spar(Vector3(-0.39,0.73,-d*0.3),Vector3(-1.25,1.0,d*0.41),0.086,"d89551")
	s.tilted_box(hull,Vector3(-1.19,0.98,d*0.36),Vector3(0.29,0.079,0.89),"a35934",Vector3(-0.07,-0.22,0))

## The line passes round the inshore bitt. Leave room above and below
## the turn for the boat to rise and fall against the fixed post.
func _bitts() -> PackedVector3Array:
	var bitts := PackedVector3Array()
	for side: float in [-1.0,1.0]:
		var base: Vector3 = _rail(0.71)*Vector3(side*0.96,1,1)
		s.box(hull,base+Vector3.UP*0.17,Vector3(0.158,0.57,0.158),TAR)
		s.box(hull,base+Vector3.UP*0.43,Vector3(0.19,0.08,0.19),BRASS)
		bitts.append(hull.transform*(base+Vector3.UP*0.22))
	return bitts

func _panel(a: Vector3, b: Vector3, c: Vector3, e: Vector3, paint: Color) -> void:
	skin.set_color(paint.srgb_to_linear())
	skin.set_normal((e-a).cross(b-a).normalized())
	for p: Vector3 in [a,b,c,a,c,e]:
		skin.add_vertex(p)

## t runs from the wide transom (-1) to the upturned bow (1).
func _rail(t: float) -> Vector3:
	var taper: float = pow(absf(t),2.7)*(bow_taper if t>0 else 0.35)
	var rise: float = pow(absf(t),3.0)*(0.59 if t>0 else 0.34)
	return Vector3(w*0.46*(1.0-taper),0.74+rise,t*d*0.5)

func _section(t: float) -> PackedVector3Array:
	var r := _rail(t)
	return PackedVector3Array([
		Vector3(r.x*0.67,-0.46,r.z),Vector3(r.x*0.92,0.13,r.z),
		Vector3(r.x*0.96,r.y-0.39,r.z),Vector3(r.x,r.y-0.22,r.z),
		Vector3(r.x,r.y-0.16,r.z),r,r-Vector3.RIGHT*0.085,
		Vector3(r.x-0.11,DECK,r.z)])

func _planking() -> void:
	var paints := [TAR,"453035","36272a",BRASS,dye,"a0582a","603727"]
	var deck := ["9f5d33","ab703e","98532d","b77a40"]
	var a := _section(-1)
	for i: int in 24:
		var b := _section((i+1)/12.0-1.0)
		_panel(a[7]*Vector3(-1,1,1),a[7],b[7],b[7]*Vector3(-1,1,1),Color(deck[i%4]))
		for side: float in [-1.0,1.0]:
			var mirror := Vector3(side,1,1)
			for j: int in paints.size():
				var tone := Color(paints[j]).darkened(0.08 if (i+3*j)%7<2 else 0.0)
				if side>0:
					_panel(a[j],b[j],b[j+1],a[j+1],tone)
				else:
					_panel(b[j]*mirror,a[j]*mirror,a[j+1]*mirror,b[j+1]*mirror,tone)
			var rim: Vector3 = (a[5]+b[5])*0.5*mirror
			_spar(a[5]*mirror,b[5]*mirror,0.095,"713522")
			if i%3==1:
				s.box(hull,rim+Vector3.UP*0.048,Vector3(0.065,0.056,0.065),BRASS)
		a = b
	for side: float in [-1.0,1.0]:
		var end := _rail(side)
		s.box(hull,Vector3(0,end.y/2-0.18,end.z),Vector3(end.x*2,end.y+0.36,0.093),TAR)
		s.box(hull,end*Vector3(0,1,1),Vector3(end.x*2+0.24,0.13,0.15),dye)
	# The merchant's single painted eye on the broad, square bow.
	var bow := _rail(1.0)
	if bow.x > 0.4:
		var eye := Vector3(0,bow.y-0.41,bow.z+0.054)
		s.box(hull,eye,Vector3(bow.x*1.9,0.38,0.035),dye)
		s.box(hull,eye+Vector3.BACK*0.026,Vector3(0.62,0.12,0.03),BRASS)
		s.box(hull,eye+Vector3.BACK*0.045,Vector3(0.4,0.25,0.022),"ffe4a4")
		s.box(hull,eye+Vector3.BACK*0.064,Vector3(0.17,0.20,0.023),"231e26")

func _spar(a: Vector3, b: Vector3, thick: float, tint: String) -> void:
	var size := Vector3(thick,thick,a.distance_to(b)+thick*0.3)
	s.tilted_box(hull,(a+b)/2,size,tint,Basis.looking_at(b-a).get_euler())

## Bamboo half hoops under sun-bleached woven reed mats.
func _hood(start: float, finish: float, cloth: Color) -> void:
	var last := PackedVector3Array()
	for j: int in 17:
		var z: float = lerpf(start,finish,j/16.0)*d
		var arch := PackedVector3Array()
		for k: int in 17:
			var theta: float = (k-8)*PI/16.0
			var p := Vector3(sin(theta)*w*0.397,0.76+(0.94-0.04*absf(sin(j*PI/4.0)))*cos(theta),z)
			arch.append(p)
			if k>0:
				if j%4==0:
					_spar(arch[k-1],p,0.046,"603628")
				if j>0:
					var stripe: Color = cloth.darkened(0.06*((j+3*k)%4))
					if j in [2,15]:
						stripe = Color("d9b783")
					elif j in [1,16] or k in [2,15]:
						stripe = Color(dye)
					elif k in [7,8,9,10]:
						stripe = stripe.lerp(Color("debf81"),0.07+0.035*sin(k*2.5+j))
					_panel(last[k-1],last[k],p,arch[k-1],stripe)
		last = arch
	# The front hangs open. A rolled flap and a deep shadow over the hold.
	var face := Vector3(0,0.95,finish*d-0.065)
	s.box(hull,face,Vector3(w*0.62,0.86,0.08),TAR)
	s.box(hull,face+Vector3.UP*0.49,Vector3(w*0.54,0.15,0.19),HEMP)
	for side: float in [-1.0,1.0]:
		s.box(hull,face+Vector3(side*w*0.265,-0.036,0.06),Vector3(0.102,1.0,0.1),"854327")
		s.box(hull,Vector3(side*w*0.39,0.75,(start+finish)*d/2),Vector3(0.12,0.09,(finish-start)*d+0.14),BRASS)

func _bales(fraction: float, count: int) -> void:
	for i: int in count:
		var x: float = (i-0.5)*0.63 if i<2 and count>1 else 0.0
		var at := Vector3(x,DECK+0.23+(0.46 if i==2 else 0.0),fraction*d)
		s.box(hull,at,Vector3(0.58,0.46,0.78),["c98043","e4b570",dye][i])
		for end: float in [-1.0,1.0]:
			s.box(hull,at+Vector3.BACK*(end*0.21),Vector3(0.60,0.48,0.049),"562d24")
		s.box(hull,at,Vector3(0.046,0.50,0.81),HEMP)

func _mast(air: VoxelAmbience, fraction: float, height: float, skew: float, pennant: String) -> void:
	var z: float = fraction*d
	var peak := Vector3(0,height,z)
	s.box(hull,Vector3(0,height/2,z),Vector3(0.125,height,0.125),"70371f")
	s.box(hull,peak,Vector3(0.16,0.14,0.16),BRASS)
	for y: float in [0.77,height-0.58,height-0.7]:
		s.box(hull,Vector3(0,y,z),Vector3(0.155,0.083,0.155),HEMP)
	# Bundled sail with a loop of rope around each fold and a pair of lifts.
	var middle := Vector3(-0.125,height*0.57,z)
	var axis := Vector3(skew,-0.19,1).normalized()*d*0.244
	_spar(middle-axis,middle+axis,0.096,TAR)
	for i: int in 11:
		var t: float = (i-5)/6.0
		var p := middle+axis*t-Vector3.UP*0.126
		var thickness: float = 0.31 if i%3==2 else 0.265
		_spar(p-axis/12,p+axis/12,thickness,"f7da9a" if i%2 else "d79d55")
		if i%3==0:
			_spar(p-axis*0.016,p+axis*0.016,0.318,dye if i in [0,9] else "663424")
	for side: float in [-1.0,1.0]:
		var knot := peak-Vector3.UP*0.64
		_spar(knot,middle+axis*0.93*side,0.032,"472e22")
		_spar(knot,_rail(side*0.88)*Vector3(0.86,1,1),0.035,"5a3020")
	var flag := Node3D.new()
	flag.position = peak-Vector3.UP*0.28
	hull.add_child(flag)
	for i: int in 10:
		var u: float = (i+0.5)/10.0
		var centre := Vector3(u*1.38,-0.18*u*u,sin(u*6.7)*0.07)
		var turn := Vector3(0,-cos(u*6.7)*0.34,-0.26*u)
		s.tilted_box(flag,centre,Vector3(0.16,0.38-0.27*u,0.042),HEMP if i==1 else pennant,turn)
	if air != null:
		air.flutter(flag,z+height*2.3)
