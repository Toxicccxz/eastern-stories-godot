extends PortraitPixels
## The players face to the right. Wrap cloth round the temples, fasten small
## crowns at the roots of the topknots, and tuck the hair under a closed cap.
## Work on the original pixel grid of each painting, including the larger busts.

var _origin: Vector2i
var _size: Vector2
var _tilt: float
var _stroke: int


func paint(body: Image, female: bool, bust: bool, head: Dictionary, armor: Dictionary) -> void:
	var style: String = head.get("style", "") if head.get("kind") == "headwear" else ""
	var helmet: bool = armor.get("kind") == "helmet"
	if style.is_empty() and not helmet:
		return
	canvas = body
	_stroke = 2 if bust else 1
	if female:
		_origin = Vector2i(17, 48) if bust else Vector2i(34, 35)
		_size = Vector2(1.88, 1.62) if bust else Vector2(1.1, 1.1)
	else:
		_origin = Vector2i(48, 46) if bust else Vector2i(52, 25)
		_size = Vector2(1.45, 1.53) if bust else Vector2(0.72, 0.81)
	_tilt = 0.0
	var cloth := ink(head, "color", "4a3a39")
	if not female and style != "hairpin":
		_dye_band(bust, Color("241b20") if helmet else cloth)
	if helmet or style == "cap":
		# The helmet occupies the armour slot. A second piece of headwear can
		# still show as an under-wrap, not a second crown on top of the dome.
		_tuck(female, bust)
		_cap(armor if helmet else head, helmet, head if helmet and not style.is_empty() else {})
		return
	if style == "scarf":
		_scarf(cloth, ink(head, "accent", "5286a2"), female)
		return
	if female:
		_origin = Vector2i(37, 25) if bust else Vector2i(48, 18)
		_size = Vector2(1.64, 1.58) if bust else Vector2(1.05, 1.1)
	else:
		_origin = Vector2i(61, 22) if bust else Vector2i(60, 15)
		_size = Vector2(1.39, 1.34) if bust else Vector2(0.82, 0.87)
	_tilt = 0.23
	var accent := ink(head, "accent", "d8bf7a")
	if style == "hairpin":
		_pin(cloth, accent, head)
	else:
		_crown(cloth, accent, head, style == "tall")


func _p(x: int, y: int) -> Vector2i:
	return _origin + Vector2i((Vector2(x + _tilt*y, y - _tilt*x) * _size).round())


func _fold(points: PackedInt32Array, tone: Color) -> void:
	var path: Array[Vector2i] = []
	for i: int in range(0, points.size(), 2):
		path.append(_p(points[i], points[i+1]))
	poly(path, tone)


func _seam(points: PackedInt32Array, tone: Color) -> void:
	for i: int in range(2, points.size(), 2):
		line(_p(points[i-2], points[i-1]), _p(points[i], points[i+1]), tone, _stroke)


## Keep the artist's hair strands and trailing ribbon. Only the vermilion
## weave, its folds and the knot change dye.
func _dye_band(bust: bool, cloth: Color) -> void:
	var dyes: Dictionary = {
		0x99272a: cloth.darkened(0.29), 0x5e2321: cloth.darkened(0.54),
		0xc34a2d: cloth, 0xa1492e: cloth.lightened(0.12), 0x782425: cloth.darkened(0.43),
	} if bust else {
		0x942e26: cloth.darkened(0.32), 0x572e28: cloth.darkened(0.56),
		0xab472d: cloth.darkened(0.15), 0xc94d2f: cloth,
	}
	for y: int in range(6, 53 if bust else 36):
		for x: int in range(12 if bust else 40, 106 if bust else 82):
			if y > _origin.y and x > _origin.x + (7 if bust else 2):
				continue
			var c := canvas.get_pixel(x, y)
			if c.a > 0.0 and dyes.has(c.to_rgba32() >> 8):
				canvas.set_pixel(x, y, dyes[c.to_rgba32() >> 8])


