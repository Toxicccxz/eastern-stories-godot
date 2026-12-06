class_name BattleCutIn
extends Control

## 战斗观感 B (DECISIONS「战斗观感 B」): a special's opening cuts its owner in — a dark band shot in
## from their side of the screen with their bust at its head, its far end cut on the slant, two
## slivers of their school's colour flying before it and light streaking along it; the special's
## name is written in the band (the controller puts the banner there). Only for a special's full
## moment and only for one who has a bust: a 重 never has it.
## Presentation only: it shows who opens the special; nothing here is a rule.

const BAND: Color = Color(0.047, 0.04, 0.045, 0.9)
const STREAK: Color = Color(0.965, 0.925, 0.84)
## The share of its time it takes to come in, and to go.
const IN_SHARE: float = 0.2
const OUT_SHARE: float = 0.18
## How far the slant runs, as a share of the band's height.
const SLANT: float = 0.55

var progress: float = 1.0
var _bust: Texture2D
var _from_left: bool = true
var _colour: Color = Color("ffd98a")
var _middle: float = 0.2
var _tall: float = 0.24
var _reach: float = 0.62
var _tween: Tween
var _seed: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## `bust` cut in from the left (`from_left`) or the right over `seconds`, its slivers in `colour`;
## `data`: the band's middle and height as shares of the screen's height, its reach as a share of
## the width. False (nothing shown) with no bust or no time.
func present(bust: Texture2D, from_left: bool, colour: Color, seconds: float, data: Dictionary, place_seed: int = 0) -> bool:
	clear()
	if bust == null or seconds <= 0.0:
		return false
	_bust = bust
	_from_left = from_left
	_colour = colour
	_middle = float(data.get("middle", 0.2))
	_tall = float(data.get("height", 0.24))
	_reach = float(data.get("reach", 0.62))
	_seed = place_seed
	progress = 0.0
	_tween = create_tween()
	_tween.tween_property(self, "progress", 1.0, seconds)
	_tween.tween_callback(clear)
	set_process(true)
	queue_redraw()
	return true


## Nothing shown.
func clear() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	_bust = null
	progress = 1.0
	set_process(false)
	queue_redraw()


## Whether someone is cut in now (tests).
func showing() -> bool:
	return _bust != null and progress < 1.0


## The band (this control's space) once it is in: from the owner's edge inward.
func band() -> Rect2:
	var tall: float = size.y * _tall
	var wide: float = size.x * _reach
	return Rect2(Vector2(0.0 if _from_left else size.x - wide, size.y * _middle - tall * 0.5), Vector2(wide, tall))


## The bust's size: a whole multiple of its pixels, a little taller than the band (its head
## stands out over it).
func bust_size() -> Vector2:
	if _bust == null:
		return Vector2.ZERO
	var screen_scale: float = get_viewport().get_final_transform().get_scale().x if is_inside_tree() else 1.0
	var native: Vector2 = _bust.get_size()
	var wanted: float = size.y * _tall * 1.25
	var times: int = maxi(1, roundi(wanted * screen_scale / maxf(native.y, 1.0)))
	var whole: Vector2 = native * float(times) / maxf(screen_scale, 0.001)
	# (A screen so small that one whole multiple is far over the band: the wanted size as it is.)
	return whole if whole.y <= wanted * 1.3 else native * wanted / maxf(native.y, 1.0)


## Where the special's name is written: the middle of the band's room between the bust and the
## slant.
func name_place() -> Vector2:
	var box: Rect2 = band()
	var bust: float = bust_size().x + box.size.y * 0.25
	var room: float = box.size.x - bust - box.size.y * SLANT
	var along: float = bust + room * 0.5
	return Vector2(box.position.x + along if _from_left else box.end.x - along, box.get_center().y)


## How far it is in (0..1) at `progress`.
func slide() -> float:
	return 1.0 - pow(1.0 - clampf(progress / IN_SHARE, 0.0, 1.0), 3.0) - pow(clampf((progress - (1.0 - OUT_SHARE)) / OUT_SHARE, 0.0, 1.0), 2.0)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _bust == null or progress >= 1.0:
		return
	var box: Rect2 = band()
	var tall: float = box.size.y
	var slant: float = tall * SLANT
	var side: float = 1.0 if _from_left else -1.0
	# Out past its own edge until it is shot in.
	var shift: float = (slide() - 1.0) * (box.size.x + slant * 2.0) * side
	var edge: float = (box.position.x if _from_left else box.end.x) + shift
	var far: float = edge + box.size.x * side
	var top: float = box.position.y
	var bottom: float = box.end.y
	# The band, its far end cut on the slant (longer along the top).
	draw_colored_polygon(_ordered(PackedVector2Array([Vector2(edge - 40.0 * side, top), Vector2(far, top), Vector2(far - slant * side, bottom), Vector2(edge - 40.0 * side, bottom)])), BAND)
	# Two slivers of the school's colour before it, the nearer the broader.
	for sliver: int in 2:
		var from: float = far + (tall * 0.12 + float(sliver) * tall * 0.3) * side
		var broad: float = tall * (0.16 if sliver == 0 else 0.07)
		draw_colored_polygon(_ordered(PackedVector2Array([Vector2(from, top), Vector2(from + broad * side, top), Vector2(from + (broad - slant) * side, bottom), Vector2(from - slant * side, bottom)])), Color(_colour, 0.9 if sliver == 0 else 0.7))
	# A line of the colour along its top and its foot.
	var line: float = maxf(3.0, tall * 0.035)
	draw_rect(Rect2(Vector2(minf(edge - 40.0 * side, far), top), Vector2(absf(far - edge) + 40.0, line)), _colour)
	draw_rect(Rect2(Vector2(minf(edge - 40.0 * side, far - slant * side), bottom - line), Vector2(absf(far - edge) + 40.0 - slant, line)), _colour)
	# Light streaking along it, away from the edge it came from.
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	for streak: int in 9:
		var y: float = top + line + (tall - line * 2.0) * rng.randf_range(0.06, 0.94)
		var long: float = box.size.x * rng.randf_range(0.12, 0.32)
		var at: float = fposmod(rng.randf() + progress * rng.randf_range(2.5, 5.0), 1.0) * (box.size.x - slant)
		var from: float = edge + at * side
		var to: float = from + minf(long, box.size.x - slant - at) * side
		draw_rect(Rect2(Vector2(minf(from, to), y), Vector2(absf(to - from), rng.randf_range(1.0, 3.0))), Color(STREAK, rng.randf_range(0.1, 0.3)))
	# The bust at its head, standing on the band's foot.
	var bust: Vector2 = bust_size()
	var bust_at := Vector2(edge + tall * 0.12 * side - (0.0 if _from_left else bust.x), bottom - line - bust.y)
	draw_texture_rect(_bust, Rect2(bust_at.round(), bust), false)


## The corners of a four-cornered shape in one turning order whichever side it is drawn from.
func _ordered(corners: PackedVector2Array) -> PackedVector2Array:
	if not _from_left:
		corners.reverse()
	return corners
