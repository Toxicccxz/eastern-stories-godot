extends RefCounted

## A trellised garden gate, carved waterside rails and the painted timber
## under a pointed pavilion roof. The same shapes and reveal as their hosts.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Stepped = preload("res://presentation/voxel/props/voxel_stepped_roof.gd")
const Chimes = preload("res://presentation/voxel/props/voxel_chimes.gd")
const Arch = preload("res://presentation/voxel/props/voxel_moon_arch.gd")

var s: Shapes
var root: Node3D
var data: Dictionary


func _init(shapes: Shapes, parent: Node3D, look: Dictionary) -> void:
	s = shapes
	root = parent
	data = look


## The head and foot meet on a pegged joint even on a sloping member.
func _rod(a: Vector3, b: Vector3, width: float, height: float, colour: String) -> void:
	var v := b-a
	var pitch := -atan2(v.y,Vector2(v.x,v.z).length())
	s.tilted_box(root,(a+b)*0.5,Vector3(width,height,v.length()+0.012),colour,Vector3(pitch,atan2(v.x,v.z),0))


func _bloom(at: Vector3, r: float, colour: String, phase: float) -> void:
	for i: int in 5:
		var a := phase+TAU*i/5
		var pt := at+Vector3(cos(a),sin(a),sin(a+phase)*0.4)*r
		s.tilted_box(root,pt,Vector3(1.32,1.08,1.06)*r,colour,Vector3(0,0,a))
	s.box(root,at,Vector3(1.22,1.22,1.85)*r,"edbc60")


## 竹篱、花嶂编的月洞门 (moonc.c). The stone moulding clears the full
## width of the path. Woven bamboo closes the spandrels above the wall.
func trellis(w: float) -> void:
	var cap := String(data.get("cap","425a60"))
	var half := w*0.5
	var crown := w+0.64
	var radius := half*1.11
	var spring := crown-radius-0.55
	Arch.build(s,root,half,crown,data.merged({"frieze":"70856c"}))
	var post := radius+0.96
	var base := spring+radius*0.425
	var bamboo := "ab8657"
	var beam := "6c4631"
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*post,(crown+base)*0.5,0),Vector3(0.19,crown-base,1.43),beam)
		for face: float in [-1.0,1.0]:
			# Two interlaced sets of diagonals, clipped at the rounded rim.
			for slope: float in [-1.0,1.0]:
				var z := face*(0.65+slope*0.032)
				for i: int in 12:
					var y := base+0.27
					var start := Vector3.ZERO
					var end := Vector3.ZERO
					while y < crown:
						var x := post-0.49*i+(y-base)*slope
						if x >= 0 and x <= post and Vector2(x,y-spring).length()>=radius+0.39:
							end = Vector3(side*x,y,z)
							if start==Vector3.ZERO:
								start = end
						y += 0.045
					if start!=end:
						_rod(start,end,0.065,0.067,bamboo if slope>0 else "826039")
			# A flowering runner follows the bead, with a longer spray
			# falling over one shoulder and younger shoots on the other.
			var last := Vector3.ZERO
			for i: int in 15:
				var a := -0.18+i*0.124
				var reach := radius+0.42+0.048*cos(i*1.8)
				var at := Vector3(cos(a)*side*reach,spring+sin(a)*reach,face*0.87)
				if i>0:
					_rod(last,at,0.072,0.07,"495532")
				last = at
				if sin(i*1.33+side+face)<-0.33:
					continue
				for j: int in 4:
					var turn := i*1.9+j*1.58
					var leaf := at+Vector3(cos(turn)*0.138,sin(turn)*0.127,face*0.084)
					s.tilted_box(root,leaf,Vector3(0.28,0.136,0.142),["466134","94a555","67813e"][j%3],Vector3(0.22,0.14,turn))
				var head := at+Vector3(0,0.05,face*0.19)
				_bloom(head,0.091,["ffded2","de5a71","ed879e"][i%3],a)
				if i in [2,9] and face==side:
					for j: int in 5:
						var bud := head+Vector3(sin(j)*0.058,-0.1-j*0.117,0)
						s.box(root,bud,Vector3.ONE*(0.19-j*0.02),["ba4763","ee8c94","f8bcab"][j%3])
	s.box(root,Vector3(0,crown+0.05,0),Vector3(post*2+0.22,0.18,1.48),beam)
	var finish := {"roof":cap,"timber":beam,"rise":0.32,"eave_lift":0.22,"ridge_tips":true,"eave_tiles":true}
	Stepped.new(s,root,null,finish).build(Vector2(post*2+0.98,2.02),crown+0.28)


