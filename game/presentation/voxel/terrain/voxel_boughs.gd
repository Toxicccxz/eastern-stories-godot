extends RefCounted

## An old tree leaning over a lane. One irregular fan per bough, with dark
## undersides, lit buds and gaps between sprays. A whole fan sways on the
## existing wind, while VoxelLeafFall carries loose petals down to the street.
const BARK := ["382225", "45252a", "5a3531", "714438", "875542"]
const MOSS := ["1f4637", "296045", "4e793c", "74943c", "a3ba45"]
const FORKS: Array[Vector4] = [
	Vector4(-1.55, 3.62, 3.75, 1.02), Vector4(-0.14, 4.0, 2.9, 1.14),
	Vector4(-2.09, 4.3, 1.76, 1.09), Vector4(-1.74, 4.86, 0.42, 1.2),
	Vector4(1.73, 4.26, 1.91, 0.94), Vector4(2.34, 4.88, 0.98, 0.89),
	Vector4(0.83, 5.25, -0.57, 1.45), Vector4(-0.77, 5.48, 2.52, 1.14),
	Vector4(-0.51, 5.96, 0.79, 1.46), Vector4(0.65, 6.28, 1.52, 0.95)
]
var _rng := RandomNumberGenerator.new()
var _poses: Array[Transform3D] = []
var _shadow: Array[Transform3D] = []
var _colors := PackedColorArray()
var _box := BoxMesh.new()
var _material := StandardMaterial3D.new()
var _tones: Array = []


func build(root: Node3D, species: String, variant: int, palette: Array, breeze: VoxelAmbience, fall: VoxelLeafFall) -> void:
	_rng.seed = variant
	_material.roughness = 0.97
	_material.vertex_color_use_as_albedo = true
	_tones = palette
	root.set_meta("species", species)
	var sign_x: float = -1.0 if variant % 2 else 1.0
	var a := Vector3(-0.32 * sign_x, 1.08, 0.33)
	var b := Vector3(0.11 * sign_x, 2.1, 0.89)
	var c := Vector3(-0.30 * sign_x, 3.07, 1.55)
	var d := Vector3(0.28 * sign_x, 4.21, 1.96)
	_limb(Vector3.DOWN * 0.09, a, 0.43)
	_limb(a, b, 0.38)
	_limb(b, c, 0.32)
	_limb(c, d, 0.23)
	_roots(root.transform, fall)
	var tips: Array[Vector3] = []
	for i: int in FORKS.size():
		var fork := FORKS[i]
		var tip := Vector3(fork.x * sign_x, fork.y, 1.24 + fork.z * 0.76) + _rim(i) * _rand(-0.4, 0.4)
		var base := b if i < 2 else (c if i < 6 else d)
		var joint := base.lerp(tip, 0.47) + Vector3(_rand(-0.22, 0.22), -0.31, _rand(-0.19, 0.19))
		var elbow := joint.lerp(tip, 0.66) + Vector3(_rand(-0.2, 0.2), 0.11, _rand(-0.26, 0.26))
		_limb(base, joint, 0.135 if i < 4 else 0.11)
		_limb(joint, elbow, 0.095)
		_limb(elbow, tip, 0.07)
		for twig: int in 3:
			var kink := elbow.lerp(tip, _rand(0.28, 0.82)) + _rim(twig * 2.1 + i) * _rand(0.42, 0.91)
			_limb(elbow, kink, 0.045)
			_limb(kink, kink + Vector3.UP * _rand(0.25, 0.62), 0.027)
		tips.append(tip)
	_flush(root, Vector3.ZERO)
	for i: int in tips.size():
		var masses: int = _shadow.size()
		_spray(tips[i], FORKS[i].w, (tips[i].y - 4.2) * 0.45, species in ["blossom", "peach", "apricot", "plum", "crabapple"])
		var fan := _flush(root, tips[i] - Vector3.UP)
		# How far this fan's leaves reach, for whoever asks about the crown (VoxelCrown): the
		# box round its masses, which are the shadow's too.
		var mass: AABB = VoxelCrown.around(_shadow, masses)
		mass.position -= fan.position
		VoxelCrown.leaves(fan, mass, true)
		# Only the masses of leaves cast into each nearby lantern's shadow
		# atlas. The tiny lit tips need no pass of their own.
		fan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if breeze != null:
			breeze.sway(fan, _rand(-PI, PI), 0.032)
	var shade := MultiMesh.new()
	shade.transform_format = MultiMesh.TRANSFORM_3D
	shade.mesh = _box
	shade.instance_count = _shadow.size()
	for i: int in _shadow.size():
		shade.set_instance_transform(i, _shadow[i])
	var caster := MultiMeshInstance3D.new()
	caster.multimesh = shade
	caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	root.add_child(caster)
	if fall != null:
		var shades := PackedColorArray()
		for hex: String in palette.slice(3):
			shades.append(Color(hex).srgb_to_linear())
		var centre := root.transform * Vector3(0, 0, 1.6)
		fall.plant(centre, species, root.scale * 1.61, shades)


