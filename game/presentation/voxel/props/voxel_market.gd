extends RefCounted

## A cloth stall on the map's trestle. The shade can overhang it, everything
## that reaches the street (poles, feet, reserves) stays on the blocked box.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const WOOD := "713822"
const GOLD := "efb755"
const Tableware = preload("res://presentation/voxel/props/voxel_tableware.gd")
const WOVEN := ["glass", "spice", "cloth"]
## Coarse cross-stitches on the three joined widths of cloth. A pinwheel flower,
## an ear of wheat, a curling cloud and the returning fret of a glazed bowl.
const STITCHES := {
	"tea": [".....###.", ".##..##..", "..##.#...", "...#o....", ".#######.", "..#####..", "...###..."],
	"toys": ["...##....", ".#.##..#.", ".##..###.", "..#.o.#..", ".###..##.", ".#..##.#.", "....##..."],
	"cakes": ["....o....", "..#.#.#..", "..#####..", ".#..#..#.", "..#####..", "....#....", "...##...."],
	"buns": ["...###...", "..#...#..", ".##.o.##.", "#...##..#", "#.......#", ".######..", "......##."],
	"pottery": ["####.####", "...#.#...", ".#.#.#.#.", ".###o###.", ".#.#.#.#.", "...#.#...", "####.####"],
}
var s: Shapes
var root: Node3D
var air: VoxelAmbience
var round_mesh := CylinderMesh.new()
var staffed := false
var canopy_z := -0.27

func _init() -> void:
	round_mesh.radial_segments = 8
	round_mesh.rings = 0
	round_mesh.height = 1.0

func stall(shapes: Shapes, parent: Node3D, ambience: VoxelAmbience, w: float, d: float, data: Dictionary) -> void:
	s = shapes
	root = parent
	air = ambience
	var colours: Array = data["awning"]
	var goods: String = String(data["goods"])
	if goods == "copper" and colours.is_empty():
		_trestle(root,w,d,"1c4857",GOLD,goods)
		_coppers(w,d)
		return
	var cloth := Color(String(colours[0]))
	var trim: String = String(colours[1])
	# Leave standing room behind the boards on the same blocked footprint.
	staffed = data.has("keeper") and goods in ["tea","cakes","toys","sweets","fish"]
	var counter := root
	var run := d
	if staffed:
		counter = Node3D.new()
		counter.position.z = 0.29
		root.add_child(counter)
		s.merge(counter,root)
		run -= 0.58
	# Stock is laid out in counter widths, even when the trestle is turned.
	var display := Node3D.new()
	display.position.y = 0.895
	display.scale = Vector3(w/1.5,1.0,run)
	counter.add_child(display)
	s.merge(display,root)
	var packed: bool = data.get("packed",false)
	_trestle(counter,w,run,cloth.darkened(0.24).to_html(false),trim,"" if packed else goods)
	_canopy(w,d,cloth,trim,float(data["drape"]),goods)
	if packed:
		cover_stock(s,counter,w,run,cloth)
		return
	if staffed:
		if goods in ["toys","sweets","fish"]:
			_show_wares(goods, data["keeper"], w, d)
			return
		_attend(data["keeper"],goods,d)
	match goods:
		"glass": _glass(w,d,trim)
		"spice": _spices(w,d)
		"cloth": _carpets(w,d,cloth,Color(trim))
		"toys": _toys(display)
		"tea": _tea(display)
		"cakes","buns": _food(display,goods=="buns")
		"pottery": _pots(display)

## An oiled cloth tied over the boards after closing. The posts, shade and
## trestle stay in place, even at the narrow counter in front of a keeper.
static func cover_stock(shapes: Shapes, counter: Node3D, w: float, d: float, cloth: Color) -> void:
	var cover := cloth.darkened(0.34)
	var length := w*0.76
	var depth := d*0.71
	shapes.box(counter,Vector3(-0.06,1.04,0),Vector3(length,0.29,depth),cover.to_html(false))
	shapes.box(counter,Vector3(-0.06,1.22,0),Vector3(length-0.10,0.08,depth*0.85),cover.lightened(0.12).to_html(false))
	for side: float in [-1.0,1.0]:
		var tie := -0.06+side*length*0.31
		shapes.box(counter,Vector3(tie,1.27,0),Vector3(0.04,0.03,depth+0.03),"c8a568")
		for end: float in [-1.0,1.0]:
			shapes.box(counter,Vector3(tie,1.08,end*depth/2),Vector3(0.04,0.38,0.035),"b78e50")


func _roll(into: Node3D, at: Vector3, diameter: float, h: float, colour: String) -> void:
	s._instance(into,Transform3D(Basis.from_scale(Vector3(diameter,h,diameter)),at),colour,round_mesh)

func _trestle(counter: Node3D, w: float, d: float, apron: String, trim: String, goods: String) -> void:
	for side: float in [-1.0,1.0]:
		for end: float in [-1.0,1.0]:
			var foot := Vector3(side*(w/2-0.105),0.42,end*(d/2-0.10))
			s.box(counter,foot,Vector3(0.105,0.84,0.105),WOOD)
			s.box(counter,foot-Vector3.UP*0.36,Vector3(0.14,0.12,0.14),"3d2621")
			# Worn brass corner straps, peened through the rail and leg.
			var strap := Vector3(foot.x,0.75,end*(d/2-0.003))
			s.box(counter,strap,Vector3(0.152,0.134,0.026),"995c29")
			s.box(counter,strap+Vector3(0,0.014,end*0.02),Vector3(0.06,0.06,0.025),"eaa652")
		s.box(counter,Vector3(0,0.76,side*(d/2-0.042)),Vector3(w,0.126,0.078),"64351f")
		# Dyed cotton on both sides, sun-bleached at the fold.
		s.box(counter,Vector3(0,0.545,side*(d/2+0.012)),Vector3(w*0.62,0.60,0.035),apron)
		for y: float in [0.30,0.36,0.80]:
			s.box(counter,Vector3(0,y,side*(d/2+0.033)),Vector3(w*0.62,0.027,0.02),trim)
		for j: int in 3:
			var at := Vector3((j-1)*w*0.19,0.57,side*(d/2+0.034))
			s.tilted_box(counter,at,Vector3(0.166,0.166,0.022),trim,Vector3(0,0,PI/4))
			s.tilted_box(counter,at+Vector3.BACK*side*0.014,Vector3(0.093,0.093,0.012),apron,Vector3(0,0,PI/4))
		# Small baskets at each open end, the day's supplies spilling over.
		for j: int in 2:
			var low := Vector3(side*w*0.36,0,(j-0.5)*d*0.37)
			var h: float = 0.34+side*0.08+j*0.12
			var diameter: float = minf(w*0.23,d*0.34)
			_basket(counter,low,diameter,h)
			low.y = h+0.029
			match goods:
				"buns":
					for k: int in 4:
						s.tilted_box(counter,low+Vector3(0.05*(k-1.5),0.07,0),Vector3(0.068,0.264,0.12),["5c8a39","93b341","a2cc56"][k%3],Vector3(0,0,(1.5-k)*0.42))
				"cakes":
					for k: int in 4:
						s.box(counter,low+Vector3(cos(k*PI/2)*0.084,0.036*k,sin(k*PI/2)*0.084),Vector3.ONE*0.123,"e84020" if k%2 else "fe982f")
				"pottery":
					_roll(counter,low,diameter*0.86,0.076,"a9d3bc")
					_roll(counter,low+Vector3.UP*0.052,diameter*0.72,0.054,"377d79")
				"toys":
					_roll(counter,low,diameter*0.86,0.08,"ce3928")
					_roll(counter,low+Vector3.UP*0.082,diameter*0.72,0.09,"eaba56")
	for i: int in 5:
		var z: float = (i-2)*d/5
		s.box(counter,Vector3(0,0.84,z),Vector3(w,0.105,d/5-0.008),["b76d37","9f552d","be7948"][i%3])
		# Broken streaks along the grain where the counter has been rubbed bare.
		var shift: float = 0.21*sin(4.1*i+root.position.x)
		s.box(counter,Vector3(w*shift,0.892,z+d*0.046),Vector3(w*0.48,0.008,0.037),"db9652")
		s.box(counter,Vector3(-w*shift,0.892,z-d*0.025),Vector3(w*0.29,0.007,0.025),"814025")

