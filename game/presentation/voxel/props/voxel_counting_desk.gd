extends RefCounted

## A working desk. All the goods are relative to its top, including the
## freestanding notice, so the whole assembly follows the painted counter.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const BRASS := "c58d40:gloss"
const DARK := "321e19"
const PAPER := "e3cda0"
const SEAL := "b43e24"
var s: Shapes
var root: Node3D


func _init(shapes: Shapes, parent: Node3D) -> void:
	s = shapes
	root = parent


func draw(w: float, d: float, wood: String, cloth: String, goods: String) -> void:
	var top := 1.38 if goods == "silver" else 1.09
	var edge := d * 0.5
	var bays := maxi(2, roundi(w / 1.09))
	s.box(root, Vector3(0,top*0.5,0), Vector3(w-0.14,top-0.13,d-0.14), DARK)
	s.box(root, Vector3(0,0.09,0), Vector3(w,0.18,d), wood)
	s.box(root, Vector3(0,top-0.08,0), Vector3(w+0.09,0.16,d+0.08), wood)
	for i: int in 3:
		s.box(root, Vector3(0,top-0.01,(i-1)*d/3), Vector3(w,0.058,d/3-0.009),
			"74402a" if goods == "coins" else ["956943","895e40","966443"][i])
	for i: int in bays:
		var p := Vector3((i+0.5)*w/bays-w/2,top/2,edge-0.06)
		s.box(root,p,Vector3(w/bays-0.04,top-0.39,0.08),wood)
		if goods == "herbs":
			s.box(root,p,Vector3(0.2,0.354,0.106),"d4b271")
			for j: int in 3:
				s.box(root,p+Vector3(0,0.094-j*0.088,0.057),Vector3(0.077,0.042,0.016),DARK)
		elif goods == "mail":
			s.box(root,p,Vector3(0.29,0.12,0.1),PAPER)
			s.box(root,p+Vector3(0,0,0.04),Vector3(0.05,0.07,0.04),SEAL)
		else:
			s.box(root,p,Vector3(w/bays-0.16,top-0.51,0.1),cloth)
			s.box(root,p+Vector3(0,0,0.046),Vector3(0.23,0.23,0.038),BRASS)
			s.box(root,p+Vector3(0,0,0.068),Vector3(0.09,0.09,0.022),DARK)
	for side: float in [-1,1]:
		for face: float in [-1,1]:
			s.box(root,Vector3(side*(w/2-0.058),top/2,face*(edge-0.052)),Vector3(0.122,top-0.1,0.121),wood)
			s.box(root,Vector3(side*(w/2-0.058),top-0.175,face*(edge-0.052)),Vector3(0.14,0.097,0.14),BRASS)
	var surface := Vector3.UP*(top+0.019)
	if goods == "herbs":
		_medicines(surface,w,cloth)
	elif goods == "mail":
		_pigeonholes(surface+Vector3(-w/2+0.67,0,-edge+0.24),wood)
		_letter(surface+Vector3(-0.24,0,0.25))
		_letter(surface+Vector3(0.28,0,0.31))
		_ledger(surface+Vector3(0.97,0,0),cloth)
	else:
		_notice(surface+Vector3(-w/2+0.42,0,0.23))
		# On narrow cash desks only the letters fit beside the abacus.
		if goods != "coins" or w >= 4.8:
			_ledger(surface+Vector3(-0.19*w,0,-0.1),cloth)
		if goods == "coins":
			# Keep the frame clear of the tray on a short counter.
			_abacus(surface+Vector3(minf(0.18*w,w/2-2.18),0,0))
			_tray(surface+Vector3(w/2-0.86,0,0.03))
			for i: int in 3:
				_letter(surface+Vector3(-w/2+0.91,i*0.06,-0.33))
		else:
			# A folded silk and a jade clasp awaiting valuation.
			var p := surface+Vector3(w/2-0.62,0,-0.11)
			for i: int in 3:
				s.box(root,p+Vector3(0.03*i,0.065+i*0.13,0),Vector3(0.81-i*0.06,0.128,0.66),["995037","bb8548",cloth][i])
			s.box(root,p+Vector3(0.05,0.415,0),Vector3(0.29,0.058,0.22),"8cc4a6:gloss")
			s.box(root,p+Vector3(0.05,0.444,0),Vector3(0.096,0.034,0.136),BRASS)
			_tray(surface+Vector3(0.22,0,0.19))


