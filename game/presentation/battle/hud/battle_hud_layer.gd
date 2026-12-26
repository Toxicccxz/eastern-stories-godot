class_name BattleHudLayer
extends BattleHudPaint

## 战斗界面重做: what the fight's interface draws on the scene itself, in two sheets.
## UNDER the plates and the deck: the ink that falls from the top and rises from the foot so
## the row reads on any map, the red edges when the player is hurt, the mode's word on a red
## stroke with the round's number, the foe's 起手印 over its head (what it is about to do; the
## unread sign while it is not read) and a stop's mark behind it. OVER them: the ink line from
## the pointed tile to that head with 克 or 怕, a pressed tile on its way to its beat, and the
## big 克 slammed between the two when the player's move beats theirs.
##
## It draws in the viewport's own pixels (heads come from the camera); `k` is the scale the
## plates and the deck are drawn at, so a small window shrinks all of it together.

const SLAM_SECONDS: float = 0.85
const HURT_SECONDS: float = 0.45
const SEAL_TURN: float = 0.32

## The large seal of the coming move: how far over the head's point its middle hangs, and its
## side (dots). 群战's bars keep clear of it (BattleHudCrowd).
const SEAL_RISE: float = 44.0
const SEAL_SIDE: float = 52.0

var over: bool = false
var now: float = 0.0
var k: float = 1.0
## The top's middle and the foot's left, in the viewport: where the 1280×720 canvas sits.
var canvas_at := Vector2.ZERO
var mode_word: String = ""
## The stroke under it (BattleModeLook.emblem): red for a fight to the death, brown for a 切磋, pale
## gold for a guide's 拆招.
var emblem: StringName = &"lethal"
## The keys' or the pad's place is on the mode's word (what it says then stands beside it).
var emblem_held: bool = false
var round_number: int = 0
## The foe the plates show: its head on the screen, what it is about to do.
var head := Vector2.ZERO
var head_shown: bool = false
## What it is about to do, on the seal over its head: `seal_key` names it (a change turns the
## seal over), `seal_word` its one character (the languages written in them), `seal_sign` its
## small sign (the others, and what has no character: a move not read).
var seal_key: String = ""
var seal_word: String = ""
var seal_sign: StringName = &""
var seal_tint := Color.WHITE
var seal_wanted: bool = false
## The blows are being told: the seal and a stop's mark are away (the names of the moves stand
## over the heads then).
var quiet: bool = false
## A move's name stands over that head now (BattleMoveTitles): the seal waits for it to go.
var covered: bool = false
## How long a pressed tile takes to its beat.
var flight: float = 0.72
## A stop's mark behind the foe's seal: &"danger" a starburst, &"exposed" a gold ring.
var mark: StringName = &""
## The aim: from a pointed tile to the head.
var aim_from := Vector2.ZERO
var aim_tag: StringName = &""
var aim_since: float = -1.0
var aim_verdict: int = 0
var aim_judged: bool = false
var hurt_at: float = -9.0
## [key, word, sign, tint] of the seal's face now and of the one it turned from.
var _seal_was: Array = []
var _seal_now: Array = []
var _seal_turned: float = -9.0
var _seal_shown: float = 0.0
var _flights: Array[Dictionary] = []
var _slams: Array[Dictionary] = []


func _init() -> void:
	super()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## A tile on its way: `rect` where it stood, `to` its beat, both on the screen.
func fly(rect: Rect2, to: Vector2, tag: StringName, art: Texture2D, cost: int, dark: bool, plain: bool) -> void:
	_flights.append({"t": now, "for": maxf(0.05, flight), "from": rect.get_center(), "to": to, "tag": tag, "art": art, "cost": cost, "dark": dark, "plain": plain, "w": rect.size.x / maxf(0.01, k), "h": rect.size.y / maxf(0.01, k)})


func flying() -> bool:
	return not _flights.is_empty()


## The player's move beat theirs: 克, between the two.
func slam(at: Vector2) -> void:
	_slams.append({"t": now, "at": at})


