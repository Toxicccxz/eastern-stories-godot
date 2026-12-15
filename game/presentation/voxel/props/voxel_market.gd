extends RefCounted

## A cloth stall on the map's trestle. The shade can overhang it, everything
## that reaches the street (poles, feet, reserves) stays on the blocked box.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const WOOD := "713822"
const GOLD := "efb755"
var s: Shapes
var root: Node3D
var air: VoxelAmbience
var round_mesh := CylinderMesh.new()

func stall(shapes: Shapes, parent: Node3D, ambience: VoxelAmbience, w: float, d: float, data: Dictionary) -> void:
	s = shapes
	root = parent
	air = ambience
	round_mesh.radial_segments = 8
	round_mesh.rings = 0
	round_mesh.height = 1.0
	var colours: Array = data["awning"]
	var cloth := Color(String(colours[0]))
	var trim: String = String(colours[1])
	var goods: String = String(data["goods"])
	# Stock is laid out in counter widths, even when the trestle is turned.
	var display := Node3D.new()
	display.position.y = 0.895
	display.scale = Vector3(w/1.5,1.0,d)
	root.add_child(display)
	s.merge(display,root)
	_trestle(w,d,cloth.darkened(0.24).to_html(false),trim,goods)
	_canopy(w,d,cloth,trim,float(data["drape"]))
	match goods:
		"toys": _toys(display)
		"cakes","buns": _food(display,goods=="buns")
		"pottery": _pots(display)

func _roll(into: Node3D, at: Vector3, diameter: float, h: float, colour: String) -> void:
	s._instance(into,Transform3D(Basis.from_scale(Vector3(diameter,h,diameter)),at),colour,round_mesh)

func _trestle(w: float, d: float, apron: String, trim: String, goods: String) -> void:
	for side: float in [-1.0,1.0]:
		for end: float in [-1.0,1.0]:
			var foot := Vector3(side*(w/2-0.105),0.42,end*(d/2-0.10))
			s.box(root,foot,Vector3(0.105,0.84,0.105),WOOD)
			s.box(root,foot-Vector3.UP*0.36,Vector3(0.14,0.12,0.14),"3d2621")
		s.box(root,Vector3(0,0.76,side*(d/2-0.042)),Vector3(w,0.126,0.078),"64351f")
		# Dyed cotton on both sides, sun-bleached at the fold.
		s.box(root,Vector3(0,0.545,side*(d/2+0.012)),Vector3(w*0.62,0.60,0.035),apron)
		for y: float in [0.30,0.36,0.80]:
			s.box(root,Vector3(0,y,side*(d/2+0.033)),Vector3(w*0.62,0.027,0.02),trim)
		for j: int in 3:
			var at := Vector3((j-1)*w*0.19,0.57,side*(d/2+0.034))
			s.tilted_box(root,at,Vector3(0.166,0.166,0.022),trim,Vector3(0,0,PI/4))
			s.tilted_box(root,at+Vector3.BACK*side*0.014,Vector3(0.093,0.093,0.012),apron,Vector3(0,0,PI/4))
		# Small baskets at each open end, the day's supplies spilling over.
		for j: int in 2:
			var low := Vector3(side*w*0.36,0,(j-0.5)*d*0.37)
			var h: float = 0.34+side*0.08+j*0.12
			var diameter: float = minf(w*0.23,d*0.34)
			_basket(root,low,diameter,h)
			low.y = h+0.029
			match goods:
				"buns":
					for k: int in 4:
						s.tilted_box(root,low+Vector3(0.05*(k-1.5),0.07,0),Vector3(0.068,0.264,0.12),["5c8a39","93b341","a2cc56"][k%3],Vector3(0,0,(1.5-k)*0.42))
				"cakes":
					for k: int in 4:
						s.box(root,low+Vector3(cos(k*PI/2)*0.084,0.036*k,sin(k*PI/2)*0.084),Vector3.ONE*0.123,"e84020" if k%2 else "fe982f")
				"pottery":
					_roll(root,low,diameter*0.86,0.076,"a9d3bc")
					_roll(root,low+Vector3.UP*0.052,diameter*0.72,0.054,"377d79")
				"toys":
					_roll(root,low,diameter*0.86,0.08,"ce3928")
					_roll(root,low+Vector3.UP*0.082,diameter*0.72,0.09,"eaba56")
	for i: int in 5:
		s.box(root,Vector3(0,0.84,(i-2)*d/5),Vector3(w,0.105,d/5-0.008),["b76d37","9f552d","be7948"][i%3])