func _scarf(cloth: Color, trim: Color, female: bool) -> void:
	var fold := cloth.lerp(trim, 0.42)
	var shade := fold.darkened(0.26)
	var light := cloth.lightened(0.34)
	if female:
		# The near end passes under the knot. The far fold turns down at the temple.
		_fold([0,0, 2,-6, 13,-12, 24,-15, 32,-14, 38,-10, 40,-5, 34,-8, 27,-8, 14,-4, 4,1], shade)
		_fold([1,-3, 4,-7, 15,-12, 25,-14, 33,-13, 38,-9, 31,-10, 17,-8, 6,-2], cloth)
		_fold([2,-2, 17,-8, 28,-12, 33,-12, 26,-9, 15,-5, 5,0], fold)
		_seam([5,-7, 18,-12, 25,-13], light)
		_seam([9,-4, 22,-9, 29,-11], light)
		# Keep both tails inside the close crop, behind the curve of the ear.
		var width := _size.x
		_size.x = minf(width, float(_origin.x - 1) / 17)
		_fold([2,-4, -5,-3, -11,2, -16,4, -13,5, -17,9, -8,5, 0,-1], fold)
		_fold([1,-3, -7,0, -10,9, -16,14, -9,11, -5,5, -2,4], cloth)
		_seam([-10,9, -5,1, 1,-2], light)
		_size.x = width
	else:
		# The man's tied band is already part of both paintings.
		_seam([5,-2, 17,-7, 28,-10, 35,-9], light)
		_seam([7,0, 19,-5, 30,-7, 37,-6], fold)
		return
	_fold([1,-5, 4,-2, 2,1, -2,0, -3,-3], shade)
	_fold([-2,-3, 0,-5, 3,-3, 1,-1], cloth)
	_seam([-1,-4, 1,-3], light)


func _crown(base: Color, gold: Color, data: Dictionary, tall: bool) -> void:
	var dark := base.darkened(0.53)
	var side := base.lightened(0.13)
	var bronze := gold.darkened(0.43)
	var gleam := gold.lightened(0.47)
	# Side and near face turn round the bun. The pin crosses behind the raised panel.
	_fold([-10,-4, -8,-10, -3,-12, 5,-11, 9,-7, 10,-1, 5,2, -7,2], dark)
	_fold([-9,-4, -7,-9, -2,-11, 1,-9, -1,-3, -5,-1], side)
	_fold([-4,-4, -1,-10, 5,-10, 8,-6, 8,-2, 2,0], base)
	_seam([-9,-4, -7,-9, -4,-10], bronze)
	_seam([-6,-4, -4,-9, -2,-10], base.lightened(0.3))
	_seam([-14,-4, -6,-4, 13,-6], bronze)
	_seam([-13,-5, -5,-5, 13,-6], gold)
	oval(_p(-13,-5), _stroke, _stroke, gold)
	dot(_p(-13,-6), gleam)
	if tall:
		# Three folded leaves of a 三清神冠, the foremost one catching the light.
		_fold([-6,-4, -8,-12, -4,-10, -1,-13, 3,-10, 8,-12, 9,-6, 6,-2], dark)
		_fold([-5,-5, -6,-10, -2,-8, 4,-10, 7,-9, 6,-4], side)
		_seam([-7,-11, -3,-9, -1,-12, 3,-10, 7,-12], gold)
		_seam([-4,-8, -1,-5, 4,-5, 7,-8], bronze)
		_fold([0,-7, 2,-10, 4,-7, 2,-4], gold)
		dot(_p(2,-8), gleam)
	else:
		_seam([-6,-8, 0,-10, 6,-9, 8,-6], bronze)
		_seam([-5,-8, 0,-9], gold)
		_fold([0,-5, 4,-9, 9,-6, 6,-2, 2,-2], bronze)
		_fold([1,-5, 4,-8, 8,-6, 5,-3, 3,-3], gold)
		var jade := ink(data, "gem", "7fbf9a")
		_fold([2,-5, 4,-7, 6,-6, 5,-4, 3,-4], jade.darkened(0.18))
		_seam([3,-6, 5,-6], jade)
		dot(_p(4,-6), jade.lightened(0.66))
	_fold([-10,-3, -3,-2, 6,-3, 10,-4, 10,-1, 6,1, -5,2, -10,0], dark)
	_seam([-10,-2, -5,0, 3,-1, 9,-3], bronze)
	_seam([-8,-2, -4,-1, 4,-2, 7,-3], gold)
	_seam([-5,-1, -2,-1], gleam)