## Long roofs run along local x, with a raised ridge between the hips.
func gallery(w: float, d: float, air: VoxelAmbience) -> void:
	var span := Vector2(w,d)+Vector2.ONE*float(data.get("overhang",0.5))
	var timber := String(data.get("timber","8e3a2c"))
	var blue := String(data.get("frieze","2f6a70"))
	var finish := data.merged({
		"roof_form":"hip","eave_lift":0.37,"ridge_tips":true,"eave_tiles":true,"bells":false,
		"corner_beasts":String(data.get("finial","c6955c")),"worn":0.13,"worn_colors":["45585b","718780"],
	},true)
	Stepped.new(s,root,null,finish).build(span,0.24)
	var pendants := PackedVector3Array()
	s.box(root,Vector3.ZERO,Vector3(w,0.19,d),timber)
	for side: float in [-1.0,1.0]:
		var z := side*d*0.5
		s.box(root,Vector3(0,-0.16,z),Vector3(w,0.16,0.12),blue)
		s.box(root,Vector3(0,-0.25,z),Vector3(w,0.046,0.15),"bf8746")
		var bays := maxi(1,roundi(w/0.71))
		for i: int in bays:
			var x := ((i+0.5)/bays-0.5)*w
			s.tilted_box(root,Vector3(x,-0.15,z+side*0.06),Vector3(0.095,0.095,0.04),"d9b877",Vector3(0,0,PI/4))
		for end: float in [-1.0,1.0]:
			pendants.append(Vector3(end*span.x/2,0.24+snappedf(finish["eave_lift"],Stepped.STEP)-0.18,side*span.y/2))
	if data.get("bells",true):
		Chimes.hang(root,air,pendants,"bronze",1.24,String(data.get("bell","b7884d")))


## The lamp beams stay with the four posts when the tilework lifts away.
func _lintels(frame: Node3D, w: float, d: float, timber: String, blue: String, gold: String) -> void:
	var inset := minf(d*0.115,0.7)
	for side: float in [-1.0,1.0]:
		var z := side*(d*0.5-inset)
		s.box(frame,Vector3(0,0.084,z),Vector3(w+0.31,0.18,0.19),timber)
		s.box(frame,Vector3(0,0.154,z),Vector3(w+0.34,0.032,0.202),gold)
		for end: float in [-1.0,1.0]:
			var x := end*w*0.5
			s.box(frame,Vector3(x,0.065,z+side*inset*0.5),Vector3(0.21,0.17,inset+0.21),timber)
			s.box(frame,Vector3(x,0.089,z),Vector3(0.26,0.241,0.24),blue)
			s.box(frame,Vector3(x,0.16,z),Vector3(0.27,0.05,0.25),gold)


