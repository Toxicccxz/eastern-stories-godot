class_name BattleVersusCard
extends Control

## 战斗观感 C (DECISIONS「战斗观感 C」): the fight's opening card. Two dark bands cut on the slant
## shoot in from the two sides — the player's from the left, the other side's from the right —
## each with its bust at its outer end; the names are written on them (the other side's with the
## forecast under it, a crowd as up to three busts and ×N); the bands strike each other in the
## middle: a white line through the screen, ink thrown, the fight's word stamped there as a
## vermilion seal; they hold, then draw back out while the seal flies up to where the title
## stands. Over the whole screen, takes no input (the opening's own skip clears it).
## Presentation only: it shows who fights whom and what the forecast said; nothing here is a rule.

## The bands strike each other (the seal's sound).
signal struck
## The bands begin to draw back (the panel may slide in now).
signal parting
signal finished

const BAND := Color(0.047, 0.04, 0.045, 0.93)
const VEIL := Color(0.0, 0.0, 0.0, 0.38)
const TEXT := Color("f5e6c8")
const SUB := Color("cdbb98")
const WHITE_LIGHT := Color("fff4dc")
## The shares of its time: the bands shoot in, the names are written, the bands strike, they hold,
## they draw back.
const IN: float = 0.15
const WRITE: float = 0.3
const STRIKE: float = 0.32
const SETTLE: float = 0.42
const OUT: float = 0.8
## How far the slant runs, as a share of the band's height.
const SLANT: float = 0.5
## How far apart the bands' ends wait before they strike, as a share of the band's height.
const GAP: float = 0.55
const SEAL_FROM: float = 1.9
const NAME_SIZE: int = 40
const SUB_SIZE: int = 18
const MOST_BUSTS: int = 3
const INK_DOTS: int = 18
## Where a sentence ends (the full-width stop, exclamation and question marks, and the plain ones).
const SENTENCE_ENDS: Array[int] = [0x3002, 0xFF01, 0xFF1F, 0x2E, 0x21, 0x3F]

var progress: float = 1.0
var _mine: Dictionary = {}
var _theirs: Array[Dictionary] = []
var _word: String = ""
var _seal: Color = Color("d43a1f")
var _title_at := Vector2.ZERO
var _middle: float = 0.3
var _tall: float = 0.2
var _seconds: float = 0.0
var _struck: bool = false
var _parted: bool = false
var _seed: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(false)


## `mine` against `theirs` (the one faced first, then the others), each {name, line, bust, colour};
## `word` the fight's word for the seal in `seal`; over `seconds`, the seal flying to `title_at`
## (this control's space) at its end. `data`: the bands' middle and height as shares of the
## screen's height. False (nothing shown) with no one to face or no time.
func present(mine: Dictionary, theirs: Array[Dictionary], word: String, seal: Color, seconds: float, title_at: Vector2, data: Dictionary = {}) -> bool:
	clear()
	if theirs.is_empty() or seconds <= 0.0:
		return false
	_mine = mine
	_theirs = theirs
	_word = word
	_seal = seal
	_title_at = title_at
	_middle = float(data.get("middle", 0.3))
	_tall = float(data.get("height", 0.2))
	_seconds = seconds
	_seed = hash(word + String(mine.get("name", "")))
	_struck = false
	_parted = false
	progress = 0.0
	set_process(true)
	queue_redraw()
	return true


## Nothing shown (no word said).
func clear() -> void:
	progress = 1.0
	_theirs = []
	set_process(false)
	queue_redraw()


func showing() -> bool:
	return progress < 1.0


## Moves the card on by `delta` seconds: `struck` as the bands meet, `parting` as they draw back,
## `finished` at its end.
func advance(delta: float) -> void:
	if not showing():
		return
	progress = minf(1.0, progress + delta / _seconds)
	if progress >= STRIKE and not _struck:
		_struck = true
		struck.emit()
	if progress >= OUT and not _parted:
		_parted = true
		parting.emit()
	queue_redraw()
	if progress >= 1.0:
		clear()
		finished.emit()


func _process(delta: float) -> void:
	advance(delta)


## How far the bands are in at `at` (0 out past the edges, 1 in): shot in, drawn back at the end.
static func slide(at: float) -> float:
	return 1.0 - pow(1.0 - clampf(at / IN, 0.0, 1.0), 3.0) - pow(clampf((at - OUT) / (1.0 - OUT), 0.0, 1.0), 2.0)


## How much of the names is written at `at` (0..1).
static func written(at: float) -> float:
	return clampf((at - IN) / (WRITE - IN), 0.0, 1.0)


