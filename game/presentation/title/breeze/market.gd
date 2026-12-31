extends "res://presentation/title/breeze/vista.gd"

## 京师天桥, looking north past the night stalls towards the palace.
const Props := preload("res://presentation/title/breeze/market_props.gd")
const CITY := preload("res://assets/textures/title/tianqiao.png")
const ROAD := preload("res://presentation/title/breeze/paving.gdshader")
const PALACE := preload("res://presentation/title/breeze/palace.gdshader")
const LIGHTS := preload("res://presentation/title/breeze/sky_lanterns.gdshader")
const INTERVAL := 9.6
const BLOCKS := 8
const LENGTH := BLOCKS * INTERVAL
const HORIZON := 64.0
const POST := Vector2(3.52, 2.0)
const STALL := Vector2(3.74, 3.85)
var _stalls: Array[Props.Prop] = []
var _addresses: Array[float] = []
var _sky_lights := ShaderMaterial.new()


func _init() -> void:
	build(CITY, ROAD, 0.0, PALACE)
	_sky_material.set_shader_parameter("horizon", HORIZON)
	floor_material.set_shader_parameter("interval", INTERVAL)
	floor_material.set_shader_parameter("post", POST)
	floor_material.set_shader_parameter("stall", STALL)
	floor_material.set_shader_parameter("hook", Props.HOOK.x)
	for i: int in BLOCKS:
		for side: float in [1.0, -1.0]:
			var start := POST.y + INTERVAL * (i + (0.0 if side > 0.0 else 0.5))
			_add(&"lantern", start, side * POST.x)
			var kind := &"buns" if (i % 2 == 0) == (side > 0.0) else &"wares"
			_add(kind, start + STALL.y, side * STALL.x)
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
		var depth := fposmod(_addresses[i] - progress + 6.0, LENGTH) - 6.0
		var prop := _stalls[i]
		# Every stall keeps its footprint on the paving. Recycle it behind
		# the camera, beyond the last row obscured by the palace haze.
		prop.visible = depth > -3.0 and depth < HORIZON + 3.0
		if prop.visible:
			prop.position.z = -depth
			prop.sway(seconds, depth)