## 攒尖琉璃顶 (pavilion1.c). A square of tile slopes reaches a single
## apex. The four columns below can stand on a narrower rectangular plan.
func canopy(w: float, d: float, air: VoxelAmbience) -> void:
	var span := maxf(w,d)+float(data.get("overhang",0.8))
	var timber := String(data.get("timber","9b3521"))
	var blue := String(data.get("frieze","166566"))
	var gold := String(data.get("finial","ca9b49"))
	if data.get("cutaway",false) and root.get_parent() is Node3D:
		_lintels(root.get_parent() as Node3D,w,d,timber,blue,gold)
	var rise := float(data.get("rise",2.4))
	var lift := span*0.113
	var h := 0.41
	var tile := String(data.get("roof","663e87:gloss"))
	var colour := s.color(tile)
	var finish := {
		"timber":timber,"roof":tile,"roof_form":"pyramid","rise":rise,"eave_lift":lift,"eave_tiles":true,
		"worn":0.16,"worn_colors":[colour.darkened(0.32).to_html(false),colour.lightened(0.21).to_html(false)],
	}
	var tiles := Stepped.new(s,root,null,finish)
	if data.has("gilt"):
		tiles.cap = String(data["gilt"]) + tiles.glaze
	tiles.build(Vector2.ONE*span,h)
	var corner_tile := tile.get_slice(":",0)+tiles.glaze
	var pendants := PackedVector3Array()
	for out: Vector3 in [Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT]:
		var along := out.rotated(Vector3.UP,PI/2)
		var half := (w if out.x==0 else d)*0.5
		var reach := (d if out.x==0 else w)*0.5
		var centre := out*reach
		var a := centre-along*half
		var b := centre+along*half
		_rod(a,b,0.21,0.35,timber)
		_rod(a-Vector3.UP*0.195,b-Vector3.UP*0.195,0.17,0.22,blue)
		for y: float in [-0.31,0.11]:
			_rod(a+Vector3.UP*y,b+Vector3.UP*y,0.22,0.038,gold)
		# A painted blossom between each pair of brackets, staggered
		# green and red arms stepped out beneath the bargeboard.
		var bays := maxi(2,roundi(half*1.08))
		var step := along*(2*half/bays)
		for i: int in bays:
			var at := a+step*i
			for j: int in 3:
				var joint := at+out*(0.05+j*0.072)+Vector3.UP*(j*0.103-0.113)
				var arm := along*(0.18+j*0.124)
				_rod(joint-arm,joint+arm,0.16,0.102,[timber,blue,"953924"][j])
				s.box(root,joint+out*0.079,Vector3(0.096,0.119,0.096),gold)
			var flower := at+step*0.5+out*0.103-Vector3.UP*0.112
			for side: float in [-1.0,1.0]:
				var leaf := flower+along*side*0.21
				_rod(leaf,leaf+along*side*0.25+Vector3.UP*0.082,0.06,0.048,"7db590")
			s.tilted_box(root,flower,Vector3(0.17,0.17,0.08),"f6d79b",Vector3(0,atan2(out.x,out.z),PI/4))
			s.box(root,flower+out*0.054,Vector3.ONE*0.082,"ce452a")
		var corner := (out+along)*span*0.5+Vector3.UP*(h+snappedf(lift,Stepped.STEP))
		var diagonal := (out+along)*0.707107
		_rod(b,corner-Vector3.UP*0.23,0.16,0.21,timber)
		for i: int in 4:
			var tip := corner+diagonal*(0.14*i)+Vector3.UP*(0.31+0.15*i)
			var width := 0.27-i*0.033
			s.box(root,tip,Vector3(width,0.21,width),corner_tile)
			s.box(root,tip+Vector3.UP*0.11,Vector3(width+0.015,0.047,width+0.015),gold)
		pendants.append(corner-Vector3.UP*0.18)
	if data.get("bells",true):
		Chimes.hang(root,air,pendants,"bronze",1.52,String(data.get("bell","b7884d")))
	# Gilt lotus collar and jewel on the hip joints.
	var top := Vector3.UP*(h+snappedf(rise,Stepped.STEP)+0.33)
	for i: int in 8:
		var a := TAU*i/8.0
		var leaf := Vector3(sin(a),0,cos(a))*0.24
		s.tilted_box(root,top+leaf+Vector3.UP*0.086,Vector3(0.18,0.09,0.31),gold,Vector3(-0.54,a,0))
	for i: int in 4:
		var width: float = [0.4,0.25,0.35,0.13][i]
		s.tilted_box(root,top+Vector3.UP*(0.13+i*0.158),Vector3(width,0.18,width),gold,Vector3(0,PI/4,0))
	s.box(root,top+Vector3.UP*0.799,Vector3(0.072,0.25,0.072),"f3d695")


