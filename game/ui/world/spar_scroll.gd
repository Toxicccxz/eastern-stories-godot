extends Control
## 山水切磋帖. Widen a clipping window over the finished sheet, keeping all text
## on the original pixel grid. Only the rollers redraw during the opening.

const Ink := preload("res://ui/common/new_game_ink.gd")
const Art := preload("res://ui/common/settings_book_art.gd")
const Book := preload("res://ui/world/quest_book_art.gd")
const PEN := Color("39271b")
const RED := Color("a23620")
const BROWN := Color("6b4428")
const EDGE := Color("aa7945")
const WIDTH := 564.0

var page := Control.new()
var _window := Control.new()
var _rods := Control.new()
var _seal := Control.new()
var _opening: Tween
var _roll := 1.0
var _word: String
var _tint: Color


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_window.clip_contents = true
	add_child(_window)
	_window.add_child(page)
	page.draw.connect(_paper)
	page.add_child(_seal)
	_seal.mouse_filter = MOUSE_FILTER_IGNORE
	_seal.size = Vector2(54, 54)
	_seal.pivot_offset = _seal.size * 0.5
	_seal.draw.connect(_mark)
	add_child(_rods)
	_rods.mouse_filter = MOUSE_FILTER_IGNORE
	_rods.draw.connect(_rollers)
	resized.connect(_fit)


func _fit() -> void:
	page.size = size
	_seal.position = Vector2(roundf(size.x * 0.5) + 34, 12)
	page.queue_redraw()
	_reveal(_roll)


func _reveal(amount: float) -> void:
	_roll = amount
	var inset := roundf(size.x * 0.5 * (1 - amount))
	_window.position.x = inset
	_window.size = Vector2(maxf(0, size.x - inset * 2), size.y)
	_window.clip_contents = amount < 1
	page.position.x = -inset
	_rods.queue_redraw()


## Only the brush titles use a separate seal. Keep a complete translated
## title elsewhere, including languages in which the result is several words.
func heading(title: Label, outcome: int) -> void:
	var parts := title.text.split(" · ")
	_seal.visible = MessageGrammar.shows_chinese() and parts.size() == 2 and size.x >= 270
	var mid := roundf(size.x * 0.5)
	if _seal.visible:
		title.autowrap_mode = TextServer.AUTOWRAP_OFF
		_word = parts[1]
		match outcome:
			CombatSparSummary.Outcome.WON: _tint = RED
			CombatSparSummary.Outcome.LOST: _tint = Color("4b3a30")
			_: _tint = Color("86602e")
		_seal.queue_redraw()
		title.visible_characters = parts[0].length()
		Art.lettering(title, Rect2(mid - (101 if _word.length() > 1 else 91), 4, 118, 71), 58, PEN, true)
	else:
		title.visible_characters = -1
		var wide := size.x - 42
		var px := 36 if GameTheme.pixel_font().get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x <= wide else 18
		Art.lettering(title, Rect2(21, 8, wide, 64), px, RED if outcome == CombatSparSummary.Outcome.WON else PEN)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.queue_redraw()


func unroll(dim: ColorRect, title: Label, report: Control, button: Button) -> void:
	stop()
	_reveal(0)
	_opening = create_tween().set_parallel()
	_opening.tween_property(dim, "color", Color("1a110bb0"), 0.32).from(Color("1a110b00"))
	_opening.tween_method(_reveal, 0.0, 1.0, 0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for part: Control in [title, report, button, _seal]:
		part.modulate.a = 0
		var delay := 0.38 if part == button else 0.30 if part == _seal else 0.15
		_opening.tween_property(part, "modulate:a", 1.0, 0.10 if part == _seal else 0.24).set_delay(delay)
	_opening.tween_property(_seal, "scale", Vector2.ONE, 0.19).from(Vector2.ONE * 1.65).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.30)
	_opening.tween_callback(BattleSounds.cue.bind(BattleSounds.SEAL, 0.94, -12.0)).set_delay(0.39)
	BattleSounds.cue(BattleSounds.BRUSH, 1.07, -14.0)


func stop() -> void:
	if _opening:
		_opening.kill()


