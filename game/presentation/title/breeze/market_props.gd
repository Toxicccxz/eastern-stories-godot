extends Node3D

## Foreground pieces of the 京师天桥 night market, facing the street (-X).
## See d/city/bridge.c, street11.c and npc/dumpling_seller.c.
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const HALO := preload("res://presentation/title/breeze/lantern_halo.gdshader")
const STEAM := preload("res://presentation/title/breeze/smoke.gdshader")
const PAPER := "ff4818:glow"
const HEART := "ffac45:glow"
const HOOK := Vector3(-0.904, 2.99, 0)


class Prop extends Node3D:
	var phase: float
	var hanger: Node3D
	var lamp: OmniLight3D
	var steam: ShaderMaterial

	func sway(seconds: float, depth: float) -> void:
		var wind := sin(1.47 * seconds + phase)
		if hanger != null:
			lamp.light_energy = 3.2 * (1.0 - smoothstep(19.0, 27.0, depth))
			lamp.visible = lamp.light_energy > 0.0
			hanger.rotation = Vector3(0.034 * wind, 0.09 * sin(seconds + phase), 0.055 * wind + 0.025 * sin(2.38 * seconds + phase))
		if steam != null:
			steam.set_shader_parameter("seconds", seconds + phase)
			steam.set_shader_parameter("gust", 0.45 + 0.33 * wind)


static func make(kind: StringName, seed_value: int) -> Prop:
	var prop := Prop.new()
	var s := Shapes.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	prop.phase = rng.randf_range(0.0, TAU)
	if kind == &"lantern":
		_post(s, prop, rng)
		_lantern(s, prop)
	else:
		_booth(s, prop, kind == &"buns", rng)
		var vendor := Person.new()
		vendor.configure(PersonLooks.card("city.npc.dumpling_seller" if kind == &"buns" else "city.npc.walker.female"))
		vendor.position = Vector3(1.18, 0, -0.18)
		vendor.rotation.y = -1.22
		vendor.scale = Vector3.ONE * 0.91
		prop.add_child(vendor)
		prop.visibility_changed.connect(func() -> void: vendor.set_process(prop.is_visible_in_tree()))
		if kind == &"buns":
			_steamers(s, prop)
		else:
			_wares(s, prop, rng)
	s.pool_plain_colours()
	s.flush()
	return prop


static func _post(s: Shapes, prop: Prop, rng: RandomNumberGenerator) -> void:
	s.box(prop, Vector3(0, 1.66, 0), Vector3(0.196, 3.32, 0.196), "702b22")
	s.box(prop, Vector3(0, 0.09, 0), Vector3(0.45, 0.18, 0.45), "484252")
	s.box(prop, Vector3(0, 0.28, 0), Vector3(0.34, 0.28, 0.34), "676070")
	for y: float in [0.44, 0.52, 2.63, 3.13]:
		s.box(prop, Vector3(0, y, 0), Vector3(0.235, 0.043, 0.235), "b8773c")
	for i: int in 2:
		var y := 3.23 + 0.12 * i
		var span := 0.46 - i * 0.14
		s.box(prop, Vector3(0, y, 0), Vector3(span, 0.06, span), "423039")
		s.box(prop, Vector3(0, y + 0.052, 0), Vector3(span * 0.7, 0.055, span * 0.7), "ad6437")
	s.box(prop, Vector3(0, 3.47, 0), Vector3(0.084, 0.13, 0.084), "e2a553")
	s.box(prop, Vector3(-0.46, 3.05, 0), Vector3(1.29, 0.135, 0.127), "913023")
	s.box(prop, Vector3(-1.12, 3.05, 0), Vector3(0.09, 0.17, 0.155), "e79543")
	s.tilted_box(prop, Vector3(-0.31, 2.83, 0), Vector3(0.08, 0.664, 0.08), "692523", Vector3(0, 0, 0.88))
	# Torn notices pasted to the front and to either side of the post.
	for i: int in 6:
		var side := i % 3 - 1
		var y := rng.randf_range(0.85, 1.33) + 0.82 * floorf(i / 3.0)
		var at := Vector3(-0.1, y, 0).rotated(Vector3.UP, side * PI * 0.5)
		var tint: String = ["edd192", "e46b4b", "84b8a8", "da8c67", "faca79", "d0d7ae"][i]
		s.tilted_box(prop, at, Vector3(0.008, rng.randf_range(0.22, 0.39), 0.132), tint, Vector3(rng.randf_range(-0.14, 0.14), side * PI * 0.5, 0))