func _rim(angle: float) -> Vector3:
	return Vector3(cos(angle), 0, sin(angle))


func _rand(low: float, high: float) -> float:
	return _rng.randf_range(low, high)


func _piece(at: Vector3, size: Vector3, tone: String, turn: Basis = Basis.IDENTITY) -> void:
	_poses.append(Transform3D(turn.scaled_local(size), at))
	_colors.append(Color(tone).srgb_to_linear())


func _flush(root: Node3D, pivot: Vector3) -> MultiMeshInstance3D:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = _box
	batch.instance_count = _poses.size()
	for i: int in _poses.size():
		var pose := _poses[i]
		pose.origin -= pivot
		batch.set_instance_transform(i, pose)
		batch.set_instance_color(i, _colors[i])
	var node := MultiMeshInstance3D.new()
	node.position = pivot
	node.multimesh = batch
	node.material_override = _material
	root.add_child(node)
	_poses.clear()
	_colors.clear()
	return node


func _limb(a: Vector3, b: Vector3, radius: float) -> void:
	var up := a.direction_to(b)
	var x := up.cross(Vector3.BACK if absf(up.z) < 0.95 else Vector3.RIGHT).normalized()
	var frame := Basis(x, up, x.cross(up))
	var mid := (a + b) * 0.5
	var length := a.distance_to(b)
	_piece(mid, Vector3(radius * 1.7, length + radius * 0.85, radius * 1.66), BARK[1], frame)
	if radius < 0.09:
		return
	_piece(mid, Vector3(radius * 1.57, length + radius * 0.76, radius * 1.64), BARK[2], frame * Basis(Vector3.UP, 0.78))
	for k: int in int(radius * 21):
		var turn := _rand(0, TAU)
		var axis := x * cos(turn) + frame.z * sin(turn)
		var pos := mid + (b - a) * _rand(-0.45, 0.45) + axis * radius * 0.92
		var patina: String = MOSS[k % 3] if axis.y > 0.25 else BARK[_rng.randi_range(0, 4)]
		_piece(pos, Vector3(radius * 0.16, _rand(0.11, 0.52) * length, radius * 0.34), patina, frame * Basis(Vector3.UP, -turn))


