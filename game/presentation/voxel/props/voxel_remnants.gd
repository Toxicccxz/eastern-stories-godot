extends RefCounted

## Fragments drawn in the furnishing's own footprint, including the loose ends.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")


static func bucket(s: Shapes, root: Node3D, data: Dictionary, w: float, d: float) -> void:
	var wood := s.color(String(data.get("wood", "936040")))
	var iron := String(data.get("iron", "50514b"))
	var rope := String(data.get("rope", "c09a5c"))
	var wet := wood.darkened(0.48).to_html(false)
	var bare := wood.lightened(0.29).to_html(false)
	var saved := s.frame
	var floor_frame := saved.scaled_local(Vector3(w, minf(w, d), d))
	var tub := floor_frame.translated_local(Vector3(-0.113, 0, -0.095))
	# A hollow tub. The two staves carrying the handle pins stand proud.
	const RIM := [0.16, 0.25, 0.48, 0.61, 0.51, 0.49, 0.53, 0.41, 0.46, 0.64, 0.50, 0.34]
	for i: int in RIM.size():
		var h: float = RIM[i]
		var angle := TAU * i / RIM.size()
		s.frame = tub.rotated_local(Vector3.UP, angle).translated_local(Vector3.BACK * 0.262)
		var timber := wood.darkened((3 * i % 5) * 0.057).to_html(false)
		s.box(root, Vector3(0, h * 0.5, 0), Vector3(0.146, h, 0.062), timber)
		s.box(root, Vector3(0, 0.046, 0.002), Vector3(0.147, 0.11, 0.067), wet)
		s.box(root, Vector3(0, h, 0), Vector3(0.143, 0.018, 0.06), bare)
		if h < 0.43:
			# Splits follow the grain, showing the pale heart of the stave.
			s.box(root, Vector3(-0.045, h + 0.03, 0), Vector3(0.046, 0.082, 0.053), timber)
			s.box(root, Vector3(-0.036, h + 0.069, 0), Vector3(0.023, 0.063, 0.035), bare)
		if i in [3, 9]:
			s.box(root, Vector3(0, h - 0.064, 0.033), Vector3(0.086, 0.093, 0.034), iron)
			s.box(root, Vector3(0, h - 0.064, 0.056), Vector3(0.04, 0.043, 0.029), "a87948")
		var band := "854b30" if i in [2, 10] else iron
		s.box(root, Vector3(0, 0.114, 0.04), Vector3(0.168, 0.055, 0.024), band)
		if h > 0.35:
			s.box(root, Vector3(0, 0.364, 0.04), Vector3(0.168, 0.047, 0.024), band)
	# The torn ends of the upper hoop hang across the gap.
	s.frame = tub
	s.tilted_box(root, Vector3(-0.197, 0.333, 0.245), Vector3(0.141, 0.049, 0.026), iron, Vector3(0, -0.47, -0.49))
	s.tilted_box(root, Vector3(0.187, 0.307, 0.232), Vector3(0.154, 0.047, 0.027), "854b30", Vector3(0, 0.52, 0.83))
	s.box(root, Vector3(0, 0.035, 0), Vector3(0.39, 0.078, 0.388), wet)
	s.box(root, Vector3(0, 0.034, 0), Vector3(0.47, 0.077, 0.258), wet)
	s.box(root, Vector3(0, 0.034, 0), Vector3(0.26, 0.076, 0.47), wet)
	s.frame = floor_frame
	_coil(s, root, rope)
	s.tilted_box(root, Vector3(-0.334, 0.033, 0.263), Vector3(0.099, 0.052, 0.311), wood.to_html(false), Vector3(0, 0.42, 0.067))
	s.tilted_box(root, Vector3(-0.424, 0.021, 0.247), Vector3(0.034, 0.039, 0.135), bare, Vector3(0, 0.19, 0))
	s.frame = saved


