extends RefCounted

## Short, broken runs between the stones. Each square has its own flat top
## and sides so it can sink under a foot without pulling its neighbours.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const SKIN := preload("res://presentation/voxel/shaders/viscous.gdshader")
const STEP := 0.125
var _skin := SurfaceTool.new()
var _vertices := 0
var _cells: Dictionary[Vector2i, int] = {}


func draw(root: Node3D, w: float, d: float, data: Dictionary, air: VoxelAmbience, bank_shine: float = 1.0) -> void:
	var rng := Shapes.spot_rng(root.position,83)
	var span := Vector2(w,d)/(2.0*STEP)
	var across := rng.randf() < 0.5
	if across:
		span = Vector2(span.y,span.x)
	var slope := rng.randf_range(-0.58,0.58)
	# Overlap short dragged streaks. Leave dry rock visible
	# between them, with a few isolated bits along the direction of travel.
	for i: int in int(data.get("lobes",4)):
		var z := 0 if i == 0 else roundi(rng.randf_range(-0.65,0.65)*span.y)
		var x := 0 if i == 0 else roundi(rng.randf_range(-0.40,0.40)*span.x)
		var length := maxi(2,roundi(span.x*rng.randf_range(0.34,0.74)))
		var width := maxi(1,roundi(span.y*rng.randf_range(0.14,0.32)))
		for j: int in range(-length,length+1):
			var offset := roundi((x+j)*slope)
			var edge := width - floori(absf(float(j)/length)*width)
			for k: int in range(-edge,edge+1):
				if absi(k) == edge and j != 0 and rng.randf() < 0.33:
					continue
				var cell := Vector2i(x+j,z+k+offset)
				var level := 1 if absi(k) == edge else rng.randi_range(2,3)
				_cells[cell] = maxi(level,_cells.get(cell,0))
	for i: int in int(data.get("trails",3)):
		var x := roundi(span.x*rng.randf_range(0.68,1.08)) * (-1 if i%2 else 1)
		var z := roundi(x*slope + span.y*rng.randf_range(-0.55,0.55))
		var count := rng.randi_range(2,4) if data.get("strands",false) else rng.randi_range(1,2)
		for j: int in count:
			_cells[Vector2i(x-signi(x)*j,z)] = 1

	_skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along_x := Vector2i.DOWN if across else Vector2i.RIGHT
	var along_z := Vector2i.RIGHT if across else Vector2i.DOWN
	for cell: Vector2i in _cells:
		# Only the free edge bends light. Consecutive blocks share a film.
		_skin.set_color(Color(0.0 if _cells.has(cell-along_x) else 1.0,0.0 if _cells.has(cell+along_x) else 1.0,
			0.0 if _cells.has(cell-along_z) else 1.0,0.0 if _cells.has(cell+along_z) else 1.0))
		var centre := Vector2(cell.y,cell.x) if across else Vector2(cell)
		_block(centre*STEP,_cells[cell],rng.randf())
	var material := ShaderMaterial.new()
	material.shader = SKIN
	material.set_shader_parameter("bank_shine", bank_shine)
	material.set_shader_parameter("tint",Color(String(data.get("color","9a8a3c"))))
	var patch := MeshInstance3D.new()
	patch.name = "ViscousSlime"
	patch.mesh = _skin.commit()
	patch.material_override = material
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(patch)
	if air != null:
		air.liquid_surfaces.append(material)


func _block(at: Vector2, level: int, fleck: float) -> void:
	_skin.set_uv(at)
	_skin.set_uv2(Vector2(level/3.0,fleck))
	var h := 0.012+level*0.006
	var r := STEP*0.25 if level == 1 and fleck < 0.24 else STEP*0.5
	var a := Vector3(at.x-r,h,at.y-r)
	var b := Vector3(at.x+r,h,at.y-r)
	var c := Vector3(at.x+r,h,at.y+r)
	var d := Vector3(at.x-r,h,at.y+r)
	_face(a,b,c,d)
	var drop := Vector3.DOWN*h
	_face(b,a,a+drop,b+drop)
	_face(c,b,b+drop,c+drop)
	_face(d,c,c+drop,d+drop)
	_face(a,d,d+drop,a+drop)


func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_skin.set_normal((c-a).cross(b-a).normalized())
	var start := _vertices
	_vertices += 4
	_skin.add_vertex(a)
	_skin.add_vertex(b)
	_skin.add_vertex(c)
	_skin.add_vertex(d)
	for index: int in [0,1,2,0,2,3]:
		_skin.add_index(start+index)