static func _lantern(s: Shapes, prop: Prop) -> void:
	var hook := Node3D.new()
	hook.position = HOOK
	hook.set_meta("light_fixture", true)
	prop.add_child(hook)
	prop.hanger = hook
	var mid := Vector3(0, -0.485, 0)
	s.box(hook, Vector3(0, -0.106, 0), Vector3(0.022, 0.227, 0.022), "b97730")
	# Eight folded paper panels around a warm silk waist.
	for angle: float in [0.0, PI * 0.25]:
		var turn := Vector3(0, angle, 0)
		s.tilted_box(hook, mid, Vector3(0.302, 0.514, 0.302), PAPER, turn)
		s.tilted_box(hook, mid, Vector3(0.35, 0.406, 0.35), PAPER, turn)
		s.tilted_box(hook, mid, Vector3(0.364, 0.218, 0.364), HEART, turn)
	for i: int in 8:
		var angle := TAU * i / 8.0
		var at := mid + Vector3(0, 0, 0.238).rotated(Vector3.UP, angle)
		s.tilted_box(hook, at, Vector3(0.018, 0.434, 0.04), "a52715", Vector3(0, angle, 0))
		for y: float in [-0.19, 0.19]:
			s.box(hook, at + Vector3.UP * y, Vector3(0.022, 0.02, 0.022), HEART)
	for side: float in [-1.0, 1.0]:
		s.box(hook, mid + Vector3.UP * side * 0.264, Vector3(0.384, 0.054, 0.384), "5f2020")
		s.box(hook, mid + Vector3.UP * side * 0.231, Vector3(0.398, 0.017, 0.398), "e79743")
		s.box(hook, mid + Vector3.UP * side * 0.299, Vector3(0.222, 0.045, 0.222), "bd6432")
	s.box(hook, mid + Vector3.DOWN * 0.342, Vector3(0.075, 0.072, 0.075), HEART)
	for i: int in 5:
		var dx := float(i - 2)
		s.tilted_box(hook, mid + Vector3(dx * 0.021, -0.481, 0), Vector3(0.021, 0.247 - absf(dx) * 0.026, 0.049), "b81e13" if i % 2 else PAPER, Vector3(0, 0, 0.045 * dx))
	var lamp := OmniLight3D.new()
	lamp.position = mid
	lamp.light_color = Color("ff9948")
	prop.lamp = lamp
	lamp.omni_range = 5.3
	lamp.omni_attenuation = 1.28
	hook.add_child(lamp)
	var glow := ShaderMaterial.new()
	glow.shader = HALO
	_billboard(hook, mid, Vector2(2.18, 2.18), glow)


static func _billboard(parent: Node3D, at: Vector3, span: Vector2, mat: ShaderMaterial) -> void:
	var quad := QuadMesh.new()
	quad.size = span
	var face := MeshInstance3D.new()
	face.mesh = quad
	face.material_override = mat
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.position = at
	parent.add_child(face)


