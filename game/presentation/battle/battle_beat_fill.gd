class_name BattleBeatFill
extends Control

## 飞牌盖印 (DECISIONS「战斗观感 C」, in place of 「节拍填格」's bar of light): a move pressed
## sends its own plaque into the strip — the plaque (its wood, its corner seal, the move's name)
## lifts off the pressed button, is thrown up over the panel in a high arc (owner, 2026-12-04:
## the high throw), a brush stroke of the tag's colour and its ghosts behind it, turning over on
## its way — its wood face, then its seal face in the tag's colour — and comes down stamped onto
## its slot (a
## 重's two slots as one long slot): the slot strikes in from large, a white line through it,
## ink thrown outward, a ring of light, the move's name on it for a moment before the tag's one
## character. Drawn over the whole panel (the rows dim while the round plays; this does not),
## takes no input and holds nothing up: the fight resolves the beat meanwhile. Only what the
## panel hands it is shown.

signal finished
## The plaque strikes its slot (the stamp's sound).
signal landed

## The shares of the effect: the plaque lifts off its button, flies, is stamped in (the name on
## the slot), and the rest fades (the tag's character).
const LIFT: float = 0.1
const TRAVEL: float = 0.66
const FLASH: float = 0.88
const AFTERIMAGES: int = 4
const LIFT_PX: float = 7.0
const LIFT_GROW: float = 1.12
const ARC_PX: float = 170.0
const TILT: float = 0.2
## How many half turns the plaque makes in flight (odd: it lands on its seal face).
const FLIPS: int = 3
const STAMP_FROM: float = 1.7
const STAMP_SHARE: float = 0.07
const INK_DOTS: int = 14
const WOOD := Color("b07a44")
const WOOD_SIDE := Color("6a4324")
const TEXT := Color("f5e6c8")
const FREE_LINE := Color(0.95, 0.85, 0.65, 0.35)

## The effects playing: from (Rect2), to (Rect2), colour, glyph, title, t (0..1), seconds,
## landed, seed.
var _plays: Array[Dictionary] = []
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = GameTheme.pixel_font()
	set_process(false)


## The plaque leaves `from` (the pressed button) and is stamped onto `to` (its slot or slots),
## both in this control's space, in `colour` with `glyph`, the move's name `title` on it, over
## `seconds`. False (and nothing shown) for no time.
func play(from: Rect2, to: Rect2, colour: Color, glyph: String, seconds: float, title: String = "") -> bool:
	if seconds <= 0.0 or to.size == Vector2.ZERO:
		return false
	_plays.append({"from": from, "to": to, "colour": colour, "glyph": glyph, "title": title, "t": 0.0, "seconds": seconds, "landed": false, "seed": hash(title) + _plays.size()})
	set_process(true)
	queue_redraw()
	return true


func playing() -> bool:
	return not _plays.is_empty()


## How far the newest effect has gone (0..1; 1 when none plays) (tests).
func progress() -> float:
	return 1.0 if _plays.is_empty() else float(_plays.back()["t"])


## Everything stopped (the fight is over).
func clear() -> void:
	_plays.clear()
	set_process(false)
	queue_redraw()


## Moves the effects on by `delta` seconds; one striking its slot says `landed`, one done
## `finished`.
func advance(delta: float) -> void:
	for entry: Dictionary in _plays.duplicate():
		entry["t"] = minf(1.0, float(entry["t"]) + delta / float(entry["seconds"]))
		if float(entry["t"]) >= TRAVEL and not bool(entry["landed"]):
			entry["landed"] = true
			landed.emit()
		if float(entry["t"]) >= 1.0:
			_plays.erase(entry)
			finished.emit()
	set_process(not _plays.is_empty())
	queue_redraw()


func _process(delta: float) -> void:
	advance(delta)


## How far along its way the plaque is at `t`: 0 while it lifts, gathering speed to 1 as it
## strikes (it is thrown down onto the slot, not set there).
static func flight(t: float) -> float:
	var f: float = clampf((t - LIFT) / (TRAVEL - LIFT), 0.0, 1.0)
	return f * f * (0.4 + 0.6 * f)