## The sag between the battens, cross-folds in the weave and lift at each corner.
func _cloth(u: float, t: float, w: float, d: float, drop: float) -> Vector3:
	var phase: float = u*PI*4.0+drop*3.0+0.41*sin(t*PI+u*2.2)
	var fold: float = 0.035*sin(phase)+0.015*sin(2.0*phase)
	var y: float = 2.91+0.15*u*u-(0.19+0.04*u)*sin(PI*t)+fold-drop*t
	if staffed:
		y = 2.66+0.05*u*u-0.08*sin(PI*t)+fold-drop*t
	return Vector3(u*w,y,d*(t-0.5)+canopy_z)

## The folds catch light on their own. A few broken lengths of pale yarn and
## uneven dye across the warp stay visible when the sun changes direction.
func _weave(i: int, j: int, motif: Array, dye: Color, yarn: Color) -> Color:
	var wear: float = 0.055+0.035*sin(i*1.71)+0.035*cos(j*2.3+i*0.46)
	var colour: Color = dye.lerp(Color("ffe0aa"),maxf(0.0,wear))
	if i in [1,33] or j in [1,15]:
		colour = yarn
	elif i in [0,34] or j in [0,16]:
		colour = dye.darkened(0.31)
	elif j in [3,13] and i%3 != 1:
		colour = dye.lerp(yarn,0.48)
	elif not motif.is_empty() and i >= 4 and i <= 30 and j >= 5 and j <= 11:
		var stitch: String = motif[j-5][(i-4)%9]
		if stitch == "#":
			colour = dye.lerp(yarn,0.84 if i >= 13 and i <= 21 else 0.48)
		elif stitch == "o":
			colour = Color("fff0b4")
	return colour.darkened(0.11 if i in [2,12,22,32] else 0.05 if j%2 == 0 else 0.0)

## Three medallions on the carpets. The same border frames a string of
## faceted beads over the glass and a sun over the turmeric.
func _kilim(i: int, j: int, dye: Color, gold: Color, goods: String = "cloth") -> Color:
	var border: int = mini(mini(i,34-i),mini(j,16-j))
	var x: int = absi((i+8)%10-5)
	var y: int = absi(j-8)
	var thread := dye
	var ink := Color("34273b")
	if border == 0 or border == 3:
		thread = dye.lerp(ink,0.52)
	elif border == 1:
		thread = gold
	elif border == 2:
		thread = ink if (i+j)%2 else dye.lightened(0.37)
	elif goods == "glass":
		var facet := absi((i+4)%6-3)
		if facet+y == 3 or y == 4 and facet == 0:
			thread = gold
		elif facet+y < 3:
			thread = Color("cbedc6") if j < 8 and i%6 < 5 else Color("174278")
	elif goods == "spice":
		var dx := absi(i-17)
		if dx+y < 5 or (dx == y and y <= 3):
			thread = Color("cf5725") if dx+y <= 2 else gold
		elif y == 0 or y <= (dx-6)%4:
			thread = gold.lerp(dye,0.33)
	elif x+y <= 5:
		match x+y:
			0: thread = Color("f0d99d")
			1: thread = Color("4d9390")
			2, 5: thread = ink
			3: thread = gold
			4: thread = gold.lightened(0.50) if x%2 == 0 else dye
	elif x >= 4 and y >= 3:
		thread = gold.lerp(dye,0.32)
	# Exposed warp close to the batten, dark creases between the cloth widths.
	var wear := 0.09+0.055*sin(i*1.71+j*0.91)+0.14*pow(j/16.0,3)
	return thread.lerp(Color("b48655"),wear).darkened(0.14 if i%10 != 2 else 0.26)