## How far apart the bands' ends are at `at`, as a share of the waiting gap: 1 until they strike,
## 0 as they meet, a little back as they settle.
static func apart(at: float) -> float:
	if at < STRIKE - 0.03:
		return 1.0
	if at < STRIKE:
		return 1.0 - pow((at - (STRIKE - 0.03)) / 0.03, 2.0)
	return 0.06 * clampf((at - STRIKE) / (SETTLE - STRIKE), 0.0, 1.0)


## How much of the strike is left at `at` (1 as they meet, 0 once settled; 0 before).
static func strike(at: float) -> float:
	return 0.0 if at < STRIKE else 1.0 - clampf((at - STRIKE) / (SETTLE - STRIKE), 0.0, 1.0)


## The seal's size at `at` (struck in from large), and how far it has flown to the title (0..1).
static func seal_scale(at: float) -> float:
	var f: float = clampf((at - STRIKE) / (SETTLE - STRIKE), 0.0, 1.0)
	return lerpf(SEAL_FROM, 1.0, 1.0 - (1.0 - f) * (1.0 - f))


static func seal_flight(at: float) -> float:
	var f: float = clampf((at - OUT) / (1.0 - OUT), 0.0, 1.0)
	return f * f * (3.0 - 2.0 * f)


## The bands' box once they are in.
func band() -> Rect2:
	var tall: float = size.y * _tall
	return Rect2(Vector2(0, size.y * _middle - tall * 0.5), Vector2(size.x, tall))


## A bust's size: a whole multiple of its pixels, a little taller than the band (`share` of it).
func bust_size(bust: Texture2D, share: float = 1.0) -> Vector2:
	if bust == null:
		return Vector2.ZERO
	var screen_scale: float = get_viewport().get_final_transform().get_scale().x if is_inside_tree() else 1.0
	var native: Vector2 = bust.get_size()
	var wanted: float = size.y * _tall * 1.25 * share
	var times: int = maxi(1, roundi(wanted * screen_scale / maxf(native.y, 1.0)))
	var whole: Vector2 = native * float(times) / maxf(screen_scale, 0.001)
	return whole if whole.y <= wanted * 1.3 else native * wanted / maxf(native.y, 1.0)


