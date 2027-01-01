extends MultiMeshInstance3D

## Beyond the rolling foreground, a stepped mountain pass and the rise to
## the arch. Build the relief once. Only the light moves across the slopes.
const Trail := preload("res://presentation/title/breeze/trail.gd")
const Meadow := preload("res://presentation/title/breeze/meadow.gd")
const GATE := Trail.GATE
var _sun := ShaderMaterial.new()
var _stone: Array[Transform3D] = []
var _tints := PackedColorArray()
var _rng := RandomNumberGenerator.new()


func build() -> void:
	_rng.seed = 7401
	# The pass opens towards the layered blue ridges above the arch.
	_range(121.0, 1.8, [Vector3(-32, 28, 28), Vector3(-6, 24, 36), Vector3(20, 22, 20),
			Vector3(39, 23, 18), Vector3(70, 33, 25), Vector3(98, 24, 32)])
	_range(92.0, 1.03, [Vector3(-28, 29, 22), Vector3(-10, 19, 21), Vector3(6, 13, 13),
			Vector3(14, 9, 13), Vector3(33, 17, 22), Vector3(54, 30, 22), Vector3(77, 18, 24)])
	_range(68.0, 0.65, [Vector3(-18, 17, 17), Vector3(-8, 11, 9), Vector3(2, 6, 12),
			Vector3(22, 5, 20), Vector3(38, 15, 14), Vector3(47, 21, 12), Vector3(62, 11, 18)])
	_approach()
	_cascade()
	_sun.shader = preload("res://presentation/title/breeze/valley.gdshader")
	_sun.set_shader_parameter("eye", Meadow.EYE)
	_sun.set_shader_parameter("focal_length", Meadow.FOCAL)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material_override = _sun
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = BoxMesh.new()
	batch.instance_count = _stone.size()
	for i: int in _stone.size():
		batch.set_instance_transform(i, _stone[i])
		batch.set_instance_color(i, _tints[i])
	multimesh = batch
	_stone.clear()
	_tints.clear()


func drift(seconds: float) -> void:
	_sun.set_shader_parameter("seconds", seconds)


func _block(at: Vector3, size: Vector3, colour: Color) -> void:
	_stone.append(Transform3D(Basis.from_scale(size), at))
	_tints.append(colour.srgb_to_linear())


## Peaks are (horizontal position, height, half-width) in metres.
func _range(depth: float, step: float, peaks: Array[Vector3]) -> void:
	var width := ceili(depth * 1.01 / step)
	for ix: int in range(-width, width):
		for iz: int in range(-7, 12):
			var x := ix * step
			var z := iz * step * 1.28
			var foot := 0.0
			var skirt := 0.0
			var ripples := sin(x * 0.51 + z * 0.16) + 0.55 * sin(0.82 * x - z * 0.13)
			for peak: Vector3 in peaks:
				var offset := (x - peak.x + ripples) / peak.z
				var u := offset * offset + 0.008 * (iz + 1.6 * ripples) ** 2
				foot = maxf(foot, peak.y * (1.0 - 1.08 * sqrt(u)))
				skirt = maxf(skirt, peak.y * (1.0 - smoothstep(0.013, 0.182, u)))
			var y := maxf(foot, skirt * 0.94) + step * (0.66 * ripples + _rng.randf_range(-0.48, 0.48))
			y = snappedf(y, step * 0.64)
			var top := Vector3(x, y, -depth + z)
			var cliff := skirt > foot and iz > 0
			var shade := clampf(0.47 + 0.23 * ripples + _rng.randf_range(-0.2, 0.2), 0.0, 1.0)
			var rock := Color("436581").lerp(Color("e0c4a2"), shade) if cliff else Color("205571").lerp(Color("407767"), shade)
			var green := Color("185059").lerp(Color("a7c84a"), shade)
			var half := (y + 12.0) * 0.5
			_block(top - Vector3.UP * half, Vector3(step, 2.0 * half, step * 1.28), rock)
			_block(top, Vector3(step, step * 0.6, step * 1.28), green)
			if _rng.randf() < 0.65:
				var crown := _rng.randf_range(0.52, 1.4) * step
				_block(top + Vector3.UP * crown * 0.53, Vector3(0.78 * step, crown, 0.91 * step), green * 1.08)


## The first stretch beyond the dip lies on the same bearing as the crest.
## The road turns twice on its climb and runs straight through the gateway.
static func road(depth: float) -> float:
	var u := smoothstep(36.9, -GATE.z - 0.5, depth)
	return lerpf(Trail.BEARING * depth, GATE.x, u) + 2.04 * sin(TAU * u)