## Where the flying plaque is at `t`: on its button, lifted and a little larger by LIFT, then
## along an arc that rises over the slot, the slot's own box as it strikes.
static func plaque_at(from: Rect2, to: Rect2, t: float) -> Rect2:
	var lift: float = clampf(t / LIFT, 0.0, 1.0)
	var lifted := Rect2(from.position - Vector2(0, LIFT_PX * lift), from.size).grow_individual(
		from.size.x * (LIFT_GROW - 1.0) * 0.5 * lift, from.size.y * (LIFT_GROW - 1.0) * 0.5 * lift,
		from.size.x * (LIFT_GROW - 1.0) * 0.5 * lift, from.size.y * (LIFT_GROW - 1.0) * 0.5 * lift)
	if t <= LIFT:
		return lifted
	var f: float = flight(t)
	var start: Vector2 = lifted.get_center()
	var end: Vector2 = to.get_center()
	# Over the slot, then down onto it.
	var over := Vector2(lerpf(end.x, start.x, 0.3), minf(start.y, end.y) - ARC_PX)
	var centre: Vector2 = start.lerp(over, f).lerp(over.lerp(end, f), f)
	var box: Vector2 = lifted.size.lerp(to.size, f)
	return Rect2(centre - box * 0.5, box)


## How wide the plaque shows as it turns over in flight (1 flat, near 0 edge-on half way): its
## wood face up to then, its seal face — the tag's colour — after.
static func turn_at(t: float) -> float:
	return maxf(0.08, absf(cos(flight(t) * PI * float(FLIPS))))


## Whether the plaque shows its seal face at `t` (it has turned over).
static func turned_over(t: float) -> bool:
	return int(flight(t) * float(FLIPS) + 0.5) % 2 == 1


## How the plaque leans as it flies (radians; upright on the button and on the slot).
static func tilt_at(from: Rect2, to: Rect2, t: float) -> float:
	var side: float = -1.0 if to.get_center().x < from.get_center().x else 1.0
	return side * TILT * sin(flight(t) * PI)


## The stamped slot's size at `t` (STAMP_FROM as it strikes, 1 a moment later, eased out).
static func stamp_scale(t: float) -> float:
	var f: float = clampf((t - TRAVEL) / STAMP_SHARE, 0.0, 1.0)
	return lerpf(STAMP_FROM, 1.0, 1.0 - (1.0 - f) * (1.0 - f))


## How much of the strike is left at `t` (1 as it strikes, 0 by FLASH).
static func strike(t: float) -> float:
	return 1.0 - clampf((t - TRAVEL) / (FLASH - TRAVEL), 0.0, 1.0)


func _draw() -> void:
	for entry: Dictionary in _plays:
		if float(entry["t"]) < TRAVEL:
			_draw_flight(entry)
		else:
			_draw_stamp(entry)


## The slot as it was (free): the strip already holds the move underneath.
func _draw_free(to: Rect2) -> void:
	draw_rect(Rect2(to.position + Vector2(0, 2), to.size), WOOD_SIDE)
	draw_rect(to, WOOD)
	draw_rect(Rect2(to.position + Vector2(3, 3), to.size - Vector2(6, 6)), FREE_LINE, false, 1.0)


