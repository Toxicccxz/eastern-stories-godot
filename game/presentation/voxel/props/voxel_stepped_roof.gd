extends RefCounted

## Whole courses of solid tiles. Lay the two slopes on a shared grid so
## that the return slopes, shoulders and caps meet on the same step.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Facade = preload("res://presentation/voxel/props/voxel_facade.gd")
const COURSE := 0.41
const STEP := 0.105

var shapes: Shapes
var root: Node3D
var facade: Facade
var data: Dictionary
var form: String
var clay: Color
var timber: String
var rim: String
var cap: String
var rise: float
var lift: float
var worn: float
var palette: Array
var ridge_top := 0.0
var ridge_length := 0.0


func _init(into: Shapes, holder: Node3D, front: Facade, look: Dictionary) -> void:
	shapes = into
	root = holder
	facade = front
	data = look
	form = data.get("roof_form","gable")
	clay = shapes.color(data.get("roof","50626a"))
	timber = data.get("timber","79533d")
	rim = clay.darkened(0.30).to_html(false)
	cap = clay.lightened(0.28).to_html(false)
	rise = data.get("rise",1.5)
	lift = data.get("eave_lift",0.10)
	worn = data.get("worn",0.0)
	palette = data.get("worn_colors",[])
	if palette.is_empty():
		palette = ["8e9088","7a8a6a"]


func build(span: Vector2, h: float) -> void:
	var shed := form=="shed"
	var rows := maxi(3,roundi(span.y*0.5/COURSE))
	var depth := rows*2
	var hip := 0
	if form=="hip":
		hip = rows
	elif form=="xieshan":
		hip = maxi(1,roundi(rows*0.42))
	var cols := maxi(2*hip+1,roundi(span.x/COURSE))
	var dx := span.x/cols
	var dz := span.y/depth
	var seed := Shapes.place_seed(roundi(root.global_position.x*8),roundi(h*8),roundi(root.global_position.z*8))
	var slate: bool = data.get("roof_tiles","")=="swept_slate"
	var cover_tile := clay.lightened(0.20 if slate else 0.225).to_html(false)
	var trim: bool = data.get("eave_tiles",false)
	var wall: String = data.get("gable",timber)
	var cover := float(data.get("overhang",0.7))
	for j: int in depth:
		var z := (j+0.5)*dz-span.y/2
		var row := depth-1-j if shed else mini(j,depth-1-j)
		for i: int in cols:
			var x := (i+0.5)*dx-span.x/2
			var side := mini(i,cols-1-i)
			# Count courses from the nearest eave. Beyond a half-hip the
			# main slope continues above the exposed wooden gable.
			var flank := side<hip and side<row
			var course := side if flank else row
			var edge := 1.0-float(course)/(depth-1 if shed else rows-1)
			var tip := pow(maxf(0.0,1.0-float(maxi(side,row))/rows),3.0)
			var level := snappedf(rise*_profile(edge)+lift*tip,STEP)
			var p := Vector3(x,h+level+0.17,z)
			var mark := Shapes.place_seed(i,j,seed)
			var color := _tile(mark,p)
			# The exposed riser belongs to the upper tile. Close the wall
			# behind it up to the boards, including the high end of a shed.
			shapes.box(root,p-Vector3.UP*(level+0.17)*0.5,Vector3(dx,level+0.17,dz),color)
			var shoulder := side==row and side<hip
			var verge := side==hip and row>=hip and hip<rows and form!="fire_gable"
			if verge or shoulder:
				shapes.box(root,p+Vector3.UP*0.058,Vector3(dx,0.12,dz),rim)
				shapes.box(root,p+Vector3.UP*0.162,Vector3(dx*0.67,0.097,dz),cap)
				if shoulder and course==0:
					var toe := p+Vector3(signf(x)*0.13,0.24,signf(z)*0.13)
					shapes.box(root,toe,Vector3(0.29,0.20,0.29),rim)
					shapes.box(root,toe+Vector3.UP*0.14,Vector3(0.21,0.12,0.21),cap)
			elif (j if flank else i)%2==0:
				# The cover tiles follow the fall of each roof face. A worn
				# one occasionally breaks the highlight along a run.
				var rib := Vector3(dx,0.108,dz*0.35) if flank else Vector3(dx*0.35,0.108,dz)
				shapes.box(root,p+Vector3.UP*0.052,rib,color if mark%13==0 else cover_tile)
			elif data.has("roof_weeds") and facade!=null:
				facade.roof_tile(root,p-Vector3.UP*0.09,data)
			if course==0:
				var along := signf(x) if flank else signf(z)
				var out := Vector3.RIGHT*along if flank else Vector3.BACK*along
				_eave(p+out*(dx if flank else dz)*0.5,out,dz if flank else dx,trim)
				if shoulder:
					out = Vector3.RIGHT*signf(x)
					_eave(p+out*dx*0.5,out,dz,trim)
			if verge and level>0.0:
				var face := Vector3(x+signf(x)*dx*0.49,h+level/2,z)
				shapes.box(root,face,Vector3(0.09,level,dz),wall)
				if j%3==0:
					shapes.box(root,face+Vector3.RIGHT*signf(x)*0.055,Vector3(0.09,level,0.11),shapes.color(wall).darkened(0.32).to_html(false))
	if form=="fire_gable":
		for sign_x: float in [-1.0,1.0]:
			_fire_gable(Vector3(sign_x*(span.x-cover)*0.5,h,0),span.y,data.get("wall","c8b999"))
	if form=="juanpeng" or shed:
		return
	ridge_length = span.x-hip*dx*2
	if form=="fire_gable":
		ridge_length -= cover+0.24
	var seat := h+snappedf(rise,STEP)+0.17
	shapes.box(root,Vector3(0,seat+0.09,0),Vector3(ridge_length,0.20,0.43),rim)
	ridge_top = seat+0.32
	var caps := maxi(1,roundi(ridge_length/0.48))
	var width := ridge_length/caps
	for i: int in caps:
		var x := (i+0.5)*width-ridge_length/2
		shapes.box(root,Vector3(x,ridge_top-0.07,0),Vector3(width-0.016,0.14,0.32),cap)
	if data.get("ridge_tips",false) and not data.has("ridge_ends"):
		for side: float in [-1.0,1.0]:
			var tip := Vector3(side*ridge_length/2,ridge_top,0)
			shapes.box(root,tip,Vector3(0.38,0.32,0.36),rim)
			shapes.box(root,tip+Vector3(side*0.15,0.21,0),Vector3(0.26,0.18,0.27),cap)
	if form=="vented_gable":
		_ridge_vent(seat-0.17,span.x*0.57)


