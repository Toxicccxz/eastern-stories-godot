extends RefCounted

## From an eave, on a street cord or from a beam: a few batches for a whole
## string, keeping the same local reveal over a walker as the roof itself.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")


## Each length has its own swing. One pulse runs from the south of a hall to
## the north. Outdoors the chimes also lean with the wind that moves the clouds.
class Strand extends MultiMeshInstance3D:
	var air: VoxelAmbience
	var rests: Array[Transform3D] = []
	var phases := PackedVector3Array()
	var centre: Vector3
	var reach: float
	var to_local_wind: Basis
	var last: float = -1.0

	func _process(_delta: float) -> void:
		if not is_instance_valid(air) or air.clock == last or not is_visible_in_tree():
			return
		last = air.clock
		if not air._seen(centre,reach):
			return
		var breath: float = last*1.02 + sin(last*0.42)*0.39
		var push: Vector3 = to_local_wind*Vector3(-air.wind_heading.y,0,air.wind_heading.x)*air.wind_blow*0.27
		for i: int in rests.size():
			var phase: Vector3 = phases[i]
			var gust: float = smoothstep(-0.05,0.98,sin(breath+phase.z))
			var t: float = last*phase.x+phase.y
			var swing: float = 0.055+gust*0.29+0.14*air.wind_blow
			var tilt := Vector3(sin(t)*swing+gust*0.12,0.0,cos(t*0.79)*swing*0.72)
			var pose: Transform3D = rests[i]
			pose.basis = Basis.from_euler(tilt+push)*pose.basis
			multimesh.set_instance_transform(i,pose)


## A turned metal surface, drawn in narrow courses from the mouth up.
## Each panel has one normal. Its raised ribs catch more light than its body.
class Turning:
	var skin := SurfaceTool.new()

	func _init() -> void:
		skin.begin(Mesh.PRIMITIVE_TRIANGLES)

	func course(at: Vector3, radius: float, top: float, height: float, tint: Color, sides: int = 8, depth: float = 1.0) -> void:
		var before := Vector3(0,0,depth)
		for i: int in sides:
			var a: float = (i+1)*TAU/sides
			var after := Vector3(sin(a),0,cos(a)*depth)
			var bottom: Vector3 = at+before*radius
			var above: Vector3 = at+Vector3.UP*height
			var left: Vector3 = above+before*top
			var right: Vector3 = above+after*top
			skin.set_color(tint.darkened(0.05+0.05*sin(i*4.7+at.y*19.0)).srgb_to_linear())
			skin.set_normal((right-bottom).cross(left-bottom).normalized())
			for point: Vector3 in [bottom,left,right,bottom,right,at+after*radius]:
				skin.add_vertex(point)
			before = after

	func mesh() -> ArrayMesh:
		skin.index()
		return skin.commit()


static func _small(kind: int, metal: Color, cord: Color) -> ArrayMesh:
	var lathe := Turning.new()
	var gold := Color("ebbd62")
	lathe.course(Vector3(0,-0.22,0),0.022,0.013,0.22,cord,4)
	lathe.course(Vector3(0,-0.22,0),0.05,0.029,0.06,gold,5)
	match kind:
		1: # A pair of split bamboo pipes, one lower than the other.
			for side: int in [-1,1]:
				var foot := Vector3(side*0.044,-0.55-side*0.045,0)
				lathe.course(foot,0.042,0.042,-0.20-foot.y,Color("d3a561") if side==1 else Color("90a95b"),6)
				lathe.course(foot+Vector3.UP*0.055,0.045,0.045,0.026,Color("795130"),6)
			lathe.course(Vector3(0,-0.29,0),0.095,0.095,0.043,cord,6,0.7)
		2: # Iridescent shells threaded on a cord with a bead at the foot.
			lathe.course(Vector3(0,-0.54,0),0.014,0.014,0.34,cord,4)
			for i: int in 2:
				var foot := Vector3(0,-0.35-i*0.15,0)
				lathe.course(foot,0.078,0.105,0.047,Color("ede6ae") if i==0 else Color("9ad6c8"),8,0.58)
				lathe.course(foot+Vector3.UP*0.047,0.105,0.013,0.105,Color("fff4d4"),8,0.58)
			lathe.course(Vector3(0,-0.58,0),0.018,0.049,0.055,Color("ca5034"),5)
		_: # Rolled bronze lip, patina, a little gold tongue and the wind sail.
			lathe.course(Vector3(0,-0.41,0),0.121,0.117,0.032,gold)
			lathe.course(Vector3(0,-0.378,0),0.117,0.086,0.077,metal.darkened(0.16))
			lathe.course(Vector3(0,-0.301,0),0.086,0.079,0.063,metal)
			lathe.course(Vector3(0,-0.238,0),0.079,0.032,0.041,gold)
			lathe.course(Vector3(0,-0.51,0),0.018,0.016,0.22,cord,4)
			lathe.course(Vector3(0,-0.465,0),0.026,0.043,0.052,gold,6)
			lathe.course(Vector3(0,-0.68,0),0.018,0.058,0.11,cord,4,0.4)
			lathe.course(Vector3(0,-0.57,0),0.058,0.012,0.071,cord.lightened(0.15),4,0.4)
	return lathe.mesh()