func _draw() -> void:
	if not showing() or _theirs.is_empty():
		return
	var at: float = progress
	var box: Rect2 = band()
	var tall: float = box.size.y
	var slant: float = tall * SLANT
	var in_share: float = slide(at)
	var middle: float = size.x * 0.5
	var top: float = box.position.y
	var bottom: float = box.end.y
	var hit: float = strike(at)
	draw_rect(Rect2(Vector2.ZERO, size), Color(VEIL, VEIL.a * clampf(in_share, 0.0, 1.0)))
	# The two ends: waiting apart, meeting, settled; out past the edges until shot in.
	var gap: float = tall * GAP * apart(at)
	var away: float = (1.0 - in_share) * (middle + slant * 2.0)
	var left_end: float = middle - gap - away
	var right_end: float = middle + gap + away
	var mine_colour: Color = _mine.get("colour", Color("4f8f78"))
	var their_colour: Color = _theirs[0].get("colour", Color("b23a2e"))
	var line: float = maxf(3.0, tall * 0.035)
	# The player's band, its end leaning over the other's.
	draw_colored_polygon(PackedVector2Array([Vector2(-40.0 - away, top), Vector2(left_end + slant * 0.5, top), Vector2(left_end - slant * 0.5, bottom), Vector2(-40.0 - away, bottom)]), BAND)
	draw_colored_polygon(PackedVector2Array([Vector2(-40.0 - away, top), Vector2(left_end + slant * 0.5, top), Vector2(left_end + slant * 0.5 - line * SLANT, top + line), Vector2(-40.0 - away, top + line)]), mine_colour)
	draw_colored_polygon(PackedVector2Array([Vector2(-40.0 - away, bottom - line), Vector2(left_end - slant * 0.5 + line * SLANT, bottom - line), Vector2(left_end - slant * 0.5, bottom), Vector2(-40.0 - away, bottom)]), mine_colour)
	# The other side's.
	draw_colored_polygon(PackedVector2Array([Vector2(right_end + slant * 0.5, top), Vector2(size.x + 40.0 + away, top), Vector2(size.x + 40.0 + away, bottom), Vector2(right_end - slant * 0.5, bottom)]), BAND)
	draw_colored_polygon(PackedVector2Array([Vector2(right_end + slant * 0.5, top), Vector2(size.x + 40.0 + away, top), Vector2(size.x + 40.0 + away, top + line), Vector2(right_end + slant * 0.5 - line * SLANT, top + line)]), their_colour)
	draw_colored_polygon(PackedVector2Array([Vector2(right_end - slant * 0.5 + line * SLANT, bottom - line), Vector2(size.x + 40.0 + away, bottom - line), Vector2(size.x + 40.0 + away, bottom), Vector2(right_end - slant * 0.5, bottom)]), their_colour)
	# Light streaking along both, towards the middle.
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	for streak: int in 14:
		var y: float = top + line + (tall - line * 2.0) * rng.randf_range(0.06, 0.94)
		var long: float = size.x * rng.randf_range(0.06, 0.16)
		var along: float = fposmod(rng.randf() + at * rng.randf_range(3.0, 6.0), 1.0)
		var left: bool = streak % 2 == 0
		var room: float = (left_end - slant) if left else (size.x - right_end - slant)
		if room <= long:
			continue
		var from: float = (along * (room - long) - away) if left else (size.x - along * (room - long) + away - long)
		draw_rect(Rect2(Vector2(from, y), Vector2(long, rng.randf_range(1.0, 3.0))), Color(WHITE_LIGHT, rng.randf_range(0.08, 0.22)))
	# The busts at the outer ends, standing on the bands' feet.
	var mine_bust: Texture2D = _mine.get("bust")
	var mine_wide: float = 0.0
	if mine_bust != null:
		var each: Vector2 = bust_size(mine_bust)
		mine_wide = each.x
		draw_texture_rect(mine_bust, Rect2(Vector2(tall * 0.12 - away, bottom - line - each.y).round(), each), false)
	var their_wide: float = 0.0
	var shown: int = mini(_theirs.size(), MOST_BUSTS)
	for index: int in range(shown - 1, -1, -1):
		var bust: Texture2D = _theirs[index].get("bust")
		if bust == null:
			continue
		var each: Vector2 = bust_size(bust, 1.0 if index == 0 else 0.8)
		var inward: float = float(index) * each.x * 0.55
		their_wide = maxf(their_wide, each.x + inward)
		draw_texture_rect(bust, Rect2(Vector2(size.x - tall * 0.12 - inward - each.x + away, bottom - line - each.y).round(), each), false)
	_draw_names(at, box, away, mine_wide, their_wide, left_end - slant, right_end + slant)
	if at < STRIKE:
		return
	# The strike: a white line through the screen, a flash along the seam, ink thrown.
	if hit > 0.0:
		var reach: float = size.x * 0.5 * (0.35 + 0.65 * (1.0 - hit))
		draw_line(Vector2(middle - reach, box.get_center().y), Vector2(middle + reach, box.get_center().y), Color(WHITE_LIGHT, hit), 3.0)
		draw_line(Vector2(middle + slant * 0.5 + 8.0, top - 14.0), Vector2(middle - slant * 0.5 - 8.0, bottom + 14.0), Color(WHITE_LIGHT, hit), 5.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(WHITE_LIGHT, 0.16 * hit * hit))
		var out: float = 1.0 - hit * hit
		for n: int in INK_DOTS:
			var way: Vector2 = Vector2.from_angle(TAU * (float(n) + rng.randf_range(-0.3, 0.3)) / float(INK_DOTS))
			var far: float = rng.randf_range(0.5, 1.0) * tall * 1.6
			var side: float = rng.randf_range(4.0, 10.0) * (0.4 + 0.6 * hit)
			var dot: Vector2 = box.get_center() + Vector2(way.x * 1.5, way.y) * far * out
			var ink: Color = _seal if n % 3 > 0 else WHITE_LIGHT
			draw_line(box.get_center() + Vector2(way.x * 1.5, way.y) * far * out * 0.6, dot, Color(ink, 0.7 * hit), 2.0)
			draw_rect(Rect2(dot - Vector2(side, side) * 0.5, Vector2(side, side)), Color(ink, hit))
	_draw_seal(at, box)


