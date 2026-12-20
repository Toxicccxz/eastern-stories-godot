class_name MomentBanner
extends PaperScroll
## DECISIONS「成长纸卷」: one picture and a short line of ink. Rolls up on the spot.
## The larger the occasion, the longer the rollers take to open and close.

const LEFT := 94.0
const RIGHT := 32.0
const MOST_WIDE := 0.6
const MIN_COLUMN := 320.0

# 14 dots at three pixels each. Ink, the occasion's pigment, gold and ivory.
const PICTURES := {
	GrowthWatch.KEY_ITEM: [
		"...##....##...",
		"...#r####r#...",
		"...#grrrrg#...",
		"....######....",
		"....#gggg#....",
		"...###rr###...",
		"..#gr#rr#rr#..",
		".#gwgrrrrgrr#.",
		".#ggrr##rrgr#.",
		".#grr#gg#rrr#.",
		".#rrr#gg#rrr#.",
		"..#rrr##rrr#..",
		"...########...",
		"..............",
	],
	GrowthWatch.SKILL_LEARNED: [
		"..##########..",
		".#grrrrrrrr#..",
		".#g#rrrwwwr#..",
		".#wwrrrw#wr#..",
		".#g#rrrwwwr#..",
		".#g#rrrw#wr#..",
		".#wwrrrwwwr#..",
		".#g#rrrrrrr#..",
		".#g#rrrrrrr#..",
		".#wwrrrrrrr#..",
		".############.",
		".#gwwwwwwwwg#.",
		"..##########..",
		"..............",
	],
	GrowthWatch.SKILL_LEVEL: [
		"......##......",
		".....#gg#.....",
		"....#gwwg#....",
		"...#gwrrwg#...",
		"..#grr##rrg#..",
		"..#rr#..#rr#..",
		"..###.##.###..",
		".....#gg#.....",
		"....#gwwg#....",
		"...#gwrrwg#...",
		"..#grr##rrg#..",
		"..#rr#..#rr#..",
		"..###....###..",
		"..............",
	],
	GrowthWatch.MAXIMUM_UP: [
		"......#.......",
		"......##......",
		".....#rr#.....",
		".....#rg#.....",
		"....#rgg#.#...",
		"..#.#rgg##r#..",
		"..##rgggrgr#..",
		".#rrggwgggrr#.",
		".#rggwwggrrr#.",
		".#rrgwwwggrr#.",
		"..#rrgwwgrr#..",
		"...##rggg##...",
		".....####.....",
		"..............",
	],
	GrowthWatch.APPRENTICED: [
		"......rr......",
		".....rggr.....",
		"....rr..rr....",
		".rrr..rr..rrr.",
		"rg..rr..rr..gr",
		"r..rr.gg.rr..r",
		".rr..rggr..rr.",
		"..rrr.rr.rrr..",
		"....rr..rr....",
		".....rrrr.....",
		".....#gg#.....",
		".....rrrr.....",
		"....rr..rr....",
		"....r....r....",
	],
}

## Right edge of the status card in the same canvas.
var card_right := 0.0
var _kind: StringName
var _points: int


func present(text: String, kind: StringName, accent: Color, seconds: float, font_size: int) -> bool:
	if text.is_empty() or seconds <= 0.0:
		hide()
		return false
	_kind = kind
	_accent = accent
	_heading.text = text
	_points = GameTheme.text_size(font_size)
	_age = 0.0
	_duration = seconds
	show()
	_fit()
	return true


func showing() -> bool:
	return visible


func shown_text() -> String:
	return _heading.text if visible else ""


func _fit() -> void:
	if not visible or _heading == null:
		return
	var font := _heading.get_theme_font("font")
	# Allow for both rollers between the status card and the room note.
	# On a narrow canvas keep a readable column beside the card.
	var room_left := size.x - WorldViewOverlay.ROOM_TEXT_WIDTH - WorldViewOverlay.BANNER_MARGIN
	var column := maxf(MIN_COLUMN, room_left - card_right - 2.0 * EDGE)
	var limit := maxf(100.0, minf(size.x * MOST_WIDE, column) - LEFT - RIGHT)
	var wide := ceilf(font.get_string_size(_heading.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _points).x) + 6.0
	# Try the smaller pixel face before wrapping over a conversation.
	var points := _points if wide <= limit else GameTheme.BODY_SIZE
	_heading.add_theme_font_size_override("font_size", points)
	if points != _points:
		wide = ceilf(font.get_string_size(_heading.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x) + 6.0
	var width := minf(floorf(limit), wide)
	_heading.size = Vector2(width, 0)
	_heading.size.y = _heading.get_minimum_size().y
	var height := maxf(68.0, _heading.size.y + 22.0)
	_heading.position = Vector2(LEFT, roundf((height - _heading.size.y) * 0.5))
	_place(Vector2(LEFT + width + RIGHT, height))
	_box.position.x = roundf(minf(size.x - EDGE - _box.size.x, maxf(_box.position.x, card_right + EDGE)))
	_layout()


func advance(delta: float) -> void:
	_age += delta
	if _age >= _duration:
		hide()
		return
	_layout()


func _layout() -> void:
	var progress := _age / _duration
	_reveal(minf(1.0, minf(progress / 0.14, (1.0 - progress) / 0.16)))


func _paper() -> void:
	super()
	var mid := roundf(_sheet.size.y * 0.5)
	_sheet.draw_rect(Rect2(78, mid - 19, 1, 38), BRASS)
	Ink.diamond(_sheet, Vector2(78, mid), 4, _accent)
	var rows: Array = PICTURES[_kind]
	var colours := {"#": HudArt.PEN, "r": _accent, "g": HudArt.GOLD, "w": HudArt.LIGHT}
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			if row[x] != ".":
				_sheet.draw_rect(Rect2(26 + x * 3, mid - 21 + y * 3, 3, 3), colours[row[x]])
