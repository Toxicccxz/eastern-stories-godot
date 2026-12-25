class_name Brush
extends RefCounted

## 一笔 (DECISIONS「一笔」): what a button, a chosen row and a cancel are drawn with: one stroke
## of a loaded brush, or a thin line under the word. No two are alike: the seed (the words, seed_of())
## picks the hand (a heavy start, two passes, a split end, a dry one), the slope, the sag, how the
## bristles start and leave, the drops. The same words are always the same stroke, so a page
## opened again looks as it did. Nothing here uses the game's RNG.
## A stroke is one triangle list (a screen of buttons is as many draw calls as it has buttons),
## kept while it stands whole and made again only while it is being written.

## How far apart the bristles lie.
const BRISTLE: float = 2.0
const KEPT: int = 320
## `p` of a stroke that is whole but fading: drawn as it is, not kept (each frame's is another).
const PASSING: float = 0.999
const GLEAM := Color(1.0, 0.95, 0.85, 0.13)

static var _whole: Dictionary[int, Array] = {}


## The seed of what is written: numbers left out, so 「背包 12」 keeps its stroke at 13.
static func seed_of(words: String) -> int:
	var plain := ""
	for index: int in words.length():
		if not words[index].is_valid_int():
			plain += words[index]
	return absi(hash(plain)) % 9973


## The stroke in `r`, written as far as `p` (0 … 1). `tail`: how long its dry end may be;
## `flip`: written from the right. `word`: where the word on it begins and ends, from the left of
## `r`: no bristle starts late or runs dry over it.
static func stroke(on: RID, r: Rect2, tint: Color, p: float, sd: int, tail: float = 26.0, flip: bool = false, word: Vector2 = Vector2.ZERO) -> void:
	if p <= 0.0 or tint.a <= 0.0 or r.size.x < 6.0 or r.size.y < 6.0:
		return
	var made: Array = whole(r.size, tint, sd, tail, flip, word) if p >= 1.0 else _write(r.size.round(), tint, p, sd, tail, flip, word)
	RenderingServer.canvas_item_add_set_transform(on, Transform2D(0.0, r.position.round()))
	lay(on, made)
	RenderingServer.canvas_item_add_set_transform(on, Transform2D.IDENTITY)


## The whole stroke in a box of `size`, kept: [indices, points, colours] from its corner.
static func whole(size: Vector2, tint: Color, sd: int, tail: float = 26.0, flip: bool = false, word: Vector2 = Vector2.ZERO) -> Array:
	var key: int = hash([sd, size.round(), tint, roundi(tail), flip, word.round()])
	if not _whole.has(key):
		if _whole.size() >= KEPT:
			_whole.clear()
		_whole[key] = _write(size.round(), tint, 1.0, sd, tail, flip, word)
	return _whole[key]


## Draws a stroke of whole() where the canvas item's own transform stands.
static func lay(on: RID, made: Array) -> void:
	if not (made[0] as PackedInt32Array).is_empty():
		RenderingServer.canvas_item_add_triangle_array(on, made[0], made[1], made[2])