func _paper() -> void:
	var w := size.x
	var h := size.y
	if w < 100 or h < 100:
		return
	var rect := Rect2(Vector2.ZERO, size)
	for n: int in [3, 7, 12]:
		page.draw_rect(Rect2(0, 5, w, h).grow(n), Color("100b0650"))
	Ink.grad(page, rect, Color("f1d9ab"), Color("fff4d7"), true)
	Ink.grad(page, Rect2(0, 0, 30, h), Color("80462145"), Color("96562e00"))
	Ink.grad(page, Rect2(w - 26, 0, 26, h), Color("96562e00"), Color("80462133"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 324
	for i: int in int(w * h / 90):
		page.draw_rect(Rect2(rng.randi_range(0, int(w) - 4), rng.randi_range(1, int(h) - 1), rng.randi_range(1, 4), 1), Color("80501d15") if i % 3 else Color("ffffff4a"))
	page.draw_rect(rect, Color("583524"), false, 2)
	_landscape(w, h)
	if _seal.visible:
		var span := minf(124, w * 0.5 - 128)
		for side: int in [-1, 1]:
			var x := w * 0.5 + 102 * side
			Ink.diamond(page, Vector2(x, 42), 4, RED)
			Ink.diamond(page, Vector2(x, 42), 2, Book.PALE)
			Ink.grad(page, Rect2(x + 7 if side > 0 else x - span - 7, 42, span, 1), EDGE if side > 0 else Color(EDGE, 0), Color(EDGE, 0) if side > 0 else EDGE)
	var rim := rect.grow(-7)
	page.draw_rect(rim, EDGE, false, 1)
	for x: float in [rim.position.x + 5, rim.end.x - 5]:
		for y: float in [rim.position.y + 5, rim.end.y - 5]:
			page.draw_rect(Rect2(x - 5, y - 5, 10, 10), EDGE, false, 1)
			Ink.diamond(page, Vector2(x, y), 2.2, EDGE)


func _landscape(w: float, h: float) -> void:
	# Lower the skyline under wrapped lines on narrow or translated sheets.
	var rise := 1.0 if w >= WIDTH and h >= 280 and _seal.visible else 0.46
	var sun := Vector2(w - 73, h - (114 if rise == 1.0 else 69))
	if w >= 440 and h >= 260:
		for y: int in range(-19, 20, 2):
			var span := roundf(sqrt(401 - y * y))
			page.draw_rect(Rect2(sun.x - span, sun.y + y, span * 2, 2), Color("cd5b37"))
		for j: int in 4:
			page.draw_rect(Rect2(sun.x - 43 + j * 9, sun.y + j * 5 - 3, 53 + j * 3, 2), Color("fff2d49e"))
	if rise == 1.0:
		for j: int in 3:
			for side: int in [-1, 1]:
				for z: int in 4:
					page.draw_rect(Rect2(32 + j * 16 + side * z * 1.5, h - 152 + j * 12 - (j % 2) * 21 - z, 2, 1.5), Color("5a533b"))
	var noise := FastNoiseLite.new()
	noise.frequency = 0.014
	var shades: Array[Color] = [Color("dfca9c"), Color("c5a678"), Color("9a754f"), Color("80583a"), Color("5a3a24")]
	for j: int in shades.size():
		noise.seed = 112 + j * 5
		for x: int in range(8, int(w) - 9, 2):
			var strength := smoothstep(105, 270, absf(x - w * 0.5))
			var high := (36 + strength * 98) * (1 - j * 0.167) * (1 + noise.get_noise_1d(x) * 0.48 + sin(x * 0.065 + j * 4) * 0.13)
			var y := int(h) - 8 - roundi(high * rise * 0.5) * 2
			page.draw_rect(Rect2(x, y, 2, h - 8 - y), shades[j])
			if j >= 2 and (x * 43 + y * 7) % 41 < 6 and strength > 0.18:
				for n: int in 5:
					page.draw_rect(Rect2(x - n * 0.7, y - 8 + n * 2, n * 1.4 + 1, 2), shades[j])
		if j < 4:
			var haze := (96 - j * 21) * rise
			Ink.grad(page, Rect2(8, h - 8 - haze, w - 16, haze), Color("fdf3ce00"), Color("fdf3ceb0"), true)


func _mark() -> void:
	_seal.draw_set_transform(_seal.pivot_offset, -0.093)
	var half := 36 if _word.length() > 1 else 26
	_seal.draw_rect(Rect2(-half, -26, half * 2, 52), _tint)
	_seal.draw_rect(Rect2(-half + 3, -23, half * 2 - 6, 46), Color("fff1cc"), false, 1.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 874
	for j: int in 53:
		_seal.draw_rect(Rect2(rng.randi_range(-half, half - 1), rng.randi_range(-26, 25), 1.5, 1.5), Color("ffeacc70"))
	var px := 46 if half == 26 else 33
	if not GameTheme.brush_hand:
		px = 36 if half == 26 else 18
	Book.words(_seal, _word, Rect2(-half, -28, 2 * half, 56), Color("fff3d3"), px)
	_seal.draw_set_transform(Vector2.ZERO)


func _rollers() -> void:
	for side: int in [-1, 1]:
		var x := roundf(size.x * 0.5 + side * (size.x * 0.5 - 2) * _roll)
		_rods.draw_rect(Rect2(x - 7, -1, 14, size.y + 2), Color("66371d"))
		_rods.draw_rect(Rect2(x - 5, 0, 10, size.y), Color("b07038"))
		_rods.draw_rect(Rect2(x - 3, 0, 3, size.y), Color("edc281"))
		_rods.draw_rect(Rect2(x + 2, 0, 2, size.y), Color("8c4f21"))
		for end: float in [-7.0, size.y - 18]:
			_rods.draw_rect(Rect2(x - 9, end, 18, 25), Color("492917"))
			_rods.draw_rect(Rect2(x - 7, end + 3, 14, 19), Color("835336"))
			for band: int in [5, 17]:
				_rods.draw_rect(Rect2(x - 9, end + band, 18, 3), Book.GOLD)
