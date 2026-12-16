extends Control

## 雾锁鬼门关. Fixed art coordinates, independent of the live text and buttons.
## The banks and tower only paint once. Only the boat, shades and lights move.
const Ink := preload("res://ui/common/new_game_ink.gd")
const Art := preload("res://ui/common/settings_book_art.gd")
const MIST := preload("res://ui/world/death/mist.gdshader")
const WAVE := preload("res://ui/world/death/wave.gdshader")
const STAGE := Vector2(960, 540)
const IVORY := Color("f3ead7")
const NIGHT := Color("03070a")

var rng := RandomNumberGenerator.new()
var time := 0.0
var progress := 1.0
var _mist: ColorRect
var _wave: ColorRect
var _backdrop := ColorRect.new()
var _sky: Control
var _motion: Control
var _moon: Control
var _stage: Control
var _gate_light: Tween


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	_wave = _filter(self, WAVE)
	_wave.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_backdrop.color = Color("070d12")
	_backdrop.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_backdrop)
	_backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_stage = Art.layer(self, Rect2(Vector2.ZERO, STAGE))
	_sky = Art.layer(_stage, Rect2(Vector2.ZERO, STAGE), night)
	_motion = Art.layer(_stage, Rect2(Vector2.ZERO, STAGE), river)
	_mist = _filter(_stage, MIST)
	_moon = Art.layer(_stage, Rect2(Vector2.ZERO, STAGE), _title)
	resized.connect(_fit)
	_fit()
	_animate()


func _filter(parent: Control, shader: Shader) -> ColorRect:
	var layer := ColorRect.new()
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	layer.size = STAGE
	var effect := ShaderMaterial.new()
	effect.shader = shader
	layer.material = effect
	parent.add_child(layer)
	return layer


func _fit() -> void:
	# Keep the moon round. On a tall window the river fades into the same near-black as the page.
	_stage.scale = Vector2.ONE * minf(size.x / STAGE.x, size.y / STAGE.y)
	_stage.position.x = roundf((size.x - STAGE.x * _stage.scale.x) * .5)


func light_gate(lit: bool) -> void:
	if _gate_light != null:
		_gate_light.kill()
	_gate_light = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_gate_light.tween_property(self, "progress", 0.0 if lit else 1.0, 0.23)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		time += delta
		_animate()


func _animate() -> void:
	if _wave.visible:
		_wave.material.set_shader_parameter(&"sec", time)
		_wave.visible = time < 1.58
	_backdrop.modulate.a = smoothstep(.58, 1.32, time)
	_sky.modulate.a = smoothstep(.58, 1.32, time)
	_mist.material.set_shader_parameter(&"sec", time)
	_mist.modulate.a = smoothstep(.51, 1.15, time)
	_motion.modulate.a = smoothstep(.64, 1.38, time)
	_moon.modulate.a = smoothstep(1.16, 2.42, time)
	_motion.queue_redraw()


func _title(c: Control) -> void:
	# TRANSLATORS: single brush character in the moon on the death screen.
	var title := tr("死")
	var brush := GameTheme.brush_hand and title.length() == 1
	var font: Font = GameTheme.brush_font() if brush else GameTheme.pixel_font()
	var px := 105 if brush else 36
	while px > 18 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 127:
		px -= 6
	var baseline := 139 if brush else roundi(103 + (font.get_ascent(px) - font.get_descent(px)) * .5)
	c.draw_string(font, Vector2(395, baseline), title, HORIZONTAL_ALIGNMENT_CENTER, 170, px, Color("220c0d"))


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _moon != null:
		_moon.queue_redraw()


func rect(c: Control, x: float, y: float, w: float, h: float, col: Color) -> void:
	c.draw_rect(Rect2(x, y, w, h), col)


func rule(c: Control, x: float, y: float, w: float, tint: Color) -> void:
	Ink.grad(c, Rect2(x, y, w * .5, 1), Color(tint, 0), tint)
	Ink.grad(c, Rect2(x + w * .5, y, w * .5, 1), tint, Color(tint, 0))


