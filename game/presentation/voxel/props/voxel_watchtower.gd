extends RefCounted

## An open passage in a defensive wall. Its centre is the exit's x,
## and its full depth stays open below the raised spikes or the gallery.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const IRON := "282832"
const EDGE := "777878"
const BRONZE := "ba8746"
var s: Shapes
var root: Node3D
var look: Dictionary
var paint: RandomNumberGenerator
var depth: float
var opening: float
var low: float
var high: float
var beam: String
var post: String
var sill: String


func _init(shapes: Shapes, frame: Node3D, d: float, data: Dictionary) -> void:
	s = shapes
	root = frame
	look = data
	paint = Shapes.spot_rng(frame.global_position,503)
	depth = d
	opening = data.get("doorway_width",3.0)
	low = data.get("enclosure_height",2.5)
	high = data.get("height",4.0)
	beam = data.get("timber","553925")
	post = data.get("posts",beam)
	sill = data.get("step","af977b")
	var count := ceili(opening/0.49)
	var pitch := opening/count
	for i: int in count:
		var p := Vector3((i+0.5)*pitch-opening/2,0.013,0)
		s.box(root,p,Vector3(pitch-0.014,0.08,depth+0.08),Shapes.tinted(sill,paint))


## A wall built in courses of rough ashlar with a row of long coping
## stones. Leave the rampart clear where the sentry platform stands.
func curtain(x: float, width: float, sheltered: bool) -> void:
	var stone: Array = look.get("brick",[look.get("wall","807365")])
	# Lower the return beside the gatepost to reveal the road through the arch.
	var inset := minf(1.04,width*0.25)
	var side := signf(x)
	var end := x-side*(width-inset)*0.5
	for course: int in 5:
		var rise := low*0.135
		var at := Vector3(end,(course+0.5)*rise,0)
		s.box(root,at,Vector3(inset,rise-0.012,depth+0.02*course),stone[course%stone.size()])
	s.box(root,Vector3(end,low*0.675+0.05,0),Vector3(inset,0.12,depth+0.16),sill)
	width -= inset
	x += side*inset*0.5
	var h := low-0.19
	s.box(root,Vector3(x,h/2,0),Vector3(width-0.01,h,depth-0.09),look.get("mortar","463e3c"))
	var rows := maxi(2,roundi(h/0.38))
	var rise := h/rows
	for j: int in rows:
		var left := 0.0
		while left<width-0.01:
			var run := paint.randf_range(0.61,1.07) if j>0 else paint.randf_range(1.1,1.36)
			if j%2 and left==0.0:
				run *= 0.5
			if width-left-run<0.33:
				run = width-left
			var c := Vector3(x+(left+run/2-width/2)*signf(x),(j+0.5)*rise,0)
			var thick := depth+paint.randf_range(0.0,0.08)+(0.13 if j==0 else 0.0)
			var color: String = stone[paint.randi_range(0,stone.size()-1)]
			s.box(root,c,Vector3(run-0.018,rise-0.016,thick),color)
			if paint.randf()<0.41:
				var nick := c+Vector3(run*paint.randf_range(-0.32,0.32),rise*0.33,thick/2)
				s.box(root,nick,Vector3(run*0.23,0.053,0.021),sill)
			left += run
	var n := maxi(1,roundi(width/1.05))
	var span := width/n
	for i: int in n:
		var a := Vector3(x+(i+0.5)*span-width/2,low,0)
		s.box(root,a-Vector3.UP*0.095,Vector3(span-0.014,0.19,depth+0.24),Shapes.tinted(sill,paint,0.12))
		if sheltered or i==0:
			continue
		for z: float in [-1.0,1.0]:
			var top := a+Vector3.BACK*z*(depth/2-0.22)
			s.box(root,top+Vector3.UP*0.13,Vector3(span,0.26,0.44),look.get("wall",stone[0]))
			s.box(root,top+Vector3.UP*0.43,Vector3(span*0.64,0.36,0.46),stone[(i+1)%stone.size()])
			s.box(root,top+Vector3.UP*0.66,Vector3(span*0.70,0.12,0.51),Shapes.tinted(sill,paint))