func slamming() -> bool:
	return not _slams.is_empty()


func hurt() -> void:
	hurt_at = now


func clear() -> void:
	_flights.clear()
	_slams.clear()
	aim_since = -1.0
	hurt_at = -9.0


func tick(p_now: float, delta: float) -> void:
	now = p_now
	if not over:
		if _seal_now.is_empty() or seal_key != String(_seal_now[0]):
			# (The first face, or one come while the seal is away, is there at once.)
			_seal_turned = now if not _seal_now.is_empty() and _seal_shown > 0.5 else -9.0
			_seal_was = _seal_now
			_seal_now = [seal_key, seal_word, seal_sign, seal_tint]
		_seal_shown = move_toward(_seal_shown, 1.0 if seal_wanted and head_shown and not quiet and not covered else 0.0, delta * 5.0)
	for index: int in range(_flights.size() - 1, -1, -1):
		if now - float(_flights[index]["t"]) >= float(_flights[index]["for"]):
			_flights.remove_at(index)
	for index: int in range(_slams.size() - 1, -1, -1):
		if now - float(_slams[index]["t"]) >= SLAM_SECONDS:
			_slams.remove_at(index)
	queue_redraw()


func _draw() -> void:
	ci = get_canvas_item()
	if over:
		_draw_aim()
		_draw_flights()
		_draw_slams()
		return
	_draw_shade()
	_draw_emblem()
	_draw_mark()
	_draw_seal()


# ---------------------------------------------------------------- under

func _draw_shade() -> void:
	var hurt_for: float = now - hurt_at
	if hurt_for < HURT_SECONDS:
		for i: int in 14:
			var edge: float = 0.5 * (1.0 - hurt_for / HURT_SECONDS) * pow(1.0 - i / 14.0, 2.0)
			draw_rect(Rect2(i * 7.0 * k, 0, 7.0 * k, size.y), Color(0.85, 0.1, 0.05, edge))
			draw_rect(Rect2(size.x - (i + 1) * 7.0 * k, 0, 7.0 * k, size.y), Color(0.85, 0.1, 0.05, edge))
	var step: float = 4.0 * k
	for i: int in 44:
		var part: float = float(i) / 43.0
		draw_rect(Rect2(0, size.y - (44 - i) * step, size.x, step + 1.0), Color(0.03, 0.02, 0.02, 0.62 * pow(part, 1.4)))
	for i: int in 30:
		var part: float = 1.0 - float(i) / 29.0
		draw_rect(Rect2(0, i * step, size.x, step + 1.0), Color(0.03, 0.02, 0.02, 0.34 * pow(part, 1.6)))


## Where the mode's word stands, on the screen (the opening's seal lands here).
func emblem_center() -> Vector2:
	return canvas_at + Vector2(640, 35) * k


func _draw_emblem() -> void:
	if mode_word.is_empty():
		return
	var px: int = _emblem_px()
	var wide: float = bf.get_string_size(mode_word, L, -1, px).x
	var half: float = _emblem_half()
	var inks: Array[Color] = emblem_inks(emblem)
	# Brush.stroke lays its own transform: the canvas's place and scale ride on its box.
	Brush.stroke(ci, Rect2(canvas_at + Vector2(640.0 - half, 12) * k, Vector2(half * 2.0, 46) * k), inks[0], 1.0, Brush.seed_of(mode_word), 30.0 * k)
	stand(Transform2D(0.0, Vector2(k, k), 0.0, canvas_at))
	# (A dark word on a pale stroke needs no dark edge: it would only blur it.)
	if inks[1].get_luminance() > inks[0].get_luminance():
		draw_string_outline(bf, Vector2(roundf(640.0 - wide * 0.5), 49.0 - (40 - px) * 0.3), mode_word, L, -1, px, 4, Color(BLACK, 0.5))
	draw_string(bf, Vector2(roundf(640.0 - wide * 0.5), 49.0 - (40 - px) * 0.3), mode_word, L, -1, px, inks[1])
	if emblem_held:
		var box: Rect2 = emblem_box()
		draw_rect(Rect2(box.position, Vector2(box.size.x, 54.0)), UiPalette.FOCUS, false, 2.0)
	if round_number > 0:
		var c := Vector2(640, 78)
		diamond(c, 13.0, BLACK)
		diamond(c, 11.0, WELL)
		var number: String = str(round_number)
		var w2: float = pf.get_string_size(number, L, -1, 12).x
		draw_string(pf, Vector2(roundf(c.x - w2 * 0.5), roundf(c.y + 4.0)), number, L, -1, 12, GOLD_PALE)
	stand()