func _canopy(width: float, depth: float, tint: Color, trim: String, drop: float, goods: String) -> void:
	var w: float = width/2+0.55
	var d: float = depth+0.46
	# Draw the awning back to the rail and hitch up the middle of the hem.
	# From either side of the street the eyes and working hands stay in sight.
	canopy_z = -0.27
	if staffed:
		d = 0.68
		canopy_z = 0.38-depth/2
		drop *= 0.18
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	var motif: Array = STITCHES.get(goods,[])
	var yarn := Color(trim)
	var woven: bool = goods in WOVEN
	# One surface, including the stitches. Each width shares its seams with
	# the next, so no second sheet of cloth can fight it in the depth buffer.
	var previous := PackedVector3Array()
	for j: int in 18:
		var edge := PackedVector3Array()
		for i: int in 36:
			edge.append(_cloth(i*2.0/35-1.0,j/17.0,w,d,drop))
		if j > 0:
			for i: int in 35:
				var colour: Color = _kilim(i,j-1,tint,yarn,goods) if woven else _weave(i,j-1,motif,tint,yarn)
				_face(cloth,previous[i],previous[i+1],edge[i+1],colour)
				_face(cloth,previous[i],edge[i+1],edge[i],colour)
		previous = edge
	_finish(cloth,root)
	var main: String = tint.to_html(false)
	var tones: Array[String] = [main,tint.lightened(0.13).to_html(false),main,tint.darkened(0.14).to_html(false)]
	var post: float = width/2-0.072
	for side: float in [-1.0,1.0]:
		for end: float in [-1.0,1.0]:
			var z: float = canopy_z+end*(d/2-0.048) if staffed else end*(depth/2-0.078)
			var t: float = (z-canopy_z)/d+0.5
			var h: float = _cloth(side*post/w,t,w,d,drop).y-0.055
			var top := Vector3(side*post,h,z)
			s.box(root,top-Vector3.UP*h*0.5,Vector3(0.075,h,0.075),WOOD)
			s.box(root,top+Vector3(0,-h*0.44,end*0.037),Vector3(0.036,h*0.40,0.012),"ae6634")
			s.box(root,top+Vector3(side*0.037,-h*0.37,0),Vector3(0.012,h*0.35,0.028),"4d281b")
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
		var rail: float = 2.58 if staffed else 2.83
		s.box(root,Vector3(0,rail-(drop if side>0.0 else 0.0),side*d/2+canopy_z),Vector3(w*2+0.15,0.085,0.085),WOOD)
	# Short strips of hem, each dipped in dye and tied to the front batten.
	for k: int in 6:
		var hem := Node3D.new()
		# Only cast the canopy, so moving threads do not invalidate lamp shadows.
		hem.set_meta("no_shadow", true)
		hem.position = _cloth((k-2.5)/3,1,w,d,drop)
		root.add_child(hem)
		var span: float = w/3-0.016
		var h: float = 0.26+sin(1.37*k)*0.039
		if staffed and k in [1,2,3,4]:
			h *= 0.36
		s.box(hem,Vector3(0,-h/2,0),Vector3(span,h,0.044),tones[k%4])
		s.box(hem,Vector3(0,-h+0.03,0),Vector3(span,0.034,0.055),trim)
		s.box(hem,Vector3(0,-h-0.025,0),Vector3(span*0.72,0.064,0.04),tones[k%4])
		if staffed and k in [1,2,3,4]:
			for x: float in [-0.29,0.29]:
				s.box(hem,Vector3(x*span,-h*0.6,0.023),Vector3(0.036,h+0.058,0.066),GOLD)
		else:
			s.tilted_box(hem,Vector3(0,-0.10,0.025),Vector3(0.086,0.086,0.018),trim,Vector3(0,0,PI/4))
		if woven:
			for thread: int in 8:
				var length := 0.075+0.043*sin(PI*(thread+0.5)/8.0)
				s.box(hem,Vector3(span*(thread-3.5)/8.0,-h-length*0.5,0.022),Vector3(0.034,length,0.04),trim if thread%2 else "ffeb9b")
		if k in [0,5]:
			s.box(hem,Vector3(0,-h-0.11,0),Vector3(0.052,0.115,0.052),GOLD)
			s.box(hem,Vector3(0,-h-0.21,0),Vector3(0.078,0.103,0.074),main)
		if air != null:
			air.sway(hem,root.position.z+k*0.57,0.12)
	var hook := Vector3(-post-0.2,(2.59 if staffed else 2.84)-drop,d/2+canopy_z)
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
static func silk(shapes: Shapes, parent: Node3D, ambience: VoxelAmbience, hook: Vector3, paper: String, size: float, lined: bool = false) -> void:
	var lantern := Node3D.new()
	lantern.position = hook
	lantern.scale = Vector3.ONE*size
	lantern.set_meta("light_fixture",true)
	parent.add_child(lantern)
	shapes.box(lantern,Vector3(0,-0.10,0),Vector3(0.025,0.20,0.025),"3d2621")
	# The thin belly lets the warm flame through. Keep the dyed folds at both hoops.
	var dye := shapes.color(paper)
	for j: int in 5:
		var r: float = 0.38-0.024*(j-2)*(j-2)
		var cover := paper
		if lined and j > 0 and j < 4:
			# Dyed hoops, one translucent band using the street lamps' shared amber.
			cover = "ffb858" if j == 2 else dye.lerp(Color("ff922e"),0.65).to_html(false)
		elif paper.ends_with(":glow") and j > 0 and j < 4:
			cover = dye.lerp(Color("fff2a1"),0.85 if j == 2 else 0.49).to_html(false)+":glow"
		shapes.box(lantern,Vector3(0,-0.255-j*0.082,0),Vector3(r,0.081,r),cover)
	for side: float in [-1.0,1.0]:
		shapes.box(lantern,Vector3(0,-0.42+side*0.25,0),Vector3(0.23,0.073,0.23),"64231a")
		shapes.box(lantern,Vector3(0,-0.42+side*0.21,0),Vector3(0.31,0.028,0.31),GOLD)
	shapes.box(lantern,Vector3(0,-0.805,0),Vector3(0.051,0.26,0.051),"d84623")
	shapes.box(lantern,Vector3(0,-0.74,0),Vector3(0.086,0.074,0.086),GOLD)
	if ambience != null:
		ambience.sway(lantern,parent.position.x+hook.x*0.57+hook.z*0.91,0.085)

## The map's local reveal shader culls back faces. The underside is darker, and
## its normal reversed, so a low or turned view can still see the fabric.
func _face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	var normal: Vector3 = (c-a).cross(b-a).normalized()
	for front: bool in [true,false]:
		surface.set_normal(normal if front else -normal)
		surface.set_color((tint if front else tint.darkened(0.13)).srgb_to_linear())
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

## A loose rug with a ripple near the free end and an uneven fringe. `across`
## and `down` span the whole cloth from the corner on the bamboo pole.
func _rug(at: Vector3, across: Vector3, down: Vector3, dye: Color, gold: Color) -> void:
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := PackedVector3Array()
	var normal: Vector3 = down.cross(across).normalized()
	for j: int in 18:
		var edge := PackedVector3Array()
		for i: int in 36:
			var fold := (0.014+0.023*j/17.0)*sin(i*0.57+j*0.13)
			edge.append(at + across*(i/35.0) + down*(j/17.0) + normal*fold)
		if j > 0:
			for i: int in 35:
				var colour := _kilim(i,j-1,dye,gold)
				_face(cloth,previous[i],previous[i+1],edge[i+1],colour)
				_face(cloth,previous[i],edge[i+1],edge[i],colour)
		previous = edge
	_finish(cloth,root)
	for i: int in 18:
		var length := 0.09+0.036*sin(i*3.71)
		var end: Vector3 = previous[2*i]+down.normalized()*length*0.5
		s.box(root,end,Vector3(0.03,0.03,0.03)+down.normalized().abs()*length,"ffda88")

func _carpets(w: float, d: float, dye: Color, gold: Color) -> void:
	var pole := Vector3(0,2.21,-d*0.34)
	s.box(root,pole,Vector3(w+0.07,0.075,0.085),"d89954")
	_rug(pole+Vector3(-w*0.44,0.02,0.05),Vector3.RIGHT*w*0.57,Vector3.DOWN*1.15,Color("168388"),gold)
	_rug(Vector3(-w*0.38,0.902,d*0.5+0.066),Vector3.RIGHT*w*0.76,Vector3.DOWN*0.74,dye,gold)
	for i: int in 4:
		var z: float = d*(0.30-i%2*0.186)
		var centre := Vector3(-w*0.22,1.025+floorf(i/2.0)*0.24,z)
		var colour: String = ["13536f","d37132","b32b46","22998e"][i]
		for side: float in [-1.0,1.0]:
			_disc(centre+Vector3.RIGHT*side*w*0.124,0.268,0.048,GOLD,Vector3(0,0,PI/2))
		_disc(centre,0.25,w*0.38,colour,Vector3(0,0,PI/2))
	for i: int in 5:
		var pos := Vector3(w*0.284,0.947+i*0.102,0.06*sin(i*2.25))
		s.tilted_box(root,pos,Vector3(w*0.245,0.108,d*0.73),["ac3144","efb83b","35558a","24837f","f7d899"][i],Vector3(0,0.039*i,0))

func _glass(w: float, d: float, trim: String) -> void:
	var tones: Array[String] = ["20c8c0","f88d22","2a58d7","da2842","9b6dcc"]
	s.box(root,Vector3(0,0.905,0),Vector3(w*0.88,0.025,d*0.83),"262043")
	# Necklaces of different lengths sway independently from the counter rail.
	for loop: int in 3:
		var cord := Node3D.new()
		cord.position = Vector3(w*(loop-1)*0.29,2.37,d*0.43)
		cord.set_meta("no_shadow",true)
		root.add_child(cord)
		var drop: float = 0.46+0.14*loop
		for i: int in 23:
			var phase: float = i*PI/22
			var at := Vector3(-cos(phase)*w*0.139,-sin(phase)*drop,0)
			s.tilted_box(cord,at,Vector3.ONE*(0.106 if i%4 else 0.12),trim if i%4 == 0 else tones[loop*2],Vector3(phase,0,phase))
			if i%3 == 1:
				s.box(cord,at+Vector3(0.028,0.04,0.044),Vector3.ONE*0.041,"fffada")
		if air != null:
			air.sway(cord,loop*2.47,0.075)
	s.box(root,Vector3(0,2.37,d*0.43),Vector3(w,0.056,0.062),WOOD)
	for i: int in 6:
		var base := Vector3(w*(i-2.5)*0.132,0.92,d*0.22*sin(i*2.4))
		var h := 0.28+0.16*cos(i*4.07)
		_roll(root,base+Vector3.UP*h*0.5,0.24,h,tones[i%5])
		_roll(root,base+Vector3.UP*h,0.27,0.033,trim)
		_roll(root,base+Vector3.UP*(h+0.018),0.19,0.01,"252047")
		s.box(root,base+Vector3(0.023,0.6*h,0.121),Vector3(0.044,h*0.52,0.015),"d4fbfc")