## The sag between the battens, cross-folds in the weave and lift at each corner.
func _cloth(u: float, t: float, w: float, d: float, drop: float) -> Vector3:
	var fold: float = 0.035*sin(u*PI*4.0)+0.017*sin(u*PI*8.0)
	var y: float = 2.91+0.15*u*u-0.19*sin(PI*t)+fold-drop*t
	return Vector3(u*w,y,d*(t-0.5)-0.27)

func _canopy(width: float, depth: float, tint: Color, trim: String, drop: float) -> void:
	var w: float = width/2+0.55
	var d: float = depth+0.46
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count: int = 24
	var main: String = tint.to_html(false)
	var tones: Array[String] = [main,tint.lightened(0.13).to_html(false),main,tint.darkened(0.14).to_html(false)]
	for i: int in count:
		var u: float = i*2.0/count-1.0
		var v: float = u+2.0/count
		for j: int in 7:
			var t: float = j/7.0
			var next: float = (j+1)/7.0
			var colour: String = trim if i in [1,22] or j==6 else tones[i%4]
			var a: Vector3 = _cloth(u,t,w,d,drop)
			var b: Vector3 = _cloth(v,t,w,d,drop)
			var c: Vector3 = _cloth(v,next,w,d,drop)
			var f: Vector3 = _cloth(u,next,w,d,drop)
			_face(cloth,a,b,c,colour)
			_face(cloth,a,c,f,colour)
	_finish(cloth,root)
	var post: float = width/2-0.072
	for side: float in [-1.0,1.0]:
		for end: float in [-1.0,1.0]:
			var z: float = end*(depth/2-0.078)
			var t: float = (z+0.27)/d+0.5
			var h: float = _cloth(side*post/w,t,w,d,drop).y-0.055
			var top := Vector3(side*post,h,z)
			s.box(root,top-Vector3.UP*h*0.5,Vector3(0.075,h,0.075),WOOD)
			s.tilted_box(root,top-Vector3(side*0.16,0.26,0),Vector3(0.058,0.43,0.06),"a96932",Vector3(0,0,side*0.74))
			for j: int in 3:
				s.box(root,top-Vector3.UP*(0.10+j*0.046),Vector3(0.095,0.033,0.095),"ddaf74")
		# A bamboo rib runs from under the cloth to each corner post.
		var start: Vector3 = _cloth(side*post/w,0,w,d,drop)-Vector3.UP*0.085
		for k: int in 4:
			var end: Vector3 = _cloth(side*post/w,(k+1)/4.0,w,d,drop)-Vector3.UP*0.085
			var pitch: float = atan((start.y-end.y)/(end.z-start.z))
			s.tilted_box(root,(start+end)/2,Vector3(0.074,0.091,start.distance_to(end)+0.018),WOOD,Vector3(pitch,0,0))
			start = end
		s.box(root,Vector3(0,2.83-(drop if side>0.0 else 0.0),side*d/2-0.27),Vector3(w*2+0.15,0.085,0.085),WOOD)
	# Short strips of hem, each dipped in dye and tied to the front batten.
	for k: int in 6:
		var hem := Node3D.new()
		# Only cast the canopy, so moving threads do not invalidate lamp shadows.
		hem.set_meta("no_shadow", true)
		hem.position = _cloth((k-2.5)/3,1,w,d,drop)
		root.add_child(hem)
		var span: float = w/3-0.016
		var h: float = 0.26+sin(1.37*k)*0.039
		s.box(hem,Vector3(0,-h/2,0),Vector3(span,h,0.044),tones[k%4])
		s.box(hem,Vector3(0,-h+0.03,0),Vector3(span,0.034,0.055),trim)
		s.box(hem,Vector3(0,-h-0.025,0),Vector3(span*0.72,0.064,0.04),tones[k%4])
		s.tilted_box(hem,Vector3(0,-0.10,0.025),Vector3(0.086,0.086,0.018),trim,Vector3(0,0,PI/4))
		if air != null:
			air.sway(hem,root.position.z+k*0.57,0.12)
	var hook := Vector3(-post-0.2,2.84-drop,d/2-0.27)
	silk(s,root,air,hook,"ff6824:glow",0.87)
	var lamp := OmniLight3D.new()
	lamp.position = hook+Vector3(0.34,-0.68,0.31)
	lamp.light_color = Color("ffbe76")
	lamp.omni_range = 3.0
	lamp.set_meta("day_energy",0.55)
	lamp.set_meta("night_energy",1.4)
	lamp.set_meta("flicker",0.05)
	root.add_child(lamp)

