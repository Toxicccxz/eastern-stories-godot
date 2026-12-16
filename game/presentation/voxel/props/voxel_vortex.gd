extends RefCounted

## Wind cuts stay in the stone when the wisps and their flecks move on.
## Both surfaces belong to the same staged parent.
const VORTEX := preload("res://presentation/voxel/shaders/vortex.gdshader")
var _mesh := SurfaceTool.new()

func build(parent: Node3D, turning: Node3D, air: VoxelAmbience, radius: float, data: Dictionary) -> void:
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var calm: bool = data.get("calm",false)
	var random := RandomNumberGenerator.new()
	random.seed = 1977
	# Two edges of the same weathered cut, chipped at the seams.
	for band: int in 5:
		var r: float = radius*(0.62+0.36*band)
		var tilt: float = random.randf_range(-0.05,0.05)
		for edge: int in 2:
			var tone := Color("536a69") if edge==0 else Color(String(data.get("worn","fff1c8")))
			var outer: float = r+edge*0.055
			for i: int in 96:
				if random.randf() < 0.07*band:
					continue
				var a: float = i*TAU/96.0
				var b: float = a+TAU/96.0
				var u := Vector3(cos(a),0,sin(a))
				var v := Vector3(cos(b),0,sin(b))
				var start := u*(outer+tilt*sin(3.0*a))+Vector3.UP*0.087
				var end := v*(outer+tilt*sin(3.0*b))+Vector3.UP*0.087
				_quad(start,end,u*0.03,v*0.03,tone,0.0,1.0,Vector2(0,band))
	var sheet := ShaderMaterial.new()
	sheet.shader = VORTEX
	sheet.set_shader_parameter("speed",float(data.get("speed",1.4)))
	_finish(parent,sheet)
	if not calm:
		_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
		var colors: Array = data.get("colors",["a8d5db","f6faf9","f4cd98"])
		for i: int in int(data.get("rings",12)):
			var width: float = random.randf_range(0.035,0.123)
			var angle: float = i*2.39996
			var sweep: float = random.randf_range(2.3,5.2)
			var lift: float = random.randf_range(0.38,1.1)
			var tone := Color(String(colors[i%colors.size()]))
			var y: float = 0.13+i*0.259
			var r: float = radius*(0.92+0.12*y*y)
			for segment: int in 32:
				var u: float = segment/32.0
				var v: float = (segment+1)/32.0
				var a: Vector3 = _path(angle,sweep,u,y,lift,r)
				var b: Vector3 = _path(angle,sweep,v,y,lift,r)
				_quad(a,b,Vector3.UP*width,Vector3.UP*width,tone,u,v,Vector2(1,angle))
		for i: int in 68:
			var angle: float = random.randf()*TAU
			var out := Vector3(cos(angle),0,sin(angle))
			var side: Vector3 = out.cross(Vector3.UP)
			var p := out*random.randf_range(0.44,1.6)*radius
			var size: float = random.randf_range(0.014,0.053)
			var tint := Color("ffcb66") if i%3 else Color("f58459")
			_quad(p-side*size,p+side*size,(Vector3.UP+out)*size,(Vector3.UP+out)*size,tint,0.0,1.0,Vector2(2,angle))
		_finish(turning,sheet)
	if air != null:
		air.carry(sheet)

func _finish(parent: Node3D, sheet: ShaderMaterial) -> void:
	var node := MeshInstance3D.new()
	node.mesh = _mesh.commit()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override = sheet
	node.extra_cull_margin = 2.4
	parent.add_child(node)

static func _path(angle: float, sweep: float, t: float, y: float, lift: float, r: float) -> Vector3:
	var a := angle-sweep*t
	var radial: float = r*(1.0+0.21*t)
	return Vector3(cos(a)*radial,y+lift*t,sin(a)*radial)

func _quad(a: Vector3, b: Vector3, wa: Vector3, wb: Vector3, tint: Color, u: float, v: float, channel: Vector2) -> void:
	var points := [a-wa,b-wb,b+wb,a+wa]
	_mesh.set_uv2(channel)
	_mesh.set_color(tint.srgb_to_linear())
	for i: int in [0,1,2,0,2,3]:
		_mesh.set_uv(Vector2(u if i==0 or i==3 else v,0.0 if i<2 else 1.0))
		_mesh.add_vertex(points[i])