static func _elevation(x: float, depth: float) -> float:
	var edge := absf(x - road(depth))
	var plateau := smoothstep(24.0, 49.0, depth)
	var base := GATE.y - (1.0 - plateau) * 7.9
	var outcrop := 0.62 * sin(x * 0.51 + depth * 0.31) + 0.37 * cos(x * 0.23 - depth * 0.63)
	var rise := 1.32 * cos(x * 0.27 + depth * 0.17) + outcrop
	var apron := smoothstep(27.0, 35.0, depth) * (1.0 - smoothstep(43.0, 48.0, depth))
	base += rise * smoothstep(1.6, 8.0, edge) * apron
	var sides := 1.0 - smoothstep(-4.2, 0.8, x) + smoothstep(26.0, 32.0, x)
	base -= smoothstep(1.4, 6.0, edge) * smoothstep(34.0, 44.0, depth) * (1.0 - smoothstep(44.0, 48.0, depth)) * 1.5
	base += sides * (2.3 * rise - 3.45) * smoothstep(36.0, 49.0, depth)
	return snappedf(base, 0.12)


func _approach() -> void:
	const STEP := 0.4
	for iz: int in range(67, 153):
		var d := iz * STEP
		var across := road(d)
		var width := lerpf(1.81, 1.35, smoothstep(36.0, 42.0, d)) + 0.56 * smoothstep(0.1, 1.6, absf((road(d + STEP) - road(d - STEP))))
		var extent := ceili(d * 0.99 / STEP)
		for ix: int in range(-extent, extent):
			var x := ix * STEP
			var y := _elevation(x, d)
			var top := Vector3(x, y, -d)
			var edge := absf(x - across) - width
			var wave := 0.42 + 0.21 * sin(x * 0.94 + d * 1.1) + 0.16 * cos(x * 0.42 - d * 0.64)
			var tone := clampf(wave + _rng.randf_range(-0.2, 0.2), 0.0, 1.0)
			var grass := Color("497641").lerp(Color("dfd949"), tone)
			var path := edge < _rng.randf_range(-0.1, 0.1)
			if path:
				grass = Color("d3a574").lerp(Color("ffdfa3"), tone)
			elif d > 48.0 and x > 1.0 and x < 28.0:
				grass = Color("7d754e")
			var h := y + 13.0
			var bank := smoothstep(2.0, 5.0, edge) * smoothstep(44.0, 46.0, d + wave) * (1.0 - smoothstep(48.0, 49.0, d))
			if bank > 0.0:
				var shelf := 1.86 * bank * (1.05 - 0.24 * sin(x * 2.0) + 0.11 * _rng.randf())
				var stone := Color("545c73").lerp(Color("c7b7a0"), tone)
				_block(top - Vector3.UP * (shelf * 0.5 + 0.18), Vector3(STEP, shelf, STEP), stone)
				_block(top - Vector3.UP * 0.09, Vector3(STEP, 0.18, STEP), grass)
				h -= shelf + 0.18
				_block(top - Vector3.UP * (shelf + 0.18 + h * 0.5), Vector3(STEP, h, STEP), grass)
			else:
				_block(top - Vector3.UP * h * 0.5, Vector3(STEP, h, STEP), grass)
			if path:
				if _rng.randf() < 0.17:
					_block(top, Vector3(0.23, 0.071, 0.146), grass * _rng.randf_range(0.68, 1.11))
				continue
			if d > 48.0:
				if x < 0.6 and _rng.randf() < 0.15:
					_grove(top)
				continue
			var pick := _rng.randf()
			if edge > 0.4 and pick < 0.019:
				_bush(top, _rng.randf() < 0.13)
			elif pick < 0.36:
				_block(top, Vector3(0.32, 0.17, 0.33), grass * 1.06)
			elif pick < 0.40:
				_block(top + Vector3.UP * 0.13, Vector3(0.12, 0.13, 0.12), Color("fff3bb"))
	for spot: Vector3 in [Vector3(-7.6, 32, 6.0), Vector3(-11, 37.0, 4.2), Vector3(0.35, 46, 4.7),
			Vector3(3.1, 46, 3.3), Vector3(18, 34, 6.4), Vector3(16.3, 36.2, 3.5),
			Vector3(29, 47, 6.2), Vector3(34, 43, 6.8), Vector3(27, 38, 3.1), Vector3(-15, 47.0, 5.6), Vector3(-1, 49, 4.8)]:
		_pine(Vector3(spot.x, _elevation(spot.x, spot.y), -spot.y), spot.z)