func lookout(atop: Vector3, width: float, cover: float) -> void:
	var base := atop+Vector3.UP*low
	for foot: float in [-1.0,1.0]:
		var spar := base+Vector3.RIGHT*foot*(width/2-0.17)
		s.box(root,spar-Vector3.UP*0.091,Vector3(0.24,0.19,cover+0.26),beam)
		for step: int in 3:
			var at := spar+Vector3(0,-0.27-step*0.15,0.06-step*0.085)
			s.box(root,at,Vector3(0.26,0.17,0.81-step*0.15),post if step==0 else beam)
		s.box(root,spar+Vector3(0,-0.067,cover*0.5+0.14),Vector3.ONE*0.08,BRONZE)
	for i: int in 6:
		var board := base+Vector3((i-2.5)*width/6,0.049,0)
		s.box(root,board,Vector3(width/6-0.012,0.1,cover+0.04),Shapes.tinted(beam,paint))
	for face: float in [-1.0,1.0]:
		var at := base+Vector3.BACK*face*(cover*0.5-0.08)
		for side: float in [-1.0,1.0]:
			var leg := at+Vector3.RIGHT*(width/2-0.17)*side
			s.box(root,leg+Vector3.UP*(high-low)*0.5,Vector3(0.17,high-low,0.17),post)
			for y: float in [0.19,high-low-0.24]:
				s.box(root,leg+Vector3.UP*y,Vector3(0.20,0.12,0.21),IRON)
			s.box(root,leg+Vector3.UP*(high-low-0.15),Vector3(0.31,0.13,0.44),beam)
		for row: int in 2:
			s.box(root,at+Vector3.UP*(0.21+row*0.2),Vector3(width-0.38,0.18,0.09),Shapes.tinted(post,paint))
		s.box(root,at+Vector3.UP*0.55,Vector3(width-0.13,0.09,0.19),beam)
		s.box(root,at+Vector3.UP*(high-low-0.08),Vector3(width+0.15,0.16,0.28),beam)


## The two spools on the axle carry the chains. The barbs stay
## suspended and visible from either side of the opening.
func portcullis() -> void:
	root.name = "RaisedGrille"
	var head := low+0.87
	var z := depth*0.5-0.19
	var pitch := opening/9
	for i: int in range(-4,5):
		var tooth := Vector3(i*pitch,head,z)
		s.box(root,tooth+Vector3.DOWN*0.45,Vector3(0.134,1.14,0.112),IRON)
		s.box(root,tooth+Vector3.DOWN*0.92,Vector3(0.193,0.23,0.157),"515159")
		s.box(root,tooth+Vector3.DOWN*1.14,Vector3(0.089,0.24,0.092),"92909a")
		s.box(root,tooth+Vector3(0,-0.64,0.109),Vector3.ONE*0.052,BRONZE)
	for y: float in [head-0.64,head-0.21]:
		s.box(root,Vector3(0,y,z),Vector3(opening,0.13,0.18),IRON)
		s.box(root,Vector3(0,y+0.053,z+0.094),Vector3(opening,0.025,0.016),EDGE)
	s.box(root,Vector3(0,head,z),Vector3(opening+1.06,0.26,0.4),beam)
	var axle := Vector3(0,head+0.41,z)
	s.box(root,axle,Vector3(opening+0.88,0.21,0.22),post)
	for side: float in [-1.0,1.0]:
		var shaft := axle+Vector3.RIGHT*side*opening*0.35
		s.box(root,shaft,Vector3(0.33,0.33,0.35),"70513c")
		for groove: int in range(-1,2):
			s.box(root,shaft+Vector3.RIGHT*groove*0.096,Vector3(0.055,0.36,0.38),BRONZE)
		for offset: float in [-0.19,0.19]:
			s.box(root,shaft+Vector3.RIGHT*offset,Vector3(0.061,0.45,0.44),IRON)
		for i: int in 8:
			var link := shaft+Vector3(0,0.13-i*0.11,0.181)
			s.box(root,link,Vector3(0.068 if i%2 else 0.12,0.101,0.073),EDGE if i%2 else "423536")
		var x := side*(opening/2+0.13)
		var stem := Vector3(x,0,z)
		var top := head+0.56
		s.box(root,stem+Vector3.UP*top/2,Vector3(0.25,top,0.36),post)
		for y: float in [0.38,low,head,head+0.43]:
			s.box(root,stem+Vector3.UP*y,Vector3(0.32,0.14,0.43),IRON)
			s.box(root,stem+Vector3(0,y,0.22),Vector3.ONE*0.075,BRONZE)