## [indices, points, colours] of a stroke in a box of `size`.
static func _write(size: Vector2, tint: Color, p: float, sd: int, tail: float, flip: bool, word: Vector2) -> Array:
	var ink := Ink.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = sd * 7919 + 13
	ink.hand = posmod(sd, 4)
	ink.w = size.x
	ink.h = size.y * rng.randf_range(0.93, 1.06)
	ink.flip = flip
	var loose := minf(ink.h * 0.10, 4.2)
	ink.slope = rng.randf_range(0.45, 1.0) * loose * (1.0 if rng.randf() < 0.5 else -1.0)
	ink.sag = rng.randf_range(-0.7, 0.7) * loose
	var lean := rng.randf_range(-7.0, 7.0)
	var cut := rng.randf_range(-9.0, 9.0)
	ink.phase = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf_range(1.4, 2.8))
	ink.y0 = size.y * 0.5 + rng.randf_range(-1.0, 1.0)
	var rows := maxi(int(ink.h / BRISTLE), 4)
	ink.half = 1.0 / rows
	# Opaque bristles lie a hair over one another; see-through ones meet edge to edge.
	ink.lap = 0.3 if tint.a >= 0.99 else 0.0
	var w := ink.w
	var held := Vector2(w - word.y, w - word.x) if flip else word
	var reach := p * (w + 30.0)
	for i: int in rows:
		var v := (i + 0.5) / rows * 2.0 - 1.0
		var from := v * v * 5.0 + rng.randf_range(0, 5) + (v + 1.0) * 0.5 * lean + maxf(-lean, 0.0)
		var full := w - v * v * 8.0 - rng.randf_range(0, 7) + v * cut * 0.5
		var dry := tail * rng.randf_range(0.15, 1.0)
		match ink.hand:
			1:
				if v > 0.12:
					from += 7.0
					full += 5.0
				else:
					full -= 7.0
			2:
				if absf(v - 0.25) < 0.16:
					dry += tail * 0.7
			3:
				if v < -0.1:
					full += 4.0
				dry += tail * 0.35 * rng.randf()
		var solid := full - minf(dry, tail)
		if word.y > word.x and absf(v) < 0.8:
			from = minf(from, held.x - 2.0)
			solid = maxf(solid, held.y + 1.0 + absf(v) * 2.0)
			full = maxf(full, solid)
		var lead := rng.randf_range(-16, 0)
		var gap := rng.randf_range(0.05, 0.55)
		var luck := rng.randf()
		var stop := minf(full, reach + lead) if p < 1.0 else full
		if stop <= from:
			continue
		ink.bristle(v, from, minf(stop, solid), tint)
		if stop > solid and luck > 0.26:
			var x := solid + (full - solid) * gap
			if stop > x + 2.0:
				ink.bristle(v, x, stop, Color(tint, tint.a * 0.85))
		if absf(v) > 0.62 and luck > 0.72 and stop > w * 0.6:
			var b := w * rng.randf_range(0.3, 0.62)
			ink.bristle(v, b, minf(b + rng.randf_range(14, 34), stop), Color(GLEAM, GLEAM.a * tint.a))
	if p > 0.9:
		for i: int in rng.randi_range(0, 3):
			var at := Vector2(w + rng.randf_range(-4, 7), rng.randf_range(-0.5, 0.5) * ink.h)
			if rng.randf() < 0.35:
				at = Vector2(rng.randf_range(w * 0.2, w * 0.9), (0.5 + rng.randf_range(0.04, 0.12)) * ink.h * (1.0 if rng.randf() < 0.6 else -1.0))
			if flip:
				at.x = w - at.x
			var big := rng.randi_range(2, 4)
			ink.box(Rect2((Vector2(0.0, ink.y0) + at).round(), Vector2(big, maxi(big - 1, 2))), tint)
	return [ink.indices, ink.points, ink.colours]


## The quiet one: a thin line, each drawn its own way (a flick at the end, a second pass, a
## heavy start, a skip).
static func line(on: RID, at: Vector2, wide: float, tint: Color, p: float, sd: int) -> void:
	if p <= 0.0 or tint.a <= 0.0 or wide < 4.0:
		return
	RenderingServer.canvas_item_add_set_transform(on, Transform2D(0.0, at))
	lay(on, line_made(wide, tint, p, sd))
	RenderingServer.canvas_item_add_set_transform(on, Transform2D.IDENTITY)


## line()'s own mesh ([indices, points, colours] from its left end; the whole one kept), for
## whoever lays it under a transform of their own (lay(): a line written toward the left).
static func line_made(wide: float, tint: Color, p: float, sd: int) -> Array:
	if p < 1.0:
		return _rule(wide, tint, p, sd)
	var key: int = hash([sd, roundi(wide), tint])
	if not _whole.has(key):
		if _whole.size() >= KEPT:
			_whole.clear()
		_whole[key] = _rule(wide, tint, 1.0, sd)
	return _whole[key]


