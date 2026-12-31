extends Node3D

## A distant painting meets the moving surface below it. Both use the same
## view from the original eye, so the shoreline stays put when the camera sways.
const Meadow := preload("res://presentation/title/breeze/meadow.gd")
const ASPECT := 16.0 / 9.0
const FAR := 74.0
const PANORAMA := preload("res://presentation/title/breeze/panorama.gdshader")
var floor_material := ShaderMaterial.new()
var _sky_material := ShaderMaterial.new()


func frame_sky(width: float) -> void:
	_sky_material.set_shader_parameter("spread", width)
	floor_material.set_shader_parameter("spread", width)


func build(painting: Texture2D, surface: Shader, height: float, backdrop: Shader = PANORAMA) -> void:
	var sky := QuadMesh.new()
	sky.size = Vector2(2.1 * ASPECT, 1.0) * FAR / Meadow.FOCAL
	_sky_material.shader = backdrop
	_mesh(sky, _sky_material, Meadow.EYE + Vector3.FORWARD * FAR)
	var plane := PlaneMesh.new()
	plane.size = Vector2(sky.size.x, FAR)
	floor_material.shader = surface
	for mat: ShaderMaterial in [_sky_material, floor_material]:
		mat.set_shader_parameter("painting", painting)
		mat.set_shader_parameter("eye", Meadow.EYE)
		mat.set_shader_parameter("focal_length", Meadow.FOCAL)
	_mesh(plane, floor_material, Vector3(0.0, height, -FAR * 0.5))


func _mesh(shape: Mesh, surface: Material, at: Vector3) -> void:
	var item := MeshInstance3D.new()
	item.mesh = shape
	item.material_override = surface
	item.position = at
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(item)