func _medicines(at: Vector3, w: float, cloth: String) -> void:
	_ledger(at+Vector3(w*0.36,0,0),cloth)
	for i: int in 3:
		var p := at+Vector3((i-1)*1.24,0,0)
		s.box(root,p+Vector3.UP*0.022,Vector3(0.99,0.044,0.69),PAPER)
		var herb: String = ["688349", "ae4f21", "9e712f"][i]
		for j: int in 12:
			var x := 0.23*cos(j*2.4)
			var z := 0.14*sin(j*1.2)
			var height := 0.066 + 0.01*(j%5)
			s.tilted_box(root,p+Vector3(x,0.043+height/2,z),Vector3(0.195,height,0.086),herb,Vector3(0,j*0.82,0))
	for j: int in 3:
		var jar := at+Vector3(-w*0.42+0.58*j,0,0)
		s.box(root,jar+Vector3.UP*0.25,Vector3(0.49,0.5,0.49),cloth)
		s.box(root,jar+Vector3.UP*0.55,Vector3(0.37,0.1,0.37),DARK)
		s.box(root,jar+Vector3(0,0.26,0.247),Vector3(0.17,0.23,0.02),PAPER)
		s.box(root,jar+Vector3(0,0.26,0.258),Vector3(0.05,0.12,0.01),SEAL)


func _notice(at: Vector3) -> void:
	s.box(root,at+Vector3(0,0.063,0),Vector3(0.58,0.126,0.33),DARK)
	s.box(root,at+Vector3(0,0.46,0),Vector3(0.47,0.77,0.078),"6c361e")
	s.box(root,at+Vector3(0,0.47,0.044),Vector3(0.39,0.65,0.022),PAPER)
	for i: int in 4:
		s.box(root,at+Vector3(0.114-i*0.076,0.51,0.059),Vector3(0.034,0.42-0.035*i,0.012),DARK)
	s.box(root,at+Vector3(-0.09,0.255,0.06),Vector3(0.091,0.087,0.014),SEAL)


func _tray(at: Vector3) -> void:
	s.box(root,at+Vector3(0,0.038,0),Vector3(1.12,0.076,0.67),DARK)
	s.box(root,at+Vector3(0,0.076,0),Vector3(1.02,0.024,0.57),"952e20")
	for i: int in 6:
		var p := at+Vector3((i%3-1)*0.334,0.145,-0.124 if i<3 else 0.124)
		s.box(root,p,Vector3(0.25,0.12,0.168),"a5b5bc:gloss")
		for side: float in [-1,1]:
			s.box(root,p+Vector3(side*0.11,0.063,0),Vector3(0.077,0.089,0.179),"e9e8cd:gloss")


func _ledger(at: Vector3, cover: String) -> void:
	for i: int in 2:
		var p := at+Vector3(0.044*i,i*0.119,0)
		s.box(root,p+Vector3(0,0.058,0),Vector3(0.54,0.114,0.77),PAPER)
		s.box(root,p+Vector3(0,0.112,0),Vector3(0.55,0.014,0.78),cover)
		s.box(root,p+Vector3(0.128,0.121,-0.12),Vector3(0.111,0.009,0.36),PAPER)
		for j: int in 4:
			s.box(root,p+Vector3(-0.223,0.119,-0.3+j*0.2),Vector3(0.094,0.02,0.026),"ccad7c")


