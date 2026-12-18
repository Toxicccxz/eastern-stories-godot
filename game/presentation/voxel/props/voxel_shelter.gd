extends RefCounted

## Canvas stretched over poles, and open bays under a common thatched roof.
## All the static pieces stay in the building's own cutaway batches.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const CORD := "b18754"
const OXIDE := "483124"
const BRASS := "d59745"
var s: Shapes
var root: Node3D
var data: Dictionary
var wood: String
var trim: String


func _init(shapes: Shapes, body: Node3D, look: Dictionary) -> void:
	s = shapes
	root = body
	data = look
	wood = data.get("timber","563222")
	trim = data.get("roof","813b2c")


## Four lengths of canvas pulled down to a dark, mud-stained skirt. At
## the opening the two overlapping flaps have been tied to the door poles.
func tent(w: float, d: float, h: float, opening: Vector3) -> void:
	var bands: Array = data["bands"]
	var gap := float(data.get("doorway_width",1.5))*0.5
	for side: int in 4:
		var along := Vector3.RIGHT if side<2 else Vector3.BACK
		var out := (Vector3.BACK if side<2 else Vector3.RIGHT)*(-1 if side%2==0 else 1)
		var base := out*(d if side<2 else w)*0.5
		var span := w if side<2 else d
		var count := ceili(span/0.32)
		var pitch := span/count
		for i: int in count:
			var u := pitch*(i+0.5)-span*0.5
			if side==1 and absf(u-opening.x)<gap:
				continue
			var p := base+along*u+out*(0.025 if i%4==1 else 0.0)
			var shade := (i/4+side)%bands.size()
			var shade_h := 0.21+0.052*((i*7+side)%3)
			s.box(root,p+Vector3.UP*h*0.5,along*pitch+out.abs()*0.145+Vector3.UP*h,bands[shade])
			s.box(root,p+Vector3.UP*shade_h*0.5,along*pitch+out.abs()*0.17+Vector3.UP*shade_h,data["patch"])
			if i%4==1:
				s.box(root,p+out*0.082+Vector3.UP*h*0.5,along*0.062+out.abs()*0.055+Vector3.UP*h,bands[(shade+2)%bands.size()])
			s.box(root,base+along*u+Vector3.UP*0.12,along*pitch+out.abs()*0.21+Vector3.UP*0.11,trim)
		for side_x: float in [-1.0,1.0]:
			var pole := base+along*side_x*(span*0.5-0.17)+out*0.12
			s.box(root,pole+Vector3.UP*h*0.51,Vector3(0.112,h*1.02,0.112),wood)
			s.box(root,pole+Vector3.UP*(h-0.32),Vector3(0.147,0.13,0.147),CORD)
			var peg := pole+out*0.45
			var run := h-0.51
			var bend := atan2(0.45,run)
			s.tilted_box(root,(pole+peg)*0.5+Vector3.UP*(0.19+run*0.5),Vector3(0.047,Vector2(0.45,run).length(),0.047),CORD,Vector3(-bend*out.z,0,bend*out.x))
			s.box(root,peg+Vector3.UP*0.145,Vector3(0.088,0.29,0.088),OXIDE)
	_flaps(opening,h,gap,bands)
	var hem := float(data.get("overhang",0.4))
	_canopy(Vector2(w+hem,d+hem),h,bands)


