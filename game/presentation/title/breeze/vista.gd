extends Node3D

## A distant painting meets the moving surface below it. Both use the same
## view from the original eye, so the shoreline stays put when the camera sways.
const Meadow := preload("res://presentation/title/breeze/meadow.gd")
const ASPECT := 16.0 / 9.0
const FAR := 74.0
var floor_material := ShaderMaterial.new()


func build(painting: Texture2D, surface: Shader, height: float) -> void:
	var sky := QuadMesh.new()
	sky.size = Vector2(ASPECT, 1.0) * FAR / Meadow.FOCAL
	var sky_mat := StandardMaterial3D.new()
	sky_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky_mat.albedo_texture = painting
	sky_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_mesh(sky, sky_mat, Meadow.EYE + Vector3.FORWARD * FAR)
	var plane := PlaneMesh.new()
	plane.size = Vector2(118.0, FAR)
	floor_material.shader = surface
	floor_material.set_shader_parameter("painting", painting)
	floor_material.set_shader_parameter("eye", Meadow.EYE)
	floor_material.set_shader_parameter("focal_length", Meadow.FOCAL)
	_mesh(plane, floor_material, Vector3(0.0, height, -FAR * 0.5))


func _mesh(shape: Mesh, surface: Material, at: Vector3) -> void:
	var item := MeshInstance3D.new()
	item.mesh = shape
	item.material_override = surface
	item.position = at
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(item)
