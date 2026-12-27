class_name PortraitPixels
extends RefCounted
## Opaque marks on the 128 × 256 grid of the player's full portrait. Item colours may
## carry a material suffix for the voxel view. Here the highlights are painted by hand.

var canvas: Image


func ink(look: Dictionary, key: String, fallback: String) -> Color:
	return Color(String(look.get(key, fallback)).get_slice(":", 0))


func dot(p: Vector2i, c: Color) -> void:
	if Rect2i(Vector2i.ZERO, canvas.get_size()).has_point(p):
		canvas.set_pixelv(p, c)


func box(p: Vector2i, w: int, h: int, c: Color) -> void:
	canvas.fill_rect(Rect2i(p, Vector2i(w, h)), c)


func line(a: Vector2i, b: Vector2i, c: Color, width: int = 1) -> void:
	var d := (b - a).abs()
	var steps: int = maxi(1, maxi(d.x, d.y))
	var offset := Vector2i.ONE * (width >> 1)
	for i: int in steps + 1:
		var p := Vector2i(Vector2(a).lerp(Vector2(b), float(i) / steps).round())
		box(p - offset, width, width, c)


func oval(p: Vector2i, rx: int, ry: int, c: Color) -> void:
	for y: int in range(-ry, ry + 1):
		var x: int = roundi(rx * sqrt(1.0 - float(y * y) / maxi(1, ry * ry)))
		box(p + Vector2i(-x, y), x * 2 + 1, 1, c)


## Scan pairs of crossings on each row. Include the edges of narrow points and folds.
func poly(points: Array[Vector2i], c: Color) -> void:
	var top: int = points[0].y
	var bottom: int = top
	for i: int in points.size():
		line(points[i - 1], points[i], c)
		top = mini(top, points[i].y)
		bottom = maxi(bottom, points[i].y)
	for y: int in range(top, bottom):
		var hits: Array[int] = []
		for i: int in points.size():
			var a: Vector2i = points[i - 1]
			var b: Vector2i = points[i]
			if (a.y > y) != (b.y > y):
				hits.append(roundi(lerpf(a.x, b.x, float(y - a.y) / (b.y - a.y))))
		hits.sort()
		for i: int in range(1, hits.size(), 2):
			box(Vector2i(hits[i - 1], y), hits[i] - hits[i - 1] + 1, 1, c)
