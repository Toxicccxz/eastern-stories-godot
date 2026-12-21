extends RefCounted

const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")


## Chalk scores in groups of five or a charcoal sketch of workers on the bank.
static func marks(s: Shapes, root: Node3D, w: float, h: float, cut: String, subject: String) -> void:
	var rng := Shapes.spot_rng(root.position, 49)
	if subject == "tally":
		for row: int in 3:
			for col: int in (12 if row==2 else 23):
				var at := Vector3(w*((col+0.5)/23-0.5), h-0.405*row+rng.randf_range(-0.04,0.04), 0.023)
				s.tilted_box(root, at, Vector3(0.039,rng.randf_range(0.19,0.34),0.021), cut, Vector3(0,0,rng.randf_range(-0.18,0.24)))
				if col%4==3:
					s.tilted_box(root, at+Vector3(-w*0.066,0.03,0.013), Vector3(w*0.167,0.029,0.016), cut, Vector3(0,0,0.18))
		return
	for i: int in 46:
		var p := Vector3(w*((i+0.5)/46-0.5), h+0.16*sin(i*0.224), 0.02)
		s.box(root, p, Vector3(w/45,0.072,0.023), cut)
		if i%7<5:
			s.box(root, p+Vector3.DOWN*0.14, Vector3(w/45,0.041,0.023), "30282a")
		if i%8==4:
			var head := p+Vector3(0,0.67+rng.randf_range(-0.04,0.04),0)
			s.box(root,head,Vector3(0.123,0.13,0.027),cut)
			s.tilted_box(root,head+Vector3(-0.074,-0.16,0),Vector3(0.056,0.28,0.025),cut,Vector3(0,0,-0.42))
			for side: int in [-1,1]:
				s.tilted_box(root,head+Vector3(-0.12+side*0.06,-0.372,0),Vector3(0.052,0.24,0.025),cut,Vector3(0,0,side*0.48))
			s.box(root,head+Vector3(0.092,-0.124,0),Vector3(0.263,0.05,0.022),cut)
			s.tilted_box(root,head+Vector3(0.213,-0.197,0),Vector3(0.044,0.56,0.021),cut,Vector3(0,0,0.27))
			s.box(root,head+Vector3(0.307,-0.449,0),Vector3(0.111,0.09,0.024),cut)
