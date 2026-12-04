class_name BattleImpactBurst
extends Control

## 战斗观感 B (DECISIONS「战斗观感 B」): the moment a blow lands with weight (a 重, a special's blow,
## a felling blow), drawn over the scene and under the panel — ink flung from where it landed
## (mostly the way the blow went), a white flash at its heart, ink closing in from the screen's
## edges, the wound's number in brush figures; and a felling blow's name down a paper strip at
## the screen's side with a seal under it. Quiet the rest of the time: a turn-based fight is
## still until someone strikes.
## Presentation only: it reads a told line and draws; nothing here is a rule.

const EDGE_SHADER: Shader = preload("res://presentation/battle/shaders/ink_edge.gdshader")
const INK: Color = Color("0c0a0b")
const PAPER: Color = Color("efe6d2")
const SEAL: Color = Color("b3261e")
## The word in the seal under a felling blow's name.
const FELL_SEAL: String = "绝"

var _bursts: Array[Dictionary] = []
var _numbers: Array[Dictionary] = []
var _strip: Dictionary = {}
var _edge: ColorRect
var _edge_material := ShaderMaterial.new()
var _edge_tween: Tween


func _init() -> void:
	name = "ImpactBurst"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_edge = ColorRect.new()
	_edge.name = "EdgeInk"
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edge_material.shader = EDGE_SHADER
	_edge_material.set_shader_parameter("amount", 0.0)
	_edge.material = _edge_material
	_edge.visible = false
	add_child(_edge)
	set_process(false)


## Ink flung from `at` (this control's own px) along `direction` (the way the blow went on the
## screen), `power` 1 for a 重 and more for a special's or a felling blow, over `seconds`; `accent`
## the colour a few of the streaks take (a 死斗's dark red; the ink's own for none); `flash`: the
## white at its heart and the ink at the screen's edges (off with the setting's 闪光).
func burst(at: Vector2, direction: Vector2, power: float, seconds: float, accent: Color, flash: bool, place_seed: int, data: Dictionary) -> void:
	if seconds <= 0.0 or power <= 0.0:
		return
	_bursts.append({
		"at": at, "direction": direction.normalized() if direction.length() > 0.01 else Vector2.RIGHT, "power": power, "seconds": seconds,
		"age": 0.0, "accent": accent, "flash": flash, "seed": place_seed,
		"radius": float(data.get("radius", 150.0)), "streaks": int(data.get("streaks", 18)),
		"ink": Color(String(data.get("ink", INK.to_html()))), "slash": float(data.get("slash", 0.0)),
	})
	if _bursts.size() > 4:
		_bursts.pop_front()
	var edge: float = clampf(float(data.get("edge", 0.6)) * minf(power, 1.4), 0.0, 1.0)
	if flash and edge > 0.0:
		_close_in(edge, seconds, float(place_seed % 97))
	set_process(true)
	queue_redraw()


## The wound's number in brush figures by `at`: it lands big, settles and drifts up.
func number(at: Vector2, text: String, colour: Color, figure_size: int, seconds: float) -> void:
	if seconds <= 0.0 or text.is_empty():
		return
	_numbers.append({"at": at, "text": text, "colour": colour, "size": figure_size, "seconds": seconds, "age": 0.0})
	if _numbers.size() > 6:
		_numbers.pop_front()
	set_process(true)
	queue_redraw()


## A felling blow's name down a paper strip at the screen's right (`right`) or left edge, `seal`
## the word in the red seal under it, over `seconds`. Only in the brush hand (a language whose
## words stand upright); false when it is not shown.
func strip(text: String, right: bool, seal: String, seconds: float, place_seed: int) -> bool:
	if seconds <= 0.0 or text.is_empty() or not GameTheme.brush_hand:
		return false
	_strip = {"text": text, "right": right, "seal": seal, "seconds": seconds, "age": 0.0, "seed": place_seed}
	set_process(true)
	queue_redraw()
	return true


## Everything gone at once (the fight ended, the panel closed).
func clear() -> void:
	_bursts.clear()
	_numbers.clear()
	_strip = {}
	if _edge_tween != null and _edge_tween.is_valid():
		_edge_tween.kill()
	_edge_material.set_shader_parameter("amount", 0.0)
	_edge.visible = false
	set_process(false)
	queue_redraw()


## Whether anything of a moment still shows (tests).
func showing() -> bool:
	return not _bursts.is_empty() or not _numbers.is_empty() or not _strip.is_empty() or _edge.visible


## What shows now (tests): [bursts, numbers, whether the strip is up].
func shown() -> Array:
	return [_bursts.size(), _numbers.size(), not _strip.is_empty()]