func _flaps(at: Vector3, h: float, gap: float, bands: Array) -> void:
	s.box(root,at+Vector3(0,h*0.5,-0.34),Vector3(2*gap+0.32,h,0.13),"251b15")
	for side: float in [-1.0,1.0]:
		var pole := at+Vector3.RIGHT*side*gap
		s.box(root,pole+Vector3.UP*h*0.5,Vector3(0.13,h,0.18),wood)
		for step: int in 9:
			var u := absf(float(step)-3.0)/5.0
			var p := pole+Vector3(-side*u*gap*0.35,(step+0.5)*h/9,0.145+u*0.072)
			var width := 0.22+u*gap*0.8
			s.box(root,p,Vector3(width,h/9+0.007,0.12),bands[1])
			s.box(root,p+Vector3(-side*width*0.5,0,0.046),Vector3(0.078,h/9,0.108),trim)
		s.box(root,pole+Vector3(0,h*0.39,0.14),Vector3(0.34,0.09,0.22),CORD)
		s.box(root,pole+Vector3(side*0.07,h*0.30,0.235),Vector3(0.048,0.28,0.048),BRASS)
	s.box(root,at+Vector3(0,h-0.17,0.24),Vector3(2*gap+0.5,0.2,0.21),bands[2])
	for x: float in [-0.48,0.48]:
		s.box(root,at+Vector3(gap*x,h-0.17,0.24),Vector3(0.071,0.245,0.25),OXIDE)
	if data.has("hanging_flag"):
		var flag: Dictionary = data["hanging_flag"]
		var post := at+Vector3(float(flag["side"])*1.45,0,0.105)
		var high := float(flag["height"])+0.25
		s.box(root,post+Vector3.UP*high*0.5,Vector3(0.105,high,0.105),wood)
		s.box(root,post+Vector3.UP*(high-0.12),Vector3(0.142,0.145,0.142),CORD)
	if data.has("lantern"):
		s.lantern(root,at+Vector3(gap*0.23,h*0.52,-0.075),true,data["lantern"],0.78)


## Solid steps take the load at each seam, the sewn panels between them
## hanging just lower. A centre pole draws in the four corners of a square
## fly. Over a ridge pole, two long drops can have different lengths.
func _canopy(span: Vector2, h: float, bands: Array) -> void:
	var form: String = data["roof_form"]
	var peak := form=="pyramid"
	var rise := float(data["rise"])
	var depth := 2*maxi(4,roundi(span.y/0.48))
	var width := depth if peak else 2*maxi(5,roundi(span.x/0.48))
	var pitch := span/Vector2(width,depth)
	var ridge := roundi(depth*0.31) if form=="saltbox" else depth/2
	for j: int in depth:
		var iz := j if j<ridge else depth-1-j
		var run := ridge if j<ridge else depth-ridge
		for i: int in width:
			var ix := mini(i,width-1-i)
			var fold := mini(ix,iz) if peak else iz
			var edge := ix==0 or iz==0
			var bound := ix==iz if peak else ix==2 or (form=="gable" and ix==width/2-3)
			var across := j if peak and ix<iz else i
			var high := float(fold)/(run-1)
			var slack := 0.00 if bound else sin(high*PI)*0.055*(1+across%3)
			var top := 0.16+snappedf(rise*high-slack,0.063)
			var p := Vector3((i+0.5)*pitch.x-span.x*0.5,h+top,(j+0.5)*pitch.y-span.y*0.5)
			var seam := across%5==0
			var mark := Shapes.place_seed(i,j,depth)
			var shade: String = bands[(across/5+int(peak and ix<iz))%bands.size()]
			if form=="saltbox" and (i in [6,7,8] and j in [ridge+3,ridge+4] or i in [width-7,width-6] and iz in [1,2,3]):
				shade = data["patch"]
			s.box(root,p-Vector3.UP*(top*0.5),Vector3(pitch.x,top,pitch.y),shade)
			if bound:
				# The strap comes up the riser as well as over the tread.
				var drop := rise/(run-1)+0.067
				if peak:
					s.box(root,p+Vector3.UP*0.028,Vector3(pitch.x,0.088,pitch.y),trim)
					if iz>0:
						var corner := Vector3(pitch.x*signf(p.x),0,pitch.y*signf(p.z))*0.5
						s.box(root,p+corner+Vector3.UP*(0.061-drop*0.5),Vector3(pitch.x*0.77,drop,pitch.y*0.77),trim)
				else:
					s.box(root,p+Vector3.UP*(0.056-drop*0.5),Vector3(pitch.x*0.79,drop,pitch.y+0.028),trim)
				if iz%3==0:
					s.box(root,p+Vector3.UP*0.086,Vector3(0.073,0.047,0.08),BRASS)
			elif seam:
				var welt := Vector3(pitch.x,0.058,0.059) if peak and ix<iz else Vector3(0.059,0.058,pitch.y)
				s.box(root,p+Vector3.UP*0.015,welt,bands[0])
			if edge:
				var drop := 0.12+0.021*(mark%5)
				var foot := Vector3(p.x,h,p.z)
				s.box(root,foot-Vector3.UP*drop*0.5,Vector3(pitch.x,drop+0.01,pitch.y),shade)
				s.box(root,foot-Vector3.UP*drop,Vector3(pitch.x,0.069,pitch.y),trim)
	_cap(span,h+0.16+snappedf(rise,0.063),ridge*pitch.y-span.y*0.5,peak)


