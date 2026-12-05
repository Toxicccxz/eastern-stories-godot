class_name RankSeal
extends Control
## The 角色 page's one large seal (角色页重做, DECISIONS「角色页」): what one is (rankd.c's rank
## word: 平民, 武者, 剑士 …) struck in vermilion on the scroll's paper, in the fight's own hand
## (战斗观感 C「印」). It stays narrow, so it stands beside the figure's feet and not on them: two
## characters one over the other in a square; a longer word in a script written in squares (汉字,
## かな, 한글) down a tall plate; a word in letters turned on its side up a tall plate, as on a
## book's spine.

const SIDE: float = 70.0
const BRUSH_PX: int = 30
## The first code point of the scripts written in squares.
const SQUARE_SCRIPTS: int = 0x2E80

var word: String = ""
## The rank as rankd.c writes it (【 平  民 】): what the page's text says.
var written: String = ""
## The square's side and the hand's size: smaller where the seal is struck on the scroll's paper.
var side: float = SIDE
var brush_px: int = BRUSH_PX
## How far the seal has come down as the page opens (0 above the wood .. 1 struck).
var struck: float = 1.0:
	set(value):
		if not is_equal_approx(struck, value):
			struck = value
			queue_redraw()
## What shows through where the stone is worn (the wood, or the paper it is struck on).
var worn: Color = UiPalette.EBONY
var _nicks: PackedVector2Array = []


func _init() -> void:
	name = "RankSeal"
	mouse_filter = Control.MOUSE_FILTER_STOP


## Shows rankd.c's word without its brackets and padding (【 平  民 】 → 平民).
func show_rank(rank: String, hint: String) -> void:
	written = rank
	var bare: String = rank
	for mark: String in ["【", "】", "[", "]", "〔", "〕"]: # NO_TRANSLATE
		bare = bare.replace(mark, "")
	bare = bare.strip_edges()
	var joined: String = bare.replace(" ", "").replace("　", "") # NO_TRANSLATE
	if _squares(joined):
		bare = joined
	tooltip_text = hint
	if bare == word:
		return
	word = bare
	# Worn places along the edge, the same for the same word.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(word)
	_nicks = PackedVector2Array()
	for i: int in 7:
		_nicks.append(Vector2(rng.randf(), rng.randf()))
	update_minimum_size()
	queue_redraw()


## Its own size (the menu's layout resets custom minimums to what they were first).
func _get_minimum_size() -> Vector2:
	return _plate() + Vector2(6, 6)


## Whether `text` is written in squares throughout (汉字, かな, 한글): its characters stand upright
## one over the other.
static func _squares(text: String) -> bool:
	for index: int in text.length():
		if text.unicode_at(index) < SQUARE_SCRIPTS:
			return false
	return not text.is_empty()


## Whether the word stands in a square, one character over the other.
func stacked() -> bool:
	return word.length() <= 2 and _squares(word)


## Whether the word lies on its side, read from the foot up (a word in letters).
func turned() -> bool:
	return not _squares(word)


func _plate() -> Vector2:
	if stacked() or word.is_empty():
		return Vector2(side - 4, side - 4)
	var font: Font = GameTheme.brush_font()
	var px: int = GameTheme.brush_size(brush_px)
	if turned():
		return Vector2(float(px) + 14.0, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 20.0)
	return Vector2(float(px) + 16.0, float(px) * float(word.length()) + 12.0)


func _draw() -> void:
	if word.is_empty() or struck <= 0.0:
		return
	var plate: Vector2 = _plate()
	var grown: float = lerpf(1.7, 1.0, clampf(struck, 0.0, 1.0))
	var alpha: float = clampf(struck * 1.6, 0.0, 1.0)
	var askew: float = -0.06 if stacked() else -0.03
	draw_set_transform(size * 0.5, askew, Vector2(grown, grown))
	var seal := Rect2(-plate * 0.5, plate)
	var red := Color(UiPalette.LACQUER.lightened(0.12), alpha)
	draw_rect(seal.grow(3.0), Color(0, 0, 0, 0.35 * alpha))
	draw_rect(seal, red)
	draw_rect(seal.grow(-4.0), Color(UiPalette.BONE, 0.75 * alpha), false, 2.0)
	# The stone's worn edge: bites out of the red where what it is struck on shows through.
	for nick: Vector2 in _nicks:
		var along: float = nick.x * 4.0
		var edge: int = int(along)
		var at: float = along - float(edge)
		var bite := Vector2(3.0 + nick.y * 4.0, 3.0 + nick.y * 3.0)
		var where: Vector2
		match edge:
			0: where = Vector2(seal.position.x + at * plate.x, seal.position.y)
			1: where = Vector2(seal.end.x - bite.x, seal.position.y + at * plate.y)
			2: where = Vector2(seal.position.x + at * plate.x, seal.end.y - bite.y)
			_: where = Vector2(seal.position.x, seal.position.y + at * plate.y)
		draw_rect(Rect2(where, bite), Color(worn, alpha))
	var font: Font = GameTheme.brush_font()
	var px: int = GameTheme.brush_size(brush_px)
	var ink := Color(UiPalette.BONE, alpha)
	if turned():
		# On its side: the word runs from the plate's foot to its head.
		var wide: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_set_transform(size * 0.5, askew - PI * 0.5, Vector2(grown, grown))
		draw_string(font, Vector2(-wide * 0.5, float(px) * 0.34), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
	else:
		var top: float = seal.position.y + (5.0 if stacked() else 6.0)
		for index: int in word.length():
			var glyph: String = word[index]
			var wide: float = font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			draw_string(font, Vector2(-wide * 0.5, top + float(px) * (float(index) + 0.86)), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