func _spices(w: float, d: float) -> void:
	for i: int in 8:
		var base := Vector3(w*(i%4-1.5)*0.219,0.9,d*(-0.219 if i<4 else 0.219))
		var h: float = 0.31+0.10*sin(2.61*i)
		var size := minf(w*0.20,d*0.4)
		_basket(root,base,size,h)
		_roll(root,base+Vector3.UP*h,size*1.02,0.09,"edc988")
		_heap(base+Vector3.UP*(h+0.05),size,["fead1a","d63322","552432","ed7812"][i*3%4])

func _heap(base: Vector3, size: float, color: String) -> void:
	for layer: int in 4:
		var centre := base+Vector3(0.012*layer,0.064*layer,0)
		_roll(root,centre,size*(0.90-0.20*layer),0.07,color)
		for seedling: int in 6:
			var a: float = seedling*TAU/6.0+layer*0.81
			var offset := Vector3(cos(a),0,sin(a))*size*(0.36-0.094*layer)
			s.box(root,centre+offset+Vector3.UP*0.046,Vector3.ONE*0.05,Color(color).lightened(0.23).to_html(false))

func _disc(at: Vector3, diameter: float, h: float, colour: String, turn: Vector3) -> void:
	s._instance(root,Transform3D(Basis.from_euler(turn).scaled_local(Vector3(diameter,h,diameter)),at),colour,round_mesh)

func _coppers(w: float, d: float) -> void:
	var pole := Vector3(0,2.20,-d*0.39)
	s.box(root,pole,Vector3(w,0.084,0.081),WOOD)
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*w*0.462,1.55,pole.z),Vector3(0.08,1.4,0.08),WOOD)
	for i: int in 4:
		var hook := pole+Vector3(w*(i-1.5)*0.21,-0.1,0)
		s.box(root,hook,Vector3(0.035,0.24,0.05),GOLD)
		for j: int in 4:
			var size: float = 0.59-0.09*(i%2)-0.042*j*j
			_disc(hook+Vector3(0,-0.32,j*0.024),size,0.032,["78361e","ffba55","ad4d24","f5a53a"][j],Vector3(PI/2,0,0))
	for i: int in 3:
		var at := Vector3((i-1)*w*0.275,0.92,0.25+0.11*sin(i*3.82))
		var h := 0.25+0.061*i
		_roll(root,at+Vector3.UP*h,0.43,h*2,"b7532a")
		_roll(root,at+Vector3.UP*h,0.50,h*1.27,"de7d36")
		_roll(root,at+Vector3.UP*h*1.66,0.46,0.036,GOLD)
		_roll(root,at+Vector3.UP*h*2.0,0.32,0.085,"f3ab4f")
		_roll(root,at+Vector3.UP*(h*2.0+0.058),0.09,0.08,"834322")
		s.tilted_box(root,at+Vector3(-0.28,h*1.45,0),Vector3(0.09,0.34,0.10),"d38942",Vector3(0,0,0.62))
		s.box(root,at+Vector3(0.22,h,0),Vector3(0.25,0.19,0.083),"693920")

## A forge's brick stack has a hammered copper rain hood. The stone smoke
## chamber has four tall vents beneath a basalt cap and an open square throat.
## Both sit on the terrace and discharge at the architecture's smoke anchor.
static func flue(shapes: Shapes, parent: Node3D, chimney: Vector3, data: Dictionary) -> void:
	var base := chimney - Vector3.UP * 0.43
	if data["roof_stock"] == "copper":
		for row: int in 8:
			var width := 1.32 - minf(row, 5) * 0.10
			shapes.box(parent, base + Vector3.UP * (0.135 + row * 0.247), Vector3(width, 0.247, width), ["5a3528","815138","65392c"][row%3])
		shapes.box(parent,base+Vector3.UP*1.89,Vector3(1.09,0.15,1.09),"3a2523")
		for side: int in [-1,1]:
			for end: int in [-1,1]:
				shapes.box(parent,base+Vector3(0.38*side,2.12,0.38*end),Vector3(0.08,0.38,0.08),"824022")
		for step: int in 3:
			var brim := 1.32 - step * 0.28
			shapes.box(parent,base+Vector3.UP*(2.29+step*0.11),Vector3(brim,0.12,brim),["975231","377575","c77f41:gloss"][step])
		return
	for course: int in 4:
		var size := 3.52 - course * 0.39
		shapes.box(parent,base+Vector3.UP*(0.15+course*0.28),Vector3(size,0.29,size),"382d29" if course%2 else "252129")
	var vent := base + Vector3.UP * 1.57
	shapes.box(parent,vent,Vector3(1.67,0.89,1.67),"351a16")
	var glow: Dictionary = data["door_glow"] if data.get("door_glow") is Dictionary else {}
	var fire: String = glow.get("color","ff591a")
	shapes.box(parent,vent+Vector3.UP*0.52,Vector3(1.22,0.16,1.22),fire+":glow")
	for bar: int in [-1,0,1]:
		shapes.box(parent,vent+Vector3(0.32*bar,0.66,0),Vector3(0.086,0.13,1.38),"381f1d")
	var lamp := OmniLight3D.new()
	lamp.position = vent + Vector3.UP*1.19
	lamp.light_color = Color(fire)
	lamp.omni_range = 3.4
	lamp.light_energy = float(glow.get("day",1.8))*0.57
	lamp.set_meta("day_energy",lamp.light_energy)
	lamp.set_meta("night_energy",float(glow.get("night",2.7))*0.68)
	lamp.set_meta("flicker",0.14)
	parent.add_child(lamp)
	for outward: Vector3 in [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]:
		var across := outward.cross(Vector3.UP)
		shapes.box(parent,vent+outward*0.88+across*0.88,Vector3(0.39,0.92,0.39),"32282a")
		for slot: int in [-1,0,1]:
			var p := vent+outward*0.84+across*0.41*slot
			shapes.box(parent,p,across.abs()*0.16+outward.abs()*0.03+Vector3.UP*0.48,fire+":glow")
		var lintel := vent + outward*0.91
		shapes.box(parent,lintel+across*0.31+Vector3.UP*0.55,across.abs()*1.82+outward.abs()*0.62+Vector3.UP*0.23,"56423a")
		shapes.box(parent,lintel+across*0.245+Vector3.UP*0.77,across.abs()*1.82+outward.abs()*0.49+Vector3.UP*0.22,"241f24")

