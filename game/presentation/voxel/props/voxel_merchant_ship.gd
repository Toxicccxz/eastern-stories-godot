extends RefCounted

## Flat-bottomed merchantmen and the boatmen's small skiff. Tarred
## strakes, planked deck and cane hoods ride the existing swell.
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
var bitts := PackedVector3Array()

func draw(shapes: Shapes, parent: Node3D, air: VoxelAmbience, beam: float, length: float, rig: String) -> void:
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
			_hood(-0.33,-0.11,Color("385969"),[0.74,1.2,1.43,1.54,1.61,1.61,1.61,1.61,1.61])
			_mast(air,0.015,4.45,0.24,"e19942")
			_bales(0.18,3)
		"vermilion":
			dye = "a34634"
			_hood(-0.34,0.045,Color("843e32"),[0.74,1.14,1.39,1.52,1.63,1.74,1.85,1.94,1.94])
			_mast(air,0.15,3.64,-0.33,"dd472c")
			_bales(0.245,1)
		_:
			dye = "b37034"
			_hood(-0.32,-0.03,Color("aa7e52"),[0.74,1.16,1.38,1.51,1.62,1.69,1.74,1.74,1.74])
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
	if rig != "fishing":
		_bitts()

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

## Store both eyes in deck space. One takes the line, the other a gull.
func _bitts() -> void:
	for side: float in [-1.0,1.0]:
		var base: Vector3 = _rail(0.71)*Vector3(side*0.96,1,1)
		s.box(hull,base+Vector3.UP*0.17,Vector3(0.158,0.57,0.158),TAR)
		s.box(hull,base+Vector3.UP*0.43,Vector3(0.19,0.08,0.19),BRASS)
		bitts.append(base+Vector3.UP*0.22)

func moor(post: Vector3, end: int, air: VoxelAmbience) -> void:
	for turn: int in range(-1,2):
		s.box(hull,bitts[end] + Vector3.UP*0.054*turn, Vector3(0.195,0.049,0.195), HEMP if turn else "b67b44")
	var fixed := hull.get_parent_node_3d()
	var line := Mooring.new()
	line.name = "Mooring"
	fixed.add_child(line)
	line.rig(s, air, hull, fixed.transform.affine_inverse() * post, bitts[end], bitts[1-end])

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

## Stepped split-cane mats. The ribs turn down at each step. Two or
## three bays, with broad sun-bleached bands lashed over the outer hoops.
func _hood(start: float, finish: float, cloth: Color, rise: Array[float]) -> void:
	var span := (finish-start)*d
	var bays := 2 if span < 1.65 else 3
	var step := w*0.794/15.0
	for column: int in range(-7,8):
		var k := 7-absi(column)
		var x := column*step
		var y := (rise[k]+rise[k+1])*0.5
		var depth := rise[k+1]-rise[k]+0.076
		for j: int in bays:
			var z := start*d+(j+0.5)*span/bays
			var stripe := cloth.darkened(0.052*posmod(2*j+column,4))
			if k>=4:
				stripe = stripe.lerp(Color("e8ce94"),0.08+0.047*sin(k*2.5+j))
			s.box(hull, Vector3(x,y,z), Vector3(step,depth,span/bays), stripe.to_html(false))
		for hoop: int in bays+1:
			var z := start*d+hoop*span/bays
			var edge := hoop==0 or hoop==bays
			s.box(hull, Vector3(x,y,z), Vector3(step,depth+0.073,0.083), "583428")
			if edge:
				var inset := z + (0.109 if hoop==0 else -0.109)
				s.box(hull, Vector3(x,y,inset), Vector3(step,depth+0.036,0.113), dye if k%3 else HEMP)
			elif k==1 or k==4:
				s.box(hull, Vector3(x,rise[k+1]+0.086,z), Vector3(step*0.65,0.04,0.115), HEMP)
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