func shore(c: Control) -> void:
	rng.seed = 7282
	for side: int in 2:
		c.draw_set_transform(Vector2(960 * side, 0), 0, Vector2(1 - side * 2, 1))
		for i: int in 136:
			var x := rng.randf() * 212.
			var h := maxf(0., rng.randf_range(30., 129.) - x * .62)
			var lean := rng.randf_range(-38, 25)
			var hue := Color("182629") if i % 4 else Color("28333b")
			c.draw_colored_polygon(
				PackedVector2Array(
					[
						Vector2(x - 3, 540),
						Vector2(x + lean * .29, 540 - h * .59),
						Vector2(x + lean, 540 - h),
						Vector2(x + lean * .29 + 2, 540 - h * .59),
						Vector2(x + 1, 540)
					]
				),
				Color(hue, .6)
			)
		for j: int in 7:
			var root_x := rng.randi_range(15, 153)
			var top := Vector2(root_x + rng.randf_range(-20, 15), rng.randf_range(397., 470.) + root_x * .28)
			var radius := rng.randf_range(.72, 1.09)
			var shade := Color("8e2e26") if j % 2 else Color("b93429")
			c.draw_polyline(PackedVector2Array([Vector2(root_x, 540), top.lerp(Vector2(root_x - 7, 540), .49), top]), Color("324340"), 2.)
			for k: int in 10:
				var angle := PI * (1.05 + .90 * k / 9.)
				var end := top + Vector2.from_angle(angle) * Vector2(24, 20) * radius
				var curve := PackedVector2Array()
				for m: int in 10:
					var p := float(m) / 9.
					curve.append((top.lerp(end, p) + Vector2(0, -sin(PI * p) * rng.randf_range(4, 6))).round())
				c.draw_polyline(curve, Color(shade, .93), 1.)
				rect(c, end.x - 1, end.y - 1, 2, 2, Color("da5a37"))
			for k: int in 8:
				var angle := TAU * k / 8. + j
				var p := top + Vector2.from_angle(angle) * Vector2(9, 7) * radius - Vector2(0, 3)
				c.draw_arc(p, 6 * radius, angle - 2.4, angle + 1.57, 9, shade, 1.7)
		c.draw_set_transform(Vector2.ZERO, 0)
	Ink.grad(c, Rect2(0, 462, 960, 78), Color("01030900"), Color("020407ba"), true)


