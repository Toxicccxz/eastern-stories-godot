extends RefCounted

## Wisteria grows up individual posts. On the open trellis the two leaders follow the
## timber rails, spreading out to the sun beyond the rafters and leaving light down the path.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const BARK = ["46302a", "624336", "906446"]
const FOLIAGE = ["305040", "457052", "739454", "a3b75d"]

var _s: Shapes
var _root: Node3D
var _vary: RandomNumberGenerator
var _leaves: Array
var _flowers: Array


## Follows the actual post, even when the layout moves it or the bays vary in width.
static func twine(s: Shapes, root: Node3D, height: float) -> void:
	var vary := Shapes.spot_rng(root.position,47)
	var turns := maxi(4,ceili(height/0.112))
	var dy := height / turns
	var start := vary.randf()*TAU
	for i: int in turns:
		var a := start + i*0.43
		var at := Vector3(cos(a)*0.19,(i+0.5)*dy,sin(a)*0.19)
		var thick := 0.158 - 0.052*i/turns
		s.box(root,at,Vector3(thick,dy+0.008,thick),BARK[0 if i%6==0 else 1])
		# The paler, tighter runner crosses the dark stem.
		var b := start - i*0.28
		var runner := Vector3(cos(b)*0.219,at.y,sin(b)*0.219)
		s.box(root,runner,Vector3(0.081,dy+0.012,0.081),BARK[2])
		if i > 3 and i%8 == 0:
			for side: float in [-1.0,1.0]:
				var leaf := runner + Vector3(side*0.09,side*0.033,0)
				s.tilted_box(root,leaf,Vector3(0.16,0.045,0.11),FOLIAGE[1 if side < 0 else 2],Vector3(0,b,0.25*side))


func trellis(s: Shapes, root: Node3D, w: float, d: float, data: Dictionary, ambience: VoxelAmbience) -> void:
	_s = s
	_root = root
	_vary = Shapes.spot_rng(root.position,23)
	_leaves = data.get("leaves",FOLIAGE)
	_flowers = data.get("bloom",["62458e","8d64bb","bb8dda","e2bded","f8e1ed"])
	var wood: Array = data.get("wood",["5e392c","865438","b47c50"])
	var h := float(data.get("height",2.7))
	var rail := w*0.5-0.25
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*rail,h+0.08,0),Vector3(0.19,0.16,d+0.48),wood[0])
		s.box(root,Vector3(side*rail,h+0.105,0),Vector3(0.2,0.047,d+0.47),wood[mini(1,wood.size()-1)])
		s.box(root,Vector3(side*rail*0.61,h+0.305,0),Vector3(0.083,0.07,d+0.25),wood[0])
	var rafters := maxi(2,roundi(d/1.09))
	for i: int in rafters+1:
		var z := d*(float(i)/rafters-0.5)
		var reach := w*0.5 + _vary.randf_range(0.25,0.42)
		s.box(root,Vector3(0,h+0.215,z),Vector3(2*reach,0.11,0.135),wood[(i%2+1)%wood.size()])
		for side: float in [-1.0,1.0]:
			s.box(root,Vector3(side*(reach-0.06),h+0.215,z),Vector3(0.044,0.125,0.145),wood[0])
			s.box(root,Vector3(side*rail,h+0.214,z),Vector3(0.24,0.177,0.04),"b49159")

	for side: float in [-1.0,1.0]:
		var length := maxi(2,ceili(d/0.18))
		var step := d/length
		var phase := _vary.randf()*TAU
		for i: int in length:
			var z := (i+0.5)*step-d*0.5
			var bend := phase + i*0.48
			var x := side*(rail+0.145*cos(bend))
			s.box(root,Vector3(x,h+0.22+0.126*sin(bend),z),Vector3(0.137,0.15,step+0.014),BARK[0])
			s.box(root,Vector3(x+0.047,h+0.22+0.082*cos(bend),z),Vector3(0.099,0.12,step+0.009),BARK[2])
		var p := -d*0.5+_vary.randf_range(0.13,0.59)
		while p < d*0.5:
			var wide := _vary.randf() < 0.55
			var twig := Vector3(rail*side,h+0.31,p)
			_spray(twig,side,wide)
			if not _flowers.is_empty():
				_panicle(twig,side,wide,ambience)
			p += _vary.randf_range(0.92,1.58) if wide else _vary.randf_range(0.52,1.02)


