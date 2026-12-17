extends RefCounted

## Stagger a few layers of flesh over pale gills. The youngest caps are
## still closed, with only a short stem and one small square of pigment.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")


func draw(s: Shapes, root: Node3D, colors: Array, count: int, w: float, d: float) -> void:
	var rng := Shapes.spot_rng(root.position)
	var phase := rng.randf()*TAU
	var shade := String(colors[0])
	var cap := String(colors[mini(1,colors.size()-1)])
	var lip := String(colors[-1])
	var stem := s.color(lip).lerp(Color("ac9079"),0.64).darkened(0.18).to_html(false)
	var scale := clampf(sqrt(w*d),0.61,1.13)
	for i: int in count:
		var angle := phase+i*2.4+rng.randf_range(-0.24,0.24)
		var outward := Vector3(cos(angle),0,sin(angle))
		var distance := 0.04 if i == 0 else 0.35*sqrt((i+1.0)/count)
		var foot := outward*Vector3(w,0,d)*distance
		var age := 1.0 if i == 0 else rng.randf_range(0.34,0.88)
		var height := scale*(0.09+0.21*age)*rng.randf_range(0.86,1.08)
		var width := scale*(0.09+0.23*age)
		var step := outward*width*0.1
		var stalk := width*0.22
		s.box(root,foot+Vector3.UP*height*0.26,Vector3(stalk,height*0.52,stalk),stem)
		s.box(root,foot+step+Vector3.UP*height*0.76,Vector3(stalk,height*0.48,stalk),stem)
		var centre := foot+step*2.0+Vector3.UP*height
		s.box(root,centre,Vector3(width*0.73,0.033,width*0.65),lip)
		# A chipped brim with two opposed steps, no continuous luminous edge.
		var brim := centre+Vector3.UP*0.046
		s.box(root,brim,Vector3(width,0.06,width*0.62),shade)
		for side: float in [-1.0,1.0]:
			s.box(root,brim+Vector3(0,0,side*width*0.40),Vector3(width*0.58,0.06,width*0.18),shade)
		var crown := centre+step+Vector3.UP*0.11
		s.box(root,crown,Vector3(width*0.64,0.068,width*0.64),cap)
		if age > 0.63:
			s.box(root,crown+Vector3(width*0.1,0.042,0),Vector3(width*0.17,0.016,width*0.14),lip)
