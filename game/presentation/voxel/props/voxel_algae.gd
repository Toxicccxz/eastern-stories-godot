extends RefCounted

## Low, branching mats of luminous algae. One surface per bed. UV.y is
## the distance up a blade and UV.x is its independent current phase.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const GLOW := preload("res://presentation/voxel/shaders/living_algae.gdshader")

func draw(root: Node3D, w: float, d: float, data: Dictionary, air: VoxelAmbience) -> void:
	var colors: Array = data.get("colors",["155275","1fc7bd","c4ffdf"])
	var rng := Shapes.spot_rng(root.position,52)
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := int(data.get("count",9))
	if count <= 0:
		return
	var start := Vector3.ZERO
	var phase := rng.randf()*TAU
	for i: int in count:
		if i%4 == 0:
			start = Vector3(rng.randf_range(-0.4,0.4)*w,float(data.get("lift",0.01)),rng.randf_range(-0.38,0.38)*d)
		var at := start + Vector3(rng.randf_range(-0.22,0.22),0,rng.randf_range(-0.22,0.22))
		var size := rng.randf_range(0.37,0.7) if i%4 == 0 else rng.randf_range(0.15,0.36)
		for n: int in 7:
			var a := phase+n*TAU/7.0
			var ray := Vector3(sin(a),0,cos(a))
			var span := ray.cross(Vector3.UP)*0.069
			var stem := Vector3.UP*size*rng.randf_range(0.6,1.25)
			var reach := ray*size*rng.randf_range(0.25,0.98)
			var bend := at+stem*0.38+reach*0.55
			var crown := at+stem*0.85+reach*0.91
			var tip := at+stem+reach
			_strip(leaves,at,bend,span*0.4,span,0.0,0.48,phase)
			_strip(leaves,bend,crown,span,span*0.54,0.48,0.88,phase)
			_strip(leaves,crown,tip,span*0.54,span*0.12,0.88,1.0,phase)
		phase += 0.71
	var mat := ShaderMaterial.new()
	mat.shader = GLOW
	for i: int in 3:
		mat.set_shader_parameter(["root_hue","blade_hue","tip_hue"][i],Color(String(colors[i%colors.size()]).get_slice(":",0)))
	var sheet := MeshInstance3D.new()
	sheet.name = "LuminousFronds"
	sheet.mesh = leaves.commit()
	sheet.material_override = mat
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sheet)
	if air != null:
		air.walker_materials.append(mat)


func _strip(surface: SurfaceTool, a: Vector3, b: Vector3, x: Vector3, y: Vector3, low: float, high: float, phase: float) -> void:
	var corners := [a-x,b-y,b+y,a+x]
	for i: int in [0,1,2,2,3,0]:
		surface.set_uv(Vector2(phase,high if i==1 or i==2 else low))
		surface.add_vertex(corners[i])