func night(c: Control) -> void:
	rng.seed = 788
	Ink.grad(c, Rect2(0, 0, 960, 208), Color("02060a"), Color("425461"), true)
	var sun := Vector2(480, 103)
	for i: int in range(75, 0, -1):
		c.draw_circle(sun, 69 + i * 3, Color("cb5c4e", .018 * (1.0 - i / 75.)))
	for i: int in 167:
		var pt := Vector2(rng.randi_range(0, 959), rng.randi_range(0, 147))
		rect(c, pt.x, pt.y, 1, 1, Color(IVORY, rng.randf_range(.11, .87)))
	c.draw_circle(sun, 71, Color("e0735c"))
	c.draw_circle(sun, 75, Color("ef76544c"), false, 1)
	for i: int in 1800:
		var spot := Vector2(rng.randf_range(-70, 70), rng.randf_range(-70, 70))
		if spot.length() < 68:
			rect(c, spot.x + 480, spot.y + 103, 2, 1, Color("711e1c42"))
	for i: int in 30:
		var x := rng.randi_range(0, 780)
		var y := rng.randi_range(55, 192)
		rule(c, x, y, rng.randf_range(88, 260), Color("8b83872c"))
	var shades: Array[Color] = [Color("41525c"), Color("2d3d47"), Color("14242d"), Color("0b171d"), Color("060a10")]
	for k: int in 5:
		var noise := FastNoiseLite.new()
		noise.frequency = .006 + k * .002
		noise.seed = 938 + k * 13
		for x: int in range(0, 960, 2):
			var distance := absf(x - 480) / 480.
			var y := roundf(177 + k * 13 + noise.get_noise_1d(x) * 49 - 125 * pow(distance, 1.27))
			y = maxf(y, 175 + k * 8 - absf(x - 480) * .48)
			if y > 205:
				continue
			rect(c, x, y, 2, 208 - y, shades[k])
			if k > 1 and rng.randf() < .22:
				var h := rng.randi_range(5, 8 * k)
				rect(c, x, y - h, 1, h + 4, shades[k])
				for n: int in range(2, h, 3):
					var w := int(n * .2) + rng.randi_range(1, 2)
					rect(c, x - w, y - h + n, w * 2, 2, shades[k])
		if k < 4:
			Ink.grad(c, Rect2(0, 146 + k * 9, 960, 62 - k * 9), Color("88b7cf00"), Color("6e899299"), true)
	for i: int in 15:
		var x := rng.randi_range(0, 209)
		if i % 2 == 1:
			x = 960 - x
		var y := rng.randi_range(194, 206)
		c.draw_circle(Vector2(x, y), 4, Color("ff762021"))
		rect(c, x, y, 2, 1, Color("ffc17c"))
	Ink.grad(c, Rect2(0, 208, 960, 333), Color("172d38"), Color("080f16"), true)
	Ink.grad(c, Rect2(0, 208, 960, 83), Color("06172700"), Color("070d12f1"), true)
	rect(c, 0, 291, 960, 249, Color("070d12f1"))
	for i: int in 280:
		var x := rng.randi_range(0, 960)
		var y := rng.randi_range(208, 536)
		rect(c, x, y, rng.randi_range(1, 21), 1, Color("77a5be", rng.randf_range(.015, .11)))
	gate(c)
	tree(c, Vector2(979, 30), -3.0, 82, 6)
	tree(c, Vector2(10, -32), .87, 92, 6)
	shore(c)


func tree(c: Control, p: Vector2, a: float, length: float, n: int) -> void:
	var tip := p + Vector2.from_angle(a) * length
	var mid := p.lerp(tip, .5) + Vector2(rng.randf_range(-4, 4), rng.randf_range(-4, 4))
	c.draw_polyline(PackedVector2Array([p, mid, tip]), NIGHT, maxf(1, n * n * .38))
	if n > 0:
		tree(c, tip, a + rng.randf_range(-.45, .25), length * .73, n - 1)
		tree(c, mid, a + rng.randf_range(.47, 1.12) * (1 if rng.randf() > .4 else -1), length * .71, n - 1)
	else:
		for i: int in rng.randi_range(0, 4):
			var pos := tip + Vector2(rng.randi_range(-7, 7), rng.randi_range(-5, 6))
			rect(c, pos.x, pos.y, 3, 2, Color("7d271f") if i == 0 else Color("2c161d"))