## Paper over ribs, brass hoops and a tassel. Sway about the hook, not the middle.
static func silk(shapes: Shapes, parent: Node3D, ambience: VoxelAmbience, hook: Vector3, paper: String, size: float) -> void:
	var lantern := Node3D.new()
	lantern.position = hook
	lantern.scale = Vector3.ONE*size
	lantern.set_meta("light_fixture",true)
	parent.add_child(lantern)
	shapes.box(lantern,Vector3(0,-0.10,0),Vector3(0.025,0.20,0.025),"3d2621")
	for j: int in 5:
		var r: float = 0.38-0.024*(j-2)*(j-2)
		shapes.box(lantern,Vector3(0,-0.255-j*0.082,0),Vector3(r,0.081,r),paper)
	for side: float in [-1.0,1.0]:
		shapes.box(lantern,Vector3(0,-0.42+side*0.25,0),Vector3(0.23,0.073,0.23),"64231a")
		shapes.box(lantern,Vector3(0,-0.42+side*0.21,0),Vector3(0.31,0.028,0.31),GOLD)
	shapes.box(lantern,Vector3(0,-0.805,0),Vector3(0.051,0.26,0.051),"d84623")
	shapes.box(lantern,Vector3(0,-0.74,0),Vector3(0.086,0.074,0.086),GOLD)
	if ambience != null:
		ambience.sway(lantern,parent.position.x+hook.x*0.57+hook.z*0.91,0.085)

## The map's local reveal shader culls back faces. The underside is darker, and
## its normal reversed, so a low or turned view can still see the fabric.
func _face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: String) -> void:
	var normal: Vector3 = (c-a).cross(b-a).normalized()
	for front: bool in [true,false]:
		surface.set_normal(normal if front else -normal)
		surface.set_color((Color(tint) if front else Color(tint).darkened(0.13)).srgb_to_linear())
		surface.add_vertex(a)
		surface.add_vertex(b if front else c)
		surface.add_vertex(c if front else b)

func _finish(surface: SurfaceTool, parent: Node3D) -> void:
	var piece := MeshInstance3D.new()
	piece.mesh = surface.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.93
	piece.material_override = mat
	parent.add_child(piece)

func _basket(parent: Node3D, base: Vector3, d: float, h: float) -> void:
	_roll(parent,base+Vector3.UP*h/2,d,h,"c8843e")
	for i: int in 3:
		_roll(parent,base+Vector3.UP*(0.02+(h-0.04)*0.5*i),d+0.025,0.033,"874627" if i==1 else "efbd6c")
	_roll(parent,base+Vector3.UP*h,d*0.88,0.018,"69391f")

func _food(parent: Node3D, buns: bool) -> void:
	for tray: int in 2:
		var base := Vector3(-0.34+tray*0.68,0,0.09 if buns else -0.065)
		var tiers: int = (3 if tray==1 else 1) if buns else 1
		var h: float = 0.205 if buns else 0.13+tray*0.073
		for j: int in tiers:
			_basket(parent,base,0.64,h)
			base.y += h
		for k: int in 6:
			var a: float = k*TAU/5
			var at: Vector3 = base+Vector3(cos(a),0,sin(a))*(0.188 if k<5 else 0.0)
			_roll(parent,at+Vector3.UP*0.052,0.193,0.11,"ffefce" if buns else "dd8121")
			_roll(parent,at+Vector3.UP*0.126,0.143,0.04,"fff4d9" if buns else "ffce72")
			_roll(parent,at+Vector3.UP*0.157,0.060,0.04,"fdd387" if buns else "bf4722")
		if air != null and tray==1:
			# Outside the occluder, whose reveal material would make the vapour solid.
			var lip: Vector3 = parent.global_transform*(base+Vector3(-0.14,0.15,0.15))
			air.smoke(air,air.to_local(lip),"fff2d6",8 if buns else 5,0.22 if buns else 0.165)
	if buns:
		# A bamboo lid propped against the back of the stack.
		s.tilted_box(parent,Vector3(-0.32,0.29,-0.32),Vector3(0.50,0.52,0.06),"dc9f5c",Vector3(-0.13,0,0.18))
	else:
		# Skewers of hawthorn fanned out beside the hot cakes.
		for i: int in 5:
			var angle: float = (i-2)*0.18
			var grip := Vector3(0.35,0.16,0.41)
			var stick := Vector3(-sin(angle),cos(angle),0)
			s.tilted_box(parent,grip+stick*0.52,Vector3(0.024,1.04,0.024),GOLD,Vector3(0,0,angle))
			for j: int in 4:
				s.box(parent,grip+stick*(0.55+j*0.134),Vector3.ONE*0.121,"ed3d20" if j%2 else "c7261c")
		_basket(parent,Vector3(0.35,0,0.41),0.24,0.35)

