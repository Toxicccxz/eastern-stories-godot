extends RefCounted

## Things under strain. Only the free ends take the wind. A bend in the
## hawser remains fixed at the lip so the line never saws through rock.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const IRON := "45414a"
const RUST := "99502d"
const FLAX: Array[String] = ["b58755", "e0b87a", "875834"]


static func anchor(s: Shapes, root: Node3D, air: VoxelAmbience, look: Dictionary) -> Array[Node3D]:
	var h := float(look["height"])
	var lead := float(look["cut_rope"])
	var iron := String(look["wood"])
	s.box(root, Vector3.UP * 0.076, Vector3(0.83,0.16,0.82), "423f42")
	s.box(root, Vector3.UP * h * 0.5, Vector3(0.36,h,0.36), iron)
	for y: float in [0.22,h-0.08]:
		s.box(root, Vector3.UP * y, Vector3(0.5,0.16,0.5), IRON)
		for i: int in 4:
			var side := Vector3.RIGHT.rotated(Vector3.UP, i*PI/2)
			s.box(root, Vector3.UP*y + side*0.247, Vector3.ONE*0.087, RUST)
	s.box(root, Vector3.UP*h, Vector3(0.42,0.045,0.42), "8a7771:gloss")
	# Square eye with a polished top where the old iron has been worn bare.
	for sign_x: float in [-1.0,1.0]:
		s.box(root, Vector3(sign_x*0.185,h+0.13,0), Vector3(0.09,0.29,0.115), iron)
	s.box(root, Vector3(0,h+0.3,0), Vector3(0.41,0.098,0.115), "797171:gloss")
	for i: int in 4:
		var y := h-0.31-i*0.11
		s.box(root, Vector3.UP*y, Vector3(0.532,0.095,0.532), FLAX[i%3])
		for j: int in 5:
			var x := (j-2)*0.106
			s.tilted_box(root,Vector3(x,y,0.27),Vector3(0.052,0.091,0.026),FLAX[(i+j)%3],Vector3(0,0,0.34))
			s.tilted_box(root,Vector3(0.27,y,x),Vector3(0.026,0.091,0.052),FLAX[(i+j+1)%3],Vector3(-0.34,0,0))
	s.tilted_box(root,Vector3(-0.083,h-0.46,0.3),Vector3(0.138,0.54,0.13),"996b44",Vector3(0,0,-0.39))
	s.tilted_box(root,Vector3(0.05,h-0.42,0.34),Vector3(0.15,0.23,0.16),"dda969",Vector3(0,0,0.72))
	var knot := Node3D.new()
	knot.position.y = h-0.32
	root.add_child(knot)
	var bend := Vector3(0.58,0.15,-lead)
	var edge := Vector3(0.39,0.21,-lead*0.7)
	_lay(s,root,knot.position+Vector3(0.24,0,-0.14),edge,10)
	_lay(s,root,edge,bend,5)
	var tip := Node3D.new()
	tip.position = bend
	root.add_child(tip)
	var elbow := Vector3(0.46,-0.22,-0.36)
	var cut := Vector3(0.78,-0.99,-0.48)
	_lay(s,tip,Vector3.ZERO,elbow,6)
	_lay(s,tip,elbow,cut,8)
	# Three pale, unravelled strands. The white core is visible from above.
	for strand: int in 3:
		var off := Vector3(strand-1,1-strand%2,strand-1)*0.064
		for i: int in 4+strand:
			s.box(tip,cut+off*(1.0+i*0.23)+Vector3(0.021,-0.068,-0.013)*i,
				Vector3.ONE*(0.081-i*0.006),"fff2ca" if i>1 else "efce8a")
	if air != null:
		air.sway(tip,1.25,0.117)
	var end := Node3D.new()
	end.position = cut
	tip.add_child(end)
	return [root, knot, tip, end]


static func _lay(s: Shapes, parent: Node3D, a: Vector3, b: Vector3, steps: int) -> void:
	for i: int in steps:
		var p := a.lerp(b,float(i)/steps)
		s.box(parent,p,Vector3.ONE*0.144,FLAX[i%3])
		s.box(parent,p+Vector3(0.042,0.069,0.035),Vector3(0.105,0.055,0.074),FLAX[(i+1)%3])


## A torn standard with a broken vermilion seal and uneven silk tails.
static func standard(s: Shapes, root: Node3D, air: VoxelAmbience, look: Dictionary) -> void:
	var h := float(look["height"])
	var cloth := String(look["cloth"])
	var trim := String(look["trim"])
	s.box(root,Vector3.UP*0.13,Vector3(0.49,0.31,0.47),"544e47")
	s.box(root,Vector3.UP*h*0.5,Vector3(0.11,h,0.11),"3d2420")
	for y: float in [0.36,h-1.67,h-0.28,h]:
		s.box(root,Vector3.UP*y,Vector3(0.18,0.09,0.18),"97623b")
	s.box(root,Vector3.UP*(h+0.12),Vector3(0.089,0.23,0.089),"d89b57")
	for row: int in 11:
		var strip := Node3D.new()
		root.add_child(strip)
		strip.position = Vector3(0.055,h-0.36-row*0.119,0.0)
		var count: int = [17,15,14,12,16,13,11,13,10,15,12][row]
		s.box(strip,Vector3(0.055*count,0,0),Vector3(0.11*count,0.12,0.046),cloth)
		for j: int in count:
			var r := absi(row-5)+absi(j-5)
			if row in [0,10] or r==3 or r<2 or (j==1 and row%3>0):
				s.box(strip,Vector3(0.11*j+0.055,0,0),Vector3(0.108,0.118,0.054),trim if r!=3 else "dc954f")
		if air != null:
			air.flutter(strip,row*0.16)