## Trim each span back to its two piers. The last pier on a run is
## the first on the next, with one cap at each corner.
func _parapet(w: float, d: float, y: float, stock: String, colours: Array) -> void:
	var base: String = colours[0]
	var cap: String = colours[1]
	var glass := stock == "glass"
	var stone := stock == "soot"
	var high := 0.82 if glass else (0.42 if stone else 0.56)
	var inset := 0.32 if stone else 0.15
	var width := 0.51 if stone else 0.27
	for normal: Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		var side := normal.cross(Vector3.UP)
		var middle := Vector3.UP*y+normal*((d if normal.z!=0.0 else w)*0.5-inset)
		var run := (w if normal.z!=0.0 else d)-2*inset
		var corner := middle+side*run*0.5
		s.box(root,corner+Vector3.UP*high*0.5,Vector3(width,high+0.08,width),base)
		s.box(root,corner+Vector3.UP*(high+0.08),Vector3(width+0.08,0.12,width+0.08),cap)
		var length := run-width
		var sill := 0.18 if glass else (0.26 if stock=="spice" else high-0.1)
		s.box(root,middle+Vector3.UP*sill*0.5,side.abs()*length+normal.abs()*width*0.82+Vector3.UP*(sill+0.04),base)
		if glass or stock=="spice":
			var bays := ceili(length/(0.74 if glass else 0.45))
			for i: int in bays:
				var post := middle+side*length*((i+0.5)/bays-0.5)
				s.box(root,post+Vector3.UP*(high-0.06)*0.5,side.abs()*(0.10 if glass else 0.24)+normal.abs()*0.16+Vector3.UP*(high-0.06),base)
			s.box(root,middle+Vector3.UP*(high-0.05),side.abs()*length+normal.abs()*width+Vector3.UP*0.1,cap)
		else:
			var blocks := ceili(length/(0.83 if stone else 1.14))
			var pitch := length/blocks
			for i: int in blocks:
				var p := middle+side*(pitch*(i+0.5)-length*0.5)
				s.box(root,p+Vector3.UP*(high-0.054),side.abs()*(pitch-0.012)+normal.abs()*width+Vector3.UP*0.12,cap)
				if not stone and i%2==0:
					s.box(root,p+Vector3.UP*(high+0.096),side.abs()*(pitch*0.61)+normal.abs()*width+Vector3.UP*0.2,base)

## A raked woven fly above the rolled stock, split into short courses.
## The two long edges rest on different heights of bamboo.
func _sunshade(w: float, d: float, y: float, timber: String) -> void:
	var centre := Vector3(w*0.289,y,-d*0.22)
	var span := w*0.30
	var depth := d*0.32
	for side: int in [-1,1]:
		var h := 1.84-side*0.22
		var line := centre+Vector3.BACK*depth*side*0.5
		for end: int in [-1,1]:
			var post := line+Vector3.RIGHT*span*end*0.5
			s.box(root,post+Vector3.UP*h*0.5,Vector3(0.115,h,0.115),timber)
			s.box(root,post+Vector3.UP*(h-0.14),Vector3(0.14,0.063,0.14),"dfad57")
		s.box(root,line+Vector3.UP*h,Vector3(span+0.34,0.15,0.14),timber)
	var pitch := (span+0.28)/9
	for i: int in 9:
		var stripe := "1e6668" if i%3 else "e1b874"
		for j: int in 7:
			var p := centre + Vector3((i-4)*pitch,2.14-0.073*j,(j-3)*depth/6)
			s.box(root,p,Vector3(pitch,0.084,depth/6),stripe)
			if j==6:
				s.box(root,p+Vector3(0,-0.12,depth/12),Vector3(pitch,0.27,0.053),stripe)
				s.box(root,p+Vector3(0,-0.24,depth/12),Vector3(pitch*0.82,0.064,0.071),GOLD)
				s.box(root,p+Vector3(0,-0.329,depth/12),Vector3.ONE*0.115,"34a7ae:gloss" if i%2 else "db7a32:gloss")

## Tied bunches of chillies and garlic under a short drying pole.
func _drying_pole(w: float, d: float, y: float, timber: String) -> void:
	var rail := Vector3(w*0.038,y+1.72,d*0.387)
	var span := w*0.42
	s.box(root,rail,Vector3(span+0.27,0.11,0.10),timber)
	for side: int in [-1,1]:
		var foot := rail + Vector3.RIGHT*span*0.5*side
		s.box(root,foot-Vector3.UP*0.79,Vector3(0.115,1.86,0.125),timber)
		s.box(root,foot,Vector3(0.16,0.09,0.16),"dbb56f")
	for i: int in 9:
		var tie := rail+Vector3.RIGHT*span*(i-4)/10
		var count := 4+i*7%5
		var garlic := i in [2,3,7]
		s.box(root,tie-Vector3.UP*0.072*count,Vector3(0.03,0.145*count,0.03),"d69c54")
		for j: int in count:
			var hand := 1 if (i+j)%2 else -1
			var p := tie+Vector3(0.071*hand,-0.14*(1+j),0.047*(j%3))
			var shade: String = ["bf2514","e24615","8b180e"][j%3]
			s.box(root,p,Vector3.ONE*0.166 if garlic else Vector3(0.15,0.21,0.135),"e2c795" if garlic else shade)
			if not garlic:
				s.box(root,p+Vector3(0.042*hand,-0.14,0),Vector3(0.078,0.103,0.083),shade)

