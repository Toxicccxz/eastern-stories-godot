extends "res://presentation/title/breeze/vista.gd"

## 京师天桥, looking north past the night stalls towards the palace.
const Props := preload("res://presentation/title/breeze/market_props.gd")
const CITY := preload("res://assets/textures/title/tianqiao.png")
const ROAD := preload("res://presentation/title/breeze/paving.gdshader")
const LIGHTS := preload("res://presentation/title/breeze/sky_lanterns.gdshader")
const INTERVAL := 9.6
const LENGTH := 4.0 * INTERVAL
var _stalls: Array[Props.Prop] = []
var _addresses: Array[float] = []
var _sky_lights := ShaderMaterial.new()


func _init() -> void:
	build(CITY, ROAD, 0.0)
	for i: int in 4:
		for side: float in [1.0, -1.0]:
			var start := INTERVAL * i + (2.0 if side > 0.0 else 6.8)
			_add(&"lantern", start, side * 3.52)
			var kind := &"buns" if (i % 2 == 0) == (side > 0.0) else &"wares"
			_add(kind, start + 3.85, side * 3.74)
	_sky_lights.shader = LIGHTS
	var sky := QuadMesh.new()
	sky.size = Vector2(ASPECT, 0.46) * 48.0 / Meadow.FOCAL
	_mesh(sky, _sky_lights, Meadow.EYE + Vector3(0.0, sky.size.y * 0.63, -48.0))


func _add(kind: StringName, address: float, across: float) -> void:
	var prop := Props.make(kind, 594 + _stalls.size())
	prop.position.x = across
	if across < 0.0:
		prop.rotation.y = PI
	_stalls.append(prop)
	_addresses.append(address)
	add_child(prop)


func drift(seconds: float, distance: float) -> void:
	var progress := fposmod(distance, LENGTH)
	floor_material.set_shader_parameter("travel", progress)
	_sky_lights.set_shader_parameter("seconds", seconds)
	for i: int in _stalls.size():
		var depth := fposmod(_addresses[i] - progress + 3.0, LENGTH) - 3.0
		var prop := _stalls[i]
		prop.visible = depth > -2.5 and depth < 23.0
		if prop.visible:
			# Perspective compresses the last stalls into the painted shop fronts.
			prop.position.z = -depth
			prop.scale = Vector3.ONE * maxf(0.001, 1.0 - smoothstep(14.0, 23.0, depth))
			prop.sway(seconds)
