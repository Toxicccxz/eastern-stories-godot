extends RefCounted

## A cut stone deck with weathered joints, carved capstones and bronze ring
## handles. All offsets are measured from the overpass, including flowers
## rooted outside the parapet. Its surface stays at the usual crossing height.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
var s: Shapes
var root: Node3D
var rng: RandomNumberGenerator
var stone: Array
var rail: String
var cap: String
var brass: String
var petals: Array

func draw(shapes: Shapes, parent: Node3D, look: Dictionary, w: float, d: float) -> void:
	s = shapes
	root = parent
	rng = Shapes.spot_rng(root.position,761)
	stone = look.get("colors",["677078","7b888e","474c55"])
	rail = String(look.get("rail","394859"))
	cap = String(look.get("finial","94aabb"))
	brass = String(look.get("bronze","cc935c"))
	petals = look.get("blossoms",[])
	if petals.size() < 3:
		petals = []
	var width := minf(w,d)
	var span := maxf(w,d)
	if w>d:
		root = Node3D.new()
		root.rotation.y = PI/2
		parent.add_child(root)
	_paving(width,span)
	for sign_x: float in [-1.0,1.0]:
		_parapet(sign_x,width,span,float(look.get("height",0.74)))

func _paving(width: float, span: float) -> void:
	var wear := Shapes.spot_rng(root.position,932)
	s.box(root,Vector3(0,-0.27,0),Vector3(width,0.55,span),"1f2632")
	var rows := maxi(2,roundi(span/0.82))
	var step := span/rows
	for row: int in rows:
		var z := -span/2+(row+0.5)*step
		var x := -width/2+0.3
		var right := -x
		while x < right-0.01:
			var length := rng.randf_range(0.9,1.95)
			if x+length > right-0.69:
				length = right-x
			var at := Vector3(x+length/2,rng.randf_range(0.028,0.046),z)
			var tint := Color(String(stone[rng.randi_range(0,stone.size()-1)]))
			if absf(at.x) < width*0.23:
				tint = tint.lightened(0.09)
			s.box(root,at-Vector3.UP*0.01,Vector3(length-0.035,0.08,step-0.036),tint.to_html(false))
			# A chipped corner and fallen petals in the lee of the parapet.
			var corner := at+Vector3(length*0.45,0.034,step*0.39)
			for chip: int in wear.randi_range(0,4):
				var p := corner-Vector3(wear.randf_range(0,0.24),0,wear.randf_range(0,0.095))
				s.box(root,p,Vector3(0.085,0.012,0.04),tint.darkened(wear.randf_range(0.11,0.39)).to_html(false))
			if absf(at.x) > width*0.24 and not petals.is_empty() and wear.randf()<0.32:
				for j: int in wear.randi_range(2,6):
					var p := at+Vector3(wear.randf_range(-0.36,0.36),0.045,wear.randf_range(-0.29,0.29))
					s.tilted_box(root,p,Vector3(0.135,0.022,0.055),String(petals[j%2]),Vector3(0,wear.randf()*PI,0))
			if rng.randf() < 0.55:
				var line := at+Vector3(-length*0.26,0.033,step*0.29)
				for i: int in 3:
					s.tilted_box(root,line,Vector3(0.16,0.006,0.019),tint.darkened(0.33).to_html(false),Vector3(0,0.48 if i!=1 else -0.39,0))
					line += Vector3(0.14,0,-0.07 if i!=1 else 0.062)
			x += length

func _parapet(side: float, width: float, span: float, h: float) -> void:
	var bays := maxi(1,roundi(span/2.75))
	var pitch := (span-0.34)/bays
	var x := side*(width/2-0.135)
	var out := Vector3.RIGHT*side
	s.box(root,Vector3(x,0.036,0),Vector3(0.34,0.18,span),rail)
	s.box(root,Vector3(x,-0.41,0),Vector3(0.46,0.11,span),cap)
	for i: int in bays+1:
		var at := Vector3(x,0,(i-bays*0.5)*pitch)
		s.box(root,at+Vector3.UP*h*0.5,Vector3(0.37,h,0.37),rail)
		s.box(root,at+Vector3.UP*h,Vector3(0.45,0.095,0.45),cap)
		s.box(root,at+Vector3.UP*(h+0.09),Vector3(0.32,0.09,0.32),brass)
		s.shard(root,at+Vector3.UP*(h+0.21),Vector3(0.31,0.27,0.31),cap,i)
		if i%2==0:
			s.box(root,at-Vector3.UP*0.99,Vector3(0.63,1.96,0.63),rail)
			s.box(root,at-Vector3.UP*0.24,Vector3(0.77,0.15,0.78),cap)
			s.box(root,at-Vector3.UP*0.39,Vector3(0.68,0.09,0.7),brass)
			_ring(at+out*0.36-Vector3.UP*0.66)
		if i==bays:
			break
		var mid := at+Vector3.BACK*pitch*0.5
		s.box(root,mid+Vector3.UP*(h-0.13),Vector3(0.2,0.13,pitch-0.31),cap)
		s.box(root,mid-Vector3.UP*0.17,Vector3(0.37,0.32,pitch-0.029),String(stone[i%stone.size()]))
		for k: int in 5:
			var bar := mid+Vector3.BACK*(k-2)*pitch/6
			s.box(root,bar+Vector3.UP*(h*0.5-0.04),Vector3(0.125,h-0.22,0.12),rail)
			if k%2==0:
				s.tilted_box(root,bar+Vector3.UP*(h*0.5-0.035),Vector3(0.15,0.15,0.15),brass,Vector3(PI/4,0,0))
		if not petals.is_empty() and rng.randf()<0.58:
			var bed := mid+out*0.28-Vector3.UP*0.14
			for j: int in 7:
				s.shard(root,bed+Vector3(0,0,(j-3)*0.22),Vector3(0.56,0.3,0.48),"27343c",i+j)
			for j: int in rng.randi_range(5,11):
				_umbel(bed+Vector3(rng.randf_range(-0.14,0.14),0.1,rng.randf_range(-0.75,0.75)))

func _ring(at: Vector3) -> void:
	s.box(root,at+Vector3.UP*0.16,Vector3(0.17,0.15,0.14),brass)
	for i: int in 8:
		var a := i*TAU/8
		s.tilted_box(root,at+Vector3(0,0.16*cos(a),0.16*sin(a)),Vector3(0.047,0.051,0.142),brass,Vector3(a,0,0))

## Red spider lilies: naked stems, petals recurving upwards, pale stamens.
func _umbel(base: Vector3) -> void:
	var h := rng.randf_range(0.32,0.89)
	s.box(root,base+Vector3.UP*h/2,Vector3(0.032,h,0.032),"58494a")
	var centre := base+Vector3.UP*h
	var phase := rng.randf_range(0,TAU)
	for i: int in 5:
		var angle := i*TAU/5+phase
		var ray := Vector3(cos(angle),0,-sin(angle))
		s.tilted_box(root,centre+ray*0.09,Vector3(0.19,0.067,0.074),String(petals[i%2])+":glow",Vector3(0,angle,-0.26))
		s.tilted_box(root,centre+ray*0.17+Vector3.UP*0.032,Vector3(0.046,0.165,0.052),String(petals[1])+":glow",Vector3(0,angle,-0.37))
		if i%2==0:
			s.tilted_box(root,centre+ray*0.07+Vector3.UP*0.094,Vector3(0.023,0.225,0.024),String(petals[2])+":glow",Vector3(0,angle,-0.54))