## Shop terraces double as drying yards. Their floor and rail move with
## the building (and share its cutaway), never with the street props.
func terrace(shapes: Shapes, parent: Node3D, w: float, d: float, y: float, data: Dictionary) -> void:
	s = shapes
	root = parent
	var stock: String = String(data["roof_stock"])
	var floor_tint := Color(String(data.get("terrace","d9d6cc")))
	var random := Shapes.spot_rng(Vector3(w,y,d),81)
	var rows := ceili(d/0.55)
	var pitch := (d-0.31)/rows
	for row: int in rows:
		var x := -w/2+0.16
		while x < w/2-0.2:
			var length := minf(w/2-0.16-x,random.randf_range(0.66,1.62))
			var tone := floor_tint.darkened(random.randf_range(0.0,0.17))
			var pos := Vector3(x+length*0.5,y+0.016,-d/2+0.155+(row+0.5)*pitch)
			s.box(root,pos,Vector3(length,0.03,pitch),tone.to_html(false))
			x += length
	var timber: String = data.get("timber",WOOD)
	_parapet(w,d,y,stock,data.get("rail",["5a3628","b38150"]))
	if stock == "soot":
		return
	if stock == "glass":
		_sunshade(w,d,y,timber)
		s.box(root,Vector3(w*0.005,y+0.831,d/2-0.073),Vector3(w*0.37,0.046,0.27),"ae302f")
		_rug(Vector3(-w*0.38,y+0.084,-d*0.36),Vector3(w*0.47,0,0.26),Vector3(-0.12,0,d*0.33),Color("293e7d"),Color("efaf52"))
		_rug(Vector3(-w*0.2,y+0.084,d*0.11),Vector3(w*0.46,0,-0.32),Vector3(0.18,0,d*0.30),Color("236e72"),Color("f8c874"))
		_rug(Vector3(-w*0.18,y+0.845,d/2+0.063),Vector3.RIGHT*w*0.37,Vector3.DOWN*1.14,Color("ae302f"),Color("ffd36c"))
		for i: int in 3:
			var centre := Vector3(w*0.29,y+0.175,-d*0.31+i*0.30)
			_disc(centre,0.27,w*0.25,["436769","df9352","a53032"][i],Vector3(0,0,PI/2))
	elif stock == "spice":
		_drying_pole(w,d,y,timber)
		# A few different-sized rush mats in the sun, and spare baskets nested by the rail.
		# Relative x and z on the terrace, middle value is diameter.
		var trays: Array[Vector3] = [
			Vector3(-0.32,1.74,-0.08),Vector3(-0.166,1.27,-0.25),Vector3(-0.157,1.51,0.023),
			Vector3(-0.257,0.92,0.21),Vector3(0.12,1.74,0.19),Vector3(0.19,1.07,-0.02)
		]
		for i: int in trays.size():
			var at := Vector3(w*trays[i].x,y+0.034,d*trays[i].z)
			_basket(root,at,trays[i].y,0.16)
			_heap(at+Vector3.UP*0.20,trays[i].y*0.94,["a62815","cb7217","702a25","dd4915","e3a31d","bc4219"][i])
		for i: int in 3:
			_basket(root,Vector3(w*0.336,y+0.034+i*0.184,d*0.285),1.23-0.08*i,0.18)
	elif stock == "copper":
		# The large plates hang by the rims. Stack the smaller bowls
		# on rails out in the sun while they cool.
		var pole := Vector3(-w*0.016,y+1.84,-d*0.18)
		s.box(root,pole,Vector3(w*0.41,0.13,0.14),timber)
		for side: int in [-1,1]:
			s.box(root,pole+Vector3(side*w*0.185,-0.84,0),Vector3(0.13,1.94,0.13),timber)
			s.box(root,Vector3(-w*0.13,y+0.084,0.67+side*0.32),Vector3(w*0.58,0.1,0.21),timber)
			var hook := pole + Vector3(side*w*0.083,-0.13,0)
			s.box(root,hook,Vector3(0.071,0.29,0.07),GOLD)
			var radial := 1.34-0.11*side
			for j: int in 4:
				_disc(hook+Vector3(0,-radial*0.46,0),radial-0.098*j*j,0.086+j*0.047,["753624","de9548:gloss","984c27","eaa452"][j],Vector3(PI/2,0,0))
		for i: int in 3:
			var at := Vector3(w*(-0.322+0.184*i),y+0.2,0.72+0.13*sin(i*3.9))
			for j: int in 1+(i+1)%3:
				var centre := at+Vector3(0.053*j,0.174*j,0)
				var size := 1.43-0.079*j-0.26*(i%2)
				_roll(root,centre,size,0.13,"9d502d")
				_roll(root,centre+Vector3.UP*0.083,size*0.93,0.056,"d88647:gloss")
				_roll(root,centre+Vector3.UP*0.12,size*0.78,0.032,"87441d" if i%3 else "27716e")
				_roll(root,centre+Vector3.UP*0.154,size*0.23,0.054,"c48c47:gloss")
	if stock != "glass":
		var jars := 5 if stock == "spice" else 3
		for i: int in jars:
			var offset := Vector3(cos(1.57*i),0,sin(1.57*i))*(0.82 if i < 4 else 0.0)
			var at := Vector3(w*0.32,y+0.037,-d*0.24)+offset
			var h := 0.74+0.29*cos(i*4.18)
			var terracotta: String = ["88482e","bd7749","9a4933","764935"][i%4]
			_roll(root,at+Vector3.UP*h*0.5,0.52,h,terracotta)
			_roll(root,at+Vector3.UP*h*0.43,0.64,h*0.59,terracotta)
			_roll(root,at+Vector3.UP*h,0.54,0.08,"cd894d")
			_roll(root,at+Vector3.UP*(h+0.044),0.40,0.015,"532b25" if i%3 else "b89059")
		return
	for i: int in 56:
		var p := Vector3(w*0.37+random.randf_range(-1.1,1.13),y+0.92,d*0.49+random.randf_range(-0.5,0.29))
		p.y -= 0.43*absf(p.z-d*0.49)+0.18*sin(i*2.32)
		if i < 12:
			p = Vector3(w*0.416+0.11*sin(i+0.42),y+0.92-0.136*i,d*0.5+0.18)
		s.tilted_box(root,p,Vector3(0.44,0.32,0.41),["395744","5b7839","819642"][i%3],Vector3(0,1.47*i,0.31))
		if i%3 == 0:
			s.box(root,p+Vector3(0,0.18,0.12),Vector3.ONE*0.16,"ec6748" if i%2 else "bf3860")

func _basket(parent: Node3D, base: Vector3, d: float, h: float) -> void:
	_roll(parent,base+Vector3.UP*h/2,d,h,"c8843e")
	for i: int in 3:
		_roll(parent,base+Vector3.UP*(0.02+(h-0.04)*0.5*i),d+0.025,0.033,"874627" if i==1 else "efbd6c")
	_roll(parent,base+Vector3.UP*h,d*0.88,0.018,"69391f")

## A person drawn as part of the stall. The view's clock stops the hands
## with the steam, and gives the right pose again on returning to the street.
class Keeper extends "res://presentation/voxel/actors/voxel_person.gd":
	const SPOUT := Vector3(0.32,-0.018,0.18)
	var ambience: VoxelAmbience
	var centre: Vector3
	var utensil := Node3D.new()
	var stream: Node3D
	var cup: Vector3
	var last := -1.0

	func _ready() -> void:
		super._ready()
		set_detail(true)
		utensil.position = Vector3(0,-0.405,0.02)
		utensil.set_meta("no_shadow",true)
		arms[0].add_child(utensil)
		if stream != null:
			stream.set_meta("no_shadow",true)
			add_child(stream)
		_work(0.0)

	func _process(_delta: float) -> void:
		if not is_instance_valid(ambience) or not is_visible_in_tree():
			return
		var now := floorf(ambience.clock*30.0)/30.0
		if now == last or (ambience.camera != null and not ambience._seen(centre,1.6)):
			return
		_work(now)

	func _work(now: float) -> void:
		last = now
		clock = now
		_blink()
		torso.position.y = _breath()
		# The left hand stays off the stock.
		arms[1].rotation.x = -0.24-0.08*sin(now*1.9)
		if stream == null:
			# A few quick strokes, then a glance down the street.
			var t := fposmod(now+0.56*sin(now*0.42)+3.4,5.7)
			var busy := smoothstep(0.0,0.55,t)*(1.0-smoothstep(2.35,3.1,t))
			var stroke := sin(t*7.2)*busy
			torso.rotation = Vector3(0.045*busy,0.19*(1.0-busy),0)
			# Fan beside the shoulder, clear of the face from across the street.
			arms[0].rotation = Vector3(-2.13-0.13*stroke,-0.31,0)
			utensil.rotation = Vector3(-arms[0].rotation.x+0.12+0.40*stroke,0.11,0.85+0.14*busy)
			return
		var t := fposmod(now+0.51*sin(now*0.66)+0.24,7.3)
		var lift := smoothstep(0.0,0.96,t)*(1.0-smoothstep(2.74,3.69,t))
		var tip := smoothstep(0.71,1.34,t)*(1.0-smoothstep(2.38,2.93,t))
		torso.rotation = Vector3(0.088*lift,-0.13*(1.0-lift),0)
		arms[0].rotation.x = -1.82-0.59*lift
		# The grip travels with the wrist. Tip about the handle, drawing
		# the pour from the actual lip to the centre of the tasting cup.
		var wrist := torso.transform*arms[0].transform
		utensil.basis = wrist.basis.inverse()*Basis(Vector3.BACK,-0.58*tip)
		stream.visible = tip>0.76
		if stream.visible:
			var start: Vector3 = wrist*(utensil.transform*SPOUT)
			var fall := cup-start
			var flow := 0.045*smoothstep(0.75,0.98,tip)
			stream.transform = Transform3D(Basis.looking_at(fall,Vector3.RIGHT).scaled_local(Vector3(flow,flow,fall.length())),start+fall*0.5)