func river(c: Control) -> void:
	var t := time
	for i: int in 136:
		var d := fmod(i * 0.25176 + t * .042, 1.)
		var x := 480 + (26 + 40 * d) * sin(i * 86.3) + sin(i + t * 3) * 6
		var y := 208 + 117 * d
		var a: float = .46 * (1 - d) ** 3
		rect(c, x, y, 3 + absf(sin(t + i * 3)) * 24, 1, Color("e46047", a))
	for k: int in 4:
		var x := fmod(k * 201 + t * 8, 1200) - 100
		for i: int in 8:
			rule(c, x + i * 7, 182 + k * 9 + sin(i * 2 + k) * 4, 233, Color("bbdae42a"))
	crossing(c)
	var boat := Vector2(237 + 158 * (1 - exp(-t * .145)), 224 + sin(t * 1.43) * 1.1).round()
	c.draw_set_transform(boat, sin(t * 1.43) * .018)
	var edge := Color("060e18")
	c.draw_colored_polygon(
		PackedVector2Array(
			[Vector2(-57, -13), Vector2(-34, -8), Vector2(41, -9), Vector2(60, -13), Vector2(48, -2), Vector2(32, 1), Vector2(-37, 1)]
		),
		edge
	)
	for i: int in range(-27, 18):
		var a := float(i + 5) / 23.0
		var h := roundf(18 * sqrt(1 - a * a))
		rect(c, i, -h - 9, 1, h + 2, Color("0d1922"))
		if i % 6 == 0:
			rect(c, i, -h - 9, 1, h, Color("263447"))
	c.draw_arc(Vector2(14, -9), 12, PI, TAU, 24, edge, 7)
	c.draw_line(Vector2(35, -8), Vector2(35, -42), edge, 2)
	rect(c, 28, -42, 20, 2, edge)
	rect(c, 43, -40, 1, 8, edge)
	c.draw_line(Vector2(-40, -17), Vector2(-68, 5), edge, 2)
	c.draw_set_transform(Vector2.ZERO, 0)
	glow(c, boat + Vector2(43, -28), 1.4, 0)
	for i: int in 15:
		var d := fmod(i * .387 + t * .013, 1.0)
		var x := fmod(i * 177.1 + t * (4 + d * 5), 966)
		var y := 211 + 334 * d * d
		var vis := maxf(1.0 - smoothstep(220, 245, y), smoothstep(375, 419, absf(x - 480)))
		if vis > 0.05:
			if y < 245 and absf(boat.x - x) < 60:
				continue
			glow(c, Vector2(x, y + sin(t * 1.5 + i) * 1.8), (.38 + d * 1.4) * vis, i + 1)
	for i: int in 39:
		var v := fmod(i * .781 + t * .063, 1.)
		var x := fmod(55 + i * 211.3 + 25 * sin(t * .54 + i), 960)
		var y := 282 * v
		var s := 2 + i % 4
		var col := Color("b8eced", .47 * sin(PI * v))
		c.draw_line(Vector2(x, y), Vector2(x + s * sin(t + i), y + 2), col, 1.5)


func glow(c: Control, p: Vector2, r: float, k: int) -> void:
	if k > 0:
		for j: int in range(8, 0, -1):
			c.draw_circle(p, j * 1.63 * r, Color(.26, .82, .8, .036 + .012 * sin(time * 3 + k)))
		rect(c, p.x - r, p.y - r, 2 * r, 3 * r, Color("b3ede3"))
		c.draw_line(p, p + Vector2(3 * sin(time * 3 + k), -6 * r), Color("76e5d28c"), 1.4 * r)
		for j: int in 8:
			rect(c, p.x + sin(time * 2 + j * 4) * 3 - r, p.y + 6 * r + j * 2, r * 2, 1, Color(.26, .82, .8, .4 - j * .047))
		return
	for i: int in range(7, 0, -1):
		c.draw_circle(p, i * 2.36 * r, Color(1, .16, .041, .053 + .01 * sin(time * 3 + k)))
	rect(c, p.x - 3 * r, p.y - 4 * r, 6 * r, 8 * r, Color("de4c25"))
	rect(c, p.x - 2 * r, p.y - 3 * r, 4 * r, 6 * r, Color("ffc350"))
	rect(c, p.x - r, p.y - 2 * r, 2 * r, 4 * r, IVORY)
	for i: int in 13:
		var y := 226 + i * 1.8
		rect(c, p.x + sin(time * 4 + i * 12.35) * 3 - 2 * r, y, r * (4 + sin(time + i) * 3), 1, Color(1, .45, .11, .6 - i * .044))


