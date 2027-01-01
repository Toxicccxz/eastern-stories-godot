extends Node3D

## Snow Town seen from the mountain road. The old arch frames the street,
## with the smithy to the west and the school's flag to the east (mstreet1–2).
## Local origin is the threshold. The two attachment points move with the town.
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const TILE := "30475b"
const RIDGE := "708f99"
const BEAM := "744034"
const EAVE := "382d32"
const PAINT := "b53927"
const BRASS := "ebad50"
var banner := Vector3(3.4, 5.55, -0.23)
var chimney := Vector3(-6.6, 4.45, -2.3)


func build() -> void:
	var s := Shapes.new()
	set_meta("no_shadow", true)
	_gate(s)
	_lane(s)
	_shop(s, Vector3(-5.9, 0, -2.55), 4.9, "e8cd9b")
	_shop(s, Vector3(5.82, 0, -2.84), 5.25, "ede3cb", "367973")
	_shop(s, Vector3(12.68, 0, -2.28), 5.06, "f6d598")
	# Uneven roofs beyond the near shops.
	_house(s, Vector3(-7.34, 3.57, -7.05), 4.7)
	_house(s, Vector3(-3.08, 5.04, -7.82), 4.32)
	_house(s, Vector3(5.55, 4.14, -7.82), 4.56)
	_house(s, Vector3(14.22, 3.88, -7.42), 3.95)
	_tower(s, Vector3(10.24, 0, -6.97))
	s.box(self, banner + Vector3.DOWN * 2.35, Vector3(0.13, 6.76, 0.13), "78402d")
	s.box(self, banner + Vector3.UP * 1.05, Vector3(0.21, 0.26, 0.21), BRASS)
	s.box(self, chimney + Vector3.DOWN, Vector3(0.48, 1.82, 0.56), "807270")
	s.box(self, chimney + Vector3.DOWN * 0.09, Vector3(0.63, 0.18, 0.71), "534d51")
	_blossom(s, Vector3(-3.58, 0, -1.11), 3.18)
	_blossom(s, Vector3(9.39, 0, -0.84), 3.6)
	s.pool_plain_colours()
	s.flush()


## A low stair through the opening. The sun catches its central stretch
## between two rows of shaded porches on the way up to the next shop.
func _lane(s: Shapes) -> void:
	for i: int in 9:
		var at := Vector3(0.23 * i, 0.106 * i - 0.03, -0.5 - i)
		var daylight := i >= 2 and i <= 7
		s.box(self, at, Vector3(3.68, 0.31, 1), "6c5c55")
		s.box(self, at + Vector3.UP * 0.13, Vector3(2.57 - 0.085 * i, 0.08, 1.03), "f2d59f" if daylight else "b49c80")
	for side: float in [-1.0, 1.0]:
		for bay: int in 3:
			var p := Vector3(0.53 + 0.69 * bay + side * 1.82, 0.32 * bay, -2.47 - 3 * bay)
			s.box(self, p + Vector3(side * 0.3, -0.33, 0), Vector3(1.72, 0.86, 3.02), "574a49")
			s.box(self, p + Vector3(side * 0.61, 1.17, 0), Vector3(1.04, 2.72, 3.01), "463339")
			s.box(self, p + Vector3(0, 2.26, 0), Vector3(1.42, 0.31, 3.04), TILE)
			s.box(self, p + Vector3(0, 1.02, 1.32), Vector3(0.24, 2.43, 0.27), "91533a")
			s.box(self, p + Vector3(0, 0.68, 0), Vector3(0.18, 0.13, 2.99), "bc7843")
			if bay == 1:
				_lantern(s, p + Vector3(-side * 0.49, 1.78, 0.6))
	s.box(self, Vector3(2.62, 0.37, -11.42), Vector3(4.74, 1.1, 4.86), "806550")
	_shop(s, Vector3(2.62, 0.86, -11.42), 4.66, "bca17f")