func _roots(tree: Transform3D, fall: VoxelLeafFall) -> void:
	var size := tree.basis.get_scale().x
	for i: int in 7:
		var v := _rim(i * TAU / 7.0 + _rand(-0.2, 0.2))
		_limb(Vector3.UP * 0.73, v * 0.63, 0.17)
	for i: int in 17:
		var pivot := _rim(_rand(0, TAU)) * _rand(0.46, 0.9)
		var h := _rand(0.23, 0.77)
		for j: int in 8:
			var turn := Basis(Vector3.UP, j * 2.39) * Basis(Vector3.RIGHT, _rand(0.21, 1.23))
			var span := h * _rand(0.56, 1.0)
			_piece(pivot + turn.y * span * 0.46, Vector3(_rand(0.057, 0.14), span, 0.064), MOSS[j % 5], turn)
	# Windrows swept to one side, broken into little runs between the flags.
	for i: int in 21:
		var pivot := _rim(_rand(0.03, 2.84)) * _rand(0.5, 6.8)
		for j: int in _rng.randi_range(4, 13):
			var site := pivot + Vector3(_rand(-0.28, 0.28), _rand(0.05, 0.075) / size, _rand(-0.68, 0.68))
			var span := _rand(0.045, 0.14)
			# Draw both randoms even at the edge, so the branches keep their shape.
			var tone: String = _tones[_rng.randi_range(2, 6)]
			var spin := Basis(Vector3.UP, _rand(-PI, PI))
			if fall != null and fall.lands.is_valid() and is_nan(float(fall.lands.call(tree * site))):
				continue
			_piece(site, Vector3(span, 0.014, span * 0.63), tone, spin)


func _spray(p: Vector3, radius: float, tier: float, flowering: bool) -> void:
	var spin := _rand(-PI, PI)
	for j: int in 10:
		var angle := j * 2.39996 + spin
		var radial := sqrt(j / 10.0)
		var rise := 0.38 - 0.63 * radial * radial + _rand(-0.21, 0.21)
		var node := p + (_rim(angle) * radial + Vector3.UP * rise) * radius
		var pad := _rand(0.36, 0.58) * radius
		var tint := tier + rise * 2.4 + _rand(-0.9, 0.9)
		_piece(node, Vector3(1.63, 0.93, 1.41) * pad, _tones[clampi(roundi(2.2 + tint), 0, 6)], Basis(Vector3.UP, angle * 0.38))
		_shadow.append(Transform3D(Basis(Vector3.UP, angle * 0.38).scaled_local(Vector3(1.97, 1.39, 1.68) * pad), node))
		for i: int in 10:
			var theta := i * 2.4 + spin
			var side := _rim(theta)
			var high := _rand(-0.78, 0.98)
			var q := node + (side * _rand(0.17, 1.24) + Vector3.UP * high) * pad
			var bit := pad * _rand(0.32, 0.89)
			var shade := clampi(roundi(3.2 + tint + high * 2.6 + _rand(-0.88, 0.86)), 0, 7)
			var turn := Basis.from_euler(Vector3(_rand(-0.3, 0.3), theta, _rand(-0.34, 0.34)))
			_piece(q, Vector3(1.18, 0.74, 1.04) * bit, _tones[shade], turn)
			if i % 2 == 0:
				var tip := q + side * bit * 0.63 + Vector3.UP * bit * 0.51
				_tip(tip, bit, shade, turn, flowering)


## Flatten the outer sprays into pairs of angled leaflets, or pale peach
## petals around a darker eye. Keep them in the fan's one moving batch.
func _tip(at: Vector3, span: float, shade: int, turn: Basis, flowering: bool) -> void:
	if flowering:
		_piece(at, Vector3(0.31, 0.22, 0.32) * span, _tones[maxi(1, shade - 2)], turn)
		for i: int in 4:
			var petal := turn * Basis(Vector3.UP, i * PI * 0.5) * Basis(Vector3.RIGHT, -0.38)
			_piece(at + petal.z * span * 0.25, Vector3(0.29, 0.14, 0.32) * span, _tones[mini(7, shade + 1 + i % 2)], petal)
	else:
		for side: float in [-1.0, 1.0]:
			var leaf := turn * Basis(Vector3.UP, side * 0.75) * Basis(Vector3.RIGHT, -0.56 * side)
			_piece(at + leaf.z * span * 0.24, Vector3(0.32, 0.14, 0.69) * span, _tones[mini(7, shade + 1 + int(side))], leaf)
