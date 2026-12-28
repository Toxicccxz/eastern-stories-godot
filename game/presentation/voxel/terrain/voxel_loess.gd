extends RefCounted

## A continuous surface under loose stones. Share ground tint, worn trails and silt
## at corners, including across the small meshes used for Mobile's light limit.
const SOIL = preload("res://presentation/voxel/shaders/loess.gdshader")
var contacts: VoxelInteriorFinish
var cells: Dictionary[Vector2i,bool] = {}
var _tones: Dictionary[Vector2i,Color] = {}
var _wash: Dictionary[Vector2i,float] = {}

func collect(cell: Vector2i, tint: Color, corners: Array[Vector2i]) -> void:
	cells[cell] = true
	var linear := tint.srgb_to_linear()
	for offset: Vector2i in corners:
		var pos := cell+offset
		# Alpha counts adjoining faces. A cliff foot receives less light.
		_tones[pos] = _tones.get(pos,Color(0,0,0,0))+linear

## Follow the same dry_stream polyline as the cobbles, taking the deeper of
## neighbouring reaches at bends. Width, points and corners are all in map px.
func channel(data: Dictionary) -> void:
	var points: Array = data.get("points",[])
	var radius := maxf(1.0,float(data.get("width",48))*0.65)
	for i: int in points.size()-1:
		var a := Vector2(points[i][0],points[i][1])
		var b := Vector2(points[i+1][0],points[i+1][1])
		var bounds := Rect2(a,b-a).abs().grow(radius)
		for corner: Vector2i in _tones:
			var pos := Vector2(corner)
			if bounds.has_point(pos):
				var distance := pos.distance_to(Geometry2D.get_closest_point_to_segment(pos,a,b))
				if distance<radius:
					_wash[corner] = maxf(_wash.get(corner,0.0),1.0-distance/radius)

func finish(parent: Node3D, corners: Array[Vector2i], polish: Dictionary[Vector2i,float], wet: VoxelWetGround,
		shader: Shader = SOIL, bank_shine: float = 1.0) -> void:
	if cells.is_empty():
		return
	var chunks: Dictionary[Vector2i,SurfaceTool] = {}
	for cell: Vector2i in cells:
		var key := Vector2i(floori(cell.x/256.0),floori(cell.y/256.0))
		if not chunks.has(key):
			var part := SurfaceTool.new()
			part.begin(Mesh.PRIMITIVE_TRIANGLES)
			part.set_normal(Vector3.UP)
			chunks[key] = part
		var mesh := chunks[key]
		for i: int in [0,1,2,0,2,3]:
			var p := cell+corners[i]
			var total := _tones[p]
			var tint := total/total.a
			mesh.set_color(tint.darkened((4.0-total.a)*0.115))
			mesh.set_uv(Vector2(polish.get(p,0.0),_wash.get(p,0.0)))
			mesh.add_vertex(Vector3(p.x/32.0,0,p.y/32.0))
	var material := ShaderMaterial.new()
	material.shader = shader
	if shader != SOIL:
		material.set_shader_parameter("bank_shine", bank_shine)
	if contacts != null:
		contacts.bind_floor(material)
	if wet != null:
		wet.earth.append(material)
		material.set_shader_parameter("earth_darken",wet.material.get_shader_parameter("earth_darken"))
	for chunk: SurfaceTool in chunks.values():
		chunk.index()
		var soil := MeshInstance3D.new()
		soil.name = "Loess" if shader == SOIL else "Limestone"
		soil.mesh = chunk.commit()
		soil.material_override = material
		soil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(soil,true)
	cells.clear()
	_tones.clear()
	_wash.clear()