## d/death/gate.c: 鬼门关 above the procession, visible through the fog on 奈何桥.
func gate(c: Control) -> void:
	var shadow := Color("101828")
	var stone := Color("162133")
	var tile := Color("0a1320")
	var teal := Color("365064")
	# The old wall fades sideways into the valley.
	for i: int in range(0, 280, 2):
		var high := roundf(167 + i * .18)
		if high > 205:
			continue
		rect(c, 680 + i, high, 2, 208 - high, stone)
		if i % 12 == 0:
			rect(c, 680 + i, high - 4, 6, 5, stone)
	for k: int in 2:
		var cx := 681
		var y := 119 - k * 30
		var half := 65 - k * 13
		rect(c, cx - half + 17, y + 2, (half - 17) * 2, 29, shadow)
		rect(c, cx - half + 12, y + 25, (half - 12) * 2, 4, tile)
		for i: int in range(-3, 4):
			var a := cx + i * (12 - k * 3)
			rect(c, a - 4, y + 10, 8 - k * 2, 12, Color("471f2b"))
			rect(c, a - 3, y + 13, 5 - k * 2, 7, Color("a94336"))
			rect(c, a - 1, y + 12, 1, 9, shadow)
			rect(c, a - 4, y + 15, 7, 1, shadow)
			rect(c, a - 6, y + 7, 2, 19, tile)
		# Raised eaves and ridge ends.
		for i: int in range(-half, half + 1):
			var side := float(abs(i)) / half
			var hi := roundf(y - 14 + 17 * smoothstep(.37, .96, side) - 14 * side ** 7)
			var lo := roundf(y + 8 - 12 * side ** 5)
			rect(c, cx + i, hi, 1, lo - hi, tile)
			rect(c, cx + i, hi - 1, 1, 1, teal)
			rect(c, cx + i, lo - 2, 1, 1, Color("6f3930"))
			if i % 5 == 0:
				rect(c, cx + i, hi + 1, 1, lo - hi - 5, Color("1f2d3d"))
		for signum: int in [-1, 1]:
			rect(c, cx + signum * (half - 1), y - 15, 2, 7, tile)
			rect(c, cx + signum * (half - 24), y - 20, 3, 8, tile)
			rect(c, cx + signum * (half - 22), y - 17, 4, 4, tile)
			if k == 0:
				rect(c, cx + signum * 53, y + 4, 1, 21, tile)
				c.draw_circle(Vector2(cx + signum * 53, y + 13), 9, Color("ff371521"))
				rect(c, cx + signum * 53 - 3, y + 9, 7, 9, Color("b62a27"))
				rect(c, cx + signum * 53 - 1, y + 10, 3, 6, Color("f98850"))
	for x: int in range(618, 745):
		var s := absf(x - 681)
		var foot := 208.0
		if s < 13:
			foot = roundf(169 - sqrt(169 - s * s))
		rect(c, x, 147, 1, foot - 147, shadow)
	rect(c, 613, 145, 137, 5, tile)
	rect(c, 620, 151, 123, 1, teal)
	rect(c, 665, 166, 32, 36, Color("0a1020"))
	c.draw_circle(Vector2(681, 168), 13, Color("0a1020"))
	for i: int in 14:
		var h := roundf(sqrt(196 - i * i))
		for signum: int in [-1, 1]:
			rect(c, 681 + i * signum, 169 - h, 1, 3, Color("344556"))
			rect(c, 681 + i * signum, 169 - h + 3, 1, 1, Color("773536"))
	for xx: int in [666, 696]:
		rect(c, xx, 168, 2, 24, teal)
	for xx: int in [644, 718]:
		rect(c, xx, 158, 3, 15, tile)
		rect(c, xx - 2, 161, 7, 7, Color("bf3e36"))
		rect(c, xx, 162, 2, 5, Color("ff8552"))
	for i: int in range(35, 0, -1):
		c.draw_circle(Vector2(681, 182), i, Color("e7391804"))
	# A low stone span, partly obscured by mist at both ends.
	for x: int in range(376, 682):
		var y := deck(x)
		var height := clampf(208 - y, 1, 48)
		for arch: int in [451, 513, 575, 637]:
			var dx := absf(x - arch)
			if dx < 27:
				height = minf(height, 35 - sqrt(729 - dx * dx))
		rect(c, x, y, 1, ceilf(height), Color("223446"))
		rect(c, x, y, 1, 2, Color("557182"))
		rect(c, x, y + 3, 1, 2, Color("121e2c"))
		if x % 16 == 0:
			rect(c, x, y - 6, 2, 7, stone)
			rect(c, x - 1, y - 7, 4, 2, teal)
		rect(c, x, y - 4, 1, 1, Color("263848"))
	for x: int in range(206, 960, 2):
		var alpha := smoothstep(212, 418, x) * (1.0 - smoothstep(752, 960, x))
		var y := roundf(208 + sin(x * .03) * 2 + sin(x * .11))
		Ink.grad(c, Rect2(x, y - 32, 2, 32), Color("87b1bf00"), Color("819faa", alpha * .75), true)
		Ink.grad(c, Rect2(x, y, 2, 29), Color("819faa", alpha * .75), Color("7194ab00"), true)
		var shadow_len := maxf(0, 18 - absf(x - 681) * .25)
		if shadow_len > 0:
			Ink.grad(c, Rect2(x, 208, 2, shadow_len), Color("34253564"), Color("362c3a00"), true)