## Handheld wares share the grip, but a haw dipped in syrup, a dough bird
## turned to show its crest and a flapping fish each move differently.
class Hawker extends Keeper:
	var goods: String
	var phase: float
	var attention := 0.0
	var tail: Node3D

	func _process(delta: float) -> void:
		if not is_instance_valid(ambience):
			return
		visible = ambience.night < 0.63 + phase * 0.028
		super._process(delta)

	func _work(now: float) -> void:
		last = now
		clock = now + phase
		_blink()
		var watcher := ambience.observer / VoxelMapGeometry.UNIT if is_instance_valid(ambience) else Vector2.INF
		var here := Vector2(centre.x, centre.z)
		var close := watcher.distance_squared_to(here) < 13.0
		attention = move_toward(attention, 1.0 if close else 0.0, 0.054)
		var t := fposmod(clock + 0.34 * sin(clock * 0.91), 6.4 + phase * 0.28)
		var lift := smoothstep(1.9, 3.1, t) - smoothstep(4.2, 5.3, t)
		var pitch := maxf(lift, attention * (0.67 + 0.17 * sin(clock * 2.6)))
		var twist := sin(clock * 5.0)
		torso.position.y = _breath()
		torso.rotation = Vector3(0.16 - pitch * 0.24, 0.21 * sin(clock * 1.45), 0)
		arms[1].rotation.x = -1.0 - 0.23 * twist - 0.3 * attention
		var angle := 0.0
		match goods:
			"fish":
				arms[0].rotation.x = -1.93 - pitch * 0.91
				tail.rotation.z = 0.47 * sin(clock * 15.0) * pitch
				angle = 0.21 * sin(clock * 3.4)
			"sweets":
				arms[0].rotation.x = -1.56 - pitch * 0.87
				angle = lerpf(-1.97 + twist * 0.07, -0.22, pitch)
			"toys":
				arms[0].rotation.x = -1.19 - pitch * 1.12
				angle = 0.34 + 0.15 * twist
		var wrist := torso.basis * arms[0].basis
		utensil.basis = wrist.inverse() * Basis(Vector3.BACK, angle) * Basis(Vector3.UP, twist * 0.87)


func _show_wares(goods: String, look: Dictionary, w: float, d: float) -> void:
	var worker := Hawker.new()
	worker.name = "Hawker"
	worker.configure(look)
	worker.ambience = air
	worker.centre = root.position + Vector3.UP
	worker.position = Vector3(0.04, 0, 0.275 - d * 0.5)
	worker.goods = goods
	worker.phase = Shapes.spot_rng(root.position, 120).randf_range(0.3, 5.7)
	var grip := worker.utensil
	var board := Vector3(0, 0.904, 0.29)
	if goods == "fish":
		worker.tail = Node3D.new()
		grip.add_child(worker.tail)
		worker.tail.position.y = -0.35
		s.box(grip, Vector3(0,-0.18,0), Vector3(0.14,0.37,0.105), "8ec3bf:gloss")
		s.box(grip, Vector3(0.053,-0.18,0), Vector3(0.079,0.29,0.12), "355260")
		s.box(grip, Vector3(-0.052,-0.075,0), Vector3(0.045,0.042,0.123), "1e2931")
		for side: int in [-1, 1]:
			s.tilted_box(worker.tail, Vector3(side * 0.04,-0.052,0), Vector3(0.076,0.148,0.064), "ce8256", Vector3(0,0,side * 0.51))
		s.box(root, board, Vector3(w * 0.93,0.062,0.37), "764427")
		for i: int in 5:
			var p := board + Vector3(-w*0.35 + i*w*0.176,0.098,0)
			s.box(root, p, Vector3(0.15,0.14,0.33), "264a4d")
			s.box(root, p + Vector3(-0.03,0.048,0), Vector3(0.114,0.087,0.295), "bbcfc6:gloss")
			s.box(root, p + Vector3(0,0.047,0.19), Vector3(0.169,0.058,0.078), "c48851")
	else:
		_stick(grip, goods, 0)
		for side: int in [-1,1]:
			var rack := board + Vector3(w * 0.335 * side, 0.076, 0)
			s.box(root, rack, Vector3(w * 0.24,0.19,0.31), "8d3923")
			s.box(root, rack + Vector3.UP * 0.065, Vector3(w * 0.255,0.043,0.325), GOLD)
			for k: int in 3:
				var skewer := Node3D.new()
				skewer.position = rack + Vector3((k - 1) * 0.121, 0.04, 0.125 * (k % 2) - 0.048)
				skewer.rotation.z = (1 - k) * 0.26
				root.add_child(skewer)
				s.merge(skewer, root)
				_stick(skewer, goods, k + 1)
		if goods == "sweets":
			_roll(root, board + Vector3.UP * 0.055, 0.39, 0.13, "a56124")
			_roll(root, board + Vector3.UP * 0.125, 0.34, 0.022, "e58c1e:gloss")
	root.add_child(worker)


func _stick(target: Node3D, goods: String, variant: int) -> void:
	s.box(target, Vector3(0,0.207,0), Vector3(0.029,0.54,0.029), "ebc178")
	if goods == "sweets":
		for i: int in 4:
			var p := Vector3(0,0.21 + 0.132 * i,0)
			s.box(target, p, Vector3.ONE * 0.122, "e63419:gloss" if i % 2 else "aa1718:gloss")
			s.box(target, p + Vector3(-0.038,0.034,0.062), Vector3(0.036,0.03,0.012), "ffd493")
	else:
		var p := Vector3(0,0.45,0)
		var hue: String = ["d64525", "18838b", "b04c7b", "458046"][variant]
		if variant == 0:
			# Red dough lion, with white eyes and a ruff around its muzzle.
			s.box(target, p, Vector3(0.272,0.204,0.22), hue)
			for side: int in [-1, 1]:
				s.box(target, p + Vector3(side * 0.109,0.104,0), Vector3.ONE * 0.081, "eba328")
				s.box(target, p + Vector3(side * 0.071,0.03,0.114), Vector3.ONE * 0.091, "fff2d2")
				s.box(target, p + Vector3(side * 0.071,0.026,0.161), Vector3.ONE * 0.045, "251428")
			s.box(target, p + Vector3(0,-0.056,0.136), Vector3(0.181,0.063,0.083), "efa427")
			s.box(target, p + Vector3(0,-0.114,0.076), Vector3(0.188,0.064,0.104), "fff5c9")
			return
		s.box(target, p, Vector3(0.133,0.193,0.156), hue)
		s.box(target, p + Vector3(0,0.111,0.055), Vector3(0.105,0.115,0.108), "ffe19c")
		s.box(target, p + Vector3(0,0.119,0.069), Vector3(0.117,0.03,0.032), "261923")
		s.box(target, p + Vector3(0,0.093,0.137), Vector3(0.05,0.042,0.09), "eb7123")
		for i: int in 3:
			s.tilted_box(target, p + Vector3((i-1)*0.055,0.042,-0.125), Vector3(0.045,0.065,0.204), "f0a033" if i == 1 else hue, Vector3(0.68,0,0))


func _counter_steam(lip: Vector3, width: float, height: float) -> void:
	# Outside the reveal shader, but off the stage with the keeper.
	var plume := Tableware.steam(air,air.to_local(lip),width,height)
	var counter := root
	plume.visible = counter.visible
	counter.visibility_changed.connect(func() -> void: plume.visible = counter.visible)