func _pots(parent: Node3D) -> void:
	for i: int in 4:
		for j: int in 2:
			var base := Vector3((i-1.5)*0.32,0,(j-0.5)*0.36)
			var glaze: String = ["31777a","a75327","818c66","dfcb9f","33536d"][(i+j*3)%5]
			var h: float = 0.18+fposmod(i*0.17+j*0.34,0.31)
			_roll(parent,base+Vector3.UP*h*0.5,0.23,h,glaze)
			_roll(parent,base+Vector3.UP*h*0.58,0.287,h*0.56,glaze)
			_roll(parent,base+Vector3.UP*h*0.73,0.294,0.025,"f6d08a")
			_roll(parent,base+Vector3.UP*(h+0.04),0.14,0.10,glaze)
			_roll(parent,base+Vector3.UP*(h+0.10),0.17,0.045,"d7b488")
			_roll(parent,base+Vector3.UP*(h+0.126),0.124,0.014,"341c16")

func _toys(parent: Node3D) -> void:
	for i: int in 4:
		var at := Vector3((i-1.5)*0.288,0,0.20+sin(i*3.7)*0.096)
		_roll(parent,at+Vector3.UP*0.12,0.234,0.23,["c83526","286489","f1a338","3c9d8d"][i])
		s.box(parent,at+Vector3.UP*0.33,Vector3.ONE*0.219,"ffe7b8")
		_roll(parent,at+Vector3.UP*0.457,0.252,0.092,"643527")
		for side: float in [-1.0,1.0]:
			s.box(parent,at+Vector3(side*0.052,0.35,0.11),Vector3(0.032,0.042,0.022),"35212a")
	# A spin about local Y on a tipped axle turns the wheel in the vertical plane.
	var pole := Vector3(0.54,1.07,0.41)
	_roll(parent,Vector3(pole.x,pole.y/2,pole.z),0.045,pole.y,"bc7031")
	var axle := Node3D.new()
	axle.position = pole
	axle.rotation = Vector3(PI/2,0.51,0)
	parent.add_child(axle)
	var wheel := Node3D.new()
	wheel.set_meta("no_shadow", true)
	axle.add_child(wheel)
	for i: int in 5:
		var a: float = TAU*i/5
		var spoke := Vector3(sin(a),0,cos(a))
		s.tilted_box(wheel,spoke*0.20,Vector3(0.14,0.044,0.32),["da3048","29977e","ffa62b","277eaf","dd2f5f"][i],Vector3(0,a+0.34,0.38))
		s.tilted_box(wheel,spoke*0.25+Vector3.UP*0.042,Vector3(0.058,0.033,0.19),GOLD,Vector3(0,a,0))
	s.box(wheel,Vector3.UP*0.067,Vector3.ONE*0.11,"ffdd57")
	if air != null:
		air.spin(wheel,3.4)
	# A kite tied above the canopy, eyes painted on either wing.
	var kite := Node3D.new()
	kite.position = Vector3(0.78,2.97,-0.35)
	kite.rotation.y = 0.53
	parent.add_child(kite)
	s.tilted_box(parent,Vector3(0.64,1.485,-0.35),Vector3(0.048,3.02,0.048),WOOD,Vector3(0,0,-0.095))
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0,1.0]:
		var tip := Vector3(side*0.74,0.125,-0.13)
		var corner := Vector3(side*0.36,-0.27,-0.055)
		_face(cloth,Vector3.ZERO,Vector3.UP*0.44,tip,"f04a25")
		_face(cloth,Vector3.ZERO,tip,corner,"ffb02b")
		_face(cloth,Vector3.ZERO,corner,Vector3.DOWN*0.43,"c12a30")
		s.box(kite,Vector3(side*0.26,0.117,-0.02),Vector3(0.205,0.207,0.074),"fff2a9")
		s.box(kite,Vector3(side*0.234,0.11,0.029),Vector3(0.105,0.13,0.055),"2e2430")
		var tail := Node3D.new()
		tail.position = corner
		tail.set_meta("no_shadow", true)
		kite.add_child(tail)
		for j: int in 4:
			s.tilted_box(tail,Vector3(side*0.053*j,-0.14*j-0.066,0),Vector3(0.068,0.163,0.035),GOLD if j%2 else "cf3f26",Vector3(0,0,0.31*side))
		if air != null:
			air.sway(tail,side,0.19)
	_finish(cloth,kite)
