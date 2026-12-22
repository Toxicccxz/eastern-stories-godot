extends MultiMeshInstance3D

## A pot hung between two stakes. All the moving light, from charcoal
## cracks to the cinders lifted by the draught, shares one shadowless batch.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Tableware = preload("res://presentation/voxel/props/voxel_tableware.gd")
const COALS := 16
const FLAMES := 7
const SPARKS := 11
const BUBBLES := 5
var _air: VoxelAmbience
var _count := 0
var _last := -1.0


func build(s: Shapes, air: VoxelAmbience, span: float, reach: float) -> void:
	name = "Cookfire"
	_air = air
	scale = Vector3.ONE * span
	s.compact[self] = true
	# Patchy bank of clinker and pale wood ash extends downwind beyond
	# the hearth's ring. Only flecks at ground level, never a second rim.
	var rng := Shapes.spot_rng(get_parent_node_3d().position, 61)
	var shades := ["372927", "503531", "634236", "845a44", "937358", "aa8a68"]
	for x: int in range(-13, 18):
		for z: int in range(-12, 13):
			var p := Vector3(x * 0.125, 0.021, z * 0.125)
			var spread := Vector2(p.x * (0.68 if x > 0 else 0.9), p.z + p.x * 0.18).length()
			var ash := spread + rng.randf_range(-0.28, 0.31)
			if ash > 1.27 or (ash > 0.83 and rng.randf() < 0.56):
				continue
			var shade := clampi(int(ash * 4.2), 0, 5)
			s.box(self, p, Vector3(0.125, 0.041, 0.125), shades[shade])
			if rng.randf() < 0.1:
				s.box(self, p + Vector3.UP * 0.042, Vector3(0.094, 0.056, 0.083), "c5b197" if x % 3 else "34282a")
	_hearth(s)
	_kettle(s)
	Tableware.steam(self, Vector3(0, 1.055, 0.084), 0.93, 1.51)
	# Flame on either side of the pot. The opposite bank of coals fills
	# the shadow of each upright instead of projecting two black stripes.
	for side: int in [-1, 1]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0.09 * side, 0.655, 0.44 * side)
		lamp.omni_range = reach
		lamp.light_color = Color("ff9948")
		lamp.set_meta("day_energy", 0.52)
		lamp.set_meta("night_energy", 1.72)
		lamp.set_meta("flicker", 0.2)
		add_child(lamp)
	var heat := StandardMaterial3D.new()
	heat.vertex_color_use_as_albedo = true
	heat.emission_enabled = true
	heat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	heat.emission = Color.WHITE
	heat.emission_energy_multiplier = 1.26
	material_override = heat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = s.cube
	multimesh.instance_count = COALS + FLAMES * 3 + SPARKS + BUBBLES
	multimesh.custom_aabb = AABB(Vector3(-2.4, 0, -2.4), Vector3(4.8, 2.85, 4.8))
	_pose(0.0, Vector3.ZERO)


func _hearth(s: Shapes) -> void:
	# Flat fieldstones with chipped shoulders. Ash between them, split ends
	# of firewood protruding from beneath the soot-blackened upper pair.
	s.box(self, Vector3.UP * 0.048, Vector3(0.74, 0.093, 0.74), "322527")
	for i: int in 12:
		var angle := TAU * i / 12.0
		var rim := Vector3(sin(angle), 0, cos(angle)) * 0.405
		var h := 0.128 + 0.028 * (i * 5 % 4)
		var turn := Vector3(0, angle, 0)
		s.tilted_box(self, rim + Vector3.UP * h * 0.5, Vector3(0.205, h, 0.163), ["5d4b43", "665749", "473c38"][i % 3], turn)
		s.tilted_box(self, rim + Vector3.UP * h, Vector3(0.145, 0.055, 0.135), ["968370", "857365", "6e6054"][i % 3], turn)
	for side: int in [-1, 1]:
		s.box(self, Vector3(0.136 * side, 0.133, 0), Vector3(0.129, 0.115, 0.735), "402a21")
		s.box(self, Vector3(0, 0.231, 0.142 * side), Vector3(0.722, 0.105, 0.105), "2b2123")
		for end: int in [-1, 1]:
			s.box(self, Vector3(0.136 * side, 0.134, end * 0.37), Vector3(0.097, 0.082, 0.019), "a0693f")
			s.box(self, Vector3(end * 0.36, 0.234, 0.142 * side), Vector3(0.025, 0.079, 0.076), "6f4230")


