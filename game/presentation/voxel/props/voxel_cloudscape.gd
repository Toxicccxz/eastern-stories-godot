extends RefCounted

## A travelling cloud sea and the tips of mountains seen through it. The opaque
## surface and the thinner windblown layer sit below the lowest walkable stone.
## The rock disappears into the bank before the foot of its mesh is reached.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")

static func _mesh(root: Node3D, mesh: Mesh, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(part)
	return part

static func clouds(root: Node3D, air: VoxelAmbience, data: Dictionary, w: float, d: float) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(w,d)
	var sheet := ShaderMaterial.new()
	if data.get("undercast",false):
		# Only the long swells bend the mesh. The fine curls are per pixel.
		plane.subdivide_width = mini(ceili(w*0.5),90)
		plane.subdivide_depth = mini(ceili(d*0.5),90)
		sheet.shader = preload("res://presentation/voxel/shaders/undercast.gdshader")
		var colours: Array = data.get("colors",["376388","80acc6","fff8ea","ffd18e"])
		sheet.set_shader_parameter("hollow",Color(String(colours[0])))
		sheet.set_shader_parameter("flank",Color(String(colours[1])))
		sheet.set_shader_parameter("crown",Color(String(colours[2])))
		sheet.set_shader_parameter("rim",Color(String(colours[3])))
	else:
		var mist: Array = data.get("colors",["cee3ef","263860"])
		sheet.shader = preload("res://presentation/voxel/shaders/cloud_spray.gdshader")
		sheet.render_priority = -5
		sheet.set_shader_parameter("sunlit",Color(String(mist[0])))
		sheet.set_shader_parameter("moonlit",Color(String(mist[1])))
		sheet.set_shader_parameter("speed",float(data.get("drift",1.35)))
	_mesh(root,plane,sheet).extra_cull_margin = 0.55
	if air != null:
		air.carry(sheet)

## Narrow fluted spurs of stone. A single mesh per ridgeline, with light
## collecting on its shoulders and the feet lost in a pale blue wash.
static func ridge(root: Node3D, air: VoxelAmbience, data: Dictionary, w: float, d: float) -> void:
	var tones: Array = data.get("colors",["284766","508092","acc9d7"])
	var ink := Color(String(tones[0])).srgb_to_linear()
	var stone := Color(String(tones[1])).srgb_to_linear()
	var haze := Color(String(tones[2])).srgb_to_linear()
	var rng: RandomNumberGenerator = Shapes.spot_rng(root.position,114)
	var height := float(data.get("height",4.0))
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	var axis := Vector3.RIGHT.rotated(Vector3.UP,rng.randf_range(-0.55,0.55))
	var cross := axis.cross(Vector3.UP)
	for i: int in 9:
		var side: int = -1 if i%2 else 1
		var step: float = ceili(i*0.5)*0.107
		var at: Vector3 = axis*(w*side*step)+cross*(d*rng.randf_range(-0.09,0.09))
		var radius: float = minf(w,d)*rng.randf_range(0.18,0.26)
		var top: float = height if i==0 else height*rng.randf_range(0.65,0.99)*(1.0-step*0.56)
		var shear: Vector3 = axis*rng.randf_range(-0.44,0.44)*radius
		var ring := PackedVector3Array()
		var previous := PackedColorArray()
		var cuts := PackedFloat32Array()
		for flute: int in 13:
			cuts.append(rng.randf_range(0.64,1.16))
		var tint: Color = ink.lerp(stone,rng.randf_range(0.0,0.85))
		if data.get("haze",false):
			tint = tint.lerp(haze,0.12)
		for level: int in 9:
			var h: float = level*0.125
			var reach: float = radius*(1.0-0.55*h-0.45*pow(h,5.0))
			var foot: Vector3 = at + shear*h*h + Vector3.UP*h*top
			var points := PackedVector3Array()
			var colours := PackedColorArray()
			for k: int in cuts.size():
				var angle: float = TAU*k/cuts.size()
				var direction: Vector3 = axis*cos(angle)+cross*sin(angle)
				var point: Vector3 = foot + direction*reach*cuts[k]*rng.randf_range(0.91,1.10)
				point.y += reach*rng.randf_range(-0.08,0.08)
				points.append(point)
				var lee: float = cuts[k]*0.37 + rng.randf_range(-0.1,0.1)
				var shade: Color = tint.lerp(stone,lee).lerp(haze,1.0-smoothstep(0.25,0.94,h))
				shade.a = smoothstep(1.10,2.28,point.y)
				colours.append(shade)
			if level > 0:
				for k: int in cuts.size():
					var n: int = (k+1)%cuts.size()
					_triangle(face,ring[k],ring[n],points[k],previous[k],previous[n],colours[k])
					if level < 8:
						_triangle(face,points[k],ring[n],points[n],colours[k],previous[n],colours[n])
			ring = points
			previous = colours
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	material.roughness = 1.0
	material.render_priority = -7
	var crags := _mesh(root,face.commit(),material)
	if air != null:
		air.drift(crags,rng.randf_range(-1.35,1.35),6.4,height)

static func _triangle(face: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	face.set_normal((c-a).cross(b-a).normalized())
	face.set_color(ca)
	face.add_vertex(a)
	face.set_color(cb)
	face.add_vertex(b)
	face.set_color(cc)
	face.add_vertex(c)