func _draw_flight(entry: Dictionary) -> void:
	var t: float = float(entry["t"])
	var from: Rect2 = entry["from"]
	var to: Rect2 = entry["to"]
	var colour: Color = entry["colour"]
	_draw_free(to)
	# The slot calls for it: a rim that closes in as the plaque nears.
	var near: float = flight(t)
	draw_rect(to.grow(8.0 * (1.0 - near)), Color(colour.lightened(0.4), 0.25 + 0.5 * near), false, 2.0)
	# The brush stroke it leaves from the button: thick behind the plaque, thinning to nothing.
	if t > LIFT:
		var steps: int = 14
		var last: Vector2 = plaque_at(from, to, t).get_center()
		for n: int in range(1, steps + 1):
			var back: float = maxf(LIFT, t - (t - LIFT) * 0.75 * float(n) / float(steps))
			var at: Vector2 = plaque_at(from, to, back).get_center()
			var thin: float = 1.0 - float(n) / float(steps + 1)
			draw_line(last, at, Color(colour.darkened(0.1), 0.85 * thin), maxf(2.0, to.size.y * 0.7 * thin))
			draw_line(last, at, Color(BattleMovePlaque.WHITE_LIGHT, 0.55 * thin), maxf(1.0, 3.0 * thin))
			last = at
		# Ink shaken off the stroke.
		var rng := RandomNumberGenerator.new()
		rng.seed = int(entry["seed"])
		for n: int in 12:
			var born: float = rng.randf_range(LIFT, TRAVEL)
			var drift := Vector2(rng.randf_range(-18.0, 18.0), rng.randf_range(6.0, 30.0))
			var side: float = rng.randf_range(3.0, 6.0)
			if t <= born:
				continue
			var age: float = clampf((t - born) / 0.22, 0.0, 1.0)
			var dot: Vector2 = plaque_at(from, to, born).get_center() + drift * age
			draw_rect(Rect2(dot - Vector2(side, side) * 0.5, Vector2(side, side)), Color(colour.lightened(0.25), 0.8 * (1.0 - age)))
	for n: int in range(AFTERIMAGES, 0, -1):
		var behind: float = maxf(0.0, t - 0.035 * n)
		_draw_plaque(plaque_at(from, to, behind), tilt_at(from, to, behind), turn_at(behind), colour, 0.16 * (AFTERIMAGES + 1 - n), turned_over(behind), sin(flight(behind) * PI), "", "")
	_draw_plaque(plaque_at(from, to, t), tilt_at(from, to, t), turn_at(t), colour, 1.0, turned_over(t), sin(near * PI), entry["glyph"], entry["title"])
	# Lifted: a breath of light round it as it leaves the button.
	if t < LIFT * 2.0:
		var breath: float = 1.0 - t / (LIFT * 2.0)
		draw_rect(plaque_at(from, to, t).grow(3.0 + 10.0 * (1.0 - breath)), Color(BattleMovePlaque.WHITE_LIGHT, 0.7 * breath), false, 2.0)