func _close_in(amount: float, seconds: float, edge_seed: float) -> void:
	if _edge_tween != null and _edge_tween.is_valid():
		_edge_tween.kill()
	_edge.visible = true
	_edge_material.set_shader_parameter("seed", edge_seed)
	_edge_tween = create_tween()
	_edge_tween.tween_method(_set_edge, float(_edge_material.get_shader_parameter("amount")), amount, seconds * 0.1)
	_edge_tween.tween_interval(seconds * 0.25)
	_edge_tween.tween_method(_set_edge, amount, 0.0, seconds * 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_edge_tween.tween_callback(func() -> void: _edge.visible = false)


func _set_edge(amount: float) -> void:
	_edge_material.set_shader_parameter("amount", amount)


func _process(delta: float) -> void:
	for list: Array in [_bursts, _numbers]:
		for entry: Dictionary in list:
			entry["age"] = float(entry["age"]) + delta
	_bursts = _bursts.filter(func(entry: Dictionary) -> bool: return float(entry["age"]) < float(entry["seconds"]))
	_numbers = _numbers.filter(func(entry: Dictionary) -> bool: return float(entry["age"]) < float(entry["seconds"]))
	if not _strip.is_empty():
		_strip["age"] = float(_strip["age"]) + delta
		if float(_strip["age"]) >= float(_strip["seconds"]):
			_strip = {}
	if _bursts.is_empty() and _numbers.is_empty() and _strip.is_empty():
		set_process(false)
	queue_redraw()


func _draw() -> void:
	if not _strip.is_empty():
		_draw_strip(_strip)
	for entry: Dictionary in _bursts:
		_draw_burst(entry)
	for entry: Dictionary in _numbers:
		_draw_number(entry)


func _draw_burst(entry: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(entry["seed"])
	var t: float = clampf(float(entry["age"]) / float(entry["seconds"]), 0.0, 1.0)
	var power: float = entry["power"]
	var at: Vector2 = entry["at"]
	var radius: float = float(entry["radius"]) * (0.75 + 0.25 * power)
	# Flung out fast, then it hangs and thins away.
	var grow: float = 1.0 - pow(1.0 - minf(t / 0.2, 1.0), 3.0)
	var fade: float = 1.0 - smoothstep(0.4, 1.0, t)
	var along: float = (entry["direction"] as Vector2).angle()
	var accent: Color = entry["accent"]
	var ink: Color = entry["ink"]
	# One long stroke through where it landed, across the whole screen, gone in a blink.
	var slash: float = entry["slash"]
	if slash > 0.0 and entry["flash"] and t < 0.3:
		var thin: float = 1.0 - t / 0.3
		var way := Vector2.from_angle(along)
		var across := Vector2(-way.y, way.x)
		var half: float = size.length() * 0.5 * slash * (0.4 + 0.6 * grow)
		var thick: float = radius * 0.05 * thin
		draw_colored_polygon(PackedVector2Array([at - way * half, at - across * thick * 2.2, at + way * half, at + across * thick * 2.2]), Color(accent, accent.a * 0.55 * thin))
		draw_colored_polygon(PackedVector2Array([at - way * half, at - across * thick, at + way * half, at + across * thick]), Color(1.0, 0.98, 0.92, thin))
	var count: int = int(round(float(entry["streaks"]) * (0.7 + 0.3 * power)))
	for index: int in count:
		# Most of it goes the way the blow went; a few drops any way.
		var angle: float = along + rng.randfn(0.0, 0.55) if index % 4 != 3 else rng.randf_range(-PI, PI)
		var reach: float = radius * rng.randf_range(0.35, 1.25) * grow
		var width: float = radius * rng.randf_range(0.02, 0.06)
		var colour: Color = accent if index % 5 == 2 else ink
		colour.a *= fade * rng.randf_range(0.75, 1.0)
		var out := Vector2.from_angle(angle)
		var side := Vector2(-out.y, out.x)
		var root: Vector2 = at + out * radius * 0.06
		# A flick of the brush: thin where it leaves, widest a third of the way, a point at its end.
		var belly: Vector2 = root + out * reach * 0.35
		# (Nothing to draw the instant it starts: a flick of no length is no polygon.)
		if reach >= 2.0:
			draw_colored_polygon(PackedVector2Array([root - side * width * 0.35, belly - side * width, root + out * reach, belly + side * width, root + side * width * 0.35]), colour)
		if index % 2 == 0:
			var drop: Vector2 = root + out * reach * rng.randf_range(1.08, 1.4)
			draw_circle(drop, width * rng.randf_range(0.5, 1.1), colour)
			if index % 4 == 0:
				draw_circle(drop + out * width * 3.0 + side * rng.randf_range(-6.0, 6.0), width * 0.4, colour)
	# The blot where it landed.
	if count > 0:
		var blot := PackedVector2Array()
		for corner: int in 14:
			blot.append(at + Vector2.from_angle(TAU * float(corner) / 14.0) * radius * rng.randf_range(0.1, 0.2) * (0.5 + 0.5 * grow))
		draw_colored_polygon(blot, Color(ink, ink.a * fade))
	# The white at its heart: four long points and a core, gone in a blink.
	if entry["flash"] and t < 0.2:
		var lit: float = 1.0 - t / 0.2
		var white := Color(1.0, 0.98, 0.92, lit)
		for point: int in 4:
			var out := Vector2.from_angle(along + PI * 0.5 * float(point) + 0.35)
			var side := Vector2(-out.y, out.x)
			var long: float = radius * (1.15 if point % 2 == 0 else 0.6) * (0.6 + 0.4 * lit)
			draw_colored_polygon(PackedVector2Array([at - side * radius * 0.05, at + out * long, at + side * radius * 0.05]), white)
		draw_circle(at, radius * 0.16 * (0.6 + 0.4 * lit), white)


func _draw_number(entry: Dictionary) -> void:
	var t: float = clampf(float(entry["age"]) / float(entry["seconds"]), 0.0, 1.0)
	var font: Font = GameTheme.brush_font()
	# It lands big and settles, then drifts up and thins away.
	var pop: float = lerpf(1.7, 1.0, 1.0 - pow(1.0 - minf(t / 0.14, 1.0), 2.0))
	var figure: int = GameTheme.brush_size(int(round(float(entry["size"]) * pop)))
	var alpha: float = 1.0 - smoothstep(0.6, 1.0, t)
	var text: String = entry["text"]
	var extent: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, figure)
	var at: Vector2 = (entry["at"] as Vector2) + Vector2(-extent.x * 0.5, -34.0 * t)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, figure, maxi(4, figure / 6), Color(INK, alpha))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, figure, Color(entry["colour"] as Color, alpha))