func _gate(s: Shapes) -> void:
	for sign_x: float in [-1.0, 1.0]:
		var post := Vector3(sign_x * 1.65, 0, 0)
		s.box(self, post, Vector3(0.71, 1.02, 0.7), "787575")
		s.box(self, post + Vector3.UP * 0.53, Vector3(0.57, 0.16, 0.6), "aaa493")
		s.box(self, post + Vector3.UP * 1.91, Vector3(0.33, 2.63, 0.39), "944533")
		s.box(self, post + Vector3.UP * 2.68, Vector3(0.51, 0.11, 0.5), BRASS)
		for tier: int in 3:
			s.box(self, post + Vector3.UP * (2.8 + 0.19 * tier), Vector3(0.56 + 0.41 * tier, 0.2, 0.7), BEAM)
		_lantern(s, post + Vector3(sign_x * 0.72, 2.59, 0.14))
		# Low capped walls stop short of the opening.
		s.box(self, Vector3(sign_x * 2.58, 0.51, -0.14), Vector3(1.72, 1.51, 0.38), "e2d6b9")
		s.box(self, Vector3(sign_x * 2.58, 1.32, -0.14), Vector3(1.78, 0.18, 0.58), TILE)
		s.box(self, Vector3(sign_x * 2.58, 0.15, -0.11), Vector3(1.74, 0.35, 0.46), "796d62")
		s.box(self, Vector3(sign_x * 2.58, 1.16, -0.12), Vector3(1.66, 0.18, 0.42), "aa9b86")
		for i: int in 4:
			s.box(self, Vector3(sign_x * (2.21 + 0.22 * i), 0.75, 0.065), Vector3(0.122, 0.35, 0.08), "69514a")
	s.box(self, Vector3(0, 2.91, 0), Vector3(5.86, 0.15, 0.44), "9e4b31")
	s.box(self, Vector3(0, 3.19, 0), Vector3(4.3, 0.44, 0.42), "2d605f")
	s.box(self, Vector3(0, 3.39, 0), Vector3(5.36, 0.16, 0.51), BEAM)
	# The lettering on the plaque has worn away.
	s.box(self, Vector3(0, 3.04, 0.28), Vector3(1.85, 0.65, 0.19), "b78246")
	s.box(self, Vector3(0, 3.04, 0.39), Vector3(1.7, 0.53, 0.08), "493637")
	for i: int in 5:
		s.box(self, Vector3(0.29 * (i - 2), 3.05, 0.44), Vector3(0.14, 0.1 + (i % 3) * 0.057, 0.05), "987344")
	_roof(s, Vector3(0, 3.48, 0), 6.25, 2.28, 0.82)


func _lantern(s: Shapes, p: Vector3) -> void:
	s.box(self, p + Vector3.UP * 0.04, Vector3(0.085, 0.91, 0.09), "943826")
	s.box(self, p, Vector3(0.28, 0.58, 0.28), BRASS)
	s.box(self, p, Vector3(0.38, 0.5, 0.4), "c6281c")
	s.box(self, p, Vector3(0.45, 0.34, 0.47), "ff4426")
	s.box(self, p + Vector3(-0.13, 0.04, 0.24), Vector3(0.067, 0.19, 0.04), "ffb444")


## A shallow concave skirt, deeper tiers near the ridge and little wings
## turning up at the tips. The camera can see under the eaves.
func _roof(s: Shapes, foot: Vector3, width: float, depth: float, rise: float) -> void:
	s.box(self, foot, Vector3(width - 0.83, 0.24, depth - 0.32), EAVE)
	var rafters := roundi(width / 0.34)
	for i: int in rafters:
		var x := (i - (rafters - 1) * 0.5) * (width - 1.04) / rafters
		s.box(self, foot + Vector3(x, -0.03, depth * 0.5 - 0.17), Vector3(0.13, 0.14, 0.21), "be7742")
	var steps := 6
	var peak := minf(depth, width) * 0.76
	for i: int in steps:
		var t := float(i) / steps
		var h := 0.15 + rise * (0.58 * t + 0.42 * t * t)
		var size := Vector3(width - 0.65 - peak * t, 0.19 + t * rise * 0.14, depth * (1.0 - t))
		s.box(self, foot + Vector3.UP * h, size, TILE if i % 2 == 0 else "3d5767")
		for sign_x: float in [-1.0, 1.0]:
			var turn := Vector3(sign_x * (size.x * 0.5 + 0.12), h + 0.1, 0)
			s.box(self, foot + turn, Vector3(0.28, size.y, size.z), "496673")
			s.box(self, foot + turn + Vector3(0.21 * sign_x, 0.14, 0), Vector3(0.17, 0.22, size.z), RIDGE)
	var spine := foot + Vector3.UP * (rise + 0.13)
	s.box(self, spine, Vector3(width - peak + 0.26, 0.21, 0.22), RIDGE)
	for sign_x: float in [-1.0, 1.0]:
		s.box(self, spine + Vector3(sign_x * (width - peak) * 0.5, 0.18, 0), Vector3(0.18, 0.36, 0.24), TILE)