func _kettle(s: Shapes) -> void:
	s.box(self, Vector3.UP * 1.605, Vector3(1.0, 0.078, 0.072), "634132")
	for side: int in [-1, 1]:
		var post := Vector3.RIGHT * side * 0.434
		s.box(self, post + Vector3.UP * 0.864, Vector3(0.085, 1.728, 0.085), "543329")
		s.box(self, post + Vector3.UP * 1.733, Vector3(0.071, 0.012, 0.071), "c18b54")
		for i: int in 3:
			s.box(self, post + Vector3.UP * (1.563 + i * 0.039), Vector3(0.111, 0.032, 0.113), "c19259" if i % 2 else "92623b")
		# The iron bail joins the pot lugs to a hook at the rail.
		s.box(self, Vector3(0.329 * side, 1.002, 0), Vector3(0.11, 0.074, 0.11), "635143")
		s.tilted_box(self, Vector3(0.168 * side, 1.243, 0), Vector3(0.032, 0.556, 0.032), "403437", Vector3(0, 0, side * 0.624))
	s.box(self, Vector3.UP * 1.541, Vector3(0.062, 0.234, 0.094), "242126")
	s.box(self, Vector3(0, 1.47, 0.051), Vector3(0.081, 0.043, 0.021), "a57845")
	# Stepped iron belly, copper glints at the lip and a broth of roots and greens.
	for row: Array in [
			[0.728, 0.067, 0.19, "271e22"], [0.79, 0.062, 0.252, "352629"],
			[0.866, 0.1, 0.29, "32282a"], [0.952, 0.078, 0.306, "453b39"],
			[1.007, 0.042, 0.32, "685146"], [1.037, 0.026, 0.321, "b69264"],
			[1.047, 0.018, 0.286, "281e1f"], [1.056, 0.011, 0.252, "c56f29:gloss"]]:
		var radius: float = row[2]
		s.box(self, Vector3.UP * row[0], Vector3(radius * 2.0 - 0.152, row[1], radius * 2.0), row[3])
		for side: int in [-1, 1]:
			s.box(self, Vector3(side * (radius - 0.038), row[0], 0), Vector3(0.076, row[1], radius * 2.0 - 0.152), row[3])
	for i: int in 7:
		var point := Vector3(0.14 + 0.043 * (i % 2), 1.062, 0).rotated(Vector3.UP, i * 2.4)
		s.tilted_box(self, point, Vector3(0.083, 0.04, 0.072), ["ebcf95", "8eac48", "de5626"][i % 3], Vector3(0.2, i * 0.71, 0))


func _process(_delta: float) -> void:
	if not is_instance_valid(_air) or not _air.is_inside_tree() or not is_visible_in_tree():
		return
	if _air._watching and not _air._seen(_air.to_local(global_position), 2.85):
		return
	var frame := floorf(_air.clock * 30.0)
	if frame == _last:
		return
	_last = frame
	var breeze := Vector3(_air.wind_heading.x, 0, _air.wind_heading.y)
	var local := global_basis.orthonormalized().inverse() * _air.global_basis.orthonormalized() * breeze
	_pose(frame / 30.0, local * (0.28 + _air.wind_blow))


func _pose(t: float, wind: Vector3) -> void:
	_count = 0
	for i: int in COALS:
		var pulse := smoothstep(-0.4, 0.98, sin(t * 1.64 + i * 3.8) + 0.29 * sin(5.7 * t + i))
		var at := Vector3((i % 8 - 3.5) * 0.083, 0.285, 0.142 if i < 8 else -0.142)
		_block(at, Vector3(0.065, 0.018, 0.072), Color("50251b").lerp(Color("ff7420"), pulse))
	# Each short tongue flares up in steps. The upper tier follows the lower
	# one with a small delay, leaning out past the kettle rather than through it.
	for i: int in FLAMES:
		var outward := Vector3(sin(i * 2.4), 0, cos(i * 2.4))
		var foot := outward * (0.29 if i % 2 else 0.19) + Vector3.UP * 0.18
		var phase := t * (8.0 + i * 0.71) + i * 2.87
		var h := 0.386 + 0.113 * sin(phase) + 0.068 * sin(phase * 1.93)
		var lean := outward * (0.06 + 0.034 * sin(phase - 0.9)) + wind * 0.086
		_block(foot + Vector3.UP * h * 0.22, Vector3(0.176, h * 0.45, 0.16), Color("ffac36"))
		_block(foot + Vector3.UP * h * 0.59 + lean * 0.45, Vector3(0.123, h * 0.36, 0.119), Color("ff6923"))
		_block(foot + Vector3.UP * h * 0.866 + lean, Vector3(0.073, h * 0.27, 0.061), Color("e83610"))
	for i: int in SPARKS:
		var life := fposmod(t * (0.39 + 0.036 * i) + 0.619 * i, 1.0)
		if life > 0.69:
			continue
		var u := life / 0.69
		var rise := (1.3 + 0.27 * (i % 4)) * u * (1.56 - 0.56 * u)
		# Cinders curl around the belly, then the wind carries them away.
		var angle := (i % FLAMES) * 2.4
		var side := Vector3(sin(angle), 0, cos(angle))
		var radius := 0.267 + 0.194 * smoothstep(0.0, 0.35, rise) + 0.033 * sin(i + t * 4.3)
		var at := side * radius + Vector3.UP * (0.34 + rise)
		var spark := Vector3(0.035, 0.059, 0.032) * (1.0 - smoothstep(0.53, 1.0, u))
		var drift := wind * u * u * 1.48 * smoothstep(0.76, 1.42, rise)
		_block(at + drift, spark, Color("ffdf76").lerp(Color("e44415"), u))
	for i: int in BUBBLES:
		var u := fposmod(t * (1.7 + 0.236 * i) + 0.76 * i, 1.0)
		var at := Vector3(0.094, 1.058, 0).rotated(Vector3.UP, i * 2.4)
		_block(at, Vector3.ONE * (0.049 * u), Color("ffcf78"))
	multimesh.visible_instance_count = _count


func _block(at: Vector3, size: Vector3, tint: Color) -> void:
	if size.x < 0.005:
		return
	multimesh.set_instance_transform(_count, Transform3D(Basis.from_scale(size), at))
	multimesh.set_instance_color(_count, tint.srgb_to_linear())
	_count += 1
