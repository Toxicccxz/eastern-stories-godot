extends RefCounted

## Paper behind two carved leaves. A single translucent surface carries the
## moving silhouettes, the shaft and its pool on the floor, and the motes.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const PAPER = preload("res://presentation/voxel/shaders/paper_window.gdshader")


static func draw(s: Shapes, root: Node3D, air: VoxelAmbience, width: float) -> void:
	var w := width - 0.18
	var step := w/6.0
	s.box(root, Vector3(0,2,0), Vector3(width,1.86,0.18), "543424")
	for side: float in [-1.0,1.0]:
		s.box(root, Vector3(side*(w+0.09)*0.5,2,0.14), Vector3(0.115,1.78,0.2), "855032")
		s.box(root, Vector3(0,2+side*0.856,0.18), Vector3(width+0.14,0.13,0.22), "613b29")
		s.box(root, Vector3(0,2+side*0.795,0.24), Vector3(width,0.036,0.09), "c38a4f")
		s.box(root, Vector3(0,2+side*0.49,0.192), Vector3(w,0.055,0.076), "75402c")
		# Two short returns form a stepped fret at each edge.
		for j: int in 6:
			var x := step*(j-2.5)
			s.box(root, Vector3(x,2+side*0.7,0.168), Vector3(0.043,0.18,0.062), "75402c")
			s.box(root, Vector3(x,2+side*0.61,0.189), Vector3(step*0.51,0.042,0.056), "75402c")
		s.box(root, Vector3(side*w*0.35,0.94,0.13), Vector3(0.145,0.29,0.28), "613b29")
		s.box(root, Vector3(side*w*0.35,0.997,0.23), Vector3(0.22,0.108,0.31), "855032")
	for j: int in range(-2,3):
		s.box(root, Vector3(step*j,2,0.155), Vector3(0.094 if j==0 else 0.048,1.59,0.079), "75402c")
	for side: float in [-1.0,1.0]:
		var centre := Vector3(step*1.5*side,2,0.212)
		for angle: float in [-PI/4.0,PI/4.0]:
			for edge: float in [-1.0,1.0]:
				var offset := Vector3.RIGHT.rotated(Vector3.BACK,angle)*edge*0.185
				s.tilted_box(root, centre+offset, Vector3(0.048,0.404,0.054), "855032", Vector3(0,0,angle))
		s.box(root, centre, Vector3(0.08,0.08,0.042), "c38a4f")
	s.box(root, Vector3(0,1.078,0.166), Vector3(width+0.3,0.11,0.48), "9c623e")

	var rng := Shapes.spot_rng(root.position,742)
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := Vector3.RIGHT*w
	var foot := Vector3(-w*0.5,1.2,0.112)
	var ray := Vector3(0.46, -1.0, 1.87)
	var pool := foot + ray*(foot.y-0.057)
	_quad(sheet, 0, foot, across, Vector3.UP*1.6)
	_quad(sheet, 1, pool, across, Vector3(ray.x,0,ray.z)*1.6)
	for j: int in 2:
		var start := foot + Vector3(0,1.45-0.68*j,0.14)
		_quad(sheet, 2, start, across, ray*start.y)
	for j: int in 19:
		var at := foot + across*rng.randf() + Vector3.UP*rng.randf_range(0.22,1.53)
		at += ray*rng.randf_range(0.22,at.y-0.29)
		var size := rng.randf_range(0.038,0.082)
		_quad(sheet, 3+j, at, Vector3.RIGHT*size, Vector3.UP*size)
	var material := ShaderMaterial.new()
	material.shader = PAPER
	if s.interior_finish != null:
		material.set_shader_parameter("soft_light", true)
	material.set_shader_parameter("phase", rng.randf_range(0.0,TAU))
	if air != null:
		air.carry(material)
	var pane := MeshInstance3D.new()
	pane.mesh = sheet.commit()
	pane.material_override = material
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pane)


static func _quad(sheet: SurfaceTool, part: int, base: Vector3, u: Vector3, v: Vector3) -> void:
	for uv: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
		sheet.set_uv(uv)
		sheet.set_uv2(Vector2(part,0))
		sheet.add_vertex(base + u*uv.x + v*uv.y)
