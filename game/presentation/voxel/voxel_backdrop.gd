class_name VoxelBackdrop
extends MeshInstance3D

## 战斗观感 A (DECISIONS「战斗观感 A」): the map as the backdrop of a show fought where it stands.
## One pass over the screen (backdrop_veil.gdshader): the map dims away from the show's middle
## (hold()), nothing round the fighters, a brush-stroke ring lies on the ground round them
## (set_ring(), ring_drawn, ring_wave, ring_glow) and they stand in a thin light rim (set_rim()). `amount` 0 .. 1 brings all of it in (0: not
## drawn at all). It lays colour over the picture and copies nothing of it, so the map's
## see-through things (rain, water, smoke) show as they are. It is drawn after them; the names and
## the fighters' effects over it draw later still (OVER_BACKDROP).
## Presentation only: nothing of the map, a body or a rule changes.

const SHADER: Shader = preload("res://presentation/voxel/shaders/backdrop_veil.gdshader")
## What must show over the backdrop (a name over a head, an afterimage, a parry's arc) draws at
## this priority among the see-through things; the backdrop just under it.
const OVER_BACKDROP: int = Material.RENDER_PRIORITY_MAX

var amount: float = 0.0:
	set(value):
		amount = clampf(value, 0.0, 1.0)
		visible = amount > 0.001
		_material.set_shader_parameter("amount", amount)

## How much of the ring's stroke is drawn (0 .. 1, from its start round to its end).
var ring_drawn: float = 0.0:
	set(value):
		ring_drawn = clampf(value, 0.0, 1.0)
		_material.set_shader_parameter("ring_drawn", ring_drawn)

## A ripple going out from the ring (0: none; 0 → 1 as it goes).
var ring_wave: float = 0.0:
	set(value):
		ring_wave = clampf(value, 0.0, 1.0)
		_material.set_shader_parameter("ring_wave", ring_wave)

## The ring lit (0 .. 1) in its look's glow colour.
var ring_glow: float = 0.0:
	set(value):
		ring_glow = clampf(value, 0.0, 1.0)
		_material.set_shader_parameter("ring_glow", ring_glow)

var _material := ShaderMaterial.new()
var _press_tween: Tween
var _look_tween: Tween


func _init() -> void:
	name = "Backdrop"
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	mesh = quad
	# The quad covers the screen from any camera (its vertices are placed in clip space).
	extra_cull_margin = 16384.0
	_material.shader = SHADER
	_material.render_priority = OVER_BACKDROP - 2
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false
	set_look({})
	_material.set_shader_parameter("amount", 0.0)
	_material.set_shader_parameter("draw_in", 0.0)


## The show's space: its middle on the ground (world) and its turn; the map is as it is within
## `inner` of the middle and fully dimmed beyond `outer` (units).
func hold(centre: Vector3, turn: float, inner: float, outer: float) -> void:
	_material.set_shader_parameter("centre", centre)
	_material.set_shader_parameter("turn", turn)
	_material.set_shader_parameter("inner", inner)
	_material.set_shader_parameter("outer", maxf(outer, inner + 0.1))


## The ring's shape: `radius` (0: none), and battle_stage.json's `ring` (width, gap, grain, ink,
## specks), `seed` the place's (the same place, the same stroke).
func set_ring(radius: float, ring: Dictionary, seed: float) -> void:
	_material.set_shader_parameter("ring_radius", radius)
	_material.set_shader_parameter("ring_width", float(ring.get("width", 0.2)))
	_material.set_shader_parameter("ring_gap", float(ring.get("gap", 0.5)))
	_material.set_shader_parameter("grain", float(ring.get("grain", 0.0)))
	_material.set_shader_parameter("ink", float(ring.get("ink", 1.0)))
	_material.set_shader_parameter("specks", float(ring.get("specks", 0.0)))
	_material.set_shader_parameter("ring_seed", seed)


## The fighters' rim: what stands within `half` (units across and deep, in the show's frame) of
## the middle takes a light edge `px` wide (pixels of a 1080-line picture); zero: none.
func set_rim(half: Vector2, px: float, apart: float = 0.0) -> void:
	_material.set_shader_parameter("rim_apart", apart)
	_material.set_shader_parameter("rim_half", half)
	_material.set_shader_parameter("rim_px", px)


## The look (a mode's `backdrop`: colour, strength, corners; its ring's `ink`, `glow`, the rim's
## colour and the ground's `specks` colours), over `seconds` (0: at once).
func set_look(look: Dictionary, seconds: float = 0.0) -> void:
	if _look_tween != null and _look_tween.is_valid():
		_look_tween.kill()
	var values: Dictionary = {
		# Colors, so the engine turns the authored sRGB into linear (source_color).
		"veil_colour": Color(String(look.get("colour", "0d0d10"))),
		"veil_strength": float(look.get("strength", 0.35)),
		"corners": float(look.get("corners", 0.3)),
		"ring_colour": Color(String(look.get("ink", "0b0b0ddb"))),
		"ring_glow_colour": Color(String(look.get("glow", "ffd08a"))),
		"speck_colour": Color(String(look.get("specks", "8a7a3ce0"))),
		"rim_colour": Color(String(look.get("rim", "fff0cc00"))),
	}
	if seconds <= 0.0 or not is_inside_tree():
		for key: String in values:
			_material.set_shader_parameter(key, values[key])
		return
	_look_tween = create_tween().set_parallel(true)
	for key: String in values:
		var from: Variant = _material.get_shader_parameter(key)
		_look_tween.tween_method(func(value: Variant) -> void: _material.set_shader_parameter(key, value), from, values[key], seconds)


## 战斗观感 B: the veil drawn in to the ring's edge by `share` (0: where hold() put it) over `seconds`.
func press(share: float, seconds: float = 0.0) -> void:
	if _press_tween != null and _press_tween.is_valid():
		_press_tween.kill()
	if seconds <= 0.0 or not is_inside_tree():
		_material.set_shader_parameter("draw_in", clampf(share, 0.0, 1.0))
		return
	_press_tween = create_tween()
	_press_tween.tween_method(func(value: float) -> void: _material.set_shader_parameter("draw_in", value), float(_material.get_shader_parameter("draw_in")), clampf(share, 0.0, 1.0), seconds)


## A shader value now (tests).
func parameter(key: String) -> Variant:
	return _material.get_shader_parameter(key)