## On an exposed wall the cloth hangs by both upper corners. The
## long split hem stirs more than the painted field above it.
func standard(x: float, flag: Dictionary, air: VoxelAmbience) -> void:
	var height := float(flag.get("height",high+0.95))
	var scale := float(flag.get("scale",1.0))
	var pole := Vector3(x,height,depth*0.5-0.22)
	s.box(root,pole-Vector3.UP*(height-low)*0.5,Vector3(0.14,height-low+0.57,0.14),beam)
	s.box(root,pole+Vector3.UP*0.29,Vector3(0.20,0.18,0.20),BRONZE)
	s.box(root,pole+Vector3.BACK*0.31,Vector3(0.12,0.13,0.74),post)
	var at := pole+Vector3.BACK*0.62
	s.box(root,at,Vector3(1.58*scale,0.093,0.095),beam)
	var cloth := Node3D.new()
	root.add_child(cloth)
	cloth.position = at
	cloth.scale *= scale
	s.compact[cloth] = true
	var dye: String = flag.get("cloth","dfaf3b")
	var trim: String = flag.get("trim","933b23")
	s.box(cloth,Vector3(0,-0.74,0),Vector3(1.22,1.40,0.038),dye)
	for hand: float in [-1.0,1.0]:
		var edge := Vector3.RIGHT*hand*0.58
		s.box(cloth,edge+Vector3.DOWN*0.75,Vector3(0.078,1.52,0.059),trim)
		s.box(cloth,edge+Vector3.DOWN*0.04,Vector3(0.14,0.21,0.12),BRONZE)
	for y: float in [-0.15,-1.35]:
		s.box(cloth,Vector3(0,y,0),Vector3(1.11,0.065,0.052),trim)
	if flag.has("text"):
		var title := Label3D.new()
		title.text = TranslationServer.translate(String(flag["text"]))
		title.position = Vector3(0,-0.73,0.034)
		title.font_size = 84
		var wide := ThemeDB.fallback_font.get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,title.font_size).x
		title.pixel_size = minf(0.012,1.02/maxf(wide,1.0))
		title.outline_size = 0
		title.modulate = Color(String(flag.get("letters","362616")))
		cloth.add_child(title)
	for i: int in range(-2,3):
		var tail := Node3D.new()
		cloth.add_child(tail)
		tail.position = Vector3(i*0.25,-1.4,0)
		var length := paint.randf_range(0.16,0.45)
		s.box(tail,Vector3.DOWN*length*0.5,Vector3(0.16,length,0.034),trim if i%2==0 else dye)
		if air != null:
			air.sway(tail,i*1.21,0.37)
	if air != null:
		air.sway(cloth,pole.x,0.085)


## A short timber gallery sits across the passage, stepped out from
## the battered earth piers on brackets. Daylight shows between posts.
func gallery(width: float) -> void:
	root.name = "GateGallery"
	const Stockyard = preload("res://presentation/voxel/props/voxel_stockyard.gd")
	var pier := (width-opening)*0.5
	var z := depth/2
	var ink := "1b4c56"
	var foundation := look.duplicate()
	foundation.erase("weed_colors")
	for side: float in [-1.0,1.0]:
		var x := side*(width-pier)*0.5
		var mass := Node3D.new()
		root.add_child(mass)
		mass.position.x = x
		s.merge(mass,root.get_parent() as Node3D)
		Stockyard.rampart(s,mass,pier,depth+0.32,low,foundation)
		s.box(root,Vector3(x,low-0.08,0),Vector3(pier,0.20,depth+0.35),sill)
		var jamb := Vector3(side*(opening/2+0.12),0,z+0.17)
		s.box(root,jamb+Vector3.UP*low*0.5,Vector3(0.24,low,0.29),post)
		s.box(root,jamb+Vector3.UP*0.21,Vector3(0.39,0.42,0.39),sill)
		s.box(root,jamb+Vector3.UP*0.44,Vector3(0.33,0.063,0.34),ink)
		if look.get("lanterns",false):
			var hook := jamb+Vector3(side*0.44,low+0.13,0.3)
			s.box(root,hook,Vector3(0.11,0.14,0.82),beam)
			s.box(root,hook+Vector3(0,-0.18,0.31),Vector3(0.042,0.35,0.048),IRON)
			s.lantern(root,hook+Vector3(0,-0.62,0.31),false,look.get("lantern","ffb858"),1.16)
	# The wide gallery floor bridges both piers.
	s.box(root,Vector3(0,low+0.13,0),Vector3(width+0.23,0.26,depth+0.49),beam)
	for side: float in [-1.0,1.0]:
		var foot := Vector3(0,low+0.27,side*(z+0.12))
		s.box(root,foot,Vector3(width+0.29,0.09,0.31),"d88f44")
		s.box(root,foot+Vector3.UP*0.14,Vector3(width,0.23,0.095),ink)
		for i: int in range(-3,4):
			var column := foot+Vector3.RIGHT*i*(width-0.34)/6
			var rise := high-foot.y
			s.box(root,column+Vector3.UP*rise*0.5,Vector3(0.18,rise,0.22),post)
			for j: int in 3:
				s.box(root,column+Vector3(0,-0.23-j*0.09,-0.28*side),Vector3(0.38-0.08*j,0.1,0.85-0.18*j),[post,ink,beam][j])
			s.box(root,column+Vector3.UP*0.28,Vector3(0.24,0.07,0.27),BRONZE)
		s.box(root,foot+Vector3.UP*(high-foot.y-0.13),Vector3(width+0.10,0.27,0.31),beam)