## 四角攒尖: the beams sit against the four inset capitals. The open
## rafters and the short run of corner blocks carry the slate past them.
func square_hip(w: float, d: float, air: VoxelAmbience) -> void:
	var span := Vector2(w,d)+Vector2.ONE*float(data.get("overhang",0.86))
	var timber := String(data.get("timber","55352b"))
	var frieze := String(data.get("frieze","654337"))
	var stone := String(data.get("finial","929485"))
	var tint := s.color(String(data.get("roof","47575b")))
	var look := data.merged({"roof_form":"pyramid","roof_tiles":"swept_slate","eave_lift":0.55,
		"bells":false,"eave_tiles":true,"worn":0.23,
		"worn_colors":[tint.lightened(0.20).to_html(false),tint.darkened(0.31).to_html(false),"717253"]},true)
	var tiles := Stepped.new(s,root,null,look)
	var h := 0.53 # stone foot, shaft (elevation), then the capital
	tiles.build(span,h)
	var frame := root.get_parent_node_3d() if data.get("cutaway",false) else root
	var seats := Vector3(w,0,d)*0.30
	var hooks := PackedVector3Array()
	for out: Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.BACK,Vector3.FORWARD]:
		var side := Vector3(out.z,0,-out.x)
		var width := side.abs().dot(seats)*2.0
		var mid := out*seats
		s.box(frame,mid+Vector3.UP*0.29,side.abs()*(width+0.41)+out.abs()*0.23+Vector3.UP*0.34,frieze)
		for y: float in [0.10,0.47]:
			s.box(frame,mid+Vector3.UP*y,side.abs()*(width+0.6)+out.abs()*0.26+Vector3.UP*0.12,timber)
		var reach := out.abs().dot(Vector3(span.x,0,span.y)*0.5-seats)
		for i: int in 5:
			var at := mid+side*width*(i*0.25-0.5)
			s.box(root,at+out*reach*0.5+Vector3.UP*(h-0.09),side.abs()*0.13+out.abs()*reach+Vector3.UP*0.18,timber)
			s.box(frame,at+out*0.125+Vector3.UP*0.28,Vector3(0.095,0.095,0.095),"b08757")
		var corner := out+side
		var tip := corner*Vector3(span.x,0,span.y)*0.5+Vector3.UP*(h+snappedf(tiles.lift,Stepped.STEP))
		var base := corner*seats+Vector3.UP*0.24
		for j: int in 7:
			var bracket := base.lerp(tip-Vector3.UP*0.12,float(j)/6)
			s.box(root,bracket,Vector3(0.33,0.3,0.33),timber if j%2 else frieze)
		hooks.append(tip-Vector3.UP*0.25)
		# Two short steps turn the hip back, like the thumb of a worn fist.
		for i: int in 3:
			var spur := tip+corner*(0.098 if i==1 else 0.0)+Vector3.UP*(0.55+0.13*i)
			s.box(root,spur,Vector3(0.21,0.16,0.21),tiles.rim if i==1 else tiles.cap)
	if data.get("bells",true):
		Chimes.hang(root,air,hooks,"bronze",1.25,String(data.get("bell","a98048")),"923925")
	# A broad square collar and a low stone bud close all four hips.
	var apex := Vector3.UP*(h+snappedf(tiles.rise,Stepped.STEP)+0.36)
	for i: int in 6:
		var width: float = [0.89,0.7,0.49,0.36,0.46,0.24][i]
		s.box(root,apex+Vector3.UP*i*0.13,Vector3(width,0.135,width),tiles.rim if i in [0,2] else stone)


