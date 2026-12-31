extends Node3D

## A palm growing hot, then a single wisp. The scene clock can stop or skip
## forward at any time, so no particle emitter or independent timer here.
var _glow := StandardMaterial3D.new()
var _lamp: OmniLight3D
var _steam: Array[MeshInstance3D] = []


func _init() -> void:
	name = "Palm"
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_chip(_glow, Vector3(0.19, 0.16, 0.19))
	if GraphicsQuality.stage_lights():
		_lamp = OmniLight3D.new()
		_lamp.set_meta(&"own_energy", true)
		_lamp.light_color = Color("ff4c1d")
		_lamp.omni_range = 1.02
		_lamp.position.y = 0.16
		add_child(_lamp)
	var mist := StandardMaterial3D.new()
	mist.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist.albedo_color = Color(0.94, 0.96, 1.0, 0.45)
	for i: int in 10:
		_steam.append(_chip(mist, Vector3(0.08, 0.14, 0.08)))


func show_heat(heat: float, since: float, drift: float) -> void:
	_glow.albedo_color = Color(1.0, 0.21 + 0.17 * heat, 0.09, heat)
	if _lamp != null:
		_lamp.light_energy = 2.25 * heat
	for i: int in _steam.size():
		var chip: MeshInstance3D = _steam[i]
		var u: float = (since - 0.012 * i) / 0.19
		chip.visible = u > 0.0 and u < 1.0
		if chip.visible:
			var curl := 0.09 * sin(u * 8.0 + since * 17.0)
			chip.position = Vector3(drift * (0.54 * u + curl), 0.10 + u * 1.25, u * 0.15)
			chip.rotation.z = 0.5 * sin(u * 9.0)
			chip.scale = Vector3.ONE * sin(PI * u) * (0.9 + 0.3 * (i % 3))


func _chip(material: Material, dimensions: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dimensions
	box.material = material
	part.mesh = box
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part