## [indices, points, colours] of a line `wide`, from its left end.
static func _rule(wide: float, tint: Color, p: float, sd: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd * 7919 + 5
	var tilt := rng.randf_range(0.8, 2.4) * (1.0 if rng.randf() < 0.5 else -1.0) * minf(wide / 80.0, 1.0)
	if wide > 220.0:
		tilt *= 0.5
	var bow := rng.randf_range(-1.6, 1.6)
	var ink := Ink.new()
	var pull := func(from: float, to: float, dy: float, fat: float) -> void:
		var end := minf(to, wide * p)
		var x := from
		while x < end:
			var step := minf(4.0, end - x)
			var u := x / maxf(wide, 1.0)
			var k := (x - from) / maxf(to - from, 1.0)
			var thick := fat * (1.0 if k > 0.05 and k < 0.35 else (0.7 if k < 0.8 else 0.45))
			ink.box(Rect2(x, dy + tilt * (u - 0.5) + bow * 4.0 * u * (1.0 - u), step, maxf(thick, 1.0)), Color(tint, tint.a * (1.0 if k < 0.9 else 0.6)))
			x += step
	match posmod(sd, 4):
		0:
			pull.call(0.0, wide, 0.0, 3.0)
			if p >= 1.0:
				for i: int in 4:
					ink.box(Rect2(wide - 2.0 + i * 2.0, tilt * 0.5 - i * 1.4, 2.0, 1.5), tint)
		1:
			pull.call(0.0, wide * 0.86, 0.0, 2.6)
			pull.call(wide * 0.3, wide, 3.0, 1.6)
		2:
			ink.box(Rect2(-3.0, -1.5 - tilt * 0.5, 5.0, 4.0), tint)
			pull.call(0.0, wide, 0.0, 2.2)
		_:
			var hole := rng.randf_range(0.55, 0.75)
			pull.call(-3.0, wide * hole, 0.0, 3.0)
			pull.call(wide * (hole + 0.05), wide, 1.0, 2.0)
	return [ink.indices, ink.points, ink.colours]


## A stroke being put together.
class Ink extends RefCounted:
	var hand: int = 0
	var w: float = 0.0
	var h: float = 0.0
	var y0: float = 0.0
	var slope: float = 0.0
	var sag: float = 0.0
	var phase := Vector3.ZERO
	var half: float = 0.0
	var lap: float = 0.0
	var flip: bool = false
	var indices := PackedInt32Array()
	var points := PackedVector2Array()
	var colours := PackedColorArray()

	## One hair of the brush at `v` (-1 its top … 1 its foot), a ribbon from `from` to `to`.
	func bristle(v: float, from: float, to: float, tint: Color) -> void:
		if to - from < 1.0:
			return
		var steps := maxi(int((to - from) / maxf(7.0, w / 26.0)), 1)
		var first := points.size()
		for n: int in steps + 1:
			var x := lerpf(from, to, float(n) / steps)
			var u := x / w
			var fat := 0.94 + 0.05 * sin(u * 5.0 * phase.z + phase.x) + 0.03 * sin(u * 13.0 + phase.y)
			if hand == 0:
				fat += 0.13 * exp(-pow((u - 0.05) / 0.07, 2.0)) - 0.12 * u
			elif hand == 2:
				fat += 0.10 * exp(-pow((u - 0.93) / 0.09, 2.0)) - 0.05 * (1.0 - u)
			var drift := y0 + slope * (u - 0.5) + sag * 4.0 * u * (1.0 - u)
			var reach := h * 0.5 * fat
			var across := w - x if flip else x
			points.append(Vector2(across, drift + (v - half) * reach - lap))
			points.append(Vector2(across, drift + (v + half) * reach + lap))
			colours.append(tint)
			colours.append(tint)
		for n: int in steps:
			var at := first + n * 2
			indices.append_array([at, at + 1, at + 2, at + 1, at + 3, at + 2])

	func box(r: Rect2, tint: Color) -> void:
		var first := points.size()
		for corner: Vector2 in [r.position, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y), r.end]:
			points.append(corner)
			colours.append(tint)
		indices.append_array([first, first + 1, first + 2, first + 1, first + 3, first + 2])