## Compound leaves on a bent runner. Break up the pairs to let light through.
func _spray(start: Vector3, side: float, wide: bool) -> void:
	var count := _vary.randi_range(4,7) if wide else 3
	var angle := _vary.randf_range(-0.72,0.72)
	var pitch := _vary.randf_range(0.147,0.19)
	var gap := _vary.randi_range(0,2)
	for i: int in range(-2,count):
		var at := start + Vector3(-side*i*pitch,0.063*sin(i*0.86),angle*i*0.14)
		_s.box(_root,at,Vector3(0.214,0.074,0.121),BARK[1])
		for sign_z: float in [-1.0,1.0]:
			if (i+gap)%3 == 0 and sign_z == (-1.0 if i%2 == 0 else 1.0):
				continue
			var size := _vary.randf_range(0.74,1.18)
			var shift := _vary.randf_range(0.099,0.163)*size
			var base := at + Vector3(side*sign_z*0.044,_vary.randf_range(0.025,0.08),sign_z*shift)
			var tone := _vary.randi_range(0,1)
			_s.box(_root,base,Vector3(0.259,0.122,0.301)*size,_leaves[tone%_leaves.size()])
			var tip := base + Vector3(-side*0.048,0.085,sign_z*0.082)*size
			var bright := (2 if i>=count-2 or i<=0 else 1) + tone
			var turn := Vector3(-sign_z*0.18,angle*0.46,_vary.randf_range(-0.45,0.45))
			_s.tilted_box(_root,tip,Vector3(0.187,0.081,0.232)*size,_leaves[bright%_leaves.size()],turn)


## The long clusters spill over the outer lip. Short flowering shoots rest on top
## of the trellis where the sun reaches them from either side of the walk.
func _panicle(at: Vector3, side: float, wide: bool, ambience: VoxelAmbience) -> void:
	var hang := Node3D.new()
	_root.add_child(hang)
	var reach := _vary.randf_range(0.46,0.58) if wide else _vary.randf_range(0.2,0.36)
	hang.position = at + Vector3(side*reach,0,0)
	_s.box(_root,at+Vector3(side*reach*0.5,0,0),Vector3(reach+0.02,0.073,0.091),BARK[0])
	if wide:
		var angle := _vary.randf_range(-0.79,0.79)
		for bud: int in 6:
			var offset := Vector3(-side*(0.086+bud*0.115),0.062+sin(bud*0.56)*0.176,angle*bud*0.139)
			var color := mini(1+bud%3,_flowers.size()-1)
			_s.box(_root,hang.position+offset,Vector3(0.193,0.153,0.223),_flowers[color])
			var lip := offset+Vector3(0,0.091,0.066 if bud%2 else -0.066)
			_s.box(_root,hang.position+lip,Vector3(0.119,0.069,0.134),_flowers[mini(color+1,_flowers.size()-1)])
	if ambience != null:
		ambience.sway(hang,_vary.randf()*TAU,_vary.randf_range(0.052,0.099))
	var size := _vary.randi_range(9,13) if wide else _vary.randi_range(6,9)
	var chains := 3 if wide else 2
	for chain: int in chains:
		var n := size if chain == 0 else size - _vary.randi_range(2,5)
		var start := Vector3.ZERO
		if chain > 0:
			start = Vector3(side*(0.13 if chain == 1 else -0.16),0.024,(1.0 if chain == 1 else -1.0)*0.226)
		var angle := _vary.randf()*TAU
		var dz := _vary.randf_range(-0.013,0.013)
		for i: int in n:
			var t := float(i)/n
			var at_tip := start + Vector3(0.026*cos(angle+i),-0.066-i*0.109,dz*i)
			var width := lerpf(0.258,0.077,t)
			var tone := clampi(roundi(t*(_flowers.size()-1)),0,_flowers.size()-1)
			_s.box(hang,at_tip,Vector3(width,0.122,width),_flowers[tone])
			if i+1 < n:
				var a := angle + i*2.32
				var wing := at_tip + Vector3(cos(a)*width*0.52,0.027,sin(a)*width*0.52)
				_s.box(hang,wing,Vector3(width*0.72,0.081,width*0.72),_flowers[mini(tone+1,_flowers.size()-1)])