## A split ridge in two tiers, or a single tightly pitched spire. The
## plinth of each finial and the bell hooks follow the actual tile courses.
func stepped_canopy(w: float, d: float, air: VoxelAmbience) -> void:
	var wing: bool = data["roof_form"]=="butterfly"
	var span := Vector2(w,d)+Vector2.ONE*float(data.get("overhang",1.2))
	var timber := String(data.get("timber","7d4735"))
	var paint := String(data.get("frieze","2c585e"))
	var gold := String(data.get("gilt","c9a564"))
	var finial := String(data.get("finial","b0b2a8"))
	var tint := s.color(String(data.get("roof","50626a")))
	var lift := 0.89 if wing else 0.32
	var rise := float(data.get("rise",1.5))
	var h := 0.35
	var hooks := PackedVector3Array()
	var look: Dictionary = data.merged({"roof_form":"xieshan" if wing else "pyramid",
		"roof_tiles":"glazed_pan" if wing else "iron_pan","eave_lift":lift,
		"bells":false,"eave_tiles":true,"skirt_depth":0.9,"worn":0.17,
		"worn_colors":[tint.lightened(0.29).to_html(false),tint.darkened(0.25).to_html(false)]},true)
	var two_tiers: bool = data.get("double",false) and minf(span.x,span.y)>3.3
	var tiles := Stepped.new(s,root,null,look)
	tiles.cap = finial+tiles.glaze
	var lower := h
	if two_tiers:
		tiles.build(span,h,air,true)
		# Recessed drum under the upper slopes. A dark window grille
		# runs uninterrupted over the lower roof, under the ridge beam.
		var drum := span-Vector2.ONE*2.25
		s.box(root,Vector3.UP*(h+0.49),Vector3(drum.x,1.03,drum.y),paint)
		for out: Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.BACK,Vector3.FORWARD]:
			var side := Vector3(out.z,0,-out.x)
			var length := drum.x if out.z!=0 else drum.y
			var face := out*0.5*(drum.y if out.z!=0 else drum.x)+Vector3.UP*(h+0.84)
			var slats := maxi(1,roundi(length/0.26))
			for i: int in slats:
				var at := face+side*length*((i+0.5)/slats-0.5)
				s.box(root,at,Vector3(0.087,0.35,0.087),timber if i%3 else gold)
		h += 1.0
	tiles.build(span-Vector2(0.51,1.25) if two_tiers else span,h)
	# Lift the front beam with the roof. The side and rear beams still
	# join the posts, without crossing the faces beneath the eaves.
	var supports := root.get_parent_node_3d() if data.get("cutaway",false) else root
	var low_rise := snappedf(lift*(0.78 if two_tiers else 1.0),Stepped.STEP)
	for out: Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.BACK,Vector3.FORWARD]:
		var side := Vector3(out.z,0,-out.x)
		var frame := root if out == Vector3.BACK else supports
		var width := w if out.z!=0 else d
		var a := side.abs()
		var b := out.abs()
		var mid := out*((d if out.z!=0 else w)*0.5-0.23)
		s.box(frame,mid-Vector3.UP*0.056,a*(width-0.29)+b*0.25+Vector3.UP*0.25,paint)
		for i: float in [-0.19,0.08]:
			s.box(frame,mid+Vector3.UP*i,a*(width-0.2)+b*0.28+Vector3.UP*0.041,gold)
		var bays := maxi(2,roundi(width/1.35))
		for i: int in bays:
			var post := mid+side*(width-0.46)*(float(i)/bays-0.5)
			for j: int in 3:
				var block := post+out*(0.18+j*0.11)+Vector3.UP*(0.094+j*0.108)
				s.box(frame,block,a*(0.26+j*0.21)+b*0.49+Vector3.UP*0.122,timber if j!=1 else paint)
				s.box(frame,block+out*0.25,Vector3(0.095,0.091,0.095),gold)
			var crest := post+side*((width-0.46)/bays*0.5)+out*0.137
			s.box(frame,crest,a*0.36+b*0.042+Vector3.UP*0.055,timber)
			s.box(frame,crest+out*0.02,Vector3(0.098,0.125,0.098),gold)
		var corner := Vector3(side.x+out.x,0,side.z+out.z)
		var tip := corner*Vector3(span.x,0,span.y)*0.5+Vector3.UP*(lower+low_rise)
		hooks.append(tip-Vector3.UP*0.15)
		# An upward run of corbels carries the weight of each corner.
		var step := mid+side*(width*0.5-0.23)
		for i: int in 5:
			var at := step.lerp(tip,0.2*i)+Vector3.UP*0.043
			s.box(root,at,Vector3(0.34,0.32,0.34),timber if i%2==0 else paint)
		if wing:
			for i: int in 3:
				var spur := tip+corner*0.112*i+Vector3.UP*(0.57+0.122*i)
				s.box(root,spur,Vector3(0.2,0.177,0.2),tiles.cap if i!=1 else gold)
	if data.get("bells",true):
		Chimes.hang(root,air,hooks,"bronze",1.38 if wing else 1.83,String(data.get("bell","b7884d")),paint if wing else "af3c2b")
	if wing:
		# A little crest with the ends curling back into the ridge.
		for sign_x: float in [-1.0,1.0]:
			var end := Vector3(sign_x*tiles.ridge_length*0.5,tiles.ridge_top,0)
			for tier: int in 4:
				var neck := end+Vector3(sign_x*(0.15 if tier==1 else -0.07*maxi(tier-1,0)),tier*0.126+0.05,0)
				s.box(root,neck,Vector3(0.34,0.146,0.25),gold if tier==1 else tiles.cap)
	else:
		# A dark iron cap, with a chased collar and narrow blade.
		var top := Vector3.UP*(h+snappedf(rise,Stepped.STEP)+0.358)
		for i: int in 4:
			var size := 0.72-0.13*i
			s.box(root,top+Vector3.UP*i*0.102,Vector3(size,0.136,size),gold if i==2 else paint)
		s.box(root,top+Vector3.UP*0.54,Vector3(0.19,0.45,0.19),finial)
		s.box(root,top+Vector3.UP*0.64,Vector3(0.48,0.09,0.13),gold)
		s.box(root,top+Vector3.UP*0.963,Vector3(0.094,0.47,0.094),finial)