## A loose spiral of hemp in the mud. The outer turn runs out into three frayed ends.
static func _coil(s: Shapes, root: Node3D, rope: String) -> void:
	var shade := s.color(rope).darkened(0.24).to_html(false)
	for i: int in 27:
		var a := (i - 26) * TAU / 12.0
		var r := 0.055 + i * 0.0049
		var at := Vector3(0.228 - sin(a) * r, 0.04 + 0.007 * cos(a * 2), 0.252 + cos(a) * r)
		s.tilted_box(root, at, Vector3(r * 0.59, 0.054, 0.052), shade if i % 3 == 1 else rope, Vector3(0, -a, 0))
	s.tilted_box(root, Vector3(0.095, 0.039, 0.406), Vector3(0.192, 0.052, 0.053), shade, Vector3(0, -0.32, 0))
	for i: int in [-1, 0, 1]:
		s.tilted_box(root, Vector3(-0.074, 0.035, 0.365 + i * 0.026), Vector3(0.17 + i * 0.04, 0.026, 0.022), rope, Vector3(0, -0.17 + i * 0.24, 0))


static func bricks(s: Shapes, root: Node3D, data: Dictionary, w: float, d: float) -> void:
	var colors: Array = data.get("colors", ["736862", "55545a", "8d7971", "675956"])
	var moss := String(data.get("moss", "687843"))
	var base := String(colors.front())
	var dark := String(colors[1 % colors.size()])
	var pale := String(colors[2 % colors.size()])
	var saved := s.frame
	s.frame = saved.scaled_local(Vector3(w, minf(w, d), d))
	var rng := Shapes.spot_rng(root.position, 96)
	if data.get("stubs", false):
		# Two courses still held together by mortar. Candle ends wedged into the seam.
		_brick(s, root, Vector3(-0.209, 0.068, -0.15), Vector3(0, 0.06, 0), base)
		_brick(s, root, Vector3(0.219, 0.068, -0.17), Vector3(0, -0.01, 0), dark)
		_brick(s, root, Vector3(0.094, 0.068, 0.091), Vector3(0, 0.13, 0), base)
		_brick(s, root, Vector3(0.06, 0.217, -0.151), Vector3.ZERO, pale)
		_brick(s, root, Vector3(0.072, 0.216, 0.078), Vector3(0, -0.043, 0), dark, true)
		_brick(s, root, Vector3(-0.294, 0.1, 0.128), Vector3(0, 1.32, 0.19), base, true)
		_stub(s, root, Vector3(-0.067, 0.285, -0.043), 0.123, "c54633")
		_stub(s, root, Vector3(0.075, 0.285, -0.046), 0.246, "f3dcac", true)
		var ember := OmniLight3D.new()
		ember.position = Vector3(0.09, 0.79, -0.04)
		ember.light_color = Color("ff8845")
		ember.omni_range = 4.06
		ember.set_meta("day_energy", 1.12)
		ember.set_meta("night_energy", 1.04)
		ember.set_meta("flicker", 0.12)
		root.add_child(ember)
		_stub(s, root, Vector3(0.208, 0.285, -0.032), 0.075, "e2c490")
		_moss(s, root, Vector3(0.33, 0.143, -0.122), moss)
	else:
		# A slab of masonry tipped on its end against a few loose bricks.
		_brick(s, root, Vector3(-0.162, 0.061, -0.221), Vector3(0, 0.35, 0.05), base)
		_brick(s, root, Vector3(-0.235, 0.067, 0.095), Vector3(0, 1.07, 0), dark)
		_brick(s, root, Vector3(0.197, 0.059, 0.171), Vector3(0, -0.45, 0), pale, true)
		_brick(s, root, Vector3(-0.095, 0.197, -0.069), Vector3(0.08, 0.26, -0.17), String(colors.back()), true)
		_brick(s, root, Vector3(0.199, 0.207, -0.168), Vector3(0, 0.3, -1.06), base, true)
		_moss(s, root, Vector3(-0.186, 0.296, -0.038), moss)
		_moss(s, root, Vector3(-0.313, 0.147, 0.21), moss)
	# A fan of chips, diminishing to flat specks of mortar outside the pile.
	for i: int in 56:
		var angle := rng.randf_range(-1.8, 1.4)
		var spread := pow(rng.randf(), 2.4)
		var p := Vector3(sin(angle), 0, cos(angle)) * (0.31 + spread * 1.56)
		var size := Vector3(0.195, 0.088, 0.122) * (1.0 - 0.76 * spread) * rng.randf_range(0.44, 1.1)
		p.y = 0.055 + minf(0.021, size.y * 0.34)
		var tint := "b1a489" if i % 5 == 0 else String(colors[i % colors.size()])
		s.tilted_box(root, p, size, tint, Vector3(0.11, angle * 1.74, 0.12))
	s.frame = saved