func _abacus(at: Vector3) -> void:
	s.box(root,at+Vector3(0,0.087,0),Vector3(1.37,0.174,0.88),DARK)
	s.box(root,at+Vector3(0,0.172,0),Vector3(1.24,0.031,0.72),"ab774e")
	s.box(root,at+Vector3(0,0.211,-0.084),Vector3(1.32,0.086,0.045),DARK)
	for i: int in 11:
		var x := (i-5)*0.11
		s.box(root,at+Vector3(x,0.206,0),Vector3(0.025,0.026,0.72),BRASS)
		for bead: int in 7:
			var z := -0.319+bead*0.072 if bead<2 else -0.18+bead*0.072
			if bead >= i%5+2:
				z += 0.073
			s.box(root,at+Vector3(x,0.215,z),Vector3(0.091,0.07,0.06),"803822" if i%3 == 0 else "451f15")


func _letter(at: Vector3) -> void:
	s.box(root,at+Vector3(0,0.029,0),Vector3(0.42,0.058,0.566),PAPER)
	s.box(root,at+Vector3(0,0.058,0),Vector3(0.047,0.012,0.56),"957557")
	s.box(root,at+Vector3(0,0.071,0),Vector3(0.119,0.024,0.123),SEAL)


func _pigeonholes(at: Vector3, wood: String) -> void:
	s.box(root,at+Vector3(0,0.373,-0.196),Vector3(1.19,0.748,0.081),DARK)
	for i: int in 4:
		s.box(root,at+Vector3((i-1.5)*0.386,0.369,0),Vector3(0.052,0.738,0.42),wood)
	for row: int in 3:
		s.box(root,at+Vector3(0,0.025+row*0.35,0),Vector3(1.21,0.05,0.448),wood)
		if row<2:
			for col: int in 3:
				if col==row:
					continue
				var p := at+Vector3((col-1)*0.386,0.11+row*0.35,0.077)
				s.box(root,p,Vector3(0.28,0.12,0.39),PAPER)
				s.box(root,p,Vector3(0.042,0.137,0.402),SEAL)


## A plank lid with two bent straps. The clasp reaches across the seam
## between the lid and carcass. The lock sits forward of both.
func strongbox(w: float, d: float, bindings: Dictionary) -> void:
	var wood := String(bindings["wood"])
	var lid := String(bindings["lid"])
	var metal := String(bindings["metal"])
	var latch := String(bindings["lock"])
	s.box(root,Vector3(0,0.416,0),Vector3(w,0.786,d),wood)
	s.box(root,Vector3(0,0.074,0),Vector3(w+0.022,0.148,d+0.022),metal)
	s.box(root,Vector3(0,0.877,0),Vector3(w+0.034,0.149,d+0.034),DARK)
	for row: int in 4:
		s.box(root,Vector3(0,0.917,(row-1.5)*d/4),Vector3(w+0.073,0.16,d/4-0.012),lid)
	for side: float in [-1,1]:
		var x := side*w*0.337
		s.box(root,Vector3(x,1.007,0),Vector3(0.144,0.035,d+0.089),metal)
		for face: float in [-1,1]:
			var z := face*(d/2+0.016)
			s.box(root,Vector3(x,0.545,z),Vector3(0.144,0.95,0.057),metal)
			s.box(root,Vector3(x,1.032,z*0.77),Vector3(0.067,0.022,0.067),latch)
			for y: float in [0.19,0.69,0.946]:
				s.box(root,Vector3(x,y,z+face*0.038),Vector3(0.061,0.061,0.032),latch)
		var grip := Vector3(side*(w/2+0.037),0.56,0)
		s.box(root,grip,Vector3(0.066,0.077,0.394),metal)
		for end: float in [-1,1]:
			s.box(root,grip+Vector3(0,-0.07,end*0.16),Vector3(0.061,0.162,0.051),latch)
		s.box(root,grip+Vector3(0,-0.146,0),Vector3(0.07,0.069,0.37),latch)
	var centre := Vector3(0,0.617,d/2+0.045)
	s.box(root,centre,Vector3(0.296,0.35,0.091),metal)
	s.box(root,centre+Vector3(0,0.14,0.05),Vector3(0.115,0.364,0.066),latch)
	s.box(root,centre+Vector3(0,-0.025,0.088),Vector3(0.386,0.154,0.145),latch)
	s.box(root,centre+Vector3(0,-0.033,0.164),Vector3(0.029,0.081,0.017),DARK)