static func _booth(s: Shapes, prop: Prop, buns: bool, rng: RandomNumberGenerator) -> void:
	var cloth := "bb4731" if buns else "277375"
	var trim := "edb957"
	var wood := "66342b"
	for side: float in [-1.0, 1.0]:
		for x: float in [0.13, 1.24]:
			s.box(prop, Vector3(x, 1.063, 0.962 * side), Vector3(0.074, 2.126, 0.074), wood)
		s.box(prop, Vector3(0.685, 0.27, side * 0.962), Vector3(1.124, 0.079, 0.064), wood)
		s.box(prop, Vector3(0.685, 2.056, side * 0.962), Vector3(1.384, 0.075, 0.07), "985338")
		s.tilted_box(prop, Vector3(0.345, 1.858, side * 0.962), Vector3(0.054, 0.605, 0.053), wood, Vector3(0, 0, -0.83))
	s.box(prop, Vector3(0.49, 0.81, 0), Vector3(0.94, 0.12, 2.07), "ab6744")
	s.box(prop, Vector3(0.152, 0.46, 0), Vector3(0.04, 0.587, 1.88), "583027")
	s.box(prop, Vector3(0.042, 0.706, 0), Vector3(0.03, 0.307, 1.77), cloth)
	s.box(prop, Vector3(0.036, 0.59, 0), Vector3(0.038, 0.024, 1.79), trim)
	# Sloping canvas awning sewn in strips with a gold-edged valance.
	for i: int in 9:
		var z := (i - 4) * 0.244
		var shade := Shapes.tinted(cloth, rng, 0.065)
		s.tilted_box(prop, Vector3(0.363, 2.185, z), Vector3(1.01, 0.057, 0.244), shade, Vector3(0, 0, 0.32))
		s.tilted_box(prop, Vector3(1.117, 2.19, z), Vector3(0.665, 0.056, 0.244), shade, Vector3(0, 0, -0.5))
		var drop := rng.randf_range(0.193, 0.232)
		s.box(prop, Vector3(-0.104, 2.038 - drop * 0.5, z), Vector3(0.052, drop, 0.242), shade)
		s.box(prop, Vector3(-0.112, 2.077 - drop, z), Vector3(0.056, 0.021, 0.242), trim)
	s.box(prop, Vector3(0.838, 2.35, 0), Vector3(0.087, 0.062, 2.24), trim)
	# Small paper lamps under the eaves. Only the street lamps cast light.
	for side: float in [-1.0, 1.0]:
		var lamp := Vector3(0.47, 1.776, side * 0.958)
		s.box(prop, lamp + Vector3.UP * 0.202, Vector3(0.017, 0.219, 0.017), wood)
		s.box(prop, lamp, Vector3(0.19, 0.238, 0.19), HEART)
		for y: float in [-0.129, 0.129]:
			s.box(prop, lamp + Vector3.UP * y, Vector3(0.216, 0.03, 0.216), "8c2920")
		s.box(prop, lamp + Vector3.DOWN * 0.213, Vector3(0.032, 0.14, 0.032), PAPER)


static func _steamers(s: Shapes, prop: Prop) -> void:
	for i: int in 3:
		var z := (i - 1) * 0.578
		var layers: int = [2, 1, 3][i]
		for layer: int in layers:
			var at := Vector3(0.39, 0.94 + 0.144 * layer, z)
			for yaw: float in [0.0, PI * 0.25]:
				s.tilted_box(prop, at, Vector3(0.376, 0.13, 0.376), "d89855", Vector3(0, yaw, 0))
				s.tilted_box(prop, at + Vector3.UP * 0.061, Vector3(0.39, 0.023, 0.39), "ffcb75", Vector3(0, yaw, 0))
		for j: int in 7:
			var offset := Vector3.ZERO if j == 0 else Vector3.RIGHT.rotated(Vector3.UP, TAU * j / 6.0) * 0.133
			var bun := Vector3(0.39, 0.9 + 0.144 * layers, z) + offset
			s.box(prop, bun, Vector3(0.107, 0.072, 0.107), "fff1d6")
			s.box(prop, bun + Vector3.UP * 0.042, Vector3(0.067, 0.029, 0.064), "fff7de")
	prop.steam = ShaderMaterial.new()
	prop.steam.shader = STEAM
	_billboard(prop, Vector3(0.344, 1.625, 0.586), Vector2(0.72, 0.566), prop.steam)


static func _wares(s: Shapes, prop: Prop, rng: RandomNumberGenerator) -> void:
	for i: int in 5:
		var z := (i - 2) * 0.396
		var shade: String = ["68b6ae", "f0cb97", "cb5341", "99d4be", "5873a1"][i]
		var h := rng.randf_range(0.155, 0.345)
		s.box(prop, Vector3(0.762, 0.87 + h * 0.5, z), Vector3(0.265, h, 0.266), shade)
		s.box(prop, Vector3(0.762, 0.91 + h, z), Vector3(0.13, 0.106, 0.13), shade)
		s.box(prop, Vector3(0.762, 0.975 + h, z), Vector3(0.17, 0.034, 0.17), "dc9743")
		s.box(prop, Vector3(0.762, 1.024 + h, z), Vector3(0.103, 0.064, 0.103), "91352d")
		# Little lacquer cases and their golden clasps.
		s.box(prop, Vector3(0.265, 0.95, z), Vector3(0.302, 0.158, 0.31), "973832")
		s.box(prop, Vector3(0.265, 1.01, z), Vector3(0.316, 0.034, 0.323), shade)
		s.box(prop, Vector3(0.105, 0.969, z), Vector3(0.022, 0.066, 0.052), "eca746")