## A fractured brick has a stepped gap over a dark core. Keep the last
## crust of lime on the exposed end when the brick rolls.
static func _brick(s: Shapes, root: Node3D, at: Vector3, angles: Vector3, tint: String, split: bool = false) -> void:
	var saved := s.frame
	s.frame = saved * Transform3D(Basis.from_euler(angles), at)
	if split:
		var edge := s.color(tint).lightened(0.11).to_html(false)
		s.box(root, Vector3.ZERO, Vector3(0.16, 0.094, 0.182), s.color(tint).darkened(0.55).to_html(false))
		for i: int in 4:
			var cut: float = [-0.015, 0.019, -0.008, 0.046][i]
			var z := (i - 1.5) * 0.053
			s.box(root, Vector3(cut * 0.5 - 0.109, 0, z), Vector3(0.2 + cut, 0.149, 0.053), tint)
			var end := 0.16 if i == 3 else 0.206
			s.box(root, Vector3((cut + end + 0.009) * 0.5, -0.007, z), Vector3(end - cut - 0.009, 0.14, 0.053), edge)
	else:
		s.box(root, Vector3.ZERO, Vector3(0.416, 0.149, 0.212), tint)
	if angles.y > 0.19:
		s.box(root, Vector3(-0.145, 0.073, 0.059), Vector3(0.114, 0.026, 0.09), "b5aa92")
		s.box(root, Vector3(-0.172, 0.052, 0.105), Vector3(0.059, 0.057, 0.016), "a49b84")
	elif not split:
		s.box(root, Vector3(0.117, 0.057, 0.106), Vector3(0.153, 0.029, 0.02), "a49b84")
	s.frame = saved


static func _moss(s: Shapes, root: Node3D, at: Vector3, moss: String) -> void:
	var tip := s.color(moss).lightened(0.18).to_html(false)
	s.box(root, at, Vector3(0.136, 0.049, 0.09), moss)
	s.box(root, at + Vector3(-0.034, 0.031, 0.018), Vector3(0.059, 0.048, 0.071), tip)
	s.box(root, at + Vector3(0.059, -0.017, 0.048), Vector3(0.073, 0.055, 0.055), moss)


static func _stub(s: Shapes, root: Node3D, at: Vector3, h: float, wax: String, ember: bool = false) -> void:
	var rim := s.color(wax).lightened(0.26).to_html(false)
	s.box(root, at + Vector3.UP * h * 0.5, Vector3(0.095, h, 0.096), wax)
	s.box(root, at + Vector3(-0.009, 0.013, 0.033), Vector3(0.123, 0.033, 0.141), wax)
	var top := at + Vector3.UP * h
	s.box(root, top + Vector3(-0.034, 0, -0.012), Vector3(0.029, 0.039, 0.082), rim)
	s.box(root, top + Vector3(0.029, -h * 0.36, 0.051), Vector3(0.031, h * 0.78, 0.022), rim)
	s.box(root, top + Vector3(0, 0.002, 0), Vector3(0.046, 0.008, 0.052), "573630")
	s.tilted_box(root, top + Vector3(0.009, 0.026, 0), Vector3(0.016, 0.049, 0.016), "281e1d", Vector3(0, 0, -0.39))
	if ember:
		s.box(root, top + Vector3(0.019, 0.051, 0), Vector3(0.031, 0.027, 0.029), "ec5125:glow")
		s.box(root, at + Vector3(0.014, 0.015, 0.158), Vector3(0.052, 0.025, 0.164), wax)
		s.box(root, at + Vector3(0.014, -0.031, 0.235), Vector3(0.043, 0.11, 0.025), rim)