func deck(x: float) -> float:
	var u := clampf((x - 376.) / 305., 0, 1)
	return roundf(208 - 25 * u - 20 * sin(PI * u))


func crossing(c: Control) -> void:
	var lit := 1.0 - progress
	var t := time
	for i: int in range(20, 0, -1):
		c.draw_circle(Vector2(681, 179), i, Color(1, .11, .04, .026 + .039 * lit + .006 * sin(t * 2)))
	for i: int in 38:
		var v := i / 38.
		var x := 681 + sin(i * 7.3 + t * 3) * (6 + 13 * v)
		rect(c, x - 6, 208 + v * 48, 7 + sin(i + t) * 5, 1, Color("ed3925", (1 - v) * (.54 + .3 * lit)))
	for i: int in 13:
		var q := fmod(i * .077 + t * .023 + .007 * sin(i * 34), 1.)
		var x := roundf(392 + q * 290)
		var h := roundf(18 + 4 * sin(i * 64) - q * 2)
		var y := deck(x) - h + roundf(.72 * sin(i * 3 + t * 4))
		var ghost := Color("90b4bb").lerp(Color("e4f4df"), smoothstep(465, 605, x))
		ghost.a = sin(PI * q) * .67 + .13
		c.draw_circle(Vector2(x + 1, y), 2.5, ghost)
		rect(c, x - 1, y - 1, 4, 2, Color("081019bb"))
		c.draw_colored_polygon(
			PackedVector2Array([Vector2(x - 2, y + 2), Vector2(x + 2, y + 2), Vector2(x + 3, y + h), Vector2(x - 5, y + h - 1)]), ghost
		)
		rect(c, x - 3, y + 4, 1, 6, ghost)
		for n: int in 7:
			rect(c, x - 5 - n, y + h - 1, 1, 2, Color(ghost, .42 - n * .06))
	for i: int in 9:
		var p := Vector2(660 + fmod(19.4 * i + time * 1.3, 37), 178 - 11 * fmod(i * .76 + time * .31, 1.))
		rect(c, p.x, p.y, 1, 1, Color("ff8057"))
	for i: int in 10:
		var x := 365 + fmod(i * 164.08 + time * 7, 483)
		var y := 165 + 4 * i + sin(time * .5 + i) * 4
		for j: int in 5:
			rule(c, x - 110 + j * 3, y + j, 194, Color("a9c6d219"))
	for i: int in 5:
		var p := Vector2(503 + i * 36, 198 - i * 2 + sin(t * 1.55 + i * 3) * 3)
		for j: int in range(6, 0, -1):
			c.draw_circle(p, 1.6 * j, Color("8dffe70c"))
		rect(c, p.x - 1, p.y - 2, 2, 4, Color("bcf6ea"))