static func hang(root: Node3D, air: VoxelAmbience, anchors: PackedVector3Array, style: String = "mixed", size: float = 1.0, metal: String = "60857b", cord: String = "c7543a") -> void:
	if anchors.is_empty():
		return
	var placement := Transform3D(root.basis,root.position)
	if air != null and air.is_inside_tree() and root.is_inside_tree():
		placement = air.global_transform.affine_inverse()*root.global_transform
	var rng: RandomNumberGenerator = Shapes.spot_rng(placement*anchors[0])
	var sets: Array[PackedVector3Array] = [PackedVector3Array(),PackedVector3Array(),PackedVector3Array()]
	for anchor: Vector3 in anchors:
		var kind: int = rng.randi_range(1,2) if style=="mixed" and rng.randf()<0.52 else 0
		sets[kind].append(anchor)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	for kind: int in sets.size():
		var points: PackedVector3Array = sets[kind]
		if points.is_empty():
			continue
		var strand := Strand.new()
		strand.air = air
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = _small(kind,Color(metal),Color(cord))
		batch.use_colors = true
		batch.instance_count = points.size()
		var bounds := AABB(points[0],Vector3.ZERO)
		for i: int in points.size():
			var at: Vector3 = points[i]
			var width: float = rng.randf_range(0.82,1.1)
			var length: float = rng.randf_range(0.68,1.43)
			var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(width,length,width)*size)
			var rest := Transform3D(basis,at)
			batch.set_instance_transform(i,rest)
			var tint: Color = Color.WHITE.darkened(rng.randf()*0.26)
			if kind==0 and rng.randf()<0.29:
				tint = tint.lerp(Color(0.25,0.88,1.0),rng.randf_range(0.65,1.0))
			batch.set_instance_color(i,tint)
			strand.rests.append(rest)
			var here: Vector3 = placement*at
			strand.phases.append(Vector3(4.2/sqrt(length),rng.randf()*TAU,here.z*0.23+here.x*0.07))
			bounds = bounds.expand(at)
		batch.custom_aabb = bounds.grow(size)
		strand.centre = placement*bounds.get_center()
		strand.reach = (placement*batch.custom_aabb).size.length()*0.5
		strand.to_local_wind = placement.basis.orthonormalized().transposed()
		strand.multimesh = batch
		strand.material_override = paint
		strand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(strand)