## The names on the bands, written stroke by stroke from the busts inward; under the other side's
## the forecast, and ×N for a crowd.
func _draw_names(at: float, box: Rect2, away: float, mine_wide: float, their_wide: float, left_room: float, right_room: float) -> void:
	var share: float = written(at)
	if share <= 0.0:
		return
	var font: Font = GameTheme.pixel_font()
	var tall: float = box.size.y
	var pad: float = tall * 0.3
	var mine_name: String = String(_mine.get("name", ""))
	var mine_line: String = String(_mine.get("line", ""))
	var from: float = tall * 0.12 + mine_wide + pad - away
	var room: float = left_room - from
	var px: int = _name_size(font, mine_name, room)
	var base: float = box.get_center().y + float(px) * 0.34 - (float(SUB_SIZE) * 0.6 if not mine_line.is_empty() else 0.0)
	if room > 40.0:
		_write(font, Vector2(from, base), mine_name, px, room, share, false)
		if not mine_line.is_empty():
			_write(font, Vector2(from, base + float(SUB_SIZE) + 8.0), whole_sentences(font, mine_line, SUB_SIZE, room), SUB_SIZE, room, share, false, SUB)
	var their_name: String = String(_theirs[0].get("name", ""))
	if _theirs.size() > 1:
		their_name += " ×%d" % _theirs.size()
	var their_line: String = String(_theirs[0].get("line", ""))
	var to: float = size.x - tall * 0.12 - their_wide - pad + away
	room = to - right_room
	px = _name_size(font, their_name, room)
	base = box.get_center().y + float(px) * 0.34 - (float(SUB_SIZE) * 0.6 if not their_line.is_empty() else 0.0)
	if room > 40.0:
		_write(font, Vector2(to, base), their_name, px, room, share, true)
		if not their_line.is_empty():
			_write(font, Vector2(to, base + float(SUB_SIZE) + 8.0), whole_sentences(font, their_line, SUB_SIZE, room), SUB_SIZE, room, share, true, SUB)


static func _name_size(font: Font, text: String, room: float) -> int:
	var px: int = GameTheme.text_size(NAME_SIZE)
	return px if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= room else GameTheme.BODY_SIZE


## As much of `line` as fits `room` in whole sentences (never cut in the middle of one, when its
## first sentence fits); the line as it is when it fits or has no sentence end to cut at.
static func whole_sentences(font: Font, line: String, px: int, room: float) -> String:
	if font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= room:
		return line
	var kept: String = ""
	for index: int in line.length():
		if SENTENCE_ENDS.has(line.unicode_at(index)):
			var upto: String = line.substr(0, index + 1)
			if font.get_string_size(upto, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
				break
			kept = upto
	return kept if not kept.is_empty() else line


## `text` written up to `share` of its characters at `at` (its right end there when `from_right`),
## cut to `room`.
func _write(font: Font, at: Vector2, text: String, px: int, room: float, share: float, from_right: bool, colour: Color = TEXT) -> void:
	var whole: String = text
	while whole.length() > 1 and font.get_string_size(whole, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		whole = whole.substr(0, whole.length() - 1)
	var wide: float = font.get_string_size(whole, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var part: String = whole.substr(0, ceili(float(whole.length()) * share))
	var start := Vector2(at.x - wide if from_right else at.x, at.y)
	draw_string(font, start + Vector2(2, 2), part, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(0, 0, 0, 0.6))
	draw_string(font, start, part, HORIZONTAL_ALIGNMENT_LEFT, -1, px, colour)


## The fight's word as a vermilion seal where the bands met: struck in from large, then flying up
## to where the title stands, smaller and fainter as it goes.
func _draw_seal(at: float, box: Rect2) -> void:
	var font: Font = GameTheme.brush_font()
	var flown: float = seal_flight(at)
	var centre: Vector2 = box.get_center().lerp(_title_at, flown)
	var grown: float = seal_scale(at) * lerpf(1.0, 0.55, flown)
	var alpha: float = 1.0 - flown * flown
	var px: int = GameTheme.brush_size(34)
	# Two characters stand one over the other in a square seal; a longer word lies on a plate.
	var stacked: bool = _word.length() <= 2 and font.get_string_size(_word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= float(px) * 2.4
	var plate: Vector2
	if stacked:
		var side: float = float(px) * float(maxi(_word.length(), 1)) + 16.0
		plate = Vector2(float(px) + 22.0, side) if _word.length() > 1 else Vector2(side, side)
	else:
		plate = Vector2(font.get_string_size(_word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 28.0, float(px) + 20.0)
	draw_set_transform(centre, deg_to_rad(-6.0) * (1.0 - flown), Vector2(grown, grown))
	var seal := Rect2(-plate * 0.5, plate)
	draw_rect(seal.grow(4.0), Color(0, 0, 0, 0.35 * alpha))
	draw_rect(seal, Color(_seal, alpha))
	draw_rect(seal.grow(-3.0), Color(TEXT, 0.6 * alpha), false, 2.0)
	if stacked:
		for index: int in _word.length():
			var glyph: String = _word[index]
			var wide: float = font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			var y: float = seal.position.y + 8.0 + float(px) * (float(index) + 0.84)
			draw_string(font, Vector2(-wide * 0.5, y), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(TEXT, alpha))
	else:
		var wide: float = font.get_string_size(_word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(font, Vector2(-wide * 0.5, float(px) * 0.34), _word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(TEXT, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