func _emblem_px() -> int:
	var px: int = 40
	while px > 20 and bf.get_string_size(mode_word, L, -1, px).x > 220.0:
		px -= 2
	return px


func _emblem_half() -> float:
	return maxf(74.0, bf.get_string_size(mode_word, L, -1, _emblem_px()).x * 0.5 + 24.0)


## The word with its stroke and the round's number under it, on the canvas.
func emblem_box() -> Rect2:
	return Rect2(636.0 - _emblem_half(), 8.0, _emblem_half() * 2.0 + 8.0, 84.0)


## The stroke's colour and the word's on it (battle_stage.json `hud.emblem`).
static func emblem_inks(key: StringName) -> Array[Color]:
	var inks: Array = (look().get("emblem", {}) as Dictionary).get(String(key), ["a3301f", "efe2c2"])
	return [Color(String(inks[0])), Color(String(inks[1]))]


func _seal_center() -> Vector2:
	return head + Vector2(0, -44.0 + sin(now * 2.6) * 3.0 - (1.0 - _seal_shown) * 30.0) * k


## Where the 起手印 hangs, on the screen (its hover and the aim's end).
func seal_rect() -> Rect2:
	var c: Vector2 = head + Vector2(0, -SEAL_RISE) * k
	return Rect2(c - Vector2(SEAL_SIDE, SEAL_SIDE) * 0.5 * k, Vector2(SEAL_SIDE, SEAL_SIDE) * k)


func _draw_mark() -> void:
	if mark.is_empty() or not head_shown or quiet or covered:
		return
	var c: Vector2 = head + Vector2(0, -44.0) * k
	if mark == &"danger":
		glow(c, 110.0 * k, Color(1.0, 0.2, 0.1, 0.55))
		for pass_index: int in 2:
			var points := PackedVector2Array()
			for i: int in 28:
				var a: float = TAU * i / 28.0 + now * 0.4
				var r: float = ((62.0 if i % 2 == 0 else 38.0) if pass_index == 0 else (56.0 if i % 2 == 0 else 35.0)) * k
				points.append(c + Vector2(cos(a), sin(a)) * r)
			draw_colored_polygon(points, Color(BLACK, 0.85) if pass_index == 0 else Color("d43a1f"))
	else:
		# An opening to take: a gold ring that closes on the head.
		var pulse: float = fposmod(now * 0.9, 1.0)
		glow(c, 80.0 * k, Color(GOLD_PALE, 0.35))
		draw_arc(c, (70.0 - 26.0 * pulse) * k, 0.0, TAU, 48, Color(GOLD_PALE, 0.9 * (1.0 - pulse)), 3.0 * k)
		draw_arc(c, 40.0 * k, 0.0, TAU, 48, Color(GOLD, 0.8), 2.0 * k)


