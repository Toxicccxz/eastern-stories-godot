extends RefCounted

## The cloth uses the host's dimensions and orientation. Folds gather at a cord
## on a bedpost or droop along a rail between a pair of shelf uprights.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const WOVEN = preload("res://presentation/voxel/shaders/woven.gdshader")
var _cloth := SurfaceTool.new()
var _dye: Color


static func carpet(s: Shapes, root: Node3D, data: Dictionary, w: float, d: float) -> void:
	var wool := String(data["cloth"])
	s.box(root, Vector3(0,0.016,0), Vector3(w,0.026,d), wool)
	var mat := ShaderMaterial.new()
	mat.shader = WOVEN
	if s.interior_finish != null:
		s.interior_finish.bind_floor(mat)
	mat.set_shader_parameter("span", Vector2(w,d))
	mat.set_shader_parameter("wool", s.color(wool))
	mat.set_shader_parameter("silk", s.color(String(data["border"])))
	mat.set_shader_parameter("sprig", s.color(String(data["motif"])))
	mat.set_shader_parameter("design", ["peony","leaf","waves"].find(data["weave"]))
	var top := MeshInstance3D.new()
	top.name = "Weave"
	var plane := PlaneMesh.new()
	plane.size = Vector2(w,d)
	top.mesh = plane
	top.material_override = mat
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top.position.y = 0.033
	root.add_child(top)
	var rng := Shapes.spot_rng(root.position)
	var ends := maxi(1,floori(d/0.093))
	for side: float in [-1.0,1.0]:
		for i: int in ends:
			if rng.randf() < 0.1:
				continue
			var reach := rng.randf_range(0.07,0.17)
			var z := ((i+0.5)/ends-0.5)*d
			s.tilted_box(root,Vector3(side*(w+reach-0.02)*0.5,0.014,z),Vector3(reach,0.017,0.036),
				"ad8558" if i%3 else "805335", Vector3(0,rng.randf_range(-0.27,0.27),0))


## A few petals blown in along the runner. Use a shared vertex for each
## petal's centre and let its four corners turn in the breeze.
static func scatter(s: Shapes, root: Node3D, air: VoxelAmbience, w: float, d: float, dye: String) -> void:
	if air == null:
		return
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := Shapes.spot_rng(root.position)
	for i: int in 29:
		var centre := Vector3(w*(0.49-0.72*pow(rng.randf(),2)),0.069,rng.randf_range(-d,d)*0.76)
		mesh.set_color(Color(rng.randf(),0,0))
		mesh.set_normal(Vector3.UP)
		for uv: Vector2 in [Vector2.UP,Vector2(0.58,-0.13),Vector2.DOWN,Vector2.UP,Vector2.DOWN,Vector2(-0.58,-0.13)]:
			mesh.set_uv(uv)
			mesh.add_vertex(centre)
	var petals := MeshInstance3D.new()
	petals.name = "Windfall"
	petals.mesh = mesh.commit()
	petals.extra_cull_margin = 1.0
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://presentation/voxel/shaders/windfall.gdshader")
	mat.set_shader_parameter("petal",s.color(dye))
	petals.material_override = mat
	petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	air.walker_materials.append(mat)
	root.add_child(petals)


func bed(s: Shapes, root: Node3D, w: float, d: float, dye: String) -> void:
	_dye = s.color(dye)
	_cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := w*0.5-0.087
	var z := d*0.5-0.08
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*x,2.45,0),Vector3(0.10,0.095,d),"5f3424")
		s.box(root,Vector3(0,2.49,z*side),Vector3(w,0.10,0.10),"744024")
		_swag(Vector3(0,2.43,z*side),2*x,0.35)
		for end: float in [-1.0,1.0]:
			var post := Vector3(end*x,0,side*z)
			s.box(root,post+Vector3.UP*1.63,Vector3(0.085,1.90,0.085),"5c341e")
			for h: float in [1.35,2.34,2.56]:
				s.box(root,post+Vector3.UP*h,Vector3(0.139,0.072,0.139),"c38d46")
			# Fold the fabric back around the tie, then let it fall free.
			var previous: PackedVector3Array
			for i: int in 21:
				var t := i/20.0
				var reach := 0.22+0.93*pow(absf(t-0.63)/0.63,1.25)
				var row := PackedVector3Array()
				for j: int in 13:
					var u := j/12.0
					var fold := cos(u*TAU*3.0)*0.044
					row.append(post+Vector3(-end*(0.045+u*reach),2.44-1.71*t+0.05*u,side*(0.04+fold-0.06*sin(PI*t))))
				if i>0:
					_strip(previous,row,i==13 or i==20)
				previous=row
	_finish(root,"BedDrapes")


func valance(s: Shapes, root: Node3D, w: float, d: float, dye: String) -> void:
	_dye = s.color(dye)
	_cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rail := Vector3(0,3.41,d*0.5+0.11)
	s.box(root,rail,Vector3(w+0.12,0.12,0.14),"492521")
	s.box(root,rail+Vector3(0,0.052,0.074),Vector3(w,0.024,0.035),"c59351")
	for bay: int in 4:
		_swag(rail+Vector3((bay-1.5)*w/4.0,-0.05,0),w/4.0,0.61)
	for i: int in 5:
		var knot := rail+Vector3((i-2)*w/4.0,-0.26,0.066)
		s.box(root,knot,Vector3(0.18,0.17,0.15),"d0984d")
		for j: int in 5:
			s.box(root,knot+Vector3((j-2)*0.033,-0.25,0),Vector3(0.026,0.41-abs(j-2)*0.053,0.03),"a02419")
	_finish(root,"Valance")


func _swag(at: Vector3, w: float, drop: float) -> void:
	var previous: PackedVector3Array
	for i: int in 9:
		var t := i/8.0
		var row := PackedVector3Array()
		for j: int in 29:
			var u := j/28.0
			var fold := 0.035*cos(u*TAU*6)+0.058*sin(t*PI)
			row.append(at+Vector3((u-0.5)*w,-drop*t*(0.39+0.61*sin(PI*u)),fold))
		if i>0:
			_strip(previous,row,i==7)
		previous=row


func _strip(start: PackedVector3Array, end: PackedVector3Array, hem: bool) -> void:
	for i: int in start.size()-1:
		var normal := (end[i]-start[i]).cross(start[i+1]-start[i]).normalized()
		var color := Color("edbe71") if hem else _dye.darkened((1.0-absf(normal.z))*0.42)
		_cloth.set_color(color.srgb_to_linear())
		# Both windings must survive when the local reveal swaps in a
		# back-face-culling material. Godot uses clockwise faces.
		_cloth.set_normal(-normal)
		for p: Vector3 in [start[i],end[i],end[i+1],end[i+1],start[i+1],start[i]]:
			_cloth.add_vertex(p)
		_cloth.set_normal(normal)
		for p: Vector3 in [start[i],start[i+1],end[i+1],end[i+1],end[i],start[i]]:
			_cloth.add_vertex(p)


func _finish(root: Node3D, title: String) -> void:
	var cloth := MeshInstance3D.new()
	cloth.name = title
	_cloth.index()
	cloth.mesh = _cloth.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	cloth.material_override = mat
	root.add_child(cloth)
