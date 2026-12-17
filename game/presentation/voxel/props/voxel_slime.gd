extends RefCounted

## One skin for the whole patch, including the threads pulled away from it.
## UV.x runs from the middle to the lip, UV.y marks the raised part of a thread.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const SKIN := preload("res://presentation/voxel/shaders/viscous.gdshader")
const SIDES := 64
const PROFILE: Array[Vector2] = [
	Vector2(0.29,0.054), Vector2(0.56,0.048), Vector2(0.76,0.037),
	Vector2(0.86,0.051), Vector2(0.94,0.032), Vector2(1.0,-0.003),
]
var _skin := SurfaceTool.new()
var _vertices := 0


func draw(root: Node3D, w: float, d: float, data: Dictionary, air: VoxelAmbience) -> void:
	var rng := Shapes.spot_rng(root.position,83)
	var radius := Vector2(w,d)*0.5
	var start := rng.randf()*TAU
	var lobes := int(data.get("lobes",4))
	var outline: Array[Vector2] = []
	for i: int in SIDES:
		var a := TAU*i/SIDES
		var curl := a + 0.19*sin(a*3.0+start)
		var reach := 0.91 + 0.09*cos(lobes*curl-start) + 0.11*sin(a*2.0-start)
		reach += 0.036*cos(11.0*a+start) + rng.randf_range(-0.012,0.012)
		outline.append(Vector2.from_angle(a)*radius*reach)

	_skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	_point(Vector2.ZERO,0.06,0.0)
	for ring: int in PROFILE.size():
		var profile := PROFILE[ring]
		var base := _vertices
		for i: int in SIDES:
			var at := outline[i]*profile.x
			var swell := sin(5.0*at.x+start)*sin(8.0*at.y-start)
			_point(at,profile.y*(1.0+0.24*swell),profile.x)
		for i: int in SIDES:
			var left := base+i
			var right := base+(i+1)%SIDES
			_triangle(0 if ring==0 else left-SIDES,left,right)
			if ring>0:
				_triangle(left-SIDES,right,right-SIDES)
	var trails := int(data.get("trails",3))
	for i: int in trails:
		var slot := floori((i+rng.randf_range(0.1,0.9))*SIDES/trails)
		var at := outline[slot]
		var end := at.normalized()*maxf(at.length()+0.22,radius.length()*rng.randf_range(0.87,1.04))
		var lift := rng.randf_range(0.09,0.17) if data.get("strands",false) and i%2==0 else 0.0
		_thread(at*0.78,end,rng.randf_range(-0.15,0.15),lift)
	_skin.generate_normals()
	var material := ShaderMaterial.new()
	material.shader = SKIN
	material.set_shader_parameter("tint",Color(String(data.get("color","9a8a3c"))))
	var patch := MeshInstance3D.new()
	patch.name = "ViscousSlime"
	patch.mesh = _skin.commit()
	patch.material_override = material
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(patch)
	if air != null:
		air.walker_materials.append(material)


## Narrow where the foot drew it out, pooling again at the broken end.
func _thread(a: Vector2, b: Vector2, bend: float, lift: float) -> void:
	var side := Vector2(-a.y,a.x).normalized()
	for i: int in 13:
		var t := i/12.0
		var arc := sin(t*PI)
		var at := a.lerp(b,t) + side*bend*arc
		var bead := smoothstep(0.68,0.91,t)*(1.0-smoothstep(0.91,1.0,t))
		var r: float = 0.014 + 0.094*pow(1.0-t,3.0) + 0.041*bead
		var base := _vertices
		for j: int in 5:
			var x := j*0.5-1.0
			var h := lift*arc*arc + (1.0-x*x)*minf(0.043,r*0.9)
			_point(at+side*x*r,h,absf(x),arc if lift>0.0 else 0.0)
			if i>0 and j>0:
				var k := base+j
				_triangle(k-6,k-1,k)
				_triangle(k-6,k,k-5)


func _point(at: Vector2, height: float, edge: float, strand: float = 0.0) -> void:
	_skin.set_uv(Vector2(edge,strand))
	_skin.add_vertex(Vector3(at.x,height,at.y))
	_vertices += 1


func _triangle(a: int, b: int, c: int) -> void:
	_skin.add_index(a)
	_skin.add_index(b)
	_skin.add_index(c)