func _pin(shaft: Color, accent: Color, data: Dictionary) -> void:
	# Only the ends of the pin show on opposite sides of the twist of hair.
	var hook := _p(-9,-6)
	_seam([-9,-5, -4,-2, -1,1], shaft.darkened(0.4))
	_seam([6,4, 9,6], shaft.darkened(0.4))
	_seam([-9,-6, -4,-3, -1,0], shaft)
	_seam([6,3, 9,5], shaft.lightened(0.22))
	if data.has("wings_color"):
		var wings := ink(data, "wings_color", "d6dcdf")
		_fold([-9,-6, -15,-9, -13,-6, -9,-5, -5,-9, -5,-11], wings)
		_seam([-14,-8, -10,-6, -6,-9], wings.lightened(0.4))
	oval(hook, 2*_stroke, _stroke, accent)
	dot(hook - Vector2i.ONE, shaft.lightened(0.61))
	line(hook, hook + Vector2i.DOWN * (8*_stroke), shaft)
	oval(hook + Vector2i.DOWN * (8*_stroke), _stroke, _stroke+1, accent)


func _tuck(female: bool, bust: bool) -> void:
	if not female:
		if bust:
			box(Vector2i(14, 20), 34, 34, Color.TRANSPARENT)
		else:
			box(Vector2i(40, 12), 13, 26, Color.TRANSPARENT)
	# A fitted cap covers the tied hair at the top, never the ear below it.
	box(Vector2i(_origin.x - 1, 0), roundi(40*_size.x)+2, _origin.y - roundi(10*_size.y), Color.TRANSPARENT)


func _cap(data: Dictionary, metal: bool, under: Dictionary) -> void:
	var base := ink(data, "metal" if metal else "color", "8a6a3a")
	var trim := ink(data, "trim" if metal else "accent", "d8bf7a")
	var shadow := base.darkened(0.5)
	var shade := base.darkened(0.27)
	var light := base.lightened(0.19)
	_fold([-2,0, -1,-10, 3,-17, 11,-22, 21,-24, 30,-22, 37,-16, 40,-10, 41,-4, 32,-6, 20,-5, 8,-1, 2,2], shadow)
	_fold([-1,-3, 0,-10, 4,-16, 11,-21, 20,-23, 27,-21, 33,-16, 36,-9, 21,-8, 10,-5], base)
	_fold([21,-23, 30,-21, 36,-16, 39,-10, 40,-6, 33,-8, 30,-16], shade)
	_fold([1,-8, 4,-16, 11,-20, 18,-22, 10,-16, 7,-9], light)
	_seam([1,-6, 8,-16, 16,-21, 21,-23], shade)
	_seam([22,-22, 27,-17, 30,-9], trim if metal else light)
	_seam([23,-22, 28,-17, 31,-9], shadow)
	if metal:
		_fold([-1,-3, 8,-5, 12,10, 3,15, 0,12], shadow)
		for i: int in 3:
			var y: int = i*4
			_fold([0,y, 8,y-4, 9,y, 2,y+4], shade)
			_seam([2,y+2, 8,y-1], light)
		var plume := ink(data, "plume", "c0392b")
		_fold([21,-24, 14,-26, 6,-25, -7,-18, -15,-11, -8,-13, -11,-9, 1,-15, 8,-21], plume.darkened(0.26))
		_fold([19,-24, 11,-25, 4,-23, -9,-15, 4,-19, 10,-22], plume)
		_seam([13,-25, 6,-24, -3,-19], plume.lightened(0.26))
	oval(_p(21,-24), _stroke+1, _stroke, trim)
	_seam([-1,-2, 9,-6, 22,-9, 32,-10, 40,-8], shade)
	_seam([-1,-1, 9,-5, 22,-8, 32,-9, 40,-7], trim)
	if not under.is_empty():
		_seam([1,1, 10,-3, 22,-6, 32,-7, 40,-5], ink(under, "color", "6b5a45"))
	oval(_p(31,-8), _stroke+1, _stroke+1, ink(data, "crest", trim.to_html(false)))
	dot(_p(30,-9), trim.lightened(0.5))