func _shop(s: Shapes, p: Vector3, width: float, plaster: String, curtain: String = "b64729") -> void:
	# Recessed shopfront with timber and lattice in shadow under the arcade.
	s.box(self, p, Vector3(width, 0.9, 3.94), "817773")
	s.box(self, p + Vector3.UP * 1.36, Vector3(width - 0.11, 2.2, 3.54), "ad8a69")
	var front := p + Vector3.BACK * 1.81
	s.box(self, front + Vector3.UP * 1.04, Vector3(width, 1.22, 0.09), plaster)
	s.box(self, front + Vector3.UP * 2.21, Vector3(width, 0.42, 0.3), "583333")
	s.box(self, front + Vector3.UP, Vector3(1.14, 2.06, 0.14), "352833")
	s.box(self, front + Vector3(0, 0.13, 0.27), Vector3(1.35, 0.26, 0.57), "a18a70")
	s.box(self, front + Vector3(0, 2.08, 0.25), Vector3(1.52, 0.24, 0.17), BRASS)
	# A short split door curtain and the rail in front of the latticework.
	for sign_x: float in [-1.0, 1.0]:
		s.box(self, front + Vector3(sign_x * 0.31, 1.77, 0.21), Vector3(0.52, 0.44, 0.08), curtain)
		s.box(self, front + Vector3(sign_x * 0.31, 1.57, 0.21), Vector3(0.52, 0.05, 0.1), "f9cb86")
		for x: float in [0.66, width * 0.46]:
			s.box(self, front + Vector3(sign_x * x, 1.27, 0.2), Vector3(0.17, 2.43, 0.2), BEAM)
		for i: int in 5:
			s.box(self, front + Vector3(sign_x * (0.77 + i * 0.33), 0.52, 0.39), Vector3(0.088, 0.67, 0.11), BEAM)
		s.box(self, front + Vector3(sign_x * 1.43, 0.82, 0.39), Vector3(1.68, 0.12, 0.16), "994a2f")
		_window(s, front + Vector3(1.41 * sign_x, 1.27, 0.04))
		_lantern(s, front + Vector3(1.92 * sign_x, 1.89, 0.4))
	_roof(s, p + Vector3.UP * 2.46, width + 0.87, 4.52, 1.05)


func _window(s: Shapes, p: Vector3) -> void:
	s.box(self, p, Vector3(1.1, 0.94, 0.14), "59382d")
	for i: int in range(-1, 2):
		s.box(self, p + Vector3(0.31 * i, 0, 0.07), Vector3(0.24, 0.73, 0.08), "ffbb66")
	s.box(self, p + Vector3(0, 0.13, 0.12), Vector3(1.08, 0.07, 0.04), "654033")


func _house(s: Shapes, p: Vector3, width: float) -> void:
	s.box(self, p + Vector3.DOWN * p.y * 0.5, Vector3(width, p.y, 3.37), "c3baa8")
	s.box(self, p + Vector3.DOWN * 0.22, Vector3(width + 0.05, 0.28, 3.55), BEAM)
	for x: float in [-0.92, 0.92]:
		_window(s, p + Vector3(x, -1.03, 1.7))
	_roof(s, p, width + 0.83, 4.11, 1.17)


func _tower(s: Shapes, p: Vector3) -> void:
	s.box(self, p + Vector3.UP * 1.65, Vector3(4.52, 3.58, 3.83), "bcbdb8")
	for level: int in 3:
		var tier := p + Vector3.UP * (3.41 + level * 1.98)
		var width := 4.49 - level * 0.69
		var half := width * 0.5
		s.box(self, tier + Vector3.UP * 0.72, Vector3(width - 0.49, 1.48, width - 0.49), EAVE)
		for side: float in [-1.0, 1.0]:
			for i: int in 3:
				var post := Vector3((i - 1) * 0.94 * half, 0.67, side * half)
				s.box(self, tier + post, Vector3(0.16, 1.5, 0.18), PAINT)
				s.box(self, tier + Vector3(post.z, post.y, post.x), Vector3(0.18, 1.5, 0.16), PAINT)
			_window(s, tier + Vector3(side * half * 0.47, 0.72, half - 0.22))
		s.box(self, tier + Vector3.UP * 0.21, Vector3(width + 0.39, 0.18, width + 0.39), "b4552d")
		s.box(self, tier + Vector3.UP * 1.25, Vector3(width + 0.28, 0.12, width + 0.28), BRASS)
		_roof(s, tier + Vector3.UP * 1.4, width + 1.66, width + 1.02, 1.27 if level == 2 else 0.88)
	s.box(self, p + Vector3.UP * 10.5, Vector3(0.15, 0.94, 0.15), "cb954f")
	s.box(self, p + Vector3.UP * 10.47, Vector3(0.38, 0.31, 0.38), BRASS)


func _blossom(s: Shapes, p: Vector3, height: float) -> void:
	var rng := Shapes.spot_rng(p, 7)
	s.box(self, p + Vector3.UP * 0.4 * height, Vector3(0.28, 0.94 * height, 0.28), "473037")
	for i: int in 6:
		var arm := Vector3(sin(i * 2.41), 0, cos(i * 2.41)) * rng.randf_range(0.38, 1.16)
		arm.y = 1.0 + rng.randf_range(-0.42, 0.67)
		var fork := p + Vector3.UP * (height - 1.25)
		var angles := Vector3(atan2(arm.z, arm.y), 0, -atan2(arm.x, Vector2(arm.y, arm.z).length()))
		s.tilted_box(self, fork + arm * 0.5, Vector3(0.15, arm.length(), 0.15), "6e4941", angles)
		s.box(self, fork + arm, Vector3(1.28, 0.65, 1.25), "b44f68")
		for j: int in 8:
			var twig := Vector3(rng.randf_range(-0.74, 0.74), rng.randf_range(-0.17, 0.58), rng.randf_range(-0.7, 0.7))
			var pink := "f08b95" if twig.y < 0.22 else "ffbfba"
			s.box(self, fork + arm + twig, Vector3(0.74, 0.57, 0.68) * rng.randf_range(0.64, 1.19), pink)