## The plaque in flight, `turn` wide (it turns over on its way): its wood face — the button's
## dark wood, its edge lit, its corner seal — until it has turned `over`, then its seal face, the
## tag's colour; the move's name on both. `high` (0..1) is how far it stands off the panel.
func _draw_plaque(box: Rect2, tilt: float, turn: float, colour: Color, alpha: float, over: bool, high: float, glyph: String, title: String) -> void:
	var local := Rect2(-box.size * 0.5, box.size)
	var cut: float = minf(BattleMovePlaque.CUT, local.size.y * 0.2)
	var shape: PackedVector2Array = BattleMovePlaque.cut_box(local, cut, cut)
	var body: Color = colour if over else BattleMovePlaque.WOOD
	if alpha >= 1.0:
		# Its shadow on the panel, further off the higher it is.
		var drop: float = 4.0 + 8.0 * high
		draw_set_transform(box.get_center() + Vector2(drop * 0.5, drop), tilt, Vector2(turn, 1.0))
		draw_colored_polygon(shape, Color(0, 0, 0, 0.35))
	draw_set_transform(box.get_center(), tilt, Vector2(turn, 1.0))
	draw_colored_polygon(shape, Color(body, alpha))
	if alpha < 1.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var edge: PackedVector2Array = shape.duplicate()
	edge.append(shape[0])
	draw_polyline(edge, BattleMovePlaque.EDGE_LIT if not over else colour.lightened(0.45), 2.0)
	draw_line(local.position + Vector2(cut, 2.5), Vector2(local.end.x - cut, local.position.y + 2.5), Color(BattleMovePlaque.WHITE_LIGHT, 0.5), 1.0)
	if _font != null and turn > 0.3:
		if not over:
			var side: float = minf(BattleMovePlaque.SEAL_LIT, local.size.y * 0.42)
			var seal := Rect2(local.position + Vector2(4, 4), Vector2(side, side))
			draw_rect(seal, colour)
			draw_rect(seal, colour.lightened(0.3), false, 1.0)
			if not glyph.is_empty() and side >= 14.0:
				var wide: float = _font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
				draw_string(_font, seal.get_center() + Vector2(-wide * 0.5, 4.5), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, TEXT)
		_draw_title(local, title, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The move's name in the middle of `box`, at the body size when it fits, small when it must;
## false (nothing drawn) when even that is too wide.
func _draw_title(box: Rect2, title: String, alpha: float) -> bool:
	if title.is_empty() or _font == null:
		return false
	for px: int in [GameTheme.BODY_SIZE, 12]:
		var wide: float = _font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		if wide <= box.size.x - 8.0 and float(px) <= box.size.y - 4.0:
			var at: Vector2 = box.get_center() + Vector2(-wide * 0.5, float(px) * 0.36)
			draw_string(_font, at + Vector2(1, 1), title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(0, 0, 0, 0.55 * alpha))
			draw_string(_font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(TEXT, alpha))
			return true
	return false


## The plaque struck onto its slot: in from large, a white line through it, ink thrown outward,
## a ring of light; the move's name on it, then the tag's one character.
func _draw_stamp(entry: Dictionary) -> void:
	var t: float = float(entry["t"])
	var to: Rect2 = entry["to"]
	var colour: Color = entry["colour"]
	var left: float = strike(t)
	var grown: float = stamp_scale(t)
	var centre: Vector2 = to.get_center()
	# The groove gives under the blow.
	var sunk := Vector2(0, 3.0 * left * left)
	_draw_free(to)
	# Ink thrown outward from under it.
	var rng := RandomNumberGenerator.new()
	rng.seed = int(entry["seed"])
	var out: float = 1.0 - left * left
	for n: int in INK_DOTS:
		var way: Vector2 = Vector2.from_angle(TAU * (float(n) + rng.randf_range(-0.3, 0.3)) / float(INK_DOTS))
		var far: float = rng.randf_range(0.55, 1.0)
		var side: float = rng.randf_range(4.0, 8.0) * (0.4 + 0.6 * left)
		var near: Vector2 = centre + Vector2(way.x * to.size.x * 0.5, way.y * to.size.y * 0.5)
		var dot: Vector2 = near + Vector2(way.x * 44.0 * far * out, way.y * 30.0 * far * out)
		var ink: Color = colour.lightened(0.15) if n % 3 > 0 else BattleMovePlaque.WHITE_LIGHT
		# A streak from under the slot to the drop at its end.
		draw_line(near.lerp(dot, 0.45), dot, Color(ink, 0.7 * left), 2.0)
		draw_rect(Rect2(dot - Vector2(side, side) * 0.5, Vector2(side, side)), Color(ink, left))
	# The ring of light it throws.
	if left > 0.0:
		var ring: Rect2 = to.grow(4.0 + 22.0 * out)
		var cut: float = 6.0 + 6.0 * out
		var line: PackedVector2Array = BattleMovePlaque.cut_box(ring, cut, cut)
		line.append(line[0])
		draw_polyline(line, Color(colour.lightened(0.45), 0.8 * left), 2.0)
	# The slot itself, struck in.
	draw_set_transform(centre + sunk, 0.0, Vector2(grown, grown))
	var local := Rect2(-to.size * 0.5, to.size)
	draw_rect(Rect2(local.position + Vector2(0, 2), local.size), WOOD_SIDE)
	draw_rect(local, colour.lerp(BattleMovePlaque.WHITE_LIGHT, 0.75 * left * left))
	draw_rect(local.grow(-2.0), Color(TEXT, 0.35 + 0.4 * left), false, 1.0)
	# The move's name while the strike lasts, then the tag's character.
	var name_alpha: float = clampf(left * 2.2, 0.0, 1.0)
	var named: bool = name_alpha > 0.0 and _draw_title(local, entry["title"], name_alpha)
	var glyph: String = entry["glyph"]
	if not glyph.is_empty() and _font != null:
		var glyph_alpha: float = 1.0 - name_alpha if named else 1.0
		var px: int = GameTheme.BODY_SIZE if to.size.y >= 36.0 else 12
		var wide: float = _font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(_font, Vector2(-wide * 0.5, float(px) * 0.35), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(TEXT, glyph_alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# The white line through it (黑场一线, small): long as it strikes, drawn back in at once.
	if left > 0.35:
		var reach: float = to.size.x * 0.5 + 170.0 * (left - 0.35) / 0.65
		var glow: float = (left - 0.35) / 0.65
		draw_line(centre - Vector2(reach, 0), centre + Vector2(reach, 0), Color(BattleMovePlaque.WHITE_LIGHT, 0.95 * glow), 3.0)
		draw_line(centre - Vector2(reach * 0.7, 5), centre + Vector2(reach * 0.7, -5), Color(BattleMovePlaque.WHITE_LIGHT, 0.4 * glow), 1.0)
	# Its edge settling.
	if t > FLASH:
		var fade: float = 1.0 - (t - FLASH) / (1.0 - FLASH)
		draw_rect(to.grow(1.0 + 3.0 * (1.0 - fade)), Color(colour.lightened(0.4), 0.9 * fade), false, 2.0)