## The tide lifts only the ship end of the hawser. Each segment follows the
## changing slack, drawing as one mesh even in the normal walking view.
class Mooring extends MultiMeshInstance3D:
	var gull: HarbourGull
	var knots := PackedVector3Array()
	var _air: VoxelAmbience
	var _hull: Node3D
	var _post: Vector3
	var _eye: Vector3
	var _cap: Vector3
	var _length: float
	var _perch: Node3D
	var _last: float

	func rig(shapes: Shapes, air: VoxelAmbience, boat: Node3D, post: Vector3, eye: Vector3, spare: Vector3) -> void:
		_air = air
		_hull = boat
		_post = post
		_eye = eye
		_cap = spare + Vector3.UP * 0.25
		_length = post.distance_to(boat.transform * eye) + 0.071
		material_override = shapes.material("d69b58")
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = shapes.cube
		knots.resize(10)
		multimesh.instance_count = knots.size()-1
		_line()
		if air == null:
			set_process(false)
			return
		_last = air.clock
		# The bird's flight rig launches along +X. Turn that out over
		# the bow and a little to seaward, clear of the stays.
		_perch = Node3D.new()
		_perch.position = boat.transform * _cap
		_perch.rotation.y = boat.rotation.y - PI/2 + signf(spare.x)*0.47
		add_child(_perch)
		var reach := 5.17 - signf(spare.x)*0.38
		gull = HarbourGull.new(shapes, _perch, reach)
		gull.bird.visible = air.night < 0.5

	func _process(_delta: float) -> void:
		if not is_instance_valid(_air) or not is_instance_valid(_hull) or _last == _air.clock:
			return
		var delta := _air.clock - _last
		_last = _air.clock
		advance(delta, _air.observer, _air.night)

	func advance(delta: float, observer: Vector2, night: float) -> void:
		_line()
		if _perch == null:
			return
		_perch.position = _hull.transform * _cap
		gull.bird.visible = night < 0.5
		# Finish an interrupted circuit under cover of darkness. A delayed
		# take-off should not be saved up for the next morning.
		var player := Vector3.INF
		if gull.bird.visible and observer.is_finite():
			var frame := get_parent_node_3d().transform * _perch.transform
			player = gull._perch + frame.affine_inverse() * VoxelMapGeometry.point(observer)
		gull.advance(delta, player)

	func _line() -> void:
		var end := _hull.transform * _eye
		# Shallow parabolic sag approaches zero as the rope pulls taut.
		var slack := sqrt(maxf(0.0, _length*_length - _post.distance_squared_to(end))) * 0.43
		knots[0] = _post
		for i: int in multimesh.instance_count:
			var t := float(i + 1) / multimesh.instance_count
			knots[i+1] = _post.lerp(end, t) - Vector3.UP * (4.0 * t * (1.0 - t) * slack)
			var a := knots[i]
			var b := knots[i+1]
			var span := b - a
			var basis := Basis.looking_at(span).scaled_local(Vector3(0.062, 0.062, span.length() + 0.015))
			multimesh.set_instance_transform(i, Transform3D(basis, (a + b) * 0.5))


## Same alert, preen, flush and return as the cliff birds, but with a white
## breast, yellow webbed feet and long silver primaries with black tips.
class HarbourGull extends "res://presentation/voxel/actors/voxel_perching_crow.gd":
	func _init(shapes: Shapes, parent: Node3D, reach: float) -> void:
		super(shapes, parent, {"flight_radius":reach})
		bird.name = "BowGull"
		# Launching from a low bow, climb enough for a downstroke at
		# the lowest part of the turn, even at the trough of the swell.
		_rim.y = 1.5

	func _build(shapes: Shapes) -> void:
		bird.add_child(_body)
		bird.add_child(_feet)
		_body.add_child(_head)
		_body.add_child(_tail)
		for joint: Node3D in [_body, _head, _feet, _tail]:
			shapes.compact[joint] = true
		shapes.box(_body, Vector3.ZERO, Vector3(0.29,0.246,0.466), "fff4d8")
		shapes.box(_body, Vector3(0,0.092,-0.05), Vector3(0.254,0.14,0.409), "aab9c4")
		shapes.box(_body, Vector3(0,-0.029,0.144), Vector3(0.253,0.22,0.224), "f4ede0")
		_tail.position = Vector3(0,0.018,-0.181)
		for k: int in range(-2,3):
			var length := 0.313 - 0.037 * absi(k)
			shapes.box(_tail, Vector3(k*0.057,0,-length*0.5), Vector3(0.057,0.052,length), "e4eff0")
		shapes.box(_head, Vector3(0,0.02,0.03), Vector3(0.217,0.2,0.24), "fffaf0")
		shapes.box(_head, Vector3(0,0,0.21), Vector3(0.087,0.061,0.17), "ffba31")
		shapes.box(_head, Vector3(0,-0.018,0.289), Vector3(0.072,0.064,0.044), "df5325")
		_feet.position.y = 0.192
		for side: int in [-1,1]:
			shapes.box(_head, Vector3(side*0.106,0.045,0.081), Vector3(0.026,0.047,0.055), "172532")
			shapes.box(_feet, Vector3(side*0.048,-0.073,0), Vector3(0.035,0.194,0.039), "e88f22")
			shapes.box(_feet, Vector3(side*0.048,-0.174,0.024), Vector3(0.075,0.036,0.121), "ffbd45")
			var wing := Node3D.new()
			var tips := Node3D.new()
			_body.add_child(wing)
			wing.add_child(tips)
			_wings.append(wing)
			_tips.append(tips)
			shapes.compact[wing] = true
			shapes.compact[tips] = true
			wing.position = Vector3(side*0.135,0.082,0.106)
			shapes.box(wing, Vector3(side*0.18,0,-0.061), Vector3(0.38,0.082,0.225), "c9d7db")
			shapes.box(wing, Vector3(side*0.154,-0.016,-0.179), Vector3(0.306,0.053,0.102), "fbf7eb")
			tips.position.x = side*0.345
			shapes.box(tips, Vector3(side*0.116,-0.004,-0.065), Vector3(0.255,0.062,0.209), "a3b4c1")
			for j: int in 4:
				shapes.box(tips, Vector3(side*(0.225+j*0.066),-0.018-j*0.009,-0.094-j*0.049),
					Vector3(0.081,0.044,0.149-j*0.019), "263343")
			shapes.box(tips, Vector3(side*0.36,0.006,-0.181), Vector3(0.045,0.042,0.059), "f9f5e6")
