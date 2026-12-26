class_name MomentBanner
extends PaperScroll
## DECISIONS「成长纸卷」: one picture and a short line of ink. Rolls up on the spot.
## The larger the occasion, the longer the rollers take to open and close.
## An art learned carries its moves under the words, a row of small tiles; a 绝招 taught has its gold
## tile stamped in at the row's end once the paper is open (DECISIONS「跟师父学」).

## The gold tile has come down.
signal stamped

const LEFT := 94.0
const RIGHT := 32.0
const MOST_WIDE := 0.6
const MIN_COLUMN := 320.0
## The row: its tiles' pictures at most, the paper beside it, and what is over and under it.
const TILE := 42.0
const ROW_SIDE := 20.0
const ROW_AIR := 8.0
## The paper is open at this share of its time, and starts to close at that one.
const OPEN := 0.14
const CLOSE := 0.16
const STAMP := 0.3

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
	GrowthWatch.PERFORM_TAUGHT: [
		"..##########..",
		"..#gggggggg#..",
		"..#g#####wg#..",
		"..#g####wwg#..",
		"..#g###ww#g#..",
		"..#g##ww##g#..",
		"..#g#ww###g#..",
		"..#grw####g#..",
		"..#grr####g#..",
		"..#g#rr###g#..",
		"..#gggggggg#..",
		"..#grrrrrrg#..",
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

var row: BattleMoveRow
var _kind: StringName
var _points: int
## The height of the words' own line (the row is under it), and the tile still to be stamped in.
var _head: float = 0.0
var _to_stamp: StringName = &""
var _stamp_left: float = -1.0


func present(text: String, kind: StringName, accent: Color, seconds: float, font_size: int, pieces: Array[BattleMoveRow.Piece] = [], stamp_in: StringName = &"") -> bool:
	if text.is_empty() or seconds <= 0.0:
		hide()
		return false
	_kind = kind
	_accent = accent
	_heading.text = text
	_points = GameTheme.text_size(font_size)
	_age = 0.0
	_duration = seconds
	_to_stamp = &""
	_stamp_left = -1.0
	if not pieces.is_empty():
		if row == null:
			row = BattleMoveRow.new()
			row.inert = true
			row.small = true
			row.centred = true
			row.most = TILE
			_sheet.add_child(row)
		row.show_pieces(pieces)
		_to_stamp = stamp_in
		row.away = ([stamp_in] as Array[StringName]) if not stamp_in.is_empty() else ([] as Array[StringName])
	elif row != null:
		row.show_pieces([] as Array[BattleMoveRow.Piece])
	show()
	_fit()
	return true


## A gold tile is still to come down on the row (its sound is the stamp's).
func stamping() -> bool:
	return visible and row != null and row.visible and (not _to_stamp.is_empty() or _stamp_left > 0.0)


func showing() -> bool:
	return visible


func shown_text() -> String:
	return _heading.text if visible else ""


func _fit() -> void:
	if not visible or _heading == null:
		return
	var font := _heading.get_theme_font("font")
	var most := _paper_width(MOST_WIDE, MIN_COLUMN)
	var limit := maxf(100.0, most - LEFT - RIGHT)
	var wide := ceilf(font.get_string_size(_heading.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _points).x) + 6.0
	# Try the smaller pixel face before wrapping over a conversation.
	var points := _points if wide <= limit else GameTheme.BODY_SIZE
	_heading.add_theme_font_size_override("font_size", points)
	if points != _points:
		wide = ceilf(font.get_string_size(_heading.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x) + 6.0
	var width := minf(limit, wide)
	_heading.size = Vector2(width, 0)
	_heading.size.y = _heading.get_minimum_size().y
	var height := maxf(68.0, _heading.size.y + 22.0)
	if _panel_top > 0.0 and height + 2.0 * CAP > _panel_top:
		# Keep the 42-pixel picture and both end caps in the gap above the frame.
		height = maxf(46.0, _heading.size.y)
	_heading.position = Vector2(LEFT, roundf((height - _heading.size.y) * 0.5))
	_head = height
	var sheet_wide := LEFT + width + RIGHT
	if row != null:
		row.visible = not row.pieces.is_empty()
		if row.visible:
			var held := minf(row.wide(), most - ROW_SIDE * 2.0)
			row.size.x = held
			row.size.y = row.custom_minimum_size.y
			var with_row := height - ROW_AIR + row.size.y + ROW_AIR * 2.0
			# No room over a window that is open: the words alone.
			if _panel_top > 0.0 and with_row + 2.0 * CAP > _panel_top:
				row.visible = false
			else:
				sheet_wide = maxf(sheet_wide, held + ROW_SIDE * 2.0)
				row.position = Vector2(roundf((sheet_wide - held) * 0.5), height - ROW_AIR)
				height = with_row
	_place(Vector2(sheet_wide, height))
	_layout()


func advance(delta: float) -> void:
	_age += delta
	if _age >= _duration:
		hide()
		return
	if not _to_stamp.is_empty() and _age >= _duration * OPEN:
		row.land(_to_stamp, STAMP, null, true)
		_to_stamp = &""
		_stamp_left = STAMP
	elif _stamp_left > 0.0:
		_stamp_left -= delta
		if _stamp_left <= 0.0:
			stamped.emit()
	_layout()


func _layout() -> void:
	var progress := _age / _duration
	_reveal(minf(1.0, minf(progress / OPEN, (1.0 - progress) / CLOSE)))


func _paper() -> void:
	super()
	var mid := roundf(_head * 0.5)
	_sheet.draw_rect(Rect2(78, mid - 19, 1, 38), BRASS)
	Ink.diamond(_sheet, Vector2(78, mid), 4, _accent)
	var rows: Array = PICTURES[_kind]
	var colours := {"#": HudArt.PEN, "r": _accent, "g": HudArt.GOLD, "w": HudArt.LIGHT}
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			if row[x] != ".":
				_sheet.draw_rect(Rect2(26 + x * 3, mid - 21 + y * 3, 3, 3), colours[row[x]])