func _cap(span: Vector2, y: float, z: float, peak: bool) -> void:
	var top := Vector3(0,y,z)
	if peak:
		s.box(root,top+Vector3.UP*0.12,Vector3(0.55,0.16,0.55),trim)
		s.box(root,top+Vector3.UP*0.245,Vector3(0.38,0.115,0.38),OXIDE)
		s.box(root,top+Vector3.UP*0.37,Vector3(0.19,0.19,0.19),BRASS)
		s.box(root,top+Vector3.UP*0.59,Vector3(0.084,0.28,0.084),wood)
		return
	s.box(root,top+Vector3.UP*0.077,Vector3(span.x+0.41,0.155,0.17),wood)
	s.box(root,top+Vector3.UP*0.13,Vector3(span.x-0.17,0.11,0.29),trim)
	for side: float in [-1.0,1.0]:
		var tie := top+Vector3(side*(span.x*0.5-0.14),0.11,0)
		s.box(root,tie,Vector3(0.14,0.21,0.32),CORD)
		s.box(root,tie+Vector3.RIGHT*side*0.31,Vector3(0.075,0.2,0.208),BRASS)
		var vent := top+Vector3(side*(span.x*0.5+0.015),-0.54,0)
		s.box(root,vent,Vector3(0.048,0.3,0.69),wood)
		for i: int in 3:
			s.box(root,vent+Vector3(0.033*side,0.1*i-0.075,0),Vector3(0.083,0.056,0.62),"ba915c")
		s.box(root,vent+Vector3(0.05*side,0.18,0),Vector3(0.16,0.11,0.76),trim)


## A board wall at the back, open on the other three sides. The broken
## edges of the rush bedding can be seen between the braced posts.
func bays(w: float, d: float, h: float, apron: float) -> void:
	var count := maxi(2,roundi(2*w/float(data.get("bay",5))))
	var stride := (w-0.32)/count
	var front := -d*0.5+apron+0.13
	s.box(root,Vector3(0,h-0.1,front),Vector3(w,0.21,0.21),wood)
	for i: int in count+1:
		var x := (i-count*0.5)*stride
		var p := Vector3(x,0,front)
		s.box(root,p+Vector3.UP*h*0.5,Vector3(0.18,h,0.17),wood)
		s.box(root,p+Vector3.UP*0.13,Vector3(0.245,0.26,0.21),OXIDE)
		s.box(root,Vector3(x,h-0.1,apron*0.5),Vector3(0.17,0.22,d-apron),wood)
		for dy: float in [0.29,0.39]:
			s.box(root,p+Vector3.UP*(h-dy),Vector3(0.219,0.068,0.219),CORD)
		if i==0 or i==count:
			s.tilted_box(root,p+Vector3(0,h-0.44,0.37),Vector3(0.11,1.08,0.12),wood,Vector3(0.82,0,0))
			s.box(root,Vector3(x,0.36,0),Vector3(0.12,0.14,d),wood)
			s.box(root,Vector3(x,0.20,0),Vector3(0.08,0.2,d),OXIDE)
		if i==count:
			continue
		var seat := Vector3(x+stride*0.5,0.095,0.0)
		s.box(root,seat,Vector3(stride-0.07,0.162,d-0.18),OXIDE)
		for rail_z: float in [-d*0.5+0.14,-d*0.5+0.74]:
			s.box(root,Vector3(seat.x,0.18,rail_z),Vector3(stride,0.12,0.15),wood)
		for slat: int in 14:
			var chip := Shapes.place_seed(i,slat,count)
			var part := seat+Vector3((slat-6.5)*(stride-0.41)/14,0.13,-0.15+(chip%4)*0.05)
			s.box(root,part,Vector3((stride-0.39)/14,0.088,d-0.74-0.14*(chip%5)),["957043","aa8353","745531"][chip%3])
		for line: int in 2:
			s.box(root,seat+Vector3(0,0.178,-d*0.5+1.04+0.14*line),Vector3(stride-0.33,0.04,0.046),"593b27")
		var roll := seat+Vector3((i%3-1)*stride*0.067,0.247,-d*0.5+0.78+0.18*(i%2))
		s.box(root,roll,Vector3(stride*0.59,0.21,0.41),"503e31" if i%2 else "604231")
		s.box(root,roll+Vector3.UP*0.095,Vector3(stride*0.56,0.11,0.26),"8d7049")