func _draw_seal() -> void:
	if _seal_shown < 0.5 or not head_shown or _seal_now.is_empty():
		return
	var c: Vector2 = _seal_center()
	var turned: float = clampf((now - _seal_turned) / SEAL_TURN, 0.0, 1.0)
	var face: Array = _seal_now if turned >= 0.5 or _seal_was.is_empty() else _seal_was
	var tint: Color = face[3]
	draw_colored_polygon(PackedVector2Array([c + Vector2(-8, 22) * k, c + Vector2(8, 22) * k, c + Vector2(0, 33) * k]), BLACK)
	glow(c, (46.0 + 30.0 * sin(PI * turned)) * k, Color(tint, 0.5))
	stand(Transform2D(0.0, Vector2(k, k), 0.0, c + Vector2(0, -14.0 * sin(PI * turned)) * k))
	stamp(Vector2.ZERO, 44.0, tint, String(face[1]) if worded() else "", 36, face[2], 0.0, absf(1.0 - 2.0 * turned))
	stand()


# ---------------------------------------------------------------- over

func _curve(a: Vector2, b: Vector2, t: float) -> Vector2:
	var c: Vector2 = (a + b) * 0.5 + Vector2(0, (-150.0 * k) - absf(b.x - a.x) * 0.12)
	# A way nearly straight up leans toward the screen's middle: the one aimed at stands under
	# its end, and the line would run over them.
	c.x += clampf((size.x * 0.5 - c.x) / (100.0 * k), -1.0, 1.0) * maxf(0.0, 220.0 * k - absf(b.x - a.x))
	return a.lerp(c, t).lerp(c.lerp(b, t), t)


## Whether the aim comes to the seal from its left (its end stands on that side, 克 / 怕 on
## the other).
func _aim_from_left() -> bool:
	return (aim_from.x if absf(aim_from.x - head.x) > 60.0 * k else size.x * 0.5) <= head.x


## One stroke along the way from `from` to `to`, written as far as `upto`: thin, full, thin.
## (Each piece a primitive of its own: where the way bends back on itself a piece may cross
## over, which no polygon may.)
func _ribbon(from: Vector2, to: Vector2, upto: float, colour: Color, wide: float) -> void:
	var n: int = 30
	var inks := PackedColorArray([colour, colour, colour, colour])
	var last_l := Vector2.ZERO
	var last_r := Vector2.ZERO
	for i: int in n + 1:
		var t: float = upto * float(i) / float(n)
		var p: Vector2 = _curve(from, to, t)
		var along: Vector2 = (_curve(from, to, t + 0.012) - p).normalized()
		var side := Vector2(-along.y, along.x)
		var w: float = wide * (0.3 + 0.7 * sin(PI * clampf(t * 0.9 + 0.05, 0.0, 1.0)))
		var l: Vector2 = p + side * w * 0.5
		var r: Vector2 = p - side * w * 0.5
		if i > 0 and l.distance_squared_to(last_l) > 0.2:
			draw_primitive(PackedVector2Array([last_l, l, r, last_r]), inks, PackedVector2Array())
		last_l = l
		last_r = r


## From the pointed move to the one it is aimed at, and what its tag does to theirs.
func _draw_aim() -> void:
	if aim_since < 0.0 or not head_shown:
		return
	var from: Vector2 = aim_from
	var to: Vector2 = head + Vector2(-34.0 if _aim_from_left() else 34.0, -44.0) * k
	var grown: float = clampf((now - aim_since) / seconds("aim_ms", 220.0), 0.0, 1.0)
	var colour: Color = bright(aim_tag)
	_ribbon(from, to, grown, Color(BLACK, 0.5), 13.0 * k)
	_ribbon(from, to, grown, colour, 9.0 * k)
	_ribbon(from, to, grown, colour.lerp(LIGHT, 0.6), 3.0 * k)
	for i: int in 5:
		var t: float = fposmod(now * 0.9 + i * 0.2, 1.0)
		if t < grown:
			draw_circle(_curve(from, to, t), 2.6 * k, Color(LIGHT, 0.9 * sin(PI * t)))
	var tip: Vector2 = _curve(from, to, grown)
	var along: Vector2 = (tip - _curve(from, to, grown - 0.03)).normalized()
	var side := Vector2(-along.y, along.x)
	if not along.is_zero_approx():
		draw_colored_polygon(PackedVector2Array([tip + along * 15.0 * k, tip - along * 5.0 * k + side * 12.0 * k, tip - along * 5.0 * k - side * 12.0 * k]), Color(BLACK, 0.6))
		draw_colored_polygon(PackedVector2Array([tip + along * 11.0 * k, tip - along * 3.0 * k + side * 8.0 * k, tip - along * 3.0 * k - side * 8.0 * k]), colour.lerp(LIGHT, 0.25))
	if grown < 1.0 or not aim_judged or aim_verdict == 0:
		return
	var since: float = now - aim_since - seconds("aim_ms", 220.0)
	var c: Vector2 = head + Vector2(44.0 if _aim_from_left() else -44.0, -62.0) * k
	if aim_verdict > 0 and since < 0.4:
		glow(c, (40.0 + 100.0 * since) * k, Color(1.0, 0.5, 0.3, 0.8 * (1.0 - since / 0.4)))
	stand(Transform2D(0.0, Vector2(k, k), 0.0, c))
	verdict_stamp(Vector2.ZERO, aim_verdict, 36.0, 18, -0.16, 1.0 + 1.5 * exp(-since * 16.0))
	stand()