## An open lookout keeps its view between the rail and the little tiled
## windbreak at one end. Its uprights grow out of the actual rail posts.
func _wind_eave(length: float, step: float, colours: Array, air: VoxelAmbience) -> void:
	var look: Dictionary = data["wind_eave"]
	var tiles: Array = look["tiles"]
	var span := step*2.0
	var centre := (length-step-span)*0.5
	var height := float(look["height"])
	for x: float in [centre-span*0.5, centre+span*0.5]:
		s.box(root, Vector3(x, height*0.5, 0), Vector3(0.22, height, 0.23), colours[0])
		for j: int in 3:
			s.box(root, Vector3(x, height-0.34+j*0.14, 0), Vector3(0.32+j*0.161, 0.14, 0.38+j*0.39), colours[1 if j==1 else 2])
		s.box(root, Vector3(x, height-0.566, 0), Vector3(0.243, 0.082, 0.253), "ce914d")
	var width := span+1.146
	s.box(root, Vector3(centre, height+0.073, 0), Vector3(width, 0.18, 0.26), colours[0])
	for i: int in 13:
		var edge := (i-6)/6.0
		var x := centre+edge*width*0.462
		s.box(root, Vector3(x, height+0.191, 0), Vector3(0.145, 0.128, 1.785), colours[1])
		for j: int in 7:
			var lift := (2-absf(j-3))*0.123+snappedf(pow(absf(edge),4)*0.252,0.081)
			var p := Vector3(x, height+0.43+lift, (j-3)*0.293)
			s.box(root, p, Vector3(width/13.0+0.003, 0.165, 0.301), tiles[(i*3+j)%tiles.size()])
			s.box(root, p+Vector3.UP*0.123, Vector3(0.113, 0.093, 0.314), tiles[(i+2)%tiles.size()])
		s.box(root, Vector3(x, height+0.84, 0), Vector3(width/13.0+0.005, 0.184, 0.21), tiles[1])
	var pegs := PackedVector3Array()
	for side: int in [-1,1]:
		var p := Vector3(centre+width*0.43*side, height+0.106, 0.806)
		s.box(root, p, Vector3(0.36, 0.169, 0.185), "99623a")
		pegs.append(p)
	Chimes.hang(root,air,pegs,"bronze",1.39,"73917e","aa3827")


## Cut plum sprigs tied to the upright. The paper and its silk tail
## share a pivot on the stem, clear of the carved panel below.
func _plum_spray(base: Vector3, side: float, air: VoxelAmbience) -> void:
	var bark := "56322b"
	var cord := "b54835"
	var turn := Vector3(side, 0, 0)
	var tip := base + Vector3.UP * 0.98 + turn * 0.17
	_rod(base, tip, 0.09, 0.094, bark)
	for h: float in [0.015, 0.13]:
		s.box(root, base + Vector3.UP * h, Vector3(0.243, 0.048, 0.226), cord)
	for i: int in 3:
		var off := turn * (-1.0 if i == 1 else 1.0)
		var start := base.lerp(tip, 0.52 + i * 0.23)
		var joint := start + off * (0.58 - i * 0.096) + Vector3.UP * (0.23 + i * 0.067)
		var twig := joint + off * 0.32 + Vector3(0, 0.35, 0.08 * (1 - i))
		_rod(start, joint, 0.062, 0.068, bark)
		_rod(joint, twig, 0.046, 0.046, bark)
		_bloom(twig, 0.091, "ffdad3" if i == 1 else "e57279", float(i))
		_bloom(joint.lerp(twig, 0.19), 0.06, "ba3d58", 1.3 * i)
		if i == 2:
			continue
		var note := Node3D.new()
		note.position = joint
		root.add_child(note)
		s.box(note, Vector3(0, -0.09, 0), Vector3(0.026, 0.22, 0.026), cord)
		s.box(note, Vector3(0, -0.4, 0), Vector3(0.185, 0.43, 0.031), "efd298" if i == 1 else "c54136")
		for row: int in 3:
			s.box(note, Vector3(0, -0.28 - 0.082 * row, 0), Vector3(0.066, 0.046, 0.038), "714028" if i == 1 else "e7ae61")
		s.box(note, Vector3(0, -0.7, 0), Vector3(0.046, 0.18, 0.044), cord)
		if air != null:
			air.sway(note, joint.x + root.position.z + i * 3.1, 0.17 + 0.05 * i)