## Thick 白茅 courses on two slopes. The end boards stop at the wall,
## leaving the crooked barge poles and the cut straw proud of the gable.
static func reed_gable(look: Dictionary) -> bool:
	return look.get("thatch","")=="reed" and look.get("roof_tiles","")=="thatch" \
		and look.get("roof_form","gable")=="gable" and look.get("stepped_tiles",false)


func reed_roof(span: Vector2, h: float, rise: float) -> void:
	var overhang: float = data.get("overhang",0.7)
	var boards := s.color(data.get("gable",wood))
	var straw: Array = data.get("straw",[])
	var seed := Shapes.place_seed(roundi(root.global_position.x*8),roundi(h*8),roundi(root.global_position.z*8))
	var rows := maxi(4,roundi(span.y/0.92))
	var cols := maxi(4,roundi(span.x/0.53))
	var dz := span.y*0.5/rows
	var dx := span.x/cols
	var wall := span.x-overhang
	for side: float in [-1.0,1.0]:
		var out := Vector3.BACK*side
		s.box(root,Vector3(0,h-0.085,side*span.y*0.5)-out*0.13,Vector3(span.x,0.16,0.25),wood)
		for row: int in rows:
			var t := float(row)/(rows-1)
			var z := side*(rows-row-0.5)*dz
			var level := snappedf(rise*t*(0.82+0.18*t),0.055)
			var at := Vector3(0,h+level,z)
			s.box(root,at+Vector3.UP*0.036,Vector3(span.x,0.19,dz),wood)
			if level>0.0:
				s.box(root,at-Vector3.UP*level*0.5,Vector3(wall,level,dz),OXIDE)
				for end: float in [-1.0,1.0]:
					var shade := boards.darkened(0.052*((row+int(side*end)+1)%4))
					var face := at+Vector3.RIGHT*(end*wall*0.5)
					s.box(root,face-Vector3.UP*level*0.5,Vector3(0.095,level,dz-0.018),shade.to_html(false))
					if row%3==1 or row==rows-1:
						s.box(root,face+Vector3(end*0.07,-level*0.5,side*dz*0.34),Vector3(0.12,level,0.12),wood)
					s.box(root,at+Vector3(end*span.x*0.5,-0.035,0),Vector3(0.14,0.23,dz),wood)
			for col: int in cols:
				var p := at+Vector3.RIGHT*((col+0.5)*dx-span.x*0.5)
				var mark := Shapes.place_seed(col,row,seed,int(side))
				# Neighbours share the colour of a cut, but not the length of the stems.
				var cut := Shapes.place_seed((col+row%3)/3,row,seed,int(side))
				var tone := s.color(trim if straw.is_empty() else straw[cut%straw.size()])
				_sheaf(p,Vector2(dx,dz),out,mark,tone,row==0)
				if row==0 and col%2==0:
					s.box(root,p+out*0.16-Vector3.UP*0.2,Vector3(0.13,0.14,0.66),wood)
			if row==rows/3:
				# A split bamboo batten pinned down by the rafters underneath.
				var flat := at+Vector3.UP*0.402
				s.box(root,flat,Vector3(span.x+0.06,0.088,0.096),"75612e")
				for col: int in range(0,cols,3):
					var knot := flat+Vector3.RIGHT*((col+0.5)*dx-span.x*0.5)
					s.box(root,knot,Vector3(0.09,0.153,0.144),CORD)
	_bound_ridge(span.x,h+snappedf(rise,0.055)+0.35)