func _attend(look: Dictionary, goods: String, depth: float) -> void:
	var keeper := Keeper.new()
	keeper.name = "StallKeeper"
	keeper.configure(look)
	keeper.ambience = air
	keeper.position = Vector3(0.12 if goods=="tea" else -0.10,0,0.275-depth/2)
	keeper.centre = root.position+Vector3.UP
	var tool := keeper.utensil
	if goods == "tea":
		var tasting := Vector3(0,0.895,keeper.position.z+0.57)
		_cup(root,tasting)
		keeper.cup = tasting+Vector3.UP*0.17-keeper.position
		keeper.stream = Node3D.new()
		s.box(keeper.stream,Vector3.ZERO,Vector3.ONE,"f9bd4d")
		if air != null:
			_counter_steam(root.to_global(tasting+Vector3.UP*0.20),0.48,0.94)
		# Copper pot, dark bamboo handle and brass collars.
		var belly := Vector3(0,-0.16,0.15)
		for i: int in 4:
			_roll(tool,belly+Vector3.UP*(i-1.5)*0.055,0.355-0.042*absf(i-1.5),0.056,["9c4827","bd6332","d78442","ae5827"][i])
		_roll(tool,belly+Vector3.UP*0.12,0.23,0.04,GOLD)
		_roll(tool,belly+Vector3.UP*0.157,0.072,0.053,WOOD)
		for side: float in [-1.0,1.0]:
			s.tilted_box(tool,Vector3(0.126*side,-0.06,0.071),Vector3(0.034,0.20,0.036),WOOD,Vector3(-0.91,0,0))
		s.box(tool,Vector3.ZERO,Vector3(0.29,0.039,0.042),WOOD)
		s.tilted_box(tool,Vector3(0.223,-0.10,0.18),Vector3(0.221,0.071,0.074),"c77433",Vector3(0,0,0.58))
		s.box(tool,Keeper.SPOUT,Vector3(0.085,0.051,0.086),GOLD)
	else:
		# A woven palm fan with a bound edge and three dark bamboo ribs.
		s.box(tool,Vector3(0,0.13,0),Vector3(0.047,0.47,0.052),"a0602d")
		for i: int in 9:
			var x := (i-4)*0.054
			var h := 0.52*sqrt(1.0-pow(x/0.25,2.0))
			s.box(tool,Vector3(x,0.37,0),Vector3(0.056,h,0.036),"a95425")
			s.box(tool,Vector3(x,0.37,0),Vector3(0.056,h-0.051,0.044),"ffd379" if i%2 else "edb95e")
		for i: int in [-1,0,1]:
			s.tilted_box(tool,Vector3(i*0.068,0.298,0.027),Vector3(0.021,0.35,0.015),"b57236",Vector3(0,0,-i*0.47))
	root.add_child(keeper)

func _cup(parent: Node3D, cup: Vector3) -> void:
	s.box(parent,cup+Vector3.UP*0.074,Vector3(0.165,0.148,0.165),"94c6bc")
	s.box(parent,cup+Vector3.UP*0.15,Vector3(0.194,0.044,0.194),"e3f0ca")
	s.box(parent,cup+Vector3.UP*0.171,Vector3(0.137,0.012,0.137),"a95e18")

## Leave the space between the two end baskets clear for the pour.
func _tea(parent: Node3D) -> void:
	for i: int in 3:
		if staffed and i==1:
			continue
		var tray := Vector3(-0.48+0.47*i,0,-0.225)
		if staffed and i==0:
			tray = Vector3(-0.50,0,0.23)
		_basket(parent,tray,0.44,0.245)
		var leaf: String = ["9fab4b","487343","86411f"][i]
		for j: int in 3:
			var width: float = 0.316-0.072*j
			s.box(parent,tray+Vector3(0,0.24+j*0.054,0),Vector3(width,0.059,width),leaf)
	var fire := Vector3(0.43 if staffed else -0.43,0,0.22)
	s.box(parent,fire+Vector3.UP*0.136,Vector3(0.4,0.272,0.36),"a24527")
	s.box(parent,fire+Vector3(0,0.12,0.181),Vector3(0.18,0.075,0.015),"ff7a23:glow")
	s.box(parent,fire+Vector3.UP*0.282,Vector3(0.35,0.046,0.32),"ec8428:glow")
	if staffed:
		for i: int in 2:
			_cup(parent,Vector3(-0.155+0.24*i,0,0.255))
		return
	s.box(parent,fire+Vector3.UP*0.419,Vector3(0.4,0.24,0.35),"383431")
	s.box(parent,fire+Vector3.UP*0.566,Vector3(0.31,0.066,0.27),"534239")
	for hand: float in [-1.0,1.0]:
		s.box(parent,fire+Vector3(hand*0.15,0.632,0),Vector3(0.041,0.24,0.055),WOOD)
	s.box(parent,fire+Vector3.UP*0.74,Vector3(0.33,0.055,0.061),GOLD)
	s.box(parent,fire+Vector3(0.228,0.478,0),Vector3(0.113,0.089,0.1),"383431")
	s.box(parent,fire+Vector3(0.303,0.542,0),Vector3(0.086,0.089,0.088),"534239")
	if air != null:
		var lip: Vector3 = parent.global_transform*(fire+Vector3(0.303,0.59,0))
		air.smoke(air,air.to_local(lip),"fff1da",5,0.138)
	for i: int in 3:
		_cup(parent,Vector3(0.03+0.232*i,0,0.255))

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
			var vapour := Vector3(0.16,0.15,-0.10) if staffed else Vector3(-0.14,0.15,0.15)
			var lip: Vector3 = parent.global_transform*(base+vapour)
			if staffed:
				_counter_steam(lip,0.91,1.24)
			else:
				air.smoke(air,air.to_local(lip),"fff2d6",8 if buns else 5,0.22 if buns else 0.165)
	if buns:
		# A bamboo lid propped against the back of the stack.
		s.tilted_box(parent,Vector3(-0.32,0.29,-0.32),Vector3(0.50,0.52,0.06),"dc9f5c",Vector3(-0.13,0,0.18))
	else:
		# Skewers of hawthorn fanned out beside the hot cakes.
		var grip := Vector3(0.53 if staffed else 0.35,0.16,0.41)
		for i: int in (3 if staffed else 5):
			var angle: float = (i-1)*0.17 if staffed else (i-2)*0.18
			var length: float = [0.80,1.04,0.91][i] if staffed else 1.04
			var stick := Vector3(-sin(angle),cos(angle),0)
			s.tilted_box(parent,grip+stick*(length/2),Vector3(0.024,length,0.024),GOLD,Vector3(0,0,angle))
			for j: int in (3 if length<1.0 else 4):
				var offset := length-0.49+j*0.134 if length>=1.0 else length-0.35+j*0.134
				s.box(parent,grip+stick*offset,Vector3.ONE*(0.099 if staffed else 0.121),"ed3d20" if j%2 else "c7261c")
		_basket(parent,Vector3(grip.x,0,grip.z),0.24,0.35)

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
		_face(cloth,Vector3.ZERO,Vector3.UP*0.44,tip,Color("f04a25"))
		_face(cloth,Vector3.ZERO,tip,corner,Color("ffb02b"))
		_face(cloth,Vector3.ZERO,corner,Vector3.DOWN*0.43,Color("c12a30"))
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
