extends RefCounted

const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")


## A pine reaching down through the rock, with little shelves of fungus
## where the root enters the damp seam. Anchored above the walkable floor.
static func rootlets(s: Shapes, root: Node3D, w: float, d: float, data: Dictionary) -> void:
	var h := float(data.get("height", 2.5))
	var rng := Shapes.spot_rng(root.position, 801)
	var colors: Array = data["colors"]
	var bark: Array = data["rootlets"]
	for i: int in 15:
		var x := w*((i+0.5)/15-0.5)
		var length := rng.randf_range(0.41,0.87)*d
		var base := Vector3(x,h+rng.randf_range(-0.19,0.09),length*0.5-d*0.47)
		s.box(root, base, Vector3(w/15+0.016,rng.randf_range(0.18,0.49),length), colors[i%colors.size()])
		if i%2==1:
			var tip := base+Vector3(0,0.19,length*0.47)
			var count := rng.randi_range(8,19)
			for j: int in count:
				var r := 0.045+0.12*(1.0-float(j)/count)
				var dx := sin(j*0.68+i)*r*0.77
				tip += Vector3(dx,-0.106,0.016)
				s.box(root, tip, Vector3(r,0.12,r),bark[(i+floori(j*0.24))%bark.size()])
				if j==4 or j==10:
					for k: int in 5:
						s.box(root,tip+Vector3((k+1)*r*0.49,-0.079*k,0.013*k),Vector3(r*0.81,0.093,0.051),bark[1])
			if i%3==0:
				for k: int in 4:
					var cap := base+Vector3(k*0.09-0.12,-k*0.058,length*0.52)
					s.box(root,cap,Vector3(0.235,0.05,0.22),"d1aa79")
					s.box(root,cap+Vector3.UP*0.029,Vector3(0.205,0.043,0.186),"9d522e")