func _sheaf(p: Vector3, size: Vector2, out: Vector3, mark: int, tone: Color, eave: bool) -> void:
	var reach := 0.065+0.021*(mark%5)
	var depth := size.y+reach
	var bundle := p+Vector3.UP*(0.218+0.012*((mark>>3)%4))+out*reach*0.5
	s.box(root,bundle,Vector3(size.x,0.23,depth),tone.to_html(false))
	var edge := bundle+out*(depth*0.5)
	s.box(root,edge-Vector3.UP*0.048,Vector3(size.x*0.95,0.158,0.066),tone.darkened(0.2).to_html(false))
	for i: int in 4:
		var fibre := (mark>>(4*i+5))%16
		if not eave and fibre<9:
			continue
		var end := edge+Vector3((i-1.5)*size.x*0.242,0.11,0)+out*(fibre%4)*0.028
		var tint := tone.lightened(0.043*(fibre%5))
		s.box(root,end-out*depth*0.38,Vector3(size.x*0.226,0.047,depth*0.94),tint.to_html(false))
		if eave:
			var drop := 0.26+0.058*(fibre%6)
			s.box(root,end+out*0.06-Vector3.UP*drop*0.5,Vector3(size.x*0.22,drop,0.093),tint.darkened(0.14).to_html(false))


## Reeds folded over the join, held between two canes. Each turn of hemp
## crosses both canes and the bundle, disappearing under the outer folds.
func _bound_ridge(width: float, y: float) -> void:
	var rolls := maxi(3,ceili(width/0.62))
	var pitch := width/rolls
	var straw := s.color(trim)
	for i: int in rolls:
		var p := Vector3((i+0.5)*pitch-width*0.5,y,0)
		var tone := straw.lightened((i%3)*0.06)
		s.box(root,p+Vector3.UP*0.089,Vector3(pitch,0.26,0.91),tone.to_html(false))
		s.box(root,p+Vector3.UP*0.249,Vector3(pitch,0.166,0.56),tone.lightened(0.15).to_html(false))
		if i%3==0 or i==rolls-1:
			for side: float in [-1.0,1.0]:
				var loop := p+Vector3(side*0.066,0.23,0)
				s.box(root,loop,Vector3(0.079,0.47,0.628),wood)
				s.box(root,loop+Vector3.UP*0.206,Vector3(0.084,0.08,0.6),CORD)
				s.box(root,loop+Vector3(0,-0.12,side*0.39),Vector3(0.087,0.262,0.187),wood)
	for side: float in [-1.0,1.0]:
		var cane := Vector3(0,y+0.36,side*0.15)
		s.box(root,cane,Vector3(width+0.38,0.105,0.122),"65532e")
		s.box(root,cane+Vector3.UP*0.056,Vector3(width+0.33,0.037,0.07),"958d47")


## A little stepped rain hood, rough planks strapped to the lintel.
func reed_porch(half: float) -> void:
	var beam := half+0.62
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(half*side,2.804,0.55),Vector3(0.13,0.126,1.41),wood)
		s.tilted_box(root,Vector3(half*side,2.48,0.52),Vector3(0.114,0.85,0.13),wood,Vector3(0.84,0,0))
	for row: int in 4:
		var step := Vector3(0,3.15-row*0.08,0.149+row*0.33)
		s.box(root,step-Vector3.UP*0.068,Vector3(beam*2,0.125,0.326),wood)
		for i: int in 9:
			var plank := step+Vector3.RIGHT*((i-4)*beam*2/9)
			var knot := Shapes.place_seed(i,row)
			var board := s.color(wood).lightened(0.042*(knot%6))
			s.box(root,plank,Vector3(beam*0.217,0.101,0.36+0.022*(knot%4)),board.to_html(false))