## The wood frame is dark even on a bright casting. Wear is concentrated at
## the ridges and mouth. The two staged looks supply the bronze colours.
static func foundry(s: Shapes, root: Node3D, look: Dictionary, w: float, d: float) -> void:
	var frame: String = String(look.get("frame","8a3226"))
	var bronze: Array = look.get("colors",["5a5a3a","6a6844","4a4a32"])
	var unfinished: bool = look["cast"]=="rough"
	var rng: RandomNumberGenerator = Shapes.spot_rng(root.position)
	var metal := Color(String(bronze[0]))
	var shine: float = smoothstep(0.54,0.86,metal.r)
	var lip := Color("b38e53").lerp(Color("ffea88"),shine).darkened(rng.randf_range(0.0,0.13))
	var stain := Color(String(bronze[1])).lerp(Color("438279"),rng.randf_range(0.22,0.72)*(1.0-shine))
	if unfinished:
		lip = Color("6da998")
	var trim: String = lip.to_html(false)
	var radius: float = minf(w,d)*rng.randf_range(0.35,0.376)
	var high: float = 2.77
	for side: int in [-1,1]:
		var post := Vector3(side*w*0.44,0,0)
		s.box(root,post+Vector3.UP*1.41,Vector3(0.108,2.66,0.14),frame)
		s.box(root,post+Vector3.UP*0.08,Vector3(0.19,0.16,minf(d,0.69)),"644430")
		for y: float in [0.24,2.56]:
			s.box(root,post+Vector3.UP*y,Vector3(0.128,0.062,0.163),trim)
		s.tilted_box(root,post+Vector3(-side*0.109,2.54,0),Vector3(0.087,0.36,0.096),frame,Vector3(0,0,side*0.79))
	s.box(root,Vector3(0,high,0),Vector3(w+0.16,0.158,0.237),frame)
	s.box(root,Vector3(0,high+0.09,0),Vector3(w+0.19,0.041,0.245),"ab7149")
	s.box(root,Vector3(0,2.54,0),Vector3(0.105,0.34,0.114),trim)
	var lathe := Turning.new()
	var rim: float = 0.88
	var previous: float = 0.87
	for row: Array in [
		[0.88,1.0,lip],[0.95,1.0,lip],[1.03,0.91,stain],[1.07,0.93,lip],
		[1.12,0.88,metal],[1.25,0.82,stain],[1.28,0.84,lip],
		[1.34,0.81,metal],[1.97,0.735,Color(String(bronze[2]))],[2.00,0.76,lip],
		[2.09,0.71,stain],[2.22,0.68,metal],[2.29,0.60,lip],
		[2.36,0.35,stain],[2.42,0.18,lip],[2.43,0.03,metal]]:
		lathe.course(Vector3(0,rim,0),radius*previous,radius*float(row[1]),float(row[0])-rim,row[2],16)
		rim = row[0]
		previous = row[1]
	var body := MeshInstance3D.new()
	body.mesh = lathe.mesh()
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.metallic = 0.21
	finish.roughness = 0.47
	if shine>0.0:
		finish.emission_enabled = true
		finish.emission = Color("ffac36")
		finish.emission_energy_multiplier = shine*0.48
	body.material_override = finish
	root.add_child(body)
	if unfinished:
		# The clay jacket has only partly been struck off. The casting still
		# stands on blocks and has no tongue or ornaments yet.
		for side: int in [-1,1]:
			s.box(root,Vector3(side*0.23,0.42,0),Vector3(0.16,0.84,0.42),frame)
		s.box(root,Vector3(0,0.81,0),Vector3(0.87,0.15,0.55),"845634")
		for i: int in 6:
			var a: float = i*0.42-1.34
			var h: float = rng.randf_range(0.23,0.61)
			var at := Vector3(sin(a)*radius*0.93,0.88+h*0.5,cos(a)*radius*0.93)
			s.tilted_box(root,at,Vector3(0.147,h,0.119),"ad7451" if i%2 else "976042",Vector3(-0.13,a,0))
		return
	s.box(root,Vector3(0,0.78,0),Vector3(0.061,0.58,0.061),"543c29")
	s.box(root,Vector3(0,0.52,0),Vector3(0.134,0.16,0.134),trim)
	# Narrow gilt cartouche between rows of studs, with rubbed incisions.
	var z: float = radius*0.80
	s.tilted_box(root,Vector3(0,1.66,z),Vector3(0.157,0.5,0.042),trim,Vector3(-0.04,0,0))
	for i: int in 5:
		var y: float = 1.515+0.074*i
		s.box(root,Vector3(0,y,z+0.028-(y-1.66)*0.04),Vector3(rng.randf_range(0.043,0.116),0.026,0.02),"614531")
	for side: int in [-1,1]:
		for angle: float in [0.68,1.18]:
			var out := Vector3(sin(side*angle),0,cos(angle))
			for i: int in 3:
				var at := out*radius*(0.79-0.021*i)+Vector3.UP*(1.52+0.162*i)
				s.tilted_box(root,at,Vector3(0.052,0.06,0.053),trim,Vector3(0,angle*side,0.78))