func _bush(top: Vector3, petals: bool) -> void:
	for i: int in 6:
		var p := top + Vector3(_rng.randf_range(-0.56, 0.56), _rng.randf_range(0.15, 0.42), _rng.randf_range(-0.38, 0.38))
		var width := _rng.randf_range(0.28, 0.55)
		var leaves := Color("406238").lerp(Color("9ba92f"), _rng.randf())
		_block(p - Vector3.UP * 0.35, Vector3(width, 0.94, width), leaves)
		var buds := Color("eb7582").lerp(Color("ffded2"), _rng.randf()) if petals else leaves * 1.23
		_block(p + Vector3.UP * 0.18, Vector3(width * 0.76, 0.14, width * 0.7), buds)


func _grove(top: Vector3) -> void:
	var height := _rng.randf_range(0.6, 2.1)
	var leaf := Color("16534c").lerp(Color("82a638"), _rng.randf())
	_block(top + Vector3.UP * (0.34 * height), Vector3(1.2, height, 1.2), leaf)
	_block(top + Vector3.UP * (0.81 * height), Vector3(0.79, height * 0.5, 0.79), leaf * 1.1)


func _pine(base: Vector3, height: float) -> void:
	var trunk := Color("523929")
	_block(base + Vector3.UP * height * 0.26, Vector3(0.063, 0.67, 0.06) * height, trunk)
	for i: int in 6:
		var side := 1.0 if i % 2 else -1.0
		var radius := (0.33 - i * 0.052) * height * _rng.randf_range(0.68, 1.06)
		var root := base + height * Vector3(0, 0.38 + 0.093 * i, _rng.randf_range(-0.07, 0.07))
		var bough := root + Vector3.RIGHT * side * radius
		_block(root.lerp(bough, 0.5), Vector3(radius + height * 0.048, height * 0.042, height * 0.044), trunk)
		_block(bough + Vector3.UP * height * 0.05, Vector3(0.045, 0.14, 0.044) * height, trunk)
		for j: int in 19:
			var top := bough + Vector3(_rng.randf_range(-0.17, 0.17), 0.13, _rng.randf_range(-0.12, 0.12)) * height
			var rise := 0.12 - absf(top.x - bough.x) / height * 0.4 + _rng.randf_range(-0.022, 0.022)
			_block(top, Vector3(0.10, rise * 1.1, 0.10) * height, Color("1f5140").lerp(Color("497029"), _rng.randf()))
			_block(top + Vector3.UP * rise * height, Vector3(0.10, 0.052, 0.10) * height,
					Color("487630").lerp(Color("b3c84f"), _rng.randf()))


## A cleft under the nearer ridge. Leave the tall cliff faces broken
## into ledges, with spray catching the light below the second drop.
func _cascade() -> void:
	for i: int in range(-12, 10):
		var x := -6.7 + i * 0.46
		var height := 8.5 + minf(5.0, absf(i) * 0.45) * _rng.randf_range(0.65, 1.04)
		var ledge := Vector3(x, height, -60.0)
		var face := Color("405775").lerp(Color("938c77"), _rng.randf())
		_block(ledge - Vector3.UP * 6.0, Vector3(0.48, 12.0, 3.7), face)
		if absi(i) >= 2:
			_grove(ledge)
		for j: int in 4:
			var p := Vector3(x, height - 0.64 - j * 2.15, -58.1 + j * 0.51)
			p.y += _rng.randf_range(-1.2, 0.45)
			if absi(i) < 2:
				continue
			_block(p + Vector3.DOWN * 2.2, Vector3(0.49, 4.4, _rng.randf_range(0.8, 1.58)), face * _rng.randf_range(0.82, 1.22))
			if _rng.randf() < 0.64:
				_grove(p)
	for i: int in range(-4, 5):
		var width := 0.155 if i != 2 else 0.063
		var lip := Vector3(-6.7 + i * 0.164, 8.9 - 0.13 * absi(i), -58.05 + _rng.randf_range(0.0, 0.24))
		# An opaque instance's spare alpha channel identifies moving water.
		var water := Color(0.83, 0.96, 1.0, 0.5)
		_block(lip + Vector3(0, -1.85, 0.18), Vector3(width, 3.9, 1.03), water)
		_block(lip + Vector3(i * 0.024, -3.94, 1.29), Vector3(width * 1.22, 0.7, 1.84), water)
		_block(lip + Vector3(i * 0.046, -6.26, 2.12), Vector3(width * 1.26, 4.44, 0.46), water)
		if i % 2 == 0:
			_grove(lip + Vector3(0, -7.1, 2.62))