## A pressed tile on its way to its beat: it turns over as it goes and lands small.
func _draw_flights() -> void:
	for one: Dictionary in _flights:
		var p: float = clampf((now - float(one["t"])) / float(one["for"]), 0.0, 1.0)
		var eased: float = p * p * (3.0 - 2.0 * p)
		var from: Vector2 = one["from"]
		var to: Vector2 = one["to"]
		var w: float = one["w"]
		var h: float = one["h"]
		for ghost: int in range(4, -1, -1):
			var t: float = clampf(eased - ghost * 0.035, 0.0, 1.0)
			var at: Vector2 = _curve(from, to, t)
			var grow: float = lerpf(1.1, 0.3, t)
			if ghost > 0:
				glow(at, (44.0 * grow + 10.0) * k, Color(bright(one["tag"]), 0.22))
				continue
			var flip: float = cos(t * TAU * 1.5)
			var squeezed := Vector2(grow * (0.2 + 0.8 * absf(flip)), grow) * k
			var foot: Vector2 = at + Vector2(0, h * 0.5 * grow * k)
			if bool(one["plain"]):
				tile(foot, t * 0.5, squeezed, one["tag"], one["art"], int(one["cost"]), "", 1.0, 0.0, false, w, h)
			else:
				bare(foot, t * 0.5, squeezed, one["tag"], one["art"], int(one["cost"]), "", 1.0, 0.0, bool(one["dark"]), w, h)


func _draw_slams() -> void:
	for one: Dictionary in _slams:
		var t: float = now - float(one["t"])
		var at: Vector2 = one["at"]
		var fade: float = clampf((SLAM_SECONDS - t) / 0.25, 0.0, 1.0)
		if t < 0.3:
			glow(at, (70.0 + 460.0 * t) * k, Color(1.0, 0.9, 0.75, 0.9 * (1.0 - t / 0.3)))
		var rng := RandomNumberGenerator.new()
		rng.seed = int(float(one["t"]) * 1000.0)
		for i: int in 10:
			var a: float = rng.randf() * TAU
			var far: float = (60.0 + rng.randf() * 110.0) * (1.0 - exp(-t * 14.0))
			var dir := Vector2(cos(a), sin(a))
			var side := Vector2(-dir.y, dir.x)
			draw_colored_polygon(PackedVector2Array([at + (dir * 38.0 + side * 6.0) * k, at + dir * (48.0 + far) * k, at + (dir * 38.0 - side * 6.0) * k]), Color(0.1, 0.05, 0.04, 0.85 * fade))
		stand(Transform2D(0.0, Vector2(k, k), 0.0, at))
		verdict_stamp(Vector2.ZERO, 1, 92.0, 72, -0.14, 1.0 + 2.6 * exp(-t * 20.0), fade)
		stand()
