extends RefCounted

## The outside of a garden wicket. The leaves fold back onto the garden
## side of the jambs, leaving the full width between the post shoes clear.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Market = preload("res://presentation/voxel/props/voxel_market.gd")
const BRONZE := "ce9650"
const INK := "35262a"

var s: Shapes
var root: Node3D
var wear: RandomNumberGenerator
var timber: String
var slate: String


func build(shapes: Shapes, parent: Node3D, air: VoxelAmbience, w: float, d: float, look: Dictionary) -> void:
	s = shapes
	root = parent
	wear = Shapes.spot_rng(root.position, 817)
	timber = String(look.get("timber","6e3424"))
	slate = String(look.get("roof","35535d"))
	var posts := String(look.get("posts","943c25"))
	var h := float(look.get("height",3.38))
	var jamb := w*0.5-0.2
	var reach := maxf(0.78,d*0.5+0.29)
	for side: int in [-1,1]:
		var x := side*jamb
		s.box(root,Vector3(x,0.18,0),Vector3(0.56,0.38,0.59),"635e56")
		s.shard(root,Vector3(x,0.4,0),Vector3(0.51,0.25,0.54),"998e79",3)
		s.box(root,Vector3(x,h*0.5,0),Vector3(0.33,h,0.34),posts)
		for y: float in [0.57,0.67,h-0.57,h-0.27]:
			s.box(root,Vector3(x,y,0),Vector3(0.38,0.073,0.39),BRONZE if y<1 else INK)
		s.box(root,Vector3(x,h-0.26,0),Vector3(0.21,0.18,reach*2),timber)
		s.tilted_box(root,Vector3(x,h-0.58,reach*0.4),Vector3(0.12,0.13,reach*0.93),posts,Vector3(-0.7,0,0))
		_leaf(x,side,h,jamb)
		_wing(x,side)
	s.box(root,Vector3(0,h-0.16,0),Vector3(w+0.48,0.35,0.42),timber)
	var hook := Vector3(-jamb+0.31,h-0.57,reach-0.11)
	s.box(root,Vector3(0,h-0.37,hook.z),Vector3(w+0.26,0.39,0.18),posts)
	s.box(root,Vector3(0,h-0.52,hook.z+0.096),Vector3(w,0.047,0.031),BRONZE)
	Market.silk(s,root,air,hook,String(look.get("lantern","ffad54:glow")),1.35)
	_roof(w+0.91,h,reach)
	_moon(Vector3(0,h-0.37,reach+0.12))


func _leaf(x: float, side: int, h: float, span: float) -> void:
	var saved := s.frame
	s.frame *= Transform3D(Basis(Vector3.UP,0.27*side),Vector3(x,0,-0.28))
	var centre := side*span*0.5
	# Low solid boards with an open upper lattice and a bronze thumb latch.
	for i: int in 8:
		var u := side*(i+0.5)*span/8
		s.box(root,Vector3(u,h*0.28,0),Vector3(span/8-0.01,h*0.48,0.12),Shapes.tinted(timber,wear,0.09))
		s.box(root,Vector3(u,h*0.69,0),Vector3(0.048,h*0.36,0.054),"a36a43")
	for level: float in [0.09,0.5,0.62,0.77,0.88]:
		s.box(root,Vector3(centre,h*level,0),Vector3(span,0.055 if level in [0.62,0.77] else 0.14,0.163),timber)
	for end: float in [0.06,0.96]:
		s.box(root,Vector3(side*span*end,h*0.47,0),Vector3(0.16,h*0.89,0.18),timber)
	s.box(root,Vector3(side*span*0.87,h*0.42,0.105),Vector3(0.12,0.31,0.09),BRONZE)
	s.frame = saved


