extends RefCounted

## A single wind-worn stone. Its section is swept about a circular opening.
## The lower ends turn back into the wall's existing piers. The two beads
## have a narrow green channel between them on the polished outer face.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
## Distance from the opening, distance along the passage.
const PROFILE: Array[Vector2] = [
	Vector2(0,-0.69),Vector2(0,0.69),Vector2(0.04,0.82),Vector2(0.13,0.9),
	Vector2(0.2,0.91),Vector2(0.23,0.86),Vector2(0.28,0.86),Vector2(0.31,0.9),
	Vector2(0.44,0.88),Vector2(0.53,0.78),Vector2(0.55,0.66),
	Vector2(0.55,-0.66),Vector2(0.50,-0.80),Vector2(0.14,-0.84),Vector2(0,-0.69)]


static func build(s: Shapes, root: Node3D, half: float, height: float, data: Dictionary) -> void:
	var colors: Array = data.get("colors",["ece2c9","acbea8","86a49f"])
	var stone := s.color(String(colors[0]))
	var patina := s.color(String(colors[1]))
	var trim := s.color(String(colors[2]))
	var radius := half*1.11
	var spring := height-radius-0.55
	var corner := acos(half/radius)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centre := Vector3.UP*spring
	for i: int in 36:
		var a: float = -corner+(PI+2*corner)*i/36
		var b: float = -corner+(PI+2*corner)*(i+1)/36
		var start := Vector3(cos(a),sin(a),0)
		var end := Vector3(cos(b),sin(b),0)
		var stain: float = 0.06+0.46*pow(absf(cos(a)),8)+0.09*sin(i*1.82)
		for j: int in PROFILE.size()-1:
			var u: Vector2 = PROFILE[j]
			var v: Vector2 = PROFILE[j+1]
			var p := centre+start*(radius+u.x)+Vector3.BACK*u.y
			var q := centre+end*(radius+u.x)+Vector3.BACK*u.y
			var r := centre+end*(radius+v.x)+Vector3.BACK*v.y
			var t := centre+start*(radius+v.x)+Vector3.BACK*v.y
			var color := stone.lerp(patina,maxf(0.0,stain))
			if j in [4,5,6]:
				color = trim.darkened(0.22 if j==4 else 0.0)
			elif j in [1,2,7,9]:
				color = color.lightened(0.22)
			elif j==0:
				color = color.darkened(0.12)
			surface.set_color(color.srgb_to_linear())
			surface.set_normal((t-p).cross(q-p).normalized())
			for point: Vector3 in [p,q,r,p,r,t]:
				surface.add_vertex(point)
	var arch := MeshInstance3D.new()
	surface.index()
	arch.mesh = surface.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	arch.material_override = mat
	root.add_child(arch)
	var band: String = String(data.get("frieze","819b7d"))
	for side: float in [-1.0,1.0]:
		var foot := Vector3(side*(half+0.38),0,0)
		s.shard(root,foot+Vector3.UP*0.41,Vector3(0.78,0.87,1.84),String(colors[0]),2)
		s.box(root,foot+Vector3.UP*0.23,Vector3(0.77,0.11,1.89),band)
		var boss := foot+Vector3(0,spring,0.93)
		s.tilted_box(root,boss,Vector3(0.35,0.35,0.11),band,Vector3(0,0,PI/4))
		s.box(root,boss+Vector3.BACK*0.08,Vector3(0.16,0.16,0.06),"cead67")
		for i: int in 5:
			var leaf := foot+Vector3(side*(0.23+i*0.14),0.55-0.092*i,0.84)
			s.shard(root,leaf,Vector3(0.25,0.17,0.21),band,i)
		# Lapped, bevelled coping stones where the arch meets the wall.
		for i: int in 7:
			var seed: int = Shapes.place_seed(i,3,int(side))
			var crown := Vector3(side*half*(1.35+i*0.24),spring+radius*0.425,0)
			var up: float = 0.44*exp(-i*0.88)
			var tint := stone.lerp(patina,(seed%9)*0.057)
			s.shard(root,crown,Vector3(half*0.262,0.23+up*2,1.73),tint.to_html(false),seed)
			s.box(root,crown+Vector3(0,-0.12,0.82),Vector3(half*0.235,0.083,0.09),band)
			if seed%4!=0:
				continue
			for j: int in 5:
				var at := crown+Vector3(0.09*sin(j*2.1),0.138+up,0.37+j*0.1)
				s.shard(root,at,Vector3(0.26,0.045,0.19),band,seed+j)
	# A slim casting over the crown, worn golden on its outside rim.
	for offset: float in [-0.38,0.0,0.38]:
		var key := centre+Vector3(sin(offset),cos(offset),0)*(radius+0.55)
		s.tilted_box(root,key,Vector3(0.16,0.069,1.42),String(colors[2]),Vector3(0,0,-offset))
		s.tilted_box(root,key+Vector3.UP*0.03,Vector3(0.054,0.034,1.44),"c9a16c",Vector3(0,0,-offset))
