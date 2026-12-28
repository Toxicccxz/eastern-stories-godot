extends RefCounted

## A far cut of an ice vault. Real shoals swim between the dark lake and a
## thin, fluted shell. Its forward edge stops short of the walkable floor.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const GLOW := preload("res://presentation/voxel/shaders/submerged_light.gdshader")

var _width: float
var _height: float
var _depth: float


func draw(s: Shapes, root: Node3D, data: Dictionary, w: float, d: float, bank_shine: float = 1.0) -> void:
	_width = w
	_height = float(data.get("height",10.0))
	_depth = d
	var palette: Array = data.get("colors",["b4ebfc","87c9ee","539cca"])
	var ribs := maxi(3,int(data.get("ribs",7)))
	var rng := Shapes.spot_rng(root.position,71)
	var water := ShaderMaterial.new()
	water.shader = GLOW
	water.set_shader_parameter("lake",Color(String(data.get("lake","072942"))))
	water.set_shader_parameter("light",Color(String(palette[1])))
	_skin(root,-d*0.46,ribs,water,"DeepWater")
	var glaze := StandardMaterial3D.new()
	glaze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glaze.vertex_color_use_as_albedo = true
	glaze.cull_mode = BaseMaterial3D.CULL_DISABLED
	glaze.roughness = 0.24
	# Soften the reflection on the shell without obscuring the shoals behind it.
	glaze.metallic_specular *= bank_shine
	_skin(root,0.0,ribs,glaze,"Vault")
	# Tapering seams of ice following the vault's meridians.
	for i: int in ribs+1:
		var u := float(i)/ribs
		var scale := rng.randf_range(0.6,1.1) if i>0 and i<ribs else 1.7
		for k: int in 14:
			var v := k/14.0
			var a := _shell(u,v)
			var b := _shell(u,(k+1)/14.0)
			var r := (0.052+0.22*pow(1.0-v,3.0))*scale
			_strut(s,root,a,b,r,String(palette[2 if k<5 else 1]))
			_strut(s,root,a+Vector3(0.0,0.0,r*0.44),b+Vector3(0.0,0.0,r*0.44),r*0.42,palette[0])
	for i: int in ribs*8:
		var a := _shell(float(i)/(ribs*8),1)
		var b := _shell(float(i+1)/(ribs*8),1)
		_strut(s,root,a,b,0.3,palette[0])
		var tip := a.lerp(b,0.5)
		var h := rng.randf_range(0.1,0.5)+pow(rng.randf(),3.0)*1.33
		s.shard(root,tip,Vector3(0.6,h*0.64,0.63),palette[i%3],i,rng.randf()*TAU)
		if h>0.57:
			var tint := String(palette[i%2])
			_strut(s,root,tip,tip-Vector3.UP*h*0.67,0.106,tint)
			_strut(s,root,tip-Vector3.UP*h*0.66,tip-Vector3.UP*h,0.047,tint)


func _shell(u: float, v: float) -> Vector3:
	var side := 2.0*u-1.0
	var cap := v*v
	var x := side*_width*0.5*(1.0-cap*0.087)
	var y := v*_height*(1.0-side*side*0.32)
	var z := _depth*(0.025+0.26*side*side+0.49*cap)
	return Vector3(x,y,z)


func _skin(root: Node3D, z: float, ribs: int, surface: Material, title: String) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := ribs*4
	for i: int in cols:
		for k: int in 12:
			for p: Vector2 in [Vector2.ZERO,Vector2.DOWN,Vector2.RIGHT,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]:
				var uv := Vector2((i+p.x)/cols,(k+p.y)/12.0)
				var v := _shell(uv.x,uv.y)
				var seam := absf(fposmod(uv.x*ribs,1.0)-0.5)*2.0
				# The two skins meet at the crown and sides.
				var gap := (1.0-smoothstep(0.74,1.0,uv.y))*(1.0-smoothstep(0.38,0.5,absf(uv.x-0.5)))
				v.z += z*gap + seam*0.142
				mesh.set_uv(uv)
				mesh.set_color(Color(0.6,0.88,1.0,0.065+0.16*seam*seam+0.17*pow(1.0-uv.y,4.0)))
				mesh.add_vertex(v)
	mesh.generate_normals()
	var layer := MeshInstance3D.new()
	layer.name = title
	layer.mesh = mesh.commit()
	layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layer.material_override = surface
	root.add_child(layer)


func _strut(s: Shapes, root: Node3D, a: Vector3, b: Vector3, w: float, color: String) -> void:
	var tilt := Quaternion(Vector3.UP,(b-a).normalized()).get_euler()
	s.tilted_box(root,(a+b)*0.5,Vector3(w,a.distance_to(b)+0.024,w),color,tilt)
