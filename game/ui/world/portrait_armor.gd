extends PortraitPixels
## The chest turns to the right. The near shoulder projects farther towards
## us, the far one tucks behind the breastplate. Each lame covers the next.

var _metal: Color
var _shade: Color
var _cord: Color
var _mirror: Color


func paint(body: Image, data: Dictionary, chest: Vector2i, bust: bool) -> void:
	canvas = body
	_metal = ink(data, "plate", "8e979d")
	_shade = ink(data, "plate2", "6f777b")
	_cord = ink(data, "trim", "6b1c12")
	_mirror = ink(data, "mirror", "d6dcdf")
	var near := chest + (Vector2i(-34, -20) if bust else Vector2i(-28, -11))
	var far := chest + (Vector2i(28, -14) if bust else Vector2i(22, -9))
	var heart := chest + (Vector2i(10, 2) if bust else Vector2i(5, 0))
	_shoulder(far, 13 if bust else 9, 1)
	if not bust:
		_scales(chest)
	for shoulder: Vector2i in [far, near]:
		line(shoulder, heart, _cord.darkened(0.42), 13 if bust else 8)
		line(shoulder - Vector2i.DOWN, heart, _cord, 10 if bust else 6)
		line(shoulder - Vector2i(0, 3), heart - Vector2i.DOWN, _metal, 2)
	_shoulder(near, 19 if bust else 12, -1)
	# The raised bezel casts a narrow shadow on the side away from the window.
	var radius: int = 17 if bust else 11
	oval(heart + Vector2i(-1, 2), radius + 2, radius + 3, _shade.darkened(0.54))
	oval(heart, radius + 1, radius + 2, _cord)
	oval(heart, radius, radius + 1, _metal.lightened(0.33))
	oval(heart + Vector2i(1, 1), radius - 1, radius, _shade.darkened(0.2))
	oval(heart, radius - 2, radius - 1, _metal)
	oval(heart - Vector2i.ONE, radius - 4, radius - 3, _mirror.darkened(0.13))
	oval(heart - Vector2i(2, 3), radius - 5, radius - 5, _mirror)
	line(heart - Vector2i(5, 1), heart - Vector2i(1, 6), _mirror.lightened(0.62), 2)


func _scales(chest: Vector2i) -> void:
	for row: int in range(4, -1, -1):
		for col: int in 6:
			var x: int = -20 + col * 7
			var y: int = -14 + row * 7 + absi(col - 3)
			var p := chest + Vector2i(x, y)
			var plate := _shade if col < 2 or col == 5 else _metal
			box(p, 8, 9, _shade.darkened(0.42))
			box(p + Vector2i.ONE, 6, 7, plate.darkened(row * 0.035))
			line(p + Vector2i(1, 7), p + Vector2i(5, 7), plate.lightened(0.22))
			line(p + Vector2i(2, 3), p + Vector2i(2, 5), _cord)
			dot(p + Vector2i(5, 4), _mirror)


func _shoulder(top: Vector2i, width: int, side: int) -> void:
	var depth: int = roundi(width * 0.46)
	for i: int in range(2, -1, -1):
		var center := top + Vector2i(side * i * 2, depth * i)
		for x: int in range(-width, width + 1):
			var t: float = float(x) / width
			var bend := roundi(depth * (t*t*0.58 + side*t*0.27))
			var p := center + Vector2i(x, bend - depth)
			var tone := _metal if t > -0.55 and t < 0.45 else _shade
			if side > 0 or t > 0.72:
				tone = tone.darkened(0.18)
			var height: int = depth + 3 - absi(bend) / 2
			box(p, 1, height + 3, _cord.darkened(0.38))
			box(p, 1, height + 1, tone)
			dot(p + Vector2i(0, height), tone.lightened(0.34))
			if t > -0.57 and t < -0.15:
				box(p + Vector2i(0, 1), 1, 2, _metal.lightened(0.37))
			if x == 0 or absi(x) == width - 3:
				dot(p + Vector2i(0, height - 1), _shade.darkened(0.52))
				dot(p + Vector2i(0, height - 2), _mirror)