## Rails are built along local x. Insetting each post by half a bay
## avoids doubled finials where one length ends at right angles to another.
func carve(length: float, h: float, depth: float, colours: Array, vary: RandomNumberGenerator, air: VoxelAmbience) -> void:
	var pattern := String(data["carving"])
	var seat: bool = data.get("seat",false)
	var birds: bool = data.get("peacocks",pattern=="peacock")
	var count := maxi(1,roundi(length/1.39))
	if seat:
		count = maxi(2,count)
	if birds:
		# Twenty birds all told above the carved white panels (bridge2.c).
		count = maxi(1,ceili(length/1.7))
	var step := length/count
	if data.has("wind_eave") and count >= 3:
		_wind_eave(length, step, colours, air)
	var high := h+0.044
	for fraction: float in data.get("blossom_notes", []):
		var bay := roundi(clampf(fraction, 0.0, 1.0) * (count - 1))
		var x := (bay + 0.5) * step - length * 0.5
		_plum_spray(Vector3(x, high, 0), -1.0 if x > 0 else 1.0, air)
	var low := 0.51 if seat else 0.2
	var mid := (low+high)*0.5
	var accent := "edba6c" if not birds else "97b2af"
	var perches: Array = data.get("perches",[])
	if air!=null and perches.size()==2 and count>1:
		const Magpie = preload("res://presentation/voxel/props/voxel_rail_magpie.gd")
		var caps: Array[Vector3] = []
		for fraction: float in perches:
			var post := roundi(clampf(fraction,0.0,1.0)*(count-1))
			caps.append(Vector3((post+0.5)*step-length*0.5,high+0.184,0))
		if caps[0]!=caps[1]:
			root.add_child(Magpie.new(s,air,caps[0],caps[1]))
	s.box(root,Vector3(0,high,0),Vector3(length,0.12,0.155),colours[1])
	s.box(root,Vector3(0,low,0),Vector3(length,0.09,0.112),colours[0])
	if birds and step>0.4:
		# Shallow return panels support the ends without extra post caps.
		for side: float in [-1.0,1.0]:
			var corner := Vector3(side*(length-step)*0.5,mid,0)
			var tip := Vector3(side*(length*0.5-0.094),mid,0)
			s.box(root,(corner+tip)*0.5,Vector3(step*0.5-0.094,high-low,0.091),colours[2])
			s.box(root,tip,Vector3(0.111,high-low,0.143),colours[0])
			for up: float in [-1.0,1.0]:
				_rod(tip,corner+Vector3.UP*up*(high-low)*0.38,0.125,0.075,colours[1])
	for i: int in count:
		var x := (i+0.5)*step-length*0.5
		s.box(root,Vector3(x,0.5*h+0.1,0),Vector3(0.173,h,0.178),colours[0])
		s.box(root,Vector3(x,high,0),Vector3(0.218,0.18,0.218),colours[2])
		s.box(root,Vector3(x,high+0.10,0),Vector3(0.26,0.071,0.26),colours[1])
		if birds:
			_peacock(Vector3(x,high+0.133,0),vary)
		else:
			s.box(root,Vector3(x,high+0.153,0),Vector3(0.158,0.061,0.158),accent)
		if seat:
			for j: int in 3:
				var point := Vector3(x+(j-1)*step/3,0.445-0.077*sin((i*3+j)*PI/(3*count-1)),0)
				s.tilted_box(root,point,Vector3(step/3-0.009,0.104,depth*0.96),String(data.get("seat_color",colours[1])),Vector3(0,0,-0.11*cos((i*3+j)*PI/(3*count-1))))
		var panel := Vector3(x+step*0.5,mid,0)
		if i==count-1:
			continue
		if pattern=="vine":
			# A pair of wicker strands wound round each other under the hand rail.
			for sign_x: float in [-1.0,1.0]:
				var prev := panel+Vector3(-step*0.5,0,sign_x*0.04)
				for j: int in 10:
					var t := (j+1)*0.1
					var tip := panel+Vector3((t-0.5)*step,sign_x*(high-low)*0.38*sin(t*TAU),sign_x*0.04)
					_rod(prev,tip,0.052,0.068,"ac8150" if sign_x>0 else "89613a")
					prev = tip
			if vary.randf()<0.63:
				for j: int in 5:
					var t := (j-2)*0.13
					var p := panel+Vector3(t,high-mid+0.064,0.064*sin(j*1.9))
					s.tilted_box(root,p,Vector3(0.154,0.08,0.26),["668434","899a48","39653e"][j%3],Vector3(j*0.39,0.63*j,0.11))
				if i%2:
					_bloom(panel+Vector3(0.143,high-mid+0.107,0.11),0.064,"ed9b93",i)
		elif pattern=="plum":
			for j: int in 4:
				var at := panel+Vector3((j-1.5)*step/4,0,0)
				var stem := Vector3(step/8,(high-low)*0.43*(-1 if j%2 else 1),0)
				_rod(at-stem,at+stem,0.08,0.065,colours[2])
			_bloom(panel,0.066,"f4c39e",i)
		else:
			# Stone panels with recessed lozenges, or a red lacquer lattice.
			if birds:
				s.box(root,panel,Vector3(step-0.16,high-low,0.091),colours[2])
			for turn: float in [-1.0,1.0]:
				var tip := panel+Vector3(turn*step*0.43,0,0)
				for up: float in [-1.0,1.0]:
					var end := panel+Vector3(0,(high-low)*0.41*up,0)
					_rod(tip,end,0.125,0.075,colours[1])
			s.tilted_box(root,panel,Vector3(0.23,0.23,0.14),accent,Vector3(0,0,PI/4))
			s.box(root,panel,Vector3(0.1,0.1,0.155),colours[1])