## Lime plaster runs out on one side. The other has been mended with tied culms.
func _wing(x: float, side: int) -> void:
	if side < 0:
		s.box(root,Vector3(x-1.26,0.97,0),Vector3(2.32,1.94,0.32),"d9cea9")
		for i: int in 6:
			var u := x-0.365-0.368*i
			s.box(root,Vector3(u,0.22,0),Vector3(0.355,0.44,0.4),Shapes.tinted("6c6859",wear))
			s.box(root,Vector3(u,2.0,0),Vector3(0.386,0.16,0.59),Shapes.tinted(slate,wear))
			s.box(root,Vector3(u,0.51,0.163),Vector3(0.24,wear.randf_range(0.13,0.62),0.021),"b2ab89")
		return
	for i: int in 12:
		var u := x+0.31+i*0.185
		var top := 1.63-0.018*i+wear.randf_range(-0.1,0.21)
		s.box(root,Vector3(u,top*0.5,0),Vector3(0.134,top,0.143),Shapes.tinted("9b8649",wear,0.12))
		for y: float in [0.42,1.16]:
			s.box(root,Vector3(u,y,0.119),Vector3(0.059,0.156,0.111),"6d4930")
	for y: float in [0.42,1.16]:
		s.box(root,Vector3(x+1.28,y,0.105),Vector3(2.29,0.096,0.092),"bfa962")
	# One bough of osmanthus pokes through the bamboo. Tiny clusters
	# of flowers sit in the axils of opposite pairs of leaves.
	s.tilted_box(root,Vector3(x+1.49,1.8,0.25),Vector3(1.87,0.068,0.071),"574126",Vector3(0,0,-0.35))
	for i: int in 7:
		var at := Vector3(x+0.68+i*0.26,2.1-i*0.095,0.27)
		for stem: int in [-1,1]:
			var tip := at+Vector3(-0.084,0.105*stem,wear.randf_range(0.03,0.14))
			s.tilted_box(root,tip,Vector3(0.37,0.092,0.18),"748437" if stem>0 else "405c2a",Vector3(0.38*i,0.4,-stem*0.68))
		for bud: int in 3:
			var p := at+Vector3(bud*0.083,wear.randf_range(-0.12,0.05),0.18)
			s.box(root,p,Vector3.ONE*0.107,["fcd78b","efa632","fff2cd"][bud])


## Four overlapping courses between stepped, whitewashed gable ends.
func _roof(span: float, h: float, reach: float) -> void:
	var count := ceili(span/0.32)
	var pitch := span/count
	for face: int in [-1,1]:
		for row: int in 4:
			var at := Vector3(0,h+0.47-0.153*row,face*(row+0.5)*reach/4)
			s.box(root,at-Vector3.UP*0.118,Vector3(span,0.19,reach/4+0.01),INK)
			for i: int in count:
				var p := at+Vector3.RIGHT*((i+0.5)*pitch-span*0.5)
				s.box(root,p,Vector3(pitch-0.005,0.123,reach/4+0.061),Shapes.tinted(slate,wear,0.076))
				s.box(root,p+Vector3(pitch*0.47,0.074,0),Vector3(0.094,0.092,reach/4+0.084),"668489")
			for side: int in [-1,1]:
				var edge := at+Vector3.RIGHT*(span*0.5+0.095)*side
				var rise := 0.32 if row<2 else 0.11
				s.box(root,edge+Vector3.UP*(rise*0.5-0.09),Vector3(0.19,rise+0.33,reach/4),"d9cea9")
				s.box(root,edge+Vector3.UP*(rise+0.119),Vector3(0.263,0.116,reach/4+0.074),slate)
	s.box(root,Vector3(0,h+0.625,0),Vector3(span+0.28,0.19,0.23),"273d46")
	for side: int in [-1,1]:
		s.box(root,Vector3((span*0.5+0.09)*side,h+0.904,0),Vector3(0.29,0.33,0.41),slate)


## A crescent inlaid in the beam, tipped out under the last course of tiles.
func _moon(at: Vector3) -> void:
	const WIDTH := [2,2,2,2,3,5,4]
	const START := [2,1,0,0,0,1,2]
	var saved := s.frame
	s.frame *= Transform3D(Basis(Vector3.RIGHT,-0.33),at)
	s.box(root,Vector3.ZERO,Vector3(0.94,0.69,0.19),INK)
	for i: int in 7:
		var x := (float(START[i])+0.5*float(WIDTH[i])-3.5)*0.081
		s.box(root,Vector3(x,(3-i)*0.081,0.1),Vector3(float(WIDTH[i])*0.081,0.081,0.046),"ffce75:glow")
	s.box(root,Vector3(0.145,0.105,0.115),Vector3(0.08,0.08,0.055),BRONZE)
	s.frame = saved
