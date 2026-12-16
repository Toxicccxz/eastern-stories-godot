extends RefCounted

## A trellised garden gate, carved waterside rails and the painted timber
## under a pointed pavilion roof. The same shapes and reveal as their hosts.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Slate = preload("res://presentation/voxel/props/voxel_slate.gd")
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
	Slate.new(s,root,finish).build(Vector2(post*2+0.98,2.02),crown+0.28,null)


## Long roofs run along local x, with a raised ridge between the hips.
func gallery(w: float, d: float, air: VoxelAmbience) -> void:
	var span := Vector2(w,d)+Vector2.ONE*float(data.get("overhang",0.5))
	var timber := String(data.get("timber","8e3a2c"))
	var blue := String(data.get("frieze","2f6a70"))
	var finish := data.merged({
		"roof_form":"hip","eave_lift":0.37,"ridge_tips":true,"eave_tiles":true,"bells":false,
		"corner_beasts":String(data.get("finial","c6955c")),"worn":0.13,"worn_colors":["45585b","718780"],
	},true)
	var roof := Slate.new(s,root,finish)
	roof.build(span,0.24,air)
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
			pendants.append(roof._point(Vector3.BACK*side,0.0,end)-Vector3.UP*0.21)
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
		"timber":timber,"roof":tile,"roof_form":"hip","rise":rise,"eave_lift":lift,"eave_tiles":true,
		"corner_beasts":gold,"worn":0.16,"worn_colors":[colour.darkened(0.32).to_html(false),colour.lightened(0.21).to_html(false)],
	}
	var roof := Slate.new(s,root,finish)
	roof.build(Vector2.ONE*span,h,air)
	if tile.ends_with(":gloss"):
		var surface := root.get_node("SweptSlate") as MeshInstance3D
		var glaze := surface.material_override as StandardMaterial3D
		glaze.roughness = 0.32
		glaze.set_meta("glazed",true)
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
		var corner := roof._point(out,0,1.0)
		var diagonal := (out+along)*0.707107
		_rod(b,corner-Vector3.UP*0.23,0.16,0.21,timber)
		var last := corner+Vector3.UP*0.09
		for i: int in 5:
			var u := (i+1)*0.2
			var tip := corner+diagonal*(0.58*sin(u*1.52))+Vector3.UP*(0.09+0.72*u*u)
			_rod(last,tip,0.22-0.12*u,0.23-0.14*u,colour.darkened(0.22).to_html(false))
			_rod(last+Vector3.UP*0.118,tip+Vector3.UP*0.118,0.077,0.044,gold)
			last = tip
		pendants.append(corner-Vector3.UP*0.18)
	if data.get("bells",true):
		Chimes.hang(root,air,pendants,"bronze",1.52,String(data.get("bell","b7884d")))
	# Gilt lotus collar and jewel on the hip joints.
	var top := Vector3.UP*(h+rise)
	for i: int in 8:
		var a := TAU*i/8.0
		var leaf := Vector3(sin(a),0,cos(a))*0.24
		s.tilted_box(root,top+leaf+Vector3.UP*0.086,Vector3(0.18,0.09,0.31),gold,Vector3(-0.54,a,0))
	for i: int in 4:
		var width: float = [0.4,0.25,0.35,0.13][i]
		s.tilted_box(root,top+Vector3.UP*(0.13+i*0.158),Vector3(width,0.18,width),gold,Vector3(0,PI/4,0))
	s.box(root,top+Vector3.UP*0.799,Vector3(0.072,0.25,0.072),"f3d695")


## Rails are built along local x. Insetting each post by half a bay
## avoids doubled finials where one length ends at right angles to another.
func carve(length: float, h: float, depth: float, colours: Array, vary: RandomNumberGenerator) -> void:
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
	var high := h+0.044
	var low := 0.51 if seat else 0.2
	var mid := (low+high)*0.5
	var accent := "edba6c" if not birds else "97b2af"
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