func _profile(t: float) -> float:
	return 1.0-smoothstep(0.0,1.0,t) if form=="juanpeng" else pow(1.0-t,1.46)


func _tile(mark: int, p: Vector3) -> String:
	var color := clay.lightened(0.04+0.025*(mark%5))
	if worn>0.0:
		var spot := root.global_transform*p
		var patch := facade.noise.get_noise_2d(spot.x*9+400,spot.z*9)
		if mark%997 < 997*worn*clampf(1.0+patch*2.0,0.0,2.5):
			color = color.lerp(shapes.color(palette[(mark/1000)%palette.size()]),0.69)
	return color.to_html(false)


func _eave(at: Vector3, out: Vector3, width: float, trim: bool) -> void:
	var front := out.z!=0
	var fascia := Vector3(width,0.23,0.23) if front else Vector3(0.23,0.23,width)
	shapes.box(root,at-out*0.115-Vector3.UP*0.28,fascia,timber)
	var rafter := Vector3(0.14,0.135,0.44) if front else Vector3(0.44,0.135,0.14)
	shapes.box(root,at-out*0.13-Vector3.UP*0.44,rafter,timber)
	if trim:
		var edge := Vector3(width,0.13,0.12) if front else Vector3(0.12,0.13,width)
		shapes.box(root,at-Vector3.UP*0.11,edge,rim)
		var band := Vector3(width,0.045,0.055) if front else Vector3(0.055,0.045,width)
		shapes.box(root,at-Vector3.UP*0.24,band,"aa7546")
		shapes.box(root,at+out*0.065-Vector3.UP*0.095,Vector3(0.125,0.125,0.125),cap)

## Stepped plaster fire walls. Each shoulder starts high enough to clear
## the tiles at its uphill edge and wears its own courses of coping.
func _fire_gable(at: Vector3, deep: float, plaster: String) -> void:
	var step := deep/5.0
	for i: int in range(-2,3):
		var t := maxf(0.0,(absi(i)-0.5)*0.4)
		var high := rise*_profile(t)+0.68
		var base := at+Vector3.BACK*i*step
		shapes.box(root,base+Vector3.UP*high*0.5,Vector3(0.32,high,step+0.005),plaster)
		var top := base+Vector3.UP*high
		shapes.box(root,top-Vector3.UP*0.12,Vector3(0.37,0.072,step),rim)
		shapes.box(root,top,Vector3(0.52,0.14,step+0.13),rim)
		var count := ceili(step/0.31)
		for j: int in count:
			var seat := top+Vector3(0,0.11,((j+0.5)/count-0.5)*step)
			shapes.box(root,seat,Vector3(0.55,0.10,step/count-0.012),cap)
		if i==0:
			# Three narrow brick vents under the highest coping.
			var vent := top+Vector3(signf(at.x)*0.16,-0.69,0)
			for slot: int in range(-1,2):
				shapes.box(root,vent+Vector3.BACK*slot*0.23,Vector3(0.045,0.37,0.105),rim)
			shapes.box(root,vent+Vector3.DOWN*0.22,Vector3(0.18,0.09,0.85),cap)
		else:
			var end := top+Vector3.BACK*signi(i)*(step/2+0.05)
			shapes.box(root,end+Vector3.UP*0.13,Vector3(0.34,0.30,0.21),rim)
			shapes.box(root,end+Vector3.UP*0.30,Vector3(0.42,0.09,0.26),cap)


## A short, raised smoke hood over the ridge, with soot behind the louvres
## and a broad drip edge on either side.
func _ridge_vent(h: float, span: float) -> void:
	var bays := maxi(2,roundi(span/0.88))
	var seat := Vector3.UP*h
	shapes.box(root,seat+Vector3.UP*0.42,Vector3(span,1.0,0.94),"251f1b")
	var count := ceili((span+0.56)/0.34)
	var pitch := (span+0.56)/count
	for side: float in [-1.0,1.0]:
		for i: int in bays+1:
			var x := span*(float(i)/bays-0.5)
			shapes.box(root,seat+Vector3(x,0.48,side*0.53),Vector3(0.13,1.14,0.15),timber)
		for j: int in 3:
			shapes.box(root,seat+Vector3(0,0.35+0.21*j,0.53*side),Vector3(span,0.085,0.24),timber)
		for course: int in 3:
			var centre := seat+Vector3(0,1.26-0.135*course,(course+0.5)*0.32*side)
			shapes.box(root,centre,Vector3(span+0.56,0.16,0.32),rim)
			for j: int in count:
				shapes.box(root,centre+Vector3((j+0.5-count*0.5)*pitch,0.11,0),Vector3(pitch*0.90,0.08,0.32),cap)
	shapes.box(root,seat+Vector3.UP*1.44,Vector3(span+0.68,0.18,0.25),rim)