func _draw_strip(entry: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(entry["seed"])
	var t: float = clampf(float(entry["age"]) / float(entry["seconds"]), 0.0, 1.0)
	var text: String = entry["text"]
	var right: bool = entry["right"]
	var font: Font = GameTheme.brush_font()
	var letters: int = text.length()
	var tall: float = size.y * 0.6
	var top: float = size.y * 0.035
	var letter: int = int(clampf((tall - 96.0) / float(maxi(1, letters)), 34.0, 84.0))
	var wide: float = float(letter) * 1.5
	# It is pulled in from the edge, hangs, and is drawn away again.
	var slide: float = 1.0 - pow(1.0 - minf(t / 0.1, 1.0), 3.0) - smoothstep(0.86, 1.0, t)
	var inset: float = size.x * 0.035
	var left: float = (size.x - inset - wide if right else inset) + (1.0 - slide) * (wide + inset + 20.0) * (1.0 if right else -1.0)
	var bottom: float = top + minf(tall, float(letter) * 1.06 * float(letters) + 104.0)
	# The paper: its long edges torn, the same each time for the same blow.
	var paper := PackedVector2Array()
	var steps: int = 14
	for index: int in steps + 1:
		paper.append(Vector2(left + rng.randf_range(-5.0, 3.0), lerpf(top, bottom, float(index) / float(steps))))
	for index: int in steps + 1:
		paper.append(Vector2(left + wide + rng.randf_range(-3.0, 5.0), lerpf(bottom, top, float(index) / float(steps))))
	var shadow := PackedVector2Array()
	for point: Vector2 in paper:
		shadow.append(point + Vector2(5.0, 6.0))
	draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.35))
	draw_colored_polygon(paper, PAPER)
	# Ink flicked over its head and its foot.
	for blot: int in 7:
		var at := Vector2(left + rng.randf_range(-12.0, wide + 12.0), (top if blot % 2 == 0 else bottom) + rng.randf_range(-14.0, 14.0))
		draw_circle(at, rng.randf_range(2.0, 9.0), INK)
	# The name, one word under another, written as the strip comes in.
	var written: float = clampf((t - 0.06) / 0.16, 0.0, 1.0) * float(letters)
	var size_px: int = GameTheme.brush_size(letter)
	for index: int in letters:
		if float(index) >= written:
			break
		var word: String = text.substr(index, 1)
		var extent: Vector2 = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px)
		var base := Vector2(left + (wide - extent.x) * 0.5, top + 26.0 + float(letter) * 1.06 * float(index) + font.get_ascent(size_px))
		draw_string(font, base, word, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, INK)
	# The seal under it.
	var seal: String = entry["seal"]
	if not seal.is_empty() and t > 0.24:
		var press: float = lerpf(1.35, 1.0, clampf((t - 0.24) / 0.06, 0.0, 1.0))
		var edge: float = minf(wide * 0.5, 52.0) * press
		var box := Rect2(Vector2(left + wide * 0.5 - edge * 0.5, bottom - 22.0 - edge * 0.5 - 26.0), Vector2(edge, edge))
		draw_rect(box, SEAL)
		var seal_size: int = GameTheme.brush_size(int(edge * 0.72))
		var extent: Vector2 = font.get_string_size(seal, HORIZONTAL_ALIGNMENT_LEFT, -1, seal_size)
		draw_string(font, box.position + Vector2((edge - extent.x) * 0.5, (edge - font.get_height(seal_size)) * 0.5 + font.get_ascent(seal_size)), seal, HORIZONTAL_ALIGNMENT_LEFT, -1, seal_size, PAPER)