## Pigmented stone birds. The folded trains fall from the cap, a few
## spread open sideways. The long neck and short crest lean into each pose.
func _peacock(base: Vector3, vary: RandomNumberGenerator) -> void:
	var yaw := vary.randf_range(-PI,PI)
	var back := Vector3(sin(yaw),0,cos(yaw))
	var side := back.rotated(Vector3.UP,PI/2)
	var head := base-back*0.15+Vector3.UP*vary.randf_range(0.26,0.39)
	var chest := base-back*0.074+Vector3.UP*0.121
	_rod(chest,head,0.073,0.08,"36788a")
	s.tilted_box(root,base+Vector3.UP*0.101,Vector3(0.186,0.158,0.27),"457872",Vector3(0.15,yaw,0))
	s.tilted_box(root,head,Vector3(0.11,0.092,0.124),"26637b",Vector3(0,yaw,0))
	s.tilted_box(root,head-back*0.082,Vector3(0.048,0.045,0.1),"cea762",Vector3(-0.2,yaw,0))
	_rod(head,head+Vector3.UP*0.119+back*0.043,0.053,0.05,"308799")
	var up := vary.randf()<0.32
	for i: int in range(-2,3):
		var a := i*(0.4 if up else 0.124)
		var plume := back*0.235+side*sin(a)*0.38+Vector3.UP*(cos(a)*0.434 if up else -0.23)
		var tip := base+plume
		_rod(base+back*0.074+Vector3.UP*0.098,tip,0.09,0.073,"669e7d" if i%2 else "407f70")
		s.box(root,tip,Vector3.ONE*0.079,"d8b364")
		s.box(root,tip+back*0.035,Vector3.ONE*0.058,"204f67")
